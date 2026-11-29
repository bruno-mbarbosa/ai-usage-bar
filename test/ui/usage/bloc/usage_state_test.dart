import 'package:ai_usage_bar/domain/models/usage_failure.dart';
import 'package:ai_usage_bar/domain/models/usage_provider.dart';
import 'package:ai_usage_bar/ui/usage/bloc/usage_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/usage_fixtures.dart';

void main() {
  final now = fixedNow;
  final earlier = now.subtract(const Duration(minutes: 10));
  final usage = buildUsage();
  const rateLimited = RateLimitedFailure();

  group('ProviderUsageState getters', () {
    final cases =
        <
          ({
            String description,
            ProviderUsageState state,
            bool isLoading,
            bool isStale,
          })
        >[
          (
            description: 'nothing yet',
            state: const ProviderUsageState(),
            isLoading: true,
            isStale: false,
          ),
          (
            description: 'a failure without data',
            state: const ProviderUsageState(failure: NetworkFailure()),
            isLoading: false,
            isStale: false,
          ),
          (
            description: 'cached data only',
            state: ProviderUsageState(usage: usage),
            isLoading: false,
            isStale: true,
          ),
          (
            description: 'fresh data',
            state: ProviderUsageState(usage: usage, lastSuccessAt: now),
            isLoading: false,
            isStale: false,
          ),
          (
            description: 'data with a later failure',
            state: ProviderUsageState(
              usage: usage,
              lastSuccessAt: earlier,
              failure: const NetworkFailure(),
            ),
            isLoading: false,
            isStale: true,
          ),
        ];

    for (final testCase in cases) {
      test('should report loading ${testCase.isLoading} and stale '
          '${testCase.isStale} for ${testCase.description}', () {
        // Act & Assert
        expect(testCase.state.isLoading, testCase.isLoading);
        expect(testCase.state.isStale, testCase.isStale);
      });
    }

    final backoffCases = <({DateTime? retryAt, bool expected})>[
      (retryAt: null, expected: false),
      (retryAt: now.add(const Duration(seconds: 1)), expected: true),
      (retryAt: now, expected: false),
      (retryAt: earlier, expected: false),
    ];

    for (final testCase in backoffCases) {
      test('should report backing off ${testCase.expected} with retryAt '
          '${testCase.retryAt}', () {
        // Arrange
        final state = ProviderUsageState(retryAt: testCase.retryAt);

        // Act & Assert
        expect(state.isBackingOffAt(now), testCase.expected);
      });
    }
  });

  group('ProviderUsageState transitions', () {
    final backingOff = ProviderUsageState(
      usage: usage,
      failure: rateLimited,
      lastAttemptAt: earlier,
      lastSuccessAt: earlier,
      consecutiveRateLimits: 2,
      retryAt: now,
    );

    test('should keep everything but mark fetching on fetchingAt', () {
      // Act
      final next = backingOff.fetchingAt(now);

      // Assert
      expect(
        next,
        ProviderUsageState(
          usage: usage,
          failure: rateLimited,
          isFetching: true,
          lastAttemptAt: now,
          lastSuccessAt: earlier,
          consecutiveRateLimits: 2,
          retryAt: now,
        ),
      );
    });

    test('should clear the failure and backoff on success', () {
      // Arrange
      final fresh = buildUsage(fetchedAt: now);

      // Act
      final next = backingOff.fetchingAt(now).succeeded(fresh, at: now);

      // Assert
      expect(
        next,
        ProviderUsageState(
          usage: fresh,
          lastAttemptAt: now,
          lastSuccessAt: now,
        ),
      );
    });

    test('should keep the data and rate-limit count on another failure', () {
      // Act
      final next = backingOff.fetchingAt(now).failed(const NetworkFailure());

      // Assert
      expect(
        next,
        ProviderUsageState(
          usage: usage,
          failure: const NetworkFailure(),
          lastAttemptAt: now,
          lastSuccessAt: earlier,
          consecutiveRateLimits: 2,
        ),
      );
    });

    test('should record the backoff on rate limit', () {
      // Arrange
      final retryAt = now.add(const Duration(minutes: 4));

      // Act
      final next = backingOff
          .fetchingAt(now)
          .rateLimited(rateLimited, consecutiveRateLimits: 3, retryAt: retryAt);

      // Assert
      expect(
        next,
        ProviderUsageState(
          usage: usage,
          failure: rateLimited,
          lastAttemptAt: now,
          lastSuccessAt: earlier,
          consecutiveRateLimits: 3,
          retryAt: retryAt,
        ),
      );
    });
  });

  group('UsageState', () {
    test('should start with an empty state per provider in display order', () {
      // Act
      final state = UsageState.initial(now: now);

      // Assert
      expect(state.providers.keys, UsageProvider.values);
      expect(state.isRefreshing, isFalse);
      expect(state.now, now);
    });

    test('should replace one provider and keep the order', () {
      // Arrange
      final state = UsageState.initial(now: earlier);

      // Act
      final next = state.withProvider(
        UsageProvider.claude,
        const ProviderUsageState(isFetching: true),
        now: now,
      );

      // Assert
      expect(next.providers.keys, UsageProvider.values);
      expect(next.of(UsageProvider.claude).isFetching, isTrue);
      expect(next.of(UsageProvider.chatGpt), const ProviderUsageState());
      expect(next.isRefreshing, isTrue);
      expect(next.now, now);
    });

    test('should fall back to an empty provider state', () {
      // Arrange
      final state = UsageState(providers: const {}, now: now);

      // Act & Assert
      expect(state.of(UsageProvider.chatGpt), const ProviderUsageState());
    });

    test('should only move the clock with at', () {
      // Arrange
      final state = UsageState.initial(now: earlier);

      // Act
      final next = state.at(now);

      // Assert
      expect(next.providers, state.providers);
      expect(next.now, now);
    });
  });
}
