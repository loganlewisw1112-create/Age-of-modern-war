# E10. Impacts that sound like what they hit, and a battle soundscape

**Idea in one line.** Impacts sound different on stone, dirt and water, and a battle background sound swells with how intense the fight is.

**Why.**
- The visuals already differ by surface (`presentation/view/fx61_engine.gd:128-160`, checked).
- The sound only tells armour (a clang) from everything else (one thud for ground and flesh alike) (`presentation/audio/audio_catalog.gd:158-191`).
- The effects code already tracks battle intensity (`fx61_engine.gd:21`).

**How in our game.**
- Add stone, dirt and water impact sounds, chosen by the existing impact types.
- Add three looped battle beds whose volume follows intensity.
- Make them all with the repo's own sound generator (`tools/audio/synth_sfx.py`), so there is nothing to licence.
- Share the loop player with W9 (map ambience).
- Display only.

**Size.** Small (impacts), plus one slice (beds).

**Needs first.** Nothing.

**Risks and unknowns.**
- Generated audio may not meet your bar.
- Limited sound voices.

**Confidence.** Medium.

**You decide.** Generate the sounds, or license recordings?
