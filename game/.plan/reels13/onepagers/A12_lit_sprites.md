# A12. Units lit by muzzle flashes, fires and explosions (blue-sky)

**Idea in one line.** Render a depth picture with each unit sheet, work out surface direction from it, and let flashes, fires and explosions light units from the correct side.

**Why.** This is how Brigador gets solid, lit-looking sprites. It speaks directly to "realistic vividness": a night battle where every blast lights the tanks around it.

**How in our game.**
- Output depth in the same step that renders the hi-def sheet. Only possible for the 135 or so units that have code models with hi-def.
- A custom shader on the unit layer with a small list of lights.

**Size.** Multi-slice. Blue-sky.

**Needs first.** M1 and R2 (a baseline, and the batching rules, because a careless version would multiply draw calls).

**Risks and unknowns.** Memory up an estimated 25-50% per unit. Not available for the roughly 190 units without hi-def sheets (whether they have code models at all is unchecked). Depth tricks must also fit our single, depth-sorted unit layer. It changes the look of the game.

**Confidence.** Medium-low. Start with a one-unit prototype.

**You decide.** Approve the look change.

