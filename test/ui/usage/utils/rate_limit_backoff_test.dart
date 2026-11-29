import 'package:ai_usage_bar/ui/usage/utils/rate_limit_backoff.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('rateLimitDelay', () {
    final cases =
        <
          ({int consecutiveRateLimits, Duration? retryAfter, Duration expected})
        >[
          (
            consecutiveRateLimits: 1,
            retryAfter: null,
            expected: const Duration(seconds: 60),
          ),
          (
            consecutiveRateLimits: 2,
            retryAfter: null,
            expected: const Duration(seconds: 120),
          ),
          (
            consecutiveRateLimits: 3,
            retryAfter: null,
            expected: const Duration(seconds: 240),
          ),
          (
            consecutiveRateLimits: 4,
            retryAfter: null,
            expected: const Duration(seconds: 480),
          ),
          (
            consecutiveRateLimits: 5,
            retryAfter: null,
            expected: const Duration(minutes: 15),
          ),
          (
            consecutiveRateLimits: 60,
            retryAfter: null,
            expected: const Duration(minutes: 15),
          ),
          (
            consecutiveRateLimits: 0,
            retryAfter: null,
            expected: const Duration(seconds: 60),
          ),
          (
            consecutiveRateLimits: 4,
            retryAfter: const Duration(seconds: 30),
            expected: const Duration(seconds: 30),
          ),
          (
            consecutiveRateLimits: 1,
            retryAfter: const Duration(minutes: 30),
            expected: const Duration(minutes: 30),
          ),
        ];

    for (final testCase in cases) {
      test('should wait ${testCase.expected.inSeconds}s after '
          '${testCase.consecutiveRateLimits} rate limits with retryAfter '
          '${testCase.retryAfter?.inSeconds}', () {
        // Act
        final delay = rateLimitDelay(
          consecutiveRateLimits: testCase.consecutiveRateLimits,
          retryAfter: testCase.retryAfter,
        );

        // Assert
        expect(delay, testCase.expected);
      });
    }
  });
}
