# DECISIONS (G7.1 onward)

One line per non-obvious choice: decision, reason, rejected alternative. Owner words quoted where the owner decided.
Evidence lives on the board `.plan/board_g71.jsonl` (seq numbers below) and in `docs/NATIVE_COMBAT71.md`.

| Date | Decision | Reason | Rejected |
|---|---|---|---|
| 2026-11-04 | Sim gate unchanged (2k sim ms/tick <= G6); native combat port (board seq 210) | Owner | Restating the gate |
| 2026-11-05 | "Full native combat port" (seq 358) | Owner, after prefilter ports saved ~0.03 ms | Per-unit-of-work gate; accept cost; approximations |
| 2026-11-08 | "Yes, keep going" through phase 2 measurement (seq 461) | Owner, after phase 1 saved ~0 | Stop and rethink |
| 2026-11-08 | "Yes, start phase 3" (seq 562) | Owner, after phase 2 saved 1.5 of 2.0 ms (1.85x G6) | Pause the port |
| 2026-11-08 | CR 467 minimap incoming markers reassigned to PERFDRAW71 (seq 470) | CONTROL71 finished; 10k draw calls 242 vs G7 132 | Leave the 10k regression |
| 2026-11-08 | LP peak: "Cache now, native later" (seq 599) | Owner; LP peak p10 22 vs gate 60 | Native only; cache only; lower the bar |
| 2026-11-09 | Frame-record cache (PD71_RC) OFF by default, code kept (seq 698) | rc8: 2 diffs in 3000 frames at 2k, no measured fps gain anywhere | Ship it on |
| 2026-11-09 | "Probe other systems first" (seq 699); combat port paused after phase 3a | Owner; phase 3a landed at ~50% of estimate, G7.1 1.67x G6, gate projection out of sight | Keep porting combat; new bar; approximations |
| 2026-11-09 | "New bar, move on": E2 sim gate amended to final build <= 1.7x G6 on 2k, later waves add ~0 (G71_SCOPE.md Pre-start decisions); native combat port stopped after phase 3a; start wave 2 | Owner, after the phase-6 probe (seq 743): non-combat gap is mostly new features, exact cuts ~1-2 ms | Keep G6 bar; finish combat port; approximations. Form chosen: ratio (measurable) over "per unit of work" |
| 2026-11-09 | LP-peak native machine-drawing builder unblocked (native/ free now the port stopped) | Owner's "native later" waited only on the combat port | Leave LP peak at 22 fps |
| 2026-11-08 | G7.1 stays on agent-board v1 | v2 README: never switch a run in flight; RTS switches at the next slice | Switch mid-run |
| 2026-11-09 | Wave 2 roster: DAMAGE71, FIRES71, ARMY71, BASTION71 now; CNOPS71 after RAMP71 (.plan/orch71/wave2_roster.md) | Max 6 live with SWARMNAT71 + RAMP71 | One agent per scope part (too many) |
| 2026-11-09 | Wave 2 features are Last Protocol only (roster 5A Q1) | Frozen GOAL Out-of-scope: "skirmish changes beyond what A1-A5 touch" | Every mode (ROADMAP G9/G12 carry those) |
| 2026-11-09 | PROVISIONAL: J10 gas from CN gas munitions + facility vents at breach lockdown; minimal deterministic wind now, I3 extends it (5A Q7) | Scope says what gas does, not its source | Gas as a radial fire mission only |
| 2026-11-09 | PROVISIONAL: 70 s gate = Done-when 8 team airlock cycle; ward-kept soldiers excluded and reported; 8-APC exit measured, not gated (5A Q8) | Done-when 8 wording is the frozen check | Gate the 8-APC exit |
| 2026-11-09 | Callouts text now, voiced in the wave-5 sound pass (5A Q13) | Sound pass is wave 5 (H10/E1) | Voice every line now |
| 2026-11-09 | Wave-2 agents add only new files until wave 1 is committed | Keeps the wave-1 commit clean | Pause wave 2 until the commit |
| 2026-11-09 | "Bar >=30 fps, build native": LP-peak fps gate amended to p10 >= 30 and >= 2x G7 (2k/10k/LP pan/zoom-out stay >= 60) (G71_SCOPE.md) | Owner, after swarmnat71.split: frame stays ~23 ms even with free unit drawing; native best case ~33-36 | Keep 60 + whole-frame push; beat G7 only; defer to wave 6 |
