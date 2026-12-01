import Cocoa

final class CardPanel: NSPanel {
  private static let escapeKeyCode: UInt16 = 53

  var onEscape: (() -> Void)?

  private weak var mouseEventTarget: NSResponder?

  // Non-activating, so the card can take keyboard focus and look active
  // without activating the app, which on macOS 27 would end the menu bar's
  // session for the card.
  init(contentViewController: NSViewController, mouseEventTarget: NSResponder) {
    super.init(
      contentRect: .zero,
      styleMask: [.borderless, .nonactivatingPanel],
      backing: .buffered,
      defer: true
    )
    self.contentViewController = contentViewController
    self.mouseEventTarget = mouseEventTarget
    isOpaque = false
    backgroundColor = .clear
    hasShadow = true
    level = .statusBar
    collectionBehavior = [.moveToActiveSpace, .transient, .fullScreenAuxiliary, .ignoresCycle]
    animationBehavior = .none
    hidesOnDeactivate = false
  }

  override var canBecomeKey: Bool {
    return true
  }

  // On macOS 27, AppKit stops passing mouse events from Flutter's view up to
  // its view controller, so no click reaches Flutter. The Flutter view fills
  // the panel, so the panel hands them to the controller directly, as Flutter
  // itself does on macOS 13.3 and earlier.
  override func sendEvent(_ event: NSEvent) {
    guard let mouseEventTarget, Self.forward(event, to: mouseEventTarget) else {
      super.sendEvent(event)
      return
    }
  }

  // Flutter passes the key events it doesn't handle up the responder chain, so
  // Escape reaches the panel only when no widget (e.g. a tooltip) used it.
  override func keyDown(with event: NSEvent) {
    guard Self.isEscape(event), let onEscape else {
      super.keyDown(with: event)
      return
    }
    onEscape()
  }

  private static func forward(_ event: NSEvent, to target: NSResponder) -> Bool {
    switch event.type {
    case .leftMouseDown: target.mouseDown(with: event)
    case .leftMouseUp: target.mouseUp(with: event)
    case .leftMouseDragged: target.mouseDragged(with: event)
    case .rightMouseDown: target.rightMouseDown(with: event)
    case .rightMouseUp: target.rightMouseUp(with: event)
    case .rightMouseDragged: target.rightMouseDragged(with: event)
    case .otherMouseDown: target.otherMouseDown(with: event)
    case .otherMouseUp: target.otherMouseUp(with: event)
    case .otherMouseDragged: target.otherMouseDragged(with: event)
    case .scrollWheel: target.scrollWheel(with: event)
    default: return false
    }
    return true
  }

  private static func isEscape(_ event: NSEvent) -> Bool {
    let modifiers = event.modifierFlags.intersection([.command, .shift, .option, .control])
    return event.keyCode == escapeKeyCode && modifiers.isEmpty
  }
}
