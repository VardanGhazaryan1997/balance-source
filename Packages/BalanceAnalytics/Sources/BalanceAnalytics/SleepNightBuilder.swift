import BalanceDomain
import Foundation

/// Turns sleep segments into at most one main sleep period per day.
///
/// Sources are never mixed, because two trackers recording the same night would otherwise
/// be counted twice. The source with the most time asleep represents the day.
public struct SleepNightBuilder: Sendable {
    private let maximumGap: TimeInterval
    private let minimumNight: TimeInterval

    public init(maximumGap: TimeInterval, minimumNight: TimeInterval = 0) {
        self.maximumGap = maximumGap
        self.minimumNight = minimumNight
    }

    /// - Parameter timeZone: Used for segments that carry no time zone of their own.
    public func nights(from segments: [SleepSegment], timeZone: TimeZone) -> [SleepNight] {
        let bySource = Dictionary(grouping: segments.filter(\.stage.isAsleep), by: \.source)
        let candidates = bySource.values.flatMap { nightsFromOneSource($0, timeZone: timeZone) }
            .filter { $0.timeAsleep >= minimumNight }

        return Dictionary(grouping: candidates, by: \.day)
            .compactMap { _, nights in nights.max(by: Self.isLessSuitable) }
            .sorted { $0.day < $1.day }
    }

    private func nightsFromOneSource(_ segments: [SleepSegment], timeZone: TimeZone) -> [SleepNight] {
        let ordered = segments.sorted { $0.interval.start < $1.interval.start }
        var sessions: [[SleepSegment]] = []
        var sessionEnd = Date.distantPast
        for segment in ordered {
            if !sessions.isEmpty, segment.interval.start.timeIntervalSince(sessionEnd) <= maximumGap {
                sessions[sessions.count - 1].append(segment)
                sessionEnd = max(sessionEnd, segment.interval.end)
            } else {
                sessions.append([segment])
                sessionEnd = segment.interval.end
            }
        }
        return sessions.compactMap { night(from: $0, fallbackTimeZone: timeZone) }
    }

    private func night(from session: [SleepSegment], fallbackTimeZone: TimeZone) -> SleepNight? {
        guard let first = session.first,
            let last = session.max(by: { $0.interval.end < $1.interval.end })
        else { return nil }
        let timeZone = last.timeZoneIdentifier.flatMap(TimeZone.init(identifier:)) ?? fallbackTimeZone
        let byStage = Dictionary(grouping: session, by: \.stage)
        return SleepNight(
            day: LocalDay(containing: last.interval.end, in: timeZone),
            interval: DateInterval(start: first.interval.start, end: last.interval.end),
            timeAsleep: Self.coveredTime(session.map(\.interval)),
            stageDurations: byStage.mapValues { Self.coveredTime($0.map(\.interval)) },
            source: first.source,
            provenance: session.contains { $0.provenance == .simulated } ? .simulated : .measured
        )
    }

    /// Length of the union, so overlapping segments are not counted twice.
    private static func coveredTime(_ intervals: [DateInterval]) -> TimeInterval {
        var total: TimeInterval = 0
        var coveredUntil = Date.distantPast
        for interval in intervals.sorted(by: { $0.start < $1.start }) where interval.end > coveredUntil {
            total += interval.end.timeIntervalSince(max(interval.start, coveredUntil))
            coveredUntil = interval.end
        }
        return total
    }

    private static func isLessSuitable(_ lhs: SleepNight, _ rhs: SleepNight) -> Bool {
        if lhs.timeAsleep != rhs.timeAsleep { return lhs.timeAsleep < rhs.timeAsleep }
        if lhs.source.bundleIdentifier != rhs.source.bundleIdentifier {
            return lhs.source.bundleIdentifier > rhs.source.bundleIdentifier
        }
        return lhs.interval.start > rhs.interval.start
    }
}
