import 'package:ai_usage_bar/domain/models/usage_failure.dart';
import 'package:ai_usage_bar/domain/models/usage_provider.dart';
import 'package:ai_usage_bar/ui/usage/utils/duration_text.dart';
import 'package:ai_usage_bar/ui/usage/utils/usage_strings.dart';

String usageFailureText(
  UsageFailure failure, {
  required UsageProvider provider,
  required bool hasData,
  required DateTime? retryAt,
  required DateTime now,
}) {
  return switch (failure) {
    NotLoggedInFailure(:final hint) => hint,
    LoginExpiredFailure() => _loginExpiredText(provider),
    RateLimitedFailure() => _rateLimitedText(retryAt, now),
    NetworkFailure() =>
      hasData ? UsageStrings.offlineWithData : UsageStrings.offline,
    UnexpectedResponseFailure(:final statusCode?) =>
      UsageStrings.unexpectedWithStatus(statusCode),
    UnexpectedResponseFailure() => UsageStrings.unexpected,
  };
}

String _loginExpiredText(UsageProvider provider) => switch (provider) {
  UsageProvider.claude => UsageStrings.claudeLoginExpired,
  UsageProvider.chatGpt => UsageStrings.chatGptLoginExpired,
};

String _rateLimitedText(DateTime? retryAt, DateTime now) {
  if (retryAt == null || !retryAt.isAfter(now)) {
    return UsageStrings.rateLimitedRetryingNow;
  }
  return UsageStrings.rateLimitedRetryingIn(
    formatCountdown(retryAt.difference(now)),
  );
}
