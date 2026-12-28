**Verdict: ACCEPT with notes**

Reviewer: rev-k (independent; built and fixed none of this). M7 re-review of `throne_sled` after fixer f5. Judged against the approved `sheets/throne_sled_v3_concept.png`, the REVIEW_BRIEF checklist and the BUILDER_BRIEF_M7 hard rules 1-9. All sets were re-rendered (1x/@2x PNGs dated 12-11 00:53), so I reviewed every set.
Verifier (own re-run): `reviews/m7/throne_sled-rereview-verify.log`, `VERIFY throne_sled PASS checks=179`.
Crops: all built by me with PIL NEAREST on a mid-terrain background (104,98,80) in `reviews/m7/rev-k/`, and all viewed:
- `A_<set>_x4.png`: 1x x4, frames 0/mid/last, all 8 facings (7 pages)
- `C_<set>_x3_p0|p1.png`: 1x x3, every frame, all 8 facings, for sun_disc, ritual_stage, disrupted and death (8 pages)
- `D_sun_disc_beam_x2.png`: full-width beam, every frame and facing
- `B_sun_disc_2x.png` and `B_ritual_stage_2x.png`: @2x, every frame, facings 1/3/5/6
- `E_lattice_overlay_x2.png`: lattice-detector validation
- `F_zoom_f5_rider.png`: f5 at true 1x and x2, plus the f4/f6 rider at x7
- `G_ritual_f6f5_head_zoom.png`: ritual k4/k5 hood at @2x x4 and 1x x8

Numbers: `rev-k/measure_k.txt`, `rev-k/check2_k.txt`. I did not use the fixer's sweep or compare files.
Facing convention, as rev-h found: f1 = front, f5 = back (sigil backrest), f3/f7 = sides.

**How I counted the lattice:**
- I counted pixels in the lattice hue band (62-98 deg, s>=0.6, v>=0.55); this excludes the pure-green rider.
- I kept only dense pixels (>=8 hits in a 5x5 window), which drops the 1-px ring and the arcs.
- I kept only clusters of >=10 px whose centroid sits above the ground line.
- `E_lattice_overlay_x2.png` paints what was counted in magenta. It hits the cage in every facing. Small false hits remain on dense back-arc segments of the ring in sun_disc and ritual_stage (f0/f2/f4), which inflates those sets' maxima only.

## Findings
1. (note) **f5 lattice is now visible, but small (hunt a; the old REJECT is resolved).**
   - Lattice px at f5 (min-max over frames), with the other facings in brackets:
     - idle 23-49 (75-160)
     - move 27-47 (89-168)
     - sun_disc 12-156 (k0 19, k1 17, k5 12)
     - ritual_stage 30-161
     - aura_ward 49-68
     - disrupted 0-10 (dimmed by design; it shows as a dim or dark cage at k1/k3/k5 in `C_disrupted_x3_p1.png`)
   - At true 1x (`F_zoom_f5_rider.png` row 1) the back view shows a distinct bright green faceted cluster, about 8x10 px, at the upper right of the sigil backrest. It is the brightest thing on the back and is partly framed by the vault and backrest plates.
   - At @2x (`B_sun_disc_2x.png` f5) the icosahedral cage and the crystal read clearly.
   - So rule 2 ("visible from every facing, partly framed") now passes in every live set. The f5 read is about one third of the area seen from other facings.
   - Game-size read: you can see an AI crystal from behind; it is not dominant.
2. (note) **sun_disc wind-up from the back is weak (hunt g).**
   - k1 is a true wind-up in every facing:
     - beam px outside the body = 0 at k1 in all 8 facings; the beam starts at k2
     - a pale charge orb appears ahead of the lattice (f3/f4/f6/f7)
     - the lattice core whitens
     - the vault fans slightly
     - the rider's mouth opens
   - At f5 the k1 change is only a slight brightening of the partial cage (lattice px 19 to 17 by my count; visually a little brighter).
   - Crops: `C_sun_disc_x3_p1.png` (f5 row), `F_zoom_f5_rider.png` ("1x/x2 sun f5 k1").
   - Game-size read: the attack reads from front and side facings; from directly behind, the wind-up is nearly invisible until the beam fires.
3. (note) **The hood-back eye-spots still read as an eye at @2x (hunt c; rev-h note 2 is only fixed at 1x).**
   - At 1x the fixer's change works. At f4/f6 the hood back is now a dark oval with a green rim and no slit or pupil, which reads as a hood opening, not a glowing eye (`F_zoom_f5_rider.png` x7 rows; `G_...` bottom row).
   - At @2x the eye marks are still drawn. In ritual_stage k3-k6, where the rider rises:
     - f5: a pale-green disc with one black vertical slit sits alone above the backrest (`G_ritual_f6f5_head_zoom.png` "@2x f5 k4").
     - f6: the same mark plus a partial second mark (`G ... f6 k4/k5`; `B_ritual_stage_2x.png` f5/f6 k3-k6).
   - At @2x x1 these read as a one-eyed reptile head peeking over the backrest (f5), or as a frog-like face looking back at the camera (f6). That is a mild toy risk, and the eye sits on the back of the hood.
   - It is green on green and not glowing; it is not red, orange or a Machine-style lens, and it is on the organic rider, not the AI mind. So I rate it a note, consistent with rev-h and ORCH, not a REJECT.
   - Recommendation: drop the hood-back eye-spot marks at @2x as well (as was done at 1x).
4. (note) **The raised, larger lattice: faithfulness and crowding (hunt b).**
   - In the concept the lattice is a modest cage low in the deck well before the throne.
   - In the sprites, at f1 it still sits in the front deck well, but it is now about 18x17 px at 1x: the largest and brightest element, bigger than the rider's head and torso together.
   - At f3/f7 its centre sits at the rider's chest height, beside him, rather than down in the well (`A_idle_x4.png` f3/f7).
   - It still reads as the command lattice (hexagonal cage, crystal core, struts) and not as a single round eye. At f3/f7 the spoked cage reads more like a "sun-wheel" than an eye (`B_sun_disc_2x.png` f3).
   - Ritual_stage k3-k6 (where it rises further):
     - f1: it covers the rider's torso completely; his head sits directly on top of the cage (`C_ritual_stage_x3_p0.png` f1 k3-k6, `B_ritual_stage_2x.png` f1).
     - f4/f6: it climbs to vault height and its struts cross the rider's hood edge and the lower vault lames (`G ... f6 k4/k5`, `C_ritual_stage_x3_p1.png` f4/f6 k3-k5).
     - f3: the cage top comes near the vault lip, but it does not touch the fang shards (`B_ritual_stage_2x.png` f3 k4).
   - This is depth-correct overlap and crowding, not an interpenetration that breaks the read. It also matches the concept's "lattice rises" panel.
   - Game-size read: busy at the moment of the ritual peak, but the silhouette and roles read.
5. (note) **Rider legibility at f1 in ritual.** Because of item 4, from the front during ritual k3-k6 the Hierarch is a head on a bright cage. Seated-under-the-vault reads again from k7 (`C_ritual_stage_x3_p0.png` f1).
6. (note) **Team-coloured vertical bands under the rider at f4/f6 (hunt e).**
   - In idle, move and sun_disc at f4/f6, the grey vertical strokes between the rider and the deck (rows 44-73) are team-mask pixels (57 of 66 grey px at idle f4 k0; 44 of 54 at f6).
   - In game they render as short vertical team-colour bars (backrest/armrest enamel) under the rider.
   - They stay inside the body and do not reach the ground or the ring, so they do not read as legs or struts. At 1x x4 they look like thin drips under the hood.
   - Crops: `A_idle_x4.png` f4/f6, `C_disrupted_x3_p1.png` f4 k0/k2/k4.
7. (note) **move vs idle (hunt h): improved, and reads as a distinct travel pose.**
   - Body (non-glow) pixel XOR of move frames against idle k0 is 1027-1613 px in f0-f3 and f6-f7, and 704-920 at f5. Idle's own breathing varies only 305-767.
   - The body centroid drops 2-3 px at f0-f2 (nose-down) and rises 1-3 px at f4-f6 (the same tilt seen from behind).
   - The vault is visibly tucked and flatter at f3/f7 (`A_move_x4.png` against `A_idle_x4.png`).
   - Within the 8-frame cycle the pose hardly changes (a hover glide; only arcs and ring flicker). The motion read relies on in-game translation.
8. (note) **disrupted: the dim ring is kept in every frame.**
   - 17-49 opaque px below the ground line in all 6 frames and all 8 facings (idle has 83-104). It reads as a dark dashed ellipse under the unit.
   - The lattice stutters: dark k0, flash k1, dark k2, dim k3, dark k4, dim k5.
   - "Plates drift apart and sag" is still subtle at 1x.
   - Crops: `C_disrupted_x3_p0/p1.png`.
9. (note) **Loose specks (hunt j).**
   - 1-2 px opaque islands with no neighbour within 3 px, summed over all frames and facings: idle 74, move 152, sun_disc 129, ritual_stage 162, aura_ward 81, disrupted 23, death 4. That is about 2-4 per cell.
   - All sit on or just outside the dashed field ring and arcs, and read as ring sparks at 1x.
   - My counts are higher than rev-h's, possibly because the method differs. There is no dirt-like speckle on the body.
10. (note) **Canopy and toy reads (hunt f).**
    - No palm fronds: the vault is segmented, bronze-rimmed lames with two downward-hooked fang shards.
    - At f3/f7 the side-on vault still reads a little like a scalloped parasol over the seat, as in the approved concept's side view.
    - With the bright cage on the deck beside the rider it does not become a lamp: the orb sits on the deck and does not hang.
    - Crops: `A_idle_x4.png` f3/f7, `A_aura_ward_x4.png`.
11. (note) **Death and horns (hunts d and k).**
    - Death passes:
      - The fields fail: the ring is dim at k0 and gone from k1.
      - The lattice is dark from k1 (detector 0 px in all facings from k1, apart from an 11 px residual at f2 k2).
      - The rider topples from the seat at k2-k3 and lies among the plates at k4-k5.
      - The plates scatter on the ground.
      - k4 and k5 are near-identical (0-7 px differ), so it ends still.
    - At f5/f6 k4-k5, two fallen shards stand upright on either side of the rider's green hood mass. At 1x x3 this could faintly suggest a horned head in a debris pile. It is ground debris, not a head feature, so it is not a horns defect.
    - No horns on the rider in any live frame or facing.
    - Crops: `C_death_x3_p1.png` f5/f6 k4-k5, `A_death_x4.png`.

## Checked and passing (what I looked for)
- **Hover (rule 1):** every live frame has a gap and a ring or ground glow. No legs, wheels, tracks or feet in any facing, including disrupted.
- **Lattice colour (rule 2):** venom-green and yellow-green with a crystal core. No orange or red eye. Strict red (h<15 or >345, s>0.6) is 0 px in idle, move, disrupted and death. It is only the rider's tongue in sun_disc, ritual_stage and aura_ward, at most 10 px per cell, at the mouth (x 99-105, y 45-49).
- **Plates and boxes (rule 3):** separate faceted shards with gaps and arcs; no box hull.
- **Weapons (rule 4):** twin-barrel turrets and the ion lance read at @2x (`B_sun_disc_2x.png` f1/f3). The shortened beam reaches about 5-6 m and stays in the cell: 0 opaque px within 2 px of any cell edge in any set (`D_sun_disc_beam_x2.png`).
- **Faction marks (rule 5):** the coiled-serpent sigil on the top lame and the backrest, and the rune inlays, read at @2x (`B_*` f5 and f1).
- **Team colour (rule 7, hunt i):** the minimum team-mask px per facing over all frames is 59 (aura_ward f5); all other set/facing minimums are 86-181. Present in all 8 facings of all 7 sets, on the vault lames, deck plates and backrest.
- **Faithfulness:** a dais of separated plates, the prow lattice, a hooded rider seated under a lame vault, turrets front-left and rear-right, the ritual ring arena, and the aura-dome meridians, all as on the v3 sheet. The lattice deviation is note 4.
- **Frames:** 4/8/6/8/4/6/6, the same as the manifest. Pivot (102,92), cell 204x128.
- **Verifier:** PASS (179 checks).

## Process note
- The fixer's `throne_sled_fix_compare.png`, `throne_sled_fix_sweep.png` and `throne_sled_fix_sweep.txt` sit in `reviews/m7/`. I did not use them.
- My call budget reached 70% (35 of 50 calls) after the crops were viewed. Every crop I built was viewed.
