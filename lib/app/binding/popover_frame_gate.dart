import 'dart:async';

import 'package:ai_usage_bar/app/binding/app_binding.dart';
import 'package:ai_usage_bar/data/services/status_bar/status_bar_service.dart';

class PopoverFrameGate {
  PopoverFrameGate({
    required StatusBarService statusBarService,
    required ViewVisibilityBinding binding,
  }) : _statusBarService = statusBarService,
       _binding = binding;

  final StatusBarService _statusBarService;
  final ViewVisibilityBinding _binding;

  StreamSubscription<StatusBarEvent>? _subscription;

  void start() {
    if (_subscription != null) return;
    _binding.isViewVisible = false;
    _subscription = _statusBarService.events.listen(_onStatusBarEvent);
  }

  void dispose() {
    unawaited(_subscription?.cancel());
    _subscription = null;
  }

  void _onStatusBarEvent(StatusBarEvent event) {
    final isVisible = switch (event) {
      StatusBarEvent.popoverWillShow || StatusBarEvent.popoverShown => true,
      StatusBarEvent.popoverClosed => false,
      StatusBarEvent.systemDidWake => null,
    };
    if (isVisible == null) return;
    _binding.isViewVisible = isVisible;
  }
}
