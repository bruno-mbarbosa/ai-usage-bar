import 'package:ai_usage_bar/domain/models/usage_provider.dart';
import 'package:ai_usage_bar/ui/core/components/menu_row.dart';
import 'package:ai_usage_bar/ui/core/components/menu_separator.dart';
import 'package:ai_usage_bar/ui/core/components/size_reporter.dart';
import 'package:ai_usage_bar/ui/core/components/toolbar_button.dart';
import 'package:ai_usage_bar/ui/core/theme/app_spacing.dart';
import 'package:ai_usage_bar/ui/usage/bloc/usage_cubit.dart';
import 'package:ai_usage_bar/ui/usage/bloc/usage_state.dart';
import 'package:ai_usage_bar/ui/usage/utils/usage_strings.dart';
import 'package:ai_usage_bar/ui/usage/widgets/card_footer.dart';
import 'package:ai_usage_bar/ui/usage/widgets/provider_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class UsagePage extends StatelessWidget {
  const UsagePage({super.key});

  static const _padding = EdgeInsets.fromLTRB(
    AppSpacing.sm,
    AppSpacing.lg,
    AppSpacing.sm,
    AppSpacing.sm,
  );

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: SingleChildScrollView(
        child: SizeReporter(
          onSizeChanged: (size) =>
              context.read<UsageCubit>().updatePopoverHeight(size.height),
          child: Padding(
            padding: _padding,
            child: BlocBuilder<UsageCubit, UsageState>(
              builder: (context, state) => _UsageCard(state: state),
            ),
          ),
        ),
      ),
    );
  }
}

class _UsageCard extends StatelessWidget {
  const _UsageCard({required this.state});

  static const _contentPadding = EdgeInsets.symmetric(
    horizontal: MenuRow.labelInset,
  );

  final UsageState state;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: _contentPadding,
          child: _CardContent(state: state),
        ),
        const CardFooter(),
      ],
    );
  }
}

class _CardContent extends StatelessWidget {
  const _CardContent({required this.state});

  final UsageState state;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CardHeader(isRefreshing: state.isRefreshing),
        const SizedBox(height: AppSpacing.md),
        for (final (index, provider) in UsageProvider.values.indexed) ...[
          if (index > 0) const MenuSeparator(height: AppSpacing.xl),
          ProviderSection(
            provider: provider,
            providerState: state.of(provider),
            now: state.now,
          ),
        ],
        const MenuSeparator(height: AppSpacing.xl),
      ],
    );
  }
}

class _CardHeader extends StatelessWidget {
  const _CardHeader({required this.isRefreshing});

  final bool isRefreshing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            UsageStrings.title,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        _RefreshButton(isRefreshing: isRefreshing),
      ],
    );
  }
}

class _RefreshButton extends StatelessWidget {
  const _RefreshButton({required this.isRefreshing});

  final bool isRefreshing;

  @override
  Widget build(BuildContext context) {
    return ToolbarButton(
      tooltip: UsageStrings.refresh,
      onPressed: isRefreshing
          ? null
          : () => context.read<UsageCubit>().refresh(),
      child: isRefreshing
          ? const _RefreshProgress()
          : const Icon(Icons.refresh_rounded),
    );
  }
}

class _RefreshProgress extends StatelessWidget {
  const _RefreshProgress();

  static const _size = 14.0;
  static const _strokeWidth = 2.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: _size,
      child: CircularProgressIndicator(
        strokeWidth: _strokeWidth,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}
