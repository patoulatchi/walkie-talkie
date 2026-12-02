import XCTest
@testable import WalkieTalkie

final class DropArrowPlacementTests: XCTestCase {
    func testWindowStaysOnTheLeftDisplayAtTheSeam() {
        let screen = CGRect(x: -1920, y: 0, width: 1920, height: 1080)
        let origin = CGPoint(x: -221, y: 200)
        let placed = DropArrow.clampedOrigin(origin, side: 422, screen: screen)
        XCTAssertEqual(placed, CGPoint(x: -422, y: 200))
        XCTAssertTrue(screen.contains(CGRect(origin: placed, size: CGSize(width: 422, height: 422))))
        let contentOffset = CGPoint(x: origin.x - placed.x, y: origin.y - placed.y)
        XCTAssertEqual(placed.x + contentOffset.x + 211, -10, "The pin still points at the same caret")
    }

    func testTopLeftEdgeUsesTheCorrectDisplayCoordinates() {
        let screen = CGRect(x: -1920, y: 0, width: 1920, height: 1080)
        XCTAssertEqual(DropArrow.clampedOrigin(CGPoint(x: -2050, y: 700), side: 422, screen: screen),
                       CGPoint(x: -1920, y: 658))
    }

    func testWindowAlreadyInsideTheDisplayDoesNotMove() {
        let screen = CGRect(x: 0, y: 0, width: 1920, height: 1080)
        let origin = CGPoint(x: 700, y: 100)
        XCTAssertEqual(DropArrow.clampedOrigin(origin, side: 422, screen: screen), origin)
    }
}
