import 'package:ai_usage_bar/ui/usage/utils/usage_window_display.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/usage_fixtures.dart';

void main() {
  final now = fixedNow;

  group('usageLevelFor', () {
    final cases = <({int percent, UsageLevel expected})>[
      (percent: 0, expected: UsageLevel.normal),
      (percent: 74, expected: UsageLevel.normal),
      (percent: 75, expected: UsageLevel.warning),
      (percent: 89, expected: UsageLevel.warning),
      (percent: 90, expected: UsageLevel.critical),
      (percent: 100, expected: UsageLevel.critical),
    ];

    for (final testCase in cases) {
      test('should be ${testCase.expected.name} at ${testCase.percent}%', () {
        // Act
        final level = usageLevelFor(testCase.percent);

        // Assert
        expect(level, testCase.expected);
      });
    }
  });

  group('UsageWindowDisplay', () {
    final cases = <({String description, DateTime? resetsAt, bool hasReset})>[
      (description: 'no reset time', resetsAt: null, hasReset: false),
      (
        description: 'a reset in the future',
        resetsAt: now.add(const Duration(seconds: 1)),
        hasReset: false,
      ),
      (description: 'a reset right now', resetsAt: now, hasReset: true),
      (
        description: 'a reset in the past',
        resetsAt: now.subtract(const Duration(hours: 1)),
        hasReset: true,
      ),
    ];

    for (final testCase in cases) {
      test('should ${testCase.hasReset ? '' : 'not '}roll over with '
          '${testCase.description}', () {
        // Arrange
        final window = buildWindow(
          usedPercent: 64,
          resetsAt: testCase.resetsAt,
        );

        // Act
        final hasReset = window.hasResetBy(now);
        final percent = window.displayPercentAt(now);

        // Assert
        expect(hasReset, testCase.hasReset);
        expect(percent, testCase.hasReset ? 0 : 64);
      });
    }
  });
}
