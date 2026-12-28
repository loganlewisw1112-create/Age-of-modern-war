extends RefCounted
## NIGHTLINE, the Blackline RDT-12. 8.4 m armoured van: sloped nose, long body, sliding side doors, rear ramp, hidden roof gun.
## Entry: nightline(S, T, a). Metres: x forward, y right, z up. Paint, plates, docks and small parts come from the approved mastodon.gd.
## Keys: door 0..1, ramp 0..1, gun 0..1 (roof gun up), gyaw, gel, heave, pitch, roll, steer, light "white" | "red" | "off", clamp 0..1,
## Motion only (all off in the stills): spin and g = turn and lift of each wheel [front left, front right, rear left, rear right], camber, kick 0..1 (gun recoil), dark 0..1 (lights out),
##       skip [names of parts left out: "wheel0".."wheel3", "door-1", "door1", "ramp"], door may be [left, right].
##       cut {"near": -1 left | 1 right, "front": bool, "div": bool} = opened-up view.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const C = preload("mastodon.gd")
const K = preload("veh_kit.gd")
const B = preload("blackline_model.gd")
const U = preload("support.gd")
const V = preload("transport.gd")

const WR := 0.55           # wheel radius
const WY := 1.19           # wheel centre line
const FX := 2.95           # front axle
const RX := -3.63          # rear axle
const XT := -4.28          # ramp hinge
const FLOOR := 0.70
const FW := 1.72           # wall between bay and cab
const DX0 := 0.16          # side door opening
const DX1 := 1.40
const WX0 := -2.99         # the bay is wide from here ...
const WX1 := -0.18         # ... to the dock dividers
const PITCH := 0.69
const RL := 2.10           # ramp length
const HD := Vector3(0.78, -0.58, FLOOR)      # heavy's dock, facing the left door
const SD := Vector3(0.78, 0.69, FLOOR)       # spotter's dock, facing the right door
const ZU := Vector3(0, 0, 1)
const XU := Vector3(1, 0, 0)

# half sections of the upper body: x, then (y, z): arch line, belt, shoulder, roof bevel, roof edge
const ST := [
	[-4.28, [1.34, 1.22, 1.36, 1.50, 1.30, 2.42, 1.08, 2.86, 0.88, 2.97]],
	[-4.08, [1.38, 1.22, 1.40, 1.50, 1.34, 2.45, 1.12, 2.90, 0.90, 3.02]],
	[0.16, [1.38, 1.22, 1.40, 1.50, 1.34, 2.45, 1.12, 2.90, 0.90, 3.02]],
	[1.40, [1.38, 1.22, 1.40, 1.50, 1.34, 2.45, 1.12, 2.90, 0.90, 3.02]],
	[2.35, [1.38, 1.22, 1.40, 1.50, 1.33, 2.43, 1.11, 2.87, 0.89, 2.99]],
	[2.52, [1.38, 1.22, 1.40, 1.48, 1.32, 2.28, 1.10, 2.72, 0.89, 2.86]],
	[3.24, [1.36, 1.22, 1.38, 1.42, 1.31, 1.68, 1.13, 1.88, 0.92, 1.95]],
	[3.88, [1.28, 1.20, 1.29, 1.30, 1.22, 1.46, 1.06, 1.59, 0.86, 1.64]],
	[4.04, [1.18, 1.10, 1.19, 1.20, 1.12, 1.35, 0.98, 1.46, 0.80, 1.50]],
]

static func f(a: Dictionary, k: String, d := 0.0) -> float:
	return float(a.get(k, d))

static func body(T: Dictionary, a: Dictionary) -> Dictionary:
	var c := Vector3(-0.34, 0, WR)
	return M.sub(M.sub(T, c + Vector3(0, 0, f(a, "heave")), 0.0, f(a, "pitch"), f(a, "roll")), -c)

static func sv(x: float, j: int) -> Vector2:
	for i in ST.size() - 1:
		if x <= float(ST[i + 1][0]) or i == ST.size() - 2:
			var t := clampf((x - float(ST[i][0])) / (float(ST[i + 1][0]) - float(ST[i][0])), 0.0, 1.0)
			var p: Array = ST[i][1]
			var q: Array = ST[i + 1][1]
			return Vector2(lerpf(p[j * 2], q[j * 2], t), lerpf(p[j * 2 + 1], q[j * 2 + 1], t))
	return Vector2.ZERO

static func hn(s: float, x: float, j: int) -> Vector3:
	var a := sv(x - 0.02, j)
	var b := sv(x + 0.02, j)
	var c := sv(x, j + 1)
	var m := sv(x, j)
	var n := Vector3(0.04, b.x - a.x, b.y - a.y).cross(Vector3(0, c.x - m.x, c.y - m.y)).normalized()
	if n.y < 0.0:
		n = -n
	return Vector3(n.x, n.y * s, n.z)

## Point on side strip j (0 arch line to belt, 1 flank, 2 upper bevel, 3 roof bevel) at x, u 0..1 up the strip, e metres proud.
static func hp(s: float, x: float, j: int, u: float, e := 0.0) -> Vector3:
	var p := sv(x, j).lerp(sv(x, j + 1), u)
	return Vector3(x, p.x * s, p.y) + hn(s, x, j) * e

static func roof(x: float, y: float, e := 0.0) -> Vector3:
	return Vector3(x, y, sv(x, 4).y + e)

## Lower side: t 0 at the arch line .. 1 at the sill.
static func lo(s: float, x: float, t: float, e := 0.0) -> Vector3:
	return Vector3(x, s * (lerpf(1.38, 1.24, t) + e), lerpf(1.21, 0.52, t) - e * 0.2)

static func pl(S, T, s: float, x0: float, x1: float, j: int, u0: float, u1: float, th: float, col: Color, sk := 0.0) -> Dictionary:
	return C.plate(S, T, [hp(s, x0, j, u0, th), hp(s, x1, j, u0, th), hp(s, x1 + sk, j, u1, th), hp(s, x0 + sk, j, u1, th)], th, col, true, hn(s, (x0 + x1) * 0.5, j), true, 0.45, 1 if j == 1 else 0)

static func mk(pt, T, s: float, x0: float, x1: float, j: int, u0: float, u1: float, col: Color, e: float, sk := 0.0) -> void:
	M.dpoly(pt, T, [hp(s, x0, j, u0, e), hp(s, x1, j, u0, e), hp(s, x1 + sk, j, u1, e), hp(s, x0 + sk, j, u1, e)], col, hn(s, (x0 + x1) * 0.5, j))

static func stencil(pt, T, s: float, x0: float, x1: float, j: int, u: float, h: float, rows: int, e: float) -> void:
	for r in rows:
		var x := x0
		while x < x1:
			var w := C.rng.randf_range(0.02, 0.06)
			if C.rng.randf() < 0.85:
				mk(pt, T, s, x, minf(x + w, x1), j, u - r * h * 1.7, u - r * h * 1.7 + h, Color8(88, 92, 100), e)
			x += w + 0.018

# ---------------------------------------------------------------- vehicle
static func nightline(S: Array, T: Dictionary, a := {}) -> void:
	C.rng.seed = 41
	C.redl = f(a, "redl", 1.0) * (1.0 - f(a, "dark"))
	B.lit = 1.0 - f(a, "dark")
	var skip: Array = a.get("skip", [])
	C.lamp = f(a, "lamp", 1.0)
	C.shade = 0.66
	var cut: Dictionary = a.get("cut", {})
	var near := float(cut.get("near", 0.0))
	var front: bool = cut.get("front", true)
	for i in 4:
		var s := -1.0 if i % 2 == 0 else 1.0
		if (i < 2 and not front) or (i >= 2 and s == near) or skip.has("wheel%d" % i):
			continue
		var st := f(a, "steer") * (1.0 if i < 2 else 0.0)      # the bay wall leaves the rear wheels no room to turn
		_wheel(S, T, Vector3(FX if i < 2 else RX, s * WY, WR), st, a, i)
	var Bd := body(T, a)
	_under(S, Bd, a, near, front)
	_bay(S, Bd, a)
	if not skip.has("ramp"):
		_ramp(S, Bd, f(a, "ramp"), a)
	if not cut.is_empty():
		_section(S, Bd, near, front)
		if front:
			_hull(S, Bd, 4)
			_cab(S, Bd)
			_nose(S, Bd)
			_arches(S, Bd, FX, 0.0)
		return
	_hull(S, Bd, 0)
	for s: float in [-1.0, 1.0]:
		_flank(S, Bd, s)
		if not skip.has("door%d" % int(s)):
			_door(S, Bd, s, float(a.door[0 if s < 0.0 else 1]) if a.get("door") is Array else f(a, "door"))
	_arches(S, Bd, FX, 0.0)
	_arches(S, Bd, RX, 0.0)
	_cab(S, Bd)
	_nose(S, Bd)
	_roof(S, Bd)
	_gun(S, Bd, a)
	_tail(S, Bd)

## Airless wheel from the six-wheeler, brought down to 0.55 m, on its own trailing arm with spring and damper.
static func at4(a: Dictionary, k: String, i: int) -> float:
	var v = a.get(k, 0.0)
	return float(v[i]) if v is Array else float(v)
static func _wheel(S, T, c: Vector3, st: float, a: Dictionary, i4 := 0) -> void:
	var s := signf(c.y)
	var W := M.sub(T, c + Vector3(0, 0, at4(a, "g", i4)), st + at4(a, "toe", i4), 0.0, at4(a, "camber", i4))
	var n0: int = S.size()
	V.draw_wheel(S, W, s, 0.13 + at4(a, "spin", i4))
	for i in range(n0, S.size()):      # no red on the wheels (owner, 2026-12-23)
		for d in S[i].dec:
			if d.k == "poly" and d.col.r > 0.5 and d.col.g < 0.3:
				d.col = Color8(40, 42, 47)
	var o := M.wm(W, Vector3.ZERO)
	var k := WR / 0.632
	U.warp(S, n0, S.size(), func(q: Vector3) -> Vector3: return o + (q - o) * k, func(n: Vector3) -> Vector3: return n, k)
	var q := M.part(S, 2)
	C.disc(q, W, Vector3(0, s * 0.215, 0), Vector3(0, s, 0), 0.040, Color8(62, 65, 73), 12)
	# arm, spring, damper, half shaft; joined to the body frame at the top
	var Bd := body(T, a)
	var hz := WR
	if a.has("g") or a.has("heave"):      # the arm follows the wheel, whatever the body does on its springs
		var up := M.wm(Bd, Vector3(0, 0, 1)) - M.wm(Bd, Vector3.ZERO)
		hz = WR + (o - M.wm(Bd, Vector3(c.x, s * 0.90, WR))).dot(up)
	var d := -1.0 if c.x > 0.0 else 1.0
	var p := M.part(S, 0)
	L.beam(p, Bd, Vector3(c.x + 0.62 * d, s * 0.80, 0.60), Vector3(c.x, s * 0.90, hz), 0.11, 0.15, C.rp(C.BROWN))
	L.rod(p, Bd, Vector3(c.x + 0.62 * d, s * 0.66, 0.60), Vector3(c.x + 0.62 * d, s * 0.92, 0.60), 0.085, C.rp(C.PODD), 12)
	L.rod(p, Bd, Vector3(c.x, s * 0.30, WR), Vector3(c.x, s * 1.0, hz), 0.055, C.rp(C.STEEL), 10)
	if d < 0.0:
		C.spring(S, Bd, Vector3(c.x + 0.10 * d, s * 0.70, 1.16), Vector3(c.x + 0.10 * d, s * 0.84, 0.05 + hz), 0.075, C.COPPER)
	else:      # lies flat under the troop floor
		C.spring(S, Bd, Vector3(c.x + 0.95, s * 0.72, 0.58), Vector3(c.x + 0.25, s * 0.72, 0.56), 0.070, C.COPPER)

static func _under(S, T, a: Dictionary, near: float, front: bool) -> void:
	var p := M.part(S, 0)
	var x1 := 3.85 if front else FW
	L.bx(p, T, XT + 0.03, x1, -0.92, 0.92, 0.50, 0.685, C.rp(C.DARK))
	L.bx(p, T, WX0, FW, -1.27, 1.27, 0.53, 0.685, C.rp(C.DARK))
	# flat battery pack: the silent drive
	L.bx(p, T, -2.6, 2.0 if front else 1.6, -0.78, 0.78, 0.40, 0.52, C.rp(C.BROWN), Vector3(0.10, 0.10, 0.0))
	for i in 6:
		L.bx(p, T, -2.35 + i * 0.68, -2.28 + i * 0.68, -0.80, 0.80, 0.385, 0.52, C.rp(C.DARK))
	for x: float in ([FX, RX] if front else [RX]):      # dark wheel tubs
		for s: float in [-1.0, 1.0]:
			if s == near and x < 0.0:
				continue
			var w := 0.955 if x < 0.0 else 0.72
			L.bx(p, T, x - 0.62, x + 0.62, minf(s * w, s * (w + 0.02)), maxf(s * w, s * (w + 0.02)), 0.62, 1.24, C.rp(C.BLK))

static func _hull(S, T, from: int) -> void:
	var pt := M.part(S, 1)
	var secs: Array = []
	var skip: Array = []
	var src: Array = ST.slice(from)
	if from > 0:
		src.push_front([FW, sect(FW)])
	for e: Array in src:
		var p: Array = e[1]
		var v := PackedVector2Array([Vector2(-p[0], p[1])])
		for i in 5:
			v.append(Vector2(p[i * 2], p[i * 2 + 1]))
		for i in [4, 3, 2, 1]:
			v.append(Vector2(-p[i * 2], p[i * 2 + 1]))
		secs.append([e[0], v])
	for i in secs.size() - 1:
		skip.append([i, 0])
	if from == 0:
		for k in [1, 2, 8, 9]:
			skip.append([2, k])
	M.loft(pt, T, secs, C.rp(C.TAN), {"edge": false, "skip": skip, "cap0": false})
	for s: float in [-1.0, 1.0]:      # lower sides between and ahead of the wheels, dark behind the plates
		for x: Array in ([[WX0 + 0.02, DX0], [DX1, FX - 0.63]] if from == 0 else [[FW, FX - 0.63]]):
			L.bx(pt, T, x[0], x[1], minf(s * 1.28, s * 1.33), maxf(s * 1.28, s * 1.33), 0.56, 1.23, C.rp(C.BLK))
			_low(S, T, s, x[0] + 0.02, x[1] - 0.02)

static func sect(x: float) -> Array:
	var o: Array = []
	for j in 5:
		var v := sv(x, j)
		o.append_array([v.x, v.y])
	return o

static func _low(S, T, s: float, x0: float, x1: float) -> void:
	var n := maxi(1, int(round((x1 - x0) / 0.80)))
	var w := (x1 - x0) / n
	for i in n:
		var a := x0 + i * w + 0.012
		var b := x0 + (i + 1) * w - 0.012
		var narrow := 0.12 if a > 3.0 else 0.0      # the nose tapers in
		C.plate(S, T, [lo(s, a, 0.02, 0.03 - narrow * 0.5), lo(s, b, 0.02, 0.03 - narrow), lo(s, b, 0.98, 0.03 - narrow), lo(s, a, 0.98, 0.03 - narrow * 0.5)], 0.05, C.TAN.lightened(0.04 * (i % 2)), true, Vector3(0, s, -0.2), true, 0.5, 1)

## Faceted armour arch over a wheel.
static func _arches(S, T, x: float, near: float) -> void:
	for s: float in [-1.0, 1.0]:
		if s == near:
			continue
		var A := M.sub(T, Vector3(x, 0, WR))
		var p := M.part(S, 2)
		var dg := [-6.0, 24.0, 52.0, 78.0, 102.0, 128.0, 156.0, 186.0]
		C.arc(p, A, dg, 0.615, 0.725, minf(s * 1.24, s * 1.47), maxf(s * 1.24, s * 1.47), C.CREAM, C.DARK)
		for i in dg.size() - 1:
			var m: float = (dg[i] + dg[i + 1]) * 0.5
			C.bolt(p, A, C.pol(m, 0.665, s * 1.47), Vector3(0, s, 0), 0.016)
		var n := C.pol(90.0, 1.0, 0.0)

# ---------------------------------------------------------------- outside
static func _flank(S, T, s: float) -> void:
	var ny := Vector3(0, s, 0)
	# three tall armour plates behind the door, one ahead of it
	var p1 := pl(S, T, s, -4.22, -3.08, 1, 0.02, 0.98, 0.045, C.TAN.lightened(0.02))
	var p2 := pl(S, T, s, -3.04, -1.52, 1, 0.02, 0.98, 0.045, C.TAN.lightened(0.06))
	var p3 := pl(S, T, s, -1.48, 0.12, 1, 0.02, 0.98, 0.045, C.TAN.lightened(0.02))
	pl(S, T, s, -4.22, -2.10, 2, 0.05, 0.95, 0.04, C.CREAM)
	pl(S, T, s, -2.06, 0.12, 2, 0.05, 0.95, 0.04, C.CREAM.darkened(0.04))
	pl(S, T, s, 0.18, 1.38, 2, 0.05, 0.95, 0.04, C.CREAM)
	pl(S, T, s, -2.96, 0.12, 0, 0.05, 0.95, 0.03, C.DARK.lightened(0.05))
	# the RDT-12's slanted stripes: gunmetal, edged by a thin red light
	mk(p2, T, s, -2.96, -2.62, 1, 0.06, 0.94, Color8(66, 70, 77), 0.050, 0.62)
	mk(p1, T, s, -4.10, -3.94, 1, 0.42, 0.94, Color8(66, 70, 77), 0.050, 0.37)
	# narrow armoured windows
	for x: Array in [[-1.30, -0.74], [-0.62, -0.06]]:
		var w := M.part(S, 1)
		C.plate(S, T, [hp(s, x[0], 1, 0.60, 0.075), hp(s, x[1], 1, 0.60, 0.075), hp(s, x[1], 1, 0.84, 0.075), hp(s, x[0], 1, 0.84, 0.075)], 0.035, C.CREAM, true, ny, false, 0.5, 1)
		mk(w, T, s, x[0] + 0.05, x[1] - 0.05, 1, 0.645, 0.795, C.GLASS, 0.082)
		mk(w, T, s, x[0] + 0.14, x[0] + 0.22, 1, 0.645, 0.795, Color(0.42, 0.45, 0.52, 0.20), 0.085, 0.07)
	# team mark, stencils
	M.dpoly(p3, T, [hp(s, -0.16, 1, 0.42, 0.05), hp(s, 0.02, 1, 0.42, 0.05), hp(s, 0.02, 1, 0.52, 0.05), hp(s, -0.16, 1, 0.52, 0.05)], Color.WHITE, ny, true)
	stencil(p3, T, s, -1.34, -0.70, 1, 0.48, 0.035, 2, 0.05)
	stencil(p1, T, s, -4.12, -3.70, 1, 0.30, 0.030, 3, 0.05)
	# door rail, and equipment cases like the RDT-12's, clear of the sliding door
	var r := M.part(S, 2)
	L.beam(r, T, hp(s, -1.36, 1, 0.965, 0.07), hp(s, 0.14, 1, 0.965, 0.07), 0.05, 0.05, C.rp(C.DARK))
	L.beam(r, T, hp(s, -1.36, 0, 0.35, 0.05), hp(s, 0.14, 0, 0.35, 0.05), 0.04, 0.05, C.rp(C.DARK))
	for i in 3:
		var x := -2.76 + i * 0.50
		L.bx(r, T, x - 0.22, x + 0.22, minf(s * 1.38, s * 1.55), maxf(s * 1.38, s * 1.55), 1.10, 1.50, C.rp(C.CREAM), Vector3(0.03, 0.03, 0.03))
		for d: float in [-0.13, 0.13]:
			L.bx(r, T, x + d - 0.022, x + d + 0.022, minf(s * 1.53, s * 1.572), maxf(s * 1.53, s * 1.572), 1.13, 1.47, C.rp(C.BLK))
			L.bx(r, T, x + d - 0.032, x + d + 0.032, minf(s * 1.55, s * 1.585), maxf(s * 1.55, s * 1.585), 1.32, 1.38, C.rp(C.STEEL.darkened(0.3)))
	# deep louvre over the rear wheel: drive cooling
	var lv := M.part(S, 1)
	mk(lv, T, s, -3.52, -3.14, 1, 0.12, 0.34, C.BLK, 0.050)
	for i in 5:
		var u := 0.135 + i * 0.042
		mk(lv, T, s, -3.50, -3.16, 1, u, u + 0.020, Color8(62, 65, 73), 0.054)
	# running board with a red edge
	L.bx(r, T, -2.90, 0.10, minf(s * 1.30, s * 1.44), maxf(s * 1.30, s * 1.44), 0.47, 0.53, C.rp(C.PODD), Vector3(0, 0.01, 0.01))

## Sliding side door. o 0 = shut and flush, 1 = run back along the flank.
static func _door(S, T, s: float, o: float) -> void:
	var D := M.sub(T, Vector3(-1.34 * smoothstep(0.12, 1.0, o), s * 0.13 * smoothstep(0.0, 0.15, o), 0))
	var ny := Vector3(0, s, 0)
	var q := M.part(S, 1)
	M.prism(q, D, [Vector3(DX0, s * 1.33, 0.60), Vector3(DX1, s * 1.33, 0.60), Vector3(DX1, s * 1.37, 1.50), Vector3(DX0, s * 1.37, 1.50)], Vector3(0, -s * 0.05, 0), C.rp(C.TAN))
	M.prism(q, D, [Vector3(DX0, s * 1.37, 1.50), Vector3(DX1, s * 1.37, 1.50), Vector3(DX1, s * 1.32, 2.44), Vector3(DX0, s * 1.32, 2.44)], Vector3(0, -s * 0.05, 0), C.rp(C.TAN))
	var p := pl(S, D, s, DX0 + 0.02, DX1 - 0.02, 1, 0.02, 0.98, 0.045, C.TAN.lightened(0.07))
	pl(S, D, s, DX0 + 0.02, DX1 - 0.02, 0, 0.05, 0.95, 0.03, C.DARK.lightened(0.05))
	C.plate(S, D, [lo(s, DX0 + 0.02, 0.02, 0.03), lo(s, DX1 - 0.02, 0.02, 0.03), lo(s, DX1 - 0.02, 0.90, 0.03), lo(s, DX0 + 0.02, 0.90, 0.03)], 0.05, C.TAN, true, Vector3(0, s, -0.2), true, 0.5, 1)
	# slanted stripe, window, pull, status light
	mk(p, D, s, 0.26, 0.56, 1, 0.06, 0.94, Color8(66, 70, 77), 0.050, 0.62)
	C.plate(S, D, [hp(s, 0.24, 1, 0.62, 0.07), hp(s, 0.52, 1, 0.62, 0.07), hp(s, 0.52, 1, 0.84, 0.07), hp(s, 0.24, 1, 0.84, 0.07)], 0.03, C.CREAM, true, ny, false, 0.5, 1)
	mk(p, D, s, 0.28, 0.48, 1, 0.66, 0.80, C.GLASS, 0.078)
	C.pipe(p, D, [hp(s, 1.28, 1, 0.24, 0.04), hp(s, 1.28, 1, 0.25, 0.09), hp(s, 1.28, 1, 0.45, 0.09), hp(s, 1.28, 1, 0.46, 0.04)], 0.016, C.STEEL, 6)
	stencil(p, D, s, 1.00, 1.22, 1, 0.20, 0.028, 2, 0.05)
	for x: float in [DX0 + 0.20, DX1 - 0.20]:      # ribs inside
		L.beam(q, D, Vector3(x, s * 1.30, 0.66), Vector3(x, s * 1.33, 1.50), 0.05, 0.04, C.rp(C.OCHRE))
		L.beam(q, D, Vector3(x, s * 1.33, 1.50), Vector3(x, s * 1.28, 2.40), 0.05, 0.04, C.rp(C.OCHRE))
	if o > 0.02:      # step slides out of the sill
		var w := M.part(S, 1)
		L.bx(w, T, 0.24, 1.32, minf(s * 1.22, s * (1.30 + 0.34 * o)), maxf(s * 1.22, s * (1.30 + 0.34 * o)), 0.36, 0.40, C.rp(C.PODD))
		for x: float in [0.32, 1.24]:
			L.beam(w, T, Vector3(x, s * 1.20, 0.55), Vector3(x, s * (1.26 + 0.30 * o), 0.40), 0.04, 0.05, C.rp(C.OCHRE))

static func _cab(S, T) -> void:
	# windscreen: one black armoured pane, split by a spine, with the scanning light across it
	var g := M.part(S, 2)
	var at := func(t: float, v: float, e := 0.0) -> Vector3:
		var a := Vector3(2.44, 0.84, 2.95)
		var b := Vector3(3.22, 0.88, 1.985)
		var q := a.lerp(b, t)
		return Vector3(q.x, q.y * v, q.z) + Vector3(0.778, 0, 0.628) * e
	var n := Vector3(0.778, 0, 0.628)
	M.prism(g, T, [at.call(0.0, -1.0), at.call(0.0, 1.0), at.call(1.0, 1.0), at.call(1.0, -1.0)], -n * 0.07, C.rp(C.GLASS))
	M.dpoly(g, T, [at.call(0.05, 0.92, 0.006), at.call(0.05, 0.55, 0.006), at.call(0.95, 0.10, 0.006), at.call(0.95, 0.42, 0.006)], Color(0.42, 0.45, 0.52, 0.16), n)
	M.dpoly(g, T, [at.call(0.05, -0.10, 0.006), at.call(0.05, -0.20, 0.006), at.call(0.95, -0.66, 0.006), at.call(0.95, -0.54, 0.006)], Color(0.50, 0.53, 0.60, 0.16), n)
	for v: float in [-1.0, 1.0]:      # raked scanners low on the pane, like the dropship's
		C.plate(S, T, [at.call(-0.04, v * 1.0, 0.03), at.call(-0.04, v * 1.13, 0.0), at.call(1.03, v * 1.13, 0.0), at.call(1.03, v * 1.0, 0.03)], 0.05, C.CREAM, true, n, true, 0.5)
	L.beam(g, T, at.call(0.0, 0.0, 0.02), at.call(1.0, 0.0, 0.02), 0.07, 0.05, C.rp(C.TAN))
	C.plate(S, T, [at.call(-0.10, -0.98, 0.04), at.call(-0.10, 0.98, 0.04), at.call(0.05, 0.98, 0.04), at.call(0.05, -0.98, 0.04)], 0.06, C.CREAM, true, n, true, 0.5)
	for s: float in [-1.0, 1.0]:
		var ny := Vector3(0, s, 0)
		var c := M.part(S, 1)
		# cab side: plate with the black side window let in, door line, pull
		C.plate(S, T, [hp(s, 1.76, 1, 0.02, 0.04), hp(s, 3.10, 1, 0.02, 0.04), hp(s, 3.02, 1, 0.42, 0.04), hp(s, 1.76, 1, 0.36, 0.04)], 0.04, C.TAN.lightened(0.05), true, ny, true, 0.45, 1)
		pl(S, T, s, 1.44, 1.72, 1, 0.02, 0.98, 0.045, C.CREAM.darkened(0.05))
		pl(S, T, s, 1.44, 2.34, 2, 0.05, 0.95, 0.04, C.CREAM)
		var w := [hp(s, 1.78, 1, 0.42, 0.03), hp(s, 2.92, 1, 0.48, 0.03), hp(s, 2.50, 1, 0.93, 0.03), hp(s, 1.78, 1, 0.93, 0.03)]
		C.plate(S, T, w, 0.03, C.GLASS, true, ny, false, 0.3, 1)
		C.pline(c, T, w + [w[0]], hn(s, 2.2, 1), C.CHIP, 0.006)
		M.dpoly(c, T, [hp(s, 1.90, 1, 0.46, 0.036), hp(s, 2.02, 1, 0.46, 0.036), hp(s, 2.30, 1, 0.90, 0.036), hp(s, 2.18, 1, 0.90, 0.036)], Color(0.42, 0.45, 0.52, 0.16), hn(s, 2.1, 1))
		pl(S, T, s, 1.74, 3.08, 0, 0.05, 0.95, 0.03, C.DARK.lightened(0.05))
		C.pline(c, T, [hp(s, 2.30, 1, 0.03, 0.045), hp(s, 2.24, 1, 0.38, 0.045)], ny, C.BLK, 0.004)
		mk(c, T, s, 1.86, 2.06, 1, 0.26, 0.31, Color8(92, 97, 106), 0.046)
		stencil(c, T, s, 2.42, 2.80, 1, 0.22, 0.035, 2, 0.045)
		# camera pod where the RDT-12 has its mirror
		L.rod(c, T, hp(s, 2.74, 2, 0.05), Vector3(2.80, s * 1.52, 2.02), 0.026, C.rp(C.BLK), 7)
		L.bx(c, T, 2.68, 2.90, minf(s * 1.46, s * 1.62), maxf(s * 1.46, s * 1.62), 1.90, 2.18, C.rp(C.CREAM), Vector3(0.03, 0.03, 0.03))
		C.disc(c, T, Vector3(2.884, s * 1.54, 2.02), XU, 0.048, C.BLK, 12)
		C.disc(c, T, Vector3(2.890, s * 1.54, 2.02), XU, 0.028, C.rl(), 10)

static func _nose(S, T) -> void:
	# bonnet: two plates with vents and a raised spine
	for s: float in [-1.0, 1.0]:
		C.plate(S, T, [roof(3.28, s * 0.10, 0.035), roof(3.28, s * 0.90, 0.035), roof(3.86, s * 0.84, 0.035), roof(3.86, s * 0.10, 0.035)], 0.04, C.TAN.lightened(0.06), true, ZU)
		var v := M.part(S, 1)
		for i in 4:
			var x := 3.38 + i * 0.075
			M.dpoly(v, T, [roof(x, s * 0.32, 0.042), roof(x + 0.035, s * 0.32, 0.042), roof(x + 0.035, s * 0.66, 0.042), roof(x, s * 0.66, 0.042)], C.BLK, ZU)
		pl(S, T, s, 3.30, 3.86, 1, 0.05, 0.95, 0.03, C.CREAM)
	var p := M.part(S, 1)
	L.beam(p, T, roof(3.26, 0, 0.04), roof(4.0, 0, 0.04), 0.13, 0.06, C.rp(C.CREAM))
	M.prism(p, T, [Vector3(3.56, -1.31, 1.24), Vector3(3.86, -1.25, 1.24), Vector3(4.00, -1.12, 1.24), Vector3(4.00, 1.12, 1.24), Vector3(3.86, 1.25, 1.24), Vector3(3.56, 1.31, 1.24)], Vector3(0, 0, -0.42), C.rp(C.DARK))
	# front face: black grille with slats, the eye, slanted red lamps
	L.bx(p, T, 3.90, 4.045, -1.14, 1.14, 0.80, 1.30, C.rp(C.DARK), Vector3(0.02, 0.03, 0.04))
	M.dpoly(p, T, [Vector3(4.052, -0.62, 0.90), Vector3(4.052, 0.62, 0.90), Vector3(4.044, 0.70, 1.30), Vector3(4.044, -0.70, 1.30)], C.BLK, XU)
	for i in 5:
		L.rod(p, T, Vector3(4.06, -0.62 - i * 0.012, 0.95 + i * 0.075), Vector3(4.06, 0.62 + i * 0.012, 0.95 + i * 0.075), 0.017, C.rp(C.PODD), 6)
	var e := Vector3(4.05, 0, 1.11)
	L.rod(p, T, e, e + XU * 0.09, 0.150, C.rp(C.DARK), 20)
	L.rod(p, T, e + XU * 0.07, e + XU * 0.11, 0.125, C.rp(C.PODD), 20)
	C.disc(p, T, e + XU * 0.112, XU, 0.104, C.BLK, 20)
	C.disc(p, T, e + XU * 0.116, XU, 0.072, C.rl(), 18)
	C.disc(p, T, e + XU * 0.120 + Vector3(0, 0.016, 0.020), XU, 0.028, Color8(70, 20, 16).lerp(B.HOT, C.redl), 12)
	C.disc(p, T, e + XU * 0.126, XU, 0.21, Color(1.0, 0.12, 0.07, 0.13 * C.redl), 20)
	for s: float in [-1.0, 1.0]:
		M.prism(p, T, [Vector3(4.065, s * 0.72, 1.16), Vector3(4.055, s * 1.10, 1.32), Vector3(4.055, s * 1.12, 1.10), Vector3(4.065, s * 0.78, 1.02)], Vector3(-0.05, 0, 0), C.rp(C.BLK))
		K.strip(p, T, Vector3(4.064, s * 0.82, 1.170), Vector3(4.061, s * 1.06, 1.170), 0.026, XU, 0.05)
	# bumper: three-sided armour beam, winch, tow hooks, skid plate
	var b := M.part(S, 2)
	M.prism(b, T, [Vector3(3.62, -1.34, 0.86), Vector3(3.98, -1.20, 0.86), Vector3(4.18, -0.80, 0.86), Vector3(4.18, 0.80, 0.86), Vector3(3.98, 1.20, 0.86), Vector3(3.62, 1.34, 0.86)], Vector3(0, 0, -0.30), C.rp(C.CREAM.darkened(0.05)))
	M.prism(b, T, [Vector3(3.70, -1.10, 0.56), Vector3(4.12, -0.72, 0.56), Vector3(4.12, 0.72, 0.56), Vector3(3.70, 1.10, 0.56)], Vector3(-0.20, 0, -0.16), C.rp(C.DARK))
	C.rivets(b, T, Vector3(4.18, -0.76, 0.83), Vector3(4.18, 0.76, 0.83), XU)
	L.bx(b, T, 4.16, 4.24, -0.34, 0.34, 0.60, 0.80, C.rp(C.BLK), Vector3(0.02, 0.02, 0.02))
	L.rod(b, T, Vector3(4.22, -0.24, 0.70), Vector3(4.22, 0.24, 0.70), 0.052, C.rp(C.STEEL.darkened(0.25)), 14)
	for s: float in [-1.0, 1.0]:
		C.pipe(b, T, [Vector3(4.17, s * 0.50, 0.76), Vector3(4.27, s * 0.50, 0.75), Vector3(4.28, s * 0.50, 0.65), Vector3(4.17, s * 0.50, 0.63)], 0.024, C.STEEL, 7)
		M.dpoly(b, T, [Vector3(4.184, s * 0.60, 0.64), Vector3(4.184, s * 0.77, 0.64), Vector3(4.184, s * 0.77, 0.77), Vector3(4.184, s * 0.60, 0.77)], C.BLK, XU)
		for i in 3:
			C.disc(b, T, Vector3(4.190, s * (0.635 + i * 0.05), 0.705), XU, 0.017, Color8(92, 97, 106), 8)

static func _roof(S, T) -> void:
	var z := 3.02
	for x: Array in [[-4.20, -2.72], [-2.68, -1.20], [-1.16, 0.32], [0.36, 1.74]]:
		C.plate(S, T, [Vector3(x[0], -0.86, z + 0.03), Vector3(x[1], -0.86, z + 0.03), Vector3(x[1], 0.86, z + 0.03), Vector3(x[0], 0.86, z + 0.03)], 0.04, C.CREAM.darkened(0.03), true, ZU)
	var p := M.part(S, 3)
	# low rack: rails, stanchions, crossbars
	for s: float in [-1.0, 1.0]:
		L.beam(p, T, Vector3(-4.05, s * 0.93, z + 0.20), Vector3(1.66, s * 0.93, z + 0.20), 0.045, 0.045, C.rp(C.PODD))
		for i in 9:
			L.beam(p, T, Vector3(-3.95 + i * 0.68, s * 0.97, z - 0.02), Vector3(-3.95 + i * 0.68, s * 0.93, z + 0.20), 0.05, 0.035, C.rp(C.DARK))
		# hatch pairs over the bay
		L.bx(p, T, -3.86, -3.02, minf(s * 0.10, s * 0.74), maxf(s * 0.10, s * 0.74), z + 0.02, z + 0.17, C.rp(C.CREAM), Vector3(0.04, 0.04, 0.04))
		for x: float in [-3.70, -3.18]:
			L.bx(p, T, x - 0.03, x + 0.03, minf(s * 0.08, s * 0.76), maxf(s * 0.08, s * 0.76), z + 0.02, z + 0.185, C.rp(C.BLK))
	for x: float in [-4.05, -2.62, -1.26, 0.10, 1.66]:
		L.beam(p, T, Vector3(x, -0.93, z + 0.20), Vector3(x, 0.93, z + 0.20), 0.04, 0.04, C.rp(C.PODD))
	# cooler with two fans, red hubs
	L.bx(p, T, -2.50, -1.38, -0.62, 0.02, z + 0.02, z + 0.14, C.rp(C.TAN.lightened(0.08)), Vector3(0.04, 0.04, 0.04))
	for x: float in [-2.22, -1.66]:
		var c := Vector3(x, -0.30, z + 0.142)
		C.disc(p, T, c, ZU, 0.24, Color8(70, 74, 81), 26)
		C.disc(p, T, c + ZU * 0.004, ZU, 0.205, C.BLK, 26)
		for i in 7:
			var t := TAU * i / 7.0
			M.dpoly(p, T, [c + ZU * 0.008 + Vector3(cos(t), sin(t), 0) * 0.04, c + ZU * 0.008 + Vector3(cos(t + 0.25), sin(t + 0.25), 0) * 0.19, c + ZU * 0.008 + Vector3(cos(t + 0.62), sin(t + 0.62), 0) * 0.18], Color8(62, 65, 73), ZU)
		C.disc(p, T, c + ZU * 0.014, ZU, 0.032, Color8(62, 65, 73), 12)
	# flat radar dome
	L.cylz(p, T, -0.52, 0.32, z + 0.02, z + 0.13, 0.42, C.rp(C.PODD), 24, {"edge": false})
	L.cylz(p, T, -0.52, 0.32, z + 0.13, z + 0.18, 0.37, C.rp(C.CREAM), 24, {"edge": false}, 0.31)
	C.disc(p, T, Vector3(-0.52, 0.32, z + 0.184), ZU, 0.12, C.BLK, 18)
	C.disc(p, T, Vector3(-0.52, 0.32, z + 0.188), ZU, 0.035, C.rl(), 14)
	L.bx(p, T, 0.42, 1.18, -0.72, -0.10, z + 0.02, z + 0.12, C.rp(C.CREAM.darkened(0.08)), Vector3(0.05, 0.05, 0.03))
	for i in 5:
		M.dpoly(p, T, [Vector3(0.54 + i * 0.12, -0.60, z + 0.124), Vector3(0.60 + i * 0.12, -0.60, z + 0.124), Vector3(0.60 + i * 0.12, -0.22, z + 0.124), Vector3(0.54 + i * 0.12, -0.22, z + 0.124)], C.BLK, ZU)
	# slim sensor bar over the windscreen where the RDT-12 has its lamps
	L.bx(p, T, 2.30, 2.46, -0.78, 0.78, 2.97, 3.10, C.rp(C.DARK), Vector3(0.04, 0.03, 0.02))
	for i in 8:
		var y := -0.665 + i * 0.19
		M.dpoly(p, T, [Vector3(2.462, y - 0.055, 3.00), Vector3(2.462, y + 0.055, 3.00), Vector3(2.440, y + 0.055, 3.065), Vector3(2.440, y - 0.055, 3.065)], C.BLK, Vector3(1, 0, 0.3))
	for s: float in [-1.0, 1.0]:      # aerials
		L.cylz(p, T, -4.00, s * 0.78, z + 0.02, z + 0.10, 0.045, C.rp(C.DARK), 10)
		L.rod(p, T, Vector3(-4.00, s * 0.78, z + 0.08), Vector3(-4.14, s * 0.80, z + 0.74), 0.012, C.rp(C.DARK), 5)

## Roof gun: the Mastodon's door gun on a lift. It stows sideways, so its post stands 0.26 m right of the middle and all 1.04 m of it lies under the lids.
## 0 = under two flush lids, 1 = up.
static func _gun(S, T, a: Dictionary) -> void:
	var u := f(a, "gun")
	var c := Vector3(2.02, 0.0, 3.01)
	var p := M.part(S, 3)
	var o := lerpf(0.0, 1.75, smoothstep(0.0, 0.4, u))
	L.bx(p, T, c.x - 0.285, c.x + 0.285, -0.60, 0.60, c.z - 0.02, c.z + 0.035, C.rp(C.DARK))
	if u > 0.02:
		M.dpoly(p, T, [Vector3(c.x - 0.25, -0.55, c.z + 0.038), Vector3(c.x + 0.25, -0.55, c.z + 0.038), Vector3(c.x + 0.25, 0.55, c.z + 0.038), Vector3(c.x - 0.25, 0.55, c.z + 0.038)], C.BLK, ZU)
	for s: float in [-1.0, 1.0]:
		var R := M.sub(T, Vector3(c.x, s * 0.56, c.z + 0.045), 0.0, 0.0, o * s)
		L.bx(p, R, -0.26, 0.26, minf(0.0, -s * 0.555), maxf(0.0, -s * 0.555), -0.01, 0.025, C.rp(C.CREAM), Vector3(0.01, 0.01, 0.01))
		C.rivets(p, R, Vector3(-0.20, -s * 0.05, 0.022), Vector3(0.20, -s * 0.05, 0.022), ZU)
		C.rivets(p, R, Vector3(-0.20, -s * 0.50, 0.022), Vector3(0.20, -s * 0.50, 0.022), ZU)
	if u > 0.35:
		var h := lerpf(-0.42, 0.10, smoothstep(0.35, 1.0, u))
		L.cylz(p, T, c.x, 0.26, c.z - 0.05, c.z + h + 0.02, 0.115, C.rp(C.STEEL.darkened(0.2)), 18, {"edge": false})
		var G := M.sub(T, Vector3(c.x + 0.42, -1.34, c.z + h - 3.68))
		var n: int = S.size()
		C._door_gun(S, G, 1.0, {"dgyaw": -PI / 2 + f(a, "gyaw"), "dgel": f(a, "gel", 0.04), "bare": true}, true)
		if f(a, "kick") > 0.0:      # the gun body slides back in its cradle
			var m: Array = muzzle(T, a)
			var b := -(m[1] as Vector3) * 0.045 * f(a, "kick")
			for d in range(n, S.size()):
				_slide(S[d], m, b)

## Roof gun with gun = 1, seen from T (the body): [end of the barrel, direction, side the cases leave on, ejection port], all in the scene.
static func muzzle(T: Dictionary, a: Dictionary) -> Array:
	var h := lerpf(-0.42, 0.10, smoothstep(0.35, 1.0, f(a, "gun")))
	var E := M.sub(M.sub(T, Vector3(2.02, 0.26, 3.01 + h + 0.04), f(a, "gyaw")), Vector3(0, 0, 0.27), 0.0, f(a, "gel", 0.04))
	var o := M.wm(E, Vector3.ZERO)
	return [M.wm(E, Vector3(0.79, 0, 0.005)), M.wm(E, Vector3(1, 0, 0)) - o, M.wm(E, Vector3(0, 1, 0)) - o, M.wm(E, Vector3(0.05, 0.10, 0.03)), M.wm(E, Vector3(0, 0, 1)) - o]
static func _slide(p: Dictionary, m: Array, b: Vector3) -> void:
	var o: Vector3 = (m[0] as Vector3) - (m[1] as Vector3) * 0.79
	for fc in p.f:
		var q: Vector3 = (fc.c as Vector3) - o
		if absf(q.dot(m[2])) < 0.108 and q.dot(m[4]) > -0.085:
			var w: PackedVector3Array = fc.w
			for i in w.size():
				w[i] += b
			fc.w = w
			fc.c = (fc.c as Vector3) + b

static func _tail(S, T) -> void:
	var p := M.part(S, 2)
	var X := Vector3(-1, 0, 0)
	for s: float in [-1.0, 1.0]:
		M.prism(p, T, [Vector3(XT - 0.03, s * 0.96, 0.62), Vector3(XT - 0.03, s * 1.32, 0.86), Vector3(XT - 0.03, s * 1.35, 1.50), Vector3(XT - 0.03, s * 1.29, 2.42), Vector3(XT - 0.03, s * 1.07, 2.85), Vector3(XT - 0.03, s * 0.96, 2.85)], Vector3(0.16, 0, 0), C.rp(C.TAN))
		C.rivets(p, T, Vector3(XT - 0.03, s * 1.02, 0.95), Vector3(XT - 0.03, s * 1.02, 2.70), X)
		# tall red tail lights, as on the RDT-12
		M.dpoly(p, T, [Vector3(XT - 0.034, s * 1.10, 1.20), Vector3(XT - 0.034, s * 1.25, 1.20), Vector3(XT - 0.034, s * 1.23, 2.20), Vector3(XT - 0.034, s * 1.08, 2.20)], C.BLK, X)
		K.strip(p, T, Vector3(XT - 0.036, s * 1.20, 1.27), Vector3(XT - 0.036, s * 1.195, 1.62), 0.030, X, 0.04)
		L.bx(p, T, XT - 0.13, XT + 0.05, minf(s * 0.98, s * 1.36), maxf(s * 0.98, s * 1.36), 0.50, 0.72, C.rp(C.CREAM), Vector3(0.0, 0.02, 0.03))
		# smoke tubes on the roof corners, to cover the exit
		var c := Vector3(-4.00, s * 1.08, 2.98)
		L.bx(p, T, c.x - 0.20, c.x + 0.20, c.y - 0.07, c.y + 0.07, c.z - 0.10, c.z + 0.05, C.rp(C.DARK.lightened(0.08)), Vector3(0.02, 0.02, 0.02))
		for i in 4:
			var d := Vector3(-0.75 + 0.22 * i, s * (0.30 + 0.20 * i), 0.62).normalized()
			var o := c + Vector3(-0.14 + 0.095 * i, 0, 0.02)
			L.rod(p, T, o, o + d * 0.18, 0.042, C.rp(C.PODD), 12)
			L.rod(p, T, o + d * 0.15, o + d * 0.19, 0.048, C.rp(C.BLK), 12)
			C.disc(p, T, o + d * 0.193, d, 0.032, Color8(66, 70, 77), 12)
	M.prism(p, T, [Vector3(XT - 0.03, -0.97, 2.80), Vector3(XT - 0.03, 0.97, 2.80), Vector3(XT - 0.03, 0.86, 2.98), Vector3(XT - 0.03, -0.86, 2.98)], Vector3(0.16, 0, 0), C.rp(C.PODD))
	for e: float in [-0.13, 0.13]:      # ladder on the left rear corner, as on the RDT-12
		C.pipe(p, T, [Vector3(-3.80 + e, -1.45, 1.55), Vector3(-3.80 + e, -1.41, 2.48), Vector3(-3.80 + e, -1.05, 3.08)], 0.018, C.STEEL.darkened(0.25), 6)
	for i in 5:
		L.rod(p, T, Vector3(-3.93, -1.448 + i * 0.009, 1.62 + i * 0.20), Vector3(-3.67, -1.448 + i * 0.009, 1.62 + i * 0.20), 0.014, C.rp(C.STEEL.darkened(0.25)), 6)

static func ramp_ang(a: Dictionary) -> float:
	return asin(clampf((FLOOR - 0.04 + f(a, "heave")) / RL, 0.05, 0.9)) + f(a, "pitch")

## Rear ramp. Shut, its outside keeps the RDT-12's two-door look.
static func _ramp(S, T, o: float, a := {}) -> void:
	var R := M.sub(T, Vector3(XT - 0.01, 0, FLOOR), PI, lerpf(PI / 2, -ramp_ang(a), o))
	var p := M.part(S, 1)
	var W := 0.945
	L.bx(p, R, 0.0, RL, -W, W, -0.08, 0.015, C.rp(C.TAN))
	L.cylr(p, R, 0.0, -0.03, -W, W, 0.055, C.rp(C.OCHRE), 12, {"edge": false})
	for i in 15:
		L.bx(p, R, 0.10 + i * 0.133, 0.13 + i * 0.133, -W + 0.10, W - 0.10, 0.015, 0.030, C.rp(C.OCHRE))
	for s: float in [-1.0, 1.0]:
		K.strip(p, R, Vector3(0.08, s * (W - 0.045), 0.016), Vector3(RL - 0.05, s * (W - 0.045), 0.016), 0.026, ZU, 0.05)
		C.plate(S, R, [Vector3(0.10, s * 0.03, -0.115), Vector3(0.10, s * 0.90, -0.115), Vector3(1.96, s * 0.90, -0.115), Vector3(1.96, s * 0.03, -0.115)], 0.04, C.TAN.lightened(0.05), true, -ZU, true, 0.45, 1)
		var q := M.part(S, 1, 1.0)      # always drawn after its door, or the windows vanish when seen square from behind
		var n := -ZU
		M.dpoly(q, R, [Vector3(1.38, s * 0.16, -0.119), Vector3(1.38, s * 0.76, -0.119), Vector3(1.66, s * 0.76, -0.119), Vector3(1.66, s * 0.16, -0.119)], C.GLASS, n)
		M.dpoly(q, R, [Vector3(0.24, s * 0.52, -0.119), Vector3(0.24, s * 0.68, -0.119), Vector3(1.16, s * 0.40, -0.119), Vector3(1.16, s * 0.24, -0.119)], Color8(66, 70, 77), n)
		C.pipe(q, R, [Vector3(0.72, s * 0.09, -0.11), Vector3(0.72, s * 0.09, -0.165), Vector3(0.98, s * 0.09, -0.165), Vector3(0.98, s * 0.09, -0.11)], 0.016, C.STEEL, 6)
		for x: float in [0.30, 1.76]:
			L.bx(q, R, x - 0.05, x + 0.05, minf(s * 0.82, s * 0.94), maxf(s * 0.82, s * 0.94), -0.15, -0.08, C.rp(C.PODD))
	if o > 0.02:
		for s: float in [-1.0, 1.0]:
			var e := M.wm(R, Vector3(0.95, -s * 0.90, 0.03))
			var b := M.wm(T, Vector3(XT + 0.12, s * 0.92, 2.05))
			var I := M.pose(T.o, 0.0)
			L.rod(p, I, b, b.lerp(e, 0.55), 0.036, C.rp(C.DARK), 8)
			L.rod(p, I, b.lerp(e, 0.5), e, 0.021, C.rp(C.STEEL), 8)

# ---------------------------------------------------------------- opened-up view
static func _section(S, T, near: float, front: bool) -> void:
	var p := M.part(S, 1)
	var c := C.rp(C.SECT)
	for v: Array in [[XT, WX0, 0.95, 1.30], [WX0, FW, 1.29, 1.38]]:
		L.bx(p, T, v[0], v[1], minf(near * v[2], near * v[3]), maxf(near * v[2], near * v[3]), 0.53, 0.80, C.rp(C.TAN))
		M.dpoly(p, T, [Vector3(v[0], near * v[2], 0.804), Vector3(v[1], near * v[2], 0.804), Vector3(v[1], near * v[3], 0.804), Vector3(v[0], near * v[3], 0.804)], C.SECT, ZU)
	var o := -near
	M.prism(p, T, [Vector3(XT, o * 0.95, 2.80), Vector3(WX0, o * 0.95, 2.80), Vector3(WX0, o * 1.26, 2.80), Vector3(XT, o * 1.22, 2.80)], Vector3(0, 0, -0.08), c)
	M.prism(p, T, [Vector3(WX0, o * 1.05, 2.80), Vector3(FW, o * 1.05, 2.80), Vector3(FW, o * 1.20, 2.80), Vector3(WX0, o * 1.20, 2.80)], Vector3(0, 0, -0.08), c)
	if front:      # rim of the bulkhead
		M.prism(p, T, [Vector3(FW - 0.02, -1.10, 2.82), Vector3(FW - 0.02, 1.10, 2.82), Vector3(FW - 0.02, 1.10, 2.90), Vector3(FW - 0.02, 0.89, 3.02), Vector3(FW - 0.02, -0.89, 3.02), Vector3(FW - 0.02, -1.10, 2.90)], Vector3(0.10, 0, 0), c)

# ---------------------------------------------------------------- troop bay
## Seat of Blackline i: 0-3 left wall, 4-7 right wall, 0 and 4 at the front. Backs to the wall, facing the walkway.
static func seat(i: int) -> Transform3D:
	var s := -1.0 if i < 4 else 1.0
	return K.at(Vector3(WX1 - 0.05 - PITCH * (i % 4 + 0.5), s * 0.93, FLOOR), -s * PI / 2)

static func _bay(S, T, a: Dictionary) -> void:
	C.shade = 0.80
	var cut: Dictionary = a.get("cut", {})
	var near := float(cut.get("near", 0.0))
	var front: bool = cut.get("front", true)
	var F := FLOOR
	var w := M.part(S, 0)
	var wc := Color8(58, 62, 68)
	var fl := C.DARK.lightened(0.10)
	var lc := {"white": Color8(236, 242, 246), "red": Color8(222, 52, 36), "off": Color8(66, 70, 76)}[String(a.get("light", "white"))] as Color
	C._wall(w, T, [Vector3(XT + 0.03, -0.95, F), Vector3(WX0, -0.95, F), Vector3(WX0, 0.95, F), Vector3(XT + 0.03, 0.95, F)], ZU, fl)
	C._wall(w, T, [Vector3(WX0, -1.30, F), Vector3(FW, -1.30, F), Vector3(FW, 1.30, F), Vector3(WX0, 1.30, F)], ZU, fl)
	C._wall(w, T, [Vector3(FW, -1.30, F), Vector3(FW, 1.30, F), Vector3(FW, 1.32, 1.50), Vector3(FW, 1.27, 2.40), Vector3(FW, 1.04, 2.84), Vector3(FW, -1.04, 2.84), Vector3(FW, -1.27, 2.40), Vector3(FW, -1.32, 1.50)], Vector3(-1, 0, 0), wc)
	# walkway
	var wk := M.part(S, 0)
	L.bx(wk, T, XT + 0.06, -0.10, -0.36, 0.36, F, F + 0.012, C.rp(C.DARK.lightened(0.02)))
	for i in 21:
		L.bx(wk, T, XT + 0.14 + i * 0.195, XT + 0.18 + i * 0.195, -0.31, 0.31, F + 0.012, F + 0.022, C.rp(C.BROWN))
	for s: float in [-1.0, 1.0]:
		K.strip(wk, T, Vector3(XT + 0.06, s * 0.375, F + 0.004), Vector3(-0.10, s * 0.375, F + 0.004), 0.028, ZU, 0.06)
	for s: float in [-1.0, 1.0]:
		if s == near:
			continue
		var ny := Vector3(0, -s, 0)
		var b := M.part(S, 0)
		var iw := [Vector2(1.30, F), Vector2(1.32, 1.50), Vector2(1.27, 2.40), Vector2(1.04, 2.84)]
		for x: Array in [[WX0, DX0, 0], [DX1, FW, 0], [DX0, DX1, 2]]:
			for k in range(x[2], 3):
				var u: Vector2 = iw[k]
				var v: Vector2 = iw[k + 1]
				C._wall(w, T, [Vector3(x[0], s * u.x, u.y), Vector3(x[1], s * u.x, u.y), Vector3(x[1], s * v.x, v.y), Vector3(x[0], s * v.x, v.y)], ny, wc.lightened(0.04 * k))
		if near != 0.0:      # opened-up view: the far door, shut
			C._wall(w, T, [Vector3(DX0, s * 1.30, F), Vector3(DX1, s * 1.30, F), Vector3(DX1, s * 1.32, 1.50), Vector3(DX0, s * 1.32, 1.50)], ny, C.BROWN)
			C._wall(w, T, [Vector3(DX0, s * 1.32, 1.50), Vector3(DX1, s * 1.32, 1.50), Vector3(DX1, s * 1.27, 2.40), Vector3(DX0, s * 1.27, 2.40)], ny, C.BROWN.lightened(0.05))
			for x: float in [DX0 + 0.05, 0.57, 0.99, DX1 - 0.05]:
				L.beam(b, T, Vector3(x, s * 1.28, F), Vector3(x, s * 1.30, 1.50), 0.05, 0.04, C.rp(C.OCHRE))
				L.beam(b, T, Vector3(x, s * 1.30, 1.50), Vector3(x, s * 1.25, 2.40), 0.05, 0.04, C.rp(C.OCHRE))
		C._wall(w, T, [Vector3(WX0, s * 0.95, F), Vector3(WX0, s * 1.30, F), Vector3(WX0, s * 1.32, 1.50), Vector3(WX0, s * 1.27, 2.40), Vector3(WX0, s * 1.04, 2.84), Vector3(WX0, s * 0.95, 2.84)], XU, wc)
		C._wall(w, T, [Vector3(XT + 0.03, s * 0.95, F), Vector3(WX0, s * 0.95, F), Vector3(WX0, s * 0.95, 2.84), Vector3(XT + 0.03, s * 0.95, 2.84)], ny, wc)
		for i in 5:
			var x := WX1 - 0.05 - PITCH * i
			L.beam(b, T, Vector3(x, s * 1.29, F), Vector3(x, s * 1.31, 1.50), 0.05, 0.04, C.rp(C.BROWN))
			L.beam(b, T, Vector3(x, s * 1.31, 1.50), Vector3(x, s * 1.26, 2.38), 0.05, 0.04, C.rp(C.BROWN))
		for i in 4:      # charging box and lead over each seat
			var x := WX1 - 0.05 - PITCH * (i + 0.5)
			L.bx(b, T, x - 0.13, x + 0.13, minf(s * 1.18, s * 1.28), maxf(s * 1.18, s * 1.28), 2.12, 2.28, C.rp(C.DARK), Vector3(0.015, 0.0, 0.015))
			for k in 3:
				M.dpoly(b, T, [Vector3(x - 0.09 + k * 0.05, s * 1.178, 2.21), Vector3(x - 0.06 + k * 0.05, s * 1.178, 2.21), Vector3(x - 0.06 + k * 0.05, s * 1.178, 2.24), Vector3(x - 0.09 + k * 0.05, s * 1.178, 2.24)], C.rl(), ny)
			C.hose(b, T, [Vector3(x + 0.08, s * 1.20, 2.12), Vector3(x + 0.10, s * 1.22, 1.98), Vector3(x + 0.04, s * 1.26, 1.90)], 0.014, C.BLK, 4)
		L.rod(b, T, Vector3(WX0 + 0.05, s * 1.14, 2.60), Vector3(WX1 - 0.05, s * 1.14, 2.60), 0.028, C.rp(lc), 6)
		L.rod(b, T, Vector3(XT + 0.20, s * 0.91, 2.62), Vector3(WX0 - 0.05, s * 0.91, 2.62), 0.026, C.rp(lc), 6)
		if s < 0.0:      # charge shelves by the ramp
			for z: float in [1.40, 1.72]:
				L.bx(b, T, -4.12, -3.16, -0.95, -0.77, z, z + 0.03, C.rp(C.OCHRE))
				L.rod(b, T, Vector3(-4.12, -0.77, z + 0.10), Vector3(-3.16, -0.77, z + 0.10), 0.010, C.rp(C.STEEL), 6)
			for x: float in [-4.12, -3.16]:
				L.bx(b, T, x - 0.015, x + 0.015, -0.95, -0.77, 1.34, 2.02, C.rp(C.BROWN))
		else:            # rack for a crippled robot, folded flat on the wall
			var x := -3.62
			L.bx(b, T, x - 0.15, x + 0.15, 0.87, 0.94, F + 0.06, F + 1.30, C.rp(Color8(82, 87, 95)), Vector3(0.02, 0, 0.02))
			L.bx(b, T, x - 0.14, x + 0.14, 0.82, 0.87, F + 0.22, F + 0.56, C.rp(C.DARK.lightened(0.12)), Vector3(0.02, 0, 0.02))
			for d: float in [-0.13, 0.13]:
				L.rod(b, T, Vector3(x + d, 0.85, F + 1.22), Vector3(x + d, 0.85, F + 0.84), 0.022, C.rp(C.PODD), 6)
				L.bx(b, T, x + d * 2.2 - 0.04, x + d * 2.2 + 0.04, 0.89, 0.95, F + 0.70, F + 0.84, C.rp(C.BLK))
	_racks(S, T)
	_dividers(S, T, bool(cut.get("div", true)))
	if front:
		_wall_gun(S, T, lc)
	C._dock(S, T, HD, -PI / 2, 0.53, 1.98, true, f(a, "clamp", 1.0))
	C._dock(S, T, SD, PI / 2, 0.45, 1.72, false, f(a, "clamp", 1.0))
	C.shade = 0.66

static func _racks(S, T) -> void:
	for i in 8:
		var at := seat(i)
		var F := M.sub(T, at.origin, atan2(at.basis.x.y, at.basis.x.x))
		var q := M.part(S, 1)
		L.bx(q, F, -0.34, -0.27, -0.15, 0.15, 0.0, 1.24, C.rp(Color8(82, 87, 95)), Vector3(0.02, 0.02, 0.02))
		L.bx(q, F, -0.28, -0.25, -0.09, 0.09, 0.52, 0.66, C.rp(C.BLK))
		L.bx(q, F, -0.29, 0.05, -0.14, 0.14, 0.20, 0.285, C.rp(C.DARK.lightened(0.1)), Vector3(0.02, 0.02, 0.02))
		L.rod(q, F, Vector3(-0.10, 0, 0.0), Vector3(-0.10, 0, 0.22), 0.05, C.rp(C.STEEL.darkened(0.3)), 8)
		for s: float in [-1.0, 1.0]:
			var h := Vector3(-0.28, s * 0.13, 1.17)
			var e := h + Vector3(cos(0.15), 0, sin(0.15)) * 0.34
			L.rod(q, F, h, e, 0.022, C.rp(C.PODD), 6)
			L.rod(q, F, e, e + Vector3(0.18, 0, -0.98).normalized() * 0.20, 0.020, C.rp(C.STEEL.darkened(0.2)), 6)

## Walls between seats and docks; the shelves on their front faces hold magazines (left) and shells and drones (right).
static func _dividers(S, T, full: bool) -> void:
	var F := FLOOR
	for s: float in [-1.0, 1.0]:
		var p := M.part(S, 1)
		var y0 := minf(s * 0.44, s * 1.28)
		var y1 := maxf(s * 0.44, s * 1.28)
		if not full:
			L.bx(p, T, -0.18, -0.12, y0, y1, F, F + 0.12, C.rp(C.TAN))
			M.dpoly(p, T, [Vector3(-0.18, y0, F + 0.124), Vector3(-0.12, y0, F + 0.124), Vector3(-0.12, y1, F + 0.124), Vector3(-0.18, y1, F + 0.124)], C.SECT, ZU)
			continue
		L.bx(p, T, -0.18, -0.12, y0, y1, F, F + 1.76, C.rp(Color8(58, 62, 68)))
		L.bx(p, T, -0.21, -0.09, s * 0.44 - 0.03, s * 0.44 + 0.03, F, F + 1.80, C.rp(C.BROWN))
		for z: float in ([0.42, 0.86, 1.30] if s < 0.0 else [0.38, 0.86, 1.18, 1.48]):
			L.bx(p, T, -0.12, 0.13, minf(s * 0.46, s * 1.25), maxf(s * 0.46, s * 1.25), F + z, F + z + 0.03, C.rp(C.OCHRE))
			L.rod(p, T, Vector3(0.12, s * 0.46, F + z + 0.12), Vector3(0.12, s * 1.25, F + z + 0.12), 0.011, C.rp(C.STEEL), 6)
		for y: float in [0.46, 1.25]:
			L.bx(p, T, -0.12, 0.13, s * y - 0.014, s * y + 0.014, F + 0.33, F + 1.70, C.rp(C.BROWN))

## Front wall: both halves of the BG-60 in arms at the heavy's right hand, the van's own computers beside them.
const GUNS := [[-1.26, FLOOR + 0.92], [-1.16, FLOOR + 1.42]]      # y from, bore height: body, barrel
static func _wall_gun(S, T, lc: Color) -> void:
	var p := M.part(S, 1)
	var X := Vector3(-1, 0, 0)
	for y: float in [-0.98, 0.10]:
		L.bx(p, T, FW - 0.08, FW - 0.01, y - 0.05, y + 0.05, F0(0.10), F0(1.80), C.rp(C.BROWN), Vector3(0.01, 0.01, 0.0))
	for v: Array in GUNS:
		for y: float in [-0.98, 0.10]:
			var z: float = v[1]
			L.bx(p, T, FW - 0.30, FW - 0.02, y - 0.04, y + 0.04, z - 0.21, z - 0.13, C.rp(C.OCHRE), Vector3(0.02, 0.01, 0.02))
			L.bx(p, T, FW - 0.33, FW - 0.28, y - 0.04, y + 0.04, z - 0.18, z - 0.02, C.rp(C.OCHRE), Vector3(0.01, 0.01, 0.01))
			L.rod(p, T, Vector3(FW - 0.04, y, z - 0.42), Vector3(FW - 0.22, y, z - 0.18), 0.022, C.rp(C.STEEL), 8)
	L.bx(p, T, FW - 0.14, FW - 0.01, 0.74, 1.20, F0(0.35), F0(1.55), C.rp(C.CREAM), Vector3(0.0, 0.02, 0.02))      # computer cabinet: no crew
	for i in 5:
		var z := F0(0.48 + i * 0.20)
		M.dpoly(p, T, [Vector3(FW - 0.143, 0.79, z), Vector3(FW - 0.143, 1.15, z), Vector3(FW - 0.143, 1.15, z + 0.13), Vector3(FW - 0.143, 0.79, z + 0.13)], C.BLK, X)
		for k in 3:
			C.disc(p, T, Vector3(FW - 0.146, 0.84 + k * 0.06, z + 0.065), X, 0.014, C.rl() if (i + k) % 3 else Color8(92, 97, 106), 8)
	for y: float in [-0.75, 0.0, 0.75]:
		L.rod(p, T, Vector3(FW - 0.05, y - 0.16, 2.70), Vector3(FW - 0.05, y + 0.16, 2.70), 0.026, C.rp(lc), 6)
static func F0(h: float) -> float:
	return FLOOR + h
