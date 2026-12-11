# G14 fix-pass check (rev-4, 2026-12-10)

Two-key check of every item in FIXES.md. Images are under /home/claude/mach14/evidence/review/.

## Results

| unit | fix item | result | image | note |
|---|---|---|---|---|
| harrower | 1 soldier scale figure clear of unit/claws/targets in GIFs | FIXED | harrower_gif_showcase.png, harrower_gif_rip.png, harrower_gif_hit.png | soldier now stands alone at the left edge of each panel; clear of claws at full reach and of the post / debris. All 35 sheet PNGs byte-identical to backup_v1 (model untouched, as required). |
| grinder | 1 real team panels, masks on intact sets | FIXED | grinder_idle_mask.png, grinder-mask2.log | mask_check PASS: idle 32/32 cells 3.26%, crawl 64/64 3.30%, arm/emp/death all cells; v1 was empty. Panels are small at 1x (6 px at facing 1 frame 0 in the mask view) but present on the body top. |
| grinder | 2 detonate: leg shears at knee, folds ~45 deg, torn metal, hanging hoses, pad tilts, post stands | NOT FIXED | grinder_detonate_v1_vs_v2_f0_6_7.png, grinder_detonate_row1_strip.png | frames 6-7 vs v1 are almost the same: the upper segment leans ~20 deg (same as v1) with the glow crack; the only change is a few thin white/cyan strands at the knee. No shear, no 45 deg fold, foot pad flat. Post still stands (that part is met). |
| borer | 1 mask step fixed + team panels on segment top plates | FIXED | borer_move_mask.png, borer-mask2.log | mask_check PASS, every non-exempt set has mask cells (idle 2.07%, move 2.06%, breach 64/64); panels are thin bars on each top plate. |
| borer | 2 bunker_breach: visible interior, crawlers drop through breach onto floor, distinct beats | PARTLY | borer_breach_f4-7_v2top_v1bottom.png, borer_bunker_breach_row1_strip.png | now an open-top concrete box with a dark interior floor; crawlers (dark bodies, red-orange eyes) drop through the hole in f6 and stand on the floor in f6-f7; f5 and f6 now differ. Missing: the "Borer backs out" beat - its body is in the same place in f5, f6 and f7. |
| borer | 3 retreat facing 1: reverse flat, tip nose-down, no rear-up | FIXED | borer_retreat_f3-5_v2top_v1bottom.png | v1 f5 reared steeply tail-up; v2 f5 stays low and dips the nose into a dark hole. |
| rift | 1 team panels on wedge deck, idle/move pass | FIXED | rift_idle_mask.png, rift-mask2.log | idle 2.69%, move 2.78% (v1 0.2%); mask sits on the deck stripes. |
| rift | 2 fissure ~3 m wide, jagged lips, deep dark interior, faint cyan, same length/growth | FIXED | rift_fissure_open_row1_strip.png | f7 gap is ~60 px across at @2x (~3 m), black interior, broken rock lips, grows frame by frame. Glow is a bright cyan streak rather than "faint" (note only). fissure_close not opened separately. |
| rift | 3 cut f0-2: keel blade visible dropping from belly | FIXED | rift_cut_row1_strip.png | pale keel blade shows under the nose in f0-f2 before it bites in f3. |
| jammer | 1 hunker: legs fold, pod settles, tines curve in and close as a cage, clean 4 frames | FIXED | jammer_hunker_row1_strip.png, jammer_hunker_f3_facings.png | f0 tines up/open -> f1 closing -> f2-f3 curled dome cage over the core; pod is on the ground from f2 on all 8 facings. Notes: legs tuck up beside the pod (arched) rather than lying flat; f2 and f3 are almost the same. |
| jammer | 2 jam_building: lit status light + visible barrel; light goes dark and barrel droops; no smoke over barrel | PARTLY | jammer_jam_target_zoom.png, jammer_jam_building_row1_strip.png | light is green f0-f2, orange f3, dark f5 (works). Barrel clear in f0-f1, then hidden behind the beam f2-f4; in f5 only a dark stub remains on top - no readable droop. Smoke is beside the box, not on the barrel (met). |
| mantlet | 1 mask step fixed + team panels on wall plates and carrier top deck | FIXED | mantlet_idle_mask.png, mantlet-mask2.log | every set PASS (idle 4.42%, all cells); wall-plate panels are clean bars. Note: the top-deck panel is only 2 tiny marks in the mask at facing 1. |
| mantlet | 2 bash: hydraulic rams (cylinders on front yoke, chrome rods to wall back), rods extend ~1.5 m, hold, retract | PARTLY | mantlet_bash_f3facing_v2.png vs mantlet_bash_f3facing_v1.png, mantlet_bash_row1_strip.png | new: in f2-f3 (facing 3) the wall moves forward off the carrier and pale chrome rods show in the gap, back in f5. Not done: the cone-tipped spears pointing backwards at the rear are still there, same shape as v1, so the old "spear" read remains. |
| mantlet | 3 block: struck plate dips back and springs forward | FIXED | mantlet_block_row1_strip.png | the struck plate sits a step behind its neighbours in the hit frames (f1, f3, f4) and is flush again after. The movement is small, a few px at 1x. |
| warbeast | 1 gore target -> plain welded steel block with lugs, no turret/tracks/barrel | FIXED | warbeast_gore_row1_strip.png | plain dark welded box with seam lines and small top fittings; no turret, tracks or barrel. Box is lifted and tossed in f4-f5. Lifting lugs are small at 1x. |
| mantis | 1 team panels on thorax/abdomen; fly and idle_landed >= 0.5% | FIXED | mantis_fly_mask.png, mantis-mask2.log | fly 0.97% (64/64 cells), idle_landed 1.84% (32/32); v1 0.23% with empty cells. 17 px at facing 1 frame 0 in fly (v1: 6). Item 1 also covers the only should-fix in reviews/mantis.md (the rest are notes). |
| mantis | 2 fire: no target in cell, tracer to cell edge and fading; keep charge glow, flash, recoil | FIXED | mantis_fire_row1_strip.png | no target plate; f3 tracer runs to the cell edge, f4 is a short fading segment near the edge; charge glow on the lance f0-f2, muzzle flash f3, dust/recoil f4. |
| skitters | 1 leap_bite: >=3 crawlers leap and cling at different heights, sparks at each bite | FIXED | skitters_leap_f2-4_zoom.png, skitters_leap_bite_row1_strip.png | f3-f4: one crawler high on the right near the cap, one mid-left at the band, one low right, the rest at the base; spark bursts sit at those bite points. Note: at 1x the clinging crawlers merge into a busy tangle; it reads best at @2x. |
| skitters | 2 contact sheet: sprites placed by pivot, one baseline per row | FIXED | skitters_contact.png | both rows: Skitters feet sit level with Brute/Spider feet (row 1 ~y250, row 2 ~y545 at display scale); the 50-65 px gap is gone. |
| shrike | 1 evade_roll: belly + wing-underside team panels; mask on most cells | FIXED | shrike_evade_roll_f2_facings.png, shrike-mask2.log | evade_roll 46/48 cells with mask, median 1.05% (v1: under half the cells). Belly/underside panels show on the rolled facings 2-4. |
| shrike | 2 crash: broken wing panel tumbles, falls, lands near wreck, stays in last frame | FIXED | shrike_crash_row1_strip.png | f1 panel flies up-left at an angle, f2 edge-on tumbling, f3 flat on the ground left of the wreck, f4-f5 still lying beside the wreck. |
| wasps | 1 team panels on rotor duct rims / thorax so each drone shows team colour at 1x; amber stays | FIXED | wasps_hover_mask.png, wasps-mask2.log | every one of the 5 drones has its own mask mark (26 px at facing 1 frame 0, v1: 3 px); the amber bands are still amber. |
| drillfang | 1 surface f2-5: dust low/beside/behind, body/claws/tail readable after first burst | FIXED | drillfang_surface_row1_strip.png, drillfang_surface_f3_facings.png | f1 is the burst (dust over the rear); from f2 on the dust is low, broken puffs and rocks under and behind; body, claws and tail clear in f3 on all 8 facings. |
| drillfang | 2 tail_strike: tip reaches past claws (+1 link), wind-up and recoil | FIXED | drillfang_tail_strike_row1_strip.png | f1 tail cocked high (wind-up), f3-f4 drill tip strikes the ground in front of the claws with dust, f5 tail back up (recoil). Reach past the claws is clear but modest at facing 1. |
| drillfang | 3 contact sheet: one baseline per row (by pivot) | FIXED | drillfang_contact.png | feet of every sprite sit level with Brute/Spider in both rows. |
| drillfang-pincers | 1 jaws taper to hooked points, pointed inner serrations, steel edge highlight, gunmetal colour | FIXED | drillfang_idle_f0_facings.png, drillfang_surface_f3_facings.png | jaws are no longer blocks: tapered hooked tips with a steel highlight on all facings; the teeth show when the jaws are open (surface f3 facings 3-6) and are hard to see when closed at 1x. The colour stays close to the body gunmetal, so the palette has not drifted. |
| drillfang-burrow | 1 no foot tips / machine parts at or above ground after body is under (burrow f4-7, surface f0-2, tunnel) | FIXED | drillfang_burrow_row1_strip.png, drillfang_burrow_f6_facings.png, drillfang_surface_f0_facings.png | burrow f6-f7: only the dirt mound and dust on all 8 facings, no black foot blocks (v1 issue gone). In f5 (facing 1) only the tail tip is still going in. Surface f0: mound only. Note: 1-px dark strokes stick out of the mound edge on some facings (f0 facings 0, 3, 7). They look like mound cracks, not feet, but are worth a glance. Tunnel was not opened (NOT_EXECUTED). |
| pavise | 1 block: shield/body rock back ~10 deg with foot slide on each hit, push forward to hold | FIXED | pavise_block_row3_strip.png | facing 3: the shield and body lean back on the hit frames (f1, f3, f4) and come upright again (f2, f5). The foot slide is too small to confirm at this scale. |
| pavise | 2 death f0: banner panel stays in the mask until the shield is torn away | FIXED | pavise-mask2.log; mask-sheet pixel count, death f0 per facing [27,31,22,6,16,23,16,9] | no facing is at 0-4 px any more; the lowest are facing 3 (6 px) and facing 7 (9 px), the side views where the banner is edge-on. death set 48/48 cells PASS. pavise_death_f0_facings.png was rendered but not opened. |
| pavise | 3 contact sheet: by pivot, one baseline per row with Brute/Spider | FIXED | pavise_contact.png | all sprites in each row sit on the Brute/Spider foot line. |

## Regressions (fix broke something that was fine)
None found. What I compared:
- harrower: all 35 sheet/mask PNGs are byte-identical to backup_v1 (preview-only fix, as required).
- grinder detonate, borer bunker_breach/retreat, mantlet bash: v1 and v2 side by side (images above). Nothing that was fine got worse.
- After the mask work, every unit's mask_check PASS shows no set lost its mask.
- No writes outside g14 in the game repo (`git status --porcelain | grep -v g14` is empty).

## Harrower gripper (owner request: sharper grippers)
harrower_rip_f1_facings.png and harrower_idle_row2_strip.png: yes. On all 8 facings in rip f1 each jaw tapers to a hooked point, the inner edges carry distinct pointed saw teeth, and the edges have a pale steel highlight. In idle (closed, facing 2) the jaws still read as pointed, curved hooks with teeth showing in the gap. No blunt or rounded jaw ends were seen.

## Checks per unit (rev-4 logs in evidence/review/<id>-verify2.log and <id>-mask2.log)
| unit | verify_unit | mask_check |
|---|---|---|
| harrower | VERIFY harrower PASS checks=147 | MASKCHECK harrower PASS |
| grinder | VERIFY grinder PASS checks=147 | MASKCHECK grinder PASS |
| borer | VERIFY borer PASS checks=163 | MASKCHECK borer PASS |
| rift | VERIFY rift PASS checks=147 | MASKCHECK rift PASS |
| jammer | VERIFY jammer PASS checks=131 | MASKCHECK jammer PASS |
| mantlet | VERIFY mantlet PASS checks=115 | MASKCHECK mantlet PASS |
| warbeast | VERIFY warbeast PASS checks=131 | MASKCHECK warbeast PASS |
| mantis | VERIFY mantis PASS checks=131 | MASKCHECK mantis PASS |
| skitters | VERIFY skitters PASS checks=115 | MASKCHECK skitters PASS |
| shrike | VERIFY shrike PASS checks=115 | MASKCHECK shrike PASS |
| wasps | VERIFY wasps PASS checks=115 | MASKCHECK wasps PASS |
| pavise | VERIFY pavise PASS checks=115 | MASKCHECK pavise PASS |
| drillfang | VERIFY drillfang PASS checks=163 | MASKCHECK drillfang PASS |

## NOT_EXECUTED
- Units: none. All three late units (b-wasps-3, b-pavise-3, b-drillfang-4) had posted `done` before I reviewed them.
- Views not opened: rift fissure_close; drillfang tunnel; pavise_death_f0_facings.png (I used mask pixel counts instead); per-facing views of the GIFs other than harrower's; mask images for jammer, warbeast, skitters, shrike, pavise (I relied on the mask_check logs, since those units had no mask fix or I checked the mask by log only).
- relay: skipped (no fixes).

## Totals
FIXED 26 / PARTLY 3 / NOT FIXED 1 (30 items).
