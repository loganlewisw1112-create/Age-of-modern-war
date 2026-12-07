# V9. Real turning and reversing in the simulation (blue-sky)

**Idea in one line.** Vehicles really take time to turn and can back up in the simulation, so facing matters in a fight.

**Why.** Flanking and facing become tactics. But our facing snap (`sim/systems/movement.gd:2286-2287`, native `advance.rs:99`, checked) sits under convoys, formations and every replay check file.

**How in our game.**
- Change the movement code and the native movement core together.
- Then update convoys, formations, replays and saves.
- It changes every match result.

**Size.** Blue-sky (multi-slice).

**Needs first.** M1. Judge V2 and V7 first; they may make this unnecessary.

**Risks and unknowns.**
- Path following may break.
- Every replay check file changes.
- Balance.

**Confidence.** Low-medium.

**You decide.** Are the display-only fakes (V2, V7) enough?
