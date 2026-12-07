# D12. Underground cave-ins and sinking ground (blue-sky, G16)

**Idea in one line.** Underground tiles that lose their support collapse after a visible delay, and big collapses make the surface above sink.

**Why.** Digging becomes a risk to manage, and it delivers what the G16 roadmap already plans: cascading collapses, lasting ruins, sinking ground. The outside proof (Dwarf Fortress) could not be confirmed, so this is our own design choice.

**How in our game.**
- Deterministic sim change, built from parts we have: a bounded connectivity search in `sim/systems/fissures7.gd:644-673` (today it checks whether a vehicle can leave a base; it would be adapted into a support check), shoring and fault tiles in `sim/systems/understrike_works11.gd`, and the delayed, revealing collapse in `sim/systems/tunnels10.gd:183-198`.
- Show an "unsupported" marker so collapse is predictable, never a surprise.
- Batch all ground changes into one pathfinding update per tick.
- G16 rule holds: same outcome at any effects level.

**Size.** Multi-slice. Blue-sky.

**Needs first.** Nothing in this set. Belongs with G13/G16 underground work.

**Risks and unknowns.** Frustrating if not predictable. Pathfinding cost of large sinkholes is unmeasured.

**Confidence.** Low-medium.

**You decide.** G13, or wait for G16.

