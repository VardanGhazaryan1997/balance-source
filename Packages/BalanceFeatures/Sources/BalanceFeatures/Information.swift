/// Longer texts about method, privacy and access. They are always available and never paid.
enum Information {
    static let method = [
        "Balance compares your latest measurements with your own last 28 days. It needs at least 14 days with data.",
        "Your usual range covers the middle of those days, from the 10th to the 90th percentile. About one ordinary "
            + "day in five falls outside it, so a reading outside the range is often nothing special.",
        "HRV is reported by Apple Watch as SDNN and is compared only with your own overnight values.",
        "Recovery is experimental. It compares the average of your last seven nights with the four weeks before, and "
            + "shows both measurements instead of a score.",
        "Balance does not score stress or energy, because no method it could check is reliable enough in daily life.",
        "Balance is not a medical device. It does not diagnose or treat any condition. If you are worried about your "
            + "health, talk to a doctor.",
    ]

    static let privacy = [
        "Your health data is read and analysed on your device. Balance has no account, no advertising, no tracking "
            + "and no server.",
        "Balance stores your check-ins, your breathing sessions and your settings. It also keeps the latest reading "
            + "for its widgets.",
        "Check-ins and sessions are sent directly between your iPhone and Apple Watch. They are not stored in iCloud "
            + "and are left out of backups, so they do not move to a new iPhone.",
        "You can delete everything Balance stores in Settings.",
    ]

    static let access = [
        "Balance reads heart rate variability, resting heart rate, respiratory rate and sleep. It never writes to "
            + "the Health app.",
        "To change what Balance can read, open the Health app, tap your picture, then Apps, then Balance.",
        "For your privacy, the Health app does not tell Balance whether you refused access. Missing data looks the "
            + "same either way.",
        "If you share only recent data, Balance needs more time to learn your usual range.",
    ]
}
