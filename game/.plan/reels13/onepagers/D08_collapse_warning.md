# D8. Collapse warning for garrisoned buildings

**Idea in one line.** Before a garrisoned building collapses, it shows cracks and dust for 2-3 seconds so troops can run out.

**Why.** Collapse feels fair instead of random. Today troops are thrown out with damage, or killed, with no warning (`sim/systems/garrison.gd:377-406`). The outside proof is weak: Company of Heroes 3 has partial and full collapse, but its effect on garrisons is not stated.

**How in our game.**
- A short countdown, counted in sim ticks, in `garrison.gd` before the eject or kill.
- A dust and crack effect in the view during the countdown.

**Size.** Small. It changes outcomes, so it needs a test and new reference results.

**Needs first.** Nothing. Fits D2: the "breached" state can be the warning.

**Risks and unknowns.** Little.

**Confidence.** Medium.

**You decide.** How long the warning lasts.

