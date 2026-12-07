# WA5. Rising and falling water changes the paths, with a margin and one batched update

**Idea in one line.** When water depth crosses a band, a cell's terrain code changes (dry to SHALLOW to DEEP, or back). It only flips with a margin, so it doesn't flicker, and all flips in a step go to the pathfinder in one call.

**Why.**
- Everything that moves already reads the terrain code: speeds (`sim/terrain.gd:100-120`), naval channels (`:144-152`) and the native nav copy. Writing codes from depth makes floods change the match with no change to movement.
- The repo already has the right hook. `Movement.on_cells_changed` (`sim/systems/movement.gd:2825`) rebuilds only the touched cells and re-paths only units whose path crosses one.
- Without a margin, a lake edge with millimetre ripples would flip cells every step and thrash the pathfinder.

**How in our game.**
- This is simulation.
- **Bands.** Bands are in mm and cells enter high and leave low:
  - SHALLOW: enter at 150, leave at 100.
  - Vehicle-ford band: enter at 600, leave at 450.
  - DEEP: enter at 1200, leave at 1000.
- **Recommended upgrade: depth bands as their own terrain codes.** WA7 and WA8 need limits at many depths: cars 0.3 m, trucks 0.75 m, foot 1.0 m, tanks 1.2 m, kits 2.4-5 m. Three codes can't express that.
  - Codes 17-255 are unused; our codes run 0-16, `sim/terrain.gd:7-30`.
  - So give water about 16 depth-band codes, for example 64-79, with edges at the real limits (0.15, 0.3, 0.5, 0.75, 0.85, 1.0, 1.1, 1.2, 1.5, 2.4, 3, 4, 5 m and so on). The 0.85 m edge is WA7's hip-depth speed step.
  - Each move class's row in the speed table (`movement.gd:331-338`) then says how fast it goes in each band, or 0 for "can't".
  - The native nav already keeps 256 entries per class (`nav.rs:197-199`), so this needs no Rust change, and both paths stay identical.
  - A fording kit becomes a switch to a "kit" class row (WA8).
  - **Cost:** every place that tests for water codes must learn the new range: `is_water` (`terrain.gd:51-52`), `passable` (`:58-78`), `speed_mult` (`:112-117`), the naval channel mask (`:146` on), and the view's `fx61_core.gd:125-126`. Building stays blocked, because `buildable` (`:125-126`) allows only four land codes.
  WA7 and WA8 set the real per-unit limits.
- **Never written.** Bridge cells and dam cells keep their codes.
- **Cost of a call.** The native nav has no per-cell setter, so each call rebuilds it ("a few ms of Rust", comment at `movement.gd:2817-2823`). Batch the flips and call at most about twice a second.
- **Avoid the slow GDScript path.** The old `on_terrain_changed` took about 130 ms on Last Protocol (comment at `sim/systems/fissures7.gd:760`), so never use it per step.
- **Naval channels.** The channel mask is rebuilt over the whole map when it is dropped (`movement.gd:429-436, 2838-2848`). Rebuild only windows near changed cells.
- **Stranded units.** Units standing in a cell that becomes impassable reuse the Bridges pattern: nudge to the nearest free cell, or drown (`sim/systems/bridges.gd:95-107`).

**Pseudocode.**
```gdscript
const UP := [150, 600, 1200]; const DOWN := [100, 450, 1000]     # mm, PLACEHOLDERS
static func apply_to_terrain(w: SimWorld, s: Dictionary) -> void:
	for i in s.changed_cells:                                    # ascending
		var now: int = w.map.terrain[i]
		var want := band_with_margin(now, s.depth[i], s.land_code[i])
		if want != now:
			w.map.terrain[i] = want
			s.pending.append(i)
	if not s.pending.is_empty() and w.tick % TUNE_NAV_EVERY == 0:   # e.g. every 10 ticks
		Movement.on_cells_changed(w, s.pending)
		s.pending.clear()
```

**Size.** One slice. It also needs a replay refresh, because paths change.

**Needs first.** WA1 and WA2. Build it with placeholder bands first; WA7 and WA8 tune the final band edges.

**Risks and unknowns.**
- Re-pathing thousands of units in a big flood. The "only paths that cross a changed cell" filter limits it, but the cost is unmeasured.
- `w.map.terrain` is shared copy-on-write with the render snapshot (`sim/render_snap.gd:335`), so each write step copies about 64 KB.
- `land_code` (what a cell was before it flooded) must be stored, so land comes back as the right kind.

**Seen in.**
- Amit Patel's notes on moving obstacles: replan only when the change touches the path (VERIFIED).
- Our own fissure and crater code, which uses the same hook.

**Confidence.** High. This reuses tested machinery.

**You decide.** Should we use the 16 depth-band codes (recommended, needed for real per-vehicle fording) or keep 3 coarse codes plus a per-unit check? With only 3 codes, paths don't know about the limits: a unit plans a route and then stops at the water's edge.

**Decided (on the owner's instruction, judge panel; see `00_WATER_APPROVAL_CHECKLIST.md`).** 16 depth-band codes. No Rust change: nav keeps a 256-entry terrain table per move class (`nav.rs:196`). Until WA30 exists, water under unbroken winter ice is ignored here (approved W6 owns ice); a cell whose ice breaks joins the batched path update.
