# WA29. Rivers that actually flow: a source upstream, a drain downstream, warmed up before the match

**Idea in one line.** Each river gets a fixed inflow at its upstream map edge and a drain at the downstream edge. At match setup the water simulation runs a fixed number of steps in silence until the river settles, so the first tick already has a real current. Storms raise the inflow, and winter freezes it.

**Why.**
- A river with a direction makes upstream and downstream matter:
  - boats drift (WA9);
  - fords get dangerous when the current is fast (WA7, WA8);
  - foam and flow maps move the right way (WA15, WA20).
- **Timberborn** rivers work exactly this way: sources add water at a fixed rate and map edges drain it.
- **River Dam's river is point-symmetric** (`sim/maps/river_dam.gd:46`). If sources and drains mirror each other, the current is symmetric too and stays fair. Check this per map.

**How in our game.**
- This is simulation.
- **Map data.** Each map lists `river_sources` (edge cells plus inflow, in mm of depth per step) and `river_drains` (edge cells that remove water above a level).
- **Warm-up.** At setup, beside Env12's setup (`sim/systems/env12.gd:57-73`), run WA2 for a fixed count, about 600 steps.
  - There is no randomness and the count is fixed, so every machine gets the same river.
  - Then mark settled chunks asleep, except the river band, which stays awake because it keeps flowing.
- **Seasons.**
  - Storm doubles the inflow while it lasts (`env12.gd:51-53`).
  - Winter already turns river WATER into FORD at the start (`env12.gd:65-73`). With flowing water, winter instead sets inflow to 0 and freezes the current. WA30 adds ice that can break.
- **Map editor.** The water tab (`presentation/editor/tab_water.gd`) gets source and drain brushes later.
- **Cost.** A permanently awake river band is the steady cost. On River Dam it is under about 2,000 cells (WA3).

**Pseudocode.**
```gdscript
static func setup_river(w: SimWorld, s: Dictionary) -> void:
	for k in TUNE_WARMUP_STEPS:                     # e.g. 600, fixed, no randomness
		apply_sources_and_drains(w, s)
		Water13.step(s, w.map.w, w.map.h)
	s.awake_force = river_band_chunks(w)            # stays awake; everything else may sleep
static func apply_sources_and_drains(w: SimWorld, s: Dictionary) -> void:
	var mult := 2 if Env12.storm(w) else (0 if Env12.season(w) == "winter" else 1)   # env12.gd:46, 51
	for src in w.map.river_sources:                 # map order, fixed
		s.depth[src.cell] += src.mm_per_step * mult
	for dr in w.map.river_drains:
		s.depth[dr.cell] = mini(s.depth[dr.cell], dr.keep_mm)
```

**Size.** Small on top of WA2.

**Needs first.** WA1, WA2, WA3 and WA4.

**Risks and unknowns.**
- **Warm-up time.** On a 256x256 map this is unmeasured. If it is slow, bake the settled river into the map file instead.
- **Map balance.** A river that is too strong blocks fords for the whole match. Inflow is a per-map tuning value.

**Seen in.**
- Timberborn fan water guide (VERIFIED).
- Cities: Skylines dev diary 6: rivers from source to delta, with a flow overlay (VERIFIED).
- Contraptioneer devlog: flow maps rebuilt only when the water shape changes (VERIFIED).

**Confidence.** High.

**You decide.** Nothing now. Each map's river strength is tuned when the map is converted.
