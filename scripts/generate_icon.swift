import AppKit
import Foundation

guard CommandLine.arguments.count > 1 else {
    fputs("Usage: generate_icon.swift <output_iconset_dir>\n", stderr)
    exit(1)
}

let iconsetURL = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
try FileManager.default.createDirectory(at: iconsetURL, withIntermediateDirectories: true)

func renderIcon(pixelSize: Int) -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixelSize,
        pixelsHigh: pixelSize,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!
    rep.size = NSSize(width: pixelSize, height: pixelSize)

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    let s = CGFloat(pixelSize)
    let inset = s * 0.08
    let rect = NSRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2)
    let cornerRadius = rect.width * 0.225

    // Background squircle with vibrant blue-indigo gradient
    let bgPath = NSBezierPath(roundedRect: rect, xRadius: cornerRadius, yRadius: cornerRadius)
    let gradient = NSGradient(
        starting: NSColor(calibratedRed: 0.16, green: 0.56, blue: 0.98, alpha: 1.0),
        ending: NSColor(calibratedRed: 0.12, green: 0.28, blue: 0.78, alpha: 1.0)
    )!
    gradient.draw(in: bgPath, angle: -90)

    // Subtle inner highlight border
    NSColor.white.withAlphaComponent(0.22).setStroke()
    bgPath.lineWidth = max(1.0, s * 0.012)
    bgPath.stroke()

    // Folder back tab
    let folderX = s * 0.21
    let folderY = s * 0.24
    let folderW = s * 0.58
    let folderH = s * 0.44
    let tabW = folderW * 0.38
    let tabH = folderH * 0.16

    let backPath = NSBezierPath()
    backPath.move(to: NSPoint(x: folderX, y: folderY + folderH * 0.82))
    backPath.line(to: NSPoint(x: folderX, y: folderY + folderH + tabH * 0.4))
    backPath.curve(
        to: NSPoint(x: folderX + folderW * 0.06, y: folderY + folderH + tabH),
        controlPoint1: NSPoint(x: folderX, y: folderY + folderH + tabH),
        controlPoint2: NSPoint(x: folderX + folderW * 0.02, y: folderY + folderH + tabH)
    )
    backPath.line(to: NSPoint(x: folderX + tabW, y: folderY + folderH + tabH))
    backPath.line(to: NSPoint(x: folderX + tabW + folderW * 0.07, y: folderY + folderH))
    backPath.line(to: NSPoint(x: folderX + folderW * 0.94, y: folderY + folderH))
    backPath.curve(
        to: NSPoint(x: folderX + folderW, y: folderY + folderH * 0.88),
        controlPoint1: NSPoint(x: folderX + folderW, y: folderY + folderH),
        controlPoint2: NSPoint(x: folderX + folderW, y: folderY + folderH * 0.94)
    )
    backPath.line(to: NSPoint(x: folderX + folderW, y: folderY + folderH * 0.5))
    backPath.line(to: NSPoint(x: folderX, y: folderY + folderH * 0.5))
    backPath.close()

    NSColor(calibratedWhite: 0.92, alpha: 0.95).setFill()
    backPath.fill()

    // Colored organized file cards peeking out of the folder
    let cardColors: [NSColor] = [
        NSColor(calibratedRed: 0.99, green: 0.74, blue: 0.22, alpha: 1.0),
        NSColor(calibratedRed: 0.30, green: 0.85, blue: 0.55, alpha: 1.0),
        NSColor(calibratedRed: 0.98, green: 0.38, blue: 0.46, alpha: 1.0)
    ]
    for (idx, color) in cardColors.enumerated() {
        let offset = CGFloat(idx) * (folderW * 0.06)
        let cardRect = NSRect(
            x: folderX + folderW * 0.12 + offset,
            y: folderY + folderH * 0.56 + CGFloat(2 - idx) * (s * 0.025),
            width: folderW * 0.64,
            height: folderH * 0.34
        )
        let cardPath = NSBezierPath(roundedRect: cardRect, xRadius: s * 0.022, yRadius: s * 0.022)
        color.setFill()
        cardPath.fill()
    }

    // Folder front body
    let frontRect = NSRect(x: folderX, y: folderY, width: folderW, height: folderH * 0.82)
    let frontPath = NSBezierPath(roundedRect: frontRect, xRadius: s * 0.045, yRadius: s * 0.045)
    let frontGradient = NSGradient(
        starting: NSColor(calibratedWhite: 1.0, alpha: 0.98),
        ending: NSColor(calibratedWhite: 0.88, alpha: 0.98)
    )!
    frontGradient.draw(in: frontPath, angle: -90)

    // Subtle 3 horizontal "organized list" bars on front of folder
    let barColor = NSColor(calibratedRed: 0.15, green: 0.42, blue: 0.85, alpha: 0.45)
    barColor.setFill()
    for i in 0..<3 {
        let barW = folderW * (0.48 - CGFloat(i) * 0.09)
        let barRect = NSRect(
            x: folderX + folderW * 0.14,
            y: folderY + folderH * (0.48 - CGFloat(i) * 0.15),
            width: barW,
            height: max(1.0, s * 0.026)
        )
        NSBezierPath(roundedRect: barRect, xRadius: barRect.height / 2, yRadius: barRect.height / 2).fill()
    }

    NSGraphicsContext.restoreGraphicsState()
    return rep
}

let specs: [(name: String, size: Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024)
]

for spec in specs {
    let rep = renderIcon(pixelSize: spec.size)
    if let data = rep.representation(using: .png, properties: [:]) {
        try data.write(to: iconsetURL.appendingPathComponent(spec.name))
    }
}
