# S2 play review 2 (revc13), HEAD f7537bb7e, g13-s2

**Verdict: ACCEPT (mechanics and the earlier REJECT items), with three minor bugs (B-218..B-220) and the art and feel items left OWNER PENDING.** Stopped at the 70 % budget nudge; what was not done is listed under NOT VERIFIED so a successor can go on.

How it was played: driver RUN/tmp/revc13/play5.gd (built from revc12/play3.gd), started by RUN/tmp/revc13/go.sh with the .bat's exact arguments, own APPDATA (RUN/tmp/revc13/appdata), real key and mouse events, one window at a time. Part a = steps 1-3 + two save/loads (log tmp/revc13/a.out), part c = step 1-3 again with per-tick raider/shot logging (c.out), part b = steps 4-5 + a button probe (b.out). Shots: RUN/evidence/s2/revc13/. Note: parts a and c both number shots from 01, so names (not numbers) tell them apart.

## The .bat
PLAY_G13_S2.bat sets `GAME_DIR=%~dp0game`, checks project.godot and Godot, and starts `--autostart --autostart-factions=human_a,machine --autostart-stages=10,10 --autostart-options=network13,practice13,practice13_s2`. Only the Godot install path is fixed (the WinGet path), no game folder is hard-coded. PASS (by reading).

## Steps
| # | Step | Result | Evidence |
|---|---|---|---|
| 1 | Ask for fuel | PASS | Stock line "STOCK · Bunker 2 · Fuel 0 / 400 · keep 200 · from Bunker 1 · Next: waiting for a carrier." (c.out); F button "From Bunker 1" with tip. revc13-02-c1-stock-set.png, revc13-05-s1-stock-fuel-keep200-from-b1.png. B-143 fixed. |
| 2 | Watch the carrier | PASS (mechanics), art OWNER PENDING | Phases to_portal 218, in_link 593 (c.out). Pallets appear on the portal floor and match the approved contact sheet (crop-c2-carrier-B3-to_portal 07..12). Blue carrier arrow moves along the surface link line, red when held (revc13-13/14/15-c2-surface-in-link-*, revc13-12/13-s2-surface-*). J row "Dray Freight Carrier > 2, in link 2%". B-144 and B-146 fixed. B-219 seen. |
| 3 | The raid | PASS | Spawn tick 219 at (2.7,11.4) not visible, seen tick 222-229 at x 4.2-5.1; at place (14-15.7, 5-7) by tick 280; alert "Machine forces are sabotaging Bunker 1 - Bunker 2 at tile 18. Next: send troops there, or line the link." (440); held 640 with carrier 3.7 tiles in ("Stopped: the link is blocked ahead (sabotage). Waiting."); turned back 840 ("Bunker 1 · Dray Freight Carrier is turning back: ..."); walk-out from 1040, gone by 1120. Alerts "Our units are under attack!" and exact "Lost: Recon Scout" (a.out tick 475). Raider shots logged from ShotFired: only at unit 31 recon (armed=true), after it fired first (tick 248 vs 264); VIOL [] in parts a, c and both reloads. Stock B1 300/400 + 100 cargo while held, 400/400 after. Reopen pressed (B-220). revc13-14..23-s3-*. |
| 4 | Full floors | PASS (mechanics), stage art OWNER PENDING | Storage: dig 120, fit 917, done 1318 (1249 ticks); Workshop: dig 1412, fit 2549, done 3083 (1721 ticks); Stock then reads x/1600. SHIFT+R gave rooms and back to hall during the upgrade (b.out "viewmode rooms / back hall"). B-142 text not re-read in the alert feed (see NOT VERIFIED). Shots revc13-*-s4-*. |
| 5 | Repair | PASS | Four U sends; the recon car first got "The portal floor is busy: wait for the vehicle ahead." then went; all four in the workshop at tick 4398, queue []; all full HP by 5412; carrier stays on B2, not in a bay. Shots revc13-*-s5-*. |
| - | Save mid-trip and mid-raid | PASS | Save at to_portal (tick 152) and at held (479); each load replays the same timeline tick for tick (held 440/640, turned back 640, raiders gone 888-899, home 961) and state hashes match on every shared tick: "HASHCMP revc13_raid.sav same 17 diff 0", "HASHCMP revc13_trip.sav same 18 diff 0" (a.out). |

## Findings
1. B-142..B-147 (earlier REJECT): B-143, B-144, B-146 and B-147 parts 2 confirmed fixed in play; B-145 (stage art in game) has shots but was not compared by eye (NOT VERIFIED); B-142 not re-read.
2. B-218 minor: no Food row on the Stock page although SLICE2_PLAY lists U = Food (U is also Send).
3. B-219 minor: the carrier's deck runs under the parked Leviathan on B3 (possible clipping).
4. B-220 minor: after Reopen Link the row still says Blocked, greyed, and an alert tells the player to reopen.
5. Note, no bug: in part a, ". ." pressed about 8 frames after E gave keep 100 (the first press came before the new buttons existed); with human timing (part c, 0.6 s) it gave 200. Also a little fuel (10) comes from the surface if keep is set before the source is changed, so the line can read "Fuel 10 / 400", not "0 / 400".
6. Note: the scouts are unseen only for about 1.5 tiles (3 ticks) after they spawn at the west edge, then visible all the way in. That matches the play list wording, but the owner may expect a longer hidden approach. OWNER PENDING.
7. "Base under attack!" came at tick 370; it is the Machine AI's own scout, as the play list says (no raider shot at a building).

## OWNER PENDING (never PASS)
Carrier kneel, towers and ramp feel; turn-back unload animation; Storage and Workshop dig/fit-out stage art against docs/g13/stages/*_sheet.png (OWNER_REVIEW rows 31, 31b) and the carrier against row 30; pallet look; overall feel; PROPOSED numbers (400/1600 caps, 200/400-tick raid timings, 150 % repair).

## NOT VERIFIED (successor: start here)
- Dead-button sweep: the probe in play5.gd is faulty (clicking navigates away, so most buttons show GONE and "changed" is always false). Redo it per screen with a real before/after. Hotkey labels are "Sh+F"/"Sh+R", so btn_hk("SHIFT+F") printing NONE is a driver fault, not a game one.
- Visual comparison of the s4 stage-art shots (B-145), text overflow, z-order on full floors.
- B-142 alert words, the turn-back unload animation, link reopening to completion, the reverse-direction raid, a Work Crew ordered to attack.
