import 'package:ai_usage_bar/app/app.dart';
import 'package:ai_usage_bar/ui/usage/bloc/usage_cubit.dart';
import 'package:ai_usage_bar/ui/usage/bloc/usage_state.dart';
import 'package:ai_usage_bar/ui/usage/launch_at_login/bloc/launch_at_login_cubit.dart';
import 'package:ai_usage_bar/ui/usage/launch_at_login/bloc/launch_at_login_state.dart';
import 'package:ai_usage_bar/ui/usage/pages/usage_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/launch_at_login_mocks.dart';
import '../helpers/usage_fixtures.dart';
import '../helpers/usage_mocks.dart';

void main() {
  late MockUsageCubit usageCubit;
  late MockLaunchAtLoginCubit launchAtLoginCubit;

  setUp(() {
    usageCubit = MockUsageCubit();
    launchAtLoginCubit = MockLaunchAtLoginCubit();
    when(() => usageCubit.state).thenReturn(UsageState.initial(now: fixedNow));
    when(() => launchAtLoginCubit.state).thenReturn(const LaunchAtLoginState());
  });

  Widget buildApp() {
    return AiUsageBarApp(
      usageCubit: usageCubit,
      launchAtLoginCubit: launchAtLoginCubit,
    );
  }

  group('AiUsageBarApp', () {
    testWidgets(
      'should show the usage page with the given cubits and no debug banner',
      (tester) async {
        // Arrange & Act
        await tester.pumpWidget(buildApp());

        // Assert
        final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
        expect(app.debugShowCheckedModeBanner, isFalse);
        expect(app.themeMode, ThemeMode.system);
        expect(find.byType(UsagePage), findsOneWidget);
        final pageContext = tester.element(find.byType(UsagePage));
        expect(pageContext.read<UsageCubit>(), same(usageCubit));
        expect(
          pageContext.read<LaunchAtLoginCubit>(),
          same(launchAtLoginCubit),
        );
      },
    );

    for (final brightness in Brightness.values) {
      testWidgets(
        'should use the ${brightness.name} theme when the system is ${brightness.name}',
        (tester) async {
          // Arrange
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(
            tester.platformDispatcher.clearPlatformBrightnessTestValue,
          );

          // Act
          await tester.pumpWidget(buildApp());

          // Assert
          final pageContext = tester.element(find.byType(UsagePage));
          expect(Theme.of(pageContext).brightness, brightness);
        },
      );
    }
  });
}
