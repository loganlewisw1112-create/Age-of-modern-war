# V2. Vehicles drive round corners instead of sliding sideways

**Idea in one line.** Ground vehicles are drawn driving round an arc instead of sliding sideways, and each chassis turns at its own rate instead of a rate guessed from its name.

**Why.**
- The simulation snaps a vehicle's facing at each step (`sim/systems/movement.gd:2286-2287`, checked), so the screen is the safe place to show turning.
- The Age of Empires programmer Dave Pottinger wrote that many pathfinders cannot take turn radii into account at all, so games usually slow units for sharp turns instead (opened: https://gamedeveloper.com/programming/coordinated-unit-movement).
- Today the turn rate is guessed from the unit's name (`presentation/view/motion.gd:137-146`).

**How in our game.**
- In the motion step (`motion.gd:251-256`), limit sideways drawn movement for wheeled and tracked ground vehicles (not walkers or Machines).
- Keep the existing 0.3-tile limit on how far the drawing may drift from the true position.
- Replace the name-guessing with a per-unit or per-chassis value. Batch 1 D11's `chassis` setting helps.
- Display only.

**Size.** Small.

**Needs first.** Nothing. The D11 setting is optional. A9, for big battles: this is drawn by the motion layer, which is off above 700 drawn units.

**Risks and unknowns.** A heavy vehicle needs about 1 s for a 90-degree turn, so the 0.3-tile limit, not the arc, probably decides what you see (the reviewer's reasoning, not tested). The drawing drifts further from the true position. The opt-in native drawing copy would need the same change, or must stay off.

**Confidence.** Medium.

**You decide.** The turn rate for each chassis.
