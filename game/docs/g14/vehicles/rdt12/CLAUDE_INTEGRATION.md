# Claude Code / project repository integration brief

## Objective and boundaries

Integrate the approved RDT-12 V0.3 visual asset into the actual AoMW game project through the repository's existing vehicle and passenger systems. Treat this as an additive asset lane. Do not replace the renderer, overwrite existing vehicle IDs, modify unrelated assets, or claim native parity based on the preview films. Inspect the actual target branch and existing implementation before making changes. Keep a rollback diff. The package itself does not grant approval to push or deploy code.

## 1. Repository discovery

- Locate the game-pinned Godot binary/version, unit catalog, transport logic, sprite registry, rendering backend, team-mask convention, map scale, selection footprint, collision shape, passenger entity and save/load interfaces.
- Read the renderer `START_HERE.md`, workshop README and canonical `ANIM12_CONTRACT.md`, `MOTION12_CONTRACT.md`, `REBUILD12_CONTRACT.md` (and relevant HD requirements). The supplied renderer is a dependency, not a replacement for any newer verified game-pinned implementation. Reconcile any version differences explicitly.
- Confirm faction assignment and a nonconflicting runtime asset ID. The preview ID is `rdt12`. Do not treat it as a registered game ID.

## 2. Current asset contract (observed)

| Property | 1x | 2x |
|---|---|---|
| Atlas | 3024 x 896 RGBA | 6048 x 1792 RGBA |
| Cell | 144 x 112 | 288 x 224 |
| Pivot | 70,66 | 140,132 |
| Layout | 21 columns x 8 rows | 21 columns x 8 rows |
| Facing rows | 0 through 7, manifest order | same |
| Renderer parity | not verified | not verified |

Exact column order: `travel`, `drive_0` through `drive_7`, `turn_left`, `turn_right`, `deploy_1` through `deploy_7`, `deployed`, `interior`, `damaged`. Each sheet has 168 full composite cells. The 32 inspection views use an independent 544 x 448 cell and 268,264 pivot; do not use them as interchangeable runtime frames. Source coordinates: +X forward, +Y right, +Z up. Check facing-to-heading mapping against the game; never infer it from the filename alone.

## 3. Rebuild and native integration

Unpack the renderer ZIP; follow its dependency setup. From the extracted `AoMW_Renderer_Handoff` directory, replace `<handoff>` with the extracted vehicle handoff's absolute path:

```sh
python -m pip install -r requirements.txt
python render.py render rdt12 --custom "<handoff>/01_vehicle/RDT12_V03/source/rdt12.py" --states travel,drive_0,drive_1,drive_2,drive_3,drive_4,drive_5,drive_6,drive_7,turn_left,turn_right,deploy_1,deploy_2,deploy_3,deploy_4,deploy_5,deploy_6,deploy_7,deployed,interior,damaged --scale 1 --out output/rdt12_v03_1x
```
Repeat with scale 2 and a new output directory. For the native mesh adapter, stage with:

```sh
python "<handoff>/01_vehicle/RDT12_V03/source/stage_native.py" . --out output/rdt12_native_stage
```

This helper is preserved from V0.3; its previous run was interrupted. Verify its result and resolve any adapter compatibility issues before proceeding. Staged JSON is not a complete canonical model overlay or runtime registry entry. Use the actual pinned Godot and authoritative workshop to generate the appropriate native artifacts; validate pivots, facing conventions, frame and mask semantics, colors and compositing. Preserve source lock and existing frame columns. The current preview has no separate team masks or runtime component layers. Generate required masks according to game conventions without adding visible insignia. Do not change vehicle colors to force a team mark. Obtain owner review if the team-color behavior conflicts with the unmarked design.

## 4. Animation and transport integration proposal

- Map movement to existing `move12` and wheeled `motion12` contracts only after checking native frame dimensions and the actual movement cycle. Validate wheel phase against game distance and correct turning/settling. The current eight `drive_*` poses are input candidates, not verified runtime ANIM12 entries.
- Author actual idle animation, combined access/drive states where needed and independent visual access components where supported. Current atlas deploy sequence is combined; independent sliding/rear door behavior is demonstrated in review code but not delivered as a separate runtime layer.
- Use unarmed animation semantics (`anim12_unarmed` if supported by the actual game) for the sensor-only model. Do not invent firing states.
- Connect the game's existing transport commands to board, seated and disembark presentation. Keep the simulation as the authority for occupancy; visual passengers cannot create or delete real units. Use an appropriate visual transition if pathing or an access animation cannot complete. Keep twelve seats as the current design target, subject to roster balance approval.
- Add suspension/ground contact and passenger movement improvements through the existing game systems. Review footage uses procedural transforms and illustrative effects, not calibrated vehicle or infantry physics. Infantry clip collision and foot placement still require work.
- Keep review overlays, camera cuts, captions, synthesized sounds and rain outside the runtime unit catalog. WAVs are editable review sound prototypes, not a licensed production sound library claim.

## 5. Acceptance gates

1. Asset import succeeds on target platform; unique ID; no unintended renderer or existing asset changes.
2. Native 1x/2x sprite exports and any required masks pass repository checks; visually compare with approved V0.3 at normal gameplay zoom and close-up; no alpha clipping or anchor jumps.
3. On a real game map, verify idle, start/stop, forward/reverse, steering, obstacle presentation, door operation, passenger count, board/unboard, interrupted actions and damaged-state transitions. No wheel/foot sliding beyond agreed visual tolerance, door clipping or duplicate passengers.
4. Verify transport occupancy survives selection changes and save/load, and that unavailable/destroyed vehicles are handled by existing game logic. Test pathfinding and collision with the actual map.
5. Profile representative unit counts and texture memory on target hardware; report measured results, not guesses. Keep runtime changes behind existing asset registry or a compatible opt-in path until accepted.
6. Provide native outputs, integration diff, tests, short actual-game video, rollback instructions and explicit open issues to the owner. Do not present demo render footage as live-game acceptance evidence.

## 6. Demonstration source reproduction

The preserved scripts in `03_demo_source` were executed in a Linux review environment. They use Python multiprocessing `fork`, hardcoded default `/mnt/data` paths and DejaVu font paths; Windows users should use WSL or port and validate these assumptions. Dependencies: Python with NumPy, Pillow, SciPy, Numba; FFmpeg/ffprobe for video. No font files are distributed. Set `AOMW_RENDERER` to the absolute extracted renderer root and `RDT_MODEL` to the absolute V0.3 `rdt12.py` path before executing. The scripts automatically use their own `frames` directories. `--samples` renders selected frames; full rendering can be compute-intensive. The original extended script normally renders even-index frames and the historical export additionally rendered some odd frames; exact frame-by-frame film reconstruction would need those intermediate choices, which are not retained as a separate schedule. The supplied final MP4 is authoritative. Do not overwrite it during rebuilds.

## 7. Approved film sequence

| Time | Segment |
|---|---|
| 00:00–00:06 | Acceleration, turning and braking |
| 00:06–00:15 | Opening access parts and loading |
| 00:15–00:16.5 | Cabin cutaway |
| 00:16.5–00:21 | Loaded mobility and reverse |
| 00:21–00:30 | Unloading and closure |
| 00:30–00:42 | Steering course |
| 00:42–00:54 | Ride and suspension |
| 00:54–01:04 | Reverse parking |
| 01:04–01:12 | Independent access-system tests |
| 01:12–01:25 | Passenger boarding |
| 01:25–01:33 | Interior inspection |
| 01:33–01:45 | Rain and night mobility |
| 01:45–01:58 | Passenger exit and closure |
| 01:58–02:00 | Final inspection |

120 seconds, 1024 x 576, 24 FPS H.264/AAC, 2,880 output video frames. Original 30 seconds: 720 output frames. Extended section contains repeated frames. No real defense-agency endorsement or measured test data is implied.
