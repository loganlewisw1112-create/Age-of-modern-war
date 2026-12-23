# Ugallu (Vhessar v2, war-beast)

Frilled pack-raptor, released in packs (drawn as one beast), 4.0 m tail tip to tongue (shot list size_m; ruff top
2.4 m). Owner-approved concept sheet `docs/g19/vhessar_v2/sheets/ugallu_v2_concept.png` (all v2 sheets approved
2026-12-10 15:59). Traces to: SPEC_v2 row and Q12 A (one serpent bloodline, the Ugallu silhouette kept: an upright
digitigrade hunter leaning into the hunt, long arms with sickle claws; the lion mane becomes a ruff - a near-full ring of
bone spines with torn membrane; NO horns), the 12:52 Shedu redesign look bar (gaunt waist, exposed ribs, scars, jagged
bone crest, breast and forearm plates, thigh quills, layered fang rows, raw gullet; darkened venom palette), Q1 A (slit
pupils, forked tongue), Q5 A (v1 slot and set ids kept), Q8 A (the hiss mist marks prey). The set id `storm_howl` is
kept as the game contract; its content is the approved storm hiss (SPRITE_BRIEF). The model is the approved one; M4
added only pose keys, effects and the sets.

| Set | Kind | Frames | fps | Loop | What happens |
|---|---|---|---|---|---|
| idle | idle | 4 | 4 | yes | breathing (body and arms rise and fall), ruff breathes in and out, forked tongue flicks, head turns, tail sways |
| run | move | 8 | 12 | yes | leaning run on the gait phase (ph = j/8, stride 1.0 m), bob, arms pumping opposite the legs, ruff half up, tail swinging |
| claw | attack | 6 | 11 | no | ready; wind-up (lunges, right claws cocked high over the head, ruff flared, jaws open); right claws rake down and across (acid trail); left claws rake back (trail); follow-through; recover |
| pack_leap | attack | 6 | 10 | no | deep crouch (wind-up, dust); spring; airborne 1.0 m up with all claws forward and legs tucked, jaws wide; drop; claws slam into the ground with an acid burst, venom and dust; recover |
| storm_howl | signature | 6 | 8 | no | storm hiss: head drawn down, ruff bristling (wind-up); rears upright, arms spread; hisses a venom mist with expanding sonic rings from the jaws; the mist and rings carry further; recover |
| crouch | defense | 4 | 8 | no (holds) | drops low, arms crossed over the face with the claws out, ruff fully bristled, jaws open; holds the last frame |
| feral | feral | 6 | 10 | yes | network cut: thrashing wild (body rocking and rolling), ruff flared, jaws snapping with venom, claws flailing with trails, tail lashing, eyes blazing (acid flares) |
| death | death | 6 | 7 | no | hit recoil (head thrown back), stagger, knees buckle, pitches forward onto the ground rolled to one side with dust, claws splayed, ends lying still; eyes fade to dark |

Parts: leaning ribbed torso with scars and bone breast plates (two war-painted = team), raptor legs (thigh quills,
raised sickle claws), long clawed arms (three sickle claws, thumb hook, elbow spur, forearm plates), war-painted shoulder
plates (team), viper head with the bone-spine ruff and torn membrane, two pairs of slit acid eyes, fang rows, forked
tongue, neck and dorsal crest, barbed balance tail, torn team hip strips front and back (team mask). FX (FX pass only):
venom mist, sonic rings, claw trails, acid burst, venom spray, dust, blazing eye flares.

Cell 84 x 82 at 1x (168 x 164 @2x), pivot (42, 62): sized from the measured extents of every frame of every set in all
8 facings (left 34, right 36, up 56 with the hiss rings, down 13 px round the pivot) plus a margin.

ORCH defaults (builder): new pose keys roll (body roll for the death fall and the thrash), glow (eyes), slash / rings /
burst / venom / dust (effects), seed; the hiss mist (already in the approved model) now draws only in the FX pass;
pack leap in place (apex 1.0 m, no root motion); at 1x only (K.HD false) the war-paint on the shoulder plates and the
team hip strips are drawn 1.35x larger so the team colour reads in every facing (the first full run failed the
verifier's team-colour count at 1x: 3 px in facing 3; now idle 9..23 px per facing, run >= 6 px); fps values.

Files: `tools/art/g18_vh2_ugallu.gd` (model, `_fx`, `sets()`), `tools/art/g18_vh2_beasts_a_lib.gd` (viper_head glow
parameter, effect helpers); `docs/g19/vhessar_v2/ugallu/` (sheets 1x/@2x + masks, icon, manifest, contact sheet,
preview/*.gif).
