extends RefCounted
## Clearing a trench with a corner. Stacked on one knee along the lip; the first goes in and shoots the man in front of him, the second lands behind and shoots over his
## shoulder; they roll up to the corner, a soldier comes round it and is kicked off his feet; number one swings round the corner and clears the second leg, number two on
## his shoulder. One stays up and covers along the top; the last man in watches the rear and climbs out backwards up the cut steps, gun on the way they came. One-shot.
## World: the trench floor is z = 0 (so the ground rules of the checker hold); the bank behind it is H high; the near side is cut away down to a row of bags.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const M = R.M
const Q = preload("squad_patrol.gd")
const V = preload("../victims.gd")
const W = preload("squad_wedge.gd")
const E = preload("squad_encircle.gd")
const Bt = preload("battle_18.gd")
const Kick = preload("kick.gd")
const LEN := 8.0
const H := 1.30
const HP := PI / 2
const Y0 := -1.05               # foot of the bank
const X1 := 1.30                # first leg | second leg
const X2 := 3.45
const NB := -2.02               # back of the notch with the steps
const AIR := 0.56
const UP0 := 0.52               # speed upward when they step off
const KT := 3.34                # kick clip starts
const HIT := KT + 0.37

static var acts: Array = []
static var rounds: Array = []
static var fall: Array = []
static var tread: Array = []    # [x from, x to, height]

static func info() -> Dictionary:
	return {"title": "Squad: trench clearing", "len": LEN, "loop": false, "cw": 124, "ch": 78, "px": 0.5, "py": 0.745}

static func ground(t: float) -> Vector2:
	return Vector2(lerpf(-2.45, -0.55, R.ss(2.7, 5.9, t)), 0)

# ================================================================ the squad
## top = place on the lip; off = steps off; land = where it comes down; hd0 / hd1 = heading before and after the drop
static func cast() -> Array:
	var e0 := Vector3(-0.10, 0.45, 1.10)
	var e1 := Vector3(1.55, 0.78, 1.12)
	var e3 := Vector3(2.62, -4.10, 1.00)
	return [
		{"top": Vector2(-3.42, -1.62), "off": 0.62, "land": Vector2(-2.80, -0.40), "hd0": 0.75, "hd1": 0.0,
			"go": [mv(1.66, 2.80, 2, "r", [Vector2(-2.80, -0.40), Vector2(-2.00, -0.62), Vector2(-1.05, -0.62)]), mv(4.42, 5.72, 4, "l", [Vector2(-1.05, -0.62), Vector2(0.60, -0.62), Vector2(1.75, -0.62), Vector2(1.95, -1.55)]), mv(5.82, 6.80, 2, "l", [Vector2(1.95, -1.55), Vector2(1.90, -2.65)])],
			"h": [[4.80, 0.0], [5.50, -HP]], "fire": [[1.34, 3, e0], [5.44, 3, e3], [6.30, 2, Vector3(2.5, -9.0, 1.0)]],
			"ay0": [[2.20, 4.40, 0.0, -0.02], [7.0, 7.9, 0.06, 0.0]]},
		{"top": Vector2(-4.34, -1.60), "off": 1.14, "land": Vector2(-3.75, 0.36), "hd0": 1.15, "hd1": 0.0,
			"go": [mv(2.16, 3.26, 5, "l", [Vector2(-3.75, 0.36), Vector2(-2.30, 0.36), Vector2(-1.00, 0.22), Vector2(0.12, 0.05)]), mv(5.75, 7.10, 4, "l", [Vector2(0.12, 0.05), Vector2(1.20, -0.20), Vector2(2.20, -0.35), Vector2(2.75, -1.00)])],
			"h": [[6.05, 0.0], [6.90, -HP]], "fire": [[1.98, 3, e1], [4.40, 2, Vector3(2.90, 0.55, 0.16)], [7.22, 2, Vector3(2.9, -8.0, 1.0)]], "ay0": [[2.45, 4.20, 0.0, 0.0]]},
		{"top": Vector2(-5.26, -1.64), "off": 2.02, "land": Vector2(-4.60, -0.12), "hd0": 1.25, "hd1": 0.0,
			"go": [mv(2.88, 4.55, 5, "l", [Vector2(-4.60, -0.12), Vector2(-3.10, 0.74), Vector2(-1.95, 0.78)]), mv(5.95, 6.95, 2, "l", [Vector2(-1.95, 0.78), Vector2(-1.25, 0.74)])],
			"h": [], "fire": [], "ay0": [[2.5, 4.5, 0.0, -0.50], [4.6, 5.80, 0.0, -0.10], [6.2, 7.9, 0.10, -0.25]], "k": [[4.62, 0.0], [5.02, 1.0], [5.42, 1.0], [5.80, 0.0]]},
		{"top": Vector2(-6.18, -1.62), "off": 2.80, "land": Vector2(-5.70, 0.42), "hd0": 1.15, "hd1": 0.0,
			"go": [mv(3.62, 5.00, 5, "l", [Vector2(-5.70, 0.42), Vector2(-4.20, 0.66), Vector2(-3.55, 0.70)])],
			"ex": [[5.06, 5.24, "r"], [5.26, 5.44, "l"], [5.46, 5.64, "r"], [5.66, 5.84, "l"]],
			"h": [[5.04, 0.0], [5.80, PI]], "fire": [[6.55, 2, Vector3(-12.0, 0.9, 1.0)]], "ay0": [[3.4, 4.90, 0.48, -0.60], [5.02, 5.50, 0.30, -0.80], [6.0, 6.2, 0.0, 0.0]], "k": [[5.95, 0.0], [6.35, 1.0]]},
		{"bank": true, "at": Vector2(-2.60, -3.10),
			"go": [mv(1.25, 2.75, 5, "l", [Vector2(-2.60, -3.10), Vector2(-0.60, -3.10)]), mv(4.05, 5.35, 4, "r", [Vector2(-0.60, -3.10), Vector2(0.72, -3.10)])],
			"h": [], "fire": [[3.28, 3, Vector3(14.0, -3.8, H + 1.0)], [3.84, 2, Vector3(14.0, -2.4, H + 1.0)], [5.72, 3, Vector3(14.0, -4.6, H + 1.0)], [7.05, 2, Vector3(14.0, -3.2, H + 1.0)]], "ay0": [], "k": [[-1.0, 0.0], [5.35, 0.0], [5.62, 1.0]]},
		{"top": Vector2(-7.02, -1.62), "off": 3.24, "land": Vector2(-6.95, -0.35), "hd0": 2.0, "rear": true, "hd1": PI,
			"go": [mv(4.20, 6.05, 6, "r", [Vector2(-6.95, -0.35), Vector2(-4.60, -0.45), Vector2(-3.20, -0.88), Vector2(-2.50, -1.50)]), mv(6.05, 7.62, 6, "l", [Vector2(-2.50, -1.50), Vector2(-0.10, -1.52)], 1.6, 0.10)],
			"h": [], "fire": [[3.98, 2, Vector3(-14.0, -0.5, 1.0)], [5.10, 2, Vector3(-14.0, 0.2, 1.0)], [6.62, 2, Vector3(-14.0, -1.2, 1.3)]], "ay0": [[7.1, 7.9, 0.10, -0.08]]}]

static func mv(a: float, b: float, n: int, ft: String, P: Array, v0 := 0.0, ra := 0.34) -> Dictionary:
	return {"a": a, "b": b, "n": n, "ft": ft, "ra": ra, "rb": 0.36, "pts": P, "v0": v0}

static func make(q: Dictionary, i: int) -> Dictionary:
	var c := {"seed": i * 1.9 + 0.5, "go": q.go, "w": [[-9.0, 1.0]], "ay0": q.ay0, "hu": 0.6}
	if q.has("ex"):
		c["ex"] = q.ex
	c["k"] = q.get("k", [[-9.0, 0.0]])
	if q.has("bank"):
		c["bank"] = true
		c["h"] = [[-9.0, 0.0]] + q.h
	else:
		var off: float = q.off
		c["off"] = off
		c["tl"] = off + AIR
		c["h"] = [[-9.0, q.hd1]] + q.h
		var lip := (q.top as Vector2) + Vector2(cos(q.hd0), sin(q.hd0)) * 0.42
		c["top"] = Q.compile({"seed": i * 1.9, "w": [[-9.0, 1.0]], "h": [[-9.0, q.hd0]], "k": [[-9.0, 1.0], [off - 0.60, 1.0], [off - 0.22, 0.0]], "ay": [[0.0, 0.70], [off - 0.6, 0.70], [off, 0.2]] if q.has("rear") else [[0.0, 0.10], [off - 0.5, 0.0]], "gp": [[0.0, -0.12], [off, -0.16]] if q.has("rear") else [[0.0, -0.66], [off - 0.42, -0.66], [off, -0.40]],
			"go": [{"a": off - 0.46, "b": off, "n": 2, "ft": "r", "ra": 0.22, "rb": 0.0, "pts": [q.top, lip]}]})
	W.arm(c, q.fire)
	return Q.compile(c)

static func setup() -> void:
	if not acts.is_empty():
		return
	var cs := cast()
	for i in 6:
		acts.append(make(cs[i], i))
	# the steps are cut where its feet come down
	var P: Array = []
	for k: String in ["l", "r"]:
		for s: Dictionary in acts[5].pl[k]:
			if float(s.d) > 6.07 and s.s.x < -0.45:
				P.append(s.s.x)
	P.sort()
	var n := P.size()
	tread.append([-3.02, float(P[0]) - 0.24, 0.0])      # the way in is level
	for j in n:
		var a: float = P[j] - 0.24 if j == 0 else (P[j] + P[j - 1]) * 0.5
		var b: float = P[j] + 0.24 if j == n - 1 else (P[j] + P[j + 1]) * 0.5
		tread.append([a, b, H * float(j + 1) / float(n + 1)])
	for j in 4:
		var end: float = ENDS[j]
		fall.append(W.drop(foe(j, end - 0.001), PUSH[j], 0.62 if j == 2 else 0.30))
	W.lay_all(acts, one)
	rounds = W.shotlist(acts, one)

## Height of the ground.
static func gz(x: float, y: float) -> float:
	if y > Y0 - 0.02 or x > X1:
		return 0.0
	if y > NB and not tread.is_empty() and x > float(tread[0][0]) and x < float(tread[-1][1]):
		for q: Array in tread:
			if x <= float(q[1]):
				return q[2]
	return H

static func one(i: int, t: float) -> Dictionary:
	var c: Dictionary = acts[i]
	var d: Dictionary
	if c.has("off") and t < float(c.off):
		d = Q.actor(c.top, t)
		d.root.origin.z = H
		return d
	if c.has("off") and t < float(c.tl):
		return air(c, t)
	d = Q.actor(c, t)
	if c.has("bank"):
		d.root.origin.z = H
	elif c.has("off"):
		dip(d, c, t - float(c.tl))
	if i == 5 and t > 5.0:
		climb(d, c, t)
	if i == 1 and t > KT and t < KT + Kick.LEN:
		var k := Kick.pose(t - KT)
		var X: Transform3D = d.root
		d = R.mix(k, d, R.ss(0.60, 0.92, t - KT)) if t < KT + 0.92 else d
		if t < KT + 0.92:
			for q in ["fl", "fr", "flyaw", "fryaw", "flpitch", "frpitch", "cl", "cr"]:
				d[q] = k[q]
			if k.has("kr"):
				d["kr"] = k.kr
		d.root = X
	return d

## The landing: legs give, chest goes forward over them, the gun never leaves the eye.
static func dip(d: Dictionary, c: Dictionary, u: float) -> void:
	if u > 0.75:
		return
	var s: float = R.curve([[0.0, 0.0], [0.10, 1.0, "o"], [0.20, 0.94], [0.62, 0.0]], u)
	d.pel = (d.pel as Vector3) + Vector3(0.05, 0, -0.31) * s
	d.cpitch = float(d.cpitch) - 0.22 * s
	d.ppitch = float(d.ppitch) - 0.16 * s
	var rd: Vector3 = d.rd
	R.sight(d, rd + Vector3(0, 0, -0.10 * s), 0.016 * Q.kicks(c.shots, u + float(c.tl), 0.04))

## From the lip to the floor: a step off, half a second of falling with the legs reaching down, rifle on the target throughout.
static func air(c: Dictionary, t: float) -> Dictionary:
	var a0: float = c.off
	var a1: float = c.tl
	var s := (t - a0) / (a1 - a0)
	var A := Q.actor(c.top, a0)
	var Z := Q.actor(c, a1)
	var d := R.mix(A, Z, R.ss(0.0, 1.0, s))
	var P0: Vector3 = (A.root as Transform3D) * (A.pel as Vector3) + Vector3(0, 0, H)
	var P1: Vector3 = (Z.root as Transform3D) * (Z.pel as Vector3)
	var u := t - a0
	var T1 := a1 - a0
	var vz := (P1.z - P0.z) / T1 + 4.905 * T1
	var p := P0.lerp(P1, s)
	p.z = P0.z + vz * u - 4.905 * u * u
	var h0: float = (A.root as Transform3D).basis.get_euler().z
	var h1: float = (Z.root as Transform3D).basis.get_euler().z
	var yaw := lerp_angle(h0, h1, R.ss(0.05, 0.95, s))
	var X := Transform3D(Basis(Vector3(0, 0, 1), yaw), Vector3(p.x, p.y, 0))
	d.root = X
	d.pel = Vector3(0, 0, p.z)
	d.erase("cl")
	d.erase("cr")
	d.erase("pins")
	for k: String in ["l", "r"]:
		var w0: Vector3 = (A.root as Transform3D) * (A["f" + k] as Vector3) + Vector3(0, 0, H) - P0
		var w1: Vector3 = (Z.root as Transform3D) * (Z["f" + k] as Vector3) - P1
		var m := (w0 + w1) * 0.5 + X.basis * Vector3(0.20 if k == "l" else 0.02, 0, 0) + Vector3(0, 0, 0.17 if k == "l" else 0.26)
		var v := w0.lerp(m, s).lerp(m.lerp(w1, s), s)      # drawn up on the way, reaching for the floor at the end
		var w := X.affine_inverse() * (p + v)
		d["f" + k] = w
		d["f" + k + "yaw"] = lerp_angle(float(A["f" + k + "yaw"]), float(Z["f" + k + "yaw"]), s)
		d["f" + k + "pitch"] = lerpf(float(A["f" + k + "pitch"]), 0.0, R.ss(0.3, 1.0, s)) - 0.45 * sin(PI * s)
		d.erase("k" + k)
		d["k" + k] = Vector3(1, -0.12 if k == "l" else 0.14, 0.2)
	d.cpitch = float(d.cpitch) + 0.10 * sin(PI * s)
	var g0: Vector3 = (A.root as Transform3D).basis * (A.rd as Vector3)
	var g1: Vector3 = (Z.root as Transform3D).basis * (Z.rd as Vector3)
	Q.legs(d)
	var gd := X.basis.transposed() * (g0.slerp(g1, R.ss(0.0, 0.85, s)) if g0.angle_to(g1) < 2.6 else (X.basis * Vector3(cos(0.45 * sin(PI * s)), 0, -sin(0.45 * sin(PI * s)))))
	if g0.angle_to(g1) < 2.6 and g0.z < -0.25:      # no target yet: the muzzle stays down while it swings past the man ahead
		var w := X.basis * gd + Vector3(0, 0, -0.75 * sin(PI * s))
		gd = X.basis.transposed() * w.normalized()
	R.sight(d, gd, 0.0)
	return d

## Feet and hips follow the ground: a foot in the air climbs early, the hips ride between the two.
static func climb(d: Dictionary, c: Dictionary, t: float) -> void:
	var z := {}
	for k: String in ["l", "r"]:
		z[k] = footz(c, k, t)
	var up: float = 0.0
	for j in 7:      # the hips even the steps out
		var tt := t + (j - 3) * 0.06
		up += (footz(c, "l", tt) + footz(c, "r", tt)) / 14.0
	for k: String in ["l", "r"]:
		d["f" + k] = (d["f" + k] as Vector3) + Vector3(0, 0, z[k])
	for k in d.get("pins", {}):
		d.pins[k] = (d.pins[k] as Vector3) + Vector3(0, 0, z[k.right(1)])
	d.pel = (d.pel as Vector3) + Vector3(0, 0, up)
	Q.legs(d)
	R.sight(d, d.rd, 0.016 * Q.kicks(c.shots, t, 0.04))

static func footz(c: Dictionary, k: String, t: float) -> float:
	var P: Array = c.pl[k]
	for i in P.size():
		if t <= float(P[i].u):
			var b := gz(P[i].s.x, P[i].s.y)
			if t >= float(P[i].d) or i == 0:
				return b
			var a := gz(P[i - 1].s.x, P[i - 1].s.y)
			var s := (t - float(P[i - 1].u)) / (float(P[i].d) - float(P[i - 1].u))
			return lerpf(a, b, R.ss(0.0, 0.62, s)) + 0.10 * absf(b - a) / 0.3 * sin(PI * s)
	return gz(P[-1].s.x, P[-1].s.y)

static func squad(t: float) -> Array:
	setup()
	var g := ground(t)
	var o: Array = []
	for i in acts.size():
		var d := one(i, t)
		d.root = Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)) * (d.root as Transform3D)
		o.append(d)
	return o

# ================================================================ the enemy
const ENDS := [1.42, 2.06, HIT, 5.48]
const PUSH := [Vector3(1.3, 1.1, 0.2), Vector3(1.3, 1.0, 0.2), Vector3(3.2, 0.7, 0.7), Vector3(0.1, -1.8, 0.2)]
const MEN := [
	[Vector2(-0.10, 0.45), 0.30, [[0.95, 1.45, 2.60, 1]]],
	[Vector2(1.55, 0.78), 2.60, [[1.05, 1.55, PI, 1]]],
	[Vector2(2.25, -2.10), 1.60, [[2.35, 2.75, 1.70, 1, Vector2(2.08, -1.35)], [2.80, 3.20, 2.10, 1, Vector2(1.90, -0.62)], [3.24, 3.62, 2.95, 1, Vector2(1.71, 0.05)]]]]

static func foe(i: int, t: float) -> Dictionary:
	if t >= float(ENDS[i]) and fall.size() > i:
		return W.fallen(fall[i], t - float(ENDS[i]))
	if i == 3:
		var u := R.ss(4.6, 5.0, t)
		return Bt.kneel(u, Vector2(2.62, -4.10), HP - 0.08, recoil(3, t))
	var d := E.turner(MEN[i], t, i)
	d.rp = (d.rp as Vector3) - (d.rd as Vector3) * 0.02 * recoil(i, t)
	return d

const SHOTS := [[], [1.62, 1.72, 1.82, 1.92], [], [5.10, 5.20, 5.30]]
static func recoil(i: int, t: float) -> float:
	var k := 0.0
	for s: float in SHOTS[i]:
		if t >= s and t < s + 0.4:
			k += exp(-(t - s) / 0.05)
	return k

# ================================================================ the ground
const GRASS := Color8(110, 126, 106)
const LIPC := Color8(88, 80, 58)
const EARTH := Color8(84, 70, 51)
const EARTH2 := Color8(68, 57, 42)
const FLOOR := Color8(104, 92, 72)
const FLOOR2 := Color8(92, 81, 63)
const WOOD := Color8(122, 103, 74)
const WOOD2 := Color8(106, 88, 62)
const SEAM := Color8(52, 42, 30)
const SHADE := Color(0.03, 0.04, 0.03, 0.38)

static func quad(pt: Dictionary, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, n := Vector3.ZERO) -> void:
	pt.dec.append({"k": "poly", "w": PackedVector3Array([a, b, c, d]), "col": col, "n": n})

static func rnd(a: float) -> float:
	return fposmod(sin(a * 12.9898) * 43758.5453, 1.0)

## Boarded wall from (a) to (b) between two heights, face toward n.
static func boards(pt: Dictionary, a: Vector2, b: Vector2, z0: float, z1: float, n: Vector3) -> void:
	var off := Vector2(n.x, n.y)
	var p := func(q: Vector2, z: float, o: float) -> Vector3: return Vector3(q.x + off.x * o, q.y + off.y * o, z)
	quad(pt, p.call(a, z0, 0), p.call(b, z0, 0), p.call(b, z1, 0), p.call(a, z1, 0), EARTH, n)
	var rows := int(round((z1 - z0 - 0.14) / 0.20))
	for r in rows:
		var za := z0 + 0.02 + 0.20 * r
		quad(pt, p.call(a, za, 0.02), p.call(b, za, 0.02), p.call(b, za + 0.165, 0.02), p.call(a, za + 0.165, 0.02), WOOD if (r % 2) == 0 else WOOD2, n)
	var L := a.distance_to(b)
	var m := maxi(1, int(round(L / 1.15)))
	for j in m + 1:
		var c := a.lerp(b, clampf(j / float(m), 0.06 / maxf(L, 0.2), 1.0 - 0.06 / maxf(L, 0.2)))
		var e := (b - a).normalized() * 0.055
		quad(pt, p.call(c - e, z0, 0.05), p.call(c + e, z0, 0.05), p.call(c + e, z1 + 0.05, 0.05), p.call(c - e, z1 + 0.05, 0.05), SEAM if j % 2 == 0 else EARTH2, n)

static func terrain(S: Array) -> void:
	var pt := M.part(S, -2)
	var U := Vector3(0, 0, 1)
	var F := Vector3(0, 1, 0)
	var xa := -19.0
	var yb := -17.0
	# floor, both legs
	quad(pt, Vector3(xa, Y0, 0.001), Vector3(X2, Y0, 0.001), Vector3(X2, 1.22, 0.001), Vector3(xa, 1.22, 0.001), FLOOR, U)
	quad(pt, Vector3(X1, yb, 0.001), Vector3(X2, yb, 0.001), Vector3(X2, Y0, 0.001), Vector3(X1, Y0, 0.001), FLOOR, U)
	for j in 46:      # ragged cut toward the camera
		var x := xa + 0.5 * j
		if x + 0.5 <= X2 + 0.1:
			quad(pt, Vector3(x, 1.18, 0.002), Vector3(x + 0.5, 1.18, 0.002), Vector3(x + 0.42, 1.26 + 0.16 * rnd(j + 1.0), 0.002), Vector3(x + 0.10, 1.26 + 0.14 * rnd(j + 9.0), 0.002), FLOOR2, U)
	for j in 90:
		var q := Vector2(lerpf(xa, X2, rnd(j + 3.1)), lerpf(Y0 + 0.1, 1.1, rnd(j * 2.0 + 7.7)))
		var r := 0.05 + 0.10 * rnd(j + 21.0)
		quad(pt, Vector3(q.x - r, q.y, 0.003), Vector3(q.x, q.y - r * 0.6, 0.003), Vector3(q.x + r, q.y, 0.003), Vector3(q.x, q.y + r * 0.6, 0.003), FLOOR2, U)
	# duckboards
	for j in 62:
		var x := xa + 0.36 * j + 0.05 * rnd(j)
		if x + 0.20 < X2 - 0.5:
			quad(pt, Vector3(x, -0.42, 0.012), Vector3(x + 0.23, -0.42, 0.012), Vector3(x + 0.23, 0.46, 0.012), Vector3(x, 0.46, 0.012), WOOD2 if rnd(j + 0.5) > 0.35 else Color8(112, 97, 72), U)
	for j in 44:
		var y := -0.95 - 0.36 * j
		quad(pt, Vector3(1.95, y - 0.23, 0.012), Vector3(2.83, y - 0.23, 0.012), Vector3(2.83, y, 0.012), Vector3(1.95, y, 0.012), WOOD2 if j % 3 > 0 else Color8(112, 97, 72), U)
	# the bank: top in three pieces round the notch, then its faces
	var na: float = tread[0][0]
	var nb: float = tread[-1][1]
	for q: Array in [[xa, na, yb, Y0], [na, nb, yb, NB], [nb, X1, yb, Y0]]:
		quad(pt, Vector3(q[0], q[2], H), Vector3(q[1], q[2], H), Vector3(q[1], q[3], H), Vector3(q[0], q[3], H), GRASS, U)
	for q: Array in [[xa, na, Y0], [na, nb, NB], [nb, X1, Y0]]:      # trodden earth along the lip
		quad(pt, Vector3(q[0], float(q[2]) - 0.20, H + 0.002), Vector3(q[1], float(q[2]) - 0.20, H + 0.002), Vector3(q[1], q[2], H + 0.002), Vector3(q[0], q[2], H + 0.002), LIPC, U)
	quad(pt, Vector3(X1 - 0.20, yb, H + 0.002), Vector3(X1, yb, H + 0.002), Vector3(X1, Y0, H + 0.002), Vector3(X1 - 0.20, Y0, H + 0.002), LIPC, U)
	for j in 110:
		var q := Vector2(lerpf(xa, X1 - 0.3, rnd(j + 40.0)), lerpf(yb + 0.2, NB - 0.1, rnd(j * 3.0 + 2.0)))
		var r := 0.03 + 0.06 * rnd(j + 5.0)
		quad(pt, Vector3(q.x - r, q.y, H + 0.003), Vector3(q.x, q.y - r, H + 0.003), Vector3(q.x + r, q.y, H + 0.003), Vector3(q.x, q.y + r, H + 0.003), Color8(98, 114, 95), U)
	boards(pt, Vector2(xa, Y0), Vector2(na, Y0), 0.0, H, F)
	boards(pt, Vector2(na, NB), Vector2(na, Y0), 0.0, H, Vector3(1, 0, 0))
	boards(pt, Vector2(nb, Y0), Vector2(X1, Y0), 0.0, H, F)
	boards(pt, Vector2(X1, yb), Vector2(X1, Y0), 0.0, H, Vector3(1, 0, 0))
	var z0 := 0.0
	for q: Array in tread:
		var z: float = q[2]
		if z < 0.01:
			quad(pt, Vector3(q[0], NB, 0.002), Vector3(q[1], NB, 0.002), Vector3(q[1], Y0, 0.002), Vector3(q[0], Y0, 0.002), FLOOR2, U)
			quad(pt, Vector3(q[0], NB, 0), Vector3(q[1], NB, 0), Vector3(q[1], NB, H), Vector3(q[0], NB, H), EARTH2, F)
			continue
		quad(pt, Vector3(q[0], NB, z), Vector3(q[1], NB, z), Vector3(q[1], NB, H), Vector3(q[0], NB, H), EARTH2, F)
		quad(pt, Vector3(q[0], NB, z), Vector3(q[1], NB, z), Vector3(q[1], Y0, z), Vector3(q[0], Y0, z), FLOOR, U)
		quad(pt, Vector3(q[0], Y0, 0), Vector3(q[1], Y0, 0), Vector3(q[1], Y0, z), Vector3(q[0], Y0, z), EARTH, F)
		quad(pt, Vector3(q[0], Y0 + 0.02, z - 0.10), Vector3(q[1], Y0 + 0.02, z - 0.10), Vector3(q[1], Y0 + 0.02, z), Vector3(q[0], Y0 + 0.02, z), WOOD, F)
		quad(pt, Vector3(q[0], NB, z0), Vector3(q[0], Y0, z0), Vector3(q[0], Y0, z), Vector3(q[0], NB, z), WOOD2, Vector3(-1, 0, 0))
		z0 = z
	quad(pt, Vector3(nb, NB, z0), Vector3(nb, Y0, z0), Vector3(nb, Y0, H), Vector3(nb, NB, H), WOOD2, Vector3(-1, 0, 0))

static func bagrow(S: Array, T: Dictionary, a: Vector2, b: Vector2, z: float, rows: int, sd: float) -> void:
	var along := absf(b.x - a.x) > absf(b.y - a.y)
	var n := int(a.distance_to(b) / 0.52)
	for r in rows:
		for j in n - (r % 2):
			var h := rnd(j * 1.7 + r * 5.3 + sd)
			if r == rows - 1 and h < 0.22:
				continue
			var p := a.lerp(b, (j + 0.5 + 0.5 * (r % 2)) / n)
			Bt.bag(S, T, Vector3(p.x + (0.0 if along else 0.05 * (h - 0.5)), p.y + (0.05 * (h - 0.5) if along else 0.0), z + 0.090 + 0.172 * r), Bt.SAND if h > 0.55 else Bt.SAND2, along)

## Shadows on ground the renderer does not know about (it only darkens z = 0 under the picture).
static func shade(S: Array, p: Dictionary, z: float) -> void:
	var X: Transform3D = p.root
	var f := R.frames(p)
	var pts := PackedVector2Array()
	for q: Vector3 in [f.ankle_l, f.ankle_r, f.knee_l, f.knee_r, f.hip_l, f.hip_r, f.shoulder_l, f.shoulder_r, B.bp(f.head, Vector3(0.08, 0, 0.1)), B.bp(f.head, Vector3(-0.08, 0, 0.1)), B.bp(f.rifle, Vector3(0.6, 0, 0))]:
		var w := X * q
		var h := w.z - z
		pts.append(Vector2(w.x + 0.42 * h, w.y - 0.10 * h))
	var hull := Geometry2D.convex_hull(pts)
	var o := PackedVector3Array()
	for q in hull.slice(0, hull.size() - 1):
		o.append(Vector3(q.x, q.y, z + 0.016))
	M.part(S, -1).dec.append({"k": "poly", "w": o, "col": SHADE, "n": Vector3.ZERO})

static func props(S: Array, T: Dictionary, t: float) -> void:
	setup()
	var first := S.size()
	terrain(S)
	bagrow(S, T, Vector2(X2 + 0.18, -16.0), Vector2(X2 + 0.18, 1.25), 0.0, 3, 3.0)      # far end and right side, cut low
	bagrow(S, T, Vector2(-0.4, 1.45), Vector2(X2 + 0.1, 1.42), 0.0, 1, 8.0)            # near side: one torn row
	bagrow(S, T, Vector2(-11.6, 1.44), Vector2(-6.6, 1.44), 0.0, 1, 5.0)
	bagrow(S, T, Vector2(float(tread[-1][1]) + 0.55, Y0 - 0.38), Vector2(X1 - 0.05, Y0 - 0.38), H, 2, 2.0)     # on the lip
	for i in 6:
		var p := one(i, t)
		var z := 0.0
		var o: Vector3 = p.root.origin
		if acts[i].has("bank") or (acts[i].has("off") and t < float(acts[i].off)):
			z = H
		elif i == 5 and t > 5.6:
			z = gz(o.x, o.y)
		elif acts[i].has("off") and t < float(acts[i].tl) and o.y < Y0:
			continue
		shade(S, p, z)
	for i in 4:
		var v := foe(i, t)
		V.build(S, T, v)
		if not V.none():
			shade(S, V.bake(v).merged({"root": Transform3D.IDENTITY}, true), 0.0)
		var e: float = ENDS[i]
		V.hurt(S, T, V.pt(foe(i, e - 0.001), "chest", V.STERNUM), PUSH[i], t - e, 1.0, 3 + i * 4)
		V.thud(S, fall[i].at, t - e - float(fall[i].land), 0.20)
		for s: float in SHOTS[i]:
			var h: Vector3 = one(0, s).root.origin
			W.foe_round(S, T, t - s, foe(i, s), Vector3(-1.7 + 0.5 * sin(s * 40.0), 1.30 + 0.08 * sin(s * 31.0), 0.03) if i == 1 else Vector3(h.x - 0.65 + 0.2 * sin(s * 40.0), 1.6, 0.9), false)
	shift(S, first, t)

static func shift(S: Array, first: int, t: float) -> void:
	var g := ground(t)
	R._move(S, first, S.size(), Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)))

static func effects(S: Array, T: Dictionary, t: float) -> void:
	setup()
	var first := S.size()
	W.draw(S, T, t, rounds)
	var pt := M.part(S, 8)
	for c: Dictionary in acts:
		if c.has("tl"):
			var p: Vector2 = c.go[0].pts[0]
			Bt.soft(pt, Vector3(p.x, p.y, 0.02), t - float(c.tl), 0.26, Vector3(0.10, 0.12, 0), 0.6, 0.15)
	var k := t - HIT
	Bt.soft(pt, Vector3(1.75, 0.05, 1.10), k, 0.14, Vector3(0.25, 0.1, 0.05), 0.35, 0.16)
	shift(S, first, t)
