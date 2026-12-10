# UA-02 Gryphon: full animated sheets (G13 slice 5, round 1 of 5)

Owner, 2026-12-08: "Yes, start Gryphon", after the animated-sheet answers recorded in
`docs/g13/AIR_WING_DESIGNS.md` ("Full animated sheets"). Art only: nothing is written under `assets/`, no unit
definition and no game code. The G13 slice build still waits for the owner.

## Files

| What | Where |
|---|---|
| Posable model and every frame's pose | `tools/art/g13_gryphon_anim.gd` |
| Sheet generator (cells, effects, merge, manifest) | `tools/art/g13_gryphon_sheet.gd` |
| Looping previews | `tools/art/g13_gryphon_preview.py` |
| Sheets, @2x sheets, shadow sheets, effect sheets, manifest | `docs/g13/anim/gryphon/` |
| Previews (GIF, game speed) | `docs/g13/anim/gryphon/preview/` |

Build (from `game/`, about 15 minutes on 6 workers):

```
godot --headless --path . -s tools/art/g13_gryphon_sheet.gd -- --cells --sheets=hover,cruise,tube,salvo,guns,land,drop,damage --rows=0-15 --hk=1 --tmp=<dir>
godot ... --cells ... --hk=2 --tmp=<dir>          (split --rows across workers)
godot ... --fx --tmp=<dir>
godot ... --merge --tmp=<dir>
python tools/art/g13_gryphon_preview.py docs/g13/anim/gryphon
```

## Format

- True scale (owner): 10 px per metre, the soldier 18 px. Wing 25.2 m across.
- 16 facing rows (owner): row r faces yaw r x 22.5 deg. Rows 0, 4, 8 and 12 are the G12 rows 0, 2, 4 and 6.
- A hi-def `@2x` sheet for every sheet, rendered from the model at twice the size (HD12), not enlarged.
- The craft is drawn at its height above the pivot (`alt_m` per frame in the manifest). Its ground shadow is the
  matching `_shadow` sheet, drawn at the pivot (as the G12 aircraft shadow sheets).
- No team colours (owner), so there is no mask.
- The pod fans turn inside every frame (a blade phase per frame), so there is no separate spin layer. The fan face
  is under 1 m across.
- Effects (downwash, smoke, fire, flashes, flares) are laid over the outlined craft in a second pass, so the outline
  pass never edges them in black (`O.render_air`).
- Runtime work still needed before these sheets can be used in the game (a G13 build item, not started): the
  sprite loader reads 4 or 8 facings only (`presentation/view/batch_art.gd`), and needs 16. It also needs a
  per-frame shadow and the ground-wash ring drawn under the craft, fading out by 10 m.

## Sheets (16 facing rows each; @2x and _shadow beside each)

| Sheet | Frames | Cell (1x) | Pivot |
|---|---|---|---|
| `gryphon_hover.png` | 12: idle_0, idle_1, idle_2, idle_3, idle_4, idle_5, slide_l_0, slide_l_1, slide_r_0, slide_r_1, bank_l, bank_r | 320 x 257 | 160, 176 |
| `gryphon_cruise.png` | 15: move_0, move_1, move_2, move_3, tocruise_0, tocruise_1, tocruise_2, tocruise_3, tocruise_4, tocruise_5, dash_0, dash_1, dash_2, dash_3, dash_4 | 306 x 243 | 153, 166 |
| `gryphon_tube.png` | 13: deck, spool_0, spool_1, lift_0, lift_1, lift_2, climb, unfold_0, unfold_1, unfold_2, unfold_3, unfold_4, unfold_5 | 306 x 240 | 153, 163 |
| `gryphon_salvo.png` | 10: salvo_0, salvo_1, salvo_2, salvo_3, salvo_4, salvo_5, salvo_6, salvo_7, salvo_8, salvo_9 | 378 x 331 | 189, 236 |
| `gryphon_guns.png` | 8: gun_0, gun_1, gun_2, gun_3, chaff_0, chaff_1, chaff_2, chaff_3 | 546 x 296 | 273, 219 |
| `gryphon_land.png` | 15: descend_0, descend_1, descend_2, descend_3, touch, ramp_0, ramp_1, ramp_2, ramp_3, unload_0, unload_1, unload_2, unload_3, unload_4, unload_5 | 306 x 231 | 153, 154 |
| `gryphon_drop.png` | 6: drop_0, drop_1, drop_2, drop_3, drop_4, drop_5 | 306 x 216 | 153, 139 |
| `gryphon_damage.png` | 14: dmg1_0, dmg1_1, dmg2_0, dmg2_1, dmg3_0, dmg3_1, crash_0, crash_1, crash_2, crash_3, crash_4, crash_5, crash_6, crash_7 | 354 x 286 | 177, 199 |

Previews (`preview/`, 20 GIFs at game speed, facings 3 and 10): idle, slide, cruise_and_banks, hover_to_cruise_and_back, dash_sweep_and_back, launch_from_tube, recovery_into_tube, missile_salvo_and_impact, minigun_burst_and_hits, flares_and_chaff, descend_and_ramp_down, troops_unload_landed, troops_jump_low_hover, take_off, damage_stages, crash, turn_16_facings, fx_impact, fx_hits, fx_ground_wash_by_terrain.

## Sequences: what moves, and the real mechanism

| Sequence | Frames | What moves | Modelled on |
|---|---|---|---|
| idle | 6, loop | body bobs 0.12 m with a slight pitch and roll; each pod trims on its own by up to 4 deg; downwash rings drift down and the swirl turns; fan blades turn | Do 31 / X-22 hover station keeping |
| slide_l, slide_r | 2 + 2, loop | all four pods tilt 22 deg sideways and blow the air the other way; the body leans into the slide | vectored lift (owner's 5A side-slide) |
| bank_l, bank_r | 1 + 1 | cruise pose rolled 11.5 deg | fixed-wing banked turn |
| move | 4, loop | wings out, pods along the body pushing cold air back, slight nose-up, small bob | wing-borne cruise (owner: wings out for cruise) |
| to_cruise | 6 | front pods swivel to cruise first and the rear pods follow a beat later (each pod on its own, owner); the nose dips as it gathers speed. Reversed = back to hover | V-22 / X-22 conversion |
| dash | 5 | wings sweep from straight out to half sweep; reversed = back out | F-14 automatic sweep (owner) |
| launch | 13 | on the slide-out deck, wings stowed at 77 deg; pods spool up (coils light); lift-off with the gear coming up; hover-climb with the wings stowed; wings swing out once clear. Recovery = reversed | owner's tube launch (deck slide-out, then hover-climb) |
| salvo | 10 | each launcher slides out of its bay, then tilts 34 deg up and 10 deg out on its rear hinge; four pairs fire in turn (back-blast, flash, smoke trail, a small nose-up kick on each); the launchers fold back | pop-out box launchers (owner round 4) |
| gun | 4 | chin minigun barrels turn, muzzle flash, spent cases dropping, gun smoke; tiny nose-down recoil | M134 chin turret |
| chaff | 4 | four flares per wing-tip strip arc out and down on smoke trails inside a chaff cloud that blooms and drifts back | flare and chaff dispensers |
| land | 9 | descends 2.6 m to 0.5 m with the gear coming down and a slight flare, touches down, the pods spool down, the rear ramp lowers to the ground. Take-off = reversed | C-17 / V-22 ramp landing |
| unload | 6, loop | ramp down, troops run down it and fan out to both sides (four on screen at a time) | owner: full touch-down with troops |
| drop | 6, loop | hovers 1 m up with the ramp level; troops run to the edge, jump, land in a crouch and run off. It never touches down | owner's default troop drop |
| dmg1, dmg2, dmg3 | 2 each, loop | 1: grey smoke from the rear right pod; 2: thick black smoke, sparks and soot scorches; 3: fire at the right wing root as well | |
| crash | 8 | the rear right pod blows apart; the craft rolls, yaws and drops trailing smoke; it hits belly-first in a fireball and dust; the fire burns down to a burnt-out wreck with the right wing snapped | |

## Weapon impacts (owner: made with each aircraft)

| Effect | Frames | What it shows |
|---|---|---|
| `fx_impact` | 10, once | the launcher missile hitting the ground: flash, fireball, clods of dirt thrown out, dust ring, scorch, rising smoke |
| `fx_hits` | 4, loop | minigun rounds stitching the ground: small dust spurts with sparks |
| `fx_wash` | 8, loop, 4 rows | the ground ring blown out under the craft when it is low, one row per terrain: dust, water (ripples and spray), snow, leaves |
