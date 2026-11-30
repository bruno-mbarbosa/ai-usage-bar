import 'package:ai_usage_bar/ui/core/components/app_switch.dart';
import 'package:ai_usage_bar/ui/core/components/highlight_pressable.dart';
import 'package:ai_usage_bar/ui/core/theme/app_opacity.dart';
import 'package:ai_usage_bar/ui/core/theme/app_spacing.dart';
import 'package:flutter/material.dart';

/// A full-width button row styled like a macOS menu item, with an optional
/// keyboard [shortcut] hint on the right. Disabled when [onPressed] is null.
class MenuRow extends StatelessWidget {
  const MenuRow({
    super.key,
    required this.label,
    required this.onPressed,
    this.shortcut,
  });

  /// The gap between the row's edge, where its highlight starts, and its
  /// label. Content that lines up with the label is inset by this much.
  static const labelInset = AppSpacing.sm;

  final String label;
  final VoidCallback? onPressed;
  final String? shortcut;

  @override
  Widget build(BuildContext context) {
    final shortcut = this.shortcut;
    final isEnabled = onPressed != null;
    return Semantics(
      container: true,
      button: true,
      enabled: isEnabled,
      child: _MenuRowFrame(
        label: label,
        onPressed: onPressed,
        trailing: shortcut == null
            ? null
            : _ShortcutHint(shortcut: shortcut, isEnabled: isEnabled),
      ),
    );
  }
}

/// A row styled like [MenuRow] with an [AppSwitch] on the right, announced
/// as one toggle. A click anywhere on the row flips [value]. Disabled when
/// [onChanged] is null.
class MenuToggleRow extends StatelessWidget {
  const MenuToggleRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    return MergeSemantics(
      child: _MenuRowFrame(
        label: label,
        onPressed: onChanged == null ? null : () => onChanged(!value),
        trailing: AppSwitch(value: value, onChanged: onChanged),
      ),
    );
  }
}

class _MenuRowFrame extends StatelessWidget {
  const _MenuRowFrame({
    required this.label,
    required this.onPressed,
    required this.trailing,
  });

  static const _minHeight = 24.0;
  static const _padding = EdgeInsets.symmetric(
    horizontal: MenuRow.labelInset,
    vertical: AppSpacing.xxs,
  );

  final String label;
  final VoidCallback? onPressed;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return HighlightPressable(
      onPressed: onPressed,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: _minHeight),
        child: Padding(
          padding: _padding,
          child: Row(
            children: [
              Expanded(
                child: _MenuText(
                  text: label,
                  color: Theme.of(context).colorScheme.onSurface,
                  isEnabled: onPressed != null,
                ),
              ),
              if (trailing case final trailing?) ...[
                const SizedBox(width: AppSpacing.md),
                trailing,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ShortcutHint extends StatelessWidget {
  const _ShortcutHint({required this.shortcut, required this.isEnabled});

  final String shortcut;
  final bool isEnabled;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: _MenuText(
        text: shortcut,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        isEnabled: isEnabled,
      ),
    );
  }
}

class _MenuText extends StatelessWidget {
  const _MenuText({
    required this.text,
    required this.color,
    required this.isEnabled,
  });

  static const _fontSize = 13.0;

  final String text;
  final Color color;
  final bool isEnabled;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
        fontSize: _fontSize,
        letterSpacing: 0,
        color: isEnabled ? color : color.withValues(alpha: AppOpacity.disabled),
      ),
    );
  }
}
