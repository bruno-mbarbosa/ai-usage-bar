import 'package:ai_usage_bar/app/app.dart';
import 'package:ai_usage_bar/data/services/status_bar/status_bar_service.dart';
import 'package:ai_usage_bar/ui/usage/pages/usage_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockStatusBarService extends Mock implements StatusBarService {}

void main() {
  group('AiUsageBarApp', () {
    testWidgets('should show the usage page without a debug banner', (
      tester,
    ) async {
      // Arrange & Act
      await tester.pumpWidget(
        AiUsageBarApp(statusBarService: MockStatusBarService()),
      );

      // Assert
      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.debugShowCheckedModeBanner, isFalse);
      expect(app.themeMode, ThemeMode.system);
      expect(find.byType(UsagePage), findsOneWidget);
    });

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
          await tester.pumpWidget(
            AiUsageBarApp(statusBarService: MockStatusBarService()),
          );

          // Assert
          final pageContext = tester.element(find.byType(UsagePage));
          expect(Theme.of(pageContext).brightness, brightness);
        },
      );
    }
  });
}
