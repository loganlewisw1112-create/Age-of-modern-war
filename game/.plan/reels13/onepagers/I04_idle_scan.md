# I4. Waiting soldiers look around

**Idea in one line.** Soldiers who are halted and not firing turn to face the next direction over for a second or two on their own schedule, as if scanning, and kneel after a long halt.

**Why.** Two breathing frames look dead in a still firing line (`presentation/view/motion.gd:688-689`, checked). The Combat Mission series shows soldiers scanning (opened by the researcher: https://en.wikipedia.org/wiki/Combat_Mission_(series)).

**How in our game.**
- Each soldier gets a schedule from its id, so not everyone turns at once.
- It turns one facing for 1-2 s, then back.
- After a long halt it uses the existing crouch frame.
- No new art. Display only. No native change.

**Size.** Small.

**Needs first.** Nothing. A9 makes it work above 700 drawn units.

**Risks and unknowns.** It must snap back to the real facing the moment firing starts, or a soldier fires sideways for a frame.

**Confidence.** High.

**You decide.** Nothing.
