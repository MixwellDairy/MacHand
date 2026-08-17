import SwiftUI
import AppKit
import Carbon
import Combine

@main
struct MacHandApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate, CameraManagerDelegate {
    private var statusItem: NSStatusItem?
    private var popover: NSPopover?
    private var cameraOverlayPanel: CameraOverlayPanel?

    private let settings = SettingsViewModel()
    private let cameraManager = CameraManager()
    private var gestureProcessor: HandGestureProcessor?

    private var hotKeyRef: EventHotKeyRef?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        self.gestureProcessor = HandGestureProcessor(settings: settings)
        self.cameraManager.delegate = self

        setupStatusItem()
        setupOverlayPanel()
        registerGlobalHotkey()

        if settings.isCameraPermissionGranted {
            cameraManager.startSession(deviceID: settings.selectedCameraID)
        }

        // Observe overlay settings changes
        settings.$showCameraOverlay
            .receive(on: DispatchQueue.main)
            .sink { [weak self] show in
                if show {
                    self?.cameraOverlayPanel?.orderFront(nil)
                } else {
                    self?.cameraOverlayPanel?.orderOut(nil)
                }
            }
            .store(in: &cancellables)
    }

    private var cancellables = Set<AnyCancellable>()

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem?.button {
            button.image = NSImage(systemSymbolName: "hand.point.up.fill", accessibilityDescription: "MacHand")
            button.action = #selector(togglePopover)
            button.target = self
        }

        popover = NSPopover()
        popover?.contentSize = NSSize(width: 280, height: 420)
        popover?.behavior = .transient
        popover?.contentViewController = NSHostingController(
            rootView: MenuBarView(settings: settings, cameraManager: cameraManager)
        )
    }

    private func setupOverlayPanel() {
        guard let processor = gestureProcessor else { return }
        let view = CameraOverlayView(gestureProcessor: processor, settings: settings)
        cameraOverlayPanel = CameraOverlayPanel(contentView: AnyView(view))
        if settings.showCameraOverlay {
            cameraOverlayPanel?.orderFront(nil)
        }
    }

    @objc private func togglePopover() {
        guard let button = statusItem?.button, let popover = popover else { return }
        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }

    // MARK: - Carbon Global Hotkey (Cmd + Shift + G)
    private func registerGlobalHotkey() {
        var hotKeyID = EventHotKeyID()
        hotKeyID.signature = OSType(0x4D484E44) // 'MHND'
        hotKeyID.id = UInt32(1)

        var eventType = EventTypeSpec()
        eventType.eventClass = OSType(kEventClassKeyboard)
        eventType.eventKind = OSType(kEventHotKeyPressed)

        let selfPtr = Unmanaged.passUnretained(self).toOpaque()

        InstallEventHandler(
            GetEventDispatcherTarget(),
            { (nextHandler, theEvent, userData) -> OSStatus in
                guard let userData = userData else { return noErr }
                let appDelegate = Unmanaged<AppDelegate>.fromOpaque(userData).takeUnretainedValue()
                DispatchQueue.main.async {
                    appDelegate.settings.isActive.toggle()
                }
                return noErr
            },
            1,
            &eventType,
            selfPtr,
            nil
        )

        // Virtual key code 5 for 'G', cmdKey + shiftKey modifiers
        let gKeyCode: UInt32 = 5
        let modifiers: UInt32 = UInt32(cmdKey | shiftKey)

        RegisterEventHotKey(gKeyCode, modifiers, hotKeyID, GetEventDispatcherTarget(), 0, &hotKeyRef)
    }

    // MARK: - CameraManagerDelegate
    func cameraManager(_ manager: CameraManager, didOutput sampleBuffer: CMSampleBuffer) {
        gestureProcessor?.processSampleBuffer(sampleBuffer)
    }
}
