import BalanceDomain
import Foundation

/// Decides which of the six assessment states applies to one daily metric.
struct ComparisonEngine: Sendable {
    static let version = AlgorithmVersion(name: "usual-range-comparison", revision: 1)

    let configuration: AnalyticsConfiguration

    func assess(
        _ metric: DailyMetric,
        history: [DailyValue],
        rejected: [QuantityMeasurement],
        now: Date,
        id: UUID
    ) -> Assessment {
        // A clock change or a sync from another device can leave samples dated in the future.
        let reading = history.filter { $0.lastMeasured <= now }.max { $0.day < $1.day }
        let recentRejections = rejected.filter {
            $0.metric == metric.sourceMetric && isCurrent($0.interval.end, at: now)
        }
        return Assessment(
            id: id,
            kind: .comparison(metric),
            outcome: outcome(
                for: metric, reading: reading, history: history,
                hasRecentRejections: !recentRejections.isEmpty, now: now),
            assessedAt: now,
            reading: reading,
            contributingMetrics: [metric],
            dataQuality: DataQuality(
                measurementCount: reading?.measurementDates.count ?? 0,
                rejectedCount: recentRejections.count),
            algorithmVersion: Self.version)
    }

    private func outcome(
        for metric: DailyMetric, reading: DailyValue?, history: [DailyValue],
        hasRecentRejections: Bool, now: Date
    ) -> AssessmentOutcome {
        guard let reading, isCurrent(reading.lastMeasured, at: now) else {
            if hasRecentRejections { return .unreliableData }
            return reading.map { .staleData(lastMeasured: $0.lastMeasured) } ?? .insufficientData
        }
        let engine = BaselineEngine(configuration: configuration)
        switch engine.baseline(for: metric, from: history, before: reading.day) {
        case .calibrating(let progress):
            return .calibrating(progress)
        case .ready(let baseline):
            return .available(
                BaselineComparison(
                    position: Self.position(of: reading.value, in: baseline.usualRange),
                    baseline: baseline))
        }
    }

    private func isCurrent(_ date: Date, at now: Date) -> Bool {
        let age = now.timeIntervalSince(date)
        return age >= 0 && age <= configuration.maximumReadingAge
    }

    private static func position(of value: Double, in range: ClosedRange<Double>) -> RangePosition {
        if value < range.lowerBound { return .belowUsual }
        if value > range.upperBound { return .aboveUsual }
        return .withinUsual
    }
}

extension DailyMetric {
    /// The sampled metric this value is derived from. Sleep comes from segments instead.
    var sourceMetric: HealthMetric? {
        switch self {
        case .overnightHRV: .heartRateVariabilitySDNN
        case .restingHeartRate: .restingHeartRate
        case .overnightRespiratoryRate: .respiratoryRate
        case .sleepDuration: nil
        }
    }
}
