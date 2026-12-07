# W6. Ice that cracks under tanks

**Idea in one line.** Frozen rivers hold soldiers but crack under tanks and shells, and units on broken ice fall in.

**Why.**
- Today winter is a one-time switch of rivers to fords (`sim/systems/env12.gd:65-73`).
- Foxhole ice "can be damaged and cracked" (opened: https://foxhole.wiki.gg/wiki/Weather).
- An article shows Company of Heroes 2 tanks going through ice (opened, weak source: https://kotaku.com/cold-is-the-deadliest-weapon-in-company-of-heroes-2-5928614).

**How in our game.**
- Each frozen cell gets a saved thickness.
- Breaking turns it back to water, using the same batched ground change the forest fire uses (`sim/systems/g4b_mech.gd:640-656`).
- Units in the water use the existing bridge-collapse swim-or-drown rule (`sim/systems/bridges.gd:19`).
- A crack warning is drawn on screen.
- It changes winter match results, so the replay check files are refreshed.

**Size.** One slice.

**Needs first.** W2 (ice must look like ice first) and T9 (the AI avoids thin ice).

**Risks and unknowns.**
- Rebuilding pathfinding mid-river costs time (unmeasured).
- Units can get stranded.

**Confidence.** Medium.

**You decide.** Does ice freeze again later? No source we opened says Company of Heroes does that.
