# V12. Vehicles sit in the water at fords

**Idea in one line.** A vehicle crossing a ford is drawn with its lower hull hidden under the waterline.

**Why.** It shows at a glance that a ford is shallow but slow. No outside source; it is a judgment call.

**How in our game.**
- Hide the hull below a line.
- The sheet renderer does not output where the hull bottom is today, so the art pipeline must change first.
- Display only.

**Size.** One slice (pipeline change).

**Needs first.** The hull-bottom output.

**Risks and unknowns.** A hiding mask is likely a shader or an extra draw, which breaks the batch in our renderer.

**Confidence.** Low.

**You decide.** Nothing until the pipeline can output the hull line.
