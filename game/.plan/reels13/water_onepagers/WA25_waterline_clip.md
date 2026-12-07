# WA25. Units sink into the water up to their real depth

**Idea in one line.** When a soldier or vehicle stands in water, the part of its sprite below the waterline is drawn faint and shimmering, at the height the simulation's depth says. A soldier in a 0.5 m ford visibly wades to the knee, and a tank in a 1.1 m ford sits half under.

**Why.**
- It shows the exact depth the simulation uses for slowdown, fording and drowning (WA7, WA8) on the units the player is ordering.
- **Sigil of Kings**, a 2D tile game, pushes sprites on liquid tiles down by depth. It draws the hidden part semi-transparent with a horizontal shimmer.
- **Our scale** is about 10 px per metre, so 0.5 m hides about 5 px of an 18 px soldier.

**How in our game.**
- View-only.
- **Waterline.** Compute it per unit from the snapshot depth at its tile: `waterline_px = depth_m x px_per_m`, using the sprite's own scale.
- **Drawing.** Below the line, draw at 35 percent alpha with a small sideways shimmer. While the unit moves, add a ring at its feet to WA21's hit list every step or so.
- **Batching.** Units are drawn by batched and multi-instance paths. A per-unit shader setting can break batching.
  - Pass the waterline as per-instance custom data, or switch only units with depth > 0 to the clipped material.
  - The unit draw code was not read, so the hook point is unknown.
- **Swimmers** (WA7) show only head and shoulders above the line.

**Pseudocode.**
```glsl
// unit canvas_item shader
uniform float waterline_px;       // 0 = dry (or read from instance custom data)
uniform float sprite_h_px;
void fragment() {
	float y_from_foot = (1.0 - UV.y) * sprite_h_px;
	if (y_from_foot < waterline_px) {
		vec2 uv = UV + vec2(sin(TIME * 6.0 + y_from_foot) * 0.01, 0.0);
		COLOR = texture(TEXTURE, uv) * vec4(0.8, 0.9, 1.0, 0.35);
	}
}
```

**Size.** Small. It depends on what the unit draw path allows.

**Needs first.** WA14 for depth in the snapshot. WA7 and WA8 for units to be in water at all.

**Risks and unknowns.**
- Breaking batching could cost a lot with thousands of units. Measure first.
- The sprite foot position must be right for each unit, or units float or sink wrongly.

**Seen in.**
- Sigil of Kings devlogs 2020 and 2022 (VERIFIED).
- Godot forum answers on clipping sprites (search summary only, UNVERIFIED).

**Confidence.** Medium-high. The hook point is unchecked.

**You decide.** Nothing.
