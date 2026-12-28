extends RefCounted
## Behind a low barricade. Down: folded onto the right heel, rifle upright against the chest. Up: hips drive, the gun tips forward over the edge into the eye, two or three
## aimed bursts, and down again before the answer comes. Each has its own rhythm and never comes up in the same spot twice; two guns or more are always up. Loop.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const Q = preload("squad_patrol.gd")
const PF = preload("prone_fire.gd")
const LEN := 5.6
const WX := 0.94               # the wall, seen from a body: middle, half thickness, height
const WT := 0.15
const WH := 1.13
const DROP := 0.30             # seconds to get down
const RISE := 0.42             # seconds to get up and on target

static var shots := {}

static func info() -> Dictionary:
	return {"title": "Squad: barricade", "len": LEN, "loop": true, "cw": 112, "ch": 70, "px": 0.5, "py": 0.60}

## y place, x depth, up = [[on target from, until, lean y, [bursts], [aim keys]], ...]
static func cast() -> Array:
	return [
		{"y": -3.42, "x": 0.02, "up": [[0.52, 1.92, -0.06, [[0.58, 3], [1.02, 3], [1.62, 3]], [[0.86, 0.10], [0.96, -0.08], [1.42, -0.08], [1.52, 0.06]]], [3.45, 5.00, 0.09, [[3.50, 2], [3.98, 4], [4.66, 3]], [[3.70, -0.04], [3.80, 0.12], [4.40, 0.12], [4.50, -0.02]]]]},
		{"y": -2.04, "x": -0.03, "up": [[1.50, 3.05, 0.07, [[1.56, 4], [2.16, 2], [2.62, 3]], [[1.90, 0.08], [2.02, -0.10], [2.38, -0.10], [2.48, 0.04]]], [4.55, 6.00, -0.08, [[4.60, 3], [5.06, 3], [5.62, 3]], [[4.84, -0.10], [4.94, 0.05], [5.40, 0.05], [5.50, -0.05]]]]},
		{"y": -0.70, "x": 0.03, "up": [[2.42, 4.18, -0.07, [[2.48, 3], [2.98, 3], [3.54, 2], [3.88, 3]], [[2.74, 0.0], [2.84, 0.14], [3.28, 0.14], [3.40, -0.08], [3.70, -0.08], [3.80, 0.04]]]]},
		{"y": 0.68, "x": -0.02, "up": [[0.10, 1.40, 0.08, [[0.16, 3], [0.62, 2], [1.02, 4]], [[0.42, -0.08], [0.52, 0.10], [0.80, 0.10], [0.92, -0.02]]], [2.85, 4.35, -0.06, [[2.90, 4], [3.50, 3], [4.02, 3]], [[3.24, 0.06], [3.36, -0.12], [3.78, -0.12], [3.90, 0.05]]]]},
		{"y": 2.06, "x": 0.02, "up": [[1.95, 3.35, -0.08, [[2.00, 3], [2.52, 3], [3.04, 3]], [[2.26, 0.05], [2.38, -0.12], [2.80, -0.12], [2.92, 0.02]]], [4.85, 6.25, 0.06, [[4.90, 2], [5.30, 4], [5.90, 3]], [[5.08, -0.12], [5.18, 0.04], [5.68, 0.04], [5.80, -0.10]]]]},
		{"y": 3.42, "x": -0.02, "up": [[0.95, 2.55, 0.05, [[1.00, 2], [1.42, 4], [2.10, 3]], [[1.18, -0.06], [1.30, -0.18], [1.84, -0.18], [1.96, 0.02]]], [3.95, 5.35, -0.08, [[4.00, 3], [4.52, 3], [5.02, 3]], [[4.28, -0.02], [4.40, -0.16], [4.78, -0.16], [4.90, -0.04]]]]}]

static func all_shots(i: int) -> Array:      # [times over three laps, one lap, tracer indices]
	if not shots.has(i):
		var b: Array = []
		for u: Array in cast()[i].up:
			b += u[3]
		var one_ := Q.bursts(b)
		var o: Array = []
		for n in [-1, 0, 1]:
			o += one_.map(func(x): return float(x) + LEN * n)
		shots[i] = [o, one_.map(func(x): return fposmod(x, LEN)), Q.trac(b)]
	return shots[i]

## The nearest spell in the open: [exposure 0..1, lean, aim]. early > 0 looks ahead: hips move before the gun.
static func state(i: int, t: float) -> Array:
	for u: Array in cast()[i].up:
		for n in [-1.0, 0.0, 1.0]:
			var a: float = float(u[0]) + n * LEN
			var b: float = float(u[1]) + n * LEN
			if t > a - RISE - 0.16 and t < b + DROP + 0.16:
				var e := Q.c1([[a - RISE - 0.14, 0.0], [a - RISE, -0.05], [a - RISE * 0.42, 0.62], [a - 0.05, 1.03], [a + 0.09, 1.0], [b, 1.0], [b + DROP * 0.45, 0.50], [b + DROP, -0.07], [b + DROP + 0.14, 0.0]], t)
				return [e, u[2], Q.c1(u[4], t - n * LEN), a, b]
	return [0.0, 0.0, 0.0, 0.0, 0.0]

static func one(i: int, t: float) -> Dictionary:
	t = fposmod(t, LEN)
	var q: Dictionary = cast()[i]
	var st := state(i, t)
	var hip: float = state(i, t + 0.03)[0]
	var e: float = st[0]
	var ay: float = st[2]
	var S: Array = all_shots(i)[0]
	var k := Q.kicks(S, t, 0.040)
	var slow := Q.kicks(S, t, 0.11)
	var life := sin(TAU * t / LEN * (4 + i % 3) + i * 2.1)
	var z := Vector3(0, 0, 1)
	var v := clampf(e, 0.0, 1.0)
	var p := {}
	p["pel"] = Vector3(-0.240, 0.015, 0.372).lerp(Vector3(-0.045, float(st[1]), 0.930), hip) + Vector3(-0.05 * sin(PI * clampf(hip, 0.0, 1.0)) - 0.004 * slow, 0, 0.0015 * life)
	p["pyaw"] = lerpf(0.10, 0.24 + 0.3 * ay, hip)
	p["ppitch"] = lerpf(-0.42, -0.20, hip) - 0.10 * sin(PI * v)
	p["proll"] = 0.35 * float(st[1]) * v
	p["cyaw"] = lerpf(0.10, 0.36 + ay, e) + 0.012 * k
	p["cpitch"] = lerpf(-1.12, -0.50, e) + 0.012 * slow + 0.005 * life
	p["croll"] = 0.5 * float(st[1]) * v
	# down: a look along the line to one side, eyes back on the edge before it comes up
	var side := 0.75 if i % 2 == 0 else -0.75
	p["hyaw"] = lerpf(side * R.ss(0.0, 0.4, 0.5 + 0.5 * sin(TAU * t / LEN * 2.0 + i)), ay + 0.02, R.ss(0.0, 0.45, e))
	p["hpitch"] = lerpf(-0.28, -0.20, v)
	p["hroll"] = lerpf(0.0, 0.16, v)
	p["hoff"] = Vector3(0.030, 0.0, -0.045).lerp(Vector3(0.045, 0.060, -0.062).rotated(z, ay), v)
	# feet stay where they are; the right heel comes up as it sits down on it
	p["fl"] = Vector3(0.255, -0.150, 0)
	p["flyaw"] = -0.10
	p["cl"] = "flat"
	var a := lerpf(-0.98, -0.30, R.ss(0.0, 1.0, hip))
	p["fr"] = Vector3(-0.330, 0.170, 0) + R.fwd(0.30, 0) * 0.135 - R.fwd(0.30, a) * 0.135
	p["fryaw"] = 0.30
	p["frpitch"] = a
	p["cr"] = "ball"
	Q.legs(p)
	p["kl"] = Vector3(1.0, -0.22, 0.25).lerp(Vector3(1.0, -0.10, 0.0), v)
	p["kr"] = Vector3(0.80, 0.30, -0.62).lerp(Vector3(0.95, 0.24, -0.1), v)
	PF.kfloor(p, "r", 0.070)
	# rifle: upright and close when down; the butt climbs first, then the muzzle tips over the edge
	var pu := 0.006 * k + 0.009 * slow - 0.012
	var rd := Vector3(cos(ay) * cos(pu), sin(ay) * cos(pu), sin(pu))
	R.sight(p, rd, 0.016 * k)
	var gx := 1.0 - R.ss(0.48, 1.0, e)
	if v < 1.0:
		var F: Dictionary = R.frames(p).chest
		var x0: Vector3 = p.rd
		var z0: Vector3 = ((p.ru as Vector3) - x0 * (p.ru as Vector3).dot(x0)).normalized()
		var x1 := Vector3(0.09, -0.40, 0.90).normalized()
		var z1 := Vector3(-0.95, 0.10, 0.05)
		z1 = (z1 - x1 * z1.dot(x1)).normalized()
		var A := Basis(x0, z0.cross(x0), z0)
		var Z := Basis(x1, z1.cross(x1), z1)
		var M := A.slerp(Z, gx)
		var hold := Vector3(0.385, 0.0, 0.40 + 0.0015 * life)
		p["rp"] = (p.rp as Vector3).lerp(hold, R.ss(0.12, 1.0, 1.0 - v)) + Vector3(-0.09, 0, 0.05) * sin(PI * v)
		p["rd"] = M.x
		p["ru"] = M.z
	p["lgrip"] = lerpf(0.58, 0.63, v)
	p["polel"] = Vector3(-0.25, -0.95, -0.7).lerp(Vector3(0.15, -0.30, -1.0).rotated(z, ay), v)
	p["poler"] = Vector3(-0.45, 0.85, -0.7).lerp(Vector3(-0.25, 0.42, -1.0).rotated(z, ay), v)
	if v < 1.0:
		Q.reach(p)
	p["root"] = Transform3D(Basis.IDENTITY, Vector3(q.x, q.y, 0))
	return R.full(p)

static func squad(t: float) -> Array:
	return range(6).map(func(i): return one(i, t))

## Bullets that come back: [t, y, height]; always at a place somebody has just left.
const HITS := [[0.34, -3.70, 0.97], [0.42, -3.23, 0.85], [1.66, 0.87, 1.01], [1.76, 0.52, 0.89], [2.22, -3.18, 0.95], [2.86, 3.58, 1.00], [3.32, -1.91, 0.93], [3.42, -2.25, 1.02], [4.52, -0.52, 0.95], [4.62, 0.81, 0.87], [5.28, -3.52, 0.99]]

static func effects(S: Array, T: Dictionary, t: float) -> void:
	t = fposmod(t, LEN)
	for i in 6:
		var s := all_shots(i)
		R.shots(S, T, t, LEN, s[1], s[2], func(t0): return R.rifle_muzzle(one(i, t0)))
	for h: Array in HITS:
		var d := fposmod(t - float(h[0]), LEN)
		var c := Vector3(WX + WT + 0.02, h[1], h[2])
		R.sparks(S, T, c, d, 5, 2.2, Vector3(0.8, 0.1, 0.7), 0.25, int(float(h[0]) * 50))
		PF.dust(S, c, d, 0.13, Vector3(0.22, 0, 0.04), 0.55, 0.12)

static func props(S: Array, T: Dictionary, t: float) -> void:      # concrete road blocks: wide foot, narrow top, one tipped a little out of line
	var y := -4.10
	var n := 0
	for w: float in [1.62, 1.68, 1.60, 1.66, 1.64]:
		var h: float = w * 0.5 - 0.02
		var x: float = WX + [0.0, 0.03, -0.02, 0.01, -0.03][n]
		R.block(S, T, Vector3(x, y + w * 0.5, 0.11), Vector3(WT + 0.12, h, 0.11), R.CONCRETE, 0.03)
		R.block(S, T, Vector3(x, y + w * 0.5, 0.30), Vector3(WT + 0.05, h, 0.09), R.CONCRETE, 0.03)
		R.block(S, T, Vector3(x, y + w * 0.5, 0.36 + (WH - 0.36) * 0.5), Vector3(WT - 0.02, h, (WH - 0.36) * 0.5), R.CONCRETE, 0.03)
		y += w
		n += 1
