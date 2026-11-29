import 'package:ai_usage_bar/domain/models/usage_window.dart';
import 'package:ai_usage_bar/ui/core/theme/usage_colors.dart';
import 'package:ai_usage_bar/ui/usage/widgets/usage_bar.dart';
import 'package:ai_usage_bar/ui/usage/widgets/usage_window_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/pump_themed.dart';
import '../../../helpers/usage_fixtures.dart';

void main() {
  final now = fixedNow;

  Future<void> pumpRow(
    WidgetTester tester,
    UsageWindow window, {
    ThemeMode themeMode = ThemeMode.light,
  }) {
    return pumpThemed(
      tester,
      UsageWindowRow(window: window, now: now),
      themeMode: themeMode,
    );
  }

  group('UsageWindowRow thresholds', () {
    final cases =
        <
          ({double usedPercent, String text, Color Function(UsageColors) color})
        >[
          (usedPercent: 0, text: '0% used', color: (colors) => colors.normal),
          (
            usedPercent: 74.4,
            text: '74% used',
            color: (colors) => colors.normal,
          ),
          (
            usedPercent: 74.5,
            text: '75% used',
            color: (colors) => colors.warning,
          ),
          (
            usedPercent: 89,
            text: '89% used',
            color: (colors) => colors.warning,
          ),
          (
            usedPercent: 90,
            text: '90% used',
            color: (colors) => colors.critical,
          ),
          (
            usedPercent: 100,
            text: '100% used',
            color: (colors) => colors.critical,
          ),
        ];

    for (final themeMode in [ThemeMode.light, ThemeMode.dark]) {
      final colors = themeMode == ThemeMode.dark
          ? UsageColors.dark
          : UsageColors.light;

      for (final testCase in cases) {
        testWidgets(
          'should show "${testCase.text}" with the matching bar color in '
          '${themeMode.name} mode',
          (tester) async {
            // Arrange & Act
            await pumpRow(
              tester,
              buildWindow(usedPercent: testCase.usedPercent),
              themeMode: themeMode,
            );

            // Assert
            expect(find.text('5-hour'), findsOneWidget);
            expect(find.text(testCase.text), findsOneWidget);
            final bar = tester.widget<UsageBar>(find.byType(UsageBar));
            expect(bar.color, testCase.color(colors));
            expect(bar.fraction, testCase.usedPercent.round() / 100);
          },
        );
      }
    }
  });

  group('UsageWindowRow reset text', () {
    final cases = <({String description, DateTime? resetsAt, String? text})>[
      (
        description: 'hours and minutes under a day',
        resetsAt: now.add(const Duration(hours: 3, minutes: 12)),
        text: 'Resets in 3h 12m',
      ),
      (
        description: 'days and hours from a day on',
        resetsAt: now.add(const Duration(days: 2, hours: 5)),
        text: 'Resets in 2d 5h',
      ),
      (
        description: 'minutes under an hour',
        resetsAt: now.add(const Duration(minutes: 7)),
        text: 'Resets in 7m',
      ),
      (description: 'nothing without a reset time', resetsAt: null, text: null),
    ];

    for (final testCase in cases) {
      testWidgets('should show ${testCase.description}', (tester) async {
        // Arrange & Act
        await pumpRow(
          tester,
          buildWindow(usedPercent: 40, resetsAt: testCase.resetsAt),
        );

        // Assert
        final text = testCase.text;
        if (text == null) {
          expect(find.textContaining('Resets'), findsNothing);
          return;
        }
        expect(find.text(text), findsOneWidget);
      });
    }

    testWidgets('should show 0% and "Resetting…" after the reset passed', (
      tester,
    ) async {
      // Arrange & Act
      await pumpRow(
        tester,
        buildWindow(
          usedPercent: 97,
          resetsAt: now.subtract(const Duration(minutes: 1)),
        ),
      );

      // Assert
      expect(find.text('0% used'), findsOneWidget);
      expect(find.text('Resetting…'), findsOneWidget);
      final bar = tester.widget<UsageBar>(find.byType(UsageBar));
      expect(bar.fraction, 0);
      expect(bar.color, UsageColors.light.normal);
    });
  });
}
