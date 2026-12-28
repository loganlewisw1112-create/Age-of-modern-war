# Blight units: art and animation handoff

The Blight faction's units for Age of Modern War, in the same format as the approved G14 Machine handoff
(`NEW handoffs/G14_Machine_Units_Handoff`). Drawn from the owner-approved Blight concept models (spec: Claude Doc
"Blight faction spec (Age of Modern War)") with a Godot 4.7.2 3D render kit set to the game's exact projection:
2:1 dimetric, 8 px per metre along x and y, 9.8 px per metre of height (the game's rifleman is 18 px), light from the
upper left. Art only: nothing is written under `assets/`, no unit definitions, no game code.

**Status:** 42 of 42 units complete (both checks PASS).

## How to use

Drop the `game/` folder onto the repo's `game/` folder. It only adds files under `docs/blight/` and `tools/art/blight/`.

## Units

| # | Unit | Family | Check | Team-mask check | Animation sets (frames) | GIFs |
|---|---|---|---|---|---|---|
| 1 | Gnasher (`gnasher`) | Fungal Horrors | PASS checks=131 | PASS | idle (4), lope (8), bite (6), maul (6), cower (4), pounce (8), death (6) | 12 (3 kill, 0 hit) |
| 2 | Shelfback (`shelfback`) | Fungal Horrors | PASS checks=131 | PASS | idle (4), plod (8), smash (6), hammer (6), shed (6), pin (8), death (6) | 12 (1 kill, 2 hit) |
| 3 | Blister (`blister`) | Fungal Horrors | PASS checks=115 | PASS | idle (4), waddle (8), leak (6), puncture (4), detonate (8), death (6) | 10 (1 kill, 1 hit) |
| 4 | Melter (`melter`) | Fungal Horrors | PASS checks=115 | PASS | idle (4), crawl (8), spray (8), brace (4), splash (8), death (6) | 10 (2 kill, 0 hit) |
| 5 | Broodcap (`broodcap`) | Fungal Horrors | PASS checks=115 | PASS | idle (4), stride (8), trample (6), hunker (4), drop_brood (8), death (6) | 9 (1 kill, 0 hit) |
| 6 | Howler (`howler`) | Fungal Horrors | PASS checks=115 | PASS | idle (4), creep (8), shriek (6), huddle (4), listen (6), death (6) | 9 (0 kill, 1 hit) |
| 7 | Dragger (`dragger`) | Fungal Horrors | PASS checks=115 | PASS | idle (4), ooze (8), lash (6), spread (4), haul (8), death (6) | 9 (0 kill, 1 hit) |
| 8 | Maw Root (`mawroot`) | Fungal Horrors | PASS checks=115 | PASS | idle (4), tunnel (8), erupt (8), hide (4), burrow (8), death (6) | 9 (1 kill, 0 hit) |
| 9 | Strangler (`strangler`) | Fungal Horrors | PASS checks=115 | PASS | idle (4), walk (8), snare (8), recoil (4), reel (8), death (6) | 10 (1 kill, 1 hit) |
| 10 | Gnawroot (`gnawroot`) | Fungal Horrors | PASS checks=131 | PASS | idle (4), shuffle (8), gnaw (8), impale (6), dig_in (4), undermine (8), death (6) | 12 (2 kill, 1 hit) |
| 11 | Stinghound (`stinghound`) | War-bugs | PASS checks=115 | PASS | idle (4), run (8), sting (6), rear (4), leap (8), death (6) | 10 (0 kill, 2 hit) |
| 12 | Retcher (`retcher`) | War-bugs | PASS checks=115 | PASS | idle (4), skitter (8), spit (8), hunker (4), spew (8), death (6) | 10 (2 kill, 0 hit) |
| 13 | Rupture (`rupture`) | War-bugs | PASS checks=115 | PASS | idle (4), skitter (8), burst (6), hunch (4), chain_burst (8), death (6) | 10 (2 kill, 0 hit) |
| 14 | Flenser (`flenser`) | War-bugs | PASS checks=115 | PASS | idle (4), stalk (8), strike (6), guard (4), ambush (6), death (6) | 9 (1 kill, 0 hit) |
| 15 | Stinger (`stinger`) | War-bugs | PASS checks=115 | PASS | idle (4), scuttle (8), pinch (6), brace (4), sting (8), death (6) | 10 (1 kill, 1 hit) |
| 16 | Mourner (`mourner`) | War-bugs | PASS checks=115 | PASS | idle (4), crawl (8), claw (6), huddle (4), dirge (6), death (6) | 10 (1 kill, 1 hit) |
| 17 | Pitlurker (`pitlurker`) | War-bugs | PASS checks=115 | PASS | idle (4), walk (8), ambush (8), hide (4), dig_in (8), death (6) | 9 (1 kill, 0 hit) |
| 18 | Sunderer (`sunderer`) | War-bugs | PASS checks=115 | PASS | idle (4), crawl (8), saw (8), hunker (4), shear (8), death (6) | 10 (2 kill, 0 hit) |
| 19 | Weaver (`weaver`) | War-bugs | PASS checks=115 | PASS | idle (4), stalk (8), web (8), rear (4), web_field (8), death (6) | 10 (1 kill, 1 hit) |
| 20 | Cleaver (`cleaver`) | War-bugs | PASS checks=131 | PASS | idle (4), skitter (8), slash (6), pry (6), guard (4), frenzy (6), death (6) | 11 (1 kill, 1 hit) |
| 21 | Quiller (`quiller`) | War-bugs | PASS checks=115 | PASS | idle (4), trundle (8), volley (8), curl (4), pin_down (8), death (6) | 10 (1 kill, 1 hit) |
| 22 | Gorer (`gorer`) | War-bugs | PASS checks=131 | PASS | idle (4), trot (8), gore (6), toss (6), brace (4), charge (8), death (6) | 11 (2 kill, 0 hit) |
| 23 | Lobber (`lobber`) | War-bugs | PASS checks=115 | PASS | idle (4), walk (8), lob (8), brace (4), barrage (8), death (6) | 10 (2 kill, 0 hit) |
| 24 | Flakmaw (`flakmaw`) | War-bugs | PASS checks=115 | PASS | idle (4), walk (8), flak (8), hunker (4), flak_screen (8), death (6) | 9 (1 kill, 0 hit) |
| 25 | Delver (`delver`) | War-bugs | PASS checks=131 | PASS | idle (4), crawl (8), tunnel (8), dig (6), burrow (4), tunnel_raid (8), death (6) | 11 (2 kill, 0 hit) |
| 26 | Crusher (`crusher`) | War-bugs | PASS checks=131 | PASS | idle (4), march (8), ram (8), stomp (8), brace (4), breach (8), death (6) | 12 (3 kill, 0 hit) |
| 27 | Sower (`sower`) | War-bugs | PASS checks=115 | PASS | idle (4), crawl (8), launch (8), root (4), seed_pod (8), death (6) | 8 (0 kill, 0 hit) |
| 28 | Brooder (`brooder`) | War-bugs | PASS checks=115 | PASS | idle (4), crawl (8), bite (6), curl (4), lay_pods (8), death (6) | 9 (1 kill, 0 hit) |
| 29 | Lasher (`lasher`) | Lashers | PASS checks=115 | PASS | idle (4), skitter (8), shred (6), coil (4), pounce (6), death (6) | 10 (2 kill, 0 hit) |
| 30 | Alpha (`alpha`) | Lashers | PASS checks=115 | PASS | idle (4), stalk (8), impale (6), coil (4), pack_hunt (6), death (6) | 9 (1 kill, 0 hit) |
| 31 | Thresher (`thresher`) | Lashers | PASS checks=115 | PASS | idle (4), skitter (8), sweep (6), coil (4), spin (8), death (6) | 10 (2 kill, 0 hit) |
| 32 | Vaulter (`vaulter`) | Lashers | PASS checks=115 | PASS | idle (4), bound (8), drop (6), coil (4), vault (8), death (6) | 10 (2 kill, 0 hit) |
| 33 | Hatchripper (`hatchripper`) | Lashers | PASS checks=115 | PASS | idle (4), skitter (8), drill (6), coil (4), crew_kill (6), death (6) | 10 (1 kill, 1 hit) |
| 34 | Hush (`hush`) | Lashers | PASS checks=115 | PASS | idle (4), creep (8), strike (6), coil (4), play_dead (6), death (6) | 9 (1 kill, 0 hit) |
| 35 | Swarmer (`swarmer`) | Flyers | PASS checks=115 | PASS | idle (4), fly (8), dive (6), evade (4), latch (6), death (6) | 10 (1 kill, 1 hit) |
| 36 | Snatcher (`snatcher`) | Flyers | PASS checks=115 | PASS | idle (4), fly (8), grab (6), evade (4), drop (8), death (6) | 10 (1 kill, 1 hit) |
| 37 | Broodwing (`broodwing`) | Flyers | PASS checks=115 | PASS | idle (4), fly (8), dive (6), shield (4), air_drop (8), death (6) | 9 (1 kill, 0 hit) |
| 38 | Drifter (`drifter`) | Flyers | PASS checks=115 | PASS | idle (4), drift (8), descend (6), shrink (4), wind_drift (6), death (6) | 9 (0 kill, 1 hit) |
| 39 | Dangler (`dangler`) | Flyers | PASS checks=163 | PASS | idle (4), drift (8), crush (8), slap (6), squeeze (8), feed (8), tuck (4), overwatch (6), death (6) | 15 (4 kill, 0 hit) |
| 40 | Shroudwalker (`shroudwalker`) | Titans | PASS checks=163 | PASS | idle (4), stride (8), snatch (8), skewer (6), rip (6), rain (6), hunch (4), shroud (6), death (6) | 15 (4 kill, 0 hit) |
| 41 | Behemoth (`behemoth`) | Titans | PASS checks=147 | PASS | idle (4), march (8), gore (6), barrage (8), trample (6), brace (4), quake (6), death (6) | 14 (4 kill, 0 hit) |
| 42 | Maelstrom (`maelstrom`) | Titans | PASS checks=147 | PASS | idle (4), surge (8), sweep (6), lift (8), tear (6), coil (4), frenzy (8), death (6) | 13 (3 kill, 0 hit) |

## What is in each unit folder (`game/docs/blight/<id>/`)

- `<id>_<set>.png`: one sheet per animation set. Rows are the 8 facings (row r = `V7.row_yaw(r)`), columns are frames.
  Each cell carries the game's flat cast shadow (alpha 107), like the game's own sprites.
- `<id>_<set>@2x.png`: the same sheet rendered from the model at twice the size, not enlarged.
- `<id>_<set>_mask.png` (and `_mask@2x.png`): team-colour mask = the control glow (the Blight's signature), grown 1 px.
- `<id>_manifest.json`: every sheet's frames, cell size, pivot, fps, loop flag, kind, and the preview list.
- `<id>_icon.png` (32x32), `<id>_contact.png` (every set beside the game's own rifleman and MBT, same scale, all on
  one ground line, so flyers show at their flying height), `<id>_concept.png` (the approved concept sheet),
  `<id>_soldier.png` (the manifest's `soldier` key, as in the Machine manifest: the game's rifleman at 1x, 18 px from head to feet
  (21 px image with his shadow), and the pixel where his feet touch the ground).
- `preview/<set>.gif`: one GIF per set (facings 1 and 5), `turn_8_facings.gif`, `showcase.gif`.
- `preview/<set>_kill.gif` and `preview/<set>_hit.gif`: side-on close-ups (facings 7 and 3, 4x pixels) of every attack
  that lands on a target, on the game's own sprites. `_kill` when the target dies, is wrecked, levelled or taken
  (eaten, cocooned); `_hit` when by design it is only wounded, pinned, suppressed, infected or damaged in one play
  (manifest preview key `lethal`). Targets: the
  Human A rifleman (its real `fire`, `die_*`, `knock`, `kdown`, `cower` frames), the MBT and its wreck, the light APC
  and its wreck, the UAV (drawn at height with its own ground shadow, as the game draws aircraft), and the bunker
  sinking into rubble (APC, UAV, bunker and rubble from the game source's g71 branch).
- `<id>_<set>_fog.png` (and `@2x`): a see-through layer to draw over the unit, same cell size and pivot as its sheet
  (manifest keys `fog` / `fog_hd`). Shroudwalker: its spore fog, every set. Mourner: the Dirge moan wave (`dirge` only).
  Its colours are straight (not premultiplied) alpha.
- `../<id>.md`: the unit doc (sets, cells, pivots, build commands).

## Checks (`run/`)

`verify_unit.py` and `mask_check.py` are the Machine handoff's checks, copied unchanged except for their paths
(4 path lines in `verify_unit.py`, 1 in `mask_check.py`).
`python3 run/verify_unit.py <id>` and `python3 run/mask_check.py <id>`. `shotlists.json` lists every set's minimum frames
and kind. `GOAL.md` holds the frozen Done-when checks.

## Rebuild (`game/tools/art/blight/`)

Python 3 (numpy, scipy, scikit-image, Pillow) and Godot 4.7.2 under xvfb. The kit currently expects to live in `/tmp/bk`
with the public repo checked out at `/tmp/aomw` (for the rifleman and MBT reference sprites) and the APC, APC wreck,
UAV, UAV shadow, bunker and rubble sprites copied from the game source's g71 branch into `/tmp/bk/refassets`
(previews only).
`blight_handoff.py frames|render|sheets|previews|doc <id>`.

## Known gaps

- Sower: no kill preview. Its pods leave the frame upward (the game flies them as projectiles); the pod impact and the
  Nest it grows into belong to the parked structures/pods handoff.
- Previews use the bunker as the stand-in for walls and gates.
- Bunker damage in the previews (`sinkN`) cuts the sprite along a flat line, not the ground outline (cosmetic).
- Hatchripper's signature set is named `crew_kill`, so its set GIF is `preview/crew_kill.gif`; its on-target preview is
  `preview/crew_kill_hit.gif` (the crew dies inside; the APC is left damaged).
- Blister `detonate` and Maw Root `burrow` pass the team-mask check with exactly half their cells masked (the burst and
  the burrow hide the glow), on the check's line.
- Not in this handoff (parked by the owner): the Turned, Blight structures and pods, rot ground.

## Game work these sheets still need (not started, out of scope here)

- A Blight faction entry, unit definitions, stats, costs and roles (the game has 4 factions today).
- Loader support for per-set sheets with their own cell sizes and pivots (read them from the manifest), the same gap
  the Machine handoff noted.
