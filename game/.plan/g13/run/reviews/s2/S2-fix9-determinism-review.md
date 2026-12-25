# S2 fix round 9: determinism and saves (bc93ce1f2..b13cf54c4)

Reviewer: revb9 (Opus 5.5). I wrote none of this code. I stopped early on a guard NUDGE (72% of budget), so several checks are NOT VERIFIED.
Clean copies: `git archive` of HEAD (b13cf54c4) and of bc93ce1f2 in my scratchpad (paths with no spaces), with `.godot/*.cfg` and
`uid_cache.bin` copied in. bin/ did not change in the range (`git diff --quiet bc93ce1f2 HEAD -- game/bin` -> BIN_UNCHANGED), and
rts_core.dll is byte-equal to the worktree's in both copies (`DLL_EQ r9head`, `DLL_EQ r9old`). Probe: RUN/tmp/revb9/probe9.gd (built on
revb8's probe8). APPDATA=RUN/tmp/revb9/appdata. Both scratch copies are deleted.

## Verdict: ACCEPT WITH NOT VERIFIED (nothing failed; checks 2c, 2d, 3 and 4 were not run)

## Checks

| Check | Result line | Evidence |
|---|---|---|
| Scope | Only d7a14b55a (practice13.gd) and 1a813dbac (freight13.gd, practice13.gd) touch game/sim (per-commit `git diff-tree` filtered on game/sim). f7537bb7e, f4ea85f43, b6a013131 and b13cf54c4 touch no sim file. Their presentation diffs only read sim state: `.get`, `has`, `clear_percent` and `Freight13.broken_link_id`, which is a pure read. The one command-shaped line builds a HUD button's `cmd` dict. | command output, this session |
| 1. hash5 on the HEAD copy | `HASH5 PASS (5/5)`, e.g. `seed 1 expected 6ee9c0407535 got 6ee9c0407535 MATCH` | RUN/evidence/s2/revb9-hash5.log |
| 2a. F:wait: flow A's freight order waits on "No open link", nobody clearing, no plan_clear | `TARGET F:wait at=1118 ... link_state=blocked clear=- ... s2_typed=SAME orders_typed=SAME whole_typed=SAME -> SAME 600 ticks (end_typed=SAME plan_events_same=true n_plan=0 ...)` | RUN/evidence/s2/revb9-live-vs-load.log |
| 2b. F:pre: saved on the tick the real `network13_reopen_link` set link.clear, before the order replanned | `TARGET F:pre at=1119 ... clear={ "ticks": 399 } ... -> SAME 600 ticks (end_typed=SAME plan_events_same=true n_plan=2 flips_live=[1218, 1518] flips_loaded=[1218, 1518] ...)`. After the load, plan_clear was set at t=1218, with an OrderPlan event carrying the same "No open link" words. It was erased at t=1518 when the link opened (an event with text ""). Both happened on the same ticks in the live and loaded worlds, the hashes were equal on every tick, and the whole to_dict was typed equal at the end. `PROBE PASS mode=run (2 targets, 0 fail)` | revb9-live-vs-load.log |
| 2c. Saved with plan_clear = true (F:clear), and with clearing stopped without the link opening (F:gap and F:stop, through Links13.damage collapsing the blocked link) | **NOT VERIFIED.** The targets are written in probe9 but were not run. | - |
| 2d. A building hit recorded in hit_by, from a turret (H:t7, H:t7ans) and from a cruise battery (H:fly, H:cruise) | **NOT VERIFIED.** The targets are written in probe9 but were not run. | - |
| 3. A bc93ce1f2 save with a waiting order, loaded at HEAD and played 1500 ticks | **NOT VERIFIED** (not run) | - |
| 4. 3000-tick end hashes, bc93ce1f2 against HEAD | **NOT VERIFIED** (not run). From reading the code I expect g12, net13 and practice13 (no raid) to be equal. Freight13 orders exist only when the network is on and an order has been placed, and the `_may_shoot` change acts only on a shielded entity that is in hit_by, which needs a raid. The practice13_s2 values may change under B-226, because an unarmed building recorded in hit_by is now answered. | - |

## Code read (check 5)

- `broken_link_id` loops `_sorted(net.links)` (keys sorted). It returns the exact-pair id, or else the lowest-id link that touches either
  bunker, and holds only ints. It is a pure read. `_broken_link` says the same words as before.
- `_clearing_needed` uses only a String prefix, `typeof`, `has` and int compares. It reads no float, random, clock or OS.
- `_plan` still runs from `Freight13.tick` in sorted order-id order on the staggered ORDER_TICKS. The new OrderPlan event fires only when the
  text or the clearing bool changes, with the same int and String payload.
- `plan_clear` is stored only as `true` and is erased otherwise, so an old save with no key reads as false. `_apply_keep` carries it over.
- practice13 `_may_shoot` no longer checks a weapon. It answers any shielded entity in `hits` within RAID_ANSWER_TICKS, and it is a pure
  read. `_hits` is unchanged: sorted keys and int ticks.
- `_armed_building` is never called in sim, only from tests/test_practice13s2.gd. It is a pure read of Combat.stats and the
  Turrets7, Turrets71, Ciws7 and Content lookups.
- The sim diff adds no loop over an unsorted Dictionary, no stored float, no world random and no clock.

## Findings

No new bug (B-232 is the last id). One behaviour note, not a bug: at HEAD, a raid party answers an unarmed building recorded in
hit_by (B-226 by design). revb8's B:hit result (`"attack": 10, "dropped": 10`) is therefore no longer expected at HEAD.

## NOT VERIFIED and how to rerun

Checks 2c, 2d, 3 and 4 were stopped by the budget guard. Rebuild the clean copies, then:
1. In the HEAD copy: `probe9.gd --mode=run --only=F:clear,F:gap,F:stop,H:t7,H:t7ans,H:fly,H:cruise`.
2. In the bc93ce1f2 copy: `--mode=save --dir=<path with no spaces>`. This also prints the end hashes.
3. In the HEAD copy: `--mode=old --file=<dir>/old_wait.sav,<dir>/old_clear.sav`, and `--mode=hash`.

The H targets have not been exercised, so they may need tuning, for example if the spawn cell is blocked.
