# S2. Install the small exact speed-ups already designed

**Idea in one line.** Finish and install the handful of small optimizations designed on 2026-11-09 that never landed.

**Why.** A few percent faster big fights with no change in behaviour at all. Our own estimate is 0.8-1.7 ms of a 26.86 ms tick at 2k units (3-6%). That is an estimate, not a measurement, and past work landed at 45-75% of estimate.

**How in our game.**
- Nine small cuts: the fog cut (built, `docs/NATIVE_COMBAT71.md:291-299`), plus eight estimated ones in blast, spread, morale, intel, wounds, squad AI, senses and movement (`:302-313`).
- Each is "exact": same results, less work. Each lands only if the replay hash is unchanged.
- One of them (the fog cut) was already built and passed two hash checks (its remaining checks and timing runs were not done), but its patched file is lost with the missing `.plan/perfsim71/` folder.

**Size.** One slice.

**Needs first.** M1, to measure the gain.

**Risks and unknowns.** Low risk. The gain may be smaller than estimated.

**Confidence.** Medium-high on direction, medium on size.

**You decide.** Nothing beyond approval.

