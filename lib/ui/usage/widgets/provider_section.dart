import 'package:ai_usage_bar/domain/models/provider_usage.dart';
import 'package:ai_usage_bar/domain/models/usage_provider.dart';
import 'package:ai_usage_bar/domain/models/usage_window.dart';
import 'package:ai_usage_bar/ui/core/theme/app_spacing.dart';
import 'package:ai_usage_bar/ui/core/theme/usage_colors.dart';
import 'package:ai_usage_bar/ui/usage/bloc/usage_state.dart';
import 'package:ai_usage_bar/ui/usage/utils/duration_text.dart';
import 'package:ai_usage_bar/ui/usage/utils/email_mask.dart';
import 'package:ai_usage_bar/ui/usage/utils/usage_colors_lookup.dart';
import 'package:ai_usage_bar/ui/usage/utils/usage_provider_labels.dart';
import 'package:ai_usage_bar/ui/usage/utils/usage_strings.dart';
import 'package:ai_usage_bar/ui/usage/widgets/usage_failure_message.dart';
import 'package:ai_usage_bar/ui/usage/widgets/usage_window_row.dart';
import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';

class ProviderSection extends StatelessWidget {
  const ProviderSection({
    super.key,
    required this.provider,
    required this.providerState,
    required this.now,
  });

  static const staleOpacity = 0.5;

  final UsageProvider provider;
  final ProviderUsageState providerState;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final usage = providerState.usage;
    final failure = providerState.failure;
    final accountSummary = usage == null ? null : _accountSummary(usage);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ProviderHeader(provider: provider, usage: usage, now: now),
        if (accountSummary != null) ...[
          const SizedBox(height: AppSpacing.xxs),
          _AccountSummary(accountSummary),
        ],
        if (failure != null) ...[
          const SizedBox(height: AppSpacing.sm),
          UsageFailureMessage(
            failure: failure,
            provider: provider,
            hasData: usage != null,
            retryAt: providerState.retryAt,
            now: now,
          ),
        ],
        if (providerState.isLoading) ...[
          const SizedBox(height: AppSpacing.md),
          _LoadingWindows(now: now),
        ],
        if (usage != null) ...[
          const SizedBox(height: AppSpacing.md),
          Opacity(
            opacity: providerState.isStale ? staleOpacity : 1,
            child: _WindowList(windows: usage.windows, now: now),
          ),
        ],
      ],
    );
  }

  static String? _accountSummary(ProviderUsage usage) {
    final email = usage.accountEmail;
    final parts = [
      usage.planName,
      if (email != null) maskEmail(email),
    ].nonNulls;
    if (parts.isEmpty) return null;
    return parts.join(' · ');
  }
}

class _ProviderHeader extends StatelessWidget {
  const _ProviderHeader({
    required this.provider,
    required this.usage,
    required this.now,
  });

  final UsageProvider provider;
  final ProviderUsage? usage;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final usage = this.usage;
    return Row(
      children: [
        _AccentDot(color: UsageColors.of(context).accentFor(provider)),
        const SizedBox(width: AppSpacing.sm),
        Text(provider.displayName, style: theme.textTheme.titleSmall),
        if (usage != null && usage.isLimitReached) ...[
          const SizedBox(width: AppSpacing.sm),
          const _LimitReachedBadge(),
        ],
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: usage == null
              ? const SizedBox.shrink()
              : Text(
                  UsageStrings.updated(
                    formatElapsed(now.difference(usage.fetchedAt)),
                  ),
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
        ),
      ],
    );
  }
}

class _AccentDot extends StatelessWidget {
  const _AccentDot({required this.color});

  static const _size = 8.0;

  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: _size,
      child: DecoratedBox(
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }
}

class _LimitReachedBadge extends StatelessWidget {
  const _LimitReachedBadge();

  static const _iconSize = 12.0;

  @override
  Widget build(BuildContext context) {
    final color = UsageColors.of(context).critical;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.block, size: _iconSize, color: color),
        const SizedBox(width: AppSpacing.xxs),
        Text(
          UsageStrings.limitReached,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _AccountSummary extends StatelessWidget {
  const _AccountSummary(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class _WindowList extends StatelessWidget {
  const _WindowList({required this.windows, required this.now});

  final List<UsageWindow> windows;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    if (windows.isEmpty) {
      return Text(
        UsageStrings.noWindows,
        style: Theme.of(context).textTheme.bodySmall,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, window) in windows.indexed) ...[
          if (index > 0) const SizedBox(height: AppSpacing.md),
          UsageWindowRow(window: window, now: now),
        ],
      ],
    );
  }
}

class _LoadingWindows extends StatelessWidget {
  const _LoadingWindows({required this.now});

  static const _sessionPlaceholderPercent = 40.0;
  static const _weeklyPlaceholderPercent = 20.0;
  static const _sessionPlaceholderReset = Duration(hours: 3);
  static const _weeklyPlaceholderReset = Duration(days: 3);

  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final usageColors = UsageColors.of(context);
    return Skeletonizer(
      effect: ShimmerEffect(
        baseColor: usageColors.skeletonBase,
        highlightColor: usageColors.skeletonHighlight,
      ),
      child: _WindowList(windows: _placeholderWindows(), now: now),
    );
  }

  List<UsageWindow> _placeholderWindows() {
    return [
      UsageWindow(
        id: 'placeholder_session',
        label: '5-hour',
        kind: UsageWindowKind.session,
        usedPercent: _sessionPlaceholderPercent,
        resetsAt: now.add(_sessionPlaceholderReset),
      ),
      UsageWindow(
        id: 'placeholder_weekly',
        label: 'Weekly',
        kind: UsageWindowKind.weekly,
        usedPercent: _weeklyPlaceholderPercent,
        resetsAt: now.add(_weeklyPlaceholderReset),
      ),
    ];
  }
}
