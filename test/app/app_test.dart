import 'package:ai_usage_bar/app/app.dart';
import 'package:ai_usage_bar/ui/usage/bloc/usage_cubit.dart';
import 'package:ai_usage_bar/ui/usage/bloc/usage_state.dart';
import 'package:ai_usage_bar/ui/usage/pages/usage_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/usage_fixtures.dart';
import '../helpers/usage_mocks.dart';

void main() {
  late MockUsageCubit usageCubit;

  setUp(() {
    usageCubit = MockUsageCubit();
    when(() => usageCubit.state).thenReturn(UsageState.initial(now: fixedNow));
  });

  group('AiUsageBarApp', () {
    testWidgets(
      'should show the usage page with the given cubit and no debug banner',
      (tester) async {
        // Arrange & Act
        await tester.pumpWidget(AiUsageBarApp(usageCubit: usageCubit));

        // Assert
        final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
        expect(app.debugShowCheckedModeBanner, isFalse);
        expect(app.themeMode, ThemeMode.system);
        expect(find.byType(UsagePage), findsOneWidget);
        final pageContext = tester.element(find.byType(UsagePage));
        expect(pageContext.read<UsageCubit>(), same(usageCubit));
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
          await tester.pumpWidget(AiUsageBarApp(usageCubit: usageCubit));

          // Assert
          final pageContext = tester.element(find.byType(UsagePage));
          expect(Theme.of(pageContext).brightness, brightness);
        },
      );
    }
  });
}
