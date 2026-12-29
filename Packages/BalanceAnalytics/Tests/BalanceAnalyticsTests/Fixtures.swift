import BalanceDomain
import Foundation

let watch = MeasurementSource(name: "Test Watch", bundleIdentifier: "test.watch")
let ring = MeasurementSource(name: "Test Ring", bundleIdentifier: "test.ring")
let today = LocalDay(year: 2026, month: 6, day: 1)

/// A moment on `day`, in UTC.
func at(_ day: LocalDay, _ hour: Double) -> Date {
    day.utcMidnight.addingTimeInterval(hour * 3_600)
}

func sample(
    _ metric: HealthMetric, _ value: Double, at start: Date, lasting duration: TimeInterval = 0,
    zone: String? = nil, source: MeasurementSource = watch, id: UUID = UUID()
) -> QuantityMeasurement {
    QuantityMeasurement(
        id: id, metric: metric, value: value, interval: DateInterval(start: start, duration: duration),
        timeZoneIdentifier: zone, source: source, provenance: .simulated)
}

func sleep(
    _ stage: SleepStage, from start: Date, hours: Double, zone: String? = nil,
    source: MeasurementSource = watch
) -> SleepSegment {
    SleepSegment(
        id: UUID(), stage: stage, interval: DateInterval(start: start, duration: hours * 3_600),
        timeZoneIdentifier: zone, source: source, provenance: .simulated)
}

/// Repeatable randomness, so that a failing case can be run again.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var mixed = state
        mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
        mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
        return mixed ^ (mixed >> 31)
    }
}

/// Resting heart rate samples at 07:00, keyed by days before `today`.
func restingHeartRates(_ valuesByAge: [Int: Double]) -> [QuantityMeasurement] {
    valuesByAge.map { sample(.restingHeartRate, $1, at: at(today.adding(days: -$0), 7)) }
}
