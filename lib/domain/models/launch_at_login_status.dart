import 'package:equatable/equatable.dart';

class LaunchAtLoginStatus extends Equatable {
  const LaunchAtLoginStatus({
    required this.isSupported,
    required this.isEnabled,
    required this.requiresApproval,
  });

  final bool isSupported;

  final bool isEnabled;

  final bool requiresApproval;

  bool get isRegistered => isEnabled || requiresApproval;

  @override
  List<Object?> get props => [isSupported, isEnabled, requiresApproval];
}
