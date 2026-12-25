# S2 play review 9 (revc21), g13-s2, commit 789471bdb

**Verdict: ACCEPT on the behaviour that was played. No item failed, and no new bug was found.** This run was cut short by the guard (LATE strike 2: my posted call counts were wrong). A large part of the brief is therefore NOT VERIFIED, and this is not a sign-off on items 2a, 2d, 3 (both bays full) or 4. Art and feel stay OWNER PENDING.

## How it was played
- **Scratch copy:** `git -C .. archive 789471bdb game`, plus the `.godot` cfg files, `uid_cache.bin` and `.godot/imported`, at
  `C:/Users/logan/AppData/Local/Temp/claude/s/709508116595/scratchpad/c21/game`. It was deleted after a check found 0 reparse points.
- **Harness caveat:** the `.godot/imported` copy (928 MB) was still running while parts c, d and x played. It finished before part n. This does not change behaviour, but shots from c, d and x may lack imported art. They were not read.
- **Launch:** RUN/tmp/revc21/go21.sh, one Godot at a time, real window, APPDATA = RUN/tmp/revc21/appdata, the PLAY_G13_S2.bat arguments, and a heartbeat every 170 s.
- **Driver:** RUN/tmp/revc21/d21.gd. It is revc20's d20.gd (parts a, c, d, l, r, x, with the TOUCH classifier) plus:
  - part n: lift-cabin waits;
  - part f: the refit with three vehicles;
  - part g: B-257 positions;
  - crops of the cards and Network rows.
- **What ran:**
  - Played: parts c, d, x and n.
  - Part f was stopped mid-run at wrap-up.
  - Parts g and r never ran.
- **Logs:** RUN/evidence/s2/revc21-{c,d,x,n,f}.log. There are 61 shots in RUN/evidence/s2/revc21-shots/, and none were opened (budget).

## Results

| # | Item | Result | Evidence |
|---|---|---|---|
| 1 | Standing order, load, travel, unload | **PASS** | revc21-d.log t1399 `DELIVERED fuelB1 220 fuelB2 200` (B1 400 -> 220, B2 20 -> 200) |
| 1 | Raid hold and turn back | **PASS** | revc21-c.log: t1501 "shipment held: Stopped: the link is blocked ahead (sabotage). Waiting."; t2113 "Shipment failed: Turned back: the link is blocked." |
| 1 | Reopen Link | **PASS** | c.log t2628 and d.log t898 "Link Bunker 1 - Bunker 2 is open again." |
| 1 | Cancel Trip / Cancel Order | **PASS** | d.log t258 "Shipment failed: Trip cancelled."; t274 order kept; t1505 Cancel Order: orders {} and shipment kept with order -1 |
| 1 | Full Storage floor | **PASS** (state) | x.log t744 dig, t1543 fit out, t1942 "the full Storage floor is ready" (1167 ticks) |
| 1 | Full Workshop floor and four repairs | **NOT VERIFIED** | part r not run. Command: `bash RUN/tmp/revc21/go21.sh r` |
| 1 | TOUCH classification | **PASS** | c.log: 67 TOUCH lines t1154-1185 (worst -1.190), all against Leviathan 53. In every one the Leviathan moved that tick and the carrier's last step was t1125 ("Waiting: an MB-10 Leviathan is passing."): G12 movement into a standing carrier. Then no TOUCH, and the carrier went into the link at t1461 without moving it. d.log and x.log: 0 TOUCH. n.log: see finding 3. |
| 1 | B-268 no-trip carrier reason on its card | **PASS** | x.log t204-414 card "Moving to B1 · Waiting: a parked IFV blocks its way." (waiting_count 1), clear at t419 |
| 2a | No-trip carrier held in the cabin; reason; steps off; re-order obeyed | **NOT VERIFIED** (driver/scenario fault) | n.log t109-110: the move of carrier 74 to B3 was refused with "B3 has 0 free vehicle bays." because the parked two-bay Leviathan on B3 fills both bays. The carrier never entered the lift (E1 and E2). Orch says the re-order path is known broken (B-278), so it was not pursued. |
| 2b | Second lift user queued behind a held carrier shows its own reason | **PASS in state**; card NOT VERIFIED | n.log t6357 IFV 48 wait13 "Waiting: the Dray Freight Carrier waits in the lift: a parked MB-10 Leviathan covers B3's lift landing." Its card was cropped earlier (t6297), at a different wait. |
| 2c | Cancel Trip while riding onto a covered landing keeps the reason | **PASS in state**; card NOT VERIFIED | n.log t6013 card "On its way to Bunker 2 · Waiting: a parked MB-10 Leviathan covers the lift landing." (once). t6353 after Cancel Trip: trip {}, cabin_why13 "Waiting: a parked MB-10 Leviathan covers the lift landing." Leviathan moved at t6485; carrier stepped off on B3 at (5.6, 3.5) at t6511, and cabin_why13 cleared. Re-selecting the carrier in the cabin failed (sel=false), so that card was not read. |
| 2d | Full-floor refit with 3+ vehicles incl. a two-bay one | **NOT VERIFIED** (driver fault) | f.log t215 "This machine is too big for the lift. It stays on the floor it was assembled on.": the Leviathan cannot be moved to the Workshop floor. The part needs a scenario with the two-bay vehicle already on the refit floor. |
| 3 | Second trip ordered while one waits | **PASS** | n.log: IFV sent (U) while the carrier's trip waited at the lift. t6297 "Waiting: another vehicle is driving across the hall.", then the cabin reason. Both ended when the Leviathan moved. The IFV's trip was later cancelled with a plain reason (t6626 "trip cancelled. The link to Bunker 2 is blocked."), and it drove back to bay (8.5, 2.6) on B4 at t6749. |
| 3 | Both bays full with a vehicle held on the landing | **NOT VERIFIED** | not set up |
| 4 | B-257 gate posts with the Leviathan at three spots | **NOT VERIFIED** | part g not run: `bash RUN/tmp/revc21/go21.sh g` |
| 4 | Full Vehicle workshop floor vs sheet; carrier frames | **NOT VERIFIED** | part r not run |
| 4 | Storage card text fit | **NOT VERIFIED** | x.log `INSP x-storage-card` read the selected carrier's card, not the floor card (driver fault). Shot revc21-x-*-x-storage-full.png not opened. |
| 4 | Network rows | **PASS in text**; pixels NOT VERIFIED | d.log t250 ship row "Fuel B1>B2 x8 · Cancel Order · carrier coming" (B-274 fixed); trip row "Cancel Trip · Dray Freight Carrier > 2, to portal". "an MB-10 Leviathan" in c.log t1126 (B-273 fixed). Crops revc21-d-03/04-row-* not opened. |

## Findings
1. **Driver fault, not a game bug: Cancel Trip in the link (c.log t1537).** "CT pressed=false": the J page did not open (CARD ct-network []). The trip turned back on its own at t2113 with a reason, so item 1 still passes.
2. **Driver/scenario fault: the 2a and 2d set-ups were refused by real rules.**
   - 2a: "B3 has 0 free vehicle bays." (the Leviathan fills both bays).
   - 2d: the Leviathan cannot ride the lift.
   - Both are plain reasons, so this is correct game behaviour.
3. **Observation (n.log t6347-6733): carrier 74 and IFV 48 overlap.** There are 485 TOUCH lines between the two (gap -1.0 at the same ufp (5.6, 3.0) on B4).
   - The carrier's last own step was t3691. Both hulls are lift riders at the cabin spot: the IFV queued into the cabin while the carrier was held there.
   - The carrier took no step into a hull, so this is not an A58 breach.
   - My ulog showed `transfer -` for both. The key `understrike_transfer` may not be what the sim sets on a cabin rider, so in_cabin() never fired (driver fault). Whether two lift riders may share the cabin spot is G12 lift behaviour: OWNER PENDING.

## Bugs logged
None. B-278 (cabin re-order) is the orch's own open bug and was not re-tested.

## NOT VERIFIED (with the command to finish each)
The scratch copy must be rebuilt first: `git -C .. archive 789471bdb game` plus the `.godot` files, into the path in go21.sh.
- **Item 2a:** needs a covered landing on a floor with a free bay, for example the IFV held on B1's landing. B-278 is pending.
- **Item 2d:** fix part f so the two-bay vehicle starts on the Workshop floor, or use Bunker 2 vehicles. Then run `bash RUN/tmp/revc21/go21.sh f`.
- **Item 3:** both bays full with a vehicle held on the landing.
- **Item 4:** run `bash RUN/tmp/revc21/go21.sh g r`. That covers the B-257 posts, the full Workshop with four vehicles, the workshop card crop and the repairs. Then open the shots.
- **Cards:** open revc21-shots for the Storage card (x), the Network row crops (d-03, d-04) and the cabin-wait carrier card (n).
