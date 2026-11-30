import 'dart:async';

import 'package:ai_usage_bar/app/binding/popover_frame_gate.dart';
import 'package:ai_usage_bar/data/services/status_bar/status_bar_service.dart';
import 'package:ai_usage_bar/domain/models/usage_failure.dart';
import 'package:ai_usage_bar/domain/models/usage_provider.dart';
import 'package:ai_usage_bar/ui/core/components/size_reporter.dart';
import 'package:ai_usage_bar/ui/usage/bloc/usage_cubit.dart';
import 'package:ai_usage_bar/ui/usage/bloc/usage_state.dart';
import 'package:ai_usage_bar/ui/usage/launch_at_login/bloc/launch_at_login_cubit.dart';
import 'package:ai_usage_bar/ui/usage/launch_at_login/bloc/launch_at_login_state.dart';
import 'package:ai_usage_bar/ui/usage/pages/usage_page.dart';
import 'package:ai_usage_bar/ui/usage/widgets/provider_section.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/launch_at_login_mocks.dart';
import '../../helpers/pump_themed.dart';
import '../../helpers/rebuild_counter.dart';
import '../../helpers/usage_fixtures.dart';
import '../../helpers/usage_mocks.dart';
import '../../helpers/view_visibility_test_binding.dart';

void main() {
  final binding = ViewVisibilityTestBinding();
  final now = fixedNow;

  UsageState stateWithClaudePercent(double usedPercent) {
    return UsageState(
      providers: {
        UsageProvider.claude: ProviderUsageState(
          usage: buildUsage(
            windows: [buildWindow(usedPercent: usedPercent)],
            fetchedAt: now,
          ),
          lastSuccessAt: now,
        ),
        UsageProvider.chatGpt: ProviderUsageState(
          usage: buildUsage(provider: UsageProvider.chatGpt, fetchedAt: now),
          lastSuccessAt: now,
        ),
      },
      now: now,
    );
  }

  final loadedState = stateWithClaudePercent(32);

  late MockStatusBarService statusBarService;
  late StreamController<StatusBarEvent> events;
  late PopoverFrameGate gate;

  setUp(() {
    statusBarService = MockStatusBarService();
    events = StreamController<StatusBarEvent>.broadcast();
    when(() => statusBarService.events).thenAnswer((_) => events.stream);
    gate = PopoverFrameGate(
      statusBarService: statusBarService,
      binding: binding,
    );
  });

  tearDown(() async {
    gate.dispose();
    await events.close();
  });

  Future<void> send(WidgetTester tester, StatusBarEvent event) async {
    events.add(event);
    await tester.idle();
  }

  group('PopoverFrameGate visibility', () {
    testWidgets('should hide the view when started', (tester) async {
      // Act
      gate.start();

      // Assert
      expect(binding.isViewVisible, isFalse);
    });

    final cases = [
      (
        event: StatusBarEvent.popoverWillShow,
        wasVisible: false,
        isVisible: true,
      ),
      (event: StatusBarEvent.popoverShown, wasVisible: false, isVisible: true),
      (event: StatusBarEvent.popoverClosed, wasVisible: true, isVisible: false),
      (
        event: StatusBarEvent.systemDidWake,
        wasVisible: false,
        isVisible: false,
      ),
      (event: StatusBarEvent.systemDidWake, wasVisible: true, isVisible: true),
    ];

    for (final testCase in cases) {
      testWidgets('should ${testCase.isVisible ? 'show' : 'hide'} the view on '
          '${testCase.event.name} when it was '
          '${testCase.wasVisible ? 'visible' : 'hidden'}', (tester) async {
        // Arrange
        gate.start();
        binding.isViewVisible = testCase.wasVisible;

        // Act
        await send(tester, testCase.event);

        // Assert
        expect(binding.isViewVisible, testCase.isVisible);
      });
    }

    testWidgets('should ignore events after dispose', (tester) async {
      // Arrange
      gate.start();

      // Act
      gate.dispose();
      await send(tester, StatusBarEvent.popoverWillShow);

      // Assert
      expect(binding.isViewVisible, isFalse);
    });
  });

  group('PopoverFrameGate card rendering', () {
    late MockUsageCubit usageCubit;
    late MockLaunchAtLoginCubit launchAtLoginCubit;
    late StreamController<UsageState> states;

    setUp(() {
      usageCubit = MockUsageCubit();
      launchAtLoginCubit = MockLaunchAtLoginCubit();
      states = StreamController<UsageState>();
      when(
        () => launchAtLoginCubit.state,
      ).thenReturn(const LaunchAtLoginState(status: enabledStatus));
    });

    tearDown(() async {
      await states.close();
    });

    Future<void> pumpCard(
      WidgetTester tester, {
      required UsageState initialState,
    }) {
      whenListen(usageCubit, states.stream, initialState: initialState);
      return pumpThemed(
        tester,
        MultiBlocProvider(
          providers: [
            BlocProvider<UsageCubit>.value(value: usageCubit),
            BlocProvider<LaunchAtLoginCubit>.value(value: launchAtLoginCubit),
          ],
          child: const UsagePage(),
        ),
      );
    }

    Future<void> pumpClosedCard(WidgetTester tester) async {
      await pumpCard(tester, initialState: loadedState);
      gate.start();
      await tester.pump();
    }

    Future<void> emit(WidgetTester tester, List<UsageState> next) async {
      next.forEach(states.add);
      await tester.idle();
      await tester.pump();
    }

    double contentHeight(WidgetTester tester) {
      return tester.getSize(find.byType(SizeReporter)).height;
    }

    testWidgets(
      'should not rebuild the card for state changes while the popover is '
      'closed',
      (tester) async {
        // Arrange
        await pumpClosedCard(tester);

        // Act
        final rebuilds = await countRebuilds<ProviderSection>(
          () => emit(tester, [
            stateWithClaudePercent(60),
            stateWithClaudePercent(70),
          ]),
        );

        // Assert
        expect(rebuilds, 0);
        expect(binding.hasScheduledFrame, isFalse);
        expect(find.text('32% used'), findsNWidgets(2));
      },
    );

    testWidgets(
      'should build the card once with the latest state on the first frame '
      'after popoverWillShow',
      (tester) async {
        // Arrange
        await pumpClosedCard(tester);
        await emit(tester, [
          stateWithClaudePercent(60),
          stateWithClaudePercent(70),
        ]);

        // Act
        await send(tester, StatusBarEvent.popoverWillShow);
        final rebuilds = await countRebuilds<ProviderSection>(tester.pump);

        // Assert
        expect(rebuilds, UsageProvider.values.length);
        expect(find.text('70% used'), findsOneWidget);
        expect(find.text('60% used'), findsNothing);
      },
    );

    testWidgets(
      'should report the new content height on the first frame after show '
      'when the content grew while closed',
      (tester) async {
        // Arrange
        await pumpClosedCard(tester);
        final closedHeight = contentHeight(tester);
        clearInteractions(usageCubit);
        await emit(tester, [
          loadedState.withProvider(
            UsageProvider.claude,
            loadedState
                .of(UsageProvider.claude)
                .failed(const UnexpectedResponseFailure(message: 'fake')),
            now: now,
          ),
        ]);

        // Act
        await send(tester, StatusBarEvent.popoverWillShow);
        await tester.pump();

        // Assert
        final shownHeight = contentHeight(tester);
        expect(shownHeight, greaterThan(closedHeight));
        final captured = verify(
          () => usageCubit.updatePopoverHeight(captureAny()),
        ).captured;
        expect(captured, [shownHeight]);
      },
    );

    testWidgets(
      'should keep the refresh spinner from scheduling frames while the '
      'popover is closed',
      (tester) async {
        // Arrange
        await pumpCard(
          tester,
          initialState: loadedState.withProvider(
            UsageProvider.claude,
            loadedState.of(UsageProvider.claude).fetchingAt(now),
            now: now,
          ),
        );
        gate.start();

        // Act
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        // Assert
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(binding.transientCallbackCount, greaterThan(0));
        expect(binding.hasScheduledFrame, isFalse);
      },
    );

    testWidgets('should animate the refresh spinner again once the popover '
        'is about to show', (tester) async {
      // Arrange
      await pumpCard(
        tester,
        initialState: loadedState.withProvider(
          UsageProvider.claude,
          loadedState.of(UsageProvider.claude).fetchingAt(now),
          now: now,
        ),
      );
      gate.start();
      await tester.pump();

      // Act
      await send(tester, StatusBarEvent.popoverWillShow);
      await tester.pump(const Duration(milliseconds: 16));

      // Assert
      expect(binding.hasScheduledFrame, isTrue);
    });
  });
}
