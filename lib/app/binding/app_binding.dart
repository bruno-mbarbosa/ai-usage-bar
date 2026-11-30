import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Schedules no frames while [isViewVisible] is false, as the framework does
/// for a hidden app. Making the view visible again schedules a frame.
mixin ViewVisibilityBinding on SchedulerBinding {
  bool _isViewVisible = true;

  bool get isViewVisible => _isViewVisible;

  set isViewVisible(bool visible) {
    if (visible == _isViewVisible) return;
    _isViewVisible = visible;
    if (visible) scheduleFrame();
  }

  @override
  bool get framesEnabled => super.framesEnabled && _isViewVisible;
}

class AppBinding extends WidgetsFlutterBinding with ViewVisibilityBinding {}
