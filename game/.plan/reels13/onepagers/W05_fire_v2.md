# W5. Better fire: grass, wind and rain

**Idea in one line.** The forest fire that already runs in every match also spreads through grass, leans with the wind, dies in wet ground and stops at roads and rivers.

**Why.**
- Fire today spreads only from forest to forest, with no wind (`sim/systems/g4b_mech.gd:26-30`, checked).
- RimWorld: rain puts outdoor fires out and lightning starts them (opened: https://rimworldwiki.com/wiki/Weather). Foxhole: storms make things harder to ignite.
- Fire becomes ground you fight over.

**How in our game.**
- In the existing seeded spread step:
  - add grass as fuel, with a lower chance;
  - weight spread by the W4 wind;
  - lower the chance in wet ground (W10) or storms.
- Burnt grass is only marked, not turned to dirt, so pathfinding is not rebuilt. Burnt forest works as today.
- The fire drawing needs a grass-fire version (`presentation/view/entity_layer.gd:2142-2173`).
- Do not switch on Last Protocol's separate fire system (`sim/systems/fire71.gd`); ours is better.
- It changes match results, so the replay check files are refreshed.

**Size.** One slice.

**Needs first.** W4 and W10 are optional. T9 is needed, or the AI walks into fire.

**Risks and unknowns.**
- Runaway grass fires.
- Flame weapons get much stronger.
- Cost with 500 burning cells is unmeasured.

**Confidence.** Medium-high (code). Medium (balance).

**You decide.** How strong grass fire may be, and whether burnt grass changes anything beyond its look.
