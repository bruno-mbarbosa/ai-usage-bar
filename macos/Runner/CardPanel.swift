import Cocoa

final class CardPanel: NSPanel {
  private static let escapeKeyCode: UInt16 = 53

  var onEscape: (() -> Void)?

  private weak var mouseEventTarget: NSResponder?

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

  override func sendEvent(_ event: NSEvent) {
    guard let mouseEventTarget, Self.forwardMouseEvent(event, to: mouseEventTarget) else {
      super.sendEvent(event)
      return
    }
  }

  override func keyDown(with event: NSEvent) {
    guard Self.isEscape(event), let onEscape else {
      super.keyDown(with: event)
      return
    }
    onEscape()
  }

  private static func forwardMouseEvent(_ event: NSEvent, to target: NSResponder) -> Bool {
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
