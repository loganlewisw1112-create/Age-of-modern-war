# T2. Retreating units take the covered route

**Idea in one line.** Broken or falling-back units go around open ground instead of running straight back through the enemy's fire.

**Why.** Today a broken unit runs straight to the nearest headquarters or depot (`sim/systems/morale.gd:666-700`, checked), often through the killing zone. You would see sensible routs, and more broken units survive to rally.

**How in our game.**
- For broken units and for `fall_back` (`sim/systems/squad_ai.gd:1327`), replace the straight path with waypoints from the AI's existing threat-aware route planner (`sim/ai/doctrine/doc_tactical.gd:200-204`).
- It only uses enemies that the retreating unit's side can see (`:357`), so it stays fair under fog.
- The goal stays the nearest headquarters or depot, unless a covered friendly spot is closer.
- Cap route requests per tick, so a mass rout does not slow the game down.
- Script only. It changes match results, so the replay check files are refreshed.

**Size.** Small.

**Needs first.** T6 (the shared threat check); they can ship together. It shares route code with batch 1 D6 (breach memory).

**Risks and unknowns.** Route cost in a 10,000-unit rout is unmeasured.

**Confidence.** Medium-high.

**You decide.** Nothing.
