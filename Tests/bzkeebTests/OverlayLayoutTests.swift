import AppKit
import Testing
@testable import bzkeeb

@Test(arguments: [CGSize(width: 1280, height: 800), CGSize(width: 1024, height: 640),
                  CGSize(width: 600, height: 900), CGSize(width: 640, height: 480),
                  CGSize(width: 320, height: 200), CGSize(width: 3840, height: 2160)])
func helpFitsScreenSizesAndNonzeroOrigins(_ size: CGSize) throws {
    let bounds = CGRect(origin: CGPoint(x: -120, y: 37), size: size)
    let layout = try #require(OverlayLayout(contentSize: CGSize(width: 680, height: 510), in: bounds))
    #expect(bounds.insetBy(dx: 19.99, dy: 19.99).contains(layout.frame))
    #expect(abs(layout.frame.midX - bounds.midX) < 0.001)
    #expect(abs(layout.frame.midY - bounds.midY) < 0.001)
    #expect(abs(layout.frame.width / layout.frame.height - 680.0 / 510.0) < 0.001)
    #expect(layout.scale <= 1)
    if size.width >= 720 && size.height >= 550 { #expect(layout.scale == 1) }
}

@Test @MainActor func longMessagesWrapAndRemainInsideTheScreen() throws {
    let message = "SCROLL  ·  ⌃⌥/ help  ·  esc exit"
    for centered in [false, true] {
        let desktop = try #require(OverlayStyle.labelLayout(message, in: CGRect(x: 0, y: 0, width: 1920, height: 1080),
                                                           centered: centered))
        let bounds = CGRect(x: 40, y: 30, width: 240, height: 200)
        let narrow = try #require(OverlayStyle.labelLayout(message, in: bounds, centered: centered))
        #expect(narrow.layout.contentSize.height > desktop.layout.contentSize.height)
        #expect(narrow.layout.scale == 1) // Wrapping preserves the normal font size.
        #expect(bounds.insetBy(dx: 19.99, dy: 19.99).contains(narrow.layout.frame))
        #expect(narrow.layout.frame.midX == bounds.midX)
        if centered {
            #expect(narrow.layout.frame.midY == bounds.midY)
        } else {
            #expect(narrow.layout.frame.maxY == bounds.maxY - 20)
        }
        let crowded = CGRect(x: 40, y: 30, width: 240, height: 100)
        let long = try #require(OverlayStyle.labelLayout(String(repeating: message + " ", count: 20),
                                                        in: crowded, centered: centered))
        #expect(long.layout.scale < 1)
        #expect(crowded.insetBy(dx: 19.99, dy: 19.99).contains(long.layout.frame))
    }
}

@Test func emptyOrUnusableBoundsDoNotProduceInvalidLayouts() {
    for bounds in [CGRect.zero, CGRect(x: 0, y: 0, width: 40, height: 800),
                   CGRect(x: 0, y: 0, width: 800, height: 40)] {
        #expect(OverlayLayout(contentSize: CGSize(width: 680, height: 510), in: bounds) == nil)
    }
    #expect(OverlayLayout(contentSize: .zero, in: CGRect(x: 0, y: 0, width: 800, height: 600)) == nil)
}
