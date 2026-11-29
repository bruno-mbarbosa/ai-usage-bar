import 'package:ai_usage_bar/data/services/launch_at_login/launch_at_login_service.dart';
import 'package:ai_usage_bar/domain/models/launch_at_login_status.dart';
import 'package:ai_usage_bar/ui/usage/launch_at_login/bloc/launch_at_login_cubit.dart';
import 'package:ai_usage_bar/ui/usage/launch_at_login/bloc/launch_at_login_state.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:mocktail/mocktail.dart';

class MockLaunchAtLoginService extends Mock implements LaunchAtLoginService {}

class MockLaunchAtLoginCubit extends MockCubit<LaunchAtLoginState>
    implements LaunchAtLoginCubit {}

const enabledStatus = LaunchAtLoginStatus(
  isSupported: true,
  isEnabled: true,
  requiresApproval: false,
);

const disabledStatus = LaunchAtLoginStatus(
  isSupported: true,
  isEnabled: false,
  requiresApproval: false,
);

const approvalStatus = LaunchAtLoginStatus(
  isSupported: true,
  isEnabled: false,
  requiresApproval: true,
);

const unsupportedStatus = LaunchAtLoginStatus(
  isSupported: false,
  isEnabled: false,
  requiresApproval: false,
);
