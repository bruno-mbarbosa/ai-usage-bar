import 'package:ai_usage_bar/ui/core/theme/app_opacity.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// A small switch styled like the macOS one, with the system blue track when
/// on. Disabled when [onChanged] is null.
class AppSwitch extends StatelessWidget {
  const AppSwitch({super.key, required this.value, required this.onChanged});

  static const _size = Size(32, 18);
  static const _toggleDuration = Duration(milliseconds: 150);

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    return Semantics(
      container: true,
      toggled: value,
      enabled: onChanged != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onChanged == null ? null : () => onChanged(!value),
        child: Opacity(
          opacity: onChanged == null ? AppOpacity.disabled : 1,
          child: _SwitchTrack(isOn: value),
        ),
      ),
    );
  }
}

class _SwitchTrack extends StatelessWidget {
  const _SwitchTrack({required this.isOn});

  static const _knobInset = 1.5;

  final bool isOn;

  @override
  Widget build(BuildContext context) {
    final color = isOn
        ? CupertinoColors.systemBlue
        : CupertinoColors.systemFill;
    return AnimatedContainer(
      duration: AppSwitch._toggleDuration,
      width: AppSwitch._size.width,
      height: AppSwitch._size.height,
      padding: const EdgeInsets.all(_knobInset),
      decoration: BoxDecoration(
        color: CupertinoDynamicColor.resolve(color, context),
        borderRadius: BorderRadius.circular(AppSwitch._size.height / 2),
      ),
      child: AnimatedAlign(
        duration: AppSwitch._toggleDuration,
        curve: Curves.easeOut,
        alignment: isOn ? Alignment.centerRight : Alignment.centerLeft,
        child: const _SwitchKnob(),
      ),
    );
  }
}

class _SwitchKnob extends StatelessWidget {
  const _SwitchKnob();

  static const _shadowOpacity = 0.3;
  static const _shadowBlurRadius = 1.0;
  static const _shadowOffset = Offset(0, 0.5);

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: CupertinoColors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Theme.of(
                context,
              ).colorScheme.shadow.withValues(alpha: _shadowOpacity),
              blurRadius: _shadowBlurRadius,
              offset: _shadowOffset,
            ),
          ],
        ),
      ),
    );
  }
}
