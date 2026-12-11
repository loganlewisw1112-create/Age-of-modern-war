# Rift (Machine, underground): full animated sheets

G14 Machine unit. Art only: nothing under `assets/`, no content JSON, no game code. Built to the owner-approved pilot
look (Harrower, Drillfang) with the owner note applied: every weapon edge is tapered to a real point or edge with a
bright steel highlight.

Design: a burrowing fissure-cutter about 5 m long. It burrows along a line and splits the ground open into a temporary
fissure that blocks movement, to cut a heavy walker off from its support. It deals no damage and is slow and exposed
when surfaced. A low wedge-shaped plough body (sharp-tipped steel share under the nose) on four wide digging legs
(hip pad, thigh ram, knee drum, shin, sloped spade foot with a razor front edge and three tapered steel teeth), a tall
raked ripper keel that drops from the belly (steel bevels along its leading and bottom edges, a white edge line, a
hard tip, cyan seismic emitters, a spine that rises above the deck when the keel is retracted and sinks into its
housing when the keel locks down), two seismic hammer pistons on the back (housing, steel rod, guide rods, striker head
with cyan bands, a ram each), orange sensor eyes. Same faction look as the Gorilla Brute and Vault Spider.

## Files

| What | Where |
|---|---|
| Posable model and every frame's pose | `tools/art/g14_mach_rift_anim.gd` |
| Sheet generator (cells, merge, icon, contact, manifest) | `tools/art/g14_mach_rift_sheet.gd` |
| GIF previews | `tools/art/g14_mach_rift_preview.py` |
| Sheets, @2x, masks, icon, manifest, contact sheet | `docs/g14/machine/rift/` |
| GIFs | `docs/g14/machine/rift/preview/` |

Build, from `game/`:

```
godot --headless --path . -s tools/art/g14_mach_rift_sheet.gd -- --cells --rows=0-7 --hk=1 --tmp=<dir>
godot ... --cells --rows=0-7 --hk=2 --tmp=<dir>
godot ... --merge --tmp=<dir>
python3 tools/art/g14_mach_rift_preview.py docs/g14/machine/rift
```

## Format

10 px per metre, 8 facing rows (row r = `V7.row_yaw(r)`), one cell size per set (cropped to the union of that set's
frames plus a 3 px pad) with the pivot under the body. `@2x` is rendered from the model at twice the size
(`MM.HD = true`), not enlarged. `_mask` marks the team panels (none on the wreck frame). Ground effects (dirt, dust,
sparks, smoke) lie under or beside the outlined machine so the outline never edges them; dust curtains are drawn
behind the machine. Anything below the ground plane is cut off (burrow, surface, keel in the ground). The fissure is a
ground decal on the facing axis (+f): the Rift sits at the near end and the fissure runs about 12 m ahead of it.

## Sets

| Set | Kind | Frames | fps | Loop | What moves |
|---|---|---|---|---|---|
| idle | idle | 4 | 6 | yes | body breathes, hammers idle up and down, keel spine bobs, sensors pulse |
| move | move | 8 | 8 | yes | slow waddle: diagonal-pair trot of the four spade legs, body bob and roll, hammers sway |
| burrow | move | 6 | 8 | no | wedge nose noses into the ground, spades paddle, keel starts to sink, dirt sprays from the hole, only the back and hammers remain |
| cut | attack | 6 | 9 | no | body raises, keel drops and locks, hammers pump, sparks, a crack runs ahead of the nose (reach about 6.6 m from the pivot) |
| fissure_open | signature | 8 | 8 | no | ground splits along the facing axis into a jagged fissure (up to 12 m), dark depth with a cyan glow, dust curtains, spoil lips; hammers slam in turn |
| fissure_close | signature | 6 | 8 | no | edges grind back together with sparks and dust, keel lifts, a scar line and spoil ridge remain |
| surface | defense | 6 | 6 | no | slow, exposed: back and spine break the ground first, spoil slides off, keel retracts, legs find the ground |
| death | death | 6 | 7 | no | sparks, legs buckle and splay, hammers drop at different heights, keel jams half-down, fire and smoke, burnt-out wreck |

The keel drop is the pose value `kd` (0 retracted, 1 locked); `hm` drives the two hammers, `dig` / `da` the spade
stroke. Stand-ins and effects are generic (dirt, dust, sparks); no Human unit is drawn.

## Fix pass (v2)
- Team mask: real team panels (tagged team polys, as the Harrower's) on the main deck plate (two side panels), the nose plate and the rear plate; mask_check PASS (idle 2.7%, move 2.8% median).
- fissure_open / fissure_close: fissure widened to about 3.5 m across at the middle (same 12 m length and frame growth), broken jagged lips with a near-black deep interior and the faint cyan glow line kept.
- cut: frames 0-2 raise the body on its legs (pz 0.6/0.55/0.38) and drop the keel more slowly (kd 0.0/0.45/0.8), so the steel blade shows below the belly before it bites.
