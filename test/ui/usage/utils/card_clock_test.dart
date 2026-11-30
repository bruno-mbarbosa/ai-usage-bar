import 'package:ai_usage_bar/domain/models/usage_failure.dart';
import 'package:ai_usage_bar/domain/models/usage_provider.dart';
import 'package:ai_usage_bar/domain/models/usage_window.dart';
import 'package:ai_usage_bar/ui/usage/bloc/usage_state.dart';
import 'package:ai_usage_bar/ui/usage/utils/card_clock.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/usage_fixtures.dart';

void main() {
  final now = fixedNow;
  const rateLimited = RateLimitedFailure();

  UsageState stateWith({
    ProviderUsageState claude = const ProviderUsageState(),
    ProviderUsageState chatGpt = const ProviderUsageState(),
  }) {
    return UsageState(
      providers: {UsageProvider.claude: claude, UsageProvider.chatGpt: chatGpt},
      now: now,
    );
  }

  ProviderUsageState fetchedWith({
    UsageProvider provider = UsageProvider.claude,
    Duration age = Duration.zero,
    List<UsageWindow>? windows,
  }) {
    return ProviderUsageState(
      usage: buildUsage(
        provider: provider,
        fetchedAt: now.subtract(age),
        windows: windows,
      ),
    );
  }

  group('nextCardTextChange', () {
    final cases =
        <({String description, UsageState state, DateTime? expected})>[
          (
            description: 'nothing while both providers load',
            state: UsageState.initial(now: now),
            expected: null,
          ),
          (
            description: 'the "Updated" label of fresh data',
            state: stateWith(claude: fetchedWith()),
            expected: now.add(const Duration(minutes: 1)),
          ),
          (
            description: 'the hourly "Updated" label of an old snapshot',
            state: stateWith(
              claude: fetchedWith(age: const Duration(hours: 1, minutes: 20)),
            ),
            expected: now.add(const Duration(minutes: 40)),
          ),
          (
            description: 'the earliest "Updated" label across providers',
            state: stateWith(
              claude: fetchedWith(age: const Duration(hours: 2, minutes: 30)),
              chatGpt: fetchedWith(
                provider: UsageProvider.chatGpt,
                age: const Duration(seconds: 10),
              ),
            ),
            expected: now.add(const Duration(seconds: 50)),
          ),
          (
            description: 'a reset countdown that changes before the label',
            state: stateWith(
              claude: fetchedWith(
                windows: [
                  buildWindow(
                    resetsAt: now.add(
                      const Duration(hours: 3, minutes: 12, seconds: 30),
                    ),
                  ),
                ],
              ),
            ),
            expected: now.add(const Duration(seconds: 29, microseconds: 1)),
          ),
          (
            description: 'the reset of a window in its last minute',
            state: stateWith(
              claude: fetchedWith(
                windows: [
                  buildWindow(resetsAt: now.add(const Duration(seconds: 30))),
                ],
              ),
            ),
            expected: now.add(const Duration(seconds: 30)),
          ),
          (
            description: 'a window other than the main ones',
            state: stateWith(
              claude: fetchedWith(
                windows: [
                  buildWindow(resetsAt: now.add(const Duration(hours: 4))),
                  buildWeeklyWindow(resetsAt: now.add(const Duration(days: 5))),
                  buildWindow(
                    id: 'other',
                    kind: UsageWindowKind.other,
                    resetsAt: now.add(const Duration(seconds: 20)),
                  ),
                ],
              ),
            ),
            expected: now.add(const Duration(seconds: 20)),
          ),
          (
            description: 'only the label once every window has reset',
            state: stateWith(
              claude: fetchedWith(
                windows: [
                  buildWindow(
                    resetsAt: now.subtract(const Duration(minutes: 1)),
                  ),
                ],
              ),
            ),
            expected: now.add(const Duration(minutes: 1)),
          ),
          (
            description: 'the rate-limit retry countdown',
            state: stateWith(
              claude: ProviderUsageState(
                failure: rateLimited,
                retryAt: now.add(const Duration(seconds: 40)),
              ),
            ),
            expected: now.add(const Duration(seconds: 40)),
          ),
          (
            description: 'nothing from a retry that is due',
            state: stateWith(
              claude: ProviderUsageState(
                failure: rateLimited,
                isFetching: true,
                retryAt: now,
              ),
            ),
            expected: null,
          ),
        ];

    for (final testCase in cases) {
      test('should return ${testCase.description}', () {
        // Act
        final changeAt = nextCardTextChange(testCase.state);

        // Assert
        expect(changeAt, testCase.expected);
      });
    }
  });
}
