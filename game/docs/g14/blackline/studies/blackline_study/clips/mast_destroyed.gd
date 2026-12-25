extends RefCounted
## Empty on its way back. A near miss, a hit that breaks the left front wheel and kills the drive, then the magazine goes: the turret is thrown off, both flank doors fly, the ramp drops, it sinks on its belly and burns out.
const R = preload("../rig.gd")
const C = preload("../mastodon.gd")
const V = preload("../mastmove.gd")
const FX = preload("../ship_fx.gd")
const M = R.M
const Z := Vector3(0, 0, 1)
const LEN := 10.6
const H1 := 0.75
const H2 := 1.60
const H3 := 4.05
const V0 := 5.8
const LAND := 1.95

static func info() -> Dictionary:
	return {"title": "Mastodon: destroyed", "len": LEN, "loop": false, "cw": 290, "ch": 214, "px": 0.5, "py": 0.57, "K": 6, "views": [225, 135]}
static func speed(t: float) -> float:
	return V.path([[0.0, V0], [H2, V0], [H2 + 0.6, 3.6], [H2 + 2.0, 0.0], [LEN + 2.0, 0.0]], t)
static func way(t: float) -> Array:
	return [Vector3(1, 0, V.path([[0.0, 0.0], [H2, 0.0], [H2 + 0.5, -0.075], [LEN + 2.0, -0.075]], t)), Vector3.ZERO, 0.0]
static func tab() -> Dictionary:
	return V.drive("dead", LEN, speed, way)
static func skid(t: float) -> float:
	return -0.16 * R.ss(H2 + 0.05, H2 + 1.8, t)
static func ground(t: float) -> Vector2:
	return V.mid(tab(), t)
static func load_(t: float) -> Array:
	var o := V.want(tab(), t, V.wheels(tab(), t))
	if t > H1 and t < H1 + 0.08:
		o[2] -= 0.55
	if t > H2 and t < H2 + 0.08:
		o[1] += 0.40
		o[0] += 0.30
		o[2] -= 0.45
	var s2 := R.ss(H2, H2 + 0.7, t)      # nose down on the broken corner
	o[1] -= 0.034 * s2
	o[2] -= 0.034 * s2
	o[0] -= 0.06 * s2
	if t > H3 and t < H3 + 0.09:
		o[0] += 1.7
		o[1] -= 0.22
	var s := R.ss(H3 + 0.2, H3 + 1.3, t)
	o[0] -= 0.40 * s
	o[1] += 0.022 * s
	o[2] += 0.012 * s
	return o
static func fall(t0: float, T: float, t: float) -> float:      # drops like a weight, bounces once
	var s := clampf((t - t0) / T, 0.0, 1.0)
	var d := t - t0 - T
	return s * s * s - (0.06 * sin(PI * d / 0.32) if d > 0.0 and d < 0.32 else 0.0)
static func car(t: float) -> Dictionary:
	var a := V.base(tab(), "mdead", load_, t, 6.4, lerpf(0.34, 0.72, R.ss(H3, H3 + 0.6, t)))
	var s2 := R.ss(H2, H2 + 0.22, t)
	var s := R.ss(H3 + 0.1, H3 + 1.1, t)
	a["lean"] = [0.20 * s2 + 0.10 * s, 0.13 * s, 0.10 * s, 0.17 * s]
	a.steers[0] += 0.34 * s2
	a.steers[1] += 0.10 * s
	a.steers[3] -= 0.12 * s
	var fl := 1.0
	if t > H2 and t < H3:
		fl = 0.15 if FX.hs(floorf(t * 14.0), 5.0) < 0.2 + 0.7 * R.ss(H2, H3 - 0.4, t) else 1.0
	a["redl"] = fl if t < H3 else 0.0
	a["lamp"] = fl if t < H3 else 0.0
	a["light"] = "red" if t < H2 else "off"
	a["tyaw"] = 0.30 * R.ss(H1, H1 + 0.7, t)
	a["elev"] = 0.05 - 0.10 * R.ss(H2, H2 + 0.7, t)
	a["dgel"] = -0.12 - 0.5 * fall(H2 + 0.3, 0.5, t)
	if t >= H3:
		a["noturret"] = true
		a["nodoors"] = true
		a["ramp"] = fall(H3 + 0.05, 0.62, t)
		a["burn"] = 0.80 * R.ss(H3, H3 + 0.5, t) + 0.10 * R.ss(H3 + 1.5, LEN, t)
	return a
static func on(p: Vector3) -> Callable:
	return func(q: float) -> Vector3: return V.hull(tab(), q, ground(q), car(q), skid(q)) * p
static func back(t0: float, t: float) -> Vector3:
	var g := ground(t0) - ground(t)
	return Vector3(g.x, g.y, 0)
static func squad(_t: float) -> Array:
	return []
## The turret in one piece: up, once over, down on its roof beside the left rear wheel; rocks to rest.
static func hat(d: float) -> Transform3D:
	var c0 := C.TC + Vector3(0, 0, 0.30)
	var u := minf(d, LAND)
	var k := u / LAND
	var vz := (0.60 - c0.z + 4.905 * LAND * LAND) / LAND
	var p := c0 + Vector3(-3.7 * k, -7.0 * k, vz * u - 4.905 * u * u)
	var a := (PI + 0.10) * k
	var d2 := d - LAND
	if d2 > 0.0:
		p.y -= 0.7 * (1.0 - exp(-3.0 * d2))
		p.z += 0.16 * absf(sin(6.0 * d2)) * exp(-3.5 * d2)
		a += 0.14 * sin(8.0 * d2) * exp(-3.0 * d2) - 0.02 * minf(1.0, d2)
	return Transform3D(Basis(Z, 0.30 - 1.1 * k) * Basis(Vector3(1, 0, 0), a) * Basis(Vector3(0, 1, 0), 0.35 * sin(PI * k)), p) * Transform3D(Basis.IDENTITY, -c0)
static func door(s: float, d: float) -> Transform3D:      # one flank's doors, still joined: out, over, flat on the ground
	var c0 := Vector3(-0.42, s * 1.95, 2.45)
	var land := 1.10 if s < 0.0 else 1.28
	var u := minf(d, land)
	var k := u / land
	var far := 4.4 if s < 0.0 else 5.4
	var vz := (0.12 - c0.z + 4.905 * land * land) / land
	var p := c0 + Vector3((1.2 if s < 0.0 else -1.0) * k, s * far * k, vz * u - 4.905 * u * u)
	var turns := (PI / 2 + TAU * (1.0 if s > 0.0 else 0.0)) * k
	var d2 := d - land
	if d2 > 0.0:
		p.y += s * 0.6 * (1.0 - exp(-4.0 * d2))
		p.z += 0.10 * absf(sin(9.0 * d2)) * exp(-5.0 * d2)
		turns += 0.08 * sin(9.0 * d2) * exp(-5.0 * d2)
	return Transform3D(Basis(Z, (0.5 if s < 0.0 else -0.4) * k) * Basis(Vector3(1, 0, 0), -s * turns), p) * Transform3D(Basis.IDENTITY, -c0)
static func props(S: Array, T: Dictionary, t: float) -> void:
	var W := V.stand(T, tab(), t, ground(t), skid(t))
	var a := car(t)
	var n: int = S.size()
	C.mastodon(S, W, a)
	if t >= H3:
		var X := V.V.frame(V.stand(M.pose(Vector2.ZERO, 0.0), tab(), H3, ground(H3), skid(H3)))
		var I := M.pose(Vector2.ZERO, 0.0)
		var k: int = S.size()
		C.turret(S, I, {"elev": -0.18, "redl": 0.0}, true)
		R._move(S, k, S.size(), X * hat(t - H3))
		for s: float in [-1.0, 1.0]:
			k = S.size()
			C._doors(S, I, s, 0.0, true)
			R._move(S, k, S.size(), X * door(s, t - H3))
		V.V.scorch(S, n, 0.62 * R.ss(H3, H3 + 0.4, t) + 0.15 * R.ss(H3 + 1.0, LEN, t))
	else:
		V.V.scorch(S, n, 0.20 * R.ss(H2, H2 + 0.6, t))
	if t >= H2:
		var F := M.sub(W, Vector3(C.FX, -C.WY, C.WR) + C.lift(a, C.FX, -1.0), a.steers[0], 0.0, a.lean[0])
		V.wound(S, F, Vector3(0.20, -0.80, 0.82), Vector3(0, -1, 0), 0.36, t - H2, 3.0)
		V.wound(S, F, Vector3(-0.75, -0.80, 0.70), Vector3(0, -1, 0), 0.15, t - H2, 6.0)
	V.NM.scraps(S, T, on(Vector3(2.4, -2.9, 1.6)).call(H2), Vector3(0.5, -0.9, 0), t - H2, 12, 4.0, back(H2, t), 1.4)
	V.NM.scraps(S, T, on(Vector3(0.6, 0, 4.0)).call(H3), Vector3(-0.2, 0, 0.2), t - H3, 18, 9.0, back(H3, t), 1.6)
static func effects(S: Array, T: Dictionary, t: float) -> void:
	V.dust(S, tab(), ground, t, 0.60)
	FX.blast(S, T, Vector3(1.5, -6.0, 0.2) + back(H1, t), t - H1, 0.70)
	FX.blast(S, T, (on(Vector3(2.5, -3.0, 1.5)).call(H2) as Vector3) + back(H2, t), t - H2, 0.66, {"air": true})
	FX.blast(S, T, (on(Vector3(0.6, 0.0, 3.7)).call(H3) as Vector3) + back(H3, t), t - H3, 1.35, {"air": true})
	FX.blast(S, T, (on(Vector3(-2.6, 0.0, 2.4)).call(H3) as Vector3) + back(H3, t), t - H3 - 0.10, 0.9, {"air": true})
	var d := t - H3
	if d >= 0.0 and d < 0.5:      # fire driven out of every opening
		var g := d / 0.5
		var X := V.hull(tab(), t, ground(t), car(t), skid(t))
		var pt := M.part(S, 8)
		for q: Array in [[Vector3(-0.42, -1.9, 2.5), Vector3(0, -1, 0.25)], [Vector3(-0.42, 1.9, 2.5), Vector3(0, 1, 0.25)], [Vector3(-7.0, 0, 2.5), Vector3(-1, 0, 0.10)], [Vector3(0.92, 0, 4.0), Vector3(0.05, 0, 1.35)]]:
			var o := X * (q[0] as Vector3)
			var e := X.basis * (q[1] as Vector3) * (5.0 * sqrt(g) + 0.4)
			for w: Array in [[1.10, Color(1.0, 0.36, 0.08, 0.20)], [0.76, Color(1.0, 0.62, 0.20, 0.26)], [0.42, Color(1.0, 0.93, 0.68, 0.34)]]:
				var c: Color = w[1]
				c.a *= 1.0 - g
				FX.tubes(pt, [o, o + e * 0.45, o + e * 0.8, o + e], [float(w[0]) * 0.8, float(w[0]) * 1.2, float(w[0]), 0.05], [c, c, c, Color(c.r, c.g * 0.7, c.b * 0.6, 0.0)])
	var X3 := V.V.frame(V.stand(M.pose(Vector2.ZERO, 0.0), tab(), H3, ground(H3), skid(H3)))
	for s: float in [-1.0, 1.0]:
		var ld := 1.10 if s < 0.0 else 1.28
		var c := X3 * (door(s, ld) * Vector3(-0.42, s * 1.95, 2.45))
		for k in 3:
			R.dust(S, Vector3(c.x + 0.7 * (k - 1), c.y, 0.05), d - ld - 0.03 * k, 0.75, Vector3(0, 0.4 * s, 0), 1.0)
	var c := X3 * (hat(LAND) * (C.TC + Vector3(0, 0, 0.3)))
	for k in 6:
		R.dust(S, Vector3(c.x + 1.3 * cos(k * 1.05), c.y + 1.0 * sin(k * 1.05), 0.06), d - LAND - 0.02 * k, 1.0, Vector3(cos(k * 1.05), sin(k * 1.05), 0) * 0.6, 1.1)
	for k in 4:
		var e := X3 * Vector3(-9.3, 0.7 * (k - 1.5), 0)
		R.dust(S, Vector3(e.x, e.y, 0.05), d - 0.66, 0.80, Vector3(-0.4, 0, 0), 1.0)
	V.V.burn(S, T, on(Vector3(2.6, -2.45, 1.7)), t, H2 + 0.12, 0.85, 0.75, 2)
	V.V.burn(S, T, on(Vector3(0.92, 0.0, 3.75)), t, H3 + 0.25, 1.55, 1.15, 5)
	V.V.burn(S, T, on(Vector3(-0.42, -1.55, 1.9)), t, H3 + 0.35, 1.05, 0.55, 7)
	V.V.burn(S, T, on(Vector3(-0.42, 1.55, 1.9)), t, H3 + 0.45, 0.95, 0.5, 9)
	V.V.burn(S, T, on(Vector3(-5.8, 0.1, 1.9)), t, H3 + 0.55, 1.20, 0.85, 12)
	V.V.burn(S, T, func(_q: float) -> Vector3: return X3 * (hat(9.0) * (C.TC + Vector3(-0.3, 0, 0.1))), t, H3 + LAND + 0.25, 0.60, 0.5, 15)
