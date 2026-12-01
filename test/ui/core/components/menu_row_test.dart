import 'package:ai_usage_bar/ui/core/components/app_switch.dart';
import 'package:ai_usage_bar/ui/core/components/menu_row.dart';
import 'package:ai_usage_bar/ui/core/theme/app_opacity.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/highlight_color.dart';
import '../../../helpers/mouse_gestures.dart';
import '../../../helpers/pump_themed.dart';

void main() {
  const label = 'Quit Something';
  const shortcut = '⌘Q';

  Color? textColor(WidgetTester tester, String text) {
    return tester.widget<Text>(find.text(text)).style?.color;
  }

  group('MenuRow', () {
    final row = find.byType(MenuRow);

    late int pressCount;

    setUp(() {
      pressCount = 0;
    });

    Future<void> pumpRow(
      WidgetTester tester, {
      bool isEnabled = true,
      String? shortcut = shortcut,
    }) {
      return pumpThemed(
        tester,
        Align(
          alignment: Alignment.topCenter,
          child: MenuRow(
            label: label,
            shortcut: shortcut,
            onPressed: isEnabled ? () => pressCount++ : null,
          ),
        ),
      );
    }

    testWidgets('should show the label and the shortcut inset from the row '
        'edges in a menu item sized row', (tester) async {
      // Arrange & Act
      await pumpRow(tester);

      // Assert
      final rowRect = tester.getRect(row);
      expect(rowRect.height, 24);
      expect(rowRect.width, popoverTestSize.width);
      expect(
        tester.getTopLeft(find.text(label)).dx,
        rowRect.left + MenuRow.labelInset,
      );
      expect(
        tester.getTopRight(find.text(shortcut)).dx,
        rowRect.right - MenuRow.labelInset,
      );
      final style = tester.widget<Text>(find.text(label)).style;
      expect(style?.fontSize, 13);
      final context = tester.element(row);
      expect(style?.color, Theme.of(context).colorScheme.onSurface);
      expect(
        textColor(tester, shortcut),
        Theme.of(
          context,
        ).colorScheme.onSurface.withValues(alpha: AppOpacity.secondary),
      );
    });

    testWidgets('should show only the label without a shortcut', (
      tester,
    ) async {
      // Arrange & Act
      await pumpRow(tester, shortcut: null);

      // Assert
      expect(find.text(label), findsOneWidget);
      expect(find.text(shortcut), findsNothing);
    });

    final pressCases = <({String description, bool isEnabled, int presses})>[
      (description: 'call onPressed', isEnabled: true, presses: 1),
      (
        description: 'ignore the click when disabled',
        isEnabled: false,
        presses: 0,
      ),
    ];

    for (final testCase in pressCases) {
      testWidgets('should ${testCase.description}', (tester) async {
        // Arrange
        await pumpRow(tester, isEnabled: testCase.isEnabled);

        // Act
        await tester.tap(row);
        await tester.pump();

        // Assert
        expect(pressCount, testCase.presses);
      });
    }

    testWidgets('should highlight the row on hover', (tester) async {
      // Arrange
      await pumpRow(tester);

      // Act
      await hoverOver(tester, row);

      // Assert
      expect(
        highlightColorOf(tester, row),
        onSurfaceWithAlpha(tester, row, alpha: AppOpacity.hover),
      );
    });

    testWidgets('should dim the label and shortcut and show no highlight '
        'when disabled', (tester) async {
      // Arrange
      await pumpRow(tester, isEnabled: false);

      // Act
      await hoverOver(tester, row);

      // Assert
      final colorScheme = Theme.of(tester.element(row)).colorScheme;
      expect(
        textColor(tester, label),
        colorScheme.onSurface.withValues(alpha: AppOpacity.disabled),
      );
      expect(
        textColor(tester, shortcut),
        colorScheme.onSurface.withValues(
          alpha: AppOpacity.secondary * AppOpacity.disabled,
        ),
      );
      expect(highlightColorOf(tester, row), isNull);
    });

    for (final isEnabled in [true, false]) {
      testWidgets('should be announced as a '
          '${isEnabled ? 'enabled' : 'disabled'} button labelled by its '
          'label only', (tester) async {
        // Arrange & Act
        await pumpRow(tester, isEnabled: isEnabled);

        // Assert
        expect(
          tester.getSemantics(row),
          isSemantics(
            label: label,
            isButton: true,
            hasEnabledState: true,
            isEnabled: isEnabled,
            hasTapAction: isEnabled,
          ),
        );
      });
    }
  });

  group('MenuToggleRow', () {
    final row = find.byType(MenuToggleRow);

    late List<bool> changes;

    setUp(() {
      changes = [];
    });

    Future<void> pumpToggleRow(
      WidgetTester tester, {
      required bool value,
      bool isEnabled = true,
    }) {
      return pumpThemed(
        tester,
        Align(
          alignment: Alignment.topCenter,
          child: MenuToggleRow(
            label: label,
            value: value,
            onChanged: isEnabled ? changes.add : null,
          ),
        ),
      );
    }

    final targets =
        <({String name, Offset Function(WidgetTester tester) position})>[
          (
            name: 'label',
            position: (tester) => tester.getCenter(find.text(label)),
          ),
          (
            name: 'switch',
            position: (tester) => tester.getCenter(find.byType(AppSwitch)),
          ),
          (
            name: 'row edge before the label',
            position: (tester) =>
                tester.getRect(row).centerLeft + const Offset(2, 0),
          ),
        ];

    for (final value in [false, true]) {
      for (final target in targets) {
        testWidgets('should ask to turn ${value ? 'off' : 'on'} when the '
            '${target.name} is clicked', (tester) async {
          // Arrange
          await pumpToggleRow(tester, value: value);

          // Act
          await tester.tapAt(target.position(tester));
          await tester.pump();

          // Assert
          expect(changes, [!value]);
        });
      }
    }

    testWidgets('should put the switch at the right edge of the row', (
      tester,
    ) async {
      // Arrange & Act
      await pumpToggleRow(tester, value: true);

      // Assert
      expect(
        tester.getTopRight(find.byType(AppSwitch)).dx,
        tester.getTopRight(row).dx - MenuRow.labelInset,
      );
      expect(tester.widget<AppSwitch>(find.byType(AppSwitch)).value, isTrue);
    });

    testWidgets('should ignore clicks, dim the label and show no highlight '
        'when disabled', (tester) async {
      // Arrange
      await pumpToggleRow(tester, value: false, isEnabled: false);

      // Act
      await hoverOver(tester, row);
      await tester.tap(find.text(label));
      await tester.tap(find.byType(AppSwitch));
      await tester.pump();

      // Assert
      expect(changes, isEmpty);
      expect(highlightColorOf(tester, row), isNull);
      expect(
        tester.widget<AppSwitch>(find.byType(AppSwitch)).onChanged,
        isNull,
      );
      expect(
        textColor(tester, label),
        Theme.of(
          tester.element(row),
        ).colorScheme.onSurface.withValues(alpha: AppOpacity.disabled),
      );
    });

    testWidgets('should highlight the row on hover', (tester) async {
      // Arrange
      await pumpToggleRow(tester, value: false);

      // Act
      await hoverOver(tester, row);

      // Assert
      expect(
        highlightColorOf(tester, row),
        onSurfaceWithAlpha(tester, row, alpha: AppOpacity.hover),
      );
    });

    final semanticsCases = <({bool value, bool isEnabled})>[
      (value: false, isEnabled: true),
      (value: true, isEnabled: true),
      (value: true, isEnabled: false),
    ];

    for (final testCase in semanticsCases) {
      testWidgets('should be announced as one '
          '${testCase.isEnabled ? 'enabled' : 'disabled'} toggle that is '
          '${testCase.value ? 'on' : 'off'}', (tester) async {
        // Arrange & Act
        await pumpToggleRow(
          tester,
          value: testCase.value,
          isEnabled: testCase.isEnabled,
        );

        // Assert
        final node = tester.getSemantics(row);
        expect(
          node,
          isSemantics(
            label: label,
            hasToggledState: true,
            isToggled: testCase.value,
            hasEnabledState: true,
            isEnabled: testCase.isEnabled,
            hasTapAction: testCase.isEnabled,
            isButton: false,
          ),
        );
        expect(tester.getSemantics(find.text(label)).id, node.id);
        expect(tester.getSemantics(find.byType(AppSwitch)).id, node.id);
      });
    }
  });
}
