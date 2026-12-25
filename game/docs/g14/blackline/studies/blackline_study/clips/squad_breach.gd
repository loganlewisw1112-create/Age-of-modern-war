extends RefCounted
## Stacked on both sides of a door: the squeeze runs up the stacks, the kicker steps in and puts the door off its lock, five flow through, crossing left and
## right and digging the corners; the kicker turns round and backs into the doorway, covering the rear. One-shot. Door plane: x = 0, opening y -0.62..0.62.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const Q = preload("squad_patrol.gd")
const Kick = preload("kick.gd")
const LEN := 5.5
const KT := 1.00                 # the kick clip starts here
const HIT := KT + 0.37           # sole meets door
const W2 := 0.62                 # half door
const HP := PI / 2
const TURN := -1.08              # the whole scene is turned this much, so the camera looks along neither the wall nor the stack

static var acts: Array = []

static func info() -> Dictionary:
	return {"title": "Squad: door breach", "len": LEN, "loop": false, "cw": 130, "ch": 88, "px": 0.48, "py": 0.56}

## 0 kicker, 1 3 5 right stack, 2 4 left stack. go = leaves the wall, e = in place, hs / hf = heading at start and end, hold = low stack crouch
static func cast() -> Array:
	return [
		{},
		{"go": 1.60, "e": 3.20, "n": 6, "ft": "l", "hs": -HP, "hf": 0.10, "pts": [Vector2(-0.75, 1.12), Vector2(-0.72, 0.35), Vector2(0.25, -0.08), Vector2(1.10, -1.35), Vector2(1.15, -3.05)], "b": [[2.40, 2], [3.26, 3]], "c": -0.30, "k": 0.0},
		{"go": 2.05, "e": 3.64, "n": 6, "ft": "r", "hs": HP, "hf": -0.12, "pts": [Vector2(-0.90, -1.12), Vector2(-0.84, -0.12), Vector2(0.25, 0.08), Vector2(1.10, 1.35), Vector2(1.15, 3.00)], "b": [[2.90, 2], [3.80, 2]], "c": 0.30, "k": 0.0},
		{"go": 2.38, "e": 4.02, "n": 6, "ft": "l", "hs": -HP, "hf": 0.06, "pts": [Vector2(-0.75, 2.05), Vector2(-0.76, 0.95), Vector2(-0.62, 0.18), Vector2(0.40, -0.05), Vector2(2.70, -1.55)], "b": [[3.60, 3], [4.60, 2]], "c": -0.12, "k": 1.0},
		{"go": 2.76, "e": 4.42, "n": 6, "ft": "r", "hs": HP, "hf": -0.05, "pts": [Vector2(-0.90, -2.05), Vector2(-0.92, -0.95), Vector2(-0.74, 0.02), Vector2(0.40, 0.05), Vector2(2.85, 1.60)], "b": [[4.24, 2]], "c": 0.12, "k": 0.0},
		{"go": 3.10, "e": 4.60, "n": 6, "ft": "l", "hs": -HP, "hf": 0.0, "pts": [Vector2(-0.75, 2.98), Vector2(-0.78, 1.20), Vector2(-0.62, 0.18), Vector2(0.40, 0.00), Vector2(2.05, 0.05)], "b": [], "c": 0.0, "k": 0.0}]

static func setup() -> void:
	if not acts.is_empty():
		return
	var cs := cast()
	acts.append(Q.compile({"still": true, "seed": 1.0, "hu": 0.8,
		"go": [{"a": 0.56, "b": 0.96, "n": 2, "ft": "r", "ra": 0.18, "rb": 0.20, "pts": [Vector2(-2.10, -0.95), Vector2(-1.52, -0.02)]},
			{"a": 1.96, "b": 2.38, "n": 2, "ft": "r", "ra": 0.14, "rb": 0.16, "pts": [Vector2(-1.52, -0.02), Vector2(-2.10, 0.12)]},
			{"a": 3.62, "b": 4.90, "n": 5, "ft": "r", "ra": 0.30, "rb": 0.30, "pts": [Vector2(-2.10, 0.12), Vector2(0.02, 0.0)]}],
		"ex": [[2.42, 2.60, "r"], [2.62, 2.82, "l"], [2.84, 3.02, "r"], [3.04, 3.24, "l"], [3.26, 3.42, "r"]],
		"h": [[0.52, 0.55], [0.90, 0.0], [2.36, 0.0], [3.30, PI]],
		"w": [[0.62, 0.0], [0.92, 1.0], [1.48, 1.0], [1.72, 0.0], [2.84, 0.0], [3.16, 1.0]], "lo": [[2.40, 0.0], [2.90, 1.0]],
		"ay": [[0.0, 0.0], [0.5, 0.0], [0.9, 0.0], [3.05, 0.0], [3.30, 0.22], [3.72, 0.22], [3.92, -0.24], [4.60, -0.24], [4.86, 0.12], [5.3, 0.12]],
		"look": [[0.10, 0.0], [0.24, -0.75], [0.44, -0.75], [0.56, 0.0], [2.05, 0.0], [2.22, 1.0], [2.65, 0.9], [2.95, 0.0]], "lk": [[0.0, -0.10]]}))
	for i in range(1, 6):
		var q: Dictionary = cs[i]
		var g: float = q.go
		var e: float = q.e
		var a := {"seed": i * 2.3, "hu": 1.0, "side": signf(q.hs), "shots": Q.bursts(q.b), "tr": Q.trac(q.b), "lo": [[0.0, 0.0], [g + 0.05, 0.0], [g + 0.35, 1.0]]}
		a["go"] = [{"a": g, "b": e, "n": q.n, "ft": q.ft, "ra": 0.40, "rb": 0.45, "pts": q.pts}]
		var c := Q.compile(a)
		# heading: along the way it runs, into its sector as it brakes
		var hk: Array = [[g - 0.10, q.hs]]
		var t := g + 0.16
		while t < e - 0.42:
			var v := Q.pos(c, t + 0.08) - Q.pos(c, t - 0.02)
			hk.append([t, float(hk[-1][1]) + wrapf(v.angle() - float(hk[-1][1]), -PI, PI)])
			t += 0.12
		hk.append([e - 0.05, q.hf])
		a["h"] = hk
		# through the frame with the muzzle down, up into the corner the moment it is clear
		var clear := g
		while Q.pos(c, clear).x < 0.10:
			clear += 0.02
		a["w"] = [[clear + 0.02, 0.0], [clear + 0.28, 1.0]]
		a["ay"] = [[clear, 0.0], [clear + 0.22, q.c], [clear + 0.50, q.c], [e - 0.05, 0.0], [e + 0.22, 0.0], [e + 0.34, float(q.c) * 0.6 + 0.06], [e + 0.75, float(q.c) * 0.6 + 0.06], [e + 0.90, -0.08]]
		a["k"] = [[e - 0.30, 0.0], [e + 0.12, float(q.k) * 1.03], [e + 0.22, q.k]]
		a["look"] = [[0.30 + 0.05 * i, 0.0], [0.42 + 0.05 * i, 0.5 * signf(q.hs)], [0.80, 0.4 * signf(q.hs)], [0.95 + 0.03 * i, 0.0]]
		a["lk"] = [[0.0, -0.12], [0.62 + 0.04 * i, -0.12], [0.70 + 0.04 * i, -0.26], [0.84 + 0.04 * i, -0.12]]      # the nod: ready
		acts.append(Q.compile(a))

static func one(i: int, t: float) -> Dictionary:
	var p := Q.actor(acts[i], t)
	if i == 0 and t > KT and t < KT + Kick.LEN:
		var k := Kick.pose(t - KT)
		var o := R.mix(k, p, R.ss(0.46, 0.84, t - KT))      # muzzle down before anyone crosses in front of him
		for q in ["fl", "fr", "flyaw", "fryaw", "flpitch", "frpitch", "cl", "cr"]:
			o[q] = k[q]
		o["root"] = p.root
		return o
	return p

static func squad(t: float) -> Array:
	setup()
	var o: Array = range(6).map(func(i): return one(i, t))
	# the squeeze: hand on the shoulder in front, passed up from the rear
	for q: Array in [[5, 3, 0.08], [3, 1, 0.30], [4, 2, 0.20]]:
		var w: float = R.curve([[q[2], 0.0], [float(q[2]) + 0.20, 1.0, "o"], [float(q[2]) + 0.42, 1.0], [float(q[2]) + 0.66, 0.0]], t)
		if w > 0.0:
			var p: Dictionary = o[q[0]]
			var f: Dictionary = o[q[1]]
			var press: float = R.curve([[float(q[2]) + 0.18, 0.0], [float(q[2]) + 0.26, 1.0], [float(q[2]) + 0.38, 0.0]], t)
			var F: Dictionary = R.frames(f).chest
			var X: Transform3D = (p.root as Transform3D).affine_inverse() * (f.root as Transform3D)
			var h: Vector3 = X * (B.bp(F, Vector3(-0.150 + 0.018 * press, -0.170, 0.395)) as Vector3)
			var s: Vector3 = R.frames(p).shoulder_l
			h = s + (h - s).limit_length(0.585)
			var to := {"p": h, "x": Vector3(1, 0.05, 0.05), "z": Vector3(0, -0.15, 1), "curl": 0.35 + 0.3 * press}
			var from: Dictionary = R.grip(p, "rifle", "l")
			var m := R.mix_item(from, to, w)
			m.p = (m.p as Vector3) + Vector3(0, -0.08, 0.02) * sin(PI * w)
			m.p = s + ((m.p as Vector3) - s).limit_length(0.590)
			p["lh"] = m if w < 1.0 else to
	for p: Dictionary in o:
		p["root"] = Transform3D(Basis(Vector3(0, 0, 1), TURN), Vector3.ZERO) * (p.root as Transform3D)
	return o

static func turned(S: Array, from: int) -> void:
	R._move(S, from, S.size(), Transform3D(Basis(Vector3(0, 0, 1), TURN), Vector3.ZERO))

static func effects(S: Array, T: Dictionary, t: float) -> void:
	setup()
	var first := S.size()
	Q.fx(S, T, t, acts)
	var d := t - HIT
	R.flash(S, Vector3(0.02, 0.45, 1.10), d, 0.22, 0.09)
	R.sparks(S, T, Vector3(0.05, 0.50, 1.10), d, 16, 4.2, Vector3(1.0, -0.2, 0.35), 0.5, 3)
	R.sparks(S, T, Vector3(0.05, -0.55, 1.60), d - 0.02, 7, 2.6, Vector3(1.0, 0.3, 0.1), 0.4, 8)
	for i in 5:
		R.dust(S, Vector3(0.10, -0.6 + 0.3 * i, 0.05 + 0.45 * (i % 3)), d - 0.02 * (i % 2), 0.26, Vector3(0.45, 0.10 * (i - 2), 0.0), 0.75)
	R.dust(S, Vector3(0.40, -1.4, 0.6), d - 0.19, 0.22, Vector3(0.25, 0, 0), 0.6)
	turned(S, first)

## The door's swing: shut, torn open by the kick, slams against the wall, shudders to rest.
static func swing(t: float) -> float:
	var d := t - HIT
	if d <= 0.0:
		return 0.0
	var a := 2.90 * (1.0 - pow(1.0 - minf(d / 0.21, 1.0), 1.5))
	if d > 0.21:
		var e := d - 0.21
		a -= 0.42 * exp(-e * 5.0) * absf(sin(e * 9.0))
	return a

static func props(S: Array, T: Dictionary, t: float) -> void:
	var first := S.size()
	# a cut-away wall, so both sides stay in view; full height only at the frame
	for q: Array in [[-1.05, 0.40, 1.22], [-1.92, 0.47, 1.02], [-2.86, 0.47, 1.10], [-3.72, 0.39, 0.86], [1.05, 0.40, 1.16], [1.94, 0.49, 1.05], [2.90, 0.47, 0.96], [3.76, 0.39, 1.08]]:
		R.block(S, T, Vector3(0, q[0], float(q[2]) * 0.5), Vector3(0.10, q[1], float(q[2]) * 0.5))
	for s: float in [-1.0, 1.0]:
		R.block(S, T, Vector3(0, s * (W2 + 0.05), 1.16), Vector3(0.12, 0.05, 1.16), R.STEEL, 0.015)
	R.block(S, T, Vector3(0, 0, 2.38), Vector3(0.12, W2 + 0.10, 0.06), R.STEEL, 0.015)
	var n := S.size()
	R.block(S, T, Vector3(0.09, 0.0, 1.13), Vector3(0.025, W2 - 0.02, 1.11), R.STEEL, 0.01)
	R.block(S, T, Vector3(0.055, 0.44, 1.10), Vector3(0.018, 0.07, 0.10), R.CONCRETE, 0.005)
	R._move(S, n, S.size(), R.turn(Vector3(0, 0, 1), -swing(t), Vector3(0.12, -W2, 0)))
	turned(S, first)
