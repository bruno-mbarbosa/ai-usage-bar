enum PopoverEvent { shown, closed }

abstract interface class StatusBarService {
  Stream<PopoverEvent> get popoverEvents;

  Future<void> setTitle(String title);

  Future<void> setPopoverHeight(double height);

  Future<void> closePopover();

  Future<void> quit();
}
