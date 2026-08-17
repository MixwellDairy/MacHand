import SwiftUI
import AppKit

struct MenuBarView: View {
    @ObservedObject var settings: SettingsViewModel
    @ObservedObject var cameraManager: CameraManager

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Header & Master Toggle
            HStack {
                Label("MacHand", systemImage: "hand.point.up.fill")
                    .font(.headline)
                Spacer()
                Toggle("", isOn: $settings.isActive)
                    .toggleStyle(SwitchToggleStyle(tint: .accentColor))
            }
            .padding(.bottom, 4)

            Divider()

            // Missing Model Alert Banner
            if settings.modelFileMissing {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(.orange)
                        Text("Model File Missing")
                            .font(.caption).bold()
                    }
                    Text("Run `scripts/download_model.sh` to download `gesture_recognizer.task`.")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                .padding(8)
                .background(Color.orange.opacity(0.15))
                .cornerRadius(6)
            }

            // Permissions Check
            if !settings.isCameraPermissionGranted || !settings.isAccessibilityPermissionGranted {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Permissions Required:")
                        .font(.caption).bold()

                    if !settings.isCameraPermissionGranted {
                        HStack {
                            Text("• Camera Access")
                                .font(.caption)
                            Spacer()
                            Button("Grant") {
                                settings.requestCameraPermission()
                            }
                            .buttonStyle(.borderless)
                            .font(.caption)
                        }
                    }

                    if !settings.isAccessibilityPermissionGranted {
                        HStack {
                            Text("• Accessibility Controls")
                                .font(.caption)
                            Spacer()
                            Button("Grant") {
                                settings.requestAccessibilityPermission()
                            }
                            .buttonStyle(.borderless)
                            .font(.caption)
                        }
                    }
                }
                .padding(8)
                .background(Color.red.opacity(0.12))
                .cornerRadius(6)

                Divider()
            }

            // Camera Device Picker
            VStack(alignment: .leading, spacing: 4) {
                Text("Camera Source")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Picker("", selection: $settings.selectedCameraID) {
                    Text("Default Camera").tag("")
                    ForEach(cameraManager.availableDevices, id: \.uniqueID) { device in
                        Text(device.localizedName).tag(device.uniqueID)
                    }
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .onChange(of: settings.selectedCameraID) { newID in
                    cameraManager.startSession(deviceID: newID)
                }
            }

            Divider()

            // Sensitivity & Smoothing Sliders
            Group {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Cursor Speed")
                        Spacer()
                        Text(String(format: "%.1fx", settings.cursorSpeed))
                            .foregroundColor(.secondary)
                    }
                    .font(.caption)
                    Slider(value: $settings.cursorSpeed, in: 0.5...3.0, step: 0.1)
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Smoothing Factor")
                        Spacer()
                        Text(String(format: "%.2f", settings.smoothingFactor))
                            .foregroundColor(.secondary)
                    }
                    .font(.caption)
                    Slider(value: $settings.smoothingFactor, in: 0.05...0.9, step: 0.05)
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Pinch Threshold")
                        Spacer()
                        Text(String(format: "%.2f", settings.pinchThreshold))
                            .foregroundColor(.secondary)
                    }
                    .font(.caption)
                    Slider(value: $settings.pinchThreshold, in: 0.02...0.12, step: 0.01)
                }
            }

            Divider()

            // Toggles
            Toggle("Natural Scrolling", isOn: $settings.naturalScrolling)
                .font(.caption)

            Toggle("Mirror Camera Feed", isOn: $settings.mirrorCamera)
                .font(.caption)

            Toggle("Show Camera Overlay", isOn: $settings.showCameraOverlay)
                .font(.caption)

            Divider()

            // Gesture Actions Remapping
            VStack(alignment: .leading, spacing: 6) {
                Text("Discrete Gesture Remapping")
                    .font(.caption).bold()

                HStack {
                    Text("Open Palm:")
                        .font(.caption)
                    Spacer()
                    Picker("", selection: $settings.openPalmAction) {
                        ForEach(PresetSystemAction.allCases) { action in
                            Text(action.rawValue).tag(action)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                }

                HStack {
                    Text("Closed Fist:")
                        .font(.caption)
                    Spacer()
                    Picker("", selection: $settings.closedFistAction) {
                        ForEach(PresetSystemAction.allCases) { action in
                            Text(action.rawValue).tag(action)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                }
            }

            Divider()

            // Footer & Shortcut Hint
            HStack {
                Text("Toggle Shortcut: ⌥⌘G / ⇧⌘G")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                Spacer()
                Button("Quit") {
                    NSApplication.shared.terminate(nil)
                }
                .buttonStyle(.borderless)
                .font(.caption)
            }
        }
        .padding(14)
        .frame(width: 280)
    }
}
