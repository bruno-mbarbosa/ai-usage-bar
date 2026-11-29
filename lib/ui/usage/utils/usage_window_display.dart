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
  Iterable<UsageWindow> get mainWindows => [
    windows.where((w) => w.kind == UsageWindowKind.session).firstOrNull,
    windows.where((w) => w.kind == UsageWindowKind.weekly).firstOrNull,
  ].nonNulls;

  double? mainUsedPercentAt(DateTime now) {
    final main = mainWindows;
    if (main.isEmpty) return null;
    return main.map((window) => window.displayPercentAt(now)).reduce(max);
  }

  DateTime? nextMainResetAfter(DateTime now) {
    return earliestOf(
      mainWindows
          .map((window) => window.resetsAt)
          .nonNulls
          .where((resetsAt) => resetsAt.isAfter(now)),
    );
  }
}

DateTime? earliestOf(Iterable<DateTime> times) {
  if (times.isEmpty) return null;
  return times.reduce(
    (earliest, time) => time.isBefore(earliest) ? time : earliest,
  );
}
