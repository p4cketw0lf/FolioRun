#!/usr/bin/env swift
import AppKit
import Foundation

guard CommandLine.arguments.count >= 2 else {
    fputs("Usage: generate_dmg_background.swift <output_png_path>\n", stderr)
    exit(1)
}

let outputPath = CommandLine.arguments[1]
let width: CGFloat = 600
let height: CGFloat = 360
let scale: CGFloat = 2

let pixelWidth = Int(width * scale)
let pixelHeight = Int(height * scale)

guard let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: pixelWidth,
    pixelsHigh: pixelHeight,
    bitsPerSample: 8,
    samplesPerPixel: 4,
    hasAlpha: true,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
) else {
    fputs("Error: Could not allocate bitmap representation.\n", stderr)
    exit(1)
}

// Setting logical size to 600x360 with 1200x720 pixels encodes 144 DPI (@2x Retina).
rep.size = NSSize(width: width, height: height)

NSGraphicsContext.saveGraphicsState()
guard let ctx = NSGraphicsContext(bitmapImageRep: rep) else {
    fputs("Error: Could not create graphics context.\n", stderr)
    exit(1)
}
NSGraphicsContext.current = ctx
let cg = ctx.cgContext

// Subtle light macOS-style background gradient (ensures dark Finder icon labels stay crisp).
let colorSpace = CGColorSpaceCreateDeviceRGB()
let gradientColors = [
    NSColor(calibratedRed: 0.96, green: 0.97, blue: 0.99, alpha: 1.0).cgColor,
    NSColor(calibratedRed: 0.91, green: 0.94, blue: 0.98, alpha: 1.0).cgColor
] as CFArray

if let gradient = CGGradient(colorsSpace: colorSpace, colors: gradientColors, locations: [0.0, 1.0]) {
    cg.drawLinearGradient(
        gradient,
        start: CGPoint(x: 0, y: height),
        end: CGPoint(x: 0, y: 0),
        options: []
    )
}

// Soft dashed target ring behind the right icon area (Applications at x=435, Finder y=165 => CG y=195).
let iconCenterY: CGFloat = height - 165
let arrowCenterY: CGFloat = iconCenterY

// Draw a clean right-pointing arrow in the center (x: 266 -> 334).
let arrowColor = NSColor(calibratedRed: 0.24, green: 0.48, blue: 0.88, alpha: 0.85)
arrowColor.setStroke()
arrowColor.setFill()

let shaftPath = NSBezierPath()
shaftPath.move(to: NSPoint(x: 266, y: arrowCenterY))
shaftPath.line(to: NSPoint(x: 326, y: arrowCenterY))
shaftPath.lineWidth = 6
shaftPath.lineCapStyle = .round
shaftPath.stroke()

let headPath = NSBezierPath()
headPath.move(to: NSPoint(x: 314, y: arrowCenterY + 13))
headPath.line(to: NSPoint(x: 332, y: arrowCenterY))
headPath.line(to: NSPoint(x: 314, y: arrowCenterY - 13))
headPath.lineWidth = 6
headPath.lineCapStyle = .round
headPath.lineJoinStyle = .round
headPath.stroke()

// Subtle instruction text at the bottom.
let subtitle = "Drag FolioRun into Applications to install"
let paragraph = NSMutableParagraphStyle()
paragraph.alignment = .center

let attrs: [NSAttributedString.Key: Any] = [
    .font: NSFont.systemFont(ofSize: 13.5, weight: .medium),
    .foregroundColor: NSColor(calibratedRed: 0.32, green: 0.37, blue: 0.45, alpha: 1.0),
    .paragraphStyle: paragraph
]

let textRect = NSRect(x: 40, y: 34, width: width - 80, height: 24)
subtitle.draw(in: textRect, withAttributes: attrs)

NSGraphicsContext.restoreGraphicsState()

guard let pngData = rep.representation(using: .png, properties: [:]) else {
    fputs("Error: Failed to encode PNG data.\n", stderr)
    exit(1)
}

do {
    let url = URL(fileURLWithPath: outputPath)
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try pngData.write(to: url)
} catch {
    fputs("Error: Could not write PNG to \(outputPath): \(error)\n", stderr)
    exit(1)
}
