# WA7. Soldiers in water: wade, slow down, swim, get swept away, drown on a timer

**Idea in one line.** Foot units read the depth and current under them. They slow as water rises toward the waist, cannot walk past about 1 m, switch to a slow swimming state above that, are pushed downstream when depth times speed gets too high, and drown only after a breath timer runs out.

**Why.**
- **Today drowning is instant and binary.** A ruined bridge nudges units off or destroys them as "drowned" (`sim/systems/bridges.gd:19, 90-108`), and the Last Protocol flood kills a whole rectangle (`lp_world.gd:332-338`). Foot units can't enter WATER or DEEP at all (`sim/terrain.gd:67`), so nobody ever swims.
- A timer gives a rescue window: a bridge repair, a boat, pulling back. Sweeping makes a flood dangerous in a way the player can see coming.
- **Real anchors (all opened by the researchers).**
  - **Walking limit.** The US Army engineer ford table gives 1.0 m as the maximum ford depth for troops on foot on a hard bottom. The table's columns came out scrambled, so this is likely, not certain.
  - **Still-water limit.** Flood guidance says wading becomes "difficult and dangerous" above 1.2 m of still water, or 0.8 m/s of shallow flow.
  - **Depth times speed (D x V), for adults.**
    - Below 0.6 m²/s is low hazard.
    - 0.8 is the working limit for trained, equipped people.
    - Above 1.2 is "not safe for standing".
    - An 80 kg man was tipped over at about 1.4 m²/s in flume tests.
  - **Wading cost** (a 2025 study, unloaded). Walking at the same effort as on land gets you about 0.38 of land speed at the knee (0.5 m), 0.32 at the hip (0.85 m) and 0.2 at 1.1 m. The study gives speeds in m/s; these fractions assume a land pace of 1.3 m/s, which is the researcher's figure, not the study's.
- No source gives a wading limit for a soldier carrying a full combat load. The numbers above are for unloaded people, so they are a floor for the slowdown.

**How in our game.**
- This is simulation.
- **Passability and speed.** These come from WA5's depth bands. Each band is a terrain code, so the per-class speed table (`sim/systems/movement.gd:331-338`) and the native nav both use them with no Rust change.
- **Foot row (PLACEHOLDERS from the anchors).**

  | Depth | Speed |
  |---|---|
  | 0 | 1.0 |
  | 0.5 m | 0.5 |
  | 0.85 m | 0.35 |
  | 1.0 m | 0.25 |
  | Above 1.0 m | Swim band: 0.15 |

  The swim band must stay a small positive value. The native mover freezes a unit whose own cell has speed 0 instead of moving it out (`native/rts_core/src/advance.rs:71-86`). A unit pushed into deep water would then be stuck forever.
- **Pathing.** Paths for foot treat swim bands as very expensive, so units wade around rather than swim unless ordered.
- **Swimming.** A per-unit `swim` counter goes up each water step in a swim band and down 4x as fast out of it. At the limit the unit is destroyed as "drowned", the same call as today. While swimming the unit cannot fire. A swimmer could later set the existing `submerged` key that the targeting code already reads (`find.rs:53, 67`), but that key belongs to submarines today.
- **Sweeping.**
  - Compute `hazard = depth_mm x speed_mm_s / 1000`, so 1000 means 1 m²/s.
  - Above the class limit, nudge the unit one step along the current.
  - Direct position writes must call `HotState.touch` as Bridges does (`bridges.gd:103`). Nudge in power-of-two steps, so the float positions stay identical on every CPU.
  - The nudge code lives in Movement (or a small helper beside it), not in `water13.gd`. The water system itself stays float-free, as WA12's lint requires. It only hands Movement an integer direction and step count.
- **No flicker.** Enter swimming at 1.1 m and leave below 1.0 m. A Godot depth-map demo uses 1.2/1.0 the same way.
- **Order.** This runs as part of the water system, after the water step and before Movement, visiting units in id order (`SimIndex.of(w, "unit")`).

**Pseudocode.**
```gdscript
const FOOT_SWEEP := 800          # milli m^2/s: PLACEHOLDER, the trained-worker limit
const SWIM_ENTER_MM := 1100; const SWIM_LEAVE_MM := 1000
const DROWN_STEPS := 100         # 20 s at 5 Hz: PLACEHOLDER
static func foot_in_water(w: SimWorld, s: Dictionary, e: Dictionary) -> void:
	var c := cell_index(w, e.pos)
	var d: int = s.depth[c]
	var sw: bool = e.get("swim_on", false)
	sw = d >= SWIM_ENTER_MM if not sw else d >= SWIM_LEAVE_MM
	e.swim_on = sw
	e.swim = mini(e.get("swim", 0) + 1, DROWN_STEPS + 1) if sw else maxi(0, e.get("swim", 0) - 4)
	if e.swim > DROWN_STEPS:
		w.destroy(e.id, "drowned", SimWorld.NEUTRAL); return
	var v := speed_mm_s(s, c)                                # integer, from WA2
	if d * v / 1000 > FOOT_SWEEP:
		e.pos += flow_dir_step(s, c) * SWEEP_STEP           # SWEEP_STEP is a power of two, in tiles
		HotState.touch(w, e.id)
```

**Size.** One slice.

**Needs first.** WA1, WA2 and WA5.

**Risks and unknowns.**
- Every foot number above is a placeholder taken from real, unloaded, civilian or engineer data. Game feel may want softer values.
- `e` is a dictionary here for clarity. The real unit store and how the native path reads `swim` are unchecked.
- The swim-exit rule (always path toward the nearest wadeable cell) needs a test with a unit dropped mid-river.

**Seen in.**
- Army ford table EN5621 (VERIFIED, columns scrambled).
- FM 3-90.12, which has no foot depth (VERIFIED).
- WRL 2014 flood hazard report (VERIFIED).
- UK Environment Agency report, the Abt 1.4 m²/s figure (VERIFIED).
- Ivaniski-Mello 2025 wading study (VERIFIED).
- Dwarf Fortress depth levels (VERIFIED).
- The Vav Labs depth-map article (MIT, VERIFIED).

**Confidence.** High for the mechanism. Medium for the numbers.

**You decide.**
1. How hard is the current on soldiers? Swept at 0.8 m²/s (the trained-worker limit, recommended) or at 1.2 (the "not safe for standing" line)?
2. How long can a soldier stay afloat before drowning? 20 s is a placeholder.

**Decided (on the owner's instruction, judge panel; see `00_WATER_APPROVAL_CHECKLIST.md`).** 
1. Swept at 0.8 m²/s.
2. 20 s afloat, tuned in playtest.
3. Until WA30 exists, water under unbroken winter ice is ignored (frozen rivers carry infantry); foot units on ice that breaks enter the swim state.
