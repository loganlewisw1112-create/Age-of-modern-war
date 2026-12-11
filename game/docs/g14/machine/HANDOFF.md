# G14 Machine units: art and animation handoff

14 new Machine faction units for Age of Modern War, designed in chat on 2026-12-10 and drawn by the game's own
Godot art pipeline (`tools/art/g12_lib.gd` render kit, the Machine palette and part kit in
`tools/art/g12_machine_models.gd`). Art only: nothing is written under `assets/`, there are no unit definitions
and no game code. Built against repo commit `49afd73d G13 scope: slice 5 matches the approved air wing floors`. Nothing was pushed.

**Owner sign-off:** all 14 units approved as built on 2026-12-10 (12:01 PT), after the review and fix pass.

## How to use

Drop the `game/` folder onto the repo's `game/` folder. It only adds files (every file name starts with `g14_mach_`
or sits under `docs/g14/machine/`). To rebuild a unit from `game/`:

```
godot --headless --path . -s tools/art/g14_mach_<id>_sheet.gd -- <the modes listed in docs/g14/machine/<id>.md>
python tools/art/g14_mach_<id>_preview.py
```

## Units

| Unit | Check | Team-mask check | First review verdict | Animation sets (frames) | GIFs | Files |
|---|---|---|---|---|---|---|
| Harrower (`harrower`) | PASS checks=147 | PASS | ACCEPT WITH NOTES | idle (4), walk (8), hit (6), puncture (6), disarm (6), rip (8), guard (4), death (6) | 10 | 46 |
| Warbeast (`warbeast`) | PASS checks=131 | PASS | ACCEPT WITH NOTES | idle (4), walk (8), charge (8), gore (6), claw (6), brace (4), death (6) | 9 | 41 |
| Drillfang (`drillfang`) | PASS checks=163 | PASS | ACCEPT WITH NOTES | idle (4), walk (8), burrow (8), tunnel (4), surface (6), tail_strike (6), claw_pin (6), tail_guard (4), death (6) | 11 | 51 |
| Grinder (`grinder`) | PASS checks=147 | PASS | ACCEPT WITH NOTES | idle (4), crawl (8), burrow (6), tunnel (4), arm (6), detonate (8), emp_disarmed (6), death (6) | 10 | 46 |
| Borer (`borer`) | PASS checks=163 | PASS | ACCEPT WITH NOTES | idle (4), move (8), burrow (8), tunnel (4), surface (6), unload (6), bunker_breach (8), retreat (6), death (6) | 11 | 51 |
| Rift (`rift`) | PASS checks=147 | PASS | ACCEPT WITH NOTES | idle (4), move (8), burrow (6), cut (6), fissure_open (8), fissure_close (6), surface (6), death (6) | 10 | 46 |
| Relay (`relay`) | PASS checks=115 | PASS | ACCEPT WITH NOTES | idle (4), move (8), deploy (6), pulse (6), pack (6), death (6) | 8 | 36 |
| Jammer (`jammer`) | PASS checks=131 | PASS | ACCEPT WITH NOTES | idle (4), move (8), charge (4), pulse (8), jam_building (6), hunker (4), death (6) | 9 | 41 |
| Skitters (`skitters`) | PASS checks=115 | PASS | ACCEPT WITH NOTES | idle (4), scuttle (8), leap_bite (6), rebuild (6), scatter (4), emp_death (6) | 8 | 36 |
| Wasps (`wasps`) | PASS checks=115 | PASS | ACCEPT WITH NOTES | hover (4), fly (8), dive (6), sting (6), evade (4), death (6) | 8 | 36 |
| Shrike (`shrike`) | PASS checks=115 | PASS | ACCEPT WITH NOTES | hover (4), cruise (8), strafe (8), fire (4), evade_roll (6), crash (6) | 8 | 36 |
| Mantis (`mantis`) | PASS checks=131 | PASS | ACCEPT WITH NOTES | fly (8), land (6), idle_landed (4), deploy_snipe (6), fire (6), liftoff (6), death (6) | 9 | 41 |
| Pavise (`pavise`) | PASS checks=115 | PASS | ACCEPT WITH NOTES | idle (4), move (8), raise (4), block (6), shove (6), death (6) | 8 | 36 |
| Mantlet (`mantlet`) | PASS checks=115 | PASS | REJECT | idle (4), move (8), wall_deploy (6), block (6), bash (6), death (6) | 8 | 36 |

The review verdicts are from the first independent review, before the fix pass. `run/FIXES.md` lists what was
fixed after it, and `run/reviews/_fixpass.md` (if present) is the second reviewer's check of those fixes.

## What is in each unit folder (`game/docs/g14/machine/<id>/`)

- `<id>_<set>.png`: one sheet per animation set. Rows are the 8 facings (row r = `V7.row_yaw(r)`), columns are frames.
- `<id>_<set>@2x.png`: the same sheet rendered from the model at twice the size (HD detail), not enlarged.
- `<id>_<set>_mask.png` (and `_mask@2x.png`): team-colour mask.
- `<id>_manifest.json`: every sheet's frames, cell size, pivot, fps, loop flag, kind, and the preview list.
- `<id>_icon.png` (32x32), `<id>_contact.png` (look check beside Gorilla Brute and Vault Spider).
- `preview/*.gif`: one GIF per set (facings 1 and 5), `turn_8_facings.gif`, `showcase.gif`.
- `../<id>.md`: the unit doc (design as built, build commands, fix-pass notes).

Scale is true scale: 10 px per metre at 1x, 20 at @2x; the soldier is 18 px.

## Game work these sheets still need (not started, out of scope here)

- Unit definitions, stats, costs and roles for all 14 units.
- A per-part damage system: the Harrower's rip / disarm and the Grinder's leg break both damage one part of a heavy
  walker (leg, weapon, armour plate).
- A bunker-entry behaviour for the Borer (breach an Understrike bunker, unload inside, retreat).
- A temporary terrain block for the Rift's fissure.
- Loader support for per-set sheets with their own cell sizes and pivots (read them from the manifest).
- Stand-in targets (posts, plates, crates, the bunker box, the leg post) are drawn into the attack frames to show
  the action. For in-game use those sets need a pass that renders the unit without the stand-in.

## Known overlaps with units already in the game (owner decision pending)

Borer / existing Burrower, Grinder / existing Sapper, Wasps / Drone Swarm and Micro Drone, Pavise / Shield Drone,
Relay / Relay Lattice and Coordinator Node, Jammer / Jammer Obelisk and EW Node. The Machines also already have a
unit named Juggernaut (`m_juggernaut`), the same name as the new Human one.

## Run records (`run/`)

`GOAL.md` (frozen Done-when checks), `shotlists.json`, `DESIGNS.md`, `CONTRACTS.md`, `BUILDER_BRIEF.md`,
`REVIEW_BRIEF.md`, `FIXES.md`, `verify_unit.py`, `mask_check.py`, `reviews/` (one file per unit plus the roster
review), `evidence/final/` (both check lines per unit from the last run), `evidence/orch/` (ORCH's own look
montages and check logs), `board/board.jsonl` (the agent board: caps, statuses, audits, incidents).

