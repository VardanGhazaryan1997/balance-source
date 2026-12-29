# 5. Read health data from HealthKit every time

**Status:** accepted, 28 December 2026. Replaces the plan to import samples and cache daily summaries.

**Context.** The brief asks for incremental import, and also for no unnecessary copies of health data. A copy needs paging,
deletion handling, migrations and encryption, and can disagree with the Health app.

**Decision.** Do not copy measurements. Read the last 30 days for Today and 91 days for Trends directly from HealthKit.
Store only what exists nowhere else: check-ins, breathing sessions, deletions and settings. Widgets get one small file
with the latest reading.

**Consequences.** Deleted or corrected samples are right automatically. There is less to protect. Reading 91 days must be
fast enough on an old watch and iPhone, which has to be measured. If it is not, cache daily values, using the
anchored `changes` method that the health protocol already has. Stored past assessments are not available for now.
