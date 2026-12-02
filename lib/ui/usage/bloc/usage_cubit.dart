import 'dart:async';

import 'package:ai_usage_bar/data/repositories/usage/usage_repository.dart';
import 'package:ai_usage_bar/data/repositories/usage_snapshot/usage_snapshot_repository.dart';
import 'package:ai_usage_bar/data/services/status_bar/status_bar_service.dart';
import 'package:ai_usage_bar/domain/models/provider_usage.dart';
import 'package:ai_usage_bar/domain/models/usage_failure.dart';
import 'package:ai_usage_bar/domain/models/usage_provider.dart';
import 'package:ai_usage_bar/ui/usage/bloc/usage_state.dart';
import 'package:ai_usage_bar/ui/usage/utils/card_clock.dart';
import 'package:ai_usage_bar/ui/usage/utils/menu_bar_title.dart';
import 'package:ai_usage_bar/ui/usage/utils/rate_limit_backoff.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

typedef _ProviderUpdate =
    ProviderUsageState Function(ProviderUsageState current, DateTime now);

class UsageCubit extends Cubit<UsageState> {
  UsageCubit({
    required List<UsageRepository> repositories,
    required UsageSnapshotRepository snapshotRepository,
    required StatusBarService statusBarService,
    DateTime Function() now = DateTime.now,
  }) : _repositories = List.unmodifiable(repositories),
       _snapshotRepository = snapshotRepository,
       _statusBarService = statusBarService,
       _now = now,
       super(UsageState.initial(now: now()));

  static const pollInterval = Duration(minutes: 2, seconds: 30);
  static const refreshOnShowAfter = Duration(seconds: 90);
  static const clockTickMargin = Duration(milliseconds: 100);
  static const minClockTickDelay = Duration(seconds: 1);
  static const minPopoverHeight = 200.0;
  static const maxPopoverHeight = 720.0;
  static const unexpectedFailure = UnexpectedResponseFailure(
    message: 'Unexpected error while fetching usage',
  );

  final List<UsageRepository> _repositories;
  final UsageSnapshotRepository _snapshotRepository;
  final StatusBarService _statusBarService;
  final DateTime Function() _now;
  final _scheduledFetches = <UsageProvider, Timer>{};

  StreamSubscription<StatusBarEvent>? _eventsSubscription;
  Timer? _clockTimer;
  Timer? _titleRolloverTimer;
  String? _lastTitle;
  double? _lastPopoverHeight;
  bool _started = false;
  bool _isCardOpen = false;

  Future<void> start() async {
    if (_started) return;
    _started = true;
    _syncTitle(state);
    await _loadSnapshot();
    if (isClosed) return;
    _eventsSubscription = _statusBarService.events.listen(_onStatusBarEvent);
    await _fetchAll(_repositories);
  }

  Future<void> refresh() {
    final now = _now();
    return _fetchAll(
      _repositories.where(
        (repository) => !state.of(repository.provider).isBackingOffAt(now),
      ),
    );
  }

  void updatePopoverHeight(double contentHeight) {
    final height = contentHeight
        .ceilToDouble()
        .clamp(minPopoverHeight, maxPopoverHeight)
        .toDouble();
    if (height == _lastPopoverHeight) return;
    _lastPopoverHeight = height;
    _send(() => _statusBarService.setPopoverHeight(height));
  }

  void quit() => _send(_statusBarService.quit);

  @override
  void onChange(Change<UsageState> change) {
    super.onChange(change);
    _syncTitle(change.nextState);
    _scheduleTitleRollover(change.nextState);
    _scheduleClockTick(change.nextState);
  }

  @override
  Future<void> close() {
    for (final timer in _scheduledFetches.values) {
      timer.cancel();
    }
    _scheduledFetches.clear();
    _clockTimer?.cancel();
    _titleRolloverTimer?.cancel();
    unawaited(_eventsSubscription?.cancel());
    return super.close();
  }

  void _onStatusBarEvent(StatusBarEvent event) {
    switch (event) {
      case StatusBarEvent.popoverWillShow:
        _isCardOpen = true;
        _advanceClock();
      case StatusBarEvent.popoverShown:
        _refreshOutdated();
      case StatusBarEvent.popoverClosed:
        _isCardOpen = false;
        _cancelClockTick();
      case StatusBarEvent.systemDidWake:
        _tick();
        _refreshOutdated();
    }
  }

  void _advanceClock() {
    _cancelClockTick();
    _tick();
    if (_clockTimer == null) _scheduleClockTick(state);
  }

  void _scheduleClockTick(UsageState state) {
    _cancelClockTick();
    if (!_isCardOpen || isClosed) return;
    final changeAt = nextCardTextChange(state);
    if (changeAt == null) return;
    _clockTimer = Timer(_clockTickDelayUntil(changeAt), _advanceClock);
  }

  Duration _clockTickDelayUntil(DateTime changeAt) {
    final delay = changeAt.difference(_now()) + clockTickMargin;
    return delay < minClockTickDelay ? minClockTickDelay : delay;
  }

  void _cancelClockTick() {
    _clockTimer?.cancel();
    _clockTimer = null;
  }

  void _tick() {
    if (isClosed) return;
    emit(state.at(_now()));
  }

  void _refreshOutdated() {
    final now = _now();
    unawaited(
      _fetchAll(
        _repositories.where(
          (repository) => _isOutdated(state.of(repository.provider), now),
        ),
      ),
    );
  }

  bool _isOutdated(ProviderUsageState providerState, DateTime now) {
    if (providerState.isBackingOffAt(now)) return false;
    final lastAttemptAt = providerState.lastAttemptAt;
    if (lastAttemptAt == null) return true;
    final age = now.difference(lastAttemptAt);
    return age.isNegative || age > refreshOnShowAfter;
  }

  Future<void> _fetchAll(Iterable<UsageRepository> repositories) {
    return Future.wait([
      for (final repository in repositories) _fetch(repository),
    ]);
  }

  Future<void> _fetch(UsageRepository repository) async {
    final provider = repository.provider;
    if (isClosed || state.of(provider).isFetching) return;
    _scheduledFetches.remove(provider)?.cancel();
    _emitProvider(provider, (current, now) => current.fetchingAt(now));

    final ProviderUsage usage;
    try {
      usage = await repository.fetchUsage();
    } on UsageFailure catch (failure) {
      _onFailure(repository, failure);
      return;
    } catch (error, stackTrace) {
      _reportError(error, stackTrace);
      _onFailure(repository, unexpectedFailure);
      return;
    }

    if (isClosed) return;
    _emitProvider(
      provider,
      (current, now) => current.succeeded(usage, at: now),
    );
    _schedule(repository, pollInterval);
    await _saveSnapshot(usage);
  }

  void _onFailure(UsageRepository repository, UsageFailure failure) {
    if (isClosed) return;
    if (failure is RateLimitedFailure) {
      _onRateLimited(repository, failure);
      return;
    }

    _emitProvider(repository.provider, (current, _) => current.failed(failure));
    _schedule(repository, pollInterval);
  }

  void _onRateLimited(UsageRepository repository, RateLimitedFailure failure) {
    final provider = repository.provider;
    final consecutiveRateLimits = state.of(provider).consecutiveRateLimits + 1;
    final delay = rateLimitDelay(
      consecutiveRateLimits: consecutiveRateLimits,
      retryAfter: failure.retryAfter,
    );
    _emitProvider(
      provider,
      (current, now) => current.rateLimited(
        failure,
        consecutiveRateLimits: consecutiveRateLimits,
        retryAt: now.add(delay),
      ),
    );
    _schedule(repository, delay);
  }

  void _schedule(UsageRepository repository, Duration delay) {
    _scheduledFetches.remove(repository.provider)?.cancel();
    _scheduledFetches[repository.provider] = Timer(
      delay,
      () => unawaited(_fetch(repository)),
    );
  }

  void _emitProvider(UsageProvider provider, _ProviderUpdate update) {
    final now = _now();
    emit(
      state.withProvider(provider, update(state.of(provider), now), now: now),
    );
  }

  Future<void> _loadSnapshot() async {
    final Map<UsageProvider, ProviderUsage> cached;
    try {
      cached = await _snapshotRepository.load();
    } catch (error, stackTrace) {
      _reportError(error, stackTrace);
      return;
    }
    if (isClosed || cached.isEmpty) return;

    final now = _now();
    var next = state.at(now);
    for (final MapEntry(key: provider, value: usage) in cached.entries) {
      next = next.withProvider(
        provider,
        ProviderUsageState(usage: usage),
        now: now,
      );
    }
    emit(next);
  }

  Future<void> _saveSnapshot(ProviderUsage usage) async {
    try {
      await _snapshotRepository.save(usage);
    } catch (error, stackTrace) {
      _reportError(error, stackTrace);
    }
  }

  void _syncTitle(UsageState state) {
    final title = formatMenuBarTitle(
      usageByProvider: _usageByProvider(state),
      now: state.now,
    );
    if (title == _lastTitle) return;
    _lastTitle = title;
    _send(() => _statusBarService.setTitle(title));
  }

  void _scheduleTitleRollover(UsageState state) {
    _titleRolloverTimer?.cancel();
    _titleRolloverTimer = null;
    if (isClosed) return;
    final rolloverAt = nextMenuBarTitleRollover(
      usageByProvider: _usageByProvider(state),
      now: state.now,
    );
    if (rolloverAt == null) return;
    final delay = rolloverAt.difference(_now());
    _titleRolloverTimer = Timer(
      delay.isNegative ? Duration.zero : delay,
      _onTitleRolloverDue,
    );
  }

  void _onTitleRolloverDue() {
    _tick();
    _scheduleTitleRollover(state);
  }

  static Map<UsageProvider, ProviderUsage?> _usageByProvider(UsageState state) {
    return {
      for (final provider in UsageProvider.values)
        provider: state.of(provider).usage,
    };
  }

  void _send(Future<void> Function() command) {
    unawaited(
      Future.sync(command).catchError(
        (Object error, StackTrace stackTrace) =>
            _reportError(error, stackTrace),
      ),
    );
  }

  void _reportError(Object error, StackTrace stackTrace) {
    if (isClosed) return;
    addError(error, stackTrace);
  }
}
