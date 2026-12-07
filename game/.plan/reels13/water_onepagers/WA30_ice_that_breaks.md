# WA30. Winter ice that carries infantry but breaks under heavy vehicles

**Idea in one line.** Frozen river cells get an ice strength. Light units cross freely, but a vehicle over the weight limit breaks the cell, and the cell turns back into water with WA7 and WA8's swimming, stalling and drowning rules.

**Why.**
- **Today winter just turns every river cell into a ford** at match start (`sim/systems/env12.gd:65-73`), so ice is a 0.5 speed tile (`sim/terrain.gd:108-109`). Nothing can go wrong on it.
- Real ice is a classic winter-war risk: light troops cross and heavy armour must find a bridge or test its luck.
- **Advanced Squad Leader**, a board game, treats frozen water as open ground but lets vehicles of 5 tons or more break through. A Company of Heroes 2 developer diary talks about tanks on thin ice, but gives no mechanics.

**How in our game.**
- This is simulation.
- **Ice strength.** A per-cell `ice` byte is set at winter setup from the old water codes: thick over shallows, thin over deep water. These are placeholders.
- **Breaking.** Each water step, every vehicle standing on ice compares its weight with the cell's strength. On failure:
  - the cell's ice goes to 0 and its code goes back to the water band;
  - the cell joins WA5's batched path update;
  - the unit goes straight into WA8's flood counter, or WA7's swim state for foot.
- **Weight** comes from the unit def. Whether our defs carry a mass is unchecked; a weight class field may need adding.
- **Spread.** A broken cell may weaken its neighbours a little, so a column of tanks opens a lane. That is a design choice.
- **The picture.** WA27's shader shows ice. A broken cell gets a crack decal and a splash.

**Pseudocode.**
```gdscript
static func ice_step(w: SimWorld, s: Dictionary) -> void:
	for e in SimIndex.of(w, "unit"):                     # id order, as bridges.gd:91 does
		var c := cell_index(w, e.pos)
		if s.ice[c] == 0: continue
		var wt: int = udef(e).get("weight_class", 0)       # 0 foot .. 5 heavy tank
		if wt * TUNE_ICE_PER_CLASS > s.ice[c]:
			s.ice[c] = 0
			w.map.terrain[c] = s.water_code[c]             # back to its water band
			s.pending_cells.append(c)                      # WA5 batches the path update
			w.emit("IceBroke", {"cell": c, "by": e.id})
```

**Size.** Small.

**Needs first.** WA5, WA7 and WA8. It is useful without WA2: still water is enough.

**Risks and unknowns.**
- **Clumsy deaths.** A path may cross a cell that will break under the unit. Players need to see weak ice (WA26's tag can show it).
- **Missing data.** Weight data per unit is unchecked.

**Seen in.**
- Advanced Squad Leader B21 (VERIFIED).
- PC Gamer Company of Heroes 2 dev diary (VERIFIED, no mechanics given).

**Confidence.** Medium-high.

**You decide.** Should ice be able to break at all? Recommended yes, for vehicles only, with weak ice visible to the player.
