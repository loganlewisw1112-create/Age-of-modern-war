# ANIM12 lane `inf_fit`: foot units of art group `g12_fit`

Generator: `tools/art/g12_fit.gd` (infantry part: `_figure` and the crew hook in `_unit`) and
`tools/art/g12_fit_figures.gd` (the part rig, from "G12 slice 12 (ANIM12): the part rig" down).
Regenerate: `godot --headless --path . -s tools/art/g12_fit.gd`
Check: `godot --headless --path . -s tools/art/anim12_check.gd -- --group=g12_fit --infantry --strip=<dir>`
Result on the last run: `ANIM12_CHECK_INF group=g12_fit units=19 ok=19 skip=0 fail=0`; vehicle check
`ANIM12_CHECK group=g12_fit units=12 ok=12 skip=0 unarmed=3 fail=0`, and every vehicle, building and icon PNG in
`assets/art/g12_fit/` is byte-identical to the copy hashed before this lane started.

## The part rig (used by every unit below)

Each figure in a picture is found as an opaque 8-connected component (a crew: every soldier separately; a Shadow
soldier or the officer: one figure). Its pixels are split into five parts by height above the feet and side:

| Part | Pixels |
|---|---|
| leg A / leg B | below 42% of the figure height, split at the feet centre |
| head | above 80% of the height |
| arms + weapon | between hip and head, more than 10% of the height out on the facing side |
| torso | the rest (pack, gear, chest) |

Every part has its own affine move, drawn by inverse mapping so no holes open: a leg pivots at the hip and its foot is
placed where the gait puts it; the torso, head and arms lean from the hip and move with the pelvis; the arms and weapon
also swing, recoil or dip about the hands. Nearer parts are drawn over farther ones (the nearer leg by its foot
position; the weapon over the torso when the figure faces the camera, under it when it faces away). The ground shadow
stays where it is. The team mask is taken through exactly the same pixel mapping; drawn pieces (arm, grenade, magazine,
belt, rocket, flash) carry no team colour. Integer pictures in, integer pictures out: a re-run writes the same bytes.

Modelled on (no web search was used in this lane; these are the standard references):
- Walk: the four key poses of the human walk (contact, down, passing, up), here as a 6-phase cycle with a duty factor of
  0.5: each foot is planted for half the cycle and slides back at a constant rate while planted (that is what keeps it
  still on the ground while the sprite travels), then lifts and swings forward on a half-sine. The pelvis is lowest at
  the double-support contact and highest at passing (sin squared bob). Arms and rifle counter-swing a little.
- Run: duty factor 0.38, so there are flight phases with both feet off the ground; the body is higher in flight, lower at
  mid-stance, leans forward 0.16 and the arms pump. `run_0` and `run_3` are the old approved pictures and serve as the
  two contact phases; the rig draws `run_1`, `run_2`, `run_4`, `run_5` between them.
- Shoulder fire: recoil pushes the shoulder back (torso lean -0.06), the weapon moves back along its axis and the muzzle
  climbs. Built from the old `fire` picture, so the flash stays.
- Magazine change (rifle drill): weapon dropped and canted muzzle-down to bring the magazine well up, head down,
  magazine out low in the off hand (`reload_0`); weapon coming back up with the new magazine being seated (`reload_1`).
- Grenade throw: wind-up with the weight on the rear leg, lead foot forward, rifle let down on its sling, throwing arm
  back and up with the grenade (`throw_0`); release and follow-through over the lead leg, rear heel up, arm forward and
  down, grenade in flight ahead (`throw_1`).
- High crawl seen from above: the figure laid along its facing (full length on a diagonal, 75% when seen end-on, 80%
  scale), one knee drawn up and out with the arms reaching ahead, then the other knee with the body slid forward.

## Shadow Coalition soldiers (14): `x_ambush_cell`, `x_anchor_tech`, `x_broker`, `x_cell_at`, `x_cell_sapper`,
## `x_death_assault`, `x_ghost_infiltrator`, `x_pmc_assault`, `x_pmc_rifle`, `x_pmc_sniper`, `x_shadow_decoy`,
## `x_shadow_pathfinder`, `x_shadow_signal`, `x_sleeper_cell`

Four facing rows kept, cell 80 x 64 and pivot (40, 54) unchanged, the 20 old columns unchanged (idle pixel-identical).
After them, 19 new frames drawn from the gear-stamped approved `idle` (and `fire` for `fire_s`):
`walk_0..walk_5, run_1, run_2, run_4, run_5, idle_0, idle_1, fire_s, reload_0, reload_1, throw_0, throw_1, crawl_0,
crawl_1`, then the same 19 names with `_nvg_down`, drawn the same way from `idle_nvg_down` / `fire_nvg_down`.
58 columns in all. The team mask now lives in this group (`units/<id>_mask.png`, old 20 columns copied from
`g10_coalition`, new columns mapped with the frames).

| Set | What moves |
|---|---|
| `idle_0` / `idle_1` | breath in (pelvis and everything above rise 1 px, legs straighten) / weight onto one leg, head turned to scan, muzzle dipped |
| `walk_0..5` | both legs swing and plant, pelvis bob, rifle counter-swing, slight lean |
| `run_1/2/4/5` | long stride with flight, forward lean, arm pump, body high in flight |
| `fire_s` | recoil: shoulder back, weapon back and up, flash from the old `fire` picture |
| `reload_0/1` | weapon down and canted, magazine out; weapon rising, magazine seated |
| `throw_0/1` | wind-up and follow-through as above, legs in a throwing stance |
| `crawl_0/1` | prone along the facing, alternate knee and arm reach |

Gear (pack, antenna, launcher, dish, leaf cover) belongs to the torso part and moves with the torso. No Shadow soldier
needed `anim12_skip`.

Manifest: each entry gets the longer `frames`, `mask` = `units/<id>_mask.png`, and
`anim12_inf = {"v": 1, "base": 20, "nvg12": 19, "note": ...}`. `g10.anim_board`, `nvg_offset` (10) and the old columns
are unchanged, so the game keeps working as before.

**Runtime:** the game does not play the new columns yet. Coalition soldiers are drawn through
`BatchArt.coalition_pose()` (because `g10.anim_board` is true), which only knows `idle / walk_a / walk_b / run_0 / run_3
/ fire / hit` plus `nvg_offset`; `inf_cols()` / `a61` would also need `crouch`, `prone`, `fire_c`, `fire_p` and
`wounded`, which these sheets do not have, and that path has no goggles-down handling. The exact change was posted on the
board as `need coalition_anim12` (file `presentation/view/batch_art.gd`, `cache_unit` and `coalition_pose`): build
`g10.a12` / `a12n` from the frame names and pick walk / run / idle / fire columns from them, `_nvg_down` columns by name.

## Crews and officer (8 facing rows; only the failing sets redrawn, idle and every other column untouched)

The rig runs on the source picture before the slice-5c fitting (sandbags, crates, standard) is laid on, so the fitting
stays over the men as before. Every alive sheet (`_a1`, `_a2`, `_a3`) gets the same redraw.

| Unit | Sets redrawn | What moves, modelled on |
|---|---|---|
| `a_g71_mg_crew` | reload, throw | belt-fed MG drill from the firing picture, flash removed: `reload_0` gunner sits up and lifts the feed cover, assistant gunner leans in with the belt from his hands to the feed tray; `reload_1` gunner back down on the gun, assistant crouched beside it, new belt hanging from the feed. Throw: the biggest man throws (wind-up, follow-through), the others take cover, lower on the release. |
| `a_hmg_team` | reload, throw, crawl | as the MG crew; crawl: every man prone, alternate knee and arm reach |
| `b_at_rocket_team` | reload | rocket launcher two-man drill: `reload_0` loader lifts a rocket to shoulder height; `reload_1` loader crouched in, rocket sliding into the rear of the tube on the gunner's shoulder |
| `b_grenadiers` | reload | break-open launcher: every grenadier drops the muzzle with a round at the breech (`reload_0`), then closes and raises it (`reload_1`) |
| `b_commander` | idle, walk, fire, reload, throw, crawl | the officer as a single figure through the soldier rig with 1.5x moves (he is about 20 px tall); `fire_s` is a one-handed pistol shot with the arm drawn out and a flash; reload is a pistol magazine change |

Known limits:
- `run`, `crouch`, `prone`, `fire_c`, `fire_p`, the G7 and G8 sets of the crews are not touched (they passed).
- For crews and the officer the runtime maps `walk_0` / `walk_3` / `idle_0` / `fire_s` back onto the old `walk_a` /
  `walk_b` / `idle` / `fire` columns (`batch_art._a61_block`), so in game the officer's redrawn `walk_0`, `walk_3`,
  `idle_0` and pistol `fire_s` are not shown; the other redrawn columns are.
- Gunner and loader are chosen geometrically (gunner = the man nearest the muzzle flash, loader = the man nearest the
  gunner). Where two men touch in a picture they are one component and move together.
- A few pale pixels of the old tracer trail can remain in a crew reload frame.
