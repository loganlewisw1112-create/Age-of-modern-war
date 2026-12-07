# A8. Real human motion for soldier walk, run, crouch and crawl

**Idea in one line.** Drive the soldier's feet, hips and body from Kimodo or motion-capture clips, while the rifle arms stay on our existing poses.

**Why.** Our jointed soldier already takes foot, hip and body targets, so real movement can go in without rebuilding the figure. That figure covers the Shadow Coalition and possibly the 14 roster soldiers; most infantry use the older g7 figure and would not get this. Kimodo is better evidenced for walking, crouching and crawling than for deaths.

**How in our game.**
- Through the A2 importer. Pick a section of the clip where the start and end poses match, so the cycle loops.
- Arms keep our rifle poses, because Kimodo cannot handle weapons.
- More than six frames per cycle, or uneven frame lengths, needs the native drawing kernel's copy updated (see A3 step 2).

**Size.** One slice, including re-approval of every cycle.

**Needs first.** A2, A3 step 2. Do A7 first: it is the cheap win.

**Risks and unknowns.** Loop seams. Memory if frames are added. Licence as A1; classic CMU motion capture may be used only baked into frames (its terms say the data "may be copied, modified, or redistributed without permission"; the clause on commercial products was not confirmed at CMU's own page), and only from CMU's own files, never the 4TU FBX conversion, which is non-commercial; never the Mixamo raw files (Adobe's own terms not yet read) or the non-commercial sets (LAFAN1, AMASS). Readings, not legal advice.

**Confidence.** Medium.

**You decide.** Approve replacing soldier cycles.

