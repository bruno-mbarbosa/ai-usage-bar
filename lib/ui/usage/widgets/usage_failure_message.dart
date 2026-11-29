import 'package:ai_usage_bar/domain/models/usage_failure.dart';
import 'package:ai_usage_bar/domain/models/usage_provider.dart';
import 'package:ai_usage_bar/ui/core/components/message_box.dart';
import 'package:ai_usage_bar/ui/core/theme/usage_colors.dart';
import 'package:ai_usage_bar/ui/usage/utils/usage_failure_text.dart';
import 'package:flutter/material.dart';

class UsageFailureMessage extends StatelessWidget {
  const UsageFailureMessage({
    super.key,
    required this.failure,
    required this.provider,
    required this.hasData,
    required this.retryAt,
    required this.now,
  });

  final UsageFailure failure;
  final UsageProvider provider;
  final bool hasData;
  final DateTime? retryAt;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    return MessageBox(
      icon: _iconFor(failure),
      iconColor: failure is UnexpectedResponseFailure
          ? UsageColors.of(context).warning
          : null,
      message: usageFailureText(
        failure,
        provider: provider,
        hasData: hasData,
        retryAt: retryAt,
        now: now,
      ),
    );
  }

  static IconData _iconFor(UsageFailure failure) => switch (failure) {
    NotLoggedInFailure() => Icons.login,
    LoginExpiredFailure() => Icons.key_outlined,
    RateLimitedFailure() => Icons.hourglass_empty,
    NetworkFailure() => Icons.wifi_off,
    UnexpectedResponseFailure() => Icons.error_outline,
  };
}
