# E11. Units don't die before the shell arrives

**Idea in one line.** A unit killed by ordinary artillery should not drop dead before its shell is seen to land.

**Why.** The sim applies ordinary artillery damage in the tick the gun fires (`sim/systems/combat.gd:2060, 2070-2073`, checked). The screen then draws the shell flying for up to 1.3 s. So a unit can die before its shell visibly lands. This is read from code and has not been seen in a run yet.

**How in our game.**
- **Option A, display only (recommended):**
  - Shorten the drawn flight at short range.
  - Hold the death of units killed that tick until the shell lands.
  - A first code read found that a dead unit is removed from the screen at once (`on_destroyed` in `presentation/view/entity_layer.gd`), so holding it probably needs a stand-in drawn from saved picture data. That makes A more work than it first looks.
- **Option B, simulation:**
  - Give shells a real flight time, as strikes already have.
  - Shells become dodgeable and counter-battery timing changes.
  - It changes match results.

**Size.** Small (A) only if the removal code allows; the first read says it does not, so A may be nearer one slice. One slice (B).

**Needs first.** Confirm the mismatch in a real game run.

**Risks and unknowns.**
- A: a dead unit shown briefly alive could be clicked.
- B: balance.

**Confidence.** Low-medium.

**You decide.** A or B.
