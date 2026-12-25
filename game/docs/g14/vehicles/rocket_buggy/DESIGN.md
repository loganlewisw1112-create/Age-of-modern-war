# Rocket Buggy: approved design and animation list

**Name:** "Rocket Buggy" is a working name; the owner has not named it. **Faction:** Human A, placed there with the owner's other new vehicles; the owner has not named a faction for this one (`G14_SCOPE.md`, decision 22).

**State on 2026-12-22:** the look, the size and the preview clips are approved by the owner ("Looks right", twice). It is not in the game: no stats, costs, sounds or code exist, and the clips are previews, not game sprite sheets.

**Rights:** the owner says they hold the rights to the picture it was modelled from ("i have the rights", 2026-12-22). The picture itself is not in this repo.

## What the owner fixed

- "it should be about the size of a large atv 4 wheeler (keep the design exact same - just fix size)". It is 2.45 m long; that number is mine.
- The design stays exactly as drawn.
- The hi-def (2x) sprites are preferred over 1x.
- "yes it can fire while moving". The clip was made and approved the same day ("Approve the clip").

## What it is

A small armoured buggy on four big tyres. A mount on the roof carries two pods of ten rockets, 20 in all. The mount turns and tilts apart from the body.

## The clips

| Clip id | What it shows | Facings made |
|---|---|---|
| `idle` | Engine running; the launcher looks left, then right | All 8 and a close-up |
| `drive` | Wheels turn with the distance covered; the body rides on its suspension | All 8 and a close-up |
| `turn` | Drives a figure of eight, one circle each way, with the front wheels steering | Every heading |
| `fire` | All 20 rockets leave one after another; each kicks its pod and rocks the body | All 8 and a close-up |
| `drivefire` | Fires all 20 rockets straight ahead without slowing down, leaving its smoke and dust behind | All 8 and a close-up |
| `driveside` | The launcher swings out to the right and fires all 20 rockets sideways while driving | All 8 and a close-up |
| `impact`, `salvo` | One rocket landing, and a full salvo landing | Effects only |
| `reload` | Two soldiers swap the empty pods for full ones | All 8 and a close-up |
| `emp` | Blue arcs, lamps out, engine dead, the pods sag onto their stops; then it restarts | All 8 and a close-up |
| `repair` | Two soldiers straighten the wheel, weld the holes shut one by one and stop the engine smoke. Fired rockets are not restocked | All 8 and a close-up |
| `drivehit` | Driving while damaged | All 8 and a close-up |
| `death` | Blown up: the pods come off and a wheel is lost | All 8 and a close-up |
| `wreck` | Burning wreck | All 8 and a close-up |

The owner approved these from the clips sent on 2026-12-22. The eight-facing reload was made after that, from the approved close-up; the owner has been sent it but has not commented on it.

The idle, EMP and repair clips were made and approved the same day ("approved- shit goes HARD").

The side-firing clip (`driveside`) was made and approved on 2026-12-22 ("approved -yes go ahead"). It fires to the right only. The reload and repair soldiers are plain stand-ins.

## Where the model is

In this repo since 2026-12-22, at the owner's request: the model and its scripts in [model](model/), every clip and still in [preview](preview/). The owner's working copy is `Age of Modern War\rocket_buggy_study\` on their PC. `.gdignore` keeps Godot from importing any of it, and `docs/` is left out of game exports. The model uses the game's own Godot renderer. The versions the clips came from:

| File | What it is | SHA-256 |
|---|---|---|
| `buggy_model.gd` | The rigged model | `0df3c3050cc15b16cb2a5bb300baaba3a4a17dbde626f88d727ef6bbf8cb30ec` |
| `anim.gd` | The motion for every clip | `80a51362b9aabeeb0665c3fe4b932294744e8dc05e4131ff650b7d36c0e665e6` |
| `render.gd` | Still renders and the size | `7c43a28caf38c188c37471245a807844f51a22e200b91766158bf2e0934c89d8` |

`all.sh`, `states.sh`, `reload8.sh`, `drivefire.sh`, `states2.sh` and `driveside.sh` in `model/` rebuild every clip. They need Godot 4.7.2 (set `GODOT` to its path) and Python with Pillow, and write to `model/`, which git ignores.

[G14 scope, slice H3](../../../G14_SCOPE.md)
