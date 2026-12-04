# HD12, lane `hd_machine` (art group `g12_machine`, 17 Machine AI units)

Contract: `docs/g12/HD12_CONTRACT.md`. Generator: `tools/art/g12_machine_redraw.gd` (section HD12 at the end).
Models: `tools/art/g12_machine_models.gd` (`HD`, `hd_detail`, and `if HD:` blocks in the helpers and models).

## How the hi-def sheet is made

- After the normal pipeline has finished (`_unit`, `G7Anim.apply`, `_anim12`, `G7Anim.remeasure`), `_hd_sheet` builds
  `units/<id>@2x.png` and `units/<id>@2x_mask.png` for every unit and adds
  `"hd": {"k": 2, "file": ..., "mask": ...}` to its manifest entry. Nothing above it sees the hi-def images, so the
  normal sheets, masks, wrecks, icons and shadows come out byte-identical (sha256 checked before and after).
- Frames drawn by the model (the `_unit` columns and every ANIM12 column) are drawn again through the same `_draw`
  with `_HD` on: the model is built at true size, `MM.hd_detail` adds surface detail, then the whole scene is placed
  at twice the size (`CM._place`, k = 2) and drawn on a cell `2 fw x 2 fh` with the pivot doubled. Lift, pitch, roll,
  recoil and every pose offset are in metres, so they double with the model.
- Frames the kit derives in image space get the same pass on the hi-def columns, with every pixel distance doubled:
  `walk_0..5` through `g61_anim.extend` with the rig's pixel stretch doubled (`_pose2`); `recoil`, `damaged`,
  `pulse`, `bank_l`, `bank_r`, `burner` through `_hd_extend` / `_hd_cell` / `_hd_flame`, a copy of
  `g61_anim_veh.extend` with the recoil kick (4 px), scorch cells (4 px), hatch (9 x 5 px) and afterburner flame
  (12 px long, 4 px wide) doubled. The `_hd_sheet` assert checks the hi-def frame list equals the normal one.
- Pixel-sized marks (`_hd_px`, after the 2x placement): a 1 px decal becomes 2 x 2; light lines (cyan light lines,
  red-orange eyes and eye slits, hot and amber glows, violet rings) get a second pixel row so they read as strongly
  at half size; panel seams and louvres get a lit lip one pixel below. Every other line stays one pixel, so it is
  finer. The cyan light lines and the red-orange eyes are in every frame.
- `--hd=<id,id>` limits the hi-def pass to some units (development only; a plain run builds all 17).

## Detail every unit gets (from its own faces, so it rides on every moving part)

`hd_detail`: bolt heads (dark head, lit corner) in from each corner of every armour plate over 0.4 m2; a panel seam
with its lit lip across every plate over 1.3 m2 (two seams over 3.2 m2); scuffs on the big upward decks; a bearing
race and bright hub pin on every round end cap (knee, elbow, hip and wrist drums, wheel hubs, turntables, rollers,
carousels). Glass, team-colour faces and glowing parts stay clean.

Shared mechanism helpers, hi-def only:
- `_ram` (hydraulic rams): chrome glint along the rod, gland collar, pressure hose into the cylinder base.
- `_arm` (six-axis arms): service hose run along the links, slung across each elbow to the tool.
- `_leg`: hydraulic line down the thigh and over the knee drum, worn bright edge on the shin.
- `_eyes`: each eye is a 2 x 2 lens with a one-pixel highlight.
- `_vents`: louvres (slot plus the lit lip of the next blade).
- `_wheel`: five wheel nuts on the hub, turning with the wheel on the move frames.
- `_track`: road wheels with a rim ring round each hub, turning with the track.

## Per unit

| Unit | Detail it shows at hi-def |
|---|---|
| Gorilla Brute | plate bolts and seams on body, pauldrons, forearms and fist housings; bearing rings on shoulder and elbow drums; glint, collar and hose on the elbow and hammer rams; thigh lines and shin edges on the hind legs; lens eyes |
| Mobile Forge Node | track road wheels; hoses along both weld arms; weld-wire feed conduits from each spool forward to its arm base with an amber clip; bolted deck plates and seams; bearing rings on spools and the build table |
| Gravity Mortar | track road wheels; ram glints and hoses on the raising rams; bearing rings on breech, rings and carousel; louvred vents; plate bolts and seams; lens eyes |
| Nanite Ram | track road wheels; glints and hoses on push-arm, boom, stick and jaw rams; bearing rings on turntable, boom pin and wrist; louvred roof vents; bolts and seams on hull and skirts; lens eyes |
| Reclaimer | track road wheels; hoses on shear and grab arms; bearing rings on the shredder drums and stack; bolts and seams on hull and maw; lens eyes |
| Artillery Node | wheel nuts turning on all six hubs; dark bores at the six tube mouths and clamp-ring bolts; ground-plate ram glints; bearing ring on the breech drum; lens eyes |
| EW Node | wheel nuts; glint and hose on the four outrigger jacks; louvred generator vents; bearing rings on the head turntable and dish hubs; bolted plates; lens eyes |
| Cargo Hauler | wheel nuts; glint and hose on the tipping rams; hose along the loader arm; bolted tub and seams; bearing rings on hubs and arm joints |
| Vault Spider | chrome tension rod (the spring linkage) from hip to hock on both jump legs, a hose to each coil pack, claw tips; knee actuators on the four walking legs; bearing rings on all knee drums; louvred back vents; lens eye cluster |
| Mega Siege Walker | hydraulic supply run over each thigh to the knee, bolted shin-plate edges, glint and hose on the four leg rams; bearing rings on hip, knee and ankle drums; bolts and seams on hull and turret; lens eyes |
| Repair Bot | hose along the welding arm; bearing rings on the joints; lens eyes; bolted body plates |
| Maintenance Swarm | wheel nuts; ram glint; hose on the tool arm; cage drones with a motor hub, second rotor blade and camera-lens highlight; lens eyes |
| Munitions Drone | track road wheels; glint and hose on the boom rams; bolted plates; lens eyes |
| Breacher Crawler | track road wheels; boom hose; ram glints on the outriggers; bolted shield plates; camera lens |
| Captain Node | knee actuator and chrome rod behind each thigh; worn greave edges; power cables from the back pack over both shoulders; pack vent grille; helmet brow ridge; eye slit two pixels deep |
| Arc Skimmer | louvred vents; lens eyes on the drone mast; bolts and seams on hull plates; bearing rings on the lift-fan rings |
| Interceptor Swarm | seeker lens ring, a panel break ahead of the engine bay and two spine panel lines on each dart; afterburner (`burner`) flame redrawn at twice the density |

## Check

Fresh regenerate (2026-12-04, all 17 units, 105 files):

- `HD12_CHECK group=g12_machine units=17 ok=17 skip=0 upscaled=0 fail=0`
- `ANIM12_CHECK group=g12_machine units=17 ok=17 skip=0 unarmed=5 fail=0`
- Every normal sheet, mask, wreck, icon and shadow in `assets/art/g12_machine/` is byte-identical to before (sha256).
  `manifest.json` differs only by the 17 `hd` entries and the 34 new file hashes: with those removed it hashes the
  same as before.
- Hi-def files: 34 PNGs, 17,153,981 bytes in all.
- Strips in `.plan/s12/strips/hd_machine/`. Looked at closely (zoomed hi-def frames): Brute, Forge Node, Artillery
  Node, Mega Walker, Vault Spider, Captain, Interceptor Swarm (burner frame), Maintenance Swarm. The other nine
  passed the check but were not inspected frame by frame.

Not covered: the in-game look at half size (runtime `hd` loading belongs to another lane); `g61_anim.extend`'s
small-part threshold (6 px) is a pixel count it does not let a caller change, so on the hi-def walk frames a detached
part of 6 to 23 px is rigged as its own figure where the normal sheet merges it into the nearest one.
