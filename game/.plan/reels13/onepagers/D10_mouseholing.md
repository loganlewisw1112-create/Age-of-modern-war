# D10. Mouseholing

**Idea in one line.** An engineer charge blows a hole in a house wall so foot soldiers can move through the building.

**Why.** In dense towns, holing through buildings is how infantry moves under fire. Proof: Brigador Killers' developers say that in a fully destructible map you cannot gate players with walls, and mouseholing must be taught.

**How in our game.**
- Deterministic sim change.
- Passability is set per building type, not per building (`sim/systems/movement.gd:55-92`). So either swap the building for a "holed" type that foot can pass, or add a per-building setting. Both are unproven.
- Garrison and town-house rules (`sim/systems/houses12.gd`) need care.

**Size.** About one slice.

**Needs first.** The engineer charge exists. Best after D2 and D3 prove the pattern.

**Risks and unknowns.** House and garrison edge cases. The type-swap route is clumsy.

**Confidence.** Low-medium.

**You decide.** Take it now, or after D2 and D3.

