import 'package:ai_usage_bar/domain/models/usage_failure.dart';
import 'package:ai_usage_bar/domain/models/usage_provider.dart';
import 'package:ai_usage_bar/ui/core/theme/usage_colors.dart';
import 'package:ai_usage_bar/ui/usage/bloc/usage_state.dart';
import 'package:ai_usage_bar/ui/usage/widgets/provider_section.dart';
import 'package:ai_usage_bar/ui/usage/widgets/usage_failure_message.dart';
import 'package:ai_usage_bar/ui/usage/widgets/usage_window_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../helpers/pump_themed.dart';
import '../../../helpers/usage_fixtures.dart';

void main() {
  final now = fixedNow;
  final usage = buildUsage(
    planName: 'Max · 20x',
    accountEmail: 'user@example.com',
    fetchedAt: now.subtract(const Duration(minutes: 2)),
    windows: [buildWindow(usedPercent: 32), buildWeeklyWindow(usedPercent: 15)],
  );
  final freshState = ProviderUsageState(
    usage: usage,
    lastAttemptAt: now,
    lastSuccessAt: now,
  );

  final skeletonFinder = find.byWidgetPredicate(
    (widget) => widget is Skeletonizer,
  );
  final windowRowFinder = find.byType(UsageWindowRow);

  Future<void> pumpSection(
    WidgetTester tester,
    ProviderUsageState providerState, {
    UsageProvider provider = UsageProvider.claude,
  }) {
    return pumpThemed(
      tester,
      ProviderSection(
        provider: provider,
        providerState: providerState,
        now: now,
      ),
    );
  }

  double windowsOpacity(WidgetTester tester) {
    final opacity = tester.widget<Opacity>(
      find.ancestor(of: windowRowFinder.first, matching: find.byType(Opacity)),
    );
    return opacity.opacity;
  }

  group('ProviderSection loading', () {
    testWidgets('should show placeholder rows in a skeleton without data', (
      tester,
    ) async {
      // Arrange & Act
      await pumpSection(
        tester,
        ProviderUsageState(isFetching: true, lastAttemptAt: now),
      );

      // Assert
      expect(find.text('Claude'), findsOneWidget);
      expect(skeletonFinder, findsOneWidget);
      expect(windowRowFinder, findsNWidgets(2));
      expect(find.byType(UsageFailureMessage), findsNothing);
      expect(find.textContaining('Updated'), findsNothing);
    });
  });

  group('ProviderSection data', () {
    testWidgets('should show the plan, masked email, update time and windows', (
      tester,
    ) async {
      // Arrange & Act
      await pumpSection(tester, freshState);

      // Assert
      expect(find.text('Claude'), findsOneWidget);
      expect(find.text('Max · 20x · us•••@example.com'), findsOneWidget);
      expect(find.textContaining('user@example.com'), findsNothing);
      expect(find.text('Updated 2m ago'), findsOneWidget);
      expect(windowRowFinder, findsNWidgets(2));
      expect(find.text('32% used'), findsOneWidget);
      expect(find.text('Weekly'), findsOneWidget);
      expect(skeletonFinder, findsNothing);
      expect(find.text('Limit reached'), findsNothing);
      expect(windowsOpacity(tester), 1);
    });

    final accentCases = [
      (provider: UsageProvider.claude, name: 'Claude'),
      (provider: UsageProvider.chatGpt, name: 'ChatGPT'),
    ];

    for (final testCase in accentCases) {
      testWidgets('should show ${testCase.name} with its accent dot', (
        tester,
      ) async {
        // Arrange
        final expectedColor = testCase.provider == UsageProvider.claude
            ? UsageColors.light.claudeAccent
            : UsageColors.light.chatGptAccent;

        // Act
        await pumpSection(tester, freshState, provider: testCase.provider);

        // Assert
        expect(find.text(testCase.name), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is DecoratedBox &&
                widget.decoration ==
                    BoxDecoration(color: expectedColor, shape: BoxShape.circle),
          ),
          findsOneWidget,
        );
      });
    }

    testWidgets('should show only the plan when there is no email', (
      tester,
    ) async {
      // Arrange & Act
      await pumpSection(
        tester,
        ProviderUsageState(
          usage: buildUsage(planName: 'Plus', fetchedAt: now),
          lastSuccessAt: now,
        ),
      );

      // Assert
      expect(find.text('Plus'), findsOneWidget);
      expect(find.text('Updated just now'), findsOneWidget);
    });

    testWidgets('should show only the masked email when there is no plan', (
      tester,
    ) async {
      // Arrange & Act
      await pumpSection(
        tester,
        ProviderUsageState(
          usage: buildUsage(
            accountEmail: 'jane.doe@example.com',
            fetchedAt: now,
          ),
          lastSuccessAt: now,
        ),
      );

      // Assert
      expect(find.text('ja•••@example.com'), findsOneWidget);
    });

    testWidgets('should mark a reached limit', (tester) async {
      // Arrange & Act
      await pumpSection(
        tester,
        ProviderUsageState(
          usage: buildUsage(isLimitReached: true, fetchedAt: now),
          lastSuccessAt: now,
        ),
      );

      // Assert
      expect(find.text('Limit reached'), findsOneWidget);
      expect(find.byIcon(Icons.block), findsOneWidget);
    });

    testWidgets('should say when no limits are reported', (tester) async {
      // Arrange & Act
      await pumpSection(
        tester,
        ProviderUsageState(
          usage: buildUsage(windows: const [], fetchedAt: now),
          lastSuccessAt: now,
        ),
      );

      // Assert
      expect(find.text('No usage limits reported.'), findsOneWidget);
      expect(windowRowFinder, findsNothing);
    });

    testWidgets('should fade cached data until the first success', (
      tester,
    ) async {
      // Arrange & Act
      await pumpSection(
        tester,
        ProviderUsageState(usage: usage, isFetching: true, lastAttemptAt: now),
      );

      // Assert
      expect(windowsOpacity(tester), ProviderSection.staleOpacity);
      expect(find.byType(UsageFailureMessage), findsNothing);
    });
  });

  group('ProviderSection failures', () {
    final cases =
        <
          ({
            UsageFailure failure,
            UsageProvider provider,
            DateTime? retryAt,
            String withData,
            String withoutData,
            IconData icon,
          })
        >[
          (
            failure: const NotLoggedInFailure(hint: 'Run `claude` to log in.'),
            provider: UsageProvider.claude,
            retryAt: null,
            withData: 'Run `claude` to log in.',
            withoutData: 'Run `claude` to log in.',
            icon: Icons.login,
          ),
          (
            failure: const LoginExpiredFailure(),
            provider: UsageProvider.claude,
            retryAt: null,
            withData: 'Login expired. Open Claude Code to refresh it.',
            withoutData: 'Login expired. Open Claude Code to refresh it.',
            icon: Icons.key_outlined,
          ),
          (
            failure: const LoginExpiredFailure(),
            provider: UsageProvider.chatGpt,
            retryAt: null,
            withData: 'Login expired. Run `codex` to refresh it.',
            withoutData: 'Login expired. Run `codex` to refresh it.',
            icon: Icons.key_outlined,
          ),
          (
            failure: const RateLimitedFailure(),
            provider: UsageProvider.claude,
            retryAt: now.add(const Duration(minutes: 4)),
            withData: 'Rate limited. Retrying in 4m',
            withoutData: 'Rate limited. Retrying in 4m',
            icon: Icons.hourglass_empty,
          ),
          (
            failure: const NetworkFailure(),
            provider: UsageProvider.chatGpt,
            retryAt: null,
            withData: 'Offline. Showing last data.',
            withoutData: 'Offline.',
            icon: Icons.wifi_off,
          ),
          (
            failure: const UnexpectedResponseFailure(
              message: 'fake',
              statusCode: 500,
            ),
            provider: UsageProvider.claude,
            retryAt: null,
            withData: "Couldn't read usage (HTTP 500)",
            withoutData: "Couldn't read usage (HTTP 500)",
            icon: Icons.error_outline,
          ),
        ];

    for (final testCase in cases) {
      final name =
          '${testCase.failure.runtimeType} for ${testCase.provider.name}';

      testWidgets('should show "${testCase.withData}" over faded data for '
          '$name', (tester) async {
        // Arrange & Act
        await pumpSection(
          tester,
          ProviderUsageState(
            usage: usage,
            failure: testCase.failure,
            lastAttemptAt: now,
            lastSuccessAt: now.subtract(const Duration(minutes: 10)),
            retryAt: testCase.retryAt,
          ),
          provider: testCase.provider,
        );

        // Assert
        expect(find.text(testCase.withData), findsOneWidget);
        expect(find.byIcon(testCase.icon), findsOneWidget);
        expect(windowRowFinder, findsNWidgets(2));
        expect(windowsOpacity(tester), ProviderSection.staleOpacity);
        expect(skeletonFinder, findsNothing);
      });

      testWidgets('should show "${testCase.withoutData}" without data for '
          '$name', (tester) async {
        // Arrange & Act
        await pumpSection(
          tester,
          ProviderUsageState(
            failure: testCase.failure,
            lastAttemptAt: now,
            retryAt: testCase.retryAt,
          ),
          provider: testCase.provider,
        );

        // Assert
        expect(find.text(testCase.withoutData), findsOneWidget);
        expect(windowRowFinder, findsNothing);
        expect(skeletonFinder, findsNothing);
      });
    }

    testWidgets('should tint only unexpected failures with the warning color', (
      tester,
    ) async {
      // Arrange & Act
      await pumpSection(
        tester,
        ProviderUsageState(
          failure: const UnexpectedResponseFailure(message: 'fake'),
          lastAttemptAt: now,
        ),
      );

      // Assert
      final icon = tester.widget<Icon>(find.byIcon(Icons.error_outline));
      expect(icon.color, UsageColors.light.warning);
    });

    testWidgets('should keep a login problem calm, not in an error color', (
      tester,
    ) async {
      // Arrange & Act
      await pumpSection(
        tester,
        ProviderUsageState(
          failure: const LoginExpiredFailure(),
          lastAttemptAt: now,
        ),
      );

      // Assert
      final icon = tester.widget<Icon>(find.byIcon(Icons.key_outlined));
      final context = tester.element(find.byType(ProviderSection));
      expect(icon.color, Theme.of(context).colorScheme.onSurfaceVariant);
    });
  });
}
