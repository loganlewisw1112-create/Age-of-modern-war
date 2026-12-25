# Blackline clip guide

BLACKLINE: a 2.1 m black Machine soldier robot. Quiet, elite, menacing. Rifle PR-20 (suppressed, two 30-round magazines side by side), pistol on the right
thigh, 35 cm knife on the left thigh (blade edge glows red when drawn), red lights, a team-colour plate on the left shoulder.

## What the owner wants (their words)
"AAA studio quality" motion. "more menacing when its shooting and aiming ... head down tucked behind the sight so each unit can zero in on its
target(s) seamlessly and quickly, more delta force style movements". They loved `clips/advance_fire.gd`: **read it first, it is the standard.**
That means: weight you can feel, planted feet, hips that load before they move, anticipation -> action -> follow-through -> settle, limbs that arrive
at different times (hips, chest, shoulders, hands, head), nothing floating, nothing linear, no dead stops, no wasted flourish. A tier-one operator
with a machine's precision. Holds still keep a tiny life (breath-like 2-4 mm sway, small head corrections).

## Files
- You write ONE file per clip: `clips/<name>.gd`. Touch nothing else. If the rig lacks something, build it inside your clip (or ask, see the end).
- `rig.gd` (R): read all of it once (~400 lines). `blackline_model.gd` (B): the body; look only if needed.
- Never edit anything under `G13_Dev` (other people's work). No git commands. Never stop processes you did not start. Never delete files.

## Clip file
```gdscript
extends RefCounted
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const LEN := 1.6
static func info() -> Dictionary: return {"title": "Kick", "len": LEN, "loop": false}   # optional cw, ch = canvas metres*10-ish (default 66 x 40), px, py = where the feet sit (0.5, 0.72)
static func ground(t: float) -> Vector2: ...      # optional: metres travelled (x forward, y right) by time t. Must be valid for any t in a loop
static func pose(t: float) -> Dictionary: ...
static func effects(S: Array, T: Dictionary, t: float) -> void: ...   # optional: shots, dust, sparks
static func props(S: Array, T: Dictionary, t: float) -> void: ...     # optional: preview scenery (wall, door, box) via R.block; body space, so subtract ground(t)
static func squad(t: float) -> Array: ...         # optional, instead of pose: several robots, each a pose with its own "root"
```
Axes: x forward, y RIGHT, z up; metres, radians. **Body space moves with the robot**: a foot planted while walking goes backwards by `ground`.
Pitch up +, yaw + turns toward the right (+y), roll + leans to its right... check signs by looking.

## Pose keys (missing = R.NEUTRAL)
- `pel` hip centre (standing 1.10-1.14, combat 0.92-1.0; legs reach 1.03 m hip to ankle, ankle is 0.12 above the sole), `pyaw ppitch proll`; chest `cyaw cpitch croll`;
  head `hyaw hpitch hroll hoff` (hoff = neck shift; aiming uses (0.045,0.060,-0.062) turned with the aim). Angles are absolute (body space), not relative to the parent.
  `pB cB hB fBl..`: a Basis(forward, right, up) replaces angles (`pB`, `cB`, `hB`, `flB`, `frB`) for near-vertical or upside-down parts.
- Feet: `fl fr` = the point of the sole under the ankle, `flyaw flpitch` (toe up +). Sole runs from -0.11 (heel) to +0.135 (ball) along the foot. Optional knee aim `kl kr` (Vector3 direction).
- Rifle: `rp` butt, `rd` bore, `ru` up. `R.sight(p, rd, recoil)` hangs the rifle from the eye: **use it for every aimed rifle shot.** Muzzle 1.06 m ahead of the butt. `mags: [rear, front]` seated or not. `rifle: false` hides it (never just vanish it: sling it on the back or lay it down).
- Hands: `rh` / `lh` = "rifle" | "pistol" | "knife" | "mag" | {"p": wrist, "x": to the knuckles, "z": back of hand, "curl": 0..1} | [a, b, w] to blend. `polel poler` = where elbows point.
  Arm reach is 0.61 m shoulder to wrist. `lgrip` 0.60-0.70 = left hand along the rifle.
- Items {"p","x","z"}: `pistol` (drawn), `knife` (+"hot" 0..1), `mag` (one loose magazine in hand), `loose: [items]`. Start and end them exactly at `R.holstered(p)`, `R.sheathed(p)`, `R.magslot(p,i)`, `R.pouch(p)`; blend with `R.mix_item`. Magazines leave downward along the well.
- `root`: Transform3D for the whole body (rolls, prone, thrown, falling). `R.turn(axis, angle, centre, shift)`.
- `lit` 0..1 lights. `xf: {group: Transform3D}` moves a part (torn off), `hide: [groups]`. Groups: pelvis belly chest head legl legr shinl shinr arml armr rifle mag pistol knife carry.
- For the checker: `cl` / `cr` = "flat" | "heel" | "ball" while that foot is planted (missing = in the air); `pins: {"hand r": point}` for any other planted point.
- Helpers: `R.keys([[t, pose, ease], ...], t)` (blend whole key poses; good for blocking, then layer curves on top so parts do not all arrive together), `R.curve`, `R.ss`, `R.mix`, `R.frames(p)`, `R.eye(p)`.
  With `mix`, feet slide in straight lines: write foot steps yourself (lift, arc, plant).
- Effects: `R.shots(S,T,t,LEN or 0,times,tracer_idx,func(t0): return R.rifle_muzzle(pose(t0)),ground)` (gas, brass, red tracers; every few rounds a tracer), `R.pistol_muzzle`, `R.dust R.smoke R.sparks R.flash R.puff R.bounce`. Suppressed gun: no big flash.
  Rifle fires 750 rounds a minute (0.08 s apart) in bursts of 2-4. Recoil: sharp back 15-20 mm, muzzle up a hair, shoulder and head ride it, settled in ~0.12 s.

## Tools (run from this folder, Git Bash)
- `python -I sheet.py <name> n=12 k=9` -> check + pictures in `out/sheets/<name>.png`, ~5 s. **Look at it with Read.** Zoom: `from=0.4 to=0.8 n=8 k=9`. Views: `views=side,front,left,back`.
- `bash g.sh --clip=<name> --check=1` -> motion numbers. FAIL must be fixed; LOOK means judge it (fast strikes are fine, a teleport is not).
At most 2 of these at a time (shared PC).
GDScript trap: values from a Dictionary/Array/R.curve have no type, so write `var a: float = d.x`, never `var a := d.x`.

## Done means, for every clip
1. All check lines PASS, or a LOOK you can explain. One-shot clips start and end in a pose other clips can join: standing clips start and end EXACTLY at `R.combat()` (aimed) or `R.ready()` (upright low ready); moving clips at the matching point of a walk cycle; say which.
2. You viewed the whole clip from side AND front, and the key moment zoomed in, and hunted for: feet sliding or sinking, body parts through each other (rifle through chest, arm through head, knife through leg), hands off what they hold, broken or backward knees/elbows, pops between frames, things that vanish, floaty or weightless moves, stiff parts. Fix what you find. "Looks good" is not a report.
3. It reads at a glance at 60 px tall, and it is menacing and precise.
Work clip by clip: block the key poses, view, then refine timing and overlap. Two or three looks per clip is normal. Share helpers by copying them between your own clips.

## Budget protocol
- Every Bash call that posts needs `export AGENT_BOARD="C:/Users/logan/Downloads/Age of Modern War/blackline_study/.plan/board/board.jsonl"`.
- At least every 8 tool calls, joined with `&&` to a call you make anyway:
  `node C:/CODING/SKILLS/tools/agent-board-v2/post.mjs <your id> orch fact checkpoint '{"next_action":"...","done_so_far":"..."}'`
  and then `node C:/CODING/SKILLS/tools/agent-board-v2/read.mjs --for <your id> --type directive`. The orchestrator's meter posts your token numbers for you.
- On a `budget.handoff_now` directive: stop, write `.plan/handoff/<id>.json` (done, left, exact next step), post `handoff` with `{"file": "..."}`, end your reply with "recycled".
- Final reply, short: per clip: file, length, loop or not, start/end stance, check results, which defects you looked for and what you fixed, anything still weak. Not run = say NOT_EXECUTED. No skill or GENESIS offers, no questions to the owner.
