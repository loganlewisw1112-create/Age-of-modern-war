**Verdict: REJECT**

Reviewer rev-i (M7 re-review, independent: built and fixed none of this). Sheets: `docs/g18/vhessar_v2/strider/` (current files) against `sheets/strider_v3_concept.png` (approved 22:55). Previous review: `reviews/m7/strider.md` (rev-g, REJECT for strut-like blades in blade_cut f0/f5 and light_guard f1-f3, facings 3/6/7).

Verifier re-run: `reviews/m7/strider-rereview-verify.log` -> `VERIFY strider PASS checks=201`. The verifier does not test for strut-like shapes.

Method: I used no fixer report, compare image or sweep. I built my own crops with PIL NEAREST on a terrain-tone background, with magenta ticks at the pivot/ground line (y=74 at 1x). They are in `/home/claude/vh18/v2/reviews/m7/rev-i/` (scripts in `rev-i/bin/`), and I viewed every crop listed below.
- Every frame, all 8 facings, at 1x x4:
  - `bc_x4_fc0-3.png` and `bc_x4_fc4-7.png` (blade_cut)
  - `lg_x4_fc0-3.png` and `lg_x4_fc4-7.png` (light_guard)
  - `pl_x4_fc0-3.png` and `pl_x4_fc4-7.png` (pulse_lance), plus the full-cell beam overview `pl_overview_full_x2.png`
  - `pd_x4_fc0-3_f0-2.png`, `pd_x4_fc0-3_f3-5.png`, `pd_x4_fc4-7_f0-2.png` and `pd_x4_fc4-7_f3-5.png` (phase_dash)
- @2x at facings 1, 3 and 5: `bc_2x_fc135.png`, `pl_2x_fc135_f0-2.png`, `pl_2x_fc135_f3-5.png`, `pd_2x_fc135_f0-2.png` and `pd_2x_fc135_f3-5.png`. (The first, too-wide builds `pl_2x_fc135.png` and `pd_2x_fc135.png` were superseded by these split versions and not viewed.)
- Frames 0, mid and last, all 8 facings, 1x x3: `idle_stride_x3.png` and `disrupted_death_x3.png`.
- Zooms:
  - `zoom_bc_fc2_f1_strut.png`: 1x x6 and @2x x3
  - `zoom_lg_fc4_6_7_verticals.png`
  - `gamesize_suspects_x1_x2.png`: true 1x and x2 game-size read
- Team colour:
  - `team_red_allsets_mid_x2.png`: team-mask pixels painted red, every set, mid frame, 8 facings
  - `team_weak_x4.png`
- Numeric scan over every set, frame and facing: `rev-i/scan.txt`. It records three values:
  - the lowest opaque non-glow pixel vs the pivot
  - the team pixel count
  - isolated dark components of 1-3 px

What I looked for and found:
- **(a) legs, struts, feet, mast:**
  - The old defects are fixed. blade_cut f0/f5 in facings 3, 6 and 7 and light_guard f1-f3 in facings 3 and 7 no longer show a vertical spike below the hull. The hull stays 6-10 px above the pivot in those cells.
  - NEW in blade_cut f1 facing 2: a blade goes down into the ring (finding 1).
  - Two smaller cases are notes (findings 2 and 3).
  - The tall far blade in blade_cut f0/f5 facing 0 reads as a fin, not a mast (finding 4).
- **(b) single eye / Machine look:** none in any facing or frame.
  - The lattice is an irregular green cage with no single round lens, and it is never orange or red.
  - No grey boxes. The only grey is the team-enamel placeholder, which shows blue on the contact sheet.
- **(c) lattice hidden / blob:** at 1x it is a bright-green cluster. The cage and facets read at @2x in facings 1, 3 and 5 in every set I viewed. It is weak in rear facings 4 and 5 and partly covered in the held light_guard (finding 5).
- **(d) toy look:** no.
  - The dart silhouette is sharp and asymmetric, with raised blades, tail slivers, bronze-lipped dark shards and a cold green glow.
  - It is not round and not cute at 1x.
  - Size on the contact sheet is about 7 m vs the 1.8 m trooper (meta size_m 7.3).
- **(e) loose specks:** none.
  - The scan's 1-3 px components in odd disrupted frames and death f0 are segments of the dimmed dashed ground ring, which I confirmed in `disrupted_death_x3.png`.
  - The single component in phase_dash f5 facing 0 is a ring dash: located at (117,69-70), a dark outline pixel next to the green dash.
- **(f) wind-ups:**
  - blade_cut: f0 the blades raise and lock, f1 they swing out, f2-f4 scythe arcs, f5 recover.
  - pulse_lance: f1 shows a muzzle charge orb and a brighter, larger lattice cage at @2x, then the beam with shock rings in f2-f4.
  - phase_dash: f0 tuck (plates fold into a compact dart), then the venom-glass smear in f1-f4.
  - All three are present; details in finding 6.
- **(g) team colour:** visible in all 8 facings in every set (red-tint crop). Thin in disrupted facings 1 and 2 (finding 7).
- **(h) faithful to v3:** these match the sheet:
  - prow, lattice over the prow, wing and edge blades, dorsal blade, tail slivers
  - coiled-serpent sigil on the dorsal scales, readable at @2x
  - bronze lips, team bands on prow, dorsal blade and tail
  - The beam with rings matches panel 2, the afterimage dash panel 3, and the scythe arcs panel 1.
  - In light_guard the crossed blades hide more lattice than panel 4 does (finding 5).
- **Hover:** idle, stride, pulse_lance, phase_dash, light_guard and blade_cut hover with a gap over the field ring in every facing, except finding 1.
  - In facing 1 the nose-down dart's nose tip projects over the front of the ring (stride, phase_dash). That is projection of the forward-pointing prow, not contact.
- **Death:** ends with the plates scattered on the ground and a dark, cracked lattice cluster. Disrupted flickers, the lattice goes dark on even frames, and the plates drift.

## Findings

1. (REJECT) **blade_cut f1 (wind-up / blade lock), facing 2:** the near edge-blade swings straight down under the hull. Its tip reaches the ground line inside the field ring: the lowest dark pixel is 1 px below the pivot, while every other blade_cut frame in facing 2 is 4-5 px above it.
   - Game-size read: at 1x, and clearly at x2, it is a single dark bronze-edged wedge stabbing from the hull into the ground disc. It reads as a strut or talon touching down.
   - This is the same class of defect as the previous REJECT 1 (a wind-up frame of the same set), so it fails Hard rule 1, "nothing that reads as legs at 1x".
   - It is a new location: the fix changed blade_cut, and rev-g never viewed facing 2 frame 1.
   - Fix idea: in the facing-2 lock pose, sweep the near blade outward or back, as in the facing-1/3 lock poses, so its tip stays at least 4 px above the pivot and outside the ring.
   - Crops: `/home/claude/vh18/v2/reviews/m7/rev-i/zoom_bc_fc2_f1_strut.png` (panel 2, 1x x6 and @2x x3), `/home/claude/vh18/v2/reviews/m7/rev-i/gamesize_suspects_x1_x2.png` (column 2), `/home/claude/vh18/v2/reviews/m7/rev-i/bc_x4_fc0-3.png` (row fc2, column f1).
2. (note, borderline: fix together with 1) **light_guard f2-f3 (held guard; f3 is hold_last), facing 6; also f3 facing 4:** a crossed blade seen edge-on forms a thin vertical pin through the hull.
   - It sticks out about 3-4 px above the hull and about 4-5 px below it, ending 1-2 px above the back edge of the ring (6 px above the pivot).
   - Facing 4 f3 also has two short 2-3 px dark ticks under the hull.
   - This is much shorter than the rejected version (8-10 px below the hull), and in my x2 game-size view the lower stub is barely visible. So I do not reject on it, but it is the same mechanism in a held pose. Shorten the under-hull part or tilt it so it is not vertical.
   - Crops: `/home/claude/vh18/v2/reviews/m7/rev-i/zoom_lg_fc4_6_7_verticals.png` (panels 1-3), `/home/claude/vh18/v2/reviews/m7/rev-i/lg_x4_fc4-7.png` (rows fc4 and fc6), `/home/claude/vh18/v2/reviews/m7/rev-i/gamesize_suspects_x1_x2.png` (columns 4-6).
3. (note) **blade_cut f1, facing 1:** the near blade also swings down, but diagonally, about 45 degrees down-right. Its tip ends at the right edge of the ring, about at ground level.
   - At 1x x4 and @2x it reads as a swinging scythe blade, not a leg, because of the angle and the broad bronze-edged shape. Check it when fixing finding 1.
   - Crops: `/home/claude/vh18/v2/reviews/m7/rev-i/bc_x4_fc0-3.png` (row fc1, f1), `/home/claude/vh18/v2/reviews/m7/rev-i/bc_2x_fc135.png` (row fc1, f1).
4. (note, mast check: pass) **blade_cut f0 and f5, facing 0 (and f0 facing 3):** the far blade now rises as a tall diagonal.
   - It is broad-based (4-5 px at 1x), tapered, bronze-edged and tilted about 65-70 degrees. It reads as the dorsal or edge blade raised in the lock, like the tall blade in concept panel 1. It is not a thin mast or antenna.
   - In facing 1 at f0 and f5 the two raised blades plus the dorsal blade form a three-spike crown around the lattice. They read as raised blades, not horns, because there is no head shape and the prow is the "head" at the bottom.
   - Crops: `/home/claude/vh18/v2/reviews/m7/rev-i/bc_x4_fc0-3.png` (rows fc0, fc1, fc3), `/home/claude/vh18/v2/reviews/m7/rev-i/gamesize_suspects_x1_x2.png` (columns 8-10), `/home/claude/vh18/v2/reviews/m7/rev-i/bc_2x_fc135.png`.
5. (note) **Lattice:** at 1x it is a bright-green cluster about 10-13 px across. The cage reads at @2x. It is weakest from the rear:
   - idle, stride and phase_dash f5 in facings 4 and 5 show only a thin green crest of a few pixels.
   - In the held light_guard f2-f3, facings 0-2, the crossed blades cover most of the lattice, leaving scattered green flecks at 1x. Concept panel 4 keeps the cage visible above the crossed blades.
   - It is not a blob or an eye anywhere, but it is less visible than the sheet in those cells.
   - Crops: `/home/claude/vh18/v2/reviews/m7/rev-i/idle_stride_x3.png` (rows fc4 and fc5), `/home/claude/vh18/v2/reviews/m7/rev-i/lg_x4_fc0-3.png` (columns f2 and f3), `/home/claude/vh18/v2/reviews/m7/rev-i/pd_x4_fc4-7_f3-5.png` (row fc5, f5).
6. (note) **Wind-ups:**
   - pulse_lance: the wind-up is a single frame, f1, 83 ms at 12 fps: a muzzle charge orb, plus a brighter, larger lattice cage at @2x. The "mandibles part" beat from panel 2 is not visible. The lance hardware (barrel, coils, prongs) does not read as a separate weapon at @2x; it reads as the prow tip.
   - pulse_lance beam: f2-f4 fire along the facing with shock rings. In facings 0-2 it runs below the ground line, which is just projection of a forward beam and fine.
   - phase_dash: the f0 tuck is the wind-up. There is no distinct lattice flare in f0, but the tuck is clear. f5 recovers to idle.
   - Crops: `/home/claude/vh18/v2/reviews/m7/rev-i/pl_2x_fc135_f0-2.png`, `/home/claude/vh18/v2/reviews/m7/rev-i/pl_overview_full_x2.png`, `/home/claude/vh18/v2/reviews/m7/rev-i/pd_2x_fc135_f0-2.png`.
7. (note) **Team colour:** present in all 8 facings in every set. The minimum is disrupted facing 1 (5 px, f3-f5) and facing 2 (7 px): in those cells the prow band is turned away. That is visible at x4 but marginal at 1x, and unchanged since rev-g's note 4. light_guard facing 4 is 15 px and reads.
   - Crops: `/home/claude/vh18/v2/reviews/m7/rev-i/team_red_allsets_mid_x2.png`, `/home/claude/vh18/v2/reviews/m7/rev-i/team_weak_x4.png`.
8. (note) **disrupted:** the ground field ring blinks off on f0, f2 and f4, so in those frames there is no ground shadow or disc under the unit (Hard rule 1 asks for one). It reads as the field flickering out, which fits "fields flicker". No struts or legs appear in disrupted or death.
   - Crop: `/home/claude/vh18/v2/reviews/m7/rev-i/disrupted_death_x3.png`.

Summary: one REJECT (finding 1, a single cell: blade_cut f1 facing 2). Everything else passes or is a note. A narrow fix to finding 1, ideally with finding 2 in the same pass, should allow ACCEPT with notes on the next look.
