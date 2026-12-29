# 6. Sync records by merging, not by resolving conflicts

**Status:** accepted, 28 December 2026.

**Context.** Check-ins can be made on either device while the other is out of reach. Messages can arrive late or twice.

**Decision.** Records never change after creation. Merging is a union minus deletions, and deletions are remembered. The
same function saves locally and applies what arrives from the other device.

**Consequences.** Order and repetition do not matter, and tests cover both. Deleted IDs are kept forever, which costs 16
bytes each. Editing a record would need a new design.
