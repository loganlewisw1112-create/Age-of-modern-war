# R6. Draw particles and debris in one go

**Idea in one line.** Draw effect particles and debris as one instanced batch instead of many separate shapes.

**Why.** Each effect shape is its own draw call in our renderer. One instanced batch is a single call. This matters more once D1 adds wall shards.

**How in our game.**
- Particles and debris in `presentation/view/fx12.gd` move to a Godot MultiMesh, with frame number and tint passed as per-instance data (Godot 4.7's source shows this data reaches the shader at half precision, enough for these; the last link to our shader code was not read, so a small test comes first).

**Size.** One slice.

**Needs first.** M1 and R2.

**Risks and unknowns.** Draw order against units. The gain is capped by today's effect cost, about 0.8-1.2 ms (2026-11-22 numbers).

**Confidence.** Medium.

**You decide.** Nothing.
