import 'package:ai_usage_bar/ui/core/components/highlight_pressable.dart';
import 'package:ai_usage_bar/ui/core/theme/app_opacity.dart';
import 'package:ai_usage_bar/ui/core/theme/app_radius.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/highlight_color.dart';
import '../../../helpers/mouse_gestures.dart';
import '../../../helpers/pump_themed.dart';

void main() {
  final pressable = find.byType(HighlightPressable);

  late int pressCount;

  setUp(() {
    pressCount = 0;
  });

  Future<void> pumpPressable(
    WidgetTester tester, {
    bool isEnabled = true,
    ThemeMode themeMode = ThemeMode.light,
  }) {
    return pumpThemed(
      tester,
      Center(
        child: HighlightPressable(
          onPressed: isEnabled ? () => pressCount++ : null,
          child: const SizedBox(width: 120, height: 24),
        ),
      ),
      themeMode: themeMode,
    );
  }

  group('HighlightPressable presses', () {
    final cases = <({String description, bool isEnabled, int presses})>[
      (description: 'call onPressed', isEnabled: true, presses: 1),
      (
        description: 'ignore the click when disabled',
        isEnabled: false,
        presses: 0,
      ),
    ];

    for (final testCase in cases) {
      testWidgets('should ${testCase.description}', (tester) async {
        // Arrange
        await pumpPressable(tester, isEnabled: testCase.isEnabled);

        // Act
        await tester.tap(pressable);
        await tester.pump();

        // Assert
        expect(pressCount, testCase.presses);
      });
    }

    testWidgets('should show the hover highlight and call onPressed with '
        'Space when focused with the keyboard', (tester) async {
      // Arrange
      await pumpPressable(tester);

      // Act
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final focusedColor = highlightColorOf(tester, pressable);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();

      // Assert
      expect(
        focusedColor,
        onSurfaceWithAlpha(tester, pressable, alpha: AppOpacity.hover),
      );
      expect(pressCount, 1);
    });
  });

  group('HighlightPressable highlight', () {
    final cases =
        <
          ({
            String description,
            bool isEnabled,
            ThemeMode themeMode,
            Future<void> Function(WidgetTester tester) interact,
            double? alpha,
          })
        >[
          (
            description: 'show no highlight at rest',
            isEnabled: true,
            themeMode: ThemeMode.light,
            interact: (_) async {},
            alpha: null,
          ),
          (
            description: 'show the hover highlight on hover in light mode',
            isEnabled: true,
            themeMode: ThemeMode.light,
            interact: (tester) => hoverOver(tester, pressable),
            alpha: AppOpacity.hover,
          ),
          (
            description: 'show the hover highlight on hover in dark mode',
            isEnabled: true,
            themeMode: ThemeMode.dark,
            interact: (tester) => hoverOver(tester, pressable),
            alpha: AppOpacity.hover,
          ),
          (
            description: 'show the stronger pressed highlight while pressed',
            isEnabled: true,
            themeMode: ThemeMode.light,
            interact: (tester) => pressDown(tester, pressable),
            alpha: AppOpacity.pressed,
          ),
          (
            description: 'show no highlight on hover when disabled',
            isEnabled: false,
            themeMode: ThemeMode.light,
            interact: (tester) => hoverOver(tester, pressable),
            alpha: null,
          ),
          (
            description: 'show no highlight while pressed when disabled',
            isEnabled: false,
            themeMode: ThemeMode.light,
            interact: (tester) => pressDown(tester, pressable),
            alpha: null,
          ),
        ];

    for (final testCase in cases) {
      testWidgets('should ${testCase.description}', (tester) async {
        // Arrange
        await pumpPressable(
          tester,
          isEnabled: testCase.isEnabled,
          themeMode: testCase.themeMode,
        );

        // Act
        await testCase.interact(tester);

        // Assert
        final alpha = testCase.alpha;
        expect(
          highlightColorOf(tester, pressable),
          alpha == null
              ? isNull
              : onSurfaceWithAlpha(tester, pressable, alpha: alpha),
        );
      });
    }

    testWidgets('should go back to the hover highlight after the click', (
      tester,
    ) async {
      // Arrange
      await pumpPressable(tester);
      final gesture = await pressDown(tester, pressable);

      // Act
      await gesture.up();
      await tester.pump();

      // Assert
      expect(
        highlightColorOf(tester, pressable),
        onSurfaceWithAlpha(tester, pressable, alpha: AppOpacity.hover),
      );
      expect(pressCount, 1);
    });

    testWidgets('should drop the pressed highlight when disabled mid-click', (
      tester,
    ) async {
      // Arrange
      await pumpPressable(tester);
      await pressDown(tester, pressable);

      // Act
      await pumpPressable(tester, isEnabled: false);
      await pumpPressable(tester);
      await tester.pump();

      // Assert
      expect(
        highlightColorOf(tester, pressable),
        onSurfaceWithAlpha(tester, pressable, alpha: AppOpacity.hover),
      );
    });

    testWidgets('should drop the highlight when the pointer leaves', (
      tester,
    ) async {
      // Arrange
      await pumpPressable(tester);
      final gesture = await hoverOver(tester, pressable);

      // Act
      await gesture.moveTo(Offset.zero);
      await tester.pump();

      // Assert
      expect(highlightColorOf(tester, pressable), isNull);
    });

    testWidgets('should round the highlight with the large radius', (
      tester,
    ) async {
      // Arrange & Act
      await pumpPressable(tester);

      // Assert
      final box = tester.widget<DecoratedBox>(
        find.descendant(of: pressable, matching: find.byType(DecoratedBox)),
      );
      expect(
        (box.decoration as BoxDecoration).borderRadius,
        BorderRadius.circular(AppRadius.lg),
      );
    });
  });
}
