import XCTest
import CoreGraphics
@testable import MacHand

final class GestureRecognizerTests: XCTestCase {

    var settings: SettingsViewModel!
    var processor: HandGestureProcessor!

    override func setUp() {
        super.setUp()
        settings = SettingsViewModel()
        settings.isActive = true
        settings.pinchThreshold = 0.05
        processor = HandGestureProcessor(settings: settings)
    }

    func createSampleLandmarks(pinchLeft: Bool = false, pinchRight: Bool = false) -> [HandLandmark] {
        var landmarks: [HandLandmark] = []
        for i in 0..<21 {
            landmarks.append(HandLandmark(id: i, x: Float(i) * 0.02, y: Float(i) * 0.02, z: 0))
        }

        if pinchLeft {
            // Landmark 4 (Thumb) and 8 (Index) close together
            landmarks[4] = HandLandmark(id: 4, x: 0.1, y: 0.1, z: 0)
            landmarks[8] = HandLandmark(id: 8, x: 0.11, y: 0.11, z: 0)
        }

        if pinchRight {
            // Landmark 4 (Thumb) and 12 (Middle) close together
            landmarks[4] = HandLandmark(id: 4, x: 0.1, y: 0.1, z: 0)
            landmarks[12] = HandLandmark(id: 12, x: 0.11, y: 0.11, z: 0)
        }

        return landmarks
    }

    func testLeftPinchDetection() {
        let landmarks = createSampleLandmarks(pinchLeft: true)
        processor.processLandmarks(landmarks)

        let expectation = XCTestExpectation(description: "FrameData published")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            if let data = self.processor.latestFrameData {
                XCTAssertTrue(data.isPinchingLeft)
                XCTAssertFalse(data.isPinchingRight)
                expectation.fulfill()
            }
        }
        wait(for: [expectation], timeout: 1.0)
    }

    func testRightPinchDetection() {
        let landmarks = createSampleLandmarks(pinchRight: true)
        processor.processLandmarks(landmarks)

        let expectation = XCTestExpectation(description: "FrameData published")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            if let data = self.processor.latestFrameData {
                XCTAssertFalse(data.isPinchingLeft)
                XCTAssertTrue(data.isPinchingRight)
                expectation.fulfill()
            }
        }
        wait(for: [expectation], timeout: 1.0)
    }
}
