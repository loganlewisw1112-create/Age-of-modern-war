# WA2. Water flows downhill between cells, with momentum, and never appears or vanishes

**Idea in one line.** Each cell edge carries a flow. Every water step, the flow speeds up by the difference in water surface height across the edge and slows a little by friction. No cell may give away more water than it holds, and water moves edge by edge, so the total is exactly conserved.

**Why.**
- This is the "virtual pipes" model. It is the simplest method that has a real wave front (a dam break rolls, it doesn't just spread) and gives every cell a current direction and speed. It is a pure local rule, so there is no solver and nothing for two CPUs to disagree on.
- Rules that just average neighbouring levels (Dwarf Fortress style) have no momentum, so a dam break cannot make a wave.
- The equations come from Stava et al. 2008, which restates Mei, Decaudin and Hu 2007. The researchers opened Stava, not Mei.
  - Flow speeds up by the surface difference.
  - Depth changes by inflow minus outflow.
  - A cell's outflows are scaled down when they would take more than it holds.
- The flow is **not** weighted by depth. An early draft had a depth factor; the opened sources have none, so it was removed.

**How in our game.**
- This is simulation. It lives inside WA1's system and runs at WA4's 5 Hz on awake chunks only.
- **Units.**
  - Depth is in mm.
  - Flow `q` is in "mm of depth per second" through an edge.
  - The mm moved in one step is `q / 5`.
  - Each cell owns its east and south edges (WA1's `flux` has 2 per cell). Edges on the last column and last row stay 0.
- **Constants at 4 m tiles, 0.2 s step.**
  - `g·dt/dx` = 9.81 x 0.2 / 4 = 0.4905, which is 32145 in Q16 (32145.4 rounded). At 7 m tiles it is 18369.
  - Friction 0.95 per 1/20 s is 0.95^4 = 0.8145 per step, which is 53379 in Q16. This is a PLACEHOLDER.
- **Rounding.** All rounding is toward zero, so flow to the left and flow to the right are treated the same. A plain floor shift leaves a flow of −1 stuck forever while +1 decays, which makes a slow one-way drift.
- **Three passes, each reading only the old values.**
  1. Update every edge.
  2. Limit what each cell gives away.
  3. Move the water edge by edge.
  The order is fixed (ascending cell, then east before south). The result does not depend on order anyway, because each pass writes only its own array.
- **Overflow.**
  - Clamp `q` to ±400,000 mm/s. That is far above any real flow (80 m of depth in one 0.2 s step); it only keeps values inside 32 bits.
  - Products reach about 1.6e11. That is fine in GDScript, whose ints are 64-bit, and must be `i64` in Rust.
  - Storage stays `PackedInt32Array`, which wraps silently above 2^31, so the clamp is required.
- **Speed for units and the picture.** `u_mm_s = q x 4000 / max(depth_mm, H_MIN)` (4000 is the tile size in mm; 7000 at 7 m tiles), clamped so a 1 mm film can't read as a torrent.

**Pseudocode.**
```gdscript
const STEPS_PER_S := 5
const G_DT_DX_Q16 := 32145          # 4 m tiles, dt 0.2 s (7 m tiles: 18369)
const FRIC_Q16 := 53379             # PLACEHOLDER: 0.95 per 1/20 s
const Q_MAX := 400000               # mm/s per edge
static func mulq16_tz(x: int, k: int) -> int:     # x*k/65536, rounded toward zero for both signs
	return ((absi(x) * k) >> 16) * signi(x)       # absi(x) >= 0, so the shift is safe
static func step(s: Dictionary, w: int, h: int) -> void:
	var d: PackedInt32Array = s.depth; var b: PackedInt32Array = s.bed; var q: PackedInt32Array = s.flux
	var n := w * h
	var mv := PackedInt32Array(); mv.resize(n * 2)          # mm moved this step, per edge
	var give := PackedInt32Array(); give.resize(n)          # mm each cell wants to give
	for i in n:                                             # 1. edges, old heads only
		for k in 2:
			var j := i + 1 if k == 0 else i + w
			if (k == 0 and i % w == w - 1) or (k == 1 and i / w == h - 1): continue
			var e := 2 * i + k
			var dh := (b[i] + d[i]) - (b[j] + d[j])
			q[e] = clampi(mulq16_tz(q[e], FRIC_Q16) + mulq16_tz(dh, G_DT_DX_Q16), -Q_MAX, Q_MAX)
			mv[e] = q[e] / STEPS_PER_S                    # "/" truncates toward zero in GDScript and Rust
			give[i if mv[e] > 0 else j] += absi(mv[e])
	for e in n * 2:                                         # 2. limiter: never give more than you hold
		if mv[e] == 0: continue
		var i := e / 2; var j := i + 1 if e % 2 == 0 else i + w
		var src := i if mv[e] > 0 else j
		if give[src] > d[src]:
			mv[e] = mv[e] * d[src] / give[src]            # toward zero, so the total given <= d[src]
			q[e] = q[e] * d[src] / give[src]
	for e in n * 2:                                         # 3. apply per edge: the sum of depth never changes
		if mv[e] == 0: continue
		var i := e / 2; var j := i + 1 if e % 2 == 0 else i + w
		d[i] -= mv[e]; d[j] += mv[e]
```
In the real build the loops visit awake chunks only (WA4), and the Rust kernel (WA11) runs the same three passes.

**Size.** One slice, with WA1, WA4 and WA12's tests.

**Needs first.** WA1 and WA3. WA4 to make it affordable.

**Risks and unknowns.**
- **Wave speed is not real.** Because flow isn't weighted by depth, waves in this model travel at about √(g·dx) whatever the depth. That is 6.3 m/s at 4 m tiles, or 8.3 m/s at 7 m.
  - Real water travels at √(g·depth): 5.4 m/s in 3 m, 1.7 m/s in 0.3 m.
  - So deep flood fronts are about right, but thin sheets race ahead too fast.
  - Friction can't fix this, because the error depends on depth.
  - The researcher derived this; no source states it. WA12 needs a 30-line test to confirm it.
- **The step is stable** for that wave speed while dt ≤ dx / 6.3 m/s = 0.64 s. Our 0.2 s step uses 31 percent of that.
- **Flow under 5 mm/s.** It moves 0 mm per step and stalls. Either accept that as a dead band (it helps cells sleep), or carry a remainder per edge, which adds an array to the hash.
- **Speed is unmeasured.** A 128x128 map has about 33,000 edges. GDScript is likely too slow for big floods, hence WA11.

**Seen in.**
- lisyarus, "Simulating water over terrain" (VERIFIED).
- Stava et al. 2008, with the outflow scaling credited to Mei 2007 (VERIFIED). Mei's own paper could not be opened.
- **Better physics, if needed.** The local-inertial form used by the LISFLOOD-FP flood model is from Bates 2010 and de Almeida 2012, read in a 2013 HESS paper (VERIFIED, though the extracted symbols were garbled). It weights flow by depth, so waves move at the real speed. It costs a small depth lookup table per edge.
- **A cheaper mode.** Zylann's MIT integer fluid demo, `water.gd` (VERIFIED), is a level-averaging alternative for small puddle-only maps. It has no waves.

**Confidence.** High for conservation and determinism. Medium for how it looks and feels until WA6's dam-break test runs.

**You decide.** Do you accept the pipe model's fixed wave speed? Thin floods would spread a little too fast. The alternative is planning to switch to the depth-weighted form if WA6's test shows fronts that look wrong. Recommended: build the pipe model first and measure.

**Decided (on the owner's instruction, judge panel; see `00_WATER_APPROVAL_CHECKLIST.md`).** Build the depth-weighted local-inertial form (Bates 2010, de Almeida 2012) from the start, keeping the three-pass limiter and exact conservation. A tile is 4 m. WA12's dam-break-versus-Ritter test is the acceptance check: fronts at 40-100 percent of Ritter, no thin-sheet overspeed.
