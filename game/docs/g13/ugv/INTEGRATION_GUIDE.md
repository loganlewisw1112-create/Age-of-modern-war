# Integration guide: G13 UGV fleet, UGV Works and UGV Bay

This guide is for the coding agent that wires this package into Age of Modern War (Godot 4.7). Read `UGV_FLEET_SPEC.md` (v1.3) first: it's the source of truth, and this guide only says where things go.

Repo baseline the art was built against: `loganlewisw1112-create/age-of-modern-war` @ `3f228bff`. The art tools use only that commit's shared kit:
- `tools/art/g7_cn_mesh.gd`
- `g12_lib.gd`
- `g7_cn_lib.gd`
- `pix.gd`
- `g7_cn_vehicles.gd`
- `g6_lib.gd`

## 1. Copy the files in
| Package path | Repo path |
|---|---|
| `art/units/<id>/*` | `game/assets/art/g13_ugv/units/<id>/` |
| `art/buildings/*` | `game/assets/art/g13_ugv/buildings/` |
| `art/fx/*` | `game/assets/art/g13_ugv/fx/` |
| `tools/*.gd`, `tools/*.py`, `tools/g13_ugv_viewer.html` | `game/tools/art/` |
| `content/defs_g13_ugv.json` | `game/content/g13/defs_g13_ugv.json` |
| `docs/*.md` | `game/docs/g13/ugv/` |

To regenerate everything from the repo root (`game/`), use Godot 4.7.x headless:
```
godot --headless --path . -s tools/art/g13_ugv_sheet.gd -- --out=res://assets/art/g13_ugv/units
godot --headless --path . -s tools/art/g13_ugv_works.gd -- --out=res://assets/art/g13_ugv/buildings
godot --headless --path . -s tools/art/g13_ugv_fx.gd -- --out=res://assets/art/g13_ugv/fx
python3 tools/art/g13_ugv_verify.py --units assets/art/g13_ugv/units --buildings assets/art/g13_ugv/buildings --fx assets/art/g13_ugv/fx --mbt assets/generated/units/mbt.png --spec docs/g13/ugv/UGV_FLEET_SPEC.md --defs content/g13/defs_g13_ugv.json
python3 tools/art/g13_ugv_contact.py --units assets/art/g13_ugv/units --buildings assets/art/g13_ugv/buildings --out docs/g13/ugv/preview --mbt assets/generated/units/mbt.png
```
- The output is deterministic: the same inputs give the same PNGs.
- Measured on a 2-core Linux box: the drones took 1.5–2.5 min each for M/H and about 45 s for L (1x + @2x). The Works took about 6 min and the Bay about 2 min.
- Use `--ids=` and `--hk=1` for quick passes.
- Look check, with no sheets written: `godot --headless --path . -s tools/art/g13_ugv_preview.gd -- --out=/tmp/look.png`.

## 2. Drone sheets (`<id>_manifest.json`)
**Files:**
- One PNG per state: `<id>_<state>.png`.
- Rows are facings and columns are frames.
- The rows follow the house convention: 8 rows, row r = `g7_cn_vehicles.row_yaw(r)`, listed in `row_yaw_deg`.
- `repair` has only rows `[0, 4]`: the two facings along the UGV Bay service lanes.

**Each state gives:** `frames`, `fps`, `loop`, `rows`, `cell` [w, h], and `pivot` [x, y]. The pivot is the ground point under the hull centre. There are `@2x` versions (`cell@2x`, `pivot@2x`): the model is rebuilt at twice the size, not upscaled.

**Team colour:**
- `<file>_mask.png` is white where the team colour goes.
- Sheet pixels under the mask are greyscale.
- Tint them the same way the existing G12 units are tinted.

**States:**
| State | Notes |
|---|---|
| `idle`, `move` | Track links and wheels advance with distance and loop over 6 frames. Move the unit in the sim. The sheet doesn't translate. |
| `fire` / `fire_aux` | `fire` is the main weapon. `fire_aux` is the secondary, and only M and H hulls have it (see spec 1b main / aux). Play once per shot. `muzzle` gives the main weapon's screen offset from the pivot for each row. |
| `brace` | Deploy, 6 frames. Play it reversed to undeploy. Breakers must be braced before ATGM fire (`requires_brace`), and UGV-L Breaker's `fire` is drawn braced. |
| `jam` | Autonomous or jammed loop: amber optic and antenna flicker. Play it while the link is lost (spec 2a). |
| `launch` | Ramp launch from the Bay (Bay L2): dust and a speed streak, played once on exit. |
| `repair` | Docked in the Bay: the battery cassette slides out and the ammo lid opens. Loops. |
| `death` → `wreck` | `death` plays once (burning). Then show `wreck` (1 frame) as the leftover wreck (`leaves_wreck`). |

**Crop sizes:** each state's cell is the union of its base frames and both kit overlays. The Skyward `fire` cells are wider than the other drones' because the Weapon T3 laser beam in `fire_ow` reaches several metres out.

**Tier-3 overlays (spec 3b ★):**
- `<id>_<state>_ow.png` is the Weapon T3 kit. `<id>_<state>_oa.png` is the Armor T3 kit.
- They exist for `idle`, `move`, `fire` and `fire_aux`.
- Draw them over the base frame using the same cell and pivot.
- Each overlay holds only the pixels the kit adds or changes, so it composes cleanly at runtime.
- For any other state, draw the base frame only. They're short, one-off animations.

## 3. Building sheets (`ugv_works_manifest.json`, `ugv_bay_manifest.json`)
**Format:** one PNG per animation. Frames run left to right in one row. The pivot is the footprint centre on the ground.

**UGV Works:**
- Footprint 8×5 tiles (32×20 m). The long axis runs down-right on screen. The rollout doors are on the +x short end.
- Use the composites loader for the non-square footprint.
- **Settled (G13 slice 8, STK-01):** the loader is `presentation/art/composite13.gd`. Its key is `footprint: [w, h]` in tiles, as in the Anvil and Juggernaut manifests and in the building definitions. It also reads the `footprint_tiles` of these two manifests, so they stay as they are; `footprint_m` is not read.

**UGV Bay:**
- Footprint 4×5 tiles. It snaps to the Works' +x end, which gives a combined footprint of 12×5.
- Its receiving doors on −x line up with the Works doors.

**Works animations:**
| Group | Animations | Notes |
|---|---|---|
| Build | `construct` (8) | Then `idle_l1` |
| Idle | `idle_l1` / `idle_l2` / `idle_l3` (6, loop) | |
| Level-up | `up_l1_l2`, `up_l2_l3` (10) | Then the next idle |
| Damage, per level | `damaged_lN` (1), `burning_lN` (6, loop), `ruin_lN` (1) | |
| Assembly overlays | `line1_<role>` and `line2_<role>` (12) for picket, skyward and breaker | **Overlays** over frame 0 of `idle_l1` (line 1) or `idle_l3` (line 2) |

The assembly overlays show the core variant of each role going through chassis, tracks, payload, the scan arch, then roll-off through the door, which opens inside the overlay. Play an overlay while that line is building. Line 2 only exists at L3.

**Bay animations:**
| Group | Animations |
|---|---|
| Build and idle | `construct` (8), `idle_l1`, `idle_l2` |
| Level-up | `up_l1_l2` (10, second storey) |
| Ops at both levels | `doors_lN` (6), `service_lN` (6, loop, service arms working) |
| Ops at L2 only | `ramp_l2`, `lift_l2`, `hatch_l2` (tunnel hatch) |
| Damage | `damaged`, `burning` and `ruin` for each level |

**Bay L2 lift and deck (spec 4a, owner note I16):**
- `idle_l2` shows the lift car parked at the deck with the landing door open and the deck partly filled with parked L drones.
- `lift_l2` (6 frames, play once) is the ride up: board at ground with the apron-side door open → doors shut → car rises while the turntable swings the drones a quarter turn → arrives → deck door opens and the drones drive out onto the landing. **Play it reversed for a ride down** (deck → ground → sortie).
- Deck storage is data, not art: `a_ugv_bay.deck` in the defs gives 32 L-only bays; `slots_ground` is 12. The art draws the same 32 bay outlines (the verifier checks the count in `g13_ugv_works.gd` against spec and defs).
- Suggested logic: the sortie order releases ground-floor drones first; deck drones queue at the lift, `lift.per_trip.l` (2) per `lift.trip_s` (6 s, a [D] default), then use the normal exit doors.

## 3b. Effects (`ugv_fx_manifest.json`, spec 5d)
There are seven one-row sheets: `interceptor_launch`, `interceptor_burst`, `laser_beam` (loop), `loiter_launch`, `aps_intercept`, `airburst_40mm` and `relay_blink` (loop). Each has 1x, @2x and an empty mask. The manifest gives each sheet's pivot meaning:
- `laser_beam` runs +x from the emitter. Rotate it toward the target and scale x to the range.
- `aps_intercept`'s shrapnel cone points +x. Rotate it to face the threat.
- `relay_blink` is the breadcrumb node the Bay drops at a tunnel exit.

## 4. Game data (`content/defs_g13_ugv.json`, a draft)
**Contents:**
- 9 units, 9 weapons and 9 production entries, at `facility: a_ugv_works`, with `requires_works_level` 1/2/3.
- 2 buildings.
- 30 research entries: 27 role-track tiers and 3 global techs.
- `rules.link` and `rules.swarm`.
- `stage_unlocks["8"]`.

Every number comes from the spec, including the defaults the spec lists in section 1b-2 (EW pod radius, radar sharing, building sight, global-tech research time, power draw, twin-HMG `weapon_count`). Match the key names to the loaders that exist:
- `weapon_aux` (a second weapon)
- `requires_brace`
- `ugv.*` blocks
- `buildings.*.abilities`
- `levels`

**Still to implement as systems (none exist yet):**
- The control link and jamming (spec 2a).
- Autonomous mode.
- The swarm bonus (2b).
- The maintain-a-fleet queue (2c).
- The Bay's storage slots, sortie, rearm/repair, ramp launch and tunnel deploy (4).
- Overlay drawing for tier-3 kits.

**Open owner question, spec 6:** the existing `a_ugv` (Motor Pool, Stage 9) and the LP-only `g71_ugv_mg` overlap in role. Left unchanged.

## 5. Done-when for the wiring run (suggested)
1. A UGV Works placed at Stage 8 plays `construct`, then `idle_l1`. Queuing a UGV-L Picket plays `line1_picket`, and the drone rolls out.
2. A target count of 2 for one variant rebuilds a destroyed drone with no click.
3. Walking a drone out of link range switches it to the `jam` sheet, and it returns home after 10 s.
4. The `g13_ugv_verify.py` checks still pass on the files in the repo.
