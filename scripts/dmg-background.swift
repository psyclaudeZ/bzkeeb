import AppKit

// Finder positions the draggable icons separately, in points from the top left.
let bounds = NSRect(x: 0, y: 0, width: 560, height: 300)
let output = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
for scale in [1, 2] {
    let image = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: Int(bounds.width) * scale, pixelsHigh: Int(bounds.height) * scale,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    )!
    image.size = bounds.size
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: image)
    let tint = NSColor(srgbRed: 0.89, green: 0.94, blue: 1, alpha: 1)
    NSGradient(starting: .white, ending: tint)!.draw(in: bounds, angle: -90)

    let title = NSAttributedString(string: "Drag bzkeeb to Applications", attributes: [
        .font: NSFont.systemFont(ofSize: 21, weight: .semibold),
        .foregroundColor: NSColor(srgbRed: 0.10, green: 0.16, blue: 0.25, alpha: 1),
    ])
    title.draw(at: NSPoint(x: (bounds.width - title.size().width) / 2, y: 235))

    let arrow = NSBezierPath()
    arrow.lineCapStyle = .round
    arrow.lineJoinStyle = .round
    arrow.lineWidth = 5
    arrow.move(to: NSPoint(x: 245, y: 150))
    arrow.line(to: NSPoint(x: 315, y: 150))
    arrow.move(to: NSPoint(x: 296, y: 169))
    arrow.line(to: NSPoint(x: 315, y: 150))
    arrow.line(to: NSPoint(x: 296, y: 131))
    NSColor(srgbRed: 0.12, green: 0.45, blue: 0.88, alpha: 1).setStroke()
    arrow.stroke()
    NSGraphicsContext.restoreGraphicsState()

    let name = scale == 1 ? "background.png" : "background@2x.png"
    try image.representation(using: .png, properties: [:])!.write(to: output.appendingPathComponent(name))
}
