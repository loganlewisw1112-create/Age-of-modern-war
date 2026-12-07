# I7. Give 67 soldier sheets the missing wound and panic poses

**Idea in one line.** Half the soldier sheets lack the newer pose set (limp, drag, carry, aid, cower, peek). Generate it for them, so their wounds, care and panic become visible.

**Why.** This is the biggest "the game simulates it, but you can't see it" gap in the infantry track (checked):
- The sim runs care and panic for every soldier that has hit zones (`sim/systems/morale.gd:616`).
- Only 67 of 134 soldier sheets carry the poses. The rest fall back to plain frames (`presentation/view/motion.gd:699-701`).
- The ones missing it include Counter-Nanite troops, the rebuilt Coalition and roster soldiers.

**How in our game.**
- Run the existing pose generator (`tools/art/g61_anim.gd:326-331`) on those sheets.
- Or pose the 14 rebuilt Coalition soldiers properly in their jointed model.
- Art only, no sim change.
- The opt-in native drawing copy has no slots for these poses, so it still won't show them.

**Size.** One slice.

**Needs first.** A check of what those sheets draw today instead (the fallback at `motion.gd:701`), and of whether the Counter-Nanite troops lacking the set was deliberate.

**Risks and unknowns.**
- Those sheets grow by about three-quarters (26 new columns on sheets of about 35; uncompressed estimate). It is the biggest memory cost in this track.
- The generator bends a standing picture rather than drawing a real pose, so it may not meet your quality bar.

**Confidence.** Medium.

**You decide.**
- Should Counter-Nanite suits and Machines cower or be dragged?
- Accept the generated poses, or pay for real ones?
