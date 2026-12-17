# LOG-01a tunnel portal: in-game sprites

Output: `assets/art/g13_portal/` (`manifest.json`, `props/*.png`, `icons/*.png`). Generator: `tools/art/g13_portal_sprites.gd`.
It runs the APPROVED drawing (`g13_floor_portal.gd`, `g13_floor_portal_service.gd` via `g13_floor_kit.gd`), drops what the game owns
(the Leviathan, APCs, every standing figure, hall wall services), sorts the remaining faces into layers by where they stand, and renders each
layer with the kit's renderer and seeds. Things the approved art lacks (door closing frames, boom raise frames, lane lamps as overlays, collapse
rubble, dig and fit-out stages, command icons) are built with the same kit helpers. No approved script was edited.

## Regenerate
```
G=<godot 4.7.2 console>
$G --headless --path . -s tools/art/g13_portal_sprites.gd -- --gen          # all props, ~5 min, one process
$G --headless --path . -s tools/art/g13_portal_sprites.gd -- --icons        # the four 32 x 32 icons into the manifest
$G --headless --path . -s tools/art/g13_portal_sprites.gd -- --gen --part=rubble,stages   # rubble + build stages only (--part keeps the rest of the manifest)
$G --headless --path . -s tools/art/g13_portal_sprites.gd -- --proof=<abs dir>   # composite + diffs (~100 s)
```

## Anchor, sizes, names
- Every prop is placed like the g11 props: draw at `iso(origin) - pivot`, where `origin` is the footprint's origin tile (north wing: the
  tile at its west end of the far row; footprint 5 x 6, door cells local (1..3, 5). West wing: footprint 6 x 5, door cells local (5, 1..3)).
  `iso(x, y) = ((x - y) * 32, (x + y) * 16)`.
- Names end `_n` (north zone) or `_w` (west zone). The west wing is the same wing built on the west wall (scene transposed x <-> y in world
  space, rendered with the kit's single light), so light falls on the same screen side; the booth stays on the far wall.
- `class: ground`: draw before every unit (apron, chamber back, build stages). `class: sorted`: sort with the units by key
  `origin.x + origin.y + key` (manifest `key`). Long walls and the gantry are cut into 1-tile column strips (`front_east_0..4`,
  `gantry_0..4`), each with its own key, so a vehicle passes between them.
- Sheets (`frames` > 1) are horizontal strips of `frames` cells of `w` x `h`, one shared pivot. `hz` = phases per second.
- Footprint and door cells are in `manifest.footprints`. The per-state draw lists below are also in `manifest.states` (names without the side
  suffix, `*` = strips 0..4, frame -1 = play the sheet at its `hz`).

## Draw order per state (north names; `_w` for the west)
| State | ground | sorted |
|---|---|---|
| build: dig / shell / fit | `build_dig`, `build_shell`, `build_fit` (chamber stages) | none (the game's scaffold and pallet go on top) |
| launch | `apron_launch`, `back_launch` | `wall_far`, `wall_near`, `sign`, `leaf_w`/`leaf_e` frame 0, `boom_a/b` frame 0 (down), `cab_ok`, `booth_launch`, `front_east_*`, `gantry_*`, `sig_out_red`, `sig_inn_red`, `wall_pipes_*`, `fan_stand`, `fan_blades`, `skip`, `duct`, `belt`, `beacon` |
| service | `apron_service`, `back_service` | as launch without the launch gear; `boom_a/b` frame 7 (up); `booth_service`; lamps `sig_<lane>_green/red` from the sim |
| blocked (raid) | `apron_blocked`, `back_service` | booms frame 0, `sig_*_red`, `leaf_w/leaf_e` frame 8 (shut), `cab_alarm`, `booth_service` |
| collapsed link | `apron_blocked`, `back_service` (as blocked) | as blocked plus `rubble` (heap in the eye): **class sorted, key 3.2** like every sorted prop, never ground; it sorts in front of the booth glass (key 1.3) |
Closing: play `leaf_w`/`leaf_e` frames 0 -> 8 and `boom_a/b` frames 7 -> 0 (raise is the reverse). The Leviathan and APCs are the game's own unit
sprites (their cutter spin is the g12 spin layer). The launch rails, reaction frame and lining segments are baked in `back_launch`.

## Animated sheets
`belt` 16 phases (one lump spacing, 12/s), `fan_blades` 8 (a quarter turn, 4 blades, 48/s), `beacon` 8 (one turn, 8/s), `booth_launch`
and `booth_service` 32 (the approved loop, operators idle/working, 7/s), `cab_*` 3 (lamp blink, 4/s), `leaf_*` 9 (3/s: a 3 s close),
`boom_*` 8 (4/s: a 2 s lower or raise). The leaf and boom rates are PROVISIONAL: the sim has no gate time yet.

## Icons (32 x 32, the catalog's frame ring): `icons/connect_bunkers.png`, `line_link.png`, `send_vehicle.png`, `portal.png`, ids `us_<name>` in `manifest.icons`.
Drawn pixel by pixel at 1x (`_icon_draw`), one subject per icon, 1 px dark outline, muted concrete / olive / earth, one accent:
`connect_bunkers` a section through the ground, two bunker blocks with yellow hatches, a shaft under each, ONE bore joining them, green two-way arrow;
`line_link` looking down a bored tunnel: concrete lining rings going into the dark, segment joints, the nearest ring's top-right segment still open, roadbed and rails;
`send_vehicle` an 8-wheeled APC in side view driving nose-first into the eye (the part inside is in shadow), green arrow;
`portal` the eye with its yellow / black seal ring in the wall, the gantry upright: two yellow posts and a beam. 1x check: `evidence/s1/portal/icons_strip_1x_4x_art4.png`.

## Parts the approved sheet does not have (passes 2-4, 2026-12-15; none of these has been seen or approved by the owner)
- `wall_pipes_0..4_{n,w}`: the green and red mains over the five wall columns (sorted, key = plane + strip mid - 1). The game's bunker floor does not
  draw these mains (its wall tiles carry grey / rust pipes only), so each main ends in an elbow into the wall with a flange collar and a wall plate.
  Pass 4: the elbows sit at x 7.3 and x 11.75 and the mains are cut at the elbows (`_clip_mains`), so the whole elbow, collar and plate lie inside
  `wall_pipes_0` and `wall_pipes_4` and no stub runs past them (the mains sit 0.14 tile off the wall, 4.5 px left of the strip columns; at x 7.06
  the strip edge cut the elbow in half). `sign` changed with it: pixels the old main and elbow hid are the sign's again.
- `leaf_w` / `leaf_e` (9 frames): vertical hinge barrel, ribs, rails, ram on a floor pedestal, locking bar, lugs and a rubber seal. West leaf 10 m,
  east leaf 10 m in frames 1-8. **Orchestrator decision (2026-12-15):** frame 0 stays the approved low cutaway east leaf (1.1 m); from frame 1 the
  east leaf is full height like the west one (a blast door), so the height changes once, 0 -> 1. Evidence: `evidence/s1/portal/leaf_choice/`.
- `cab_alarm`: red screen, blinking, red lamp; `beacon`: 8 distinct frames (rotating lens). `boom_a/b` and `cab_ok` are pass 1 (rendered alone, uncut).
- `rubble` (sorted, key 3.2): the collapse heap of an unlined link. Rendered for its form (a fines cone at the angle of repose, about 125 angular
  blocks, 34 big slabs at the toe and flanks, chips), then every rock pixel is painted as broken rock at 1x (see below). Three short rock bolts lie in
  the heap with their plates on the rock; the torn mesh hangs off the crown. No sel-out outline: the heap meets the floor without a dark line. The toe
  is ragged, with a few stones rolled out onto the floor. Pass 5: a soft semi-transparent contact shadow (iso ellipse, alpha at most 0.42) under the toe.
- **One chamber through the stages (pass 5).** `build_dig`, `build_shell` and `build_fit` cover the finished chamber exactly: the same corners, wall
  lines and wall-top height (the shaft cut `PO.NCUT` lined to `K.WHM` by `K._shaft`; constants `CX0 CX1 CY0 CY1 CTOP` in `g13_portal_sprites.gd`).
  Screen boxes from the pivot, n: dig (-209,-121)-(241,177), shell (-209,-121)-(242,178), fit (-209,-121)-(241,178), back_service
  (-209,-121)-(241,177); w mirrored. The rock stands at or just behind the finished wall lines; the camera-side rock is left standing where the bulkhead
  and the east wall will be, cut at 1.1 m, so the 12 m door opening is there from the dig on; the booth's corner is dug out with the rest.
- `build_dig`: the blasted cavern. Rock walls of tilted blocks about as tall as wide, painted as fractured rock in the approved drawing's grey-brown;
  half-barrels as short shaded grooves (0.5-1.6 m, staggered heights, uneven spacing, darker on the shaded side, ending where their block ends) on the
  west wall and the face; the next round drilled in the face where the eye will be (cut holes and three rings); two spoil heaps lying on the floor at
  the face; gravel floor at low contrast.
- `build_shell`: shotcrete on the dug rock with its inner face on the finished wall line: the west wall, the face from the west corner to x 10.2 and
  the camera-side rock (one continuous lumpy texture, rebound at the foot); the rest of the face still raw rock with mesh pinned to it; the rock rim
  shows on the wall tops; the rebar cage on spacer ties against the sprayed face; the formwork stacked flat on two bearers; the hose on the floor.
- `build_fit`: unchanged since pass 1.

## Pixel pass at 1x (pass 4)
The kit renderer fills each face with one flat tone (speckle 0.03) and sel-outs every silhouette, so a cone of boxes reads as a faceted cone, a wall of
boxes as cards and small boxes as dots, however many are added. That is why passes 1-3 kept failing on the rubble, the dig and the shell. Pass 4 keeps
the render for the form (silhouette, depth order, light and shade) and paints the material into the 1x image (`_paint_mat`, `_mat`): each layer is
rendered alone, and every pixel where the full render still shows that layer is repainted from its own canvas position and rendered colour:
`rock` (Voronoi stones of mixed size with a lit and a shaded facet, dark gaps), `face` (big fracture planes along a joint set, few open joints),
`gravel`, `crete` (lumpy sprayed relief lit from the upper left, cloudy nozzle passes, air voids) and `slab`. Same idea as the carrier's
`smoke_layer`. The functions are pure, so the proof's one-piece reference paints the same pixels on the heap.

## Deliberate differences from the approved sheet
Wall mains outside the five strips (the game's floor has no red / green mains: they end in elbows into the wall, see above), the white-and-red crate beside them, the Leviathan, APCs and all figures except the booth operators are not baked.
The sheet's rock hole clip is not in the sprites (the game cuts its own rock). The belt and duct hall-side parts are drawn only in the proof. Proof: `.plan/g13/run/evidence/s1/portal/proof5/` (pass 4; `proof4/` is pass 3, the files at the folder top are pass 2).
Measured remainder of the cutaway proof (sprites against the one-piece render): not 0. See `fixcheck.md` for the numbers and groups.

## Ring enlarged 2026-12-16 (owner's decision; the picture is not yet seen by the owner)
`tools/art/g13_floor_portal.gd` `EYE_R` 5.6 m, `EYE_Z` 3.5 m: a circle cut by the floor (flat invert, chord 8.74 m), headwall ring, brush-seal band with bristles,
dark bore with lining rings scaled to the floor, lamps. The service jet fans stand on brackets on the face wall beside the ring (x 7.38 / 11.62).
`g13_portal_sprites.gd`: dig-face grooves skip the ring, drill rings run to 4.5 m, `RUBBLE_SCALE` 1.25. Sprites regenerated: 11 files changed (`manifest`,
`back_launch` and `back_service` n and w, `build_dig`, `build_fit` n and w, `rubble` n and w), the rest identical (`evidence/s1/fx7-sprite-diff.log`).
In the view (`portal_view13.gd`): `OPEN_R` 1.4 tiles, the `BODY` table holds every vehicle's measured half width and height, `ring_pieces` draws a vehicle at the mouth
in strips: in front of the wall plane full light and opacity, behind it darkening with depth (`FADE_DEPTH` 1.6 tiles, cubic) and clear at the end; the spin layer takes the same cut;
a machine working or waiting at the eye is cut by the opening too (`cut_for`). Real-game shots refreshed 2026-12-16: `shots/launch.png`, `blocked.png`, `service.png`.
`shots/dig.png`, `shell.png`, `fit.png`, `collapsed.png` were refreshed in the fx25/fx28 round below.

## Fix round fx15, 2026-12-16 (answers review ad11; none of this has been seen or approved by the owner)
- **Crown (B-047).** The two views never differed: ad11 measured n at x 261 and w at x 175, columns of different distance from the crown. At the crown column both had 1-2 px of wall face between the coping's lower edge and the ring. The collar is now eccentric (`PO.collar_t`: 0.6 m radial depth over the crown, 1.4 m at the sides and feet, cast joints every 15 degrees, a darker shadow edge), the opening (EYE_R 5.6, EYE_Z 3.5, centre, flat chord) is unchanged. Measured (`tmp/fx15/m2.py`, min over all columns of the ring): wall face above the collar 10 px in n and 10 px in w, in back_launch and back_service (was 1 and 1).
- **Bore (B-048).** The tunnel inside the opening is painted per pixel by `_bore` in the game's own parallel projection, as rays into a 5.6 m round bore with a flat invert: floor strip along the axis (up-right in n, up-left in w), lining rings 1.5 m apart shifted along the axis (they do not shrink), 7 segments staggered, a slab invert with joints and kerb strips, the wing's dashed centre line carried on, wall lamps every 3 m, all lit by the view's own fall (`fade_at`: cubed over 1.6 tiles, black at 6.4 m). Service: lined. Launch: raw bored rock with cutter scoring and a muck floor. The slab floor of the wing now runs level to the lining (no step at the mouth).
- **Stages (B-049).** `build_dig`: contour holes on the opening's profile plus rings of holes and the cut, centred on the eye in screen space, 11.2 m wide, with a dashed survey-orange break-out line; the lower half lies behind the spoil heap and floor. `build_shell`: the ring's rebar (4 hoops, stirrups every 10 degrees), the left half shuttered with plywood, raking props, on the ring plane at the same place and 14 m across; the old flat cage is gone. `build_fit`: the same ring with a soft-eye panel (board lines, bolted flange, ribs) closing the opening.
- **Cosmetic.** Wall lamps that touch or come within 4 px of the collar are dropped (`PO._trim_lamps`, the chamber lamp at y -5.5). Collapsed: the mesh hangs from pins on the crown arc, wires bowed out and sagging, torn ends, stones caught in it, a hanging lining slab, two hanging rock bolts (`_crown_mesh`).
- **Fan (B-043).** An axial fan on a skid: round casing 2.2 m across with flanges and a bellmouth, terminal box, plenum, round yellow duct 1.6 m (riser, run over the door's west edge at x 8.25 clear of the leaf and the machine, flanged joints, two posts), mouth with housing, motor hub and 8 swept blades; `fan_blades` is 8 phases of 45 degrees at 48/s. Sizes and pivots of `fan_stand`, `fan_blades`, `duct`, `apron_launch` (its shadow) changed with the drawing; names and sort keys did not.
- **Cab alarm (B-028).** A black base and a red dome lens with a round halo and a hot core; lit in frame 0 only, dark maroon in frames 1 and 2 (one flash in three at 4 frames/s). Cab screen and dots unchanged. `cab_alarm` is 8 x 20 px now (pivot y -49).
- Back sprites keep their size and pivot. Changed: manifest, apron_launch, back_launch, back_service, build_dig, build_shell, build_fit, cab_alarm, duct, fan_blades, fan_stand, rubble (n and w), plus wall_near_n (one pixel). The other 72 files are byte-identical (before: `tmp/fx15/before/`).

## Remaking the contact sheets and loops

The sheets paint the tunnel with the same painter as the game sprites (`tools/art/g13_floor_portal_bore.gd`). `<out>` is a scratch folder; copy the sheets, stills and loops into `docs/g13/contact/floors/`, not the frames.

```
godot --headless --path . -s tools/art/g13_floor_portal_render.gd -- --floor=portal --out=<out> --frames=0-31 --sheet
godot --headless --path . -s tools/art/g13_floor_portal_render.gd -- --floor=portal_service --out=<out> --frames=0-31 --sheet
python tools/art/g13_floor_gif.py <out> floor_portal
python tools/art/g13_floor_gif_crops.py <out> floor_portal wing:800,150,760,570 --full-scale 0
```

The last two lines also run with `floor_portal_service`.

## Service loop path fix (B-075: fx33, redone by fx41 2026-12-17; not yet seen or approved by the owner)
- The door is a 4 m deep passage through the 7.35 m hall wall (gate x 8..11, wall y -1..0, roofed by the wall's rock cap). The kit shows what stands in the passage through the gate's mouth (the y = 0 quad), what stands in the chamber over the wall top, and the near (east) jamb x 11..12 in front of both. That is the correct sort; no overlay is needed.
- fx33's `_passage` overlay in `g13_floor_portal_render.gd` is removed. It redrew both APCs over the convex hull of the whole gate box, and that hull includes the near jamb's face and cap, so the hull was painted over the jamb (ad15 frame 7) and cut with a hard vertical edge at the hull's side (frame 17).
- Path (`g13_floor_portal.gd`): the APC is 1.5 x 2.1 tiles (6 x 8.5 m). The old lanes x 9.0 / 10.0 put the inbound APC 0.25 tile from the near jamb, and its turns and the parking run crossed the east boom and gantry post. Both APCs now run on the door axis `DOOR_X` 9.5 (the eye's axis too) in one straight line from the hall side of the gantry (y 3.2 out, y 5.4 in) to 12 / 10 tiles down the link. They are straight on the axis for the passage plus at least 1.5 tiles (6 m) on each side before any turn. `PARK` moved to (14.0, 4.6), south of the gantry line, so the way out (west, then one 45-degree step onto the axis between the gantry posts) and the loop in clear the posts, booms and guard.
- Timing: departure `ss(0.05, 0.41)`. The door frames show the APC either in the passage (out f07, in f19: one piece in the mouth, cut only by the near jamb and the lintel) or wholly past the wall (out f08, in f18: one piece over the wall top, its foot behind the cap). No frame has it half over the rim. The arrival keeps the eased hairpin; facings step 45 degrees at most a frame (out 180, -135, -90; in 90, 45, 0, 0, -45, -90, -135, 180).
- Checked by `RUN/tmp/fx41/poses.gd` (per-frame pose, extents, obstacle hits, facing step: no hits, no turn while the APC is within 0.5 tile of the passage, max 45 degrees) and by reading 2x door crops of every frame of both loops (`RUN/tmp/fx41/after_loop_*.png`, `after_wing_*.png`, `after_hall_*.png`). Before/after: `RUN/evidence/s1/fx41-service.png`.
- Rebuilt: `floor_portal_service.png`, `_sheet.png`, `_loop.gif`, `_wing_loop.gif` (commands above). The launch sheet and loops are unchanged.
- Open for the owner: the wing's painted centre line (x 9.5) now runs under the APCs, because one 6 m APC fills the bore's floor chord (8.74 m) and traffic is single file. The strip labels in `g13_floor_portal_service.gd` still point at the old parking spot (14, 3.0).

## Fix round fx25/fx28, 2026-12-16 (answers review ad12, B-061, B-064, B-065; not yet seen or approved by the owner)
- **Sprite `beacon_red` (n and w, 34 x 31 px, TWO frames: lit and unlit), re-made for B-061 (fx30; not yet seen or approved by the owner).** A rotating-beacon housing bolted to the top of the shut door leaves, mid-door (x 9.5 in wing space): steel mounting plate with four bolts, drum, flange, lens in a four-rod guard cage, cap. Frame 0 lit: red lens, bright sliver, halo. Frame 1 unlit: the same housing, dark maroon lens, no glow. Drawn by `_beacon_red(lit)` in `g13_portal_sprites.gd` (`--gen --part=fan`; no post). The view shows it only in the blocked state, mode `flash` (frame 0 / frame 1, never nothing); FOOT box `[2.36, 8.92, 2.64, 9.08, 11.1]` sits inside the header's footprint. Shots: `shots/blocked.png` (lit), `shots/blocked_unlit.png`.
- **Fit plug (B-064).** `build_fit` n and w: plank joints now run on the wall plane (vertical boards), not as flat screen rows.
- **Launch (B-065).** `back_launch` n and w: the bore has a muck floor plane. `duct` n and w: the 1.6 m duct ends in a flexible vent bag toward the Leviathan's vent; the supports are redrawn. The wall mains are hidden behind the duct in the sheet. `fan_blades` and `fan_stand`: swept blades, new stand. `rubble` n and w: fewer, darker mesh wires, bolts kept. `build_dig` n and w: drill holes darker so they show at 1x.
- Changed files (git diff against HEAD): manifest, back_launch, build_dig, build_fit, duct, fan_blades, fan_stand, rubble (n and w), plus the new beacon_red_n/_w. Every other sprite is byte-identical to HEAD. Shots in `shots/` are all retaken with `--sim-thread=off`, full screen cropped at (370, 78, 860 x 542). Sheets and loops in `docs/g13/contact/floors/`: `floor_portal*` changed; `floor_portal_service*` rebuilt and byte-identical to before.
- Evidence: `.plan/g13/run/evidence/s1/fx28-*.png` (before and after crops), `fx28-tests.log`.
