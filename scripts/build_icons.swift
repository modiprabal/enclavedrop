import AppKit
import CoreGraphics
import Foundation

// Usage: swift scripts/build_icons.swift <source-square-png> <assets-output-dir>
// Masks full-bleed square artwork into an Apple HIG macOS squircle with transparent margin,
// drop shadow, and specular rim, producing AppIcon.icns + PNG previews.

guard CommandLine.arguments.count >= 3 else {
    fputs("Usage: swift build_icons.swift <input-master.png> <assets-dir>\n", stderr)
    exit(1)
}

let inputPath = CommandLine.arguments[1]
let assetsDir = URL(fileURLWithPath: CommandLine.arguments[2], isDirectory: true)
let fm = FileManager.default
try fm.createDirectory(at: assetsDir, withIntermediateDirectories: true)

guard let masterImage = NSImage(contentsOfFile: inputPath),
      let masterCG = masterImage.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
    fputs("Failed to load input image at \(inputPath)\n", stderr)
    exit(1)
}

func renderMacOSSquircleIcon(pixelSize px: Int, sourceCG: CGImage) -> Data? {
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

    NSGraphicsContext.saveGraphicsState()
    guard let nsCtx = NSGraphicsContext(bitmapImageRep: rep) else {
        NSGraphicsContext.restoreGraphicsState()
        return nil
    }
    NSGraphicsContext.current = nsCtx
    nsCtx.imageInterpolation = .high
    let cg = nsCtx.cgContext

    let s = CGFloat(px)
    // Apple HIG macOS icon grid: ~824/1024 active squircle area (~9.76% margin each side)
    let inset = s * 0.09765625
    let cardRect = NSRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2)
    let radius = cardRect.width * 0.225
    let squirclePath = NSBezierPath(roundedRect: cardRect, xRadius: radius, yRadius: radius)

    // Subtle macOS icon drop shadow for sizes >= 64px
    if px >= 64 {
        cg.saveGState()
        let shadow = NSShadow()
        shadow.shadowOffset = NSSize(width: 0, height: -s * 0.018)
        shadow.shadowBlurRadius = s * 0.035
        shadow.shadowColor = NSColor(calibratedWhite: 0.0, alpha: 0.36)
        shadow.set()
        NSColor.black.setFill()
        squirclePath.fill()
        cg.restoreGState()
    }

    // Clip and draw center-cropped square artwork
    cg.saveGState()
    squirclePath.addClip()

    let srcW = CGFloat(sourceCG.width)
    let srcH = CGFloat(sourceCG.height)
    let side = min(srcW, srcH)
    // Slight 4% zoom-in crop to trim any edge vignette cleanly
    let cropSide = side * 0.94
    let cropRect = CGRect(
        x: (srcW - cropSide) / 2.0,
        y: (srcH - cropSide) / 2.0,
        width: cropSide,
        height: cropSide
    )
    if let cropped = sourceCG.cropping(to: cropRect) {
        cg.draw(cropped, in: cardRect)
    } else {
        cg.draw(sourceCG, in: cardRect)
    }

    // Subtle top-inner glass rim highlight
    let rimPath = NSBezierPath(
        roundedRect: cardRect.insetBy(dx: max(0.5, s * 0.004), dy: max(0.5, s * 0.004)),
        xRadius: radius * 0.98,
        yRadius: radius * 0.98
    )
    rimPath.lineWidth = max(1.0, s * 0.008)
    NSColor(calibratedWhite: 1.0, alpha: 0.20).setStroke()
    rimPath.stroke()

    cg.restoreGState()
    NSGraphicsContext.restoreGraphicsState()

    return rep.representation(using: .png, properties: [:])
}

let iconsetDir = fm.temporaryDirectory.appendingPathComponent("EnclaveDrop-\(UUID().uuidString).iconset", isDirectory: true)
try fm.createDirectory(at: iconsetDir, withIntermediateDirectories: true)
defer { try? fm.removeItem(at: iconsetDir) }

let iconSpecs: [(Int, String)] = [
    (16, "icon_16x16.png"),
    (32, "icon_16x16@2x.png"),
    (32, "icon_32x32.png"),
    (64, "icon_32x32@2x.png"),
    (128, "icon_128x128.png"),
    (256, "icon_128x128@2x.png"),
    (256, "icon_256x256.png"),
    (512, "icon_256x256@2x.png"),
    (512, "icon_512x512.png"),
    (1024, "icon_512x512@2x.png")
]

for (px, filename) in iconSpecs {
    guard let png = renderMacOSSquircleIcon(pixelSize: px, sourceCG: masterCG) else {
        fputs("Failed rendering \(px)px icon\n", stderr)
        exit(1)
    }
    try png.write(to: iconsetDir.appendingPathComponent(filename))
}

// Export clean README / release PNG previews
if let png512 = renderMacOSSquircleIcon(pixelSize: 512, sourceCG: masterCG) {
    try png512.write(to: assetsDir.appendingPathComponent("app-icon-512.png"))
}
if let png256 = renderMacOSSquircleIcon(pixelSize: 256, sourceCG: masterCG) {
    try png256.write(to: assetsDir.appendingPathComponent("app-icon-256.png"))
}
if let png128 = renderMacOSSquircleIcon(pixelSize: 128, sourceCG: masterCG) {
    try png128.write(to: assetsDir.appendingPathComponent("app-icon-128.png"))
}

let icnsURL = assetsDir.appendingPathComponent("AppIcon.icns")
let proc = Process()
proc.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
proc.arguments = ["-c", "icns", iconsetDir.path, "-o", icnsURL.path]
try proc.run()
proc.waitUntilExit()
guard proc.terminationStatus == 0 else {
    fputs("iconutil failed with exit \(proc.terminationStatus)\n", stderr)
    exit(1)
}

print("Generated \(icnsURL.path) and PNG icon assets in \(assetsDir.path)")
