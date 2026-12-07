# T3. Soldiers pick cover that faces the enemy

**Idea in one line.** Soldiers choose cover in front of them, toward the shooter, instead of stepping sideways or back into worse spots.

**Why.**
- Our cover search looks at a 5x5 square around the soldier and ignores where the fire comes from (`sim/systems/squad_ai.gd:855-877`, checked).
- Company of Heroes squads search for cover in a cone toward the enemy, and a modding guide calls 90 degrees the best angle (opened: https://coh2.org/topic/63245/squad-ai-a-how-to).
- You would see soldiers take cover that actually protects them.

**How in our game.**
- In `_take_cover`, keep only cells within 45 degrees either side of the direction to the threat.
- Add a bonus for high ground with a view of the enemy, copied from the AI's position scoring (`sim/ai/doctrine/doc_tactical.gd:97-100`).
- Same 25 cells, same timing, so almost no extra cost.
- With several threats, pick one by a fixed rule: nearest, then lower id.
- It changes match results, so the replay check files are refreshed.

**Size.** Small.

**Needs first.** Nothing for a single threat. When several enemies are firing, it uses T6's visible-threat check, and the fixed rule above (nearest, then lower id) picks one. Better with batch 1 D5 (more cover from craters and wrecks).

**Risks and unknowns.** Unknown which tile scale is right. The code says 4 m in one place and 7 m in another, so this is tuned in tiles and angles.

**Licence.** Idea only from a fan guide. Nothing copied.

**Confidence.** High.

**You decide.** Nothing.
