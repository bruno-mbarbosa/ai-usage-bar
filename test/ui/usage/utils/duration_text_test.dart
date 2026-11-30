import 'package:ai_usage_bar/ui/usage/utils/duration_text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const oneMicrosecond = Duration(microseconds: 1);

  group('formatCountdown', () {
    final cases = <({Duration remaining, String expected})>[
      (remaining: const Duration(seconds: 1), expected: '1m'),
      (remaining: Duration.zero, expected: '1m'),
      (remaining: const Duration(minutes: 4), expected: '4m'),
      (remaining: const Duration(minutes: 3, seconds: 10), expected: '4m'),
      (remaining: const Duration(minutes: 59, seconds: 30), expected: '1h'),
      (remaining: const Duration(hours: 3, minutes: 12), expected: '3h 12m'),
      (remaining: const Duration(hours: 5), expected: '5h'),
      (remaining: const Duration(hours: 23, minutes: 59), expected: '23h 59m'),
      (remaining: const Duration(hours: 24), expected: '1d'),
      (remaining: const Duration(days: 2, hours: 5), expected: '2d 5h'),
      (
        remaining: const Duration(days: 2, hours: 5, minutes: 59),
        expected: '2d 5h',
      ),
      (remaining: const Duration(days: 6, hours: 23), expected: '6d 23h'),
    ];

    for (final testCase in cases) {
      test('should format ${testCase.remaining} as "${testCase.expected}"', () {
        // Act
        final text = formatCountdown(testCase.remaining);

        // Assert
        expect(text, testCase.expected);
      });
    }
  });

  group('untilCountdownTextChanges', () {
    final cases = <({Duration remaining, Duration expected})>[
      (remaining: const Duration(seconds: 61), expected: oneMicrosecond),
      (
        remaining: const Duration(minutes: 2),
        expected: const Duration(seconds: 59, microseconds: 1),
      ),
      (
        remaining: const Duration(minutes: 3, milliseconds: 500),
        expected: const Duration(
          seconds: 59,
          milliseconds: 500,
          microseconds: 1,
        ),
      ),
      (
        remaining: const Duration(minutes: 59, seconds: 30),
        expected: const Duration(seconds: 29, microseconds: 1),
      ),
      (
        remaining: const Duration(hours: 3, minutes: 12),
        expected: const Duration(seconds: 59, microseconds: 1),
      ),
      (
        remaining: const Duration(hours: 3, minutes: 12, seconds: 30),
        expected: const Duration(seconds: 29, microseconds: 1),
      ),
      (
        remaining: const Duration(hours: 23, minutes: 59, seconds: 30),
        expected: const Duration(seconds: 29, microseconds: 1),
      ),
      (
        remaining: const Duration(days: 1),
        expected: const Duration(seconds: 59, microseconds: 1),
      ),
      (
        remaining: const Duration(days: 2, hours: 5),
        expected: const Duration(seconds: 59, microseconds: 1),
      ),
      (
        remaining: const Duration(days: 2, hours: 5, minutes: 30),
        expected: const Duration(minutes: 30, seconds: 59, microseconds: 1),
      ),
    ];

    for (final testCase in cases) {
      final text = formatCountdown(testCase.remaining);
      test('should change "$text" at ${testCase.remaining} after '
          '${testCase.expected}', () {
        // Act
        final delay = untilCountdownTextChanges(testCase.remaining);

        // Assert
        expect(delay, testCase.expected);
        final atChange = testCase.remaining - testCase.expected;
        expect(formatCountdown(atChange + oneMicrosecond), text);
        expect(formatCountdown(atChange), isNot(text));
      });
    }
  });

  group('untilCountdownTextChanges at the end of the countdown', () {
    final cases = <({Duration remaining, Duration? expected})>[
      (
        remaining: const Duration(seconds: 60),
        expected: const Duration(seconds: 60),
      ),
      (
        remaining: const Duration(seconds: 1),
        expected: const Duration(seconds: 1),
      ),
      (remaining: Duration.zero, expected: null),
      (remaining: const Duration(minutes: -5), expected: null),
    ];

    for (final testCase in cases) {
      test('should return ${testCase.expected} at ${testCase.remaining}', () {
        // Act
        final delay = untilCountdownTextChanges(testCase.remaining);

        // Assert
        expect(delay, testCase.expected);
      });
    }
  });

  group('formatElapsed', () {
    final cases = <({Duration elapsed, String expected})>[
      (elapsed: const Duration(seconds: -30), expected: 'just now'),
      (elapsed: Duration.zero, expected: 'just now'),
      (elapsed: const Duration(seconds: 59), expected: 'just now'),
      (elapsed: const Duration(minutes: 1), expected: '1m ago'),
      (elapsed: const Duration(minutes: 2, seconds: 50), expected: '2m ago'),
      (elapsed: const Duration(minutes: 59), expected: '59m ago'),
      (elapsed: const Duration(hours: 3, minutes: 40), expected: '3h ago'),
      (elapsed: const Duration(days: 2, hours: 1), expected: '2d ago'),
    ];

    for (final testCase in cases) {
      test('should format ${testCase.elapsed} as "${testCase.expected}"', () {
        // Act
        final text = formatElapsed(testCase.elapsed);

        // Assert
        expect(text, testCase.expected);
      });
    }
  });

  group('untilElapsedTextChanges', () {
    final cases = <({Duration elapsed, Duration expected})>[
      (elapsed: Duration.zero, expected: const Duration(minutes: 1)),
      (
        elapsed: const Duration(seconds: 1),
        expected: const Duration(seconds: 59),
      ),
      (
        elapsed: const Duration(seconds: 59, milliseconds: 500),
        expected: const Duration(milliseconds: 500),
      ),
      (
        elapsed: const Duration(minutes: 1),
        expected: const Duration(minutes: 1),
      ),
      (
        elapsed: const Duration(minutes: 2, seconds: 50),
        expected: const Duration(seconds: 10),
      ),
      (
        elapsed: const Duration(minutes: 59, seconds: 30),
        expected: const Duration(seconds: 30),
      ),
      (elapsed: const Duration(hours: 1), expected: const Duration(hours: 1)),
      (
        elapsed: const Duration(hours: 3, minutes: 40),
        expected: const Duration(minutes: 20),
      ),
      (
        elapsed: const Duration(hours: 23, minutes: 59),
        expected: const Duration(minutes: 1),
      ),
      (elapsed: const Duration(days: 1), expected: const Duration(days: 1)),
      (
        elapsed: const Duration(days: 2, hours: 1),
        expected: const Duration(hours: 23),
      ),
    ];

    for (final testCase in cases) {
      final text = formatElapsed(testCase.elapsed);
      test('should change "$text" at ${testCase.elapsed} after '
          '${testCase.expected}', () {
        // Act
        final delay = untilElapsedTextChanges(testCase.elapsed);

        // Assert
        expect(delay, testCase.expected);
        final atChange = testCase.elapsed + testCase.expected;
        expect(formatElapsed(atChange - oneMicrosecond), text);
        expect(formatElapsed(atChange), isNot(text));
      });
    }
  });
}
