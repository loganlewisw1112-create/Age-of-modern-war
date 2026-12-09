# vtolrope12: the QRF Insert VTOL's fast-rope (owner 2026-12-08)

Owner, looking at the QRF Insert VTOL (`a_cg_qrf_vtol`): "what is that black string or something hanging down? is
that for repelling? make sure thats not baked into the base art for it - animation is key to make this feel realistic
for real deployments".

## What was wrong

`vtol()` in `tools/art/g12_roster_models_veh.gd` drew a fast-rope hanging from a rope bar, three troops standing in an
open side door, and the slid-back door leaf in every frame: idle, move, fire, landed, parked, the hover frames and every
idle12 / move12 / fire12 / reload12 frame. So the aircraft flew round the map with men in the door and a rope
dangling 2.6 m below it, all the time.

## References looked at

- Bell V-280 Valor: two 6 ft (1.8 m) sliding side doors; the fast-rope bar slides out of the door and the troops go
  straight out. The wing over the cabin keeps the downwash off them. First fast-rope trials in 2019.
  (Military Times, 2018-03-01, "The V-280 tilt-rotor aircraft could change the way air assault troops operate";
  helis.com news "V-280 fast rope", 2019; Wikipedia "Bell V-280 Valor".)
- FRIES (fast-rope insertion / extraction system): a bar on the cabin wall or door that swings out; a thick rope hangs
  from it to the ground; men slide down with gloved hands and feet; a release handle frees the rope from the bar after
  the last man, and it drops. (Wikipedia "Fast-rope"; Skycore Aviation "Skycore explains FRIES"; Dillon Aero Mi-17
  FRIES bar product page; Marine Corps MCRP 3-01B.1 HRST manual, contents only.)
- Spacing: several men can be on one rope at once, about 3 m apart (Wikipedia "Fast-rope"). Our ropes are short
  (about 5.8 m), so each rope carries one man at a time: the men go down the left and right ropes in turn, one man
  every 0.6 s, and each man's slide (1.2 s) ends as the next man on the same rope starts.
- How a man rides the rope (same sources, looked at again for the review fixes): both gloved hands on the rope above
  his head, one above the other; knees drawn up and the boots locked on the rope below him; body leaning back from the
  rope; helmet and pack on. The rope's foot lies on the ground in a loose pile, and the rotor wash bows the middle.
- In transit the doors are shut and nobody stands in them (V-280 flight photos in the same articles).

## What changed (as it stands after vtoljoin12, 2026-12-09)

Art (model `tools/art/g12_roster_models_veh.gd`, generator `tools/art/g12_roster.gd`):
- Base frames: both side doors are shut (an aft leaf with a small window and a fixed forward panel). No rope, no rope
  bar, no troops. The door gun the owner approved stays exactly where it was, on the left; it looks out of a gunner's
  window cut in the left forward panel. The right forward panel has a plain window.
- Frame set `deploy12` (15 frames, drawn from the model like fire12, in the 1x and @2x sheets, all 8 facings). A door,
  bar and rope on each side, as on a UH-60 that fast-ropes from both cabin doors at once:
  - 0 both doors half open (also used while they shut)
  - 1 doors open, both bars out (each reaches 2.5 m from the centre line), ropes thrown and still falling
  - 2, 3 hold: the ropes reach the ground and swing in the rotor wash (two positions)
  - 4 to 7: a man on the left rope, slide steps 0 to 3 (right rope empty)
  - 8, 9: a man on the right rope, steps 2 and 3 (left rope empty: the last man)
  - 10 to 13: a man on the left rope at step i and one on the right at step i + 2 (the steady drop)
  - 14 ropes let go: their tops fall and they pile on the ground
  (vtoljoin12c: the two landed step-out frames are gone, see below; every deploy frame draws the craft 1.5 m higher)
  Only men ON a rope are drawn. A man on the ground is the real soldier unit, so he is never drawn twice. Each man on
  a rope has legs (knees up, boots on the rope), both arms up on it, a helmet, a pack and a lean out from the rope.
- Cell 198 x 152 (vtoljoin12c, the higher deploy hover; 198 x 138 before; 198 x 128 at HEAD), pivot (99, 105).

View (`presentation/view/veh_anim61.gd`, hook in `presentation/view/entity_layer.gd`):
- In the air the picture follows the sim tick for tick. The hook passes `snap.g7u[id].rope12` and the snapshot tick to
  `VehAnim61.deploy12_col`. Rig: doors 6 ticks, bars and ropes 8 ticks, then hold. Each man is on his rope for 24
  ticks that end on the tick before the sim puts him on the ground, so the next man's slide starts before his drop
  tick. Stow: ropes let go 12 ticks, then doors shutting, then base frames when the stow ends.
- The view keeps no clock of its own in the air, and does not read the moving flag there, so a one-tick moving blip
  changes nothing. With no `rope12` in the air it never rigs on its own: door shut, no rope.
- Landed (no `rope12`; the sim puts all the men on the ground in one tick): when the cargo count falls the doors open
  and shut once (frame 0, 0.6 s). No man is drawn in the door: they are already real units beside the craft.
- A drop cut short by a move order (the sim drops `rope12` the tick the craft moves or sets down): the ropes and the
  open doors are gone at once; the shut-door base frame is drawn while the craft sinks back to its normal height
  (0.3 s).

## Numbers before and after (shipped 1x sheet)

| | before | after |
|---|---|---|
| rope-coloured pixels in the idle frame, rows 0-7 | 36 20 19 6 16 45 42 23 | 0 in every base frame |
| troop-uniform pixels in the idle frame, rows 0-7 | 20 2 0 0 0 23 37 0 | 0 in every base frame except reload12 (the olive ammo can) |
| lowest pixel below the pivot, idle, rows 0-7 | 33 24 21 17 19 28 31 34 px | 11 15 12 11 13 17 13 11 px |
| frames in the sheet | 23 | 38 (15 deploy12, two ropes) |
| cell | 198 x 128 | 198 x 152 |
| @2x sheet width | 9108 px | 15840 px (under the 16384 px texture limit) |

Only the VTOL's files changed: a file-hash check of `assets/art/g12_roster/` before and after shows the VTOL's unit,
mask, @2x, spin, shadow, wreck and icon files and `manifest.json` (only the `a_cg_qrf_vtol` entries in `vehicles`,
`vehicle_wrecks` and `files`) changed; nothing else.

## Checks

- `tests/test_vtolrope12.gd` (10 tests, as it stands after vtoljoin12): no rope and no doorway troops in any base
  frame, on both sides; the 17 deploy12 frames exist, ropes in all 16 hold cells, men on a rope in all 8 facings, left
  and right men on opposite sides; the picker is driven by the sim's `rope12` ticks (no clock of its own in the air),
  the landed step-out fallback, a cut-short drop, a one-tick moving blip changes nothing; the frame-men table equals the
  model poses; the entity_layer hook test injects `rope12`; the muzzle point stays within 1 px of the gun.
- `tests/test_vtolsim12.gd` test 10 (end to end): six men loaded, unload ordered, and at every tick the frame the view
  picks matches the sim phase, no man is both on a rope and on the ground, men alternate sides and stand at the foot on
  their drop tick (two facings).
- Revert probes (each swapped in, run, swapped back; each failed its test): slide after the drop tick, one rope only,
  the old 1.75 m foot, the hook without `rope12`, the snapshot without `sides`.
- `bash tests/run.sh --only=test_vtolrope12,test_vtolsim12,test_art12z,test_muzzle7,test_art,test_anim12,test_anim12_runtime,test_art_unique12,test_draw12z,test_air12_close,test_heli12,test_transport,test_air_transport,test_g10_content,test_anim61,test_animb61,test_motion12,test_view12_close,test_view5,test_view6,test_hot_state,test_thread,test_vtol8,test_mobility`:
  `RESULT pass=223 fail=1 files=24`. The one fail was the timing check `test_thread::test_snapshot_matches_world`
  (3636 vs 1620 us), run while the five hash runs used the CPU; run alone right after: `RESULT pass=4 fail=0 files=1`,
  TESTS OK. So 224 of 224 pass.
- Options-off hashes unchanged: 6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37.
- Pictures, new design only: `.plan/s12/tmp/vtolrope12/vtol_base_8.png` (idle, 8 facings) and
  `.plan/s12/tmp/vtolrope12/vtol_deploy_strip.png` (3x, the drop in order for sheet rows 1, 3, 5 and 7).

## The other aircraft in the same model file

Picture: `.plan/s12/tmp/vtolrope12/others_hook_watch.png` (idle, four facings each).
- Medevac Hook (`hook()`): the same fault. Every frame draws the rescue hoist arm with a cable and an orange litter
  basket hanging about 3 m under the cabin, and the side door is drawn open. The hoist and litter belong only to a
  rescue. Not changed here.
- Watch Rotor (`watch()`): no deployment prop. Its weapons, wheels and radar dome are fixed parts of an Apache-type
  aircraft and belong in every frame. Nothing to fix.

## Still not right

- In sheet rows 3 and 7 (the side-on facings) the far rope hangs straight behind the near one on screen: both are
  in view (20 to 47 rope px each), but they read as one line with men above and below.
- At game scale (1x) each man on a rope is about 10 to 12 px tall.
- While the craft is in the deploy hover (1.5 m higher), its selection ring and health bar stay at the normal height.
- An unload ordered while the doors shut at the end of the stow puts the ropes back at once: the craft and ropes pop
  back to the hover picture in one frame (rare; the sim side is right).
- The door gun is hidden under the wing in sheet rows 3 and 7; the muzzle point there lies on the wing (the 1 px test
  only finds the nearest drawn pixel). Shots in those two facings start from the wing. Pre-existing since vtolfix12.
- The Medevac Hook's hoist cable and litter are still baked into every frame (above); it needs the same treatment.
- Pre-existing, not from this work: bank_l row 7 and bank_r row 3 touch the cell's top edge (a rotor tip may be cut).

## Review fixes (vtolrope12b, 2026-12-09)

The review (`.plan/s12/tmp/review/findings_rope.json`) found six things. What was wrong and what changed:

1. The view threw the rope during the approach. The picker only checked "unloading and not landed", and the
   snapshot sets the unload flag up to 4 tiles before the drop point while the craft still flies. The reviewer's probe
   gave `[0,0,0,1,1,1,1,2,2,3,3,3,2,2,2]` for a moving craft (door, bar, rope on the way in), then no let-go frame
   on landing and a one-frame base frame between stowing and the landed wait. Now (`VehAnim61.deploy12_col`, rebuilt
   as phases wait / rig / land_wait / slide / stow / close / land, settled within one call): the same probe gives
   `[-1 x 15]` flying in, `[0 x 10]` landed waiting, then 0 0 0 and the step-out 11 / 12, and back to -1 only after
   the door shuts. Drop and fly off: `[0,0,0,-1,...]` (door shutting, no rope). A random test over 60 runs of
   300 frames: rope frames on a moving or landed craft 0.
2. No test drove the `entity_layer.gd` hook. New test: an entity layer with a stand-in match view and a real
   snapshot of a VTOL; unloading and held still in the air it draws the hold frames; with the flag off, flying in, or
   landed with nothing to unload it draws no deploy cell. With the five hook lines deleted it fails ("unloading,
   held still in the air: the hold frames are drawn ([])"); checked, then restored.
3. `cargo_slots`: the owner's call (need posted by vtolrope12a, seq 3332). Not touched.
4. The doc's air unload rule was wrong; corrected above under "Still not right".
5. Troops at the rope foot: done later in vtoljoin12 (the sim puts each man at his rope foot).
6. The men read as cylinders and the rope as a tilted rod. The men on the rope now have legs with knees up and boots on
   the rope, both arms up on it, a helmet, a pack and a lean; the man at the foot and the landed men have two legs, arms
   and a pack. Spacing: hands about 2 m apart, a gap of 0.5 to 0.6 m between one man's boots and the next man's
   helmet (was about 0.15 m, so they merged). The rope bows mid-way, differently in each hold and slide frame, and its
   slack foot lies along the ground. Only the VTOL was regenerated (`g12_roster.gd -- --only=a_cg_qrf_vtol
   --hd_only=a_cg_qrf_vtol`); a file-hash check of `assets/art/g12_roster/` shows only `units/a_cg_qrf_vtol.png`,
   `units/a_cg_qrf_vtol@2x.png` and `manifest.json` changed (in the manifest only the two file rows and the VTOL's
   byte count). Cell 198 x 134 and pivot unchanged; base frames unchanged. `tools/art/muzzle7_gen.gd` re-run:
   `assets/art/muzzle7.json` and `muzzle12_model.json` came out byte-for-byte the same. Backups:
   `.plan/s12/tmp/vtolrope12/backup_b/`.

Pictures: `.plan/s12/tmp/vtolrope12/vtol_base_8.png` (unchanged design, kept) and a new
`.plan/s12/tmp/vtolrope12/vtol_deploy_strip.png`: the 13 deploy frames in play order at 3x game size (the @2x sheet
x 1.5), one sheet row per strip row: rows 6, 0 and 7. I looked at the 2x sheet in rows 6, 0, 3 and 7.

## vtoljoin12 (2026-12-09): the picture follows the real drop

Joined this lane with vtolsim12 and fixed the second review (`.plan/s12/tmp/review/findings_rope2.json`):
- Row 0 (men merge in facing 0): the man standing at the rope foot is no longer drawn; only men on a rope are.
- Row 1 (men drawn twice): the view reads the sim's `rope12`; each slide ends on the man's drop tick.
- Row 2 (moving blip): in the air the frame comes only from `rope12`; the moving flag is not read there.
- Row 3 (bank frames touch the top edge): pre-existing, left alone.
- Two ropes, one from each side door. References: US Army / Skycore notes on FRIES (the bar slides out past both
  cabin doors, a release handle each side); DVIDS image 6016789 (5th SFG soldiers sliding down ropes from opposite
  doors of a UH-60 at the same time). In every facing at least one rope and its men are in view.
- Rope feet 2.5 m out from the centre line in the model (bar 1.65 m out of the door) and in the sim.
- Regenerated only the VTOL (`g12_roster.gd -- --only=a_cg_qrf_vtol --hd_only=a_cg_qrf_vtol`). A file-hash check of
  `assets/art/g12_roster/` shows only the VTOL's unit, mask, @2x, spin, shadow8, wreck and icon files and
  `manifest.json` changed, and in the manifest only the VTOL's `vehicles` and `vehicle_wrecks` entries and its `files`
  rows. `tools/art/muzzle7_gen.gd` re-run: `muzzle7.json` and `muzzle12_model.json` byte-for-byte the same; muzzle gaps
  [1,1,0,0,1,1,0,0] px. Backups: `.plan/s12/tmp/vtoljoin12/backup/`.
- Tests: `tests/test_vtolrope12.gd` rewritten for the new frames and the sim-driven picker (changed expectations: frame
  count 17, rope in all 16 hold cells, men in all 8 facings, left and right men on opposite sides, the picker driven by
  `rope12` ticks, landed fallback, cut-short drop, moving blip, frame-men table equals the model poses, hook test
  injects `rope12`). The old clock tests (rig 0.7 s, slide after the drop, random flags) are gone with that clock.
- Pictures (new design only): `.plan/s12/tmp/vtolrope12/vtol_base_8.png` (idle, 8 facings, 2x) and
  `.plan/s12/tmp/vtolrope12/vtol_deploy_strip.png` (3x: doors, ropes, hold, men left / both / right, ropes let go,
  doors shutting, for sheet rows 1, 3, 5 and 7, so both door sides are seen).

## vtoljoin12c (2026-12-09): review fixes

Two reviews (`.plan/s12/tmp/review/findings_join1.json`, picture; `findings_join2.json`, sim). What was wrong and
what changed:

1. Far rope hidden in 4 of 8 facings (sheet rows 0, 2, 3 and 7, not the two the doc named), and its men landed under
   the hull on screen. A probe (`.plan/s12/tmp/vtoljoin12c/clear.gd`) tried every rope foot from 1 to 6 m out and
   6 m aft to 3 m forward: at the old hover (2 m) no foot is clear of the hull in all 8 facings; moving it further
   out only puts it deeper behind the hull and wing. Lifting the craft is what works: at +1 m the 2.5 m foot is 5 px
   clear everywhere, at +1.5 m 10 px. So the feet stay at 2.5 m out, 0.7 m aft (model and `Transport.rope_foot`, as
   before) and every deploy frame draws the craft 1.5 m higher (`HZ12`; ropes about 5.8 m). The view climbs into that
   hover while the doors open and the bars swing out (about 1 px a tick over 14 ticks) and sinks back while the doors
   shut at the end of the stow, so the craft never jumps (`VehAnim61.deploy12_climb` and `dy12`, applied in
   `entity_layer.gd`; the hover bob is held still while the ropes are out). Measured on the shipped sheet: each sim
   rope foot is 10 px or more from the hull in every row; with one rope drawn alone, rope pixels in view per row
   [left, right] = [48, 33] [69, 50] [38, 47] [20, 47] [41, 71] [67, 56] [71, 41] [47, 27].
2. Landed step-out never played (the sim unloads a landed craft in one tick, so the cargo count was already 0). Now the
   view remembers the count: when it falls while landed the doors open and shut once (0.6 s). The two frames of men in
   the door are removed from the sheet (15 deploy frames, was 17), since those men are already on the ground.
3. Feet jumped 5 to 7 px on landing in rows 1 and 5. The real cause was not only the sway: rows 1 and 5 are drawn
   turned 0.36 rad past 45 degrees (`row_yaw` HEAD_TWIST), so the model's foot was 0.9 m off the sim's. The model now
   takes that turn back out for the bar end and rope foot (`foot12`), holds the rope's sway at zero at its foot, and
   puts the last-step man's feet on the foot point. Measured feet minus sim foot, all rows, both ropes: 2 px or less
   (worst [-2, -2], row 3 left).
4. Sim test gap: new `test_save_and_load_during_the_stow` saves after the last man is down; the drop ends on tick 123 in
   both games and the hashes match. With the `rope12` clause of `_cache` removed it fails.
5. An unload ordered during the stow started a second 40-tick rig. Now the phase goes back to drop and the next man goes
   down one gap (12 ticks) later; `rope12.ro` marks the tick, so the view starts his slide there. Measured: men down at
   +12, +24, +36, +48, +60 ticks after the order (was +41 first), ropes still alternating, nobody lost or duplicated.
6. After a move order mid-drop the doors showed half open in flight for 0.3 s. Now the shut-door base frame shows at once.
7. Doc lines corrected above (spacing, frame count, landed, hidden-rope rows, troops at the foot, door gun rows 3, 7).

Only the VTOL was regenerated (`g12_roster.gd -- --only=a_cg_qrf_vtol --hd_only=a_cg_qrf_vtol`). File-hash check of
`assets/art/`: only the VTOL's unit, mask, @2x, @2x mask, spin, spin @2x, shadow8 and wreck files and
`g12_roster/manifest.json` changed (in it only the VTOL's `vehicles`, `vehicle_wrecks` and `files` rows).
`tools/art/muzzle7_gen.gd` re-run: `muzzle7.json` and `muzzle12_model.json` byte-for-byte the same. Backups:
`.plan/s12/tmp/vtoljoin12c/backup/`.

Tests changed in `tests/test_vtolrope12.gd` (this round's file): the landed fallback test became
`test_landed_unload_opens_and_shuts_the_doors`; the cut-short test now expects the base frame; the rope-below-hull
proxy is 6 px (rows 1 and 5 have both feet beside the craft on screen). New: `test_climb_into_the_deploy_hover_and_back`,
`test_both_rope_feet_clear_of_the_hull_in_every_facing`, `test_last_slide_feet_on_the_sim_foot`. In
`tests/test_vtolsim12.gd`: new tests 11 and 12. Revert probes, each run and restored: `_cache` clause removed (test 11
fails), stow re-open removed (test 12 fails), `HZ12 = 0` (hull-clear and climb tests fail), the old sheet (hull-clear,
feet and frame tests fail).

Picture: `.plan/s12/tmp/vtolrope12/vtol_deploy_strip.png` (3x, the drop in order for sheet rows 0, 2, 3 and 7, the
four that hid the far rope; both door sides in each) and `vtol_base_8.png` refreshed (same design, larger cell).
