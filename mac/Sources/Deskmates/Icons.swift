import AppKit

enum Icons {
    /// The menu-bar glyph: the robot's head in its bowler hat, as a template so
    /// it follows the menu bar's colour.
    static func statusImage() -> NSImage {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: true) { _ in
            NSColor.black.set()

            let dome = NSBezierPath()
            dome.move(to: NSPoint(x: 4.6, y: 5.2))
            dome.curve(to: NSPoint(x: 13.4, y: 5.2), controlPoint1: NSPoint(x: 4.6, y: 0.6), controlPoint2: NSPoint(x: 13.4, y: 0.6))
            dome.close()
            dome.fill()
            NSBezierPath(roundedRect: NSRect(x: 2.2, y: 4.4, width: 13.6, height: 1.9), xRadius: 0.95, yRadius: 0.95).fill()

            let face = NSBezierPath(roundedRect: NSRect(x: 3.75, y: 6.75, width: 10.5, height: 9), xRadius: 2.6, yRadius: 2.6)
            face.lineWidth = 1.5
            face.stroke()

            NSBezierPath(ovalIn: NSRect(x: 6.1, y: 9.6, width: 1.9, height: 1.9)).fill()
            NSBezierPath(ovalIn: NSRect(x: 10, y: 9.6, width: 1.9, height: 1.9)).fill()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "deskmates"
        return image
    }
}

/// `Deskmates --render-icon <icon.svg> <out.iconset>` writes the PNG sizes
/// `iconutil` wants, so the bundle script needs no image tools.
func renderIconSet(svg: String, out: String) {
    guard let image = NSImage(contentsOf: URL(fileURLWithPath: svg)) else {
        FileHandle.standardError.write(Data("can't read \(svg)\n".utf8))
        exit(1)
    }
    let dir = URL(fileURLWithPath: out, isDirectory: true)
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    for base in [16, 32, 128, 256, 512] {
        for scale in [1, 2] {
            let px = base * scale
            let rep = NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8, samplesPerPixel: 4,
                hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
            )!
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
            NSGraphicsContext.current?.imageInterpolation = .high
            image.draw(in: NSRect(x: 0, y: 0, width: px, height: px))
            NSGraphicsContext.restoreGraphicsState()
            let name = scale == 1 ? "icon_\(base)x\(base).png" : "icon_\(base)x\(base)@2x.png"
            try! rep.representation(using: .png, properties: [:])!.write(to: dir.appending(path: name))
        }
    }
}
