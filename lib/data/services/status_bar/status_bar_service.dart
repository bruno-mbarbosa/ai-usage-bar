enum StatusBarEvent {
  popoverWillShow,
  popoverShown,
  popoverClosed,
  systemDidWake,
}

abstract interface class StatusBarService {
  Stream<StatusBarEvent> get events;

  Future<void> setTitle(String title);

  Future<void> setPopoverHeight(double height);

  Future<void> closePopover();

  Future<void> quit();
}
