import 'package:ai_usage_bar/ui/core/components/menu_row.dart';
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

  final bool isOn;
  final bool isUpdating;

  @override
  Widget build(BuildContext context) {
    return MenuToggleRow(
      label: LaunchAtLoginStrings.openAtLogin,
      value: isOn,
      onChanged: isUpdating ? null : (enabled) => _toggle(context, enabled),
    );
  }

  static void _toggle(BuildContext context, bool enabled) {
    context.read<LaunchAtLoginCubit>().setEnabled(enabled: enabled);
  }
}
