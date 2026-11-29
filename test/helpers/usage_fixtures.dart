import 'package:ai_usage_bar/domain/models/provider_usage.dart';
import 'package:ai_usage_bar/domain/models/usage_provider.dart';
import 'package:ai_usage_bar/domain/models/usage_window.dart';

final fixedNow = DateTime.utc(2026, 11, 29, 12);

UsageWindow buildWindow({
  String id = 'five_hour',
  String label = '5-hour',
  UsageWindowKind kind = UsageWindowKind.session,
  double usedPercent = 32,
  DateTime? resetsAt,
  Duration? duration,
}) {
  return UsageWindow(
    id: id,
    label: label,
    kind: kind,
    usedPercent: usedPercent,
    resetsAt: resetsAt,
    duration: duration,
  );
}

UsageWindow buildWeeklyWindow({
  double usedPercent = 15,
  DateTime? resetsAt,
  String label = 'Weekly',
}) {
  return buildWindow(
    id: 'weekly',
    label: label,
    kind: UsageWindowKind.weekly,
    usedPercent: usedPercent,
    resetsAt: resetsAt,
  );
}

ProviderUsage buildUsage({
  UsageProvider provider = UsageProvider.claude,
  List<UsageWindow>? windows,
  DateTime? fetchedAt,
  String? planName,
  String? accountEmail,
  bool isLimitReached = false,
}) {
  return ProviderUsage(
    provider: provider,
    windows: windows ?? [buildWindow()],
    fetchedAt: fetchedAt ?? fixedNow,
    planName: planName,
    accountEmail: accountEmail,
    isLimitReached: isLimitReached,
  );
}
