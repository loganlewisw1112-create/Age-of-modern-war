# Wasps (Machine, air swarm): full animated sheets

Art only: nothing under `assets/`, no content JSON, no game code.

Design: a swarm of 5 cheap hunter drones drawn as one group flying about 2.5 m up with ground shadows. Each drone is about
1.1 m long: banded wasp abdomen, narrow waist, thorax, head with one orange eye, two ducted rotors on short jointed arms
(ram per arm, cyan rim lights, bolts), and a long tapered stinger lance (steel shaft, amber tip, bright edge lines, two
swept barbs). Same faction look as the Gorilla Brute and Vault Spider. Not the Drone Swarm, Micro Drone, Stinger or Hornet.

## Files

| What | Where |
|---|---|
| Posable model and every frame's pose | `tools/art/g14_mach_wasps_anim.gd` |
| Sheet generator (cells, merge, icon, contact, manifest) | `tools/art/g14_mach_wasps_sheet.gd` |
| GIF previews (zoom x2 over the @2x sheets) | `tools/art/g14_mach_wasps_preview.py` |
| Sheets, @2x, masks, icon, manifest, contact sheet | `docs/g14/machine/wasps/` |
| GIFs | `docs/g14/machine/wasps/preview/` |

Build, from `game/`:

```
godot --headless --path . -s tools/art/g14_mach_wasps_sheet.gd -- --cells --rows=0-7 --hk=1 --tmp=<dir>
godot ... --cells --rows=0-7 --hk=2 --tmp=<dir>
godot ... --merge --tmp=<dir>
python3 tools/art/g14_mach_wasps_preview.py docs/g14/machine/wasps
```

## Format

10 px per metre, 8 facing rows (row r = `V7.row_yaw(r)`), one cell per set cropped to the union of its frames, pivot = ground
point under the group centre. `@2x` is rendered from the model at twice the size. `_mask` marks team panels (abdomen and
thorax top faces of each living drone). Stand-in targets (ground slab, antenna mast) are generic.

## Sets

| Set | Kind | Frames | fps | Loop | What moves |
|---|---|---|---|---|---|
| hover | idle | 4 | 6 | yes | bobbing, formation breathes, rotors spin, eye pulses |
| fly | move | 8 | 12 | yes | nose down, formation strung out and snaking, speed streaks |
| dive | attack | 6 | 10 | no | drones tip over in sequence, stoop on the slab lance first, sparks and dust, pull up |
| sting | signature | 6 | 8 | no | swarm converges on the mast, jabs in turn with sparks, the lamp flickers and goes out, smoke |
| evade | defense | 4 | 8 | no | drones jink apart in different directions, banking, with streaks |
| death | death | 6 | 7 | no | hit one by one, tumble with smoke trails, small ground bursts, burnt wrecks |

Palette note: drones were recoloured to the Machine gunmetal palette (MD abdomen and ducts, MH/MX thorax and head) with thin amber banding on a dark abdomen, one small orange eye, cyan rim lights and the steel lance with its amber tip; geometry, poses and frame counts are unchanged.

Fix pass (2026-12-10): team mask. Real team panels added to the model (dpoly team faces): a thorax saddle plate, an abdomen top plate and a team-coloured annulus on each rotor duct lip, so every intact drone shows team colour at 1x (about 5 px per drone at facing 1 in hover). Amber bands unchanged. All sets, @2x, masks, icon, contact sheet and GIFs re-rendered; median mask hover 6.7%, fly 5.8% (mask_check).
