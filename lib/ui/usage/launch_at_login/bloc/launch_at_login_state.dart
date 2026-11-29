import 'package:ai_usage_bar/domain/models/launch_at_login_status.dart';
import 'package:equatable/equatable.dart';

enum LaunchAtLoginFailure { update, openSettings }

class LaunchAtLoginState extends Equatable {
  const LaunchAtLoginState({
    this.status,
    this.isUpdating = false,
    this.failure,
  });

  final LaunchAtLoginStatus? status;

  final bool isUpdating;

  final LaunchAtLoginFailure? failure;

  bool get isSupported => status?.isSupported ?? false;

  bool get isOn => status?.isRegistered ?? false;

  bool get requiresApproval => status?.requiresApproval ?? false;

  LaunchAtLoginState updating() {
    return LaunchAtLoginState(status: status, isUpdating: true);
  }

  LaunchAtLoginState failed(
    LaunchAtLoginFailure failure, {
    LaunchAtLoginStatus? status,
  }) {
    return LaunchAtLoginState(status: status ?? this.status, failure: failure);
  }

  @override
  List<Object?> get props => [status, isUpdating, failure];
}
