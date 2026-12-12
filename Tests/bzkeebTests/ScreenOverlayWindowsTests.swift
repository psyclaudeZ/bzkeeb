import AppKit
import Testing
@testable import bzkeeb

@Test @MainActor func overlaysFollowDisplayChangesWhileVisible() throws {
    _ = NSApplication.shared
    let external = ScreenGeometry(frame: CGRect(x: 0, y: 0, width: 2560, height: 1440),
                                  cgBounds: CGRect(x: 0, y: 0, width: 2560, height: 1440),
                                  backingScaleFactor: 1)
    let laptop = ScreenGeometry(frame: CGRect(x: 0, y: 0, width: 1280, height: 800),
                                cgBounds: CGRect(x: 0, y: 0, width: 1280, height: 800),
                                backingScaleFactor: 2)
    let left = ScreenGeometry(frame: CGRect(x: -1280, y: 200, width: 1280, height: 800),
                              cgBounds: CGRect(x: -1280, y: -200, width: 1280, height: 800),
                              backingScaleFactor: 2)
    var screens = [external]
    var received: [ScreenGeometry] = []
    let overlays = ScreenOverlayWindows(screens: { screens }) { geometry in
        received.append(geometry)
        return NSView(frame: CGRect(origin: .zero, size: geometry.frame.size))
    }
    defer { overlays.hide() }
    overlays.show { $0.identifier = NSUserInterfaceItemIdentifier("help") }
    let original = try #require(overlays.entries.first?.window)
    overlays.show { $0.identifier = NSUserInterfaceItemIdentifier("help") }
    #expect(overlays.entries.first?.window === original)

    // Single external → laptop, resolution/scaling, arrangement, attach and detach.
    for configuration in [[laptop], [external], [left], [laptop, left], [laptop], []] {
        let previous = overlays.entries.map(\.window)
        screens = configuration
        NotificationCenter.default.post(name: NSApplication.didChangeScreenParametersNotification, object: nil)
        #expect(overlays.entries.count == configuration.count)
        #expect(previous.allSatisfy { !$0.isVisible })
        for (entry, screen) in zip(overlays.entries, configuration) {
            #expect(entry.window.frame == screen.frame)
            #expect(entry.view.bounds == CGRect(origin: .zero, size: screen.frame.size))
            #expect(entry.view.identifier?.rawValue == "help")
            #expect(entry.window.isVisible)
        }
        if !configuration.isEmpty {
            #expect(Array(received.suffix(configuration.count)) == configuration)
        }
    }
}

@Test @MainActor func hiddenOverlaysStayHiddenAndRefreshOnNextShow() throws {
    _ = NSApplication.shared
    let frame = CGRect(x: 0, y: 0, width: 1280, height: 800)
    var screen = ScreenGeometry(frame: frame, cgBounds: frame, backingScaleFactor: 1)
    let overlays = ScreenOverlayWindows(screens: { [screen] }) { geometry in
        NSView(frame: CGRect(origin: .zero, size: geometry.frame.size))
    }
    defer { overlays.hide() }
    overlays.show { _ in }
    let original = try #require(overlays.entries.first?.window)
    overlays.hide()
    screen = ScreenGeometry(frame: frame, cgBounds: frame, backingScaleFactor: 2)
    NotificationCenter.default.post(name: NSApplication.didChangeScreenParametersNotification, object: nil)
    #expect(!original.isVisible)
    #expect(overlays.entries.first?.window === original)
    overlays.show { _ in }
    #expect(overlays.entries.first?.window !== original)
    #expect(overlays.entries.first?.window.isVisible == true)
}
