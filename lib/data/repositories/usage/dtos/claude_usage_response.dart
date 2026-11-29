import 'package:ai_usage_bar/data/repositories/usage/dtos/claude_usage_limit.dart';
import 'package:ai_usage_bar/data/repositories/usage/usage_window_labels.dart';
import 'package:ai_usage_bar/data/services/json/json_value.dart';
import 'package:ai_usage_bar/domain/models/usage_window.dart';

class ClaudeUsageResponse {
  const ClaudeUsageResponse({required this.limits});

  factory ClaudeUsageResponse.fromJson(Map<String, Object?> json) {
    final entries = json['limits'].asJsonList;
    final hasLegacyKeys = json.keys.any(ClaudeUsageLimit.isLegacyKey);
    if (entries == null && !hasLegacyKeys) {
      throw const FormatException('Unrecognized Claude usage response');
    }

    final limits = [
      for (final entry in entries ?? const <Object?>[])
        ?ClaudeUsageLimit.tryFromLimitEntry(entry.asJsonMap),
    ];
    if (limits.isNotEmpty) return ClaudeUsageResponse(limits: limits);

    return ClaudeUsageResponse(
      limits: [
        for (final MapEntry(:key, :value) in json.entries)
          ?ClaudeUsageLimit.tryFromLegacyEntry(key, value),
      ],
    );
  }

  final List<ClaudeUsageLimit> limits;

  bool get isLimitReached => limits.any(
    (limit) =>
        !limit.isScoped &&
        limit.group != ClaudeLimitGroup.other &&
        limit.percent >= 100,
  );

  List<UsageWindow> toWindows() {
    final ordered = limits.indexed.toList()
      ..sort((a, b) {
        final byRank = _displayRank(a.$2).compareTo(_displayRank(b.$2));
        return byRank != 0 ? byRank : a.$1.compareTo(b.$1);
      });
    return withUniqueIds(ordered.map((entry) => entry.$2.toUsageWindow()));
  }

  static int _displayRank(ClaudeUsageLimit limit) => switch (limit.group) {
    ClaudeLimitGroup.session => 0,
    ClaudeLimitGroup.weekly => limit.isScoped ? 2 : 1,
    ClaudeLimitGroup.other => 3,
  };
}
