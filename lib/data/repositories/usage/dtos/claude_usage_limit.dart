import 'package:ai_usage_bar/data/repositories/usage/usage_window_labels.dart';
import 'package:ai_usage_bar/data/services/json/json_value.dart';
import 'package:ai_usage_bar/domain/models/usage_window.dart';

enum ClaudeLimitGroup { session, weekly, other }

class ClaudeUsageLimit {
  const ClaudeUsageLimit({
    required this.group,
    required this.percent,
    this.kind,
    this.scope,
    this.resetsAt,
  });

  static const _sessionKey = 'five_hour';
  static const _weeklyKey = 'seven_day';
  static const _weeklyScopedPrefix = 'seven_day_';
  static const _sessionLabel = '5-hour';
  static const _weeklyLabel = 'Weekly';
  static const _fallbackLabel = 'Limit';
  static const _sessionDuration = Duration(hours: 5);
  static const _weeklyDuration = Duration(days: 7);
  static const _scopeKeys = ['model', 'surface', 'product', 'feature'];
  static const _knownScopeNames = {
    'opus': 'Opus',
    'sonnet': 'Sonnet',
    'oauth_apps': 'OAuth apps',
    'omelette': 'Design',
  };

  final ClaudeLimitGroup group;
  final double percent;
  final String? kind;
  final String? scope;
  final DateTime? resetsAt;

  bool get isScoped => scope != null;

  static bool isLegacyKey(String key) =>
      key == _sessionKey ||
      key == _weeklyKey ||
      key.startsWith(_weeklyScopedPrefix);

  static ClaudeUsageLimit? tryFromLimitEntry(Map<String, Object?>? json) {
    if (json == null) return null;
    final percent = (json['percent'] ?? json['utilization']).asJsonNumber;
    if (percent == null) return null;

    final kind = json['kind'].asJsonString;
    return ClaudeUsageLimit(
      group: _groupOf(json['group'].asJsonString, kind),
      percent: clampPercent(percent),
      kind: kind,
      scope: _scopeName(json['scope']),
      resetsAt: json['resets_at'].asJsonDateTime,
    );
  }

  static ClaudeUsageLimit? tryFromLegacyEntry(String key, Object? value) {
    if (!isLegacyKey(key)) return null;
    final json = value.asJsonMap;
    final percent = json?['utilization'].asJsonNumber;
    if (json == null || percent == null) return null;

    final isSession = key == _sessionKey;
    return ClaudeUsageLimit(
      group: isSession ? ClaudeLimitGroup.session : ClaudeLimitGroup.weekly,
      percent: clampPercent(percent),
      kind: key,
      scope: key.startsWith(_weeklyScopedPrefix)
          ? _displayScope(key.substring(_weeklyScopedPrefix.length))
          : null,
      resetsAt: json['resets_at'].asJsonDateTime,
    );
  }

  UsageWindow toUsageWindow() {
    final label = _label();
    return UsageWindow(
      id: windowIdFor(label),
      label: label,
      kind: switch (group) {
        ClaudeLimitGroup.session => UsageWindowKind.session,
        ClaudeLimitGroup.weekly => UsageWindowKind.weekly,
        ClaudeLimitGroup.other => UsageWindowKind.other,
      },
      usedPercent: percent,
      resetsAt: resetsAt,
      duration: switch (group) {
        ClaudeLimitGroup.session => _sessionDuration,
        ClaudeLimitGroup.weekly => _weeklyDuration,
        ClaudeLimitGroup.other => null,
      },
    );
  }

  String _label() {
    final base = switch (group) {
      ClaudeLimitGroup.session => _sessionLabel,
      ClaudeLimitGroup.weekly => _weeklyLabel,
      ClaudeLimitGroup.other => humanizeIdentifier(kind ?? _fallbackLabel),
    };
    final scopeName = scope;
    if (scopeName == null) return base;
    return '$base$labelSeparator$scopeName';
  }

  static ClaudeLimitGroup _groupOf(String? group, String? kind) {
    final fromGroup = _groupFromName(group);
    if (fromGroup != ClaudeLimitGroup.other) return fromGroup;
    return _groupFromName(kind);
  }

  static ClaudeLimitGroup _groupFromName(String? name) {
    final value = name?.toLowerCase() ?? '';
    if (value.startsWith('session') || value.startsWith(_sessionKey)) {
      return ClaudeLimitGroup.session;
    }
    if (value.startsWith('weekly') || value.startsWith(_weeklyKey)) {
      return ClaudeLimitGroup.weekly;
    }
    return ClaudeLimitGroup.other;
  }

  static String? _scopeName(Object? scope) {
    final name = scope.asJsonString;
    if (name != null) return _displayScope(name);

    final json = scope.asJsonMap;
    if (json == null) return null;
    for (final key in _scopeKeys) {
      final value = _namedValue(json[key]);
      if (value != null) return value;
    }
    return null;
  }

  static String? _namedValue(Object? value) {
    final name = value.asJsonString;
    if (name != null) return _displayScope(name);

    final json = value.asJsonMap;
    if (json == null) return null;
    final displayName =
        json['display_name'].asJsonString ?? json['name'].asJsonString;
    if (displayName != null) return displayName;
    final id = json['id'].asJsonString;
    return id == null ? null : _displayScope(id);
  }

  static String _displayScope(String raw) =>
      _knownScopeNames[raw.toLowerCase()] ?? humanizeIdentifier(raw);
}
