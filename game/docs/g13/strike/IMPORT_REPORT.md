# Strike group art: import report (G13 slice 8, STK-00 and STK-01)

2026-12-25. The three finished packages were copied into the repo and connected to the game. No picture was redrawn or changed.

## 1. Copy

- 1518 new files, 165 MB. Every copy was compared with its source by size and sha256. No existing file was overwritten.
- The Anvil files come from the Juggernaut package (Anvil v2). The older Anvil package holds the same paths; 25 of its files differ, and v2 was used.
- `assets/art/`: g13_anvil 217 files, g13_juggernaut 7, g13_juggernaut_hangar 410, g13_ugv 804.

**Kept local (owner decision 41), not in this tree:** `tools/art/g13_anvil_dropship_model.gd` and `tools/art/g13_juggernaut_model.gd`. These tools are in the repo but only run on a machine that has those two files:

- g13_anvil_dropship_designs.gd, g13_anvil_sprites.gd
- g13_juggernaut_designs.gd, g13_juggernaut_sprites.gd, g13_juggernaut_showcase.gd
- g13_juggernaut_hangar_model.gd, g13_juggernaut_hangar_sprites.gd, g13_juggernaut_hangar_designs.gd

The game, its tests and the four verifiers do not need them.

## 2. Verifiers

| Verifier | Result |
|---|---|
| G13_VERIFY (Anvil) | PASS |
| G13_JVERIFY (Juggernaut) | PASS |
| G13_HVERIFY (hangar) | PASS |
| G13_UGV_VERIFY (drones, works, bay, effects) | checks=2293 failures=0, as in the package |

On Windows start the UGV verifier with `PYTHONUTF8=1`. Without it Python reads the "2×" in the spec wrongly and skips two checks (2291).

## 3. Regeneration

Each group was made again from its script in a scratch project and compared with the repo files.

| Group | Result |
|---|---|
| g13_juggernaut | 7 of 7 files byte identical |
| g13_ugv effects | 29 of 29 byte identical |
| g13_anvil | 217 of 217 byte identical |
| a_ugv_l_skyward | 61 of 61 byte identical |
| a_ugv_l_picket | 24 of 61 byte identical, 37 differ (see below) |
| a_ugv_l_breaker | 61 of 61 byte identical |
| the three M and the three H drones (a_ugv_m_*, a_ugv_h_*) | 73 of 73 byte identical, each |
| UGV Works and UGV Bay | 154 of 154 byte identical |
| g13_juggernaut_hangar | 410 of 410 byte identical |

**UGV-L Picket:** the script in the package draws another tier 3 weapon kit than the picture in the package: a larger white pod instead of the small tan one. The kit makes the `idle`, `move` and `fire` cells 3 pixels taller. In the compared `idle` sheets the drone itself and the armour kit are the same pixel for pixel. The packaged pictures were kept.

## 4. Motion check

`tools/art/anim12_check.gd --motion`, every unit in the normal unit format:

| Unit | Result |
|---|---|
| a_anvil_dropship, a_anvil_dropship_2 | OK (kind: hover) |
| a_anvil_fuel_robot | FAIL: no `anim61.motion12.kinds` |
| a_anvil_repair_mite | FAIL: no `anim61.motion12.kinds` |
| a_juggernaut | FAIL: `anim61.turnstep12_l` needs 4 or more frames |
| a_juggernaut | FAIL: `anim61.turnstep12_r` needs 4 or more frames |
| a_juggernaut | FAIL: `motion12.gait` has no `feet_x` / `feet_z` (it has legs, duty, order, stride_m) |

What that means in the game:

- The two robots have the older three-frame track cycle and no declared kind. They drive with moving tracks, but the checker cannot measure them.
- The Juggernaut has a 12-frame walk, but no frames for turning on the spot. It turns without stepping. Its foot positions are not written down, so foot sliding is NOT VERIFIED.
- These need new frames or new data from the model scripts. Nothing was changed here, because the art is approved.

**The nine drones, the UGV Works and Bay, and the effects** are state sheets without `motion12` data, so this checker cannot read them. Their frames were compared directly instead: 605 rows of 113 sheets.

- No empty frame, no loop that stands still, and no jump at a loop point.
- 46 of the 605 rows have one step where nothing changes: 45 `fire` / `fire_aux` rows, nearly all with the same settled picture as the last two frames, and the `relay_blink` effect. While a drone fires this is a pause of 1/12 second, not a fault in the drawing.
- This does not prove that wheels and tracks turn at the right speed over the ground. That is NOT VERIFIED for the drones.

## 5. How the game loads the art

- `presentation/art/composite13.gd` reads the `composites` sections, the two UGV building manifests, the drone manifests and the effects. The Anvils, the two robots and the Juggernaut go into the normal unit art.
- The footprint key is `footprint: [w, h]` in tiles. The UGV manifests' `footprint_tiles` is read as well (INTEGRATION_GUIDE.md section 3 is updated).
- Nothing is read in a match without the rule `strike13`. With the rule, reading the manifests takes about 20 ms and 1 MB. Sheets load on worker threads when first drawn and stay up to 160 MB (PROVISIONAL); a test match with Works, Bay and nine drones used 12 MB.
- The hangar's night pictures are painted at night already. The match's night tint is taken out of them, or they would be darkened twice.
- Icons of the hangar, the Works, the Bay and the drones are cut from their idle pictures. The packages have no icon files for them.

## 6. What the art does not have

1. **UGV Works and Bay: one side only.** At camera turns 1 and 3 the picture is mirrored, so the footprint is right but the door numbers read backwards. At turns 1 and 2 the doors are drawn on the wrong end. The simulation always uses the +x end. Two more views would fix it.
2. **UGV Works and Bay: no night pictures.** They get the normal night tint; their windows do not light up.
3. **Anvil drop facility: no night pictures and no construction pictures.** Construction stages are planned as ANV-R1. Until then the building site shows its empty yard, darkened (PROVISIONAL).
4. **Works and Bay ruins** always show level 1, because the game's wreck record does not keep the building's level.

Pictures of every state: open `presentation/debug/strike_gallery13.tscn`.
