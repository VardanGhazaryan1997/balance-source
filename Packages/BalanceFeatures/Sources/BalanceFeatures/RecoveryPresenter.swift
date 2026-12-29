import BalanceAnalytics
import BalanceDesignSystem
import BalanceDomain

/// Words for the experimental recovery trend. The rules of `TodayPresenter` apply here too.
struct RecoveryPresenter: Sendable {
    let vocabulary: Vocabulary

    /// Shown with every result.
    static let method = [
        "Balance averages your last seven nights and compares them with the four weeks before. Averages react less "
            + "to one odd night. Studies of endurance training use the same approach.",
        "Lower HRV together with a higher resting heart rate can follow hard training, alcohol or illness. "
            + "Balance cannot tell which.",
        "This is experimental. The method has not been tested with Apple Watch data, and Apple Watch HRV can differ "
            + "from a chest strap by a wide margin. Do not use it to decide about your health.",
    ]

    func present(_ trend: RecoveryTrend) -> RecoveryViewState {
        let (status, symbol, tone, explanation) = describe(trend.outcome)
        return RecoveryViewState(
            status: status, statusSymbol: symbol, tone: tone, explanation: explanation, signs: trend.signs.map(sign))
    }

    private func describe(
        _ outcome: RecoveryTrend.Outcome
    ) -> (status: String, symbol: String, tone: Tone?, explanation: String) {
        switch outcome {
        case .usual:
            ("Usual", "equal", .calm, "Neither sign points to extra strain compared with your previous four weeks.")
        case .mixed:
            (
                "Mixed signs", "arrow.up.arrow.down", .notice,
                "One of two signs has moved away from your previous four weeks."
            )
        case .belowUsual:
            (
                "Below usual", "arrow.down", .notice,
                "HRV is lower and resting heart rate is higher than in your previous four weeks."
            )
        case .learning(let progress):
            (
                "Learning, \(progress.daysRemaining) more days", "hourglass", nil,
                "Balance needs \(progress.daysRequired) recorded days to compare a week with the weeks before it. "
                    + "It has \(progress.daysCollected)."
            )
        case .notEnoughRecentNights:
            (
                "Not enough recent nights", "minus", nil,
                "Balance needs four recorded nights in the last seven, and one of them must be recent."
            )
        }
    }

    private func sign(_ sign: RecoveryTrend.Sign) -> RecoveryViewState.Sign {
        let (status, symbol) =
            switch sign.position {
            case .belowUsual: ("Below usual", "arrow.down")
            case .withinUsual: ("Usual", "equal")
            case .aboveUsual: ("Above usual", "arrow.up")
            }
        // The band is narrow, so the scale leaves twice its width on either side.
        let width = sign.usual.upperBound - sign.usual.lowerBound
        return RecoveryViewState.Sign(
            metric: sign.metric, title: vocabulary.name(of: sign.metric),
            average: vocabulary.format(sign.average, as: sign.metric),
            usual: "\(vocabulary.format(sign.usual.lowerBound, as: sign.metric)) to "
                + vocabulary.format(sign.usual.upperBound, as: sign.metric),
            status: status, statusSymbol: symbol, tone: sign.suggestsStrain ? .notice : .calm,
            band: RangeBandGeometry(
                value: sign.average, usual: sign.usual,
                extent: (sign.usual.lowerBound - 2 * width)...(sign.usual.upperBound + 2 * width)))
    }
}
