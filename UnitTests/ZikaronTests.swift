import XCTest
@testable import Zikaron

final class ZikaronTests: XCTestCase {
    func testStoreRequirements() {
        let info = Bundle.main.infoDictionary ?? [:]
        XCTAssertFalse((info["CFBundleDisplayName"] as? String ?? "").isEmpty)
        // אפל דוחה העלאה בלי ארבעת הכיוונים
        XCTAssertEqual((info["UISupportedInterfaceOrientations"] as? [String])?.count, 4)
    }

    func testBoardMatchAndMiss() {
        let items = Album.samples[0].items
        var b = Board(items: items, pairs: 3, players: 2, shuffle: false) // 0,1,2,0,1,2
        XCTAssertEqual(b.cards.count, 6)
        XCTAssertEqual(b.flip(0), .first)
        XCTAssertEqual(b.flip(0), .ignored)
        XCTAssertEqual(b.flip(1), .miss)
        XCTAssertEqual(b.flip(2), .ignored) // ממתינים להסתרה
        b.hideMissed()
        XCTAssertEqual(b.turn, 1)
        _ = b.flip(0)
        XCTAssertEqual(b.flip(3), .match(items[0]))
        XCTAssertEqual(b.turn, 1) // מי שמצא ממשיך
        XCTAssertEqual(b.scores, [0, 1])
        _ = b.flip(1); _ = b.flip(4); _ = b.flip(2); _ = b.flip(5)
        XCTAssertTrue(b.finished)
        XCTAssertEqual(b.moves, 4)
    }

    @MainActor func testBrokenPhotoIsRejected() {
        XCTAssertFalse(Library.store(photo: Data([1, 2, 3]), for: Item()))
    }

    @MainActor func testColumnsFitAllCards() {
        for n in [6, 12, 16, 20, 24] {
            let c = GameView.columns(n, in: CGSize(width: 340, height: 560))
            XCTAssertTrue((2...8).contains(c))
        }
    }
}
