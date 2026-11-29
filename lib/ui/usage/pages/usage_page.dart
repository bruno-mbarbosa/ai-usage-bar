import 'package:ai_usage_bar/data/services/status_bar/status_bar_service.dart';
import 'package:ai_usage_bar/ui/core/theme/app_spacing.dart';
import 'package:flutter/material.dart';

class UsagePage extends StatelessWidget {
  const UsagePage({super.key, required this.statusBarService});

  final StatusBarService statusBarService;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('AI usage', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.lg),
            const _ProviderPlaceholder(name: 'Claude'),
            const Divider(height: AppSpacing.xl),
            const _ProviderPlaceholder(name: 'ChatGPT'),
            const Spacer(),
            const Divider(),
            _Footer(onQuit: statusBarService.quit),
          ],
        ),
      ),
    );
  }
}

class _ProviderPlaceholder extends StatelessWidget {
  const _ProviderPlaceholder({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(name, style: theme.textTheme.titleSmall),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Usage coming soon',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.onQuit});

  final VoidCallback onQuit;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: TextButton.icon(
        onPressed: onQuit,
        icon: const Icon(Icons.power_settings_new),
        label: const Text('Quit'),
      ),
    );
  }
}
