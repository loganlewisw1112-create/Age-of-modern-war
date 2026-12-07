# C11. Replay timeline you can scrub (later)

**Idea in one line.** A scrub bar in replays that jumps to any time, backed by saved snapshots.

**Why.** Today, seeking a replay means re-running it from the start (`sim/replay12.gd:12`, checked), and replay marks are skipped above 3,000 entities, buildings included (`:19, 48`). A timeline makes replays useful for reviewing big battles.

**How in our game.**
- Save a snapshot every so often while a replay plays, using the save system.
- Jump to the nearest snapshot, then run forward.
- It must never change live matches.

**Size.** Multi-slice.

**Needs first.** Batch 1 S3 (replay hash tools).

**Risks and unknowns.**
- Snapshot size at 10,000 units is unknown.
- Memory and disk use.

**Confidence.** Medium-low.

**You decide.** Do replays matter enough to do this now?
