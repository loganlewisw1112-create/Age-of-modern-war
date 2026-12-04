# G12 slice 12, second wave: hi-def sheets and effects (HD12)

Owner note (2026-12-03): "animations for this slice need to be AAA studio quality hi-def animations and realistic
vividness for our game". Owner decision the same day: render at twice the pixel density, plus runtime effects.

The camera zooms in to 2.5x. Unit art is drawn at about 10 px per metre, so close up each art pixel covers several
screen pixels. The models are built in metres and render cleanly at any density
(`docs/g12/contact/anim12/hidef_brute_probe.png`).

## Hi-def sheet (per unit sheet, vehicles and foot soldiers)

- A second sheet beside the normal one: `units/<id>@2x.png`, with `units/<id>@2x_mask.png` when the unit has a mask.
- Manifest: the unit's entry gains `"hd": {"k": 2, "file": "units/<id>@2x.png", "mask": "units/<id>@2x_mask.png"}`.
- Same frame list in the same order, same facing rows. Cell exactly `2 * fw` by `2 * fh`, pivot exactly doubled.
  The runtime derives everything else from the normal entry, so nothing else in the entry changes.
- Rendered from the model at twice the density: the model placed at twice the size on a canvas twice the size.
  It is not the normal sheet enlarged. Lines and details that are one pixel wide stay one pixel wide, so they come
  out finer; add surface detail that the extra pixels can now show (panel lines, bolts, vents, wear, highlights)
  where it is cheap to do in the model.
- Every frame of the sheet is in it: the ANIM12 sets and the older frames (`move`, `fire`, `track_*`, `walk_*`,
  `recoil`, `bank_*`, `damaged`, `pulse`, `burner`, bore and special frames).
- The normal sheet, its mask and every other file of the group stay byte-identical.
- A unit that is an older picture with no model may carry an edge-smoothed enlargement instead, marked
  `"upscaled": true` in `hd`. That is counted and reported to the owner separately; it is not hi-def.
- A unit that cannot have one says why in `"hd12_skip": "<reason>"`.
- Generators stay deterministic.

## Check

`godot --headless --path . -s tools/art/anim12_check.gd -- --group=<group> --hd --strip=<abs dir>`

It fails a unit when the hi-def sheet is missing, is not exactly twice the size, shows a pose in a different place
from the normal frame, or is the normal sheet enlarged. A lane is done when it prints `fail=0`, the ANIM12 checks of
the group still print `fail=0`, and the strips have been looked at.

## Runtime

When a unit has `hd` and hi-def art is on (default on; `ART_HD=0` in the environment turns it off), the game loads
the hi-def sheet and draws it at half size, so the unit is the same size in the world and sharper at every zoom.
Everything measured in sheet pixels elsewhere (muzzle points, selection, shadows, the normal sheet) keeps the
normal scale.

## Effects

A runtime layer, `presentation/view/fx12.gd`: muzzle flash with a light bloom, tracers, ejected cases, dust under
tracks, wheels and feet, exhaust, rotor wash, recoil dust under heavy guns. Drawn by the engine at screen
resolution, so they are sharp at every zoom. Deterministic per unit and time; never writes to the simulation.
