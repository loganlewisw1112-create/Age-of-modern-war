# G13 slice 7: independent review (job 13, s7-rev1)

Reviewed: branch g13-s7 at 55cdaad68, `git diff 5a7146ab4 HEAD` over sim, presentation and tests, plus the slice 7 commits before it. All sim files of the slice and the five pages
were read whole. Left out: s7-safe1's practice match, launcher, three tests and uncommitted changes (including the one in trips13.gd).
Every run was on a scratch copy of HEAD. Logs: `evidence/s7/rev1/`; test sources: `evidence/s7/rev1/tests/*.txt`.

**Verdict: two faults block the merge. Both are the same mistake in two places, and each repair is one condition.**

## Blocks the merge

### 1. "Board" takes a vehicle out of the Workshop in the middle of its refit; the whole price is lost
- Where: `sim/systems/air_wing13.gd:787` (`_boarding`). It leaves out the reaction force (`force13`) but not a vehicle at work (`refit13`). Orders for aircraft do not
  pass `Command13.held_error`, so nothing else stops it. The button is in `presentation/hud/air_page13.gd:431-435`, which lists every light vehicle in the bunker, also one at work.
- In play: a Gryphon set up for vehicles is in the hangar and an Armored Recon Car (or another light vehicle) is being refitted. The aircraft's card shows "Board Armored Recon Car", the order
  is accepted, and the refit ends as lost: 160 credits, 40 salvage, 40 ore gone, no package, nothing given back. No warning before the click.
- It does not end there: the mark `refit13` stays on the vehicle. Once it is back in the bunker, a Workshop never repairs it (150 hit points before and after 1500 ticks) and Raise All
  leaves it out ("No matching vehicles are parked on this floor."). Only a new refit clears the mark. Raising it alone still works.
- Proof: r1.log (`test_air_load_takes_a_vehicle_at_work`), control r6.log (`test_control_mark`: without the mark 100 -> 300 hit points, with it 100 -> 100).
- Cause of the loss: `Design13.find_unit` does not see an aircraft's or a transport's cargo, so `Retrofit13.tick` takes the vehicle for destroyed (`_lose`) instead of giving the job up with
  its refund, and `_end` finds no vehicle to take the mark from.
- Smallest repair: in that condition add `and not SimWorld.Network13.busy(w, int(u.id))` (or `not u.has("refit13")`), and leave such vehicles out of the button list.
  Tried with `refit13` on the scratch copy: the order is refused with "None of these can board it.", the refit is finished (r14.log).

### 2. An Ironclad that drives out of a floor's exit takes a vehicle at work along; the same loss
- Where: `sim/systems/understrike11.gd:754` (`_board_carrier`): the riders are all vehicles of the floor.
- In play: the Workshop floor has a bored exit of double width, an Ironclad and another vehicle stand there, the other one is being refitted. The player drives the Ironclad out: the other
  vehicle goes aboard, the price is lost (`Retrofit13Lost`), the mark stays on it.
- Proof: r9.log (`test_a_carrier_drives_out_with_the_one_at_work`).
- Smallest repair: leave out vehicles with `refit13` when the riders are gathered (tried, r14.log: it stays and its job goes on). The same line also takes a vehicle of the reaction force
  (`force13`) along; that is older than this slice and was read, not run.

A belt for both (advice, not tried): `Retrofit13._end` should clear the mark wherever the vehicle is, for example through `Reorg13.unit_of`, so that a third taker found later costs no repair for ever.

## Follow-up list (do not block)

3. **A company vehicle or soldier that dies below ground is counted late.** `sim/systems/companies.gd` (`companies_prune_key`): the key knows only the next id and the number of things on
   the map, and a death on a bunker floor changes neither. PROVEN (r1.log, `test_death_below_is_counted`): 200 ticks after the death the company still shows 3 elements and 0 losses; the same
   match loaded from a save counts it at once. In a real match the next spawn or death on the map puts it right, so a player sees a delay at most. Repair: with design13 on also prune once
   every 20 ticks. Note for the tests: `_roundtrip` in test_reorg13 compares a loaded match with a second copy made from the same data, never with the match that ran on, so it cannot see this.
4. **Presses on a page that closed itself in the same moment** (crew or company dead, card not built again yet) stop with a script error in `template_page13.gd:104, 118, 370` and
   `reorg_page13.gd:215, 333`. PROVEN (r16.log) by pressing the old buttons directly. Nothing is ordered and nothing breaks; the window is one refresh of the card. Repair: return when the page's
   state is closed.
5. **A Badger refitted to standard with 12 aboard stays over-full until they get out** (BUGS.md). By reading only: nothing is gained but the ride. Not run.
6. **Watchdog counts 2 guns in the reaction force with or without Crossfire** (BUGS.md). Not run by me.
7. **A company vehicle on Hold in another bunker keeps its company's refit open with the wrong words.** `sim/systems/reorg13.gd:944` (`_raise`) says "Waiting until it stands still." for as long as
   the Hold lasts. PROVEN (r22.log, seed 7, unit 108: phase up, order hold). Taking it off Hold or Cancel Refit should end it (by reading). Repair: say that it is on Hold, as Retrofit13 does.
8. **Older than this slice:** while the lift brings two vehicles down to a floor with two bays, a vehicle sent from another bunker still gets a bay reserved there; the book check reports the floor
   as overfull. PROVEN alike with design13 off and on (r23.log). In that run the sent vehicle ended in its own bunker, no trip was left open.

## Checked and found right

- Two sides, foreign ids, wrong types: 6000 random slice 7 orders from two Human sides with ids of both, of nobody and with junk values. No accepted order changed the other side's money,
  designs, companies, refits or blueprints; no preview changed the match (every tenth compared by hash); no script error; books and audits clean (r2.log). The test is marked FAIL there only because
  my own wish that 15 kinds of order be accepted was not met: 12 were. Never accepted, so not covered by it: template13_place, template13_cancel, reorg13_transfer, reorg13_refit, reorg13_cancel.
- Vehicles that arrive by trip in a full Workshop where a Leviathan lies across its bays (the open question of s7-sim2b): six positions, all 24 vehicles arrived, no trip hung (r3.log); two
  looked at closely: the Leviathan drives back into its bays, nobody overlaps (r6.log).
- Random play over refits, company refits, floor orders, lifts, trips, carriers, raids and design changes: seeds 1 and 2 as the code
  is, seeds 5 to 8 with the two repairs (160 and 300 steps). No vehicle vanished, no mark was left without a job, no balance went below zero, the company and refit audits are clean, and all jobs
  still open at the end say what they wait for (Hold, no free bay, an occupied floor) (r4, r5, r15, r21, r22). Seed 5 is a FAIL because of item 8, which is older. Boarding an aircraft was
  accepted only once each in seeds 5 and 8.
- A vehicle on Hold in the Workshop pauses, says so, and Stop lets the work go on; nothing is paid twice (r13.log).
- Costs: 4 bunkers, 28 vehicles, 20-odd waiting refits and 4 plans, on the loaded laptop: refits 0.5 ms a tick (95 of 100 below 2.4 ms), plans 0.03, company refits 0.01, designs 0.01; the whole
  step 5.1 ms against 4.3 without them (r12.log). No loop over all units in a tick was found by reading. A plan of many hundred parts was not measured.
- Pages with the bunker, crew or company gone: apart from item 4 no error, each page closes itself (r16.log). At 1280x720 I looked at three pictures of the helpers (refit list, blueprints with
  twelve saved, company refit): nothing cut off. The other pictures were not looked at.
- Read and found right: the refit price is taken once when work begins and the refund is rounded down; production keeps its own copy of a design and gives back what was paid; plans and templates
  pay only through the game's normal orders; the twelve borer branches ask for whole parts; reads check the viewer's side.
- design13 off: not run by me. By the logs of others hash5 matches 5 of 5 (evidence/s7/hud2/hash5.log). That a running match and its save can drift apart in unit positions is older than this
  slice: the same difference with design13 off and on (r11.log).

## Not verified
- A match with the computer opponent against branched borers. Kits on trains and in the frame swaps of vis7 (pictures).
- Old saves of slices 3 to 6 with my own run (s7-safe1's test_save13s7 is the place for it).
- A bunker that changes its owner with company vehicles inside: `Reorg13.inside` does not ask the owner. By reading I found no way to capture an entrance in normal play. PLAUSIBLE only.
