# T8. Lone vehicles pick targets as smartly as squads

**Idea in one line.** A lone tank uses the same weighted target choice squads use, so it shoots the anti-tank team instead of the nearest rifleman.

**Why.** Lone units pick "nearest visible enemy" today (`sim/systems/combat.gd:1109-1111`, checked). Squads already weigh threats, armour and officers (`sim/systems/squad_ai.gd:531-542`). So a lone vehicle may ignore the team that is killing it (inferred, not seen in play).

**How in our game.**
- Cheap route first: run lone units through the squad think as a "squad of one".
- Before that, check that the combat system's rescans (every 4 or 32 ticks, `combat.gd:1636-1647`) do not overwrite that choice straight away.
- If they do, the only full fix is in the native target finder (`native/rts_core/src/find.rs` and `act.rs`) plus a matching script fallback.
- It changes match results, so the replay check files are refreshed.

**Size.** A small code check, then small (cheap route) or multi-slice (native route).

**Needs first.** The code check.

**Risks and unknowns.**
- The native route reopens the native combat port that you stopped on 2026-11-09 ("New bar, move on").
- The cheap route adds thinking time for every lone unit (unmeasured).

**Confidence.** Low-medium.

**You decide.** If the cheap route fails, whether to reopen native work for this.
