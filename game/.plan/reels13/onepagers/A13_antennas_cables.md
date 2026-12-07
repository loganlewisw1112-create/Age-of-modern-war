# A13. Antennas that whip, cables that sway

**Idea in one line.** Small physics chains so antennas whip, cables sway and tails trail behind moving units near the camera.

**Why.** This kind of secondary motion is a classic sign of high-end animation (Rain World is the known example).

**How in our game.**
- A small chain of points per attachment, drawn near the camera only. View only.

**Size.** One slice.

**Needs first.** R2, because each drawn shape costs a draw call in our renderer; the chains must be drawn the cheap way.

**Risks and unknowns.** Draw-call cost. Attachment points that drift between the 8 facings would look wrong.

**Confidence.** Medium-low.

**You decide.** Nothing.
