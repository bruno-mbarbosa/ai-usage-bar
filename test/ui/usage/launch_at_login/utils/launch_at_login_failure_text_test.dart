import 'package:ai_usage_bar/ui/usage/launch_at_login/bloc/launch_at_login_state.dart';
import 'package:ai_usage_bar/ui/usage/launch_at_login/utils/launch_at_login_failure_text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('launchAtLoginFailureText', () {
    final cases = <({LaunchAtLoginFailure failure, String expected})>[
      (
        failure: LaunchAtLoginFailure.update,
        expected: "Couldn't change Open at Login.",
      ),
      (
        failure: LaunchAtLoginFailure.openSettings,
        expected: "Couldn't open System Settings.",
      ),
    ];

    for (final testCase in cases) {
      test('should describe the ${testCase.failure.name} failure', () {
        // Act
        final text = launchAtLoginFailureText(testCase.failure);

        // Assert
        expect(text, testCase.expected);
      });
    }
  });
}
