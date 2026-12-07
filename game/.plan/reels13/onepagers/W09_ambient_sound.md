# W9. The map sounds like its ground

**Idea in one line.** Background sound for where the camera is: wind over open ground, rivers, birds in woods, crackle near fires, and a hush before a storm.

**Why.** The map feels alive, and you hear a storm before you read about it. There is no ambient sound today; the sound code plays only battle sounds, radio, engines and clicks (`presentation/audio/audio_director.gd:1-11`). No outside source was opened for this idea.

**How in our game.**
- The sound director counts ground types in view, fires (`sim/render_snap.gd:17`) and storm state, then blends a few loops.
- Loops are made with the existing in-house sound generator (`tools/audio/synth_g7.py`), so there is nothing to licence.
- Display only.

**Size.** Small to one slice.

**Needs first.** Nothing. Richer with W1 and W5.

**Risks and unknowns.**
- It competes with battle sounds for the limited sound voices.
- Constant sound can tire players.

**Confidence.** Medium-high.

**You decide.** Nothing.
