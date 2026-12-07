# C10. "Arrive together" timing for battle plans

**Idea in one line.** A new battle-plan timing that delays each formation's start so they all reach the objective at the same moment.

**Why.** An attack that lands all at once beats one that trickles in. Supreme Commander's coordinated attack does this (opened: https://supcom.standardof.net/supreme-commander/controls/giving-orders/). Our F3 plans already have timed and on-signal starts and phase lines (`sim/systems/plans.gd:5-9, 30`, checked), so this is one more timing mode.

**How in our game.**
- Add a timing mode in `plans.gd` that delays each start by its estimated travel time, in whole ticks.
- It is a recorded order, so replays stay correct.

**Size.** One slice.

**Needs first.** Nothing.

**Risks and unknowns.**
- Estimates go wrong when paths change.
- Interplay with radio delay.

**Licence.** Ideas only.

**Confidence.** Medium.

**You decide.** Nothing.
