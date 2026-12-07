# E9. Ammunition cook-off for destroyed vehicles

**Idea in one line.** A destroyed vehicle with ammunition aboard may explode a few seconds later, hurting whatever is near it.

**Why.**
- Cook-off and chain detonation are real dangers of damaged tanks, and blow-off panels vent them (opened: https://en.wikipedia.org/wiki/Cooking_off). No specific delay is confirmed.
- The sim already has this exact shape for the Counter-Nanite facility magazine (`sim/systems/cn_facility.gd:1012-1029`, checked) and a chain-blast limit in Last Protocol (`sim/systems/death71.gd:98-124`).
- Today the cook-off explosions you see on screen do no damage.

**How in our game.**
- Make the magazine cook-off work for vehicles. Size and damage scale with how full the ammunition is; 323 unit definitions already list their ammunition.
- Decide each cook-off by a fixed calculation from the unit's id, not by drawing from the game's shared random numbers, so replays stay identical. Handle units in id order, with a limit on chain length.
- It changes match results, so the replay check files are refreshed. Ship it with I6 and V8.
- Blow-off panels could be a faction or tech difference.

**Size.** One slice.

**Needs first.** The shared replay-check refresh, or a mode switch.

**Risks and unknowns.**
- Balance: chains through bunched armour.
- Units may need to learn to avoid fresh wrecks.

**Confidence.** Medium.

**You decide.**
- All modes, or only some?
- Vented or catastrophic, by faction?
