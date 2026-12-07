# T6. One shared "how dangerous is this spot" check

**Idea in one line.** One function answers "how much visible enemy fire covers this cell?" and T2, T3, T9 and batch 1 D6 all use it. Build a full threat map only if measuring shows the function is too slow.

**Why.** This is groundwork, not something you see directly. It reuses the AI's existing fog-fair list of visible enemies (`sim/ai/doctrine/doc_tactical.gd:357-367`, checked), so no new per-tick system is needed. Without it, each idea would write its own threat code.

**How in our game.**
- Script only. It reads the visible-enemy list and uses the existing combat grid to skip far enemies.
- On its own it changes nothing; only the ideas that use it change results.
- A per-side threat map that updates every tick is an option, but only if batch 1 M1 shows the simple check is hot. The reviewer's rough estimate for the map was 0.5-2 ms per tick at 2,000 units (unmeasured).

**Size.** Small (the check). One slice (the map, only if needed).

**Needs first.** M1, for the map decision only.

**Risks and unknowns.**
- It must never count enemies hidden in fog. A test for that is part of the work.
- It may be too slow at 10,000 units; M1 decides.

**Confidence.** Medium.

**You decide.** Nothing.
