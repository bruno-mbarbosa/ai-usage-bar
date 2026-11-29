import 'package:ai_usage_bar/data/repositories/usage_snapshot/dtos/usage_window_snapshot_dto.dart';
import 'package:ai_usage_bar/data/services/json/json_value.dart';
import 'package:ai_usage_bar/domain/models/provider_usage.dart';
import 'package:ai_usage_bar/domain/models/usage_provider.dart';

class ProviderUsageSnapshotDto {
  const ProviderUsageSnapshotDto(this.usage);

  static const planNameKey = 'planName';
  static const accountEmailKey = 'accountEmail';
  static const isLimitReachedKey = 'isLimitReached';
  static const fetchedAtKey = 'fetchedAt';
  static const windowsKey = 'windows';

  final ProviderUsage usage;

  static ProviderUsageSnapshotDto? tryFromJson(
    UsageProvider provider,
    Map<String, Object?>? json,
  ) {
    if (json == null) return null;
    final fetchedAt = json[fetchedAtKey].asJsonDateTime;
    final windows = json[windowsKey].asJsonList;
    if (fetchedAt == null || windows == null) return null;

    return ProviderUsageSnapshotDto(
      ProviderUsage(
        provider: provider,
        planName: json[planNameKey].asJsonString,
        accountEmail: json[accountEmailKey].asJsonString,
        isLimitReached: json[isLimitReachedKey].asJsonBool ?? false,
        fetchedAt: fetchedAt,
        windows: List.unmodifiable([
          for (final window in windows)
            ?UsageWindowSnapshotDto.tryFromJson(window.asJsonMap)?.window,
        ]),
      ),
    );
  }

  Map<String, Object?> toJson() {
    return {
      planNameKey: ?usage.planName,
      accountEmailKey: ?usage.accountEmail,
      isLimitReachedKey: usage.isLimitReached,
      fetchedAtKey: usage.fetchedAt.toUtc().toIso8601String(),
      windowsKey: [
        for (final window in usage.windows)
          UsageWindowSnapshotDto(window).toJson(),
      ],
    };
  }
}
