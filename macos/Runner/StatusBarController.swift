import Cocoa

protocol StatusBar: AnyObject {
  func setTitle(_ title: String)
  func setPopoverHeight(_ height: CGFloat)
  func closePopover()
  func quit()
}

protocol StatusBarDelegate: AnyObject {
  func statusBarPopoverWillShow()
  func statusBarPopoverDidShow(in window: NSWindow?)
  func statusBarPopoverDidClose()
}

final class StatusBarController: NSObject, StatusBar {
  private static let popoverWidth: CGFloat = 360
  private static let initialPopoverHeight: CGFloat = 440
  private static let menuBarIconName = "MenuBarIcon"
  private static let menuBarIconSize = NSSize(width: 18, height: 18)
  private static let symbolNames = ["gauge.with.dots.needle.33percent", "gauge"]
  private static let accessibilityLabel = "AI Usage Bar"
  private static let quitTitle = "Quit AI Usage Bar"
  private static let quitKeyEquivalent = "q"

  weak var delegate: StatusBarDelegate?

  private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
  private let popover = NSPopover()
  private let quitMenu = NSMenu()
  private var quitShortcutMonitor: Any?

  init(contentViewController: NSViewController) {
    super.init()
    configureButton()
    configurePopover(contentViewController: contentViewController)
    configureQuitMenu()
    installQuitShortcut()
  }

  deinit {
    if let quitShortcutMonitor {
      NSEvent.removeMonitor(quitShortcutMonitor)
    }
    NSStatusBar.system.removeStatusItem(statusItem)
  }

  func setTitle(_ title: String) {
    statusItem.button?.title = title
  }

  func setPopoverHeight(_ height: CGFloat) {
    popover.contentSize = NSSize(width: Self.popoverWidth, height: height)
  }

  func closePopover() {
    guard popover.isShown else { return }
    popover.performClose(nil)
  }

  func quit() {
    NSApp.terminate(nil)
  }

  private func configureButton() {
    guard let button = statusItem.button else { return }
    button.image = Self.makeStatusImage()
    button.imagePosition = .imageLeading
    button.font = .monospacedDigitSystemFont(
      ofSize: NSFont.menuBarFont(ofSize: 0).pointSize,
      weight: .regular
    )
    button.target = self
    button.action = #selector(handleClick(_:))
    button.sendAction(on: [.leftMouseUp, .rightMouseUp])
  }

  private func configurePopover(contentViewController: NSViewController) {
    let size = NSSize(width: Self.popoverWidth, height: Self.initialPopoverHeight)
    contentViewController.view.setFrameSize(size)
    popover.contentViewController = contentViewController
    popover.contentSize = size
    popover.behavior = .transient
    popover.delegate = self
  }

  private func configureQuitMenu() {
    let quitItem = NSMenuItem(
      title: Self.quitTitle,
      action: #selector(NSApplication.terminate(_:)),
      keyEquivalent: Self.quitKeyEquivalent
    )
    quitItem.target = NSApp
    quitMenu.addItem(quitItem)
    quitMenu.delegate = self
  }

  private func installQuitShortcut() {
    quitShortcutMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
      guard Self.isQuitShortcut(event) else { return event }
      NSApp.terminate(nil)
      return nil
    }
  }

  @objc private func handleClick(_ sender: NSStatusBarButton) {
    if Self.isMenuRequest(NSApp.currentEvent) {
      showQuitMenu()
      return
    }
    togglePopover(from: sender)
  }

  private func togglePopover(from button: NSStatusBarButton) {
    if popover.isShown {
      popover.performClose(nil)
      return
    }
    popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
    popover.contentViewController?.view.window?.makeKey()
    Self.activateApp()
  }

  private func showQuitMenu() {
    closePopover()
    statusItem.menu = quitMenu
    statusItem.button?.performClick(nil)
  }

  private func isPressOnStatusItem(_ event: NSEvent?) -> Bool {
    guard let event, event.type == .leftMouseDown, let buttonWindow = statusItem.button?.window
    else {
      return false
    }
    return event.window === buttonWindow || buttonWindow.frame.contains(NSEvent.mouseLocation)
  }

  private static func makeStatusImage() -> NSImage? {
    let image = makeMenuBarIcon() ?? makeSymbolImage()
    image?.isTemplate = true
    return image
  }

  private static func makeMenuBarIcon() -> NSImage? {
    guard let image = NSImage(named: menuBarIconName)?.copy() as? NSImage else { return nil }
    image.size = menuBarIconSize
    image.accessibilityDescription = accessibilityLabel
    return image
  }

  private static func makeSymbolImage() -> NSImage? {
    return symbolNames.lazy
      .compactMap { NSImage(systemSymbolName: $0, accessibilityDescription: accessibilityLabel) }
      .first
  }

  private static func isMenuRequest(_ event: NSEvent?) -> Bool {
    guard let event else { return false }
    if event.type == .rightMouseUp {
      return true
    }
    return event.type == .leftMouseUp && event.modifierFlags.contains(.control)
  }

  private static func isQuitShortcut(_ event: NSEvent) -> Bool {
    let modifiers = event.modifierFlags.intersection([.command, .shift, .option, .control])
    return modifiers == .command
      && event.charactersIgnoringModifiers?.lowercased() == quitKeyEquivalent
  }

  private static func activateApp() {
    if #available(macOS 14.0, *) {
      NSApp.activate()
    } else {
      NSApp.activate(ignoringOtherApps: true)
    }
  }
}

extension StatusBarController: NSPopoverDelegate {
  func popoverShouldClose(_ popover: NSPopover) -> Bool {
    return !isPressOnStatusItem(NSApp.currentEvent)
  }

  func popoverWillShow(_ notification: Notification) {
    delegate?.statusBarPopoverWillShow()
  }

  func popoverDidShow(_ notification: Notification) {
    delegate?.statusBarPopoverDidShow(in: popover.contentViewController?.view.window)
  }

  func popoverDidClose(_ notification: Notification) {
    delegate?.statusBarPopoverDidClose()
  }
}

extension StatusBarController: NSMenuDelegate {
  func menuDidClose(_ menu: NSMenu) {
    statusItem.menu = nil
  }
}
