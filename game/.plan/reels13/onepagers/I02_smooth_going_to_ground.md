# I2. Soldiers drop to the ground instead of snapping

**Idea in one line.** Going from standing to prone (and back) passes through the crouch frame for about 0.15 s, instead of flipping in a single frame.

**Why.** A visible drop is the clearest single sign that a squad is being suppressed. Today the pinned flag flips the picture at once (`presentation/view/motion.gd:684-687`, checked). The 0.15 s is a guess, to be tuned by eye.

**How in our game.**
- **Step 1:**
  - Remember each soldier's last posture and when it changed. The motion code already keeps per-soldier slots (`motion.gd:51-52`).
  - Show the crouch frame in between.
  - Display only, no new art, no native change.
- **Step 2:**
  - A real "dive" animation. Batch 1 A1 already plans to make one with Kimodo; if that trial fails, pose it in our code-model pipeline.
  - This adds a new frame column, so it ships together with batch 1 A3 step 2 and A8, which widen the native soldier record once.

**Size.** Small (step 1). One slice with A1 (step 2).

**Needs first.**
- A9, for big battles. Above 700 drawn units the motion layer is off.
- A1 or our own posing, for step 2.

**Risks and unknowns.**
- A soldier pinned and released quickly could bob up and down.
- Remembering a posture for every soldier costs some time each frame at 700 units (unmeasured; M1 measures it).

**Confidence.** High (step 1).

**You decide.** Should step 2's dive come from Kimodo (A1) or be posed in our own pipeline?
