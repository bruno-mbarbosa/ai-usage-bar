import 'dart:async';

import 'package:ai_usage_bar/data/services/status_bar/status_bar_service.dart';
import 'package:flutter/services.dart';

class MethodChannelStatusBarService implements StatusBarService {
  MethodChannelStatusBarService() {
    _channel.setMethodCallHandler(_handleNativeCall);
  }

  static const _channel = MethodChannel('ai_usage_bar/status_bar');
  static const _setTitleMethod = 'setTitle';
  static const _setPopoverHeightMethod = 'setPopoverHeight';
  static const _closePopoverMethod = 'closePopover';
  static const _quitMethod = 'quit';
  static const _popoverWillShowMethod = 'popoverWillShow';
  static const _popoverDidShowMethod = 'popoverDidShow';
  static const _popoverDidCloseMethod = 'popoverDidClose';
  static const _systemDidWakeMethod = 'systemDidWake';
  static const _titleArgument = 'title';
  static const _heightArgument = 'height';

  final _events = StreamController<StatusBarEvent>.broadcast();

  @override
  Stream<StatusBarEvent> get events => _events.stream;

  @override
  Future<void> setTitle(String title) {
    return _channel.invokeMethod<void>(_setTitleMethod, {
      _titleArgument: title,
    });
  }

  @override
  Future<void> setPopoverHeight(double height) {
    return _channel.invokeMethod<void>(_setPopoverHeightMethod, {
      _heightArgument: height,
    });
  }

  @override
  Future<void> closePopover() {
    return _channel.invokeMethod<void>(_closePopoverMethod);
  }

  @override
  Future<void> quit() {
    return _channel.invokeMethod<void>(_quitMethod);
  }

  Future<void> dispose() {
    _channel.setMethodCallHandler(null);
    return _events.close();
  }

  Future<void> _handleNativeCall(MethodCall call) async {
    final event = switch (call.method) {
      _popoverWillShowMethod => StatusBarEvent.popoverWillShow,
      _popoverDidShowMethod => StatusBarEvent.popoverShown,
      _popoverDidCloseMethod => StatusBarEvent.popoverClosed,
      _systemDidWakeMethod => StatusBarEvent.systemDidWake,
      _ => throw MissingPluginException(
        'Status bar method ${call.method} is not implemented',
      ),
    };
    _events.add(event);
  }
}
