import XCTest

@MainActor
final class TodayUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    private func launch(_ scenario: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-MockScenario", scenario, "-AppleLanguages", "(en)", "-AppleLocale", "en_US",
        ]
        app.launch()
        return app
    }

    func testDashboardLabelsSimulatedData() {
        let app = launch("steadyMonth")
        XCTAssertTrue(app.staticTexts["In your usual range"].waitForExistence(timeout: 20))
        XCTAssertTrue(app.descendants(matching: .any)["simulated-data-badge"].exists)
    }

    func testOpensHRVDetail() {
        let app = launch("unusualNight")
        let row = app.descendants(matching: .any)["metric-overnightHRV"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 20))
        row.tap()
        XCTAssertTrue(app.navigationBars["Overnight HRV"].waitForExistence(timeout: 10))
    }

    func testEmptyState() {
        let app = launch("noData")
        XCTAssertTrue(app.staticTexts["No measurements yet"].waitForExistence(timeout: 20))
    }

    func testTrendsShowsWeeklySummary() {
        let app = launch("steadyMonth")
        XCTAssertTrue(app.tabBars.buttons["Trends"].waitForExistence(timeout: 20))
        app.tabBars.buttons["Trends"].tap()
        XCTAssertTrue(app.staticTexts["This week"].waitForExistence(timeout: 10))
    }

    func testCheckInAppearsInHistoryAndCanBeDeleted() {
        let app = launch("steadyMonth")
        XCTAssertTrue(app.buttons["check-in"].waitForExistence(timeout: 20))
        app.buttons["check-in"].tap()
        XCTAssertTrue(app.buttons["feeling-4"].waitForExistence(timeout: 10))
        app.buttons["feeling-4"].tap()

        app.tabBars.buttons["Breathe"].tap()
        app.buttons["History"].tap()
        XCTAssertTrue(app.staticTexts["Good"].waitForExistence(timeout: 10))

        app.tabBars.buttons["Settings"].tap()
        app.buttons["delete-data"].tap()
        app.buttons["Delete"].firstMatch.tap()
        app.tabBars.buttons["Breathe"].tap()
        XCTAssertTrue(app.staticTexts["Nothing here yet"].waitForExistence(timeout: 10))
    }

    func testBreathingStartsAndEnds() {
        let app = launch("steadyMonth")
        XCTAssertTrue(app.tabBars.buttons["Breathe"].waitForExistence(timeout: 20))
        app.tabBars.buttons["Breathe"].tap()
        app.buttons["start-breathing"].tap()
        XCTAssertTrue(app.buttons["end-breathing"].waitForExistence(timeout: 10))
        app.buttons["end-breathing"].tap()
        XCTAssertTrue(app.buttons["start-breathing"].waitForExistence(timeout: 10))
    }

    func testRecoveryIsMarkedExperimental() {
        let app = launch("demandingWeek")
        let recovery = app.buttons["recovery"]
        XCTAssertTrue(app.staticTexts["headline"].waitForExistence(timeout: 20))
        app.swipeUp()
        XCTAssertTrue(recovery.waitForExistence(timeout: 10))
        recovery.tap()
        XCTAssertTrue(app.staticTexts["Below usual"].waitForExistence(timeout: 10))
    }
}
