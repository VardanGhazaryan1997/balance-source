import BalanceAnalytics
import BalanceDomain
import Foundation
import Observation

/// Loads and holds the state of the Today screens.
@MainActor
@Observable
public final class TodayModel {
    public enum Phase: Equatable, Sendable {
        case loading
        case loaded(TodayViewState)
        case failed
    }

    public private(set) var phase: Phase = .loading

    private let provider: any HealthDataProviding
    private let analyzer: DailyAnalyzer
    private let presenter: TodayPresenter
    private let timeZone: TimeZone
    private let onGlance: @Sendable (GlanceSnapshot) -> Void
    private let now: @Sendable () -> Date
    @ObservationIgnored private var running: Task<Void, Never>?
    @ObservationIgnored private var requestCount = 0
    @ObservationIgnored private var reportsFailure = false

    public init(
        provider: any HealthDataProviding,
        analyzer: DailyAnalyzer = DailyAnalyzer(),
        locale: Locale = .autoupdatingCurrent,
        timeZone: TimeZone = .autoupdatingCurrent,
        onGlance: @escaping @Sendable (GlanceSnapshot) -> Void = { _ in },
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.provider = provider
        self.analyzer = analyzer
        self.presenter = TodayPresenter(locale: locale, timeZone: timeZone)
        self.timeZone = timeZone
        self.onGlance = onGlance
        self.now = now
    }

    public func load() async {
        await request(reportsFailure: true)
    }

    /// For new data that arrives while nobody may be looking. Health data cannot be read while
    /// the device is locked, and that must not replace what the screen shows with an error.
    func loadInBackground() async {
        await request(reportsFailure: false)
    }

    /// Runs one load at a time. HealthKit reports each kind of data separately, so requests come
    /// in bursts. Those that arrive during a load share a single further one, which sees all data.
    private func request(reportsFailure: Bool) async {
        requestCount += 1
        self.reportsFailure = self.reportsFailure || reportsFailure
        if let running { return await running.value }
        let task = Task {
            var served = 0
            while served != requestCount {
                served = requestCount
                await loadOnce()
            }
            running = nil
            self.reportsFailure = false
        }
        running = task
        await task.value
    }

    private func loadOnce() async {
        let now = now()
        do {
            let history = try await provider.history(in: analyzer.requiredInterval(endingAt: now))
            let analysis = await Self.analyze(history, using: analyzer, now: now, timeZone: timeZone)
            let state = presenter.present(analysis)
            phase = .loaded(state)
            onGlance(
                presenter.glance(
                    from: state, analysis: analysis, maximumAge: analyzer.configuration.maximumReadingAge))
        } catch {
            if reportsFailure { phase = .failed }
        }
    }

    /// Runs away from the main actor so that a month of samples cannot stall scrolling.
    @concurrent
    private static func analyze(
        _ history: HealthHistory, using analyzer: DailyAnalyzer, now: Date, timeZone: TimeZone
    ) async -> DailyAnalysis {
        analyzer.analyze(history, now: now, timeZone: timeZone)
    }
}
