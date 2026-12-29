import Foundation
import Testing

@testable import BalanceDomain

@Suite struct LocalDayTests {
    @Test func dependsOnTimeZone() throws {
        let moment = Date(timeIntervalSince1970: 1_767_225_600)  // 2026-01-01 00:00 UTC
        let losAngeles = try #require(TimeZone(identifier: "America/Los_Angeles"))
        #expect(LocalDay(containing: moment, in: .gmt) == LocalDay(year: 2026, month: 1, day: 1))
        #expect(LocalDay(containing: moment, in: losAngeles) == LocalDay(year: 2025, month: 12, day: 31))
    }

    @Test func arithmeticCrossesMonthsAndLeapDays() {
        let day = LocalDay(year: 2028, month: 2, day: 28)
        #expect(day.adding(days: 1) == LocalDay(year: 2028, month: 2, day: 29))
        #expect(day.adding(days: 2) == LocalDay(year: 2028, month: 3, day: 1))
        #expect(LocalDay(year: 2028, month: 3, day: 1).days(since: day) == 2)
    }

    @Test func ordersChronologically() {
        #expect(LocalDay(year: 2025, month: 12, day: 31) < LocalDay(year: 2026, month: 1, day: 1))
    }
}

@Suite struct HealthChangeBatchTests {
    @Test func deletionOnlyBatchIsNotEmpty() {
        let anchor = HealthSyncAnchor(data: Data())
        let deletions = HealthChangeBatch(quantities: [], sleep: [], deletedIDs: [UUID()], anchor: anchor)
        #expect(!deletions.isEmpty)
        #expect(HealthChangeBatch(quantities: [], sleep: [], deletedIDs: [], anchor: anchor).isEmpty)
    }
}

@Suite struct AssessmentCodingTests {
    @Test func survivesARoundTrip() throws {
        let day = LocalDay(year: 2026, month: 5, day: 2)
        let baseline = PersonalBaseline(
            metric: .overnightHRV, median: 50, usualRange: 40...60,
            coverage: DataCoverage(daysWithData: 20, windowDays: 28),
            firstDay: day.adding(days: -28), lastDay: day.adding(days: -1),
            version: AlgorithmVersion(name: "test", revision: 1))
        let original = Assessment(
            id: UUID(), kind: .comparison(.overnightHRV),
            outcome: .available(BaselineComparison(position: .withinUsual, baseline: baseline)),
            assessedAt: Date(timeIntervalSince1970: 100),
            reading: DailyValue(
                metric: .overnightHRV, day: day, value: 51,
                measurementDates: [Date(timeIntervalSince1970: 50)], provenance: .simulated),
            contributingMetrics: [.overnightHRV],
            dataQuality: DataQuality(measurementCount: 1, rejectedCount: 0),
            algorithmVersion: AlgorithmVersion(name: "test", revision: 1))
        let decoded = try JSONDecoder().decode(Assessment.self, from: JSONEncoder().encode(original))
        #expect(decoded == original)
        #expect(decoded.baselineVersion == baseline.version)
    }
}
