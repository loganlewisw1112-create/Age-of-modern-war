# R4. Warm up art and shaders behind the loading screen

**Idea in one line.** While the match loads, load the hi-def sheets of every unit type in the match and draw every shader once, so nothing hitches when a unit first appears.

**Why.** Our renderer cannot precompile 2D shaders; it has to draw them once (Godot's documentation). Hi-def sheets load the first time a unit type is seen (`presentation/view/batch_art.gd:46`). Both cause a stutter mid-battle.

**How in our game.**
- At match load, walk the match's unit list, cache normal and hi-def sheets, and draw one off-screen frame of each shader.

**Size.** Small.

**Needs first.** Nothing (M1's per-frame log confirms the stutter is gone).

**Risks and unknowns.** Longer loading and more memory up front: a hi-def mech sheet is 52-117 MB uncompressed. The size of the stutter today is unmeasured.

**Confidence.** High that it is cheap; gain unmeasured.

**You decide.** Nothing.

