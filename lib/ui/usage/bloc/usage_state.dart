import 'package:ai_usage_bar/domain/models/provider_usage.dart';
import 'package:ai_usage_bar/domain/models/usage_failure.dart';
import 'package:ai_usage_bar/domain/models/usage_provider.dart';
import 'package:equatable/equatable.dart';

class ProviderUsageState extends Equatable {
  const ProviderUsageState({
    this.usage,
    this.failure,
    this.isFetching = false,
    this.lastAttemptAt,
    this.lastSuccessAt,
    this.consecutiveRateLimits = 0,
    this.retryAt,
  });

  final ProviderUsage? usage;

  final UsageFailure? failure;

  final bool isFetching;

  final DateTime? lastAttemptAt;

  final DateTime? lastSuccessAt;

  final int consecutiveRateLimits;

  final DateTime? retryAt;

  bool get isLoading => usage == null && failure == null;

  bool get isStale =>
      usage != null && (lastSuccessAt == null || failure != null);

  bool isBackingOffAt(DateTime now) {
    final until = retryAt;
    return until != null && until.isAfter(now);
  }

  ProviderUsageState fetchingAt(DateTime at) {
    return ProviderUsageState(
      usage: usage,
      failure: failure,
      isFetching: true,
      lastAttemptAt: at,
      lastSuccessAt: lastSuccessAt,
      consecutiveRateLimits: consecutiveRateLimits,
      retryAt: retryAt,
    );
  }

  ProviderUsageState succeeded(ProviderUsage usage, {required DateTime at}) {
    return ProviderUsageState(
      usage: usage,
      lastAttemptAt: lastAttemptAt,
      lastSuccessAt: at,
    );
  }

  ProviderUsageState failed(UsageFailure failure) {
    return ProviderUsageState(
      usage: usage,
      failure: failure,
      lastAttemptAt: lastAttemptAt,
      lastSuccessAt: lastSuccessAt,
      consecutiveRateLimits: consecutiveRateLimits,
    );
  }

  ProviderUsageState rateLimited(
    RateLimitedFailure failure, {
    required int consecutiveRateLimits,
    required DateTime retryAt,
  }) {
    return ProviderUsageState(
      usage: usage,
      failure: failure,
      lastAttemptAt: lastAttemptAt,
      lastSuccessAt: lastSuccessAt,
      consecutiveRateLimits: consecutiveRateLimits,
      retryAt: retryAt,
    );
  }

  @override
  List<Object?> get props => [
    usage,
    failure,
    isFetching,
    lastAttemptAt,
    lastSuccessAt,
    consecutiveRateLimits,
    retryAt,
  ];
}

class UsageState extends Equatable {
  const UsageState({required this.providers, required this.now});

  factory UsageState.initial({required DateTime now}) {
    return UsageState(
      providers: {
        for (final provider in UsageProvider.values)
          provider: const ProviderUsageState(),
      },
      now: now,
    );
  }

  final Map<UsageProvider, ProviderUsageState> providers;

  final DateTime now;

  bool get isRefreshing => providers.values.any((state) => state.isFetching);

  ProviderUsageState of(UsageProvider provider) {
    return providers[provider] ?? const ProviderUsageState();
  }

  UsageState withProvider(
    UsageProvider provider,
    ProviderUsageState providerState, {
    required DateTime now,
  }) {
    return UsageState(
      providers: Map.unmodifiable({...providers, provider: providerState}),
      now: now,
    );
  }

  UsageState at(DateTime now) => UsageState(providers: providers, now: now);

  @override
  List<Object?> get props => [providers, now];
}
