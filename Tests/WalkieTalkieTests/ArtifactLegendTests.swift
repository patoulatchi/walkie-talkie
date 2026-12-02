import XCTest
@testable import WalkieTalkie

final class ArtifactLegendTests: XCTestCase {
    private var directory: URL!

    override func setUpWithError() throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try FileManager.default.removeItem(at: directory)
    }

    private func frame(_ number: Int, suffix: String = "", crop: Bool = true, small: Bool = true) throws -> String {
        let stem = "screenshot-\(number)\(suffix)"
        for name in [stem + "-original.jpg"] + (crop ? [stem + ".jpg"] : []) + (small ? [stem + "-800px.jpg"] : []) {
            try Data().write(to: directory.appendingPathComponent(name))
        }
        return directory.appendingPathComponent(stem + "-original.jpg").path
    }

    private func message(_ paths: [String], inlined: Set<Int> = [], area: Bool = true) -> AppDelegate.Message {
        var message = AppDelegate.Message(kind: "dictation", text: "Look here", selection: nil,
                                          paths: paths, screen: nil, app: nil, elements: [], startedAt: nil)
        message.inlinedShots = inlined
        for path in paths {
            message.sizes[path] = CGSize(width: 3440, height: 1440)
            if area { message.areas[path] = CGRect(x: 661, y: 641, width: 111, height: 56) }
            else { message.mice[path] = CGPoint(x: 100, y: 200) }
        }
        return message
    }

    func testFoldedCropsDefineNumbersCoordinatesAndCompleteFilenames() throws {
        let paths = try [frame(1), frame(3)]
        let rows = AppDelegate.artifactsClause(message(paths, inlined: [1, 3]))
        let text = rows.joined(separator: "\n")
        XCTAssertEqual(rows.filter { $0.hasPrefix("[📸 legend:") }.count, 1)
        XCTAssertTrue(text.contains("n = screenshot number"))
        XCTAssertTrue(text.contains("top-left→bottom-right"))
        XCTAssertTrue(text.contains("pixels in the original full-screen image"))
        XCTAssertTrue(text.contains("(0,0) at its top-left corner"))
        let crop = try XCTUnwrap(rows.first { $0.hasPrefix("[📸n✂️") })
        XCTAssertTrue(crop.contains("n=1,3"))
        for filename in ["screenshot-n.jpg", "screenshot-n-800px.jpg", "screenshot-n-original.jpg"] {
            XCTAssertTrue(crop.contains("📁/" + filename))
        }
        XCTAssertFalse(crop.contains("661,641"), "The token already carries the actual corners")
    }

    func testNonInlineCropKeepsCornersAndUsesItsActualFilenames() throws {
        let path = try frame(2, suffix: "-2")
        let text = AppDelegate.artifactsClause(message([path])).joined(separator: "\n")
        XCTAssertTrue(text.contains("(661,641)→(772,697)"))
        for filename in ["screenshot-2-2.jpg", "screenshot-2-2-800px.jpg", "screenshot-2-2-original.jpg"] {
            XCTAssertTrue(text.contains("📁/" + filename))
        }
        XCTAssertFalse(text.contains("available at -800px"))
    }

    func testMissingSmallCopyDoesNotPromiseANonexistentFileOrFold() throws {
        let paths = try [frame(1, small: false), frame(2)]
        let rows = AppDelegate.artifactsClause(message(paths, inlined: [1, 2]))
        let text = rows.joined(separator: "\n")
        XCTAssertFalse(rows.contains { $0.hasPrefix("[📸n✂️") })
        XCTAssertFalse(text.contains("screenshot-1-800px.jpg"))
        XCTAssertTrue(text.contains("full screen (original): 📁/screenshot-1-original.jpg"))
    }

    func testFoldedPlainFramesAlsoSpellOutTheOriginalPattern() throws {
        let paths = try [frame(0, crop: false), frame(2, crop: false)]
        let rows = AppDelegate.artifactsClause(message(paths, inlined: [0, 2], area: false))
        let row = try XCTUnwrap(rows.first { $0.hasPrefix("[📸n =") })
        XCTAssertTrue(row.contains("📁/screenshot-n-800px.jpg"))
        XCTAssertTrue(row.contains("original: 📁/screenshot-n-original.jpg"))
        XCTAssertTrue(row.contains("n=0,2"))
    }

    func testNoImagesMeansNoImageLegend() {
        XCTAssertEqual(AppDelegate.artifactsClause(message([])), [])
    }
}
