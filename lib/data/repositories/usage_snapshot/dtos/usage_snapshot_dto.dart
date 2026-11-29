import 'dart:convert';

import 'package:ai_usage_bar/data/repositories/usage_snapshot/dtos/provider_usage_snapshot_dto.dart';
import 'package:ai_usage_bar/data/services/json/json_value.dart';
import 'package:ai_usage_bar/domain/models/provider_usage.dart';
import 'package:ai_usage_bar/domain/models/usage_provider.dart';

class UsageSnapshotDto {
  const UsageSnapshotDto(this.usageByProvider);

  static const currentVersion = 1;
  static const versionKey = 'version';
  static const providersKey = 'providers';

  final Map<UsageProvider, ProviderUsage> usageByProvider;

  static UsageSnapshotDto? tryParse(String content) {
    final Object? decoded;
    try {
      decoded = jsonDecode(content);
    } on FormatException {
      return null;
    }

    final root = decoded.asJsonMap;
    if (root == null || root[versionKey] != currentVersion) return null;
    final providers = root[providersKey].asJsonMap;
    if (providers == null) return null;

    return UsageSnapshotDto({
      for (final provider in UsageProvider.values)
        if (ProviderUsageSnapshotDto.tryFromJson(
              provider,
              providers[provider.name].asJsonMap,
            )
            case final dto?)
          provider: dto.usage,
    });
  }

  String encode() {
    return jsonEncode({
      versionKey: currentVersion,
      providersKey: {
        for (final MapEntry(key: provider, value: usage)
            in usageByProvider.entries)
          provider.name: ProviderUsageSnapshotDto(usage).toJson(),
      },
    });
  }
}
