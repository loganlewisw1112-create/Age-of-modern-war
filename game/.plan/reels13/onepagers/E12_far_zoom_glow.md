# E12. Fights glow at far zoom (experiment)

**Idea in one line.** At far zoom, where units shrink to dots, active fights show a soft glow sized by how intense they are.

**Why.** Units disappearing at far zoom is a known problem in big RTS games; the makers of Ashes of the Singularity II name it (opened: https://80.lv/articles/how-oxide-games-is-making-a-next-gen-rts-with-ashes-of-singularity-ii). No source shows a glow as the answer; that part is our idea.

**How in our game.**
- Use the minimap's existing threat buckets (`presentation/hud/minimap.gd:394-396`) and the effects intensity value.
- Draw all glows in one batch.
- Shares the far-zoom layer with C8 (formation symbols).
- Display only.

**Size.** One slice.

**Needs first.** The decision on C8.

**Risks and unknowns.** It could mislead about who is winning.

**Confidence.** Low-medium.

**You decide.** Should far zoom show a simplified picture at all?
