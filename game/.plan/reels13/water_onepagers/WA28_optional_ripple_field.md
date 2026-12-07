# WA28. Optional: a ripple field where rings from rain, shells and wakes spread and cross

**Idea in one line.** Keep a small grid of wave heights around the camera, step it with the classic ripple rule (each cell becomes half the sum of its four neighbours, minus its last value, damped), poke it wherever something hits the water, and let the water shader bend light by its slope.

**Why.**
- WA21's rings are drawn by a formula, and they don't interact. A ripple field lets rings pass through each other and reflect, which looks richer in a naval fight or a downpour.
- It is cosmetic only. It is frame-rate dependent, so it must never feed the simulation.

**How in our game.**
- View-only.
- **Recommended: the CPU version.**
  - A 128x128 float grid around the camera, at 2-4 cells per tile.
  - Stepped 30 times a second in GDScript or native code, about 0.5 M operations per second.
  - Uploaded as an RGBA8 texture with height split over two channels.
  - Our own `creep_layer.gd:136-150` already creates and updates an `Image` texture on our renderer when its data changes. So the upload path exists in shipped code; 30 uploads a second is untested.
- **The GPU version is risky.**
  - The GPU way ping-pongs two viewports (the Namey5 demo, a Godot forum thread). Keeping old contents with "clear mode Never" is the risky part.
  - On the Compatibility renderer that mode rendered nothing in Godot 4.1 to 4.3 (issue #86940, still open when read). Godot 4.7.2 was not checked.
  - The safer variant redraws both viewports fully every frame. No source confirms it works on Compatibility, so it needs a test on the target GPU.
- **Pokes.** Shell hits, rain drops (WA21) and ship sterns (WA23) poke the grid from the snapshot's events.
- **Moving the camera.** Re-centre the window and clear it. The ripples are too short-lived for anyone to notice.

**Pseudocode.**
```gdscript
func step() -> void:                                   # Hugo Elias ripple rule, view only
	for y in range(1, H - 1):
		for x in range(1, W - 1):
			var i := y * W + x
			var n := (cur[i - 1] + cur[i + 1] + cur[i - W] + cur[i + W]) * 0.5 - prev[i]
			prev[i] = n * 0.985
	var t := cur; cur = prev; prev = t
func poke(tile_pos: Vector2, strength: float) -> void:
	cur[idx(tile_pos)] += strength
```

**Size.** Small for the CPU version.

**Needs first.** WA14.

**Risks and unknowns.**
- **Pixel art.** It may look too smooth against stepped pixel water (WA17). Quantise the slope into 2-3 bands.
- **Rings stretch.** Rings move one cell per step whatever their cause. Pick the cell size by eye.
- **Overlap with WA21.** If WA21's rings look good enough, skip this page.

**Seen in.**
- Namey5 godot-interactive-water (MIT, VERIFIED; Godot 4.3, default renderer).
- Godot issue #86940 (VERIFIED).
- Godot viewport and SubViewport docs (VERIFIED).
- Forum ping-pong thread (VERIFIED).

**Confidence.** Medium. It is optional and the payoff is uncertain.

**You decide.** Do you want this at all, or are WA21's drawn rings enough? Recommended: skip for now and revisit after WA21 is in.
