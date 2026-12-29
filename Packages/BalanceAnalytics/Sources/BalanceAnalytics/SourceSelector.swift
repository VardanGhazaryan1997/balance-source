import BalanceDomain
import Foundation

/// Keeps one source per metric.
///
/// Devices measure differently, and some apps store another kind of HRV under the same name.
/// Mixing them would make a change of device look like a change in the person.
struct SourceSelector: Sendable {
    /// A source that has been silent for this long before the newest sample is no longer in use.
    static let maximumSilence: TimeInterval = 48 * 3_600

    func select(_ measurements: [QuantityMeasurement]) -> [QuantityMeasurement] {
        Dictionary(grouping: measurements, by: \.metric).values.flatMap(mainSource)
            .sorted { $0.interval.start < $1.interval.start }
    }

    /// Among the sources still in use, the one with data on the most days.
    private func mainSource(of measurements: [QuantityMeasurement]) -> [QuantityMeasurement] {
        let families = Dictionary(grouping: measurements) { Self.family(of: $0.source) }
        guard families.count > 1, let newest = measurements.map(\.interval.end).max() else { return measurements }
        let inUse = families.filter { _, samples in
            samples.contains { newest.timeIntervalSince($0.interval.end) <= Self.maximumSilence }
        }
        func days(_ samples: [QuantityMeasurement]) -> Int {
            Set(samples.map { Int($0.interval.end.timeIntervalSinceReferenceDate / 86_400) }).count
        }
        return inUse.max { (days($0.value), $1.key) < (days($1.value), $0.key) }?.value ?? measurements
    }

    /// Every Apple device has its own identifier, but a new watch continues the old one's record.
    private static func family(of source: MeasurementSource) -> String {
        let apple = "com.apple.health"
        return source.bundleIdentifier.hasPrefix(apple) ? apple : source.bundleIdentifier
    }
}
