import 'package:ai_usage_bar/data/services/json/json_value.dart';
import 'package:ai_usage_bar/data/services/launch_at_login/launch_at_login_service.dart';
import 'package:ai_usage_bar/domain/models/launch_at_login_status.dart';
import 'package:flutter/services.dart';

class MethodChannelLaunchAtLoginService implements LaunchAtLoginService {
  const MethodChannelLaunchAtLoginService();

  static const _channel = MethodChannel('ai_usage_bar/launch_at_login');
  static const _getStatusMethod = 'getStatus';
  static const _setEnabledMethod = 'setEnabled';
  static const _openLoginItemsSettingsMethod = 'openLoginItemsSettings';
  static const _enabledArgument = 'enabled';
  static const _supportedKey = 'supported';
  static const _enabledKey = 'enabled';
  static const _requiresApprovalKey = 'requiresApproval';

  @override
  Future<LaunchAtLoginStatus> status() async {
    final reply = await _channel.invokeMapMethod<String, Object?>(
      _getStatusMethod,
    );
    return _decodeStatus(reply);
  }

  @override
  Future<LaunchAtLoginStatus> setEnabled({required bool enabled}) async {
    final reply = await _channel.invokeMapMethod<String, Object?>(
      _setEnabledMethod,
      {_enabledArgument: enabled},
    );
    return _decodeStatus(reply);
  }

  @override
  Future<void> openLoginItemsSettings() {
    return _channel.invokeMethod<void>(_openLoginItemsSettingsMethod);
  }

  static LaunchAtLoginStatus _decodeStatus(Map<String, Object?>? reply) {
    final isSupported = reply?[_supportedKey].asJsonBool;
    final isEnabled = reply?[_enabledKey].asJsonBool;
    final requiresApproval = reply?[_requiresApprovalKey].asJsonBool;
    if (isSupported == null || isEnabled == null || requiresApproval == null) {
      throw FormatException('Invalid launch at login status', reply);
    }
    return LaunchAtLoginStatus(
      isSupported: isSupported,
      isEnabled: isEnabled,
      requiresApproval: requiresApproval,
    );
  }
}
