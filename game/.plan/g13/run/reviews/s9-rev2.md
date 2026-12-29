# G13 slice 9: independent review, second half (s9-rev2)

Reviewed: branch g13-s9 at 9d7ef08dc: the yard, tables, modules, shared grid, power, floor types, and the pages and pictures of the slice. Left out: the uncommitted work of s9-far2 and s9-safe2.
Every run was on a scratch copy of that commit. Logs: `evidence/s9/rev2/`; test sources: `evidence/s9/rev2/tests/*.txt`.

**Verdict: one fault blocks the merge. The repair is one condition in two functions.**

## Blocks the merge

### 1. The terminal takes vehicles out of the reaction force, and afterwards they obey no order to leave
- Where: `sim/systems/mag_trains13.gd:567` (`vehicle_error`) and `sim/systems/mag_modules13.gd:319` (`_here_error`). Neither looks at `force13`. Road and rail do, through `Command13.held_error`.
- In play: a bunker has a Command Post and a terminal, and an IFV is in the reaction force. The player picks it under "Service a Vehicle" or "Store a Vehicle", or puts it on the list of
  "Load and Send". The buttons are live and nothing warns. The vehicle goes, and the Command Post strikes it from its members, but the mark `force13` stays on the vehicle.
- After that, driving out, the lift and sending it by road all answer "IFV is in the reaction force: take it off first." "Add Selected" is refused with "IFV is already in the reaction force."
  The Command Post shows 0 of 2 vehicles, so it offers no "Take Off" button. The game would accept the take-off order, but I found no button that sends it.
- Seen for the service point, for storage, and for a trip to another bunker that has a Command Post.
- Proof: held2.log (`test_force_at_the_service_point`: both ways, members `[]`, `force13=true`), held.log (`test_reaction_force`: the trip).
- Smallest repair: in both functions `if unit.has(Command13.FLAG): return Command13.IN_FORCE % name`. Tried on the scratch copy (repair.log):
  all three orders are refused with that text, and the tests of modules, trains and Command Post stay green, 88 of 88.

## Follow-up list (rare, or only a wrong word)

2. **An aircraft cart that stops on the crossing shuts track A1 without saying so.** `mag_modules13.gd:775-785` returns before the cart is moved while the hangar is off, dark or wrecked.
   If that happens while the cart is on the crossing, the train on A1 cannot leave (6000 ticks watched) and says "Waiting for the transfer table in Bunker 1."
   The terminal and track cards still say "Open" and "It opens by itself when no train is due." Switching the hangar on frees it. Proof: probes.log (found in play),
   held2.log (`test_cart_blocks_a1`; there I set the cart on the crossing by hand). Repair: let the cart finish crossing, or name the cart as the reason.
3. **Clearing the terminal loses paid work without a word.** `maglev13.gd:414-422` allows it with modules built and jobs running. In the test 2100 credits of work were on order and two modules stood;
   1300 credits, 300 ore and 325 timber came back, half the terminal's own price. The button says "Remove the module for half its price back." (`freight_page13.gd:476`). Proof: probes.log.
   Repair: refuse while jobs are open, or say it on the button.
4. **The Terminal Lift card never names who uses the lift.** `maglev_page13.gd:890-892` compares with "lift", the game says "LT". The "In the Hall" card does name them, with the reason. Proof: probes.log.
   Repair: compare with `Yard13.LIFT`.
5. **The Terminal Lift card says "free"** when the terminal has no power or raiders hold it. Seen in the pictures hud1/1280x720 53 and 54, not run.
6. **"In the Hall" calls a vehicle on the main lift "Cart"** (`_actor_name`). Seen in picture hud1/1280x720/43_who.png and read in the code, not run.
7. **"To: Bunker 1, press to change" on the Evacuate page does nothing** when there is only one other bunker. Proof: screen2.log. Repair: grey it out with the reason.
8. **Page cost.** With ten terminals one maglev card takes 4.2 to 7.5 ms and a grid card about 2 ms, built once per page refresh (0.2 s), not every frame. Measured headless on a busy laptop. Proof: probes.log.

PLAUSIBLE, not run: clearing the terminal and ordering a new one within 20 ticks may overwrite the old record.

**To check at the merge with slice 7:** road orders refuse a vehicle waiting for a refit through `Command13.held_error`. The maglev orders do not pass through it (fault 1). After the merge, try
service, storage and "Load and Send" with a vehicle that is on its way to a refit. Read only, not run.

## Checked and found right
- **Prices** (held2.log, `test_prices`): a train costs what the card says (1200 credits, 480 ore) and is ready after 719 ticks for "36 s". With two spare cars it costs 800 and 320. Scrap, taking up track,
  building a module and stopping it half way (56% done: 399 of 900 credits back) match the cards. One small difference: with spare cars the card still says 36 s, and the train was ready after 479 ticks.
- **Vehicles get out again:** one in storage while the module is switched off waits with the reason and comes out when it is on. A truck with ore aboard keeps its cargo through storage (old_after.log).
  Blast doors on the terminal floor refuse with a reason; doors on the vehicle's own floor do not hold it back, by road or by maglev.
- **Random play** (fuzz12.log, fuzz34.log): four matches of about 9000 ticks, pressing buttons from the cards, with raids, cuts, wrecks, old orders and save/load twins. The books held, every live button was accepted,
  every grey one refused, a loaded game ran like the saved one, no script errors. Matches 1 and 2 are marked FAIL only because my own set-up could not park a recon car.
- **The real page with random keys** (screen2.log): 2108 presses over the maglev and grid pages; no outdated card, no key used twice, no script error. The only dead button is number 7.
  The earlier screen.log is not evidence: its complaints and script errors come from my test stub and from pages of other slices.
- **Slice 9 off:** hash5 5 of 5 (hash5.log). Two network matches with trains, a cut, raids and save/load gave the same 16 hashes on the main branch and on this one (old_before.log, old_after.log).
- **Shared grid:** `grid13.gd` and `grid_plan13.gd` read whole; no fault found. The random matches drove its orders, cuts, trips and wrecks.
- **Pictures:** I looked at twelve existing pictures (hud1 at 1280x720 and 1920, view2). Dark, raided, damaged and wrecked floors can be told apart, and the text fits.
- No overlapping shafts, and no key clash between the Network tabs and the Send page.

## Not checked
- Speed per frame and per tick of the whole slice with ten terminals: I measured only the cards.
- `maglev_yard13.gd` after about line 330, `maglev_link13.gd`, `mag_art13.gd`, `grid_art13.gd` and most of `mag_heavy13.gd` were not read.
- I made no new pictures and did not play in a window.
- The uncommitted `Maglev13.held` checks of s9-safe2.
- Whether "Raise All" or another group order still moves a vehicle stuck by fault 1.
