# S2 fix round 11: determinism and saves (b13cf54c4..f390fcd5f)

Reviewer: revb10 (Opus 5.5). I wrote none of this code. I stopped on a guard NUDGE (70% of cap), so checks 2a/2b (revb9's F:clear, F:gap,
F:stop, H:*), 3 and 4 are NOT VERIFIED.
Clean copies: `git archive <commit> game | tar -x` of f390fcd5f, bc93ce1f2 and b13cf54c4 into my scratchpad (no spaces), with the repo's
`game/.godot/*.cfg` (extension_list, global_script_class_cache) and `uid_cache.bin` copied in. `git diff --quiet bc93ce1f2 f390fcd5f -- bin` ->
BIN_UNCHANGED; rts_core.dll is byte-equal to the worktree's in all three copies (`DLL_EQ new|old|mid`). Probe: RUN/tmp/revb10/probe10.gd
(probe9 plus targets T:back, L:held, E:off and save targets old_trip, old_back, old_back0). APPDATA=RUN/tmp/revb10/appdata. Scratch copies deleted.

## Verdict: ACCEPT WITH NOT VERIFIED (nothing failed; checks 2 (revb9 2c/2d), 3 and 4 were not run)

## Checks

| Check | Result line | Evidence |
|---|---|---|
| Scope | Range = b83f77663 (trips13, practice13, understrike_floor11 + tests) and f390fcd5f (trips13, stock13, fullfloor13 + tests). | `git diff --stat`, this session |
| 1. hash5 on clean f390fcd5f | `HASH5 PASS (5/5)` (seeds 1-5 MATCH) | RUN/evidence/s2/revb10-hash5.log |
| 2c. Turn-back mid-unload (B-229), saved 5 ticks into the work stage (fixture test_portal_load13 `_job`, cave-in at t332) | `TARGET T:back at=588 ... s2_typed=SAME orders_typed=SAME whole_typed=SAME -> SAME 600 ticks (end_typed=SAME ...)`; `CHECKS T:back stock_check w=[] l=[] count_check w=[] l=[] fuel w=[] l=[] fuel0=300 fuel_end_w=300 fuel_end_l=300 end_trip=ended` (fuel whole on every tick in both worlds) | RUN/evidence/s2/revb10-probe10-run.log |
| 2d. Carrier held at the lift landing (B-219/A58): one atlas parked (injected) over the landing spots of the carrier's destination, `lift_landing == INF`; saved while `lift_held` holds the cabin (ticks 0); both worlds remove the atlas at +150 | `TARGET L:held at=106 ... whole_typed=SAME -> SAME 600 ticks (end_typed=SAME ...)`; `CHECKS L:held ... held_ticks=150 first_unheld=257 ... trip=final` (held exactly until release, then went on, equal hashes every tick) | same |
| 2e. Full floor with enabled=false (B-232): practice storage floor made full13 (as test_fullfloor13 does), enabled=false at t100, saved t150; both worlds send `network13_floor_switch on` at +100 | `TARGET E:off at=150 ... whole_typed=SAME -> SAME 600 ticks (end_typed=SAME ...)`; `CHECKS E:off ... switch_preview='' end_room={ "id": 73, "type": "storage", "remaining_ticks": 0, &"full13": "storage" }` (switch accepted, `enabled` erased) | same |
| 2a/2b (revb9 2c: F:clear, F:gap, F:stop; revb9 2d: H:t7, H:t7ans, H:fly, H:cruise) | **NOT VERIFIED** (guard nudge) | - |
| 3. Old saves (bc93ce1f2, b13cf54c4) loaded at f390fcd5f, 1500 ticks | **NOT VERIFIED** (not run) | - |
| 4. 3000-tick end hashes bc93ce1f2 vs f390fcd5f | **NOT VERIFIED** (not run). g12 equality is covered in part by HASH5 PASS (G13 off, 5 seeds). | - |
| 5. G12 unchanged | HASH5 PASS above, plus code read below. | |
| 6. Code read | See below. | |

## Code read (checks 5 and 6)

- Floor11 `_tick_transfer`: both new branches are behind `net13 := w.sys_state.has("network13")`; with G13 off the cabin path and
  `unit.ufp = _landing(unit, "lift")` are the G12 lines. `Stock13.floor_off(room)` is false unless `room.has("full13")`, which only G13 sets; on
  a G12 room it equals the old `bool(room.get("off13", false))` (off13 is only ever set on full floors after validate). G12 unchanged by code.
- `lift_held` / `lift_landing` hold no cache: each tick they recompute from the floor's vehicles (sorted list order, fixed 6 spot order by
  unit id) and the transfer (`ticks` int, saved). So a held cabin re-derives the same decision after load (2d shows it).
- New saved state: `trip.route_retry` (int tick), `trip.exit13` (an order dict of the same shape as `uorder`, already saved), the order's
  `path` (Vector2 points, as B-070 orders already store) and `phase`. Nothing new is cached outside sys_state/entities.
- `eye_ticks`, `_hull_room`, `_box_gap`, `_clear_way` use float Vector2/angle math the same way as the existing `_room` / B-070 search:
  pure, fixed node order, ties by index, no random, no clock, no OS. `eye_ticks` is recomputed from saved state (ufp, ufacing, uorder,
  trip.stage/turn_until/step), returns an int, and its result is stored only as int ticks. No float is added to the save beyond positions.
- `_turn_back_step` (B-229): integer progress (`*1000/span`), keys in `_sorted` order, cargo and `Stock13.put` in the same tick; k.at, k.until,
  k.moved are saved ints. An old save already past `_goods_home` (cargo empty) gives `give <= 0`, so no double count (code read; check 3 not run).
- practice13 `_enter_in` now uses `eye_ticks` (int) and `walk := walk_in` (orch ruling practice13.let_through): int only.

## Findings

No new bug logged (BUGS.md last id B-234). Notes, not bugs:
- In `_tick_transfer`, `lift_held` is checked once against the floor before any rider is set down; `lift_landing` is then called per rider
  after earlier riders were appended. A rider with an empty `uorder` that lands first could in theory cover a carrier's remaining spots,
  giving `ufp = Vector2.INF` (and an INF in the save). Riders normally keep their move order (not "still"), so I could not show it; code read only.
- Expected hash changes for check 4 (not measured): practice13_s2 through B-219 (carrier routes by hulls, `eye_ticks`), the let-through walk
  line and B-229; net13-only and practice13 without trips should be equal.

## NOT VERIFIED and how to rerun

Rebuild the three clean copies as above and copy probe10.gd into each `game/` (run with `-s res://probe10.gd`), one Godot at a time:
1. f390fcd5f copy: `--mode=run --only=F:clear,F:gap,F:stop,H:t7,H:t7ans,H:fly,H:cruise`.
2. bc93ce1f2 and b13cf54c4 copies: `--mode=save --dir=<abs path, no spaces>` (writes old_wait, old_clear, old_trip, old_back, old_back0 and
   prints the 3000-tick end hashes for g12, net13, practice13, practice13_s2_noorder and practice13_s2_flowA).
3. f390fcd5f copy: `--mode=old --file=<dir>/old_wait.sav,<dir>/old_clear.sav,<dir>/old_trip.sav,<dir>/old_back.sav,<dir>/old_back0.sav`
   (prints OLDCHK with Stock13.check, count_check and the fixture fuel total), and `--mode=hash`.
