# WA14. One small "water state" picture that every water shader reads

**Idea in one line.** Each time the water changes, the simulation leaves depth, flow and wetness for every tile in the render snapshot. The screen copies that into one tiny texture (one pixel per tile), and one water layer draws all water from it.

**Why.**
- What you see must be what drowns you. When the picture reads the same numbers the simulation used, the two cannot disagree.
- Today water is baked into the static ground chunks (`presentation/view/terrain_layer.gd:980-1011`). There is no per-frame water drawing at all, so moving water needs its own layer.
- **Our repo already has the exact pattern.**
  - `presentation/view/creep_layer.gd` draws one quad for the whole map from small byte textures made straight from snapshot bytes.
  - It re-uploads only when a version counter changes (`creep_layer.gd:112-116, 120-158`).
  - It already creates a float texture (`:136`) on our GL Compatibility renderer.
  Water can copy its structure.
- A whole 256x256 map is only 256 KB, uploaded only on change.

**How in our game.**
- **View, with one small sim hook.**
- **Sim side.** `sim/render_snap.gd` (built at the end of each step on the sim thread) adds a `"water"` entry: bytes for depth, flow x, flow y and wetness, plus the `gen` counter from WA4. It is copied only when `gen` changed, the same copy-on-write way `terrain` is copied (`render_snap.gd:330-337`).
- **View side.** A new `water_layer.gd` sits beside `TerrainLayer`. It is drawn as one quad in tile space with the same iso matrix the ground uses (`terrain_layer.gd:224`). It sits above the ground chunks and below units.
- **Smooth steps.** The shader blends the previous and current textures over the 4 ticks between water steps, so a dam break flows instead of jumping every 0.2 s.
- **Rules.** The view never writes back, and the simulation never reads the shader. Uploads happen on the main thread only (Godot's thread-safety doc).
- **Before WA1 exists.** The layer can start on today's codes. Depth comes from SHALLOW, WATER or DEEP, and flow is authored per map. It switches to the real layer later.

**Pseudocode.**
```gdscript
# presentation/view/water_layer.gd (view only, mirrors creep_layer.gd)
var _gen := -1
var _cur_bytes := PackedByteArray()
var _cur: ImageTexture; var _prev: ImageTexture
func refresh(snap: Dictionary) -> void:
	var wt: Dictionary = snap.get("water", {})
	if wt.is_empty(): visible = false; return
	visible = true
	(material as ShaderMaterial).set_shader_parameter("blend", float(snap.tick % 4) / 4.0)
	if int(wt.gen) == _gen: return
	_gen = int(wt.gen)
	if not _cur_bytes.is_empty():               # keep last step on the CPU, no GPU readback
		_prev.update(Image.create_from_data(wt.w, wt.h, false, Image.FORMAT_RGBA8, _cur_bytes))
	_cur_bytes = wt.bytes
	_cur.update(Image.create_from_data(wt.w, wt.h, false, Image.FORMAT_RGBA8, _cur_bytes))  # no per-pixel loop
```
```glsl
shader_type canvas_item;
uniform sampler2D cur_tex : filter_linear; uniform sampler2D prev_tex : filter_linear;
uniform float blend; uniform vec2 map_size;
varying vec2 tpos;
void vertex() { tpos = UV * map_size; }
void fragment() {
	vec4 s = mix(texture(prev_tex, UV), texture(cur_tex, UV), blend);
	if (s.r < 0.02) discard;                       // dry
	float depth = s.r; vec2 flow = (s.gb - 0.5) * 2.0; float wet = s.a;
	COLOR = vec4(mix(vec3(0.20,0.45,0.55), vec3(0.05,0.15,0.30), depth), 0.85);  // WA15-17 add the look
}
```

**Size.** One slice.

**Needs first.** Nothing to start, using codes only. It reaches full use after WA1.

**Risks and unknowns.**
- Lining up the iso quad with the chunk edges.
- 8-bit steps per channel: a depth channel at 8 cm per step tops out at 20 m.
- Draw cost scales with on-screen water and is unmeasured.

**Seen in.**
- Our `creep_layer.gd`, checked.
- Vav Labs "Lake Depth Lab": a Godot depth image read by both shader and gameplay, MIT (VERIFIED).
- An engineer-game devlog: a Godot pipe sim whose flow map is recomputed only on change (VERIFIED).
- The Godot forum's "one texel per tile" answer (VERIFIED).

**Confidence.** High.

**You decide.** Nothing.
