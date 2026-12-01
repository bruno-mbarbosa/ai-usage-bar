import Cocoa

protocol CardPanelControllerDelegate: AnyObject {
  func cardWillShow()
  func cardDidShow(in window: NSWindow)
  func cardDidClose()
}

final class CardPanelController {
  private enum Visibility {
    case hidden
    case shown
    case closing
  }

  private static let width: CGFloat = 360
  private static let initialHeight: CGFloat = 440
  private static let gapBelowMenuBar: CGFloat = 1
  private static let screenMargin: CGFloat = 8
  private static let fadeDuration: TimeInterval = 0.18
  private static let mouseUpPollInterval: TimeInterval = 0.05
  private static let menuBarSettleDelay: TimeInterval = 0.3
  private static let outsideClicks: NSEvent.EventTypeMask = [
    .leftMouseDown, .rightMouseDown, .otherMouseDown,
  ]

  weak var delegate: CardPanelControllerDelegate?
  var onWillClose: (() -> Void)?

  var isShown: Bool {
    return visibility == .shown
  }

  var isVisible: Bool {
    return visibility != .hidden
  }

  private let panel: CardPanel
  private var visibility = Visibility.hidden
  private var height = initialHeight
  private var transition = 0
  private var outsideClickMonitor: Any?
  private var resignActiveObserver: NSObjectProtocol?
  private var isWaitingForMenuBarClick = false

  init(content: NSViewController) {
    let size = NSSize(width: Self.width, height: Self.initialHeight)
    panel = CardPanel(
      contentViewController: CardContentViewController(content: content, initialSize: size),
      mouseEventTarget: content
    )
    panel.onEscape = { [weak self] in
      self?.close()
    }
  }

  deinit {
    stopClosingOnOutsideEvents()
  }

  func show(below anchor: NSView) {
    if visibility == .shown { return }
    let wasHidden = visibility == .hidden
    visibility = .shown
    transition += 1
    delegate?.cardWillShow()
    let newFrame = frame(below: anchor)
    if wasHidden || newFrame.origin != panel.frame.origin {
      panel.alphaValue = 0
    }
    panel.setFrame(newFrame, display: false)
    panel.makeKeyAndOrderFront(nil)
    Self.activateApp()
    panel.invalidateShadow()
    closeOnOutsideEvents()
    delegate?.cardDidShow(in: panel)
    fade(to: 1, completion: nil)
  }

  func close(animated: Bool = true) {
    if visibility == .hidden { return }
    if visibility == .closing, animated { return }
    visibility = .closing
    stopClosingOnOutsideEvents()
    onWillClose?()
    transition += 1
    guard animated else {
      finishClosing()
      return
    }
    let closingTransition = transition
    fade(to: 0) { [weak self] in
      guard let self, self.transition == closingTransition else { return }
      self.finishClosing()
    }
  }

  func setHeight(_ newHeight: CGFloat) {
    height = newHeight
    guard visibility == .shown, let screen = panel.screen else { return }
    var frame = panel.frame
    let top = frame.maxY
    frame.size.height = fittedHeight(top: top, in: screen.visibleFrame)
    frame.origin.y = top - frame.height
    panel.setFrame(frame, display: true)
    panel.invalidateShadow()
  }

  private func finishClosing() {
    visibility = .hidden
    panel.orderOut(nil)
    delegate?.cardDidClose()
  }

  private func frame(below anchor: NSView) -> NSRect {
    guard let anchorWindow = anchor.window, let screen = anchorWindow.screen ?? NSScreen.main
    else {
      return NSRect(origin: panel.frame.origin, size: NSSize(width: Self.width, height: height))
    }
    let visible = screen.visibleFrame
    let anchorRect = anchorWindow.convertToScreen(anchor.convert(anchor.bounds, to: nil))
    let hasMenuBar = visible.maxY < screen.frame.maxY
    let menuBarBottom = hasMenuBar ? visible.maxY : anchorWindow.frame.minY
    let top = menuBarBottom - Self.gapBelowMenuBar
    let fitted = fittedHeight(top: top, in: visible)
    let centredX = anchorRect.midX - Self.width / 2
    let x = min(
      max(centredX, visible.minX + Self.screenMargin),
      visible.maxX - Self.screenMargin - Self.width
    )
    return NSRect(x: x, y: top - fitted, width: Self.width, height: fitted)
  }

  private func fittedHeight(top: CGFloat, in visible: NSRect) -> CGFloat {
    return min(height, top - visible.minY - Self.screenMargin)
  }

  private func fade(to alpha: CGFloat, completion: (() -> Void)?) {
    NSAnimationContext.runAnimationGroup(
      { context in
        context.duration = Self.fadeDuration
        panel.animator().alphaValue = alpha
      },
      completionHandler: completion
    )
  }

  private func closeOnOutsideEvents() {
    outsideClickMonitor = NSEvent.addGlobalMonitorForEvents(
      matching: Self.outsideClicks
    ) { [weak self] _ in
      self?.closeUnlessMenuBarClick()
    }
    resignActiveObserver = NotificationCenter.default.addObserver(
      forName: NSApplication.didResignActiveNotification,
      object: NSApp,
      queue: .main
    ) { [weak self] _ in
      self?.closeUnlessMenuBarClick()
    }
  }

  // On macOS 27 the menu bar handles clicks on it itself, such as one on this
  // item on another display, which closes the card here and opens it there.
  // Cancelling its session during that click would also end the session it
  // opens, so the card waits until the click is over and closes only if the
  // menu bar left it as it was.
  private func closeUnlessMenuBarClick() {
    guard #available(macOS 27.0, *), Self.isMouseInMenuBar() else {
      close()
      return
    }
    if isWaitingForMenuBarClick { return }
    isWaitingForMenuBarClick = true
    let transitionAtClick = transition
    Self.whenMouseIsUp { [weak self] in
      DispatchQueue.main.asyncAfter(deadline: .now() + Self.menuBarSettleDelay) {
        guard let self else { return }
        self.isWaitingForMenuBarClick = false
        guard self.transition == transitionAtClick else { return }
        self.close()
      }
    }
  }

  private static func isMouseInMenuBar() -> Bool {
    let location = NSEvent.mouseLocation
    guard let screen = NSScreen.screens.first(where: { NSMouseInRect(location, $0.frame, false) })
    else {
      return false
    }
    return location.y >= screen.visibleFrame.maxY
  }

  private static func whenMouseIsUp(_ action: @escaping () -> Void) {
    guard NSEvent.pressedMouseButtons != 0 else {
      action()
      return
    }
    Timer.scheduledTimer(withTimeInterval: mouseUpPollInterval, repeats: true) { timer in
      guard NSEvent.pressedMouseButtons == 0 else { return }
      timer.invalidate()
      action()
    }
  }

  private func stopClosingOnOutsideEvents() {
    if let outsideClickMonitor {
      NSEvent.removeMonitor(outsideClickMonitor)
      self.outsideClickMonitor = nil
    }
    if let resignActiveObserver {
      NotificationCenter.default.removeObserver(resignActiveObserver)
      self.resignActiveObserver = nil
    }
  }

  // On macOS 27 the menu bar gives the card keyboard focus for its session.
  // Activating the app too makes macOS move the active menu bar to the display
  // of the previous app's focused window, which ends the session there.
  private static func activateApp() {
    if #available(macOS 27.0, *) { return }
    NSApp.activate(ignoringOtherApps: true)
  }
}
