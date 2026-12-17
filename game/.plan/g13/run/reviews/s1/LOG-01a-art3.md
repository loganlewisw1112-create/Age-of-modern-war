Verdict: REJECT

# LOG-01a portal floor sprites, third submission: art director review (ad7)

Reviewer: ad7 (independent; made none of this art, did not judge pass 1 or 2). Date 2026-12-15.
Bar: the approved drawing `docs/g13/contact/floors/floor_portal_sheet.png`. This is an art director verdict only. The owner has not approved these sprites.

## Summary
All three blocking fixes from ad5 are met. The icons now read at 1x, rubble sorts at key 3.2 in every source, and the booth glass sits behind the heap.
The booms and `cab_ok` are back to pass 1 (0 px, my own recount). Nothing that had passed got worse, apart from the two new pipe elbows (below).
It still fails, because the three pieces the owner's standard is hardest on are still not real enough at game scale:
1. **The rubble is still a smooth cone.** The front half of the heap, about half its area, is 4-5 big flat tan wedges. A player sees a bald dome with debris stacked on its back half, not a cave-in. The "1000 fines chips" cannot be seen.
2. **`build_dig` is a wall of leaning cards.** The face is flat rectangles of the same kind, all standing upright and tilted, in orange and terracotta. Some spoil blocks float off the floor. The drill holes that SPRITES.md claims are not visible.
3. **`build_shell`'s left wall is a grey panel with polka dots**, not sprayed concrete. The three formwork boards stand loose in the middle of the floor, which is the same fault as the loose cage last time, in a new place.

The new pipe elbows are cut in half by their strip edge, so the mains still end in a sawn-off stub (fix 4).

## What I opened (pictures before notes)
- Approved `floor_portal_sheet.png` (full).
- All eight `proof4/cutaway_{launch,service,blocked,collapsed}_{n,w}.png` (reference | composite | diff), as montages `RUN/tmp/ad7/all_{n,w}.png`.
- `collapsed_booth_rubble_art4.png` and `rubble_stages_art4.png`.
- My own renders from `assets/art/g13_portal/props`: `RUN/tmp/ad7/stage_1x.png` (rubble n/w, dig, shell, fit at 1x), `rubble_n_3x.png`, `dig_n_3x.png`, `shell_n_3x.png`, `coll_{n,w}_2x.png` (reference | composite heap), `pipes_cab_3x.png` (both pipe ends and the cabinet, launch and blocked, n and w), `elbow_8x.png`.
- `icons_1x_4x.png`: the 4 new icons and 10 game icons (`g12_borers`, `g12_wood_bld`, `g12_catalog`) at 1x and 4x.
- Notes read afterwards: `docs/G13_SCOPE.md:106-120`, `reviews/s1/LOG-01a-art2.md`, `fixcheck.md` (pass 3 section), `SPRITES.md`, `manifest.json`, `pixcmp_start_art4.txt`, `proof4/cutaway_report.txt`, `window_report.txt`.
- Not opened: `window_*` pictures, booms and leaves as sheets (judged from the stack and the pixel counts), and the leaf and beacon frames one by one.

## What each picture shows (written before the notes)
- **collapsed n/w composite vs reference.** The heap fills the eye, and the booth worker and glass sit behind it (correct). Compared with the reference, the composite heap has a 1 px dark outline around its whole base and up its right side. It has less debris at the right foot, and a black "lollipop" (a ball on a stalk, a bolt) pokes above the heap beside the booth, where the reference shows debris. The front-left half of the dome is smooth flat tan in both.
- **rubble_stages top (rubble alone).** A faceted low cone in 4-5 flat tones, with a lighter wedge and a stepped skirt ring. One big square slab sits on it. Angular debris and a torn mesh fan are at the back right, and two ball-headed bolts at the back left. It reads as a low-poly mound with rubble piled at one side.
- **build_dig.** Two walls of upright tilted rectangular plates in orange, terracotta and grey, like leaning tiles or books. There is a sparse scatter of cubes on a flat tan floor, and a few blocks hang at mid-wall height. No drill holes, no muck pile.
- **build_shell.** Left wall: smooth grey panel with scattered single light and dark squares (polka dots). Corner wall: fine speckled grey that does read as shotcrete. Orange rebar grid against that wall. Right wall: rock slabs behind a white mesh. In the middle of the floor: three plywood panels standing in a row, crossed by black lines, and a black hose.
- **cutaways launch/service/blocked n/w.** The composites match the references closely: door, gantry, booth, booms, lamps, belt and beacon all agree. The mains' end elbow is visibly half-missing (`elbow_8x.png`).
- **icons 1x.** connect_bunkers: two yellow-capped blocks joined by a green two-way arrow. line_link: a tunnel bore going away. send_vehicle: a green vehicle and arrow going into a dark hole. portal: a black eye in a yellow and black ring inside a yellow frame. All four are distinct from each other at 1x. They are flat pictograms, not rendered portraits like the unit icons, which is right for orders.

## 1. Fixes and follow-ups
| # | Item (from ad5) | Verdict | Visible proof |
|---|---|---|---|
| B1 | `connect_bunkers` must show two bunkers joined, unlike `line_link` | MET | `RUN/tmp/ad7/icons_1x_4x.png`: 2 bunker blocks with hatches, shafts, one U bore, two-way arrow. line_link is a lined tunnel seen end-on. Distinct at 1x |
| B2 | `send_vehicle` readable at 1x; `portal` gantry upright | MET | Same strip: an 8-wheeled APC and arrow going into the eye; portal has two posts and a beam around a ringed eye. At 1x the APC is a small green shape but reads as a vehicle with the arrow |
| B3 | Rubble order one way everywhere (sorted, key 3.2); no booth glass over boulders | MET | manifest `rubble_n/w class sorted key 3.2`; SPRITES.md collapsed row "class sorted, key 3.2 ... never ground"; `coll_{n,w}_2x.png` booth behind heap; report `collapsed n differing=2461`, `w 2968` (was 2812/3332) |
| F1 | `cab_ok` blink restored | MET | My recount: `cab_ok_n vsPass1 0`, `cab_ok_w vsPass1 0`, frames [0, 0, 7] px from frame 0 |
| F2 | Rubble cone: no faceted dome / paving look; no rim arc | PARTLY | The seam lines are gone, but the dome is still flat wedges: front-left region (10,85)-(50,125) of `rubble_n` has 52 colours, top 3 = 31% of pixels. The approved floor has 132 colours, top 3 = 13%. A new 1 px base outline now runs round the whole heap (`collapsed_booth_rubble_art4.png` diff, red ring). **Blocking (fix 1)** |
| F3 | `build_dig` rock face not boxes | PARTLY | Boxes became tilted plates of one kind: leaning cards (`dig_n_3x.png`). Floating spoil blocks; no drill holes despite SPRITES.md. **Blocking (fix 2)** |
| F3 | `build_shell` flat wall; loose cage | PARTLY | The cage is now on the wall (met). The left wall reads as dotted wallpaper, not sprayed concrete. The formwork boards stand loose mid-floor (`shell_n_3x.png`). **Blocking (fix 3)** |
| F4 | `leaf_w` frame 0 to 1 detail pop; weak ram at 1x | NOT ADDRESSED | `leaf_w_n/w differing=0` vs start; fixcheck does not mention it. Non-blocking (orchestrator accepted the east-leaf height change; the west pop remains polish) |
| F5 | Booms uncut | MET | My recount: `boom_a_n vsPass1 0`, `boom_b_w vsPass1 0` |
| F6 | 1 px cut-edge lines (lip, belt, duct, booth triangle) | NOT ADDRESSED | Unchanged sprites (pixcmp 0). Not noticeable at 1x. Non-blocking |
| F7 | Wall mains outside the strips (floor question) | MET as a finding, NOT MET as art | The artist found that the game floor draws no red/green mains (`under_floor_view.gd:849,858`, `g11_bunker.gd:216-224`; I did not re-open these), so the elbows are the right idea. But both elbows are cut in half by the strip edge (fix 4) |

## 2. Rubble, build_dig, build_shell as a player sees them
- **1x** (`stage_1x.png`): the rubble reads as a tan dome, smooth on its near half, with rubble and a fan of sticks at the back. `build_dig` reads as a row of leaning terracotta tiles. In `build_shell` the dotted left wall and the plywood fence in mid-floor read first.
- **3x** (`rubble_n_3x.png`, `dig_n_3x.png`, `shell_n_3x.png`): the debris half of the heap is good. It has angular blocks of mixed size, mesh and bolts, at the approved drawing's level. The cone half, the dig face and the shell's left wall are below the approved drawing's detail: its floor and walls carry continuous fine texture, while these carry flat tones or sparse dots.
- Answer: **real broken rock, only on the back half of the heap. Not a real cave-in, not a real fractured face, and only one third of the shell wall is real sprayed concrete.**

## 3. Pipe ends and the remaining differences
- **Pipe ends: wrong.** `wall_pipes_0_{n,w}` is 33 px wide, and it has opaque pixels on both edge columns. The elbow and flange cross the strip border, and nothing draws the rest. `elbow_8x.png`: the reference shows a full hooked elbow and collar. The composite shows half of it, cut on a vertical line, in launch n, launch w and collapsed w. That half explains the rise of about 50-65 px in the remainder that fixcheck puts down to "outline pixels". The fixcheck's proof points at the *reference* panel, not the composite.
- **Other remaining differences.** In launch, service and blocked: 1 px edge lines (non-blocking, as ad5). In collapsed: the heap's base outline, the lost right-foot debris, and the bolt poking up beside the booth (part of fix 1).

## 4. Did anything that passed get worse?
Spot check of `pixcmp_start_art4.txt` with my own script against `RUN/tmp/art4/start` and `RUN/tmp/art2/pass1_assets`. Every count matched the artist's file:
`leaf_w_n 0`, `booth_launch_n 0`, `gantry_2_w 0`, `beacon_n 0`, `build_fit_w 0`, `sig_out_red_n 0`, `wall_far_n 0` (vs start). Booms and cab_ok are 0 against pass 1. `sign` lost 12 px to the elbow.
No regression apart from the half-drawn elbow (new in this pass) and the new base outline on the rubble.

## 5. manifest.json vs SPRITES.md
These agree on every class (aprons, backs and the 3 build stages are ground, the rest sorted), every key quoted (booth 1.3, rubble 3.2), frame counts and rates (belt 16/12, fan 8/48, beacon 8/8, booth 32/7, cab 3/4, leaf 9, boom 8), footprints and door cells, and icon ids. North and west names have identical class, key, frames and hz (scripted check, no mismatch).
Gaps (non-blocking, but a programmer will trip on them):
- `manifest.states` is `{}`. The per-state draw lists live only in SPRITES.md. Fill it or drop the key.
- Booms and leaves have no `hz`. SPRITES.md gives no closing rate either.
- SPRITES.md's pass-2 section still says rubble has "420 chips", the dig has "drill holes", and the icons are "kit-rendered subjects". These are stale or not visible.
- `rubble` stores `w/h/frames` as ints; every other prop uses floats.

## Fix list (REJECT)
1. **Rubble** (`rubble_{n,w}`): break up the near half of the cone. Make it a talus of loose broken rock at the same density as the back half: mixed block sizes, shadowed gaps, fines showing as texture, not flat wedges. Drop the 1 px dark base outline, or match the reference, which has none. Hide or shorten the ball-headed bolt that pokes above the heap beside the booth, and keep the right-foot debris the reference has. Re-run `--proof` and check `cutaway_collapsed_{n,w}` at 1x.
2. **`build_dig_{n,w}`**: the face must read as fractured rock at 1x. Use irregular blocks of varied shape with jagged outlines and depth, not same-kind upright plates. Use rock tones that match the approved drawing's grey-brown rock, not terracotta. Show half-barrel drill holes, as SPRITES.md claims. Put the spoil on the floor (a muck pile at the face), with no blocks floating at wall height.
3. **`build_shell_{n,w}`**: give the left wall the same continuous rough sprayed texture as the corner wall, not sparse dots. Either fix the formwork panels to the wall where the lining will be cast, or lay them as a stack on the floor. Do not stand them loose as a fence in the middle of the room.
4. **Pipe elbows** (`wall_pipes_0_{n,w}`, and check `wall_pipes_4_{n,w}`): widen the strip or move the elbow so the whole elbow, flange and wall plate are inside the sprite. Prove it in the *composite* panel of `cutaway_launch_{n,w}` at 8x against the reference.

## Non-blocking polish
- `leaf_w` frame 0 to 1 detail pop and a weak ram at 1x (ad5 follow-up, untouched).
- 1 px cut-edge lines at the apron lip, belt and duct, and the booth triangle.
- Fill `manifest.states`, add `hz` for leaf and boom, and remove the stale pass-2 claims from SPRITES.md.

## NOT VERIFIED
- The artist's file citations for the game floor's wall pipes (`under_floor_view.gd`, `g11_bunker.gd`). Not re-opened.
- Leaf, boom and beacon frames one by one, belt and fan motion, and the `window_*` pictures.
- A real in-game render with unit sprites on top.
