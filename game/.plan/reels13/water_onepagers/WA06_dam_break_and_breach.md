# WA6. Dam breaks and breaches: the wall comes down and the reservoir really drains

**Idea in one line.** A destroyed dam or bridge lowers the ground under it, and the water simulation does the rest. The reservoir pours through the gap, the wave crosses the plain at a believable speed, and units downstream get seconds of warning instead of dying in a rectangle.

**Why.**
- **Last Protocol today.** The dam blow flips a rectangle of cells to SHALLOW at once, and destroys every Machine-faction unit in it with cause `lp_flood` (`sim/systems/lp_world.gd:312-341`). Nothing flows, and there is no warning.
- **Bridges today.** A ruined bridge writes WATER and nudges or drowns units (`sim/systems/bridges.gd:67-108`).
- With WA2's flowing water, a breach is just "the bed is lower here now". The physics produces the flood, its speed and its reach.
- **Real numbers for a 3 m deep reservoir.**
  - Textbook (Ritter, no friction): the front runs at 2√(g·h0) = 10.9 m/s, and the depth at the dam site settles at 4/9 of h0 = 1.33 m. The page that was read gives the formulas; these two numbers were worked out from them by the researcher.
  - A 2022 lab study on a rough bed (Nielsen et al.) measured fronts at about 43 percent of Ritter. That is one lab, so it is not a general rule.
  - Our pipe model's waves move at about 6.3 m/s (WA2), about 58 percent of Ritter. That is the researcher's own derivation, not a measured front. If it holds, it sits inside the 40-100 percent band and should feel right. WA12's test checks it.

**How in our game.**
- This is simulation.
- **One breach rule.** It sets `bed[c]` down to the river bed (a data value) and leaves `depth[c]` at 0. The reservoir fills the gap itself, so no water is created. Setting the depth to the neighbour's level would make water from nothing.
- **Ramp.** Lower the bed over a few water steps rather than at once. That gives a gentler, more readable surge. The ramp length is data.
- **When it happens.** A bridge is ruined inside `w.destroy` (`sim/world.gd:1010` calls `Bridges.on_destroyed`), usually from Combat, which runs after Movement in `SYSTEM_ORDER` (`sim/world.gd:180`). So the ruin only appends a breach to a queue, and the water system applies the queue at the start of its next step. That is deterministic, and the short delay is invisible.
- **River Dam.** The dam is `map.dam_cells`, a 4-wide ROAD causeway (`sim/maps/river_dam.gd:59-67`). The map header calls it "not destructible". A breach needs a new destructible dam-segment entity, which is a design decision, not just code.
- **Last Protocol.** The scripted blow (`lp_world.gd:312-341`) becomes a breach. Units die by WA7's drowning and sweeping instead of the rectangle. The `LpDamBlown` event still fires for the UI.
- **The picture.** WA19 draws the pouring sheet and WA20 the bright front, both from the same depth and flow.
- **Warning time (arithmetic, not measured).** A front at about 6 m/s crosses 30 tiles (120 m) in about 20 s. Sirens and UI pings can key off the queued breach.

**Pseudocode.**
```gdscript
# Bridges / dam damage (end of tick): queue only
static func queue_breach(w: SimWorld, cells: PackedInt32Array, invert_mm: int) -> void:
	w.sys_state[KEY].breach_q.append({"cells": cells, "to": invert_mm, "steps": TUNE_BREACH_STEPS})
# Water13.tick, before WA2's pass 1, at a water step
static func apply_breaches(s: Dictionary) -> void:
	for br in s.breach_q:                                   # queue order = event order, deterministic
		for c in br.cells:
			var gap: int = s.bed[c] - br.to
			s.bed[c] -= gap / maxi(1, br.steps)             # gap >= 0, so "/" is a floor here
			wake_chunk_of(s, c)
		br.steps -= 1
	s.breach_q = s.breach_q.filter(func(br): return br.steps > 0)
```

**Test (goes in WA12).**
- Set up a 3 m reservoir with 40 dry tiles beyond it, with friction 0. Record where the front is each second and compare it with Ritter. Total volume must stay exactly the same.
- Expect a gap at shallow depths (WA2's wave-speed note). That gap is the evidence for WA2's "You decide".
- Then tune friction so the front lands at 40-100 percent of Ritter.

**Size.** One slice. The River Dam destructible dam adds a little map work.

**Needs first.** WA2, WA3 and WA4. WA7 for what happens to units.

**Risks and unknowns.**
- An instant full-height breach is the harshest case for the limiter and can slosh. The ramp avoids it.
- A breach far upstream may need the whole valley awake at once. That is the worst case for cost, and it is unmeasured.
- Changing Last Protocol's blow changes that mode's balance and its replays.

**Seen in.**
- Ritter and Stoker dam-break solutions in the tilupy docs (VERIFIED).
- Nielsen et al., J. Fluid Mech. 2022, lab fronts (VERIFIED).
- Timberborn dams and floodgates, from the fan guide (VERIFIED, gameplay only).
- Oxygen Not Included's wall damage by liquid pressure on its wiki (VERIFIED, older values).

**Confidence.** High for the method. Medium for the feel until the test runs.

**You decide.**
1. Should River Dam's dam be destructible? If yes, by what (artillery, demolition charges, a set amount of damage)?
2. Should Last Protocol's scripted blow switch to real water? It would no longer be an instant rectangle kill.
3. Instant breach, or a ramp of a few seconds? A ramp is recommended.

**Decided (on the owner's instruction, judge panel; see `00_WATER_APPROVAL_CHECKLIST.md`).** 
1. Yes: River Dam's causeway becomes dam-segment entities with hit points, added as valid targets of the engineering breach order (today it targets enemy buildings, walls and bridges only, `engineering.gd:14-15`). Demolition charges and heavy artillery or air bombs break them; small arms never do. The River Dam conversion also impounds the reservoir (crest raised; upstream starts one level, 1.5 m, above the downstream river), because today the whole valley is level 0 and a breach would release nothing.
2. Yes: Last Protocol's blow becomes a real breach of Kessel Dam with its reservoir impounded above the flood valley (both are level 0 today). Keep LpDamBlown and the route closure. Foot units die by WA7, vehicles by WA5's stranded rule, hover and air are unaffected. Refresh the Last Protocol replays.
3. A ramp of a few seconds.
