# AD-46 Glaive Mk II

This is the owner-approved Faction A medium assault drone with **wingtip repulsors**. Use the assets and source in this folder for the game integration. The approved version has two fixed wingtip clevises, independently pitching pods, inboard inner and outer missile rails, and the original twin rear turbines. The earlier underwing repulsor layout is superseded.

## Package map

- `review/` has the final two-minute wingtip flight test, the articulation GIF, and the two-view clearance inspection.
- `native/atlas/` has eight-facing airframe and shadow review atlases at 1× and 2×. The manifest defines cell size, pivot, state order, and facing helper.
- `native/range/` has 1,920 frames per layer at 16 fps, with airframe, ground shadow, wash, and effects separated. The manifest records motion, weapon events, and pose samples. The range is a scripted review sequence.
- `workshop_overlay/tools/art/` has the final model, atlas exporter, range exporter, and articulation review driver. The Glaive and Kestrel scripts included here supply model helpers. These overlays require the existing AoMW workshop.
- `validation/` has mesh clearance and range measurements.

## Approved visual implementation

Keep the Mk II wing and body silhouette, twin rear turbine outlets and their exhaust style, moving recessed optical eye and shutter, intake louvers, differential elevons, dorsal airbrakes, and hinged skid doors and struts. The underwing load remains **four individually visible missiles**, one inner and one outer per side. Attach outboard exhaust to the shared `tip_pose()` transform so it follows the modeled repulsor. Sweep is capped at ±36.7°. The workshop mesh check found approximately 0.36 game-space meters of lateral separation between the outer missile envelope and the tip assembly, sampled across 258 configurations. This is a rendering check.

Preserve the nose cannon, separate weapon effects and ground wash, and rear-deployed visual decoys. The review covers power-up, lift and skid retraction, hover and sensor sweep, banks, rolls, lateral dodges and counterbanks, cannon orbit, all four rail releases, rear decoys, braking hover, skid extension and touchdown. The final video is reference for readability and timing of those beats. It uses an authored path and procedural effects.

## Rebuild

Copy the files under `workshop_overlay/tools/art/` to `tools/art/` in an isolated copy of the AoMW renderer or the appropriate game checkout. Preserve the canonical renderer files. Use the project's Godot 4.7.2 build.

```
godot --headless --path WORKSHOP -s tools/art/glaive_wingtip_atlas_export.gd -- OUTPUT_ATLAS
godot --headless --path WORKSHOP -s tools/art/glaive_wingtip_range_export.gd -- OUTPUT_RANGE
godot --headless --path WORKSHOP -s tools/art/glaive_wingtip_review.gd -- OUTPUT_REVIEW
```

## Claude integration brief

Read the target repo instructions and confirm the intended branch before making changes. Inspect existing aircraft units and normal runtime entry points. Use the final overlay as model source and the native sheets as visual references. Determine the canonical unit ID, scale, atlas schema, shadow compositing and faction tint requirements from the repo. The workshop pose windows and review event times are presentation values. Bind gameplay animations to actual movement, targeting and state events. Prepare a complete directional action atlas if the runtime requires one. Keep the HUD and proving-range choreography out of the unit asset.

Validate a normal spawn and move on a real AoMW map, then a bank, hover, attack, four distinct visual rail releases, rear effect, and landing as supported by the game. Verify pivots and layer alignment at native RTS scale, and visual clearance with four missiles mounted. Submit an isolated reviewable change. Neither production unit registration nor gameplay integration has been performed in this handoff.
