import 'package:ai_usage_bar/ui/core/components/menu_row.dart';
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
          if (state.isSupported)
            LaunchAtLoginSwitch(isOn: state.isOn, isUpdating: state.isUpdating),
          const _QuitRow(),
          _FooterMessages(state: state),
        ],
      ),
    );
  }
}

class _QuitRow extends StatelessWidget {
  const _QuitRow();

  @override
  Widget build(BuildContext context) {
    return MenuRow(
      label: UsageStrings.quit,
      shortcut: UsageStrings.quitShortcut,
      onPressed: () => context.read<UsageCubit>().quit(),
    );
  }
}

class _FooterMessages extends StatelessWidget {
  const _FooterMessages({required this.state});

  static const _padding = EdgeInsets.symmetric(
    horizontal: MenuRow.labelInset,
    vertical: AppSpacing.sm,
  );

  final LaunchAtLoginState state;

  @override
  Widget build(BuildContext context) {
    final failure = state.failure;
    if (!state.requiresApproval && failure == null) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: _padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          if (state.requiresApproval) const LoginItemsApprovalHint(),
          if (failure != null) LaunchAtLoginFailureMessage(failure: failure),
        ],
      ),
    );
  }
}
