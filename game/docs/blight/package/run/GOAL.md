# Blight units: run GOAL (Deep, frozen at owner "go", 2026-12-12)

For: Logan (to see each Blight unit) and his coding agents (to build them).
Outcome: all 42 core Blight units (10 Fungal Horrors, 18 War-bugs, 6 Lashers, 5 Flyers, 3 Titans) in one handoff folder,
in the exact format of the approved G14 Machine handoff, drawn from the owner-approved Blight concept models.

## Done when (frozen)
1. Folder layout, file naming and manifest match the G14 Machine handoff, side by side.
2. Every unit: one sheet per animation set (8 facings by V7.row_yaw, frames as columns), @2x rendered at twice the size,
   team masks, manifest, icon, one GIF per set + turn_8_facings + showcase, the approved concept sheet, a unit doc.
3. Kills are shown on the game's own assets: attack GIFs composite the game's Human A rifleman / MBT sprites
   (assets/generated/units) and their real death frames. Sheets carry no victims (game-ready).
4. Each unit's contact sheet shows it beside the game's own rifleman and MBT at true scale.
5. The Machine checks, copied with only the paths changed (run/verify_unit.py, run/mask_check.py), PASS for every unit.
6. A separate reviewer (not the builder) checks 1-5 and reports PASS/FAIL.

Out of scope: the Turned, structures, pods, rot ground; stats and balance; sound; AI and game code; GitHub pushes.
Stop if: the owner rejects the pilot look; a unit will not pass the checks after two fix passes.

## Milestones
- M1 format lock (done 2026-12-12: format table sent to the owner).
- M2 pilot: gnasher -> both checks PASS + owner approves the look.  <-- STOP GATE
- M3 families: Fungal Horrors, War-bugs, Lashers, Flyers, Titans (owner sees each family).
- M4 package + separate review.
