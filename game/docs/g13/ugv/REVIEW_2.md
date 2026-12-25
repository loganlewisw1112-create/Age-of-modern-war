FAIL: 1 blocker remains (#2, the Armor T3 kit is still not visible). There are 3 should-fix items left from the first pass and 2 new should-fix items introduced by the fixes.

Re-check of /home/claude/ugv_out/UGV_Fleet_Handoff (832 files) against review/REVIEW.md, 2026-12-10. The finding numbers below are the ones in REVIEW.md.

## Verifier re-run
I ran it from the package dir: `python3 tools/g13_ugv_verify.py --units art/units --buildings art/buildings --fx art/fx --mbt <repo mbt.png> --spec docs/UGV_FLEET_SPEC.md --defs content/defs_g13_ugv.json`
- It exits 0 with `checks=2229 failures=0`. The output is identical to VERIFY_REPORT.txt.
- Drawn widths are unchanged: L 25 px, M 34–35 px, H 45 px. The MBT is 63 px.

## Status of the first-pass findings
| # | Was | Status | Evidence |
|---|---|---|---|
| 1 | blocker: 5d effects missing | **Fixed** | `art/fx/` has 7 sheets (1x, @2x, masks) and `ugv_fx_manifest.json` with pivots. contact_fx.png shows the airburst, APS flash with its shrapnel cone, interceptor burst, interceptor launch with smoke trail, a looping laser beam, the loiter launch with wings deploying, and the relay blink. None of the frames is empty or broken. |
| 2 | blocker: Armor T3 kit not visible | **Not fixed** | In the `idle_oa` overlays (row 1, f0) I highlighted the overlay pixels at 8×. The L Picket and L Breaker kits are 4 clusters of 2–5 px, dark grey on a dark hull. The only change you can read is one orange pixel on the mast. The "4-tube launcher clusters on both bow corners" do not read even at 8×. The H Breaker APS overlay is 4 single specks (10–16 px a cell) and idle vs idle+oa looks the same at 5–8×. M Picket is the same. The smallest per-cell count (alpha ≥ 128) is 10–19 px for every `_oa`. The verifier's ≥ 8 px (alpha ≥ 1) rule passes them all. Owner rule I8/3b ★ is still not met for Armor T3 on any hull. The weapon T3 kits (`_ow`, 12–71 px) do now read (e.g. the L Picket fire-control head, the H Breaker loiter pod). |
| 3 | wreck looked intact | **Fixed** | Wreck luminance is about 55% of idle on all 9 drones (e.g. 56→32 and 63→37). There are 0 bright cyan pixels, against 958–3606 on idle. By eye the wreck is charred, unlit and has snapped masts. The death frames darken progressively under the fire. |
| 4 | Picket brace had no stabilizers | **Fixed** | Splayed outrigger legs are visible in L Picket brace f5. First-to-last frame change is 58 px (L), 91 (M) and 97 (H). The L Skyward mast also rises and the L Breaker tubes elevate. |
| 5 | L roles indistinct | **Fixed** | contact_fleet.png and the 5× zoom show three distinct tops: L Picket has the MG head, L Skyward has a white EW panel and L Breaker has khaki tubes. They are still small at 1x but now distinguishable. |
| 6 | I14 verifier check weak | **Partly fixed** | `HULL_M <= MAX_HULL_M` is still a check on constants (verify.py:176). The new `MAX_DRAWN_M = 4.5` m at 16 px/m is 72 px, which is **wider than the MBT sprite's 63 px**. So the metre check can never fail when the MBT check (verify.py:181, `w < mbt_w`, 1 px margin) passes, and it adds nothing. The H hull still draws at 71% of the MBT. SPEC.md:40 now presents the 4.5 m cap as proof the hulls are "far smaller than a tank", but the cap is larger than the game's drawn tank (about 3.9 m at the same scale). Fix: assert ratios, e.g. H ≤ 0.75×MBT and L ≤ 0.45×MBT, or lower MAX_DRAWN_M below the MBT's drawn metres. |
| 7 | other verifier checks weak | **Partly fixed** | Added: per-cell kit count, a first-to-last change check for brace/death/launch/jam, wreck darkness and glow, building masks, @2x non-empty, level variants, fx and 1b defs. Still weak: (a) the kit check counts any alpha ≥ 1 pixel and ignores contrast, so #2 passes. (b) `differs()` returns `ok(True)` whenever the two cells have different sizes (verify.py:219-220), so the comparison is skipped rather than failed. (c) defs are checked only against table 1b, not 1c, 3a–3c or 4. |
| 8 | H Picket 2× HMG missing | **Fixed** | `a_ugv_h_picket.weapon_count = 2`, and the verifier checks it. |
| 9 | Bay ruin_l1 == ruin_l2 | **Fixed** | The images are no longer byte-identical. ruin_l2 shows the collapsed slab and lift stumps (contact_buildings "bay ruin_l2 f0"). |
| 10 | undeclared defaults | **Fixed (nit)** | SPEC 1b-2 (SPEC.md:74-81) lists the EW pod radius, radar, sight 8, 60 s techs, power draw and weapon_count. Motor Pool power −40 matches the repo's buildings.json:122. Nit: `_meta.note` cites "section 1d", but the spec section is "1b-2". |
| 11 | 5c-2 details unreadable | **Partly fixed** | Bay (idle_l2@2x): the big "1"/"2" numbers read, the traffic-light housings read, the stair has treads and stringers and is attached, the lift tower frame reads, and the striped wash arch with spray reads. Not changed: on the Works, the transformer fence and hazard plate, lightning rods, high-bay lights, team banner and AGV are still not identifiable, and there is still no safety rail on the Bay L2 roof. New nit: the Bay personnel door with exit sign (5c-2 exit wall) can no longer be seen; the wash arch now sits where it was. |
| 12 | brief §2 stale | **Fixed (nit)** | The §2 heading and note mark the sizes as superseded by §2b. The "Design use" bullets below (BRIEF.md:26-28, "0.6 tile / 1.5 tiles") are still unmarked. |
| 13 | unsourced claims | **Mostly fixed** | URLs were added to every line I flagged. The solar roof is sourced at BRIEF §10:112. The MBT 7–10 m claim is gone and the L size is tagged [D] (SPEC.md:44). I did not open the URLs. Nit: the source for "25,000 missions in August 2026" (BRIEF.md:46) includes a Foreign Policy article dated 2026-04-13, which predates the month it is cited for. Confirm that it supports the claim. |
| 14 | README lists missing review/ | **Fixed (nit)** | `review/REVIEW.md` exists. README.md:24 also lists `REVIEW_2.md`, which is not in the package until this file is copied in. |
| 15 | MBT panel crop bleed | **Fixed** | The contact_fleet.png MBT panel now shows one tank with no neighbouring cells. |

## New issues introduced by the fixes
| # | Severity | What | Evidence | Fix |
|---|---|---|---|---|
| N1 | should-fix | The Works L3 battery pods (the #11 fix) are on the +x door apron, and that is exactly where the Bay attaches. In the common late-game case (L3 with a Bay) the Bay sprite hides them. | I composited works idle_l3 and bay idle_l2 using the manifest pivots, with the Bay centre 6 tiles along +x, i.e. (+192, +96) px at 1x on a 64×32 tile. The Bay covers the pods, chevrons and rollout doors. I also built the layout myself from the manifests, so treat the exact overlap as needing a check in-engine. | Put the pods on the −x end or the long camera-facing side. |
| N2 | should-fix | With the Bay attached, the Works lattice sensor mast (my nit #16) stands inside the Bay footprint and pokes up through the Bay roof, next to the Bay's own relay mast. | Same composite: the Works mast and dish rise out of the Bay roof behind its relay mast. | Move the mast onto the Works plinth, away from the +x end. |
| N3 | nit | The L Skyward `fire` cell grew to 82×55. The other L drones use 28×26. Its fire frames show only a small flash in that large, mostly empty cell. | Manifest `a_ugv_l_skyward.states.fire.cell`; contact_a_ugv_l_skyward.png fire 0–3. | Trim the cell, or document what the extra space is for. |

## Still open from the first pass (not re-raised above)
These are nits #16–#21, minus what is noted here:
- #16 mast location is now N2.
- #17 fire_aux muzzle offsets.
- #18 spec §6 still names `g13_ugv_verify.gd`.
- #19 the viewer still uses Google Fonts.
- #20 effect strings are not machine-readable.
- #21 missing behaviour flags.

## Checked and fine
- File counts: units 612, buildings 152, fx 28 PNGs. These match the README.
- Verifier output matches VERIFY_REPORT.txt.
- Duplicate building masks are only the static team-colour masks shared across idle, burning and doors, which is expected.
- I looked at contact_fleet.png, contact_fx.png, contact_buildings.png and contact_a_ugv_l_skyward.png, plus 5× and 8× zooms of the L Picket, L Skyward, L Breaker, M Picket and H Breaker states and @2x crops of Bay L2 and Works L3. I found no clipping, empty cells or floating parts in the art itself.
