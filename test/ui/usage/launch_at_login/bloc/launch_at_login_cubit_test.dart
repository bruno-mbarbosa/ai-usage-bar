import 'dart:async';

import 'package:ai_usage_bar/data/services/status_bar/status_bar_service.dart';
import 'package:ai_usage_bar/domain/models/launch_at_login_status.dart';
import 'package:ai_usage_bar/ui/usage/launch_at_login/bloc/launch_at_login_cubit.dart';
import 'package:ai_usage_bar/ui/usage/launch_at_login/bloc/launch_at_login_state.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/launch_at_login_mocks.dart';
import '../../../../helpers/usage_mocks.dart';

void main() {
  final registrationError = PlatformException(
    code: 'failed',
    message: 'Operation not permitted',
  );

  late MockLaunchAtLoginService service;
  late MockStatusBarService statusBar;
  late StreamController<StatusBarEvent> events;

  setUp(() {
    service = MockLaunchAtLoginService();
    statusBar = MockStatusBarService();
    events = StreamController<StatusBarEvent>.broadcast();

    when(() => statusBar.events).thenAnswer((_) => events.stream);
    when(() => service.status()).thenAnswer((_) async => disabledStatus);
    when(
      () => service.setEnabled(enabled: any(named: 'enabled')),
    ).thenAnswer((_) async => enabledStatus);
    when(() => service.openLoginItemsSettings()).thenAnswer((_) async {});
  });

  tearDown(() async {
    await events.close();
  });

  LaunchAtLoginCubit buildCubit() {
    return LaunchAtLoginCubit(
      launchAtLoginService: service,
      statusBarService: statusBar,
    );
  }

  group('LaunchAtLoginCubit.start', () {
    final statuses = <({String description, LaunchAtLoginStatus status})>[
      (description: 'enabled', status: enabledStatus),
      (description: 'disabled', status: disabledStatus),
      (description: 'waiting for approval', status: approvalStatus),
      (description: 'unsupported', status: unsupportedStatus),
    ];

    for (final testCase in statuses) {
      blocTest<LaunchAtLoginCubit, LaunchAtLoginState>(
        'should load the status when it is ${testCase.description}',
        setUp: () => when(
          () => service.status(),
        ).thenAnswer((_) async => testCase.status),
        build: buildCubit,
        act: (cubit) => cubit.start(),
        expect: () => [LaunchAtLoginState(status: testCase.status)],
      );
    }

    blocTest<LaunchAtLoginCubit, LaunchAtLoginState>(
      'should stay hidden and report the error when the status cannot be read',
      setUp: () => when(() => service.status()).thenThrow(registrationError),
      build: buildCubit,
      act: (cubit) => cubit.start(),
      expect: () => <LaunchAtLoginState>[],
      errors: () => [registrationError],
      verify: (cubit) => expect(cubit.state.isSupported, isFalse),
    );

    blocTest<LaunchAtLoginCubit, LaunchAtLoginState>(
      'should only start once',
      build: buildCubit,
      act: (cubit) async {
        await cubit.start();
        await cubit.start();
      },
      verify: (_) => verify(() => service.status()).called(1),
    );
  });

  group('LaunchAtLoginCubit status bar events', () {
    blocTest<LaunchAtLoginCubit, LaunchAtLoginState>(
      'should read the status again when the popover is about to show',
      build: buildCubit,
      act: (cubit) async {
        await cubit.start();
        when(() => service.status()).thenAnswer((_) async => approvalStatus);
        events.add(StatusBarEvent.popoverWillShow);
      },
      expect: () => [
        const LaunchAtLoginState(status: disabledStatus),
        const LaunchAtLoginState(status: approvalStatus),
      ],
    );

    for (final event in [
      StatusBarEvent.popoverShown,
      StatusBarEvent.popoverClosed,
      StatusBarEvent.systemDidWake,
    ]) {
      blocTest<LaunchAtLoginCubit, LaunchAtLoginState>(
        'should not read the status again on ${event.name}',
        build: buildCubit,
        act: (cubit) async {
          await cubit.start();
          events.add(event);
        },
        verify: (_) => verify(() => service.status()).called(1),
      );
    }

    blocTest<LaunchAtLoginCubit, LaunchAtLoginState>(
      'should clear a failure when the status is read again',
      build: buildCubit,
      seed: () => const LaunchAtLoginState(
        status: disabledStatus,
        failure: LaunchAtLoginFailure.update,
      ),
      act: (cubit) => cubit.load(),
      expect: () => [const LaunchAtLoginState(status: disabledStatus)],
    );

    blocTest<LaunchAtLoginCubit, LaunchAtLoginState>(
      'should not read the status while an update is in flight',
      build: buildCubit,
      seed: () =>
          const LaunchAtLoginState(status: disabledStatus, isUpdating: true),
      act: (cubit) => cubit.load(),
      expect: () => <LaunchAtLoginState>[],
      verify: (_) => verifyNever(() => service.status()),
    );

    test('should stop listening to the status bar after close', () async {
      // Arrange
      final cubit = buildCubit();
      await cubit.start();

      // Act
      await cubit.close();
      events.add(StatusBarEvent.popoverWillShow);
      await pumpEventQueue();

      // Assert
      verify(() => service.status()).called(1);
    });
  });

  group('LaunchAtLoginCubit.setEnabled', () {
    final cases =
        <
          ({
            String description,
            LaunchAtLoginStatus current,
            bool enabled,
            LaunchAtLoginStatus result,
          })
        >[
          (
            description: 'turn it on',
            current: disabledStatus,
            enabled: true,
            result: enabledStatus,
          ),
          (
            description: 'turn it off',
            current: enabledStatus,
            enabled: false,
            result: disabledStatus,
          ),
          (
            description: 'wait for approval after turning it on',
            current: disabledStatus,
            enabled: true,
            result: approvalStatus,
          ),
          (
            description: 'turn it off while waiting for approval',
            current: approvalStatus,
            enabled: false,
            result: disabledStatus,
          ),
        ];

    for (final testCase in cases) {
      blocTest<LaunchAtLoginCubit, LaunchAtLoginState>(
        'should ${testCase.description}',
        setUp: () => when(
          () => service.setEnabled(enabled: testCase.enabled),
        ).thenAnswer((_) async => testCase.result),
        build: buildCubit,
        seed: () => LaunchAtLoginState(status: testCase.current),
        act: (cubit) => cubit.setEnabled(enabled: testCase.enabled),
        expect: () => [
          LaunchAtLoginState(status: testCase.current, isUpdating: true),
          LaunchAtLoginState(status: testCase.result),
        ],
        verify: (_) => verify(
          () => service.setEnabled(enabled: testCase.enabled),
        ).called(1),
      );
    }

    blocTest<LaunchAtLoginCubit, LaunchAtLoginState>(
      'should report a failed update and show the status read afterwards',
      setUp: () {
        when(
          () => service.setEnabled(enabled: true),
        ).thenThrow(registrationError);
        when(() => service.status()).thenAnswer((_) async => approvalStatus);
      },
      build: buildCubit,
      seed: () => const LaunchAtLoginState(status: disabledStatus),
      act: (cubit) => cubit.setEnabled(enabled: true),
      expect: () => [
        const LaunchAtLoginState(status: disabledStatus, isUpdating: true),
        const LaunchAtLoginState(
          status: approvalStatus,
          failure: LaunchAtLoginFailure.update,
        ),
      ],
      errors: () => [registrationError],
    );

    blocTest<LaunchAtLoginCubit, LaunchAtLoginState>(
      'should keep the last status when the update and the re-read both fail',
      setUp: () {
        when(
          () => service.setEnabled(enabled: false),
        ).thenThrow(registrationError);
        when(() => service.status()).thenThrow(registrationError);
      },
      build: buildCubit,
      seed: () => const LaunchAtLoginState(status: enabledStatus),
      act: (cubit) => cubit.setEnabled(enabled: false),
      expect: () => [
        const LaunchAtLoginState(status: enabledStatus, isUpdating: true),
        const LaunchAtLoginState(
          status: enabledStatus,
          failure: LaunchAtLoginFailure.update,
        ),
      ],
      errors: () => [registrationError, registrationError],
    );

    blocTest<LaunchAtLoginCubit, LaunchAtLoginState>(
      'should clear a previous failure when an update succeeds',
      build: buildCubit,
      seed: () => const LaunchAtLoginState(
        status: disabledStatus,
        failure: LaunchAtLoginFailure.openSettings,
      ),
      act: (cubit) => cubit.setEnabled(enabled: true),
      expect: () => [
        const LaunchAtLoginState(status: disabledStatus, isUpdating: true),
        const LaunchAtLoginState(status: enabledStatus),
      ],
    );

    final ignoredCases = <({String description, LaunchAtLoginState seed})>[
      (
        description: 'before the status is known',
        seed: const LaunchAtLoginState(),
      ),
      (
        description: 'when unsupported',
        seed: const LaunchAtLoginState(status: unsupportedStatus),
      ),
      (
        description: 'while another update is in flight',
        seed: const LaunchAtLoginState(
          status: disabledStatus,
          isUpdating: true,
        ),
      ),
    ];

    for (final testCase in ignoredCases) {
      blocTest<LaunchAtLoginCubit, LaunchAtLoginState>(
        'should ignore a toggle ${testCase.description}',
        build: buildCubit,
        seed: () => testCase.seed,
        act: (cubit) => cubit.setEnabled(enabled: true),
        expect: () => <LaunchAtLoginState>[],
        verify: (_) => verifyNever(
          () => service.setEnabled(enabled: any(named: 'enabled')),
        ),
      );
    }
  });

  group('LaunchAtLoginCubit.openLoginItemsSettings', () {
    blocTest<LaunchAtLoginCubit, LaunchAtLoginState>(
      'should open the Login Items settings',
      build: buildCubit,
      seed: () => const LaunchAtLoginState(status: approvalStatus),
      act: (cubit) => cubit.openLoginItemsSettings(),
      expect: () => <LaunchAtLoginState>[],
      verify: (_) => verify(() => service.openLoginItemsSettings()).called(1),
    );

    blocTest<LaunchAtLoginCubit, LaunchAtLoginState>(
      'should report a failure to open the settings',
      setUp: () => when(
        () => service.openLoginItemsSettings(),
      ).thenThrow(registrationError),
      build: buildCubit,
      seed: () => const LaunchAtLoginState(status: approvalStatus),
      act: (cubit) => cubit.openLoginItemsSettings(),
      expect: () => [
        const LaunchAtLoginState(
          status: approvalStatus,
          failure: LaunchAtLoginFailure.openSettings,
        ),
      ],
      errors: () => [registrationError],
    );
  });
}
