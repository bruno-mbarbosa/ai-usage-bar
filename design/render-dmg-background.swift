import AppKit

// Renders an SVG into a TIFF with 1x and 2x images, so Finder draws the DMG
// window background sharp on both regular and Retina displays.

let arguments = CommandLine.arguments
guard arguments.count == 3, let svg = NSImage(contentsOfFile: arguments[1]) else {
  FileHandle.standardError.write(Data("usage: render-dmg-background.swift <input.svg> <output.tiff>\n".utf8))
  exit(1)
}

let size = svg.size
let output = NSImage(size: size)
for scale in [1, 2] {
  guard
    let rep = NSBitmapImageRep(
      bitmapDataPlanes: nil,
      pixelsWide: Int(size.width) * scale,
      pixelsHigh: Int(size.height) * scale,
      bitsPerSample: 8,
      samplesPerPixel: 4,
      hasAlpha: true,
      isPlanar: false,
      colorSpaceName: .calibratedRGB,
      bytesPerRow: 0,
      bitsPerPixel: 0
    )?.retagging(with: .sRGB)
  else {
    exit(1)
  }
  rep.size = size
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
  svg.draw(in: NSRect(origin: .zero, size: size))
  NSGraphicsContext.restoreGraphicsState()
  output.addRepresentation(rep)
}

guard let tiff = output.tiffRepresentation(using: .lzw, factor: 0) else { exit(1) }
try tiff.write(to: URL(fileURLWithPath: arguments[2]))
