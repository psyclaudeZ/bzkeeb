import AppKit

struct ScreenGeometry: Equatable {
    let frame: CGRect
    let visibleFrame: CGRect
    let cgBounds: CGRect
    let backingScaleFactor: CGFloat

    /// Convert AppKit's bottom-up screen coordinates to a flipped overlay view.
    var contentBounds: CGRect {
        CGRect(x: visibleFrame.minX - frame.minX, y: frame.maxY - visibleFrame.maxY,
               width: visibleFrame.width, height: visibleFrame.height)
    }
}

func currentScreenGeometries() -> [ScreenGeometry] {
    NSScreen.screens.compactMap { screen in
        guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else {
            return nil
        }
        return ScreenGeometry(frame: screen.frame, visibleFrame: screen.visibleFrame,
                              cgBounds: CGDisplayBounds(CGDirectDisplayID(number.uint32Value)),
                              backingScaleFactor: screen.backingScaleFactor)
    }
}

/// Keeps visible overlays synchronized even when a display changes without changing the screen count.
final class ScreenOverlayWindows<View: NSView> {
    struct Entry {
        let window: NSWindow
        let view: View
    }

    private(set) var entries: [Entry] = []
    private var geometries: [ScreenGeometry] = []
    private let screens: () -> [ScreenGeometry]
    private let makeView: (ScreenGeometry) -> View
    private let level: NSWindow.Level
    private var configureView: ((View) -> Void)?
    private var screenObserver: NSObjectProtocol?

    init(screens: @escaping () -> [ScreenGeometry] = currentScreenGeometries,
         level: NSWindow.Level = .statusBar,
         makeView: @escaping (ScreenGeometry) -> View) {
        self.screens = screens
        self.makeView = makeView
        self.level = level
        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [weak self] _ in self?.refresh() }
    }

    func show(configureView: @escaping (View) -> Void) {
        self.configureView = configureView
        refresh()
    }

    func hide() {
        configureView = nil
        for entry in entries { entry.window.orderOut(nil) }
    }

    private func refresh() {
        guard let configureView else { return }
        let current = screens()
        if geometries != current {
            for entry in entries { entry.window.close() }
            entries.removeAll()
            geometries = current
            for geometry in current {
                let window = NSWindow(contentRect: geometry.frame, styleMask: .borderless,
                                      backing: .buffered, defer: false)
                window.isReleasedWhenClosed = false
                window.setFrame(geometry.frame, display: true)
                window.isOpaque = false
                window.backgroundColor = .clear
                window.hasShadow = false
                window.ignoresMouseEvents = true
                window.hidesOnDeactivate = false
                window.level = level
                window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
                let view = makeView(geometry)
                window.contentView = view
                entries.append(Entry(window: window, view: view))
            }
        }
        for entry in entries {
            configureView(entry.view)
            entry.window.orderFrontRegardless()
        }
    }

    deinit {
        if let screenObserver { NotificationCenter.default.removeObserver(screenObserver) }
        for entry in entries { entry.window.close() }
    }
}
