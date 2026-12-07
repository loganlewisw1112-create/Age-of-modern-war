# T7. Squads ripple into motion

**Idea in one line.** Each soldier waits a tiny random moment before starting a move, so a squad ripples into motion instead of stepping off in perfect lockstep.

**Why.** A whole squad moving on the same frame looks robotic. Company of Heroes has a setting just for this, so members "don't all move at once" (opened: https://coh2.org/topic/63245/squad-ai-a-how-to). We have no such delay (searched, inferred absent). It fits your goal of more realistic, vivid soldiers.

**How in our game.**
- One repeatable random roll per soldier per move order, taken in a fixed order and saved, so replays match.
- Delays are a few ticks at most.
- It uses the random-number stream, so every later random draw shifts and every replay check file changes, even in matches that look the same.

**Size.** Small.

**Needs first.** Nothing. Best shipped last in the AI slice, because it changes every replay check file.

**Risks and unknowns.** Your own orders could feel laggy.

**Licence.** Idea only.

**Confidence.** Medium.

**You decide.** How long your own orders may be delayed. Zero means only AI squads ripple.
