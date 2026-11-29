import 'package:ai_usage_bar/data/services/json/json_value.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('JsonValue.asJsonNumber', () {
    final cases = <({String description, Object? value, double? expected})>[
      (description: 'an int', value: 54, expected: 54),
      (description: 'a double', value: 54.5, expected: 54.5),
      (description: 'a numeric string', value: ' 54.5 ', expected: 54.5),
      (description: 'a non-numeric string', value: 'abc', expected: null),
      (description: 'null', value: null, expected: null),
      (description: 'a bool', value: true, expected: null),
      (description: 'NaN', value: double.nan, expected: null),
      (description: 'infinity', value: double.infinity, expected: null),
    ];

    for (final testCase in cases) {
      test('should read ${testCase.description}', () {
        // Act
        final result = testCase.value.asJsonNumber;

        // Assert
        expect(result, testCase.expected);
      });
    }
  });

  group('JsonValue.asJsonDateTime', () {
    final cases = <({String description, Object? value, DateTime? expected})>[
      (
        description: 'ISO-8601 with microseconds and an offset',
        value: '2026-01-14T07:00:00.248722+00:00',
        expected: DateTime.utc(2026, 1, 14, 7, 0, 0, 248, 722),
      ),
      (
        description: 'ISO-8601 with a non-UTC offset',
        value: '2026-01-14T09:00:00+02:00',
        expected: DateTime.utc(2026, 1, 14, 7),
      ),
      (
        description: 'epoch seconds',
        value: 1768374000,
        expected: DateTime.utc(2026, 1, 14, 7),
      ),
      (
        description: 'epoch milliseconds',
        value: 1768374000000,
        expected: DateTime.utc(2026, 1, 14, 7),
      ),
      (
        description: 'epoch seconds as a string',
        value: '1768374000',
        expected: DateTime.utc(2026, 1, 14, 7),
      ),
      (description: 'an invalid string', value: 'soon', expected: null),
      (description: 'an out-of-range epoch', value: 1e20, expected: null),
      (description: 'null', value: null, expected: null),
    ];

    for (final testCase in cases) {
      test('should read ${testCase.description}', () {
        // Act
        final result = testCase.value.asJsonDateTime;

        // Assert
        expect(result, testCase.expected);
        expect(result?.isUtc ?? true, isTrue);
      });
    }
  });

  group('JsonValue type readers', () {
    final cases =
        <({String description, Object? Function() act, Object? expected})>[
          (
            description: 'asJsonString trims a string',
            act: () => '  max '.asJsonString,
            expected: 'max',
          ),
          (
            description: 'asJsonString rejects a blank string',
            act: () => '   '.asJsonString,
            expected: null,
          ),
          (
            description: 'asJsonString rejects a number',
            act: () => 5.asJsonString,
            expected: null,
          ),
          (
            description: 'asJsonMap reads a string-keyed map',
            act: () => <String, Object?>{'a': 1}.asJsonMap,
            expected: {'a': 1},
          ),
          (
            description: 'asJsonMap rejects a list',
            act: () => [1].asJsonMap,
            expected: null,
          ),
          (
            description: 'asJsonList reads a list',
            act: () => [1, 'a'].asJsonList,
            expected: [1, 'a'],
          ),
          (
            description: 'asJsonList rejects a map',
            act: () => <String, Object?>{}.asJsonList,
            expected: null,
          ),
          (
            description: 'asJsonBool reads a bool',
            act: () => false.asJsonBool,
            expected: false,
          ),
          (
            description: 'asJsonBool rejects a string',
            act: () => 'true'.asJsonBool,
            expected: null,
          ),
        ];

    for (final testCase in cases) {
      test('should behave as expected: ${testCase.description}', () {
        // Act
        final result = testCase.act();

        // Assert
        expect(result, testCase.expected);
      });
    }
  });
}
