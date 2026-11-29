import 'package:ai_usage_bar/ui/usage/launch_at_login/bloc/launch_at_login_state.dart';
import 'package:ai_usage_bar/ui/usage/launch_at_login/utils/launch_at_login_strings.dart';

String launchAtLoginFailureText(LaunchAtLoginFailure failure) {
  return switch (failure) {
    LaunchAtLoginFailure.update => LaunchAtLoginStrings.updateFailed,
    LaunchAtLoginFailure.openSettings =>
      LaunchAtLoginStrings.openSettingsFailed,
  };
}
