# Bashmu (Vhessar v2, beast, siege-burrower)

Armoured burrowing serpent, 11.9 m (shot list size_m; meta nose-to-tail extent in the S-pose, about 12.5 m along the body,
2.7 m tall at the hood). Thick serpent body under jagged bone dorsal plates with a bone keel. Drill-plated snout: an auger
of stained bone wound with three spiral flutes, over a fanged lower jaw with a raw gullet. Two pairs of slit acid eyes,
stubby spade forelimbs with four digging claws, and an armoured hood of bone plates fanned from the neck. Bronze spikes,
chains and team cloth. Traces to:
- SPEC_v2 row: drill-plated snout, spade forelimbs, armoured hood, ridged dorsal armour.
- Q12 A: one serpent bloodline, Bashmu silhouette kept, spines and plates instead of horns. NO horns (Q10 A).
- 12:52 redesign: horror war-beast at the approved Shedu bar, darkened venom palette, jagged bone, scars, layered fangs.
- Q5 A: the v1 sets are kept (burrow, tunnel, coil_crush, venom_bite, burst_out, armor_curl).
- Q8 A: the venom bite marks its prey.

The owner approved the concept sheet (`/home/claude/vh18/v2/sheets/bashmu_v2_concept.png`) on 2026-12-10 at 15:59. The
sprites use its poses as key frames.

| Set | Kind | Frames | fps | Loop | What happens |
|---|---|---|---|---|---|
| idle | idle | 4 | 6 | yes | breathing: the hood plates lift and settle, the head bobs and sways, the forked tongue flicks out under the auger |
| slither | move | 8 | 10 | yes | the S-wave slides back down the body over the 8 frames (seamless), the spade claws paddle in turn, head held steady, tongue flicks |
| burrow | move | 6 | 10 | yes | the auger is dived into a heaped mound and spinning, a hump rolls down the arched back, the tail lashes, earth fountains up (FX) |
| tunnel | move | 4 | 8 | yes | underground: only a dirt ridge shows, with the plated back, keel and bronze spines breaching it. A leading bulge rolls forward over the buried head and clods fly off it (FX). Two team-enamelled hood plates, folded flat, breach behind the head |
| coil_crush | attack | 6 | 10 | no | coiled round a bunker pier. Wind-up: the head pulls back high with the jaw gaping and the hood flared. The coil squeezes and the head strikes down. Bite as the pier's upper courses shear, chunks fly (FX), the coil eases off, recover |
| venom_bite | attack | 6 | 10 | no | rears, then coils back high with the jaw gaping (wind-up). Strikes forward and down with venom sprayed and earth kicked up (FX). Follow-through with the jaw snapping shut, the venom hangs, recover |
| burst_out | signature | 8 | 10 | no | the tunnel ridge reaches the target. The auger breaks the ground and comes up straight, the column erupts amid flying earth (FX), crater lip of broken slabs. It rears to full height with the jaw wide (concept key), roars while earth rains down, then leans over the crater |
| armor_curl | defense | 4 | 8 | no (hold) | rolls up tight with the bone ridge outward, claws tucked, the hood flares as a shield, the plates lift slightly; holds the guard |
| feral | feral | 6 | 12 | yes | network cut: thrashing, the head whips side to side and rears, the jaw snaps, the hood crest is flared, the plates bristle off the hide, claws rake, venom is flung and dust kicked (FX) |
| death | death | 6 | 8 | no | hit recoil with the head thrown up, sways, the head drops, crashes into the dust (FX), a last twitch of the tail, lies still with the jaw slack. The eye glow fades to dark |

Parts: serpent body (`B.body`: scaled hide, bone ring plates, keel, bronze spikes, belly scutes at @2x), chains with team cloth
(trophy skulls at @2x), auger head (`head`), armoured hood (`hood`, team-enamelled plates), spade forelimbs (`limbs`), bronze
collar with team cloth strips (`collar`), coil-crush pier (`pillar`), tunnel ridge (`ridge`). FX (FX pass only, M4): earth
sprays, venom slivers, chunk spray. Ground mounds and crater lips are body geometry (terrain the serpent tears up).

Readability at 1x (M4): the concept's plate clutter turned into pale speckle at 10 px/m, so the model branches on `K.HD`.
At 1x it merges the dorsal armour into fewer, larger plates: 10 rings of 2 instead of 17 of 3, longer and less jagged,
fewer pale alternations and a bigger keel. It also drops the scars, belly scutes, skulls and the inner hood fan, widens the
outer hood plates, and halves the auger flute shards and collar plates. The small fang rows, brow shards and forearm chips
go too; the big tusks and claws stay. @2x and the concept look are unchanged.

ORCH defaults (builder):
- Fps values.
- The tunnel pose: belly about 1.4 m under the ground, the head 2 m down; the hide is not drawn underground. Two
  team-enamelled hood plates breach behind the head so the team reads while tunnelling.
- Burst-out rises straight up auger first, then arches over into the concept pose.
- The coil-crush pier is warm brown-grey stone (v2 palette check: no Machine greys). The shared lib's STONE colour was
  warmed to match, and earth stays brown.
- The death eyes fade through dark green to black.
- The 1x plate merge described above.

Size: CELL 240 x 166 (1x, 10 px/m), PIV (120, 102). Every set fits all 8 facings with a margin of 7 px or more (death,
side facings).

Files: `tools/art/g18_vh2_bashmu.gd` (`sets()`, `keys_m4`, `ridge`), `tools/art/g18_vh2_beasts_b_lib.gd` (body options
hide / cut / bristle / scutes, FX-gated spray and venom, warm STONE); `docs/g19/vhessar_v2/bashmu/` (sheets 1x/@2x + masks,
icon, manifest, contact sheet, preview/*.gif); evidence `/home/claude/vh18/v2/evidence/bashmu/`.
