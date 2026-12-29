import BalanceDomain
import Foundation

/// Names and number formats shared by all screens.
struct Vocabulary: Sendable {
    static let order: [DailyMetric] = [
        .overnightHRV, .restingHeartRate, .sleepDuration, .overnightRespiratoryRate,
    ]

    let locale: Locale

    func name(of metric: DailyMetric) -> String {
        switch metric {
        case .overnightHRV: "Overnight HRV"
        case .restingHeartRate: "Resting heart rate"
        case .overnightRespiratoryRate: "Breathing rate"
        case .sleepDuration: "Time asleep"
        }
    }

    func symbol(for metric: DailyMetric) -> String {
        switch metric {
        case .overnightHRV: "waveform.path.ecg"
        case .restingHeartRate: "heart"
        case .overnightRespiratoryRate: "lungs"
        case .sleepDuration: "bed.double"
        }
    }

    func format(_ value: Double, as metric: DailyMetric) -> String {
        switch metric {
        case .overnightHRV:
            return "\(number(value, digits: 0)) ms"
        case .restingHeartRate:
            return "\(number(value, digits: 0)) bpm"
        case .overnightRespiratoryRate:
            return "\(number(value, digits: 1)) br/min"
        case .sleepDuration:
            let minutes = Int((value / 60).rounded())
            return "\(minutes / 60) h \(minutes % 60) min"
        }
    }

    /// Charts show sleep in hours. Everything else keeps its unit.
    static func chartScale(for metric: DailyMetric) -> Double {
        metric == .sleepDuration ? 1 / 3_600 : 1
    }

    private func number(_ value: Double, digits: Int) -> String {
        value.formatted(.number.precision(.fractionLength(digits)).locale(locale))
    }
}
