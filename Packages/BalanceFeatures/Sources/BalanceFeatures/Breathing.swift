import Foundation

/// A steady rhythm of breathing in and out.
///
/// The default is a slow, comfortable pace. Balance makes no claim about what it does for health.
public struct BreathingPattern: Equatable, Sendable {
    public enum Phase: Equatable, Sendable {
        case inhale
        case exhale
    }

    public let inhale: TimeInterval
    public let exhale: TimeInterval

    public init(inhale: TimeInterval = 4, exhale: TimeInterval = 6) {
        precondition(inhale > 0 && exhale > 0)
        self.inhale = inhale
        self.exhale = exhale
    }

    public func phase(at elapsed: TimeInterval) -> Phase {
        position(at: elapsed) < inhale ? .inhale : .exhale
    }

    /// How full the lungs are, from 0 to 1, eased so that the movement turns gently.
    public func fullness(at elapsed: TimeInterval) -> Double {
        let position = position(at: elapsed)
        let linear = position < inhale ? position / inhale : 1 - (position - inhale) / exhale
        return (1 - cos(.pi * linear)) / 2
    }

    private func position(at elapsed: TimeInterval) -> TimeInterval {
        max(0, elapsed).truncatingRemainder(dividingBy: inhale + exhale)
    }
}
