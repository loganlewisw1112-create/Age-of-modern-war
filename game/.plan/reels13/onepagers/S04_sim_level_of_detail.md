# S4. Cheaper simulation for far-away idle units

**Idea in one line.** Units far from any enemy, with nothing to do, update much less often; units on a long march just follow their known path.

**Why.** Distant armies would cost little, so big battles stay fast. Our own engineering notes name this as the only route past the small exact cuts. Factorio got 15% overall from a similar change to its robots.

**How in our game.**
- The tier system exists (`sim/systems/tiers.gd:35-49`), with the movement part switched off until a known bias is fixed. Fix that first, then switch it on and add a dormant tier.
- Hard rule kept: a unit near any enemy always gets full simulation, and nothing the player could see may change (`docs/CONTRACTS_G3b.md:10`).
- It does change exact outcomes, so new reference results are needed. It stays replay-safe because the tier state is saved.

**Size.** One slice to multi-slice.

**Needs first.** M1.

**Risks and unknowns.** Medium determinism risk. Gain is only estimated: maybe 15-35% of movement and supply cost in 10k march scenes; small in a 2k all-out fight where nearly every unit is near an enemy.

**Confidence.** Medium.

**You decide.** Approve new reference results. Whether 10k march scenes matter while the 10k target is parked.

