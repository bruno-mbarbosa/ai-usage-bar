import 'package:ai_usage_bar/ui/core/theme/app_spacing.dart';
import 'package:ai_usage_bar/ui/usage/launch_at_login/bloc/launch_at_login_cubit.dart';
import 'package:ai_usage_bar/ui/usage/launch_at_login/utils/launch_at_login_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class LaunchAtLoginSwitch extends StatelessWidget {
  const LaunchAtLoginSwitch({
    super.key,
    required this.isOn,
    required this.isUpdating,
  });

  static const _switchSize = Size(36, 22);

  final bool isOn;
  final bool isUpdating;

  @override
  Widget build(BuildContext context) {
    final onChanged = isUpdating
        ? null
        : (bool enabled) => _toggle(context, enabled);
    return MergeSemantics(
      child: Row(
        children: [
          SizedBox.fromSize(
            size: _switchSize,
            child: FittedBox(
              child: Switch.adaptive(
                value: isOn,
                onChanged: onChanged,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: GestureDetector(
              onTap: onChanged == null ? null : () => onChanged(!isOn),
              child: Text(
                LaunchAtLoginStrings.openAtLogin,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static void _toggle(BuildContext context, bool enabled) {
    context.read<LaunchAtLoginCubit>().setEnabled(enabled: enabled);
  }
}
