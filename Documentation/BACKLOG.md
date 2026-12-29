# Backlog

What has to happen before release is in PRODUCTION_CHECKLIST.md.

Size: S is under a day, M is one to three days, L is a week or more, for one developer. In priority order.

## Finish Phase 1
| ID | Task | Size | Done when |
| --- | --- | --- | --- |
| F-1 | Create the GitHub repository and get CI green | S–M | Both apps compile and the UI tests pass. Expect fixes: no Apple code has been compiled yet |
| F-2 | Review screenshots | S | Layout is right on the smallest and largest watch and in dark mode |
| F-3 | Confirm the unverified rows in FEASIBILITY.md | S | Each has a source or is corrected |
| F-4 | Choose the bundle identifier, join the Apple Developer Program, choose a cloud Mac | S | A signed build runs on your iPhone |

## Phases 2 and 4: written, not yet compiled or tried
| ID | Feature | Still to do |
| --- | --- | --- |
| P-1 | Health data, permission screen | Try on a device |
| P-2 | Device probe: HRV samples per night, delay before data reaches iPhone, reading time for 91 days | Not started. Needs a device |
| P-3 | Limited history window | Neutral wording is in. Detection on version 27 is not |
| P-4 | Local storage for check-ins and sessions | Run its tests on macOS |
| P-5 | Background updates | Try on a device |
| P-6 | Permission screen, Settings, delete data | Review wording |
| P-7 | Trends, weekly summary, bedtime regularity | Sleep stage chart |
| P-8 | Daytime HRV by time of day | Not started |
| P-9 | Accessibility audit, largest text | Not started. Needs a simulator |
| E-1, E-2 | Widgets, Smart Stack, complications | Trend widget. Try on a watch face |
| E-3 | Sync of check-ins and sessions | Try with two devices |
| E-4 | Guided breathing | Keep the watch session running with the wrist down (extended runtime session) |
| E-5 | Weekly and breathing reminders | Try on a device. Alerts for sustained changes wait for validation |

## Phase 3: experimental analytics
| ID | Task | Size |
| --- | --- | --- |
| S-1 | Literature review with evidence table | L |
| S-2 | Validation protocol, reviewed by someone with HRV expertise | M |
| S-3 | Offline evaluation tool on public datasets | L |
| S-4 | Wellness check-ins, kept separate from sensor results | M |
| S-5 | Validate the experimental recovery trend. Stress stays off until S-1 to S-4 give a reason | L |

## Phases 5 and 6
| ID | Task | Size |
| --- | --- | --- |
| V-1 | Battery and Instruments profiling on Series 12 and an older watch | M |
| V-2 | Validation study under the protocol | L |
| R-1 | StoreKit 2 with local StoreKit tests | L |
| R-2 | Localization. Move wording into string catalogs | M |
| R-3 | Privacy policy, App Store review preparation, TestFlight | L |
