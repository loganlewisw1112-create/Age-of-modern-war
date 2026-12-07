# WA27. Wet ground looks wet: darker soil, puddles, and marks left where water has been

**Idea in one line.** The ground shader darkens tiles by WA10's wetness and draws puddles where they are wettest. The existing decal layer adds short-lived marks: dark patches where a flood just drained, foam patches in shallows, mud tracks behind vehicles.

**Why.**
- Ground that visibly changes after rain or a flood tells the player where mud and fords are, the same thing the simulation now uses for speed.
- **Our decal layer is built for this** (`presentation/view/decal_layer.gd`):
  - marks are `{p, r, tx, fade, rot}` (`:49`);
  - there are per-kind caps and fades (`:13, :21, :48-61`);
  - textures are generated with a seeded hash (`:83, :90`);
  - drawing is culled to the view (`:136-153`);
  - it is presentation-only (`:2`).
- **The Godot "Rain Puddles" shader** cuts its puddle mask from noise times a mask texture. We would use WA10's wetness as that mask.

**How in our game.**
- View-only.
- **Ground.**
  - The chunk shader (`terrain_layer.gd:120`) samples WA14's wetness channel.
  - It multiplies colour by `1 − 0.35 x wet` and blends a sky-tinted sheen where noise and wetness both pass a threshold.
  - Keep it behind a `wetness_enabled` setting, because every ground tile uses this shader.
- **Decals.**
  - Add kinds `wet`, `foam_patch` and `mud_track` with caps like the blood cap.
  - Stamp `wet` when the snapshot shows a tile's depth falling to 0.
  - Stamp `mud_track` behind moving vehicles on muddy cells.
  - Marks fade by age as well as by cap order.
- **Winter.** The same shader can show winter's frozen river cells as ice (`env12.gd:65-73` turns them into fords).

**Pseudocode.**
```glsl
uniform sampler2D water_state : filter_linear;    // WA14, wetness in A
float wet = texture(water_state, tile_uv).a;
float puddle = step(0.55, noise(world_pos * 0.5)) * smoothstep(0.4, 0.8, wet);
COLOR.rgb *= 1.0 - 0.35 * wet;
COLOR.rgb = mix(COLOR.rgb, sky_col, puddle * 0.5);
```
```gdscript
func on_tile_dried(tile: Vector2i) -> void:          # view, from the snapshot difference
	DecalLayer.add(_decals, iso_center(tile), 20.0, "wet", _q, _cosmetic_rng)
```

**Size.** Small.

**Needs first.** WA14. WA10 for sim wetness. Flood marks need WA2.

**Risks and unknowns.**
- The chunk shader is shared by all ground. One extra texture read per pixel is unmeasured.
- Decals do not survive a reload. That is fine, because the simulation's `wet` is the real state.

**Seen in.**
- godotshaders "Rain Puddles" (MIT, VERIFIED).
- Godot "Puddle System" (MIT, VERIFIED page; source not read).
- Our own decal layer (checked).

**Confidence.** High.

**You decide.** Nothing.
