# D4. Falling-wall crush

**Idea in one line.** When a wall piece dies, foot soldiers packed against it take crush damage and a short stun. Troops standing on a collapsing wall-walk take fall damage.

**Why.** It punishes hugging the wall and gives a breach a moment of danger. It is GOBILLIONS' own selling point on Steam: "falling rubble can crush attackers".

**How in our game.**
- Deterministic sim change, applied at the moment of death in the wall-death code (`sim/world.gd` destroy).
- Foot units on the wall's tile and the two tiles on its faces take a fixed amount of damage and a short stun, in id order, no random numbers. It adds no saved state (reviewer's reasoning).
- Wall-walk: units already drop to the ground when their wall piece dies (`sim/systems/wallwalk7.gd:7-8`). What may be missing is fall damage. Nobody checked whether some is already applied. Wall-walks exist only on the counter-nanite facility ring.

**Size.** Small. It changes outcomes, so it needs a test and a rules entry.

**Needs first.** Nothing. Pairs with D1 (the look) and D3.

**Risks and unknowns.** Defenders standing at their own wall get hurt too. A blast that kills a row of walls crushes a wide strip. Balance needs a test scene.

**Confidence.** High that it can be built; medium on balance; low on the wall-walk part until the code is read.

**You decide.** Does the crush hurt the wall owner's own troops?

