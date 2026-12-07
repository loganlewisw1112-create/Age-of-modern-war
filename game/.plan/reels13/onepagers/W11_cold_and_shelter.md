# W11. Cold and shelter in winter (opt-in)

**Idea in one line.** In winter matches, soldiers in the open slowly lose accuracy and speed; buildings, vehicles, trenches and fires warm them.

**Why.**
- Company of Heroes 2 soldiers must stay near fires or garrison buildings or die (opened: https://kotaku.com/cold-is-the-deadliest-weapon-in-company-of-heroes-2-5928614).
- Foxhole soldiers freeze and warm up at fires, bunkers, trenches, vehicles and buildings (opened: https://foxhole.wiki.gg/wiki/Weather).
- Winter becomes a decision, not just a look.

**How in our game.**
- In a new winter step inside env12's once-a-second weather pass (`sim/systems/env12.gd:82-111`; today that pass has only storm and mud steps).
- Shelter comes from:
  - garrison state (`sim/systems/morale.gd:142`);
  - cover class (`:139`);
  - nearby fires.
- A mild effect only: no deaths unless you choose. A frost tint is drawn on screen.
- It changes winter match results, so the replay check files are refreshed.

**Size.** One slice.

**Needs first.**
- W2.
- A setting to switch it on.
- T9, so the AI seeks shelter.

**Risks and unknowns.**
- Today a match has one season: summer, winter, mud or storm (`sim/systems/env12.gd:3, 19`). A winter match has no storms, so cold that comes only with storms needs storms added to winter; otherwise the cold applies in every winter match.
- More micromanagement for the player.
- Per-unit cost at high counts is unmeasured.

**Confidence.** Low-medium.

**You decide.** Keep it opt-in, as proposed, or make it always on? Can the cold kill, and should winter matches also get storms?
