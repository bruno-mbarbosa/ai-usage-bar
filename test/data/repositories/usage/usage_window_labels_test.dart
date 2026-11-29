import 'package:ai_usage_bar/data/repositories/usage/usage_window_labels.dart';
import 'package:ai_usage_bar/domain/models/usage_window.dart';
import 'package:flutter_test/flutter_test.dart';

UsageWindow _window(String id) => UsageWindow(
  id: id,
  label: 'Label $id',
  kind: UsageWindowKind.weekly,
  usedPercent: 10,
  resetsAt: DateTime.utc(2026),
  duration: const Duration(days: 7),
);

void main() {
  group('windowIdFor', () {
    final cases = [
      (label: '5-hour', expected: '5_hour'),
      (label: 'Weekly', expected: 'weekly'),
      (label: 'Weekly · OAuth apps', expected: 'weekly_oauth_apps'),
      (
        label: 'GPT-5.3-Codex-Spark · 5-hour',
        expected: 'gpt_5_3_codex_spark_5_hour',
      ),
      (label: '··', expected: '··'),
    ];

    for (final testCase in cases) {
      test('should turn "${testCase.label}" into "${testCase.expected}"', () {
        // Act
        final result = windowIdFor(testCase.label);

        // Assert
        expect(result, testCase.expected);
      });
    }
  });

  group('humanizeIdentifier', () {
    final cases = [
      (raw: 'oauth_apps', expected: 'Oauth apps'),
      (raw: 'monthly-extra', expected: 'Monthly extra'),
      (raw: 'cowork', expected: 'Cowork'),
      (raw: 'GPT_Spark', expected: 'GPT Spark'),
      (raw: '  spaced  out ', expected: 'Spaced out'),
      (raw: '__', expected: '__'),
    ];

    for (final testCase in cases) {
      test('should turn "${testCase.raw}" into "${testCase.expected}"', () {
        // Act
        final result = humanizeIdentifier(testCase.raw);

        // Assert
        expect(result, testCase.expected);
      });
    }
  });

  group('clampPercent', () {
    final cases = [
      (value: -5.0, expected: 0.0),
      (value: 0.0, expected: 0.0),
      (value: 54.5, expected: 54.5),
      (value: 100.0, expected: 100.0),
      (value: 140.0, expected: 100.0),
    ];

    for (final testCase in cases) {
      test('should clamp ${testCase.value} to ${testCase.expected}', () {
        // Act
        final result = clampPercent(testCase.value);

        // Assert
        expect(result, testCase.expected);
      });
    }
  });

  group('withUniqueIds', () {
    test('should suffix repeated ids and keep everything else', () {
      // Arrange
      final windows = [_window('weekly'), _window('5_hour'), _window('weekly')];

      // Act
      final result = withUniqueIds(windows);

      // Assert
      expect(result.map((window) => window.id), [
        'weekly',
        '5_hour',
        'weekly_2',
      ]);
      expect(result[2].label, 'Label weekly');
      expect(() => result.add(_window('x')), throwsUnsupportedError);
    });
  });
}
