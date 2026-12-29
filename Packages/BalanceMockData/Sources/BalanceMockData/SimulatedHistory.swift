import BalanceDomain
import Foundation

/// Generates simulated health data.
///
/// Every sample is marked `.simulated` and names a simulated source. The numbers are chosen
/// to look plausible on screen. They are not a physiological model and prove nothing about
/// the analytics.
public struct SimulatedHistory: Sendable {
    public static let source = MeasurementSource(
        name: "Simulated data", bundleIdentifier: "app.balance.simulated")

    private let scenario: MockScenario
    private let now: Date
    private let timeZone: TimeZone
    private let seed: UInt64

    public init(scenario: MockScenario, now: Date, timeZone: TimeZone, seed: UInt64 = 7) {
        self.scenario = scenario
        self.now = now
        self.timeZone = timeZone
        self.seed = seed
    }

    public func generate() -> HealthHistory {
        var history = HealthHistory()
        let today = LocalDay(containing: now, in: timeZone)
        for daysAgo in recordedDays {
            // Seeding per day keeps past days unchanged when the scenario changes length.
            var random = SeededGenerator(seed: seed &+ UInt64(daysAgo) &* 1_000_003)
            appendDay(
                today.adding(days: -daysAgo), daysAgo: daysAgo, to: &history, using: &random)
        }
        history.quantities.removeAll { $0.interval.end > now }
        history.sleep.removeAll { $0.interval.end > now }
        return history
    }

    private var recordedDays: [Int] {
        switch scenario {
        case .steadyMonth, .unusualNight, .demandingWeek: Array(0...35)
        case .newUser: Array(0...5)
        case .missingNights: (0...35).filter { ![3, 4, 9, 15, 16, 17, 24].contains($0) }
        case .staleData: Array(3...35)
        case .noData: []
        }
    }

    private func appendDay(
        _ day: LocalDay, daysAgo: Int, to history: inout HealthHistory,
        using random: inout SeededGenerator
    ) {
        let isToday = daysAgo == 0
        let isDemanding = scenario == .demandingWeek && daysAgo < 7
        let isUnusual = isToday && scenario == .unusualNight
        // Keep today's typical values central so each scenario shows what its name says.
        let spread = isToday ? 0.15 : 1.0
        func vary(_ centre: Double, by amount: Double) -> Double {
            centre + amount * spread * Double.random(in: -1...1, using: &random)
        }

        let bedtime = date(on: day.adding(days: -1), hour: 23, minutes: vary(10, by: 35))
        let wake = appendSleep(from: bedtime, cycles: isUnusual ? 3 : 5, to: &history) { vary($0, by: $1) }

        let hrvCentre = isUnusual ? 31.0 : isDemanding ? 44.0 : 52.0
        for hour in stride(from: 1.0, to: wake.timeIntervalSince(bedtime) / 3_600, by: 1.6) {
            let start = bedtime.addingTimeInterval(hour * 3_600)
            append(.heartRateVariabilitySDNN, vary(hrvCentre, by: 11), at: start, lasting: 60, to: &history)
            append(.respiratoryRate, vary(14.4, by: 0.9), at: start, lasting: 60, to: &history)
        }
        append(
            .restingHeartRate, vary(isUnusual ? 66 : isDemanding ? 61 : 57, by: 3).rounded(),
            at: wake.addingTimeInterval(600), lasting: 0, to: &history)
        // Daytime HRV is present so that tests can prove it is kept out of overnight values.
        append(
            .heartRateVariabilitySDNN, vary(38, by: 12), at: date(on: day, hour: 14, minutes: 20),
            lasting: 60, to: &history)
        for hour in 8...21 {
            let start = date(on: day, hour: hour, minutes: 5)
            append(.heartRate, vary(74, by: 14).rounded(), at: start, lasting: 0, to: &history)
            append(.stepCount, vary(560, by: 480).rounded(), at: start, lasting: 1_800, to: &history)
        }
    }

    /// Adds sleep cycles and returns the wake time.
    private func appendSleep(
        from bedtime: Date, cycles: Int, to history: inout HealthHistory,
        vary: (Double, Double) -> Double
    ) -> Date {
        var cursor = bedtime
        for cycle in 0..<cycles {
            let stages: [(SleepStage, Double)] = [
                (.core, vary(46, 8)),
                (.deep, vary(cycle < 2 ? 26 : 9, 4)),
                (.rem, vary(cycle < 2 ? 12 : 26, 5)),
                (.awake, cycle == cycles - 1 ? 0 : 3),
            ]
            for (stage, minutes) in stages where minutes > 0 {
                let interval = DateInterval(start: cursor, duration: (minutes * 60).rounded())
                history.sleep.append(
                    SleepSegment(
                        id: identifier("sleep-\(stage.rawValue)", at: cursor), stage: stage,
                        interval: interval, timeZoneIdentifier: timeZone.identifier,
                        source: Self.source, provenance: .simulated))
                cursor = interval.end
            }
        }
        return cursor
    }

    private func append(
        _ metric: HealthMetric, _ value: Double, at start: Date, lasting duration: TimeInterval,
        to history: inout HealthHistory
    ) {
        history.quantities.append(
            QuantityMeasurement(
                id: identifier(metric.rawValue, at: start), metric: metric, value: value,
                interval: DateInterval(start: start, duration: duration),
                timeZoneIdentifier: timeZone.identifier, source: Self.source, provenance: .simulated))
    }

    private func date(on day: LocalDay, hour: Int, minutes: Double) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let parts = DateComponents(year: day.year, month: day.month, day: day.day, hour: hour)
        let base = calendar.date(from: parts) ?? day.utcMidnight
        return base.addingTimeInterval((minutes * 60).rounded())
    }

    /// The same sample gets the same ID on every run, as it would from a real store.
    private func identifier(_ label: String, at date: Date) -> UUID {
        var hash: UInt64 = 0xCBF2_9CE4_8422_2325
        for byte in "\(label)|\(Int(date.timeIntervalSince1970))".utf8 {
            hash = (hash ^ UInt64(byte)) &* 0x100_0000_01B3
        }
        var random = SeededGenerator(seed: hash)
        let bytes = (0..<16).map { _ in UInt8.random(in: .min ... .max, using: &random) }
        return bytes.withUnsafeBytes { UUID(uuid: $0.loadUnaligned(as: uuid_t.self)) }
    }
}
