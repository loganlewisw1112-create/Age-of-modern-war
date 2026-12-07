# WA13. Store a still lake as one level, and simulate only its edges and breaches

**Idea in one line.** Keep a big still body of water, like the River Dam reservoir, as one surface level instead of thousands of cells. Only when it is breached do its cells turn back into simulated water, and they merge back once the water settles.

**Why.**
- The reservoir is probably the largest still water on any map, and a dam break is exactly the moment you asked for real physics.
- Without this, one ripple wakes the whole lake under WA4. With it, the still lake costs nothing until it matters.

**How in our game.**
- This is simulation.
- **At load.** Each connected region of still water becomes one "lake" record: its cell list and one level in mm. Implied depth is level minus bed.
- **Breach.** A breach (WA6), or a cell losing water at the edge, converts the lake's cells to explicit depth over a few steps. The mass is the sum of level minus bed. The WA2 pipe step then takes over.
- **Settling.** When the cells settle (asleep under WA4 for N steps), they merge back. Level = (water + sum of bed heights) / cell count, floored. The remainder is kept and handed back 1 mm per cell when the lake breaks up, so no water is lost. A lake only merges if no cell's bed sits above the level; otherwise a dry island would gain water from nothing.

**Pseudocode.**
```gdscript
static func lake_to_cells(s: Dictionary, lake: Dictionary) -> void:
	var extra: int = lake.remainder_mm                      # 0 <= extra < cell count
	for i in lake.cells:                                    # ascending
		s.depth[i] = lake.level - s.bed[i]                  # >= 0: a lake never holds a cell above its level
		if extra > 0: s.depth[i] += 1; extra -= 1           # remainder back, 1 mm per cell, lowest index first
		wake_chunk_of(s, i)
	lake.active = false
static func cells_to_lake(s: Dictionary, lake: Dictionary) -> void:
	var mass := 0; var area := 0; var bed_sum := 0
	for i in lake.cells: mass += s.depth[i]; area += 1; bed_sum += s.bed[i]
	var lvl := fdiv(mass + bed_sum, area)                   # floor division: bed can be negative (WA3), so not plain "/"
	for i in lake.cells:
		if s.bed[i] > lvl: return                           # dry island: do not merge, keep simulating the cells
	lake.level = lvl
	lake.remainder_mm = (mass + bed_sum) - lvl * area       # 0 <= remainder < area, kept so total water is exact
	lake.active = true
```

**Size.** One slice. It has the highest complexity of the water ideas.

**Needs first.** WA1, WA2, WA4 and WA12.

**Risks and unknowns.**
- Converting between lake and cells must conserve water exactly. The WA12 test is mandatory here.
- No game was found that does exactly this. It combines WA4's sleeping chunks with the sources-and-drains idea in Timberborn's community guide.
- Build it only if WA4's measurements show the reservoir dominates cost.

**Seen in.** Nothing directly. Its own pieces are verified elsewhere.

**Confidence.** Low-medium. This is an optimisation, so it needs a measurement first.

**You decide.** Whether to keep it at all, or only if WA4 is too slow.
