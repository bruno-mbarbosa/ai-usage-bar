import 'package:ai_usage_bar/ui/core/components/menu_separator.dart';
import 'package:ai_usage_bar/ui/core/theme/app_theme.dart';
import 'package:ai_usage_bar/ui/core/theme/usage_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const width = 100.0;
  const height = 24.0;
  final separator = find.byType(MenuSeparator);

  Future<void> pumpSeparator(
    WidgetTester tester, {
    double devicePixelRatio = 1,
    double top = 0,
    ThemeMode themeMode = ThemeMode.light,
  }) async {
    tester.view.devicePixelRatio = devicePixelRatio;
    tester.view.physicalSize = const Size(200, 200) * devicePixelRatio;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeMode,
        home: Align(
          alignment: Alignment.topLeft,
          child: Padding(
            padding: EdgeInsets.only(top: top),
            child: const SizedBox(
              width: width,
              child: MenuSeparator(height: height),
            ),
          ),
        ),
      ),
    );
  }

  group('MenuSeparator', () {
    testWidgets('should take the full width and the given height', (
      tester,
    ) async {
      // Arrange & Act
      await pumpSeparator(tester);

      // Assert
      expect(tester.getSize(separator), const Size(width, height));
    });

    final snapCases = [
      (
        description: 'one pixel on a whole row at 1x',
        devicePixelRatio: 1.0,
        top: 10.5,
        line: const Rect.fromLTWH(0, 11.5, width, 1),
      ),
      (
        description: 'one pixel on a whole row at 2x',
        devicePixelRatio: 2.0,
        top: 10.25,
        line: const Rect.fromLTWH(0, 11.75, width, 0.5),
      ),
      (
        description: 'one pixel in the middle when already on a row at 1x',
        devicePixelRatio: 1.0,
        top: 10.0,
        line: const Rect.fromLTWH(0, 12, width, 1),
      ),
    ];

    for (final testCase in snapCases) {
      testWidgets('should draw ${testCase.description}', (tester) async {
        // Arrange & Act
        await pumpSeparator(
          tester,
          devicePixelRatio: testCase.devicePixelRatio,
          top: testCase.top,
        );

        // Assert
        expect(
          tester.renderObject(separator),
          paints..rect(rect: testCase.line),
        );
      });
    }

    final colorCases = [
      (themeMode: ThemeMode.light, color: UsageColors.light.separator),
      (themeMode: ThemeMode.dark, color: UsageColors.dark.separator),
    ];

    for (final testCase in colorCases) {
      testWidgets('should use the separator color in '
          '${testCase.themeMode.name} mode', (tester) async {
        // Arrange & Act
        await pumpSeparator(tester, themeMode: testCase.themeMode);
        await tester.pumpAndSettle();

        // Assert
        expect(
          tester.renderObject(separator),
          paints..rect(color: testCase.color),
        );
      });
    }
  });
}
