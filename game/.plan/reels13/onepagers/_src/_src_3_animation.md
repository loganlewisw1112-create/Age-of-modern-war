<<<FILE A01_kimodo_deaths.md>>>
# A1. AI-generated deaths, hits and falls (the reel 1 tool), after a trial

**Idea in one line.** Use NVIDIA's Kimodo, the AI motion model behind reel 1, to generate 6-10 varied soldier deaths, a flinch and a dive to the ground, bake them into our soldier art, and pick the death by where and what hit the soldier.

**Why.** A death is the biggest change in shape a soldier makes at 18 pixels. Today most soldiers die as three stiff tilts (`tools/art/g7_cn_fig.gd:71-82`). A blast that throws a man and a rifle shot that crumples him make a big battle read as a real fight. Deaths do not loop, so they are the easiest motion to bring in. Kimodo types plain English in and gets a motion clip out, on your own graphics card.

**What reel 1 really is.** The reel shows a Houdini plug-in (`Nuuuuk/Kimodo-Houdini-APEX`). We do not need Houdini: Kimodo has its own command-line tool. It makes human motion only (no mechs, no vehicles), up to 10 seconds, with no weapon handling.

**How in our game.**
1. **Trial first (you run it):** about 10 prompts, for example "shot in the chest, knees buckle, falls forward" and "thrown backwards by an explosion". Before that, watch the "Stunts" clips on NVIDIA's project page.
2. If the clips are good: import them with the A2 tool and bake them as poses on our jointed soldier figure, the way the Shadow Coalition's posed deaths are built (`tools/art/g12_rb_inf.gd:284-308`).
3. Add more death columns to the soldier sheets (three today, `presentation/.../motion.gd:660-661`). The view picks one from hit direction and weapon type. View only: it never uses sim random numbers.
4. Order: Shadow Coalition first, then roster soldiers, then the main soldier figure.
- Probably no native-core work (death frames are not in the native record; not fully traced).

**Size.** The trial is tiny. One slice after a good trial.

**Needs first.** A2 (importer and viewer). A3 step 1 (so timing survives).

**Risks and unknowns.**
- **Quality is unproven.** There is no public example or test of Kimodo doing falls, hits or deaths. NVIDIA only claims "videogame combat" in its training data. That is why the trial comes first.
- NVIDIA admits foot sliding; A2 fixes that for us.
- Each extra death widens every soldier sheet (a rebuilt soldier's hi-def sheet is already 38 MB uncompressed).
- Not tested on your PC. NVIDIA develops on Linux and says Windows "should work especially if using Docker". Needs about 17 GB of graphics memory, or under 3 GB if the text part runs on the processor with 32 GB of RAM.

**Licence (readings, not legal advice).** Use only the model file named `Kimodo-SOMA-RP-v1.2`: NVIDIA's licence says it is "ready for commercial use" and claims no ownership of outputs. Never use the SMPL-X version (research only). Hold the "SEED" versions until their data licence is read. The licence can be revoked or updated, so keep dated copies with the baked art. The text part most likely needs you to accept Meta's Llama 3 licence once.

**Confidence.** High on the licence and build route. Medium-low on quality until the trial.

**You decide.** Run the trial. Accept the Meta gate. Read NVIDIA's licence. Go or no-go after the trial. Approve replacing approved soldier deaths.

<<<FILE A02_motion_importer_viewer.md>>>
# A2. Motion importer, foot lock and viewer

**Idea in one line.** A small art tool that turns a motion clip (from Kimodo or motion capture) into poses for our jointed soldier, pins the feet so they do not slide, and plays it beside our own frames so you can approve by eye.

**Why.** Our jointed soldier figure already bends its legs and arms to reach foot and hand targets (`tools/art/g12_roster_models_inf.gd:662-666, 841-843`), so real motion can go in with no new rig. Kimodo slides feet (NVIDIA's own words) but also outputs which foot is on the ground each frame, so we can pin it. You approve art by eye; a viewer makes that fast.

**How in our game.**
- Lives in `tools/art`. Reads the clip's joint positions and foot-contact flags, and maps them onto our figure's foot, hip, lean and head controls, scaled to our soldier's size.
- Holds each foot still while it is flagged as down.
- Viewer: the clip as a stick figure next to our baked frame, at normal and 2x size.
- Works for all soldiers on the jointed figure. No native work. Ships nothing from any outside source.

**Size.** Small.

**Needs first.** Nothing. Enables A1 and A8.

**Risks and unknowns.** The clip's body proportions differ from ours, so stride length must be checked against our walk and run distances.

**Confidence.** High.

**You decide.** Nothing beyond the A1 trial.

<<<FILE A03_frame_hold_times.md>>>
# A3. Let each animation frame have its own length

**Idea in one line.** Give every frame its own display time, so a slow knee-buckle followed by a fast drop, or a pause at the top of a throw, shows in the game.

**Why.** Timing is the part of good motion that still reads at 18 pixels. Today every death frame shows for exactly 0.2 seconds (`presentation/.../motion.gd:37-39`) and walk cycles run at fixed speeds. That flattens any motion-capture or hand-tuned timing. No per-frame timing exists anywhere today.

**How in our game.**
- An optional table of seconds-per-frame in each unit's animation data.
- Step 1: deaths and hits only. View-only work.
- Step 2: walk, run, crawl, reload and throw. This also means updating the native drawing kernel's copy of the timing (`native/rts_core/src/swarm_draw.rs:903-935`), even though that kernel is switched off by default, so the two stay in step.

**Size.** Step 1 small. Step 2 one slice.

**Needs first.** Nothing. A1 benefits most.

**Risks and unknowns.** The code has two sets of cycle speeds (6 frames per second in some places, 10/14/3 in the native copy). Which one players see today must be settled by a code read before step 2.

**Confidence.** Medium-high.

**You decide.** Nothing.

<<<FILE A04_rebuild_legged_machines.md>>>
# A4. Rebuild the remaining legged machines as real walking models

**Idea in one line.** Move the roughly 19 walkers, spiders and robot dogs that are still old pictures onto the same model path as the Colossus, so all of them walk with planted feet, real joints and true hi-def.

**Why.** This is the direct answer to "move like a real mech would". These units have no hi-def at all, and some (the siege walkers) are cloned pictures with painted marks (`tools/art/g71_siege.gd:2-9`). The same rebuild already gave the Colossus and the Exo Mule real joints and a true 2x sheet. Proven recipes exist: the XCOM: The Bureau walker, and Factorio's walking machines.

**How in our game.**
- New model files in `tools/art`, using the existing gait tables (`tools/art/g12_rb.gd`), checked by the existing motion and hi-def checks (`tools/art/anim12_check.gd`).
- Units: siege walker, Lazarus, sapper, brute alpha, ember hound, glass stalker, hive conductor, walker, lancer, spider layer, stalker synth, robot dog, the six burrower-family crawlers, prototype walker, plus four exo suits.
- Batches of 4-6 units, each from web reference research.

**Size.** Multi-slice (about four batches).

**Needs first.** Nothing. A5, A6, A10 and A11 then apply to these units too.

**Risks and unknowns.** It replaces approved art, so each batch needs your approval. Hi-def mech sheets are large (Colossus 52 MB uncompressed at 2x; the heavy mech 117 MB), so about 19 more is a real memory cost to measure.

**Confidence.** High.

**You decide.** Approve each batch. Review the reference images.

<<<FILE A05_foot_dust_on_plant.md>>>
# A5. Foot dust exactly where and when the foot lands

**Idea in one line.** Make dust puff on the frame a foot lands, at that foot, instead of on a free-running timer.

**Why.** Dust that misses the foot looks fake at close zoom. Dust in step with the foot is what sells weight. Today the dust runs on its own timer and alternates sides at a fixed spot (`presentation/view/fx12.gd:556-577`), so it cannot match the walk.

**How in our game.**
- The model already knows where each foot is in each frame. When the sheet is made, save a small "foot lands here" list per frame.
- The effects layer fires dust when the unit enters that frame, at that foot's position.
- Picture-only units keep the timer. Same dust shapes and limits as today. View only.

**Size.** Small.

**Needs first.** Nothing. Covers more units after A4.

**Risks and unknowns.** Dust only shows at close zoom today, and stops in very big battles unless A9 is done.

**Confidence.** High.

**You decide.** Nothing.

<<<FILE A06_walker_gait_polish.md>>>
# A6. Heavier, more real walker steps

**Idea in one line.** Give walkers a curved foot path, a lean toward the lifted side, a short settle on each step, a body that tilts to fit its planted feet, a slower cycle for big mechs, and legs that never stretch.

**Why.** These are the cues that make a machine feel heavy instead of sliding. They come from the published XCOM: The Bureau walker recipe. One real defect to fix: on some walkers the knee is placed in a way that makes the leg bones change length mid-stride (`tools/art/faction_m_lib.gd:111-124`), which looks rubbery.

**How in our game.**
- Tuning in the walker models and the existing gait tables, which already hold sink, roll and pitch.
- Replace the stretchy knee with the fixed-length solver we already have (`tools/art/g12_catalog_models.gd:139-140`).
- Must still pass the motion check (planted feet, three feet down for four legs).

**Size.** Small to one slice.

**Needs first.** Nothing. Covers more units after A4.

**Risks and unknowns.** Changed walks need your re-approval. We copy ideas only, no code, from the outside recipes.

**Confidence.** High.

**You decide.** Approve the changed walks.

<<<FILE A07_soldier_gait_real_numbers.md>>>
# A7. Fix the soldier walk with real human numbers

**Idea in one line.** Make each foot stay on the ground about 60% of a walking step, with a moment where both feet are down, and tune stride and bob from measured human data.

**Why.** Real walking is about 60% foot-down, 40% foot-up. Ours is 50/50 today (`tools/art/g12_fit_figures.gd:393`; `tools/art/g12_roster_models_inf.gd:911-920`), which leaves no moment with both feet down and reads as a float or a march. Runs are already right.

**How in our game.**
- Change the walk share from 0.5 to about 0.6, and make one frame of the six-frame walk a both-feet-down frame.
- Stride, bob and lean measured from the 100STYLE motion set or from Kimodo clips through A2.
- Frame contents only. No native work.

**Size.** Small.

**Needs first.** Nothing (A2 helps with measuring).

**Risks and unknowns.** A six-frame walk limits how much can show. Licence: 100STYLE is CC BY 4.0, so it needs a credit line in the game credits if used (a reading, not legal advice).

**Confidence.** High.

**You decide.** Approve the changed soldier walk.

<<<FILE A08_mocap_soldier_movement.md>>>
# A8. Real human motion for soldier walk, run, crouch and crawl

**Idea in one line.** Drive the soldier's feet, hips and body from Kimodo or motion-capture clips, while the rifle arms stay on our existing poses.

**Why.** Our jointed soldier already takes foot, hip and body targets, so real movement can go in without rebuilding the figure. Kimodo is better evidenced for walking, crouching and crawling than for deaths.

**How in our game.**
- Through the A2 importer. Pick a section of the clip where the start and end poses match, so the cycle loops.
- Arms keep our rifle poses, because Kimodo cannot handle weapons.
- More than six frames per cycle, or uneven frame lengths, needs the native drawing kernel's copy updated (see A3 step 2).

**Size.** One slice, including re-approval of every cycle.

**Needs first.** A2, A3 step 2. Do A7 first: it is the cheap win.

**Risks and unknowns.** Loop seams. Memory if frames are added. Licence as A1; classic CMU motion capture may be used only baked into frames (its terms say the data "may be copied, modified, or redistributed without permission"); never the Mixamo raw files or the non-commercial sets (LAFAN1, AMASS). Readings, not legal advice.

**Confidence.** Medium.

**You decide.** Approve replacing soldier cycles.

<<<FILE A09_animation_lod.md>>>
# A9. Keep full animation on the units you are looking at in huge battles

**Idea in one line.** Above about 700 units on screen, keep turret tracking, smooth turning and recoil for the units that matter: selected ones, ones near the middle of the screen, walkers and tanks.

**Why.** Today all of that switches off at once above about 700 drawn units (`presentation/view/entity_layer.gd:1177, 1512`). So the biggest battles, the ones that should look best, look the stiffest. Rotors already ignore this limit, which shows an exception per unit is workable.

**How in our game.**
- A per-unit test next to the existing limit (selected, distance to screen centre, unit class), with a budget of how many units get full motion.
- View only.

**Size.** Small.

**Needs first.** M1, to size the budget. It keeps A5, A10 and A11 visible in big fights.

**Risks and unknowns.** Frame time. The motion step cost 2.7 ms at the Last Protocol peak, so the budget must be measured, not guessed.

**Confidence.** Medium.

**You decide.** Nothing.

<<<FILE A10_weight_cues.md>>>
# A10. Vehicles that show their weight

**Idea in one line.** Vehicles and walkers dip the nose when braking, squat when pulling away, kick in proportion to the size of the gun, and stop moving in perfect step with each other.

**Why.** Today a vehicle only reacts to its own shots (`presentation/view/veh_anim61.gd:128-162`). Nothing responds to speeding up or slowing down. These small cues are what make a tank read as forty tons.

**How in our game.**
- The view remembers each unit's last speed and adds a small spring offset, the same way recoil works today (`presentation/view/entity_layer.gd:1552`).
- Recoil size set per unit from gun-to-hull size, tuned by eye.
- A small per-unit offset so a column of vehicles does not animate in lockstep (soldiers already have this).
- View only, free-running.

**Size.** Small.

**Needs first.** A9, or it switches off above 700 units.

**Risks and unknowns.** Overdone springs look toy-like. The right amounts are a tuning job.

**Confidence.** Medium (high for the per-unit offset).

**You decide.** Nothing.

<<<FILE A11_smooth_turrets.md>>>
# A11. Smooth turret aiming

**Idea in one line.** Give turrets 16 or 32 aim directions while the hull stays at 8, so guns track targets smoothly instead of jumping 45 degrees.

**Why.** A gun that snaps in 45-degree steps is the most visible sign of a budget game. Factorio's car has a separate 64-direction turret; Brigador uses 128 angles; Age of Empires DE renders 32. Giving whole vehicles more directions costs too much memory (a heavy mech at 32 would be about 1.17 GB), but turret pictures are small.

**How in our game.**
- Turrets are already a separate layer over the hull (`presentation/view/entity_layer.gd:1778-1780`). Give turret sheets their own direction count and render them at 16 or 32.
- Symmetric turrets can be mirrored to halve the cost.
- For all turreted vehicles built from code models. View only.

**Size.** Small to one slice.

**Needs first.** A9, for turret aim in big battles.

**Risks and unknowns.** Mirroring flips baked lighting and one-sided markings. Memory estimated at a few MB per vehicle type.

**Confidence.** Medium.

**You decide.** Nothing.

<<<FILE A12_lit_sprites.md>>>
# A12. Units lit by muzzle flashes, fires and explosions (blue-sky)

**Idea in one line.** Render a depth picture with each unit sheet, work out surface direction from it, and let flashes, fires and explosions light units from the correct side.

**Why.** This is how Brigador gets solid, lit-looking sprites. It speaks directly to "realistic vividness": a night battle where every blast lights the tanks around it.

**How in our game.**
- Output depth in the same step that renders the hi-def sheet. Only possible for the 135 or so units that have code models with hi-def.
- A custom shader on the unit layer with a small list of lights.

**Size.** Multi-slice. Blue-sky.

**Needs first.** M1 and R2 (a baseline, and the batching rules, because a careless version would multiply draw calls).

**Risks and unknowns.** Memory up an estimated 25-50% per unit. Not available for the roughly 190 units without models. It changes the look of the game.

**Confidence.** Medium-low. Start with a one-unit prototype.

**You decide.** Approve the look change.

<<<FILE A13_antennas_cables.md>>>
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
