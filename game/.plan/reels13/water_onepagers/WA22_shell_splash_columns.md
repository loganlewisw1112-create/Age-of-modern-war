# WA22. Shell hits on water: a column that rises, peaks and collapses, sized by the shell and the depth

**Idea in one line.** Replace the puff-and-ring water impact with a short generated column animation. It rises, peaks after a short delay, collapses, and leaves a spreading ring. There are three sizes by shell size, and the shape changes with depth: a tall column in deep water, a low crown in a ford, a muddy spray in a puddle.

**Why.**
- **Today a water hit plays five puffs and a ring** (`presentation/view/fx61_engine.gd:141-145`). It is chosen at `fx_layer.gd:438-441` with only two sizes, `1.5 if heavy else 0.8` (`:311-312`).
- A column is the look everyone recognises for a shell hitting water, and with WA1's depth it can tell a ford from a lake.
- **Real behaviour.** There are no measurements, only descriptions. Two naval gunnery sources say a splash lasts "a matter of seconds" and takes time to form. Another says 5-inch splashes were small enough to make spotting hard.
  - So: a modest column that peaks after a short delay (about 0.5 s, a guess) and is gone in 3-6 s (the researcher's reading of "seconds").
  - No numeric source for 100-155 mm shells was found after two research rounds. Tune by eye.

**How in our game.**
- View-only.
- **Art.**
  - Pose a tapering spray column in code and render about 12 frames through our sprite-sheet tool chain (`tools/art/*.gd`). Make 3 sizes.
  - Size comes from the weapon's blast or calibre field. Which field exists in our weapon data is unchecked.
- **Depth.** Read depth at the impact cell from the snapshot:
  - 1.2 m or more: column plus a long ring;
  - 0.2-1.2 m: low crown;
  - under 0.2 m: brown spray with mud tint.
- **The ring.** Goes into WA21's 16-hit array, so it ripples in the water shader for free.
- **Optional extra.** Draw the drops into a small shared viewport and threshold it, so overlapping drops merge into one liquid blob ("metaballs"). Use one pooled viewport, never one per splash. Test it on our renderer first.

**Pseudocode.**
```gdscript
func water_impact(pos: Vector2, blast: float, depth_mm: int) -> void:
	var size := clampi(int(pow(blast, 1.0 / 3.0) * TUNE_SIZE_K), 0, 2)    # cube root, tuned by eye
	var kind := "column" if depth_mm >= 1200 else ("crown" if depth_mm >= 200 else "mud")
	_fx.spawn_sheet("splash_%s_%d" % [kind, size], pos, 12, 16.0)         # frames, fps
	_water.push_hit(pos)                                                   # WA21 ring
```

**Size.** Small for code. Art time is the cost.

**Needs first.** WA14 for depth in the snapshot. WA21 for the ring.

**Risks and unknowns.**
- Sheets for 3 sizes x 3 kinds is 9 sheets, which is real art time. Start with the column only.
- The "metaballs" source is Godot 3-era. It is untested on our renderer.

**Seen in.**
- Naval Ordnance and Gunnery spotting chapter and Naval Gazing "Spotting" (VERIFIED, qualitative).
- NavWeaps battleship gunnery article (VERIFIED).
- John Wigg's 2D metaballs, MIT project files (VERIFIED).
- Foxhole: vehicles make splash effects when they fall into water (VERIFIED).

**Confidence.** High that it reads better. The sizes are by eye.

**You decide.** Nothing.
