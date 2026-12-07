# E7. Wrecks keep smoking

**Idea in one line.** After the flames die, wrecks keep a thin grey plume for much longer than today's 6 seconds.

**Why.**
- The battlefield visibly ages.
- The makers of Ashes of the Singularity II want battles to leave burning hulks and lasting scars (opened: https://80.lv/articles/how-oxide-games-is-making-a-next-gen-rts-with-ashes-of-singularity-ii).
- But Halo 3's effects lead cut lingering smoke first, because it was expensive (opened, same Halo 3 article as E1).
- Today wrecks smoulder for 6 s (`presentation/view/fx61_engine.gd:409-424`, checked).

**How in our game.**
- A slow, faint plume.
- A limit on plumes per screen area.
- Plumes are the first thing dropped under E1.
- Display only.
- Close in purpose to batch 1 R5 (lasting craters), and separate from W5 (forest fire).

**Size.** Small.

**Needs first.** E1 (they share the effect limit).

**Risks and unknowns.** Stacked see-through smoke is costly to draw (unmeasured).

**Confidence.** Medium.

**You decide.** How long a battlefield should keep smoking.
