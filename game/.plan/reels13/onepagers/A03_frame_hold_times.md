# A3. Let each animation frame have its own length

**Idea in one line.** Give every frame its own display time, so a slow knee-buckle followed by a fast drop, or a pause at the top of a throw, shows in the game.

**Why.** Timing is the part of good motion that still reads at 18 pixels. Today every death frame shows for exactly 0.2 seconds (`presentation/view/motion.gd:39`) and walk cycles run at fixed speeds. That flattens any motion-capture or hand-tuned timing. No per-frame timing exists anywhere today.

**How in our game.**
- An optional table of seconds-per-frame in each unit's animation data.
- Step 1: deaths and hits only. View-only work.
- Step 2: walk, run, crawl, reload and throw. This also means updating the native drawing kernel's copy of the timing (`native/rts_core/src/swarm_draw.rs:903-935`), even though that kernel is switched off by default, so the two stay in step.

**Size.** Step 1 small. Step 2 one slice.

**Needs first.** Nothing. A1 benefits most.

**Risks and unknowns.** The cycle speeds are hard-coded in several places: walk 10, run 14 and crawl 3 frames per second in both the game's `Motion.inf_col` (`presentation/view/motion.gd:662-683`) and the native copy (`native/rts_core/src/swarm_draw.rs:903-938`), but run 16 and some g7 frames at 6 elsewhere in `motion.gd` (`:710, 723`). Which path draws which soldiers today must be settled by a code read before step 2.

**Confidence.** Medium-high.

**You decide.** Nothing.

