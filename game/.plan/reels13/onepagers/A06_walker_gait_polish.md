# A6. Heavier, more real walker steps

**Idea in one line.** Give walkers a curved foot path, a lean toward the lifted side, a short settle on each step, a body that tilts to fit its planted feet, a slower cycle for big mechs, and legs that never stretch.

**Why.** These are the cues that make a machine feel heavy instead of sliding. They come from the published XCOM: The Bureau walker recipe. One real defect to fix: on some walkers the knee is placed in a way that makes the leg bones change length mid-stride (`tools/art/faction_m_lib.gd:111-124`), which looks rubbery.

**How in our game.**
- Tuning in the walker models and the existing gait tables, which already hold sink, roll and pitch.
- Replace the stretchy knee with the fixed-length solver we already have (`tools/art/g12_catalog_models.gd:139-140`).
- Must still pass the motion check (planted feet, three feet down for four legs).

**Size.** Small to one slice.

**Needs first.** Nothing. Covers more units after A4.

**Risks and unknowns.** Changed walks need your re-approval. We copy ideas only, no code, from the outside recipes.

**Confidence.** High.

**You decide.** Approve the changed walks.

