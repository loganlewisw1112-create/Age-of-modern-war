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
