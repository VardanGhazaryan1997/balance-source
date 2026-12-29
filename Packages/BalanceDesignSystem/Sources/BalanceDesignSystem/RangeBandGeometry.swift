/// Positions for a ``RangeBand``, each from 0 (leading) to 1 (trailing).
public struct RangeBandGeometry: Hashable, Codable, Sendable {
    public let rangeStart: Double
    public let rangeEnd: Double
    public let marker: Double

    /// - Parameter extent: Every value the band should be able to show, such as the recent
    ///   history. The scale also covers `usual` and `value`, with a small margin.
    public init(value: Double, usual: ClosedRange<Double>, extent: ClosedRange<Double>) {
        let lowest = min(value, usual.lowerBound, extent.lowerBound)
        let highest = max(value, usual.upperBound, extent.upperBound)
        guard highest > lowest else {
            (rangeStart, rangeEnd, marker) = (0.25, 0.75, 0.5)
            return
        }
        let margin = 0.06
        func position(_ value: Double) -> Double {
            margin + (1 - 2 * margin) * (value - lowest) / (highest - lowest)
        }
        rangeStart = position(usual.lowerBound)
        rangeEnd = position(usual.upperBound)
        marker = position(value)
    }
}
