# HD12 lane hd_cnb: hi-def sheets for art group g12_cnb

Written by the orchestrator. The lane's agent (`hd_cnb`) ended on a network error after its full regenerate and
before it wrote this file; the code comments it left and the orchestrator's own checks are the sources here.

Generator `tools/art/g12_cnb.gd` (section HD12, `_hd_sheet`), models `tools/art/g12_cnb_models.gd` (`static var HDK`,
helpers `_hd_*`, section HD12 at the end).

## Result (orchestrator's run, 2026-12-03)

- `HD12_CHECK group=g12_cnb units=20 ok=20 skip=0 upscaled=0 fail=0`
- `ANIM12_CHECK_INF group=g12_cnb units=18 ok=18 skip=0 fail=0`
- 18 foot soldiers and the two APCs have `units/<id>@2x.png` and `@2x_mask.png`; the APCs' `_gun` and `_rkt`
  sheets have them too. 48 files, about 7.2 MB.
- Existing files: 70 of the 71 files hashed by the agent before it started (`.plan/s12/tmp/hd_cnb/before.md5`)
  are byte-identical. The one that differs is `manifest.json`, which gained the `hd` entries.

## How the sheets are made

- Soldiers: every frame of the normal sheet, in the same order and facing rows, is drawn again by the same figure
  with `HDK = 2`: the rig at twice the size on a cell 2 fw x 2 fh, pivot doubled, every pixel offset doubled. It is
  a redraw, not an enlargement. With `HDK = 1` the normal sheet comes out exactly as before.
- APCs: every world point of the built model is scaled by 2 about the pivot (`_hd_scale`), so the model renders at
  twice the size on a cell twice the size.
- `--hd=<id,id>` limits the pass to some soldiers. It is for development only; a plain run builds everything.

## Detail added at hi-def only

- Legs: a dark edge on the shadow side of thigh and shin so the near leg reads over the far one, a lit seam down
  the thigh, cloth bunched above the knee, knee pad face and strap, the crease behind the knee, boot cuff, laces,
  heel and sole.
- Arms: shadow-side edges, dark hems on the team armband (the band keeps the team colour), elbow crease, sleeve
  cuff, glove knuckle highlight and thumb gap.
- Torso: harness shoulder straps, belt buckle, two belt pouches, canteen at the back hip.
- Chest plate: corner bolts, lit top edge, flaps over three magazine pouches with the floor plates showing.
- Pack: top flap and two compression straps with buckles.
- Head: helmet edge and crown highlights, lens glints, mask valve, filter ribs, welding slit, goggles, and a face
  under the hard hat.
- Weapon: butt pad and stock comb, pistol grip and trigger guard, top rail, ejection port, magazine floor plate,
  handguard slots, front sight, muzzle device, sling; by kind the shotgun's fore-end ridges and shells, the DMR's
  scope, the launcher's chambers, the harpoon's barbs and the jammer's LED.
- APCs: a bolt head in from each corner of every armour plate over 0.4 m2 and a panel seam across every
  four-sided plate over 1.3 m2, shown while the plate faces the camera. Glass and team-colour faces stay clean.

## Not verified

- The orchestrator looked at the hi-def strips of the team leader and the marksman only. The agent's last status
  says it looked at four soldiers and both APCs.
- The check writes no strip for the two APCs, so their hi-def sheets were not viewed by the orchestrator.
- No second regenerate was run to compare the `@2x` bytes run against run.
- The agent's token use is not known: it ended without a usage figure, so its budget audit could not be run.
