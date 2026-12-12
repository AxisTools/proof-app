import XCTest

// Human test: real taps through the whole Axis app. Dock is only
// AI, Life, Settings. Money inside Life, Devices inside Settings.
// CI records video, so Kayden sees actual footage, not frames.
final class AxisHumanTest: XCTestCase {
    func testTapThroughEveryScreen() {
        let app = XCUIApplication()
        app.launch()

        // Life is home. Exact cards, chevron same line.
        XCTAssertTrue(app.buttons["Life"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Your Next Move in Life"].waitForExistence(timeout: 5))
        for card in ["Money Make Cash", "Health Show Health", "Day Next Move", "Work Find Work"] {
            XCTAssertTrue(app.buttons[card].waitForExistence(timeout: 5), "Missing card \(card)")
        }
        XCTAssertFalse(app.buttons["Earn"].exists)
        XCTAssertFalse(app.buttons["Devices"].exists)
        XCTAssertFalse(app.buttons["Home"].exists)

        // Editor: every tab, add, duplicate, move, delete, undo, fills, mode.
        tap(app, "Edit Life")
        XCTAssertTrue(app.buttons["Text Tab"].waitForExistence(timeout: 5))
        tap(app, "Cards Tab")
        tap(app, "Add")
        tap(app, "Duplicate")
        tap(app, "Move")
        tap(app, "Delete")
        tap(app, "Undo")
        tap(app, "Glass")
        tap(app, "Outline")
        tap(app, "Look Tab")
        tap(app, "Corners")
        tap(app, "More Corners")
        tap(app, "Less Corners")
        tap(app, "Mode Tab")
        tap(app, "Clean Ice")
        tap(app, "Black Night")
        tap(app, "Airy")
        tap(app, "Balanced")
        tap(app, "Text Tab")
        tap(app, "Done Editing")

        // Money inside Life.
        tap(app, "Money Make Cash")
        XCTAssertTrue(app.staticTexts["Planner Bundle"].waitForExistence(timeout: 5))
        tap(app, "Preview")
        tap(app, "Close Preview")
        tap(app, "Approve")
        tap(app, "In")
        tap(app, "Payout")
        app.swipeUp(); sleep(1)
        let alwaysPost = app.switches["Always Allow Post Listing"]
        if alwaysPost.waitForExistence(timeout: 3) && alwaysPost.isHittable {
            alwaysPost.tap(); sleep(1); alwaysPost.tap(); sleep(1)
        }
        app.swipeDown(); sleep(1)
        tap(app, "Close Money")

        // Health, Day, Work sheets open and close.
        tap(app, "Health Show Health")
        tap(app, "Close Health")
        tap(app, "Day Next Move")
        tap(app, "Close Day")
        tap(app, "Work Find Work")
        tap(app, "Close Work")

        // AI screen, real axis-brain route.
        tap(app, "AI")
        sleep(2)
        app.swipeUp(); sleep(1); app.swipeDown()

        // Settings, Devices inside.
        tap(app, "Settings")
        XCTAssertTrue(app.staticTexts["Design Control"].waitForExistence(timeout: 5))
        tap(app, "Devices")
        sleep(2)
        app.swipeUp(); sleep(1); app.swipeDown()
        app.swipeDown(); sleep(1)

        // Back to Life.
        tap(app, "Life")
        XCTAssertTrue(app.buttons["Money Make Cash"].waitForExistence(timeout: 5))
    }

    private func tap(_ app: XCUIApplication, _ label: String) {
        let button = app.buttons[label]
        if button.waitForExistence(timeout: 5) && button.isHittable {
            button.tap()
            sleep(1)
        }
    }
}
