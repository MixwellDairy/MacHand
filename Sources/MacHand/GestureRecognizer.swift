import Foundation
import CoreGraphics
import AVFoundation
import AppKit
import Combine

#if canImport(MediaPipeTasksVision)
import MediaPipeTasksVision
#endif

/// Lightweight 3D Landmark representation.
public struct HandLandmark: Identifiable, Sendable {
    public let id: Int
    public let x: Float
    public let y: Float
    public let z: Float

    public init(id: Int, x: Float, y: Float, z: Float) {
        self.id = id
        self.x = x
        self.y = y
        self.z = z
    }
}

/// Gesture state and landmarks detected in a frame.
public struct FrameGestureData: Sendable {
    public let landmarks: [HandLandmark]
    public let detectedGestureName: String?
    public let isPinchingLeft: Bool
    public let isPinchingRight: Bool
    public let isTwoFingerScroll: Bool

    public init(landmarks: [HandLandmark], detectedGestureName: String?, isPinchingLeft: Bool, isPinchingRight: Bool, isTwoFingerScroll: Bool) {
        self.landmarks = landmarks
        self.detectedGestureName = detectedGestureName
        self.isPinchingLeft = isPinchingLeft
        self.isPinchingRight = isPinchingRight
        self.isTwoFingerScroll = isTwoFingerScroll
    }
}

public class HandGestureProcessor: ObservableObject {
    @Published public var latestFrameData: FrameGestureData?

    private let settings: SettingsViewModel
    private var cursorFilter = SmoothingFilter(smoothingFactor: 0.35)
    private var scrollVelocityFilter = ValueSmoothingFilter(smoothingFactor: 0.4)

    // Pinch state tracking
    private var leftPinchStartTime: Date?
    private var isDragging: Bool = false
    private var isRightPinching: Bool = false
    private var lastScrollY: Float?
    private var lastDiscreteTriggerTime: Date = .distantPast

    #if canImport(MediaPipeTasksVision)
    private var mpGestureRecognizer: MediaPipeTasksVision.GestureRecognizer?
    #endif

    public init(settings: SettingsViewModel) {
        self.settings = settings
        setupRecognizer()
    }

    public func updateSettings() {
        cursorFilter.smoothingFactor = settings.smoothingFactor
    }

    private func setupRecognizer() {
        guard let modelPath = Bundle.main.path(forResource: "gesture_recognizer", ofType: "task") else {
            DispatchQueue.main.async {
                self.settings.modelFileMissing = true
            }
            return
        }

        #if canImport(MediaPipeTasksVision)
        let options = GestureRecognizerOptions()
        options.baseOptions.modelAssetPath = modelPath
        options.runningMode = .liveStream
        options.minHandDetectionConfidence = 0.5
        options.minHandPresenceConfidence = 0.5
        options.minTrackingConfidence = 0.5
        options.gestureRecognizerLiveStreamDelegate = self

        do {
            self.mpGestureRecognizer = try MediaPipeTasksVision.GestureRecognizer(options: options)
        } catch {
            print("Failed to initialize MediaPipe GestureRecognizer: \(error)")
            DispatchQueue.main.async {
                self.settings.modelFileMissing = true
            }
        }
        #endif
    }

    public func processSampleBuffer(_ sampleBuffer: CMSampleBuffer) {
        guard settings.isActive else { return }

        #if canImport(MediaPipeTasksVision)
        guard let gestureTask = mpGestureRecognizer,
              let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else {
            processSampleBufferFallback(sampleBuffer)
            return
        }

        let timestamp = Int(Date().timeIntervalSince1970 * 1000)
        do {
            let mpImage = try MPImage(pixelBuffer: pixelBuffer)
            try gestureTask.recognizeAsync(image: mpImage, timestampMs: timestamp)
        } catch {
            processSampleBufferFallback(sampleBuffer)
        }
        #else
        processSampleBufferFallback(sampleBuffer)
        #endif
    }

    public func processSampleBufferFallback(_ sampleBuffer: CMSampleBuffer) {
        // Fallback processing if needed
    }

    /// Process landmarks directly (e.g. from MediaPipe delegate or unit tests).
    public func processLandmarks(_ landmarks: [HandLandmark], gestureCategoryName: String? = nil) {
        guard settings.isActive else { return }
        guard landmarks.count >= 21 else {
            handleNoLandmarks()
            return
        }

        let thumbTip = landmarks[4]
        let indexTip = landmarks[8]
        let middleTip = landmarks[12]

        // 1. Mirroring & Screen Coordinate Mapping
        var indexX = indexTip.x
        if settings.mirrorCamera {
            indexX = 1.0 - indexX
        }
        let indexY = indexTip.y

        let screenPoint = mapNormalizedToScreen(x: indexX, y: indexY)
        let smoothedPoint = cursorFilter.filter(point: screenPoint)

        // 2. Pinch Distances
        let leftPinchDist = distance(thumbTip, indexTip)
        let rightPinchDist = distance(thumbTip, middleTip)

        let isLeftPinch = Double(leftPinchDist) < settings.pinchThreshold
        let isRightPinch = Double(rightPinchDist) < settings.pinchThreshold

        // 3. Two Finger Scrolling Check
        let isTwoFingerScroll = isTwoFingerExtended(landmarks: landmarks) && !isLeftPinch && !isRightPinch

        // 4. Cursor Motion & Clicks / Drag Handling
        if isLeftPinch {
            if let startTime = leftPinchStartTime {
                let duration = Date().timeIntervalSince(startTime)
                if duration >= 0.3 {
                    if !isDragging {
                        isDragging = true
                        EventSimulator.shared.leftMouseDown(at: smoothedPoint)
                    } else {
                        EventSimulator.shared.dragMouse(to: smoothedPoint)
                    }
                }
            } else {
                leftPinchStartTime = Date()
            }
        } else {
            if let startTime = leftPinchStartTime {
                let duration = Date().timeIntervalSince(startTime)
                if duration < 0.3 {
                    EventSimulator.shared.leftClick(at: smoothedPoint)
                } else if isDragging {
                    EventSimulator.shared.leftMouseUp(at: smoothedPoint)
                    isDragging = false
                }
                leftPinchStartTime = nil
            }

            // Right pinch state tracking to fire exactly once per pinch gesture
            if isRightPinch {
                if !isRightPinching {
                    isRightPinching = true
                    EventSimulator.shared.rightClick(at: smoothedPoint)
                }
            } else {
                isRightPinching = false
                if !isTwoFingerScroll && leftPinchStartTime == nil {
                    EventSimulator.shared.moveMouse(to: smoothedPoint)
                }
            }
        }

        // 5. Scroll Action Processing
        if isTwoFingerScroll {
            let currentY = indexTip.y
            if let lastY = lastScrollY {
                let deltaY = Double(currentY - lastY)
                let multiplier: Double = settings.naturalScrolling ? -100.0 : 100.0
                let rawScroll = deltaY * multiplier * settings.cursorSpeed
                let smoothedScroll = scrollVelocityFilter.filter(value: rawScroll)
                if abs(smoothedScroll) >= 1.0 {
                    EventSimulator.shared.scroll(verticalDelta: Int32(smoothedScroll))
                }
            }
            lastScrollY = currentY
        } else {
            lastScrollY = nil
            scrollVelocityFilter.reset()
        }

        // 6. Discrete System Gestures Trigger
        if Date().timeIntervalSince(lastDiscreteTriggerTime) > 1.5 {
            if let category = gestureCategoryName?.lowercased() {
                if category.contains("open_palm") || category.contains("palm") {
                    EventSimulator.shared.triggerAction(settings.openPalmAction)
                    lastDiscreteTriggerTime = Date()
                } else if category.contains("closed_fist") || category.contains("fist") {
                    EventSimulator.shared.triggerAction(settings.closedFistAction)
                    lastDiscreteTriggerTime = Date()
                }
            }
        }

        DispatchQueue.main.async {
            self.latestFrameData = FrameGestureData(
                landmarks: landmarks,
                detectedGestureName: gestureCategoryName,
                isPinchingLeft: isLeftPinch,
                isPinchingRight: isRightPinch,
                isTwoFingerScroll: isTwoFingerScroll
            )
        }
    }

    private func handleNoLandmarks() {
        if isDragging {
            EventSimulator.shared.leftMouseUp(at: cursorFilter.currentPoint ?? .zero)
            isDragging = false
        }
        leftPinchStartTime = nil
        isRightPinching = false
        lastScrollY = nil
        cursorFilter.reset()
        scrollVelocityFilter.reset()

        DispatchQueue.main.async {
            self.latestFrameData = nil
        }
    }

    private func mapNormalizedToScreen(x: Float, y: Float) -> CGPoint {
        let screen = NSScreen.main?.frame ?? CGRect(x: 0, y: 0, width: 1920, height: 1080)
        let scaledX = CGFloat(x) * screen.width * CGFloat(settings.cursorSpeed)
        let scaledY = CGFloat(y) * screen.height * CGFloat(settings.cursorSpeed)

        let clampedX = max(0, min(screen.width - 1, scaledX))
        let clampedY = max(0, min(screen.height - 1, scaledY))

        return CGPoint(x: clampedX, y: clampedY)
    }

    private func distance(_ p1: HandLandmark, _ p2: HandLandmark) -> Float {
        let dx = p1.x - p2.x
        let dy = p1.y - p2.y
        let dz = p1.z - p2.z
        return sqrt(dx * dx + dy * dy + dz * dz)
    }

    private func isTwoFingerExtended(landmarks: [HandLandmark]) -> Bool {
        let indexExtended = landmarks[8].y < landmarks[6].y
        let middleExtended = landmarks[12].y < landmarks[10].y
        let ringFolded = landmarks[16].y > landmarks[14].y
        let pinkyFolded = landmarks[20].y > landmarks[18].y

        return indexExtended && middleExtended && ringFolded && pinkyFolded
    }
}

#if canImport(MediaPipeTasksVision)
extension HandGestureProcessor: MediaPipeTasksVision.GestureRecognizerLiveStreamDelegate {
    public func gestureRecognizer(_ gestureRecognizer: MediaPipeTasksVision.GestureRecognizer, didFinishDetection result: GestureRecognizerResult?, timestampInMilliseconds: Int, error: Error?) {
        guard let result = result, let landmarksList = result.landmarks.first else {
            handleNoLandmarks()
            return
        }

        let landmarks = landmarksList.enumerated().map { (idx, lm) in
            HandLandmark(id: idx, x: lm.x, y: lm.y, z: lm.z)
        }

        let gestureName = result.gestures.first?.first?.categoryName
        processLandmarks(landmarks, gestureCategoryName: gestureName)
    }
}
#endif
