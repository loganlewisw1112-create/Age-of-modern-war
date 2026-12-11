# Jammer (Machine, ground): full animated sheets

Art only: nothing under `assets/`, no content JSON, no game code. Built to the approved pilot look (Harrower, Drillfang).

Design: an area-hacker stilt machine about 3.5 m long, fragile and spindly. Four thin stilt legs (hip mount, thigh with a
ram, knee drum, shin, a long sharp spike foot with a bright edge) carry a small pod made of thin plates with exposed
cabling and a rear cell stack. On top a violet core sits in a mount ringed by six tuning-fork emitter tines: a jointed
stem (knuckle at the kink), a U bridge and two prongs tapered to real points with a bright steel edge and a violet
emitter tip. Two sharp probes poke forward under the orange sensors. Same faction look as the Gorilla Brute and Vault
Spider (gunmetal plates, orange sensors, cyan and amber accents, hydraulic rams, HD bolt detail) but light and tall.
Not the EW Node (three-dish vehicle) or the Jammer Obelisk (building).

## Files

| What | Where |
|---|---|
| Posable model and every frame's pose | `tools/art/g14_mach_jammer_anim.gd` |
| Sheet generator (cells, merge, icon, contact, manifest) | `tools/art/g14_mach_jammer_sheet.gd` |
| GIF previews | `tools/art/g14_mach_jammer_preview.py` |
| Sheets, @2x, masks, icon, manifest, contact sheet | `docs/g14/machine/jammer/` |
| GIFs | `docs/g14/machine/jammer/preview/` |

Build, from `game/`:

```
godot --headless --path . -s tools/art/g14_mach_jammer_sheet.gd -- --cells --rows=0-7 --hk=1 --tmp=<dir>
godot ... --cells --rows=0-7 --hk=2 --tmp=<dir>
godot ... --merge --tmp=<dir>
python3 tools/art/g14_mach_jammer_preview.py docs/g14/machine/jammer
```

## Format

10 px per metre, 8 facing rows (row r = `V7.row_yaw(r)`), one cell per set cropped to the union of that set's frames plus
a small pad, pivot under the body. `@2x` is rendered from the model at twice the size (`MM.HD = true`), not enlarged.
`_mask` marks the team panels (top plates of the pod; none on the final burnt-out death frame). Effects (violet rings,
domes, arcs, beam, sparks, smoke) are drawn beside or under the machine, or as thin lines and small glows over it, so the
silhouette stays readable. The stand-in targets are generic: a status-light post and a turret box.

## Sets

| Set | Kind | Frames | fps | Loop | What moves |
|---|---|---|---|---|---|
| idle | idle | 4 | 6 | yes | pod breathes, tine ring turns slowly, core glow and sensors pulse, one small arc between tines |
| move | move | 8 | 12 | yes | delicate trot on the four stilts (diagonal pairs, feet lift and plant), pod bobs and rolls, tines sway |
| charge | attack | 4 | 10 | no | tines spread wider each frame, pod crouches, core glow builds, arcs jump between the tine tips and to the core |
| pulse | signature | 8 | 10 | no | tines flare and the core flashes, a violet ring and dome burst out over the ground with arcs crawling on it, two stand-in posts lose their status light, spark and go dark |
| jam_building | attack | 6 | 10 | no | tines swing forward and converge, pod leans in, a tight violet beam reaches 4.5 m to a stand-in turret box whose lights go out one by one while the barrel droops |
| hunker | defense | 4 | 8 | no | legs fold, pod drops onto the ground, tines bend inward into a closed cage, cyan gleams on the tines |
| death | death | 6 | 8 | no | hit and arcs, legs buckle and splay, pod falls, tines droop, core flickers out, smoke, burnt-out wreck |

## Fix pass (2026-12-10, after the two-key review)
- Fix 1 (hunker): pod now lowered to ground contact (pz -1.03, feet pulled in, knees folded flat); tines close in a clean 4-frame progression (lean 18 to -24 deg, kink 0 to -34 deg, length 1.0 to 0.7) and curve inward to meet over the core as a cage.
- Fix 2 (jam_building): the turret stand-in has a roof status lamp (green while live, amber flicker at the first hit frames, dark after the beam lands) and a longer barrel that droops to 32 deg; the smoke puffs now sit above and behind the turret so the barrel stays visible.
- All sets, @2x, masks, icon, contact sheet and GIFs re-rendered; mask_check and verify_unit re-run (evidence/jammer/mask_fix.log, verify_fix.log).

## Fix pass 2 (2026-12-10)
- jam_building (r2): the turret stand-in barrel now points sideways from an outboard hinge on the box side (direction 0.6 x, 0.8 y in model space) so the beam never covers it; it is longer (1.6 m), light steel with a bright top highlight and a dark muzzle; level in frames 0-2, sags 14 deg in frame 3, hangs 40 deg below level in frames 4-5. Status light behaviour kept (green, amber, dark). Only the jam_building set changed; merge, contact sheet and all GIFs re-rendered.
