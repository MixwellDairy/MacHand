import Foundation
import Combine
import AVFoundation
import AppKit

/// Settings and state management view model for MacHand.
public class SettingsViewModel: ObservableObject {
    @Published public var isActive: Bool {
        didSet { UserDefaults.standard.set(isActive, forKey: "isActive") }
    }

    @Published public var cursorSpeed: Double {
        didSet { UserDefaults.standard.set(cursorSpeed, forKey: "cursorSpeed") }
    }

    @Published public var smoothingFactor: Double {
        didSet { UserDefaults.standard.set(smoothingFactor, forKey: "smoothingFactor") }
    }

    @Published public var pinchThreshold: Double {
        didSet { UserDefaults.standard.set(pinchThreshold, forKey: "pinchThreshold") }
    }

    @Published public var naturalScrolling: Bool {
        didSet { UserDefaults.standard.set(naturalScrolling, forKey: "naturalScrolling") }
    }

    @Published public var mirrorCamera: Bool {
        didSet { UserDefaults.standard.set(mirrorCamera, forKey: "mirrorCamera") }
    }

    @Published public var openPalmAction: PresetSystemAction {
        didSet { UserDefaults.standard.set(openPalmAction.rawValue, forKey: "openPalmAction") }
    }

    @Published public var closedFistAction: PresetSystemAction {
        didSet { UserDefaults.standard.set(closedFistAction.rawValue, forKey: "closedFistAction") }
    }

    @Published public var selectedCameraID: String {
        didSet { UserDefaults.standard.set(selectedCameraID, forKey: "selectedCameraID") }
    }

    @Published public var showCameraOverlay: Bool {
        didSet { UserDefaults.standard.set(showCameraOverlay, forKey: "showCameraOverlay") }
    }

    @Published public var isCameraPermissionGranted: Bool = false
    @Published public var isAccessibilityPermissionGranted: Bool = false
    @Published public var modelFileMissing: Bool = false

    public init() {
        self.isActive = UserDefaults.standard.object(forKey: "isActive") != nil ? UserDefaults.standard.bool(forKey: "isActive") : true
        self.cursorSpeed = UserDefaults.standard.object(forKey: "cursorSpeed") != nil ? UserDefaults.standard.double(forKey: "cursorSpeed") : 1.5
        self.smoothingFactor = UserDefaults.standard.object(forKey: "smoothingFactor") != nil ? UserDefaults.standard.double(forKey: "smoothingFactor") : 0.35
        self.pinchThreshold = UserDefaults.standard.object(forKey: "pinchThreshold") != nil ? UserDefaults.standard.double(forKey: "pinchThreshold") : 0.05
        self.naturalScrolling = UserDefaults.standard.object(forKey: "naturalScrolling") != nil ? UserDefaults.standard.bool(forKey: "naturalScrolling") : true
        self.mirrorCamera = UserDefaults.standard.object(forKey: "mirrorCamera") != nil ? UserDefaults.standard.bool(forKey: "mirrorCamera") : true

        let palmRaw = UserDefaults.standard.string(forKey: "openPalmAction") ?? PresetSystemAction.missionControl.rawValue
        self.openPalmAction = PresetSystemAction(rawValue: palmRaw) ?? .missionControl

        let fistRaw = UserDefaults.standard.string(forKey: "closedFistAction") ?? PresetSystemAction.mediaPlayPause.rawValue
        self.closedFistAction = PresetSystemAction(rawValue: fistRaw) ?? .mediaPlayPause

        self.selectedCameraID = UserDefaults.standard.string(forKey: "selectedCameraID") ?? ""
        self.showCameraOverlay = UserDefaults.standard.bool(forKey: "showCameraOverlay")

        checkPermissions()
    }

    public func checkPermissions() {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        self.isCameraPermissionGranted = (status == .authorized)
        self.isAccessibilityPermissionGranted = AXIsProcessTrusted()
    }

    public func requestCameraPermission() {
        AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
            DispatchQueue.main.async {
                self?.isCameraPermissionGranted = granted
            }
        }
    }

    public func requestAccessibilityPermission() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        AXIsProcessTrustedWithOptions(options)
    }
}
