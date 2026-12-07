# WA3. Build the riverbed from the map's existing height levels

**Idea in one line.** Work out each cell's bed height in mm from the map's four height levels, minus a set depth for each water code, so water has banks to stay inside and only spills when a flood rises over them.

**Why.**
- Flowing water needs a ground surface to flow over. The map has one already: `w.map.height` is one byte per cell, holding 0 valley, 1 plain, 2 hill or 3 ridge (`sim/systems/elevation.gd:6`).
- River Dam already shapes a valley around its river: valley 0, banks 1, bluff 2 (`sim/maps/river_dam.gd:122-130`).
- This is the smallest change that makes the map physical. There is no new float layer and nothing new to author for existing maps.
- On River Dam the wet region is roughly 128 x 15 cells, under 2,000 cells. That is cheap to simulate. The figure comes from the map's constants and was not counted.

**How in our game.**
- This is simulation.
- **Build.** At map load, WA1's system builds `bed` once: level x `BED_STEP_MM`, minus a per-code offset for SHALLOW, WATER and DEEP.
- **Banks.** With these numbers the starting water surface is 0 mm, level with the dry valley floor (level 0). So the river stays put at rest, any rise spreads over the valley floor first, and the plain (level 1) is a 1.5 m bank above that. A flood is simply extra depth.
- **Dam break.** Lower the bed of `map.dam_cells` (`river_dam.gd:63`) from road height to riverbed over a few steps, so the wave leaves through the gap. See WA6.
- **Smoothing.** Banks are 1.5 m cliffs at these numbers. If the flow looks blocky, a one-pass integer box filter at load (in a fixed order, so deterministic) softens them.
- **Editor.** The map editor's water tab (`presentation/editor/tab_water.gd`) can later paint bed depth where the defaults look wrong.

**Pseudocode.**
```gdscript
const TUNE_BED_STEP_MM := 1500                    # PLACEHOLDER: mm per height level
const TUNE_DEPTH := {Terrain.FORD: 400, Terrain.SHALLOW: 300, Terrain.WATER: 1200, Terrain.DEEP: 3000}   # PLACEHOLDERS, mm
static func build_bed(map) -> PackedInt32Array:
	var bed := PackedInt32Array(); bed.resize(map.w * map.h)
	for i in map.w * map.h:                       # fixed order
		bed[i] = int(map.height[i]) * TUNE_BED_STEP_MM - int(TUNE_DEPTH.get(map.terrain[i], 0))
	return bed
static func initial_depth(map, bed: PackedInt32Array, i: int) -> int:
	return TUNE_DEPTH.get(map.terrain[i], 0)       # water starts level with the old flat surface
```

**Size.** Small, inside WA1's slice.

**Needs first.** WA1.

**Risks and unknowns.**
- Every number above is a placeholder with no source behind it.
- **Winter order (settled in review).** Winter turns every river WATER cell into FORD at match start (`sim/systems/env12.gd:65-73`). So the water layer is built from the map's codes **before** Env12's winter conversion runs, and the river keeps its real depth. In winter, WA30 then puts ice on top of that water. Real ford cells get 0.4 m (PLACEHOLDER; the wa4 researcher's seed value).
- On tile size: the wa2 researcher found the 7 m figure in `sim/systems/formations7.gd:21`, a formation-spacing constant; the drawn scale is 4 m a tile (`sim/systems/airfield.gd:590`).
- 1.5 m per level is only plausible on a 4 m tile, where it gives a 20 degree bank. At 7 m tiles it would be gentler.
- Maps whose rivers sit on non-valley levels need checking one by one: `coastal_front`, `valley_conquest`, `industrial_heartland`, `last_protocol` and `procedural12`.

**Seen in.** Our own code only (read by the researcher): `elevation.gd:6` and `river_dam.gd:20-60, 114, 122-130`.

**Confidence.** Medium. The method is sound, but the numbers are guesses.

**You decide.**
- Is a tile 4 m or 7 m? This changes the bed step and every speed in WA2.
- Do you accept the placeholder depths for the first build?

**Decided (on the owner's instruction, judge panel; see `00_WATER_APPROVAL_CHECKLIST.md`).** A tile is 4 m (`GAME_FACTS.md`, `airfield.gd:590`; `formations7.gd` 7.0 is formation spacing only). The placeholder depths are accepted for the first build and tuned in playtest.
