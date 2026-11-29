import 'dart:math';

import 'package:ai_usage_bar/ui/usage/utils/usage_strings.dart';

const _secondsPerMinute = 60;
const _minutesPerHour = 60;
const _minutesPerDay = 24 * _minutesPerHour;

String formatCountdown(Duration remaining) {
  final totalMinutes = max(1, (remaining.inSeconds / _secondsPerMinute).ceil());
  if (totalMinutes >= _minutesPerDay) {
    final days = totalMinutes ~/ _minutesPerDay;
    final hours = (totalMinutes % _minutesPerDay) ~/ _minutesPerHour;
    return hours == 0 ? '${days}d' : '${days}d ${hours}h';
  }

  if (totalMinutes >= _minutesPerHour) {
    final hours = totalMinutes ~/ _minutesPerHour;
    final minutes = totalMinutes % _minutesPerHour;
    return minutes == 0 ? '${hours}h' : '${hours}h ${minutes}m';
  }

  return '${totalMinutes}m';
}

String formatElapsed(Duration elapsed) {
  if (elapsed.inMinutes < 1) return UsageStrings.justNow;
  if (elapsed.inHours < 1) return UsageStrings.ago('${elapsed.inMinutes}m');
  if (elapsed.inDays < 1) return UsageStrings.ago('${elapsed.inHours}h');
  return UsageStrings.ago('${elapsed.inDays}d');
}
