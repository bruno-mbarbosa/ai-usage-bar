import 'dart:async';

import 'package:ai_usage_bar/domain/models/usage_failure.dart';
import 'package:ai_usage_bar/domain/models/usage_provider.dart';
import 'package:ai_usage_bar/ui/core/components/menu_row.dart';
import 'package:ai_usage_bar/ui/core/components/size_reporter.dart';
import 'package:ai_usage_bar/ui/core/components/toolbar_button.dart';
import 'package:ai_usage_bar/ui/core/theme/app_spacing.dart';
import 'package:ai_usage_bar/ui/usage/bloc/usage_cubit.dart';
import 'package:ai_usage_bar/ui/usage/bloc/usage_state.dart';
import 'package:ai_usage_bar/ui/usage/launch_at_login/bloc/launch_at_login_cubit.dart';
import 'package:ai_usage_bar/ui/usage/launch_at_login/bloc/launch_at_login_state.dart';
import 'package:ai_usage_bar/ui/usage/pages/usage_page.dart';
import 'package:ai_usage_bar/ui/usage/widgets/card_footer.dart';
import 'package:ai_usage_bar/ui/usage/widgets/provider_section.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/launch_at_login_mocks.dart';
import '../../../helpers/pump_themed.dart';
import '../../../helpers/usage_fixtures.dart';
import '../../../helpers/usage_mocks.dart';

void main() {
  const quitLabel = 'Quit AI Usage Bar';
  const openAtLoginLabel = 'Open at Login';

  final now = fixedNow;
  final loadedState = UsageState(
    providers: {
      UsageProvider.claude: ProviderUsageState(
        usage: buildUsage(fetchedAt: now),
        lastSuccessAt: now,
      ),
      UsageProvider.chatGpt: ProviderUsageState(
        usage: buildUsage(provider: UsageProvider.chatGpt, fetchedAt: now),
        lastSuccessAt: now,
      ),
    },
    now: now,
  );

  late MockUsageCubit cubit;
  late MockLaunchAtLoginCubit launchAtLoginCubit;

  setUp(() {
    cubit = MockUsageCubit();
    launchAtLoginCubit = MockLaunchAtLoginCubit();
    when(() => cubit.state).thenReturn(loadedState);
    when(() => cubit.refresh()).thenAnswer((_) async {});
    when(
      () => launchAtLoginCubit.state,
    ).thenReturn(const LaunchAtLoginState(status: enabledStatus));
  });

  Future<void> pumpPage(
    WidgetTester tester, {
    ThemeMode themeMode = ThemeMode.light,
  }) {
    return pumpThemed(
      tester,
      MultiBlocProvider(
        providers: [
          BlocProvider<UsageCubit>.value(value: cubit),
          BlocProvider<LaunchAtLoginCubit>.value(value: launchAtLoginCubit),
        ],
        child: const UsagePage(),
      ),
      themeMode: themeMode,
    );
  }

  double reportedContentHeight(WidgetTester tester) {
    return tester.getSize(find.byType(SizeReporter)).height;
  }

  group('UsagePage layout', () {
    for (final themeMode in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('should show the header, both providers in order and the '
          'footer in ${themeMode.name} mode', (tester) async {
        // Arrange & Act
        await pumpPage(tester, themeMode: themeMode);

        // Assert
        expect(find.text('AI usage'), findsOneWidget);
        expect(find.byTooltip('Refresh'), findsOneWidget);
        expect(find.byIcon(Icons.refresh_rounded), findsOneWidget);
        expect(find.byType(CardFooter), findsOneWidget);
        expect(find.text(quitLabel), findsOneWidget);
        expect(find.text(openAtLoginLabel), findsOneWidget);
        final sections = tester
            .widgetList<ProviderSection>(find.byType(ProviderSection))
            .map((section) => section.provider);
        expect(sections, [UsageProvider.claude, UsageProvider.chatGpt]);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('should line the footer labels up with the card content and '
        'extend the row highlight past them', (tester) async {
      // Arrange & Act
      await pumpPage(tester);

      // Assert
      final contentLeft = tester.getTopLeft(find.text('AI usage')).dx;
      final contentRight = tester.getTopRight(find.byType(ToolbarButton)).dx;
      expect(contentLeft, AppSpacing.lg);
      expect(contentRight, popoverTestSize.width - AppSpacing.lg);
      for (final label in [openAtLoginLabel, quitLabel]) {
        expect(tester.getTopLeft(find.text(label)).dx, contentLeft);
      }
      for (final row in [find.byType(MenuToggleRow), find.byType(MenuRow)]) {
        expect(tester.getTopLeft(row).dx, contentLeft - MenuRow.labelInset);
        expect(tester.getTopRight(row).dx, contentRight + MenuRow.labelInset);
      }
    });

    testWidgets('should show no ink ripple anywhere on the card', (
      tester,
    ) async {
      // Arrange & Act
      await pumpPage(tester);

      // Assert
      expect(
        find.descendant(
          of: find.byType(UsagePage),
          matching: find.byWidgetPredicate((widget) => widget is InkResponse),
        ),
        findsNothing,
      );
    });

    testWidgets('should show loading skeletons before any data', (
      tester,
    ) async {
      // Arrange
      when(() => cubit.state).thenReturn(UsageState.initial(now: now));

      // Act
      await pumpPage(tester);

      // Assert
      expect(find.text('Claude'), findsOneWidget);
      expect(find.text('ChatGPT'), findsOneWidget);
      expect(find.textContaining('Updated'), findsNothing);
    });
  });

  group('UsagePage actions', () {
    testWidgets('should refresh through the cubit', (tester) async {
      // Arrange
      await pumpPage(tester);

      // Act
      await tester.tap(find.byTooltip('Refresh'));
      await tester.pump();

      // Assert
      verify(() => cubit.refresh()).called(1);
    });

    testWidgets('should show progress and ignore taps while refreshing', (
      tester,
    ) async {
      // Arrange
      when(() => cubit.state).thenReturn(
        loadedState.withProvider(
          UsageProvider.claude,
          loadedState.of(UsageProvider.claude).fetchingAt(now),
          now: now,
        ),
      );
      await pumpPage(tester);

      // Act
      await tester.tap(find.byTooltip('Refresh'));
      await tester.pump();

      // Assert
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byIcon(Icons.refresh_rounded), findsNothing);
      verifyNever(() => cubit.refresh());
    });

    testWidgets('should quit through the cubit', (tester) async {
      // Arrange
      await pumpPage(tester);

      // Act
      await tester.tap(find.text(quitLabel));
      await tester.pump();

      // Assert
      verify(() => cubit.quit()).called(1);
    });
  });

  group('UsagePage popover height', () {
    testWidgets('should report the laid-out content height', (tester) async {
      // Arrange & Act
      await pumpPage(tester);

      // Assert
      final captured = verify(
        () => cubit.updatePopoverHeight(captureAny()),
      ).captured;
      expect(captured, [reportedContentHeight(tester)]);
      expect(captured.single as double, lessThan(popoverTestSize.height));
    });

    testWidgets('should report a new height when the content grows', (
      tester,
    ) async {
      // Arrange
      final states = StreamController<UsageState>();
      addTearDown(states.close);
      whenListen(cubit, states.stream, initialState: loadedState);
      await pumpPage(tester);
      final firstHeight = reportedContentHeight(tester);

      // Act
      states.add(
        loadedState.withProvider(
          UsageProvider.claude,
          loadedState
              .of(UsageProvider.claude)
              .failed(const UnexpectedResponseFailure(message: 'fake')),
          now: now,
        ),
      );
      await tester.pump();
      await tester.pump();

      // Assert
      final secondHeight = reportedContentHeight(tester);
      expect(secondHeight, greaterThan(firstHeight));
      final captured = verify(
        () => cubit.updatePopoverHeight(captureAny()),
      ).captured;
      expect(captured, [firstHeight, secondHeight]);
    });
  });
}
