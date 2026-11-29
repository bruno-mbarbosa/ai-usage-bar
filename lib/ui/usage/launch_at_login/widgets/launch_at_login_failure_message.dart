import 'package:ai_usage_bar/ui/core/components/message_box.dart';
import 'package:ai_usage_bar/ui/core/theme/usage_colors.dart';
import 'package:ai_usage_bar/ui/usage/launch_at_login/bloc/launch_at_login_state.dart';
import 'package:ai_usage_bar/ui/usage/launch_at_login/utils/launch_at_login_failure_text.dart';
import 'package:flutter/material.dart';

class LaunchAtLoginFailureMessage extends StatelessWidget {
  const LaunchAtLoginFailureMessage({super.key, required this.failure});

  final LaunchAtLoginFailure failure;

  @override
  Widget build(BuildContext context) {
    return MessageBox(
      icon: Icons.error_outline,
      iconColor: UsageColors.of(context).warning,
      message: launchAtLoginFailureText(failure),
    );
  }
}
