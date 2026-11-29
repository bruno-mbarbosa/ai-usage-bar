const defaultRateLimitDelay = Duration(seconds: 60);
const maxRateLimitDelay = Duration(minutes: 15);

const _maxDoublings = 10;

Duration rateLimitDelay({
  required int consecutiveRateLimits,
  Duration? retryAfter,
}) {
  if (retryAfter != null) return retryAfter;

  final doublings = (consecutiveRateLimits - 1).clamp(0, _maxDoublings);
  final delay = defaultRateLimitDelay * (1 << doublings);
  return delay > maxRateLimitDelay ? maxRateLimitDelay : delay;
}
