import 'package:ai_usage_bar/data/repositories/usage/dtos/chatgpt_usage_response.dart';
import 'package:ai_usage_bar/domain/models/usage_window.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fixtures.dart';

final _now = DateTime.utc(2026, 7, 20, 6);
final _primaryReset = DateTime.utc(2026, 7, 20, 6, 49, 9);
final _secondaryReset = DateTime.utc(2026, 7, 24, 13, 33, 20);
const _fiveHours = Duration(hours: 5);
const _week = Duration(days: 7);

Map<String, Object?> _withPrimary(Map<String, Object?> window) => {
  'rate_limit': {'primary_window': window, 'secondary_window': null},
};

Map<String, Object?> _withAdditional(Map<String, Object?> entry) => {
  'rate_limit': null,
  'additional_rate_limits': [entry],
};

void main() {
  group('ChatGptUsageResponse fixtures', () {
    test('should map a Plus response to 5-hour and weekly windows', () {
      // Arrange
      final json = readJsonFixture('chatgpt/usage_plus.json');

      // Act
      final response = ChatGptUsageResponse.fromJson(json);

      // Assert
      expect(response.toWindows(now: _now), [
        UsageWindow(
          id: '5_hour',
          label: '5-hour',
          kind: UsageWindowKind.session,
          usedPercent: 9,
          resetsAt: _primaryReset,
          duration: _fiveHours,
        ),
        UsageWindow(
          id: 'weekly',
          label: 'Weekly',
          kind: UsageWindowKind.weekly,
          usedPercent: 24.5,
          resetsAt: _secondaryReset,
          duration: _week,
        ),
      ]);
      expect(response.email, 'chatgpt-user@example.com');
      expect(response.planType, 'plus');
      expect(response.isLimitReached, isFalse);
    });

    test('should map a Pro response whose primary window is weekly', () {
      // Arrange
      final json = readJsonFixture('chatgpt/usage_pro.json');

      // Act
      final response = ChatGptUsageResponse.fromJson(json);

      // Assert
      expect(response.toWindows(now: _now), [
        UsageWindow(
          id: 'weekly',
          label: 'Weekly',
          kind: UsageWindowKind.weekly,
          usedPercent: 3.25,
          resetsAt: _secondaryReset,
          duration: _week,
        ),
      ]);
      expect(response.planType, 'pro');
    });

    test(
      'should map both additional rate limit shapes after the main windows',
      () {
        // Arrange
        final json = readJsonFixture('chatgpt/usage_additional_limits.json');

        // Act
        final response = ChatGptUsageResponse.fromJson(json);

        // Assert
        expect(response.toWindows(now: _now), [
          UsageWindow(
            id: '5_hour',
            label: '5-hour',
            kind: UsageWindowKind.session,
            usedPercent: 10,
            resetsAt: _primaryReset,
            duration: _fiveHours,
          ),
          UsageWindow(
            id: 'weekly',
            label: 'Weekly',
            kind: UsageWindowKind.weekly,
            usedPercent: 20,
            resetsAt: _secondaryReset,
            duration: _week,
          ),
          UsageWindow(
            id: 'codex_spark_5_hour',
            label: 'Codex Spark · 5-hour',
            kind: UsageWindowKind.session,
            usedPercent: 55,
            resetsAt: _primaryReset,
            duration: _fiveHours,
          ),
          UsageWindow(
            id: 'codex_spark_weekly',
            label: 'Codex Spark · Weekly',
            kind: UsageWindowKind.weekly,
            usedPercent: 70.5,
            resetsAt: _secondaryReset,
            duration: _week,
          ),
          UsageWindow(
            id: 'gpt_5_3_codex_spark_5_hour',
            label: 'GPT-5.3-Codex-Spark · 5-hour',
            kind: UsageWindowKind.session,
            usedPercent: 100,
            resetsAt: _primaryReset,
            duration: _fiveHours,
          ),
        ]);
        expect(response.isLimitReached, isFalse);
      },
    );
  });

  group('ChatGptUsageResponse window naming', () {
    final cases =
        <({int seconds, String label, UsageWindowKind kind, String id})>[
          (
            seconds: 18000,
            label: '5-hour',
            kind: UsageWindowKind.session,
            id: '5_hour',
          ),
          (
            seconds: 3600,
            label: '1-hour',
            kind: UsageWindowKind.session,
            id: '1_hour',
          ),
          (
            seconds: 900,
            label: '1-hour',
            kind: UsageWindowKind.session,
            id: '1_hour',
          ),
          (
            seconds: 10800,
            label: '3-hour',
            kind: UsageWindowKind.session,
            id: '3_hour',
          ),
          (
            seconds: 86400,
            label: '1-day',
            kind: UsageWindowKind.other,
            id: '1_day',
          ),
          (
            seconds: 172800,
            label: '2-day',
            kind: UsageWindowKind.other,
            id: '2_day',
          ),
          (
            seconds: 604800,
            label: 'Weekly',
            kind: UsageWindowKind.weekly,
            id: 'weekly',
          ),
          (
            seconds: 2592000,
            label: 'Weekly',
            kind: UsageWindowKind.weekly,
            id: 'weekly',
          ),
        ];

    for (final testCase in cases) {
      test(
        'should name a ${testCase.seconds}-second window "${testCase.label}"',
        () {
          // Arrange
          final json = _withPrimary({
            'used_percent': 1,
            'limit_window_seconds': testCase.seconds,
          });

          // Act
          final window = ChatGptUsageResponse.fromJson(
            json,
          ).toWindows(now: _now).single;

          // Assert
          expect(window.label, testCase.label);
          expect(window.kind, testCase.kind);
          expect(window.id, testCase.id);
          expect(window.duration, Duration(seconds: testCase.seconds));
        },
      );
    }

    final fallbackCases = <({String description, Object? seconds})>[
      (description: 'missing', seconds: null),
      (description: 'zero', seconds: 0),
      (description: 'not a number', seconds: 'five hours'),
    ];

    for (final testCase in fallbackCases) {
      test('should fall back to the slot meaning when limit_window_seconds is '
          '${testCase.description}', () {
        // Arrange
        final json = {
          'rate_limit': {
            'primary_window': {
              'used_percent': 1,
              'limit_window_seconds': testCase.seconds,
            },
            'secondary_window': {
              'used_percent': 2,
              'limit_window_seconds': testCase.seconds,
            },
          },
        };

        // Act
        final windows = ChatGptUsageResponse.fromJson(
          json,
        ).toWindows(now: _now);

        // Assert
        expect(windows.map((window) => (window.label, window.duration)), [
          ('5-hour', _fiveHours),
          ('Weekly', _week),
        ]);
      });
    }

    test('should suffix the id when two windows share a label', () {
      // Arrange
      final json = {
        'rate_limit': {
          'primary_window': {'used_percent': 1, 'limit_window_seconds': 604800},
          'secondary_window': {
            'used_percent': 2,
            'limit_window_seconds': 604800,
          },
        },
      };

      // Act
      final windows = ChatGptUsageResponse.fromJson(json).toWindows(now: _now);

      // Assert
      expect(windows.map((window) => window.id), ['weekly', 'weekly_2']);
    });
  });

  group('ChatGptUsageResponse window values', () {
    final resetCases =
        <
          ({
            String description,
            Map<String, Object?> window,
            DateTime? expected,
          })
        >[
          (
            description: 'reset_at over reset_after_seconds',
            window: {'reset_at': 1784530149, 'reset_after_seconds': 10},
            expected: _primaryReset,
          ),
          (
            description: 'now plus reset_after_seconds without reset_at',
            window: {'reset_at': null, 'reset_after_seconds': 584},
            expected: _now.add(const Duration(seconds: 584)),
          ),
          (
            description: 'null without either field',
            window: {},
            expected: null,
          ),
        ];

    for (final testCase in resetCases) {
      test('should use ${testCase.description}', () {
        // Arrange
        final json = _withPrimary({
          'used_percent': 1,
          'limit_window_seconds': 18000,
          ...testCase.window,
        });

        // Act
        final window = ChatGptUsageResponse.fromJson(
          json,
        ).toWindows(now: _now).single;

        // Assert
        expect(window.resetsAt, testCase.expected);
      });
    }

    final percentCases =
        <({String description, Object? value, double? expected})>[
          (description: 'an int', value: 9, expected: 9),
          (description: 'a double', value: 24.5, expected: 24.5),
          (description: 'a numeric string', value: '12', expected: 12),
          (description: 'a value above 100', value: 120, expected: 100),
          (description: 'a negative value', value: -1, expected: 0),
          (description: 'null', value: null, expected: null),
        ];

    for (final testCase in percentCases) {
      test('should read used_percent given as ${testCase.description}', () {
        // Arrange
        final json = _withPrimary({
          'used_percent': testCase.value,
          'limit_window_seconds': 18000,
        });

        // Act
        final windows = ChatGptUsageResponse.fromJson(
          json,
        ).toWindows(now: _now);

        // Assert
        expect(windows.map((window) => window.usedPercent), [
          ?testCase.expected,
        ]);
      });
    }
  });

  group('ChatGptUsageResponse additional rate limits', () {
    final nameCases =
        <
          ({
            String description,
            Map<String, Object?> names,
            int seconds,
            String label,
          })
        >[
          (
            description: 'a title ending with the duration',
            names: {'title': 'Codex Spark 5-hour'},
            seconds: 18000,
            label: 'Codex Spark · 5-hour',
          ),
          (
            description: 'a title with a short duration in brackets',
            names: {'title': 'Codex Spark (5h)'},
            seconds: 18000,
            label: 'Codex Spark · 5-hour',
          ),
          (
            description: 'a title with a spelled-out duration',
            names: {'title': 'Codex Spark - 5 hours'},
            seconds: 18000,
            label: 'Codex Spark · 5-hour',
          ),
          (
            description: 'a title starting with Weekly',
            names: {'title': 'Weekly Codex Spark'},
            seconds: 604800,
            label: 'Codex Spark · Weekly',
          ),
          (
            description: 'limit_name over title',
            names: {'limit_name': 'Spark', 'title': 'Other'},
            seconds: 18000,
            label: 'Spark · 5-hour',
          ),
          (
            description: 'metered_feature over id',
            names: {'metered_feature': 'codex_bengalfox', 'id': 'spark'},
            seconds: 18000,
            label: 'codex_bengalfox · 5-hour',
          ),
          (
            description: 'id as the last resort',
            names: {'id': 'spark'},
            seconds: 18000,
            label: 'spark · 5-hour',
          ),
        ];

    for (final testCase in nameCases) {
      test('should label ${testCase.description} as "${testCase.label}"', () {
        // Arrange
        final json = _withAdditional({
          ...testCase.names,
          'primary_window': {
            'used_percent': 1,
            'limit_window_seconds': testCase.seconds,
          },
        });

        // Act
        final window = ChatGptUsageResponse.fromJson(
          json,
        ).toWindows(now: _now).single;

        // Assert
        expect(window.label, testCase.label);
      });
    }

    test('should skip an entry without any name', () {
      // Arrange
      final json = _withAdditional({
        'rate_limit': {
          'primary_window': {'used_percent': 1, 'limit_window_seconds': 18000},
        },
      });

      // Act
      final windows = ChatGptUsageResponse.fromJson(json).toWindows(now: _now);

      // Assert
      expect(windows, isEmpty);
    });
  });

  group('ChatGptUsageResponse.isLimitReached', () {
    final cases = <({String description, Object? rateLimit, bool expected})>[
      (
        description: 'true when limit_reached is true',
        rateLimit: {'allowed': true, 'limit_reached': true},
        expected: true,
      ),
      (
        description: 'true when allowed is false',
        rateLimit: {'allowed': false, 'limit_reached': false},
        expected: true,
      ),
      (
        description: 'false when allowed and not reached',
        rateLimit: {'allowed': true, 'limit_reached': false},
        expected: false,
      ),
      (
        description: 'false when the flags are missing',
        rateLimit: {},
        expected: false,
      ),
      (
        description: 'false when rate_limit is null',
        rateLimit: null,
        expected: false,
      ),
    ];

    for (final testCase in cases) {
      test('should be ${testCase.description}', () {
        // Arrange
        final json = {'rate_limit': testCase.rateLimit};

        // Act
        final result = ChatGptUsageResponse.fromJson(json).isLimitReached;

        // Assert
        expect(result, testCase.expected);
      });
    }
  });

  group('ChatGptUsageResponse invalid bodies', () {
    final cases = <({String description, Map<String, Object?> json})>[
      (description: 'an empty object', json: {}),
      (
        description: 'an object without rate limit keys',
        json: {'email': 'user@example.com', 'plan_type': 'plus'},
      ),
    ];

    for (final testCase in cases) {
      test('should throw FormatException for ${testCase.description}', () {
        // Act
        ChatGptUsageResponse act() =>
            ChatGptUsageResponse.fromJson(testCase.json);

        // Assert
        expect(
          act,
          throwsA(
            isA<FormatException>().having(
              (error) => error.message,
              'message',
              'Unrecognized ChatGPT usage response',
            ),
          ),
        );
      });
    }

    test('should return no windows when rate_limit is null', () {
      // Arrange
      final json = <String, Object?>{
        'rate_limit': null,
        'additional_rate_limits': null,
      };

      // Act
      final windows = ChatGptUsageResponse.fromJson(json).toWindows(now: _now);

      // Assert
      expect(windows, isEmpty);
    });
  });
}
