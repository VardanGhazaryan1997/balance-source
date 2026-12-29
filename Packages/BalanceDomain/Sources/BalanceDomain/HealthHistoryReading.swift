import Foundation

extension HealthDataProviding {
    /// Reads everything the analytics use, one kind at a time in parallel.
    public func history(in interval: DateInterval) async throws -> HealthHistory {
        async let variability = quantities(.heartRateVariabilitySDNN, in: interval)
        async let resting = quantities(.restingHeartRate, in: interval)
        async let respiratory = quantities(.respiratoryRate, in: interval)
        async let sleep = sleepSegments(in: interval)
        return try await HealthHistory(quantities: variability + resting + respiratory, sleep: sleep)
    }
}

extension Set<HealthDataKind> {
    /// The kinds `history(in:)` reads. Balance asks for these and nothing else.
    public static var usedByBalance: Set<HealthDataKind> {
        [
            .quantity(.heartRateVariabilitySDNN), .quantity(.restingHeartRate),
            .quantity(.respiratoryRate), .sleep,
        ]
    }
}
