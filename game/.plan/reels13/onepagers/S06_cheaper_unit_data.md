# S6. Cheaper reads of unit data

**Idea in one line.** First, skip re-reading unit fields that did not change this tick. Later, store the busiest fields in packed arrays the native code can read in bulk.

**Why.** Our own records say the cost is the number of field reads (about 150-250 ns each), and that "a cheaper prep needs fewer reads, not faster ones". A similar earlier step already removed most of an 11 ms cost at 10k units.

**How in our game.**
- Stage 1: "changed" flags on units, set where fields are written (`sim/hot_state.gd`). The same caution as S5 applies: the write hooks this needs were rejected before.
- Stage 2: packed arrays as the real store. Scoped earlier at about 90 places in 18 files, "realistic only as a multi-agent wave". A side benefit for G18: cheaper snapshots.

**Size.** Stage 1 one slice per system. Stage 2 multi-slice, near blue-sky.

**Needs first.** M1.

**Risks and unknowns.** A missed flag silently diverges. Gains are estimates only (stage 2 perhaps 10-20% at 10k as a ceiling), and only where native code reads in bulk.

**Confidence.** Low-medium.

**You decide.** Whether to fund a multi-agent wave for stage 2.

