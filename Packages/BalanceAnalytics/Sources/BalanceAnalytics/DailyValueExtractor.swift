import BalanceDomain
import Foundation

/// Reduces normalized samples to one value per metric per day.
public struct DailyValueExtractor: Sendable {
    public init() {}

    public func dailyValues(
        from measurements: [QuantityMeasurement],
        nights: [SleepNight],
        timeZone: TimeZone
    ) -> [DailyMetric: [DailyValue]] {
        let byMetric = Dictionary(grouping: measurements, by: \.metric)
        return [
            .overnightHRV: overnightMedians(
                byMetric[.heartRateVariabilitySDNN] ?? [], as: .overnightHRV, nights: nights),
            .overnightRespiratoryRate: overnightMedians(
                byMetric[.respiratoryRate] ?? [], as: .overnightRespiratoryRate, nights: nights),
            .restingHeartRate: restingHeartRates(byMetric[.restingHeartRate] ?? [], timeZone: timeZone),
            .sleepDuration: nights.map { night in
                DailyValue(
                    metric: .sleepDuration, day: night.day, value: night.timeAsleep,
                    measurementDates: [night.interval.end], provenance: night.provenance)
            },
        ]
    }

    /// Overnight values are only ever compared with other overnight values. That keeps
    /// posture, activity and time of day roughly alike across days.
    private func overnightMedians(
        _ samples: [QuantityMeasurement], as metric: DailyMetric, nights: [SleepNight]
    ) -> [DailyValue] {
        nights.compactMap { night in
            let inNight = samples.filter {
                $0.interval.start >= night.interval.start && $0.interval.end <= night.interval.end
            }
            guard let median = Statistics.quantile(0.5, of: inNight.map(\.value)) else { return nil }
            return DailyValue(
                metric: metric, day: night.day, value: median,
                measurementDates: inNight.map(\.interval.end), provenance: Self.provenance(of: inNight))
        }
    }

    /// Apple Watch replaces its resting heart rate estimate as the day goes on, so the
    /// latest sample of a day supersedes earlier ones.
    private func restingHeartRates(
        _ samples: [QuantityMeasurement], timeZone: TimeZone
    ) -> [DailyValue] {
        let byDay = Dictionary(grouping: samples) { sample in
            let recorded = sample.timeZoneIdentifier.flatMap(TimeZone.init(identifier:)) ?? timeZone
            return LocalDay(containing: sample.interval.start, in: recorded)
        }
        return byDay.compactMap { day, samples in
            samples.max { $0.interval.end < $1.interval.end }.map { latest in
                DailyValue(
                    metric: .restingHeartRate, day: day, value: latest.value,
                    measurementDates: [latest.interval.end], provenance: latest.provenance)
            }
        }
        .sorted { $0.day < $1.day }
    }

    private static func provenance(of samples: [QuantityMeasurement]) -> DataProvenance {
        samples.contains { $0.provenance == .simulated } ? .simulated : .measured
    }
}
