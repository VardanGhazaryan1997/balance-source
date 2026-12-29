# 4. No stress, recovery or energy score before validation

**Status:** accepted, 28 December 2026.

**Context.** A plausible number would make the app look finished, and people would trust it.

**Decision.** `StressEngine` returns `unavailable(methodNotValidated)`. The interface says "Not scored yet" and why. A test
fails if any scenario produces a result.

**Consequences.** The first releases must be useful through personal ranges alone. The gate is in
SCIENTIFIC_METHODOLOGY.md.
