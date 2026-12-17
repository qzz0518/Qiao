#!/usr/bin/env swift
// Draws the Finder backdrop for the disk image: a pale sky and the bunny's two
// hops from the app to the Applications folder, which is the whole
// instruction — and two hops, like the two taps of ⌃⌃ the app sends. No source
// artwork and no text, so the picture stays reviewable as code.
//
// The canvas is 1320 x 800 pixels presented as 660 x 400 points: a 2x asset,
// sharp on Retina displays. Finder reads the point size from the PNG's DPI,
// which `bitmap.size` writes. make-dmg.sh sizes the window 660 x 400 including
// its title bar and puts the two icons at (195, 176) and (456, 176).
//
//   swift scripts/make-dmg-background.swift Resources/DMG/background.png
import AppKit
import Foundation

let arguments = CommandLine.arguments
guard arguments.count == 2 else {
    fputs("usage: make-dmg-background.swift <output.png>\n", stderr)
    exit(2)
}
let outputURL = URL(fileURLWithPath: arguments[1])
let pointSize = NSSize(width: 660, height: 400)
let scale = 2

guard let bitmap = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: Int(pointSize.width) * scale,
    pixelsHigh: Int(pointSize.height) * scale,
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
) else {
    fputs("cannot create the disk image canvas\n", stderr)
    exit(1)
}
// Declared before the context is derived, otherwise one unit maps to one pixel
// and every coordinate below lands at half scale.
bitmap.size = pointSize

guard let context = NSGraphicsContext(bitmapImageRep: bitmap) else {
    fputs("cannot create the disk image drawing context\n", stderr)
    exit(1)
}

func color(_ hex: UInt32, alpha: CGFloat = 1) -> NSColor {
    NSColor(
        srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
        green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255,
        alpha: alpha
    )
}

NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = context
context.imageInterpolation = .high

// A pale version of the icon's sky, clearing to white where the icons and
// their labels sit: Finder draws the labels in black whatever the picture.
NSGradient(colors: [color(0xD3E9FF), color(0xEFF7FF), color(0xFFFFFF)], atLocations: [0, 0.45, 1], colorSpace: .sRGB)!
    .draw(in: NSRect(origin: .zero, size: pointSize), angle: -90)

// Two soft clouds high up, so the sheet reads as sky rather than as a tint.
func cloud(at origin: NSPoint, width: CGFloat, alpha: CGFloat) {
    let puff = NSBezierPath()
    let h = width * 0.34
    puff.appendOval(in: NSRect(x: origin.x, y: origin.y, width: width, height: h))
    puff.appendOval(in: NSRect(x: origin.x + width * 0.18, y: origin.y + h * 0.35, width: width * 0.42, height: h * 1.15))
    puff.appendOval(in: NSRect(x: origin.x + width * 0.45, y: origin.y + h * 0.25, width: width * 0.36, height: h * 0.95))
    color(0xFFFFFF, alpha: alpha).setFill()
    puff.fill()
}
cloud(at: NSPoint(x: 58, y: 322), width: 104, alpha: 1)
cloud(at: NSPoint(x: 506, y: 338), width: 78, alpha: 0.95)

// The lane between the icons, in drawing space (y grows upward from the bottom
// of the 400 pt canvas; the icons' centres sit 176 pt from the top).
let lane = pointSize.height - 176

/// One hop as a dotted arc: small and faint where it takes off, full where it
/// lands, so the eye reads the direction without an arrowhead.
func hop(from start: CGFloat, to end: CGFloat, peak: CGFloat, fade: ClosedRange<CGFloat>) {
    let steps = 11
    for step in 0...steps {
        let t = CGFloat(step) / CGFloat(steps)
        let x = start + (end - start) * t
        let y = lane + 6 + peak * 4 * t * (1 - t)
        let radius = 1.5 + 1.1 * t
        let alpha = fade.lowerBound + (fade.upperBound - fade.lowerBound) * t
        color(0x2F86F0, alpha: alpha).setFill()
        NSBezierPath(ovalIn: NSRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)).fill()
    }
}

/// Where a hop lands: a soft shadow and two specks of dust kicked sideways.
func landing(at x: CGFloat, alpha: CGFloat) {
    color(0x2F86F0, alpha: alpha * 0.3).setFill()
    NSBezierPath(ovalIn: NSRect(x: x - 10, y: lane - 1, width: 20, height: 4.5)).fill()
    for dx in [-11, 11] as [CGFloat] {
        color(0x2F86F0, alpha: alpha * 0.8).setFill()
        NSBezierPath(ovalIn: NSRect(x: x + dx - 1.4, y: lane + 4, width: 2.8, height: 2.8)).fill()
    }
}

hop(from: 266, to: 326, peak: 36, fade: 0.22...0.55)
landing(at: 326, alpha: 0.45)
hop(from: 330, to: 390, peak: 44, fade: 0.5...0.9)
landing(at: 390, alpha: 0.75)

NSGraphicsContext.restoreGraphicsState()

guard let png = bitmap.representation(using: .png, properties: [:]) else {
    fputs("cannot encode the disk image background\n", stderr)
    exit(1)
}
try png.write(to: outputURL, options: .atomic)
print("wrote \(outputURL.path) (\(bitmap.pixelsWide)x\(bitmap.pixelsHigh) px, \(Int(pointSize.width))x\(Int(pointSize.height)) pt)")
