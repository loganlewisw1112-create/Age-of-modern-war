# E2. A small camera shake for big blasts, with comfort settings

**Idea in one line.** Near big explosions the camera shakes briefly by sliding the picture, with no rotation. A comfort settings group controls shake (off, low, normal), flash strength and the screen-edge darkening.

**Why.**
- A big blast you don't feel is a big blast you don't notice.
- Today shake exists only in Last Protocol's finale (checked).
- A well-known "trauma" method makes shake build and fade naturally (opened: https://roystan.net/articles/camera-shake/).
- Accessibility guidelines say to avoid sudden unexpected movement and to offer a way to turn off background movement (opened: https://gameaccessibilityguidelines.com/full-list/). None names screen shake; applying them to shake is our reading.

**How in our game.**
- One owner for the camera offset, adding Last Protocol's shake and blast shake together. Today the Last Protocol layer resets the offset every frame (`presentation/view/atmo71_layer.gd:73-80`).
- Fed from shell landings, destructions and bomb landings in the effects layer (`presentation/view/fx_layer.gd:433, 449`, and `_bomb_landed` further down), timed to when the blast is drawn landing, not to when the damage is applied (see E11).
- Damped when the fight is already intense.
- Sliding only, no rotation: rotation would probably make the pixel art shimmer (the reviewer's reasoning).
- Default low. Off while you drag a selection box.
- Display only.

**Size.** Small.

**Needs first.** Nothing.

**Risks and unknowns.** Motion comfort, and selection accuracy.

**Licence.** The article's code licence is unclear, so we write our own (about 20 lines).

**Confidence.** Medium-high.

**You decide.** The default shake level.
