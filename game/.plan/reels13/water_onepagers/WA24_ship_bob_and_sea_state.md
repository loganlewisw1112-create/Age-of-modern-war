# WA24. Ships and boats bob and pitch with the waves, more in a storm

**Idea in one line.** Each ship sprite moves up and down by a smooth wave function sampled at its bow and stern. The amplitude grows with the sea state, and the water shader uses the same function, so hull and waves move together.

**Why.**
- Floating things that sit dead still look painted on. A gentle bob is the cheapest "this is water" signal there is.
- **Ocean3D** (a Godot 4.7 asset) drives both its shader and its buoyancy from one wave function. That is the pattern: one function, so the picture can't disagree with itself.
- **Sea state.** The amplitude comes from WA9's sea state, so a storm visibly roughens the sea before boats start taking on water.

**How in our game.**
- View-only. Floats are fine here, because it never changes outcomes.
- **Where.** Ships are drawn where `FLAG_SHIP` is checked in `presentation/view/entity_layer.gd` (lines 937, 1601 and 1811). Ship overlays are at `fx_layer.gd:628-727`.
- **Bob.** Sample `sea_h` at the bow and the stern. Offset the sprite vertically by their average, at about 10 px per metre.
- **No rotation.** Our ships are pre-rendered in 8 facings, and rotating them more than 1-2 degrees looks wrong. Use offset only, or bake 2-3 bob frames into the sprite pipeline later.
- **Phase.** Each ship's phase comes from its world position, so a fleet doesn't bob in lockstep.
- **Who bobs.** Debris (WA20), landing craft and floating amphibious vehicles use the same function.

**Pseudocode.**
```gdscript
func sea_h(p: Vector2, t: float, amp: float) -> float:          # metres, view only
	return amp * (0.6 * sin(0.9 * p.x + 1.3 * t) + 0.4 * sin(1.7 * p.y - 0.8 * t + 1.1))
func ship_offset(sh, t: float) -> float:
	var amp: float = SEA_AMP_M[_snap.sea_state]                # e.g. [0.05, 0.1, 0.25, 0.5, 0.8, 1.2]
	var half: Vector2 = sh.fwd * sh.length_m * 0.5
	return -(sea_h(sh.pos + half, t, amp) + sea_h(sh.pos - half, t, amp)) * 0.5 * PX_PER_M
```

**Size.** Small.

**Needs first.** Nothing for a calm-sea bob. WA9 for the storm amplitude.

**Risks and unknowns.**
- Thousands of ships means a few sine calls each per frame. That is negligible, but unmeasured.
- A bob too big at far zoom reads as jitter. Fade the amplitude with zoom.

**Seen in.**
- Ocean3D (VERIFIED). It is 3D, the licence forbids redistribution, and we use the idea only.
- "Endless Ocean with Buoyancy", Godot forum (VERIFIED).
- Bounded Buoyancy, MIT (VERIFIED). It uses physics bodies, so it is not for us.

**Confidence.** High.

**You decide.** Nothing.
