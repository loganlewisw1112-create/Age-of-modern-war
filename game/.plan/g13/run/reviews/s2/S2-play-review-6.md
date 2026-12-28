# S2 play review 6 (revc17), g13-s2, commit 9c3ebf765

**Verdict: REJECT for the carrier traffic fixes as played.** One new major bug:
- **B-243 (major, A58 overlap):** the player releases a held vehicle that covers the lift landing. The carrier is then set down on top of it, and the two stay overlapped for good: 14,689 ticks, until the run ended.

What passed in play:
- the lift-landing wait names the vehicle;
- the held vehicle was never pushed or re-ordered;
- a held carrier does not stutter.

Not reached:
- the portal-lane case (a);
- a real right-ahead Hold (b);
- the owner-list items 2, 3 and 5.

Art and feel are OWNER PENDING.

## How it was played
- **Clean copy:** `git archive 9c3ebf765 .` (run from game/) into `C:/Users/logan/AppData/Local/Temp/claude/s/709508116595/scratchpad/c17` (no spaces), plus `.godot/*.cfg` and `uid_cache.bin`. The worktree was not run.
- **Launch:** the .bat's arguments (`--autostart --autostart-factions=human_a,machine --autostart-stages=10,10 --autostart-options=network13,practice13,practice13_s2`), on Godot 4.7.2 console, windowed. APPDATA is RUN/tmp/revc17/appdata. One Godot of mine ran at a time.
- **Drivers:**
  - RUN/tmp/revc17/probe.gd (layout dump);
  - RUN/tmp/revc17/c17.gd (parts a, b, c);
  - RUN/tmp/revc17/go.sh;
  - part u is revc16's play8.gd with only the output path and prefix changed.
- **Orders** are the floor view's own commands, sent through `match_view.issue`:
  - `understrike_order move` is what its right-click sends;
  - `hold` came from the real H key after a real drag-select (Leviathan, case c), or from the same command when timing mattered (IFV, case b).
- **The standing order** was set through the Stock page keys, as revc16 did: Bunker 2 Stock, E, `.` `.`, then F until "From Bunker 1". The result was `{bunker 61, key fuel, amount 200, source 39}`.
- **Overlap** is the game's own `Trips13._box_gap` between the carrier and every other vehicle on its floor, every frame. A gap below 0 is printed as TOUCH.
- **Stutter:** frame times and ticks advanced, over 6 s windows at 1x and 4x.
- **Logs:**
  - scratch `c17/a.out` and `b.out`, copied to RUN/evidence/s2/revc17-a.log, revc17-b.log and revc17-u.log;
  - shots in RUN/evidence/s2/revc17-shots/.
- **Layout (probe):**
  - Bunker 1 (39): B1 workshop with IFV 48, B2 barracks with Dray 74, B3 portal floor with Leviathan 53 (no lift), B4 storage. Portal eye (9.5, -5.2), zone n.
  - Bunker 2 (61): portal on B1; IFV 76 and APC 77 on B2; recon car 78 and old tank 79 on B3.
  - LIFT_LANDING is (5.6, 3.0). ROUTE_RETRY is 10.

## Step 2: the traffic cases

### (c) A vehicle parked and held on the lift landing: reason PASS, release FAIL (B-243)
- **Setup:**
  - The Leviathan was moved to B3's lift landing and ended at (5.5, 2.5).
  - Shots: revc17-a-01-c-lev-parked-B3.png and a-02-crop.
  - Hold was given with the H key: `HOLD by H key 53`, `order 'hold' at (5.5, 2.5)`.
- **The carrier waits with the vehicle named:**
  - It drove from its B2 bay to the B2 lift landing (5.6, 3.0) and stopped there.
  - At tick 800 the trip reason and an alert both read **"Bunker 1 · Dray Freight Carrier: Waiting: a parked MB-10 Leviathan covers the lift landing."**
  - It stayed so from tick 800 to 2177.
  - The held Leviathan never moved and was never given an order: there is no `BLOCKER CHANGED` line for 53 in revc17-a.log. So the carrier did not push or re-order it: PASS.
  - Min carrier gap while held: 2.31 (`c_held`).
  - Shot revc17-a-09-c-held-full.png (B2, Leviathan card "Holding position").
- **Release (d) fails: B-243.**
  - At tick 2177 the Leviathan was ordered back to BAY 1, (8.5, 2.6), on B3.
  - At **tick 2178**, "Vehicles arrived on Bunker 1 · B3 by lift": the carrier was set down at (6.28, 3.0). The Leviathan was still at (5.572, 2.5), so the box gap was **-1.00**.
  - Both then drove the same way overlapped. The worst gap was **-2.135 at tick 2193**.
  - The Leviathan stopped short of its bay, at (7.3, 2.6). From **tick 2203** the carrier stood at (7.299, 1.701): "Waiting: a parked MB-10 Leviathan blocks the way to the portal."
  - The gap stayed **-1.283 from tick 2203 until tick 16889**, when the run ended. TOUCH was printed on 14,689 distinct ticks.
  - Crops revc17-a-12-crop-c-landed-driving.png (tick 2184) and a-13-crop-c-way-round.png (tick 2245): **the carrier cannot be seen at all.** It is drawn inside or under the borer; only a fragment of its green selection ring shows at the borer's lower left.
  - The trip never reached the portal.

### (b) Hold on a vehicle crossing in front of a driving carrier: NOT REACHED (no overlap)
- The carrier was driving on B2 from (6.70, 2.5) along `[(6.70, 2.5), (6.5, 2.5), (5.6, 3.0)]`.
- At tick 716 IFV 48 was sent to a point on that way. Hold was issued at tick 728, but the IFV was at (4.95, 6.05), 3.12 tiles from the way, against radii summing to 3.02. My trigger had a +0.2 margin, so the Hold came early.
- So the IFV never stood right ahead. The carrier finished its short drive to the landing and then waited for case (c)'s reason.
- Least carrier-to-IFV gap: 1.108. No overlap, no BLOCKER CHANGED after the Hold.
- B-241 and B-242 (a Hold right ahead on the lift-landing drive) are **NOT VERIFIED in play**. A fixed part c (home drive on B3, trigger inside the radii) is in c17.gd, but was not run: I hit the 70 % budget.

### (a) A vehicle parked in the portal lane: NOT VERIFIED
- Part b sent IFV 48 to B3's lane door (9.5, 0.3). The order was refused at tick 44: **"B3 has 0 free vehicle bays."** B3 then held only the Leviathan.
- That part was stopped by its process id (its command line names my c17.gd) once it was clear it could not reach its case. Part c (the Leviathan in the lane) was not run.

### (d) Release
- (c): FAIL (B-243).
- (a) and (b): not reached.

## Step 3: stutter around a held carrier (PASS)
All lines are from revc17-a.log. Each window is 6 s (4 s for idle).

| Window | Speed | p50 / p95 / max frame ms | Hitches over 50 ms | Ticks/s | Carrier position changes | uorder set/clear toggles |
|---|---|---|---|---|---|---|
| idle, before the order | 1x | 16.7 / 17.3 / 29.8 | 0 | 20.3 | 0 | 0 |
| idle | 4x | 16.7 / 24.0 / 71.3 | 2 | 80.0 | 0 | 0 |
| held (B2 landing, WAIT_LIFT) | 1x | 16.7 / 18.5 / 27.5 | 0 | 20.0 | 0 | 0 |
| held | 4x | 23.7 / 30.9 / 37.1 | 0 | 80.0 | 0 | 0 |
| held, second window | 1x | 16.7 / 17.3 / 30.9 | 0 | 20.0 | 0 | 0 |
| held, second window | 4x | 16.7 / 17.4 / 25.3 | 0 | 80.0 | 0 | 0 |
| driving on B3 after release | 1x | 16.7 / 23.0 / 30.7 | 0 | 20.3 | 18 | 0 |

- A held carrier keeps full tick rate at 4x, and its pose and order do not flicker.
- S2-play-review-5 logged no frame or tick times, so there is no in-game number to compare with. B-238's bench (fx89, 400-tick hold 3599 -> 623 ms) is a test measure, not play.
- The hold measured here is WAIT_LIFT (the lift-spot path), **not** the `_clear_way` retry path B-238 changed. That path's in-game cost is NOT VERIFIED.

## Step 4: reason on the HUD and pages, buttons (reason PARTIAL, B-244)
- **Where the reason shows:**
  - The reason reaches the player as an alert, quoted above.
  - The **Network page** (J) shows the header "NETWORK · 2 bunkers · 1 link · 1 trip · 1 order · 1 shipment" and the trip button "Cancel Trip | Dray Freight Carrier > 2, to portal". **No Waiting text** (ROWCROP none for 'Waiting', shots a-07 and a-10).
  - The **Stock page** (D) has no Waiting text either (a-08 and a-11). Its card reads "Z=[x]Ship 1 Load", "G=To Bunker 2", and so on.
  - The bunker floor card showed the selected Leviathan, not the carrier. My carrier pick did not take, so the carrier card's own reason (floor_card13.gd:112 appends `trip.reason`) is NOT VERIFIED.
  - Logged as **B-244 (low)**: while a trip is held, the Network page's trip row gives no reason.
- **Buttons pressed, and they worked:**
  - J opened the Network page;
  - "Back | floor controls" returned;
  - D opened Stock;
  - "Back" returned;
  - the H key gave Hold;
  - the Stock keys E, `.` and F set the order.
- Every card button was listed with its disabled state (CARD lines in the log). Cancel Trip and Cancel Order were not pressed, so their effect is NOT VERIFIED.

## Step 5: art against OWNER_REVIEW
- The carrier sheet row ("LOG-01d carrier sprites") and rows 31 / 31b (storage and workshop stages) were the references.
- **The carrier is fully hidden in the Leviathan** in a-12 and a-13: clipping into a vehicle, the same event as B-243.
- In a-12 and a-13 the borer's cutter disc is also drawn through the yellow gate posts of BAY 1. This is the same family as revc15's crop-13 note. It is a Leviathan sprite matter, not logged.
- No wrong carrier sprite was seen, but the loaded and unloading frames were never reached. Carrier art: OWNER PENDING.
- Rows 31 / 31b: see part u below.

## Step 1: the slice-2 "What the owner does" list
1. **Standing order "keep 200 fuel at Bunker 2":** PASS. It was set through the real Stock keys, and ORDERS read `{bunker 61, fuel, 200, source 39}` (shot a-03-order-set).
2. **Load at the portal, travel, unload:** NOT REACHED. The carrier stuck overlapped on B3 (B-243) before the portal.
3. **The raid mid-trip:** NOT REACHED for the same reason.
   - At tick 16890 the carrier was on no floor and the trip was gone. `links` was empty, and the order's plan read "No open link from Bunker to Bunker 2: reopen Bunker - Bunker 2." (the bunker name printed as plain "Bunker").
   - This came after about 14 minutes of unattended play against the Machine AI ("Our units are under attack!" at tick 334). The cause is NOT VERIFIED and nothing was logged for it.
4. **Storage and Workshop upgrades (FLR-02):** part u (revc16's driver, unchanged logic). The result is in the section below.
5. **Four damaged vehicles repaired at once (FLR-05):** NOT VERIFIED this round.

## Part u (owner item 4)
PASS in state. These lines are from revc17-u.log; it has 0 SCRIPT ERROR and ends with EXIT 0.
- **Storage:** dig at tick 121 (paid 700 cr, 150 ore, 175 timber), fit at 918, "UP storage done" at 1315. Took 1248 ticks.
- **Workshop:** dig at 1438 (paid 1100 cr, 260 ore, 275 timber), fit at 2571, done at 3109. Took 1724 ticks.
- Timber is a quarter of the credits for both, as the rules require.
- The stage shots are revc17-u-NN-*-hall/-rooms.png in revc17-shots/. I did not open them in this review, so their look against rows 31 / 31b is OWNER PENDING and unexamined here.

## Bugs
- **B-243 (major):** the carrier is set down on, and stays overlapped with, a vehicle released from the lift landing.
- **B-244 (low):** no held reason on the Network page's trip row.
- **B-245 (low):** a move order to B3 is refused with "B3 has 0 free vehicle bays." while only the Leviathan is there. The stack's B3 row read "1/2 bays" at tick 1505 of part a. The read at tick 44 of part b was not captured: NOT VERIFIED.

## OWNER PENDING (never PASS)
- Carrier art in traffic, loaded and unloading (not reached).
- Rows 31 / 31b stage art.
- Feel: how long a carrier waits at a held landing; whether the alert alone is enough for the reason.

## NOT VERIFIED
- Case (a), the portal lane.
- A true Hold right ahead (B-241) and the B-242 lift-drive reason in play.
- The release of (a) and (b).
- `_clear_way` retry cost in play.
- The carrier card's reason.
- Cancel Trip and Cancel Order.
- Owner items 2, 3 and 5.
- The cause of the end state at tick 16890.

## Process notes
- A mistyped command ran `python -` with an empty heredoc once (call 27). That breaks the "never python with heredoc or stdin" rule. It read nothing and changed nothing.
- My statuses at calls 29-43 were late (guard strike 1). Every later Bash call carries one.
