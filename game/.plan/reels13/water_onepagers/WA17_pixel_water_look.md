# WA17. The pixel-art water look: depth colour, a stepped loop on still water, palette cycling far away

**Idea in one line.** Draw water with a texture-free pixel shader. Scrolling noise cut into 3 flat blues gives crest lines and glints, and the colour comes from a depth ramp. On still water the loop moves in whole-pixel steps. At far zoom, a palette-cycling version costs almost nothing.

**Why.**
- It matches pixel art without hand-drawn frames, which suits our code-generated art.
- Colour by depth is the direct way to show depth. A flooding tile visibly deepens as the simulation's depth rises.
- Whole-pixel steps keep the pixel look. Smooth sub-pixel scrolling shimmers against a 64x32 tile grid.
- **Isometric tip.** Slynyrd's Pixelblog 61 draws water about half the height of a land block, scrolls its top 1 px per frame and loops in 16 frames. A lowered surface gives free shore depth.
- Palette cycling (Mark Ferrari's technique) animates a whole lake by rotating a small colour table, which makes it ideal for far zoom.

**How in our game.**
- View-only, on the WA14 layer.
- **Pixel snap.** Convert screen position to tile position with our iso inverse (`presentation/view/view_util.gd:293-297`) for the current view facing. Snap to 2-pixel cells.
- **Depth ramp.** WA14's red channel picks the colour from a small gradient texture.
- **Still water.** This is any tile whose flow is near zero. Use the stepped 16-frame loop, at 8 fps that is 2 s.
- **Moving water.** Use WA15 instead.
- **Sunken surface.** Draw the water surface a few pixels below the land top so banks read. The height lift is `lift_px` at `view_util.gd:167`.
- **Far zoom.** The ground shows only its base there (`terrain_layer.gd:9`). Swap to the palette-cycle variant.

**Pseudocode.**
```glsl
uniform sampler2D noise : repeat_enable; uniform sampler2D depth_ramp : filter_nearest;
vec3 still_water(vec2 screen_px, float depth) {
	float f = floor(TIME * 8.0);                         // 8 fps
	vec2 p  = floor(screen_px / 2.0) * 2.0 + vec2(0.0, mod(f, 16.0));   // 1 px per frame, 16-frame loop
	float h = texture(noise, p / 64.0).r;                // noise must repeat every 16 px in y
	float shade = floor(h * 3.0) / 2.0;                  // 3 shades
	vec3 base = texture(depth_ramp, vec2(1.0 - depth, 0.5)).rgb;
	return base * (0.85 + 0.15 * shade);
}
vec3 far_water(vec2 uv, float depth) {                    // palette cycling
	float idx = texture(index_tex, uv).r;                // baked band index
	return texture(cycle_lut, vec2(fract(idx * 8.0 + TIME * 0.2), depth)).rgb;  // linear LUT = soft blend
}
```

**Size.** Small. Art tuning is the real work.

**Needs first.** WA14.

**Risks and unknowns.**
- The noise must tile on exactly 16 px, or the loop pops.
- A global downward scroll conflicts with per-tile flow, so use it on still water only.
- The free "Pixel Water" shader is marked unstable. Only its page was read, not its code.

**Seen in.**
- "Pixel Water" Godot shader (CC0, lists GL Compatibility, VERIFIED).
- godotshaders "Pixel Art Water" with a depth gradient (CC0, VERIFIED).
- Slynyrd Pixelblog 10 and 61 (VERIFIED).
- Mark Ferrari GDC session (VERIFIED, description only).
- canvascycle, MIT code (VERIFIED).

**Confidence.** High.

**You decide.** Pick the art direction for the water: three flat blues with crest lines, or a softer painted look. It is your call.
