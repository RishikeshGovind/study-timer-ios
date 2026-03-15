import XCTest

class TimerViewUITests: XCTestCase {
    func testTimerStartButton() {
        let app = XCUIApplication()
        app.launch()
        let startButton = app.buttons["Start"]
        XCTAssertTrue(startButton.exists)
        startButton.tap()
        let pauseButton = app.buttons["Pause"]
        XCTAssertTrue(pauseButton.exists)
    }
}
