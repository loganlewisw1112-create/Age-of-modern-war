# WA21. Rain rings on water and puddles, and rings where things hit the water

**Idea in one line.** Draw rain as expanding rings at hashed positions fixed to the map, so they stay put while the camera moves. Draw shell or footfall hits as rings from a small list of recent hits passed to the shader. No simulation and no particles.

**Why.**
- You asked for rain, puddles, mud and splashes. Rain rings on water are the clearest "it is raining" signal on the ground.
- Today a shell landing in water plays five puffs and one ring particle (`presentation/view/fx61_engine.gd:141-145`, called from `fx_layer.gd:311, 440`). Rings in the water shader cost nothing per ring.
- The Godot "Rain Drop (floor effect)" shader does exactly this with a hash grid of drop centres. Its code is CC0/MIT and was read in full.

**How in our game.**
- View-only.
- **When it rains.** There is no rain in the simulation today. Weather71 has wind and fog only, and a code comment there says it will "grow a rain channel" (`sim/systems/last_protocol.gd:689`). Until then, turn rain on from the season in the snapshot: storm or mud (`sim/systems/env12.gd:3`). Later it uses WA10's sim rain.
- **Ring positions.** Rings are computed in tile space, so the layer's iso matrix flattens them like everything else. They are masked to water and mud by WA14.
- **Hits.**
  - The existing "water" impact event pushes `(x, y, age)` into a fixed array of 16.
  - Godot allows uniform arrays (vec3 is padded to vec4), and 16 of them is far under the limit.
  - An out-of-range index crashes the shader, so clamp it.

**Pseudocode.**
```glsl
uniform float rain;                       // 0..1
uniform vec3 hits[16];                    // xy in tiles, z = age in s (>2.5 = unused)
float rain_rings(vec2 tp) {
	vec2 c0 = floor(tp * 2.0); float a = 0.0;            // 2 cells per tile
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 cell = c0 + vec2(float(i), float(j));
		float t = fract(TIME * 0.8 + hash12(cell));      // each drop its own phase
		float d = length(tp * 2.0 - (cell + hash22(cell)));
		a += step(abs(d - t * 0.9), 0.06) * (1.0 - t) * step(hash12(cell + 7.0), rain);
	}
	return a;
}
float hit_rings(vec2 tp) {
	float a = 0.0;
	for (int k = 0; k < 16; k++) {
		float age = hits[k].z; if (age > 2.5) continue;
		a += step(abs(distance(tp, hits[k].xy) - age * 0.75), 0.03) * (1.0 - age / 2.5);
	}
	return a;
}
```

**Size.** Small.

**Needs first.** WA14. Sim rain needs WA10.

**Risks and unknowns.**
- 9 hashed cells plus 16 hits per water pixel may cost on weak integrated graphics. This is unmeasured. Keep the counts as compile-time constants and test.
- The rain shader page names no renderer.

**Seen in.**
- godotshaders "Rain Drop (floor effect)" (CC0/MIT, VERIFIED).
- "Water Ripples" (CC0, VERIFIED).
- The Rainy Surface tutorial's two-layer reset hiding (VERIFIED).
- Godot shading-language docs on uniform arrays (VERIFIED).

**Confidence.** High.

**You decide.** Nothing.
