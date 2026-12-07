# WA4. Only simulate water that is moving, and step it five times a second

**Idea in one line.** Split the map into 16x16 chunks and step only the chunks where water moved last time. Run the water step every 4th simulation tick (5 Hz) on one cell per tile, and let the shader add the fine detail.

**Why.**
- Most water is still most of the time. A quiet lake should cost one flag check, not 65,000 cell updates.
- Noita uses the same trick: 64x64 chunks, each with a "dirty rectangle" of pixels to update. DwarfCorp loops only over cells that hold water.
- Rapture/Tundra ran its whole simulation at 10 Hz and smoothed the picture.
- Water moving one 4 m cell per step at 5 Hz can already reach 20 m/s. Stepping 4x more often buys nothing visible.

**How in our game.**
- This is simulation.
- **Step rate.** The sim ticks at 20 Hz (`sim/world.gd:7`). Water steps when `w.tick % 4 == 0`, and bumps a `gen` counter so the view can skip unchanged uploads (WA14).
- **Chunks.** Use the same 16-tile chunk size the ground art uses (`presentation/view/terrain_layer.gd:36`), so view and sim chunks line up.
- **Wake rules.** A chunk and its 8 neighbours wake when there is:
  - a water source;
  - a bed change (a dam breach, or a crater: `sim/systems/combat9.gd:108` already reports crater cells);
  - rain (WA10);
  - any edge flow above a threshold.
- **Order.** Visit chunks in ascending index, and cells in ascending index inside each chunk. That order is part of the determinism contract.
- **No threads.** Noita splits its work over four threads in a checkerboard. Our rule is no threads inside a tick, so we take only the dirty-chunk part.
- **Saved state.** Both the `awake` and `next_awake` arrays live in WA1's saved state, so a loaded save resumes exactly.

**Pseudocode.**
```gdscript
static func tick(w: SimWorld) -> void:
	if w.tick % 4 != 0: return
	var s: Dictionary = w.sys_state[KEY]
	s.next_awake.fill(0)
	for ci in s.n_chunks:                          # ascending
		if s.awake[ci] == 0: continue
		var moved := step_chunk(s, ci)             # largest |flux change| in the chunk, mm/s
		if moved > TUNE_SLEEP_EPS: s.next_awake[ci] = 1
		if moved > TUNE_WAKE_EPS: wake_neighbours(s.next_awake, ci)
	if w.tick % TUNE_FORCE_WAKE_TICKS == 0: wake_all_wet(s)   # stops slow trickles from freezing
	var t = s.awake; s.awake = s.next_awake; s.next_awake = t
	s.gen += 1
```

**Size.** Small on top of WA2.

**Needs first.** WA1 and WA2.

**Risks and unknowns.**
- A chunk can fall asleep too early and leave a trickle that never finishes. A Noita-style hobby project (BeefSand) reports particles stuck on chunk borders. Use two thresholds (sleep below the wake level) plus a periodic forced wake.
- The savings are unmeasured.

**Seen in.**
- Noita on 80.lv (VERIFIED). No source says anything about Noita being deterministic.
- DwarfCorp "how water works" on Game Developer (VERIFIED).
- The Rapture/Tundra lockstep article (VERIFIED).

**Confidence.** High.

**You decide.** Nothing.
