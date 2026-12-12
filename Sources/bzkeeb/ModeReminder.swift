import AppKit

/// Retriggerable visual feedback that never takes focus or intercepts clicks.
final class ModeReminder {
    private let windows = ScreenOverlayWindows<ModeReminderView>(level: .screenSaver) { geometry in
        let view = ModeReminderView(frame: CGRect(origin: .zero, size: geometry.frame.size))
        view.contentBounds = geometry.contentBounds
        return view
    }
    private var dismissTimer: Timer?
    private var lastTriggered: TimeInterval = 0

    func show(mode: String) {
        lastTriggered = ProcessInfo.processInfo.systemUptime
        windows.show { $0.message = "\(mode) mode" }
        update()
        if dismissTimer == nil {
            let timer = Timer(timeInterval: 1 / 30, repeats: true) { [weak self] _ in self?.update() }
            dismissTimer = timer
            RunLoop.main.add(timer, forMode: .common)
        }
    }

    private func update() {
        let elapsed = ProcessInfo.processInfo.systemUptime - lastTriggered
        guard elapsed < 1.2 else { hide(); return }
        for entry in windows.entries {
            let view = entry.view
            view.pulse = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? 0 : max(0, 1 - elapsed / 0.25)
            view.needsDisplay = true
        }
    }

    func hide() {
        dismissTimer?.invalidate()
        dismissTimer = nil
        windows.hide()
    }

    deinit { dismissTimer?.invalidate() }
}

private final class ModeReminderView: NSView {
    var contentBounds: CGRect = .zero
    var message = ""
    var pulse: CGFloat = 0
    override var isFlipped: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        OverlayStyle.accent.withAlphaComponent(0.18).setStroke()
        let glow = NSBezierPath(roundedRect: bounds.insetBy(dx: 15, dy: 15), xRadius: 18, yRadius: 18)
        glow.lineWidth = 30 + 12 * pulse
        glow.stroke()
        OverlayStyle.accent.setStroke()
        let border = NSBezierPath(roundedRect: bounds.insetBy(dx: 10, dy: 10), xRadius: 12, yRadius: 12)
        border.lineWidth = 12 + 8 * pulse
        border.stroke()

        OverlayStyle.drawLabel(message, in: contentBounds, centered: true)
    }
}
