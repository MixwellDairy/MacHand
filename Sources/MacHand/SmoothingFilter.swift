import Foundation
import CoreGraphics

/// Exponential Moving Average (EMA) filter for 2D points to reduce cursor jitter.
public struct SmoothingFilter {
    public private(set) var currentPoint: CGPoint?

    /// Smoothing factor alpha, where 0.0 < alpha <= 1.0.
    /// Higher values mean more responsive (less smooth), lower values mean smoother (more latency).
    public var smoothingFactor: Double {
        didSet {
            clampedSmoothingFactor = max(0.01, min(1.0, smoothingFactor))
        }
    }

    private var clampedSmoothingFactor: Double

    public init(smoothingFactor: Double = 0.3) {
        self.smoothingFactor = smoothingFactor
        self.clampedSmoothingFactor = max(0.01, min(1.0, smoothingFactor))
    }

    /// Resets the internal state of the filter.
    public mutating func reset() {
        currentPoint = nil
    }

    /// Processes a new point through the EMA filter and returns the smoothed point.
    @discardableResult
    public mutating func filter(point: CGPoint) -> CGPoint {
        guard let current = currentPoint else {
            currentPoint = point
            return point
        }

        let alpha = CGFloat(clampedSmoothingFactor)
        let newX = alpha * point.x + (1.0 - alpha) * current.x
        let newY = alpha * point.y + (1.0 - alpha) * current.y

        let smoothed = CGPoint(x: newX, y: newY)
        currentPoint = smoothed
        return smoothed
    }
}

/// Exponential Moving Average filter for 1D float/double values (e.g. scroll velocity or gesture distances).
public struct ValueSmoothingFilter {
    public private(set) var currentValue: Double?
    public var smoothingFactor: Double

    public init(smoothingFactor: Double = 0.3) {
        self.smoothingFactor = max(0.01, min(1.0, smoothingFactor))
    }

    public mutating func reset() {
        currentValue = nil
    }

    @discardableResult
    public mutating func filter(value: Double) -> Double {
        guard let current = currentValue else {
            currentValue = value
            return value
        }

        let alpha = smoothingFactor
        let newVal = alpha * value + (1.0 - alpha) * current
        currentValue = newVal
        return newVal
    }
}
