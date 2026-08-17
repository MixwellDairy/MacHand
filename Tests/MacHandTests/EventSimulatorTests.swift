import XCTest
import CoreGraphics
@testable import MacHand

final class EventSimulatorTests: XCTestCase {

    func testSimulatorInitialization() {
        let simulator = EventSimulator.shared
        XCTAssertNotNil(simulator)
    }

    func testPresetActionTrigger() {
        let simulator = EventSimulator.shared
        // Executing non-failing system event simulations
        simulator.triggerAction(.none)
        simulator.triggerAction(.missionControl)
        simulator.triggerAction(.mediaPlayPause)
        simulator.triggerAction(.muteVolume)
    }
}
