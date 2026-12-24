import XCTest

final class PlayTests: XCTestCase {
    @MainActor
    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-fragment-ui-tests", UUID().uuidString]
        app.launch()
        XCTAssertTrue(app.buttons["play"].waitForExistence(timeout: 15))
        return app
    }

    @MainActor
    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    private func waitForSubmission(_ app: XCUIApplication, points: Int) {
        XCTAssertTrue(app.staticTexts["score"].wait(for: \.label, toEqual: "\(points) pts", timeout: 4))
        XCTAssertTrue(app.buttons["found"].wait(for: \.isEnabled, toEqual: true, timeout: 3))
        XCTAssertTrue(app.staticTexts["notice"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.staticTexts["draft"].exists)
    }

    @MainActor
    func testPlay() throws {
        continueAfterFailure = false
        let app = launch()
        capture("Home")
        try app.performAccessibilityAudit(for: [.hitRegion, .sufficientElementDescription])
        app.buttons["play"].tap()
        XCTAssertTrue(app.buttons["hint"].waitForExistence(timeout: 5))
        app.buttons["hint"].tap()
        capture("Hint")
        XCTAssertEqual(app.staticTexts["notice"].label, "Try CR then OSS")
        for tile in ["cr", "oss", "ro", "ad"] { app.buttons["tile-\(tile)"].tap() }
        XCTAssertEqual(app.staticTexts["draft"].label, "CROSSROAD")
        capture("Board")
        app.buttons["submit"].tap()
        waitForSubmission(app, points: 8)
        for tile in ["hap", "pi", "ne", "ss"] { app.buttons["tile-\(tile)"].tap() }
        app.buttons["submit"].tap()
        XCTAssertTrue(app.alerts.firstMatch.waitForExistence(timeout: 3))
        let advance = app.alerts.buttons["Play level 2"]
        XCTAssertTrue(advance.wait(for: \.isHittable, toEqual: true, timeout: 3))
        advance.tap()
        XCTAssertTrue(app.navigationBars["Level 2"].waitForExistence(timeout: 4))
        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["play"].waitForExistence(timeout: 10))
        app.buttons["play"].tap()
        XCTAssertTrue(app.navigationBars["Level 2"].waitForExistence(timeout: 4))
    }

    @MainActor
    func testPinnedSkateboardAndShortWord() {
        continueAfterFailure = false
        let app = launch()
        app.buttons["play"].tap()
        let parts = ["sk", "ate", "bo", "ard"]
        for part in parts { app.buttons["tile-\(part)"].tap() }
        app.buttons["submit"].tap()
        waitForSubmission(app, points: 8)
        let frames = parts.map { app.buttons["tile-\($0)"].frame }
        XCTAssertEqual(frames.map(\.midX), frames.map(\.midX).sorted())
        let unsolved = app.buttons["tile-ro"].frame
        XCTAssertTrue(frames.allSatisfy { $0.minY > unsolved.maxY }, "Solved: \(frames), unsolved: \(unsolved)")
        app.buttons["shuffle"].tap()
        XCTAssertEqual(frames, parts.map { app.buttons["tile-\($0)"].frame })
        capture("Pinned")
        for part in parts.prefix(2) { app.buttons["tile-\(part)"].tap() }
        app.buttons["submit"].tap()
        waitForSubmission(app, points: 10)
        capture("ShortWord")
        XCTAssertFalse(app.buttons["word-skate"].exists)
        XCTAssertFalse(app.buttons["word-skateboard"].exists)
        app.buttons["found"].tap()
        app.swipeUp()
        XCTAssertTrue(app.staticTexts["SKATEBOARD"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.staticTexts["SKATE"].exists)
    }

    @MainActor
    func testGuideAndLevels() {
        continueAfterFailure = false
        let app = launch()
        app.buttons["guide"].tap()
        app.buttons["RAIN"].tap()
        app.buttons["BOW"].tap()
        XCTAssertTrue(app.staticTexts["RAINBOW  +2"].exists)
        capture("Guide")
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["levels"].tap()
        XCTAssertTrue(app.buttons["level-1"].waitForExistence(timeout: 4))
        XCTAssertFalse(app.buttons["level-2"].isEnabled)
        capture("Levels")
    }

    @MainActor
    func testDailyAndSettings() {
        continueAfterFailure = false
        let app = launch()
        app.buttons["daily"].tap()
        XCTAssertTrue(app.buttons["Restore purchases"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Fragment 4 Daily"].exists)
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["settings"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.switches.firstMatch.exists)
        capture("Settings")
    }

    @MainActor
    func testLargeTextBoard() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = [
            "-fragment-ui-tests", UUID().uuidString, "-UIPreferredContentSizeCategoryName",
            "UICTContentSizeCategoryAccessibilityL"
        ]
        app.launch()
        XCTAssertTrue(app.buttons["play"].waitForExistence(timeout: 15))
        app.buttons["play"].tap()
        XCTAssertTrue(app.buttons["tile-oss"].waitForExistence(timeout: 5))
        capture("LargeText")
    }
}
