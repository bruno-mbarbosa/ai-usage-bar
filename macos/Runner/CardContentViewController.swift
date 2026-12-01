import Cocoa

final class CardContentViewController: NSViewController {
  private static let glassCornerRadius: CGFloat = 20
  private static let visualEffectCornerRadius: CGFloat = 10

  private let content: NSViewController
  private let initialSize: NSSize

  init(content: NSViewController, initialSize: NSSize) {
    self.content = content
    self.initialSize = initialSize
    super.init(nibName: nil, bundle: nil)
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    fatalError("init(coder:) is not supported")
  }

  override func loadView() {
    let root = NSView(frame: NSRect(origin: .zero, size: initialSize))
    root.wantsLayer = true
    root.layer?.cornerRadius = Self.cornerRadius
    root.layer?.cornerCurve = .continuous
    root.layer?.masksToBounds = true
    addChild(content)
    for subview in [Self.makeBackground(), content.view] {
      subview.frame = root.bounds
      subview.autoresizingMask = [.width, .height]
      root.addSubview(subview)
    }
    view = root
  }

  private static var cornerRadius: CGFloat {
    if #available(macOS 26.0, *) { return glassCornerRadius }
    return visualEffectCornerRadius
  }

  private static func makeBackground() -> NSView {
    if #available(macOS 26.0, *) {
      let glass = NSGlassEffectView()
      glass.style = .regular
      glass.cornerRadius = glassCornerRadius
      return glass
    }
    let effect = NSVisualEffectView()
    effect.material = .popover
    effect.blendingMode = .behindWindow
    effect.state = .active
    effect.maskImage = makeRoundedMask(cornerRadius: visualEffectCornerRadius)
    return effect
  }

  private static func makeRoundedMask(cornerRadius: CGFloat) -> NSImage {
    let edge = cornerRadius * 2 + 1
    let image = NSImage(size: NSSize(width: edge, height: edge), flipped: false) { rect in
      NSColor.black.setFill()
      NSBezierPath(roundedRect: rect, xRadius: cornerRadius, yRadius: cornerRadius).fill()
      return true
    }
    image.capInsets = NSEdgeInsets(
      top: cornerRadius,
      left: cornerRadius,
      bottom: cornerRadius,
      right: cornerRadius
    )
    image.resizingMode = .stretch
    return image
  }
}
