import Foundation
import Testing

@testable import BalanceDomain

/// Two devices exchange records in any order, more than once. Both must end up with the same.
@Suite struct RecordPropertyTests {
    private let ids = (0..<12).map { _ in UUID() }

    private func randomSet() -> RecordSet {
        // Records never change after creation, so the same ID always has the same content.
        func pick() -> [Int] { ids.indices.filter { _ in Bool.random() } }
        return RecordSet(
            checkIns: pick().filter { $0 < 6 }.map {
                WellnessCheckIn(id: ids[$0], date: Date(timeIntervalSince1970: Double($0 / 2)), feeling: .good)
            },
            sessions: pick().filter { $0 >= 6 }.map {
                BreathingSession(id: ids[$0], start: Date(timeIntervalSince1970: Double($0 / 2)), duration: 60)
            },
            deletedIDs: Set(pick().filter { $0 % 3 == 0 }.map { ids[$0] }))
    }

    @Test func mergingWorksInAnyOrder() {
        for _ in 0..<500 {
            let (first, second, third) = (randomSet(), randomSet(), randomSet())
            #expect(first.merging(second) == second.merging(first))
            #expect(first.merging(second).merging(third) == first.merging(second.merging(third)))
            #expect(first.merging(first) == first)
        }
    }

    @Test func partsAddUpToTheWhole() {
        for size in 1...13 {
            let whole = randomSet()
            let parts = whole.parts(ofAtMost: size)
            #expect(parts.shuffled().reduce(RecordSet()) { $0.merging($1) } == whole)
            #expect(parts.allSatisfy { $0.checkIns.count + $0.sessions.count + $0.deletedIDs.count <= size })
        }
        #expect(RecordSet().parts(ofAtMost: 5).isEmpty)
    }

    @Test func nothingComesBackAfterDeletingEverything() {
        let whole = randomSet()
        let deleted = whole.deletingAll()
        #expect(deleted.merging(whole).checkIns.isEmpty && deleted.merging(whole).sessions.isEmpty)
    }

    @Test func daysCountCorrectlyOverManyYears() {
        let start = LocalDay(year: 2023, month: 12, day: 25)
        for offset in stride(from: -900, through: 900, by: 7) {
            #expect(start.adding(days: offset).days(since: start) == offset)
        }
    }
}
