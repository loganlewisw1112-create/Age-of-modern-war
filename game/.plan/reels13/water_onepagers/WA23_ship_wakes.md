# WA23. Ship wakes at the real angle, that linger and fade instead of vanishing

**Idea in one line.** Draw each moving ship's wake as two arms at the real wake angle of 19.5 degrees each side, built from the ship's recent positions, so the wake bends with turns and fades over a few seconds after the ship stops. Once WA20 exists, also stamp foam into its drifting foam map.

**Why.**
- **Today's wake is two straight lines and a ring,** redrawn each frame and gone the moment the ship stops (`presentation/view/fx_layer.gd:711-727`). Ships with a baked wake sheet skip it (`:660`).
- **The real angle.** Any ship in deep water leaves arms at about 19.47 degrees each side, 39 degrees in total, whatever its speed. Using the real angle is free.
- **Wake size.** It grows as speed approaches "hull speed", 1.34 x √(waterline length in feet) knots.

**How in our game.**
- View-only. It reads ship positions from the snapshot as the current code does (`fx_layer.gd:628-727`).
- **Position history.** Keep a small ring buffer of each ship's last positions, sampled every 0.25 s for about 4 s.
- **Drawing.**
  - The arms are polylines offset from that path at the wake angle.
  - Alpha falls with age. Width grows with age, so the arms spread.
  - All arms go in one batched draw, as `fx12.gd` already does.
- **Size.** Amplitude is speed over the ship class's hull speed. Each ship def needs a length (the art scale gives one).
- **No viewport.** No accumulating viewport is needed for the arms. That avoids the renderer bug noted in WA28.
- **Foam.** When WA20's foam map exists, each ship also stamps a short foam blob at its stern into it, and the current carries that foam away.

**Pseudocode.**
```gdscript
const ARM := deg_to_rad(19.47)
func _draw_wake(sh) -> void:
	var pts: Array = _hist[sh.id]                          # newest first, every 0.25 s
	for k in range(1, pts.size()):
		var age := k * 0.25
		var back: Vector2 = (pts[k - 1] - pts[k]).normalized()
		var spread := age * sh.speed * tan(ARM)             # arm distance from the path
		var side := back.orthogonal() * spread
		var a := (1.0 - age / 4.0) * clampf(sh.speed / sh.hull_speed, 0.0, 1.0)
		_batch_segment(pts[k] + side, pts[k - 1] + side * 0.9, a)   # left arm
		_batch_segment(pts[k] - side, pts[k - 1] - side * 0.9, a)   # right arm
```

**Size.** Small.

**Needs first.** Nothing. The foam stamp needs WA20.

**Risks and unknowns.**
- Hundreds of ships in a big naval fight means many segments. Cap the history per ship and the number of ships with wakes.
- Shallow water changes the wake angle in reality. That is ignored here.

**Seen in.**
- Wikipedia "Wake (physics)" and "Hull speed" (VERIFIED).
- godotshaders "Water Ripples" (CC0, VERIFIED).
- Uncharted 2012 slides: foam carried by flow (VERIFIED).

**Confidence.** High.

**You decide.** Nothing.
