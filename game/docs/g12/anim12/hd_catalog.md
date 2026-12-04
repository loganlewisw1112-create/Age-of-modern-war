# HD12: g12_catalog hi-def sheets (26 units)

Contract: `docs/g12/HD12_CONTRACT.md`. Generator: `tools/art/g12_catalog.gd` (`_hd`, `_hd_extend`, `_hd_cell`,
`_hd_flame`, `_hd_out`, `_fn`). Detail: `tools/art/g12_catalog_models.gd` (`hd_detail` and the `_hd_*` helpers at the
end of the file).

## How the @2x sheet is made

- `units/<id>@2x.png` and `units/<id>@2x_mask.png`. The cell is exactly 2 fw x 2 fh and the pivot exactly doubled.
  The frame list and the facing rows match the normal sheet. Manifest: `"hd": {"k": 2, "file", "mask"}`. Nothing
  else in the entry changes.
- **Model frames**: these are the base frames (`idle move fire idle_b move_b landed parked track_1 track_2 walk_a
  walk_b`) and every ANIM12 frame. Each is rendered again from the model. The whole built model (team panels, team
  disc and detail included) goes through `CM._place(..., 2.0, 0)` about the ground point, on a canvas twice the
  size with the pivot doubled. The `lift`, `pitch` and `roll` of each frame are world-space, so they scale with the
  model. Each ANIM12 frame reuses the exact pose, movement scale (`amp`) and flash scale (`fx`) that the normal frame
  ended up with (`POSE12`).
- **Image-space frames** are the ones `G7Anim.apply` derives. They are derived again from the hi-def cells by the
  same operations, with every pixel length doubled:
  - walk_0..5: the shared `g61_anim.gd extend()` rig, with the pose stretch (in px) doubled.
  - track phases: band 4 px instead of 2. The move cell is phased in place, as on the normal sheet.
  - recoil shift: `(-dir * 2 + (0, 1)) * 2`.
  - bank: the same angle about the doubled centre.
  - damaged: hatch 8 x 4 px instead of 4 x 2, scorch grain 4 px instead of 2.
  - pulse: unchanged, since it works per pixel.
  - burner flame: 12 px long and twice as wide.

  `g61_anim_veh.gd` is not edited. Its `extend`/`_cell`/`_flame` are ported into the generator with a factor K.
- **Grime band**: the renderer darkens faces 0.05 to 0.95 m up. At twice the size that band would cover different
  faces, so each face's tone step is corrected to match the normal sheet (`_hd_tone_fix`).
- **Decal depth**: the renderer passes a decal that sits up to `ZDEC` (0.07 m) behind the surface in front of it. At
  twice the size, embedded light lines fell outside that tolerance and vanished (seen on Jackal's cyan strips). Every
  decal is moved toward the camera along the exact view direction by `ZDEC / 2`, so no pixel moves on screen and the
  effective tolerance matches the normal sheet.
- **Outline**: the sel-out outline is one hi-def pixel, so it comes out finer. The five small rotor drones (Stinger,
  Phantom, Watcher, Eclipse, Outrider) are mostly blades, struts and outline. They get a two-pixel outline, and each
  opaque line decal is drawn two pixels wide, so the thin parts keep their weight. Without that they failed the
  overlap test (Watcher 0.77, Outrider 0.81).
- **Lights**: Machine cyan lines, red-orange eyes, and the amber, hot and lens points are drawn 2 x 2 hi-def pixels
  (lines two pixels wide). They keep the size they have on the normal sheet and stay on top of all new detail.
  Detail decals go before the model's own decals, and the light copies go after them.
- The normal sheets, masks, shadows, wrecks and icons are byte-identical: every PNG's sha256 matches the hash taken
  before the work. With the 26 `hd` blocks and the 52 `@2x` lines removed from `files`, manifest.json hashes to the
  value it had before.

## Surface detail added (hi-def only)

The detail is procedural. It is placed per face from each face's own geometry and palette tone, deterministically
(seeded per unit), so it follows every model and every ANIM12 pose. It is not hand-placed per unit.

| Detail | Rule | Units |
|---|---|---|
| Panel seams | On faces of 0.8 m² and more: seams across the long axis every 0.95 m (Machine) or 1.25 m (Human), and one along a face wider than 1.3 m. Colour is the face's own darker tone. | all |
| Raised lips | A lit line beside each seam, and lit edges on the inset outline of plates of 0.6 m² and more, facing the light. | Machine (16) |
| Rivet rows | Dark dots every 0.24 m round the outline of each plate, 0.09 m in from the edge. | Human (10) |
| Access hatch | On the largest upward face of each part over 1.6 m²: a frame with a lit upper edge, a shadowed lower edge, and a handle (two latches on Machine). | any part with such a deck, which in practice means the larger hulls and wings (not counted per unit) |
| Intake / vent grilles | Four short parallel slots on side plates (0.45 to 4 m²), about 45 % of them, seeded. | all |
| Wear | Light scratches on upward faces (up to 14 per face). Dirt flecks low on the hull of the ground units. | all |
| Sensor glass | Glint streak and point on every glass pane (`L.glass`): canopies, cabin and sensor windows. | Overlord, Lifeline, and any unit with glass |
| Lights kept | Lights 2 x 2 hi-def pixels, as above. | every Machine unit, plus Human amber and lens points |
| Fine edges | The renderer's bevel highlights and creases now reach faces too small for them on the normal sheet, and speckle is per hi-def pixel. These come from the density, not from new decals. | all |

Not done: actuator rods and other new geometry on walker legs. No model geometry was added; every addition is a
decal on an existing face.

## Not verified

- How the game draws the @2x sheets in play (`ART_HD`, half-size draw). Only the sheets, the check and its strips
  were looked at.
- Normal and hi-def cells were looked at side by side for Jackal, Rampart, Enforcer, Watcher, Outrider, Stinger, Hornet, Goliath and Juggernaut. The other
  units passed the check, but their strips were not examined one by one.
