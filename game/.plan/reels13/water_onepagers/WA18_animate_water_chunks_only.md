# WA18. Animate only the parts of the map that have water, with a quality switch

**Idea in one line.** Flag each 16x16 ground chunk that contains water, and run the animated water only on flagged chunks in view. Chunks with no water keep their cached image and cost nothing extra. A quality option can freeze the animation.

**Why.**
- Our baked ground chunks are why terrain stays cheap on maps with thousands of units. Animated water must not undo that.
- Factorio measured the naive version: animated water broke their frame reuse, and tile preparation rose to about 3 ms, a fifth of the frame zoomed out. Their fix was to flag water chunks and let the rest reuse their buffer, plus a setting that freezes water.

**How in our game.**
- View-only.
- **Flags.** At bake time, count water cells (codes 4, 6, 9, 10) per chunk into `has_water[chunk]`. Refresh the flag from the same `rebake_cells` path (`terrain_layer.gd:1035`) when a bridge falls or a flood spreads.
- **Drawing.** The WA14 layer draws only flagged chunks inside the view. It switches to WA17's far-zoom palette version past the zoom where the ground shows only its base.
- **Settings.** Add "Water animation: full / simple / frozen" to the graphics options. Frozen sets the shader's time to a constant. Simple uses WA17's cheap palette version everywhere.

**Pseudocode.**
```gdscript
func _on_chunk_baked(c: Vector2i) -> void:
	_has_water[c] = chunk_has_any(c, [Terrain.WATER, Terrain.FORD, Terrain.SHALLOW, Terrain.DEEP])
func _update_water_overlays(view_rect: Rect2, zoom: float) -> void:
	for c in chunks_in(view_rect):
		var o := _overlay(c)
		o.visible = _has_water.get(c, false)
		o.material = _far_mat if zoom < WATER_FAR_ZOOM or Settings.water_anim == "simple" else _near_mat
	_near_mat.set_shader_parameter("frozen", Settings.water_anim == "frozen")
```

**Size.** Small.

**Needs first.** WA14.

**Risks and unknowns.** The draw call count (one per flagged visible chunk) is unmeasured. A single whole-map quad (WA14) may be cheaper. Measure both.

**Seen in.** Factorio Friday Facts 323 (VERIFIED, top-down 2D, not Godot).

**Confidence.** High.

**You decide.** Nothing.
