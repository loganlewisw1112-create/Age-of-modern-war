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
| `impact`, `salvo` | One rocket landing, and a full salvo landing | Effects only |
| `reload` | Two soldiers swap the empty pods for full ones | All 8 and a close-up |
| `emp` | Blue arcs, lamps out, engine dead, the pods sag onto their stops; then it restarts | All 8 and a close-up |
| `repair` | Two soldiers straighten the wheel, weld the holes shut one by one and stop the engine smoke. Fired rockets are not restocked | All 8 and a close-up |
| `drivehit` | Driving while damaged | All 8 and a close-up |
| `death` | Blown up: the pods come off and a wheel is lost | All 8 and a close-up |
| `wreck` | Burning wreck | All 8 and a close-up |

The owner approved these from the clips sent on 2026-12-22. The eight-facing reload was made after that, from the approved close-up; the owner has been sent it but has not commented on it.

The idle, EMP and repair clips were made and approved the same day ("approved- shit goes HARD").

**Not made:** firing to the side while driving (optional). The reload and repair soldiers are plain stand-ins.

## Where the model is

On the owner's PC in `Age of Modern War\rocket_buggy_study\`, outside this repo. It uses the game's own Godot renderer. The versions the clips came from:

| File | What it is | SHA-256 |
|---|---|---|
| `buggy_model.gd` | The rigged model | `e1c7fecc46f41ef96b496d2227a11c702b2912312d52e0fa7a38b9f0868e9cba` |
| `anim.gd` | The motion for every clip | `c7cf270183918ec6b9951674391793a1e262e19a96c7699b7f57798585684862` |
| `render.gd` | Still renders and the size | `76ead5d4c94580b86aad68f48aebc59730f3c0b27a2b810ef6c9ab62eb876356` |

`all.sh`, `states.sh`, `reload8.sh`, `drivefire.sh` and `states2.sh` there rebuild every clip. The `.bak` files in `out\` are older versions; do not import them.

[G14 scope, slice H3](../../../G14_SCOPE.md)
