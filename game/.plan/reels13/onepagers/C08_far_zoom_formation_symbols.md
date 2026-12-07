# C8. One symbol per formation at the farthest zoom

**Idea in one line.** At the farthest zoom, replace the per-unit icons with one NATO-style symbol per formation.

**Why.** At full zoom-out a thousand unit icons are noise, and one symbol per formation is readable. Supreme Commander made this kind of strategic zoom famous (2011 blog, opened: https://www.matchstickeyes.com/tag/rts-zoom/). We already draw per-unit icons at far zoom (`presentation/view/entity_layer.gd:6, 39, 1050`), and NATO symbols exist only in the F3 command layer. The gain at our scale is inferred, and it may also cut draw calls (unmeasured).

**How in our game.**
- Below a new zoom level, draw the F3 layer's formation symbols instead of unit icons.
- Display only.

**Size.** One slice.

**Needs first.**
- M1, for any draw-call claim.
- C2's side mark.

**Risks and unknowns.**
- Overlapping symbols.
- You cannot click single units at that zoom.

**Licence.** Ideas only.

**Confidence.** Medium.

**You decide.** Nothing.
