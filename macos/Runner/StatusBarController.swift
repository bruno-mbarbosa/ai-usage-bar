import Cocoa

protocol StatusBar: AnyObject {
  func setTitle(_ title: String)
  func setCardHeight(_ height: CGFloat)
  func closeCard()
  func quit()
}

final class StatusBarController: NSObject, StatusBar {
  private static let menuBarIconName = "MenuBarIcon"
  private static let menuBarIconSize = NSSize(width: 18, height: 18)
  private static let symbolNames = ["gauge.with.dots.needle.33percent", "gauge"]
  private static let accessibilityLabel = "AI Usage Bar"
  private static let quitTitle = "Quit AI Usage Bar"
  private static let quitKeyEquivalent = "q"

  private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
  private let card: CardPanelController
  private let quitMenu = NSMenu()
  private var quitShortcutMonitor: Any?
  private var pressMonitor: Any?
  private var wasCardVisibleAtPress = false

  init(card: CardPanelController) {
    self.card = card
    super.init()
    configureButton()
    configureQuitMenu()
    installQuitShortcut()
    card.onWillClose = { [weak self] in
      self?.endPressedLook()
    }
    if #available(macOS 27.0, *) {
      statusItem.expandedInterfaceDelegate = self
    } else {
      installPressMonitor()
    }
  }

  deinit {
    for monitor in [quitShortcutMonitor, pressMonitor].compactMap({ $0 }) {
      NSEvent.removeMonitor(monitor)
    }
    NSStatusBar.system.removeStatusItem(statusItem)
  }

  // The gauge only stands in for the title until Flutter sends one, so the item
  // is never empty and can always be clicked.
  func setTitle(_ title: String) {
    guard let button = statusItem.button else { return }
    button.title = title
    button.image = title.isEmpty ? Self.makeStatusImage() : nil
  }

  func setCardHeight(_ height: CGFloat) {
    card.setHeight(height)
  }

  func closeCard() {
    card.close()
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

  // Pressing the icon can start closing the card before the click ends, so the
  // toggle uses the card's visibility from the moment of the press.
  private func installPressMonitor() {
    pressMonitor = NSEvent.addLocalMonitorForEvents(matching: .leftMouseDown) { [weak self] event in
      self?.notePress(event)
      return event
    }
  }

  private func notePress(_ event: NSEvent) {
    guard let buttonWindow = statusItem.button?.window, event.window === buttonWindow else {
      return
    }
    wasCardVisibleAtPress = card.isVisible
  }

  @objc private func handleClick(_ sender: NSStatusBarButton) {
    if Self.isMenuRequest(NSApp.currentEvent) {
      showQuitMenu()
      return
    }
    if #available(macOS 27.0, *) { return }
    toggleCard(below: sender)
  }

  private func toggleCard(below button: NSStatusBarButton) {
    let wasVisible = wasCardVisibleAtPress || card.isShown
    wasCardVisibleAtPress = false
    if wasVisible {
      card.close()
      return
    }
    card.show(below: button)
    highlightWhileShown(button)
  }

  // Before macOS 27, the item only looks pressed through `highlight(_:)`, and the
  // button clears it when the click that opened the card ends.
  private func highlightWhileShown(_ button: NSStatusBarButton) {
    DispatchQueue.main.async { [weak self] in
      guard let self, self.card.isShown else { return }
      button.highlight(true)
    }
  }

  private func endPressedLook() {
    if #available(macOS 27.0, *) {
      statusItem.expandedInterfaceSession?.cancel()
    } else {
      statusItem.button?.highlight(false)
    }
  }

  private func showQuitMenu() {
    card.close(animated: false)
    statusItem.menu = quitMenu
    statusItem.button?.performClick(nil)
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
}

extension StatusBarController: NSMenuDelegate {
  func menuDidClose(_ menu: NSMenu) {
    statusItem.menu = nil
  }
}

// On macOS 27, the menu bar opens and ends the card's session itself, and draws
// the item's pressed look while the session lasts.
@available(macOS 27.0, *)
extension StatusBarController: NSStatusItemExpandedInterfaceDelegate {
  func statusItem(
    _ statusItem: NSStatusItem,
    didBegin expandedInterfaceSession: NSStatusItemExpandedInterfaceSession
  ) {
    guard let button = statusItem.button else {
      expandedInterfaceSession.cancel()
      return
    }
    card.show(below: button)
  }

  func statusItemDidEndExpandedInterfaceSession(_ statusItem: NSStatusItem, animated: Bool) {
    card.close(animated: animated)
  }
}
