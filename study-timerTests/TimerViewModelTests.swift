import XCTest
@testable import study_timer

class TimerViewModelTests: XCTestCase {
    func testInitialState() {
        let vm = TimerViewModel()
        XCTAssertEqual(vm.formattedTime, "25:00")
        XCTAssertEqual(vm.phase, .idle)
        XCTAssertFalse(vm.isRunning)
    }

    func testStartStudySetsRunning() {
        let vm = TimerViewModel()
        vm.startStudy()
        XCTAssertTrue(vm.isRunning)
        XCTAssertEqual(vm.phase, .study)
    }
}
