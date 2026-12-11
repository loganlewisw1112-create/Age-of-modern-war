# Harrower: top-tier Machine ground unit (G14 Machine units)

Art only: nothing is written under `assets/`, no unit definition and no game code. Owner-approved design, 2026-12-10.

**Harrower** is a huge ground war-machine, about 9 m long: four braced crab legs, a low armoured hull, two heavy
claw-arms out front and a sensor head sunk in a slot between the shoulders (three orange eyes and a visor bar behind a
brow plate). It is a melee brawler against every unit and best against heavies. It does not attack buildings and
carries no gun. Industrial demolition machine plus crab: the claws have real hinge pins, every arm and leg joint has a
hydraulic ram, and the jaws carry hazard bars. It shares no part of the Gorilla Brute's shape (no fists, no ape stance).

## Files

| What | Where |
|---|---|
| Posable model and every frame's pose | `tools/art/g14_mach_harrower_anim.gd` |
| Sheet generator (sets, manifest, icon, contact sheet) | `tools/art/g14_mach_harrower_sheet.gd` |
| Looping previews (Pillow only) | `tools/art/g14_mach_harrower_preview.py` |
| Sheets, @2x sheets, masks, icon, manifest, contact sheet | `docs/g14/machine/harrower/` |
| GIF previews | `docs/g14/machine/harrower/preview/` |

Build (from `game/`, about 4 minutes, one Godot process):

```
godot --headless --path . -s tools/art/g14_mach_harrower_sheet.gd -- --set=idle      (once per set: idle walk hit puncture disarm rip guard death)
godot --headless --path . -s tools/art/g14_mach_harrower_sheet.gd -- --finish        (manifest, icon, scale figure, contact sheet)
python3 tools/art/g14_mach_harrower_preview.py docs/g14/machine/harrower
python3 /home/claude/mach14/verify_unit.py harrower
```

## Format

- True scale: 10 px per metre. Hull 6.1 m, about 10.6 m from the rear block to the claw tips at rest (the owner's 9 m is the body and legs, within the shot list's +-25 % overall), 7.8 m across the feet; the 1.8 m soldier is 18 px.
- 8 facings, row r = `V7.row_yaw(r)` (`g7_cn_vehicles.gd`). Every cell 300 x 240 px, pivot (150, 140) = ground point under the hull.
- `@2x` sheet for every set (the model rebuilt at twice the size with HD12 bolt, seam and hose detail, not enlarged).
- Team mask per set (`_mask.png`, 1x size; `_@2x_mask.png` for the hi-def sheet): team panels on both shoulder pauldrons,
  the two dorsal deck plates and the rear engine block. Sheets carry the neutral grey team colour, as the G12 machine sheets.
- The soft ground shadow is baked into each cell.
- Effects (sparks, flashes, dust, smoke, steam, fire) are decals drawn in the cell. The stand-in targets (an armour plate
  on a post, a tubular weapon on a post) are generic olive-tan test pieces, not any Human unit.

## Sets

| Set | Kind | Frames | fps | Loop | What happens |
|---|---|---|---|---|---|
| idle | idle | 4 | 6 | yes | hydraulic breathing, claws flex open and shut, head scans in its slot, a stack vents steam |
| walk | move | 8 | 10 | yes | four-beat crab trot (legs a quarter cycle apart, planted 75 % of the cycle), hull bobs and rolls, claws counter-swing |
| hit | attack | 6 | 10 | no | coil, rear back with the right claw raised, swing (streak), impact with sparks and dust, follow through, recover |
| puncture | attack | 6 | 10 | no | claw closes, spike housing heats, claw lunges, the spike drives out through a plate (hole with torn petals), withdraw |
| disarm | attack | 6 | 10 | no | claw opens wide, closes on a weapon, clamps, wrenches it round (claw rolls, barrel bends), it snaps off in the claw, recoil |
| rip | signature | 8 | 6 | no | slow rise (frames 1-2): both arms spread high, jaws wide, hull rears, beacon strips on arms and jaws flash amber to hot white; grab (3); wrench (4); tear, bolts shear (5); toss (6); plate lands, steam (7) |
| guard | defense | 4 | 6 | yes | arms crossed up in front of the hull, hull dropped, legs braced wide, hold with a shudder and a deflected spark |
| death | death | 6 | 8 | no | hit and flash, a leg buckles, hull sags and the eyes go dark, arms drop, reactor goes up, smoke and fire, burnt wreck |

The rip's windup is the deliberate tell: two full frames (333 ms at 6 fps) of arms raised, jaws wide and the amber beacon
strips flashing before the lunge.

## Mechanisms modelled

- Claw: wrist hinge, palm, fixed lower jaw, upper jaw on a hinge pin driven by a jaw ram (the ram's rod follows the jaw
  heel as it opens), hook tips, teeth, hazard bars, and a drive-spike housing; the spike runs out between the jaws for the puncture.
- Arm: shoulder drum, upper arm, elbow hinge, forearm, rams on the shoulder and the elbow; the elbow is solved from the
  wrist target (two-bone arm, 2.0 m + 2.1 m), so claws can be planted on a target.
- Leg: hip pod, thigh, knee hinge (axis follows the leg plane), shin, ankle, braced foot pad with ground anchors, ram
  from hull to shin; each foot is planted and the knee solved (1.9 m + 2.4 m).

- Gripper revision (owner gate, 2026-12-10, "sharper grippers"): each jaw is now a tapered blade ending in a hooked talon point, with a row of four pointed serration teeth and a bright steel edge highlight on the inner edge; the blunt box tips and the hazard bars on the jaws are gone (hazard marking moved to the wrist plates); the puncture spike is a long tapered needle. Hinge pins, rams, poses and frame counts are unchanged.

## Known gaps

- The cell (300 x 240) is sized for the rip's toss and the puncture target; most frames use well under half of it.
- The smoke is lumpy discs, not a true volume.
- Runtime use (sprite loader, hit timing from the frames) is a game-build item and not started.

- Fix pass (previews only): the soldier scale figure now stands in its own strip at the left edge of every GIF panel, clear of the unit's full-reach claws and every stand-in target; all GIFs regenerated (model, sheets, masks unchanged).
