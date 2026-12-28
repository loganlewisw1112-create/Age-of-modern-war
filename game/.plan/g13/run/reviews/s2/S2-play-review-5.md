# S2 play review 5 (revc16), g13-s2, HEAD b83f77663

**Verdict: ACCEPT for the five watch items revc15 could not reach.** Every item ran to its end in the real game and behaved as the play list and A57 require:
- the link reopened through to the end;
- the reverse raid ran;
- the Work Crew attack ran;
- B-219 held on B1 B3;
- Keep -100 and Z work.

There are two new bugs, both non-blocking:
- **B-233 (minor):** the carrier's deck is drawn empty on the whole outbound drive. Because of this, the loaded, towers-up frame (row 30) is never seen on a floor.
- **B-234 (low):** the disabled "Ship 1 Load" tooltip gives no reason.

Art and feel are OWNER PENDING.

## How it was played
- revc15's driver was copied to RUN/tmp/revc16/play8.gd. Output goes to RUN/evidence/s2/revc16/ with the prefix revc16-.
- The launcher is RUN/tmp/revc16/go.sh. It uses the .bat's arguments, and APPDATA is RUN/tmp/revc14/appdata.
- Changes from play7.gd:
  - part r takes carrier crops every 1.1 s on each floor before the cut (approach, lift landing, B3 drive);
  - part r takes tight crops of the row under the "Reopening" text every 4 s while the crews work;
  - after the link opens, part r watches until the next trip completes;
  - a new part k covers keep 200, Keep -100, then Z (key), then 6 s.
- The play logic is otherwise the same.
- One window at a time. Each window was the game's own process and exited by itself (EXIT 0), so none was left to close.

All three launches had the same tree:

| Launch | HEAD | `git status --short sim` | Result |
|---|---|---|---|
| r (r.out) | b83f77663 | M fullfloor13.gd, M stock13.gd, plus untracked .uid files only | 0 SCRIPT ERROR, VIOL [] |
| k (k.out) | b83f77663 | same | 0 SCRIPT ERROR |
| v (v.out) | b83f77663 | same | 0 SCRIPT ERROR, VIOL [] |

The M files are s2-fx82's uncommitted edits. trips13.gd was not yet modified at any launch, so B-229's new timing is not in these runs.

## Watch lines

### 1. Part r: the link reopening through to the end (PASS)
- **The cut:**
  - raid alert at tick 520;
  - in_link at 675;
  - held at 720: "Stopped: the link is blocked ahead (sabotage). Waiting.";
  - returning at 920;
  - the turn-back unload on B3 from 965 to 1184. Bunker 1 fuel climbs 220, 224, 265, 306, 346, 387, 400 while the stack on the deck shrinks.
- **B-229 looks fixed in play:** the stock no longer jumps to 400 while crates are still on the deck.
- **The carrier is home** on B2 at 1435: "Shipment failed: Turned back: the link is blocked." No goods were lost.
- **J from the Stock page now opens the Network page** ("AFTER J from stock: page=network"), so B-227 is fixed. Back, then J, also stays on Network.
- **Before the press,** the card reads "E=Reopen Link | L1-2: Blocked", tip "Crews clear the cave-in: 70 ore, about 20 s."
- **Reopen pressed at tick 1513:**
  - the card at once reads "[x]Reopening | L1-2: Reopening 3%";
  - the row climbs smoothly from 4 % at 1533 to 99 % at 1915, about 2 % every 8-9 ticks with no stall;
  - at 1917 the link state goes blocked (600) to **open**;
  - "Link Bunker 1 - Bunker 2 is open again." at 1927.
- **No reopen alert fired while the crews worked (1513-1917).**
  - The only "reopen ... (key J)" alert came at tick 1017, before the press, while no crew was working. That is correct for 1a813dbac.
  - Its toast faded at 1618.
  - The only alert during the work was the "open again" alert itself.
- **Freight moving again:** the order (Bunker 2 keeps 200 fuel from Bunker 1) re-dispatched the carrier at once, at 1917.
  - Outbound: to_bay, to_portal (1928), in_link (2375), "Cancel Trip | Dray Freight Carrier > 2, in link 90..98%", then to_bay at Bunker 2 (2625).
  - Back: to_portal (2902), in_link (2980), "> 1, in link 91..99%", then to_bay (3230).
  - "Bunker 1 · B1: Dray Freight Carrier arrived." at 3593.
  - The Network header read "1 trip · 1 order · 1 shipment" throughout.
  - Not logged: Bunker 2's end fuel. The round trip and the time parked at the Bunker 2 bay (277 ticks) show a delivery, but the amount was not printed.

### 2. Part v: the reverse raid and the Work Crew attack (PASS)
- **Setup:** Bunker 2 had no goods. The driver stocked 300 salvage there from the surface (done by tick 720). On Bunker 1's Stock page it then set salvage to keep 100 from Bunker 2, an amount inside 100-400.
- **The trip:**
  - empty from B1, to_portal at 910;
  - in_link at 1178;
  - loaded at Bunker 2's bay (to_bay at 1428);
  - back into the link toward Bunker 1.
- **The party came from the north edge:** 4 scouts spawned at tick 1520 at (15.2, 3.1), (16.1, 3.0), (15.4, 3.9) and (15.5, 4.4).
  - Sabotage alert at 1540.
  - **Held** at 1740 (carrier pos 25680): "Bunker 2 -> Bunker 1 · shipment held". The blocked alert names "Reopen Link (J)".
  - **Turned back** at 1940: "Bunker 2 · Dray Freight Carrier is turning back ...".
  - "Shipment failed" at 2173.
- **No carrier was lost.** End stock: Bunker 2 salvage 300, Bunker 1 salvage 0. Nothing was lost.
- **No unarmed unit was shot:** VIOL []. The scouts' only shots went at the Work Crew, after it had fired.
- **The Work Crew attack (A57):**
  - The driver right-clicked the nearest engineer (Work Crew 30, at (13.0, 11.9)) onto scout 97. The order took: `{type attack, target_id 97}`.
  - The shot revc16-v-crew-ordered-crop.png shows the selected crew (green ring) south of the link, with three spider scouts and the sabotage X on the link line.
  - The crew walked up and hit scout 97 first, at tick 1786 (HITRAIDER and CREWSHOT).
  - Scout 97 answered at 1805, 19 ticks later. That is inside the 60-tick window of A57(b), and BACKSHOT gaps 0-60 are all on crew 30.
  - "Lost: Work Crew" at 1865.
- **Unit lost: Work Crew 30 (engineer).** No other unit was lost.
- **Is it sensible?**
  - By the rule, yes. The scouts never start on an unarmed crew; they only fire back at one that hit them.
  - In play, one crew sent against four scouts dies in about 3 s of game time, with no warning when the order is given. That is a feel question: OWNER PENDING.
- Word note, not logged: a right-click with the crew selected also opened the G12 order panel (FRONT, ATTACK HERE, FUEL, AMMO, REINF, TRAIN, SAVE PKG) over the field.

### 3. B-219 in play, Bunker 1 B3 (PASS)
The crops are in revc16-montage-r-pre.png and revc16-montage-b219.png. Each crop below is a 3x crop around the carrier.
- **Lift landing** (crop 07, tick 327, just after "Vehicles arrived on Bunker 1 · B3 by lift" at 318):
  - The carrier sits nose-down on the lift pad left of the Leviathan.
  - The cutter disc is to its right, with a clear floor gap between the deck's right rail and the disc rim.
- **Approach past the parked Leviathan** (crops 08-12, ticks 349-437):
  - The carrier runs along the barrier wall below "BAY 1".
  - The disc stays above and behind it in every frame.
  - In crop 09 the deck passes under a gate arch, with the disc fully above the rail line.
  - No pixel of the carrier is drawn over or under the borer.
  - Compare revc15 crop 13, where the disc touched the carrier's right end.
- **The drive to the portal** (crops 13-15, ticks 460-504): along the portal hall to the mouth, clear of everything.
- **The drive home** (back crops 22-25, ticks 1221-1332): the same corridor in reverse. The carrier passes BAY 2 and then BAY 1 and goes back onto the lift pad, again with a clear gap to the disc.
- **After the lift** (crops 26-27): it parks on B2 below "BARRACKS · BAY 1".
- **Result:** no overlap at the approach, the lift landing or the drive home.

### 4. The fully loaded carrier, towers up, vs row 30 (NOT SEEN: B-233)
The comparison is in revc16-compare-row30.png: the LOG-01d contact sheet, with in-game crop 16 at the right.
- **The sheet:**
  - row 1 is empty;
  - row 2 is fully loaded: the deck packed edge to edge with two tiers of tan, white and green crates, all four corner towers up and the yellow rails up;
  - row 3 is loading with the ramp down;
  - row 4 is the ramp states;
  - row 5 is damaged.
- **In game, outbound** (crops 06-15, and crop 38 after the reopen): the deck is **empty in every frame**. Bare ribbed bed, corner posts up, no crates, from the B2 bay to the B3 portal mouth. This matches sheet row 1, not row 2, although Bunker 1's fuel had already gone down by 180 for this trip.
  - k.out shows the same in state: with the trip already `to_portal`, shipment 86 is `state "assigned", goods {}`.
  - So the loaded frame never appears on a floor. Logged as **B-233 (minor)**.
- **In game, turn-back** (crops 16-21): the closest thing to a loaded frame.
  - Crop 16: at the portal mouth, a rear-half stack of about 8-10 crates in 2 tiers (tan, white with a red mark, green). The yellow side rail is up and the corner posts are up. The rear of the deck goes into the tunnel.
  - Crops 17-19: ramp A down at the front-left, and the stack shrinks.
  - Crop 21: empty.
  - This matches sheet row 3 (unloading), not row 2.
- Art: OWNER PENDING. The owner cannot judge row 30's loaded frame in play until B-233 is fixed.

### 5. Stock keep -100 and Ship 1 Load (Z) once a keep is set (PASS, words B-234)
This was part k (k.out, row crops revc16-02/03/05/07-row-k-*.png).
- **Keep 200:** Bunker 2's Stock, Fuel row, keep 200 from Bunker 1. Header: "STOCK · Bunker 2 · Fuel 20 / 400 · keep 200 · from Bunker 1 · Next: waiting for a carrier."
- **Keep -100 (key ,):**
  - the order amount goes 200 to 100;
  - the header reads "keep 100";
  - the button tips update to "Keep 0 fuel here." and "Keep 200 fuel here.".
  - PASS.
- **Ship 1 Load (Z), disabled:**
  - Pressing Z changes nothing in orders or trips.
  - It raises the alert "Bunker 1 has no room for fuel." (Bunker 1 fuel is 400 / 400). A refusal with a reason: PASS.
  - The disabled button's tooltip still only describes the button: B-234 (low).
- **After 6 s:**
  - the carrier is dispatched for the keep-100 order (shipment 86 wants fuel 80);
  - the header changes to "Goods on the way: waiting for a carrier." while that trip is already to_portal. This is the same state as B-233.
- Not pressed: Z while enabled. Here Bunker 1 had no room, so Z was never enabled.

## Crops described (all in RUN/evidence/s2/revc16/)
- **revc16-montage-r-rows.png** (rows revc16-30, -33, -36): the Network card row at 4 %, 43 % and 84 %.
  - The E button is greyed (working) and reads "Reopening / L1-2: / Reopening NN%".
  - R "Keep 200 Fuel B2" and J "Back floor controls" are beside it.
  - The header above reads "... 0 trips · 1 order · 0 shipments".
  - The word "Reopening" appears twice in one button. Word note only, not logged.
- **revc16-37-r-network-open-again.png:** the Network page after the link opened.
- **revc16-montage-r-pre.png / -b219.png:** the outbound B2 and B3 drive and the lift landing, described in watch 3.
- **revc16-montage-r-back.png:** the turn-back unload, the drive home, the B2 park, and the post-reopen to_portal (crop 38, empty deck).
- **revc16-compare-row30.png:** watch 4.
- **revc16-v-crew-ordered-crop.png:** watch 2.

## OWNER PENDING (never PASS)
- The carrier art, loaded and unloading (row 30). The loaded frame cannot be judged in play until B-233 is fixed.
- The turn-back unload animation and its timing (B-229's new timing from fx82 is not in these runs).
- The reopen row's look: greyed text while working, "Reopening" twice.
- Feel:
  - a lone Work Crew sent at four scouts dies in about 3 s;
  - the reopen takes about 20 s;
  - the raid's hold and turn-back time.
- The PROPOSED numbers.

## NOT VERIFIED
- Bunker 2's fuel after the post-reopen delivery: the round trip completed, but the amount was not printed.
- Ship 1 Load (Z) while enabled: it needs a destination with room.
- The carrier's look inside the link (fl -1, no floor crop is possible).
- fx82's in-progress trips13.gd (B-229) and its fullfloor13 and stock13 edits as committed. These runs had fullfloor13 and stock13 modified and uncommitted, and trips13 unmodified.

New bugs: B-233 (minor), B-234 (low).
