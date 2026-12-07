# V10. Hull-down tanks behind a crest

**Idea in one line.** A tank behind a crest shows only its turret and is harder to hit.

**Why.** It is real tank doctrine (opened by the researcher: https://en.wikipedia.org/wiki/Hull-down). The game has height levels that already add sight and range, and already cut damage taken from a lower attacker (`sim/systems/elevation.gd:15-16`, checked). So part of the benefit exists; this idea adds the turret-only target behind a crest.

**How in our game.**
- Add the rule to the sight and hit code (`sim/systems/combat.gd`, lines cited by the researcher, not re-checked), and to the native combat path.
- It changes match results.

**Size.** One slice.

**Needs first.** A check of how maps use height.

**Risks and unknowns.** Cost in the busiest combat code. Balance.

**Confidence.** Low.

**You decide.** Should terrain height matter this much?
