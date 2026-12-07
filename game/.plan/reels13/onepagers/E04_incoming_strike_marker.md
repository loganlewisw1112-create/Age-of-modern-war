# E4. Show where an incoming strike will land

**Idea in one line.** A cruise missile, mass-driver or rocket strike shows a shrinking ring and countdown where it will land, with a whistle in the last second.

**Why.**
- The sim already announces where and when a strike will land the moment it launches (`sim/systems/strikes.gd:228-236`, checked). Nothing on screen listens.
- Cruise flight takes at least 4 s (`sim/systems/strikes.gd:224`, checked), which should be enough time to move out (not yet tested).
- Ordinary artillery is different: its damage lands in the firing tick, so there is nothing to warn about there (see E11).

**How in our game.**
- Listen for the launch event and draw a ring until impact.
- Clear the ring on impact or interception.
- One ring per salvo.
- **Fog rule:** show it only to a side that has units near the spot or can see it. The attacker sees it as confirmation.
- The whistle is made with our own sound generator.
- Display only.

**Size.** Small.

**Needs first.** Nothing.

**Risks and unknowns.** It could leak attack plans through fog, and rocket salvos can clutter the screen.

**Confidence.** Medium.

**You decide.** The fog rule: who sees the ring?
