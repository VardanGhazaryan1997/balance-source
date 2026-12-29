import BalanceAnalytics
import BalanceDesignSystem
import BalanceDomain
import BalanceMockData
import Foundation
import Testing

@testable import BalanceFeatures

private let now = Date(timeIntervalSince1970: 1_780_308_000)  // 2026-06-01 10:00 UTC
private let english = Locale(identifier: "en_US")

@MainActor
private func load(_ scenario: MockScenario) async throws -> TodayViewState {
    let model = TodayModel(
        provider: MockHealthDataProvider(scenario: scenario, now: now, timeZone: .gmt),
        locale: english, timeZone: .gmt, now: { now })
    #expect(model.phase == .loading)
    await model.load()
    guard case .loaded(let state) = model.phase else {
        Issue.record("Expected loaded, got \(model.phase)")
        throw CancellationError()
    }
    return state
}

@MainActor
@Suite struct TodayModelTests {
    @Test func steadyMonth() async throws {
        let state = try await load(.steadyMonth)
        #expect(state.headline == "In your usual range")
        #expect(state.rows.map(\.status) == Array(repeating: "Usual", count: 4))
        #expect(state.rows.allSatisfy { $0.band != nil && $0.measured?.hasPrefix("Today, ") == true })
        #expect(state.isSimulated)
    }

    @Test func unusualNight() async throws {
        let state = try await load(.unusualNight)
        let hrv = try #require(state.row(for: .overnightHRV))
        #expect(state.headline.hasSuffix("outside your usual range"))
        #expect(hrv.status == "Below usual")
        #expect(hrv.tone == .notice)
        #expect(hrv.statusSymbol == "arrow.down")
    }

    @Test func newUserSeesProgressInsteadOfAComparison() async throws {
        let state = try await load(.newUser)
        #expect(state.headline == "Learning your usual range")
        #expect(state.rows.allSatisfy { $0.band == nil && $0.tone == nil })
        #expect(state.row(for: .overnightHRV)?.value != nil)
    }

    @Test func staleReadingShowsItsDate() async throws {
        let state = try await load(.staleData)
        let hrv = try #require(state.row(for: .overnightHRV))
        #expect(state.headline == "No recent measurements")
        #expect(hrv.status == "Not recent")
        #expect(hrv.measured?.hasPrefix("May 29") == true)
        #expect(hrv.band == nil)
    }

    @Test func noDataDoesNotClaimThatAccessWasDenied() async throws {
        let state = try await load(.noData)
        #expect(state.headline == "No measurements yet")
        #expect(state.rows.allSatisfy { $0.value == nil })
        #expect(!state.rows.contains { $0.explanation.localizedCaseInsensitiveContains("denied") })
    }

    @Test(arguments: MockScenario.allCases)
    func stressIsNeverScored(scenario: MockScenario) async throws {
        #expect(try await load(scenario).stress.status == "Not scored")
    }

    @Test func recoveryShowsBothSignsWithoutAScore() async throws {
        let recovery = try await load(.demandingWeek).recovery
        #expect(recovery.status == "Below usual")
        #expect(recovery.signs.map(\.status) == ["Below usual", "Above usual"])
        #expect(recovery.signs.allSatisfy { $0.tone == .notice })
        #expect(try await load(.steadyMonth).recovery.status == "Usual")
    }

    @Test func recoveryStaysEmptyWhileLearning() async throws {
        let recovery = try await load(.newUser).recovery
        #expect(recovery.status == "Learning, 15 more days")
        #expect(recovery.signs.isEmpty)
    }

    @Test func failureIsReported() async {
        let model = TodayModel(provider: FailingProvider())
        await model.load()
        #expect(model.phase == .failed)
    }
}

@Suite struct TrendSeriesTests {
    @Test func breaksTheLineAtMissingDays() {
        let day = LocalDay(year: 2026, month: 5, day: 30)
        let values = [0, 1, 3, 4].map { offset in
            DailyValue(
                metric: .sleepDuration, day: day.adding(days: offset), value: 7_200,
                measurementDates: [now], provenance: .simulated)
        }
        let series = TrendSeries(values: values.reversed(), usualRange: 3_600...7_200, scale: 1 / 3_600)
        #expect(series.points.map(\.segment) == [0, 0, 1, 1])
        #expect(series.points.map(\.value) == [2, 2, 2, 2])
        #expect(series.usualRange == 1...2)
    }
}

private struct FailingProvider: HealthDataProviding {
    func readAccessStatus(for kinds: Set<HealthDataKind>) -> ReadAccessStatus { .unsupported }
    func requestReadAccess(for kinds: Set<HealthDataKind>) {}
    func quantities(_ metric: HealthMetric, in interval: DateInterval) throws -> [QuantityMeasurement] {
        throw HealthDataError.healthStoreUnavailable
    }
    func sleepSegments(in interval: DateInterval) throws -> [SleepSegment] {
        throw HealthDataError.healthStoreUnavailable
    }
    func changes(
        for kind: HealthDataKind, since anchor: HealthSyncAnchor?, limit: Int
    ) throws -> HealthChangeBatch {
        throw HealthDataError.healthStoreUnavailable
    }
}
