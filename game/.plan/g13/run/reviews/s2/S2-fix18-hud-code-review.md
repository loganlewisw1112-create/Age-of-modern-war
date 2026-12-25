# S2-fix18-hud code review (reva33, Opus 5.5): 01823ca2e on g13-s2

Commit: 01823ca2e (B-250, B-253, B-256, B-257, B-259). Files: presentation/hud/network_page13.gd, bunker_hud.gd, floor_card13.gd,
presentation/view/portal_view13.gd, tests/test_hud13s2c.gd, tests/test_hud13s2d.gd. sim/systems was read at 01823ca2e only (git show), never run or edited.

## Verdict
**REJECT (one item, small).** B-253, B-256, B-257 and B-259 fix their root causes and their mutants are killed. B-250 meets the orch ruling for
the four "blocks the way to / covers" tails and for "is passing", but not for the lane-hold reason ("... stands in the portal's lane.", trips13.gd:1953),
which reaches a trip's reason and comes out as "Waiting: a parked MB-10 Leviathan…": the name is kept, what it blocks is lost, and with a longer
name the line takes 3 lines (ruling: at most two). Fix: add the lane tail to `_BLOCK_MARKS` and cover the fallback in a test. Four new bugs, B-264 to B-267;
none is a blocker. Tests at 01823ca2e: 31/0 TESTS OK. Mutants: 5 of 8 killed (M6, M8, M9 survive: all three are test gaps).

## Findings
1. **B-264 (minor, B-250 ruling): the lane-hold reason loses what it blocks and can wrap to 3 lines.** network_page13.gd:70 `_BLOCK_MARKS` has four tails;
   `LANE_HOLD_TAIL` " stands in the portal's lane." (trips13.gd:1333, built at :1953 in `_lane_scan`, returned by `_lane_busy` and made the plan's
   wait reason at :2135-2142 and :2225) is missing. It falls to the 40-char cut (:80-84).
   - Probe (RUN stub HUD, 121 px button, 11 px; out in my scratch, quoted): `CLIP 'Waiting: a parked MB-10 Leviathan stands in the portal's lane.' ->
     'Waiting: a parked MB-10 Leviathan…'`, and `'Waiting: a parked Dray Freight Carrier stands in the portal's lane.' -> 'Waiting: a parked Dray Freight Carrier…' ...
     reason_lines 3.0 ... grid_h 170 card_h 178`.
   - Why it matters: the orch ruling asks for the blocker's name AND what it blocks, in at most two lines. A Hold-ordered vehicle in the lane is exactly
     the case the player must act on (B-237: it is never moved).
   - Repro: `NetworkPage13.clip_reason("Waiting: a parked MB-10 Leviathan stands in the portal's lane.")`.
   - (WAIT_PLAIN_TAIL " blocks its way." exists only in the uncommitted worktree and goes to order.wait13, not a trip row: out of scope here.)
2. **B-265 (low, words): the 40-char fallback cut leaves misleading half-sentences.** network_page13.gd:80-84. Probe results (all trip reasons the sim can
   make at 01823ca2e): "Waiting: Bunker 2 B3 is held by the…", "Waiting: no power for the lift in…" (which bunker is lost), "Waiting: a borer is working at
   the…", "Waiting: a vehicle is coming out of…", "Waiting: the way to the portal is…". "Turned back: Bunker 2 is in enemy hands." (40 chars, not cut) wraps to
   3 lines (`reason_lines 3.0`). Nothing comes out empty and no vehicle name is cut mid-word in the probe set, but the cut keeps "Waiting:" (which the blocker
   form drops as redundant) and drops the noun that says what to do. The full sentence is in the tooltip and on the carrier card, so this is words only.
   The fit-out line ("Waiting: the <carrier> waits in the lift: a parked <name> covers B<n>'s lift landing.", uncommitted fullfloor13.gd:444) is a room
   `up13.reason`, never a trip reason, so it does not reach `clip_reason`; fed to it anyway it gives "Waiting: the Dray Freight Carrier…" (blocker lost).
   No test covers the fallback: mutant M8 (fallback removed) survives.
3. **B-266 (low, tests weakened or vacuous).**
   - test_hud13s2c.gd:152 `not contains("Waiting")` after the reason is cleared: since B-250 the row never prints "Waiting" for a blocker reason, so a stale
     "MB-10 Leviathan (lift landing)" line or an extra empty line would pass. Mutant M9 (reason line added even with no reason) survives. Before fx93 the
     first half checked the whole sentence on the row; the new first half (name + "lift landing" on the row, whole sentence in the tooltip) is a fair
     replacement under the ruling, but the second half lost its teeth. Fix: check the line count, or that "MB-10 Leviathan" is gone.
   - test_hud13s2d.gd:38 computes `need` (the whole button text at 96 px) and never checks it; nothing checks the button or the grid against the card
     (the ruling's "every button inside its card"). My probe shows it holds in the stub (grid 152-170 px in a 178 px card), with 8 px to spare in the worst case.
   - test_hud13s2d.gd:127 the "tall" (facing along y) case gives the same answer on either axis (centre y 2.7 is past the post too), so the hull-heading
     choice is untested: mutant M6 (`long_x := true`) survives.
   - test_hud13s2d.gd:110 `check_eq(inbound(...) >= 0, true, ...)` is always true; it does not check that goods in transit are left alone.
4. **B-267 (low, HUD words, B-259 side effect): every order-backed shipment row is now an anonymous "Cancel Order" button.** network_page13.gd:108-112:
   title "Cancel Order", sub "" for any state, so a moving or returning shipment no longer shows "Fuel B1>B2" on its face (only in the tooltip), and two
   shipments under one order show two identical "Cancel Order" buttons. Pressing it does not stop that shipment (the tip says so). Suggest: title
   "Cancel Order" with sub "Fuel B1>B2", or one Cancel Order on the order row.
5. **B-259 safety: OK.** The press goes through `w.preview_command(cmd)` before `_issue` (network_page13.gd `_row_button`), and the sim validates
   network13_keep in `Freight13._keep_error` (key a stored good, amount whole >= 0, Keep 0 with source null allowed). A stale press after the order is
   gone is a no-op (`_apply_keep` returns when `order_at` is empty, no event). Keep 0 mid-link only sets `ships[sid].order = -1`; the shipment and its
   carrier go on. building_id is the order's own bunker (`order.bunker`), so a row on bunker A's card cancels B's order, which is the same owner.
   Owner/faction gating is the generic command validator's (not re-read here: NOT VERIFIED in this review).
6. **B-257 `_post_inside`: render only, OK.** portal_view13.gd:775-781, :792. Used only through `unit_vs_part` -> `order_items` (under_floor_view.gd:1530);
   no sim file reads it. Cost: four float compares per unit/part pair that already passed the screen-bounds and pixel-share tests: negligible per frame.
   It also applies to the other parts of 0.5 tiles or less (sig_* 0.4 x 0.09 at 9.55 m, beacon_red, cab_*). For a hull long along x the axis is y, as the
   old least-overlap rule chose for those thin parts; for a hull long along y it is now x where it was y, so an overhead signal over a hull driving along
   y is ordered by x. NOT VERIFIED on screen; no bug logged.
7. **B-253, B-256: OK.** bunker_hud.gd:325 now prints `BunkerStack.bays_text(floor, true)` (one source with the stack); floor_card13.gd:111 drops the second
   copy of the reason (the activity line keeps it). Mutant M2 (B-256 revert) killed; B-253 revert not mutated by me (fx92 RED covers it).
8. The clip_reason comment says "the phase words already say waiting": in the stub the row short reads "Dray Freight Carrier > 2, held", but fx93's real
   window shot reads "... > 2, to portal" (handoff s2-fx93.json): with "Waiting:" dropped the row may not say it is waiting. NOT VERIFIED (no shot read).

## Runs (scratch copy of 01823ca2e: `git archive 01823ca2e game | tar -x` + .godot cfg, uid_cache.bin, imported)
- Tests: evidence/s2/reva33-tests.log: test_hud13s2b, test_hud13s2c, test_hud13s2d, test_fullfloor13: `RESULT pass=31 fail=0 files=4 time_ms=24860`, `TESTS OK`.
- Mutants: evidence/s2/reva33-mutants.log (each run test_hud13s2c + test_hud13s2d; restored, cmp silent):
  M1 B-250 revert KILLED; M2 B-256 revert KILLED; M4 B-259 revert KILLED; M5 B-257 revert KILLED; M6 lateral axis always y SURVIVED;
  M8 fallback cut removed SURVIVED; M9 extra reason line with no reason SURVIVED.
- Probe: r33probe.gd (stub HUD from test_orders13s2, headless) over 21 reason shapes; quoted above. Deleted with the scratch copy.

## NOT VERIFIED
- Any real-window look (no screenshot read); the card fit in a real window at widths other than the stub's 121 px.
- The owner/faction check on network13_keep in the generic validator.
- B-257 for overhead signal parts over a hull facing along y.
