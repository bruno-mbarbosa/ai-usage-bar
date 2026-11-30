import 'dart:math';

import 'package:ai_usage_bar/ui/usage/utils/usage_strings.dart';

const _secondsPerMinute = 60;
const _minutesPerHour = 60;
const _minutesPerDay = 24 * _minutesPerHour;
const _oneMinute = Duration(minutes: 1);
const _oneHour = Duration(hours: 1);
const _oneDay = Duration(days: 1);
const _oneMicrosecond = Duration(microseconds: 1);

String formatCountdown(Duration remaining) {
  final totalMinutes = _countdownMinutes(remaining);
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

Duration? untilCountdownTextChanges(Duration remaining) {
  if (remaining <= Duration.zero) return null;
  final totalMinutes = _countdownMinutes(remaining);
  if (totalMinutes == 1) return remaining;
  final step = totalMinutes >= _minutesPerDay ? _minutesPerHour : 1;
  final nextTotalMinutes = totalMinutes ~/ step * step - 1;
  return remaining - _longestRemainingShowing(nextTotalMinutes);
}

String formatElapsed(Duration elapsed) {
  if (elapsed.inMinutes < 1) return UsageStrings.justNow;
  if (elapsed.inHours < 1) return UsageStrings.ago('${elapsed.inMinutes}m');
  if (elapsed.inDays < 1) return UsageStrings.ago('${elapsed.inHours}h');
  return UsageStrings.ago('${elapsed.inDays}d');
}

Duration untilElapsedTextChanges(Duration elapsed) {
  if (elapsed < _oneMinute) return _oneMinute - elapsed;
  if (elapsed < _oneHour) return _untilNextMultiple(elapsed, _oneMinute);
  if (elapsed < _oneDay) return _untilNextMultiple(elapsed, _oneHour);
  return _untilNextMultiple(elapsed, _oneDay);
}

int _countdownMinutes(Duration remaining) {
  return max(1, (remaining.inSeconds / _secondsPerMinute).ceil());
}

Duration _longestRemainingShowing(int totalMinutes) {
  final wholeSeconds = totalMinutes * _secondsPerMinute + 1;
  return Duration(seconds: wholeSeconds) - _oneMicrosecond;
}

Duration _untilNextMultiple(Duration value, Duration unit) {
  final intoUnit = value.inMicroseconds % unit.inMicroseconds;
  return unit - Duration(microseconds: intoUnit);
}
