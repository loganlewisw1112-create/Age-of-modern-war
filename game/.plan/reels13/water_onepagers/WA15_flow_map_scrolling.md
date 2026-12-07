# WA15. Make currents visibly run in the direction and at the speed the sim says

**Idea in one line.** Slide the water pattern along each tile's flow vector. Use two copies half a cycle apart, faded into each other, so the loop never visibly resets, and jitter them with noise so they don't pulse.

**Why.**
- A river that doesn't move looks like paint. A flood front you can't see coming isn't fair.
- This is the standard cheap method, used by Valve in Left 4 Dead 2 and Portal 2 and by Naughty Dog in Uncharted. Waterways, a Godot 3D river addon, bakes flow maps for its shaders too. It costs a few texture reads and needs no simulation of its own.
- It works on GL Compatibility, because it is an ordinary fragment shader.

**How in our game.**
- View-only, on the WA14 layer.
- **Flow source.** Flow comes from WA14's green and blue channels: the simulation's flow once WA1 exists, or flow authored along River Dam's centreline before that.
- **Speed.** Faster flow gives longer streaks and stronger ripples. Cap the slide distance at about a third of the pattern, which is Valve's "first third" rule, or the pattern smears.
- **Pixel art.** Snap the result to 3-4 shades.
- **Tile edges.** Sample flow with linear filtering so direction bends smoothly across tile edges. Keep the water class sharp.
- **Still water.** Still water uses WA17's loop instead.

**Pseudocode.**
```glsl
uniform sampler2D pattern : repeat_enable;  uniform sampler2D noise : repeat_enable;
uniform float cycle = 1.2;                  // seconds
vec3 flowed(vec2 tpos, vec2 flow) {
	float n  = texture(noise, tpos * 0.07).r;
	float p0 = fract(TIME / cycle + n);
	float p1 = fract(TIME / cycle + n + 0.5);
	float w0 = 1.0 - abs(1.0 - 2.0 * p0);   // 0 when layer 0 resets, 1 half way; layer 1 gets 1 - w0
	vec2 f = clamp(flow, vec2(-1.0), vec2(1.0)) * 0.3;
	vec3 a = texture(pattern, tpos * 0.25 - f * p0).rgb;
	vec3 b = texture(pattern, tpos * 0.25 - f * p1 + 0.5).rgb;
	vec3 c = a * w0 + b * (1.0 - w0);
	return floor(c * 3.0) / 3.0;             // pixel-art shades
}
```
On the first test, check that each layer has weight 0 at the moment it resets. A mistake shows as a visible pop.

**Size.** Small.

**Needs first.** WA14.

**Risks and unknowns.**
- Distortion at high speed, which is why the slide is capped.
- A faint pulse remains even in Valve's version.
- Cost is about 3-5 texture reads per water pixel and unmeasured.

**Seen in.**
- Valve's SIGGRAPH 2010 "Water Flow in Portal 2" slides (VERIFIED from the slide page; the PDF itself was unreadable).
- The graphicsrunner flow-map blog and Catlike Coding's formulas (VERIFIED).
- Uncharted GDC 2012: foam moves with the flow (VERIFIED).

The method is free to use. Re-derive the code from the formulas rather than copying it, since the tutorial code licences are unclear.

**Confidence.** High.

**You decide.** Nothing.
