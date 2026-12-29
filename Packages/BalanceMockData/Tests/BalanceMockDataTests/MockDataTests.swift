import BalanceDomain
import Foundation
import Testing

@testable import BalanceMockData

private let now = Date(timeIntervalSince1970: 1_780_308_000)  // 2026-06-01 10:00 UTC
private let everything = DateInterval(start: .distantPast, end: .distantFuture)

@Suite struct SimulatedHistoryTests {
    @Test(arguments: MockScenario.allCases)
    func everySampleIsLabelledSimulated(scenario: MockScenario) {
        let history = SimulatedHistory(scenario: scenario, now: now, timeZone: .gmt).generate()
        #expect(history.quantities.allSatisfy { $0.provenance == .simulated })
        #expect(history.sleep.allSatisfy { $0.provenance == .simulated })
        #expect(history.quantities.allSatisfy { $0.source == SimulatedHistory.source })
        #expect(history.quantities.allSatisfy { $0.interval.end <= now })
        #expect(history.containsSimulatedData == (scenario != .noData))
    }

    @Test func sameSeedGivesSameData() {
        func make(_ seed: UInt64) -> HealthHistory {
            SimulatedHistory(scenario: .steadyMonth, now: now, timeZone: .gmt, seed: seed).generate()
        }
        #expect(make(1) == make(1))
        #expect(make(1) != make(2))
    }

    @Test func identifiersAreUnique() {
        let history = SimulatedHistory(scenario: .steadyMonth, now: now, timeZone: .gmt).generate()
        let ids = history.quantities.map(\.id) + history.sleep.map(\.id)
        #expect(Set(ids).count == ids.count)
    }
}

@Suite struct MockHealthDataProviderTests {
    @Test func refusedAccessIsIndistinguishableFromNoData() async {
        let provider = MockHealthDataProvider(scenario: .noData, now: now, timeZone: .gmt)
        #expect(await provider.readAccessStatus(for: [.sleep]) == .notYetRequested)
        await provider.requestReadAccess(for: [.sleep])
        #expect(await provider.readAccessStatus(for: [.sleep]) == .requested)
        #expect(await provider.sleepSegments(in: everything).isEmpty)
    }

    @Test func pagingReturnsEverySampleOnce() async throws {
        let provider = MockHealthDataProvider(scenario: .newUser, now: now, timeZone: .gmt)
        let expected = await provider.quantities(.heartRate, in: everything)
        var collected: [QuantityMeasurement] = []
        var anchor: HealthSyncAnchor?
        while true {
            let batch = try await provider.changes(for: .quantity(.heartRate), since: anchor, limit: 10)
            anchor = batch.anchor
            if batch.isEmpty { break }
            #expect(batch.quantities.count <= 10)
            collected += batch.quantities
        }
        #expect(!expected.isEmpty)
        #expect(Set(collected) == Set(expected))
        #expect(collected.count == expected.count)
    }

    @Test func reportsReplacementAsAdditionAndDeletion() async throws {
        let provider = MockHealthDataProvider(scenario: .newUser, now: now, timeZone: .gmt)
        let kind = HealthDataKind.quantity(.restingHeartRate)
        let caughtUp = try await provider.changes(for: kind, since: nil, limit: .max).anchor
        let old = try #require(await provider.quantities(.restingHeartRate, in: everything).last)
        let new = QuantityMeasurement(
            id: UUID(), metric: .restingHeartRate, value: old.value - 1, interval: old.interval,
            source: old.source, provenance: .simulated)
        await provider.delete(old)
        await provider.add(new)

        let batch = try await provider.changes(for: kind, since: caughtUp, limit: 10)
        #expect(batch.quantities == [new])
        #expect(batch.deletedIDs == [old.id])
        #expect(await provider.quantities(.restingHeartRate, in: everything).last == new)
    }

    @Test func rejectsForeignAnchor() async {
        let provider = MockHealthDataProvider(scenario: .noData, now: now, timeZone: .gmt)
        await #expect(throws: HealthDataError.invalidAnchor) {
            try await provider.changes(for: .sleep, since: HealthSyncAnchor(data: Data([1])), limit: 1)
        }
    }
}
