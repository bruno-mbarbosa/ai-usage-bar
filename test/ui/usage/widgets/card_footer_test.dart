import 'package:ai_usage_bar/domain/models/launch_at_login_status.dart';
import 'package:ai_usage_bar/ui/core/components/app_switch.dart';
import 'package:ai_usage_bar/ui/core/components/menu_row.dart';
import 'package:ai_usage_bar/ui/usage/bloc/usage_cubit.dart';
import 'package:ai_usage_bar/ui/usage/bloc/usage_state.dart';
import 'package:ai_usage_bar/ui/usage/launch_at_login/bloc/launch_at_login_cubit.dart';
import 'package:ai_usage_bar/ui/usage/launch_at_login/bloc/launch_at_login_state.dart';
import 'package:ai_usage_bar/ui/usage/widgets/card_footer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/launch_at_login_mocks.dart';
import '../../../helpers/pump_themed.dart';
import '../../../helpers/usage_fixtures.dart';
import '../../../helpers/usage_mocks.dart';

void main() {
  const switchLabel = 'Open at Login';
  const quitLabel = 'Quit AI Usage Bar';
  const quitShortcut = '⌘Q';
  const approvalHint = 'Approve in System Settings → Login Items';
  const openLoginItems = 'Open Login Items';

  late MockUsageCubit usageCubit;
  late MockLaunchAtLoginCubit launchAtLoginCubit;

  setUp(() {
    usageCubit = MockUsageCubit();
    launchAtLoginCubit = MockLaunchAtLoginCubit();
    when(() => usageCubit.state).thenReturn(UsageState.initial(now: fixedNow));
    when(
      () => launchAtLoginCubit.setEnabled(enabled: any(named: 'enabled')),
    ).thenAnswer((_) async {});
    when(
      () => launchAtLoginCubit.openLoginItemsSettings(),
    ).thenAnswer((_) async {});
  });

  Future<void> pumpFooter(
    WidgetTester tester,
    LaunchAtLoginState state, {
    ThemeMode themeMode = ThemeMode.light,
  }) {
    when(() => launchAtLoginCubit.state).thenReturn(state);
    return pumpThemed(
      tester,
      MultiBlocProvider(
        providers: [
          BlocProvider<UsageCubit>.value(value: usageCubit),
          BlocProvider<LaunchAtLoginCubit>.value(value: launchAtLoginCubit),
        ],
        child: const CardFooter(),
      ),
      themeMode: themeMode,
    );
  }

  AppSwitch findSwitch(WidgetTester tester) {
    return tester.widget<AppSwitch>(find.byType(AppSwitch));
  }

  group('CardFooter launch at login switch', () {
    final hiddenCases = <({String description, LaunchAtLoginState state})>[
      (
        description: 'before the status is known',
        state: const LaunchAtLoginState(),
      ),
      (
        description: 'when unsupported',
        state: const LaunchAtLoginState(status: unsupportedStatus),
      ),
    ];

    for (final testCase in hiddenCases) {
      testWidgets('should hide the switch ${testCase.description} and keep '
          'Quit', (tester) async {
        // Arrange & Act
        await pumpFooter(tester, testCase.state);

        // Assert
        expect(find.byType(AppSwitch), findsNothing);
        expect(find.text(switchLabel), findsNothing);
        expect(find.text(approvalHint), findsNothing);
        expect(find.text(quitLabel), findsOneWidget);
      });
    }

    final shownCases =
        <
          ({
            String description,
            LaunchAtLoginStatus status,
            bool isOn,
            bool showsHint,
          })
        >[
          (
            description: 'off when not registered',
            status: disabledStatus,
            isOn: false,
            showsHint: false,
          ),
          (
            description: 'on when enabled',
            status: enabledStatus,
            isOn: true,
            showsHint: false,
          ),
          (
            description: 'on with the approval hint when waiting for approval',
            status: approvalStatus,
            isOn: true,
            showsHint: true,
          ),
        ];

    for (final themeMode in [ThemeMode.light, ThemeMode.dark]) {
      for (final testCase in shownCases) {
        testWidgets('should show the switch ${testCase.description} in '
            '${themeMode.name} mode', (tester) async {
          // Arrange & Act
          await pumpFooter(
            tester,
            LaunchAtLoginState(status: testCase.status),
            themeMode: themeMode,
          );

          // Assert
          expect(
            tester.getTopLeft(find.text(switchLabel)).dy,
            lessThan(tester.getTopLeft(find.text(quitLabel)).dy),
          );
          expect(findSwitch(tester).value, testCase.isOn);
          expect(findSwitch(tester).onChanged, isNotNull);
          expect(
            find.text(approvalHint),
            testCase.showsHint ? findsOneWidget : findsNothing,
          );
          expect(
            find.text(openLoginItems),
            testCase.showsHint ? findsOneWidget : findsNothing,
          );
          expect(tester.takeException(), isNull);
        });
      }
    }

    final toggleCases = <({LaunchAtLoginStatus status, bool enabled})>[
      (status: disabledStatus, enabled: true),
      (status: enabledStatus, enabled: false),
      (status: approvalStatus, enabled: false),
    ];

    for (final testCase in toggleCases) {
      for (final target in [
        (name: 'switch', finder: find.byType(AppSwitch)),
        (name: 'label', finder: find.text(switchLabel)),
      ]) {
        testWidgets(
          'should ask the cubit to set enabled ${testCase.enabled} when the '
          '${target.name} is tapped',
          (tester) async {
            // Arrange
            await pumpFooter(
              tester,
              LaunchAtLoginState(status: testCase.status),
            );

            // Act
            await tester.tap(target.finder);
            await tester.pump();

            // Assert
            verify(
              () => launchAtLoginCubit.setEnabled(enabled: testCase.enabled),
            ).called(1);
          },
        );
      }
    }

    testWidgets('should disable the switch while an update is in flight', (
      tester,
    ) async {
      // Arrange
      await pumpFooter(
        tester,
        const LaunchAtLoginState(status: disabledStatus, isUpdating: true),
      );

      // Act
      await tester.tap(find.byType(AppSwitch));
      await tester.tap(find.text(switchLabel));
      await tester.pump();

      // Assert
      expect(findSwitch(tester).onChanged, isNull);
      verifyNever(
        () => launchAtLoginCubit.setEnabled(enabled: any(named: 'enabled')),
      );
    });
  });

  group('CardFooter approval hint', () {
    testWidgets('should open the Login Items settings through the cubit', (
      tester,
    ) async {
      // Arrange
      await pumpFooter(
        tester,
        const LaunchAtLoginState(status: approvalStatus),
      );

      // Act
      await tester.tap(find.text(openLoginItems));
      await tester.pump();

      // Assert
      verify(() => launchAtLoginCubit.openLoginItemsSettings()).called(1);
    });
  });

  group('CardFooter failures', () {
    final cases = <({LaunchAtLoginFailure failure, String message})>[
      (
        failure: LaunchAtLoginFailure.update,
        message: "Couldn't change Open at Login.",
      ),
      (
        failure: LaunchAtLoginFailure.openSettings,
        message: "Couldn't open System Settings.",
      ),
    ];

    for (final testCase in cases) {
      testWidgets('should show the ${testCase.failure.name} failure', (
        tester,
      ) async {
        // Arrange & Act
        await pumpFooter(
          tester,
          LaunchAtLoginState(status: disabledStatus, failure: testCase.failure),
        );

        // Assert
        expect(find.text(testCase.message), findsOneWidget);
        expect(find.byIcon(Icons.error_outline), findsOneWidget);
      });
    }

    testWidgets('should show no failure message without a failure', (
      tester,
    ) async {
      // Arrange & Act
      await pumpFooter(tester, const LaunchAtLoginState(status: enabledStatus));

      // Assert
      expect(find.byIcon(Icons.error_outline), findsNothing);
    });
  });

  group('CardFooter quit', () {
    testWidgets('should quit through the usage cubit', (tester) async {
      // Arrange
      await pumpFooter(tester, const LaunchAtLoginState(status: enabledStatus));

      // Act
      await tester.tap(find.text(quitLabel));
      await tester.pump();

      // Assert
      verify(() => usageCubit.quit()).called(1);
    });

    testWidgets('should show the quit shortcut on the right of the row', (
      tester,
    ) async {
      // Arrange & Act
      await pumpFooter(tester, const LaunchAtLoginState(status: enabledStatus));

      // Assert
      expect(
        tester.getTopLeft(find.text(quitShortcut)).dx,
        greaterThan(tester.getTopRight(find.text(quitLabel)).dx),
      );
    });
  });

  group('CardFooter semantics', () {
    for (final isOn in [false, true]) {
      testWidgets('should announce Open at Login as a toggle that is '
          '${isOn ? 'on' : 'off'} and Quit as a button', (tester) async {
        // Arrange & Act
        await pumpFooter(
          tester,
          LaunchAtLoginState(status: isOn ? enabledStatus : disabledStatus),
        );

        // Assert
        expect(
          tester.getSemantics(find.byType(MenuToggleRow)),
          isSemantics(
            label: switchLabel,
            hasToggledState: true,
            isToggled: isOn,
            isEnabled: true,
            hasTapAction: true,
          ),
        );
        expect(
          tester.getSemantics(find.byType(MenuRow)),
          isSemantics(
            label: quitLabel,
            isButton: true,
            isEnabled: true,
            hasTapAction: true,
          ),
        );
      });
    }
  });

  group('CardFooter ripples', () {
    testWidgets('should show no ink ripple on any footer control', (
      tester,
    ) async {
      // Arrange & Act
      await pumpFooter(
        tester,
        const LaunchAtLoginState(status: approvalStatus),
      );

      // Assert
      final inkResponses = tester.widgetList<InkResponse>(
        find.descendant(
          of: find.byType(CardFooter),
          matching: find.byWidgetPredicate((widget) => widget is InkResponse),
        ),
      );
      expect(inkResponses, hasLength(1));
      expect(inkResponses.single.splashFactory, NoSplash.splashFactory);
    });
  });
}
