import 'package:ai_usage_bar/domain/models/usage_failure.dart';
import 'package:ai_usage_bar/domain/models/usage_provider.dart';
import 'package:ai_usage_bar/ui/usage/bloc/usage_state.dart';
import 'package:ai_usage_bar/ui/usage/utils/duration_text.dart';
import 'package:ai_usage_bar/ui/usage/utils/usage_window_display.dart';

DateTime? nextCardTextChange(UsageState state) {
  return earliestOf([
    for (final provider in UsageProvider.values)
      ..._textChangesOf(state.of(provider), state.now),
  ]);
}

List<DateTime> _textChangesOf(ProviderUsageState providerState, DateTime now) {
  return [
    if (providerState.usage case final usage?) ...[
      now.add(untilElapsedTextChanges(now.difference(usage.fetchedAt))),
      for (final resetsAt in usage.windows.map((w) => w.resetsAt).nonNulls)
        ?_countdownChangeAt(resetsAt, now),
    ],
    if (providerState case ProviderUsageState(
      failure: RateLimitedFailure(),
      :final retryAt?,
    ))
      ?_countdownChangeAt(retryAt, now),
  ];
}

DateTime? _countdownChangeAt(DateTime endsAt, DateTime now) {
  final delay = untilCountdownTextChanges(endsAt.difference(now));
  return delay == null ? null : now.add(delay);
}
