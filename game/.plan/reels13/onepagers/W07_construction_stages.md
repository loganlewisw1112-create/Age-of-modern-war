# W7. Buildings that show their construction, and bases that look lived in

**Idea in one line.** Buildings under construction show frame, scaffold and cladding stages. Finished bases show small signs of life: crew, parked vehicles, lit windows at night.

**Why.** You read build progress on the map, not only on a bar, and a base looks inhabited. You already accepted this kind of work in the living facility (`presentation/view/fac_life7.gd:2-24`) and the base props with lights (`presentation/view/baseprops_layer.gd:1-7`). No outside source was opened for this idea.

**How in our game.**
- Build progress is already in the frame data (`sim/render_snap.gd:13, 59`).
- Stages are picture swaps inside the existing batched unit drawing, never extra shapes, so there is little draw cost.
- Life figures follow the facility pattern.
- Night windows share W3's glow.
- Display only.

**Size.** One slice (stages), plus one slice (life).

**Needs first.**
- The code-built building art.
- Your rule that buildings are sized to the units they train.

**Risks and unknowns.**
- The art count: stages x buildings x facings.
- Clutter in big battles.

**Confidence.** Medium.

**You decide.** How many stages, and whether base life shows in big battles.
