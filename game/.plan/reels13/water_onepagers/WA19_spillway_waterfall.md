# WA19. The dam spillway and breach as a real falling sheet of water

**Idea in one line.** Draw a spillway or breach as an authored three-part strip: a bright lip, falling bands that sag, darken and break up, and a splash at the foot. Its speed and width scale with how much water the simulation says is pouring through.

**Why.**
- A flat colour for a dam break reads as nothing. A falling sheet with a splash reads at a glance and shows how big the release is.
- **Pixel-art rules.**
  - Slynyrd splits a waterfall into mouth, flow and splash, and keeps the splash loop in sync with the flow loop.
  - A hand-drawn rule from an indie devlog: ripples 7 px apart that move down 3 px per frame over a 4-frame loop.
- Godot's "2D waterfall" shader uses two scrolling noise textures. One refracts the background and the other opens gaps, with the gaps scrolling twice as fast.

**How in our game.**
- View-only.
- **Geometry.** In the iso view the spillway is a vertical face: a quad on the downstream side of the dam cells (`sim/maps/river_dam.gd:63`).
- **Discharge.** It comes from the simulation: the flow through the dam or breach cells from WA2/WA6, passed through the snapshot.
- **Art.** The band strip is code-generated in 3-4 shades, like the rest of our art.
- **Splash.** The foot splash reuses WA21's rings and WA22's blobs.
- **Before WA2 exists.** A fixed trickle still sells the dam.

**Pseudocode.**
```glsl
// spillway quad, canvas_item
uniform float discharge;                 // 0..1 from the snapshot
uniform sampler2D bands : repeat_enable; uniform sampler2D gaps : repeat_enable;
void fragment() {
	float spd  = 1.0 + 3.0 * discharge;
	float band = texture(bands, vec2(UV.x * 4.0, UV.y * 3.0 - TIME * spd)).r;
	float gap  = step(0.35 + 0.3 * (1.0 - discharge), texture(gaps, vec2(UV.x * 4.0, UV.y * 2.0 - TIME * spd * 2.0)).r);
	float fade = smoothstep(0.0, 1.0, UV.y);                  // darken toward the foot
	COLOR = vec4(mix(vec3(0.85, 0.93, 1.0), vec3(0.25, 0.4, 0.5), fade), band * gap * (0.4 + 0.6 * discharge));
}
```

**Size.** Small.

**Needs first.** WA14. WA2 and WA6 for real discharge.

**Risks and unknowns.**
- Iso face geometry and draw order against units on the dam.
- Art time.

**Seen in.**
- Slynyrd Pixelblog 10 (VERIFIED).
- godotshaders "2D waterfall" (CC0, VERIFIED).
- "Maximus and the 7 Courses" devlog 06 waterfall loop rule (VERIFIED).
- Tidewater's waterfall preset (VERIFIED, side-on).

**Confidence.** Medium-high.

**You decide.** Nothing.
