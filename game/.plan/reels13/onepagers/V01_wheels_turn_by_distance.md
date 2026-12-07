# V1. Wheels and tracks turn by distance in big battles

**Idea in one line.** In battles above 700 drawn units, wheels and tracks turn by how far the vehicle actually moved, not on a fixed clock.

**Why.**
- Above 700 drawn units, vehicle wheels and tracks cycle at a fixed rate whatever the speed (`presentation/view/veh_anim61.gd:255-259`, checked). Parked tanks animate and moving ones slide, in exactly the battles that should look best.
- The game's motion notes say wheels should turn by distance (taken from our game-facts file; the rule's own text was not opened by the reviewer).

**How in our game.**
- A cheap per-vehicle "last position" record in the unit drawing gives distance travelled without running the full motion layer.
- Pass it to the frame picker.
- Display only, no native change.
- It is the one vehicle cue that deliberately works outside the motion layer.

**Size.** Small.

**Needs first.** Nothing. Pairs with batch 1 A9.

**Risks and unknowns.** One small write per vehicle per frame in big battles (cost unmeasured).

**Confidence.** High that the fault exists. Medium on the cost.

**You decide.** Nothing.
