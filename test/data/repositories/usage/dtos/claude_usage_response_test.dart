import 'package:ai_usage_bar/data/repositories/usage/dtos/claude_usage_response.dart';
import 'package:ai_usage_bar/domain/models/usage_window.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fixtures.dart';

const _session = Duration(hours: 5);
const _week = Duration(days: 7);

void main() {
  group('ClaudeUsageResponse limits shape', () {
    test('should map the limits array into ordered windows', () {
      // Arrange
      final json = readJsonFixture('claude/usage_limits.json');

      // Act
      final response = ClaudeUsageResponse.fromJson(json);

      // Assert
      expect(response.toWindows(), [
        UsageWindow(
          id: '5_hour',
          label: '5-hour',
          kind: UsageWindowKind.session,
          usedPercent: 54,
          resetsAt: DateTime.utc(2026, 1, 14, 7, 0, 0, 248, 722),
          duration: _session,
        ),
        UsageWindow(
          id: 'weekly',
          label: 'Weekly',
          kind: UsageWindowKind.weekly,
          usedPercent: 31,
          resetsAt: DateTime.utc(2026, 1, 19, 3),
          duration: _week,
        ),
        UsageWindow(
          id: 'weekly_opus',
          label: 'Weekly · Opus',
          kind: UsageWindowKind.weekly,
          usedPercent: 12.5,
          resetsAt: DateTime.utc(2026, 1, 19, 3, 0, 0, 248, 750),
          duration: _week,
        ),
        UsageWindow(
          id: 'weekly_sonnet_4_5',
          label: 'Weekly · Sonnet 4.5',
          kind: UsageWindowKind.weekly,
          usedPercent: 40,
          resetsAt: DateTime.utc(2026, 1, 19, 3),
          duration: _week,
        ),
        const UsageWindow(
          id: 'weekly_oauth_apps',
          label: 'Weekly · OAuth apps',
          kind: UsageWindowKind.weekly,
          usedPercent: 100,
          duration: _week,
        ),
        const UsageWindow(
          id: 'monthly_extra',
          label: 'Monthly extra',
          kind: UsageWindowKind.other,
          usedPercent: 0,
        ),
      ]);
      expect(response.isLimitReached, isFalse);
    });

    final scopeCases = <({String description, Object? scope, String label})>[
      (
        description: 'a known string id',
        scope: 'sonnet',
        label: 'Weekly · Sonnet',
      ),
      (
        description: 'an unknown string',
        scope: 'claude_code',
        label: 'Weekly · Claude code',
      ),
      (
        description: 'a model string',
        scope: {'model': 'opus'},
        label: 'Weekly · Opus',
      ),
      (
        description: 'a surface object with a name',
        scope: {
          'surface': {'name': 'Claude Code'},
        },
        label: 'Weekly · Claude Code',
      ),
      (
        description: 'a product object with only an id',
        scope: {
          'product': {'id': 'omelette'},
        },
        label: 'Weekly · Design',
      ),
      (
        description: 'a feature object with a display name',
        scope: {
          'feature': {'display_name': 'Research', 'id': 'research_v2'},
        },
        label: 'Weekly · Research',
      ),
      (
        description: 'model before feature',
        scope: {'feature': 'research', 'model': 'opus'},
        label: 'Weekly · Opus',
      ),
      (
        description: 'an empty object',
        scope: <String, Object?>{},
        label: 'Weekly',
      ),
      (description: 'a number', scope: 7, label: 'Weekly'),
    ];

    for (final testCase in scopeCases) {
      test('should label a scope given as ${testCase.description}', () {
        // Arrange
        final json = {
          'limits': [
            {
              'kind': 'weekly_scoped',
              'group': 'weekly',
              'percent': 10,
              'scope': testCase.scope,
            },
          ],
        };

        // Act
        final windows = ClaudeUsageResponse.fromJson(json).toWindows();

        // Assert
        expect(windows.single.label, testCase.label);
      });
    }

    final groupCases =
        <
          ({
            String description,
            Map<String, Object?> entry,
            String label,
            UsageWindowKind kind,
          })
        >[
          (
            description: 'session from the kind when the group is missing',
            entry: {'kind': 'session', 'percent': 1},
            label: '5-hour',
            kind: UsageWindowKind.session,
          ),
          (
            description: 'weekly from the kind when the group is unknown',
            entry: {'kind': 'weekly_all', 'group': 'mystery', 'percent': 1},
            label: 'Weekly',
            kind: UsageWindowKind.weekly,
          ),
          (
            description: 'weekly from the group when the kind is missing',
            entry: {'group': 'weekly', 'percent': 1},
            label: 'Weekly',
            kind: UsageWindowKind.weekly,
          ),
          (
            description: 'other with a fallback label when both are missing',
            entry: {'percent': 1},
            label: 'Limit',
            kind: UsageWindowKind.other,
          ),
        ];

    for (final testCase in groupCases) {
      test('should classify ${testCase.description}', () {
        // Arrange
        final json = {
          'limits': [testCase.entry],
        };

        // Act
        final window = ClaudeUsageResponse.fromJson(json).toWindows().single;

        // Assert
        expect(window.label, testCase.label);
        expect(window.kind, testCase.kind);
      });
    }
  });

  group('ClaudeUsageResponse legacy shape', () {
    test('should map five_hour and seven_day and skip nulls', () {
      // Arrange
      final json = readJsonFixture('claude/usage_legacy.json');

      // Act
      final response = ClaudeUsageResponse.fromJson(json);

      // Assert
      expect(response.toWindows(), [
        UsageWindow(
          id: '5_hour',
          label: '5-hour',
          kind: UsageWindowKind.session,
          usedPercent: 54,
          resetsAt: DateTime.utc(2026, 1, 14, 7, 0, 0, 248, 722),
          duration: _session,
        ),
        UsageWindow(
          id: 'weekly',
          label: 'Weekly',
          kind: UsageWindowKind.weekly,
          usedPercent: 31,
          resetsAt: DateTime.utc(2026, 1, 19, 3, 0, 0, 248, 750),
          duration: _week,
        ),
      ]);
      expect(response.isLimitReached, isFalse);
    });

    final scopedKeyCases = [
      (key: 'seven_day_opus', id: 'weekly_opus', label: 'Weekly · Opus'),
      (key: 'seven_day_sonnet', id: 'weekly_sonnet', label: 'Weekly · Sonnet'),
      (
        key: 'seven_day_oauth_apps',
        id: 'weekly_oauth_apps',
        label: 'Weekly · OAuth apps',
      ),
      (
        key: 'seven_day_omelette',
        id: 'weekly_design',
        label: 'Weekly · Design',
      ),
      (
        key: 'seven_day_cowork_beta',
        id: 'weekly_cowork_beta',
        label: 'Weekly · Cowork beta',
      ),
    ];

    for (final testCase in scopedKeyCases) {
      test('should label ${testCase.key} as "${testCase.label}"', () {
        // Arrange
        final json = {
          testCase.key: {'utilization': 12, 'resets_at': null},
        };

        // Act
        final window = ClaudeUsageResponse.fromJson(json).toWindows().single;

        // Assert
        expect(
          window,
          UsageWindow(
            id: testCase.id,
            label: testCase.label,
            kind: UsageWindowKind.weekly,
            usedPercent: 12,
            duration: _week,
          ),
        );
      });
    }

    test('should order session first, then weekly, then scoped', () {
      // Arrange
      final json = {
        'seven_day_opus': {'utilization': 3},
        'seven_day': {'utilization': 2},
        'seven_day_sonnet': {'utilization': 4},
        'five_hour': {'utilization': 1},
      };

      // Act
      final windows = ClaudeUsageResponse.fromJson(json).toWindows();

      // Assert
      expect(windows.map((window) => window.label), [
        '5-hour',
        'Weekly',
        'Weekly · Opus',
        'Weekly · Sonnet',
      ]);
    });

    final percentCases =
        <({String description, Object? value, double? expected})>[
          (description: 'an int', value: 54, expected: 54),
          (description: 'a double', value: 54.5, expected: 54.5),
          (description: 'a numeric string', value: '54.5', expected: 54.5),
          (description: 'a value above 100', value: 140, expected: 100),
          (description: 'a negative value', value: -3, expected: 0),
          (description: 'a non-numeric string', value: 'abc', expected: null),
          (description: 'null', value: null, expected: null),
        ];

    for (final testCase in percentCases) {
      test('should read utilization given as ${testCase.description}', () {
        // Arrange
        final json = {
          'five_hour': {'utilization': testCase.value},
        };

        // Act
        final windows = ClaudeUsageResponse.fromJson(json).toWindows();

        // Assert
        expect(windows.map((window) => window.usedPercent), [
          ?testCase.expected,
        ]);
      });
    }

    final resetCases =
        <({String description, Object? value, DateTime? expected})>[
          (
            description: 'ISO-8601 with microseconds',
            value: '2026-01-14T07:00:00.248722+00:00',
            expected: DateTime.utc(2026, 1, 14, 7, 0, 0, 248, 722),
          ),
          (
            description: 'ISO-8601 with Z',
            value: '2026-01-14T07:00:00Z',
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
          (description: 'garbage', value: 'later', expected: null),
          (description: 'null', value: null, expected: null),
        ];

    for (final testCase in resetCases) {
      test('should read resets_at given as ${testCase.description}', () {
        // Arrange
        final json = {
          'five_hour': {'utilization': 10, 'resets_at': testCase.value},
        };

        // Act
        final window = ClaudeUsageResponse.fromJson(json).toWindows().single;

        // Assert
        expect(window.resetsAt, testCase.expected);
      });
    }
  });

  group('ClaudeUsageResponse shape selection', () {
    final cases =
        <
          ({String description, Map<String, Object?> json, List<String> labels})
        >[
          (
            description: 'legacy keys when the limits array is empty',
            json: {
              'limits': <Object?>[],
              'five_hour': {'utilization': 1},
            },
            labels: ['5-hour'],
          ),
          (
            description: 'legacy keys when no limit entry has a number',
            json: {
              'limits': [
                {'kind': 'session', 'percent': null},
                'not-an-object',
              ],
              'seven_day': {'utilization': 2},
            },
            labels: ['Weekly'],
          ),
          (
            description: 'no windows when every known key is null',
            json: {
              'five_hour': null,
              'seven_day': null,
              'seven_day_opus': null,
            },
            labels: [],
          ),
          (
            description: 'no windows for an empty limits array alone',
            json: {'limits': <Object?>[]},
            labels: [],
          ),
        ];

    for (final testCase in cases) {
      test('should use ${testCase.description}', () {
        // Act
        final windows = ClaudeUsageResponse.fromJson(testCase.json).toWindows();

        // Assert
        expect(windows.map((window) => window.label), testCase.labels);
      });
    }

    final invalidCases = <({String description, Map<String, Object?> json})>[
      (description: 'an empty object', json: {}),
      (description: 'only unknown keys', json: {'extra_usage': null, 'foo': 1}),
      (description: 'limits that is not a list', json: {'limits': 'nope'}),
    ];

    for (final testCase in invalidCases) {
      test('should throw FormatException for ${testCase.description}', () {
        // Act
        ClaudeUsageResponse act() =>
            ClaudeUsageResponse.fromJson(testCase.json);

        // Assert
        expect(
          act,
          throwsA(
            isA<FormatException>().having(
              (error) => error.message,
              'message',
              'Unrecognized Claude usage response',
            ),
          ),
        );
      });
    }
  });

  group('ClaudeUsageResponse.isLimitReached', () {
    final cases =
        <({String description, Map<String, Object?> json, bool expected})>[
          (
            description: 'true when the session is at 100%',
            json: {
              'five_hour': {'utilization': 100},
              'seven_day': {'utilization': 40},
            },
            expected: true,
          ),
          (
            description: 'true when the weekly limit is clamped to 100%',
            json: {
              'five_hour': {'utilization': 10},
              'seven_day': {'utilization': 120},
            },
            expected: true,
          ),
          (
            description: 'false when only a scoped weekly limit is at 100%',
            json: {
              'five_hour': {'utilization': 10},
              'seven_day_opus': {'utilization': 100},
            },
            expected: false,
          ),
          (
            description: 'false when every limit is below 100%',
            json: {
              'five_hour': {'utilization': 99.9},
              'seven_day': {'utilization': 50},
            },
            expected: false,
          ),
        ];

    for (final testCase in cases) {
      test('should be ${testCase.description}', () {
        // Act
        final result = ClaudeUsageResponse.fromJson(
          testCase.json,
        ).isLimitReached;

        // Assert
        expect(result, testCase.expected);
      });
    }
  });
}
