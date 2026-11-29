import 'package:ai_usage_bar/domain/models/provider_usage.dart';
import 'package:ai_usage_bar/domain/models/usage_provider.dart';
import 'package:ai_usage_bar/domain/models/usage_window.dart';
import 'package:ai_usage_bar/ui/usage/utils/menu_bar_title.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/usage_fixtures.dart';

void main() {
  final now = fixedNow;
  final past = now.subtract(const Duration(minutes: 1));
  final future = now.add(const Duration(hours: 2));

  ProviderUsage claudeWith(List<UsageWindow> windows) =>
      buildUsage(windows: windows);

  ProviderUsage chatGptWith(List<UsageWindow> windows) =>
      buildUsage(provider: UsageProvider.chatGpt, windows: windows);

  group('formatMenuBarTitle', () {
    final cases =
        <
          ({
            String description,
            ProviderUsage? claude,
            ProviderUsage? chatGpt,
            String expected,
          })
        >[
          (
            description: 'a dash for both providers without data',
            claude: null,
            chatGpt: null,
            expected: 'C –% · O –%',
          ),
          (
            description: 'the highest main window for both providers',
            claude: claudeWith([
              buildWindow(usedPercent: 32),
              buildWeeklyWindow(usedPercent: 12),
            ]),
            chatGpt: chatGptWith([
              buildWindow(usedPercent: 4),
              buildWeeklyWindow(usedPercent: 15),
            ]),
            expected: 'C 32% · O 15%',
          ),
          (
            description: 'a dash only for the provider without data',
            claude: null,
            chatGpt: chatGptWith([buildWindow(usedPercent: 15)]),
            expected: 'C –% · O 15%',
          ),
          (
            description: 'rounded percentages',
            claude: claudeWith([buildWindow(usedPercent: 32.5)]),
            chatGpt: chatGptWith([buildWindow(usedPercent: 14.4)]),
            expected: 'C 33% · O 14%',
          ),
          (
            description: 'a session-only plan',
            claude: claudeWith([buildWindow(usedPercent: 61)]),
            chatGpt: null,
            expected: 'C 61% · O –%',
          ),
          (
            description: 'a weekly-only plan',
            claude: claudeWith([buildWeeklyWindow(usedPercent: 47)]),
            chatGpt: null,
            expected: 'C 47% · O –%',
          ),
          (
            description: 'only the first session and weekly windows',
            claude: claudeWith([
              buildWindow(usedPercent: 10),
              buildWeeklyWindow(usedPercent: 20),
              buildWeeklyWindow(usedPercent: 99, label: 'Weekly · Opus'),
              buildWindow(
                id: 'other',
                kind: UsageWindowKind.other,
                usedPercent: 100,
              ),
            ]),
            chatGpt: null,
            expected: 'C 20% · O –%',
          ),
          (
            description: 'a dash when there is no main window',
            claude: claudeWith([
              buildWindow(kind: UsageWindowKind.other, usedPercent: 80),
            ]),
            chatGpt: chatGptWith([]),
            expected: 'C –% · O –%',
          ),
          (
            description: 'zero for a main window whose reset has passed',
            claude: claudeWith([
              buildWindow(usedPercent: 95, resetsAt: past),
              buildWeeklyWindow(usedPercent: 30, resetsAt: future),
            ]),
            chatGpt: chatGptWith([buildWindow(usedPercent: 88, resetsAt: now)]),
            expected: 'C 30% · O 0%',
          ),
          (
            description: 'the usage for a reset still in the future',
            claude: claudeWith([
              buildWindow(usedPercent: 95, resetsAt: future),
            ]),
            chatGpt: null,
            expected: 'C 95% · O –%',
          ),
        ];

    for (final testCase in cases) {
      test('should show ${testCase.description}', () {
        // Act
        final title = formatMenuBarTitle(
          usageByProvider: {
            UsageProvider.claude: testCase.claude,
            UsageProvider.chatGpt: testCase.chatGpt,
          },
          now: now,
        );

        // Assert
        expect(title, testCase.expected);
      });
    }
  });

  group('nextMenuBarTitleRollover', () {
    final soon = now.add(const Duration(minutes: 30));
    final later = now.add(const Duration(hours: 3));
    final cases =
        <
          ({
            String description,
            ProviderUsage? claude,
            ProviderUsage? chatGpt,
            DateTime? expected,
          })
        >[
          (
            description: 'nothing without data',
            claude: null,
            chatGpt: null,
            expected: null,
          ),
          (
            description: 'nothing without reset times',
            claude: claudeWith([buildWindow(), buildWeeklyWindow()]),
            chatGpt: null,
            expected: null,
          ),
          (
            description: 'nothing when every reset has passed',
            claude: claudeWith([buildWindow(resetsAt: past)]),
            chatGpt: chatGptWith([buildWeeklyWindow(resetsAt: now)]),
            expected: null,
          ),
          (
            description: 'the earliest future reset of one provider',
            claude: claudeWith([
              buildWindow(resetsAt: later),
              buildWeeklyWindow(resetsAt: soon),
            ]),
            chatGpt: null,
            expected: soon,
          ),
          (
            description: 'the earliest future reset across providers',
            claude: claudeWith([buildWindow(resetsAt: later)]),
            chatGpt: chatGptWith([
              buildWindow(resetsAt: past),
              buildWeeklyWindow(resetsAt: soon),
            ]),
            expected: soon,
          ),
          (
            description: 'only the first session and weekly windows',
            claude: claudeWith([
              buildWindow(resetsAt: later),
              buildWeeklyWindow(resetsAt: future),
              buildWeeklyWindow(label: 'Weekly · Opus', resetsAt: soon),
              buildWindow(
                id: 'other',
                kind: UsageWindowKind.other,
                resetsAt: soon,
              ),
            ]),
            chatGpt: null,
            expected: future,
          ),
        ];

    for (final testCase in cases) {
      test('should return ${testCase.description}', () {
        // Act
        final rollover = nextMenuBarTitleRollover(
          usageByProvider: {
            UsageProvider.claude: testCase.claude,
            UsageProvider.chatGpt: testCase.chatGpt,
          },
          now: now,
        );

        // Assert
        expect(rollover, testCase.expected);
      });
    }
  });
}
