# R5. Craters and scorch marks that last the whole battle

**Idea in one line.** Bake craters and scorch marks into the terrain picture so they never have to be removed.

**Why.** Marks are drawn one by one today, with a cap (`presentation/view/decal_layer.gd:148-152`), so old ones vanish. Baking removes the cap and prepares for G16's lasting ruins. This is about the look of a scarred battlefield; the speed gain is small.

**How in our game.**
- Store marks as data per terrain chunk. The existing background chunk baker (`presentation/view/terrain_layer.gd`) paints them in, and repaints from the data when a chunk is reloaded.
- View only.

**Size.** One slice.

**Needs first.** Nothing. Pairs with D3 and D5 (rubble and crater cover): the same scars the player sees are the ones that matter.

**Risks and unknowns.** Marks on raised ground. Chunk repaint time unmeasured.

**Confidence.** Medium.

**You decide.** Nothing.

