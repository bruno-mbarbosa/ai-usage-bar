import 'dart:math';

import 'package:ai_usage_bar/domain/models/provider_usage.dart';
import 'package:ai_usage_bar/domain/models/usage_window.dart';

enum UsageLevel { normal, warning, critical }

const warningPercent = 75;
const criticalPercent = 90;

UsageLevel usageLevelFor(int percent) {
  if (percent >= criticalPercent) return UsageLevel.critical;
  if (percent >= warningPercent) return UsageLevel.warning;
  return UsageLevel.normal;
}

extension UsageWindowDisplay on UsageWindow {
  bool hasResetBy(DateTime now) {
    final resetTime = resetsAt;
    return resetTime != null && !resetTime.isAfter(now);
  }

  double displayPercentAt(DateTime now) => hasResetBy(now) ? 0 : usedPercent;
}

extension ProviderUsageDisplay on ProviderUsage {
  double? mainUsedPercentAt(DateTime now) {
    final mainWindows = [
      windows.where((w) => w.kind == UsageWindowKind.session).firstOrNull,
      windows.where((w) => w.kind == UsageWindowKind.weekly).firstOrNull,
    ].nonNulls;
    if (mainWindows.isEmpty) return null;
    return mainWindows
        .map((window) => window.displayPercentAt(now))
        .reduce(max);
  }
}
