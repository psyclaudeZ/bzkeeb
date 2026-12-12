import AppKit
import Testing
@testable import bzkeeb

@Test @MainActor func overlaysFollowDisplayChangesWhileVisible() throws {
    _ = NSApplication.shared
    let external = ScreenGeometry(frame: CGRect(x: 0, y: 0, width: 2560, height: 1440),
                                  visibleFrame: CGRect(x: 0, y: 60, width: 2560, height: 1355),
                                  cgBounds: CGRect(x: 0, y: 0, width: 2560, height: 1440),
                                  backingScaleFactor: 1)
    let laptop = ScreenGeometry(frame: CGRect(x: 0, y: 0, width: 1280, height: 800),
                                visibleFrame: CGRect(x: 0, y: 60, width: 1280, height: 715),
                                cgBounds: CGRect(x: 0, y: 0, width: 1280, height: 800),
                                backingScaleFactor: 2)
    let left = ScreenGeometry(frame: CGRect(x: -1280, y: 200, width: 1280, height: 800),
                              visibleFrame: CGRect(x: -1280, y: 260, width: 1280, height: 715),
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
    var screen = ScreenGeometry(frame: frame, visibleFrame: frame, cgBounds: frame, backingScaleFactor: 1)
    let overlays = ScreenOverlayWindows(screens: { [screen] }) { geometry in
        NSView(frame: CGRect(origin: .zero, size: geometry.frame.size))
    }
    defer { overlays.hide() }
    overlays.show { _ in }
    let original = try #require(overlays.entries.first?.window)
    overlays.hide()
    screen = ScreenGeometry(frame: frame, visibleFrame: frame, cgBounds: frame, backingScaleFactor: 2)
    NotificationCenter.default.post(name: NSApplication.didChangeScreenParametersNotification, object: nil)
    #expect(!original.isVisible)
    #expect(overlays.entries.first?.window === original)
    overlays.show { _ in }
    #expect(overlays.entries.first?.window !== original)
    #expect(overlays.entries.first?.window.isVisible == true)
}

@Test @MainActor func overlaysFollowUsableAreaChangesWithoutAResolutionChange() throws {
    _ = NSApplication.shared
    let frame = CGRect(x: -1280, y: -100, width: 1280, height: 800)
    let visible = CGRect(x: -1220, y: -100, width: 1220, height: 762) // Left Dock and top menu/notch.
    var screen = ScreenGeometry(frame: frame, visibleFrame: frame, cgBounds: frame, backingScaleFactor: 2)
    var receivedBounds: CGRect = .zero
    let overlays = ScreenOverlayWindows(screens: { [screen] }, level: .screenSaver) { geometry in
        receivedBounds = geometry.contentBounds
        return NSView(frame: CGRect(origin: .zero, size: geometry.frame.size))
    }
    defer { overlays.hide() }
    overlays.show { _ in }
    let original = try #require(overlays.entries.first?.window)
    screen = ScreenGeometry(frame: frame, visibleFrame: visible, cgBounds: frame, backingScaleFactor: 2)
    NotificationCenter.default.post(name: NSApplication.didChangeScreenParametersNotification, object: nil)
    #expect(overlays.entries.first?.window !== original)
    #expect(overlays.entries.first?.window.level == .screenSaver)
    #expect(screen.contentBounds == CGRect(x: 60, y: 38, width: 1220, height: 762))
    #expect(receivedBounds == screen.contentBounds)
    let help = try #require(OverlayLayout(contentSize: CGSize(width: 680, height: 510), in: screen.contentBounds))
    #expect(screen.contentBounds.contains(help.frame))
    let status = try #require(OverlayStyle.labelLayout("SCROLL · ⌃⌥/ help · esc exit", in: screen.contentBounds))
    #expect(screen.contentBounds.contains(status.layout.frame))
    #expect(status.layout.frame.maxY == screen.contentBounds.maxY - 20)
}
