# M1. Measure first: a fresh speed baseline for today's game

**Idea in one line.** Measure how fast the simulation and the drawing really are on the current G12 build, on a quiet PC, and make that the test every later speed change must pass.

**Why.** We are guessing without it. The newest simulation numbers are from 2026-11-08 (2,000-unit fight: 15.95 ms per tick on G6, 26.67 ms on G7.1). Nothing has been measured on G8 to G12. On the drawing side, nothing has ever been measured above zoom 1.0 (the camera goes to 2.5x), with G12 hi-def art, or with 1,000+ units at sprite zoom. Both optimization reviews put this first, independently. Age of Empires' developers called it "metering is king". A busy PC has spoiled our numbers before: the 2k fight ran at 60-91 ms per tick while another job was running, against 26.67 ms on a quiet PC, so quiet runs matter.

**How in our game.**
- Simulation: rerun the 2k fight, and 10k march and fight, with the existing tools (`tools/perf71_prof.gd`, `tools/scale_bench.gd`, `tests/test_perfsim71.gd`). Add work counters per system (units touched, path nodes) that do not depend on PC load. Count how often the native morale and fog code falls back to the slow path.
- Drawing: run `tools/swarmnat71_frame.gd` and the frame log (`presentation/match_view.gd:716`) for 2k units at zoom 1.0, 1.5 and 2.5, the Last Protocol peak at zoom 0.6 and 1.0, a hi-def G12 army, and 10k at close zoom. Add per-frame timing (typical, 95th and 99th percentile) and a texture-memory reading.
- The gate for later work: same replay hash, and better numbers from alternating before/after pairs.
- Reads only. It changes nothing in the game.

**Size.** Small to one slice.

**Needs first.** Nothing. Every other speed idea (S2-S8, R2-R6, A9, A12) depends on it, and it gives the tool to cost D1 and D3.

**Risks and unknowns.** Other programs running spoil the numbers. Some older measuring scripts (`.plan/perfsim71/`) are missing from this tree and must be found or rewritten.

**Confidence.** High.

**You decide.** Which scenes are the standing benchmark. Whether 10k scenes are still worth timing, since you parked the 10k target on 2026-10-25. Keep the PC quiet during runs.

