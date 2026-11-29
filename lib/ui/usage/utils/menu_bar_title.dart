import 'package:ai_usage_bar/domain/models/provider_usage.dart';
import 'package:ai_usage_bar/domain/models/usage_provider.dart';
import 'package:ai_usage_bar/ui/usage/utils/usage_provider_labels.dart';
import 'package:ai_usage_bar/ui/usage/utils/usage_window_display.dart';

const _providerSeparator = ' · ';
const _missingPercent = '–';

String formatMenuBarTitle({
  required Map<UsageProvider, ProviderUsage?> usageByProvider,
  required DateTime now,
}) {
  return [
    for (final provider in UsageProvider.values)
      '${provider.titleLetter} '
          '${_percentText(usageByProvider[provider], now)}%',
  ].join(_providerSeparator);
}

DateTime? nextMenuBarTitleRollover({
  required Map<UsageProvider, ProviderUsage?> usageByProvider,
  required DateTime now,
}) {
  return earliestOf([
    for (final usage in usageByProvider.values.nonNulls)
      ?usage.nextMainResetAfter(now),
  ]);
}

String _percentText(ProviderUsage? usage, DateTime now) {
  final percent = usage?.mainUsedPercentAt(now);
  if (percent == null) return _missingPercent;
  return percent.round().toString();
}
