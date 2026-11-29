import 'package:ai_usage_bar/domain/models/usage_failure.dart';
import 'package:ai_usage_bar/domain/models/usage_provider.dart';
import 'package:ai_usage_bar/ui/core/theme/app_radius.dart';
import 'package:ai_usage_bar/ui/core/theme/app_spacing.dart';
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

  static const _iconSize = 16.0;

  final UsageFailure failure;
  final UsageProvider provider;
  final bool hasData;
  final DateTime? retryAt;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final usageColors = UsageColors.of(context);
    final iconColor = failure is UnexpectedResponseFailure
        ? usageColors.warning
        : theme.colorScheme.onSurfaceVariant;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: usageColors.messageBackground,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(_iconFor(failure), size: _iconSize, color: iconColor),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                usageFailureText(
                  failure,
                  provider: provider,
                  hasData: hasData,
                  retryAt: retryAt,
                  now: now,
                ),
                style: theme.textTheme.bodySmall,
              ),
            ),
          ],
        ),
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
