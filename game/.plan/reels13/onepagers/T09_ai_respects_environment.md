# T9. The AI avoids fire, thin ice and floods

**Idea in one line.** The AI treats burning ground, thin ice, rising water and winter cold as dangers when it picks routes and positions, the way it already avoids mines and open ground under fire.

**Why.** The environment ideas below (W5 fire, W6 ice, W11 cold, W13 flood) would make the AI look foolish if it walks into them. The environment reviewer listed this as a risk of fire, cold and the flood (W5, W11, W13); ice (W6) is added by the same reasoning. The AI's route planner already adds mines and exposure to its cost (`sim/ai/doctrine/doc_tactical.gd:200-204`, checked), so the hook exists.

**How in our game.**
- Add cost terms to the route planner and to position scoring (`doc_tactical.gd:73-111`) for:
  - burning cells (`sim/systems/g4b_mech.gd:26-33`);
  - ice thickness (W6);
  - flooded cells (W13);
  - shelter from cold (W11).
- Only what the side could know counts, for example fires it can see.
- Ship each term with the hazard it covers.
- It changes match results, so the replay check files are refreshed.

**Size.** Small per hazard.

**Needs first.** T6, and the hazard itself.

**Risks and unknowns.** Units moved by plain pathfinding, not by the AI's planner, still walk into fire. No reviewer ranked this as its own idea; it was put together from their risk lists.

**Confidence.** Medium.

**You decide.** Nothing beyond approval.
