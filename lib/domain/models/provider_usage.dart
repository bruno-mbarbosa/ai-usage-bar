import 'package:ai_usage_bar/domain/models/usage_provider.dart';
import 'package:ai_usage_bar/domain/models/usage_window.dart';
import 'package:equatable/equatable.dart';

class ProviderUsage extends Equatable {
  const ProviderUsage({
    required this.provider,
    required this.windows,
    required this.fetchedAt,
    this.planName,
    this.accountEmail,
    this.isLimitReached = false,
  });

  final UsageProvider provider;

  final List<UsageWindow> windows;

  final DateTime fetchedAt;

  final String? planName;

  final String? accountEmail;

  final bool isLimitReached;

  @override
  List<Object?> get props => [
    provider,
    windows,
    fetchedAt,
    planName,
    accountEmail,
    isLimitReached,
  ];
}
