Verdict: REJECT (B-096 itself is fixed and the boring film passes; the new facing rule behind it makes a vehicle crab sideways through real 90-degree turns, in G13 and G12 bunker floors: finding 3 / B-102)

# LOG-01a portal, fix round fx47 (B-096) and dbg1: art director review (ad18)

Reviewer: ad18. I drew none of this art. Build 7cd30e7b (`G13_Dev/verify/game`), compared with `G13_Dev/base/game` (G12). Date 2026-12-17.
Bar: `docs/G13_SCOPE.md` scope rule 4, `docs/g12/MOTION12_CONTRACT.md` (section 2: wheels roll without slipping; owner note "ground vehicles more realistic movement animations"), AGENT_RULES "Art", the owner's approved art. Nothing here is owner approval.
My scripts, crops and logs are in `RUN/tmp/ad18/`. Guard nudge at call 37: this review ends at item 3; items 2 (infantry) and 4 were not reached (see NOT VERIFIED).

## Findings

1. **PASS. B-096 is fixed: no flat side-view pop in the boring film.** `RUN/evidence/s1/fx47-boring.png` (24 frames), frames `RUN/tmp/fx47/fx47boring/enter-000..023.png`, read at 2x in `RUN/tmp/ad18/m_0_3.png`, `m_4_7.png`, `m_8_16.png`, `m_17_23.png` (`crops.py`).
   - Frames 000-007: the Leviathan faces NE (into the eye) in every frame: round drum, cutter ring toward the bore, backup deck behind. Frames 003-004 are the side step: the hull slides screen-right onto the eye axis with no change of facing. No frame shows the screen-horizontal side elevation (row 7).
   - `fx47-boring-faces.log` agrees: drawn face -1.571 (row 6) in all 24 samples, while the sim face is -0.983 in samples 3-4.
   - Frames 008-023: the machine sits in the ring, NE, boring 0/30 to 13/30 tiles. Pixel diffs in the machine box between frames are 1.9k-4.8k px each (`RUN/tmp/ad18` diff run), so the work keeps moving; nothing pops.

2. **PASS. B-077, B-078, B-079 still hold in fx47-boring.png.**
   - B-077: hull, drum, tracks and deck are solid and crisp in all 24 frames; no floor, lane paint or belt shows through, nothing doubled.
   - B-078: the grey west door leaf stays behind the drum in frames 003-007 (`m_4_7.png`), never drawn over it.
   - B-079: facing the eye in every frame (finding 1).
   - B-087 (shadow over the gantry leg, frame 000-001) is still there; DEFERRED cosmetic, not re-logged.

3. **MUST-FIX (major, motion; G13 and G12). The B-096 facing hold makes an IFV drive whole legs sideways and pivot after it stops.** Logged as B-102.
   - Film: `RUN/tmp/ad18/film_ifv.gd` + `run.sh` (cut from revc7 film6 atlas mode, real `understrike_order` moves, windowed). IFV on B1 of a new entrance, same sim in both trees (ufp and ufacing identical every sample). Logs `RUN/tmp/ad18/ifv_v.out` (7cd30e7b, has_faces true) and `ifv_b.out` (base G12); crops `ifv_v/`, `ifv_b/`; sheets `leg1.png`, `leg2.png`, `leg3.png` (V row = 7cd30e7b, B row = G12).
   - **Leg 2, 90-degree turn south** (`leg2.png`, V100-V116): order at t222; the sim heading goes 1.438, 1.571, 1.951 along the path (each step more than FACE_SAME 0.1 rad apart, so the candidate restarts every waypoint). The drawn face stays 0.559 for the whole 3-tile drive (t222-t236): the IFV travels screen down-left with its nose screen down-right, about 80 degrees off its path. It stops at t236 and only then turns on the spot, t244-t256. The turn starts 1.0 s after the order, against the stated "up to 0.43 s for a one-bay vehicle". G12 (B row): hull along the path in every frame.
   - **Leg 3, 90-degree turn west** (`leg3.png`, V186-V198): drawn face holds 1.951 (south) from t392 to t404 while the IFV travels 2.5 tiles west (x 12.12 to 9.64), then turns while moving (t406-t416). That is within the 0.43 s design, but the hull visibly slides sideways for 2.5 tiles: a wheeled vehicle crabbing, which MOTION12 section 2 (rolling without slipping) and the owner's "more realistic" call rule out. G12: hull along the path.
   - **Leg 1, a one-row jog while driving east** (`leg1.png`): 7cd30e7b holds facing east through the start jog (hull slides half a row over 0.3 s, no turn); G12 flicks to the diagonal row for 0.2 s and back. Here the new rule is better than G12.
   - Required: a real turn must turn the hull with the path (start within the stated bound and finish while driving, never a drive of more than a fraction of a tile at a large angle to the hull); only a sub-tile jog may hold. The waypoint-heading wobble on a turn must not restart the hold.
   - G12 bunker matches get this too (`_update_faces(w, false)` eases G12 floors, comment in `under_floor_view.gd:521-524`): G12 view behaviour changes, sim hash does not.

4. **Owner note (taste, not a fault).** Leg 1 end (`leg1.png` V019-V022): the path ends on a jog diagonal (sim 0.559, both trees). 7cd30e7b keeps east to the stop and then twists 32 degrees on the spot; G12 snaps to the diagonal while still moving. Neither is clearly right; the owner may want the final diagonal dropped by the sim. Whether any turn delay is wanted at all (the Leviathan's 0.86 s) is the owner's call once B-102 is fixed.

5. **PASS. Hi-def build is byte-identical to G12.** `RUN/tmp/ad18/hd_dump.gd`, headless, `ArtCatalog.hd_sprite` for every row (0-7) and frame, two team colours (blue 0.25/0.45/0.95, red 0.9/0.2/0.15), md5 of the image bytes including mipmaps.
   - `x_refit_ifv` (26 frames): 416 frames in each tree, `diff` of the HDROW lines = 0 lines (`hd_verify.out`, `hd_base.out`). Example: `HDROW blue r0 f0 184x140 fmt5 miptrue 351ab37e924ac52827369e258c93ede4` in both.
   - `a_cg_apc` (Human A, 25 frames): 400 frames each, diff 0 lines (`hd2_verify.out`, `hd2_base.out`).
   - Frame-0 strips `hd_verify/` and `hd_base/` (`hd_<def>_<colour>.png`): PIL difference bbox None for all four; content bbox non-empty (real sprites). The plain `ifv` def has no hi-def sheet (hd null in both trees), so I used these two.

ART DIRECTOR PASS - OWNER REVIEW PENDING: RUN/evidence/s1/fx47-boring.png

Not passed: the fx47 facing rule in motion (finding 3, B-102).

## NOT VERIFIED
- Infantry unchanged: not filmed. Only read: the c7a7f01b..7cd30e7b diff touches `presentation/view/under_floor_view.gd` alone, and its comment (`:524`) says infantry are not drawn from `_update_faces`.
- Item 4, the waiting words (B-098, B-100) and alert-line readability on a filmed trip: not reached.
- The Leviathan's own turn on an ordinary move order (0.86 s hold): not filmed; only the IFV.
- Hi-def check covers two defs, not every unit.
