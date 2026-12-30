# Production checklist

Balance is **not ready for release**. The calculations are tested. The Health and storage packages compile
and pass their tests on a Mac. The apps themselves have not been built or run yet.

## Checked on Linux
- [x] 101 package tests, including 200 random health histories and all simulated situations in six time zones and languages
- [x] No data races in screen state (ThreadSanitizer), no memory errors in the analytics (AddressSanitizer)
- [x] 60,000 samples over three months are summarized in about two seconds, in an unoptimized build
- [x] New tests fail when the rule they protect is removed (tried with seven deliberate faults; one, a check for
      non-finite values, is also covered by the range limits, so removing it changes nothing)
- [x] No secrets in the repository, no network code, no health values in logs
- [x] Simulated data can only be switched on in debug builds

## Blocks release
1. [ ] Create the private GitHub repository and get the macOS CI green. Expect compile errors.
2. [x] Run the SwiftData and HealthKit mapping tests. They passed on a Mac on 29 December 2026.
3. [ ] Review screenshots on the smallest and largest devices, in dark mode and with the largest text.
4. [ ] Join the Apple Developer Program. Replace `com.example.balance` in `project.yml`.
5. [ ] Try on a real iPhone and Apple Watch: permission, refused permission, background updates, sync both ways, deletion
       on both, widgets, complications, reminders, a locked device, and a week of battery use.
6. [ ] Compare a week of values with the Health app.
7. [ ] VoiceOver and accessibility audit.
8. [ ] Publish a privacy policy and support page. Fill in App Privacy, which should say that no data is collected.
9. [ ] Confirm in App Store Connect that the privacy manifest and the wording on health claims are accepted.
10. [ ] TestFlight with a few people for at least three weeks, because the usual range needs 14 days and recovery needs 21.

## Known limits
- Breathing on the watch may stop when the wrist goes down.
- English only.
- Check-ins and sessions do not move to a new iPhone, because they stay out of backups.
- The recovery trend is experimental and not validated. Consider hiding it in the first release.
