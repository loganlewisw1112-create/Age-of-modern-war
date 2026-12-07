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

