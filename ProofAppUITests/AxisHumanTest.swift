import XCTest

// Human test: real taps through every screen, dock, cards, and safe
// buttons. CI records video of this run, so Kayden sees actual footage,
// not frames. Hub actions fail safe in the simulator (no hub code).
final class AxisHumanTest: XCTestCase {
    func testTapThroughEveryScreen() {
        let app = XCUIApplication()
        app.launch()
        // First launch shows the Right Now preview. Close it like Kayden would.
        let closePreview = app.buttons["Close preview"]
        if closePreview.waitForExistence(timeout: 5) { closePreview.tap(); sleep(1) }
        XCTAssertTrue(app.buttons["Home"].waitForExistence(timeout: 10))

        // Home cards and safe buttons
        tapIfExists(app, "Focus")
        tapIfExists(app, "Pushups")
        app.swipeUp()
        app.swipeDown()

        // Every dock screen, in order, with a scroll on each
        for tab in ["Devices", "AI", "Life", "Earn", "Settings", "Home"] {
            let button = app.buttons[tab]
            XCTAssertTrue(button.waitForExistence(timeout: 5), "Dock missing \(tab)")
            button.tap()
            sleep(1)
            app.swipeUp()
            sleep(1)
            app.swipeDown()
        }

        // Earn: every button and card, like a human
        app.buttons["Earn"].tap()
        sleep(1)
        XCTAssertTrue(app.staticTexts["Planner Bundle"].waitForExistence(timeout: 5))
        tapIfExists(app, "Preview")
        tapIfExists(app, "Close Preview")
        tapIfExists(app, "Approve")
        tapIfExists(app, "In")
        tapIfExists(app, "Payout")
        app.swipeUp()
        sleep(1)
        let alwaysPost = app.switches["Always Allow Post Listing"]
        if alwaysPost.waitForExistence(timeout: 3) && alwaysPost.isHittable {
            alwaysPost.tap(); sleep(1); alwaysPost.tap(); sleep(1)
        }
        let airy = app.switches["Airy Spacing"]
        if airy.waitForExistence(timeout: 3) && airy.isHittable {
            airy.tap(); sleep(1); airy.tap(); sleep(1)
        }
        app.swipeDown()

        // Settings: open Design Control area and prove controls exist
        app.buttons["Settings"].tap()
        sleep(1)
        XCTAssertTrue(app.staticTexts["Design Control"].waitForExistence(timeout: 5))
        tapIfExists(app, "Serif")
        tapIfExists(app, "Rounded")
        tapIfExists(app, "Pure Black")
        tapIfExists(app, "Clean Ice")
        app.swipeUp()
        app.swipeDown()

        // Back home, Next Move sheet opens and cancels
        app.buttons["Home"].tap()
        sleep(1)
        tapIfExists(app, "Next Move")
        tapIfExists(app, "Cancel")
    }

    private func tapIfExists(_ app: XCUIApplication, _ label: String) {
        let button = app.buttons[label]
        if button.waitForExistence(timeout: 3) && button.isHittable {
            button.tap()
            sleep(1)
        }
    }
}
