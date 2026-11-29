import 'package:ai_usage_bar/data/repositories/usage/dtos/claude_profile_response.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fixtures.dart';

void main() {
  group('ClaudeProfileResponse.fromJson', () {
    final cases =
        <
          ({
            String description,
            Map<String, Object?> json,
            String? email,
            String? planName,
          })
        >[
          (
            description: 'email and plan display name from the fixture',
            json: readJsonFixture('claude/profile.json'),
            email: 'claude-user@example.com',
            planName: 'Max (5x)',
          ),
          (
            description: 'email_address when email is missing',
            json: {
              'account': {'email_address': 'alt@example.com'},
            },
            email: 'alt@example.com',
            planName: null,
          ),
          (
            description: 'plan from organization type and tier',
            json: {
              'organization': {
                'organization_type': 'claude_max',
                'rate_limit_tier': 'default_claude_max_20x',
              },
            },
            email: null,
            planName: 'Max · 20x',
          ),
          (
            description:
                'plan from organization type when the display name is blank',
            json: {
              'organization': {
                'plan_display_name': ' ',
                'organization_type': 'claude_pro',
              },
            },
            email: null,
            planName: 'Pro',
          ),
          (
            description: 'nothing when account and organization are missing',
            json: {'unexpected': true},
            email: null,
            planName: null,
          ),
          (
            description:
                'nothing when account and organization have wrong types',
            json: {'account': 'user@example.com', 'organization': 5},
            email: null,
            planName: null,
          ),
        ];

    for (final testCase in cases) {
      test('should read ${testCase.description}', () {
        // Act
        final result = ClaudeProfileResponse.fromJson(testCase.json);

        // Assert
        expect(result.email, testCase.email);
        expect(result.planName, testCase.planName);
      });
    }
  });
}
