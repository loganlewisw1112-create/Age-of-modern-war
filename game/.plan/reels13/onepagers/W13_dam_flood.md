# W13. Blow the dam on River Dam (blue-sky)

**Idea in one line.** The dam on the River Dam map can be breached late in the match; the valley floods, cutting crossings and drowning anyone caught there.

**Why.** It is a set piece that changes the map mid-battle. The dam is "not destructible" today (`sim/maps/river_dam.gd:4-5`, checked). RimWorld floods low ground in heavy rain, and walls hold the water back (opened: https://rimworldwiki.com/wiki/Weather).

**How in our game.**
- On a breach, over several ticks, turn the lowest valley cells (height level 0) into shallow water, then water.
- Use the same batched ground change the forest fire uses (`sim/systems/g4b_mech.gd:640-656`).
- Units in the water use the bridge-collapse swim-or-drown rule (`sim/systems/bridges.gd:19`).
- The ground has only 4 height levels (`sim/systems/elevation.gd:25`), so the flood is valley-only, in one or two steps.
- It changes that map's results, so the replay check files are refreshed.

**Size.** Multi-slice.

**Needs first.**
- A design for when and how the dam breaks.
- T9 (the AI retreats from rising water).

**Risks and unknowns.**
- Rebuilding pathfinding for thousands of cells is unmeasured.
- Stranded AI.
- Map balance.

**Confidence.** Low-medium.

**You decide.** Should River Dam get a destructible dam at all?
