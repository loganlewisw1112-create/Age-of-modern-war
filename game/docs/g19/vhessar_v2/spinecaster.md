# Spinecaster (Vhessar v2, infantry)

Ranged Ritual-soldier, the Fang's caste-mate, 2.77 m (shot list size_m). Owner-approved concept sheet
`docs/g19/vhessar_v2/sheets/spinecaster_v2_concept.png` (all v2 sheets approved 2026-12-10 15:59). Traces to: Q1 A apex
predator (cobra hood, forked tongue, slit acid pupils, fangs), Q2 A line soldier ~2.8 m, Q4 war-harness for the
Ritual-soldier caste (as the Fang: crossed straps, studs, plated belt, team war-kilt, torc, bronze lamellar left
pauldron, bone vambrace, trophy skulls; three bone blades on the launcher shoulder), Q7 A palette, Q8 A hunt (the hood
flares before it fires; acid spines mark prey), Q9 A biped with a heavy tail, Q10 A wide war-hood with the eye-mark and
NO horns, Q11 A + C (bites; forearm venom launcher of bronze and alloy blade-shards firing glass acid spines). v1 set
ids kept: spine_volley (attack), spine_barrage (signature), kneel_cover (defense). The model is the approved one; M4
added only pose keys, effects and the sets.

| Set | Kind | Frames | fps | Loop | What happens |
|---|---|---|---|---|---|
| idle | idle | 4 | 4 | yes | breathing (body bob), the hood breathes (0.35..0.55), forked tongue flicks, head turns, tail sways, the launcher arm shifts |
| walk | move | 8 | 10 | yes | stalking walk on the gait phase (ph = j/8, stride 0.95 m), bob, left arm swinging opposite the legs, launcher held cocked, tail swaying, tongue tasting |
| spine_volley | attack | 6 | 10 | no | ready; wind-up: rears, hood fully flared, jaws wide hissing, launcher cocked back; the salvo of five spines leaves the muzzle with a flash; the salvo streaks out with venom trails (concept 1, flight shortened to fit the cell); recoil kicks the arm up with muzzle smoke; recover, magazine reloading |
| spine_barrage | signature | 8 | 9 | no | ready; plants the feet, the venom-light seed ring kindles; rears with the launcher thrown skyward, hood flared, jaws wide (wind-up); the fan of seven spines leaves the muzzle; climbs; full fan in two layers (concept 2); smoke, the ring at full spread; recovers with an empty magazine |
| kneel_cover | defense | 4 | 8 | no (holds) | drops to one knee, launcher raised across the body and its plates splaying into a spiked ward (concept 3), hood half up; holds the last frame |
| death | death | 6 | 8 | no | hit recoil (head thrown back, hood snaps wide), stagger, knees buckle, kneels and topples back; lies still; eyes fade to dark, the magazine empties of glow, hood folds |

Parts: predator body (digitigrade legs, heavy banded tail, keel chest), viper head with fangs and forked tongue, wide
war-hood with the eye-mark on the back, war-harness (as above), team war-kilt front and back, spine quiver on the back
with spare spines and a team pennant, the forearm venom launcher (alloy sleeve, two rings of bronze/alloy blade-shards,
glass acid spine magazine, caged venom tank, fanged muzzle). FX (FX pass only): acid spines in flight with venom
trails, muzzle bursts, the seed ring and motes.

Cell 80 x 83 at 1x (160 x 166 @2x), pivot (40, 61): sized from the measured extents of every frame of every set in all 8
facings (left/right 37 with the volley in flight, up 58 with the barrage fan, down 19 with the body lying fallen back
in the facing toward the camera) plus a margin.

ORCH defaults (builder): new pose keys reach (how far the spines have flown; 1 = the concept frame), ring (seed ring
spread; the barrage concept frame keeps the concept radius), puff (muzzle burst); the volley's farthest frame flies the
salvo to 0.75 of the concept distance so the cell stays infantry-sized; the venom effects (spines, rings, bursts, motes)
now draw only in the FX pass; at 1x only (K.HD false) two short team hip flaps are added beside the kilt panels (the
first run failed the team-colour count in the side facings: 2 px in facings 3 and 7) and the war-hood grows with its
flare (up to 1.35x wide, 1.2x tall; `HL.hood1x`) so the flare before a shot reads at game size; @2x and the concept are
unchanged; fps values.

Files: `tools/art/g18_vh2_spinecaster.gd` (model; M4: NAME/SIZE_M/CELL/PIV, reach/ring/puff keys, `sets()`),
`tools/art/g18_vh2_harness_lib.gd` (war_harness 1x hip flaps, hood1x, mix/with, effect helpers skipped when K.FX is
false); `docs/g19/vhessar_v2/spinecaster/` (sheets 1x/@2x + masks, icon, manifest, contact sheet, preview/*.gif).
