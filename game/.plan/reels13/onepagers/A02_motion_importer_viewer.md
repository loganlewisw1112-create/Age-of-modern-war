# A2. Motion importer, foot lock and viewer

**Idea in one line.** A small art tool that turns a motion clip (from Kimodo or motion capture) into poses for our jointed soldier, pins the feet so they do not slide, and plays it beside our own frames so you can approve by eye.

**Why.** Our jointed soldier figure already bends its legs and arms to reach foot and hand targets (`tools/art/g12_roster_models_inf.gd:662-666, 841-843`), so real motion can go in with no new rig. Kimodo slides feet (NVIDIA's own words) but also outputs which foot is on the ground each frame, so we can pin it. You approve art by eye; a viewer makes that fast.

**How in our game.**
- Lives in `tools/art`. Reads the clip's joint positions and foot-contact flags, and maps them onto our figure's foot, hip, lean and head controls, scaled to our soldier's size.
- Holds each foot still while it is flagged as down.
- Viewer: the clip as a stick figure next to our baked frame, at normal and 2x size.
- Works for all soldiers on the jointed figure: today that is the rebuilt Shadow Coalition, and possibly the 14 roster soldiers (their model file says it is not wired into the game; unconfirmed). Most infantry use the older g7 figure, which this tool does not drive. No native work. Ships nothing from any outside source.

**Size.** Small.

**Needs first.** Nothing. Enables A1 and A8.

**Risks and unknowns.** The clip's body proportions differ from ours, so stride length must be checked against our walk and run distances.

**Confidence.** High.

**You decide.** Nothing beyond the A1 trial.

