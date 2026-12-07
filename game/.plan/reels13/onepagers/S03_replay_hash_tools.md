# S3. Replay check across two PCs, then a cheaper state hash

**Idea in one line.** Replay one recorded match on a second PC, and with the native core off, and compare every checkpoint. Then make the checkpoint cheap enough to use in big battles.

**Why.** G18 plans online play. It prefers host-authoritative snapshots but asks for a lockstep prototype, and says not to require perfect cross-platform lockstep "without evidence" (`docs/G18_ONLINE_MULTIPLAYER.md:20`). This gets the evidence early. Today the full check is skipped above 3,000 entities (units, buildings, wrecks) because it is too slow, so a problem in a big battle only shows at the very end. Proof: Age of Empires checksummed its world state; Gaffer On Games calls assuming identical floating-point across machines "incredibly naive".

**How in our game.**
- Stage 1 (read-only probe): every match is already recorded (`presentation/main.gd:279`). Play one back with checkpoint compare (`sim/replay12.gd:85-116`) on a second PC and with native off.
- Stage 2: the hash today serialises the whole world (`sim/world.gd:1164-1167`). Replace it with per-system or per-area hashes kept up to date. The new hash must provably cover everything.

**Size.** Stage 1 small. Stage 2 one slice. No tick-speed gain; stage 2 removes the hitch of the full check every 2 minutes in smaller battles (size unmeasured).

**Needs first.** Nothing.

**Risks and unknowns.** A stage 2 hash that misses some state would hide bugs. The cost of today's hash at 3,000 entities is unmeasured.

**Confidence.** High that stage 1 is useful; medium for stage 2.

**You decide.** Access to a second PC.

