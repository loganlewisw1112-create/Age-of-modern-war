PASS WITH ISSUES: 0 blockers, 4 should-fix, 7 nits. The REVIEW_2 blocker (Armor T3 not visible) is fixed. The new I16 lift/deck work is consistent across spec, defs, verifier and guide, but the open deck door does not read at game scale.

Re-check #3 of /home/claude/ugv_out/UGV_Fleet_Handoff (833 files, spec v1.3), 2026-12-10. Read-only.

## Verifier re-run
I ran `python3 tools/g13_ugv_verify.py --units art/units --buildings art/buildings --fx art/fx --mbt <repo mbt.png> --spec docs/UGV_FLEET_SPEC.md --defs content/defs_g13_ugv.json` from the package dir.
- It exits 0 with `checks=2292 failures=0`, identical to VERIFY_REPORT.txt.
- Drawn widths as a share of the MBT's 63 px: L 25 px = 40% (limit 45%), M 34–35 px = 56% (60%), H 45 px = 71% (75%).

## REVIEW_2 items
| Item | Status | Evidence |
|---|---|---|
| #2 blocker: Armor T3 not visible | **Fixed** | 5× zoom of idle / idle+ow / idle+oa, facings 1 and 3, for L Picket, L Skyward, L Breaker, M Picket, M Skyward, H Skyward and H Breaker. Every `+oa` now shows sand tile skirts and side panels plus boxed launchers or APS sensors, plainly different from base. The verifier now counts contrasting pixels (RGB delta > 90, alpha ≥ 128) against the base cell, with minimums of 12/18/24 by hull (verify.py:68-84). |
| Enlarged weapon kits (Picket M/H, Skyward L/M/H) | **Readable** | M Skyward and H Skyward: the white laser turret is clear in both facings. M Picket: a white/red module; it is smallest in facing 3 but visible. L Skyward: the white EW panel. |
| #6 I14 check weak | **Fixed** | `MBT_RATIO = {l: 0.45, m: 0.6, h: 0.75}` is applied to the drawn width (verify.py:33, 202). A missing `--mbt` is now a failure (line 200). Margins are thin: H is 71% against a 75% limit. |
| #7 other checks weak | **Fixed** | The kit check is contrast-based. `differs()` now aligns the two cells on their pivots instead of skipping different sizes (verify.py:236-246). The defs check covers 1b, 1c, 3a and 4a. |
| #11 5c-2 readability | **Mostly fixed** | Bay L2 (idle_l2@2x): the roof safety rail, personnel door with green exit sign, stair with treads, numbers, traffic lights and wash arch are all present. Works: the AGV (orange/black, on the lane) is visible. The transformer fence and lightning rods are still tiny at 1x. |
| N1 battery pods hidden by Bay | **Fixed** | My Works L3 + Bay L2 composite (placed using the manifest pivots, Bay centre +6 tiles along +x) shows the three pods on the long camera-facing side, in full view. |
| N2 Works mast inside Bay roof | **Fixed** | Same composite: the mast stands at the Works/Bay seam on the front corner and no longer rises through the Bay roof. Nit: it is flush against the Bay's −x columns; confirm in-engine that they don't overlap. |
| N3 L Skyward fire cell 82×56 | **Fixed by documentation** | INTEGRATION_GUIDE.md:61 explains it: the cell is the union with the laser in `fire_ow`. |
| `_meta` "section 1d" | **Fixed** | Now reads "section 1b-2". |

## I16 lift / deck judgement
- **Is the deck capacity honest? Yes.**
  - The geometry in g13_ugv_works.gd:740-811 fits the 16×20 m footprint. I checked it with these numbers:
    - Bay rows at x 4.35 / 0.15 / −1.65 / −5.85. Neighbouring rows are 1.8 m apart (back to back) or 4.2 m apart (one bay depth plus a 2.4 m aisle).
    - Bays extend to y ≤ 7.9, with a cross aisle at y 6.2–8.6.
    - The lift is at x 1.6–5.5, y −9 to −5.2, with the landing and queue box in front of it.
    - Every bay noses onto an aisle, the aisles connect through the cross aisle, and the bays avoid the service niche.
  - An L hull (1.6 × 1.3 m) fits a 1.5 × 1.8 m bay. Two L hulls (2.6 × 1.6 m) sweep a 1.53 m radius, which fits the 3.2 m turntable.
  - In `up_l1_l2` frame 3 (@2x, zoomed 3×) I counted 11, 9 and 7 bays in three rows. The fourth row of 5 is partly hidden behind the front parapet and columns, but its visible part matches. Total 32 = 5+7+9+11.
  - `idle_l2` draws 28 parked drones (4 bays left free deliberately), which matches the guide's "partly filled".
- **Spec / defs / verifier / guide: consistent on every 4a value.** All four agree on 12 ground + 32 deck = 44, L-only deck, 6 s trip, 2 L or 1 M per trip, car 3.5×3.4 m, 3.2 m turntable, 2.7×2.6 m door clear, and link radius 24. The verifier asserts deck bays, ground + deck = L2 slots, and trip/capacity. The only gaps are the version labels in S4 and `per_trip.h: 0` (N-c).
- **Stale text:** nothing still says 24 slots. "External lift tower" appears only in the v1.3 change log, as the thing that was replaced. Version labels are stale; see S4.

## Should-fix
| # | What | Evidence | Fix |
|---|---|---|---|
| S1 | **The open deck landing door does not read as a drive-through door at game scale.** It is open in `idle_l2`, the default L2 state. | At 1x, idle_l2 shows the portal as one more dark gap in the row of deck openings, and nothing marks it as a door. At @2x zoomed 3×, it is identifiable only by the yellow dashed turntable circle seen through it. There is one striped jamb (right), no visible header, no LIFT sign and no lit READY bar. The *closed* state (lift_l2 f0–f4) reads better, as a light-grey leaf. Spec 4a:191 promises a framed portal with striped jambs, light curtains, call panel and a READY/HOLD bar. Of these, only the right-jamb stripes and a status dot are visible. | Give the portal a contrasting frame: a header with a lit LIFT/READY bar, stripes on both jambs, and floor light spill or a green landing lamp. Verify it at 1x. |
| S2 | **`lift_l2` frames 1–3 are almost static.** The car's rise and the turntable swing are hidden. | At 1x, consecutive frames change 458, 52, 52, 145 and 471 px. Frames 2–3 (the car at 35% and 70%, turntable at 0.5 and 1.0) show no car anywhere. The glazing is only at deck height, and the ground storey is solid wall with the roll-up door shut. Spec 4a:189 ("glazed outer face so the car is visible from outside") is true only at the deck level. | Glaze the ground-storey part of the shaft face too, or show the car through an open shaft slot, so the ride reads in frames 2–3. |
| S3 | **Emptying a full deck is slow.** This is a design point for the owner ("efficiently capably", I16). | 2 L per trip, 6 s per trip in either direction. 32 deck drones need 16 trips down and 15 empty trips back up: about 186 s (≈3 min) plus boarding before the last deck drone reaches the exit doors. The spec doesn't state this time. | State the full-deck sortie time in 4a and get owner sign-off. Or add capacity: e.g. 4 L per trip without turning (drones skid-steer on the landing), or a second car. |
| S4 | **Stale version labels.** | README.md:7 and :15 say "spec v1.2 … I14 and I15". INTEGRATION_GUIDE.md:3 says "(v1.2)". defs `_meta.source` and `_meta.note` say "v1.2". The spec itself is v1.3. | Change them to v1.3 / I16. |

## Nits
- **N-a: Armor T3 art doesn't match the spec text.** The new kit is drawn as sand reactive (ERA) tiles plus APS/launcher boxes. Spec 3b:157-158 makes reactive tiles the *Armor T2* upgrade (not drawn on the sprite) and gives the L hull smoke and decoys (not APS) at T3. Describe the drawn kit in 3b, or in the manifest `overlay_note`.
- **N-b: the deck-count check reads source, not pixels.** It parses `DECK_COLS` from g13_ugv_works.gd (verify.py:327-331), not the rendered art. The guide says this honestly (GUIDE.md:105). "The art bay count matches" holds only by my manual count.
- **N-c: lift `per_trip.h: 0` isn't in spec 4a.** The spec also doesn't say why M drones ride the lift when the deck takes L only.
- **N-d: first-pass nits claimed fixed are still open:**
  - #17: there is still no `fire_aux` muzzle offset (manifest has only `muzzle`; GUIDE.md:54).
  - #19: the viewer still links fonts.googleapis.com (one `<link>`) while README.md:6 says "works offline". It falls back to sans-serif, so this is cosmetic.
  - #20: research `effect` values are still free text.
  - #21: `rules.link.autonomous` still lacks "finish current move", and the Bay has no "stored drones safe" flag.
- **N-e:** README.md:24 lists `REVIEW_3.md` before it exists in the package.
- **N-f:** The Works transformer fence, hazard plate and lightning rods are still near-invisible at 1x (carried over from #11).
- **N-g:** The H drones pass the MBT ratio at 71% against a 75% limit. Any H redraw that adds about 3 px of width fails it.

## Checked and fine
- File count 833 = 832 + REVIEW_2.md.
- The Bay manifest still has 17 animations. `lift_l2` is 6 frames and `up_l1_l2` is 10, as spec 5c says.
- idle_l2 / lift_l2 at 1x and @2x:
  - f0: car at ground with two L drones visible through the open apron door.
  - f1: doors shut.
  - f4: car at the deck behind the glazing, deck door closed.
  - f5: deck door open, drones driving onto the landing.
  - idle_l2 shows the car up with the door open, as spec 5c says.
- Spec 4 and 4a, 5c and 5c-2 (L2 row), the change log v1.3 and interview I16 are present and agree with the defs `a_ugv_bay.slots / slots_ground / deck / lift`.
- Works + Bay composite: no clashes besides the mast nit.

## Follow-up (re-check 3b)
PASS WITH ISSUES: 0 blockers, 1 should-fix left (S1, partly fixed), and 1 new nit. S2, S3 and S4 are fixed.

Verifier re-run with the same args: `checks=2293 failures=0`.

| Item | Status | Evidence |
|---|---|---|
| S1: open deck door doesn't read | **Partly fixed (still should-fix)** | In idle_l2 at 1x (full frame, and a 3× crop of the shaft corner), the portal now stands out from the other deck openings. It has a pale lit interior, a cyan line on the left jamb, and red/amber/green lamps on the right jamb. The other openings are dark with parked drones. **Remaining problem:** the *open* state (idle: a pale panel with faint dotted turntable lines) looks very close to the *closed* leaf (lift_l2 f0–f4: a plain pale-grey panel). At 1x, open and closed are both a light rectangle. The header is hidden behind the roof edge, as the note says. Fix: make the closed leaf contrast, e.g. dark steel or hazard-striped, or give the open state a dark floor with a lit turntable, so open and closed are distinct at 1x. |
| S2: lift_l2 mid-ride frames static | **Fixed** | The apron side is now a mesh roller grille under a glazed transom. In the 3× crop the car is visible in every frame: f0 at ground with two L drones, f1 grille shut, f2 rising in the shaft, f3 near the top, f4 at the deck behind the glazing, f5 drones driving onto the landing. 1x frame-to-frame changes by my metric (any channel > 30) are 248, 301, 236, 260 and 455 px, so the smallest is 236, above the verifier's 150 px floor. |
| S3: deck drain time unstated | **Fixed** | SPEC.md:192 now states 16 trips down plus 15 empty returns ≈ 186 s, calls the deck a reserve store with the 12 ground slots as fast-sortie stock, and leaves a faster trip or a second car as an owner call. The change log at :314 records it. Stats are unchanged. |
| S4: stale v1.2 labels | **Fixed** | `grep v1.2` over README, the guide, the defs and every manifest finds nothing. README.md:7 and :15, INTEGRATION_GUIDE.md:3 and defs `_meta.source` now say v1.3 / I16. |
| N-a: Armor T3 art vs spec | **Fixed** | SPEC.md:219: the overlay is drawn as the full T3 fit, i.e. T2 reactive tiles plus smoke/decoy launchers on L and APS on M/H. |
| N-c: per_trip M/H | **Fixed** | SPEC.md:190: M rides only for deck service visits and never parks there. No H, because a 3.5 × 2.2 m hull cannot turn on a 3.2 m turntable. |

New nit: README.md:7 says "v1.3, owner-approved", but SPEC.md:3 records approval only for v1. The I16 redesign and the drain-time owner call (SPEC.md:192) are not yet approved. Say "v1.3, pending owner review of I16".

Still open from N-d (not part of this fix round): the `fire_aux` muzzle, the Google Fonts link in the viewer, free-text `effect` strings, and the autonomous and stored-safe flags.
