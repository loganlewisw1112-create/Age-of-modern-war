# WA10. Rain in the simulation: wet ground, puddles, mud that slows vehicles, rivers that rise

**Idea in one line.** During a storm, every land cell gets wetter a little at a time and dries by soaking in at a rate set by its ground type. Wet ground slows off-road vehicles, puddles show where they formed, and runoff next to rivers feeds the water simulation so rivers rise.

**Why.**
- You asked for rain, puddles and mud.
- **Today mud is a flat slow.** The "mud" season slows every off-road vehicle by the same amount (`sim/systems/env12.gd:96-111`), and storms only cut sight. There is no rain in the simulation at all.
- **Last Protocol** has wind and fog only. A code comment waits for Weather71 to "grow a rain channel" (`sim/systems/last_protocol.gd:689`).
- **Real basis for soak-in rates.** The SCS curve-number method groups soils by how fast water soaks in:

  | Soil group | Soak-in rate |
  |---|---|
  | A | above 7.6 mm/h |
  | B | 3.8-7.6 mm/h |
  | C | 1.3-3.8 mm/h |
  | D | under 1.3 mm/h |

  The source names only groups A to D. Matching them to our ground (sand soaks fastest, clay slowest, roads shed water at once) is our own reading.

**How in our game.**
- This is simulation, and it is cheap on purpose.
- **Data.**
  - A new `wet` byte per cell (0-255, mm of standing water) in WA1's saved state.
  - Land cells do **not** join WA2's flowing grid, which would wake the whole map in every storm.
- **Every 8th tick.** In a storm, add rain to each land cell up to a cap. Then subtract that ground type's soak-in rate, a table per terrain code.
  - Roads and hard ground drain at once.
  - BEACH soaks fast.
  - Grass and dirt are in between.
- **Runoff.** A land cell next to a water cell passes part of its water into that water cell's depth. In a long storm the river rises a little and can spill through WA2 and WA6.
- **Mud.** Off-road vehicles on cells with `wet` above `MUD_MM` slow, through the same speed hook as WA9. This replaces the flat `mud12`. Whether foot soldiers slow too is your decision (below).
- **Where rain comes from.**
  - **Base maps:** Env12's storm state (`env12.gd:51-53`).
  - **Last Protocol:** a new Weather71 rain channel, with intensity 0-3 from its own schedule.
- **The picture.** WA14 uploads `wet`. WA27 darkens wet ground and draws puddles. WA21 draws rain rings on puddles and water.

**Pseudocode.**
```gdscript
const RAIN_MM := 2                   # per 8 ticks at full storm: PLACEHOLDER
const RAIN_CAP_MM := 80; const MUD_MM := 20
static func rain_tick(w: SimWorld, s: Dictionary) -> void:
	if w.tick & 7 != 0: return
	var r := RAIN_MM * rain_level(w)          # 0..3 from Env12 storm or the Weather71 rain channel
	for i in s.wet.size():                   # ascending, fixed
		var code: int = w.map.terrain[i]
		if Terrain.is_water(code): continue
		var v: int = mini(int(s.wet[i]) + r, RAIN_CAP_MM)
		v = maxi(0, v - SOAK_MM[code])        # per-code table in a data file
		if v > RUNOFF_MM and s.next_to_water[i] >= 0:
			var j: int = s.next_to_water[i]   # lowest-index water neighbour, fixed at load
			s.depth[j] += v - RUNOFF_MM; v = RUNOFF_MM; wake_chunk_of(s, j)
		s.wet[i] = v
```

**Size.** One slice.

**Needs first.** WA1, plus WA2 for runoff. The Weather71 channel is small extra work for Last Protocol.

**Risks and unknowns.**
- **Cost.** A full-map byte pass every 8 ticks is about 65,000 cells per 0.4 s on 256x256. That is likely fine, but unmeasured.
- **Integer rain.** If rain is smaller than soak-in, puddles never form. Tune in mm per 8 ticks.
- **Replays.** Replacing `mud12` changes replays on mud maps.
- **Not sourced.** The rain amounts and the runoff split are placeholders. The design (puddles stay where they fall; no flow on land) is the researcher's own, to stay cheap.

**Seen in.**
- Mei et al. rain and river sources in the GPU erosion slides (VERIFIED).
- SCS runoff curve numbers, Wikipedia (VERIFIED).
- Foxhole: rainstorms make vehicles muddy and puddles add weight (VERIFIED).
- No Godot game was found that does rain on a deterministic grid.

**Confidence.** Medium-high.

**You decide.** Should rain slow foot soldiers as well as vehicles, or vehicles only?
