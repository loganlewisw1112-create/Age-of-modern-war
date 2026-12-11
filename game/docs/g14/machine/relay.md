# Relay: full animated sheets (G14 Machine unit)

Mobile signal node, about 3 m long. Hacks and swarms need one nearby; it is the faction's weak point. Art only:
nothing under `assets/`, no unit definition, no game code. Look follows the approved pilots (Harrower, Drillfang).

## Files

| What | Where |
|---|---|
| Posable model and every frame's pose | `tools/art/g14_mach_relay_anim.gd` |
| Sheet generator (cells, merge, manifest, icon, contact) | `tools/art/g14_mach_relay_sheet.gd` |
| GIF previews | `tools/art/g14_mach_relay_preview.py` |
| Sheets, @2x, masks, icon, manifest, contact sheet | `docs/g14/machine/relay/` |
| Previews | `docs/g14/machine/relay/preview/` |

Build (from `game/`, one Godot process at a time):

```
godot --headless --path . -s tools/art/g14_mach_relay_sheet.gd -- --cells --rows=0-7 --hk=1 --tmp=<dir>
godot ... --cells --rows=0-7 --hk=2 --tmp=<dir>
godot ... --merge --tmp=<dir>
python3 tools/art/g14_mach_relay_preview.py docs/g14/machine/relay
```

## Design

Low four-legged carrier: wedge prow, top armour plate with flaring side skirts, spike-footed jointed legs, four corner
stabiliser spades on hydraulic arms (spike-pointed blades with bright steel edges), and a three-stage telescoping
lattice mast hinged on the back that carries three folding needle-tipped antenna petals and a cyan signal core.
Cell sizes are cropped per set to the union of its frames.

## Sets (8 facings each, row r = V7.row_yaw(r))

| Set | Kind | Frames | fps | What happens |
|---|---|---|---|---|
| idle | idle | 4 | 6 | mast stowed along the back, core blinks, hull breathes |
| move | move | 8 | 12 | diagonal trot, spades and mast stowed |
| deploy | signature | 6 | 8 | spades drop and dig in (dust), hull lifts, mast rises and telescopes, petals unfold, core lights |
| pulse | attack | 6 | 8 | cyan rings expand over the ground from the core, petals flex, a stand-in post lights when a ring reaches it |
| pack | defense | 6 | 8 | petals fold, mast telescopes shut and lies down, spades fold up, skirts drop, hull hunkers flat |
| death | death | 6 | 8 | arcs, mast topples, legs buckle, fire and smoke, wreck |

Previews: one GIF per set (facings 1 and 5, @2x, soldier scale figure clear of the action), `turn_8_facings.gif`,
`showcase.gif`. Check: `python3 /home/claude/mach14/verify_unit.py relay`.
