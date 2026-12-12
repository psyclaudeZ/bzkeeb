import CoreGraphics

/// Layout uses logical points; Retina backing pixels must not enlarge an overlay.
struct OverlayLayout {
    let contentSize: CGSize
    let frame: CGRect
    let scale: CGFloat

    init?(contentSize: CGSize, in bounds: CGRect, centered: Bool = true) {
        guard contentSize.width > 0, contentSize.height > 0,
              bounds.width > 40, bounds.height > 40 else { return nil }
        let available = bounds.insetBy(dx: 20, dy: 20)
        self.contentSize = contentSize
        scale = min(1, available.width / contentSize.width, available.height / contentSize.height)
        let size = CGSize(width: contentSize.width * scale, height: contentSize.height * scale)
        frame = CGRect(x: available.midX - size.width / 2,
                       y: centered ? available.midY - size.height / 2 : available.maxY - size.height,
                       width: size.width, height: size.height)
    }
}
