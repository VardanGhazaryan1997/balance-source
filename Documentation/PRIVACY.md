# Privacy

This is the engineering policy. The public privacy policy is written before TestFlight.

- The apps read HRV, resting heart rate, respiratory rate and sleep, and make no network requests.
- They store check-ins, breathing sessions, deleted IDs and reminder settings, plus one file with the latest reading for
  widgets. That file can be read after the first unlock, because Lock Screen widgets need it.
- The records and the widget file are excluded from backups, because an iCloud Backup would put them in iCloud. The cost is
  that check-ins and sessions do not move to a new iPhone.
- Widgets mark values as private, so the system can hide them on a locked device.
- Notifications contain no health data and never react to a measurement.
- All processing stays on the device. No account, advertising, third-party analytics or AI service.
- Read-only: Balance asks for no permission to write until breathing sessions need it.
- Ask only for types that a visible feature uses.
- Do not copy measurements out of HealthKit. Keep CloudKit off.
- Never log values, dates of measurements or source names.
- "Delete all data" removes everything Balance derived. Data in the Health app belongs to the person and is untouched.
- Privacy controls and measurement limitations are never behind a paywall.
- Signing keys and certificates never enter the repository. `.gitignore` blocks the common file types.
