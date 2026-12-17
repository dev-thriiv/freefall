#!/usr/bin/env swift
// Generate Freefall's macOS AppIcon.icns: the navy pointer on a sky blue tile.
// Usage: swift app/scripts/make_icon.swift [output.icns]
import AppKit
import CoreGraphics
import Foundation

let outPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "app/Resources/AppIcon.icns"

func color(_ hex: UInt32, alpha: CGFloat = 1.0) -> CGColor {
    CGColor(
        colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
        components: [
            CGFloat((hex >> 16) & 0xFF) / 255.0,
            CGFloat((hex >> 8) & 0xFF) / 255.0,
            CGFloat(hex & 0xFF) / 255.0,
            alpha,
        ]
    )!
}

func drawIcon(size px: Int) -> NSBitmapImageRep {
    let s = CGFloat(px)
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: px,
        pixelsHigh: px,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!
    rep.size = NSSize(width: s, height: s)

    NSGraphicsContext.saveGraphicsState()
    let ctx = NSGraphicsContext(bitmapImageRep: rep)!.cgContext
    let cs = CGColorSpace(name: CGColorSpace.sRGB)!

    // Flip to top-left origin so DropShape coordinates match SwiftUI directly.
    ctx.translateBy(x: 0, y: s)
    ctx.scaleBy(x: 1, y: -1)

    // Standard macOS Big Sur+ icon inset (~9.7% margin, continuous-feel rounded rect).
    let inset = s * (100.0 / 1024.0)
    let box = CGRect(x: inset, y: inset, width: s - 2 * inset, height: s - 2 * inset)
    let radius = box.width * 0.225
    let squircle = CGPath(roundedRect: box, cornerWidth: radius, cornerHeight: radius, transform: nil)

    // Subtle outer elevation shadow.
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -s * 0.018), blur: s * 0.032, color: color(0x000000, alpha: 0.28))
    ctx.addPath(squircle)
    ctx.setFillColor(color(0x1A6FE0))
    ctx.fillPath()
    ctx.restoreGState()

    // Clip to squircle for background + glow + rim.
    ctx.saveGState()
    ctx.addPath(squircle)
    ctx.clip()

    // Sky gradient background: bright at the top left, deeper blue below.
    let bgGrad = CGGradient(
        colorsSpace: cs,
        colors: [color(0x8FDCFF), color(0x4AA3FF), color(0x1A6FE0)] as CFArray,
        locations: [0.0, 0.5, 1.0]
    )!
    ctx.drawLinearGradient(
        bgGrad,
        start: CGPoint(x: box.minX, y: box.minY),
        end: CGPoint(x: box.maxX, y: box.maxY),
        options: []
    )

    // Soft white light behind the pointer.
    let glowGrad = CGGradient(
        colorsSpace: cs,
        colors: [color(0xFFFFFF, alpha: 0.30), color(0xFFFFFF, alpha: 0.08), color(0xFFFFFF, alpha: 0.0)] as CFArray,
        locations: [0.0, 0.45, 1.0]
    )!
    let glowCenter = CGPoint(x: box.midX, y: box.midY)
    ctx.drawRadialGradient(glowGrad, startCenter: glowCenter, startRadius: 0,
                           endCenter: glowCenter, endRadius: box.width * 0.55, options: [])

    // Subtle crisp glass inner rim.
    ctx.addPath(squircle)
    ctx.setStrokeColor(color(0xFFFFFF, alpha: 0.22))
    ctx.setLineWidth(max(1.0, s * 0.008))
    ctx.strokePath()

    // The pointer: DropShape geometry (28x28 box, corners (3,3), (23,11.5), (11.5,23)),
    // centred on its own centroid.
    let markSize = box.width * 0.78
    let k = markSize / 28.0
    let centroid = CGPoint(x: (3 + 23 + 11.5) / 3, y: (3 + 11.5 + 23) / 3)
    let origin = CGPoint(x: box.midX - centroid.x * k, y: box.midY - centroid.y * k)
    func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
        CGPoint(x: origin.x + x * k, y: origin.y + y * k)
    }
    let corners = [pt(3, 3), pt(23, 11.5), pt(11.5, 23)]
    let rounding: [CGFloat] = [1.2, 3.2, 3.2]
    let arrow = CGMutablePath()
    arrow.move(to: CGPoint(x: (corners[0].x + corners[2].x) / 2, y: (corners[0].y + corners[2].y) / 2))
    for i in 0..<3 {
        arrow.addArc(tangent1End: corners[i], tangent2End: corners[(i + 1) % 3], radius: rounding[i] * k)
    }
    arrow.closeSubpath()

    // White rim with a soft navy shadow, like the system cursor.
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: s * 0.012), blur: s * 0.04, color: color(0x08173F, alpha: 0.45))
    ctx.addPath(arrow)
    ctx.setStrokeColor(color(0xFFFFFF))
    ctx.setLineWidth(1.4 * k)
    ctx.setLineJoin(.round)
    ctx.strokePath()
    ctx.restoreGState()

    // Navy gradient fill.
    ctx.saveGState()
    ctx.addPath(arrow)
    ctx.clip()
    let arrowGrad = CGGradient(
        colorsSpace: cs,
        colors: [color(0x1F3F8C), color(0x0F2A66), color(0x08173F)] as CFArray,
        locations: [0.0, 0.55, 1.0]
    )!
    ctx.drawLinearGradient(arrowGrad, start: pt(3, 3), end: pt(20, 20), options: [])
    ctx.restoreGState()

    ctx.restoreGState()  // unclip squircle
    NSGraphicsContext.restoreGraphicsState()
    return rep
}

let fm = FileManager.default
let tmpDir = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("Freefall-\(ProcessInfo.processInfo.processIdentifier).iconset")
try? fm.removeItem(at: tmpDir)
try fm.createDirectory(at: tmpDir, withIntermediateDirectories: true)

// iconset names: icon_<pt>x<pt>.png and the 2x variant with an "@2x" suffix.
let specs: [(String, Int)] = [16, 32, 128, 256, 512].flatMap { pt in
    [1, 2].map { scale in ("icon_\(pt)x\(pt)\(scale == 2 ? "@" + "2x" : "").png", pt * scale) }
}

for (name, px) in specs {
    let rep = drawIcon(size: px)
    let data = rep.representation(using: .png, properties: [:])!
    try data.write(to: tmpDir.appendingPathComponent(name))
}

let outURL = URL(fileURLWithPath: outPath)
try fm.createDirectory(at: outURL.deletingLastPathComponent(), withIntermediateDirectories: true)

let proc = Process()
proc.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
proc.arguments = ["-c", "icns", tmpDir.path, "-o", outURL.path]
try proc.run()
proc.waitUntilExit()
guard proc.terminationStatus == 0 else {
    fputs("iconutil failed with status \(proc.terminationStatus)\n", stderr)
    exit(1)
}

// Keep a 512px preview copy only if FREEFALL_ICON_PREVIEW is set.
if let preview = ProcessInfo.processInfo.environment["FREEFALL_ICON_PREVIEW"], !preview.isEmpty {
    try? fm.removeItem(atPath: preview)
    try fm.copyItem(at: tmpDir.appendingPathComponent("icon_512x512.png"), to: URL(fileURLWithPath: preview))
}

try? fm.removeItem(at: tmpDir)
print("wrote \(outURL.path)")
