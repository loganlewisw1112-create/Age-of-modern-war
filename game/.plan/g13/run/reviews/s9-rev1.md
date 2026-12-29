# G13 slice 9: independent review, first half (s9-rev1)

Reviewed: branch g13-s9 at 9d7ef08dc: maglev trains, track, soldiers and residents aboard, attacks, the heavy strip, and their hooks in rail, freight, evacuation, Anvil, Juggernaut, air wing and network.
Left out: the uncommitted work of s9-far2 and s9-safe2. Every run was on a scratch copy of that commit. Logs: `evidence/s9/rev1/`; test sources: `evidence/s9/rev1/tests/*.txt`.

**Verdict: two faults block the merge. Fault 2 is the one s9-rev2 also reports (their number 1). Both repairs are a few lines; I tried them on the scratch copy and they work.**

## Blocks the merge

### 1. An aircraft sent with the train on track A2 never leaves, however often it is sent
- Where: `sim/systems/mag_trains13.gd:1176` (`_draw_up`): only a train on the by-pass is moved to a platform first. Only track A1 has the aircraft crane (`mag_modules13.gd:819`, `_next_out`), but
  `_pick` (line 596) gives the aircraft car to any free train that stands in the terminal, also the one on A2.
- In play: the terminal has a spare Wyvern car and its free train stands on A2. The player presses Send with an aircraft. The order is accepted, the train gets the car and starts loading, and four seconds
  later it stops with "Bunker 1 had nothing left to load." The aircraft stays. Sent four times in a row, it failed four times: the train keeps the car and stays on A2.
  If goods are sent with it, the train leaves with the goods and without the aircraft, and no message says so.
- How a player gets there with the page's own buttons: take the aircraft car off a train with the transfer table, move that train to another terminal, put the car on the empty track (it becomes a spare car),
  then send an aircraft. This is the only way I ran with page orders alone. A new aircraft train is built on A1 and is not affected.
- Proof: i1.log (page orders only, four times); a1.log (`test_r1b`: aircraft and goods together, the cars given with the order). `test_r1` in the same log is NOT proof: my test watched the wrong train.
- Smallest repair: in `_draw_up` let a train with an aircraft car on A2 go the same way as one on the by-pass: to A1, or change places with the idle train there. Tried: line 1176 becomes
  `if String(train.berth) != "BY" and not (String(train.berth) == "A2" and _is_air(types(train))):`, and below, where the two change places, `"BY"` becomes `String(train.berth)` (twice). With it the
  aircraft arrives on the first order, alone and with goods (fixed1.log), and the suites test_mag_trains13 and test_mag_modules13 pass (fixed1.log, fixed2.log).

### 2. A vehicle of the reaction force can be sent away by maglev and keeps the mark
- Where: `sim/systems/mag_trains13.gd:567` (`vehicle_error`) does not look at `force13`; `Command13.held_error` does not see the vehicles inside `load` of `maglev13_send`. Road, and `network13_send_vehicle`
  by maglev, refuse with "IFV is in the reaction force: take it off first." s9-rev2 found the same for storage and the service point (`mag_modules13.gd:319`) and describes what the player is left with.
- Added here: in a bunker with a Command Post the vehicle is refused every road order; in a bunker without one the orders are taken again, but the mark stays and nothing there can take it off.
- Proof: a1.log (`test_r2`), e1.log (`test_e2`).
- Smallest repair: refuse in `vehicle_error` when the vehicle has `force13`. Tried: `maglev13_send` is refused with the
  same words as the road order (fixed1.log). Storage and the service point need the same line; I did not try that part.

## Follow-up list (rare, or only a wrong word)

3. **A train in the tunnel to a destroyed bunker stands there for ever when the line is cut behind it.** First on this list, because units aboard are lost to the player without a word.
   `mag_attacks13.gd:225`: crews mend only a link whose two ends stand, and `mag_trains13.gd:1578` still promises "Crews relay it as soon as it is safe." Nothing changed in 20 000 ticks. Call back, Scrap and
   Take Up are all refused, and the train keeps its place in its home terminal. It needs three things at once: a train in that tunnel, a cut between it and home, and the bunker ahead destroyed. My hostile
   random play met it in 1 of 12 finished matches (b2.log, seed 13). Without a cut the train comes home properly. Rail does the same since slice 4 (h3.log). Proof: g1.log.
   Repair: let crews mend while a train of that side is in the link and one end stands; or destroy the train with its event after a time.
4. **"Send" cannot buy cars, though the button says so.** `maglev_page13.gd:632` says "Cars that are missing are bought here", and the refusal says "choose the cars with the order"
   (`mag_trains13.gd:626`), but the page never sends `cars`. A player whose trains have the wrong cars must use New Train or Scrap (two trains a terminal). Proof: read, and the refusal in e1.log.
   Repair: change both texts, or offer the choice. If the page starts to send `cars`, fault 1 comes up in ordinary play all the time: repair fault 1 first.
5. **A loaded train on the by-pass with no home left does not unload while both platforms are taken by idle trains.** `mag_trains13.gd:1611` (`_put_down_here`) refuses on the by-pass and nobody makes room.
   It says "It has no home: ..." but not that a vehicle is aboard. Scrapping or sending away one of the idle trains frees it. Needs two lost bunkers. Proof: a1.log (`test_r4`).
   Repair: draw such a train up to a platform as `_draw_up` does.
6. **Soldiers inside a vehicle on a destroyed train vanish without an event or a loss counted.** `trains13.gd:1319` passes only the vehicles; `maglev13.gd:385` shows the right way
   (`MagHeavy13.with_riders`). Proof: a1.log (`test_r3`; I put the soldier in the vehicle by hand). Rail and a destroyed bunker (`understrike11.gd:1499`) use the same rule, so it is older than
   this slice, and I did not find out whether a loaded vehicle can enter a bunker in play.

PLAUSIBLE, read but not run, all rare:
- A train without power in its own terminal, already told to leave, keeps every link of its way locked; others wait and say so.
- With one throat wrecked, two trains changing places can wait for each other until crews mend the throat.
- An aircraft brought to a terminal whose air hangar is gone waits aboard with a reason, and Call Back is refused.

**To check at the merge with slice 7:** the maglev orders do not pass `held_error`, so a vehicle that waits for a refit may be taken by a train (also in s9-rev2's review). Read only.

## Checked and found right
- **Nothing doubled or lost in random traffic** (b1, b2, b3, f1.log): 12 matches with four terminals in a ring, two trains each: goods, vehicles, soldiers, called back, on Hold, new home, scrapped,
  bays shut; lines cut, throats and substations wrecked, raiders on the terminal, power off, terminals lost and rebuilt, bunkers destroyed. Every vehicle and soldier was counted once throughout, every order gave
  the same answer in the look and when applied, no script errors. Traffic came to rest in 11 of 12 (the other is number 3). Limits: aircraft were on the lists too, but I did not
  record how many rode (test_mag_modules13 covers them); in the wildest matches many orders were refused, so few
  trains ran there; f1.log has the dense traffic. All these logs say FAIL for "tube placed": my set-up found no ground for the launch tube of some bunkers. The first run of match 5 stopped early
  because my own test counted a death twice.
- **Saves in the middle** (d1.log): 180 saves in three matches (loading, running, waiting, rolling in and out, unloading) ran on for 60 ticks with the same hash as the match itself.
  The other test in that log, the cost test, failed in its set-up and was run again (d2.log).
- **Orders with wrong or foreign fields** (c2.log): 9000 random orders of 21 kinds from two Human sides at war, with ids of both, ids of nobody and junk types. No script error, a look never changed the match,
  no order touched the other side's trains, terminals, tracks or money, and the page shows only the side's own. Most were refused, as meant; only one train order and no Send was accepted.
- **Cost** (d2.log, headless, busy laptop, so high rather than low): ten terminals, 13 lines, 20 trains: 0.75 ms a tick at rest, 0.84 ms (worst 5.5) after 60 orders, 0.56 to 0.62 ms with every line cut.
  By reading: found routes are kept until the net changes, the queue is served every 10 ticks, and no loop runs over all units of the map each tick.
- **Heavy strip**: test_mag_heavy13 passes here, 27 of 27 (h1.log). It loses the terminal and the bunker with an Anvil and a Juggernaut in every phase and checks each unit dies once; it also covers no power,
  switched off, raid, capture, storm, two ships with two orders, and saves. I read mag_heavy13.gd whole and found no ring of waiting among train, gantry, transporter, lift and tube. No probe of my own.
- **Money, by reading:** cars are paid once and kept as spare cars when changed; Scrap gives half; Take Up gives half the ore of the standing tiles; a load is capped at what is stored and what finds room.
- **Trains against each other, by reading and the runs above:** a train books its whole way before it leaves; two for one track, full terminals facing each other and a full by-pass each have a way out.
- **Mended lines:** crews mend track, power line, throats and substation by themselves, and waiting trains go on.

## Not checked
- The uncommitted work in wt9 (`Maglev13.held`, far bunkers, people, supply and stock changes). Fault 1 and 2 must be looked at again on the final commit.
- Residents and evacuation with tests of my own: my random matches and saves carried none. The authors' suite test_mag_routes13 passes here, 28 of 28 (routes.log):
  evacuation cut half way, stopped, called back, a bunker that falls, a train shot with people in it, saves in every phase.
- Computer opponents with maglev, and an allied side (only the enemy side was driven by random orders).
- The real window and the pictures; time per tick on a quiet machine.
