# R2. Find and cut wasted draw calls

**Idea in one line.** Find which layers cause our 930-1,850 draw calls per frame and remove the worst offenders.

**Why.** In our renderer (Godot 4.7 Compatibility), every polygon shape is its own draw call and also interrupts the fast sprite batch. This was confirmed in Godot's source. Our unit layer mixes polygon badges in between sprites (`presentation/view/entity_layer.gd:2211-2227`). The earlier research wrongly blamed the sprite loop itself; that loop is tiny.

**How in our game.**
- Count draw calls per layer by hiding one layer at a time.
- Then: draw badges as rectangles from the same texture page, or move them to their own layer on top. Check how often the texture page switches. Merge small effect shapes.
- No visible change allowed.

**Size.** Small to measure, one slice to fix.

**Needs first.** M1.

**Risks and unknowns.** Badges must stay on top of units. The gain is unknown; the ceiling is some part of the 6.26 ms the render thread used at the Last Protocol peak (2026-11-22, on a busy PC).

**Confidence.** Medium.

**You decide.** Nothing.

