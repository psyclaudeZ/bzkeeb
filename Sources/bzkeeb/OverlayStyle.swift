import AppKit

enum OverlayStyle {
    static let background = NSColor(calibratedWhite: 0.08, alpha: 0.97)
    static let foreground = NSColor.white
    static let accent = NSColor.systemCyan
    static let title = NSFont.systemFont(ofSize: 24, weight: .semibold)
    static let body = NSFont.systemFont(ofSize: 15)
    static let key = NSFont.monospacedSystemFont(ofSize: 15, weight: .medium)
    static let heading = NSFont.systemFont(ofSize: 12, weight: .bold)

    static func drawPanel(_ rect: CGRect) {
        background.setFill()
        NSBezierPath(roundedRect: rect, xRadius: 16, yRadius: 16).fill()
    }

    static func drawLabel(_ value: String, in bounds: CGRect, centered: Bool = false) {
        guard let (text, layout) = labelLayout(value, in: bounds, centered: centered),
              let context = NSGraphicsContext.current?.cgContext else { return }
        context.saveGState()
        defer { context.restoreGState() }
        context.translateBy(x: layout.frame.minX, y: layout.frame.minY)
        context.scaleBy(x: layout.scale, y: layout.scale)
        let box = CGRect(origin: .zero, size: layout.contentSize)
        drawPanel(box)
        text.draw(with: box.insetBy(dx: 20, dy: 12), options: [.usesLineFragmentOrigin, .usesFontLeading])
    }

    static func labelLayout(_ value: String, in bounds: CGRect, centered: Bool = false)
        -> (text: NSAttributedString, layout: OverlayLayout)? {
        let textWidth = bounds.width - 80 // Screen margin and panel padding on both sides.
        guard textWidth > 0 else { return nil }
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineBreakMode = .byWordWrapping
        paragraph.alignment = .center
        let text = NSAttributedString(string: value, attributes: [
            .font: centered ? title : body,
            .foregroundColor: foreground,
            .paragraphStyle: paragraph,
        ])
        let measured = text.boundingRect(with: CGSize(width: textWidth, height: .greatestFiniteMagnitude),
                                         options: [.usesLineFragmentOrigin, .usesFontLeading]).size
        let size = CGSize(width: min(textWidth, ceil(measured.width)) + 40, height: ceil(measured.height) + 24)
        guard let layout = OverlayLayout(contentSize: size, in: bounds, centered: centered) else { return nil }
        return (text, layout)
    }
}
