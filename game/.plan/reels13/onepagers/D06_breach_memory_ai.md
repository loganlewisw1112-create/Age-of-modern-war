# D6. Breach memory and breach-aware AI

**Idea in one line.** The game remembers every breach. The attacking AI sends waves through open breaches; the defending AI closes them.

**Why.** Sieges become a story: the gap matters to the AI as much as to the player. It costs very little because the parts already exist. The outside proof is weak (a Rome 2 patch note seen only as a search snippet), so this stands mostly on our own code.

**How in our game.**
- Deterministic sim change.
- A saved breach record already exists but nothing in the game calls it (only a test does) (`sim/systems/combat9.gd:111-115`). Call it when a wall or gate dies (`sim/world.gd:1000-1001`).
- The AI already attacks walls with mortars and engineer charges (`sim/ai/ai_g4b.gd:409-491`). Let it read the breach list and route through open ones.
- Remove an entry when the tile is rebuilt. Defenders can close a breach with sandbags (fieldworks).

**Size.** Small.

**Needs first.** Nothing. Better with D3, which makes the breach a defended choke point.

**Risks and unknowns.** The list grows in long matches, so closed breaches must be removed. The breach record is saved and is part of the replay state hash (`sim/world.gd:1131, 1164-1167`).

**Confidence.** Medium-high.

**You decide.** Nothing beyond approval.

