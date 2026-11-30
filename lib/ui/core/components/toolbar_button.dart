import 'package:ai_usage_bar/ui/core/components/highlight_pressable.dart';
import 'package:ai_usage_bar/ui/core/theme/app_opacity.dart';
import 'package:flutter/material.dart';

/// A borderless icon button styled like a macOS toolbar button, labelled by
/// [tooltip]. Disabled when [onPressed] is null.
class ToolbarButton extends StatelessWidget {
  const ToolbarButton({
    super.key,
    required this.tooltip,
    required this.onPressed,
    required this.child,
  });

  final String tooltip;
  final VoidCallback? onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      enabled: onPressed != null,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        excludeFromSemantics: true,
        child: HighlightPressable(
          onPressed: onPressed,
          child: _ToolbarIcon(isEnabled: onPressed != null, child: child),
        ),
      ),
    );
  }
}

class _ToolbarIcon extends StatelessWidget {
  const _ToolbarIcon({required this.isEnabled, required this.child});

  static const _size = 28.0;
  static const _iconSize = 18.0;

  final bool isEnabled;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return SizedBox.square(
      dimension: _size,
      child: IconTheme.merge(
        data: IconThemeData(
          size: _iconSize,
          color: isEnabled
              ? color
              : color.withValues(alpha: AppOpacity.disabled),
        ),
        child: Center(child: child),
      ),
    );
  }
}
