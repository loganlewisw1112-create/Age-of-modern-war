# A7. Fix the soldier walk with real human numbers

**Idea in one line.** Make each foot stay on the ground about 60% of a walking step, with a moment where both feet are down, and tune stride and bob from measured human data.

**Why.** Real walking is about 60% foot-down, 40% foot-up. Ours is 50/50 today (`tools/art/g12_fit_figures.gd:393`; `tools/art/g12_roster_models_inf.gd:911-920`), which leaves no moment with both feet down and reads as a float or a march. Runs are already right.

**How in our game.**
- Change the walk share from 0.5 to about 0.6, and make one frame of the six-frame walk a both-feet-down frame. This covers soldiers drawn by those two paths. The main g7 soldier figure's walk was not checked and may need its own change.
- Stride, bob and lean measured from the 100STYLE motion set or from Kimodo clips through A2.
- Frame contents only. No native work.

**Size.** Small.

**Needs first.** Nothing (A2 helps with measuring).

**Risks and unknowns.** A six-frame walk limits how much can show. Licence: 100STYLE is CC BY 4.0, so it needs a credit line in the game credits if used (a reading, not legal advice).

**Confidence.** High.

**You decide.** Approve the changed soldier walk.

