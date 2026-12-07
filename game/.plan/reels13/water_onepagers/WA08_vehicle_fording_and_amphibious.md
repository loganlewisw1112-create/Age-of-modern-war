# WA8. Vehicles in water: real fording depths, snorkel kits, stalling, sliding, and amphibious entry

**Idea in one line.** Every vehicle gets a real fording depth and, if it has one, a higher kit depth. Water above the limit floods the engine and stalls it. Fast shallow water makes light vehicles lose grip and slide. Amphibious vehicles take a few seconds to switch modes at the shore and can't climb out up a steep bank.

**Why.**
- Today a vehicle in SHALLOW moves at 0.4 and can't enter WATER at all (`sim/terrain.gd:58-78`). Depth plays no part.
- **Real fording depths without a kit** (FM 3-90.12, US Army 2008, Table A-2, opened by the researcher):

  | Vehicle | Depth |
  |---|---|
  | M1 tank | 1.20 m |
  | M2/M3 Bradley | 1.10 m |
  | M113 | 1.02 m |
  | Stryker | 1.00 m |

  None of these can swim.
- **With a kit.**
  - USMC M1 with its deep-water kit: 2.37 m (same table).
  - Leopard 2: 1.0 m, or 4.0 m with a snorkel.
  - T-90: 1.2 m, or 5 m with a snorkel that takes the crew about 20 minutes to rig.
- **Other limits.**
  - Army engineer table: trucks 0.75 m, medium tanks 1.05 m.
  - Doctrine: fording needs a current under 1.5 m/s and a firm bottom. An Army safety article adds about 0.3 m of depth for soft bottoms.
- **Flood tests.**
  - A small car becomes unstable at D x V of 0.3 m²/s, or 0.3 m of still water. A large 4WD at 0.6, or 0.5 m.
  - Once tyres slide, grip drops further. The rear floats first and the vehicle swings to face the flow.
- **Amphibious vehicles.** An AAV-7 swims at about 7 knots against 45 mph on land, about 0.18 of its land speed. A BMP-3F swims at about 10 km/h and still moves in sea state 3. Amphibians need a shallow bank to climb out.

**How in our game.**
- This is simulation.
- **Data.** Add these to the unit defs:
  - `ford_mm`;
  - `ford_kit_mm` (0 means no kit);
  - `dv_limit` (milli m²/s, wheeled only);
  - `water_speed_ratio` (amphibious).
  The defs sit under `content/`, for example `content/g5/naval.json:27`.
- **Passability.** Path through WA5's depth bands.
  - Each class row in the speed table (`movement.gd:331-338`) gets 0 above its depth.
  - A kitted vehicle switches to a "kit" move class row. The native nav supports up to 16 classes (`nav.rs:96-110`), so paths across deep fords appear only once the kit is up.
- **Kit up.** An order (or automatic when a path needs it) takes `TUNE_KIT_S`.
  - 15-30 s is a placeholder; the real T-90 figure of 20 min is too long for an RTS.
  - No firing while the kit is up, and speed is capped at a crawl.
  - Factions may differ: some carry kits and some don't.
- **Engine flood.** If depth is over the current limit, a counter climbs. At the limit the vehicle stalls, becomes immobile and needs a tow or recovery. Below the limit the counter drains.
- **Sliding (wheeled only).**
  - Set a `slip` flag when D x V passes `dv_limit`, and clear it only below 0.6 of the limit.
  - While slipping the vehicle drifts with the current, like WA7's nudge.
  - Its facing turns toward the flow, which is view-only.
- **Amphibious entry.** About 3 s at the waterline (60 ticks), ramping speed from 0. While afloat the speed is `land speed x water_speed_ratio`.
  - Exit is blocked when the height step from water to shore is too large; this uses the existing height grid.
  - Amphibious vehicles already enter WATER and DEEP at 0.6 (`terrain.gd:112-117`).

**Pseudocode.**
```gdscript
static func vehicle_in_water(w: SimWorld, s: Dictionary, e: Dictionary, df: Dictionary) -> void:
	var c := cell_index(w, e.pos); var d: int = s.depth[c]
	var lim: int = df.ford_kit_mm if e.get("kit_up", false) else df.ford_mm
	e.flood = mini(e.get("flood", 0) + 1, 999) if d > lim else maxi(0, e.get("flood", 0) - 2)
	if e.flood > TUNE_FLOOD_STEPS and not e.get("stalled", false):
		e.stalled = true; w.emit("VehicleStalled", {"id": e.id})
	if df.get("dv_limit", 0) > 0:                                # wheeled
		var load := d * speed_mm_s(s, c) / 1000
		if not e.get("slip", false) and load > df.dv_limit: e.slip = true
		elif e.get("slip", false) and load * 10 < df.dv_limit * 6: e.slip = false
		if e.slip: nudge_with_current(w, s, e, c)
```

**Size.** One to two slices. The kit move-class rows and per-faction data are the bulk.

**Needs first.** WA1, WA2, WA5 and WA7 (shared nudge code).

**Risks and unknowns.**
- **Stalled tanks.** A tank stalled mid-river is harsh. It needs a clear warning before the limit (WA26's cursor tag) and a recovery rule.
- **Weak sources.** Challenger 2 has no official figure (third-party sources say 1.0-1.2 m). The HMMWV's no-kit depth was found only second-hand, so it is not used here.
- **No tracked vehicles in flood tests.** Tracked heavy vehicles have no D x V numbers, so tracks skip sliding.
- **Unit mapping is unchecked.** Our def speeds such as 2.6 and 4.2 are not real m/s. Use ratios, not real speeds.

**Seen in.**
- FM 3-90.12 Table A-2 (VERIFIED).
- FAS pages for Leopard 2 and T-90 (VERIFIED).
- Army engineer ford table (VERIFIED).
- WRL 2014 and WRL 2017 vehicle stability reports (VERIFIED).
- BAE AAV-7 page (VERIFIED).
- BMP-3 (VERIFIED).
- Army Safe Crossings, including the FMTV accident (VERIFIED).
- Advanced Squad Leader B21 water rules (VERIFIED).
- Foxhole's per-vehicle water speed fields (VERIFIED).

**Confidence.** High that the depths are well sourced. Medium for the gameplay values.

**You decide.**
1. Which factions get fording kits? Should kit-up time be 15 s, 30 s or longer?
2. Should a stalled vehicle be recoverable by a tow or engineer, or simply lost?
