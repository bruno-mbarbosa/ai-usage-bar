import 'package:ai_usage_bar/ui/core/components/app_switch.dart';
import 'package:ai_usage_bar/ui/core/theme/app_opacity.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/pump_themed.dart';

void main() {
  final appSwitch = find.byType(AppSwitch);
  final track = find.descendant(
    of: appSwitch,
    matching: find.byType(AnimatedContainer),
  );
  final knob = find.descendant(
    of: appSwitch,
    matching: find.byType(AspectRatio),
  );

  late List<bool> changes;

  setUp(() {
    changes = [];
  });

  Future<void> pumpSwitch(
    WidgetTester tester, {
    required bool value,
    bool isEnabled = true,
    ThemeMode themeMode = ThemeMode.light,
  }) {
    return pumpThemed(
      tester,
      Center(
        child: AppSwitch(
          value: value,
          onChanged: isEnabled ? changes.add : null,
        ),
      ),
      themeMode: themeMode,
    );
  }

  Color? trackColor(WidgetTester tester) {
    final container = tester.widget<AnimatedContainer>(track);
    return (container.decoration as BoxDecoration?)?.color;
  }

  group('AppSwitch layout', () {
    testWidgets('should be as small as the macOS small switch', (tester) async {
      // Arrange & Act
      await pumpSwitch(tester, value: false);

      // Assert
      expect(tester.getSize(appSwitch), const Size(32, 18));
      expect(tester.getSize(knob), const Size(15, 15));
    });

    final colorCases =
        <({bool value, ThemeMode themeMode, Color color, bool isKnobRight})>[
          (
            value: true,
            themeMode: ThemeMode.light,
            color: CupertinoColors.systemBlue.color,
            isKnobRight: true,
          ),
          (
            value: true,
            themeMode: ThemeMode.dark,
            color: CupertinoColors.systemBlue.darkColor,
            isKnobRight: true,
          ),
          (
            value: false,
            themeMode: ThemeMode.light,
            color: CupertinoColors.systemFill.color,
            isKnobRight: false,
          ),
          (
            value: false,
            themeMode: ThemeMode.dark,
            color: CupertinoColors.systemFill.darkColor,
            isKnobRight: false,
          ),
        ];

    for (final testCase in colorCases) {
      testWidgets('should show the ${testCase.value ? 'on' : 'off'} track '
          'and knob in ${testCase.themeMode.name} mode', (tester) async {
        // Arrange & Act
        await pumpSwitch(
          tester,
          value: testCase.value,
          themeMode: testCase.themeMode,
        );

        // Assert
        expect(trackColor(tester), isSameColorAs(testCase.color));
        expect(
          tester.getCenter(knob).dx > tester.getCenter(appSwitch).dx,
          testCase.isKnobRight,
        );
      });
    }

    testWidgets('should slide the knob to the right when turned on', (
      tester,
    ) async {
      // Arrange
      await pumpSwitch(tester, value: false);
      final offRight = tester.getTopRight(knob).dx;

      // Act
      await pumpSwitch(tester, value: true);
      await tester.pumpAndSettle();

      // Assert
      expect(tester.getTopRight(knob).dx, greaterThan(offRight));
    });
  });

  group('AppSwitch toggling', () {
    for (final value in [false, true]) {
      testWidgets('should ask to turn ${value ? 'off' : 'on'} when tapped', (
        tester,
      ) async {
        // Arrange
        await pumpSwitch(tester, value: value);

        // Act
        await tester.tap(appSwitch);
        await tester.pump();

        // Assert
        expect(changes, [!value]);
      });
    }

    testWidgets('should ignore taps and dim when disabled', (tester) async {
      // Arrange
      await pumpSwitch(tester, value: true, isEnabled: false);

      // Act
      await tester.tap(appSwitch);
      await tester.pump();

      // Assert
      expect(changes, isEmpty);
      final opacity = tester.widget<Opacity>(
        find.descendant(of: appSwitch, matching: find.byType(Opacity)),
      );
      expect(opacity.opacity, AppOpacity.disabled);
    });
  });

  group('AppSwitch semantics', () {
    final cases = <({bool value, bool isEnabled})>[
      (value: false, isEnabled: true),
      (value: true, isEnabled: true),
      (value: true, isEnabled: false),
    ];

    for (final testCase in cases) {
      testWidgets('should be announced as a toggle that is '
          '${testCase.value ? 'on' : 'off'} and '
          '${testCase.isEnabled ? 'enabled' : 'disabled'}', (tester) async {
        // Arrange & Act
        await pumpSwitch(
          tester,
          value: testCase.value,
          isEnabled: testCase.isEnabled,
        );

        // Assert
        expect(
          tester.getSemantics(appSwitch),
          isSemantics(
            hasToggledState: true,
            isToggled: testCase.value,
            hasEnabledState: true,
            isEnabled: testCase.isEnabled,
            hasTapAction: testCase.isEnabled,
          ),
        );
      });
    }
  });
}
