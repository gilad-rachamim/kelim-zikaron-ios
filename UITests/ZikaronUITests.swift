import XCTest

final class ZikaronUITests: XCTestCase {
    private var app = XCUIApplication()

    override func setUp() { continueAfterFailure = true }

    private func launch() {
        // הווים נקראים באפליקציה רק בתוך #if DEBUG
        app.launchEnvironment = ["UITEST_RESET": "1"]
        // מדלג על מדריך הפתיחה (@AppStorage("seenGuide"))
        app.launchArguments = ["-seenGuide", "YES"]
        app.launch()
    }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    private func audit(_ name: String) {
        shot(name)
        do {
            try app.performAccessibilityAudit { issue in
                print("AUDIT \(name): \(issue.compactDescription) | \(issue.element?.label ?? "-")")
                return true // מדווחים, לא מפילים
            }
        } catch { print("AUDIT \(name): failed to run \(error)") }
    }

    private func has(_ part: String, _ wait: TimeInterval = 20) -> Bool {
        app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", part)).firstMatch.waitForExistence(timeout: wait)
    }

    private func tap(_ label: String) {
        let button = app.buttons[label].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 15), "missing button \(label)")
        for _ in 0..<5 where !button.isHittable { app.swipeUp() }
        button.tap()
    }

    func testFirstRunGuide() {
        app.launchArguments = ["-seenGuide", "NO"]
        app.launch()
        audit("0-guide")
    }

    func testPlayBuiltInAlbum() {
        launch()
        audit("1-home")
        tap("play")
        XCTAssertTrue(app.buttons["card0"].waitForExistence(timeout: 10))
        app.buttons["card0"].tap()
        app.buttons["card1"].tap()
        audit("2-board")
        sleep(3)
        tap("סגור")
        XCTAssertTrue(app.buttons["play"].waitForExistence(timeout: 10))
    }

    func testBiggestBoardFitsScreen() {
        launch()
        tap("12")
        tap("play")
        XCTAssertTrue(app.buttons["card23"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["card23"].isHittable)
        XCTAssertTrue(app.buttons["card0"].isHittable)
        shot("3-big-board")
    }

    func testNewAlbumNeedsPhotos() {
        launch()
        tap("newAlbum")
        XCTAssertTrue(app.textFields["albumTitle"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["שמירה"].isEnabled)
        audit("4-editor")
    }
}
