# HD12: hi-def sheets of the twelve MB borers (`g12_borers`)

Generator: `tools/art/g12_borers.gd` (`_hd_sheet`, `_build`, `_hd_scorch`). Model detail: `tools/art/g12_borer_models.gd`
(`HD` and the `_hd_*` helpers). Contract: `docs/g12/HD12_CONTRACT.md`.

Writes `units/<id>@2x.png` and `units/<id>@2x_mask.png` for all twelve borers and adds
`"hd": {"k": 2, "file": ..., "mask": ...}` to each entry. Nothing else in the entry changes; the normal sheets, masks,
wrecks and icons are byte-identical (sha256 before and after).

Check: `godot --headless --path . -s tools/art/anim12_check.gd -- --group=g12_borers --hd --strip=<abs>/.plan/s12/strips/hd_borers`
Strips: `.plan/s12/strips/hd_borers/`.

## How the hi-def sheet is made

- Every frame of the normal sheet, same order, same eight facing rows, cell `2fw x 2fh`, pivot doubled.
- Model frames (`idle`, `move`, `fire`, `track_*`, `bore_*`, `worm_*`, `dive_*`, `level_*` and every ANIM12 frame) are
  drawn again from the model with the same pose, cutter spin, wave, head pitch and suspension as the normal frame.
  The model is built with its hi-def detail on (`B.HD`), then every world point is scaled by 2 about the unit's ground
  origin (the `CM._place` idea), so it lands at twice the size round the doubled pivot; lift / pitch / roll scale with it.
- Sized in pixels, so doubled: single-pixel decals (lamps, cutter bits, puffs, road-wheel marks, lenses, muck, cases)
  become 2 x 2 blocks, unless marked fine (`B._fpx`, the new detail). Lines stay one pixel wide (finer, as the contract
  asks). The sel-out outline stays one pixel.
- Image-space frames, derived from the hi-def idle cell by the kit's own rule (`g61_anim_veh.extend`) with every pixel
  length doubled: `recoil` = idle shifted by twice the normal shift (2 px back along the facing and 1 down -> 4 and 2);
  `damaged` = the open hatch blacked out over the same area as on the normal sheet (hatch point taken from the normal
  idle cell, so it sits in the same place) and soot freckles at the same density on a 2 x 2 grain; scorched pixels
  leave the mask. Muzzle and smoke points stay in the normal entry (the runtime keeps the normal scale for them).
- `--hd-only=<model key>` draws the hi-def sheet for one borer only (development).

## Detail added (only on the hi-def sheet)

Shared helpers: `_hd_skin` (longitudinal panel seams with rivet rows, a specular streak on the side of the drum that
faces the light in that facing, scuffs and grime), `_hd_bolts` (bolt ring with each head's shadow), `_hd_cutter`
(carbide bits along both edges of every spoke, a 48-bit gauge row on the rim, hub glint; all turn with the cutter),
`_hd_hatch` (gap outline, lit edge, hinge pins, handle), `_hd_vent` (louvre slats), `_hd_stripes` (hazard chevrons),
`_hd_box` (side seams, rivet row under the top edge, lit top edges, scuffs), `_hd_ramp` (anti-slip ribs, chevrons on
the lip) and `_hd_trk` on every crawler (track-pin rows on the top and ground runs, road-wheel hub caps, lit top run).

| Unit | Detail |
|---|---|
| Wraith | pipe-section seams and rivets, flange bolt rings fore and aft, crusher-cone teeth, camera housing seams |
| Needle | upper hull seams and rivets, louvred flank vent, hazard chevrons on the sloped nose, brass glints on the mast rack teeth |
| Viper | cab roof hatch, deck hatch, louvres on both hull flanks, casing-collar bolt ring, glinting auger shaft, pilot-bit teeth |
| Delver | per segment: skin seams / rivets / glint, bolt rings at both joints, tread on the gripper pads; cutter-ring bolt ring |
| Badger | armour skin, three bolt rings, cutter teeth, two roof hatches, rear louvres both sides, ramp ribs and lip chevrons, weapon-station box seams (still and posed) |
| Striker | two torch-ring bolt rings, centre-bit teeth, exchanger seams, hazard chevrons along its right side, louvres on its left, heat-discoloured bands on both stacks |
| Watchdog | two deck hatches, two engine louvres, black bands across the ochre outrigger legs, probe-drill housing seams, weapon-station seams (still and posed) |
| Ironclad | both shield skins, bolt rings at the front shield and cutter, disc-cutter teeth (move with the thrust stroke), deck seams, cabin roof hatch and flank vent, tail-ramp ribs and chevrons |
| Titan | shield skin, two bolt rings, disc-cutter teeth, main-beam seams, cabin roof hatch, tread and lit edge on both gripper shoes (follow the gripper cycle) |
| Leviathan | shield and tail-skin plating, 40-bolt cutterhead ring and shield ring, cutter teeth, upper and lower gantry deck seams, transformer and power-pack seams and louvres, cabin roof hatch, hazard chevrons along both upper-deck edges |
| Phantom | rear and front body tile seams and rivets, knuckle, portal-collar and cutter bolt rings, cutter teeth, louvres on the battery blister, black / yellow bands on the probe spike |
| Atlas | shield skin and two bolt rings, cutter teeth, grout / bolt pockets on every finished lining ring (slide aft with the rings), grout-hopper hatch |

## Limits

- The detail is decals on the existing surfaces: no new geometry, so silhouettes match the normal frames.
- The hex hull of the Striker and the sloped boxes (Watchdog hull, cabins with inset tops) get hatches and vents but not
  the box seam set, which assumes upright sides.
- `.import` files for the new PNGs are not written by the generator; Godot creates them on the next editor import.
