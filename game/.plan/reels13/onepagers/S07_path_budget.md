# S7. Pathfinding budget by work, not by count

**Idea in one line.** Limit pathfinding each tick by how much searching is done, not by how many requests, and carry unfinished searches to the next tick.

**Why.** Fewer hitches when you give a big order in a huge battle. Age of Empires had the same spikes. At 10k units our path work was 7.2 ms per tick (G5, quiet PC) and 12-16 ms on G6 (busy PC); at 2k it is only 0.34 ms.

**How in our game.**
- The budget lives in `sim/systems/movement.gd:179-180, 210` (40 new paths per tick today).
- Unfinished searches must be saved and hashed, as the queue already is.

**Size.** One slice. Changes outcomes, so new reference results.

**Needs first.** M1.

**Risks and unknowns.** Medium determinism risk. No gain at 2k.

**Confidence.** Medium.

**You decide.** Worth doing only if 10k-scale battles come back into scope.

