# S2-chk4: save/load targets left NOT VERIFIED by revb9 / revb10 (chk4, Sonnet 5.5)

Build: clean `git archive f390fcd5f game` in a scratch folder with no spaces (`.godot/*.cfg` and `uid_cache.bin` copied in; `rts_core.dll` byte-equal to the worktree, `DLL_EQ`).
Probe: RUN/tmp/chk4/probe10.gd (revb10's file, unchanged). One Godot at a time, APPDATA=RUN/tmp/chk4/appdata.
Command: `probe10.gd --mode=run --only=F:clear,F:gap,F:stop,H:t7,H:t7ans,H:fly,H:cruise`. Log: RUN/evidence/s2/chk4-probe.log (written once). Result line: `PROBE FAIL mode=run (7 targets, 2 fail)`; the 2 fails are the two NOT REACHED targets, not a mismatch.

| Target | Result | Evidence |
|---|---|---|
| F:clear (saved at t1418, order has plan_clear=true, link blocked, clear ticks 300) | `s2_typed=SAME orders_typed=SAME whole_typed=SAME -> SAME 600 ticks (end_typed=SAME plan_events_same=true n_plan=1 flips_live=[1718] flips_loaded=[1718]`; CHECKS stock/count/fuel all `[]` | chk4-probe.log |
| F:gap (t1419, link collapsed by Links13.damage, clearing stopped, order still plan_clear=true) | `s2_typed=SAME orders_typed=SAME whole_typed=SAME -> SAME 600 ticks (end_typed=SAME plan_events_same=true n_plan=1 flips_live=[1518] flips_loaded=[1518]` | same |
| F:stop (t1518, plan_clear erased after the stop, link still collapsed) | `... whole_typed=SAME -> SAME 600 ticks (end_typed=SAME plan_events_same=true n_plan=0` | same |
| H:fly (t75, cruise shot launched 2 ticks ago, in flight) | `whole_typed=SAME -> SAME 600 ticks (end_typed=SAME ... end_hit_by={ 90: 78 })` | same |
| H:cruise (t79, battery 90 recorded in hit_by `{ 90: 78 }`, loaded copy equal) | `whole_typed=SAME -> SAME 600 ticks (end_typed=SAME plan_events_same=true ...)` | same |
| H:t7 | **NOT REACHED** (9000-tick limit hit; then the probe indexed a removed scout, SCRIPT ERROR at probe10.gd:195). **NOT VERIFIED.** | same; RUN/tmp/chk4/dbg.log |
| H:t7ans | **NOT REACHED**, same cause. **NOT VERIFIED.** | same |

## Why H:t7 and H:t7ans were not reached (diagnosis from a debug copy, not a fix)
- The setup spawns the nest (`a_t7_hmg_nest`, owner 0) 3 tiles from scout 86 and pins only scout 86 in place. The nest is built, powered, in range (dist 3.3, range 9), visible, `can_engage=true`, and it does fire (its `ready` tick advances at 104, 109, 121, 126, 137).
- But in the debug run the nest's fire landed on the other scouts: at t100 scouts 87 and 89 had lost hp with `last_attacker=31`, and 89 was gone by t105; scout 86 (the pinned one) kept hp 110, no `last_attacker`. In this run `hit_by` never held the nest, and the party leaves from t79 (`late: 79`), so the scouts are gone by about t141 and the probe's `_on_place` then fails on the removed scout 86.
- So the state "the nest's hit on a scout is recorded in hit_by" did not occur in this probe's flow; I did not find out why `last_attacker` is 31 and not the nest (id 90). That is the open question. I did not change the probe's comparison and did not rerun with a changed setup (budget nudge). A setup that pins every scout in `s2.all` (and keeps the raid from leaving) is the likely next try; unverified.
- The cruise-battery targets work in the same flow because the strike names the scout and the battery as shooter directly.

## NOT VERIFIED
- H:t7, H:t7ans (NOT REACHED, above). Rerun from a clean f390fcd5f copy after changing only the setup: `probe10.gd --mode=run --only=H:t7,H:t7ans`.
- Revb10 checks 3 and 4 (old saves loaded at f390fcd5f; 3000-tick end hashes) are outside this task and were not run.

## Notes
- Slip: I started a bare `python3 -` reading stdin once by mistake (a heredoc error); it did nothing and I stopped that process by its id (13188). Godot processes of other agents were not touched.
- The extra debug prints were only in my scratch copy; RUN/tmp/chk4/probe10.gd is the unmodified original. The scratch copy is deleted.
