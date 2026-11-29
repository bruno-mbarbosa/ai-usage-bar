import 'package:ai_usage_bar/domain/models/launch_at_login_status.dart';

abstract interface class LaunchAtLoginService {
  Future<LaunchAtLoginStatus> status();

  Future<LaunchAtLoginStatus> setEnabled({required bool enabled});

  Future<void> openLoginItemsSettings();
}
