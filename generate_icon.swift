import AppKit
import Foundation

// Icon sizes needed for macOS app
let sizes: [(size: Int, scale: Int, name: String)] = [
    (16, 1, "icon_16x16.png"),
    (16, 2, "icon_16x16@2x.png"),
    (32, 1, "icon_32x32.png"),
    (32, 2, "icon_32x32@2x.png"),
    (128, 1, "icon_128x128.png"),
    (128, 2, "icon_128x128@2x.png"),
    (256, 1, "icon_256x256.png"),
    (256, 2, "icon_256x256@2x.png"),
    (512, 1, "icon_512x512.png"),
    (512, 2, "icon_512x512@2x.png")
]

func createIcon(pixelSize: Int) -> NSImage {
    let size = NSSize(width: pixelSize, height: pixelSize)
    let image = NSImage(size: size)

    image.lockFocus()

    guard let context = NSGraphicsContext.current?.cgContext else {
        image.unlockFocus()
        return image
    }

    let rect = CGRect(origin: .zero, size: CGSize(width: pixelSize, height: pixelSize))
    let scale = CGFloat(pixelSize) / 512.0

    // Background: rounded square with gradient
    let cornerRadius = CGFloat(pixelSize) * 0.22
    let bgPath = NSBezierPath(roundedRect: rect.insetBy(dx: 1, dy: 1), xRadius: cornerRadius, yRadius: cornerRadius)

    // Gradient colors - deep purple to vibrant pink
    let gradientColors = [
        NSColor(red: 0.2, green: 0.1, blue: 0.4, alpha: 1.0).cgColor,
        NSColor(red: 0.4, green: 0.1, blue: 0.5, alpha: 1.0).cgColor,
        NSColor(red: 0.6, green: 0.2, blue: 0.5, alpha: 1.0).cgColor
    ]

    let gradient = CGGradient(
        colorsSpace: CGColorSpaceCreateDeviceRGB(),
        colors: gradientColors as CFArray,
        locations: [0.0, 0.5, 1.0]
    )!

    context.saveGState()
    bgPath.addClip()
    context.drawLinearGradient(
        gradient,
        start: CGPoint(x: 0, y: CGFloat(pixelSize)),
        end: CGPoint(x: CGFloat(pixelSize), y: 0),
        options: []
    )
    context.restoreGState()

    // Draw subtle grid pattern
    context.saveGState()
    bgPath.addClip()
    context.setStrokeColor(NSColor.white.withAlphaComponent(0.05).cgColor)
    context.setLineWidth(1 * scale)

    let gridSpacing = 32 * scale
    for i in stride(from: 0, to: CGFloat(pixelSize), by: gridSpacing) {
        context.move(to: CGPoint(x: i, y: 0))
        context.addLine(to: CGPoint(x: i, y: CGFloat(pixelSize)))
        context.move(to: CGPoint(x: 0, y: i))
        context.addLine(to: CGPoint(x: CGFloat(pixelSize), y: i))
    }
    context.strokePath()
    context.restoreGState()

    // Center point
    let center = CGPoint(x: CGFloat(pixelSize) / 2, y: CGFloat(pixelSize) / 2)

    // Draw outer glow ring
    let outerRingRadius = 180 * scale
    context.saveGState()
    context.setStrokeColor(NSColor.white.withAlphaComponent(0.2).cgColor)
    context.setLineWidth(3 * scale)
    context.addArc(center: center, radius: outerRingRadius, startAngle: 0, endAngle: .pi * 2, clockwise: true)
    context.strokePath()
    context.restoreGState()

    // Draw command center circle (main element)
    let mainCircleRadius = 140 * scale

    // Glow effect
    context.saveGState()
    let glowColor = NSColor(red: 0.5, green: 0.8, blue: 1.0, alpha: 0.3)
    context.setShadow(offset: .zero, blur: 30 * scale, color: glowColor.cgColor)
    context.setFillColor(NSColor(red: 0.2, green: 0.6, blue: 0.9, alpha: 0.8).cgColor)
    context.addArc(center: center, radius: mainCircleRadius, startAngle: 0, endAngle: .pi * 2, clockwise: true)
    context.fillPath()
    context.restoreGState()

    // Inner gradient circle
    let innerGradientColors = [
        NSColor(red: 0.3, green: 0.7, blue: 1.0, alpha: 1.0).cgColor,
        NSColor(red: 0.1, green: 0.4, blue: 0.8, alpha: 1.0).cgColor
    ]
    let innerGradient = CGGradient(
        colorsSpace: CGColorSpaceCreateDeviceRGB(),
        colors: innerGradientColors as CFArray,
        locations: [0.0, 1.0]
    )!

    context.saveGState()
    context.addArc(center: center, radius: mainCircleRadius - 5 * scale, startAngle: 0, endAngle: .pi * 2, clockwise: true)
    context.clip()
    context.drawRadialGradient(
        innerGradient,
        startCenter: CGPoint(x: center.x - 30 * scale, y: center.y + 30 * scale),
        startRadius: 0,
        endCenter: center,
        endRadius: mainCircleRadius,
        options: []
    )
    context.restoreGState()

    // Draw AI "brain" pattern - circuit lines
    context.saveGState()
    context.setStrokeColor(NSColor.white.withAlphaComponent(0.9).cgColor)
    context.setLineWidth(4 * scale)
    context.setLineCap(.round)

    // Central bolt/lightning symbol (representing power/AI)
    let boltPath = NSBezierPath()
    boltPath.move(to: CGPoint(x: center.x + 15 * scale, y: center.y + 60 * scale))
    boltPath.line(to: CGPoint(x: center.x - 10 * scale, y: center.y + 10 * scale))
    boltPath.line(to: CGPoint(x: center.x + 10 * scale, y: center.y + 10 * scale))
    boltPath.line(to: CGPoint(x: center.x - 15 * scale, y: center.y - 60 * scale))
    boltPath.line(to: CGPoint(x: center.x + 10 * scale, y: center.y - 10 * scale))
    boltPath.line(to: CGPoint(x: center.x - 10 * scale, y: center.y - 10 * scale))
    boltPath.close()

    context.setShadow(offset: .zero, blur: 10 * scale, color: NSColor.white.cgColor)
    NSColor.white.setFill()
    boltPath.fill()
    context.restoreGState()

    // Draw orbital dots
    context.saveGState()
    let dotRadius = 8 * scale
    let orbitRadius = 160 * scale
    let dotColor = NSColor.white

    for i in 0..<6 {
        let angle = CGFloat(i) * (.pi / 3) - .pi / 6
        let dotCenter = CGPoint(
            x: center.x + cos(angle) * orbitRadius,
            y: center.y + sin(angle) * orbitRadius
        )

        context.setShadow(offset: .zero, blur: 8 * scale, color: dotColor.withAlphaComponent(0.8).cgColor)
        context.setFillColor(dotColor.cgColor)
        context.addArc(center: dotCenter, radius: dotRadius, startAngle: 0, endAngle: .pi * 2, clockwise: true)
        context.fillPath()
    }
    context.restoreGState()

    // Draw connecting lines from dots to center
    context.saveGState()
    context.setStrokeColor(NSColor.white.withAlphaComponent(0.3).cgColor)
    context.setLineWidth(2 * scale)

    for i in 0..<6 {
        let angle = CGFloat(i) * (.pi / 3) - .pi / 6
        let dotCenter = CGPoint(
            x: center.x + cos(angle) * orbitRadius,
            y: center.y + sin(angle) * orbitRadius
        )
        let edgePoint = CGPoint(
            x: center.x + cos(angle) * mainCircleRadius,
            y: center.y + sin(angle) * mainCircleRadius
        )

        context.move(to: dotCenter)
        context.addLine(to: edgePoint)
    }
    context.strokePath()
    context.restoreGState()

    image.unlockFocus()
    return image
}

func savePNG(_ image: NSImage, to path: String) {
    guard let tiffData = image.tiffRepresentation,
          let bitmap = NSBitmapImageRep(data: tiffData),
          let pngData = bitmap.representation(using: .png, properties: [:]) else {
        print("Failed to create PNG for \(path)")
        return
    }

    do {
        try pngData.write(to: URL(fileURLWithPath: path))
        print("Created: \(path)")
    } catch {
        print("Failed to write \(path): \(error)")
    }
}

// Create iconset directory
let iconsetPath = "/Users/danle/Desktop/AIVibeCommandCenter.app/Contents/Resources/AppIcon.iconset"
try? FileManager.default.createDirectory(atPath: iconsetPath, withIntermediateDirectories: true)

// Generate all icon sizes
for sizeInfo in sizes {
    let pixelSize = sizeInfo.size * sizeInfo.scale
    let icon = createIcon(pixelSize: pixelSize)
    let path = "\(iconsetPath)/\(sizeInfo.name)"
    savePNG(icon, to: path)
}

print("\nGenerating .icns file...")

// Run iconutil to create .icns
let process = Process()
process.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
process.arguments = ["-c", "icns", iconsetPath, "-o", "/Users/danle/Desktop/AIVibeCommandCenter.app/Contents/Resources/AppIcon.icns"]

try? process.run()
process.waitUntilExit()

if process.terminationStatus == 0 {
    print("Icon created successfully!")
    // Clean up iconset folder
    try? FileManager.default.removeItem(atPath: iconsetPath)
} else {
    print("iconutil failed with status: \(process.terminationStatus)")
}
