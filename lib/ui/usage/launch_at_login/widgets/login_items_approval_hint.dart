import 'package:ai_usage_bar/ui/core/components/message_box.dart';
import 'package:ai_usage_bar/ui/usage/launch_at_login/bloc/launch_at_login_cubit.dart';
import 'package:ai_usage_bar/ui/usage/launch_at_login/utils/launch_at_login_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class LoginItemsApprovalHint extends StatelessWidget {
  const LoginItemsApprovalHint({super.key});

  @override
  Widget build(BuildContext context) {
    return MessageBox(
      icon: Icons.info_outline,
      message: LaunchAtLoginStrings.approvalHint,
      action: TextButton(
        style: TextButton.styleFrom(
          padding: EdgeInsets.zero,
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.compact,
        ),
        onPressed: () =>
            context.read<LaunchAtLoginCubit>().openLoginItemsSettings(),
        child: const Text(LaunchAtLoginStrings.openLoginItems),
      ),
    );
  }
}
