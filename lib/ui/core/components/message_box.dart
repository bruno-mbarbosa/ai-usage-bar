import 'package:ai_usage_bar/ui/core/theme/app_radius.dart';
import 'package:ai_usage_bar/ui/core/theme/app_spacing.dart';
import 'package:ai_usage_bar/ui/core/theme/usage_colors.dart';
import 'package:flutter/material.dart';

/// A tinted box with an icon, a short message and an optional [action]
/// shown under the message.
class MessageBox extends StatelessWidget {
  const MessageBox({
    super.key,
    required this.icon,
    required this.message,
    this.iconColor,
    this.action,
  });

  static const _iconSize = 16.0;

  final IconData icon;
  final String message;
  final Color? iconColor;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: UsageColors.of(context).messageBackground,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              size: _iconSize,
              color: iconColor ?? theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(message, style: theme.textTheme.bodySmall),
                  ?action,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
