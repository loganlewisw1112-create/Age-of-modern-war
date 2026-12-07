# D7. Clearing rubble and salvage

**Idea in one line.** Dozers and engineers clear rubble to restore full speed or re-close a breach, and rubble gives a little salvage.

**Why.** A breach becomes something to work on after the fight, not a permanent scar. Proof: Beyond All Reason lets players reclaim wrecks for metal.

**How in our game.**
- Deterministic sim change, on top of D3's rubble.
- Two templates exist: the Last Protocol dozer clearing, which removes bodies and wrecks (`sim/systems/walls71.gd:19-20, 395-398, 434-439`) and engineers clearing wire in fieldworks (`sim/systems/fieldworks.gd:10-12`). The dozer one is Last Protocol only, so it must be made general.
- Salvage through the existing scrap code (`sim/world.gd:1022-1044`).

**Size.** Small.

**Needs first.** D3.

**Risks and unknowns.** An economy exploit if rubble salvage is worth more than the wall cost. Add a check.

**Confidence.** Medium.

**You decide.** Who can clear (dozers only, or engineers too) and the salvage rate.

