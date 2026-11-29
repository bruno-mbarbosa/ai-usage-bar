import 'package:ai_usage_bar/ui/core/theme/app_spacing.dart';
import 'package:ai_usage_bar/ui/usage/bloc/usage_cubit.dart';
import 'package:ai_usage_bar/ui/usage/launch_at_login/bloc/launch_at_login_cubit.dart';
import 'package:ai_usage_bar/ui/usage/launch_at_login/bloc/launch_at_login_state.dart';
import 'package:ai_usage_bar/ui/usage/launch_at_login/widgets/launch_at_login_failure_message.dart';
import 'package:ai_usage_bar/ui/usage/launch_at_login/widgets/launch_at_login_switch.dart';
import 'package:ai_usage_bar/ui/usage/launch_at_login/widgets/login_items_approval_hint.dart';
import 'package:ai_usage_bar/ui/usage/utils/usage_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class CardFooter extends StatelessWidget {
  const CardFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LaunchAtLoginCubit, LaunchAtLoginState>(
      builder: (context, state) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: state.isSupported
                    ? LaunchAtLoginSwitch(
                        isOn: state.isOn,
                        isUpdating: state.isUpdating,
                      )
                    : const SizedBox.shrink(),
              ),
              const _QuitButton(),
            ],
          ),
          if (state.requiresApproval) ...[
            const SizedBox(height: AppSpacing.sm),
            const LoginItemsApprovalHint(),
          ],
          if (state.failure case final failure?) ...[
            const SizedBox(height: AppSpacing.sm),
            LaunchAtLoginFailureMessage(failure: failure),
          ],
        ],
      ),
    );
  }
}

class _QuitButton extends StatelessWidget {
  const _QuitButton();

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: () => context.read<UsageCubit>().quit(),
      icon: const Icon(Icons.power_settings_new),
      label: const Text(UsageStrings.quit),
    );
  }
}
