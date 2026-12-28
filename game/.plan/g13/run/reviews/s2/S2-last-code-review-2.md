# S2 last code review, part 2 (reva42, commit 33e1fe52e)

**Verdict: ACCEPT for everything outside B-341 to B-343.** I found no blocking fault. One plan item is only half built (FLR-02-R, follow-up 1), and I found no ruling that moved the rest. This verdict does not cover the right-of-way faults, the full suite, or loading and unloading a vehicle on the carrier (section 6).

## 1. Slice 2 plan, item by item (docs/G13_SCOPE.md:159-181, rows of RUN/plan/s2.md section 1)

Test names are test functions; "mine" = I ran the file at 33e1fe52e, "suite" = PASS in evidence/s2/final-suite (same commit).

| Item | Built | Reached from | Test |
|---|---|---|---|
| LOG-01c located stock | stock13.gd:16 KEYS (six ledger keys + food), :17-18 capacity 400 / 1600, :139 put, :152 take, :195 spend_at, :217 reconcile, :431 check | Stock page: D on the floor card (freight_page13.gd:317) | test_stock13 (mine), the stock check every tick in test_freight13 (mine) |
| LOG-01d carrier | content13/units13.json, production13.json (Human A only), assets/art/g13_carrier; trips13.gd:4954 start_carrier | built where the borers are (Vehicle Workshop); card: Load, Unload, Home (freight_page13.gd:348-368), Send | test_carrier13 (suite), test_carrier_damage13 (mine) |
| LOG-01e keep, ship, many links | freight13.gd:255 / 324 keep, :284 / 356 ship, :387 planner, :414 the suggested plan in words; trips13.gd:298 find_route | Stock page: Keep +/-, From, To, Ship 1 Load (:259-290); Network page: Cancel (network_page13.gd:189, 305) | test_freight13 (mine): keep, two links, five seeds, each plan sentence |
| LOG-02b cut in transit | trips13.gd:4415 on_cut, :3140 _reroute | no button; Reopen Link, network_page13.gd:739 | test_cut_freight13 (suite) |
| FLR-02 upgrade, cancel, clear, fill in | fullfloor13.gd:93 refusals, :344 dig and fit-out, :218 clear, :231 fill in, :945 look_state | floor card: Upgrade Floor, Cancel Upgrade, Clear Module, Fill In (freight_page13.gd:394-404) | test_fullfloor13 (mine), test_floor_types13 (suite) |
| FLR-02-R stage art | **PART**: Storage and Workshop stages only (assets/art/g13_floor_stages). Security + command and Lab stages do not exist | - | see follow-up 1 |
| FLR-03 Storage floor | stock13.gd:18 four times, :399-410 staged load, :358 cage, :23 hold time; fullfloor13.gd:22, 985 recovery | floor card, Switch On / Off (:405) | test_storage13 (mine) |
| FLR-05 Workshop floor | fullfloor13.gd:21 150 %, :623-706 bays and pairs, :841-875 queue; understrike_floor11.gd:377, 382 the two named functions | floor card; repairs start by themselves | test_workshop13 (mine), b294 / b307 in test_fullfloor13 (mine) |
| DEF-01 raids on links | raids13.gd:58 seen, :176 mark, :223 raid, :303 carriers; stock13.gd:373 loot | no button (enemy only) | test_raids13 (suite) |
| FCT-S2 | network13.gd:247 common_error in front of all 10 new orders; production.gd:29-51 for the carrier; plays() hides the pages | - | test_fct13s2 (suite): 7 rules, each faction, captured bunker, instant build and unlimited, every difficulty, G12 save with the flag added by hand, no AI source |
| SAFE-S2 | saves in every shipment state, mid upgrade, mid repair; slice 1 save; G13-off hash | - | test_save13s2, a5 replay in test_practice13s2 (suite); HASH5 PASS 5/5 in dbg51-hash5.log; mine: section 5 |
| PLAY-02 | ../PLAY_G13_S2.bat, practice13.gd, docs/g13/SLICE2_PLAY.md | the bat file | test_practice13s2 (suite): setup and the owner's steps |

- All 10 new orders in world.gd:236-239 have a button that sends them. I found no button without an order or a page action behind it, by reading freight_page13.gd:225-409; I did not press them in a window.
- Not Human A: the carrier recipe carries `faction: human_a`, and a captured bunker is refused every network order. No code in this game changes the owner of a building (grep of `owner =` in sim), so capture of a bunker cannot happen in play yet.
- The owner has not yet approved the carrier sprites and the stage art (OWNER_REVIEW.md:7, 30-33). The owner's order allows use before that (STATE.md:85-87, CONTRACTS.md:414).
- Not in the table: test_orders13s2 (mine) covers the buttons and pages: order keys, one-line texts, a real mouse press on the Stock page and a carrier card.

## 2. Blocking findings
None outside B-341 to B-343.

## 3. Follow-up list
1. **FLR-02-R is half built.** The plan asks for the dig and fit-out art of all four floors "shown to the owner". Security + command and Lab are missing. STATE.md:91 only says they "follow in a second package"; I found no ruling or later row for them. Nothing in slice 2 needs them (UPGRADABLE is Storage and Workshop, fullfloor13.gd:18). Needs a line in the scope that moves them to slices 4 and 6.
2. **Goods delivered to a Storage that is switched off go to the surface stock and the player is not told** (same class as B-338). Steps: ship 4 pallets of fuel from Bunker 1 to 2, press Switch Off on Bunker 2's full Storage before the carrier unloads. Bunker 2 gets 0, the side's total stays 600. All 5 cases tried, reva42-p-test_rz42__test_ra_switch.log, "off b". Cause: freight13.gd:527-543 `_unload`; the event Network13ShipmentDelivered has no reader in presentation/.
3. **Untrue words on Cancel Trip while the carrier kneels to unload:** "That vehicle is out of the link and driving to its bay: give it a new order to stop it." It is kneeling, and Hold and Move are refused at that moment. The refusal itself does no harm. reva42-p-test_rq41__test_rq.log, "unload ... cancel".
4. **Latent: the holder of a captured bunker may order the carrier inside it.** With the bunker's owner set to a Machine side by hand, understrike_order move, stop and hold on the Human A carrier pass the check (reva42-p-test_rz42__test_rb_capture.log); every network order and the lift are refused. Not reachable now: nothing changes a building's owner. Fix before any slice adds bunker capture.
5. test_hd_build13 test_c missed its 2 ms mean in every finished run here, old code and new. See section 5.

## 4. Changed tests since 112167bd9
**No weakened test found.** I read every removed line in the test diff.
- The "eye" limit in test_overlap13s2:921 is not loosened: at 112167bd9 this test had no distance limit at all. Both limits are new, and two west cases were added.
- test_floor_view13 stand-in check: replaced by a stricter one (ruling expectation.b290_rooms_standin, board 11286).
- test_workshop13: counts from the first tick in the bays, same 150 % (ruling expectation.b294_repair_fixture, 11307).
- test_animb61: the unarmed carrier may lack recoil and muzzle, and must instead have and show its damage in 8 facings (ruling expectation.b330_carrier_damage, 11409).
- test_trips13, test_links13: the waiting words now name the vehicle (round26); the named sentences are checked in test_words_at_the_mouth_name_the_vehicle.
- test_portal_motion13: call signature only (B-328). test_overlap13s2: the check of the removed static cache went with the cache; b328 tests replace it.

**B-324 to B-336: each has a test that fails without its fix.**
| Bug | Red run |
|---|---|
| B-324, 325, 327, 328, 329 | dbg48-red-head.log (B-328: the static-state and view-gate tests; its thread test passes on the old code too) |
| B-326, 331, 332 | dbg49-red-head.log |
| B-330, 333, 334 | fx113-red-head.log, 21 of 21 mutants killed in fx114-mutants.log |
| B-335 / B-336 | dbg50-red-b335.log / dbg51-red-b336.log |

My own mutants at 33e1fe52e (reva42-mutants.log): N329, N325yields (both had survived in dbg50), B-326 hold words, B-327: 4 of 4 killed. Mfinal: my edit did not apply, not judged. Still surviving in the older logs, not rerun by me: KviewOnce, KgapSearch, Ngap1, M307, Maside.

## 5. Runs at 33e1fe52e (own copy, one Godot at a time)
| File | Result |
|---|---|
| test_freight13 | pass=26 fail=0 TESTS OK |
| test_portal_motion13 | pass=44 fail=0 TESTS OK |
| test_carrier_damage13 | pass=9 fail=0 TESTS OK |
| test_fullfloor13 | pass=23 fail=0 TESTS OK |
| test_net_flow13 | pass=9 fail=0 TESTS OK |
| test_overlap13s2 | pass=46 fail=0 TESTS OK |
| extra: test_stock13, test_storage13, test_workshop13, test_orders13s2 | 24, 12, 12, 14 pass, 0 fail |

**Cases reva41 could not reach** (scripts: evidence/s2/reva42-probe-*.gd.txt and tmp/reva41)
- Hold, Stop, Cancel in kneel, work and rise, for load and unload of goods: 32 cases, 200 of 200 fuel each time, every job ended. Hold is refused while kneeling, with a true reason (understrike_floor11.gd, B-154).
- Departures cancelled in the hall: 16 practice match cases and 16 fixture cases, all trips ended. The fixture script lists 40 combinations; the other 24 did not fit on the floor.
- Storage switched off, storage locked down, portal floor locked down: 42 cases, the side's total always 600, count check clean. Only follow-up 2.
- Save and load in the middle of a wait (practice match): 40 saves in 3 rounds. Same hash after loading, and again after 700 ticks against a second copy saved and loaded once more. 12 were also compared with the match that ran on: equal.

**The three timing tests: slice 2 did not make this code slower.** The test files are unchanged since 74999cb9, and the diff touches none of the timed code (hi-def build, warm-up step, floor-frame pump). Alternating runs, processor 51 to 97 % busy (reva42-timing.log):
| | 74999cb9 (4 runs) | 33e1fe52e (5 runs) | Limit |
|---|---|---|---|
| hi-def build, mean | 2.25 to 2.58 ms | 2.06 to 2.36 ms | 2 ms, missed in all 9 |
| warm-up, worst frame | 1.9 to 2.9 ms | 1.6 to 7.4 ms | passed in all 9 |
| floor frames, worst | 0.36 to 0.51 ms | 0.34 to 0.43 ms | 4 ms, passed in all 9 |

The fifth old run ended after about 4 seconds without output; cause not known (memory is likely), not rerun. B-340 stays open for test_hd_build13 until it passes on an idle machine: the load explains the miss, but I have no idle run.

## 6. NOT CHECKED
- Hold, Stop, Move or Send while a **vehicle** is driven onto or off the carrier: evidence/s2/reva42-probe-load.gd.txt was stopped at the call limit after 6 of 48 cases. Those 6 were clean (log reva42-p-test_rv42__test_rv.log).
- The full suite at this commit: final-suite has no result line for b03 and c02, and I did not run the remaining files.
- Buttons in a real window; the look of the art; replay in the middle of a wait (only saves).
- B-341 to B-343 and anything about right of way.
