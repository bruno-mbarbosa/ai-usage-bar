import 'package:ai_usage_bar/ui/core/components/toolbar_button.dart';
import 'package:ai_usage_bar/ui/core/theme/app_opacity.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/highlight_color.dart';
import '../../../helpers/mouse_gestures.dart';
import '../../../helpers/pump_themed.dart';

void main() {
  const tooltip = 'Reload';
  final button = find.byType(ToolbarButton);
  final icon = find.byIcon(Icons.refresh_rounded);

  late int pressCount;

  setUp(() {
    pressCount = 0;
  });

  Future<void> pumpButton(WidgetTester tester, {bool isEnabled = true}) {
    return pumpThemed(
      tester,
      Center(
        child: ToolbarButton(
          tooltip: tooltip,
          onPressed: isEnabled ? () => pressCount++ : null,
          child: const Icon(Icons.refresh_rounded),
        ),
      ),
    );
  }

  group('ToolbarButton', () {
    final cases = <({bool isEnabled, int presses, double iconAlpha})>[
      (isEnabled: true, presses: 1, iconAlpha: 1),
      (isEnabled: false, presses: 0, iconAlpha: AppOpacity.disabled),
    ];

    for (final testCase in cases) {
      final state = testCase.isEnabled ? 'enabled' : 'disabled';

      testWidgets('should handle a click and tint the icon when $state', (
        tester,
      ) async {
        // Arrange
        await pumpButton(tester, isEnabled: testCase.isEnabled);

        // Act
        await tester.tap(button);
        await tester.pump();

        // Assert
        expect(pressCount, testCase.presses);
        final iconTheme = IconTheme.of(tester.element(icon));
        final secondary = Theme.of(
          tester.element(button),
        ).colorScheme.onSurfaceVariant;
        expect(iconTheme.size, 18);
        expect(
          iconTheme.color,
          secondary.withValues(alpha: testCase.iconAlpha),
        );
      });

      testWidgets('should be announced as a $state button labelled by the '
          'tooltip', (tester) async {
        // Arrange & Act
        await pumpButton(tester, isEnabled: testCase.isEnabled);

        // Assert
        expect(find.byTooltip(tooltip), findsOneWidget);
        expect(
          tester.getSemantics(button),
          isSemantics(
            label: tooltip,
            isButton: true,
            hasEnabledState: true,
            isEnabled: testCase.isEnabled,
            hasTapAction: testCase.isEnabled,
          ),
        );
      });
    }

    testWidgets('should be a square toolbar sized hit target', (tester) async {
      // Arrange & Act
      await pumpButton(tester);

      // Assert
      expect(tester.getSize(button), const Size.square(28));
    });

    testWidgets('should show the shared highlight on hover', (tester) async {
      // Arrange
      await pumpButton(tester);

      // Act
      await hoverOver(tester, button);

      // Assert
      expect(
        highlightColorOf(tester, button),
        onSurfaceWithAlpha(tester, button, alpha: AppOpacity.hover),
      );
    });
  });
}
