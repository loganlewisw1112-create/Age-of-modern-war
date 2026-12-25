# S2 fix round 16: determinism and saves (9ad8be10d..9c3ebf765, B-239..B-242)

Reviewer: revb13 (Opus 5.5). I wrote none of this code. Range = 45fb864c1 + 9c3ebf765 (trips13.gd, understrike_floor11.gd, test_carrier_route13.gd):
an exact `_block_sig` (four sorted Vector2i cell lists plus `hall13`), `Floor11._walk_clear` -> `Trips13.step_blocked` before a carrier step
(gated on `sys_state.network13` and `order.net13_trip`), `trip.step_block13` (int tick) and the named reason set at movement time.
Clean copies: `git archive <commit> game | tar -x` of 9c3ebf765 and 9ad8be10d into my scratchpad (no spaces), the repo's `game/.godot/*.cfg` and
`uid_cache.bin` copied in. `git diff --quiet 9ad8be10d 9c3ebf765 -- bin` -> BIN_UNCHANGED; rts_core.dll `cmp`-equal to the worktree's in both
copies (DLL_EQ). One Godot at a time (RUN/tmp/revb13/runall.sh). APPDATA=RUN/tmp/revb13/appdata (only logs/ there, no saves/; probe saves are
removed after load, old saves went to the scratchpad). Probe: RUN/tmp/revb13/probe13.gd = dbg22's probe12_sig12 (`_sig_report` reads index 12)
plus targets H, I, J, K, STAND lines, `old_sig` / `old_liftdrive` saves and OLDMEMO lines. Scratch copies deleted at the end (0 reparse points).

## Verdict: ACCEPT (checks 1-4 pass; no new bug)

## Checks

| Check | Result line | Evidence |
|---|---|---|
| 1. hash5 on clean 9c3ebf765 | `HASH5 PASS (5/5)`, 0 SCRIPT ERROR | RUN/evidence/s2/revb13-hash5.log |
| 2a. Saved on the movement-time stand tick (lift-landing drive, b242 fixture) | `TARGET H at=3 ... saved t3: stage=lift step_block13=3 reason='Waiting: a parked MB-12 Atlas blocks the way to the portal.' car_order=true gap=0.015`; trip keys at save `step_block13=3 (int)`; `TARGET H s2_typed=SAME trip_typed=SAME whole_typed=SAME -> SAME 600 ticks (end_typed=SAME)`; `STAND H at_save=true ticks live={ "stand": 30, "last_stand": 33, "other": 570 } loaded=<same> same=true least_gap_live=0.015` | RUN/evidence/s2/revb13-probe13-run.log |
| 2a'. Same on the portal floor (b241 fixture, Leviathan Hold right ahead, stopped with no order) | `TARGET J at=33 stand at t33: step_block13=33 reason='Waiting: a parked MB-10 Leviathan blocks the way to the portal.' route_retry=41 replan_at=41 car_order=false gap=0.015` -> `SAME 600 ticks (end_typed=SAME)`; `STAND J ... waiting 7 ... same=true erased=["t153", "t153"]` (the Leviathan had not left by +120, so both worlds took it off the floor as test b241 does) | same |
| 2b. Next tick | `TARGET I at=4 ... saved t4: step_block13=4 ...` -> `SAME 600 ticks (end_typed=SAME)`; STAND same=true, last_stand 34 | same |
| 2c. Blocked with the new `block_sig` | `TARGET E ... sig_size=13`, `SIG eq: live==loaded true live==fresh_live true loaded==fresh_loaded true`, types `[int,String,float,Vector2,Vector2,int,bool,[Vector2i,...],[Vector2i,...],[Vector2i,...],[],String,[int,String,Vector2,float]]` identical live/loaded/fresh, `SIG round trips == live: var_to_bytes true var_to_str true`, `SIG memo on loaded save: ... same_answer=true full_search_sig==saved true; hashes unchanged` -> `SIG OK`; `TARGET E ... -> SAME 600 ticks (end_typed=SAME)`; `MEMO E live={ "hit": 5, "miss": 1, "first_miss": 90 } loaded=<same> same=true` | same |
| 2d. Lift-landing drive held by a vehicle, 8 ticks into the wait | `TARGET K at=11 ... saved t11: stage=lift step_block13=11 ...` -> `SAME 600 ticks (end_typed=SAME)`; `STAND K ... { "stand": 30, "last_stand": 41, ...} same=true least_gap_live=0.015`. Also revb11's D (cabin, `lift_block13`) -> SAME 600 ticks | same |
| 2. Overall | `PROBE PASS mode=run (11 targets, 0 fail)` (A-G as revb12, all SAME 600 ticks, typed SAME at save and end); 0 SCRIPT ERROR; fuel/stock/count clean in every target. revb12's N1 is gone: at F the stop pose is now `pose_gap_ok=true` and the trip holds `step_block13=14`. | same |
| 2e. Old-form `block_sig` save (9ad8be10d) loaded at 9c3ebf765 | `SIG old form at save: size=12 types=[int,String,float,Vector2,Vector2,int,bool,int,int,int,int,[int,String,Vector2,float]]`, `SAVED old_sig at=36`; at the new build `OLDMEMO old_sig.sav loaded block_sig size=12 form=old(counts) retries=["t40:miss(size 12,old)", "t50:hit(size 13,new)", "t60:hit(size 13,new)", ... "t110:hit(size 13,new)"]`: one miss (one full search) on the first retry, the memo replaced by the new form, every later retry a hit; the atlas moved at +100 and `trip_ended_at=1327`, `resave_typed=SAME` | RUN/evidence/s2/revb13-oldsaves-save.log, revb13-oldsaves.log |
| 3. 3000-tick end hashes 9ad8be10d vs 9c3ebf765 (RUN/tmp/chk3/probe_tick.gd `--mode=hash`) | g12 EQUAL (3cfce4d7...), net13 EQUAL (fc8e7e78...), practice13 EQUAL (c92e530d...), practice13_s2_noorder EQUAL (f743eceb...), practice13_s2_flowA EQUAL (260dfbaf...); all five also equal to revb12's b2c873a54 values. No change to explain: in these runs no carrier is held by a blocked search and no movement-time stand happens (a stand would add `step_block13` to the trip and move the hash). | RUN/evidence/s2/revb13-endhash.log |
| 4. Old saves made at 9ad8be10d, loaded at 9c3ebf765, 1500 ticks | old_lane (t5), old_bay (t1075), old_link (t337, 250 fuel aboard), old_lift (t111, `lift_block13`, named lift text; revb12's harness fault fixed), old_sig (t36) and old_liftdrive (t2: b242 pose, the atlas set on Hold right ahead, saved before the step into it): every trip ended (t1183, t1150, t1183, t1356, t1327, t1334), `resave_typed=SAME`, OLDCHK stock/count/fuel/inf all `[]`; old_liftdrive `stand_ticks=100 least_gap=0.015` (the new movement check holds the old save's carrier, never a touch, until the atlas leaves at +100). `PROBE PASS mode=old (6 targets, 0 fail)`, 0 SCRIPT ERROR in the save and load runs. | RUN/evidence/s2/revb13-oldsaves.log |

Harness note: the OLD line's `trip0 phase=... stage=...` prints the trip dict after the run (the probe keeps a reference); the state at save is the
SAVED line.

## Code read

- `_block_sig`: `_sorted_cells` sorts the Vector2i keys (Variant order, x then y), so the same set gives the same list whatever the build order;
  `hall13` is the String Floor11._grid sets. Saved via var_to_bytes, types kept (2c). An old 12-item sig has ints at index 7, the new one an Array:
  type-strict `Array ==` can only miss, so an old save searches once and stores the new form (2e). Revb12's stale-hit note on cell counts is
  closed by this change.
- `_walk_clear`: G13 off (`sys_state` has no `network13`) or an order without `net13_trip` calls `_walk` unchanged; g12 and hash5 equal.
- `step_blocked` / `_note_step_block`: pure reads (`_still`, `_touches_ahead`) then an int tick and `_say` (one event when the text changes). It runs
  inside the movement pass in floor order, so it sees vehicles moved earlier in that pass: order-dependent but the same on every run and load.
  `step_block13` is never erased; it is compared only with `== w.tick`, so a stale value is inert. No `randi`/`randf`/`Time.`/`OS.` added.

## Findings

No new bug (BUGS.md last id B-242, re-checked right before writing).

## NOT VERIFIED

- Trip end after load for H, I, J, K within the 600 ticks (they were saved at t3-33 and a whole trip takes ~1300 ticks; all ended at `stage=final`
  with no reason). The old_liftdrive save, the same b242 situation, did end (t1334).
- J's Leviathan did not leave by its +30 move command; both worlds took it off the floor at +120. Whether a Leviathan can reach OUT_OF_WAY is not a
  determinism question and was not checked.
- The B-239..B-242 tests themselves were not run by me.
