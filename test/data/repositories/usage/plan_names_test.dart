import 'package:ai_usage_bar/data/repositories/usage/plan_names.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('claudePlanName', () {
    final cases = <({String? type, String? tier, String? expected})>[
      (type: 'max', tier: 'default_claude_max_20x', expected: 'Max · 20x'),
      (type: 'claude_max', tier: 'default_claude_max_5x', expected: 'Max · 5x'),
      (type: 'MAX', tier: 'DEFAULT_CLAUDE_MAX_20X', expected: 'Max · 20x'),
      (type: 'pro', tier: null, expected: 'Pro'),
      (type: 'claude_pro', tier: 'default_claude_ai', expected: 'Pro'),
      (type: 'team', tier: null, expected: 'Team'),
      (type: 'enterprise', tier: null, expected: 'Enterprise'),
      (type: 'free', tier: null, expected: 'Free'),
      (type: 'ultra_plus', tier: null, expected: 'Ultra plus'),
      (type: null, tier: 'default_claude_max_20x', expected: null),
      (type: '  ', tier: null, expected: null),
    ];

    for (final testCase in cases) {
      test('should return ${testCase.expected} for '
          '${testCase.type} / ${testCase.tier}', () {
        // Act
        final result = claudePlanName(
          subscriptionType: testCase.type,
          rateLimitTier: testCase.tier,
        );

        // Assert
        expect(result, testCase.expected);
      });
    }
  });

  group('chatGptPlanName', () {
    final cases = <({String? type, String? expected})>[
      (type: 'free', expected: 'Free'),
      (type: 'plus', expected: 'Plus'),
      (type: 'pro', expected: 'Pro'),
      (type: 'team', expected: 'Team'),
      (type: 'business', expected: 'Business'),
      (type: 'enterprise', expected: 'Enterprise'),
      (type: 'edu', expected: 'Edu'),
      (type: 'PLUS', expected: 'Plus'),
      (type: 'go', expected: 'Go'),
      (type: null, expected: null),
      (type: '', expected: null),
    ];

    for (final testCase in cases) {
      test('should return ${testCase.expected} for ${testCase.type}', () {
        // Act
        final result = chatGptPlanName(testCase.type);

        // Assert
        expect(result, testCase.expected);
      });
    }
  });
}
