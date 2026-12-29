# Changelog

## 0.2.0 (unreleased)

Written without a Mac. Nothing that depends on Apple frameworks has been compiled yet.

### Added
- Real Health data with a permission screen and background updates.
- Trends for a week, a month and three months, a weekly summary and bedtime regularity.
- Check-ins and guided breathing on iPhone and Apple Watch, with history and sync.
- Widgets, Lock Screen widgets and watch complications.
- Optional reminders, Settings, privacy and method texts, and deletion of all data.
- Experimental recovery trend from overnight HRV and resting heart rate, with its sources.
- App icon and privacy manifest.

### Fixed in the production review
- Late or overlapping updates can no longer replace newer data. A burst of updates causes at most two readings.
- An update while the device is locked no longer replaces the screen with an error.
- Background updates start right after permission instead of at the next launch, and their connection stays alive.
- Turning a reminder off while the permission question is open really turns it off.
- "Delete Balance Data" also removes records that arrived from the other device in the background.
- If the database cannot be opened, the app says so instead of losing entries silently.
- Measurements from two devices are no longer mixed. Each metric uses one source.
- Sleep under three hours counts as a nap, not as a night.
- Large sync messages are split, repeated catch-up messages are avoided, and impossible records are refused.
- Leaving the app ends a breathing session, so background time is not counted.
- Records and the widget file are left out of backups, to keep them out of iCloud.
- Time zone changes apply while the app is open.

### Not included on purpose
- Subscriptions, and stress and energy scores.

## 0.1.0 (unreleased)

### Added
- Six Swift packages: domain, analytics, mock data, design system, features and a HealthKit adapter.
- Personal baselines (28-day window, 10th to 90th percentile) and six explicit assessment states.
- Apple Watch and iPhone Today dashboards running on labelled simulated data.
- CI for Linux package tests and macOS app builds, UI tests and screenshots.

### Changed
- Colors: the Aurora gradient replaces the teal and amber palette.

### Not included on purpose
- Stress, recovery and energy scores. They stay unavailable until a method is validated.
