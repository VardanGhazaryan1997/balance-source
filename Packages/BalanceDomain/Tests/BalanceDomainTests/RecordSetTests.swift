import Foundation
import Testing

@testable import BalanceDomain

@Suite struct RecordSetTests {
    private let first = WellnessCheckIn(date: Date(timeIntervalSince1970: 100), feeling: .good)
    private let second = WellnessCheckIn(date: Date(timeIntervalSince1970: 200), feeling: .low)
    private let session = BreathingSession(start: Date(timeIntervalSince1970: 150), duration: 60)

    @Test func mergingIsRepeatableAndIgnoresOrder() {
        let watch = RecordSet(checkIns: [first], sessions: [session])
        let phone = RecordSet(checkIns: [second])
        let merged = watch.merging(phone)
        #expect(merged == phone.merging(watch))
        #expect(merged == merged.merging(watch).merging(merged))
        #expect(merged.checkIns == [second, first])
    }

    @Test func aLateCopyCannotBringBackADeletedRecord() {
        let all = RecordSet(checkIns: [first, second])
        let deletion = RecordSet(deletedIDs: [first.id])
        #expect(all.merging(deletion).merging(all).checkIns == [second])
        #expect(deletion.merging(all).checkIns == [second])
    }

    @Test func deletingAllReachesTheOtherDevice() {
        let watch = RecordSet(checkIns: [first], sessions: [session])
        let phone = watch.deletingAll()
        #expect(phone.checkIns.isEmpty && phone.sessions.isEmpty)
        let synced = watch.merging(phone)
        #expect(synced.checkIns.isEmpty && synced.sessions.isEmpty)
    }

    @Test func recentPartKeepsDeletions() {
        let gone = UUID()
        let recent = RecordSet(checkIns: [first, second], deletedIDs: [gone])
            .since(Date(timeIntervalSince1970: 150))
        #expect(recent.checkIns == [second])
        #expect(recent.deletedIDs == [gone])
    }
}
