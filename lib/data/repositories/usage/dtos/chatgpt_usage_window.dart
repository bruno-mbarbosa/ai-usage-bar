import 'dart:math';

import 'package:ai_usage_bar/data/repositories/usage/usage_window_labels.dart';
import 'package:ai_usage_bar/data/services/json/json_value.dart';
import 'package:ai_usage_bar/domain/models/usage_window.dart';

class ChatGptUsageWindow {
  const ChatGptUsageWindow({
    this.usedPercent,
    this.limitWindowSeconds,
    this.resetAfterSeconds,
    this.resetAt,
  });

  factory ChatGptUsageWindow.fromJson(Map<String, Object?> json) {
    return ChatGptUsageWindow(
      usedPercent: json['used_percent'].asJsonNumber,
      limitWindowSeconds: json['limit_window_seconds'].asJsonNumber,
      resetAfterSeconds: json['reset_after_seconds'].asJsonNumber,
      resetAt: json['reset_at'].asJsonDateTime,
    );
  }

  static const _day = Duration(days: 1);
  static const _week = Duration(days: 7);
  static const _secondsPerHour = 3600;
  static const _secondsPerDay = 86400;
  static const _weeklyLabel = 'Weekly';
  static final _durationWords = RegExp(
    r'\b(?:\d+\s*-?\s*(?:hours?|hrs?|h|days?|d)|weekly|daily)\b',
    caseSensitive: false,
  );
  static final _repeatedSpaces = RegExp(r'\s+');
  static final _edgeSeparators = RegExp(r'^[\s\-–—·:,()]+|[\s\-–—·:,()]+$');

  final double? usedPercent;
  final double? limitWindowSeconds;
  final double? resetAfterSeconds;
  final DateTime? resetAt;

  UsageWindow? toUsageWindow({
    required Duration fallbackDuration,
    required DateTime now,
    String? name,
  }) {
    final percent = usedPercent;
    if (percent == null) return null;

    final duration = _windowDuration ?? fallbackDuration;
    final durationLabel = _durationLabel(duration);
    final label = name == null
        ? durationLabel
        : '${_nameWithoutDuration(name)}$labelSeparator$durationLabel';
    return UsageWindow(
      id: windowIdFor(label),
      label: label,
      kind: _kindOf(duration),
      usedPercent: clampPercent(percent),
      resetsAt: _resetsAt(now),
      duration: duration,
    );
  }

  Duration? get _windowDuration {
    final seconds = limitWindowSeconds;
    if (seconds == null || seconds <= 0) return null;
    return Duration(seconds: seconds.round());
  }

  DateTime? _resetsAt(DateTime now) {
    final explicit = resetAt;
    if (explicit != null) return explicit;
    final seconds = resetAfterSeconds;
    if (seconds == null) return null;
    return now.toUtc().add(Duration(seconds: seconds.round()));
  }

  static UsageWindowKind _kindOf(Duration duration) {
    if (duration < _day) return UsageWindowKind.session;
    if (duration >= _week) return UsageWindowKind.weekly;
    return UsageWindowKind.other;
  }

  static String _durationLabel(Duration duration) {
    if (duration >= _week) return _weeklyLabel;
    if (duration < _day) {
      final hours = max(1, (duration.inSeconds / _secondsPerHour).round());
      return '$hours-hour';
    }
    final days = (duration.inSeconds / _secondsPerDay).round();
    return '$days-day';
  }

  static String _nameWithoutDuration(String name) {
    final stripped = name
        .replaceAll(_durationWords, ' ')
        .replaceAll(_repeatedSpaces, ' ')
        .replaceAll(_edgeSeparators, '');
    return stripped.isEmpty ? name : stripped;
  }
}
