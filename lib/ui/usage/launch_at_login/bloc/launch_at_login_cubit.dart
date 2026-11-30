import 'dart:async';

import 'package:ai_usage_bar/data/services/launch_at_login/launch_at_login_service.dart';
import 'package:ai_usage_bar/data/services/status_bar/status_bar_service.dart';
import 'package:ai_usage_bar/domain/models/launch_at_login_status.dart';
import 'package:ai_usage_bar/ui/usage/launch_at_login/bloc/launch_at_login_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class LaunchAtLoginCubit extends Cubit<LaunchAtLoginState> {
  LaunchAtLoginCubit({
    required LaunchAtLoginService launchAtLoginService,
    required StatusBarService statusBarService,
  }) : _launchAtLoginService = launchAtLoginService,
       _statusBarService = statusBarService,
       super(const LaunchAtLoginState());

  final LaunchAtLoginService _launchAtLoginService;
  final StatusBarService _statusBarService;

  StreamSubscription<StatusBarEvent>? _eventsSubscription;
  bool _started = false;

  Future<void> start() async {
    if (_started) return;
    _started = true;
    _eventsSubscription = _statusBarService.events
        .where((event) => event == StatusBarEvent.popoverWillShow)
        .listen((_) => unawaited(load()));
    await load();
  }

  Future<void> load() async {
    if (isClosed || state.isUpdating) return;
    final status = await _readStatus();
    if (status == null || isClosed || state.isUpdating) return;
    emit(LaunchAtLoginState(status: status));
  }

  Future<void> setEnabled({required bool enabled}) async {
    if (isClosed || state.isUpdating || !state.isSupported) return;
    emit(state.updating());

    final LaunchAtLoginStatus status;
    try {
      status = await _launchAtLoginService.setEnabled(enabled: enabled);
    } catch (error, stackTrace) {
      _reportError(error, stackTrace);
      await _recoverFromFailedUpdate();
      return;
    }

    if (isClosed) return;
    emit(LaunchAtLoginState(status: status));
  }

  Future<void> openLoginItemsSettings() async {
    try {
      await _launchAtLoginService.openLoginItemsSettings();
    } catch (error, stackTrace) {
      _reportError(error, stackTrace);
      if (isClosed) return;
      emit(state.failed(LaunchAtLoginFailure.openSettings));
    }
  }

  @override
  Future<void> close() {
    unawaited(_eventsSubscription?.cancel());
    return super.close();
  }

  Future<void> _recoverFromFailedUpdate() async {
    if (isClosed) return;
    final status = await _readStatus();
    if (isClosed) return;
    emit(state.failed(LaunchAtLoginFailure.update, status: status));
  }

  Future<LaunchAtLoginStatus?> _readStatus() async {
    try {
      return await _launchAtLoginService.status();
    } catch (error, stackTrace) {
      _reportError(error, stackTrace);
      return null;
    }
  }

  void _reportError(Object error, StackTrace stackTrace) {
    if (isClosed) return;
    addError(error, stackTrace);
  }
}
