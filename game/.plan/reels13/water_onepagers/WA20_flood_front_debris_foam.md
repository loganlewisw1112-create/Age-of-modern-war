# WA20. See the flood coming: a bright front, debris riding the current, foam that drifts, a wet line left behind

**Idea in one line.** Where depth jumps between neighbouring tiles, draw a bright foam front. Carry small debris sprites (planks, brush, barrels) along the flow. Let foam drift downstream on a small foam map, and leave darkened wet ground where the water has been.

**Why.**
- A fast front must be seen coming, or a dam break feels unfair.
- Debris and drifting foam show direction and speed better than colour alone, and the wet line shows where the flood reached.
- Uncharted moves foam with the flow, and Planet Coaster 2 carries a foam layer on its shallow-water simulation. Both are 3D, but the 2D version is a cheap pass.

**How in our game.**
- View-only. Debris is cosmetic and may differ between machines. It is never something that blocks units.
- **Front.** The shader compares WA14 depth with neighbouring texels. A large difference becomes a white-brown band.
- **Debris.**
  - A pool of a few hundred small sprites in one batched draw, the way `fx12.gd` and `fac_atmo7.gd` already batch.
  - Each frame they move by the flow at their position and wobble a little.
  - They fade when they beach.
- **Drifting foam.**
  - A 128x128 foam map is updated each frame by a fragment pass: take the old foam from upstream, fade it, then add sources (shore band from WA16, the front, ship wakes from WA23).
  - This needs two viewports that redraw fully every frame. The "keep old contents" viewport mode has an open bug on our renderer, reproduced up to Godot 4.3 (WA28); 4.7.2 was not checked.
  - 8-bit storage means the fade is at least 1/255 per frame.
- **Wet line.** WA14's wetness channel keeps recently flooded ground dark for a while. Short-lived marks can also use the decal layer (WA27).

**Pseudocode.**
```gdscript
func _process(dt: float) -> void:                      # debris, view only
	for k in _debris_count:
		var f := sample_flow(_pos[k])                  # bilinear from the cached snapshot bytes
		_pos[k] += f * dt + wobble(_seed[k], _t) * 0.05
		if sample_depth(_pos[k]) < 0.05: _alpha[k] -= dt
```
```glsl
// foam pass: semi-Lagrangian advection, full redraw each frame
vec2 flow = (texture(water_state, UV).gb - 0.5) * FLOW_SCALE;
float old = texture(foam_prev, UV - flow * DT).r;
float src = max(shore_band(UV), max(front_band(UV), wake(UV)));
COLOR = vec4(max(old - 1.0 / 255.0, src), 0.0, 0.0, 1.0);
```

**Size.** One slice.

**Needs first.** WA14 and WA15. WA2 for real fronts.

**Risks and unknowns.**
- Foam smears at low resolution; a hard threshold when drawing fixes it.
- Two-viewport ping-pong on Compatibility is untested.
- Debris must not look like gameplay objects.

**Seen in.**
- Uncharted GDC 2012 slides (VERIFIED).
- Planet Coaster 2 water deep-dive (VERIFIED).
- Valve's Portal 2 debris distortion (VERIFIED).

No pixel-art flood-front source was found, so the rest is assembled from those.

**Confidence.** Medium.

**You decide.** Nothing.
