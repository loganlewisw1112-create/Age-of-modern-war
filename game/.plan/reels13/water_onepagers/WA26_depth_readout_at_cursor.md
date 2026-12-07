# WA26. Show the water depth and current under the cursor, against what your selected units can cross

**Idea in one line.** Hovering over water, or ordering a move across it, shows a small tag: the depth in metres, a current arrow, and a colour for the selected units. Green means they can wade or ford, yellow means slow or a kit is needed, red means too deep or too fast. The numbers come from the same snapshot the simulation and paths use.

**Why.**
- If depth decides crossings (WA7, WA8), the player must be able to see depth before giving an order. Otherwise a stalled tank or a drowned squad feels unfair.
- **A shipped precedent.** The Forged Alliance community client added a depth marker to its build cursor: yellow when deep enough, red when too shallow, read at the cursor. Players found red easier to read than yellow.
- That PR also warns the marker can disagree with the nav grid. That is why we read both from one snapshot.

**How in our game.**
- View-only. The thresholds themselves belong to WA7 and WA8 in the simulation.
- **Reading.** Read depth and current at the hovered tile from the render snapshot (WA14's CPU bytes, never a GPU readback).
- **Limits.** Take them from the selected units' defs: the strictest unit sets the colour.
- **On a move order.** If the planned path passes through a band the group cannot enter without swimming or a kit, show a warning icon on the path preview.
- **Danger.** Show WA7's D x V hazard as an extra red stripe when the current is dangerous even though the depth is low.

**Pseudocode.**
```gdscript
func depth_tag(tile: Vector2i, sel: Array) -> Dictionary:
	var i := tile.y * _snap.w + tile.x
	var d: int = _snap.water_depth_mm[i]; var v: int = _snap.water_speed_mm_s[i]
	var worst := Color.GREEN
	for u in sel:
		var df = _defs[u.def]
		var lim: int = df.ford_kit_mm if df.get("ford_kit_mm", 0) > 0 else df.ford_mm   # 0 means no kit (WA8)
		var dv: int = df.get("dv_limit", FOOT_SWEEP if df.move_class == "foot" else 0)   # tracked: no D x V limit
		if d > lim or (dv > 0 and d * v / 1000 > dv):
			worst = Color.RED; break
		if d > df.ford_mm or d > WADE_SLOW_MM: worst = Color.YELLOW
	return {"text": "%.1f m" % (d / 1000.0), "color": worst, "arrow": _snap.water_dir[i]}
```

**Size.** Small.

**Needs first.** WA14, plus WA7 and WA8 for the limits.

**Risks and unknowns.** Cluttering the cursor. Show the tag only over water, and only with units selected or while ordering.

**Seen in.**
- FAForever PR 5312 (VERIFIED).
- The Vav Labs depth-map article, where gameplay and shader read one depth image (MIT, VERIFIED).

**Confidence.** High.

**You decide.** Nothing.
