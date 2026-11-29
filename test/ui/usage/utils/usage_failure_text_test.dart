import 'package:ai_usage_bar/domain/models/usage_failure.dart';
import 'package:ai_usage_bar/domain/models/usage_provider.dart';
import 'package:ai_usage_bar/ui/usage/utils/usage_failure_text.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/usage_fixtures.dart';

void main() {
  final now = fixedNow;

  group('usageFailureText', () {
    final cases =
        <
          ({
            String description,
            UsageFailure failure,
            UsageProvider provider,
            bool hasData,
            DateTime? retryAt,
            String expected,
          })
        >[
          (
            description: 'the hint when not logged in',
            failure: const NotLoggedInFailure(hint: 'Run `codex login`.'),
            provider: UsageProvider.chatGpt,
            hasData: false,
            retryAt: null,
            expected: 'Run `codex login`.',
          ),
          (
            description: 'the Claude Code hint when the Claude login expired',
            failure: const LoginExpiredFailure(),
            provider: UsageProvider.claude,
            hasData: true,
            retryAt: null,
            expected: 'Login expired. Open Claude Code to refresh it.',
          ),
          (
            description: 'the codex hint when the ChatGPT login expired',
            failure: const LoginExpiredFailure(),
            provider: UsageProvider.chatGpt,
            hasData: false,
            retryAt: null,
            expected: 'Login expired. Run `codex` to refresh it.',
          ),
          (
            description: 'the retry countdown when rate limited',
            failure: const RateLimitedFailure(),
            provider: UsageProvider.claude,
            hasData: true,
            retryAt: now.add(const Duration(minutes: 3, seconds: 30)),
            expected: 'Rate limited. Retrying in 4m',
          ),
          (
            description: 'retrying now when the backoff is over',
            failure: const RateLimitedFailure(),
            provider: UsageProvider.claude,
            hasData: true,
            retryAt: now,
            expected: 'Rate limited. Retrying now…',
          ),
          (
            description: 'retrying now without a retry time',
            failure: const RateLimitedFailure(),
            provider: UsageProvider.claude,
            hasData: false,
            retryAt: null,
            expected: 'Rate limited. Retrying now…',
          ),
          (
            description: 'offline with last data',
            failure: const NetworkFailure(),
            provider: UsageProvider.claude,
            hasData: true,
            retryAt: null,
            expected: 'Offline. Showing last data.',
          ),
          (
            description: 'offline without data',
            failure: const NetworkFailure(),
            provider: UsageProvider.claude,
            hasData: false,
            retryAt: null,
            expected: 'Offline.',
          ),
          (
            description: 'the HTTP status of an unexpected response',
            failure: const UnexpectedResponseFailure(
              message: 'fake',
              statusCode: 503,
            ),
            provider: UsageProvider.chatGpt,
            hasData: true,
            retryAt: null,
            expected: "Couldn't read usage (HTTP 503)",
          ),
          (
            description: 'an unexpected failure without a status',
            failure: const UnexpectedResponseFailure(message: 'fake'),
            provider: UsageProvider.chatGpt,
            hasData: false,
            retryAt: null,
            expected: "Couldn't read usage",
          ),
        ];

    for (final testCase in cases) {
      test('should show ${testCase.description}', () {
        // Act
        final text = usageFailureText(
          testCase.failure,
          provider: testCase.provider,
          hasData: testCase.hasData,
          retryAt: testCase.retryAt,
          now: now,
        );

        // Assert
        expect(text, testCase.expected);
      });
    }
  });
}
