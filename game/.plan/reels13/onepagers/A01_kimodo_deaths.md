# A1. AI-generated deaths, hits and falls (the reel 1 tool), after a trial

**Idea in one line.** Use NVIDIA's Kimodo, the AI motion model behind reel 1, to generate 6-10 varied soldier deaths, a flinch and a dive to the ground, bake them into our soldier art, and pick the death by where and what hit the soldier.

**Why.** A death is the biggest change in shape a soldier makes at 18 pixels. Today most soldiers die as three stiff tilts (`tools/art/g7_cn_fig.gd:71-82`). A blast that throws a man and a rifle shot that crumples him make a big battle read as a real fight. Deaths do not loop, so they are the easiest motion to bring in. Kimodo types plain English in and gets a motion clip out, on your own graphics card.

**What reel 1 really is.** The reel shows a Houdini plug-in (`Nuuuuk/Kimodo-Houdini-APEX`). We do not need Houdini: Kimodo has its own command-line tool. It makes human motion only (no mechs, no vehicles), up to 10 seconds, with no weapon handling.

**How in our game.**
1. **Trial first (you run it):** about 10 prompts, for example "shot in the chest, knees buckle, falls forward" and "thrown backwards by an explosion". Set `TEXT_ENCODER_MODE=local` (otherwise Kimodo first tries a remote text service), use a fixed seed, and note the model name, seed and prompt for every clip. Before that, watch the "Stunts" clips on NVIDIA's project page.
2. If the clips are good: import them with the A2 tool and bake them as poses on our jointed soldier figure, the way the Shadow Coalition's posed deaths are built (`tools/art/g12_rb_inf.gd:284-308`).
3. Add more death columns to the soldier sheets (three today, `presentation/view/motion.gd:660-661`). The view picks one from hit direction and weapon type. The game does not pass those to the view today (`sim/world.gd:996-997`), so the view must remember each soldier's last hit from the hit events it already receives. View only: it never uses sim random numbers.
4. Order: Shadow Coalition first, then roster soldiers, then the main soldier figure. The main figure (most soldiers) is not jointed, so its soldiers need a death sheet drawn by the jointed figure first: extra work.
- Probably no native-core work: the native record's 26-entry animation set has no death column (`native/rts_core/src/swarm_draw.rs:440-443`); how the native path draws a dying soldier was not traced.

**Size.** The trial is tiny. One slice after a good trial.

**Needs first.** A2 (importer and viewer). A3 step 1 (so timing survives).

**Risks and unknowns.**
- **Quality is unproven.** There is no public example or test of Kimodo doing falls, hits or deaths. NVIDIA only claims "videogame combat" in its training data. That is why the trial comes first.
- NVIDIA admits foot sliding; A2 fixes that for us.
- Each extra death widens every soldier sheet (a rebuilt soldier's hi-def sheet is already 38 MB uncompressed).
- Not tested on your PC. NVIDIA develops on Linux and says Windows "should work especially if using Docker". Needs about 17 GB of graphics memory, or under 3 GB if the text part runs on the processor with 32 GB of RAM.

**Licence (readings, not legal advice).** Use only the model file named `Kimodo-SOMA-RP-v1.2`: its model card says it is "ready for commercial use", and NVIDIA's Open Model License claims no ownership of outputs. Never use the SMPL-X version (research only). Hold the "SEED" versions until their data licence is read. The licence can be revoked or updated, so keep dated copies with the baked art. The text part most likely needs you to accept Meta's Llama 3 licence once.

**Confidence.** High on the licence and build route. Medium-low on quality until the trial.

**You decide.** Run the trial. Accept the Meta gate. Read NVIDIA's licence. Go or no-go after the trial. Approve replacing approved soldier deaths.

