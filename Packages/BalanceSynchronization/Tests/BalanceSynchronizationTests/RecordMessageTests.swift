import BalanceDomain
import Foundation
import Testing

@testable import BalanceSynchronization

@Suite struct RecordMessageTests {
    @Test func survivesTheTrip() throws {
        let records = RecordSet(
            checkIns: [WellnessCheckIn(date: Date(timeIntervalSince1970: 100.25), feeling: .low)],
            sessions: [BreathingSession(start: Date(timeIntervalSince1970: 50), duration: 90)],
            deletedIDs: [UUID()])
        #expect(RecordMessage.decode(try RecordMessage.encode(records)) == records)
    }

    @Test func dropsImpossibleSessions() throws {
        let sessions = [-5, 60, 1e12].map { BreathingSession(start: Date(timeIntervalSince1970: 0), duration: $0) }
        let message = try RecordMessage.encode(RecordSet(sessions: sessions))
        #expect(RecordMessage.decode(message)?.sessions.map(\.duration) == [60])
    }

    /// WatchConnectivity rejects large messages, and the rejected records would never arrive.
    @Test func partsStaySmallAndCarryEverything() throws {
        let date = Date(timeIntervalSinceReferenceDate: 812_345_678.123456)
        let records = RecordSet(
            checkIns: (0..<1_000).map { _ in WellnessCheckIn(date: date, feeling: .good) },
            sessions: (0..<401).map { _ in BreathingSession(start: date, duration: 61.123456789) },
            deletedIDs: Set((0..<900).map { _ in UUID() }))
        var received = RecordSet()
        for part in records.parts(ofAtMost: RecordMessage.maximumItems).shuffled() {
            let message = try RecordMessage.encode(part)
            #expect(try #require(message.values.first as? Data).count < 60_000)
            received = received.merging(try #require(RecordMessage.decode(message)))
        }
        #expect(received == records)
    }

    @Test func survivesCorruptedBytes() throws {
        let records = RecordSet(sessions: [BreathingSession(start: Date(timeIntervalSince1970: 0), duration: 90)])
        let key = try #require(RecordMessage.encode(records).keys.first)
        let data = try #require(RecordMessage.encode(records)[key] as? Data)
        for index in data.indices {
            var damaged = data
            damaged[index] ^= 0x15
            for session in RecordMessage.decode([key: damaged])?.sessions ?? [] {
                #expect((0...86_400).contains(session.duration))
            }
            _ = RecordMessage.decode([key: Data(data.prefix(index))])
        }
    }

    @Test func ignoresUnknownMessages() {
        #expect(RecordMessage.decode([:]) == nil)
        #expect(RecordMessage.decode(["records.v1": Data([1, 2])]) == nil)
        #expect(RecordMessage.decode(["records.v2": Data()]) == nil)
    }
}
