# W12. Trees and grass sway in the wind

**Idea in one line.** Trees and tall grass sway near the camera, harder in storms, and stay still at far zoom.

**Why.** A still map reads as dead, and motion shows the wind. A free wind-sway shader exists under CC0 (opened: https://godotshaders.com/shader/2d-wind-sway-tree-grass-motion-shader/).

**How in our game.**
- Trees are drawn in the same batched layer as units (`presentation/view/entity_layer.gd:2-3`), so a shader there would sway the units too.
- Two options, both untested:
  - give trees their own layer, which can break the front-to-back order with units;
  - sway only the tree pictures, inside the drawing setup the layer already uses.
- Wind strength comes from W4 or the storm state. Display only.

**Size.** Small to one slice.

**Needs first.** W4 (optional).

**Risks and unknowns.**
- Draw order.
- Draw calls in our renderer.
- The shader is untested on Godot 4.7.

**Licence.** CC0 (no conditions), or our own code.

**Confidence.** Low-medium.

**You decide.** Nothing.
