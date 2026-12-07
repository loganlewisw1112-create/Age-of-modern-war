# WA16. Living shorelines: foam and lapping waves from a "distance to land" map

**Idea in one line.** Work out how far each water tile is from land, and draw a moving wave band and a thin foam lip from that distance. Recompute only the chunks that changed, such as a fallen bridge, a flood edge or a breach.

**Why.**
- Coasts, fords and bridge piers are where water meets play.
- Today the shore is a static baked edge (`terrain_layer.gd:15`, rules at `:324-332`). A distance field gives smooth, moving foam with no per-neighbour art.
- A paid 2D Godot water pack, Tidewater, reported that baking the shoreline of a full-screen tile layer took 74 ms (vendor figure). That is 4-5 dropped frames, so rebake only the chunks that changed.

**How in our game.**
- View-only.
- **Building the field.** Use a breadth-first pass over the tile grid, capped at 3 tiles. Bridge cells and the dam count as land, so foam forms around piers and vanishes when a bridge falls.
- **Where it lives.** Store it as one more byte in the WA14 texture, or as a second small texture, with linear filtering so the band is smooth across the 64x32 diamonds.
- **Dirty updates.** Rebuild only the 16x16 chunks touched by a terrain or water change, plus a margin. Hook the same `rebake_cells` call the ground already uses (`terrain_layer.gd:1035`, called from `presentation/match_view.gd:847,855`).
- **Whole-map flips.** Winter freezing every river at once (`sim/systems/env12.gd:65-73`) flips the whole map. Spread that rebuild over several frames and cross-fade.
- **Deep water and floods.** Deep water gets wider, slower swells. A fast flood edge gets the bright front line in WA20.

**Pseudocode.**
```gdscript
func rebuild_chunk_dist(ch: Vector2i) -> void:          # view, BFS limited to chunk + 3-tile margin
	var q: Array[int] = []
	for i in cells_of(ch, 3):
		_dist[i] = 0 if not is_water(_terrain[i]) or _bridge.has(i) else 255
		if _dist[i] == 0: q.append(i)
	var h := 0
	while h < q.size():
		var i := q[h]; h += 1
		if _dist[i] >= 3: continue
		for n in nbrs4(i):
			if _dist[n] > _dist[i] + 1: _dist[n] = _dist[i] + 1; q.append(n)
	_dist_dirty = true                                   # one texture update at end of frame
```
```glsl
float d    = texture(dist_tex, UV).r * 255.0;           // tiles from shore, linear filtered
float wave = sin(d * 6.0 - TIME * 1.5) * 0.5 + 0.5;
float band = smoothstep(1.2, 0.0, d);
float n    = texture(noise, tpos * 0.5 + TIME * 0.02).r;
float lap  = step(0.55, wave * band + n * 0.25);        // hard step = pixel-art look
float lip  = step(d, 0.15 + 0.1 * sin(TIME * 2.0 + n * 6.0));
COLOR.rgb  = mix(COLOR.rgb, vec3(0.95), max(lap * 0.5, lip));
```

**Size.** Small.

**Needs first.** WA14.

**Risks and unknowns.**
- Waves following the coast too regularly. A Godot forum author noted this, and noise is the fix.
- Seams at chunk borders if the margin is too small.
- Bake time on our maps is unmeasured.

**Seen in.**
- Godot forum threads on SDF shore waves in 2D and on one texel per tile (VERIFIED).
- godotshaders "2D Pixel Art Water" (CC0) and "Foam Edge" (MIT) (VERIFIED).
- Tidewater's devlog figures, vendor self-reported (VERIFIED).
- Croakwood's shoreline devlog (VERIFIED, 3D).

**Confidence.** High.

**You decide.** Nothing.
