extends RefCounted
## G12 slice 5a (docs/G12_LATER_SLICES.md): design models for the Machine definitions that shared a picture with
## another definition (docs/g12/G12_ART_BACKLOG.md, Rank 1). Second pass, 2026-12-03: the owner kept the Gorilla
## Brute (asked for more detail and working features), struck the Ember Hound and Reef Lurker from the roster, and
## rejected the rest. Every other design here was started again from real machines and reference pictures
## (docs/g12/MACHINE_REDRAW_DESIGNS.md lists what each one draws on). Built on the project kit
## (tools/art/g12_lib.gd): metres, +f is the nose. Proposals only: nothing is wired into the game until approved.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const V = preload("res://tools/art/g12_roster_models_veh.gd")
const CM = preload("res://tools/art/g12_catalog_models.gd")

const MH := Color8(64, 68, 80)        # Machine hull: blue-black gunmetal
const MD := Color8(38, 40, 48)
const MP := Color8(104, 108, 120)     # Machine light plate
const MX := Color8(84, 88, 100)       # mid plate
const EYE := Color8(255, 96, 60)
const DARK := Color8(40, 42, 44)
const STEEL := Color8(126, 126, 118)
const STEEL_D := Color8(78, 80, 78)
const OCHRE := Color8(168, 138, 70)
const AMBER := Color8(246, 178, 60)
const HOT := Color8(255, 226, 120)
const CYAN := Color8(120, 220, 255)
const VIOLET := Color8(190, 140, 255)
const WING := Color(0.62, 0.86, 0.95, 0.34)
const ALT := 3.2
const LINK := Color8(92, 92, 84)      # worn track link face, catches the light
const HD_CHROME := Color8(214, 220, 224)   # HD12: polished ram rod glint
const HD_HOSE := Color8(24, 24, 28)        # HD12: hydraulic hose
const HD_GLINT := Color8(255, 214, 196)    # HD12: highlight on a sensor lens

## ANIM12 pose (G12 slice 12, docs/g12/ANIM12_CONTRACT.md): which frame set is being drawn and how far through it.
## {"set": idle|move|fire|reload|turn, "i": frame index, "n": frames in the set, "t": i / n, "dir": -1 left / +1 right}.
## Empty = the approved still picture, drawn exactly as before (every offset below is then exactly zero).
## Set by tools/art/g12_machine_redraw.gd around each new frame and cleared after it.
static var PZ := {}

## HD12 (G12 slice 12, docs/g12/HD12_CONTRACT.md): true while the hi-def sheet (twice the pixel density) is drawn.
## Detail gated on it only shows there; with HD false every model draws exactly as before.
static var HD := false


## Surface detail every hi-def model takes from its own faces (true-size world metres, before the 2x placement), so
## it rides on every moving part: bolt heads in the corners of armour plates, panel seams across large plates (with
## a lit lip, see the redraw's _hd_px), scuffs on the biggest decks, and a bearing ring with a bright hub pin on
## every round end cap (knee and elbow drums, wheel hubs, turntables, rollers).
static func hd_detail(S: Array) -> void:
	for p in S:
		if float(p.layer) < 0.0 or p.has("draw"):
			continue
		var add: Array = []
		for fc in p.f:
			if bool(fc.glass) or bool(fc.team):
				continue
			var rp: Array = fc.rp
			if (rp[2] as Color).get_luminance() > 0.72:   # glow parts and lamps stay clean
				continue
			var w: PackedVector3Array = fc.w
			var n: Vector3 = fc.n
			var c: Vector3 = fc.c
			var area := 0.0
			for i in w.size():
				area += ((w[i] - c).cross(w[(i + 1) % w.size()] - c)).length() * 0.5
			var t := clampi((M.tone(n) + int(fc.dt)) if int(fc.t) < 0 else int(fc.t), 0, rp.size() - 1)
			var lo: Color = rp[maxi(t - 2, 0)]
			var hi: Color = rp[mini(t + 1, rp.size() - 1)].lightened(0.12)
			if w.size() >= 6 and area >= 0.03 and area < 2.0 and _hd_round(w, c):
				for i in w.size():   # bearing race and hub pin
					add.append({"k": "line", "a": c + (w[i] - c) * 0.6, "b": c + (w[(i + 1) % w.size()] - c) * 0.6, "col": lo, "n": n})
				add.append({"k": "px", "a": c, "col": lo, "hd": "bolt", "hi": hi, "n": n})
			elif w.size() == 4 and area >= 0.4:
				var e0 := w[1] - w[0]
				var e1 := w[2] - w[1]
				for i in 4:   # bolt heads in from each corner
					var q := w[i] + (c - w[i]) * minf(0.3, 0.13 / maxf(0.01, (c - w[i]).length()))
					add.append({"k": "px", "a": q, "col": lo, "hd": "bolt", "hi": hi, "n": n})
				if area >= 1.3:   # panel seams across the long side
					var cuts := [0.5] if area < 3.2 else [0.34, 0.67]
					for u: float in cuts:
						var a: Vector3
						var b: Vector3
						if e0.length() >= e1.length():
							a = w[0].lerp(w[1], u)
							b = w[3].lerp(w[2], u)
						else:
							a = w[1].lerp(w[2], u)
							b = w[0].lerp(w[3], u)
						add.append({"k": "line", "a": a.lerp(b, 0.04), "b": a.lerp(b, 0.96), "col": lo, "hd": "seam", "hi": hi, "n": n})
				if area >= 1.0 and n.z > 0.55:   # scuffs where crews and debris wear the deck
					for i in 3:
						var h := fposmod(sin(c.x * 12.99 + c.y * 78.23 + c.z * 37.72 + i * 4.1) * 43758.55, 1.0)
						var h2 := fposmod(h * 91.7, 1.0)
						var q := w[0] + e0 * (0.2 + 0.6 * h) + (w[3] - w[0]) * (0.2 + 0.6 * h2)
						add.append({"k": "line", "a": q, "b": q + e0.normalized() * 0.22 + (w[3] - w[0]).normalized() * 0.06, "col": hi, "n": n})
		(p.dec as Array).append_array(add)


static func _hd_round(w: PackedVector3Array, c: Vector3) -> bool:
	var r0 := (w[0] - c).length()
	for q in w:
		if absf((q - c).length() - r0) > r0 * 0.15:
			return false
	return true


static func _ps() -> String:
	return String(PZ.get("set", ""))


static func _pi() -> int:
	return int(PZ.get("i", 0))


static func _ph() -> float:
	return float(PZ.get("t", 0.0))


## Running gear turns while moving and while turning on the move.
static func _mov() -> bool:
	return _ps() == "move" or _ps() == "turn" or _ps() == "turnstep"


## Recoil travel of the weapon (MOTION12, four fire frames): 1 at the shot (full recoil stroke), 0.55 as the
## recuperator runs it out while the mount is at its furthest, a small overshoot past battery (-0.04), settled.
static func _rec() -> float:
	if _ps() != "fire":
		return 0.0
	return [1.0, 0.55, -0.04, 0.0][clampi(_pi(), 0, 3)]


## How far through the reload: 0.5, 1.0 over two frames (0.33 / 0.67 / 1.0 over three).
static func _rl() -> float:
	return (_pi() + 1.0) / float(PZ.get("n", 2)) if _ps() == "reload" else 0.0


## Idle scan: sensors and heads swing one way, then the other (frames idle, i12_1, i12_2 ...).
static func _scan() -> float:
	if _ps() != "idle":
		return 0.0
	return [0.0, 1.0, -1.0, 0.45][clampi(_pi(), 0, 3)]


## Turn direction: -1 turning left, +1 turning right, 0 otherwise.
static func _turn() -> float:
	return float(PZ.get("dir", 0.0)) if _ps() == "turn" or _ps() == "turnstep" else 0.0


## The pose T turned about the local point c.
static func _about(T: Dictionary, c: Vector3, yaw := 0.0, pitch := 0.0, roll := 0.0) -> Dictionary:
	return M.sub(M.sub(T, c, yaw, pitch, roll), -c)


## One foot through a walking cycle: stance (planted, sliding back under the body as it walks on) for `duty`
## of the cycle, then a swing forward with the foot lifted. Returns (forward offset, lift).
static func _gait(ph: float, stride: float, lift: float, duty := 0.7) -> Vector2:
	var p := fposmod(ph, 1.0)
	if p < duty:
		return Vector2(lerpf(stride * 0.5, -stride * 0.5, p / duty), 0.0)
	var q := (p - duty) / (1.0 - duty)
	return Vector2(lerpf(-stride * 0.5, stride * 0.5, q), lift * sin(PI * q))


## Phase of a foot in the walk: move frames run through the cycle; a turn holds a mid-stride pose.
static func _walk_ph() -> float:
	if _ps() == "move" or _ps() == "turnstep":
		return _ph()
	if _ps() == "turn":
		return 0.3
	return -1.0


# ------------------------------------------------------------------ MOTION12 (G12 slice 12, third wave)
## docs/g12/MOTION12_CONTRACT.md. One gait per walker, true-size metres. `legs` lists each leg as [fore-aft key,
## side] in the order the model asks for them (side +1 = left); `phase` is the start of that leg's swing in the cycle.
## stride = metres the body travels in one cycle; a planted foot moves back against the body by stride x duty over
## its stance, at exactly body speed. sink / roll / pitch are the body's load amplitudes (metres, radians).
##   Four legs: lateral sequence (LH, LF, RH, RF) for the machines built on quadruped robots and crane outriggers;
##   the Brute is a knuckle-walking gorilla, which walks in diagonal sequence (LH, RF, RH, LF). Both keep three feet
##   down (duty 0.75). Six legs: alternating tripod (L1 R2 L3 / R1 L2 R3), duty 0.625. Two legs: human walk, each foot
##   down 62.5 % of the cycle, so both are down twice a cycle and never both up.
const GAIT12 := {
	"mega_walker": {"legs": [[-1, 1], [1, 1], [-1, -1], [1, -1]], "phase": [0.0, 0.25, 0.5, 0.75], "duty": 0.75,
		"stride": 2.4, "lift": 0.9, "sink": 0.1, "roll": 0.02, "pitch": 0.012},
	"brute": {"legs": [[-1, 1], [1, -1], [-1, -1], [1, 1]], "phase": [0.0, 0.25, 0.5, 0.75], "duty": 0.75,
		"stride": 0.9, "lift": 0.32, "sink": 0.07, "roll": 0.04, "pitch": 0.035},
	"repair_bot": {"legs": [[-1, 1], [1, 1], [-1, -1], [1, -1]], "phase": [0.0, 0.25, 0.5, 0.75], "duty": 0.75,
		"stride": 0.36, "lift": 0.13, "sink": 0.025, "roll": 0.05, "pitch": 0.04},
	"vault_spider": {"legs": [[2, 1], [1, -1], [0, 1], [2, -1], [1, 1], [0, -1]], "phase": [0.0, 0.0, 0.0, 0.5, 0.5, 0.5],
		"duty": 0.625, "stride": 1.0, "lift": 0.3, "sink": 0.05, "roll": 0.03, "pitch": 0.02},
	"captain": {"legs": [[0, 1], [0, -1]], "phase": [0.0, 0.5], "duty": 0.625,
		"stride": 1.1, "lift": 0.2, "sink": 0.045, "roll": 0.035, "pitch": 0.0}}
## Gait frames per cycle and turn-step frames.
const NGAIT12 := 8
const NTURN12 := 4
## Spinning parts (set by the redraw for the spin layer): -1 = the approved picture, -2 = the part left out,
## 0..1 = the phase of the loop, drawn as motion-blurred blades over a faint disc.
static var SPIN := -1.0
## What the running gear of the last drawn model measures (wheel radius, track link pitch), read by the redraw.
static var REC12 := {}


## Index of the leg [key, side] in a gait.
static func leg12(gname: String, key: int, side: int) -> int:
	var lg: Array = GAIT12[gname].legs
	for i in lg.size():
		if int(lg[i][0]) == key and int(lg[i][1]) == side:
			return i
	return 0


## The foot of leg l at cycle time t: Vector2(metres along travel in the body frame, lift). Swing first (the foot
## leaves the ground, swings forward easing in and out and sets down), then stance (planted on the ground while the
## body passes over it at body speed).
static func foot12(gname: String, l: int, t: float) -> Vector2:
	var g: Dictionary = GAIT12[gname]
	var duty := float(g.duty)
	var sl := float(g.stride) * duty
	var sw := 1.0 - duty
	var u := fposmod(t - float(g.phase[l]), 1.0)
	if u < sw:
		var q := u / sw
		return Vector2(lerpf(-sl * 0.5, sl * 0.5, q * q * (3.0 - 2.0 * q)), float(g.lift) * sin(PI * q))
	return Vector2(lerpf(sl * 0.5, -sl * 0.5, (u - sw) / duty), 0.0)


## The body over its legs at time t: Vector3(sink (m, down), roll (rad, + = left side up), pitch (rad, + = nose up)).
## It sinks as a foot takes the weight (the first 40 % of its stance), rolls up on the side of a lifted foot (the
## weight is on the other side), and pitches nose-down as a fore foot takes the weight.
static func load12(gname: String, t: float) -> Vector3:
	var g: Dictionary = GAIT12[gname]
	var duty := float(g.duty)
	var sw := 1.0 - duty
	var sink := 0.0
	var roll := 0.0
	var pitch := 0.0
	var lg: Array = g.legs
	for l in lg.size():
		var u := fposmod(t - float(g.phase[l]), 1.0)
		if u < sw:
			roll += float(lg[l][1]) * sin(PI * u / sw)
		else:
			var acc := sin(PI * clampf((u - sw) / duty / 0.4, 0.0, 1.0))
			sink += acc
			if int(lg[l][0]) > 0 and lg.size() == 4:
				pitch -= acc
	return Vector3(sink * float(g.sink), roll * float(g.roll), pitch * float(g.pitch))


## The gait as data for the sprite entry (motion12.gait), from the same functions that pose the legs, at scale k.
static func gait12_data(gname: String, k: float) -> Dictionary:
	var g: Dictionary = GAIT12[gname]
	var fx: Array = []
	var fz: Array = []
	for i in NGAIT12:
		var rx: Array = []
		var rz: Array = []
		for l in (g.legs as Array).size():
			var f := foot12(gname, l, float(i) / NGAIT12)
			rx.append(snappedf(f.x * k, 0.0001))
			rz.append(snappedf(f.y * k, 0.0001))
		fx.append(rx)
		fz.append(rz)
	return {"legs": (g.legs as Array).size(), "duty": float(g.duty), "stride_m": snappedf(float(g.stride) * k, 0.0001),
		"phase": (g.phase as Array).duplicate(), "feet_x": fx, "feet_z": fz, "frames": NGAIT12}


## Offset of a foot from its rest place: along the travel when walking; round the body centre when stepping round
## on the spot (turnstep), a planted foot moving against the turn.
static func _fo12(g: Vector2, base: Vector3) -> Vector3:
	if _ps() != "turnstep":
		return Vector3(g.x, 0.0, g.y)
	var tg := Vector2(-base.y, base.x).normalized() * -float(PZ.get("dir", 1.0))
	return Vector3(tg.x * g.x, tg.y * g.x, g.y)


## Two-bone leg: the knee for a hip and a foot with fixed thigh and shin lengths a and b, bent toward `hint`.
static func _ik12(hip: Vector3, foot: Vector3, a: float, b: float, hint: Vector3) -> Vector3:
	var d := foot - hip
	var dist := clampf(d.length(), absf(a - b) + 0.001, a + b - 0.001)
	var dir := d.normalized()
	var along := (a * a - b * b + dist * dist) / (2.0 * dist)
	var h := sqrt(maxf(0.0, a * a - along * along))
	var perp := hint - dir * hint.dot(dir)
	if perp.length() < 0.0001:
		perp = Vector3(0, 0, 1)
	return hip + dir * along + perp.normalized() * h


## A spinning part as one phase of its loop (SPIN >= 0): a faint disc with `blades` motion-blurred blades, each a
## bright leading edge and two fading trailing streaks. `ax` is the spin axis, `u` a direction in the disc.
static func _blades12(pt: Dictionary, T: Dictionary, c: Vector3, r: float, blades: int, ax: Vector3, u: Vector3, disc: Color, blade: Color) -> void:
	var v := ax.cross(u).normalized()
	var pts: Array = []
	for i in 14:
		var a := TAU * i / 14.0
		pts.append(c + (u * cos(a) + v * sin(a)) * r)
	M.dpoly(pt, T, pts, disc, ax)
	var a0 := SPIN * TAU / float(blades)
	for b in blades:
		for j in 3:
			var a := a0 + TAU * b / float(blades) - 0.28 * j
			var col := blade if j == 0 else Color(blade.r, blade.g, blade.b, blade.a * (0.55 if j == 1 else 0.3))
			M.dline(pt, T, c + (u * cos(a) + v * sin(a)) * r * 0.18, c + (u * cos(a) + v * sin(a)) * r * 0.97, col, ax)


## A crawler track, as L.track, plus (moving) link plates on the top run and the outer side that travel with the
## belt: the top run moves forward, the side links back. The inner track of a turn runs slower.
static func _track(S: Array, T: Dictionary, f0: float, f1: float, rc: float, w: float, h: float, col := Color8(46, 46, 42)) -> void:
	var pt := M.part(S, 0)
	var tr: Array = L.rp(col)
	if _mov():   # art12z: on the move and turn frames the belt's upper run hangs between its supports (V._sag12)
		V._belt12(S, T, f0, f1, rc, w, h)
	else:
		L.bx(pt, T, f0, f1, rc - w * 0.5, rc + w * 0.5, 0.0, h, tr, Vector3(h * 0.7, h * 0.7, 0.0), {"edge": false})
	var s := signf(rc) if rc != 0.0 else 1.0
	var n := maxi(2, int(round((f1 - f0 - h * 1.4) / 0.6)))
	# MOTION12: one move cycle runs the belt one link pitch; the road wheels roll on the belt, so with a rolling
	# radius of pitch x 3 / 2 pi each turns exactly a third of a turn (its three spokes look the same) per cycle.
	var lp := clampf(h * 1.1, 0.3, 0.6)
	var rr := lp * 3.0 / TAU
	REC12["track_pitch"] = lp
	var sp0 := 0.35 if _turn() != 0.0 and signf(rc) == -_turn() else 1.0
	for i in n:
		var f := lerpf(f0 + h * 0.8, f1 - h * 0.8, float(i) / float(maxi(1, n - 1)))
		M.dpx(pt, T, Vector3(f, rc + s * (w * 0.5 + 0.02), h * 0.45), tr[3], Vector3(0, s, 0))
		if _mov():   # road wheel spokes turning with the belt (rolling forward: the top of the wheel moves ahead)
			var ra := -_ph() * sp0 * TAU / 3.0
			for j in 3:
				var a := ra + TAU * j / 3.0 + 0.5
				M.dline(pt, T, Vector3(f, rc + s * (w * 0.5 + 0.025), h * 0.45), Vector3(f + cos(a) * rr * 0.85, rc + s * (w * 0.5 + 0.025), h * 0.45 + sin(a) * rr * 0.85),
					STEEL_D if j > 0 else STEEL, Vector3(0, s, 0))
		if HD:   # road wheel: rim ring round the hub, turning on its axle when the track runs
			var rw := h * 0.3   # the hub rim, inside the tyre that rolls on the belt
			var ph := -_ph() * sp0 * TAU / 3.0 if _mov() else 0.0
			for j in 6:
				var a0 := ph + TAU * j / 6.0
				var a1 := ph + TAU * (j + 1) / 6.0
				M.dline(pt, T, Vector3(f + cos(a0) * rw, rc + s * (w * 0.5 + 0.02), h * 0.45 + sin(a0) * rw),
					Vector3(f + cos(a1) * rw, rc + s * (w * 0.5 + 0.02), h * 0.45 + sin(a1) * rw), tr[1] if j % 2 == 0 else tr[0], Vector3(0, s, 0))
	if not _mov():
		M.dline(pt, T, Vector3(f0 + h * 0.7, rc + s * (w * 0.5 + 0.02), h - 0.02), Vector3(f1 - h * 0.7, rc + s * (w * 0.5 + 0.02), h - 0.02),
			tr[3], Vector3(0, s, 0))
		return
	var sp := 0.35 if _turn() != 0.0 and signf(rc) == -_turn() else 1.0
	var pitch := clampf(h * 1.1, 0.3, 0.6)
	var off := fposmod(_ph() * sp, 1.0) * pitch
	var a := f0 + h * 0.75
	var b := f1 - h * 0.75
	var x := a - pitch + off
	while x < b:
		var x0 := maxf(x, a)
		var x1 := minf(x + pitch * 0.45, b)
		if x1 > x0:   # MOTION12: the slack upper run sags between the end wheels and a ripple runs along it
			var xm := (x0 + x1) * 0.5
			var zt := V._sag12(xm, f0, f1, h) + 0.01   # art12z: on the sagging belt
			M.dpoly(pt, T, [Vector3(x0, rc - w * 0.46, zt), Vector3(x1, rc - w * 0.46, zt), Vector3(x1, rc + w * 0.46, zt),
				Vector3(x0, rc + w * 0.46, zt)], LINK, Vector3(0, 0, 1))
		x += pitch
	x = a - pitch - off + pitch
	while x < b:
		var x0 := maxf(x, a)
		var x1 := minf(x + pitch * 0.45, b)
		if x1 > x0:
			M.dpoly(pt, T, [Vector3(x0, rc + s * (w * 0.5 + 0.03), h * 0.12), Vector3(x1, rc + s * (w * 0.5 + 0.03), h * 0.12),
				Vector3(x1, rc + s * (w * 0.5 + 0.03), h * 0.88), Vector3(x0, rc + s * (w * 0.5 + 0.03), h * 0.88)], LINK.darkened(0.15), Vector3(0, s, 0))
		x += pitch


static func _tracks(S: Array, T: Dictionary, f0: float, f1: float, half_gauge: float, w: float, h: float) -> void:
	_track(S, T, f0, f1, -half_gauge, w, h)
	_track(S, T, f0, f1, half_gauge, w, h)


## A tyre and hub, as L.wheel, plus (moving) tread blocks and hub spokes that turn with the wheel. `steer` turns a
## front wheel about its kingpin in a turn.
## CLOSE12 (owner 2026-12-06): the wheels are 2 to 6 px across at game size, so the thin spokes only flickered. On
## the move frames the turn is carried by `marks` bold marks on the face (V.hub12): three for a third of a turn per
## cycle (treads at 60 deg loop with them), or one for the tiny tender wheels, which turn a whole turn per cycle (a
## single mark going round is all a 2 px wheel can show; the 60-deg treads would look still at that step, so they
## are left out there).
static func _wheel(S: Array, T: Dictionary, f: float, r: float, wr: float, ww := 0.4, steer := 0.0, marks := 3) -> void:
	var TW := T if steer == 0.0 else _about(T, Vector3(f, r, wr), steer)
	L.wheel(S, TW, f, r, wr, ww)
	REC12["wheel_r"] = wr
	REC12["wheel_marks"] = marks
	if HD and not (_mov() and marks == 1):   # five wheel nuts on the hub, turning with the wheel (six on the move frames, so a third of a turn loops)
		var ph := (-_ph() * TAU / 3.0) if _mov() else 0.0
		var hp := M.part(S, 0)
		var sg := signf(r) if r != 0.0 else 1.0
		var nn := 6 if _mov() else 5
		for i in nn:
			var a := ph + TAU * i / float(nn)
			M.dpx(hp, TW, Vector3(f + cos(a) * wr * 0.26, r + sg * (ww * 0.5 + 0.05), wr + sin(a) * wr * 0.26), STEEL.lightened(0.2), Vector3(0, sg, 0))
	if not _mov():
		return
	var pt := M.part(S, 0)
	var s := signf(r)
	var rot := -_ph() * TAU / (1.0 if marks == 1 else 3.0)   # a third of a turn per cycle (a whole turn with one mark)
	if marks != 1:
		for i in 6:
			var a := rot + TAU * i / 6.0
			var n := Vector3(cos(a), 0.0, sin(a))
			var c := Vector3(f, 0.0, wr) + n * (wr + 0.01)
			M.dline(pt, TW, Vector3(c.x, r - ww * 0.45, c.z), Vector3(c.x, r + ww * 0.45, c.z), LINK, n)
	V.hub12(pt, TW, Vector3(f, r + s * (ww * 0.5 + 0.045), wr), wr, s, rot, marks)


## Exhaust or vent puff: a few grey pixels rising above a stack.
static func _puff(pt: Dictionary, T: Dictionary, p: Vector3, k: float) -> void:
	if _ps() == "fire" and _pi() >= 2:   # MOTION12: after the shot the smoke drifts up and back off the muzzle
		p += Vector3(-0.22, 0.0, 0.1) * float(_pi() - 1)
	for i in 3:
		M.dpx(pt, T, p + Vector3(-0.1 * i * k, 0.05 * (i - 1), 0.2 + 0.25 * i * k), Color(0.66, 0.66, 0.64, 0.9), Vector3.ZERO)

## [definition id, model, label, what it is, scale of the model to true size, enlargement on the sheet (0 = none),
##  kind for the sprite set: vehicle / walker / drone / jet / heli]
const LIST := [
	["g71_m_brute", "brute", "GORILLA BRUTE", "FISTS ONLY: REARS UP AND SLAMS", 1.0, 0.0, "walker"],
	["g71_m_forge_node", "forge_node", "MOBILE FORGE NODE", "TWO WELDING ARMS OVER A BUILD TABLE", 1.0, 0.0, "vehicle"],
	["g71_m_gravity_mortar", "gravity_mortar", "GRAVITY MORTAR", "REAR-HINGED TUBE ON A GROUND PLATE", 1.0, 0.0, "vehicle"],
	["g71_m_nanite_ram", "nanite_ram", "NANITE RAM", "PLOUGH, LINE CHARGES, SHEAR-JAW RIPPER BOOM", 1.0, 0.0, "vehicle"],
	["g71_m_reclaimer", "reclaimer", "RECLAIMER", "SHEAR CLAW, GRAB CLAW, SMELTER", 1.0, 0.0, "vehicle"],
	["m_artillery_node", "artillery_node", "ARTILLERY NODE", "SIX-TUBE REVOLVER MORTAR", 1.0, 0.0, "vehicle"],
	["m_ew_node", "ew_node", "EW NODE", "THREE-DISH JAMMER HEAD", 1.0, 0.0, "vehicle"],
	["m_hauler", "hauler", "CARGO HAULER", "CABLESS TIPPER WITH LOADING ARM", 1.0, 0.0, "vehicle"],
	["g71_m_vault_spider", "vault_spider", "VAULT SPIDER", "SPRING HIND LEGS, LEAPS WALLS", 1.0, 0.0, "walker"],
	["g71_m_mega_walker", "mega_walker", "MEGA SIEGE WALKER", "SPRAWLED LEGS, HULL SLUNG LOW", 1.0, 0.0, "walker"],
	["m_repair_bot", "repair_bot", "REPAIR BOT (2.5X + TRUE SIZE)", "DOG-LEGGED, ONE WORKING ARM", 1.0, 2.5, "walker"],
	["m_maint_swarm", "maint_swarm", "MAINTENANCE SWARM (2.5X + TRUE SIZE)", "SIX-CELL TENDER AND CAGE DRONES", 1.0, 2.5, "vehicle"],
	["m_munitions_drone", "munitions_drone", "MUNITIONS DRONE (2.5X + TRUE SIZE)", "TRACKED SLED, CASSETTES, FEED BOOM", 1.0, 2.5, "vehicle"],
	["m_breacher_crawler", "breacher_crawler", "BREACHER CRAWLER (2.5X + TRUE SIZE)", "DEMOLITION BOOM, SHAPED CHARGE, SHIELD", 1.0, 2.5, "vehicle"],
	["m_captain", "captain", "CAPTAIN NODE (2.5X + TRUE SIZE)", "ARMOURED COMMANDER, RAIL RIFLE, SHIELD", 1.0, 2.5, "walker"],
	["g71_m_arc_skimmer", "arc_skimmer", "ARC SKIMMER", "FORKED PROW, ARC BETWEEN THE TINES", 1.0, 0.0, "vehicle"],
	["m_interceptor_swarm", "interceptor_swarm", "INTERCEPTOR SWARM", "THREE CROSS-FINNED INTERCEPTORS", 1.0, 0.0, "jet"]]


static func fn_of(name: String) -> Callable:
	match name:
		"forge_node": return forge_node
		"gravity_mortar": return gravity_mortar
		"nanite_ram": return nanite_ram
		"reclaimer": return reclaimer
		"artillery_node": return artillery_node
		"ew_node": return ew_node
		"hauler": return hauler
		"brute": return brute
		"vault_spider": return vault_spider
		"repair_bot": return repair_bot
		"maint_swarm": return maint_swarm
		"munitions_drone": return munitions_drone
		"breacher_crawler": return breacher_crawler
		"captain": return captain
		"mega_walker": return mega_walker
		"arc_skimmer": return arc_skimmer
	return interceptor_swarm


## The design-sheet view of one entry: small units enlarged with a true-size copy beside them; aircraft lifted.
static func build(e: Array, S: Array, T: Dictionary) -> void:
	var fn := fn_of(String(e[1]))
	var air := String(e[6]) in ["drone", "jet", "heli"]
	if float(e[5]) > 0.0:
		CM._dual(fn, S, T, float(e[4]), float(e[5]), 6.0, 1.4 if air else 0.0, 2.6 if air else 0.0)
	else:
		CM._place(fn, S, T, float(e[4]), Vector3(0, 0, ALT if air else 0.0))


# ------------------------------------------------------------------ shared detail
static func _eyes(pt: Dictionary, T: Dictionary, p: Vector3, n := 2, nl := Vector3(1, 0, 0), gap := 0.14) -> void:
	for i in n:
		M.dpx(pt, T, p + Vector3(0, (i - (n - 1) * 0.5) * gap, 0), EYE, nl)
		if HD:   # the lens catches the light: one pixel of the 2 x 2 eye (see the redraw's _hd_px)
			M.dpx(pt, T, p + Vector3(0, (i - (n - 1) * 0.5) * gap, 0), HD_GLINT, nl)
			(pt.dec[-1] as Dictionary)["hd"] = "one"


## A hydraulic ram: fat dark cylinder, thin bright rod.
static func _ram(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, r := 0.07) -> void:
	L.rod(pt, T, a, a.lerp(b, 0.55), r * 1.6, L.rp(DARK), 6)
	L.rod(pt, T, a.lerp(b, 0.5), b, r, L.rp(STEEL), 5)
	if HD:   # chrome glint on the rod, gland collar, and the pressure hose into the cylinder base
		var ax := (b - a).normalized()
		var u := ax.cross(Vector3(0, 0, 1))
		if u.length() < 0.2:
			u = ax.cross(Vector3(0, 1, 0))
		var v := ax.cross(u.normalized()).normalized()
		if v.z < 0.0:
			v = -v
		M.dline(pt, T, a.lerp(b, 0.6) + v * r * 0.85, b - ax * r + v * r * 0.85, HD_CHROME)
		M.dpx(pt, T, a.lerp(b, 0.55) + v * r * 1.7, STEEL)
		M.dline(pt, T, a - ax * r * 1.5 + v * r * 2.2, a.lerp(b, 0.12) + v * r * 1.7, HD_HOSE)
		M.dline(pt, T, a.lerp(b, 0.12) + v * r * 1.7, a.lerp(b, 0.42) + v * r * 1.75, HD_HOSE)


## Cooling slots across a top face.
static func _vents(pt: Dictionary, T: Dictionary, f0: float, f1: float, y0: float, y1: float, z: float, n: int, col := DARK) -> void:
	for i in n:
		var f := lerpf(f0, f1, float(i) / maxf(1.0, n - 1.0))
		M.dline(pt, T, Vector3(f, y0, z), Vector3(f, y1, z), col, Vector3(0, 0, 1))
		if HD:   # louvre: the slot with the lit lip of the next blade
			(pt.dec[-1] as Dictionary)["hd"] = "seam"
			(pt.dec[-1] as Dictionary)["hi"] = MP.lightened(0.15)


## A panel seam on a side face (y fixed).
static func _seam(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, s: float, col := MD) -> void:
	M.dline(pt, T, a, b, col, Vector3(0, s, 0))


## Four separate track pods (two each side) instead of one long track: the layout of current robot tanks.
static func _pods(S: Array, T: Dictionary, f0: float, f1: float, g: float, w: float, h: float, gap := 0.5) -> void:
	var mid := (f0 + f1) * 0.5
	_tracks(S, T, f0, mid - gap * 0.5, g, w, h)
	_tracks(S, T, mid + gap * 0.5, f1, g, w, h)


## A jointed leg: hip, knee drum, shin, foot pad, with an armour plate on the thigh.
static func _leg(pt: Dictionary, T: Dictionary, hip: Vector3, knee: Vector3, foot: Vector3, w0: float, w1: float, pad := 0.0) -> void:
	L.beam(pt, T, hip, knee, w0, w0, L.rp(MH))
	L.beam(pt, T, hip.lerp(knee, 0.15) + Vector3(0, 0, w0 * 0.3), hip.lerp(knee, 0.85) + Vector3(0, 0, w0 * 0.3), w0 * 0.7, w0 * 0.5, L.rp(MP))
	L.beam(pt, T, knee, foot + Vector3(0, 0, w1 * 0.4), w1, w1, L.rp(MD))
	L.cylr(pt, T, knee.x, knee.z, knee.y - w0 * 0.5, knee.y + w0 * 0.5, w0 * 0.55, L.rp(MP), 7)
	if pad > 0.0:
		L.bx(pt, T, foot.x - pad, foot.x + pad, foot.y - pad * 0.8, foot.y + pad * 0.8, 0.0, pad * 0.45, L.rp(MD), Vector3(pad * 0.3, pad * 0.3, pad * 0.2))
	if HD:   # hydraulic line down the thigh and over the knee drum, and a worn bright edge on the shin
		var up := Vector3(0, 0, w0 * 0.75)
		M.dline(pt, T, hip + up, hip.lerp(knee, 0.6) + up * 1.05, HD_HOSE)
		M.dline(pt, T, hip.lerp(knee, 0.6) + up * 1.05, knee + Vector3(0, 0, w0 * 0.62), HD_HOSE)
		M.dline(pt, T, knee + Vector3(0, 0, w0 * 0.62), knee.lerp(foot, 0.5) + Vector3(0, 0, w1 * 0.6), HD_HOSE)
		M.dline(pt, T, knee.lerp(foot, 0.15) + Vector3(0, 0, w1 * 0.52), knee.lerp(foot, 0.85) + Vector3(0, 0, w1 * 0.52), MP.lightened(0.25))


## A six-axis industrial arm from a base, through two elbows, to a tool tip.
static func _arm(pt: Dictionary, T: Dictionary, base: Vector3, e1: Vector3, e2: Vector3, tip: Vector3, w: float, tipc := HOT) -> void:
	L.cylz(pt, T, base.x, base.y, base.z - w * 0.6, base.z + w * 0.3, w * 0.9, L.rp(MD), 8)
	L.beam(pt, T, base, e1, w, w, L.rp(MP))
	L.cylr(pt, T, e1.x, e1.z, e1.y - w * 0.6, e1.y + w * 0.6, w * 0.6, L.rp(MD), 7)
	L.beam(pt, T, e1, e2, w * 0.8, w * 0.8, L.rp(MH))
	L.cylr(pt, T, e2.x, e2.z, e2.y - w * 0.45, e2.y + w * 0.45, w * 0.5, L.rp(MD), 7)
	L.beam(pt, T, e2, tip, w * 0.5, w * 0.5, L.rp(STEEL))
	_ram(pt, T, base.lerp(e1, 0.2) + Vector3(0, 0, -w * 0.2), base.lerp(e1, 0.8) + Vector3(0, 0, -w * 0.6), w * 0.16)
	M.dpx(pt, T, tip, tipc, (tip - e2).normalized())
	if HD:   # service hoses run along the links to the tool, slung loose across each elbow
		var up := Vector3(0, 0, w * 0.62)
		M.dline(pt, T, base + up, base.lerp(e1, 0.5) + up * 1.1, HD_HOSE)
		M.dline(pt, T, base.lerp(e1, 0.5) + up * 1.1, e1 + up * 1.3, HD_HOSE)
		M.dline(pt, T, e1 + up * 1.3, e1.lerp(e2, 0.5) + up * 0.9, HD_HOSE)
		M.dline(pt, T, e1.lerp(e2, 0.5) + up * 0.9, e2 + up * 0.8, HD_HOSE)
		M.dline(pt, T, e2 + up * 0.8, e2.lerp(tip, 0.7) + up * 0.5, HD_HOSE)


## _arm with its tool tip moved by d: the second elbow follows 60 %, the first 25 %, so the links bend, not slide.
static func _armd(pt: Dictionary, T: Dictionary, base: Vector3, e1: Vector3, e2: Vector3, tip: Vector3, w: float, tipc: Color, d: Vector3) -> void:
	if d == Vector3.ZERO:
		_arm(pt, T, base, e1, e2, tip, w, tipc)
	else:
		_arm(pt, T, base, e1 + d * 0.25, e2 + d * 0.6, tip + d, w, tipc)


# ------------------------------------------------------------------ the Brute (approved shape, more detail)
## Gorilla Brute. Shape as approved: knuckle-walker, deep chest, forearms as thick as the body. Added:
##   - each fist is a piston hammer: a ram plate on two rams that punches out of the fist housing, with a striped
##     wear face, so "pounds walls" is a visible mechanism;
##   - elbow and shoulder rams, layered shoulder pauldrons and a row of back plates over a spine cable run;
##   - no gun of any kind (owner, 2026-12-03): the fists are the weapon. Two hydraulic accumulator bottles on the
##     back store the pressure for each punch, with a hose down to each shoulder;
##   - chest: a reactor grille that glows; twin exhaust stacks;
##   - knee guards and toe claws on the short back legs; a jaw guard and sensor bar on the head.
## `rear` is the attack pose (owner, 2026-12-03): standing on the hind legs to slam a wall or the ground.
static func brute(S: Array, T: Dictionary, rear := false) -> void:
	# ANIM12: knuckle-walk in a diagonal sequence (primate walk: left hind, right fore, right hind, left fore), each
	# limb planted for 70 % of the cycle; the slam rears up, drives both fists down and fires the hammer plates.
	var ps := _ps()
	var wp := _walk_ph()
	var ra := 1.0 if rear else 0.0
	var ext := 0.0
	var bob := 0.0
	var b_yaw := 0.0
	var b_pitch := 0.0
	var b_roll := 0.0
	match ps:
		"fire":   # MOTION12: rear up, slam (the strike), rebound off the ground, settle on all fours
			ra = [1.0, 0.0, 0.0, 0.0][clampi(_pi(), 0, 3)]
			ext = [0.0, 0.5, 0.15, 0.03][clampi(_pi(), 0, 3)]
			b_pitch = [0.0, -0.1, 0.025, 0.0][clampi(_pi(), 0, 3)]
			bob = [0.0, -0.18, 0.04, -0.01][clampi(_pi(), 0, 3)]
		"reload":
			ext = 0.25 * (1.0 - _rl())
			bob = -0.1 * (1.0 - _rl()) + 0.05
		"idle":
			bob = 0.06 * _scan()
			b_roll = 0.03 * _scan()
		"move", "turnstep":
			# MOTION12 (gorilla knuckle-walk, diagonal sequence): the heavy chest drops onto each fist as it lands
			# and pitches forward with it, and rolls off the side of the lifted limb.
			var lo := load12("brute", wp)
			bob = -lo.x
			b_roll = lo.y
			b_pitch = lo.z
			if ps == "turnstep":
				b_yaw = 0.05 * _turn() * sin(TAU * wp)
		"turn":
			b_yaw = 0.03 * _turn()
			b_roll = 0.05 * _turn()
	for s: float in [-1.0, 1.0]:
		var lg := M.part(S, 1)
		var g := foot12("brute", leg12("brute", -1, int(s)), wp) if wp >= 0.0 else Vector2.ZERO
		var fd := _fo12(g, Vector3(-1.1, s * 0.95, 0.0))
		var kd := Vector3(g.x * 0.5, 0.0, g.y * 0.6)
		if ps != "":   # two-bone hind leg (thigh 0.86 m, shin 1.03 m), knee forward; the hip rides with the body
			var hp := Vector3(-1.1, s * 0.8, 1.7 + bob + s * 0.8 * b_roll + 1.1 * b_pitch)
			kd = _ik12(hp, Vector3(-1.1, s * 0.95, 0.0) + fd, 0.863, 1.031, Vector3(1.0, 0.0, 0.1)) - Vector3(-0.7, s * 0.95, 0.95)
			_leg(lg, T, hp, Vector3(-0.7, s * 0.95, 0.95) + kd, Vector3(-1.1, s * 0.95, 0.0) + fd, 0.6, 0.5, 0.5)
		else:
			_leg(lg, T, Vector3(-1.1, s * 0.8, 1.7), Vector3(-0.7, s * 0.95, 0.95) + kd, Vector3(-1.1, s * 0.95, 0.0) + fd, 0.6, 0.5, 0.5)
		L.bx(lg, T, -0.75 + kd.x, -0.25 + kd.x, s * 0.95 - 0.36, s * 0.95 + 0.36, 0.7 + kd.z, 1.25 + kd.z, L.rp(MP), Vector3(0.1, 0.05, 0.1))    # knee guard
		for k: float in [-0.25, 0.0, 0.25]:
			L.rod(lg, T, Vector3(-0.7, s * 0.95 + k, 0.18) + fd, Vector3(-0.3, s * 0.95 + k, 0.0) + fd, 0.05, L.rp(STEEL), 4)       # toe claws
	# Attack pose: it stands up on its hind legs, body and arms swung up about the hips, fists ready to come down.
	var TB := T
	if ra > 0.0:
		var hipc := Vector3(-1.1, 0.0, 1.7)
		TB = M.sub(M.sub(T, hipc + Vector3(0.5, 0.0, 0.5), 0.0, 0.8 * ra), -hipc)
	if ps != "":
		TB = M.sub(_about(TB, Vector3(0.0, 0.0, 1.7), b_yaw, b_pitch, b_roll), Vector3(0.0, 0.0, bob))
	var hs := 0.4 * _scan() + (0.25 * _turn())
	var TH := TB if hs == 0.0 else _about(TB, Vector3(1.9, 0.0, 2.7), hs)                                            # head turns to scan
	var pt := M.part(S, 2)
	M.loft(pt, TB, [[-1.7, V._ell(0.85, 1.8, 0.65, 6)], [-0.3, V._ell(1.25, 2.4, 0.95, 6)], [1.1, V._ell(1.5, 2.95, 1.0, 6)], [1.9, V._ell(0.9, 2.7, 0.6, 6)]], L.rp(MH))
	L.bx(pt, TH, 1.7, 2.35, -0.38, 0.38, 2.55, 3.05, L.rp(MD), Vector3(0.1, 0.0, 0.08))                           # head
	L.bx(pt, TH, 2.1, 2.5, -0.42, 0.42, 2.4, 2.62, L.rp(STEEL_D), Vector3(0.1, 0.05, 0.0))                        # jaw guard
	M.dline(pt, TH, Vector3(2.36, -0.3, 2.88), Vector3(2.36, 0.3, 2.88), EYE, Vector3(1, 0, 0))                    # sensor bar
	_eyes(pt, TH, Vector3(2.37, 0.0, 2.74), 2, Vector3(1, 0, 0), 0.3)
	for i in 4:                                                                                                   # back plates
		L.bx(pt, TB, -1.4 + i * 0.7, -0.85 + i * 0.7, -0.42, 0.42, 2.75 + i * 0.2, 3.02 + i * 0.2, L.rp(MP), Vector3(0.05, 0.08, 0.04))
	for s: float in [-1.0, 1.0]:                                                                                  # cyan light line along the back plates
		M.dline(pt, TB, Vector3(-1.3, s * 0.44, 2.88), Vector3(1.25, s * 0.44, 3.5), CYAN, Vector3(0, s, 0.3))
	L.rod(pt, TB, Vector3(-1.6, 0.0, 2.45), Vector3(1.3, 0.0, 3.5), 0.07, L.rp(DARK), 5)                           # spine cable run
	for s: float in [-1.0, 1.0]:
		L.cylz(pt, TB, -1.35, s * 0.55, 2.3, 3.2, 0.14, L.rp(DARK), 6)                                              # exhaust stacks
		M.dpx(pt, TB, Vector3(-1.35, s * 0.55, 3.22), HOT if ps == "fire" or (ps == "reload" and _pi() == 1) else AMBER, Vector3(0, 0, 1))
		if ps == "reload" and _pi() == 1 or ps == "fire" and _pi() >= 2:
			_puff(pt, TB, Vector3(-1.35, s * 0.55, 3.25), 1.0)
	for i in 4:                                                                                                   # chest reactor grille
		M.dline(pt, TB, Vector3(1.75, -0.5, 2.05 + i * 0.12), Vector3(1.75, 0.5, 2.05 + i * 0.12), AMBER if i % 2 == 0 else DARK, Vector3(1, 0, -0.4))
	for s: float in [-1.0, 1.0]:                                                                                  # accumulator bottles and hoses
		L.cylf(pt, TB, -0.9, 0.6, 0.26, 3.55, L.rp(STEEL_D), 8, {}, -1.0, s * 0.42)
		L.cylf(pt, TB, 0.6, 0.72, 0.16, 3.55, L.rp(OCHRE), 8, {}, -1.0, s * 0.42)
		L.rod(pt, TB, Vector3(0.72, s * 0.42, 3.55), Vector3(1.05, s * 1.2, 3.35), 0.05, L.rp(DARK), 4)
		# charge gauge: full and hot before the strike, empty after it, refilling through the reload
		var gauge := 1.0
		if ps == "fire":
			gauge = [1.0, 0.0, 0.0][clampi(_pi(), 0, 2)]
		elif ps == "reload":
			gauge = _rl()
		M.dline(pt, TB, Vector3(-0.4, s * 0.42, 3.82), Vector3(0.2 if gauge >= 1.0 else (lerpf(-0.4, 0.2, gauge) if gauge > 0.0 else -0.38), s * 0.42, 3.82),
			(HOT if ps == "fire" and _pi() == 0 else AMBER) if gauge > 0.0 else DARK, Vector3(0, 0, 1))
	for s: float in [-1.0, 1.0]:
		var ar := M.part(S, 3)
		var sh := Vector3(1.1, s * 1.6, 3.0)
		var el := Vector3(1.7, s * 1.95, 1.7)
		var fist := Vector3(2.2, s * 1.8, 0.45)
		var fd := Vector3.ZERO                                                                                      # fist travel (knuckle step)
		if wp >= 0.0:   # planted fists stay on the ground under the moving chest; set a little back so the arm can reach
			var g := foot12("brute", leg12("brute", 1, int(s)), wp)
			fd = _fo12(g, fist) + Vector3(-0.25, 0.0, -bob - 2.2 * b_pitch - s * 1.8 * b_roll)
		var e2 := el + fd * 0.5
		if ps != "":   # two-bone arm (upper 1.47 m, forearm 1.35 m), elbow out and back
			e2 = _ik12(sh, fist + fd, 1.474, 1.354, Vector3(-0.2, s * 0.6, 0.15))
		var TF := TB if fd == Vector3.ZERO and ext == 0.0 else M.sub(TB, fd)
		L.cylr(ar, TB, sh.x, sh.z, sh.y - 0.45, sh.y + 0.45, 0.6, L.rp(MP), 8)
		L.bx(ar, TB, sh.x - 0.75, sh.x + 0.6, sh.y - 0.55, sh.y + 0.55, sh.z + 0.35, sh.z + 0.6, L.rp(MX), Vector3(0.2, 0.1, 0.05))   # pauldron, two layers
		L.bx(ar, TB, sh.x - 0.55, sh.x + 0.4, sh.y - 0.45, sh.y + 0.45, sh.z + 0.6, sh.z + 0.78, L.rp(MP), Vector3(0.15, 0.1, 0.05))
		L.beam(ar, TB, sh, e2, 0.7, 0.7, L.rp(MH))
		_ram(ar, TB, sh + Vector3(-0.35, s * 0.1, -0.2), e2 + Vector3(-0.35, s * 0.1, 0.25), 0.1)                    # elbow ram
		L.cylr(ar, TB, e2.x, e2.z, e2.y - 0.5, e2.y + 0.5, 0.48, L.rp(MD), 8)
		L.beam(ar, TB, e2, fist + fd, 0.95, 0.95, L.rp(MP))
		_seam(ar, TB, e2.lerp(fist + fd, 0.3) + Vector3(0, s * 0.49, 0.2), e2.lerp(fist + fd, 0.8) + Vector3(0, s * 0.49, 0.2), s)
		L.bx(ar, TF, fist.x - 0.6, fist.x + 0.6, fist.y - 0.55, fist.y + 0.55, 0.0, 0.9, L.rp(STEEL_D), Vector3(0.15, 0.15, 0.1))    # fist housing
		for k: float in [-0.25, 0.25]:
			_ram(ar, TF, Vector3(fist.x + 0.3, fist.y + k, 0.5), Vector3(fist.x + 0.95 + ext, fist.y + k, 0.5), 0.08)       # hammer rams
		L.bx(ar, TF, fist.x + 0.9 + ext, fist.x + 1.1 + ext, fist.y - 0.5, fist.y + 0.5, 0.1, 0.9, L.rp(STEEL))                  # ram plate
		for i in 3:
			M.dline(ar, TF, Vector3(fist.x + 1.11 + ext, fist.y - 0.4 + i * 0.3, 0.2), Vector3(fist.x + 1.11 + ext, fist.y - 0.2 + i * 0.3, 0.8),
				HOT if ext >= 0.5 else AMBER, Vector3(1, 0, 0))
		for i in 3:                                                                                                 # knuckle studs
			M.dpx(ar, TF, Vector3(fist.x - 0.3 + i * 0.3, fist.y, 0.92), STEEL, Vector3(0, 0, 1))


# ------------------------------------------------------------------ vehicles
## Mobile Forge Node. Draws on container workshops that build spare parts with a welding robot (wire-arc printing),
## and on car-plant robot arms. A low carrier on four track pods with a build table amidships; two six-axis arms
## arch over it from the corners like a scorpion's claws and weld a hull up layer by layer; wire spools feed them,
## a clamshell roof stands open either side, and a coolant radiator bank closes the back.
static func forge_node(S: Array, T: Dictionary) -> void:
	_pods(S, T, -4.0, 4.0, 1.45, 0.55, 0.75)
	var pt := M.part(S, 1)
	L.bx(pt, T, -4.2, 4.2, -1.35, 1.35, 0.55, 1.25, L.rp(MD), Vector3(0.5, 0.15, 0.1))
	L.bx(pt, T, 3.0, 4.3, -1.2, 1.2, 1.25, 1.75, L.rp(MX), Vector3(0.7, 0.2, 0.15))                              # sensor prow
	M.dline(pt, T, Vector3(4.0, -0.8, 1.5), Vector3(4.0, 0.8, 1.5), EYE, Vector3(1, 0, 0.5))
	M.dline(pt, T, Vector3(3.3, -1.0, 1.77), Vector3(3.3, 1.0, 1.77), CYAN, Vector3(0, 0, 1))                                # cyan light lines
	for s: float in [-1.0, 1.0]:
		M.dline(pt, T, Vector3(-3.9, s * 1.37, 1.12), Vector3(3.9, s * 1.37, 1.12), CYAN, Vector3(0, s, 0))
	L.cylz(pt, T, 0.0, 0.0, 1.25, 1.5, 1.15, L.rp(STEEL_D), 12)                                                  # build table
	L.bx(pt, T, -0.9, 0.9, -0.55, 0.55, 1.5, 2.1, L.rp(STEEL), Vector3(0.5, 0.3, 0.25))                          # hull being built
	for i in 4:
		M.dline(pt, T, Vector3(-0.6 + i * 0.4, -0.4, 2.12), Vector3(-0.6 + i * 0.4, 0.4, 2.12), HOT if i == 3 else AMBER, Vector3(0, 0, 1))
	for s: float in [-1.0, 1.0]:
		var wing := M.part(S, 1)                                                                                    # clamshell roof, open
		L.beam(wing, T, Vector3(-2.2, s * 1.35, 1.25), Vector3(-2.2, s * 2.25, 2.35), 0.1, 0.1, L.rp(STEEL_D))
		L.beam(wing, T, Vector3(2.2, s * 1.35, 1.25), Vector3(2.2, s * 2.25, 2.35), 0.1, 0.1, L.rp(STEEL_D))
		M.dpoly(wing, T, [Vector3(-2.4, s * 1.4, 1.3), Vector3(2.4, s * 1.4, 1.3), Vector3(2.4, s * 2.3, 2.4), Vector3(-2.4, s * 2.3, 2.4)], MX, Vector3(0, -s, 0.7))
		L.cylr(pt, T, -3.0, 1.75, s * 0.25, s * 1.0, 0.5, L.rp(OCHRE), 10)                                          # wire spools
		L.cylr(pt, T, -3.0, 1.75, s * 0.2, s * 0.25, 0.62, L.rp(STEEL_D), 10)
	L.bx(pt, T, -4.2, -3.6, -1.1, 1.1, 1.25, 2.4, L.rp(MX))                                                      # radiator bank
	for i in 6:
		M.dline(pt, T, Vector3(-4.21, -0.95, 1.4 + i * 0.17), Vector3(-4.21, 0.95, 1.4 + i * 0.17), CYAN if i % 3 == 0 else DARK, Vector3(-1, 0, 0))
	# ANIM12 (car-plant robot arms): at idle the two arms trade weld passes over the hull being built; on the move
	# they fold up off the table; to fire they swing their torches to the front and kick back on the discharge;
	# the reload feeds wire off the spools and vents the radiator bank.
	var ps := _ps()
	var d1 := Vector3.ZERO
	var d2 := Vector3.ZERO
	match ps:
		"idle":
			d1 = Vector3(0.35, 0.25, 0.1) * _scan()
			d2 = Vector3(-0.35, -0.25, 0.1) * _scan()
		"move":
			d1 = Vector3(0.2, 0.0, 0.4 + 0.12 * sin(TAU * _ph()))
			d2 = Vector3(-0.2, 0.0, 0.4 + 0.12 * sin(TAU * _ph() + PI))
		"turn":
			d1 = Vector3(0.0, 0.4 * _turn(), 0.3)
			d2 = Vector3(0.0, 0.4 * _turn(), 0.3)
		"fire":
			d1 = Vector3(0.9 - 0.4 * _rec(), 0.1, 0.3)
			d2 = Vector3(1.3 - 0.4 * _rec(), -0.2, 0.4)
		"reload":
			d1 = Vector3(0.45, 0.4, 0.12) * (1.0 - _rl()) + Vector3(-0.15, 0.0, 0.05)
			d2 = Vector3(0.45, -0.4, 0.12) * (1.0 - _rl()) + Vector3(-0.15, 0.0, 0.05)
	var a1 := M.part(S, 2)
	_armd(a1, T, Vector3(2.3, -1.0, 1.6), Vector3(1.9, -1.2, 3.6), Vector3(0.6, -0.5, 3.9), Vector3(0.45, -0.2, 2.3), 0.34, HOT, d1)
	var a2 := M.part(S, 2)
	_armd(a2, T, Vector3(-1.9, 1.0, 1.6), Vector3(-1.6, 1.2, 3.4), Vector3(-0.5, 0.6, 3.6), Vector3(-0.3, 0.25, 2.3), 0.34, HOT, d2)
	if ps == "fire" and _pi() < 2:
		for p: Vector3 in [Vector3(0.45, -0.2, 2.3) + d1, Vector3(-0.3, 0.25, 2.3) + d2]:
			M.dpx(a1, T, p + Vector3(0.15, 0, 0), HOT, Vector3.ZERO)
			M.dpx(a1, T, p + Vector3(0.3, 0, 0.05), Color8(255, 250, 220), Vector3.ZERO)
			M.dline(a1, T, p, p + Vector3(0.6 if _pi() == 0 else 0.3, 0, 0), HOT, Vector3.ZERO)
	if ps == "reload" or ps == "idle" and _pi() > 0:
		var a := TAU * (_rl() * 0.5 + 0.15 * _scan())                                                            # spools paying out
		for s: float in [-1.0, 1.0]:
			M.dline(pt, T, Vector3(-3.0, s * 1.02, 1.75), Vector3(-3.0 + cos(a) * 0.45, s * 1.02, 1.75 + sin(a) * 0.45), DARK, Vector3(0, s, 0))
			M.dline(pt, T, Vector3(-3.0, s * 1.02, 1.75), Vector3(-3.0 - cos(a) * 0.45, s * 1.02, 1.75 - sin(a) * 0.45), STEEL, Vector3(0, s, 0))
	if HD:   # weld-wire feed conduits from the spools forward to each arm base, clipped along the deck
		for p2: Array in [[Vector3(-3.0, -1.02, 1.3), Vector3(2.3, -1.0, 1.6)], [Vector3(-3.0, 1.02, 1.3), Vector3(-1.9, 1.0, 1.6)]]:
			var a0: Vector3 = p2[0]
			var b0: Vector3 = p2[1]
			var mid := Vector3(lerpf(a0.x, b0.x, 0.5), a0.y * 1.12, 1.27)
			M.dline(pt, T, a0, mid, HD_HOSE)
			M.dline(pt, T, mid, b0, HD_HOSE)
			M.dpx(pt, T, mid, AMBER, Vector3(0, 0, 1))
	if ps == "reload":
		_puff(pt, T, Vector3(-4.0, 0.0, 2.45), 0.5 + 0.4 * _rl())                                                       # radiator vent
		for i in 6:
			M.dline(pt, T, Vector3(-4.22, -0.95, 1.4 + i * 0.17), Vector3(-4.22, 0.95, 1.4 + i * 0.17), CYAN if (i + _pi()) % 2 == 0 else HOT, Vector3(-1, 0, 0))


## Gravity Mortar. Draws on the heaviest self-propelled mortars, whose tube is too long for a turret: it rides flat
## along the hull, then swings back about a hinge at the stern until its base plate sits on the ground, so the
## earth takes the recoil and not the vehicle. Here the long tube carries five accelerator rings, two rams raise
## it, a carousel of shells sits ahead of the hinge and a loading tray lifts each one to the breech.
static func gravity_mortar(S: Array, T: Dictionary) -> void:
	_pods(S, T, -3.4, 3.2, 1.3, 0.6, 0.8)
	var pt := M.part(S, 1)
	L.bx(pt, T, -3.5, 3.4, -1.25, 1.25, 0.6, 1.35, L.rp(MH), Vector3(1.0, 0.25, 0.2))
	L.bx(pt, T, 1.6, 3.0, -0.9, 0.9, 1.35, 1.7, L.rp(MX), Vector3(0.6, 0.2, 0.1))
	_eyes(pt, T, Vector3(2.95, 0.0, 1.55), 3, Vector3(1, 0, 0.5))
	for s: float in [-1.0, 1.0]:                                                                                  # cyan light lines
		M.dline(pt, T, Vector3(-3.3, s * 1.27, 1.2), Vector3(3.1, s * 1.27, 1.2), CYAN, Vector3(0, s, 0))
		M.dline(pt, T, Vector3(-3.2, s * 0.95, 1.37), Vector3(-1.6, s * 0.95, 1.37), CYAN, Vector3(0, 0, 1))
	_vents(pt, T, 1.8, 2.6, -0.6, 0.6, 1.71, 4)
	# ANIM12 (heavy self-propelled mortar): the tube slides back down its own axis into the base plate on the shot
	# (flash, then smoke from the muzzle) and runs out again; the carousel indexes the next shell and the loading
	# tray swings it up to the breech; at idle the carousel ticks round and the eyes sweep.
	var ps := _ps()
	var cr := 0.0
	if ps == "reload":
		cr = TAU / 8.0 * _rl()
	elif ps == "idle":
		cr = 0.2 * _scan()
	elif _mov():
		cr = 0.1 * _ph()
	L.cylz(pt, T, -0.4, 0.0, 1.35, 2.0, 0.95, L.rp(STEEL_D), 10)                                                 # shell carousel
	for i in 8:
		var a := TAU * i / 8.0 + cr
		if ps == "reload" and i == 0:
			continue                                                                                                # this shell is on the tray
		L.cylz(pt, T, -0.4 + cos(a) * 0.65, sin(a) * 0.65, 2.0, 2.25, 0.16, L.rp(OCHRE), 6)
	if cr != 0.0:
		M.dline(pt, T, Vector3(-0.4, 0.0, 2.02), Vector3(-0.4 + cos(cr + 0.4) * 0.9, sin(cr + 0.4) * 0.9, 2.02), AMBER, Vector3(0, 0, 1))
	L.bx(pt, T, -4.6, -3.5, -1.5, 1.5, 0.0, 0.3, L.rp(STEEL_D), Vector3(0.1, 0.2, 0.05))                         # base plate, on the ground
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, -3.9, -3.3, s * 0.75, s * 1.15, 0.3, 1.6, L.rp(MD), Vector3(0.1, 0.0, 0.0))                     # hinge cheeks
	var tu := M.part(S, 2)
	var ax := Vector3(0.42, 0.0, 0.908)
	var base := Vector3(-3.9, 0.0, 0.9)
	if ps == "fire":
		base -= ax * 0.55 * _rec()
	if ps == "fire" and _pi() == 0:
		CM._fdisc(tu, T, base + ax * 6.3, 0.75, HOT, 10)                                                             # muzzle flash
		CM._fdisc(tu, T, base + ax * 6.45, 0.4, Color8(255, 250, 220), 10)
	elif ps == "fire" and _pi() <= 2:   # the smoke has cleared the muzzle (and the cell) by the settled frame
		_puff(tu, T, base + ax * 6.0, 0.35 + 0.05 * _pi())
	if ps == "reload":                                                                                              # shell on the tray, on its way up
		var q := Vector3(-1.4, 0.0, 2.3).lerp(Vector3(-2.9, 0.0, 1.95), _rl())
		L.cylf(tu, T, q.x - 0.35, q.x + 0.35, 0.17, q.z, L.rp(OCHRE), 6)
		M.dpx(tu, T, q + Vector3(0.38, 0, 0), AMBER, Vector3(1, 0, 0))
	M.cyl(tu, T, base + ax * 3.0, ax, 0.4, 3.0, 12, L.rp(MP), {}, PI / 12.0)
	M.cyl(tu, T, base + ax * 0.5, ax, 0.6, 0.5, 12, L.rp(MD), {}, PI / 12.0)                                     # breech
	for i in 5:
		M.cyl(tu, T, base + ax * (1.6 + i * 0.95), ax, 0.56, 0.12, 12, L.rp(STEEL_D), {}, PI / 12.0)                # accelerator rings
		M.dline(tu, T, base + ax * (1.6 + i * 0.95) + Vector3(0.1, 0.58, 0), base + ax * (1.6 + i * 0.95) + Vector3(-0.1, 0.58, 0), HOT if ps == "fire" and _pi() == 0 else VIOLET, Vector3(0, 1, 0))
		M.dline(tu, T, base + ax * (1.6 + i * 0.95) + Vector3(0.1, -0.58, 0), base + ax * (1.6 + i * 0.95) + Vector3(-0.1, -0.58, 0),
			HOT if ps == "fire" and _pi() == 0 else VIOLET, Vector3(0, -1, 0))
	M.cyl(tu, T, base + ax * 6.1, ax, 0.5, 0.12, 12, L.rp(MD), {}, PI / 12.0)                                    # muzzle ring
	for s: float in [-1.0, 1.0]:
		_ram(tu, T, Vector3(-1.9, s * 0.8, 1.3), base + ax * 2.6 + Vector3(0, s * 0.5, 0), 0.11)                    # raising rams
	L.beam(tu, T, Vector3(-1.4, 0.0, 2.1), Vector3(-3.0, 0.0, 1.7), 0.5, 0.12, L.rp(STEEL))                      # loading tray
	L.cylf(tu, T, -2.5, -1.7, 0.2, 2.1, L.rp(OCHRE), 6)


## Nanite Ram. Draws on armoured breaching vehicles: a full-width V plough on push arms that turns obstacles out to
## both sides, two box launchers at the back that throw a line charge over the wall before the vehicle arrives,
## and a ripper boom on the roof: an excavator boom ending in a shear whose
## hooked jaw is driven into the wall and whose moving jaw tears the piece out. The Machine addition is the row of spray heads behind the plough that floods the
## cut with nanites.
static func nanite_ram(S: Array, T: Dictionary) -> void:
	_tracks(S, T, -3.6, 2.6, 1.45, 0.75, 0.9)
	var pt := M.part(S, 1)
	L.bx(pt, T, -3.7, 2.7, -1.4, 1.4, 0.7, 1.8, L.rp(MH), Vector3(0.9, 0.3, 0.25))
	L.bx(pt, T, -1.8, 1.4, -1.0, 1.0, 1.8, 2.35, L.rp(MX), Vector3(0.5, 0.25, 0.15))
	_eyes(pt, T, Vector3(1.2, 0.0, 2.2), 4, Vector3(1, 0, 0.6))
	_vents(pt, T, -1.5, -0.4, -0.7, 0.7, 2.36, 5)
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, -3.0, 1.8, s * 1.4, s * 1.62, 1.0, 1.5, L.rp(MP), Vector3(0.2, 0.0, 0.1))                       # side skirts
		for i in 4:
			_seam(pt, T, Vector3(-2.6 + i * 1.1, s * 1.63, 1.02), Vector3(-2.6 + i * 1.1, s * 1.63, 1.48), s)
		L.beam(pt, T, Vector3(2.4, s * 1.1, 1.3), Vector3(4.0, s * 1.3, 0.7), 0.3, 0.3, L.rp(MD))                   # push arms
		_ram(pt, T, Vector3(2.2, s * 0.7, 1.75), Vector3(3.9, s * 0.9, 1.0), 0.1)
	# the plough: two blades meeting at a point, with digging tines below
	for s: float in [-1.0, 1.0]:
		M.prism(pt, T, [Vector3(5.6, 0.0, 1.5), Vector3(3.9, s * 2.5, 1.7), Vector3(3.7, s * 2.5, 1.7), Vector3(5.3, 0.0, 1.5)], Vector3(0, 0, -1.35), L.rp(STEEL))
		M.dline(pt, T, Vector3(5.6, 0.0, 1.52), Vector3(3.9, s * 2.5, 1.72), AMBER, Vector3(0.5, s, 0.6))
		for i in 5:
			var p := Vector3(5.5, 0.0, 0.3).lerp(Vector3(3.9, s * 2.4, 0.3), (i + 0.5) / 5.0)
			L.rod(pt, T, p, p + Vector3(0.35, 0, -0.3), 0.06, L.rp(DARK), 4)
		for i in 4:                                                                                                 # nanite spray heads
			var q := Vector3(4.6, 0.0, 1.85).lerp(Vector3(3.5, s * 2.0, 1.95), (i + 0.5) / 4.0)
			M.dpx(pt, T, q, CYAN, Vector3(0, 0, 1))
	# line-charge launchers, raised at the back
	# ANIM12: the launchers fire in turn (the box kicks back along its own axis, flash, then smoke), then drop flat
	# to take a fresh charge box from the deck and rise again; the boom swings and the shear jaw works at idle.
	var ps := _ps()
	for s: float in [-1.0, 1.0]:
		var lb := M.part(S, 2)
		var el := 0.5
		if ps == "reload":
			el = [0.08, 0.3][clampi(_pi(), 0, 1)]
		elif ps == "idle":
			el = 0.5 + 0.08 * _scan() * s
		var TL := M.sub(T, Vector3(-2.7, s * 0.75, 2.4), 0.0, el)
		var kick := _rec() * (0.45 if s > 0.0 else 0.25)
		if kick != 0.0:
			TL = M.sub(TL, Vector3(-kick, 0.0, 0.0))
		L.bx(lb, TL, -0.9, 0.9, -0.42, 0.42, -0.3, 0.3, L.rp(MP))
		CM._fdisc(lb, TL, Vector3(0.91, 0.0, 0.0), 0.24, DARK, 8)
		M.dline(lb, TL, Vector3(0.5, -0.43, -0.25), Vector3(0.7, -0.43, 0.25), AMBER, Vector3(0, -1, 0))
		M.dline(lb, TL, Vector3(0.5, 0.43, -0.25), Vector3(0.7, 0.43, 0.25), AMBER, Vector3(0, 1, 0))
		L.rod(lb, T, Vector3(-2.9, s * 0.75, 1.8), Vector3(-2.9, s * 0.75, 2.2 + (el - 0.5) * 0.6), 0.12, L.rp(STEEL_D), 5)
		if ps == "fire" and _pi() == 0:
			CM._fdisc(lb, TL, Vector3(1.0, 0.0, 0.0), 0.42, HOT, 8)                                                # launch flash
			CM._fdisc(lb, TL, Vector3(1.05, 0.0, 0.0), 0.22, Color8(255, 250, 220), 8)
		elif ps == "fire":
			_puff(lb, TL, Vector3(1.0, 0.0, 0.0), 1.5)
		if ps == "reload":                                                                                          # charge box sliding in
			var fill := _rl()
			L.bx(lb, TL, -0.9 - 1.2 * (1.0 - fill), -0.9 + 0.6 * fill, -0.32, 0.32, -0.22, 0.22, L.rp(OCHRE))
	var arm_yaw := 0.16 * _scan() + 0.3 * _turn()
	var jaw := 0.3 * _scan() + (0.35 if ps == "move" and _pi() % 2 == 1 else 0.0)
	var TA := T if arm_yaw == 0.0 else _about(T, Vector3(-0.3, 0.0, 2.5), arm_yaw)
	T = TA
	# Ripper boom: an excavator boom on a turntable, ending in a demolition shear. The fixed jaw is a hooked ripper
	# tooth that is driven into the wall; the moving jaw closes on its own ram and tears the piece out.
	var arm := M.part(S, 3)
	var b0 := Vector3(-0.3, 0.0, 3.0)
	var b1 := Vector3(1.4, 0.0, 5.3)
	var b2 := Vector3(4.3, 0.0, 5.05)
	L.cylz(arm, T, -0.3, 0.0, 2.35, 2.6, 0.62, L.rp(MD), 10)                                                     # turntable
	L.bx(arm, T, -0.8, 0.2, -0.42, 0.42, 2.6, 3.1, L.rp(MX), Vector3(0.1, 0.05, 0.05))                           # king post
	L.beam(arm, T, b0, b1, 0.48, 0.5, L.rp(MP))                                                                  # boom
	L.cylr(arm, T, b1.x, b1.z, -0.34, 0.34, 0.36, L.rp(MD), 8)
	L.beam(arm, T, b1, b2, 0.38, 0.42, L.rp(MH))                                                                 # stick
	for s: float in [-1.0, 1.0]:
		_ram(arm, T, Vector3(0.15, s * 0.32, 2.8), b0.lerp(b1, 0.62) + Vector3(0, s * 0.32, -0.1), 0.11)           # boom rams
		_seam(arm, T, b1.lerp(b2, 0.15) + Vector3(0, s * 0.2, 0), b1.lerp(b2, 0.85) + Vector3(0, s * 0.2, 0), s)
	_ram(arm, T, b0.lerp(b1, 0.5) + Vector3(0, 0, 0.4), b1.lerp(b2, 0.3) + Vector3(0, 0, 0.32), 0.1)             # stick ram
	L.cylr(arm, T, b2.x, b2.z, -0.3, 0.3, 0.3, L.rp(MD), 8)                                                      # wrist
	L.cylz(arm, T, 4.45, 0.0, 4.30, 4.80, 0.32, L.rp(STEEL_D), 8)                                                # rotator
	L.bx(arm, T, 4.1, 4.85, -0.32, 0.32, 3.70, 4.30, L.rp(MX), Vector3(0.05, 0.03, 0.0))                         # shear body
	M.dline(arm, T, Vector3(4.2, -0.33, 4), Vector3(4.75, -0.33, 4), AMBER, Vector3(0, -1, 0))
	M.dline(arm, T, Vector3(4.2, 0.33, 4), Vector3(4.75, 0.33, 4), AMBER, Vector3(0, 1, 0))
	M.prism(arm, T, [Vector3(4.12, -0.13, 3.75), Vector3(4.5, -0.13, 3.75), Vector3(4.45, -0.13, 2.75), Vector3(4.12, -0.13, 2.95)], Vector3(0, 0.26, 0), L.rp(STEEL))      # fixed jaw
	M.prism(arm, T, [Vector3(4.12, -0.13, 2.95), Vector3(4.45, -0.13, 2.75), Vector3(4.98, -0.13, 2.25), Vector3(4.4, -0.13, 2.45)], Vector3(0, 0.26, 0), L.rp(STEEL))      # ripper tooth
	var TJ := T if jaw == 0.0 else _about(T, Vector3(4.8, 0.0, 3.75), 0.0, jaw)                                   # jaw opens about its pin
	M.prism(arm, TJ, [Vector3(4.62, -0.1, 3.75), Vector3(4.95, -0.1, 3.75), Vector3(5.5, -0.1, 3), Vector3(5.15, -0.1, 2.95)], Vector3(0, 0.2, 0), L.rp(STEEL_D))        # moving jaw
	M.prism(arm, TJ, [Vector3(5.15, -0.1, 2.95), Vector3(5.5, -0.1, 3), Vector3(5.3, -0.1, 2.35), Vector3(5.08, -0.1, 2.5)], Vector3(0, 0.2, 0), L.rp(STEEL_D))
	_ram(arm, T, Vector3(4.8, 0.0, 4.25), Vector3(5.35, 0.0, 3.3).lerp(Vector3(5.6, 0.0, 3.6), maxf(0.0, jaw) * 2.0), 0.09)                                         # jaw ram
	for i in 4:                                                                                                   # teeth
		var t := (i + 0.5) / 4.0
		var q := Vector3(4.5, 0.0, 3.65).lerp(Vector3(4.6, 0.0, 2.7), t)
		L.rod(arm, T, q + Vector3(0, -0.1, 0), q + Vector3(0.12, -0.1, -0.06), 0.035, L.rp(AMBER), 3)
		L.rod(arm, T, q + Vector3(0, 0.1, 0), q + Vector3(0.12, 0.1, -0.06), 0.035, L.rp(AMBER), 3)
	M.dpx(arm, T, Vector3(4.86, 0.0, 4), EYE, Vector3(1, 0, 0))


## Reclaimer. Draws on scrap-yard machines (a shear, a grab, a shredder) and on crabs. Low and wide on tracks; a
## maw with two toothed drums in the nose; one arm ends in a shear that cuts wrecks apart, the other in a
## four-finger grab that feeds the pieces in; the hump on its back is the smelter, with a glowing pour slot and a
## stack, and the new machine is printed in the cradle behind it. Amber marks, as before.
static func reclaimer(S: Array, T: Dictionary) -> void:
	_tracks(S, T, -3.2, 2.2, 1.5, 0.7, 0.8)
	var pt := M.part(S, 1)
	L.bx(pt, T, -3.3, 2.0, -1.45, 1.45, 0.6, 1.6, L.rp(MH), Vector3(0.3, 0.4, 0.25))
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, 1.9, 3.4, s * 1.25, s * 1.6, 0.2, 1.7, L.rp(MX), Vector3(0.3, 0.0, 0.15))                       # maw cheeks
		M.dline(pt, T, Vector3(-3.0, s * 1.47, 1.15), Vector3(1.7, s * 1.47, 1.15), AMBER, Vector3(0, s, 0))
		for i in 4:
			M.dpx(pt, T, Vector3(3.41, s * 1.42, 0.5 + i * 0.3), STEEL, Vector3(1, 0, 0))                             # teeth
	L.bx(pt, T, 1.9, 3.3, -1.3, 1.3, 1.55, 1.9, L.rp(MD), Vector3(0.5, 0.0, 0.1))                                # maw hood
	# ANIM12 (scrap-yard shear, grab and shredder): the shredder drums turn against each other whenever the machine
	# works or fires; the shear arm lunges and its jaw bites on the shot, the grab feeds the piece into the maw on
	# the reload while the smelter pours; at idle the grab fingers open and close and both arms hunt.
	var ps := _ps()
	var spin := 0.0
	if ps == "fire" or ps == "reload" or _mov():
		spin = 0.9 * (_pi() + 1.0)
	elif ps == "idle":
		spin = 0.5 * _scan()
	for z: float in [0.55, 1.15]:
		L.cylr(pt, T, 3.05, z, -1.22, 1.22, 0.3, L.rp(STEEL), 8)                                                    # shredder drums
		for i in 7:
			if spin == 0.0:
				M.dpx(pt, T, Vector3(3.36, -0.95 + i * 0.32, z), AMBER, Vector3(1, 0, 0))
			else:
				for j in 2:                                                                                         # teeth round the drum
					var a := (spin if z < 1.0 else -spin) + i * 0.6 + j * PI
					var n := Vector3(cos(a), 0.0, sin(a))
					M.dpx(pt, T, Vector3(3.05, -0.95 + i * 0.32, z) + n * 0.31, AMBER, n)
	_eyes(pt, T, Vector3(2.4, 0.0, 1.92), 5, Vector3(0.4, 0, 1), 0.22)
	M.dline(pt, T, Vector3(2.05, -1.1, 1.92), Vector3(2.05, 1.1, 1.92), CYAN, Vector3(0, 0, 1))                              # cyan light lines
	for s: float in [-1.0, 1.0]:
		M.dline(pt, T, Vector3(-3.0, s * 1.47, 0.9), Vector3(1.7, s * 1.47, 0.9), CYAN, Vector3(0, s, 0))
	M.loft(pt, T, [[-2.2, V._ell(0.7, 1.9, 0.5, 8)], [-1.2, V._ell(1.1, 2.3, 0.85, 8)], [0.2, V._ell(1.15, 2.3, 0.85, 8)], [1.2, V._ell(0.7, 1.9, 0.5, 8)]], L.rp(MX))   # smelter hump
	M.dpoly(pt, T, [Vector3(-0.9, 1.16, 2.0), Vector3(0.1, 1.16, 2.0), Vector3(0.1, 1.12, 2.35), Vector3(-0.9, 1.12, 2.35)], HOT, Vector3(0, 1, 0.2))
	M.dpoly(pt, T, [Vector3(-0.9, -1.16, 2.0), Vector3(0.1, -1.16, 2.0), Vector3(0.1, -1.12, 2.35), Vector3(-0.9, -1.12, 2.35)], HOT, Vector3(0, -1, 0.2))
	L.cylz(pt, T, -1.4, 0.0, 3.0, 4.0, 0.22, L.rp(DARK), 7)
	L.cylz(pt, T, -1.4, 0.0, 3.9, 4.05, 0.3, L.rp(STEEL_D), 7)
	L.bx(pt, T, -3.9, -2.4, -1.0, 1.0, 1.0, 1.25, L.rp(STEEL_D))                                                 # print cradle
	L.bx(pt, T, -3.7, -2.6, -0.5, 0.5, 1.25, 1.75, L.rp(STEEL), Vector3(0.3, 0.2, 0.2))
	M.dline(pt, T, Vector3(-3.6, -0.4, 1.77), Vector3(-2.7, -0.4, 1.77), HOT, Vector3(0, 0, 1))
	# shear arm (right) and grab arm (left)
	var d1 := Vector3.ZERO
	var d2 := Vector3.ZERO
	var bite := 0.0
	var grip := 1.0
	match ps:
		"idle":
			d1 = Vector3(0.0, 0.2, 0.3) * _scan()
			d2 = Vector3(0.0, -0.2, 0.35) * _scan()
			grip = 1.0 + 0.35 * _scan()
		"move", "turn":
			d1 = Vector3(-0.4, 0.2 * _turn(), 0.5 + 0.1 * sin(TAU * _ph()))
			d2 = Vector3(-0.4, 0.2 * _turn(), 0.5 + 0.1 * sin(TAU * _ph() + PI))
		"fire":
			d1 = Vector3(0.08 * _rec(), 0.25, -0.35 * _rec() - 0.05)
			bite = [0.45, 0.25, -0.05, 0.0][clampi(_pi(), 0, 3)]
		"reload":
			d2 = Vector3(-1.2, -0.9, -0.4).lerp(Vector3(-0.3, -0.3, 0.3), _rl() - 0.5)
			grip = 0.55
	var a1 := M.part(S, 2)
	_armd(a1, T, Vector3(1.0, -1.3, 1.7), Vector3(2.3, -2.4, 3.1), Vector3(4.2, -2.3, 2.7), Vector3(4.9, -2.0, 1.5), 0.42, STEEL, d1)
	var T1 := T if d1 == Vector3.ZERO else M.sub(T, d1)
	M.prism(a1, T1, [Vector3(4.7, -2.0, 1.7), Vector3(6.0, -1.6, 1.1), Vector3(4.8, -2.0, 1.0)], Vector3(0, 0.16, 0), L.rp(STEEL))
	var TJ := T1 if bite == 0.0 else _about(T1, Vector3(4.7, -2.0, 1.0), 0.0, bite)                           # lower blade closes
	M.prism(a1, TJ, [Vector3(4.7, -2.0, 1.0), Vector3(5.9, -1.6, 0.6), Vector3(4.7, -2.0, 0.5)], Vector3(0, 0.16, 0), L.rp(STEEL_D))
	if ps == "fire" and _pi() < 2:                                                                                  # reclaim beam / cut sparks
		M.dline(a1, T1, Vector3(5.6, -1.7, 0.95), Vector3(5.8 - _pi() * 0.25, -1.45, 0.55), HOT, Vector3.ZERO)
		M.dpx(a1, T1, Vector3(5.7, -1.7, 1.0), Color8(255, 250, 220), Vector3.ZERO)
		M.dpx(a1, T1, Vector3(5.9, -1.6, 1.2), HOT, Vector3.ZERO)
	var a2 := M.part(S, 2)
	_armd(a2, T, Vector3(1.0, 1.3, 1.7), Vector3(2.0, 2.5, 3.3), Vector3(3.9, 2.4, 3.0), Vector3(4.5, 2.1, 1.9), 0.42, STEEL, d2)
	var T2 := T if d2 == Vector3.ZERO else M.sub(T, d2)
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		var o := Vector3(0.3, cos(a) * 0.45, sin(a) * 0.45) * grip
		L.rod(a2, T2, Vector3(4.5, 2.1, 1.9), Vector3(4.6, 2.1, 1.7) + o, 0.07, L.rp(STEEL), 4)
		L.rod(a2, T2, Vector3(4.6, 2.1, 1.7) + o, Vector3(5.0, 2.1, 1.2) + o * 0.3, 0.06, L.rp(STEEL_D), 4)
	if ps == "reload":                                                                                              # the piece in the grab, the pour
		L.bx(a2, T2, 4.7, 5.2, 1.9, 2.3, 1.0, 1.4, L.rp(STEEL_D))
		M.dpoly(pt, T, [Vector3(-0.9, 1.17, 2.0), Vector3(0.1, 1.17, 2.0), Vector3(0.1, 1.13, 2.35), Vector3(-0.9, 1.13, 2.35)], Color8(255, 250, 220), Vector3(0, 1, 0.2))
		_puff(pt, T, Vector3(-1.4, 0.0, 4.05), 0.5 + _rl())


## Artillery Node. Draws on rover suspension (rocker arms that keep six wheels on broken ground) and on revolver
## launchers. A small open frame carries six short mortar tubes in a ring that turns to bring each loaded tube to
## the top, so it fires six rounds in a few seconds and then drives off; a ground plate drops under the cluster
## to take the recoil.
static func artillery_node(S: Array, T: Dictionary) -> void:
	# ANIM12 (rocker-bogie rover; revolver launcher): the six wheels turn and the corner wheels steer opposite ways
	# in a turn, as a rover does; the tube cluster slides back along its own axis on the shot, then the drum
	# indexes 60 degrees to the next loaded tube; at idle the drum ticks and the whip aerial sways.
	var ps := _ps()
	for s: float in [-1.0, 1.0]:
		for f: float in [-1.6, 0.0, 1.6]:
			_wheel(S, T, f, s * 1.05, 0.48, 0.34, 0.3 * _turn() * signf(f) if f != 0.0 else 0.0)
		var rk := M.part(S, 1)
		L.beam(rk, T, Vector3(-1.6, s * 0.85, 0.5), Vector3(-0.6, s * 0.85, 1.1), 0.14, 0.14, L.rp(STEEL_D))        # rocker
		L.beam(rk, T, Vector3(-0.6, s * 0.85, 1.1), Vector3(0.8, s * 0.85, 0.85), 0.14, 0.14, L.rp(STEEL_D))
		L.beam(rk, T, Vector3(0.8, s * 0.85, 0.85), Vector3(0.0, s * 0.85, 0.5), 0.12, 0.12, L.rp(STEEL_D))         # bogie
		L.beam(rk, T, Vector3(0.8, s * 0.85, 0.85), Vector3(1.6, s * 0.85, 0.5), 0.12, 0.12, L.rp(STEEL_D))
	var pt := M.part(S, 1)
	L.bx(pt, T, -1.5, 1.7, -0.7, 0.7, 0.75, 1.2, L.rp(MH), Vector3(0.5, 0.2, 0.1))
	L.bx(pt, T, 1.0, 1.9, -0.5, 0.5, 1.2, 1.5, L.rp(MX), Vector3(0.4, 0.1, 0.1))
	_eyes(pt, T, Vector3(1.85, 0.0, 1.35), 2, Vector3(1, 0, 0.5))
	M.dline(pt, T, Vector3(1.15, -0.4, 1.52), Vector3(1.15, 0.4, 1.52), CYAN, Vector3(0, 0, 1))                              # cyan light lines
	for s: float in [-1.0, 1.0]:
		M.dline(pt, T, Vector3(-1.4, s * 0.72, 1.08), Vector3(1.5, s * 0.72, 1.08), CYAN, Vector3(0, s, 0))
		M.dline(pt, T, Vector3(-1.3, s * 0.6, 1.22), Vector3(0.9, s * 0.6, 1.22), CYAN, Vector3(0, 0, 1))
	var sway := 0.0
	if ps == "idle":
		sway = 0.35 * _scan()
	elif _mov():
		sway = -0.4 - 0.15 * sin(TAU * _ph())
	elif ps == "fire":
		sway = -0.5 * _rec()
	L.rod(pt, T, Vector3(1.2, 0.35, 1.5), Vector3(1.0 + sway, 0.35, 2.6 - absf(sway) * 0.2), 0.025, L.rp(STEEL), 3)
	L.bx(pt, T, -1.3, -0.1, -0.55, 0.55, 0.15, 0.3, L.rp(STEEL_D))                                               # ground plate, lowered
	for s: float in [-1.0, 1.0]:
		_ram(pt, T, Vector3(-0.7, s * 0.45, 0.8), Vector3(-0.7, s * 0.45, 0.3), 0.06)
	var tu := M.part(S, 2)
	var TT := M.sub(T, Vector3(-0.7, 0.0, 1.45), 0.0, 1.05)
	var drum := 0.0
	if ps == "reload":
		drum = TAU / 6.0 * _rl()
	elif ps == "idle":
		drum = 0.15 * _scan()
	if ps == "fire":
		TT = M.sub(TT, Vector3(-0.35 * _rec(), 0.0, 0.0))
		if _pi() == 0:
			CM._fdisc(tu, TT, Vector3(1.95, sin(0.0) * 0.4, cos(0.0) * 0.4), 0.42, HOT, 8)                        # top tube fires
			CM._fdisc(tu, TT, Vector3(2.0, 0.0, 0.4), 0.2, Color8(255, 250, 220), 8)
		else:
			_puff(tu, TT, Vector3(1.9, 0.0, 0.4), 0.2 + 0.12 * _pi())
	if drum != 0.0:
		TT = M.sub(TT, Vector3.ZERO, 0.0, 0.0, drum)
	L.cylf(tu, TT, -0.3, 0.1, 0.62, 0.0, L.rp(MD), 12)                                                           # breech drum
	for i in 6:
		var a := TAU * i / 6.0
		L.cylf(tu, TT, 0.1, 1.7, 0.17, sin(a) * 0.4, L.rp(MP), 7, {}, -1.0, cos(a) * 0.4)
		L.cylf(tu, TT, 1.7, 1.8, 0.21, sin(a) * 0.4, L.rp(MD), 7, {}, -1.0, cos(a) * 0.4)
	L.cylf(tu, TT, 0.1, 1.3, 0.14, 0.0, L.rp(STEEL_D), 6)                                                        # spindle
	L.cylf(tu, TT, 0.9, 1.0, 0.64, 0.0, L.rp(STEEL_D), 12)                                                       # clamp ring
	if HD:   # dark bores at the tube mouths (the fired tube stays empty until the drum indexes) and clamp bolts
		for i in 6:
			var a := TAU * i / 6.0
			M.dpx(tu, TT, Vector3(1.81, cos(a) * 0.4, sin(a) * 0.4), Color8(14, 14, 16), Vector3(1, 0, 0))
			M.dpx(tu, TT, Vector3(1.01, cos(a + 0.5) * 0.6, sin(a + 0.5) * 0.6), STEEL.lightened(0.2), Vector3(1, 0, 0))
	for s: float in [-1.0, 1.0]:
		L.bx(tu, T, -1.0, -0.4, s * 0.62, s * 0.78, 1.0, 1.75, L.rp(MX), Vector3(0.1, 0.0, 0.0))                    # trunnions


## EW Node. Draws on truck-mounted radar jammers: a turning head with a large dish on each side and a third on
## top, each pointed on its own, carried on a four-wheel chassis that braces on four outrigger jacks. A lattice
## mast with a ring array stands behind the head for listening.
static func ew_node(S: Array, T: Dictionary) -> void:
	# ANIM12 (truck-mounted jammer): the outrigger jacks pull up off the ground and the front wheels steer when it
	# drives; standing, the head slews to sweep its side dishes across the sky while the top dish nods.
	var ps := _ps()
	for f: float in [-1.4, 1.4]:
		for s: float in [-1.0, 1.0]:
			_wheel(S, T, f, s * 0.95, 0.55, 0.4, 0.32 * _turn() if f > 0.0 else 0.0)
	var pt := M.part(S, 1)
	L.bx(pt, T, -2.1, 2.1, -0.8, 0.8, 0.6, 1.35, L.rp(MH), Vector3(0.6, 0.2, 0.15))
	L.bx(pt, T, 1.1, 2.0, -0.6, 0.6, 1.35, 1.65, L.rp(MX), Vector3(0.4, 0.1, 0.1))
	_eyes(pt, T, Vector3(1.95, 0.0, 1.5), 2, Vector3(1, 0, 0.5))
	var jack := 0.45 if _mov() else 0.0                                                                         # jacks up to drive
	for sf: float in [-1.0, 1.0]:
		for s: float in [-1.0, 1.0]:
			var reach := 1.6 if jack == 0.0 else 1.2
			L.beam(pt, T, Vector3(sf * 0.55, s * 0.8, 0.9), Vector3(sf * 0.55, s * reach, 0.8), 0.14, 0.14, L.rp(STEEL_D))   # outriggers
			_ram(pt, T, Vector3(sf * 0.55, s * reach, 0.85), Vector3(sf * 0.55, s * reach, 0.12 + jack), 0.07)
			L.cylz(pt, T, sf * 0.55, s * reach, 0.0 + jack, 0.1 + jack, 0.22, L.rp(STEEL_D), 8)
	L.bx(pt, T, -2.0, -1.2, -0.65, 0.65, 1.35, 2.0, L.rp(MX))                                                    # generator
	_vents(pt, T, -1.9, -1.3, -0.5, 0.5, 2.01, 4)
	M.dpoly(pt, T, [Vector3(-1.9, 0.66, 1.5), Vector3(-1.3, 0.66, 1.5), Vector3(-1.3, 0.66, 1.85), Vector3(-1.9, 0.66, 1.85)], CYAN, Vector3(0, 1, 0))
	# lattice mast with a ring array
	for k: float in [-0.12, 0.12]:
		L.rod(pt, T, Vector3(-1.6 + k, k, 2.0), Vector3(-1.6 + k * 0.4, k * 0.4, 5.2), 0.03, L.rp(STEEL), 3)
		L.rod(pt, T, Vector3(-1.6 + k, -k, 2.0), Vector3(-1.6 + k * 0.4, -k * 0.4, 5.2), 0.03, L.rp(STEEL), 3)
		if _mov():                                                                                                  # ANIM12: keep the thin mast legs drawn while the body bobs
			for q: float in [k, -k]:
				M.dline(pt, T, Vector3(-1.6 + k, q, 2.0), Vector3(-1.6 + k * 0.4, q * 0.4, 5.2), STEEL, Vector3.ZERO)
	for i in 8:
		var a := TAU * i / 8.0
		var p := Vector3(-1.6 + cos(a) * 0.5, sin(a) * 0.5, 4.9)
		L.rod(pt, T, Vector3(-1.6, 0.0, 4.9), p, 0.015, L.rp(STEEL_D), 3)
		L.rod(pt, T, p + Vector3(0, 0, -0.25), p + Vector3(0, 0, 0.3), 0.025, L.rp(MP), 3)
	M.dpx(pt, T, Vector3(-1.6, 0.0, 5.25), EYE if ps != "idle" or _pi() != 1 else HOT, Vector3(0, 0, 1))
	var slew := 0.6 * _scan() + (-0.35 * _turn())
	var nod := 0.0
	if ps == "idle":
		nod = 0.3 * _scan()
	elif _mov():
		nod = -0.5 + 0.1 * sin(TAU * _ph())                                                                       # top dish stowed flat
	if slew != 0.0:
		T = _about(T, Vector3(0.1, 0.0, 1.5), slew)
	# the jammer head
	var hd := M.part(S, 2)
	L.cylz(hd, T, 0.1, 0.0, 1.35, 1.7, 0.6, L.rp(MD), 10)
	L.bx(hd, T, -0.45, 0.65, -0.5, 0.5, 1.7, 2.7, L.rp(MP), Vector3(0.15, 0.1, 0.1))
	M.dline(hd, T, Vector3(0.66, -0.3, 2.2), Vector3(0.66, 0.3, 2.2), CYAN, Vector3(1, 0, 0))
	for s: float in [-1.0, 1.0]:
		L.beam(hd, T, Vector3(0.1, s * 0.5, 2.2), Vector3(0.3, s * 1.0, 2.3), 0.16, 0.16, L.rp(STEEL_D))
		CM._fdisc(hd, T, Vector3(0.42, s * 1.45, 2.35), 0.72, MX, 12)
		CM._fdisc(hd, T, Vector3(0.44, s * 1.45, 2.35), 0.5, MP, 12)
		L.rod(hd, T, Vector3(0.44, s * 1.45, 2.35), Vector3(0.85, s * 1.45, 2.35), 0.03, L.rp(STEEL), 3)
		M.dpx(hd, T, Vector3(0.87, s * 1.45, 2.35), CYAN, Vector3(1, 0, 0))
	L.rod(hd, T, Vector3(0.0, 0.0, 2.7), Vector3(0.1, 0.0, 3.2), 0.08, L.rp(STEEL_D), 5)
	var TD := M.sub(T, Vector3(0.15, 0.0, 3.55), 0.0, 0.45 + nod)
	CM._fdisc(hd, TD, Vector3(0.0, 0.0, 0.0), 0.62, MX, 12)
	CM._fdisc(hd, TD, Vector3(0.02, 0.0, 0.0), 0.42, MP, 12)
	L.rod(hd, TD, Vector3(0.0, 0.0, 0.0), Vector3(0.4, 0.0, 0.0), 0.03, L.rp(STEEL), 3)
	M.dpx(hd, TD, Vector3(0.42, 0.0, 0.0), CYAN, Vector3(1, 0, 0))


## Cargo Hauler. Draws on the cabless quarry trucks now on trial: with no driver there is no cab, so the whole
## length is load. A wedge sensor module at the nose, a deep ribbed tub that tips on two rams, four big wheels
## that all steer, and a folding loader arm with a clam bucket so it fills itself. No weapon.
static func hauler(S: Array, T: Dictionary) -> void:
	# ANIM12 (cabless quarry truck, all-wheel steer): wheels turn, front and rear axles steer opposite ways in a turn,
	# the load settles in the tub over bumps; the loader arm folds tight to drive and swings its clam at idle.
	var ps := _ps()
	for f: float in [-1.35, 1.35]:
		for s: float in [-1.0, 1.0]:
			_wheel(S, T, f, s * 0.95, 0.62, 0.45, 0.3 * _turn() * signf(f))
	var pt := M.part(S, 1)
	L.bx(pt, T, -2.1, 2.1, -0.6, 0.6, 0.55, 1.0, L.rp(MD))
	L.bx(pt, T, 1.5, 2.5, -0.85, 0.85, 0.7, 1.45, L.rp(MX), Vector3(0.6, 0.15, 0.2))                             # sensor wedge
	M.dline(pt, T, Vector3(2.38, -0.6, 1.1), Vector3(2.38, 0.6, 1.1), EYE, Vector3(1, 0, 0.3))
	M.dline(pt, T, Vector3(2.45, -0.7, 0.85), Vector3(2.45, 0.7, 0.85), DARK, Vector3(1, 0, 0))
	M.dline(pt, T, Vector3(1.85, -0.7, 1.47), Vector3(1.85, 0.7, 1.47), CYAN, Vector3(0, 0, 1))                              # cyan light lines
	for s: float in [-1.0, 1.0]:
		M.dline(pt, T, Vector3(1.6, s * 0.87, 1.2), Vector3(2.3, s * 0.87, 1.2), CYAN, Vector3(0, s, 0))
	for s: float in [-1.0, 1.0]:
		M.dpx(pt, T, Vector3(2.46, s * 0.72, 0.95), HOT, Vector3(1, 0, 0))                                          # lamps
		_ram(pt, T, Vector3(-0.2, s * 0.45, 0.95), Vector3(0.9, s * 0.45, 1.5), 0.08)                               # tipping rams
	var tub := M.part(S, 2)
	L.bx(tub, T, -2.3, 1.4, -1.0, 1.0, 1.0, 2.0, L.rp(STEEL_D), Vector3(-0.15, -0.18, -0.1))                     # tub, flared
	L.bx(tub, T, -2.1, 1.2, -0.85, 0.85, 1.75, 2.08, L.rp(OCHRE), Vector3(0.4, 0.35, 0.25))                      # load
	for i in 3:
		M.dpx(tub, T, Vector3(-1.4 + i * 0.9, -0.2 + i * 0.2, 2.1), AMBER, Vector3(0, 0, 1))
	for s: float in [-1.0, 1.0]:
		for i in 5:
			L.beam(tub, T, Vector3(-2.0 + i * 0.75, s * 1.02, 1.05), Vector3(-2.0 + i * 0.75, s * 1.14, 1.98), 0.08, 0.06, L.rp(MP))   # ribs
	L.bx(tub, T, 1.3, 1.6, -1.05, 1.05, 1.9, 2.35, L.rp(MP), Vector3(-0.1, 0.0, 0.0))                            # spill guard
	M.dline(tub, T, Vector3(1.45, -0.95, 2.37), Vector3(1.45, 0.95, 2.37), CYAN, Vector3(0, 0, 1))
	var d := Vector3.ZERO
	var clam := 0.0
	if ps == "idle":
		d = Vector3(-0.25 * absf(_scan()), 0.12 * _scan(), 0.14 * absf(_scan()))
		clam = 0.3 * _scan()
	elif _mov():
		d = Vector3(-0.6, 0.15, 0.6 + 0.08 * sin(TAU * _ph()))
		for i in 2:                                                                                                 # load shifting in the tub
			M.dpx(tub, T, Vector3(-1.0 + i * 1.1 + 0.25 * sin(TAU * (_ph() + i * 0.3)), 0.3 - i * 0.5, 2.11), AMBER if i == 0 else STEEL, Vector3(0, 0, 1))
	var arm := M.part(S, 3)
	_armd(arm, T, Vector3(1.9, -0.6, 1.5), Vector3(2.2, -0.9, 2.6), Vector3(3.3, -0.9, 2.2), Vector3(3.5, -0.9, 1.3), 0.2, STEEL, d)
	var TC := T if d == Vector3.ZERO else M.sub(T, d)
	for s: float in [-1.0, 1.0]:
		var TS := TC if clam == 0.0 else _about(TC, Vector3(3.5, -0.9, 1.3), 0.0, s * clam)
		M.prism(arm, TS, [Vector3(3.5 + s * 0.05, -1.2, 1.3), Vector3(3.5 + s * 0.45, -1.2, 0.95), Vector3(3.5 + s * 0.1, -1.2, 0.6)], Vector3(0, 0.6, 0), L.rp(STEEL_D))


# ------------------------------------------------------------------ walkers
## Vault Spider. Draws on jumping robots, which store energy in a spring linkage and release it in one kick, and on
## jumping spiders. The hind pair of legs are the jump legs: twice the size of the others, folded tight, each with
## a coil pack. The front two pairs only walk and land. Low two-part body, eye cluster, twin guns under the chin.
static func vault_spider(S: Array, T: Dictionary) -> void:
	# ANIM12 (jumping spider + insect gait): the four walking legs step in alternating diagonal pairs, each foot
	# planted while the body passes over it; the big jump legs shuffle behind and squat as the coil packs charge.
	# The twin chin guns recoil along their barrels with the body rocking back; the reload cycles the breech blocks.
	var ps := _ps()
	var wp := _walk_ph()
	var bob := 0.0
	var by := 0.0
	var bp := 0.0
	var br := 0.0
	var squat := 0.0
	match ps:
		"idle":
			bob = 0.05 * _scan()
			br = 0.04 * _scan()
		"move", "turnstep":
			# MOTION12 (insect tripod gait): three feet always down (front and back on one side, middle on the
			# other); the light body sinks onto each tripod as it lands and rolls off the side that lifts.
			var lo := load12("vault_spider", wp)
			bob = -lo.x
			br = lo.y
			bp = lo.z
			if ps == "turnstep":
				by = 0.04 * _turn() * sin(TAU * wp)
		"turn":
			by = 0.15 * _turn()
			br = 0.05 * _turn()
		"fire":
			bp = 0.08 * _rec()
			bob = [-0.02, -0.05, 0.01, 0.0][clampi(_pi(), 0, 3)]                                           # the walking legs take the shot
		"reload":
			squat = 0.25 * (1.0 - absf(_rl() - 0.5))
			bob = -squat
	var TB := T if ps == "" else M.sub(_about(T, Vector3(0.2, 0.0, 1.4), by, bp, br), Vector3(0.0, 0.0, bob))
	for s: float in [-1.0, 1.0]:
		var hl := M.part(S, 1)                                                                                      # jump legs
		var g := foot12("vault_spider", leg12("vault_spider", 0, int(s)), wp) if wp >= 0.0 else Vector2.ZERO
		var hip := Vector3(-0.9, s * 0.7, 1.5 + bob + s * 0.7 * br - 0.9 * bp)
		var knee := Vector3(-2.3, s * 1.5, 3.4 - squat * 1.5) + Vector3(g.x * 0.5, 0, g.y * 0.5)
		var hock := Vector3(-1.2, s * 1.9, 1.3 - squat) + Vector3(g.x * 0.6, 0, g.y * 0.7)
		var foot := Vector3(-2.6, s * 2.2, 0.0) + _fo12(g, Vector3(-2.6, s * 2.2, 0.0))
		if ps != "":   # femur swings about the hip with the stride; tibia (2.40 m) and tarsus (1.93 m) solved to the foot
			knee = hip + (Vector3(-2.3, s * 1.5, 3.4 - squat * 1.5) - Vector3(-0.9, s * 0.7, 1.5)).rotated(Vector3(0, 1, 0), 0.22 * g.x)
			hock = _ik12(knee, foot + Vector3(0, 0, 0.1), 2.404, 1.934, Vector3(1.25, s * 0.05, -0.45))
		L.beam(hl, T, hip, knee, 0.5, 0.5, L.rp(MH))
		L.beam(hl, T, hip.lerp(knee, 0.2) + Vector3(0, s * 0.25, 0), hip.lerp(knee, 0.85) + Vector3(0, s * 0.25, 0), 0.3, 0.6, L.rp(MP))
		L.cylr(hl, T, knee.x, knee.z, knee.y - 0.3, knee.y + 0.3, 0.36, L.rp(MD), 8)
		L.beam(hl, T, knee, hock, 0.3, 0.3, L.rp(MX))
		for i in 5:                                                                                                 # coil pack
			M.dline(hl, T, knee.lerp(hock, 0.2 + i * 0.12) + Vector3(0, s * 0.17, 0.1), knee.lerp(hock, 0.2 + i * 0.12) + Vector3(0, s * 0.17, -0.1),
				HOT if squat > 0.0 and i <= int(_rl() * 5.0) else CYAN, Vector3(0, s, 0))
		L.beam(hl, T, hock, foot + Vector3(0, 0, 0.1), 0.2, 0.2, L.rp(MD))
		L.bx(hl, T, foot.x - 0.4, foot.x + 0.3, foot.y - 0.22, foot.y + 0.22, 0.0 + foot.z, 0.16 + foot.z, L.rp(STEEL_D))
		if HD:   # the spring linkage: a chrome tension rod from the hip to the hock, a hose to the coil pack, claw tips
			M.dline(hl, T, hip + Vector3(0, s * 0.3, 0.2), hock + Vector3(0, s * 0.2, 0.15), HD_CHROME)
			M.dline(hl, T, hip + Vector3(0, s * 0.3, 0.35), knee.lerp(hock, 0.2) + Vector3(0, s * 0.22, 0.2), HD_HOSE)
			for k: float in [-0.15, 0.15]:
				M.dpx(hl, T, Vector3(foot.x + 0.32, foot.y + k, 0.05 + foot.z), STEEL.lightened(0.25), Vector3(1, 0, 0))
		for f: float in [0.5, 1.4]:                                                                                 # walking legs
			var wl := M.part(S, 1)
			var g2 := foot12("vault_spider", leg12("vault_spider", 2 if f > 1.0 else 1, int(s)), wp) if wp >= 0.0 else Vector2.ZERO
			if ps == "turn":
				g2 = Vector2(0.35 * _turn() * s * (1.0 if f > 1.0 else -1.0), 0.0)
			var h2 := Vector3(f, s * 0.55, 1.4 + bob + s * 0.55 * br + (f - 0.2) * bp)
			var k2 := Vector3(f + 0.5, s * 1.4, 2.1 + bob) + Vector3(g2.x * 0.5, 0, g2.y * 0.8)
			var f2 := Vector3(f + 0.9, s * 1.9, 0.0) + _fo12(g2, Vector3(f + 0.9, s * 1.9, 0.0))
			if ps != "":   # two-bone leg: femur 1.21 m, tibia 2.20 m, knee high and out like a spider's
				k2 = _ik12(h2, f2, 1.209, 2.195, Vector3(-0.15, s * 0.3, 1.45))
			L.beam(wl, T, h2, k2, 0.2, 0.2, L.rp(MH))
			L.beam(wl, T, k2, f2, 0.13, 0.13, L.rp(MD))
			L.cylr(wl, T, k2.x, k2.z, k2.y - 0.13, k2.y + 0.13, 0.16, L.rp(MP), 6)
			if HD:   # knee actuator along the upper leg
				M.dline(wl, T, h2 + Vector3(0, 0, 0.14), k2 + Vector3(-0.05, 0, 0.12), HD_HOSE)
	T = TB
	var pt := M.part(S, 2)
	M.loft(pt, T, [[-1.9, V._ell(0.3, 1.5, 0.3, 8)], [-1.2, V._ell(0.75, 1.65, 0.6, 8)], [-0.4, V._ell(0.6, 1.55, 0.45, 8)]], L.rp(MX))      # abdomen
	M.loft(pt, T, [[-0.5, V._ell(0.55, 1.5, 0.4, 8)], [0.6, V._ell(0.8, 1.5, 0.5, 8)], [1.7, V._ell(0.6, 1.4, 0.38, 8)], [2.2, V._ell(0.3, 1.3, 0.22, 8)]], L.rp(MH))
	_vents(pt, T, -1.5, -0.8, -0.4, 0.4, 2.24, 4, CYAN)
	_eyes(pt, T, Vector3(2.15, 0.0, 1.5), 4, Vector3(0.6, 0, 1), 0.16)
	_eyes(pt, T, Vector3(2.3, 0.0, 1.32), 2, Vector3(1, 0, 0), 0.3)
	L.bx(pt, T, 0.0, 1.2, -0.5, 0.5, 1.85, 2.02, L.rp(MP), Vector3(0.2, 0.1, 0.05))
	for s: float in [-1.0, 1.0]:
		var rc := 0.35 * _rec() if s > 0.0 else 0.35 * maxf(0.0, _rec() - 0.3)                                  # guns fire in turn
		var bk := 0.0                                                                                               # breech blocks cycle
		if ps == "reload":
			bk = -0.3 * (1.0 - _rl() * 0.5) if s > 0.0 else -0.3 * _rl() * 0.5
		L.cylf(pt, T, 1.6 - rc, 3.0 - rc, 0.07, 1.05, L.rp(DARK), 5, {}, -1.0, s * 0.25)
		L.bx(pt, T, 1.3 + bk, 1.9 + bk, s * 0.25 - 0.13, s * 0.25 + 0.13, 0.92, 1.18, L.rp(MD))
		if ps == "fire" and _pi() == (0 if s > 0.0 else 1):
			CM._fdisc(pt, T, Vector3(3.1 - rc, s * 0.25, 1.05), 0.3, HOT, 8)
			M.dpx(pt, T, Vector3(3.3 - rc, s * 0.25, 1.05), Color8(255, 250, 220), Vector3.ZERO)


## Mega Siege Walker. Draws on heavy cranes (outrigger legs spread wide, load hung low between them) and on crabs.
## The hull hangs below the level of the knees, so it stands steady when the gun fires. Each leg has an armoured
## thigh, a ram, and a three-claw foot that grips the ground. Twin long guns on a turning mount, a rack of
## missiles behind them, radiators down the spine.
static func mega_walker(S: Array, T: Dictionary) -> void:
	# ANIM12 (crane outriggers walked one at a time; quadruped lateral-sequence walk: left hind, left fore, right
	# hind, right fore): only one leg is ever off the ground, so the low hull stays steady; each claw foot lifts,
	# swings and plants. The twin guns run back along their axes on the shot and the hull dips on its legs; the
	# bustle autoloader slides out and throws the spent case; at idle the turret traverses.
	var ps := _ps()
	var wp := _walk_ph()
	var bob := 0.0
	var by := 0.0
	var tyaw := 0.0
	var ld := 0.0
	var pitch := 0.0
	var roll := 0.0
	var gp := 0.0                                                                                              # guns lag the hull
	match ps:
		"idle":
			tyaw = 0.14 * _scan()
			bob = 0.06 * _scan()
		"move", "turnstep":
			# MOTION12: a 900-tonne machine walks slowly, one leg at a time; the hull settles onto each foot as it
			# takes the weight, rolls off the lifted leg and dips its nose on a fore-foot plant (load12).
			var lo := load12("mega_walker", wp)
			var lp := load12("mega_walker", wp - 1.0 / NGAIT12)
			bob = -lo.x
			roll = lo.y
			pitch = lo.z
			gp = 0.6 * (lp.z - lo.z) + 0.25 * (lo.x - lp.x)
			if ps == "turnstep":
				by = 0.03 * _turn() * sin(TAU * wp)
		"turn":
			by = 0.1 * _turn()
			tyaw = -0.1 * _turn()
		"fire":
			bob = -0.22 * _rec()                                                                               # the knees take the shot
			pitch = [0.0, 0.025, -0.004, 0.0][clampi(_pi(), 0, 3)]
		"reload":
			ld = [1.0, 0.5][clampi(_pi(), 0, 1)]
			bob = -0.14 * ld                                                                                   # hull settles as the loader runs
	for sf: float in [-1.0, 1.0]:
		for s: float in [-1.0, 1.0]:
			var lg := M.part(S, 1)
			var g := foot12("mega_walker", leg12("mega_walker", int(sf), int(s)), wp) if wp >= 0.0 else Vector2.ZERO
			var hip := Vector3(sf * 2.6, s * 2.0, 3.6 + bob + s * 2.0 * roll + sf * 2.6 * pitch)
			var knee := Vector3(sf * 4.4, s * 3.9, 6.2 + bob) + Vector3(g.x * 0.5, 0.0, g.y * 0.6)
			var ank := Vector3(sf * 5.3, s * 4.6, 1.2) + _fo12(Vector2(g.x, 0.0), Vector3(sf * 5.3, s * 4.6, 1.2))
			var lift := g.y
			if ps != "":   # two-bone leg: thigh 3.69 m, shin 5.13 m, the knee bent up and out as built
				knee = _ik12(hip, ank + Vector3(0, 0, lift), 3.689, 5.128, Vector3(sf * 0.45, s * 0.6, 3.8))
			L.cylr(lg, T, hip.x, hip.z, hip.y - 0.7, hip.y + 0.7, 0.85, L.rp(MD), 10)
			L.beam(lg, T, hip, knee, 1.25, 1.25, L.rp(MH))
			L.beam(lg, T, hip.lerp(knee, 0.1) + Vector3(0, s * 0.5, 0.5), hip.lerp(knee, 0.95) + Vector3(0, s * 0.5, 0.5), 0.5, 1.5, L.rp(MP))   # thigh armour
			_seam(lg, T, hip.lerp(knee, 0.5) + Vector3(0, s * 0.77, 0.2), hip.lerp(knee, 0.5) + Vector3(0, s * 0.77, 1.1), s)
			L.cylr(lg, T, knee.x, knee.z, knee.y - 0.75, knee.y + 0.75, 0.8, L.rp(MX), 10)
			M.dpx(lg, T, Vector3(knee.x, knee.y + s * 0.77, knee.z), CYAN, Vector3(0, s, 0))
			var ank2 := ank + Vector3(0, 0, lift)
			L.beam(lg, T, knee, ank2, 0.9, 0.9, L.rp(MD))
			L.beam(lg, T, knee.lerp(ank2, 0.15) + Vector3(sf * 0.4, 0, 0), knee.lerp(ank2, 0.7) + Vector3(sf * 0.4, 0, 0), 0.4, 0.8, L.rp(MX))     # shin plate
			_ram(lg, T, hip.lerp(knee, 0.4) + Vector3(0, 0, -0.7), knee.lerp(ank2, 0.35) + Vector3(-sf * 0.3, 0, 0), 0.18)
			if HD:   # hydraulic supply run over the thigh armour to the knee drum, and the shin plate's bolted edge
				M.dline(lg, T, hip + Vector3(0, s * 0.3, 1.0), hip.lerp(knee, 0.55) + Vector3(0, s * 0.35, 1.15), HD_HOSE)
				M.dline(lg, T, hip.lerp(knee, 0.55) + Vector3(0, s * 0.35, 1.15), knee + Vector3(0, s * 0.2, 0.85), HD_HOSE)
				for i in 4:
					M.dpx(lg, T, knee.lerp(ank2, 0.2 + i * 0.15) + Vector3(sf * 0.62, 0, 0), STEEL.lightened(0.2), Vector3(sf, 0, 0))
			L.cylz(lg, T, ank.x, ank.y, 0.5 + lift, 1.4 + lift, 0.65, L.rp(STEEL_D), 8)                               # ankle
			L.cylz(lg, T, ank.x, ank.y, 0.0 + lift, 0.5 + lift, 1.0, L.rp(MD), 8)
			for i in 3:                                                                                               # claws (curl while lifted)
				var a := atan2(s, sf) + (i - 1) * 0.9
				L.beam(lg, T, Vector3(ank.x + cos(a) * 0.8, ank.y + sin(a) * 0.8, 0.45 + lift), Vector3(ank.x + cos(a) * (1.9 - lift * 0.5), ank.y + sin(a) * (1.9 - lift * 0.5), 0.0 + lift * 0.6), 0.4, 0.3, L.rp(STEEL_D))
	if ps != "":
		T = M.sub(_about(T, Vector3(0.0, 0.0, 3.6), by, pitch, roll), Vector3(0.0, 0.0, bob))
	var pt := M.part(S, 2)
	M.loft(pt, T, [[-4.4, V._ell(1.2, 3.6, 0.8, 8)], [-2.5, V._ell(2.2, 3.5, 1.3, 8)], [1.5, V._ell(2.3, 3.5, 1.35, 8)], [3.6, V._ell(1.6, 3.3, 1.0, 8)], [4.8, V._ell(0.7, 3.0, 0.5, 8)]], L.rp(MH))
	L.bx(pt, T, -3.0, 2.0, -1.6, 1.6, 4.6, 5.0, L.rp(MX), Vector3(0.6, 0.4, 0.1))                                # deck
	for s: float in [-1.0, 1.0]:
		M.dpoly(pt, T, [Vector3(-2.2, s * 2.25, 3.3), Vector3(1.6, s * 2.3, 3.3), Vector3(1.4, s * 2.2, 3.9), Vector3(-2.0, s * 2.15, 3.9)], CYAN, Vector3(0, s, 0.2))
		for i in 4:
			_seam(pt, T, Vector3(-2.0 + i * 1.2, s * 2.3, 2.9), Vector3(-2.0 + i * 1.2, s * 2.3, 4.2), s)
	_eyes(pt, T, Vector3(4.75, 0.0, 3.1), 5, Vector3(1, 0, 0), 0.22)
	L.bx(pt, T, 4.0, 4.9, -0.5, 0.5, 2.2, 2.6, L.rp(MD))                                                         # chin turret
	L.cylf(pt, T, 4.9, 5.9, 0.08, 2.4, L.rp(DARK), 5)
	for i in 5:                                                                                                   # spine radiators
		L.bx(pt, T, -4.2 + i * 0.35, -4.05 + i * 0.35, -0.9, 0.9, 4.3, 5.2, L.rp(STEEL_D))
		M.dline(pt, T, Vector3(-4.12 + i * 0.35, -0.85, 5.22), Vector3(-4.12 + i * 0.35, 0.85, 5.22), AMBER, Vector3(0, 0, 1))
	var tu := M.part(S, 3)
	if tyaw != 0.0:
		T = _about(T, Vector3(-0.3, 0.0, 5.15), tyaw)
	L.cylz(tu, T, -0.3, 0.0, 5.0, 5.3, 1.6, L.rp(MD), 12)
	L.bx(tu, T, -2.0, 1.4, -1.45, 1.45, 5.3, 6.5, L.rp(MP), Vector3(0.8, 0.35, 0.3))
	var bs := -0.8 * sin(PI * ld) - 0.5 * ld                                                                     # bustle loader slides out
	L.bx(tu, T, -2.6 + bs, -1.8 + bs, -1.1, 1.1, 5.5, 6.3, L.rp(MX))                                             # bustle
	if ld > 0.0:
		L.cylf(tu, T, -2.6 + bs - 0.2 - 1.2 * (1.0 - ld), -2.0 + bs - 1.2 * (1.0 - ld), 0.22, 5.4 - 1.4 * (1.0 - ld), L.rp(OCHRE), 6)   # spent case thrown
	var TG := T if gp == 0.0 else _about(T, Vector3(1.2, 0.0, 5.9), 0.0, gp)                                     # MOTION12: long barrels lag the hull
	for s: float in [-1.0, 1.0]:
		var rc := (1.0 if s > 0.0 else 0.6) * maxf(0.0, _rec())                                            # long barrels: overshoot shown by the hull, not past the cell
		L.cylf(tu, TG, 1.2, 3.6, 0.42, 5.9, L.rp(MX), 10, {}, -1.0, s * 0.6)
		L.cylf(tu, TG, 3.6 - rc, 9.2 - rc, 0.26, 5.9, L.rp(DARK), 8, {}, -1.0, s * 0.6)
		L.cylf(tu, TG, 5.6 - rc, 6.2 - rc, 0.34, 5.9, L.rp(STEEL_D), 8, {}, -1.0, s * 0.6)
		L.cylf(tu, TG, 9.2 - rc, 10.0 - rc, 0.4, 5.9, L.rp(MD), 8, {}, -1.0, s * 0.6)
		if ps == "fire" and _pi() == 0:
			CM._fdisc(tu, TG, Vector3(10.1 - rc, s * 0.6, 5.9), 0.7, HOT, 10)
			CM._fdisc(tu, TG, Vector3(10.2 - rc, s * 0.6, 5.9), 0.35, Color8(255, 250, 220), 10)
		elif ps == "fire" and _pi() <= 2:
			_puff(tu, TG, Vector3(10.0 - rc, s * 0.6, 5.9), 1.0)
	L.bx(tu, T, 0.6, 1.5, -1.0, 1.0, 5.45, 6.35, L.rp(MD), Vector3(0.2, 0.0, 0.1))                               # mantlet
	var TM := M.sub(T, Vector3(-1.2, 0.0, 6.9), 0.0, 0.35)
	L.bx(tu, TM, -0.9, 0.9, -1.2, 1.2, -0.3, 0.3, L.rp(MX))                                                      # missile rack
	for i in 4:
		for j in 2:
			CM._fdisc(tu, TM, Vector3(0.91, -0.9 + i * 0.6, -0.14 + j * 0.28), 0.12, OCHRE, 6)
	var aw := Vector3(-gp * 4.0 - 0.25 * _rec(), roll * 6.0, 0.0) if ps != "" else Vector3.ZERO                  # aerial whips behind the hull
	L.rod(tu, T, Vector3(-2.2, 1.0, 6.3), Vector3(-2.2, 1.0, 8.0) + aw, 0.05, L.rp(STEEL), 4)
	CM._fdisc(tu, T, Vector3(-2.1, -0.9, 6.9), 0.45, MX, 10)


## Repair Bot. Draws on the dog-sized inspection robots that walk factory floors with an arm on their back. Four
## legs with the knees bent back, a flat body, one working arm at the front shoulder with a welding head, a tool
## and parts pack behind it, and a beacon so other machines steer round it.
static func repair_bot(S: Array, T: Dictionary) -> void:
	# ANIM12 (inspection robot dog, trot): diagonal leg pairs step together, the knees fold as each foot swings,
	# the body bobs twice a cycle; at idle the arm moves its welding head over a seam and the beacon blinks.
	var ps := _ps()
	var wp := _walk_ph()
	var bob := 0.0
	var pitch := 0.0
	var roll := 0.0
	var yaw := 0.25 * _turn()
	match ps:
		"idle":
			bob = 0.03 * _scan()
		"move", "turnstep":
			# MOTION12 (robot dog walk, lateral sequence, three feet down): a light machine, so quicker and with more
			# roll and pitch than the big walkers for its size.
			var lo := load12("repair_bot", wp)
			bob = -lo.x
			roll = lo.y
			pitch = lo.z
			if ps == "turnstep":
				yaw = 0.06 * _turn() * sin(TAU * wp)
	for sf: float in [-1.0, 1.0]:
		for s: float in [-1.0, 1.0]:
			var lg := M.part(S, 1)
			var g := foot12("repair_bot", leg12("repair_bot", int(sf), int(s)), wp) if wp >= 0.0 else Vector2.ZERO
			if ps == "turn":
				g = Vector2(0.14 * _turn() * s * sf, 0.0)
			var hip := Vector3(sf * 0.45, s * 0.28, 0.75 + bob + s * 0.28 * roll + sf * 0.45 * pitch)
			var knee := Vector3(sf * 0.45 - 0.22 + g.x * 0.5, s * 0.32, 0.4 + g.y + bob * 0.5)
			var foot := Vector3(sf * 0.45 + 0.05, s * 0.32, 0.0) + _fo12(g, Vector3(sf * 0.45 + 0.05, s * 0.32, 0.0))
			if ps != "":   # two-bone leg (thigh 0.42 m, shin 0.48 m), knees bent back as on the real robot dogs
				knee = _ik12(hip, foot, 0.415, 0.483, Vector3(-1.0, 0.0, 0.25))
			L.cylr(lg, T, hip.x, hip.z, hip.y - 0.07, hip.y + 0.07, 0.11, L.rp(MD), 6)
			L.beam(lg, T, hip, knee, 0.11, 0.11, L.rp(OCHRE))
			L.beam(lg, T, knee, foot, 0.07, 0.07, L.rp(DARK))
			L.cylz(lg, T, foot.x, foot.y, foot.z, 0.06 + foot.z, 0.07, L.rp(DARK), 5)
	if ps != "":
		T = M.sub(_about(T, Vector3(0.0, 0.0, 0.75), yaw, pitch, roll + (0.06 * _turn() if ps == "turn" else 0.0)), Vector3(0.0, 0.0, bob))
	var pt := M.part(S, 2)
	L.bx(pt, T, -0.6, 0.6, -0.22, 0.22, 0.65, 0.9, L.rp(OCHRE), Vector3(0.08, 0.04, 0.04))
	L.bx(pt, T, 0.55, 0.72, -0.18, 0.18, 0.62, 0.86, L.rp(DARK))                                                 # sensor face
	_eyes(pt, T, Vector3(0.73, 0.0, 0.76), 2, Vector3(1, 0, 0), 0.16)
	for s: float in [-1.0, 1.0]:                                                                                  # cyan light lines
		M.dline(pt, T, Vector3(-0.5, s * 0.235, 0.8), Vector3(0.5, s * 0.235, 0.8), CYAN, Vector3(0, s, 0))
		M.dline(pt, T, Vector3(0.0, s * 0.16, 0.92), Vector3(0.5, s * 0.16, 0.92), CYAN, Vector3(0, 0, 1))
	L.bx(pt, T, -0.55, -0.05, -0.24, 0.24, 0.9, 1.12, L.rp(MX))                                                  # tool pack
	for i in 3:
		L.rod(pt, T, Vector3(-0.45 + i * 0.16, 0.25, 0.95), Vector3(-0.45 + i * 0.16, 0.25, 1.25), 0.02, L.rp(STEEL), 3)
	L.rod(pt, T, Vector3(-0.5, 0.0, 1.12), Vector3(-0.5, 0.0, 1.4), 0.02, L.rp(STEEL_D), 3)
	M.dpx(pt, T, Vector3(-0.5, 0.0, 1.42), HOT if ps != "" and _pi() % 2 == 1 else AMBER, Vector3(0, 0, 1))
	if ps != "" and _pi() % 2 == 1:
		M.dpx(pt, T, Vector3(-0.5, 0.0, 1.5), Color8(255, 250, 220), Vector3.ZERO)
	var d := Vector3.ZERO
	if ps == "idle":
		d = Vector3(0.12, 0.3, 0.15) * _scan()
	elif _mov():
		d = Vector3(-0.35, 0.0, 0.25 + 0.06 * sin(TAU * _ph()))                                                 # arm tucked to walk
	var arm := M.part(S, 3)
	_armd(arm, T, Vector3(0.3, 0.0, 0.95), Vector3(0.25, 0.0, 1.5), Vector3(0.85, 0.0, 1.55), Vector3(1.15, 0.0, 1.05), 0.09, HOT, d)
	for k: float in [-0.06, 0.06]:
		L.rod(arm, T, Vector3(1.15, k, 1.05) + d, Vector3(1.28, k * 1.6, 0.92) + d, 0.018, L.rp(STEEL), 3)
	if ps == "idle" and _pi() > 0:                                                                                   # weld spark
		M.dpx(arm, T, Vector3(1.3, 0.0, 0.88) + d, Color8(255, 250, 220), Vector3.ZERO)


## One cage drone. Draws on the ball-cage inspection drones that can bump into walls and pipework without harm:
## one lift fan inside three hoops, a tool stinger hanging below.
## ph >= 0 (CLOSE12, owner 2026-12-06): the drone is away from its station in this frame, where the spin layer is not
## drawn (it holds the rotors at the stations), so the frame draws its own turning rotor: the same blurred blades
## at phase ph of the loop.
static func _cage_drone(S: Array, T: Dictionary, c: Vector3, r := 0.24, ph := -1.0) -> void:
	var pt := M.part(S, 3)
	L.cylz(pt, T, c.x, c.y, c.z - 0.07, c.z + 0.07, r * 0.5, L.rp(MP), 8)
	M.dpx(pt, T, c + Vector3(0, 0, -0.08), CYAN, Vector3(0, 0, -1))
	if SPIN >= 0.0 or (ph >= 0.0 and SPIN == -1.0):   # MOTION12 spin layer: the two-blade lift rotor, blurred, turning half a turn over the loop
		var keep := SPIN
		if SPIN < 0.0:
			SPIN = ph
		_blades12(pt, T, c + Vector3(0, 0, 0.06), r * 0.85, 2, Vector3(0, 0, 1), Vector3(1, 0, 0), V.DISC, Color(0.86, 0.9, 0.86, 0.95))
		SPIN = keep
	elif SPIN > -1.5:
		V._circle(pt, T, c + Vector3(0, 0, 0.06), r * 0.85, V.DISC, 10)
	for i in 12:
		var a := TAU * i / 12.0
		var b := TAU * (i + 1) / 12.0
		M.dline(pt, T, c + Vector3(cos(a), 0, sin(a)) * r, c + Vector3(cos(b), 0, sin(b)) * r, STEEL, Vector3.ZERO)
		M.dline(pt, T, c + Vector3(cos(a), sin(a), 0) * r, c + Vector3(cos(b), sin(b), 0) * r, OCHRE, Vector3.ZERO)
	L.rod(pt, T, c + Vector3(0.05, 0, -0.05), c + Vector3(0.16, 0, -r - 0.12), 0.02, L.rp(STEEL), 3)
	M.dpx(pt, T, c + Vector3(0.17, 0, -r - 0.14), HOT, Vector3(1, 0, 0))
	M.dpx(pt, T, c + Vector3(r * 0.45, 0, 0.0), EYE, Vector3(1, 0, 0))
	if HD:   # rotor motor hub, the second rotor blade, and the camera lens glint
		M.dpx(pt, T, c + Vector3(0, 0, 0.08), STEEL.lightened(0.3), Vector3(0, 0, 1))
		if SPIN == -1.0 and ph < 0.0:
			M.dline(pt, T, c + Vector3(-r * 0.7, -r * 0.2, 0.07), c + Vector3(r * 0.7, r * 0.2, 0.07), DARK, Vector3(0, 0, 1))
		M.dpx(pt, T, c + Vector3(r * 0.45, 0, 0.0), HD_GLINT, Vector3(1, 0, 0))
		(pt.dec[-1] as Dictionary)["hd"] = "one"


## Maintenance Swarm (third design). Draws on the small wheeled carriers that launch drones from a rack of cells,
## and on ball-cage inspection drones. A six-wheeled tender carries a rack of six cells tilted up at the back; each
## cell holds and charges one cage drone. A small arm at the front swaps the drones' tools from a spares bin, and a
## mast carries the beacon they home on. Three drones are out working.
static func maint_swarm(S: Array, T: Dictionary) -> void:
	# ANIM12 (drone tender + ball-cage drones): the six wheels turn and the middle pair steers nothing, the front pair
	# steers in a turn; the three cage drones never hold still: at idle they orbit their work points, on the move they
	# trail the tender and trade places in the formation; empty rack cells blink amber while charging; the tool arm
	# reaches into the spares bin.
	var ps := _ps()
	for f: float in [-0.62, 0.0, 0.62]:
		for s: float in [-1.0, 1.0]:
			_wheel(S, T, f, s * 0.44, 0.2, 0.16, 0.3 * _turn() if f > 0.0 else 0.0, 1)
	var pt := M.part(S, 1)
	L.bx(pt, T, -0.92, 0.92, -0.36, 0.36, 0.2, 0.5, L.rp(MH), Vector3(0.14, 0.04, 0.03))
	L.bx(pt, T, 0.6, 0.95, -0.3, 0.3, 0.5, 0.68, L.rp(MX), Vector3(0.14, 0.05, 0.04))                           # sensor prow
	_eyes(pt, T, Vector3(0.9, 0.0, 0.6), 3, Vector3(1, 0, 0.4), 0.16)
	L.bx(pt, T, 0.1, 0.55, 0.02, 0.32, 0.5, 0.66, L.rp(OCHRE))                                                   # spares bin
	for i in 3:
		M.dpx(pt, T, Vector3(0.2 + i * 0.12, 0.17, 0.67), STEEL if i != 1 else HOT, Vector3(0, 0, 1))
	for s: float in [-1.0, 1.0]:
		_ram(pt, T, Vector3(-0.2, s * 0.3, 0.5), Vector3(-0.1, s * 0.3, 0.86), 0.03)                               # rack props
	L.rod(pt, T, Vector3(-0.88, 0.3, 0.5), Vector3(-0.88, 0.3, 1.6), 0.02, L.rp(STEEL_D), 3)                     # homing mast
	M.dpx(pt, T, Vector3(-0.88, 0.3, 1.62), HOT if ps != "" and _pi() % 2 == 1 else AMBER, Vector3(0, 0, 1))
	M.dline(pt, T, Vector3(-0.88, 0.2, 1.4), Vector3(-0.88, 0.4, 1.4), STEEL, Vector3.ZERO)
	var rk := M.part(S, 2)
	var TR := M.sub(T, Vector3(-0.42, 0.0, 0.86), 0.0, 0.62)
	L.bx(rk, TR, -0.42, 0.42, -0.44, 0.44, -0.26, 0.26, L.rp(MP))
	for i in 3:
		for j in 2:
			var c := Vector3(0.43, -0.29 + i * 0.29, -0.12 + j * 0.24)
			var full := (i + j) % 2 == 0
			var empty_col := AMBER if ps != "" and (i + j + _pi()) % 2 == 1 else DARK                             # charging blink
			CM._fdisc(rk, TR, c, 0.115, CYAN if full else empty_col, 6)
			if full:
				CM._fdisc(rk, TR, c + Vector3(0.005, 0, 0), 0.06, MP, 6)
	M.dline(rk, TR, Vector3(-0.3, -0.45, 0.2), Vector3(0.3, -0.45, 0.2), AMBER, Vector3(0, -1, 0))
	M.dline(rk, TR, Vector3(-0.3, 0.45, 0.2), Vector3(0.3, 0.45, 0.2), AMBER, Vector3(0, 1, 0))
	var d := Vector3.ZERO
	if ps == "idle":
		d = Vector3(-0.2, 0.15, -0.12) * absf(_scan()) + Vector3(0.0, 0.0, 0.06 * _scan())                      # into the spares bin
	elif _mov():
		d = Vector3(-0.15, 0.0, 0.1)
	var arm := M.part(S, 3)
	_armd(arm, T, Vector3(0.3, -0.2, 0.56), Vector3(0.32, -0.24, 0.98), Vector3(0.7, -0.2, 1.05), Vector3(0.95, -0.1, 0.82), 0.07, HOT, d)
	var cs := [Vector3(1.25, 0.6, 1.25), Vector3(-0.5, -0.9, 2.0), Vector3(0.75, -0.45, 2.45)]
	for k in 3:
		var o := Vector3.ZERO
		var rph := -1.0   # CLOSE12: rotor phase of a drone off its station (the layer is not drawn on these frames)
		if ps == "idle":
			var a := TAU * k / 3.0 + 2.1 * _pi()
			o = Vector3(cos(a) * 0.22, sin(a) * 0.22, 0.12 * sin(a + k)) if _pi() > 0 else Vector3.ZERO
			if _pi() > 0:
				rph = fposmod(0.37 * float(_pi()) + 0.29 * k, 1.0)
		elif ps == "move":
			var a := TAU * (_ph() + k / 3.0)
			o = Vector3(-0.25 + 0.22 * cos(a), 0.25 * sin(a), 0.12 * sin(2.0 * a))
			rph = fposmod(0.37 * float(_pi()) + 0.29 * k, 1.0)
		elif ps == "turn":
			o = Vector3(-0.2, 0.3 * _turn(), -0.05 * k)
			rph = fposmod(0.5 + 0.29 * k, 1.0)
		_cage_drone(S, T, cs[k] + o, 0.24, rph)


## Munitions Drone (third design). Draws on tracked resupply robots and on the ammunition vehicles that feed a gun
## over a conveyor arm. A low tracked sled carries three ammunition cassettes standing in a cradle, shell noses
## showing; a tower at the stern holds a conveyor boom that reaches forward over the nose and passes rounds one
## at a time to whatever it has parked beside.
static func munitions_drone(S: Array, T: Dictionary) -> void:
	# ANIM12 (ammunition carrier conveyor): the tracks run; the belt and the rounds on it travel up the boom toward
	# the drop chute (one round spacing per move cycle, a third of one per idle frame) and a round drops from the
	# chute; the boom rides up and down on its rams; the cassette lamps step as each cell feeds.
	var ps := _ps()
	_tracks(S, T, -0.88, 0.82, 0.38, 0.2, 0.3)
	var pt := M.part(S, 1)
	L.bx(pt, T, -0.92, 0.92, -0.3, 0.3, 0.24, 0.52, L.rp(MH), Vector3(0.2, 0.05, 0.03))
	L.bx(pt, T, 0.52, 0.94, -0.26, 0.26, 0.52, 0.68, L.rp(MX), Vector3(0.16, 0.04, 0.03))
	_eyes(pt, T, Vector3(0.9, 0.0, 0.6), 2, Vector3(1, 0, 0.4), 0.2)
	for i in 3:
		var f := -0.56 + i * 0.36
		L.bx(pt, T, f - 0.15, f + 0.15, -0.3, 0.3, 0.52, 1.04, L.rp(MX if i == 1 else OCHRE), Vector3(0.02, 0.02, 0.0))
		for j in 4:
			L.cylz(pt, T, f, -0.21 + j * 0.14, 1.04, 1.13, 0.055, L.rp(STEEL), 6, {}, 0.02)
			var lit := ps == "" or (i * 4 + j + _pi()) % 3 != 0
			M.dpx(pt, T, Vector3(f, -0.21 + j * 0.14, 1.14), AMBER if lit else DARK, Vector3(0, 0, 1))
		for s: float in [-1.0, 1.0]:
			M.dline(pt, T, Vector3(f - 0.12, s * 0.31, 0.62), Vector3(f + 0.12, s * 0.31, 0.94), AMBER if i != 1 else CYAN, Vector3(0, s, 0))
	for s: float in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(-0.8, s * 0.34, 0.78), Vector3(0.42, s * 0.34, 0.78), 0.025, L.rp(STEEL), 4)          # cradle rails
		L.rod(pt, T, Vector3(0.42, s * 0.34, 0.78), Vector3(0.42, s * 0.34, 0.5), 0.025, L.rp(STEEL), 4)
	var sh := 0.0                                                                                                   # belt travel, in boom lengths
	var lift := 0.0
	if _mov():
		sh = 0.26 * _ph()
		lift = 0.12 * sin(TAU * _ph())
	elif ps == "idle":
		sh = 0.26 * _pi() / 3.0
		lift = 0.15 * _scan()
	var bm := M.part(S, 2)
	var p0 := Vector3(-0.82, 0.0, 1.3)
	var p1 := Vector3(1.5, 0.0, 1.8 + lift)
	var d := (p1 - p0).normalized()
	L.bx(bm, T, -0.98, -0.74, -0.2, 0.2, 0.52, 1.36, L.rp(MD), Vector3(0.03, 0.03, 0.0))                         # tower
	L.cylr(bm, T, p0.x, p0.z, -0.24, 0.24, 0.12, L.rp(STEEL_D), 7)
	L.beam(bm, T, p0, p1, 0.34, 0.05, L.rp(DARK))                                                                 # conveyor belt
	for i in 9:
		var bq := p0.lerp(p1, (i + 0.5) / 9.0 if sh == 0.0 else fposmod((i + 0.5) / 9.0 + sh * 1.7, 1.0)) + Vector3(0, 0, 0.03)
		M.dline(bm, T, bq + Vector3(0, -0.15, 0), bq + Vector3(0, 0.15, 0), STEEL_D, Vector3(0, 0, 1))
	for s: float in [-1.0, 1.0]:
		L.rod(bm, T, p0 + Vector3(0, s * 0.19, 0.07), p1 + Vector3(0, s * 0.19, 0.07), 0.03, L.rp(MP), 4)
		_ram(bm, T, Vector3(-0.74, s * 0.24, 0.9), p0.lerp(p1, 0.3) + Vector3(0, s * 0.16, -0.04), 0.03)
	for i in 3:
		var t := 0.28 + i * 0.26 if sh == 0.0 else 0.2 + fposmod(0.08 + i * 0.26 + sh, 0.78)
		var q := p0.lerp(p1, t) + Vector3(0, 0, 0.11)
		L.rod(bm, T, q - d * 0.13, q + d * 0.13, 0.075, L.rp(OCHRE), 6)
		M.dpx(bm, T, q + d * 0.15, AMBER, d)
	if sh > 0.0:                                                                                                    # a round dropping out of the chute
		var dq := p1 + Vector3(0.3, 0.0, -0.45 - 0.5 * fposmod(sh / 0.26 * 2.0, 1.0))
		L.rod(bm, T, dq + Vector3(0, 0, 0.12), dq - Vector3(0, 0, 0.12), 0.07, L.rp(OCHRE), 6)
	L.beam(bm, T, p1, p1 + Vector3(0.28, 0.0, -0.42), 0.3, 0.06, L.rp(STEEL_D))                                   # drop chute
	for s: float in [-1.0, 1.0]:
		L.rod(bm, T, p1 + Vector3(0, s * 0.17, 0.05), p1 + Vector3(0.28, s * 0.17, -0.37), 0.025, L.rp(MP), 3)
	M.dpx(bm, T, p1 + Vector3(0.3, 0.0, -0.44), CYAN, Vector3(1, 0, -1))


## Breacher Crawler (third design). Draws on remote demolition robots: a short tracked base that plants four
## outriggers, and a three-part boom far bigger than the machine that carries it. Here the boom holds a shaped
## charge against the wall on stand-off legs, a hydraulic breaker sits beside it for what the charge leaves, a
## split blast shield covers the body, and four spare charges ride on the back deck.
static func breacher_crawler(S: Array, T: Dictionary) -> void:
	# ANIM12 (remote demolition robot): the outriggers fold up off the ground to drive and the tracks run; the camera
	# head pans; to fire the boom pushes the charge out on its stand-off legs, it goes off (flash, then smoke, the
	# charge gone) and the boom recoils; the reload folds the boom back over the deck, takes a fresh charge from the
	# rack and carries it forward.
	var ps := _ps()
	_tracks(S, T, -0.8, 0.62, 0.42, 0.22, 0.34)
	var pt := M.part(S, 1)
	L.bx(pt, T, -0.84, 0.62, -0.38, 0.38, 0.28, 0.62, L.rp(MH), Vector3(0.1, 0.04, 0.04))
	var up := 1.0 if _mov() else 0.0                                                                               # outriggers stowed to drive
	for sf: float in [-1.0, 1.0]:
		for s: float in [-1.0, 1.0]:
			var ft := Vector3(sf * 0.95, s * 0.82, 0.08) + Vector3(-sf * 0.2, -s * 0.2, 0.3) * up
			L.beam(pt, T, Vector3(sf * 0.55, s * 0.42, 0.45), ft, 0.09, 0.09, L.rp(OCHRE))   # outriggers
			var pad := Vector3(sf * 0.97, s * 0.84, 0.0) + Vector3(-sf * 0.2, -s * 0.2, 0.3) * up
			L.cylz(pt, T, pad.x, pad.y, pad.z, 0.06 + pad.z, 0.11, L.rp(DARK), 6)
	L.bx(pt, T, -0.82, -0.32, -0.34, 0.34, 0.62, 0.7, L.rp(STEEL_D))                                             # charge rack
	for i in 2:
		for j in 2:
			if ps == "reload" and i == 1 and j == 0:
				continue                                                                                            # this one is on the boom
			L.cylz(pt, T, -0.69 + i * 0.25, -0.17 + j * 0.34, 0.7, 0.96, 0.11, L.rp(OCHRE), 8, {}, 0.04)
			M.dpx(pt, T, Vector3(-0.69 + i * 0.25, -0.17 + j * 0.34, 0.97), AMBER, Vector3(0, 0, 1))
	for s: float in [-1.0, 1.0]:                                                                                  # blast shield, split for the boom
		L.bx(pt, T, 0.64, 0.72, minf(s * 0.14, s * 0.6), maxf(s * 0.14, s * 0.6), 0.22, 1.1, L.rp(MP), Vector3(0.0, 0.0, 0.05))
		M.dline(pt, T, Vector3(0.73, s * 0.2, 0.95), Vector3(0.73, s * 0.52, 0.95), DARK, Vector3(1, 0, 0))        # view slit
		for i in 3:
			M.dline(pt, T, Vector3(0.73, s * (0.2 + i * 0.13), 0.26), Vector3(0.73, s * (0.28 + i * 0.13), 0.44), AMBER, Vector3(1, 0, 0))
	L.cylz(pt, T, -0.05, 0.0, 0.62, 0.76, 0.26, L.rp(MD), 10)                                                    # turntable
	L.rod(pt, T, Vector3(-0.3, -0.3, 0.62), Vector3(-0.3, -0.3, 1.25), 0.02, L.rp(STEEL_D), 3)                   # camera mast
	var cam := 0.9 * _scan() + 0.6 * _turn() + (0.4 * sin(TAU * _ph()) if ps == "move" else 0.0)
	var TC := T if cam == 0.0 else _about(T, Vector3(-0.29, -0.3, 1.3), cam)
	L.bx(pt, TC, -0.36, -0.22, -0.36, -0.24, 1.25, 1.36, L.rp(MX))
	M.dpx(pt, TC, Vector3(-0.21, -0.3, 1.31), EYE, Vector3(1, 0, 0))
	var d := Vector3.ZERO
	var charge := true
	match ps:
		"idle":
			d = Vector3(0.0, 0.08, 0.06) * _scan()
		"move", "turn":
			d = Vector3(-0.3, 0.0, 0.12)
		"fire":
			d = [Vector3(0.0, 0.0, 0.0), Vector3(-0.3, 0.0, 0.12), Vector3(0.05, 0.0, -0.02), Vector3(-0.02, 0.0, 0.01)][clampi(_pi(), 0, 3)]
			charge = _pi() == 0
		"reload":
			d = [Vector3(-1.45, 0.0, 0.25), Vector3(-0.55, 0.0, 0.2)][clampi(_pi(), 0, 1)]
	var bm := M.part(S, 2)
	var tip := Vector3(1.3, 0.0, 1.0)
	_armd(bm, T, Vector3(-0.05, 0.0, 0.8), Vector3(-0.35, 0.0, 1.6), Vector3(0.8, 0.0, 1.75), tip, 0.18, EYE, d)
	_ram(bm, T, Vector3(-0.3, 0.0, 1.72), Vector3(0.45, 0.0, 1.92) + d * 0.4, 0.04)
	var TT := T if d == Vector3.ZERO else M.sub(T, d)
	L.bx(bm, TT, 1.18, 1.36, -0.34, 0.2, 0.84, 1.16, L.rp(MD))                                                    # tool plate
	if charge:
		L.cylf(bm, TT, 1.36, 1.66, 0.19, 1.0, L.rp(OCHRE), 10, {}, -1.0, -0.14)                                       # shaped charge
		CM._fdisc(bm, TT, Vector3(1.665, -0.14, 1.0), 0.16, AMBER, 10)                                                # copper liner
		CM._fdisc(bm, TT, Vector3(1.67, -0.14, 1.0), 0.07, DARK, 8)
	for i in 3:                                                                                                   # stand-off legs
		var a := TAU * i / 3.0 + 0.5
		L.rod(bm, TT, Vector3(1.6, -0.14 + cos(a) * 0.19, 1.0 + sin(a) * 0.19), Vector3(1.95, -0.14 + cos(a) * 0.22, 1.0 + sin(a) * 0.22), 0.015, L.rp(STEEL), 3)
	L.ring(bm, TT, 1.95, 1.0, 0.2, STEEL, 12, -0.14)
	L.bx(bm, TT, 1.3, 1.6, 0.08, 0.22, 0.9, 1.1, L.rp(STEEL_D))                                                   # breaker body
	L.rod(bm, TT, Vector3(1.6, 0.15, 1.0), Vector3(2.0, 0.15, 1.0), 0.03, L.rp(STEEL), 4)                         # chisel
	if ps == "fire" and _pi() == 0:                                                                                 # the charge goes off
		CM._fdisc(bm, TT, Vector3(1.8, -0.14, 1.0), 0.36, HOT, 10)
		CM._fdisc(bm, TT, Vector3(1.85, -0.14, 1.0), 0.18, Color8(255, 250, 220), 8)
		M.dline(bm, TT, Vector3(1.4, -0.14, 1.3), Vector3(1.6, -0.14, 1.6), HOT, Vector3.ZERO)
	elif ps == "fire":
		_puff(bm, TT, Vector3(1.6, -0.14, 0.9), 0.4)
		M.dpx(bm, TT, Vector3(1.4, -0.14, 1.0), HOT, Vector3(1, 0, 0))                                             # liner glow, charge gone


## Captain Node (third design): the Machines' field commander, built as their best fighter. Draws on heavy armoured
## infantry concept work in general (plated shoulders, a helmet with one slit) and on real plate armour (gorget,
## tassets, greaves). A two-legged armoured frame half as tall again as a soldier, with a man's proportions: long
## plated legs, a narrow waist, a deep chest plate with a lit chevron, a raised collar round a wedge helmet with a
## single red eye slit (no crest: owner, 2026-12-03), layered shoulder plates (the left one larger, with rank bars), a
## mantle of hanging armour slats down the back, a twin-rail rifle in the right hand, a forearm shield on the
## left. Nothing stands above the helmet: no crest and no aerials (owner, 2026-12-03).
static func captain(S: Array, T: Dictionary) -> void:
	# ANIM12 (human walk and rifle drill): a biped walk with the feet half a cycle apart, each planted for 60 % of
	# the cycle, the knee bending as the foot swings, the body bobbing twice a cycle and the shield arm swinging
	# against its leg; at idle the helmet turns and the weight shifts from leg to leg; the rail rifle recoils straight
	# back along its rails into the shoulder (flash, then a wisp from the muzzle); the reload drops the spent power
	# cell out of the rifle and the left hand seats a fresh one.
	var ps := _ps()
	var wp := _walk_ph()
	var bob := 0.0
	var yaw := 0.0
	var pitch := 0.0
	var roll := 0.0
	match ps:
		"idle":
			roll = 0.035 * _scan()
			bob = -0.025 * absf(_scan())
		"move", "turnstep":
			# MOTION12 (human walk): knees kept a little bent under the armour's weight; the body is lowest as each
			# heel takes the weight (twice a cycle) and sways over the standing leg; leaning into the walk.
			var lo := load12("captain", wp)
			bob = -0.07 - lo.x
			pitch = -0.05
			roll = lo.y
			if ps == "turnstep":
				yaw = 0.12 * _turn() * sin(TAU * wp)
				pitch = 0.0
		"turn":
			yaw = 0.18 * _turn()
			roll = 0.05 * _turn()
		"fire":   # the shoulder and the knees take the rail rifle's kick
			pitch = 0.07 * _rec()
			bob = -0.03 * maxf(0.0, _rec())
		"reload":
			bob = -0.04
			pitch = -0.04
	var gl := Vector2.ZERO
	for s: float in [-1.0, 1.0]:
		var lg := M.part(S, 1)
		var fwd := -0.14 * s
		var g := foot12("captain", leg12("captain", 0, int(s)), wp) if wp >= 0.0 else Vector2.ZERO
		if s > 0.0:
			gl = g
		var hip := Vector3(0.0, s * 0.17, 1.55 + bob)
		var knee := Vector3(0.1 + fwd + g.x * 0.5 + g.y * 0.6, s * 0.2, 0.86 + g.y * 0.6 + bob * 0.6)
		var ank := Vector3(-0.03 + fwd + g.x, s * 0.21, 0.16 + g.y)
		if wp >= 0.0:   # walking: the feet set side by side, not staggered as at rest
			var base := Vector3(-0.03, s * 0.21, 0.16)
			ank = base + _fo12(g, base)
		if ps != "":   # two-bone leg with the lengths as built (thigh 0.69 / 0.73 m, shin 0.71 m), knee forward
			knee = _ik12(hip, ank, 0.692 if s > 0.0 else 0.731, 0.712, Vector3(1.0, 0.0, 0.0))
		L.beam(lg, T, hip, knee, 0.24, 0.24, L.rp(MH))                                                             # thigh
		L.beam(lg, T, hip.lerp(knee, 0.1) + Vector3(0.1, s * 0.03, 0), hip.lerp(knee, 0.92) + Vector3(0.1, s * 0.03, 0), 0.2, 0.18, L.rp(MP))
		L.cylr(lg, T, knee.x + 0.06, knee.z, knee.y - 0.12, knee.y + 0.12, 0.12, L.rp(STEEL_D), 7)                 # knee cap
		L.beam(lg, T, knee, ank, 0.18, 0.19, L.rp(MD))                                                             # shin
		L.beam(lg, T, knee + Vector3(0.09, 0, -0.1), ank + Vector3(0.09, 0, 0.1), 0.22, 0.12, L.rp(MP))            # greave
		if HD:   # knee actuator behind the thigh, its chrome rod, and the worn front edge of the greave
			M.dline(lg, T, hip + Vector3(-0.13, s * 0.02, -0.05), knee + Vector3(-0.1, s * 0.02, 0.06), HD_HOSE)
			M.dline(lg, T, hip.lerp(knee, 0.55) + Vector3(-0.12, s * 0.02, 0.0), knee + Vector3(-0.09, s * 0.02, 0.07), HD_CHROME)
			M.dline(lg, T, knee + Vector3(0.2, s * 0.02, -0.12), ank + Vector3(0.16, s * 0.02, 0.12), MP.lightened(0.3), Vector3(1, 0, 0))
		L.bx(lg, T, ank.x - 0.14, ank.x + 0.3, ank.y - 0.12, ank.y + 0.12, 0.0 + g.y, 0.18 + g.y, L.rp(MD), Vector3(0.12, 0.03, 0.05))    # boot
		L.bx(lg, T, -0.13 + g.x * 0.12, 0.15 + g.x * 0.12, minf(s * 0.26, s * 0.36), maxf(s * 0.26, s * 0.36), 1.25 + bob, 1.66 + bob, L.rp(MX), Vector3(0.03, 0.0, 0.0))   # tasset
		M.dline(lg, T, Vector3(-0.1 + g.x * 0.12, s * 0.37, 1.31 + bob), Vector3(0.12 + g.x * 0.12, s * 0.37, 1.31 + bob), AMBER, Vector3(0, s, 0))
	if ps != "":
		T = M.sub(_about(T, Vector3(0.0, 0.0, 1.55), yaw, pitch, roll), Vector3(0.0, 0.0, bob))
	var hd := 0.4 * _scan() + 0.3 * _turn()
	var TH := T if hd == 0.0 else _about(T, Vector3(0.03, 0.0, 2.6), hd)
	var pt := M.part(S, 2)
	M.loft(pt, T, [[-0.2, V._ell(0.21, 1.62, 0.12, 6)], [0.0, V._ell(0.26, 1.62, 0.14, 6)], [0.18, V._ell(0.2, 1.62, 0.11, 6)]], L.rp(MD))   # pelvis
	L.bx(pt, T, -0.15, 0.17, -0.19, 0.19, 1.7, 2.02, L.rp(STEEL_D), Vector3(0.02, 0.02, 0.0))                    # waist
	for i in 3:
		M.dline(pt, T, Vector3(0.18, -0.16, 1.76 + i * 0.08), Vector3(0.18, 0.16, 1.76 + i * 0.08), DARK, Vector3(1, 0, 0))
	L.bx(pt, T, -0.25, 0.27, -0.37, 0.37, 1.98, 2.5, L.rp(MH), Vector3(0.05, 0.07, 0.06))                        # chest
	L.bx(pt, T, 0.25, 0.34, -0.29, 0.29, 2.08, 2.44, L.rp(MP), Vector3(0.0, 0.08, 0.03))                         # chest plate
	for s: float in [-1.0, 1.0]:
		M.dline(pt, T, Vector3(0.35, 0.0, 2.14), Vector3(0.35, s * 0.22, 2.34), CYAN, Vector3(1, 0, 0))            # lit chevron
		M.dline(pt, T, Vector3(0.35, 0.0, 2.2), Vector3(0.35, s * 0.16, 2.36), CYAN, Vector3(1, 0, 0))
		L.bx(pt, T, -0.18, 0.12, minf(s * 0.16, s * 0.24), maxf(s * 0.16, s * 0.24), 2.48, 2.68, L.rp(MX), Vector3(0.04, 0.0, 0.0))   # collar
	L.bx(pt, T, -0.25, -0.16, -0.24, 0.24, 2.48, 2.74, L.rp(MX))
	L.bx(pt, TH, -0.13, 0.2, -0.15, 0.15, 2.54, 2.9, L.rp(MD), Vector3(0.07, 0.03, 0.03))                        # helmet
	L.bx(pt, TH, 0.17, 0.28, -0.13, 0.13, 2.56, 2.82, L.rp(STEEL_D), Vector3(0.05, 0.02, 0.0))                   # face plate
	M.dline(pt, TH, Vector3(0.285, -0.12, 2.75), Vector3(0.285, 0.12, 2.75), EYE, Vector3(1, 0, 0))              # eye slit
	M.dline(pt, TH, Vector3(0.285, -0.12, 2.73), Vector3(0.285, 0.12, 2.73), EYE, Vector3(1, 0, 0))
	for s: float in [-1.0, 1.0]:                                                                                  # shoulder plates, left one larger
		var big := 0.08 if s > 0.0 else 0.0
		L.bx(pt, T, -0.26 - big, 0.26 + big, minf(s * 0.34, s * (0.66 + big)), maxf(s * 0.34, s * (0.66 + big)), 2.36, 2.6, L.rp(MP), Vector3(0.09, 0.08, 0.06))
		L.bx(pt, T, -0.19 - big, 0.19 + big, minf(s * 0.38, s * (0.6 + big)), maxf(s * 0.38, s * (0.6 + big)), 2.6, 2.7, L.rp(MX), Vector3(0.07, 0.07, 0.04))
		L.bx(pt, T, -0.22, 0.22, minf(s * 0.52, s * (0.72 + big)), maxf(s * 0.52, s * (0.72 + big)), 2.2, 2.36, L.rp(MX), Vector3(0.05, 0.0, 0.0))
	for i in 3:                                                                                                   # rank bars
		M.dline(pt, T, Vector3(-0.15 + i * 0.14, 0.44, 2.71), Vector3(-0.15 + i * 0.14, 0.64, 2.71), AMBER, Vector3(0, 0, 1))
	L.bx(pt, T, -0.46, -0.25, -0.25, 0.25, 2.02, 2.56, L.rp(MX), Vector3(0.04, 0.04, 0.04))                      # power pack
	M.dline(pt, T, Vector3(-0.47, -0.15, 2.3), Vector3(-0.47, 0.15, 2.3), CYAN, Vector3(-1, 0, 0))
	if HD:   # power cables from the pack over each shoulder, a vent grille on the pack, the helmet brow ridge
		for s: float in [-1.0, 1.0]:
			M.dline(pt, T, Vector3(-0.4, s * 0.2, 2.56), Vector3(-0.2, s * 0.3, 2.72), HD_HOSE)
			M.dline(pt, T, Vector3(-0.2, s * 0.3, 2.72), Vector3(0.05, s * 0.4, 2.7), HD_HOSE)
		for i in 3:
			M.dline(pt, T, Vector3(-0.47, -0.12, 2.12 + i * 0.05), Vector3(-0.47, 0.12, 2.12 + i * 0.05), DARK, Vector3(-1, 0, 0))
		M.dline(pt, TH, Vector3(0.24, -0.14, 2.86), Vector3(0.24, 0.14, 2.86), MP.lightened(0.25), Vector3(0.6, 0, 1))
	var sw := -gl.x * 0.3 if ps == "move" else 0.0                                                                 # mantle swings with the stride
	for i in 6:                                                                                                   # mantle of armour slats
		var y0 := -0.38 + i * 0.127
		var drop := 1.1 if i < 2 else 0.85 + i * 0.02
		M.dpoly(pt, T, [Vector3(-0.47, y0, 2.04), Vector3(-0.47, y0 + 0.12, 2.04), Vector3(-0.68 + sw, y0 * 1.3 + 0.14, 2.04 - drop), Vector3(-0.68 + sw, y0 * 1.3, 2.04 - drop)],
			MD if i % 2 == 0 else MH, Vector3(-1, 0, 0.25))
		M.dline(pt, T, Vector3(-0.68 + sw, y0 * 1.3, 2.04 - drop), Vector3(-0.68 + sw, y0 * 1.3 + 0.14, 2.04 - drop), STEEL, Vector3(-1, 0, 0.25))
	# rifle (right hand): recoils straight back along its rails
	var dr := Vector3.ZERO
	var dl := Vector3.ZERO                                                                                        # left (shield) hand
	var cell := Vector3.ZERO                                                                                      # power cell, from its seat
	match ps:
		"idle":
			dr = Vector3(0.0, 0.0, 0.03 * _scan())
			dl = Vector3(0.05, 0.0, 0.04) * _scan()
		"move":
			dr = Vector3(0.05 * gl.x, 0.0, 0.02 * cos(TAU * 2.0 * wp))
			dl = Vector3(-gl.x * 0.4, 0.0, 0.05 * absf(gl.x))
		"turn":
			dr = Vector3(0.0, 0.08 * _turn(), 0.0)
			dl = Vector3(0.0, 0.08 * _turn(), 0.0)
		"fire":
			dr = Vector3(-0.28 * _rec(), 0.0, 0.05 * _rec())
			dl = Vector3(-0.08 * _rec(), 0.0, 0.0)
		"reload":
			dr = Vector3(-0.08, 0.06, -0.06)
			if _pi() == 0:
				cell = Vector3(-0.08, -0.1, -0.6)                                                                   # spent cell falls out
				dl = Vector3(0.1, -0.6, -0.12)
			else:
				cell = Vector3(0.0, 0.0, -0.14)                                                                     # fresh cell going in
				dl = Vector3(0.22, -0.85, -0.28)
	var arm := M.part(S, 3)
	var rs := Vector3(0.0, -0.5, 2.42)                                                                            # right arm: rifle
	var re := Vector3(0.08, -0.56, 1.98) + dr * 0.5
	var rh := Vector3(0.46, -0.52, 1.92) + dr
	L.beam(arm, T, rs, re, 0.18, 0.18, L.rp(MH))
	L.cylr(arm, T, re.x, re.z, re.y - 0.09, re.y + 0.09, 0.09, L.rp(MD), 6)
	L.beam(arm, T, re, rh, 0.16, 0.16, L.rp(MP))
	var TR := T if dr == Vector3.ZERO else M.sub(T, dr)
	L.bx(arm, TR, 0.4, 0.58, -0.61, -0.43, 1.82, 2.0, L.rp(MD))                                                    # fist
	L.bx(arm, TR, 0.2, 1.0, -0.58, -0.46, 1.98, 2.16, L.rp(MX), Vector3(0.05, 0.0, 0.03))                          # rifle body
	L.bx(arm, TR, -0.15, 0.2, -0.57, -0.47, 2.02, 2.14, L.rp(MD), Vector3(0.0, 0.0, 0.04))                         # stock
	var TP := TR if cell == Vector3.ZERO else M.sub(TR, cell)
	L.bx(arm, TP, 0.6, 0.76, -0.57, -0.47, 1.74, 1.98, L.rp(STEEL_D))                                              # power cell
	if ps == "reload":
		M.dpx(arm, TP, Vector3(0.68, -0.58, 1.9), DARK if _pi() == 0 else CYAN, Vector3(0, -1, 0))                 # cell charge lamp
	var rail := HOT if ps == "fire" and _pi() == 0 else CYAN
	L.bx(arm, TR, 1.0, 1.85, -0.56, -0.48, 2.11, 2.15, L.rp(DARK))                                                 # upper rail
	L.bx(arm, TR, 1.0, 1.85, -0.56, -0.48, 1.99, 2.03, L.rp(DARK))                                                 # lower rail
	M.dline(arm, TR, Vector3(1.03, -0.57, 2.07), Vector3(1.83, -0.57, 2.07), rail, Vector3(0, -1, 0))
	M.dline(arm, TR, Vector3(1.03, -0.47, 2.07), Vector3(1.83, -0.47, 2.07), rail if ps == "fire" else CYAN, Vector3(0, 1, 0))
	M.dpx(arm, TR, Vector3(1.86, -0.52, 2.07), HOT, Vector3(1, 0, 0))
	L.bx(arm, TR, 0.4, 0.68, -0.55, -0.49, 2.16, 2.23, L.rp(STEEL_D))                                              # sight
	M.dpx(arm, TR, Vector3(0.69, -0.52, 2.2), EYE, Vector3(1, 0, 0))
	if ps == "fire" and _pi() == 0:                                                                                 # muzzle flash
		CM._fdisc(arm, TR, Vector3(1.98, -0.52, 2.07), 0.24, HOT, 8)
		CM._fdisc(arm, TR, Vector3(2.02, -0.52, 2.07), 0.11, Color8(255, 250, 220), 8)
	elif ps == "fire" and _pi() == 1:
		M.dpx(arm, TR, Vector3(1.9, -0.52, 2.07), HOT, Vector3(1, 0, 0))                                          # muzzle still glowing
	elif ps == "fire":
		_puff(arm, TR, Vector3(1.9, -0.52, 1.95), 0.25)                                                            # a wisp off the muzzle
	var ls := Vector3(0.0, 0.52, 2.42)                                                                            # left arm: shield
	var le := Vector3(0.1, 0.6, 1.96) + dl * 0.5
	var lh := Vector3(0.48, 0.55, 2.06) + dl
	L.beam(arm, T, ls, le, 0.18, 0.18, L.rp(MH))
	L.cylr(arm, T, le.x, le.z, le.y - 0.09, le.y + 0.09, 0.09, L.rp(MD), 6)
	L.beam(arm, T, le, lh, 0.16, 0.16, L.rp(MP))
	var TL := T if dl == Vector3.ZERO else M.sub(T, dl)
	var TS := T if dl == Vector3.ZERO else M.sub(T, dl * 0.5)
	L.bx(arm, TL, 0.42, 0.6, 0.46, 0.64, 1.98, 2.16, L.rp(MD))                                                     # fist
	M.prism(arm, TS, [Vector3(0.0, 0.66, 2.44), Vector3(0.74, 0.66, 2.36), Vector3(0.82, 0.66, 1.84), Vector3(0.44, 0.66, 1.44), Vector3(0.04, 0.66, 1.84)], Vector3(0, 0.06, 0), L.rp(MP))   # forearm shield
	for k: float in [0.0, 0.1]:
		M.dline(arm, TS, Vector3(0.15, 0.73, 2.18 - k), Vector3(0.44, 0.73, 1.93 - k), AMBER, Vector3(0, 1, 0))
		M.dline(arm, TS, Vector3(0.44, 0.73, 1.93 - k), Vector3(0.73, 0.73, 2.18 - k), AMBER, Vector3(0, 1, 0))
	if ps == "reload" and _pi() == 1:                                                                               # the fresh cell in the left hand
		L.bx(arm, TL, 0.5, 0.64, 0.36, 0.46, 1.9, 2.1, L.rp(STEEL_D))


# ------------------------------------------------------------------ hover and air
## Arc Skimmer. Draws on tuning forks and on fast catamaran hulls. The hull is one manta-shaped plate that splits
## into two long tines at the nose; the arc that is its weapon jumps the gap between them, so the whole vehicle is
## the gun. Four lift rings glow underneath, two thrust fins stand at the back, and the brain sits in a low dome
## where the tines join.
static func arc_skimmer(S: Array, T: Dictionary) -> void:
	# ANIM12 (hovercraft on lift fans; Tesla-coil spark gap): the hull bobs on its air cushion and the arc between the
	# tines crawls from frame to frame; on the move the nose dips, the thrust fins flare and spray kicks up behind;
	# the hover leans and yaws into a turn; to fire, the arc jumps forward off the tine tips as a bolt and the nose
	# kicks up, leaving the gap dark; the reload charges the emitter studs one by one and the arc builds back across.
	var ps := _ps()
	var bob := 0.0
	var pitch := 0.0
	var roll := 0.0
	var yaw := 0.0
	var arc_n := 6                                                                                                  # arc segments drawn
	var jit := 0                                                                                                    # arc pattern
	match ps:
		"idle":
			bob = 0.12 * _scan()
			jit = _pi()
		"move":
			bob = 0.06 * sin(TAU * _ph())
			pitch = -0.05
			jit = _pi()
		"turn":
			roll = 0.12 * _turn()
			yaw = 0.06 * _turn()
		"fire":
			pitch = 0.07 * _rec()
			arc_n = 0
		"reload":
			arc_n = 3 * (_pi() + 1)
			bob = -0.05 * (1.0 - _rl())
	if ps != "":
		T = M.sub(_about(T, Vector3(0.0, 0.0, 1.0), yaw, pitch, roll), Vector3(0.0, 0.0, bob))
	var pt := M.part(S, 1)
	var z := 1.0
	M.prism(pt, T, [Vector3(0.6, 0.0, z + 0.25), Vector3(-0.6, -1.9, z), Vector3(-2.6, -1.3, z + 0.05), Vector3(-2.9, 0.0, z + 0.2), Vector3(-2.6, 1.3, z + 0.05), Vector3(-0.6, 1.9, z)],
		Vector3(0, 0, -0.45), L.rp(MH))
	var lit := int(_rl() * 4.0 + 0.01) if ps == "reload" else 0
	for s: float in [-1.0, 1.0]:
		M.prism(pt, T, [Vector3(-0.6, s * 1.9, z), Vector3(0.4, s * 0.55, z + 0.2), Vector3(3.9, s * 0.75, z + 0.05), Vector3(3.6, s * 1.15, z)], Vector3(0, 0, -0.4), L.rp(MX))   # tines
		M.dline(pt, T, Vector3(0.6, s * 0.62, z + 0.2), Vector3(3.8, s * 0.76, z + 0.07), CYAN, Vector3(0, -s, 1))
		for f: float in [-1.6, 2.2]:
			V._circle(pt, T, Vector3(f, s * (1.0 if f < 0 else 0.95), z - 0.47), 0.42, CYAN, 10)                      # lift rings
			if SPIN >= 0.0:   # MOTION12 spin layer: the lift fan in its ring, three blurred blades
				_blades12(pt, T, Vector3(f, s * (1.0 if f < 0 else 0.95), z - 0.46), 0.36, 3, Vector3(0, 0, 1), Vector3(1, 0, 0),
					Color(0.3, 0.32, 0.4, 0.55), Color(0.85, 0.95, 1.0, 0.95))
				# CLOSE12 (owner 2026-12-06): under the hull the fans showed only as slivers. A lift fan draws its air
				# down through the deck, so each one is also seen from above through its round intake: a cyan rim, the
				# dark duct and the same three blades turning. The rear pair sits in the main deck, the front pair in
				# the tine roots (radius and height fitted to each surface). On the spin layer only: the approved body
				# picture does not change.
				var ci := Vector3(f, s * (1.0 if f < 0 else 0.98), z + (0.15 if f < 0 else 0.12))
				var ri := 0.34 if f < 0 else 0.29
				V._circle(pt, T, ci, ri + 0.05, CYAN, 14)
				_blades12(pt, T, ci + Vector3(0, 0, 0.005), ri, 3, Vector3(0, 0, 1), Vector3(1, 0, 0), Color8(14, 16, 24),
					Color(0.88, 0.97, 1.0, 1.0))
			if ps != "" and (_pi() + int(f > 0.0)) % 2 == 0:
				V._circle(pt, T, Vector3(f, s * (1.0 if f < 0 else 0.95), z - 0.48), 0.26, VIOLET, 8)                # fan wash flicker
		for i in 4:                                                                                                 # emitter studs
			M.dpx(pt, T, Vector3(1.4 + i * 0.7, s * (0.66 + i * 0.03), z - 0.1), HOT if i < lit else VIOLET, Vector3(0, -s, 0))
		M.prism(pt, T, [Vector3(-1.9, s * 1.0, z + 0.1), Vector3(-2.9, s * 1.15, z + 0.1), Vector3(-3.3, s * 1.25, z + 1.2), Vector3(-2.7, s * 1.15, z + 1.2)], Vector3(0, s * 0.08, 0), L.rp(MP))   # thrust fins
		M.dpx(pt, T, Vector3(-3.0, s * 1.2, z + 0.3), HOT, Vector3(-1, 0, 0))
		if ps == "move":                                                                                            # thrust flare and spray
			var fl := 0.5 + 0.3 * sin(TAU * (_ph() + (0.25 if s > 0.0 else 0.0)))
			M.dline(pt, T, Vector3(-3.05, s * 1.2, z + 0.3), Vector3(-3.05 - fl, s * 1.2, z + 0.3), HOT, Vector3(-1, 0, 0))
			M.dpx(pt, T, Vector3(-3.1 - fl, s * 1.2, z + 0.32), AMBER, Vector3(-1, 0, 0))
			for k in 2:
				M.dpx(pt, T, Vector3(-3.0 - 0.4 * k - 0.3 * _ph(), s * (1.0 + 0.3 * k), 0.15 + 0.2 * k), Color(0.78, 0.84, 0.88, 0.9), Vector3.ZERO)
		_seam(pt, T, Vector3(-2.4, s * 1.35, z - 0.2), Vector3(-0.8, s * 1.85, z - 0.2), s)
	# the arc between the tines
	var pa := Vector3(3.4, -0.72, z - 0.1)
	for i in arc_n:
		var up := (i + jit) % 2 == 0
		var pb := Vector3(3.4 - ((i + jit) % 2) * 0.35 - 0.1, -0.72 + (i + 1) * 0.24, z - 0.1 + (0.18 if up else -0.12))
		M.dline(pt, T, pa, pb, HOT if i % 2 == 0 else CYAN, Vector3(0, 0, 1))
		pa = pb
	if ps == "fire" and _pi() < 2:                                                                                  # discharge: both tines arc into the fork
		for s: float in [-1.0, 1.0]:
			var q := Vector3(3.85, s * 0.75, z)
			for k in 3:
				var q2 := Vector3(3.85 - 0.12 * (k + 1), s * 0.75 * (1.0 - (k + 1) / 3.0) + (0.1 if k == 0 else -0.06) * s, z + (0.15 if k % 2 == 0 else -0.1))
				M.dline(pt, T, q, q2, HOT if _pi() == 0 else CYAN, Vector3.ZERO)
				q = q2
		if _pi() == 0:
			CM._fdisc(pt, T, Vector3(3.45, 0.0, z), 0.4, HOT, 8)
			CM._fdisc(pt, T, Vector3(3.5, 0.0, z), 0.2, Color8(255, 250, 220), 8)
		else:
			CM._fdisc(pt, T, Vector3(3.45, 0.0, z), 0.22, CYAN, 8)
	elif ps == "fire":
		for s: float in [-1.0, 1.0]:
			M.dpx(pt, T, Vector3(3.85, s * 0.75, z + 0.05), HOT, Vector3(1, 0, 0))                                 # tine tips still glowing
	var dm := M.part(S, 2)
	L.cylz(dm, T, -0.6, 0.0, z + 0.2, z + 0.6, 0.75, L.rp(MP), 10, {}, 0.45)
	_eyes(dm, T, Vector3(-0.05, 0.0, z + 0.45), 3, Vector3(1, 0, 0.6), 0.2)
	_vents(dm, T, -2.3, -1.5, -0.6, 0.6, z + 0.22, 4)
	var aw := 0.25 * _scan() + (0.3 if ps == "move" else 0.0) - 0.2 * _turn()                                       # whip aerial sways
	L.rod(dm, T, Vector3(-1.2, 0.0, z + 0.5), Vector3(-1.9 - aw * 0.5, aw, z + 1.6 - absf(aw) * 0.2), 0.025, L.rp(STEEL), 3)


## One interceptor: a short body with four fins in a cross, a seeker eye, twin engines.
static func _dart(S: Array, T: Dictionary, at: Vector3, roll := 0.0) -> void:
	var pt := M.part(S, 2)
	var T2 := M.sub(T, at, 0.0, 0.0, roll)
	M.loft(pt, T2, [[-1.1, V._ell(0.2, 0.0, 0.2, 8)], [-0.4, V._ell(0.27, 0.0, 0.27, 8)], [0.7, V._ell(0.25, 0.0, 0.25, 8)], [1.3, V._ell(0.12, 0.0, 0.12, 8)], [1.55, V._ell(0.03, 0.0, 0.03, 8)]], L.rp(MP))
	L.cylf(pt, T2, 0.55, 0.75, 0.27, 0.0, L.rp(DARK), 8)
	for i in 4:
		var a := PI * 0.25 + PI * 0.5 * i
		var d := Vector3(0, cos(a), sin(a))
		var n := Vector3(0, -sin(a), cos(a)) * 0.03
		M.prism(pt, T2, [Vector3(0.1, 0, 0) + d * 0.2, Vector3(-1.2, 0, 0) + d * 0.2, Vector3(-1.45, 0, 0) + d * 1.05, Vector3(-0.9, 0, 0) + d * 1.05], n, L.rp(MH))
		M.dpx(pt, T2, Vector3(-1.2, 0, 0) + d * 1.05, CYAN, d)
		M.prism(pt, T2, [Vector3(1.0, 0, 0) + d * 0.18, Vector3(0.7, 0, 0) + d * 0.2, Vector3(0.65, 0, 0) + d * 0.45], n, L.rp(MX))     # nose vanes
	for s: float in [-1.0, 1.0]:
		L.cylf(pt, T2, -1.3, -0.9, 0.11, 0.0, L.rp(DARK), 6, {}, -1.0, s * 0.13)
		M.dpx(pt, T2, Vector3(-1.32, s * 0.13, 0.0), HOT, Vector3(-1, 0, 0))
	M.dpx(pt, T2, Vector3(1.56, 0.0, 0.0), EYE, Vector3(1, 0, 0))
	if HD:   # seeker lens ring, a panel break ahead of the engine bay, and the dark engine nozzle bores
		for i in 8:
			var a := TAU * i / 8.0
			var b := TAU * (i + 1) / 8.0
			M.dline(pt, T2, Vector3(1.32, cos(a) * 0.12, sin(a) * 0.12), Vector3(1.32, cos(b) * 0.12, sin(b) * 0.12), STEEL_D)
			M.dline(pt, T2, Vector3(-0.05, cos(a) * 0.272, sin(a) * 0.272), Vector3(-0.05, cos(b) * 0.272, sin(b) * 0.272), MD)
		for sn: float in [-1.0, 1.0]:
			M.dline(pt, T2, Vector3(0.6, sn * 0.08, 0.255), Vector3(-0.9, sn * 0.08, 0.262), MX.lightened(0.2), Vector3(0, 0, 1))


## ANIM12: the twin engine flames of one dart, `ln` metres long, placed as _dart places the body.
static func _dart_flame(S: Array, T: Dictionary, at: Vector3, roll: float, ln: float) -> void:
	var pt := M.part(S, 2)
	var T2 := M.sub(T, at, 0.0, 0.0, roll)
	for s: float in [-1.0, 1.0]:
		M.dline(pt, T2, Vector3(-1.34, s * 0.13, 0.0), Vector3(-1.34 - ln, s * 0.13, 0.0), HOT, Vector3.ZERO)
		M.dpx(pt, T2, Vector3(-1.4 - ln, s * 0.13, 0.0), AMBER, Vector3.ZERO)


## Interceptor Swarm. Draws on the jet-powered interceptors built to run down drones: a body no bigger than it needs
## to be, four fins in a cross so it can turn hard in any direction, a seeker in the nose. Three fly as one unit,
## the leader ahead and above.
static func interceptor_swarm(S: Array, T: Dictionary) -> void:
	# ANIM12 (fighter formation keeping; small jet interceptors): the three never fly locked together: at idle each
	# drifts in its slot and rolls a little; on the move the wingmen surge and fall back, slide in and out and roll
	# as they hold station, engines flaring; the leader fires from the nose (flash, a tracer streaking ahead, the dart
	# pushed back a little); after the pass the wingmen, which broke wide, close back into their slots.
	var ps := _ps()
	var at := [Vector3(1.7, 0.0, 0.5), Vector3(-1.3, -2.0, 0.0), Vector3(-1.3, 2.0, 0.0)]
	var rl := [0.0, 0.3, -0.3]
	if ps == "":
		for k in 3:
			_dart(S, T, at[k], rl[k])
		return
	var o := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var dr := [0.0, 0.0, 0.0]
	var fl := 0.6
	match ps:
		"idle":
			var p1 := _pi() == 1
			o = [Vector3(-0.15, 0.0, -0.1) * (1.0 if p1 else 0.4), Vector3(0.25, 0.15, 0.1) if p1 else Vector3(0.05, 0.05, 0.2),
				Vector3(0.05, -0.05, 0.2) if p1 else Vector3(0.25, -0.15, 0.1)]
			dr = [0.0, -0.15 if p1 else -0.05, 0.05 if p1 else 0.15]
			fl = 0.22 + 0.1 * _pi()
		"move":
			var a := TAU * _ph()
			var u1 := 0.5 + 0.5 * sin(a + 2.1)
			var u2 := 0.5 + 0.5 * sin(a + 4.2)
			o = [Vector3(-0.25 * (0.5 + 0.5 * sin(a)), 0.0, -0.12 * (0.5 + 0.5 * cos(a))),
				Vector3(0.4 * u1, 0.3 * (0.5 + 0.5 * cos(a)), 0.15 * u2), Vector3(0.4 * u2, -0.3 * (0.5 + 0.5 * cos(a + 1.0)), 0.15 * u1)]
			dr = [0.0, -0.3 * u1, 0.3 * u2]
			fl = 0.35 + 0.15 * sin(2.0 * a)
		"fire":
			o[0] = Vector3(-0.35 * _rec(), 0.0, -0.05 * _rec())
			fl = 0.3
			for k in [1, 2]:
				if _pi() == k:
					o[k] = Vector3(-0.0, 0.0, 0.0) + Vector3(0.0, 0.12 * (1.0 if k == 1 else -1.0), 0.0)
		"reload":
			var w := 1.0 - _rl() * 0.5                                                                              # 0.75, 0.5: opening back out
			o = [Vector3(-0.1, 0.0, -0.05), Vector3(0.45, 0.8, 0.2) * w, Vector3(0.45, -0.8, 0.2) * w]
			dr = [0.0, -0.3 * w, 0.3 * w]
			fl = 0.45
	for k in 3:
		_dart(S, T, at[k] + o[k], rl[k] + dr[k])
		var ln := fl if k == 0 else clampf(0.05 + (o[k] as Vector3).x * 0.8, 0.05, 0.4)                               # wingmen flames stay inside their tail fins
		_dart_flame(S, T, at[k] + o[k], rl[k] + dr[k], ln)
	if ps == "fire" and _pi() < 3:   # MOTION12: the fourth fire frame is the formation settled after the pass
		var pt := M.part(S, 2)
		var nose: Vector3 = at[_pi()] + o[_pi()] + Vector3(1.6, 0.0, 0.0)                                             # the three fire in turn
		CM._fdisc(pt, T, nose + Vector3(0.05, 0, 0), 0.3 if _pi() == 0 else 0.22, HOT, 8)
		CM._fdisc(pt, T, nose + Vector3(0.1, 0, 0), 0.14, Color8(255, 250, 220), 8)
