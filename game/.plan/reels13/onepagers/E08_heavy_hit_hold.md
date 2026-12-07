# E8. Heavy hits jolt the vehicle a moment longer

**Idea in one line.** A vehicle hit by a heavy shell holds its hit-flinch pose for a few frames longer.

**Why.** Freezing only the hit unit for a moment "sells" that the hit happened (opened: https://critpoints.net/2017/05/17/hitstophitfreezehitlaghitpausehitshit/). A short hit flinch already exists (`presentation/view/motion.gd:32`, checked). The right number of frames per hit strength is unknown.

**How in our game.**
- Lengthen the existing flinch by damage class, for heavy hits on vehicles.
- Display only.

**Size.** Small.

**Needs first.** A9, for big battles (above 700 drawn units the motion layer is off).

**Risks and unknowns.** It looks like lag if overdone.

**Confidence.** Low-medium.

**You decide.** Nothing.
