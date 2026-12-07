# I8. Show machine-gun barrel swaps and anti-tank loaders

**Idea in one line.** In Last Protocol, machine-gun crews visibly swap the barrel (the assistant kneels, the gunner comes off the gun), and anti-tank teams show the loader and clear the backblast, driven by the sim's own crew state.

**Why.**
- The sim already decides all of this, and you get only a radio line (`sim/systems/crew71.gd:363, 441` send the barrel-swap and backblast events; the radio line is in `presentation/ui71/radio_feed.gd`; checked).
- Foxhole found that lying-down crew-gun handling is where their split upper/lower-body animation looked stiffest, and needed full-body clips (opened: https://www.foxholegame.com/post/devblog-62).

**How in our game.**
- Read the crew state or its events.
- Add 2-4 frame columns **only to the crew sheets** (about 4 sheets).
- Pose them in the code-model pipeline from web reference images (your rule).
- Display only.

**Size.** One slice.

**Needs first.** Reference research, and your approval of the pose sheets.

**Risks and unknowns.**
- A crew is one picture of several soldiers, so the pose is per group.
- Whether crews draw on the opt-in native path is unknown.

**Licence.** Reference images are for study only, not reused.

**Confidence.** Medium.

**You decide.** Approve the reference images and the pose sheets.
