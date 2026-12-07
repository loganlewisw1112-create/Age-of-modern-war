# W10. Wet ground and vehicle tracks

**Idea in one line.** Storms and rivers leave wet ground that slows vehicles and slows fire, and vehicles leave tracks pressed into the ground.

**Why.**
- RimWorld rain slows movement and puts out fires (opened: https://rimworldwiki.com/wiki/Weather).
- Foxhole mud makes vehicles much heavier (opened: https://foxhole.wiki.gg/wiki/Weather).
- Tracks give a scouting clue and a battle-worn look. Persistent tracks in Company of Heroes 2 could not be confirmed (pages failed), so tracks rest on readability alone.

**How in our game.**
- **Step 1, wetness:**
  - Save a per-cell wetness value, like the existing burnt-ground record (`sim/systems/g4b_mech.gd:33`).
  - Apply it in the once-a-second weather step, the same way the mud check works (`sim/systems/env12.gd:96-111`), so native pathfinding is untouched. Units will not path around wet ground.
  - Today that mud check runs only in matches set to the mud season, and a match has one season: summer, winter, mud or storm (`sim/systems/env12.gd:3, 19, 86`). Storm matches need a new wet-ground step, so step 1 may be more than one slice.
  - It changes match results, so the replay check files are refreshed.
- **Step 2, tracks (display only):** collect tracks per map chunk and redraw chunks in batches (`presentation/view/terrain_layer.gd:1029-1035`). Share the store with batch 1 R5 (baked ground marks).

**Size.** One slice per step. Step 1 may need more, because storm matches need a new wet-ground step.

**Needs first.** W1 (visible storms). R5 for tracks.

**Risks and unknowns.**
- Balance.
- Redrawing chunks too often costs time (unmeasured).

**Confidence.** Medium.

**You decide.** Should units also path around wet ground? That needs pathfinding work.
