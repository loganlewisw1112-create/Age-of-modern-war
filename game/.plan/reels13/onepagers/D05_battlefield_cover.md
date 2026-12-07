# D5. Cover from craters, rubble and wrecks

**Idea in one line.** Foot soldiers in shell craters and on rubble get cover in every game mode (wrecks already do).

**Why.** The battle makes its own cover, and the player can read it. Proof: Company of Heroes 1 (craters as cover) and Company of Heroes 3 (bomb craters and destroyed vehicles as infantry cover).

**How in our game.**
- Deterministic sim change.
- Craters already exist and are saved (`sim/systems/combat9.gd:75-108`), but give no cover today. Add a crater check to the cover test (`sim/systems/damage.gd:68-90`), next to the forest check.
- Rubble gets light cover automatically with D3 (like any building, `sim/systems/morale.gd:9`); stronger sandbag-style cover needs a few lines in fieldworks (see D3).
- Wrecks already give light cover in every mode within 1 tile (`sim/systems/morale.gd:9`). Last Protocol adds a wider radius (1.6 tiles) and body piles (`sim/systems/damage.gd:78-91`). The choice is only whether to use the wider radius everywhere.
- The AI and the interface read cover through `fieldworks.cover_at` (`sim/systems/fieldworks.gd:158-172`), which today sees only sandbags and trenches; craters and rubble must be added there too, or the AI will not see the new cover.

**Size.** Small.

**Needs first.** The rubble part needs D3. Craters and wrecks need nothing.

**Risks and unknowns.** Heavy artillery could make cover everywhere. Tune the crater size threshold or cap the bonus.

**Confidence.** High.

**You decide.** Should the wider Last Protocol wreck radius (1.6 tiles instead of 1) apply everywhere?

