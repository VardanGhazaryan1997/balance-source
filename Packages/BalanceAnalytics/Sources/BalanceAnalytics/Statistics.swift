import Foundation

enum Statistics {
    /// Quantile with linear interpolation between order statistics (Hyndman-Fan type 7,
    /// the default in R and NumPy). Returns `nil` for an empty input.
    static func quantile(_ probability: Double, of values: [Double]) -> Double? {
        guard !values.isEmpty else { return nil }
        let sorted = values.sorted()
        let position = probability * Double(sorted.count - 1)
        let lower = Int(position.rounded(.down))
        let upper = min(lower + 1, sorted.count - 1)
        return sorted[lower] + (position - Double(lower)) * (sorted[upper] - sorted[lower])
    }
}
