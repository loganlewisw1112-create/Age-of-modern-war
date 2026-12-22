# AoMW • Human Faction A • Heavy VTOL V4

**Status:** original fictional game-art approval candidate. Revised from the supplied V3 handoff. This is not a physical aircraft design or operational weapons system. The canonical renderer and game repository are unchanged.

## Review video

The separate `AoMW_Heavy_VTOL_V4_96s.mp4` is a 96-second geometry-based review at 1280×720, 24 independently rendered frames per second (2,304 pose samples). H.264 in an MP4 container, no audio. Every pose is computed from the AoMW Python preview model, not an image-generated video. The low-light second demonstration is an intentional cut, not a continuation of the cargo unloading scene. The flight path is authored spline animation, not an aerodynamic simulation. The background, lights and dust are review composites.

| Time | Review sequence |
|---|---|
| 0–8 s | Personnel and crate ingress, rear ramp secure |
| 8–16 s | Vertical departure and landing gear retraction |
| 16–24 s | Precision hover, heading and lateral transition |
| 24–32 s | Cruise transition and smooth bank |
| 32–40 s | Modeled front turret visual cue test |
| 40–48 s | Hinged wing display bays, rear turret and vent light cues |
| 48–56 s | Continuous return turn |
| 56–64 s | Approach, gear extension and touchdown |
| 64–72 s | Rear ramp and personnel/cargo egress |
| 72–80 s | Separate night departure demonstration |
| 80–88 s | Low-light transit with wing navigation cues |
| 88–96 s | Night recovery and descent |

## What changed

- Preserved V3 hull, large main pods, canopy, aft vestibule, cargo ramp and landing bogies. Added two smaller independently posed auxiliary pods, so there are two visibly attached pods on each wing. The fixed wing yokes, collar meshes and moving parts use shared pivot points; the two smaller pods have conspicuous cylindrical visual connections. These are art assemblies, not engineered thrust hardware.
- Replaced the V3 floating-style chin and underwing emitters with separately modeled chin and rear turret silhouettes. Two wing-mounted display bays have their own lid geometry, outboard hinge transform and inert payload silhouettes. Rear vent apertures are distinct geometry. The bright cues are visual-only and evaluated from the corresponding part transforms; there is no target tracking, projectile simulation, real weapon functionality or missile deployment animation. Overlay cues are not fully depth-tested.
- Replaced per-key smoothstep root motion (which stopped at every authored key) with one continuous C2 cubic spline for each flight demonstration and clamped endpoint velocities. Pod, ramp, gear and bay values use quintic transitions. The camera follows root position and altitude without per-frame bounding-box zoom; ramp opening adds a smooth framing offset. The night pass is deliberately separate.
- Existing crew and crate are still simplified authored props; full interior, contact-aware gait, wheel roll, detailed suspension, flight dynamics and repair/damage visuals are not complete.

## Preview sprites

The `sprites/manifest.json` contains the authoritative preview cell dimensions, pivot, facing rows and file hashes. The states sheet has five pose columns, and four separate 8-frame transition sheets cover ramp, landing gear, bay lids and vector-pod transitions. Each has eight facing rows, true 1× and rerasterized 2× density (not upscales). Total: 592 atlas cells, plus four individual 4× review renders. Reverse the transition order for the opposite visual action as appropriate. They are preview exports, not native ANIM12/MOTION12 assets. Do not replace the game's atlas without validating IDs, pivots, masks and playback against the actual Godot project.

## Transport gameplay prototype

`source/transport_gameplay.py` is a standalone, tested **abstract RTS transport controller**. It is not wired to the AoMW engine. It checks ramp and flight state, abstract cargo slots, destination selection, landing-zone-clear input, optional auto-opening the ramp at arrival, loading/unloading, and maintenance entry/exit. It waits for named animation-completion events. `source/test_transport_gameplay.py` exercises a delivery mission, interlocks/capacity and servicing. Default eight abstract slots are a proposal, not an approved unit capacity or a physical payload specification. Auto-open is implemented; actual automated passenger unloading/pathfinding is not.

### Gameplay development scope for review

| Role | Status |
|---|---|
| Personnel transport and supply delivery | Art review and standalone event/state prototype |
| Mixed cargo and troop movement | Abstract slot support; in-game inventory and routing pending |
| Precision hover and VTOL | Authored visual sequence; runtime navigation pending |
| Landing-zone waiting and auto-open | Standalone prototype; actual terrain/occupancy query pending |
| Casualty evacuation / medevac cargo | Abstract cargo type only; dedicated interior and medical system pending |
| Logistics route automation | Destination field only; repeating route and depot reservation pending |
| Recovery and repair | Service state prototype; recovery equipment and visual damage/repair pending |
| Night navigation | Video preview; separate native night layers pending |
| Defensive/offensive game visuals | Model silhouettes, hinged bays, short cosmetic light cues only; gameplay balance and events pending |
| Vehicle loading / heavy lift | Not implemented; requires approved scale, cargo opening, internal clearance, and actual game vehicle compatibility |
| Emergency return, degraded condition, forced landing | Not implemented; future fictional game states |

## Rebuild and integration

Use the original `AoMW_Renderer_Handoff` package as the external renderer dependency. Keep the canonical Godot workshop source-locked. The provided `source/heavy_vtol_v2.py` and `heavy_vtol_v3.py` are retained dependencies of the additive V4 model. Python 3.10+, NumPy, SciPy, Pillow, Numba and FFmpeg are required. Current video script is tested in Linux with fork-based workers and DejaVu fonts; on Windows use WSL or adapt the multiprocessing setup/font paths. The MP4 plays independently of the renderer.

```
python source/export_v4.py --renderer /path/to/AoMW_Renderer_Handoff --out sprites_rebuilt
python source/flight_v4.py --renderer /path/to/AoMW_Renderer_Handoff --out review_rebuilt --fps 24 --workers 4
cd source
python -m unittest -v test_transport_gameplay
```

Before integrating into the actual game, port the approved model and preview action set to the game-pinned Godot workshop, verify native eight facings, stable 1×/2× pivots, team/shadow masks, visibility/depth layers, real-map compositing and runtime animation events. Review ramp/gear clearance, cargo entry and exit contacts, preview effects occlusion, and all visual joints. The Python renderer does not establish pixel-perfect Godot parity. No live repo changes were made.
