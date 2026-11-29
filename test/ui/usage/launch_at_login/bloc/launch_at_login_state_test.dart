import 'package:ai_usage_bar/domain/models/launch_at_login_status.dart';
import 'package:ai_usage_bar/ui/usage/launch_at_login/bloc/launch_at_login_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/launch_at_login_mocks.dart';

void main() {
  group('LaunchAtLoginState', () {
    final cases =
        <
          ({
            String description,
            LaunchAtLoginStatus? status,
            bool isSupported,
            bool isOn,
            bool requiresApproval,
          })
        >[
          (
            description: 'an unknown status',
            status: null,
            isSupported: false,
            isOn: false,
            requiresApproval: false,
          ),
          (
            description: 'an unsupported system',
            status: unsupportedStatus,
            isSupported: false,
            isOn: false,
            requiresApproval: false,
          ),
          (
            description: 'a disabled login item',
            status: disabledStatus,
            isSupported: true,
            isOn: false,
            requiresApproval: false,
          ),
          (
            description: 'an enabled login item',
            status: enabledStatus,
            isSupported: true,
            isOn: true,
            requiresApproval: false,
          ),
          (
            description: 'a login item waiting for approval',
            status: approvalStatus,
            isSupported: true,
            isOn: true,
            requiresApproval: true,
          ),
        ];

    for (final testCase in cases) {
      test('should describe ${testCase.description}', () {
        // Arrange
        final state = LaunchAtLoginState(status: testCase.status);

        // Act & Assert
        expect(state.isSupported, testCase.isSupported);
        expect(state.isOn, testCase.isOn);
        expect(state.requiresApproval, testCase.requiresApproval);
      });
    }

    test('should drop the failure and mark the update when updating', () {
      // Arrange
      const state = LaunchAtLoginState(
        status: enabledStatus,
        failure: LaunchAtLoginFailure.openSettings,
      );

      // Act
      final updating = state.updating();

      // Assert
      expect(
        updating,
        const LaunchAtLoginState(status: enabledStatus, isUpdating: true),
      );
    });

    final failedCases =
        <({String description, LaunchAtLoginStatus? status, Object expected})>[
          (
            description: 'keep the current status without a new one',
            status: null,
            expected: const LaunchAtLoginState(
              status: enabledStatus,
              failure: LaunchAtLoginFailure.update,
            ),
          ),
          (
            description: 'take the new status when given',
            status: disabledStatus,
            expected: const LaunchAtLoginState(
              status: disabledStatus,
              failure: LaunchAtLoginFailure.update,
            ),
          ),
        ];

    for (final testCase in failedCases) {
      test('should ${testCase.description} when failing', () {
        // Arrange
        const state = LaunchAtLoginState(
          status: enabledStatus,
          isUpdating: true,
        );

        // Act
        final failed = state.failed(
          LaunchAtLoginFailure.update,
          status: testCase.status,
        );

        // Assert
        expect(failed, testCase.expected);
      });
    }
  });
}
