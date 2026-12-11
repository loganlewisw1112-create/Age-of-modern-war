# G14 fix pass (ORCH, 2026-12-10, after the two-key review)

Each section is the complete fix list for one unit. Sources: the reviewer's file `/home/claude/mach14/reviews/<id>.md`
(read it first, it names the images), the ORCH mask check, and ORCH's own look at the frames. Do these fixes and
nothing else: geometry, poses, frame counts, set names and the approved look stay as they are unless a fix says so.

Both checks must pass when you finish:
- `python3 /home/claude/mach14/verify_unit.py <id>`
- `python3 /home/claude/mach14/mask_check.py <id>` (team-mask coverage; rule in its docstring. The team panels must be
  real panels on the model, as the existing Machine units have them (see how the Harrower template tags its team
  panels), sized so the idle and move sets reach at least 0.5% of the sprite area. Never paint the mask by hand.)
After any change, re-render every set (1x, @2x, masks), the icon, the contact sheet and all GIFs, and add one line per
fix to the unit doc. A copy of every v1 file is in `/home/claude/mach14/backup_v1/` (read-only) for before/after views.

## harrower
1. Previews only (`g14_mach_harrower_preview.py`): the soldier scale figure stands between the claws and the target
   post in showcase.gif, rip.gif and the other attack GIFs. Move it to its own strip at the edge of each panel, clear
   of the unit, its claws at full reach and every stand-in target. Regenerate all GIFs. Do not touch the model or sheets.

## drillfang
1. surface frames 2-5: a dust ball covers the whole body on all 8 facings. Keep the burst, but put the dust and debris
   low, beside and behind the body, thinner and more broken up, so the scorpion's body, claws and tail are readable in
   every frame after the first burst frame.
2. tail_strike: the lunge lies over the head in a soft arc. Extend the strike so the drill tip reaches clearly past
   the claws (about one more tail link of reach), with a visible wind-up before and recoil after.
3. Contact sheet: put both facing rows on one ground baseline per row (place sprites by pivot).

## grinder
1. Team masks are empty on idle and crawl and sparse elsewhere (mask_check FAIL). Add real team panels to the model
   (top of the body shell and the canister cap) so every set where the unit is intact has them.
2. detonate: the leg post only gets a glow crack and a small kink. Make the break unmistakable: the upper leg segment
   shears at the knee joint and folds over to about 45 degrees with torn metal and hanging hoses, the foot pad stays
   planted and tilts. It is crippled, not destroyed: the post still stands.

## borer
1. Team masks are empty on 6 of 9 sets (mask_check FAIL; looks like a bug in the mask step). Fix the mask step and add
   real team panels on the top plate of each body segment.
2. bunker_breach: the "inside" does not read and the Skitters are a few white pixels. Give the bunker stand-in a
   visible interior: draw it as a low concrete box with the near wall cut away at the breach (or the roof slab broken
   open) so the dark interior floor shows, and show the crawlers (dark bodies, orange eyes, same look as in `unload`)
   dropping from the Borer's hatch through the breach onto that floor. Frames 5 and 6 are nearly identical: make each
   frame a distinct beat (cutter through, hatch opens, crawlers drop in, Borer backs out).
3. retreat: check the last frames at facing 1; the body appears to rear up oddly. It should reverse flat and tip
   nose-down as it starts to dive.

## rift
1. Team mask is 0.2% of the sprite (mask_check FAIL). Add real team panels on the wedge deck so idle and move pass.
2. fissure_open / fissure_close: the fissure is about 12 m long but narrow, so it does not read as something that
   blocks a heavy walker. Widen it to about 3 m across at the middle with broken, jagged lips and a visibly deep, dark
   interior (keep the faint cyan glow). Keep the length and the frame-by-frame growth.
3. cut: the keel blade is hidden by the ground. In frames 0-2 show the blade clearly dropping from the belly (raise
   the body on its legs for those frames so the blade is visible before it bites).

## jammer
1. hunker: frames 2-3 show the tines spread outward in an open fan and the pod still up on bent legs; frame 1 merges
   the tines into a block. Make it what the design says: legs fold flat, the pod settles on the ground, the tines
   curve inward and close over the core as a cage, in a clean 4-frame progression.
2. jam_building: give the turret-box stand-in a lit status light and a visible barrel; when the beam hits, the light
   goes dark and the barrel droops. Keep smoke off the barrel so the droop is seen.

## skitters
1. leap_bite: the crawlers gather at the foot of the post. Make at least three of them visibly leap and cling to the
   post at different heights, mandibles biting, with sparks at each bite and not over the whole clump.
2. Contact sheet: the ground lines sit about 50-65 px below the Brute and Spider feet. Place every sprite by its
   pivot so each row shares one baseline.

## wasps
1. Team mask is nearly empty (3 px for 5 drones at facing 1). Put the rotor duct rims or a thorax panel in the team
   mask as real team panels, so each drone shows team colour at 1x. The amber bands stay amber.

## shrike
1. evade_roll: fewer than half the cells have team-mask pixels (mask_check FAIL) because the panels are only on the
   top. Add a team panel on the belly and one on each wing underside.
2. crash: the broken wing panel hangs upright in mid-air and then vanishes. Make it tumble, fall and land near the
   wreck, and stay there in the last frame.

## pavise
1. block: the "rocks and holds" motion is barely visible. On each hit the shield and body rock back visibly (about
   10 degrees and a foot slide), then push forward to hold.
2. death frame 0: the team mask drops to 0-4 px on several facings. Keep the shield banner panel in the mask until the
   shield is torn away.
3. Contact sheet: place every sprite by its pivot so each row shares one baseline with the Brute and Spider.

## mantis
1. Team mask is 0.23% of the sprite in fly and land (mask_check FAIL). Add real team panels on the thorax and abdomen
   top so fly and idle_landed reach at least 0.5%.
2. fire: the target plate is only about 8 m away, which does not read as long range. Remove the target from the cell
   and end the tracer at the cell edge, fading out, so the shot reads as leaving for a distant target; keep the charge
   glow, flash and hard recoil. Put the impact as a separate small effect at the far end of the tracer only in the
   preview GIF if you want to show the hit.
(If `/home/claude/mach14/reviews/mantis.md` exists when you start, also do its should-fix items.)

## mantlet
1. Team masks are empty on every set (mask_check FAIL). Fix the mask step and add real team panels on the wall plates
   (front face) and the carrier's top deck.
2. bash: the "rams behind the wall" are cone-tipped spears pointing backwards, and they do not visibly extend. Make
   them hydraulic rams: cylinders fixed to the carrier's front yoke with chrome rods that run forward to the back of
   the wall. In bash the rods extend visibly (the wall travels about 1.5 m forward of the carrier), hold, then retract.
3. block: show the plates flexing: on each impact the struck plate dips back a few pixels and springs forward.

## warbeast
1. gore: the stand-in target reads like a tank hull. Replace it with a plain generic steel block (a welded box with
   lifting lugs, no turret, no tracks, no barrel). Everything else stays.

## drillfang-pincers (second pass, after the first drillfang fixes are in)
1. The two front pincers are rectangular blocks. Rework only the pincer jaws the way the Harrower's grippers were
   reworked (`/home/claude/mach14/evidence/harrower/grippers_before_after.png`; code in
   `tools/art/g14_mach_harrower_anim.gd`, functions `_claw`, `_blade`, `_teeth`, `_edge_hl`, read-only): each jaw
   tapers to a hooked point, the inner edges carry pointed serration teeth, edges get a steel highlight. Keep the
   blade colour close to the body's gunmetal (darker than the Harrower's pale steel) so the approved Drillfang palette
   does not drift. Hinge pins, rams, arm proportions, poses and frame counts stay.

## drillfang-burrow (third pass)
1. burrow frames 5-7 (and check surface frames 0-1, and tunnel): after the body has gone under, the six foot tips
   stay behind on the ground as black blocks (`/home/claude/mach14/evidence/review/drillfang_burrow_row1_strip.png`).
   Nothing of the machine may be drawn at or above the ground once that part is underground: each leg sinks with the
   body and its foot disappears below the ground plane before the body does. Check all 8 facings of burrow frames
   4-7 and surface frames 0-2 after the fix.

# Round 2 (after the fix-pass review, `/home/claude/mach14/reviews/_fixpass.md`: 26 FIXED, 3 PARTLY, 1 NOT FIXED)

## grinder-r2
1. detonate (reviewer: NOT FIXED, the leg still only leans about 20 degrees, as in v1). The owner's words: the
   Grinder should "take out a leg". Make it unmistakable on every facing: in frames 5-7 the leg is severed at the
   knee. The upper leg segment (with its top block) breaks off, falls and lies flat on the ground beside the stump
   (frame 5 falling at about 60 degrees, frame 6 hitting the ground with a dust puff, frame 7 at rest on the ground).
   The lower stump with the foot pad stays standing, torn metal at the break, two hoses hanging, a few sparks. Open
   frames 5-7 on all 8 facings (`python3 /home/claude/mach14/rev_tools.py facings grinder detonate 7`) and beside the
   v1 frame from `/home/claude/mach14/backup_v1/docs_g14/machine/grinder/` to confirm it is clearly different.

## borer-r2
1. bunker_breach (reviewer: PARTLY, the "backs out" beat is missing: the body is in the same place in frames 5-7).
   In frame 7 the Borer has visibly reversed: its cutter head is fully out of the breach and about 2 m clear of the
   bunker wall, with dirt kicked up at its feet, while the crawlers stay inside on the floor. Frame 6 shows it
   starting to pull back (cutter half out). Keep everything else.

## jammer-r2
1. jam_building (reviewer: PARTLY, the barrel droop is not readable: it is hidden behind the beam in frames 2-4 and
   is a dark stub in frame 5). Give the turret-box a longer, lighter-coloured barrel (steel, with a dark muzzle) that
   points sideways relative to the beam so the beam never covers it; it stays level in frames 0-2, sags in frame 3
   and hangs at about 40 degrees below level in frames 4-5. Keep the status light behaviour.

## mantlet-r2
1. The two cone-tipped prongs sticking out behind the carrier still read as spears pointing backwards (they are the
   rear ground spades). Rework them so they read as spades: a short arm ending in a flat, wide, downward-angled
   blade with a sharp bottom edge, folded up against the rear of the carrier in idle / move / bash / block, and
   dropped into the ground in wall_deploy (where the design says "spades drop"). No backward-pointing cones.
