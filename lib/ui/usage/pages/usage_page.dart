import 'package:ai_usage_bar/domain/models/usage_provider.dart';
import 'package:ai_usage_bar/ui/core/components/size_reporter.dart';
import 'package:ai_usage_bar/ui/core/theme/app_spacing.dart';
import 'package:ai_usage_bar/ui/usage/bloc/usage_cubit.dart';
import 'package:ai_usage_bar/ui/usage/bloc/usage_state.dart';
import 'package:ai_usage_bar/ui/usage/utils/usage_strings.dart';
import 'package:ai_usage_bar/ui/usage/widgets/provider_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class UsagePage extends StatelessWidget {
  const UsagePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: SingleChildScrollView(
        child: SizeReporter(
          onSizeChanged: (size) =>
              context.read<UsageCubit>().updatePopoverHeight(size.height),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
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
          if (index > 0) const Divider(height: AppSpacing.xl),
          ProviderSection(
            provider: provider,
            providerState: state.of(provider),
            now: state.now,
          ),
        ],
        const Divider(height: AppSpacing.xl),
        const _Footer(),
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

  static const _iconSize = 18.0;
  static const _progressStrokeWidth = 2.0;

  final bool isRefreshing;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: UsageStrings.refresh,
      visualDensity: VisualDensity.compact,
      iconSize: _iconSize,
      onPressed: isRefreshing
          ? null
          : () => context.read<UsageCubit>().refresh(),
      icon: isRefreshing
          ? const SizedBox.square(
              dimension: _iconSize,
              child: CircularProgressIndicator(
                strokeWidth: _progressStrokeWidth,
              ),
            )
          : const Icon(Icons.refresh),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: TextButton.icon(
        onPressed: () => context.read<UsageCubit>().quit(),
        icon: const Icon(Icons.power_settings_new),
        label: const Text(UsageStrings.quit),
      ),
    );
  }
}
