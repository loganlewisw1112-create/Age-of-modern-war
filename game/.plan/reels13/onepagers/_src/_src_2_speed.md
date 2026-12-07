<<<FILE M01_measure_first.md>>>
# M1. Measure first: a fresh speed baseline for today's game

**Idea in one line.** Measure how fast the simulation and the drawing really are on the current G12 build, on a quiet PC, and make that the test every later speed change must pass.

**Why.** We are guessing without it. The newest simulation numbers are from 2026-11-08 (2,000-unit fight: 15.95 ms per tick on G6, 26.67 ms on G7.1). Nothing has been measured on G8 to G12. On the drawing side, nothing has ever been measured above zoom 1.0 (the camera goes to 2.5x), with G12 hi-def art, or with 1,000+ units at sprite zoom. Both optimization reviews put this first, independently. Age of Empires' developers called it "metering is king". A busy PC has swung our own numbers from 60 to 177 ms, so quiet runs matter.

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

<<<FILE S02_exact_cuts.md>>>
# S2. Install the small exact speed-ups already designed

**Idea in one line.** Finish and install the handful of small optimizations designed on 2026-11-09 that never landed.

**Why.** A few percent faster big fights with no change in behaviour at all. Our own estimate is 0.8-1.7 ms of a 26.86 ms tick at 2k units (3-6%). That is an estimate, not a measurement, and past work landed at 45-75% of estimate.

**How in our game.**
- Eight small cuts in fog, blast, spread, morale, wounds, intel, squad AI and senses, listed in `docs/NATIVE_COMBAT71.md:302-315`.
- Each is "exact": same results, less work. Each lands only if the replay hash is unchanged.
- One of them (the fog cut) was already built and passed two hash checks, but its patched file is lost with the missing `.plan/perfsim71/` folder.

**Size.** One slice.

**Needs first.** M1, to measure the gain.

**Risks and unknowns.** Low risk. The gain may be smaller than estimated.

**Confidence.** Medium-high on direction, medium on size.

**You decide.** Nothing beyond approval.

<<<FILE S03_replay_hash_tools.md>>>
# S3. Replay check across two PCs, then a cheaper state hash

**Idea in one line.** Replay one recorded match on a second PC, and with the native core off, and compare every checkpoint. Then make the checkpoint cheap enough to use in big battles.

**Why.** G18 plans online play and asks whether to use lockstep or snapshots, saying not to assume perfect cross-machine lockstep "without evidence". This gets the evidence early. Today the full check is skipped above 3,000 units because it is too slow, so a problem in a big battle only shows at the very end. Proof: Age of Empires checksummed its world state; Gaffer On Games calls assuming identical floating-point across machines "incredibly naive".

**How in our game.**
- Stage 1 (read-only probe): every match is already recorded (`presentation/main.gd:279`). Play one back with checkpoint compare (`sim/replay12.gd:85-116`) on a second PC and with native off.
- Stage 2: the hash today serialises the whole world (`sim/world.gd:1164-1167`). Replace it with per-system or per-area hashes kept up to date. The new hash must provably cover everything.

**Size.** Stage 1 small. Stage 2 one slice. No speed gain in normal play.

**Needs first.** Nothing.

**Risks and unknowns.** A stage 2 hash that misses some state would hide bugs. The cost of today's hash at 3,000 units is unmeasured.

**Confidence.** High that stage 1 is useful; medium for stage 2.

**You decide.** Access to a second PC.

<<<FILE S04_sim_level_of_detail.md>>>
# S4. Cheaper simulation for far-away idle units

**Idea in one line.** Units far from any enemy, with nothing to do, update much less often; units on a long march just follow their known path.

**Why.** Distant armies would cost little, so big battles stay fast. Our own engineering notes name this as the only route past the small exact cuts. Factorio got 15% overall from a similar change to its robots.

**How in our game.**
- The tier system exists (`sim/systems/tiers.gd:35-49`), with the movement part switched off until a known bias is fixed. Fix that first, then switch it on and add a dormant tier.
- Hard rule kept: a unit near any enemy always gets full simulation, and nothing the player could see may change (`docs/CONTRACTS_G3b.md:10`).
- It does change exact outcomes, so new reference results are needed. It stays replay-safe because the tier state is saved.

**Size.** One slice to multi-slice.

**Needs first.** M1.

**Risks and unknowns.** Medium determinism risk. Gain is only estimated: maybe 15-35% of movement and supply cost in 10k march scenes; small in a 2k all-out fight where nearly every unit is near an enemy.

**Confidence.** Medium.

**You decide.** Approve new reference results. Whether 10k march scenes matter while the 10k target is parked.

<<<FILE S05_sleep_wake_scheduling.md>>>
# S5. Let idle units sleep, and spread out periodic work

**Idea in one line.** Systems that run on a timer (morale, supply, wounds, intel) skip units nothing has touched, and their work is spread across ticks instead of landing on the same tick.

**Why.** Smoother frames. Intel alone spikes about 7.3 ms every 10 ticks in our 2k profile. Factorio did this for its roboports, and our own combat code already skips idle units.

**How in our game.**
- Per-system "wake" flags set by events; a central timing table that staggers the periodic systems.
- Caution from our own records: several newer systems write every unit every tick by design, and the hooks needed to prove "nothing changed" were rejected before (`docs/NATIVE_COMBAT71.md:287-288, 306`). So this may apply to fewer systems than hoped.

**Size.** One slice per 2-3 systems.

**Needs first.** M1.

**Risks and unknowns.** A missed wake silently changes outcomes (check by comparing against "always run"). Changing timing needs new reference results. Gain is estimated: a few ms in 10k idle or march scenes, under 1 ms in a 2k fight.

**Confidence.** Medium-low.

**You decide.** Approve new reference results.

<<<FILE S06_cheaper_unit_data.md>>>
# S6. Cheaper reads of unit data

**Idea in one line.** First, skip re-reading unit fields that did not change this tick. Later, store the busiest fields in packed arrays the native code can read in bulk.

**Why.** Our own records say the cost is the number of field reads (about 150-250 ns each), and that "a cheaper prep needs fewer reads, not faster ones". A similar earlier step already removed most of an 11 ms cost at 10k units.

**How in our game.**
- Stage 1: "changed" flags on units, set where fields are written (`sim/hot_state.gd`). The same caution as S5 applies: the write hooks this needs were rejected before.
- Stage 2: packed arrays as the real store. Scoped earlier at about 90 places in 18 files, "realistic only as a multi-agent wave". A side benefit for G18: cheaper snapshots.

**Size.** Stage 1 one slice per system. Stage 2 multi-slice, near blue-sky.

**Needs first.** M1.

**Risks and unknowns.** A missed flag silently diverges. Gains are estimates only (stage 2 perhaps 10-20% at 10k as a ceiling), and only where native code reads in bulk.

**Confidence.** Low-medium.

**You decide.** Whether to fund a multi-agent wave for stage 2.

<<<FILE S07_path_budget.md>>>
# S7. Pathfinding budget by work, not by count

**Idea in one line.** Limit pathfinding each tick by how much searching is done, not by how many requests, and carry unfinished searches to the next tick.

**Why.** Fewer hitches when you give a big order in a huge battle. Age of Empires had the same spikes. At 10k units our path work was 7-16 ms per tick; at 2k it is only 0.34 ms.

**How in our game.**
- The budget lives in `sim/systems/movement.gd:179-180, 210` (40 new paths per tick today).
- Unfinished searches must be saved and hashed, as the queue already is.

**Size.** One slice. Changes outcomes, so new reference results.

**Needs first.** M1.

**Risks and unknowns.** Medium determinism risk. No gain at 2k.

**Confidence.** Medium.

**You decide.** Worth doing only if 10k-scale battles come back into scope.

<<<FILE S08_parallel_native.md>>>
# S8. Use more CPU cores inside the native core (blue-sky)

**Idea in one line.** Run read-only work (path searches, target finding) on several threads in the Rust core, and merge results in a fixed order so the outcome is identical.

**Why.** Larger battles on a multi-core PC. Proof: Beyond All Reason shipped multithreaded pathing this way. Factorio parallelised only independent reads, and had to leave out one part because it used a shared random generator.

**How in our game.**
- Rust only. Results must match the single-thread run hash for hash. No random numbers in threaded code.
- **This breaks a current hard rule: "no threads inside a tick"** (`docs/CONTRACTS_G3b.md:8-9`). The rule would need to change.
- Licence: the rayon threading library is MIT/Apache-2.0, fine for commercial use (a reading, not legal advice).

**Size.** Multi-slice. Blue-sky.

**Needs first.** M1 and S3 (to prove results match).

**Risks and unknowns.** High determinism risk. Your PC's processor (Ryzen 5 8640HS) has limited cores. Gain is estimated at 5-15% at 10k, less at 2k.

**Confidence.** Low-medium.

**You decide.** Whether to lift the "no threads inside a tick" rule.

<<<FILE R02_cut_draw_calls.md>>>
# R2. Find and cut wasted draw calls

**Idea in one line.** Find which layers cause our 930-1,850 draw calls per frame and remove the worst offenders.

**Why.** In our renderer (Godot 4.7 Compatibility), every polygon shape is its own draw call and also interrupts the fast sprite batch. This was confirmed in Godot's source. Our unit layer mixes polygon badges in between sprites (`presentation/view/entity_layer.gd:2211-2227`). The earlier research wrongly blamed the sprite loop itself; that loop is tiny.

**How in our game.**
- Count draw calls per layer by hiding one layer at a time.
- Then: draw badges as rectangles from the same texture page, or move them to their own layer on top. Check how often the texture page switches. Merge small effect shapes.
- No visible change allowed.

**Size.** Small to measure, one slice to fix.

**Needs first.** M1.

**Risks and unknowns.** Badges must stay on top of units. The gain is unknown; the ceiling is some part of the 6.26 ms the render thread used at the Last Protocol peak (2026-11-22, on a busy PC).

**Confidence.** Medium.

**You decide.** Nothing.

<<<FILE R03_redraw_on_change.md>>>
# R3. Only redraw layers when something changed

**Idea in one line.** Stop redrawing layers whose picture has not changed since the last sim tick or camera move.

**Why.** Redrawing layers cost 9.44 ms across 82 items at the Last Protocol peak (2026-11-22, busy PC, zoom 0.5). A slice on 2026-11-23 already did this at far zoom only. A similar fix cut terrain cost from 3.11 to 1.16 ms.

**How in our game.**
- Extend the existing far-zoom gating in `presentation/match_view.gd` to near zoom, only for layers that are provably identical between ticks.
- Then the terrain leftovers (about 1 ms in total).
- Animated or smoothed layers stay per-frame. Your "no visible trade" rule holds.

**Size.** Small per layer.

**Needs first.** M1.

**Risks and unknowns.** A wrongly gated layer would stutter. Gain is estimated at up to a few ms.

**Confidence.** Medium.

**You decide.** Nothing.

<<<FILE R04_loading_warmup.md>>>
# R4. Warm up art and shaders behind the loading screen

**Idea in one line.** While the match loads, load the hi-def sheets of every unit type in the match and draw every shader once, so nothing hitches when a unit first appears.

**Why.** Our renderer cannot precompile 2D shaders; it has to draw them once (Godot's documentation). Hi-def sheets load the first time a unit type is seen (`presentation/view/batch_art.gd:46`). Both cause a stutter mid-battle.

**How in our game.**
- At match load, walk the match's unit list, cache normal and hi-def sheets, and draw one off-screen frame of each shader.

**Size.** Small.

**Needs first.** Nothing (M1's per-frame log confirms the stutter is gone).

**Risks and unknowns.** Longer loading and more memory up front: a hi-def mech sheet is 52-117 MB uncompressed. The size of the stutter today is unmeasured.

**Confidence.** High that it is cheap; gain unmeasured.

**You decide.** Nothing.

<<<FILE R05_baked_ground_marks.md>>>
# R5. Craters and scorch marks that last the whole battle

**Idea in one line.** Bake craters and scorch marks into the terrain picture so they never have to be removed.

**Why.** Marks are drawn one by one today, with a cap (`presentation/view/decal_layer.gd:148-152`), so old ones vanish. Baking removes the cap and prepares for G16's lasting ruins. This is about the look of a scarred battlefield; the speed gain is small.

**How in our game.**
- Store marks as data per terrain chunk. The existing background chunk baker (`presentation/view/terrain_layer.gd`) paints them in, and repaints from the data when a chunk is reloaded.
- View only.

**Size.** One slice.

**Needs first.** Nothing. Pairs with D3 and D5 (rubble and crater cover): the same scars the player sees are the ones that matter.

**Risks and unknowns.** Marks on raised ground. Chunk repaint time unmeasured.

**Confidence.** Medium.

**You decide.** Nothing.

<<<FILE R06_instanced_effects.md>>>
# R6. Draw particles and debris in one go

**Idea in one line.** Draw effect particles and debris as one instanced batch instead of many separate shapes.

**Why.** Each effect shape is its own draw call in our renderer. One instanced batch is a single call. This matters more once D1 adds wall shards.

**How in our game.**
- Particles and debris in `presentation/view/fx12.gd` move to a Godot MultiMesh, with frame number and tint passed as per-instance data (confirmed to work in Godot 4.7 source, at half precision, which is enough for these).

**Size.** One slice.

**Needs first.** M1 and R2.

**Risks and unknowns.** Draw order against units. The gain is capped by today's effect cost, about 0.8-1.2 ms (2026-11-22 numbers).

**Confidence.** Medium.

**You decide.** Nothing.
