# WA9. Boats ride the current, landing craft beach at their real draft, and rough seas swamp small swimmers

**Idea in one line.** A boat's ground speed is its own speed plus the river's current, so downstream is fast and upstream is slow. Landing craft run in until their keel touches, drop the ramp, and troops wade ashore through the actual depth. A storm raises the sea state, and low-sided swimmers slowly fill with water and sink if they stay out too long.

**Why.**
- **Ships ignore water today.** Naval, small boat and hover classes move at 1.0 on any water and ignore height (`sim/terrain.gd:101-102`). There is no current, no draft and no sea.
- **Current.** Navigators call it "set and drift": the course you actually make good is your own vector plus the current's.
- **Real landing depths.**
  - The British LCA was designed to land men "wet only up to their knees", in about 46 cm of water.
  - Tank landing craft had to unload vehicles in under about 0.76 m.
  - A Higgins boat drew 0.66 m at the bow, and could unload, back off and return in 3-4 minutes.
- **Real sea danger.** DD swimming tanks had about 0.9 m of freeboard and were designed for 0.3 m waves. On D-Day the waves were about 1.8 m, and 27 of 29 launched off Omaha sank. Douglas sea scale: state 3 is 0.5-1.25 m, state 4 is 1.25-2.5 m.

**How in our game.**
- This is simulation.
- **Current.**
  - WA2 gives each wet cell a current in mm/s.
  - **Along the heading:** goes into the per-mover speed hook beside `Pace71.speed_mult` (`sim/systems/movement.gd:1299-1302`).
  - **Sideways:** a scalar can't push sideways, so a small position nudge handles it, like WA7.
  - **Pathing:** naval pathing should read the same current so the route planner knows upstream is slower.
  - **Narrow channels:** a drying river changes the naval channel mask (`terrain.gd:144-152`), through WA5's batched update.
- **Beaching.**
  - Add `draft_mm` to boat defs.
  - A `beach` order paths to the nearest SHALLOW or BEACH cell with depth ≤ draft.
  - Unloading places cargo on the cell in front of the ramp, only where depth ≤ the cargo's own wading or fording limit (WA7 and WA8).
  - Then the boat backs off.
  - The amphibious crawler already has `cargo_slots` (`content/g5/naval.json:27`).
- **Sea state.**
  - Set an integer 0-5 per match from the season and the storm timer (`sim/systems/env12.gd:60-75`). Calm sets 1, storms raise it to 3-4.
  - Each sea state has a wave height.
  - A floating vehicle whose `freeboard_mm` is below the wave height gains water each step. Past a limit it sinks. In calmer water it drains.
  - No dice: the outcome is deterministic and readable, and the player sees the "taking water" icon first.
- **The picture.** WA24 rocks the ships by the same sea state.

**Pseudocode.**
```gdscript
const SEA_WAVE_MM := [0, 0, 300, 875, 1875, 3250]      # index = Douglas sea state, band mid-points (0-1 taken as flat): PLACEHOLDERS
static func boat_step(w: SimWorld, s: Dictionary, e: Dictionary, df: Dictionary) -> void:
	var c := cell_index(w, e.pos)
	e.current_mm_s = current_along(s, c, e.heading_q8)        # read by the speed hook, integer
	if e.get("afloat", false) and df.get("freeboard_mm", 0) > 0:
		var gap: int = SEA_WAVE_MM[w.sys_state.env12.get("sea", 0)] - df.freeboard_mm
		e.ship_water = maxi(0, e.get("ship_water", 0) + (gap / 100 if gap > 0 else -2))
		if e.ship_water > TUNE_SWAMP_LIMIT: w.destroy(e.id, "swamped", SimWorld.NEUTRAL)
static func can_unload_at(s: Dictionary, c: int, cargo_df: Dictionary) -> bool:
	return s.depth[c] <= cargo_df.get("ford_mm", 0)
```

**Size.** One slice for the current and beaching. Sea state is small on top.

**Needs first.** WA1, WA2, WA7 and WA8. Sea state also needs WA24 so players can see it.

**Risks and unknowns.**
- Path costs that change with the current may make boats re-plan. Batch it the WA5 way.
- `sea` is a new key in Env12's saved state, which changes replays of storm maps.
- Landing craft defs already carry `beach_unload: true`, and Mobility times their unloading (`sim/systems/mobility.gd:20-22, 391`). How close to shore they must be today was not checked.
- Our naval speeds are game values, not real m/s (`naval.json`, 1.6 to 4.6), so the current's coupling factor is a tuning value.

**Seen in.**
- Wikipedia pages read by the researchers (VERIFIED): set and drift, Higgins boat, landing craft, DD tank, Douglas sea scale.
- Advanced Squad Leader B21: boats drift in moderate current (VERIFIED).
- Crossfire tabletop drift rules (VERIFIED).
- The Godot "Top-Down Water 2D" post, where one depth map drives both the picture and boats running aground (VERIFIED, unreleased).

**Confidence.** High for current and beaching. Medium for sea state.

**You decide.**
1. Should storms be able to sink swimming vehicles and small boats? This is the D-Day lesson. Recommended: yes, with a visible warning first.
2. Do landing craft need to beach at their real draft (the slower, realistic option)? If yes, should this replace today's timed `beach_unload` (hovercraft and G5 beach carriers) or add to it? The alternative is to keep unloading as it is now.
