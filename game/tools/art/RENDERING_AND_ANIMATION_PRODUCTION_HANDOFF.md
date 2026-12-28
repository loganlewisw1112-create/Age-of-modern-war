# AoMW rendering and animation production handoff

This records what worked in the Prism Support Specialist production test, what failed, and how to apply the lessons to future AoMW assets. Prism was a capability test. Its design and role are not a roster commitment. Treat the approved reaction previews as a quality reference for the workflow.

## Sources and verified artifacts

- `AoMW_Renderer_Handoff.zip` contains the canonical Godot workshop and the independent Python preview backend. Read the handoff's START_HERE, workshop README, and ANIM12, MOTION12, and REBUILD12 contracts before building an export.
- `Prism_Support_Specialist_Full_Reference.jpg` is the uncropped reference export.
- `AoMW_Prism_Specialist_Native.zip` contains the dedicated Prism model, native 1× and 2× sheets, masks, manifests, and review exports. The model atlas has 8 facings and 15 frames per facing.
- `AoMW_Prism_Two_Hit_Brace.zip` is the accepted motion-direction example for two readable impacts, a chest clutch, a backward reach, and a physical settle.
- `AoMW_Prism_Constrained_Reactions.zip` is the newest reaction set. It contains review GIFs, 1× frames, review-angle frames, validation, and the model and reaction GDScript. It supersedes earlier reaction reels for neck behavior.

## Design from an ask or reference

1. Resolve the unit's game role before modeling. Ask one concise question at a time when the owner requests that workflow. Establish faction, platform, function, tech level, silhouette, and the one action that sells the role. Generate an original design around those essentials.
2. Open and inspect supplied references before pitching resemblance. Show the full image if asked and confirm the head, equipment, or other critical reference regions are visible. Record the exact reference and which features you used. Identify where side, rear, underside, and hidden parts require original interpretation. When the request depends on exact unseen geometry, get a turnaround or a source model.
3. Block out proportion and pose as real geometry in AoMW coordinates, using +X forward, +Y right, +Z up for workshop meshes. Use reusable solid primitives, lofts, and materials. Where motion matters, make sure the articulated parts have distinct geometry and local transforms. A shared infantry mesh can establish scale, but a specialist needs a dedicated silhouette and equipment placement before approval.
4. Test the actual 1× silhouette before adding small details. Choose two or three cues that survive at game zoom. Prism used helmet value contrast, asymmetric optics, and a pack antenna. Seams and fasteners are useful at 2× or in close-up. Design for game-scale contrast, component separation, and readable negative space. Treat the reference as design input and native exported sprites as the evidence for approval.
5. Show representative front, side, and rear views and one gameplay-scale frame beside a rerendered close-up. Label magnification and native density accurately. Use the project renderer for sprite claims. Image generation can help explore an art direction when requested, but earlier image-generated attempts in this test looked like a product shot or concept illustration and failed the renderer requirement.

## Build motion before expanding the clip list

Prove one representative action at actual game scale first. Establish load-bearing foot contact, torso and pelvis weight shift, believable arm work, the transition, and a clear settle. Give the owner both normal-speed and slow-motion review views. Earlier 32-clip batches multiplied the same stiff pose logic. Repeatedly adjusting a passive capsule ragdoll also produced interchangeable crumples. Larger impulses and extra states did little for the silhouette or sense of weight.

Use a hybrid rig where it serves the action:

- Give each movement a readable cause and response. For a recoil, use a brief directional shoulder and torso response. Let the hand acquire its target with a timing offset and an anatomically plausible elbow pole. Use foot plant or a short compensating step to show where the weight is going. For gait, hold the loaded foot in world space through stance and let the pelvis travel over it while the other leg swings.
- Drive joint targets with authored timing, IK, or suitable human performance reference for deliberate actions. Recoil, a hand finding the chest, and releasing to brace are distinct beats. A simultaneous arms-up pose looks mechanical. Animation variation should change stance, lead side, timing, joint targets, and landing geometry when those differ in the game.
- On a fall handoff, seed the rigid bodies with the outgoing pose and the linear and angular velocities derived from consecutive authored poses. This preserves momentum and reduces jumps between driven and physical motion. A planted-foot locomotion-to-fall test had zero lead-foot drift before release. The release tick and motion tuning were prototype decisions, not universal defaults.
- For a procedural brace, derive the target from the shoulder, travel direction, fall speed, reach, and floor height. Limit reach and force, let each side respond at its own time, and fade the controller after contact or as torso height drops. Maintain actual body and environment collision shapes. Log what was measured. A wrist reaching a floor-height threshold is not direct evidence of simulated palm contact force.
- Anchor visual geometry to the correct physical joint. The early helmet appeared to roll loosely on the ground. The successful fix used a constrained neck with damping, a visible collar, and a helmet transform sharing the torso neck anchor. The render clamp stayed within 13° relative rotation across the eight reviewed clips. This was a visual target chosen for that rig, not an anatomical specification. Inspect all terminal poses with the new constraint.
- Make particles serve the action. In the test, two separate bursts and transient impact accents clarified timing. Floor marks followed simulated particles. Keep effects compact enough to preserve silhouette and preserve alpha margins. Light, rifle-class, and heavy impacts were stylized presentation tiers. The previews made no quantitative caliber or injury claims.

Use observed human movement or permissively licensed motion data as a benchmark for timing and contact where available. Check redistribution and commercial use terms before shipping any capture. Ubisoft's DReCon and Ragdoll Motion Matching were useful technical references for the blend of human motion intent and physical contact. Their LAFAN1 data license is noncommercial and no-derivatives. The Prism test used original posed motion and procedural physics. It did not use imported mocap.

## Native build workflow

Use the source-locked canonical Godot REBUILD12 workshop with the game-pinned Godot version. The test ran headless with Godot 4.7.2. Preserve the canonical renderer and work in an isolated copy with additive model lanes and baseline additions. Read the entry's frames, facings, pivots, and masks from the native manifest. Keep review-only drivers and custom simulation outside the runtime catalog until integration.

The canonical sprite workshop can generate native atlases, masks, and metadata for a new overlay. The Prism motion reel used a separate headless review driver that captured renderer frames from the custom pose and physics scene. That distinction matters. A transparent frame sequence or GIF is a useful review artifact. A full ANIM12/MOTION12 integration also needs the runtime action catalog, trigger and duration semantics, facing order, pivots, effect layers, and a verified in-game playback path.

The Python preview backend is useful for fast shape studies and true-density rerasterization. It has separate projection and shading behavior. Use the native workshop for game-facing render claims and the actual game to check parity and presentation. Keep stable file and unit IDs and version new approval candidates explicitly.

## Review and validation

| Gate | Review evidence |
|---|---|
| Design approval | Original silhouette and reference choices, with native gameplay preview and close-ups |
| Motion approval | One representative action at normal speed and slow motion, with gameplay scale visible. Inspect anticipation, foot plant, silhouette, contact order, and settle |
| Simulation check | Log handoff timing, body contacts or measured proxies, final motion, and relevant joint limits. Check for sliding, disconnected mesh, and floor penetration |
| Render check | Read atlas and manifest dimensions, verify pivots and transparent borders, and scan every selected frame for clipping. Check visually at 1× as well as high density |
| Production export | Supply native PNGs, masks where applicable, source overlay, manifest, validation, and a clickable review reel. Distinguish game atlas frames from enlarged review renders |
| Live-game approval | Verify the exact game project and version, bind events and facings, check compositing on a real map and systems behavior, and obtain owner approval before changing tracked game content |

The final reaction review contained eight clips, 77 frames per clip in each of two views, and 1,232 unclipped frame images. The model atlas and those reaction previews are separate outputs. The full directional reaction atlas, live-game bindings, and actual-map visual acceptance remained open when the test ended.

## Next test with the highest value

The infantry test exercised body mechanics and physics handoff. A useful complementary test is a heavy tracked Faction A escort vehicle. Prove one drive-to-stop-to-deploy sequence before filling out the state catalog. Render tracks and wheels from travelled distance, show suspension settle, confirm independent hull and turret pivots if relevant, and make the rear troop ramp and passenger exit timing read from the actual RTS camera. A game-ready acceptance test should include real-map playback of one approved sequence through the normal AoMW runtime entry point.
