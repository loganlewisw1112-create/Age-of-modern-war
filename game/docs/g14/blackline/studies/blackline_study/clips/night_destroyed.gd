extends RefCounted
## Empty on its way back. A near miss, then a hit in the nose that kills the drive and drags it round; it stops, and what it still carries goes up: both side doors are thrown off, the ramp drops, it sinks on its springs and burns out.
const R = preload("../rig.gd")
const N = preload("../nightline.gd")
const V = preload("../nightmove.gd")
const FX = preload("../ship_fx.gd")
const M = R.M
const Z := Vector3(0, 0, 1)
const LEN := 9.4
const H1 := 0.70
const H2 := 1.40
const H3 := 3.55
const V0 := 8.0

static func info() -> Dictionary:
	return {"title": "Nightline: destroyed", "len": LEN, "loop": false, "cw": 186, "ch": 130, "px": 0.5, "py": 0.60, "K": 8, "views": [300, 165]}
static func speed(t: float) -> float:
	return V.V.path([[0.0, V0], [H2, V0], [H2 + 0.5, 5.2], [H2 + 1.75, 0.0], [LEN + 1.0, 0.0]], t)
static func steer(t: float) -> float:
	return V.V.path([[0.0, 0.0], [H1, 0.0], [H1 + 0.2, 0.05], [H2, -0.03], [H2 + 0.35, -0.36], [H2 + 1.6, -0.40], [LEN, -0.40]], t)
static func tab() -> Array:
	return V.drive("dead", LEN, speed, steer)
static func skid(t: float) -> float:
	return -0.34 * R.ss(H2 + 0.05, H2 + 1.55, t)
static func ground(t: float) -> Vector2:
	var p := V.place(tab(), t)
	return Vector2(p.x, p.y)
static func load_(t: float) -> Array:
	var o := V.want(tab(), t, V.wheels(tab(), t))
	if t > H1 and t < H1 + 0.07:
		o[2] += 0.60
	if t > H2 and t < H2 + 0.08:
		o[1] += 0.40
		o[0] += 0.25
	var s2 := R.ss(H2, H2 + 0.6, t)      # nose down on a broken front corner
	o[1] -= 0.030 * s2
	o[2] -= 0.030 * s2
	if t > H3 and t < H3 + 0.08:
		o[0] += 1.25
		o[1] += 0.22
	var s := R.ss(H3 + 0.15, H3 + 1.1, t)
	o[0] -= 0.17 * s
	o[1] += 0.045 * s
	o[2] += 0.050 * s
	return o
static func fall(t0: float, T: float, t: float) -> float:      # drops like a weight, bounces once
	var s := clampf((t - t0) / T, 0.0, 1.0)
	var d := t - t0 - T
	return s * s * s - (0.07 * sin(PI * d / 0.30) if d > 0.0 and d < 0.30 else 0.0)
static func car(t: float) -> Dictionary:
	var q := V.V.spring("ndead", load_, t, 9.0, lerpf(0.36, 0.75, R.ss(H3, H3 + 0.6, t)))
	var fl := 0.0
	if t > H2 and t < H3:
		fl = 1.0 if FX.hs(floorf(t * 14.0), 5.0) < 0.2 + 0.7 * R.ss(H2, H3 - 0.4, t) else 0.0
	var s2 := R.ss(H2, H2 + 0.2, t)
	var s := R.ss(H3 + 0.1, H3 + 0.9, t)
	var a := {"light": "off", "g": V.wheels(tab(), t), "steer": steer(t), "spin": V.spin(tab(), t), "heave": q[0], "pitch": q[1], "roll": q[2], "dark": 1.0 if t >= H3 else fl,
		"camber": [-0.10 * s2 - 0.06 * s, 0.10 * s, -0.10 * s, 0.12 * s], "toe": [0.22 * s2, 0.0, 0.0, 0.0]}
	if t >= H3:
		a["skip"] = ["door-1", "door1"]
		a["ramp"] = fall(H3 + 0.03, 0.42, t)
	return V.hang(a)
static func stand(T: Dictionary, t: float) -> Dictionary:
	return M.sub(T, Vector3.ZERO, V.place(tab(), t).z + skid(t))
static func on(p: Vector3) -> Callable:
	return func(q: float) -> Vector3: return V.V.frame(N.body(stand(M.pose(Vector2.ZERO, 0.0), q), car(q))) * p
static func back(t0: float, t: float) -> Vector3:
	var g := ground(t0) - ground(t)
	return Vector3(g.x, g.y, 0)
static func squad(_t: float) -> Array:
	return []
## A side door in one piece: out, over once, slides and lies flat. s = its side; in the frame the van stood in when it went.
static func door(s: float, d: float) -> Transform3D:
	var c0 := Vector3(0.78, s * 1.36, 1.50)
	var land := 1.05 if s < 0.0 else 1.22
	var k := clampf(d / land, 0.0, 1.0)
	var far := 3.6 if s < 0.0 else 4.3
	var u := minf(d, land)
	var vz := (0.10 - c0.z + 4.905 * land * land) / land
	var p := c0 + Vector3((0.9 if s < 0.0 else -0.8) * k, s * far * k, vz * u - 4.905 * u * u)
	var turns := (PI / 2 + TAU * (0.0 if s < 0.0 else 1.0)) * k
	var d2 := d - land
	if d2 > 0.0:
		p.y += s * 0.55 * (1.0 - exp(-4.0 * d2))
		p.z += 0.10 * absf(sin(9.0 * d2)) * exp(-5.0 * d2)
		turns += 0.10 * sin(9.0 * d2) * exp(-5.0 * d2)
	return Transform3D(Basis(Z, (0.6 if s < 0.0 else -0.5) * k) * Basis(Vector3(1, 0, 0), -s * turns), p) * Transform3D(Basis.IDENTITY, -c0)
static func props(S: Array, T: Dictionary, t: float) -> void:
	var W := stand(T, t)
	var a := car(t)
	var n: int = S.size()
	N.nightline(S, W, a)
	if t >= H3:
		var X := V.V.frame(stand(M.pose(Vector2.ZERO, 0.0), H3))
		for s: float in [-1.0, 1.0]:
			var k: int = S.size()
			N._door(S, M.pose(Vector2.ZERO, 0.0), s, 0.0)
			var D := X * door(s, t - H3)
			D.origin += back(H3, t)
			R._move(S, k, S.size(), D)
	V.V.scorch(S, n, 0.22 * R.ss(H2, H2 + 0.6, t) + 0.55 * R.ss(H3, H3 + 0.25, t) + 0.20 * R.ss(H3 + 1.0, LEN, t))
	if float(a.dark) > 0.5:      # the small blue lights die with the drive
		for i in range(n, S.size()):
			for d in S[i].dec:
				if d.has("col") and (bool(d.get("team", false)) or (d.col as Color).b > (d.col as Color).r + 0.25):
					d["team"] = false
					d.col = Color(0.06, 0.07, 0.09, (d.col as Color).a)
			for fc in S[i].f:
				if fc.get("col") is Color and (fc.col as Color).b > (fc.col as Color).r + 0.25:
					fc.col = Color(0.06, 0.07, 0.09)
	V.scraps(S, T, on(Vector3(3.6, -0.4, 1.7)).call(H2), Vector3(0.7, -0.6, 0), t - H2, 8, 4.0, back(H2, t), 0.8)
	V.scraps(S, T, on(Vector3(-0.8, 0, 2.6)).call(H3), Vector3(-0.4, 0, 0), t - H3, 13, 9.0, back(H3, t))
static func effects(S: Array, T: Dictionary, t: float) -> void:
	V.dust(S, tab(), ground, t, 0.42)
	FX.blast(S, T, Vector3(0.8, 3.1, 0.2) + back(H1, t), t - H1, 0.50)
	FX.blast(S, T, (on(Vector3(3.9, -0.4, 1.4)).call(H2) as Vector3) + back(H2, t), t - H2, 0.48, {"air": true})
	FX.blast(S, T, (on(Vector3(-0.9, 0.0, 1.9)).call(H3) as Vector3) + back(H3, t), t - H3, 0.95, {"air": true})
	var d := t - H3
	if d >= 0.0 and d < 0.42:      # fire driven out through the openings
		var g := d / 0.42
		var X := V.V.frame(N.body(stand(M.pose(Vector2.ZERO, 0.0), t), car(t)))
		var pt := M.part(S, 8)
		for q: Array in [[Vector3(0.78, -1.3, 1.6), Vector3(0, -1, 0.25)], [Vector3(0.78, 1.3, 1.6), Vector3(0, 1, 0.25)], [Vector3(-4.3, 0, 1.7), Vector3(-1, 0, 0.12)]]:
			var o := X * (q[0] as Vector3)
			var e := X.basis * (q[1] as Vector3) * (3.4 * sqrt(g) + 0.3)
			for w: Array in [[0.75, Color(1.0, 0.36, 0.08, 0.20)], [0.52, Color(1.0, 0.62, 0.20, 0.26)], [0.28, Color(1.0, 0.93, 0.68, 0.34)]]:
				var c: Color = w[1]
				c.a *= 1.0 - g
				FX.tubes(pt, [o, o + e * 0.45, o + e * 0.8, o + e], [float(w[0]) * 0.8, float(w[0]) * 1.2, float(w[0]), 0.05], [c, c, c, Color(c.r, c.g * 0.7, c.b * 0.6, 0.0)])
	for s: float in [-1.0, 1.0]:      # doors land, ramp lands
		var ld := 1.05 if s < 0.0 else 1.22
		var c := V.V.frame(stand(M.pose(Vector2.ZERO, 0.0), H3)) * (door(s, ld) * Vector3(0.78, s * 1.36, 1.5))
		for k in 3:
			R.dust(S, Vector3(c.x + 0.5 * (k - 1), c.y, 0.05), d - ld - 0.03 * k, 0.55, Vector3(0, 0.4 * s, 0), 1.0)
	for k in 3:
		var c := V.V.frame(stand(M.pose(Vector2.ZERO, 0.0), H3)) * Vector3(-6.3, 0.7 * (k - 1), 0)
		R.dust(S, Vector3(c.x, c.y, 0.05), d - 0.45, 0.60, Vector3(-0.3, 0, 0), 1.0)
	V.V.burn(S, T, on(Vector3(3.45, -0.25, 1.95)), t, H2 + 0.12, 0.72, 0.75, 2)
	V.V.burn(S, T, on(Vector3(0.75, -0.95, 1.30)), t, H3 + 0.22, 0.95, 0.6, 5)
	V.V.burn(S, T, on(Vector3(0.80, 0.95, 1.30)), t, H3 + 0.30, 0.85, 0.5, 7)
	V.V.burn(S, T, on(Vector3(-3.4, 0.0, 1.25)), t, H3 + 0.40, 1.05, 0.8, 9)
	V.V.burn(S, T, on(Vector3(-1.95, -0.3, 3.05)), t, H3 + 0.75, 0.90, 1.0, 12)
