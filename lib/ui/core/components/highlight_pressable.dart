import 'package:ai_usage_bar/ui/core/theme/app_opacity.dart';
import 'package:ai_usage_bar/ui/core/theme/app_radius.dart';
import 'package:flutter/material.dart';

/// A borderless pressable area with a soft rounded highlight while hovered,
/// focused or pressed, and no ripple. Disabled when [onPressed] is null.
/// Adds no semantics role: wrap it to announce a button or a toggle.
class HighlightPressable extends StatefulWidget {
  const HighlightPressable({
    super.key,
    required this.onPressed,
    required this.child,
  });

  final VoidCallback? onPressed;
  final Widget child;

  @override
  State<HighlightPressable> createState() => _HighlightPressableState();
}

class _HighlightPressableState extends State<HighlightPressable> {
  late final Map<Type, Action<Intent>> _actions = {
    ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: _activate),
    ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
      onInvoke: _activate,
    ),
  };

  bool _isHovered = false;
  bool _isFocused = false;
  bool _isPressed = false;

  bool get _isEnabled => widget.onPressed != null;

  @override
  void didUpdateWidget(HighlightPressable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isEnabled) _isPressed = false;
  }

  @override
  Widget build(BuildContext context) {
    return FocusableActionDetector(
      enabled: _isEnabled,
      actions: _actions,
      onShowFocusHighlight: (isFocused) =>
          setState(() => _isFocused = isFocused),
      child: MouseRegion(
        onEnter: (_) => _setHovered(true),
        onExit: (_) => _setHovered(false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: _isEnabled ? (_) => _setPressed(true) : null,
          onTapUp: _isEnabled ? (_) => _setPressed(false) : null,
          onTapCancel: _isEnabled ? () => _setPressed(false) : null,
          onTap: widget.onPressed,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: _highlightColor(),
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }

  Color? _highlightColor() {
    if (!_isEnabled) return null;
    final color = Theme.of(context).colorScheme.onSurface;
    if (_isPressed) return color.withValues(alpha: AppOpacity.pressed);
    if (_isHovered || _isFocused) {
      return color.withValues(alpha: AppOpacity.hover);
    }
    return null;
  }

  void _setHovered(bool isHovered) {
    if (_isHovered == isHovered) return;
    setState(() => _isHovered = isHovered);
  }

  void _setPressed(bool isPressed) {
    if (_isPressed == isPressed) return;
    setState(() => _isPressed = isPressed);
  }

  void _activate(Intent intent) {
    widget.onPressed?.call();
  }
}
