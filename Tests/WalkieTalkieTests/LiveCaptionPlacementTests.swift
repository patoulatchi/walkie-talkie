import AppKit
import XCTest
@testable import WalkieTalkie

final class LiveCaptionPlacementTests: XCTestCase {
    func testPointerChoosesExternalDisplayInsteadOfBuiltIn() {
        let frames = [NSRect(x: 0, y: 0, width: 1512, height: 982),
                      NSRect(x: -3440, y: 0, width: 3440, height: 1440)]
        XCTAssertEqual(LiveCaptionBand.screenIndex(at: NSPoint(x: -1200, y: 800), frames: frames), 1)
        XCTAssertEqual(LiveCaptionBand.screenIndex(at: NSPoint(x: 800, y: 400), frames: frames), 0)
    }

    func testVerticallyArrangedDisplayUsesGlobalCoordinates() {
        let frames = [NSRect(x: 0, y: 0, width: 1512, height: 982),
                      NSRect(x: 0, y: 982, width: 1920, height: 1080)]
        XCTAssertEqual(LiveCaptionBand.screenIndex(at: NSPoint(x: 800, y: 1500), frames: frames), 1)
        XCTAssertNil(LiveCaptionBand.screenIndex(at: NSPoint(x: -100, y: -100), frames: frames))
    }
}
