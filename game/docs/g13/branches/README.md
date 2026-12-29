# Borer branches (VEH-03, U3-10): pictures and how the game lays them

Pictures: `assets/art/g13_branches/<borer>_<branch>.png` (normal size) and `_2x.png` (hi-def), 8 rows = the 8 facings of the borer's sheet.
Data: `manifest.json`, section `packs13`, key `<borer>|<branch>`; the keys inside an entry mean the same as for the package kits
(`docs/g13/packages/README.md`, table "Key / Meaning"), so the same drawing code fits. `raise` and `turret` do not occur.

| Borer | Branch | Moves with |
|---|---|---|
| a_mb_wraith | deep_echo | hull |
| a_mb_needle | long_ear | hull |
| a_mb_viper | quick_fang | hull |
| a_mb_delver | hard_bite | front drum (also in worm and dive frames) |
| a_mb_badger | full_squad | hull |
| a_mb_striker | hot_swap | hull |
| a_mb_watchdog | crossfire | gun station |
| a_mb_ironclad | ram_prow | front shield |
| a_mb_titan | roof_master | hull |
| a_mb_leviathan | second_shift | hull |
| a_mb_phantom | far_reach | hull |
| a_mb_atlas | continuous_liner | hull |

## Order of drawing
Borer sheet, spinning cutter (`spin12`), then the branch. The branch has no pixel over the cutter disc and is already cut where a part of the borer stands in front of it,
so it always goes on last (`order` is 0 in every row). `col` and `off` hold everything that moves: nothing has to be turned or worked out by the game.
- `of` and the frame numbers count in the sheet the game loads: `assets/art/g14_upgrade` for wraith, needle, viper, delver and atlas, `assets/art/g12_borers` for the other
  seven. The order of the frames is not the same in both folders.
- Wrecks show no branch.
- The branch pictures carry no shadow of their own.
- The segment magazine of the Atlas and the belt of the Leviathan stand out behind the borer: the cell of the branch is larger than the borer's own there.

## Making them again
1. `tools/art/g13_branches.gd -- [--ids=a,b]` draws the pictures from the borer models and writes the manifest.
2. `py -3.13 tools/art/g13_packages_finish.py <dir> --tone --pack` after every run (steel not brighter than 200, palette pictures).
3. `tools/art/g13_branches_check.gd` must end without BAD (measures and limits as for the package kits); `-- --outlines` compares the outlines of all twelve; `-- --plant` puts faults into copies, and each must be caught.
4. `g13_branches.gd -- --lay=<dir>` shows borer, cutter and branch as the game lays them; `g13_branches_sheet.py` makes the sheets in this folder from such views.

**Seat of the Watchdog's shield (rule of 2026-12-28).** The shield stands on the gun ring, which only turns. The check followed it against the nearest corners of the borer, and most of those belong to the gun
cradle, which tips up to reload: 0.70 px in that one frame (limit 0.5) for a shield that stands exactly on its ring. Corners that move when only the gun tips up are now left out of the reference, for this part
alone (`elevated()` in `g13_branches_hull.gd`). The limit stayed, and a shield bolted to the hull or to the cradle must both be BAD (`--plant`).

Files: `g13_branches_hull.gd` (which model, pose and moving part each borer uses), `g13_branches_kits.gd` (the twelve parts), `g13_branches_lib.gd` (takes drawing and measures over
from the package kits, plus the rule that the cutter disc stays free), `g13_branches_plant.gd` (a planted fault for the check).

Sheets: `<borer>_<branch>.png` = design sheet, `contact_all_facings.png`, `contact_game_size.png`, `contact_working.png` = all twelve together.
On disk: 2,545,071 bytes for twelve branches in both sizes with the manifest.

State: ART DIRECTOR PASS - OWNER REVIEW PENDING. The art director has passed the twelve branches; the owner has not seen these pictures.
