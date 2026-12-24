extends RefCounted
## Hot landing. The ship comes in low over an enemy position, flares and drops in behind it with its tail to the enemy. The legs hit and give, the ramp slams down before the hull
## has settled, twelve robots pour out in two files and fan to both sides: the middle six kneel and hold the enemy down, the outer six go round the flanks. Rear guns fire
## over their heads, the nose gun clears the side. The ship is off again as soon as the last man is clear. One-shot; all end aimed at the broken position.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const K = preload("../veh_kit.gd")
const D = preload("../dropship2.gd")
const Q = preload("squad_patrol.gd")
const FX = preload("../ship_fx.gd")
const H = preload("ship_load.gd")
const G = preload("battle_18.gd")
const V = preload("../victims.gd")
const M = R.M
const Z := Vector3(0, 0, 1)
const LEN := 16.0
const DOWN := 3.30                 # pads touch
const RAMP := [2.72, 3.52]         # the ramp swings down
const LIFT := 7.95
const CLEAR := 7.95                # nobody on the ramp from here on
const CAM := [[0.0, -24.0], [0.9, -17.5], [2.2, -10.0], [3.3, -8.5], [4.4, -11.0], [6.2, -17.5], [7.8, -20.5], [9.2, -22.5], [12.0, -25.5], [16.0, -27.5]]

static func info() -> Dictionary:
	return {"title": "Dropship: hot landing", "len": LEN, "loop": false, "cw": 456, "ch": 290, "px": 0.5, "py": 0.62, "views": [292, 225], "K": 4}

static func ground(t: float) -> Vector2:
	return Vector2(Q.c1(CAM, t), 0)

# ================================================================ the ship
static func path() -> Dictionary:
	if FX._paths.has("land_storm"):
		return FX._paths["land_storm"]
	var o := [[0.0, -36.0, 0.0, 10.5, 0.0], [1.0, -16.2, 0.0, 8.7, 0.0], [1.9, -3.9, 0.0, 5.7, 0.0], [2.55, -0.35, 0.0, 3.0, 0.0], [DOWN, 0.0, 0.0, 0.0, 0.0], [LIFT, 0.0, 0.0, 0.0, 0.0], [9.4, 0.8, 0.0, 4.6, 0.0], [11.0, 9.0, 0.0, 9.5, 0.0], [12.8, 32.0, 0.0, 13.0, -8.0], [15.0, 85.0, -6.0, 18.0, -14.0], [LEN + 1.0, 115.0, -12.0, 20.0, -16.0]]
	var P := FX.path("land_storm", o, LEN + 1.0, {"in": true, "out": true, "touch": [DOWN, 2.3], "nose": 0.85})
	var U := FX.path("land_storm_lift", o, LEN + 1.0, {"in": true, "out": true, "nose": 0.85})      # the landing spring holds the height at the ground for good: the climb is added back from the same keys
	for k: String in ["z", "vz", "az"]:
		var a: PackedFloat32Array = P[k]
		var u: PackedFloat32Array = U[k]
		for i in a.size():
			var t := FX.T0 + i * FX.DT
			if t > LIFT - 0.6:
				a[i] += u[i] * float(R.ss(LIFT - 0.6, LIFT - 0.3, t))
		P[k] = a
	return P

static var _fly := {}
static func state(t: float) -> Dictionary:      # in the world; scene() moves it under the camera
	var key := int(round(t * 1000.0))
	if _fly.has(key):
		return _fly[key]
	var P := path()
	var st := FX.fly(P, t, {})
	var pad: float = ((st.X as Transform3D) * Vector3(-6.0, 3.67, 0)).z      # the legs give 0.27 m, no more
	st.X = (st.X as Transform3D).translated(Vector3(0, 0, 0.03 * log(1.0 + exp(clampf((-0.25 - pad) / 0.03, -30.0, 30.0)))))
	var z := (st.X as Transform3D).origin.z
	st["gear"] = R.ss(0.35, 1.75, t) - R.ss(LIFT + 0.9, LIFT + 2.5, t)
	st["door"] = R.ss(1.75, 2.72, t) - R.ss(LIFT + 1.05, LIFT + 1.95, t)
	var r := R.curve([[RAMP[0], 0.0], [RAMP[1], 1.0, "i"], [LIFT + 0.12, 1.0], [LIFT + 1.15, 0.0]], t) as float
	st["ramp"] = minf(r, H.ramp_for(z)) if t < LIFT + 0.1 else r
	var g: Array = []
	for i in 12:
		g.append(1.0 - R.ss(0.0, 0.22, t - 1.95 - 0.05 * (5 - i % 6)))
	st["grips"] = g
	var gu := {}
	for nm: String in GUNS:
		gu[nm] = FX.track(nm, GUNS[nm].look, t, st)
	st["guns"] = gu
	st["spot"] = Transform3D.IDENTITY
	if _fly.size() > 400:
		_fly.clear()
	_fly[key] = st
	return st

static func scene(t: float) -> Dictionary:
	var st := state(t).duplicate()
	var g := ground(t)
	var o := Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0))
	st["X"] = o * (st.X as Transform3D)
	st["spot"] = o
	return st

# rear guns take the ends of the line, the nose gun the men on the right flank. look: [t, point, swing]; b: [t, shots, point]
const GUNS := {
	"rear_l": {"look": [[1.2, Vector3(-35.6, -5.0, 0.9), 0.7], [6.3, Vector3(-35.6, -3.3, 0.9), 0.4], [8.9, Vector3(-39.0, -4.0, 0.9), 0.6], [10.6, null, 0.8]], "b": [[2.05, 4, 0], [3.95, 5, 0], [4.85, 4, 0], [5.70, 5, 0], [6.75, 4, 1], [7.45, 4, 1], [9.45, 5, Vector3(-39.0, -4.0, 0.9)]]},
	"rear_r": {"look": [[1.3, Vector3(-35.6, 5.0, 0.9), 0.7], [6.0, Vector3(-35.6, 3.3, 0.9), 0.4], [8.7, Vector3(-39.0, 4.0, 0.9), 0.6], [10.5, null, 0.8]], "b": [[2.30, 4, 5], [4.30, 5, 5], [5.20, 5, 5], [6.50, 4, 4], [7.15, 4, 4], [8.05, 4, 4], [9.25, 5, Vector3(-39.0, 4.0, 0.9)]]},
	"chin": {"look": [[2.2, Vector3(8.4, 16.0, 0.8), 0.6], [4.85, Vector3(10.0, 15.7, 0.7), 0.22], [6.6, null, 0.7]], "b": [[3.55, 4, 8], [4.35, 5, 8], [5.10, 5, 9]]}}

# ================================================================ the enemy, behind sandbags across the tail. b: [t, rounds, aim point or "ship"], duck, end, push
const FOES := [
	{"at": Vector2(-35.6, -5.3), "up": 0.5, "b": [[0.85, 4, "ship"], [1.50, 4, "ship"], [2.60, 4, "ship"], [3.60, 4, "ship"], [4.60, 3, Vector3(-15.0, -1.5, 1.2)]], "duck": [[4.05, 4.55], [4.95, 5.6]], "end": 5.98, "push": Vector3(-2.6, -0.6, 0.6)},
	{"at": Vector2(-35.7, -3.2), "up": 0.7, "b": [[1.05, 4, "ship"], [1.95, 4, "ship"], [3.20, 4, "ship"], [4.45, 4, Vector3(-15.8, -0.9, 1.0)], [5.75, 4, Vector3(-20.0, -1.5, 0.2)], [7.05, 3, Vector3(-21.6, -4.0, 0.7)]], "duck": [[4.95, 5.6], [6.3, 6.95], [7.4, 8.0]], "end": 8.50, "push": Vector3(-2.2, 0.4, 0.2)},
	{"at": Vector2(-35.5, -1.1), "up": 0.4, "b": [[0.75, 4, "ship"], [1.70, 4, "ship"], [2.85, 4, "ship"], [4.05, 4, Vector3(-14.5, 0.3, 1.4)], [5.35, 4, Vector3(-19.5, -0.4, 0.1)], [6.60, 3, Vector3(-22.3, -1.9, 0.1)]], "duck": [[4.6, 5.2], [5.9, 6.45]], "end": 7.28, "push": Vector3(-2.3, 0.3, 0.2)},
	{"at": Vector2(-35.5, 1.1), "up": 0.6, "b": [[0.95, 4, "ship"], [2.10, 4, "ship"], [3.35, 4, "ship"], [4.75, 4, Vector3(-16.0, 0.9, 0.8)], [6.10, 3, Vector3(-20.3, 0.7, 0.1)], [7.70, 3, Vector3(-22.4, 1.9, 0.1)], [9.00, 3, Vector3(-22.5, 0.3, 0.1)]], "duck": [[5.2, 5.95], [6.5, 7.5], [8.1, 8.8]], "end": 9.68, "push": Vector3(-2.1, -0.5, 0.2)},
	{"at": Vector2(-35.7, 3.2), "up": 0.5, "b": [[0.90, 4, "ship"], [1.80, 4, "ship"], [3.05, 4, "ship"], [4.20, 4, Vector3(-15.3, 1.1, 1.0)], [5.55, 4, Vector3(-20.5, 2.6, 0.2)]], "duck": [[4.7, 5.35], [6.0, 6.4]], "end": 6.76, "push": Vector3(-2.7, 0.3, 0.6)},
	{"at": Vector2(-35.6, 5.3), "up": 0.8, "b": [[1.15, 4, "ship"], [2.35, 4, "ship"], [3.50, 4, "ship"], [5.95, 3, Vector3(-19.4, 3.2, 0.1)], [7.40, 3, Vector3(-22.0, 6.0, 0.4)], [8.60, 3, Vector3(-24.4, 7.0, 0.5)]], "duck": [[3.95, 5.8], [6.3, 7.25], [7.8, 8.4], [9.0, 9.7]], "end": 10.32, "push": Vector3(-1.9, -0.9, 0.2)},
	{"at": Vector2(-39.4, -2.0), "up": 5.4, "b": [[5.95, 3, Vector3(-20.2, -1.0, 0.1)], [7.60, 3, Vector3(-22.4, -5.4, 0.3)], [9.30, 3, Vector3(-25.0, -7.0, 0.3)], [10.75, 3, Vector3(-24.5, -7.3, 0.4)]], "duck": [[6.4, 7.4], [8.0, 9.1], [9.75, 10.5], [11.2, 11.9]], "end": 12.30, "push": Vector3(-1.4, 1.6, 0.2)},
	{"at": Vector2(-39.4, 2.3), "up": 5.8, "b": [[6.35, 3, Vector3(-21.0, 1.6, 0.1)], [8.20, 3, Vector3(-22.5, 3.8, 0.3)], [10.15, 3, Vector3(-26.0, 8.6, 0.3)], [11.70, 3, Vector3(-28.8, 8.6, 0.3)]], "duck": [[6.8, 7.95], [8.7, 9.95], [10.6, 11.45], [12.05, 12.6]], "end": 12.92, "push": Vector3(-1.4, -1.6, 0.2)},
	{"at": Vector2(8.2, 16.0), "up": 1.2, "yaw": -2.2, "b": [[1.75, 4, "ship"], [2.75, 4, "ship"], [3.45, 3, "ship"]], "duck": [[3.85, 4.2]], "end": 4.62, "push": Vector3(-0.5, 2.6, 0.6)},
	{"at": Vector2(10.0, 15.7), "up": 1.4, "yaw": -2.2, "b": [[2.00, 4, "ship"], [3.10, 4, "ship"], [4.05, 3, "ship"]], "duck": [[4.55, 4.95]], "end": 5.36, "push": Vector3(0.6, 2.6, 0.6)}]

# ================================================================ the robots. pos = first place, k = kneels, go2 = [from, to, points, knee], fire = [t, rounds, foe | point]
const BAG_L := Vector2(-35.2, -2.0)
const BAG_R := Vector2(-35.2, 2.2)
static func plan() -> Array:
	return [
		# left file (racks 0-5 front to rear), last man first in this list; n = turn at the door
		{"r": 5, "n": 0, "pos": Vector2(-21.4, -1.35), "k": 1.0, "fire": [[6.80, 3, 2], [7.06, 3, 2], [7.90, 2, 1], [8.42, 3, 1], [9.30, 3, 6], [10.10, 2, BAG_L], [10.70, 3, 6], [11.30, 2, 6]], "go2": [12.75, 14.9, [Vector2(-25.5, -1.5), Vector2(-29.6, -1.7)], 0.0]},
		{"r": 4, "n": 1, "pos": Vector2(-21.7, -3.45), "k": 1.0, "fire": [[7.45, 3, 1], [8.10, 2, 1], [8.95, 3, BAG_L], [9.62, 3, 6], [10.40, 3, 6], [11.05, 2, BAG_L], [12.10, 2, 6]]},
		{"r": 3, "n": 2, "pos": Vector2(-22.1, -5.45), "k": 0.0, "fire": [[8.08, 3, 1], [8.80, 3, BAG_L], [9.50, 2, 6], [10.22, 3, 6], [11.00, 3, 6], [11.70, 2, 6]], "go2": [13.0, 15.1, [Vector2(-26.0, -4.5), Vector2(-30.2, -4.1)], 1.0]},
		{"r": 2, "n": 3, "pos": Vector2(-24.0, -7.45), "k": 1.0, "fire": [[9.02, 3, 6], [9.72, 3, BAG_L], [11.95, 3, 6], [12.70, 2, Vector2(-39.0, -4.2)]], "go2": [10.35, 11.75, [Vector2(-29.2, -6.6)], 1.0]},
		{"r": 1, "n": 4, "pos": Vector2(-26.2, -9.35), "k": 0.0, "fire": [[9.90, 3, 6], [10.55, 3, 6], [11.20, 3, Vector2(-38.9, -3.4)], [11.62, 2, 6]], "go2": [12.3, 13.9, [Vector2(-28.7, -9.0), Vector2(-30.7, -8.4)], 0.0]},
		{"r": 0, "n": 5, "pos": Vector2(-30.4, -11.0), "k": 1.0, "fire": [[12.12, 3, 6], [13.0, 2, Vector2(-39.2, -4.6)]]},
		# right file
		{"r": 11, "n": 0, "pos": Vector2(-21.6, 1.15), "k": 1.0, "fire": [[6.72, 3, 3], [7.35, 3, 3], [8.20, 2, BAG_R], [8.90, 3, 3], [9.44, 3, 3], [10.45, 2, 7], [11.15, 3, 7], [11.95, 3, 7]]},
		{"r": 10, "n": 1, "pos": Vector2(-21.7, 3.25), "k": 0.0, "fire": [[7.38, 2, 3], [8.00, 3, 5], [8.72, 3, 5], [9.40, 3, 3], [10.24, 3, 5], [11.40, 2, 7], [12.05, 3, 7]], "go2": [13.1, 15.2, [Vector2(-25.8, 3.1), Vector2(-30.0, 2.7)], 1.0]},
		{"r": 9, "n": 2, "pos": Vector2(-22.1, 5.30), "k": 1.0, "fire": [[8.12, 3, 5], [8.88, 2, 5], [9.62, 3, 5], [10.08, 3, 5], [11.05, 3, 7], [11.70, 3, 7], [12.38, 3, 7]]},
		{"r": 8, "n": 3, "pos": Vector2(-24.0, 7.35), "k": 1.0, "fire": [[8.98, 3, 5], [9.80, 3, 5], [12.12, 3, 7], [12.95, 2, Vector2(-39.0, 4.4)]], "go2": [10.60, 11.95, [Vector2(-28.8, 6.7)], 0.0]},
		{"r": 7, "n": 4, "pos": Vector2(-26.4, 9.35), "k": 1.0, "fire": [[9.98, 3, 5], [10.62, 3, 7], [11.30, 3, 7], [11.88, 2, Vector2(-39.0, 3.6)]], "go2": [12.65, 14.2, [Vector2(-28.5, 9.1), Vector2(-30.4, 8.4)], 1.0]},
		{"r": 6, "n": 5, "pos": Vector2(-30.2, 10.9), "k": 0.0, "fire": [[12.10, 2, 7], [12.72, 3, 7], [13.45, 2, Vector2(-39.2, 4.8)]]}]

static var acts: Array = []
static var rounds: Array = []
static var foeshots: Array = []
static var falls: Array = []
static var guns: Array = []

static func aimpt(q) -> Vector3:
	if q is Vector2:
		return Vector3(q.x, q.y, 0.95)
	var a: Vector2 = FOES[int(q)].at
	return Vector3(a.x, a.y, 1.02)

static func setup() -> void:
	if not acts.is_empty():
		return
	for q: Dictionary in plan():
		acts.append(make(q))
	for n in 3:
		for i in acts.size():
			lay(i)
	for i in acts.size():
		var c: Dictionary = acts[i]
		for j in c.shots.size():
			var t0: float = c.shots[j]
			var m: Dictionary = R.rifle_muzzle(rob(i, t0))
			rounds.append({"t": t0, "i": i, "p": m.p, "d": (m.x as Vector3).normalized(), "y": m.y, "port": m.port, "L": (m.p as Vector3).distance_to(c.mark[j]), "tr": c.tr.has(j), "j": j})
	for i in FOES.size():
		var f: Dictionary = FOES[i]
		var p := foe_up(i, f.end)
		var u: Vector3 = f.push
		falls.append(V.ragdoll(p, {"all": u * 0.30, "chest": u, "sh_l": u * 0.9, "neck": u * 0.8, "crown": u * 0.5}, 2.2, {"tone": 0.45, "fade": 0.22}))
		guns.append(V.toss(V.gun_x(p), u * 0.35 + Vector3(0, 0, 0.8), Vector3(1.5, 3.0 - i % 3, 1.0), 2.0))
		for b: Array in f.b:
			for j in int(b[1]):
				var t0 := float(b[0]) + 0.10 * j
				if t0 >= float(f.end):
					continue
				var a: Vector3 = V.gun_x(foe_up(i, t0)) * Vector3(0.86, 0, 0)
				var ship: bool = b[2] is String
				var e: Vector3
				var n := Vector3.ZERO
				if ship:
					var L := Vector3(lerpf(-8.0, 8.0, FX.hs(i * 7 + j, b[0])), 0.0, D.HB + 0.05)      # rounds strike the belly and the near side
					var X0: Transform3D = state(t0 + 0.08).X
					if i >= 8:
						L = Vector3(lerpf(-1.0, 9.0, FX.hs(i * 7 + j, b[0])), 2.05, D.HB + 1.4)
					e = X0 * L
					n = Vector3(0, 0.9 if i >= 8 else 0.0, 0.2 if i >= 8 else -1.0)
				else:
					e = (b[2] as Vector3) + Vector3(0.6 * sin(j * 2.3 + i), 0.45 * sin(j * 4.1 + i * 2.0), 0.0)
				foeshots.append({"t": t0, "i": i, "a": a, "b": e, "ship": ship, "n": n, "j": j})

static func lay(i: int) -> void:
	var c: Dictionary = acts[i]
	for b: Dictionary in c.bs:
		var m: Dictionary = R.rifle_muzzle(rob(i, b.t))
		var w: Vector3 = b.at - (m.p as Vector3)
		var x: Vector3 = m.x
		var f := w.length() / (w.length() + 1.15)
		b["ay"] = float(b.ay) + f * wrapf(atan2(w.y, w.x) - atan2(x.y, x.x), -PI, PI)
		b["gp"] = float(b.gp) + f * (atan2(w.z, Vector2(w.x, w.y).length()) - asin(clampf(x.z, -1.0, 1.0)))
	G.aimkeys(c)

static func turn_to(a: float, b: float) -> float:
	return a + wrapf(b - a, -PI, PI)

static func make(q: Dictionary) -> Dictionary:
	var s := -1.0 if int(q.r) < 6 else 1.0
	var n: int = q.n
	var o := 0.0 if s < 0.0 else 0.10
	var F := D.rack(q.r)
	var rx := F.origin.x
	var h0 := -s * PI / 2.0
	var aft := -s * PI
	var a0 := 2.18 + 0.05 * n + o * 0.5
	var b0 := a0 + 0.95
	var ga := 3.52 + 0.255 * n + o
	var p1 := Vector2(rx - 0.05, s * 0.58)
	var pos: Vector2 = q.pos
	var pts: Array = [p1, Vector2(-10.2, s * 0.60), Vector2(-15.4, s * 0.64)]
	pts.append(Vector2(-17.6, s * (0.75 + 0.16 * n)))
	if n == 2:
		pts.append(Vector2(-19.6, s * 2.9))
	elif n > 2:      # the outer men swing wide behind those already in place
		pts.append(Vector2(-18.95, s * (3.3 + 0.2 * n - 0.3)))
		pts.append(Vector2(-20.4, s * (5.0 + 0.55 * n)))
		if n > 3:
			pts.append([Vector2(-23.0, s * 9.15), Vector2(-24.4, s * 10.45)][n - 4])
	pts.append(pos)
	var L := 0.0
	for i in pts.size() - 1:
		L += (pts[i] as Vector2).distance_to(pts[i + 1])
	var v := 4.60 + 0.09 * n + 0.04 * sin(n * 2.0 + s)
	var gb := ga + L / v + 0.45
	var bs: Array = []
	var keep: Array = []
	for f: Array in q.fire:      # nobody shoots before he has stopped
		if float(f[0]) < gb + 0.12 or (q.has("go2") and float(f[0]) + 0.25 > float(q.go2[0]) - 0.15 and float(f[0]) < float(q.go2[1]) + 0.12):
			continue
		keep.append(f)
		bs.append({"t": float(f[0]), "n": int(f[1]), "at": aimpt(f[2]), "ay": 0.0, "gp": 0.0})
	var go: Array = [{"a": a0, "b": b0, "n": 3, "ft": "r" if s < 0.0 else "l", "ra": 0.32, "rb": 0.34, "pts": [Vector2(rx, s * 1.36), p1]},
		{"a": ga, "b": gb, "n": int(round((gb - ga) / 0.275)), "ft": "l" if (n + (0 if s < 0.0 else 1)) % 2 == 0 else "r", "ra": 0.50, "rb": 0.42, "pts": pts}]
	var h: Array = [[a0, h0], [b0 - 0.05, aft]]
	var w: Array = [[gb - 0.42, 0.0], [gb - 0.02, 1.0]]
	var k: Array = [[0.0, 0.0]]
	var rel: Array = []
	var mv: Array = [[ga, gb, float(q.k)]]
	if q.has("go2"):
		var e: Array = q.go2
		var P2: Array = [pos] + (e[2] as Array)
		var L2 := 0.0
		for i in P2.size() - 1:
			L2 += (P2[i] as Vector2).distance_to(P2[i + 1])
		go.append({"a": e[0], "b": e[1], "n": maxi(2, int(round((float(e[1]) - float(e[0])) / lerpf(0.36, 0.285, clampf((L2 / (float(e[1]) - float(e[0])) - 1.6) / 2.4, 0.0, 1.0))))), "ft": "r", "ra": 0.46, "rb": 0.42, "pts": P2})
		mv.append([e[0], e[1], float(e[3])])
		w.append_array([[float(e[0]) - 0.18, 1.0], [float(e[0]) + 0.14, 0.0], [float(e[1]) - 0.40, 0.0], [float(e[1]) - 0.03, 1.0]])
		rel.append([float(e[0]) - 0.14, float(e[0]) + 0.18])
	var kn := 0.0
	for j in mv.size():
		var g: Dictionary = go[j + 1]
		var sa: float = g.a
		var e: float = g.b
		var tmp := {"go": [g.duplicate(true)]}
		Q.compile(tmp)
		var hf := 0.0      # where it faces when it stops: the middle of its targets
		var cnt := 0
		var nx: float = mv[j + 1][0] if j + 1 < mv.size() else 99.0
		for b: Dictionary in bs:
			if float(b.t) > e - 0.1 and float(b.t) < nx:
				hf += wrapf(atan2(b.at.y - g.pts[-1].y, b.at.x - g.pts[-1].x) - PI, -PI, PI)
				cnt += 1
		hf = PI + (hf / cnt if cnt > 0 else 0.0)
		if cnt == 0:
			hf = atan2(-g.pts[-1].y * 0.5, -37.0 - g.pts[-1].x)
		h.append([sa - 0.05, h[-1][1]])
		var t := sa + 0.22
		while t < e - 0.44:
			var d := Q.pos(tmp, t + 0.12) - Q.pos(tmp, t - 0.04)
			h.append([t, turn_to(h[-1][1], d.angle())])
			t += 0.14
		h.append([e - 0.03, turn_to(h[-1][1], hf)])
		if kn > 0.0:
			k.append_array([[sa - 0.34, 1.0], [sa + 0.12, 0.0]])
		kn = mv[j][2]
		if kn > 0.0:
			k.append_array([[e - 0.32, 0.0], [e + 0.11, 1.03], [e + 0.22, 1.0]])
	var lk: Array = [[0.0, 0.0], [ga + 0.9, 0.0], [ga + 1.1, 0.40 * s], [ga + 1.6, 0.40 * s], [ga + 1.8, 0.0]]
	if n >= 2:
		lk.append_array([[ga + 2.6, 0.0], [ga + 2.8, -0.55 * s], [gb - 0.7, -0.55 * s], [gb - 0.5, 0.0]])
	var a := {"i": q.r, "n": n, "s": s, "sd": "r" if s < 0.0 else "l", "seed": float(q.r) * 1.7 + 0.4, "go": go, "h": h, "w": w, "k": k, "lo": [[0.0, 0.0]], "sul": [[0.0, 1.0]], "fold": 0.50,
		"hk": [[0.0, 0.0], [a0 + 0.3, 0.0], [b0, 1.0], [13.2, 1.0], [15.2, 0.4]], "look": lk, "lk": [[0.0, -0.10], [3.6, 0.0], [5.0, -0.08]], "ay0": [[0.0, 0.0]], "rel": rel, "bs": bs, "in0": a0, "ga": ga, "gb": gb}
	var mk: Array = []
	for b: Dictionary in bs:
		for i in int(b.n):
			mk.append(b.at + Vector3(0, 0.10 * sin(i * 2.1 + b.t * 9.0), 0.06 * sin(i * 3.7 + b.t * 5.0)))
	a["shots"] = Q.bursts(keep)
	a["mark"] = mk
	a["tr"] = Q.trac(keep)
	G.aimkeys(a)
	var c := Q.compile(a)
	for e: String in ["l", "r"]:      # it starts in the shoes of its rack
		var f: Dictionary = c.pl[e][0]
		var p := F * Vector3(0, -0.14 if e == "l" else 0.14, 0)
		f.s = Vector3(p.x, p.y, 0)
		f.y = F.basis.get_euler().z + (-0.06 if e == "l" else 0.06)
		f["up"] = 0.025
	return H.settle(c)

static func rob(i: int, t: float) -> Dictionary:
	var c: Dictionary = acts[i]
	var X: Transform3D = state(t).X
	c["hu"] = Q.c1(c.hk, t)
	var P := Q.pos(c, t)
	if P.x < H.XT - 1.6 or t > CLEAR:
		return H.man(c, t, {"field": true})
	var inside := 1.0 - R.ss(DOWN + 0.10, DOWN + 0.32, t)      # carried by the flying ship, then on its own feet on whatever the hull does
	var w := 1.0 - R.ss(float(c.in0) - 0.10, float(c.in0) + 0.35, t)
	if w >= 1.0:
		var p := K.rack_pose(0.012 * sin(t * 2.3 + i))
		p.root = X * D.rack(c.i)
		return p
	var f := H.man(c, t, {})
	# the landing goes through the knees
	var d := t - DOWN - 0.03
	if d > 0.0 and d < 1.2:
		var a: Vector3 = f.pel
		f.pel.z -= 0.13 * exp(-pow((d - 0.14) / 0.12, 2.0)) - 0.02 * exp(-pow((d - 0.42) / 0.10, 2.0))
		f.cpitch = float(f.cpitch) - 0.12 * exp(-pow((d - 0.17) / 0.13, 2.0))
		f.hpitch = float(f.hpitch) - 0.10 * exp(-pow((d - 0.21) / 0.13, 2.0))
		H.arms(f, c, t, 0.0)
	if w > 0.0:
		f = H.into(f, K.rack_pose(), w, 1.0 - R.ss(float(c.in0) + 0.0, float(c.in0) + 0.5, t))
	f.root = X * (f.root as Transform3D)
	if inside >= 1.0:
		return f
	var g := H.man(c, t, {"X": Transform3D(Basis(Vector3(0, 1, 0), -asin(clampf(X.basis.x.z, -0.2, 0.2))), Vector3(0, 0, X.origin.z)), "ramp": state(t).ramp})
	if inside > 0.0:
		g.root = (g.root as Transform3D).interpolate_with(f.root, inside)
		for k in ["pel", "cpitch", "hpitch", "rp", "rd", "ru"]:
			g[k] = lerp(g[k], f[k], inside)
	return g

static func squad(t: float) -> Array:
	setup()
	var g := ground(t)
	var o: Array = []
	for i in acts.size():
		var p := rob(i, t)
		p["root"] = Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)) * (p.root as Transform3D)
		o.append(p)
	return o

# ================================================================ the enemy
static func foe_up(i: int, t: float) -> Dictionary:
	var f: Dictionary = FOES[i]
	var u := R.ss(float(f.up), float(f.up) + 0.35, t)
	for q: Array in f.duck:
		u = minf(u, 1.0 - R.ss(float(q[0]), float(q[0]) + 0.20, t) * (1.0 - R.ss(float(q[1]) - 0.30, q[1], t)))
	var yaw: float = f.get("yaw", 0.0)
	var pit := 0.0
	var k := 0.0
	for b: Array in f.b:
		var to: Vector3 = b[2] if b[2] is Vector3 else (state(clampf(t, float(b[0]) - 0.35, float(b[0]) + 0.5)).X as Transform3D).origin + Vector3(0, 0, 3.6)
		var a := to - Vector3(f.at.x, f.at.y, 1.0)
		var w := R.ss(float(b[0]) - 0.35, float(b[0]) - 0.05, t)
		yaw = yaw + wrapf(atan2(a.y, a.x) - yaw, -PI, PI) * w
		pit = lerpf(pit, clampf(atan2(a.z, Vector2(a.x, a.y).length()), -0.15, 0.55), w)
		for j in int(b[1]):
			var d := t - float(b[0]) - 0.10 * j
			if d >= 0.0 and d < 0.4:
				k += exp(-d / 0.05)
	return G.kneel(u, f.at, yaw, k, pit)

static func foe(i: int, t: float) -> Dictionary:
	var d := t - float(FOES[i].end)
	if d < 0.0:
		return foe_up(i, t)
	var p := V.at(falls[i], d)
	V.put_gun(p, V.at_x(guns[i], d))
	return p

# ================================================================ scenery
const BAGS := [[-34.9, -6.3, -0.2, -1.0], [-34.9, 0.1, 6.3, -1.0], [-38.7, -3.0, -1.0, -1.0], [-38.7, 1.3, 3.3, -1.0], [8.9, 14.9, 14.9, 0.0]]      # x, y from, y to, side of the wings
const WALLS := [[-22.55, -3.45, 0.20, 0.75, 0.80], [-22.95, 5.30, 0.20, 0.78, 0.82], [-24.85, -7.45, 0.20, 0.80, 0.80], [-24.85, 7.35, 0.20, 0.72, 0.84], [-27.25, 9.50, 0.20, 0.70, 0.78], [-31.25, -10.9, 0.20, 0.80, 0.82], [-30.05, -6.6, 0.20, 0.72, 0.80], [9.1, 14.6, 1.9, 0.20, 0.82]]

static func scenery(S: Array, T: Dictionary) -> void:
	for q: Array in WALLS:
		R.block(S, T, Vector3(q[0], q[1], float(q[4]) * 0.5), Vector3(q[2], q[3], float(q[4]) * 0.5))
	for q: Array in BAGS:
		var n := int(round((float(q[2]) - float(q[1])) / 0.51))
		for r in 5:
			var m := n - (r % 2) - (1 if r == 4 else 0)
			for j in m:
				var h := fposmod(sin(j * 12.9 + r * 78.2 + float(q[1]) * 3.1) * 43758.5, 1.0)
				G.bag(S, T, Vector3(float(q[0]) + 0.05 * (h - 0.5), float(q[1]) + 0.255 + 0.51 * (j + 0.5 * (r % 2) + (0.5 if r == 4 else 0.0)), 0.090 + 0.172 * r), G.SAND if h > 0.45 else G.SAND2)
			if r < 4 and n > 0:
				for e: float in [0.0, 1.0]:
					for j in (2 if r < 2 else 1):
						G.bag(S, T, Vector3(float(q[0]) + float(q[3]) * (0.34 + 0.51 * j - 0.12 * (r % 2)), lerpf(float(q[1]) - 0.02, float(q[2]) + 0.02, e), 0.090 + 0.172 * r), G.SAND2 if (j + r) % 2 == 0 else G.SAND, true)

static func props(S: Array, T: Dictionary, t: float) -> void:
	setup()
	var first := S.size()
	scenery(S, T)
	for i in FOES.size():
		V.build(S, T, foe(i, t))
	var g := ground(t)
	R._move(S, first, S.size(), Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)))
	H.shade(S, scene(t))

# ================================================================ fire and dust
const VT := 95.0
static func effects(S: Array, T: Dictionary, t: float) -> void:
	setup()
	if FX.layered:      # the top picture is laid over the first: what stands in front of a robot must be in it too
		var n0 := S.size()
		scenery(S, T)
		for i in FOES.size():
			V.build(S, T, foe(i, t))
		var g0 := ground(t)
		R._move(S, n0, S.size(), Transform3D(Basis.IDENTITY, Vector3(-g0.x, -g0.y, 0)))
	var st := scene(t)
	H.ship(S, st)
	FX.downwash(S, T, t, scene, ground, 1.0)
	FX.thump(S, T, st, t - DOWN, 1.2)
	var g := ground(t)
	for nm: String in GUNS:
		var times: Array = []
		var at: Array = []
		for b: Array in GUNS[nm].b:
			for j in int(b[1]):
				times.append(float(b[0]) + 0.10 * j)
				at.append((b[2] if b[2] is Vector3 else aimpt(b[2]) - Vector3(0, 0, 0.35)) + Vector3(0.8 * sin(j * 2.6 + b[0]), 0.55 * sin(j * 4.3 + b[0] * 3.0), 0.0))
		FX.cannon(S, T, t, times, func(t0, i): return FX.muzzle(scene(t0), nm, i), func(t0, i): return (at[i] as Vector3) - Vector3(ground(t0).x, ground(t0).y, 0), ground)
	var first := S.size()
	var pt := M.part(S, 8)
	for s: Dictionary in rounds:
		var d := t - float(s.t)
		if d < 0.0 or d > 1.2:
			continue
		var p: Vector3 = s.p
		var x: Vector3 = s.d
		var L: float = s.L
		if d < 0.03:
			R.puff(pt, p + x * 0.03, 0.045, Color(1.0, 0.36, 0.14, 0.50))
		if d < 0.34:
			var u := d / 0.34
			for j in 2:
				R.puff(pt, p + x * (0.06 + (0.12 + 0.12 * j) * sqrt(u)) + Vector3(0, 0, 0.02 + 0.12 * u), 0.032 + 0.055 * sqrt(u), Color(0.80, 0.82, 0.84, 0.13 * (1.0 - u)))
		if s.tr:
			var a := 0.12 + VT * d
			if a < L:
				R.streak(pt, T, p + x * a, p + x * minf(L, a + 1.9), 0.013)
		G.soft(pt, p + x * L, d - L / VT, 0.17, Vector3(0.22, 0, 0.12), 0.42, 0.17)
		if d < 0.7 and int(s.j) % 2 == 0:
			var hh := float((int(s.j) * 37) % 11) / 11.0
			var c := R.bounce(s.port, (s.y as Vector3) * (1.35 + 0.5 * hh) + Vector3(0, 0, 1.25 + 0.45 * hh), d, 0.008, 0.42, 0.32, hh * 6.0)
			M.cyl(pt, T, c[0], c[1], 0.0085, 0.028, 4, R.flat(Color8(196, 150, 70)), {"edge": false})
	for s: Dictionary in foeshots:
		var d := t - float(s.t)
		if d < 0.0 or d > 0.8:
			continue
		var p: Vector3 = s.a
		var x := ((s.b as Vector3) - p).normalized()
		var L := p.distance_to(s.b)
		if d < 0.045:
			R.puff(pt, p + x * 0.06, 0.13, Color(1.0, 0.80, 0.38, 0.55))
			R.puff(pt, p + x * 0.04, 0.06, Color(1.0, 0.97, 0.82, 0.9))
		var a := VT * d
		if a < L:
			M.cyl(pt, T, p + x * (a + minf(L, a + 1.6)) * 0.5, x, 0.013, (minf(L, a + 1.6) - a) * 0.5, 4, R.flat(Color8(250, 238, 150)), {"edge": false})
		elif s.ship:
			FX.ricochet(S, T, s.b, (s.n as Vector3).normalized(), d - L / VT, int(s.j) + int(s.i) * 5)
		else:
			G.soft(pt, s.b, d - L / VT, 0.20, Vector3(0.15, 0, 0.25), 0.5, 0.18)
	for c: Dictionary in acts:
		for k: String in ["l", "r"]:
			for q: Dictionary in c.pl[k]:
				if float(q.u) < 1e5 and float(q.v1) > 2.6 and (q.s as Vector3).x < H.XT and t > float(q.u) - 0.04 and t < float(q.u) + 0.32:
					G.soft(pt, (q.s as Vector3) + R.fwd(q.y, 0) * 0.12, t - float(q.u) + 0.04, 0.10, -R.fwd(q.y, 0) * 0.12, 0.34, 0.13)
	for i in FOES.size():
		var d := t - float(FOES[i].end)
		if d > 0.0 and d < 1.6:
			V.hurt(S, T, (falls[i][0].pel as Vector3) + Vector3(0.1, 0, 0.45), (FOES[i].push as Vector3).normalized() * -0.4 + Vector3(0, 0, 0.3), d, 0.7, i + 2)
			V.thud(S, (V.at(falls[i], 0.7).pel as Vector3) * Vector3(1, 1, 0), d - 0.55, 0.30, 0.8)
	R._move(S, first, S.size(), Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)))
