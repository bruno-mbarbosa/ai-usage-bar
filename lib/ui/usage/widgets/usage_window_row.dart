import 'package:ai_usage_bar/domain/models/usage_window.dart';
import 'package:ai_usage_bar/ui/core/theme/app_spacing.dart';
import 'package:ai_usage_bar/ui/core/theme/usage_colors.dart';
import 'package:ai_usage_bar/ui/usage/utils/duration_text.dart';
import 'package:ai_usage_bar/ui/usage/utils/usage_colors_lookup.dart';
import 'package:ai_usage_bar/ui/usage/utils/usage_strings.dart';
import 'package:ai_usage_bar/ui/usage/utils/usage_window_display.dart';
import 'package:ai_usage_bar/ui/usage/widgets/usage_bar.dart';
import 'package:flutter/material.dart';

class UsageWindowRow extends StatelessWidget {
  const UsageWindowRow({super.key, required this.window, required this.now});

  static const _percentScale = 100;

  final UsageWindow window;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final percent = window.displayPercentAt(now).round();
    final barColor = UsageColors.of(context).levelColor(usageLevelFor(percent));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _WindowHeadline(label: window.label, percent: percent),
        const SizedBox(height: AppSpacing.xs),
        UsageBar(fraction: percent / _percentScale, color: barColor),
        if (_resetText() case final resetText?) ...[
          const SizedBox(height: AppSpacing.xs),
          _SecondaryText(resetText),
        ],
      ],
    );
  }

  String? _resetText() {
    final resetsAt = window.resetsAt;
    if (resetsAt == null) return null;
    if (window.hasResetBy(now)) return UsageStrings.resetting;
    return UsageStrings.resetsIn(formatCountdown(resetsAt.difference(now)));
  }
}

class _WindowHeadline extends StatelessWidget {
  const _WindowHeadline({required this.label, required this.percent});

  final String label;
  final int percent;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: textTheme.bodyMedium,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(UsageStrings.usedPercent(percent), style: textTheme.bodySmall),
      ],
    );
  }
}

class _SecondaryText extends StatelessWidget {
  const _SecondaryText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.labelSmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}
