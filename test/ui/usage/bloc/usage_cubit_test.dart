import 'dart:async';
import 'dart:io';

import 'package:ai_usage_bar/data/services/status_bar/status_bar_service.dart';
import 'package:ai_usage_bar/domain/models/provider_usage.dart';
import 'package:ai_usage_bar/domain/models/usage_failure.dart';
import 'package:ai_usage_bar/domain/models/usage_provider.dart';
import 'package:ai_usage_bar/domain/models/usage_window.dart';
import 'package:ai_usage_bar/ui/usage/bloc/usage_cubit.dart';
import 'package:ai_usage_bar/ui/usage/bloc/usage_state.dart';
import 'package:ai_usage_bar/ui/usage/utils/duration_text.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/usage_fixtures.dart';
import '../../../helpers/usage_mocks.dart';

void main() {
  final t0 = fixedNow;
  final claudeUsage = buildUsage(
    windows: [buildWindow(usedPercent: 50), buildWeeklyWindow(usedPercent: 20)],
  );
  final chatGptUsage = buildUsage(
    provider: UsageProvider.chatGpt,
    windows: [buildWindow(usedPercent: 10), buildWeeklyWindow(usedPercent: 15)],
  );
  final cachedClaude = buildUsage(
    windows: [buildWindow(usedPercent: 40)],
    fetchedAt: t0.subtract(const Duration(hours: 1)),
  );
  const rateLimited = RateLimitedFailure();

  late MockUsageRepository claude;
  late MockUsageRepository chatGpt;
  late MockUsageSnapshotRepository snapshots;
  late MockStatusBarService statusBar;
  late StreamController<StatusBarEvent> events;

  setUpAll(() {
    registerFallbackValue(buildUsage());
  });

  setUp(() {
    claude = MockUsageRepository();
    chatGpt = MockUsageRepository();
    snapshots = MockUsageSnapshotRepository();
    statusBar = MockStatusBarService();
    events = StreamController<StatusBarEvent>.broadcast();

    when(() => claude.provider).thenReturn(UsageProvider.claude);
    when(() => chatGpt.provider).thenReturn(UsageProvider.chatGpt);
    when(() => claude.fetchUsage()).thenAnswer((_) async => claudeUsage);
    when(() => chatGpt.fetchUsage()).thenAnswer((_) async => chatGptUsage);
    when(() => snapshots.load()).thenAnswer((_) async => {});
    when(() => snapshots.save(any())).thenAnswer((_) async {});
    when(() => statusBar.events).thenAnswer((_) => events.stream);
    when(() => statusBar.setTitle(any())).thenAnswer((_) async {});
    when(() => statusBar.setPopoverHeight(any())).thenAnswer((_) async {});
    when(() => statusBar.quit()).thenAnswer((_) async {});
  });

  tearDown(() async {
    await events.close();
  });

  UsageCubit buildCubit({DateTime Function()? now}) {
    return UsageCubit(
      repositories: [claude, chatGpt],
      snapshotRepository: snapshots,
      statusBarService: statusBar,
      now: now ?? () => t0,
    );
  }

  UsageState stateWith({
    ProviderUsageState claudeState = const ProviderUsageState(),
    ProviderUsageState chatGptState = const ProviderUsageState(),
  }) {
    return UsageState(
      providers: {
        UsageProvider.claude: claudeState,
        UsageProvider.chatGpt: chatGptState,
      },
      now: t0,
    );
  }

  UsageCubit startInFakeTime(FakeAsync async) {
    final cubit = buildCubit(now: () => t0.add(async.elapsed));
    unawaited(cubit.start());
    async.flushMicrotasks();
    return cubit;
  }

  void closeInFakeTime(UsageCubit cubit, FakeAsync async) {
    unawaited(cubit.close());
    async.flushMicrotasks();
  }

  group('UsageCubit.start', () {
    blocTest<UsageCubit, UsageState>(
      'should show the cached snapshot first, then fetch both providers',
      setUp: () => when(
        () => snapshots.load(),
      ).thenAnswer((_) async => {UsageProvider.claude: cachedClaude}),
      build: buildCubit,
      act: (cubit) => cubit.start(),
      expect: () => [
        stateWith(claudeState: ProviderUsageState(usage: cachedClaude)),
        stateWith(
          claudeState: ProviderUsageState(
            usage: cachedClaude,
            isFetching: true,
            lastAttemptAt: t0,
          ),
        ),
        stateWith(
          claudeState: ProviderUsageState(
            usage: cachedClaude,
            isFetching: true,
            lastAttemptAt: t0,
          ),
          chatGptState: ProviderUsageState(isFetching: true, lastAttemptAt: t0),
        ),
        stateWith(
          claudeState: ProviderUsageState(
            usage: claudeUsage,
            lastAttemptAt: t0,
            lastSuccessAt: t0,
          ),
          chatGptState: ProviderUsageState(isFetching: true, lastAttemptAt: t0),
        ),
        stateWith(
          claudeState: ProviderUsageState(
            usage: claudeUsage,
            lastAttemptAt: t0,
            lastSuccessAt: t0,
          ),
          chatGptState: ProviderUsageState(
            usage: chatGptUsage,
            lastAttemptAt: t0,
            lastSuccessAt: t0,
          ),
        ),
      ],
      verify: (_) {
        verifyInOrder([
          () => snapshots.load(),
          () => claude.fetchUsage(),
          () => chatGpt.fetchUsage(),
        ]);
      },
    );

    blocTest<UsageCubit, UsageState>(
      'should start empty and still fetch when the snapshot cannot be loaded',
      setUp: () => when(
        () => snapshots.load(),
      ).thenThrow(const FileSystemException('fake')),
      build: buildCubit,
      act: (cubit) => cubit.start(),
      errors: () => [isA<FileSystemException>()],
      verify: (cubit) {
        expect(cubit.state.of(UsageProvider.claude).usage, claudeUsage);
        expect(cubit.state.of(UsageProvider.chatGpt).usage, chatGptUsage);
      },
    );

    blocTest<UsageCubit, UsageState>(
      'should save each successful usage to the snapshot',
      build: buildCubit,
      act: (cubit) => cubit.start(),
      verify: (_) {
        verify(() => snapshots.save(claudeUsage)).called(1);
        verify(() => snapshots.save(chatGptUsage)).called(1);
      },
    );

    blocTest<UsageCubit, UsageState>(
      'should keep the fresh data when saving the snapshot fails',
      setUp: () => when(
        () => snapshots.save(any()),
      ).thenThrow(const FileSystemException('fake')),
      build: buildCubit,
      act: (cubit) => cubit.start(),
      errors: () => [isA<FileSystemException>(), isA<FileSystemException>()],
      verify: (cubit) {
        expect(cubit.state.of(UsageProvider.claude).usage, claudeUsage);
        expect(cubit.state.of(UsageProvider.claude).failure, isNull);
      },
    );

    test('should only start once', () async {
      // Arrange
      final cubit = buildCubit();

      // Act
      await cubit.start();
      await cubit.start();

      // Assert
      verify(() => snapshots.load()).called(1);
      verify(() => claude.fetchUsage()).called(1);
      verify(() => chatGpt.fetchUsage()).called(1);
      await cubit.close();
    });
  });

  group('UsageCubit failures', () {
    final failureCases = <({String description, UsageFailure failure})>[
      (
        description: 'the user is not logged in',
        failure: const NotLoggedInFailure(hint: 'Run `claude`.'),
      ),
      (description: 'the login expired', failure: const LoginExpiredFailure()),
      (description: 'the network is down', failure: const NetworkFailure()),
      (
        description: 'the response is unexpected',
        failure: const UnexpectedResponseFailure(
          message: 'fake',
          statusCode: 500,
        ),
      ),
    ];

    for (final testCase in failureCases) {
      blocTest<UsageCubit, UsageState>(
        'should keep the last data and record the failure when '
        '${testCase.description}',
        setUp: () {
          when(
            () => snapshots.load(),
          ).thenAnswer((_) async => {UsageProvider.claude: cachedClaude});
          when(
            () => claude.fetchUsage(),
          ).thenAnswer((_) async => throw testCase.failure);
        },
        build: buildCubit,
        act: (cubit) => cubit.start(),
        verify: (cubit) {
          final claudeState = cubit.state.of(UsageProvider.claude);
          expect(
            claudeState,
            ProviderUsageState(
              usage: cachedClaude,
              failure: testCase.failure,
              lastAttemptAt: t0,
            ),
          );
          expect(claudeState.isStale, isTrue);
          verifyNever(() => snapshots.save(any(that: equals(cachedClaude))));
        },
      );
    }

    blocTest<UsageCubit, UsageState>(
      'should update one provider when the other one fails',
      setUp: () => when(
        () => claude.fetchUsage(),
      ).thenAnswer((_) async => throw const NetworkFailure()),
      build: buildCubit,
      act: (cubit) => cubit.start(),
      verify: (cubit) {
        expect(
          cubit.state.of(UsageProvider.claude).failure,
          const NetworkFailure(),
        );
        expect(
          cubit.state.of(UsageProvider.chatGpt),
          ProviderUsageState(
            usage: chatGptUsage,
            lastAttemptAt: t0,
            lastSuccessAt: t0,
          ),
        );
      },
    );

    blocTest<UsageCubit, UsageState>(
      'should update one provider while the other is still fetching',
      setUp: () => when(
        () => chatGpt.fetchUsage(),
      ).thenAnswer((_) => Completer<ProviderUsage>().future),
      build: buildCubit,
      act: (cubit) => unawaited(cubit.start()),
      verify: (cubit) {
        expect(cubit.state.of(UsageProvider.claude).usage, claudeUsage);
        expect(cubit.state.of(UsageProvider.chatGpt).isFetching, isTrue);
        expect(cubit.state.isRefreshing, isTrue);
      },
    );

    blocTest<UsageCubit, UsageState>(
      'should report an unknown error and show it as an unexpected failure',
      setUp: () => when(
        () => claude.fetchUsage(),
      ).thenAnswer((_) async => throw StateError('fake')),
      build: buildCubit,
      act: (cubit) => cubit.start(),
      errors: () => [isA<StateError>()],
      verify: (cubit) {
        expect(
          cubit.state.of(UsageProvider.claude).failure,
          UsageCubit.unexpectedFailure,
        );
        expect(cubit.state.of(UsageProvider.claude).isFetching, isFalse);
      },
    );

    blocTest<UsageCubit, UsageState>(
      'should clear the failure on the next success',
      setUp: () {
        var calls = 0;
        when(() => claude.fetchUsage()).thenAnswer((_) async {
          calls++;
          if (calls == 1) throw const NetworkFailure();
          return claudeUsage;
        });
      },
      build: buildCubit,
      act: (cubit) async {
        await cubit.start();
        await cubit.refresh();
      },
      verify: (cubit) {
        expect(
          cubit.state.of(UsageProvider.claude),
          ProviderUsageState(
            usage: claudeUsage,
            lastAttemptAt: t0,
            lastSuccessAt: t0,
          ),
        );
      },
    );

    blocTest<UsageCubit, UsageState>(
      'should keep the last data and back off when rate limited',
      setUp: () {
        when(
          () => snapshots.load(),
        ).thenAnswer((_) async => {UsageProvider.claude: cachedClaude});
        when(
          () => claude.fetchUsage(),
        ).thenAnswer((_) async => throw rateLimited);
      },
      build: buildCubit,
      act: (cubit) => cubit.start(),
      verify: (cubit) {
        final claudeState = cubit.state.of(UsageProvider.claude);
        expect(
          claudeState,
          ProviderUsageState(
            usage: cachedClaude,
            failure: rateLimited,
            lastAttemptAt: t0,
            consecutiveRateLimits: 1,
            retryAt: t0.add(const Duration(seconds: 60)),
          ),
        );
        expect(claudeState.isBackingOffAt(t0), isTrue);
      },
    );
  });

  group('UsageCubit.refresh', () {
    blocTest<UsageCubit, UsageState>(
      'should fetch both providers again',
      build: buildCubit,
      act: (cubit) async {
        await cubit.start();
        await cubit.refresh();
      },
      verify: (_) {
        verify(() => claude.fetchUsage()).called(2);
        verify(() => chatGpt.fetchUsage()).called(2);
      },
    );

    blocTest<UsageCubit, UsageState>(
      'should skip a provider that is backing off after a rate limit',
      setUp: () => when(() => claude.fetchUsage()).thenAnswer(
        (_) async =>
            throw const RateLimitedFailure(retryAfter: Duration(minutes: 2)),
      ),
      build: buildCubit,
      act: (cubit) async {
        await cubit.start();
        await cubit.refresh();
      },
      verify: (cubit) {
        verify(() => claude.fetchUsage()).called(1);
        verify(() => chatGpt.fetchUsage()).called(2);
        expect(
          cubit.state.of(UsageProvider.claude).retryAt,
          t0.add(const Duration(minutes: 2)),
        );
      },
    );

    test('should not start a second fetch while one is in flight', () async {
      // Arrange
      final pending = Completer<ProviderUsage>();
      when(() => claude.fetchUsage()).thenAnswer((_) => pending.future);
      final cubit = buildCubit(now: () => t0.add(const Duration(minutes: 10)));
      unawaited(cubit.start());
      await pumpEventQueue();

      // Act
      await cubit.refresh();
      events.add(StatusBarEvent.popoverShown);
      events.add(StatusBarEvent.systemDidWake);
      await pumpEventQueue();

      // Assert
      verify(() => claude.fetchUsage()).called(1);
      pending.complete(claudeUsage);
      await pumpEventQueue();
      expect(cubit.state.of(UsageProvider.claude).usage, claudeUsage);
      await cubit.close();
    });
  });

  group('UsageCubit polling', () {
    test('should poll each provider 2.5 minutes after its last attempt', () {
      fakeAsync((async) {
        // Arrange
        final cubit = startInFakeTime(async);
        verify(() => claude.fetchUsage()).called(1);
        verify(() => chatGpt.fetchUsage()).called(1);

        // Act
        async.elapse(const Duration(minutes: 2, seconds: 29));

        // Assert
        verifyNever(() => claude.fetchUsage());

        // Act
        async.elapse(const Duration(seconds: 1));

        // Assert
        verify(() => claude.fetchUsage()).called(1);
        verify(() => chatGpt.fetchUsage()).called(1);

        // Act
        async.elapse(UsageCubit.pollInterval);

        // Assert
        verify(() => claude.fetchUsage()).called(1);
        verify(() => chatGpt.fetchUsage()).called(1);
        closeInFakeTime(cubit, async);
      });
    });

    test('should keep polling at the normal interval after a failure', () {
      fakeAsync((async) {
        // Arrange
        when(
          () => claude.fetchUsage(),
        ).thenAnswer((_) async => throw const NetworkFailure());
        final cubit = startInFakeTime(async);
        verify(() => claude.fetchUsage()).called(1);

        // Act
        async.elapse(UsageCubit.pollInterval);

        // Assert
        verify(() => claude.fetchUsage()).called(1);
        closeInFakeTime(cubit, async);
      });
    });

    test('should restart the poll interval after an early refresh', () {
      fakeAsync((async) {
        // Arrange
        final cubit = startInFakeTime(async);
        verify(() => claude.fetchUsage()).called(1);
        async.elapse(const Duration(minutes: 1, seconds: 30));

        // Act
        unawaited(cubit.refresh());
        async.flushMicrotasks();
        async.elapse(const Duration(minutes: 2, seconds: 29));

        // Assert
        verify(() => claude.fetchUsage()).called(1);

        // Act
        async.elapse(const Duration(seconds: 1));

        // Assert
        verify(() => claude.fetchUsage()).called(1);
        closeInFakeTime(cubit, async);
      });
    });

    test('should stop polling and ignore events after close', () {
      fakeAsync((async) {
        // Arrange
        final cubit = startInFakeTime(async);
        verify(() => claude.fetchUsage()).called(1);

        // Act
        closeInFakeTime(cubit, async);
        async.elapse(const Duration(minutes: 20));
        events.add(StatusBarEvent.popoverShown);
        async.flushMicrotasks();

        // Assert
        verifyNever(() => claude.fetchUsage());
        expect(cubit.isClosed, isTrue);
      });
    });
  });

  group('UsageCubit status bar events', () {
    final refreshCases = [
      (age: const Duration(seconds: 91), refreshes: true),
      (age: const Duration(seconds: 90), refreshes: false),
      (age: const Duration(seconds: 10), refreshes: false),
    ];

    for (final event in [
      StatusBarEvent.popoverShown,
      StatusBarEvent.systemDidWake,
    ]) {
      for (final testCase in refreshCases) {
        test('should ${testCase.refreshes ? '' : 'not '}refresh on '
            '${event.name} when the last attempt is '
            '${testCase.age.inSeconds}s old', () {
          fakeAsync((async) {
            // Arrange
            final cubit = startInFakeTime(async);
            verify(() => claude.fetchUsage()).called(1);
            verify(() => chatGpt.fetchUsage()).called(1);
            async.elapse(testCase.age);

            // Act
            events.add(event);
            async.flushMicrotasks();

            // Assert
            for (final repository in [claude, chatGpt]) {
              if (testCase.refreshes) {
                verify(() => repository.fetchUsage()).called(1);
              } else {
                verifyNever(() => repository.fetchUsage());
              }
            }
            closeInFakeTime(cubit, async);
          });
        });
      }

      test('should not refresh a provider that is backing off on '
          '${event.name}', () {
        fakeAsync((async) {
          // Arrange
          when(() => claude.fetchUsage()).thenAnswer(
            (_) async => throw const RateLimitedFailure(
              retryAfter: Duration(minutes: 10),
            ),
          );
          final cubit = startInFakeTime(async);
          verify(() => claude.fetchUsage()).called(1);
          verify(() => chatGpt.fetchUsage()).called(1);
          async.elapse(const Duration(minutes: 2));

          // Act
          events.add(event);
          async.flushMicrotasks();

          // Assert
          verifyNever(() => claude.fetchUsage());
          verify(() => chatGpt.fetchUsage()).called(1);
          closeInFakeTime(cubit, async);
        });
      });
    }

    for (final event in [
      StatusBarEvent.popoverWillShow,
      StatusBarEvent.popoverClosed,
    ]) {
      test('should not refresh on ${event.name} even when the last attempt '
          'is outdated', () {
        fakeAsync((async) {
          // Arrange
          final cubit = startInFakeTime(async);
          verify(() => claude.fetchUsage()).called(1);
          verify(() => chatGpt.fetchUsage()).called(1);
          async.elapse(const Duration(minutes: 2));

          // Act
          events.add(event);
          async.flushMicrotasks();

          // Assert
          verifyNever(() => claude.fetchUsage());
          verifyNever(() => chatGpt.fetchUsage());
          closeInFakeTime(cubit, async);
        });
      });
    }

    final clockCases = [
      (event: StatusBarEvent.popoverWillShow, advancesClock: true),
      (event: StatusBarEvent.popoverShown, advancesClock: false),
      (event: StatusBarEvent.popoverClosed, advancesClock: false),
      (event: StatusBarEvent.systemDidWake, advancesClock: true),
    ];

    for (final testCase in clockCases) {
      test('should ${testCase.advancesClock ? '' : 'not '}advance the clock '
          'on ${testCase.event.name}', () {
        fakeAsync((async) {
          // Arrange
          const age = Duration(seconds: 10);
          final cubit = startInFakeTime(async);
          async.elapse(age);

          // Act
          events.add(testCase.event);
          async.flushMicrotasks();

          // Assert
          expect(cubit.state.now, testCase.advancesClock ? t0.add(age) : t0);
          closeInFakeTime(cubit, async);
        });
      });
    }
  });

  group('UsageCubit card clock', () {
    const fetchDuration = Duration(seconds: 1);
    const pollTimers = 2;
    const margin = UsageCubit.clockTickMargin;

    String? updatedText(UsageCubit cubit) {
      final state = cubit.state;
      final usage = state.of(UsageProvider.claude).usage;
      if (usage == null) return null;
      return formatElapsed(state.now.difference(usage.fetchedAt));
    }

    void answerAfterFetchDuration(FakeAsync async) {
      for (final (repository, provider) in [
        (claude, UsageProvider.claude),
        (chatGpt, UsageProvider.chatGpt),
      ]) {
        when(() => repository.fetchUsage()).thenAnswer(
          (_) => Future.delayed(
            fetchDuration,
            () => buildUsage(
              provider: provider,
              fetchedAt: t0.add(async.elapsed),
            ),
          ),
        );
      }
    }

    void openCard(FakeAsync async) {
      events
        ..add(StatusBarEvent.popoverWillShow)
        ..add(StatusBarEvent.popoverShown);
      async.flushMicrotasks();
    }

    void closeCard(FakeAsync async) {
      events.add(StatusBarEvent.popoverClosed);
      async.flushMicrotasks();
    }

    test('should show "1m ago" one minute after the fetch, not two', () {
      fakeAsync((async) {
        // Arrange
        answerAfterFetchDuration(async);
        final cubit = startInFakeTime(async);
        openCard(async);
        async.elapse(fetchDuration);
        final fetchedAt = t0.add(fetchDuration);
        expect(updatedText(cubit), 'just now');

        // Act
        async.elapse(const Duration(minutes: 1));

        // Assert
        expect(cubit.state.now, fetchedAt);
        expect(updatedText(cubit), 'just now');

        // Act
        async.elapse(margin);

        // Assert
        expect(
          cubit.state.now,
          fetchedAt.add(const Duration(minutes: 1)).add(margin),
        );
        expect(updatedText(cubit), '1m ago');
        closeInFakeTime(cubit, async);
      });
    });

    test('should tick right after each label and countdown change', () {
      fakeAsync((async) {
        // Arrange
        final resetsAt = t0.add(
          const Duration(hours: 3, minutes: 12, seconds: 30),
        );
        when(() => claude.fetchUsage()).thenAnswer(
          (_) async => buildUsage(windows: [buildWindow(resetsAt: resetsAt)]),
        );
        final cubit = startInFakeTime(async);
        expect(formatCountdown(resetsAt.difference(cubit.state.now)), '3h 13m');
        final shown = <({Duration at, String updated, String resetsIn})>[];
        final subscription = cubit.stream.listen(
          (state) => shown.add((
            at: state.now.difference(t0),
            updated: formatElapsed(state.now.difference(t0)),
            resetsIn: formatCountdown(resetsAt.difference(state.now)),
          )),
        );
        openCard(async);

        // Act
        async.elapse(const Duration(minutes: 2));

        // Assert
        expect(shown, [
          (
            at: const Duration(seconds: 29, microseconds: 1) + margin,
            updated: 'just now',
            resetsIn: '3h 12m',
          ),
          (
            at: const Duration(minutes: 1) + margin,
            updated: '1m ago',
            resetsIn: '3h 12m',
          ),
          (
            at:
                const Duration(minutes: 1, seconds: 29, microseconds: 1) +
                margin,
            updated: '1m ago',
            resetsIn: '3h 11m',
          ),
        ]);
        unawaited(subscription.cancel());
        closeInFakeTime(cubit, async);
      });
    });

    test('should restart the "Updated" label from a refresh while open', () {
      fakeAsync((async) {
        // Arrange
        answerAfterFetchDuration(async);
        final cubit = startInFakeTime(async);
        openCard(async);
        async.elapse(const Duration(seconds: 30));
        unawaited(cubit.refresh());
        async.elapse(fetchDuration);
        final refreshedAt = t0.add(async.elapsed);

        // Act
        async.elapse(const Duration(seconds: 30) + margin);

        // Assert
        expect(cubit.state.now, refreshedAt);
        expect(updatedText(cubit), 'just now');

        // Act
        async.elapse(const Duration(seconds: 30));

        // Assert
        expect(
          cubit.state.now,
          refreshedAt.add(const Duration(minutes: 1)).add(margin),
        );
        expect(updatedText(cubit), '1m ago');
        closeInFakeTime(cubit, async);
      });
    });

    test('should keep one clock timer and tick at most once per displayed '
        'time per minute while open', () {
      fakeAsync((async) {
        // Arrange
        const openFor = Duration(minutes: 10);
        const minuteGranularTimes = 4;
        const rolloverTimers = 1;
        when(() => claude.fetchUsage()).thenAnswer(
          (_) async => buildUsage(
            windows: [
              buildWindow(
                resetsAt: t0.add(
                  const Duration(hours: 2, minutes: 30, seconds: 20),
                ),
              ),
              buildWeeklyWindow(
                resetsAt: t0.add(
                  const Duration(days: 3, hours: 4, minutes: 30),
                ),
              ),
            ],
          ),
        );
        when(() => chatGpt.fetchUsage()).thenAnswer(
          (_) async => buildUsage(
            provider: UsageProvider.chatGpt,
            windows: [
              buildWindow(
                resetsAt: t0.add(const Duration(hours: 4, seconds: 40)),
              ),
              buildWeeklyWindow(
                resetsAt: t0.add(
                  const Duration(days: 6, hours: 12, minutes: 30),
                ),
              ),
            ],
          ),
        );
        final cubit = startInFakeTime(async);
        var previous = cubit.state;
        var clockTicks = 0;
        final subscription = cubit.stream.listen((state) {
          if (identical(state.providers, previous.providers)) clockTicks++;
          previous = state;
        });

        // Act
        openCard(async);
        async.elapse(openFor);

        // Assert
        expect(
          clockTicks,
          inInclusiveRange(
            openFor.inMinutes,
            minuteGranularTimes * openFor.inMinutes,
          ),
        );
        expect(async.pendingTimers, hasLength(pollTimers + rolloverTimers + 1));
        unawaited(subscription.cancel());
        closeInFakeTime(cubit, async);
      });
    });

    test('should not keep a clock timer or emit before the card opens', () {
      fakeAsync((async) {
        // Arrange
        final cubit = startInFakeTime(async);
        final emitted = <UsageState>[];
        final subscription = cubit.stream.listen(emitted.add);

        // Act
        async.elapse(UsageCubit.pollInterval - const Duration(seconds: 1));

        // Assert
        expect(emitted, isEmpty);
        expect(async.pendingTimers, hasLength(pollTimers));
        unawaited(subscription.cancel());
        closeInFakeTime(cubit, async);
      });
    });

    test('should stop the clock when the card closes', () {
      fakeAsync((async) {
        // Arrange
        final cubit = startInFakeTime(async);
        openCard(async);
        async.elapse(const Duration(minutes: 2) + margin);
        expect(updatedText(cubit), '2m ago');
        final emitted = <UsageState>[];
        final subscription = cubit.stream.listen(emitted.add);

        // Act
        closeCard(async);
        async.elapse(
          UsageCubit.pollInterval - async.elapsed - const Duration(seconds: 1),
        );

        // Assert
        expect(emitted, isEmpty);
        expect(async.pendingTimers, hasLength(pollTimers));
        unawaited(subscription.cancel());
        closeInFakeTime(cubit, async);
      });
    });

    test('should cancel the clock on close', () {
      fakeAsync((async) {
        // Arrange
        final cubit = startInFakeTime(async);
        openCard(async);
        async.elapse(const Duration(minutes: 1) + margin);
        expect(updatedText(cubit), '1m ago');

        // Act
        closeInFakeTime(cubit, async);

        // Assert
        expect(async.pendingTimers, isEmpty);
      });
    });
  });

  group('UsageCubit rate-limit backoff', () {
    test('should wait for retryAfter when the server sends it', () {
      fakeAsync((async) {
        // Arrange
        when(() => claude.fetchUsage()).thenAnswer(
          (_) async =>
              throw const RateLimitedFailure(retryAfter: Duration(minutes: 2)),
        );
        final cubit = startInFakeTime(async);
        verify(() => claude.fetchUsage()).called(1);

        // Act
        async.elapse(const Duration(minutes: 1, seconds: 59));

        // Assert
        verifyNever(() => claude.fetchUsage());

        // Act
        async.elapse(const Duration(seconds: 1));

        // Assert
        verify(() => claude.fetchUsage()).called(1);
        closeInFakeTime(cubit, async);
      });
    });

    test('should double the default delay per consecutive rate limit, '
        'capped at 15 minutes', () {
      fakeAsync((async) {
        // Arrange
        when(
          () => claude.fetchUsage(),
        ).thenAnswer((_) async => throw rateLimited);
        final cubit = startInFakeTime(async);
        verify(() => claude.fetchUsage()).called(1);
        final expectedDelays = [
          60,
          120,
          240,
          480,
          900,
          900,
        ].map((seconds) => Duration(seconds: seconds));

        for (final (index, delay) in expectedDelays.indexed) {
          // Assert
          final claudeState = cubit.state.of(UsageProvider.claude);
          expect(claudeState.consecutiveRateLimits, index + 1);
          expect(claudeState.retryAt, t0.add(async.elapsed).add(delay));

          // Act
          async.elapse(delay - const Duration(seconds: 1));

          // Assert
          verifyNever(() => claude.fetchUsage());

          // Act
          async.elapse(const Duration(seconds: 1));

          // Assert
          verify(() => claude.fetchUsage()).called(1);
        }
        closeInFakeTime(cubit, async);
      });
    });

    test('should reset the backoff after a success', () {
      fakeAsync((async) {
        // Arrange
        final answers = <Future<ProviderUsage> Function()>[
          () => Future.error(rateLimited),
          () => Future.error(rateLimited),
          () => Future.value(claudeUsage),
          () => Future.error(rateLimited),
        ];
        var call = 0;
        when(() => claude.fetchUsage()).thenAnswer((_) => answers[call++]());
        final cubit = startInFakeTime(async);
        async.elapse(const Duration(seconds: 60));

        // Act
        async.elapse(const Duration(seconds: 120));

        // Assert
        expect(
          cubit.state.of(UsageProvider.claude),
          ProviderUsageState(
            usage: claudeUsage,
            lastAttemptAt: t0.add(async.elapsed),
            lastSuccessAt: t0.add(async.elapsed),
          ),
        );

        // Act
        async.elapse(UsageCubit.pollInterval);

        // Assert
        final claudeState = cubit.state.of(UsageProvider.claude);
        expect(claudeState.consecutiveRateLimits, 1);
        expect(
          claudeState.retryAt,
          t0.add(async.elapsed).add(const Duration(seconds: 60)),
        );
        expect(claudeState.usage, claudeUsage);
        closeInFakeTime(cubit, async);
      });
    });
  });

  group('UsageCubit menu bar title', () {
    blocTest<UsageCubit, UsageState>(
      'should set the title from each state and skip unchanged titles',
      setUp: () => when(
        () => snapshots.load(),
      ).thenAnswer((_) async => {UsageProvider.claude: cachedClaude}),
      build: buildCubit,
      act: (cubit) => cubit.start(),
      verify: (_) {
        final titles = verify(() => statusBar.setTitle(captureAny())).captured;
        expect(titles, [
          'C –% · O –%',
          'C 40% · O –%',
          'C 50% · O –%',
          'C 50% · O 15%',
        ]);
      },
    );

    blocTest<UsageCubit, UsageState>(
      'should report a title the status bar rejects as an error',
      setUp: () => when(
        () => statusBar.setTitle(any()),
      ).thenAnswer((_) async => throw PlatformException(code: 'fake')),
      build: buildCubit,
      act: (cubit) => cubit.start(),
      errors: () => everyElement(isA<PlatformException>()),
      verify: (cubit) {
        expect(cubit.state.of(UsageProvider.claude).usage, claudeUsage);
      },
    );
  });

  group('UsageCubit menu bar title rollover', () {
    const claudeSessionReset = Duration(minutes: 1);
    const chatGptSessionReset = Duration(minutes: 2);
    final claudeResetting = buildUsage(
      windows: [
        buildWindow(usedPercent: 50, resetsAt: t0.add(claudeSessionReset)),
        buildWeeklyWindow(
          usedPercent: 20,
          resetsAt: t0.add(const Duration(days: 3)),
        ),
      ],
    );
    final chatGptResetting = buildUsage(
      provider: UsageProvider.chatGpt,
      windows: [
        buildWindow(usedPercent: 40, resetsAt: t0.add(chatGptSessionReset)),
        buildWeeklyWindow(
          usedPercent: 15,
          resetsAt: t0.add(const Duration(days: 6)),
        ),
      ],
    );
    const pollTimers = 2;

    List<Object?> sentTitles() {
      return verify(() => statusBar.setTitle(captureAny())).captured;
    }

    void answerWithResettingUsage() {
      when(() => claude.fetchUsage()).thenAnswer((_) async => claudeResetting);
      when(
        () => chatGpt.fetchUsage(),
      ).thenAnswer((_) async => chatGptResetting);
    }

    test('should roll the title over exactly at each main-window reset '
        'without fetching', () {
      fakeAsync((async) {
        // Arrange
        answerWithResettingUsage();
        final cubit = startInFakeTime(async);
        verify(() => claude.fetchUsage()).called(1);
        verify(() => chatGpt.fetchUsage()).called(1);
        expect(sentTitles().last, 'C 50% · O 40%');

        // Act
        async.elapse(claudeSessionReset - const Duration(seconds: 1));

        // Assert
        verifyNever(() => statusBar.setTitle(any()));

        // Act
        async.elapse(const Duration(seconds: 1));

        // Assert
        expect(sentTitles(), ['C 20% · O 40%']);
        expect(cubit.state.now, t0.add(claudeSessionReset));

        // Act
        async.elapse(
          chatGptSessionReset - claudeSessionReset - const Duration(seconds: 1),
        );

        // Assert
        verifyNever(() => statusBar.setTitle(any()));

        // Act
        async.elapse(const Duration(seconds: 1));

        // Assert
        expect(sentTitles(), ['C 20% · O 15%']);
        expect(cubit.state.now, t0.add(chatGptSessionReset));
        verifyNever(() => claude.fetchUsage());
        verifyNever(() => chatGpt.fetchUsage());
        closeInFakeTime(cubit, async);
      });
    });

    final noRolloverCases = <({String description, ProviderUsage usage})>[
      (
        description: 'only scoped or other windows reset soon',
        usage: buildUsage(
          windows: [
            buildWindow(
              usedPercent: 50,
              resetsAt: t0.add(const Duration(days: 1)),
            ),
            buildWeeklyWindow(
              usedPercent: 20,
              resetsAt: t0.add(const Duration(days: 3)),
            ),
            buildWeeklyWindow(
              usedPercent: 90,
              label: 'Weekly · Opus',
              resetsAt: t0.add(const Duration(minutes: 2)),
            ),
            buildWindow(
              id: 'other',
              kind: UsageWindowKind.other,
              usedPercent: 70,
              resetsAt: t0.add(const Duration(minutes: 2)),
            ),
          ],
        ),
      ),
      (
        description: 'nothing resets in the future',
        usage: buildUsage(
          windows: [
            buildWindow(
              usedPercent: 50,
              resetsAt: t0.subtract(const Duration(hours: 1)),
            ),
            buildWeeklyWindow(usedPercent: 20),
          ],
        ),
      ),
    ];

    for (final testCase in noRolloverCases) {
      test('should not roll the title over before the next poll when '
          '${testCase.description}', () {
        fakeAsync((async) {
          // Arrange
          when(
            () => claude.fetchUsage(),
          ).thenAnswer((_) async => testCase.usage);
          final cubit = startInFakeTime(async);
          sentTitles();

          // Act
          async.elapse(UsageCubit.pollInterval - const Duration(seconds: 1));

          // Assert
          expect(cubit.state.now, t0);
          verifyNever(() => statusBar.setTitle(any()));
          closeInFakeTime(cubit, async);
        });
      });
    }

    test('should not keep a rollover timer when nothing resets in the '
        'future', () {
      fakeAsync((async) {
        // Arrange & Act
        final cubit = startInFakeTime(async);

        // Assert
        expect(async.pendingTimers, hasLength(pollTimers));
        closeInFakeTime(cubit, async);
      });
    });

    test('should keep a single rollover timer across state changes', () {
      fakeAsync((async) {
        // Arrange
        answerWithResettingUsage();
        final cubit = startInFakeTime(async);
        expect(async.pendingTimers, hasLength(pollTimers + 1));

        // Act
        unawaited(cubit.refresh());
        async.flushMicrotasks();
        async.elapse(const Duration(minutes: 1));
        unawaited(cubit.refresh());
        async.flushMicrotasks();

        // Assert
        expect(async.pendingTimers, hasLength(pollTimers + 1));
        closeInFakeTime(cubit, async);
      });
    });

    test('should reschedule from the wall clock after the system wakes', () {
      fakeAsync((async) {
        // Arrange
        answerWithResettingUsage();
        var sleptFor = Duration.zero;
        final cubit = buildCubit(now: () => t0.add(async.elapsed + sleptFor));
        unawaited(cubit.start());
        async.flushMicrotasks();
        sentTitles();

        // Act
        sleptFor = const Duration(minutes: 1, seconds: 30);
        events.add(StatusBarEvent.systemDidWake);
        async.flushMicrotasks();

        // Assert
        expect(sentTitles(), ['C 20% · O 40%']);

        // Act
        async.elapse(
          chatGptSessionReset - sleptFor - const Duration(seconds: 1),
        );

        // Assert
        verifyNever(() => statusBar.setTitle(any()));

        // Act
        async.elapse(const Duration(seconds: 1));

        // Assert
        expect(sentTitles(), ['C 20% · O 15%']);
        closeInFakeTime(cubit, async);
      });
    });

    test('should cancel the rollover timer on close', () {
      fakeAsync((async) {
        // Arrange
        answerWithResettingUsage();
        final cubit = startInFakeTime(async);
        sentTitles();

        // Act
        closeInFakeTime(cubit, async);

        // Assert
        expect(async.pendingTimers, isEmpty);

        // Act
        async.elapse(chatGptSessionReset);

        // Assert
        verifyNever(() => statusBar.setTitle(any()));
      });
    });
  });

  group('UsageCubit.updatePopoverHeight', () {
    final heightCases = [
      (contentHeight: 120.0, sentHeight: UsageCubit.minPopoverHeight),
      (contentHeight: 350.2, sentHeight: 351.0),
      (contentHeight: 900.0, sentHeight: UsageCubit.maxPopoverHeight),
    ];

    for (final testCase in heightCases) {
      test('should send ${testCase.sentHeight} for content '
          '${testCase.contentHeight} tall', () {
        // Arrange
        final cubit = buildCubit();

        // Act
        cubit.updatePopoverHeight(testCase.contentHeight);

        // Assert
        verify(() => statusBar.setPopoverHeight(testCase.sentHeight)).called(1);
      });
    }

    test('should not resend an unchanged height', () {
      // Arrange
      final cubit = buildCubit();

      // Act
      cubit
        ..updatePopoverHeight(300)
        ..updatePopoverHeight(299.5)
        ..updatePopoverHeight(300);

      // Assert
      verify(() => statusBar.setPopoverHeight(300)).called(1);
    });
  });

  group('UsageCubit.quit', () {
    test('should quit through the status bar', () {
      // Arrange
      final cubit = buildCubit();

      // Act
      cubit.quit();

      // Assert
      verify(() => statusBar.quit()).called(1);
    });
  });
}
