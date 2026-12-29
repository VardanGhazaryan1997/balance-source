# Design system

**Idea.** Balance shows where you are relative to yourself. The signature element is the *range band*: a track, your
usual range on it, and a marker for the latest reading. There are no scores, rings or gauges.

**Background.** *Aurora*, chosen on 28 December 2026: cyan flowing into magenta behind the headline, settling into a
quiet base below. It replaces the plain system background. `Aurora` holds the gradients, and `Surface` the text and card
colors that go with it.

| Tone | Meaning |
| --- | --- |
| `calm`, cyan | Within your usual range |
| `notice`, magenta | Outside it, in either direction |
| `rest`, periwinkle | Sleep |
| `elevated`, muted orange | Reserved for validated strain. Unused |

- Color never stands alone. Each status also has a word, a symbol and a position on the band.
- Every tone and text color reaches 4.5:1 contrast on cards and on every gradient stop, in light and dark. A test enforces it.
- System typography, with the rounded design for readings only. System lists, materials and navigation.
- Views use a `Tone` or a `Surface`, never a raw color.
- No custom animation or haptics yet. They arrive with breathing sessions, where they carry meaning.

**Wording.** Describe, never diagnose. "Usual" means this person's recent days. Never call a value good, bad or
healthy. Say what is missing and what to do about it. All of it lives in `TodayPresenter`.

**Watch.** The first page answers the question at a glance. The Digital Crown moves through one page per measurement.
Always-On dims content and turns the background black.

**Not yet checked:** appearance on any simulator or device, large Dynamic Type sizes, VoiceOver order, and small watches.
