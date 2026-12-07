# T4. Squads stop wasting fire on dying targets

**Idea in one line.** All squads on a side share one list of damage already aimed at each target, so two squads do not both pour fire into a unit that is already dying.

**Why.** Each squad keeps its own list today (`sim/systems/squad_ai.gd:581`, checked), and the score already lowers targets that are taken care of (`:538-539`), so the intent is there. You would see fire spread across threats and fewer wasted volleys.

**How in our game.**
- Make the list per side instead of per squad, written where squads assign fire today (`:612`).
- Entries expire after one think cycle (squads think every 10 ticks, in turns).
- The list lasts across ticks, so it must be saved and included in the replay check (the reviewer's reasoning, not yet confirmed in code).
- Lone units are not covered; T8 handles them.

**Size.** Small.

**Needs first.** Nothing.

**Risks and unknowns.** Squads that think first in each cycle always see an empty list (a small ordering bias).

**Confidence.** Medium.

**You decide.** Nothing.
