# LOG-01a portal floor sprites, second submission: art director review (ad5)

Reviewer: ad5 (independent; made none of this art, did not review the first pass). Date 2026-12-15.
Bar: the approved drawing `docs/g13/contact/floors/floor_portal_sheet.png`. Nothing here is an owner approval.

## Verdict: REJECT

The redraw has fixed most of the first review: the cut now matches the drawing well, the door leaves keep their height and show how they work, and the rubble, dig stage, alarm and beacon have all been redrawn. Two things a player would see still block it:
1. **Icons.** At 1x, `connect_bunkers` and `line_link` are both a grey tunnel tube and look almost the same. Connect Bunkers is the slice's main order, and its icon does not show two bunkers being joined. At 1x, `send_vehicle` shows an unreadable grey blob, and the yellow diagonal on `portal` reads as a "cancelled" slash, not a gantry.
2. **The collapsed state's draw order is stated two ways.** `manifest.json` has `rubble_{n,w}` as `class: sorted, key 3.2`, but SPRITES.md ("as blocked plus rubble"), the board fact seq 443 ("rubble is drawn as ground") and the proof (`_layout` puts rubble in the ground list) draw it as ground. Drawn as ground, the booth glass sits on top of boulders that should hide it (`RUN/tmp/ad5/rubble_order_n_2x.png`, middle panel). Drawn with the manifest key, the booth correctly sits behind the heap (right panel), and the difference from the one-piece render drops from 2750 to 2445 px (n) and from 3209 to 2904 px (w), counting pixels that differ by more than 4 levels. Whoever puts this in the game will follow whichever source they read.

## Fix list (REJECT)
1. `assets/art/g13_portal/icons/connect_bunkers.png`: redraw so it plainly shows two bunker ends (hatches or portals) joined by one bore. At 1x it must not look like `line_link.png`.
2. `assets/art/g13_portal/icons/send_vehicle.png`: make the vehicle (Leviathan or APC) readable at 1x as it enters the eye. `portal.png`: draw the yellow gantry as an upright frame (posts plus beam), not one diagonal line.
3. Rubble order: make `docs/g13/portal/SPRITES.md` (the collapsed row), `_layout` in `tools/art/g13_portal_sprites.gd` and the board interface fact agree with the manifest (`rubble` sorted, key 3.2). Re-run `--proof`, and check `cutaway_collapsed_{n,w}.png`: no booth glass over boulders.

## Follow-up (does not block)
- `cab_ok_{n,w}` has **lost its blink**. All 3 frames are now identical (0 px differ between frames), and the sprite shrank from 21x30 to 8x15 per frame. In pass 1 the green dots blinked. In the full stack the cab looks almost the same as pass 1 (17-19 px differ), but the dots no longer move. `cab_alarm` does blink (15 px between frames 0 and 1).
- Rubble cone: the fines cone is a faceted dome with light seam lines between the wedges and tiers, so it reads like paving (`RUN/tmp/ad5/rubble_n_3x.png`). The blocks, mesh and bolts are good. Also, a 1 px dark rim arc pokes past the eye ring on the right of the heap.
- `build_dig`: the rock face is still a wall of stacked boxes, laid less evenly than before but not fractured rock. `build_shell`: the right-hand wall is flat tan with no texture, and the rebar cage stands loose in the middle of the floor.
- `leaf_w`: frame 0 (approved, plain) jumps to the ribbed leaf at frame 1. The detail pops in, but the height stays constant. The ram is a small black block and reads weakly at 1x.
- Booms: `boom_a` frames 5-7 and every `boom_b` frame now have holes cut where the gantry stands in front. In the full stack the gantry covers them (see the table below), but a unit sorted between a boom and a gantry strip would show the hole. Ideally they would be uncut, as in pass 1.
- Cut edges: 1 px outline lines remain at the apron front lip, belt and duct, plus a triangle of about 50 px at the booth glass top (as the artist's fixcheck says). They are not noticeable at 1x.

## The three questions
- **Remainder of 1158-1726 px (collapsed 2812-3332).** This is not a fault at game scale apart from the rubble order above. Outside the collapsed state the remainder is 1 px edge lines and the small booth triangle. My own recombination agrees with the proof's composite to within 4 levels per channel (2456-2718 px with differences of 1-4 levels, none larger). In the collapsed state, about 300 px of the remainder is the order problem, and the rest is the rim arc and edge lines.
- **Wall mains and the white-red crate outside columns 7-12.** These belong to the floor next door, not the portal. In the approved sheet the red-green mains and the white-red boxes run the full length of every hall wall: the west wall, the far corner and the east wall, well outside the 5x6 footprint (top panel). They are the hall's wall dressing. The portal correctly delivers only its own five strips (`wall_pipes_0..4`). NOT VERIFIED: that the bunker floor (`g11_bunker.gd`) itself draws those mains. If it does not, the portal's strips will start and stop abruptly at the wing edges. That is a floor item, not this one.
- **Rubble drawn as ground.** This is a real fault while the documents say ground (fix 3). With the manifest key it is correct.
- Orchestrator rulings applied: no lining in the rubble is correct. The east leaf's single change of height from frame 0 to frame 1 is accepted.

## First-review fixes
| # | Fix | Verdict | Visible proof |
|---|---|---|---|
| 1 | Door jamb | MET | `cutaway_launch_n/_w.png`: the jamb post next to the leaf matches the reference panel |
| 2 | Booth slab | MET (launch/service/blocked); collapsed covered by REJECT 3 | No slab in the middle panels; triangle of about 50 px left (follow-up) |
| 3 | Seams and floor diagonal | PARTLY | The diagonal is gone; 1 px lip, belt and duct lines remain (diff panels) |
| 4 | Spike on `wall_far_w` | MET | Not present in `cutaway_launch_w.png` |
| 5 | Wall pipes | MET for the portal's own columns | `wall_pipes_0..4`; mains outside belong to the floor (see above) |
| 6 | Wall cable | MET | Plain yellow dotted line in `cutaway_launch_n.png` |
| 7 | Rubble | PARTLY | Angular blocks, mesh and bolts are good; seamed dome cone and order (REJECT 3) |
| 8 | build_dig / build_shell | PARTLY | Real stages now; boxy rock face, flat wall and loose cage (`RUN/tmp/ad5/build_2x.png`) |
| 9 | Leaf height and mechanism | MET | Bounding-box heights in frames 1-8: leaf_w 126-130 px, leaf_e 125-132 px; hinge barrel, ribs and lugs visible (`leaf_w_n_2x.png`, `leaf_e_n_2x.png`) |
| 10 | cab_alarm | MET | Red screen, frames differ by 15 px (but cab_ok lost its blink: follow-up) |
| 11 | Icons | NOT MET | `RUN/tmp/ad5/icons_1x_4x.png`: catalog shading density reached, but the subjects are unclear (REJECT 1-2) |
| 12 | Beacon 8 distinct steps | MET (artist's pairwise count of 0 identical pairs; I did not recount) | `fixcheck.md` |
| 13 | service w, blocked w, collapsed w | MET (judged) | I opened `cutaway_collapsed_w.png`: the same order fault as n; service w and blocked w were not opened as pictures |

## Pixel compare against pass 1 (`RUN/tmp/art2/pass1_assets`), the check the artist left out
Output: `RUN/tmp/ad5/pixcmp_pass1.txt`.
| Sprite | Result |
|---|---|
| sig_{inn,out}_{green,red}_{n,w} (8) | differing=0 |
| build_fit_{n,w} | differing=0 |
| boom_a_{n,w} | differing=143 (frames 5-7, tip cut at the gantry beam), `RUN/tmp/ad5/cmp_boom_a_n.png` |
| boom_b_{n,w} | height changed 96 to 95 and pivot moved; arm cut at a fixed x in every frame, `cmp_boom_b_n.png` |
| cab_ok_{n,w} | size changed 63x30 to 24x15 (3 frames); now static |
| Full stack, booms and cab, every frame 0-7, pass 1 against now | launch/service n: 19-27 px; w: 17-27 px. The gantry covers the boom holes in the stack |

So the claim "these passed before and are unchanged" is **false** for the booms and the cab. The lamps and build_fit are unchanged.

## What I opened
Approved `floor_portal_sheet.png`; `cutaway_launch_n.png`, `cutaway_collapsed_w.png` (full), and crops of collapsed n/w; `fixcheck.md`,
`SPRITES.md`, `cutaway_report.txt`, `window_report.txt`, the manifest, the first review. My files in `RUN/tmp/ad5/`: `comp.py` (a compositor that follows the manifest),
`colw_rubble_2x.png`, `coln_rubble_2x.png`, `rubble_order_{n,w}_2x.png` (reference | ground | manifest key), `rubble_n_3x.png`,
`build_2x.png`, `leaf_w_n_2x.png`, `leaf_e_n_2x.png`, `cmp_boom_a_n.png`, `cmp_boom_b_n.png`, `cmp_cab_ok_n.png`, `cmp_cab_alarm_n.png`,
`icons_1x_4x.png` (4 new icons and 6 `g12_catalog/icons`), `pixcmp_pass1.txt`.

## NOT VERIFIED
- The window_*_side.png pictures, the leaf_choice/ images, service w and blocked w cutaways as pictures, and the _w leaf and rubble sheets as pictures (only their bounding-box numbers and the stack).
- Beacon frames (I relied on the artist's pairwise count), the fan and the belt.
- That the bunker floor draws the hall mains and crates outside the wing.
- A real in-game render with unit sprites.
