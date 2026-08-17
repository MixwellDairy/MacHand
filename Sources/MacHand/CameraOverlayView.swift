import SwiftUI
import AppKit

struct CameraOverlayView: View {
    @ObservedObject var gestureProcessor: HandGestureProcessor
    @ObservedObject var settings: SettingsViewModel

    var body: some View {
        ZStack {
            Color.black.opacity(0.85)

            if let frameData = gestureProcessor.latestFrameData, !frameData.landmarks.isEmpty {
                GeometryReader { geometry in
                    let width = geometry.size.width
                    let height = geometry.size.height

                    // Draw Hand Skeleton Lines
                    Path { path in
                        let connections = [
                            // Thumb
                            (0,1), (1,2), (2,3), (3,4),
                            // Index
                            (0,5), (5,6), (6,7), (7,8),
                            // Middle
                            (0,9), (9,10), (10,11), (11,12),
                            // Ring
                            (0,13), (13,14), (14,15), (15,16),
                            // Pinky
                            (0,17), (17,18), (18,19), (19,20),
                            // Palm connections
                            (5,9), (9,13), (13,17)
                        ]

                        for (i, j) in connections {
                            if i < frameData.landmarks.count && j < frameData.landmarks.count {
                                let lm1 = frameData.landmarks[i]
                                let lm2 = frameData.landmarks[j]

                                let x1 = settings.mirrorCamera ? (1.0 - lm1.x) : lm1.x
                                let x2 = settings.mirrorCamera ? (1.0 - lm2.x) : lm2.x

                                let p1 = CGPoint(x: CGFloat(x1) * width, y: CGFloat(lm1.y) * height)
                                let p2 = CGPoint(x: CGFloat(x2) * width, y: CGFloat(lm2.y) * height)

                                path.move(to: p1)
                                path.addLine(to: p2)
                            }
                        }
                    }
                    .stroke(Color.green, lineWidth: 2)

                    // Draw Landmark Nodes
                    ForEach(frameData.landmarks) { lm in
                        let x = settings.mirrorCamera ? (1.0 - lm.x) : lm.x
                        let pt = CGPoint(x: CGFloat(x) * width, y: CGFloat(lm.y) * height)

                        Circle()
                            .fill(lm.id == 8 ? Color.red : (lm.id == 4 ? Color.yellow : Color.cyan))
                            .frame(width: lm.id == 8 ? 10 : 6, height: lm.id == 8 ? 10 : 6)
                            .position(pt)
                    }
                }

                // Status Overlay Indicator
                VStack {
                    HStack {
                        if frameData.isPinchingLeft {
                            Text("LEFT CLICK / DRAG")
                                .font(.caption2).bold()
                                .padding(4)
                                .background(Color.red)
                                .foregroundColor(.white)
                                .cornerRadius(4)
                        } else if frameData.isPinchingRight {
                            Text("RIGHT CLICK")
                                .font(.caption2).bold()
                                .padding(4)
                                .background(Color.yellow)
                                .foregroundColor(.black)
                                .cornerRadius(4)
                        } else if frameData.isTwoFingerScroll {
                            Text("SCROLLING")
                                .font(.caption2).bold()
                                .padding(4)
                                .background(Color.blue)
                                .foregroundColor(.white)
                                .cornerRadius(4)
                        }
                        Spacer()
                    }
                    Spacer()
                }
                .padding(8)
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "hand.raised.slash.fill")
                        .font(.largeTitle)
                        .foregroundColor(.gray)
                    Text("No Hand Detected")
                        .font(.caption)
                        .foregroundColor(.gray)
                }
            }
        }
        .frame(minWidth: 240, minHeight: 180)
        .cornerRadius(12)
    }
}

/// Floating NSPanel wrapper for Camera Overlay.
public class CameraOverlayPanel: NSPanel {
    public init(contentView: AnyView) {
        super.init(
            contentRect: NSRect(x: 100, y: 100, width: 260, height: 195),
            styleMask: [.borderless, .nonactivatingPanel, .resizable, .utilityWindow, .hudWindow],
            backing: .buffered,
            defer: false
        )

        self.level = .floating
        self.isFloatingPanel = true
        self.becomesKeyOnlyIfNeeded = true
        self.contentView = NSHostingView(rootView: contentView)
        self.backgroundColor = .clear
        self.isOpaque = false
        self.hasShadow = true
    }
}
