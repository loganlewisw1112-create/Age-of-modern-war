# I11. Draw soldiers' legs and torso separately (blue-sky)

**Idea in one line.** Draw legs and torso as two pictures, so any stance can combine with any weapon pose at run time. This stops the frame count growing as weapons times stances.

**Why.**
- Foxhole does exactly this, but keeps lying-down and crew poses whole-body (opened: https://www.foxholegame.com/post/devblog-62).
- Our generator already uses the same legs-and-torso split when it builds the sheets (`tools/art/g61_anim.gd:8-9`).
- Sheets with the newer pose set already have 60-73 columns.

**How in our game.**
- A new sheet layout.
- A two-picture soldier path in the unit drawing.
- A new record format for the native copy.

**Size.** Blue-sky (multi-slice).

**Needs first.** M1, and decisions on I7 and I8 first.

**Risks and unknowns.** Every soldier becomes two draws. Both come from one atlas, but the command count doubles at thousands of soldiers (inferred).

**Confidence.** Low.

**You decide.** Is a rewrite of the soldier drawing path worth the flexibility?
