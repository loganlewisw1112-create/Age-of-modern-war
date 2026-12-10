# aiair12: the computer uses the QRF VTOL and the Medevac Hook

Owner 2026-12-09: "fix everything left in the still not done list". This lane closes two sentences of that list:
"The computer player does not use the VTOL as a carrier" (QRF VTOL bullet) and "The computer player does not book
lifts" (Medevac Hook bullet). Everything here works only with the match option `tactical_ai` on. A match without it
is unchanged (the five hashes below).

## What changed

New file `sim/ai/air12_ai.gd` (it finds its defs from content flags: the fast-rope carrier, the medevac
helicopter, the buildings that make them and what those require), called by `sim/ai/ai_controller.gd` (three added lines). Small edit in
`sim/ai/ai_util.gd` (`_bank_ok` and a helper `_keeps`).

1. **It buys them.** A computer Human A side at stage 10 with a Motor Pool builds a Counter-Ghost Garage, then an
   Insert VTOL Pad, then trains one QRF VTOL. Where it has a Last Protocol hospital it also builds a Medevac
   Helipad and trains one Medevac Hook. It pays the normal price through the normal build and queue orders.
   While it waits for the next step it saves up: other purchases wait until it can pay for that step plus 100
   credits (`st.air12_hold`, read by `_bank_ok`). It does not save while defending its base or with an army under
   4 pop. It never holds back a gatherer (any gatherer, not only a missing one) or what the normal bank already
   lets through (`bank_exempt`: power, research, comms, refinery, stage and HQ purchases, the first catalog unit).
   Since the review round it saves only 60 s out of every 120 s (`HOLD_SECS`, `REST_SECS`, `st.air12_hs`), so the
   army still grows while it saves.
2. **The VTOL carries a squad.** While the side's wave is on its way (forming up, going round a flank or
   striking), the VTOL lands next to up to six soldiers near it (idle ones, or wave soldiers still near home),
   loads them with the player's `load` order, flies to the wave's flank point (once the wave strikes: a point 15
   tiles from the target on the wave's side) and gives the player's `unload` order there. The VTOL is a fast-rope
   craft, so the sim holds it in the hover and the men come down the ropes one by one. Then the men who were
   aboard at take-off attack-move on the target and the VTOL flies back to its pad. (Before the review round every
   man picked got that order, also those who never boarded and were still at home: they walked alone across the
   map. Fixed: the job keeps the ids aboard at take-off, `j.ab`.) No other AI module orders the VTOL or the Hook any more.
3. **It books lifts.** Where the side has a hospital, every think it books up to three of its soldiers who are
   under half health (or wounded) and not yet in care, with the player's `hosp_medevac` order. The hospital then
   sends the nearest free Medevac Hook or fleet helicopter, as for a player.

## Why it never happened before

- No AI module built anything from the Counter-Ghost list, so the computer never had a VTOL or a Hook.
- A normal match starts at stage 8 and the computer stays there (seed 1, 30,000 ticks: still stage 8). The
  Counter-Ghost buildings need stage 10. So the VTOL can only appear in a match that starts at stage 10 (the
  skirmish setup offers a start stage per side) or in Last Protocol (stage 10).
- `hosp_medevac` only works in Last Protocol, where the hospital is. Elsewhere the Hook has no medical job, for a
  player too.

## Measured (computer against computer, `tactical_ai` on)

Before this lane: no computer side ever built a VTOL or a Hook, flew a lift or booked a medevac (no code did it).

Last Protocol, the defender (Human A) on computer, seed 5, 11,000 ticks (9 min 10 s of game):

| what | count |
|---|---|
| Garage / VTOL pad / VTOL queued | tick 601 / 1551 / 1851 |
| Medevac Helipad and Hook | built (1 Hook) |
| VTOL lifts | 1 (5 men picked, 3 boarded) |
| men fast-roped down | 3, at tick 7921, 15 tiles off the target; they then attack-moved on it |
| medevac bookings | 244 (1 flown by the Hook, the rest by the base's two fleet helicopters, which are nearer) |
| VTOL at the end | lost: by tick 11,000 the side has no VTOL and is saving for a new one |

The tables here were measured before the review round (hold cap, `bank_exempt`, boarded-only orders). They were
not measured again (owner 2026-12-10: finish, no extra probes).

Skirmish, river_crossing_s, both sides start at stage 10, Human A (computer) v Human B (computer), 30,000 ticks:

| seed | VTOLs built | lifts | men roped | note |
|---|---|---|---|---|
| 1 | 1 | 0 | 0 | the VTOL was shot at its pad while the base was attacked, before a wave left |
| 2 | 2 | 1 | 3 | first VTOL lost; one lift aborted (no wave by the time they boarded) |
| 3 | 1 | 0 | 0 | |
| 4 | 1 | 0 | 0 | |
| 5 | 1 | 1 | 3 | |
| 6 | 0 | 0 | 0 | queued, never finished |
| all | 6 | 2 | 6 | |

The VTOL comes late in a skirmish (queued at tick 9,681 to 11,781 in seeds 1-3): Human A earns few credits and the
army spends them. Normal matches start at stage 8 and never reach stage 10, so there the computer has no VTOL.
No medevac in a skirmish: there is no hospital outside Last Protocol.

## Checks

- Review round, after the last change: `bash tests/run.sh --only=test_aiair12,test_ai,test_tactical12,
  test_ai12_strike,test_ai12x,test_aiwave12,test_ai_air_naval,test_hooksim12,test_vtolsim12`: RESULT pass=94
  fail=0 files=9 (test_aiair12: 13 tests).
- Earlier: `bash tests/run.sh --only=test_aiair12,test_ai`: RESULT pass=26 fail=0 files=2 (test_aiair12: 8 tests).
- Wider set before the last change (`test_aiair12,test_ai,test_tactical12,test_ai12_strike,test_ai12x,test_aiwave12,
  test_ai_air_naval,test_hooksim12,test_vtolsim12`): RESULT pass=86 fail=1 files=9. The one failure was
  `test_ai::test_g3_no_hardcoded_defs` (this module named the defs). Fixed: the module now finds them from content
  flags (`air12_ai.gd defs()`), and both files pass above.
- Before the review round no test ran the real controller path: with both `Air12` lines taken out of
  `ai_controller.gd` all 8 tests still passed. Review round: 5 new tests (13 in all). Two run a computer side
  (ai on, stage 10) through `ai_controller.think`: it sends the garage build order, and it runs the VTOL turn
  (and no other module orders the VTOL). The others: the hold lets `bank_exempt` purchases through, the hold
  rests after 60 s, only the men aboard attack after the drop. Checked by reverting: with the two controller
  lines, the `bank_exempt` clause, the rest cycle and `j.ab` taken out, `--only=test_aiair12` gives
  RESULT pass=8 fail=5 (exactly the 5 new tests fail).
- Save and load (review round): saving at tick 5,000 or 15,000, or at any tick at stage 8, gives the same final
  hash. Saving during a lift does not: river_crossing_s seed 5, stage 10, save at tick 19,790 (riders in the
  VTOL): the 30,000-tick hash is `2c20439f8d0f` instead of `6421fc477884`. Cause (checked,
  `.plan/s12/tmp/aiair12r/probe_sq.gd`): `Transport._reinsert` tells the squad index to rebuild only when
  `sys_state.squad_ai` exists, and in this match it does not. The live match keeps rider 184 in his squad's
  index (`[182, 183, 184, 185]`), the loaded one rebuilt the index while he was in the VTOL and left him out
  (`[182, 183, 185]`). First difference at tick 20,098: his `f7_tech` and `gait`. This is in `transport.gd` /
  `squad_ai.gd`, not this lane, and any transport can hit it (a player's APC too). Posted as a `need` with the
  smallest change (erase `w.cache.sq61` in `_reinsert`).
- Five options-off hashes (`runs_c.gd --cfgs=base`, seeds 1-3, and seeds 4-5 Human B v Machine, 14000 ticks):
  `6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37` (all match; run again after the review
  round's last code change, all match).
- Measuring tool: `.plan/s12/tmp/aiair12b/meas.gd` (`--mode=skirm --stage=10` or `--mode=lp`).

## Still not right

- Lifts are rare: 2 in six 30,000-tick skirmishes, 1 in an 11,000-tick Last Protocol match. The VTOL flies only
  while a wave is on its way, and waves are few. It does not fly to special-operations mission targets.
- Only 3 men rode in each lift, though up to 6 were picked: the others did not reach the craft in time. Likely
  cause (about half sure, not traced): the riders stay in the wave's group, and strike12 keeps re-ordering the
  wave with attack_move. Not fixed (owner: skip nits that are not one-line). The VTOL leaves after 45 s with
  whoever is aboard.
- The VTOL waits at its pad and does nothing to save itself when the base is attacked (lost in at least 2 of 6
  skirmishes, and in the Last Protocol run).
- Saving for the VTOL cost a lot before the review round, not "a little" as this doc said. Review measurement
  (stage-10 tactical skirmish, seeds 1-3, 14,000 ticks): Human A held purchases for 7,100 / 7,700 / 7,100 ticks,
  launched 1 / 1 / 1 waves (2 / 3 / 2 without this module) and had pop 24 / 20 / 18 (26 / 32 / 25). The hold now
  lets `bank_exempt` purchases through and rests half the time; the new wave counts were not measured.
- Save and load during a lift gives a different match (see Checks). Not this lane's code; waiting on the `need`.
- Medevac bookings go to the nearest free helicopter, so in Last Protocol the two fleet helicopters fly almost all
  of them (Hook: 1 of 244). It books any soldier under half health, also in the middle of a fight.
- Not watched in a real game window.

## Correction after the fix round (2026-12-10)

- The rest period is off again (`REST_SECS` is 0). With a 60 s rest, and with a 20 s rest, the side spent what it
  had saved and never built the garage: 0 built in 6 of 6 stage-10 skirmishes (seeds 1 to 6, 30,000 ticks) and in
  3 of 3. Every line above that says the hold rests is out of date. The `bank_exempt` change stays.
- With no rest, three 30,000-tick skirmishes (seeds 1, 2, 5) gave 0, 2 and 0 lifts; seed 2 roped 4 men down. In
  seed 5 the garage was built but the VTOL was never queued; in seed 1 both buildings stood and no VTOL was queued.
- Save and load during a lift is fixed in `sim/systems/transport.gd` (`_reinsert` drops the squad index when there
  is no `squad_ai` state to bump). Seed 2: saves at tick 18030 (loading) and 18070 (flying), loaded and run to
  30,000, end on the same hash as the unbroken match (c70b249e43e3). Test: `tests/test_carrier_save12.gd`.
