extends RefCounted
## Under fire from behind: eight smoke tubes fire, the grenades burst in a half circle round its tail, and it pulls away behind the wall while the enemy shoots blind.
const R = preload("../rig.gd")
const N = preload("../nightline.gd")
const V = preload("../nightmove.gd")
const M = R.M
const Z := Vector3(0, 0, 1)
const LEN := 8.4
const POP := 1.15      # first tube
const GO := 2.35
const FLY := 1.18      # seconds in the air
const V0 := 7.6

static func info() -> Dictionary:
	return {"title": "Nightline: smoke screen, pulls away", "len": LEN, "loop": false, "cw": 236, "ch": 164, "px": 0.5, "py": 0.56, "K": 6, "views": [180, 262]}
static func speed(t: float) -> float:
	return V.V.path([[0.0, 0.0], [GO, 0.0], [GO + 1.2, 2.1], [GO + 4.0, 6.2], [LEN + 1.0, 8.0]], t)
static func steer(t: float) -> float:
	return -0.10 * R.ss(GO + 1.2, GO + 2.4, t)
static func tab() -> Array:
	return V.drive("smoke", LEN, speed, steer)
static func ground(t: float) -> Vector2:      # the camera holds the smoke first, then goes after the van
	var p := V.place(tab(), t)
	return Vector2(-2.2, 0).lerp(Vector2(p.x - 2.6, p.y * 0.8), R.ss(GO + 0.4, LEN + 0.6, t))
static func when(s: float, k: int) -> float:
	return POP + 0.09 * k + (0.045 if s > 0.0 else 0.0)
static func load_(t: float) -> Array:
	var o := V.want(tab(), t, V.wheels(tab(), t))
	for s: float in [-1.0, 1.0]:
		for k in 4:
			if t >= when(s, k) and t < when(s, k) + 0.04:
				o[0] -= 0.05
				o[2] += 0.05 * s
				o[1] += 0.02
	return o
static func car(t: float) -> Dictionary:
	var q := V.V.spring("nsmoke", load_, t, 9.0, 0.42)
	return {"light": "off", "g": V.wheels(tab(), t), "steer": steer(t), "spin": V.spin(tab(), t), "heave": q[0], "pitch": q[1], "roll": q[2]}
static func stand(T: Dictionary, t: float) -> Dictionary:
	var p := V.place(tab(), t)
	var g := ground(t)
	return M.sub(T, Vector3(p.x - g.x, p.y - g.y, 0), p.z)
static func squad(_t: float) -> Array:
	return []
static func props(S: Array, T: Dictionary, t: float) -> void:
	N.nightline(S, stand(T, t), car(t))
## Enemy rounds: [time, from, to (world, or body point when it hits), hits]
static func rows() -> Array:
	var o: Array = []
	for b: Array in [[0.15, 4, true, 1.0], [0.62, 4, true, -1.0], [1.35, 4, true, 1.0], [1.95, 3, true, -1.0], [2.95, 4, false, 1.0], [3.75, 4, false, -1.0], [4.70, 4, false, 1.0], [5.75, 3, false, -1.0]]:
		for k in int(b[1]):
			var h := V.FX.hs(k, float(b[0]) * 7.0)
			var h2 := V.FX.hs(k, float(b[0]) * 11.0)
			var from := Vector3(-19.0, float(b[3]) * 4.6, 1.15)
			if b[2]:
				o.append([float(b[0]) + 0.095 * k, from, Vector3(-4.42, (1.02 + 0.24 * h) * (1.0 if h2 > 0.5 else -1.0) if k % 2 else (h - 0.5) * 1.7, 0.95 + 1.6 * h2), true])
			else:      # where it was: wide and high
				o.append([float(b[0]) + 0.095 * k, from, Vector3(4.0, float(b[3]) * (-2.6 - 2.2 * h) - 0.8, 1.0 + 1.6 * h2), false])
	return o
static func gren(s: float, k: int) -> Array:      # [mouth, speed] in the world: the van stands still then
	var X := V.V.frame(N.body(M.pose(Vector2.ZERO, 0.0), car(when(s, k) - 0.01)))
	var q := V.tube(s, k)
	return [X * (q[0] as Vector3), X.basis * (q[1] as Vector3) * [5.9, 7.0, 7.4, 6.6][k]]
static func effects(S: Array, T: Dictionary, t: float) -> void:
	var g := ground(t)
	var W := Vector3(-g.x, -g.y, 0)
	V.dust(S, tab(), ground, t, 0.36, 0.8)
	var pt := M.part(S, 8)
	for s: float in [-1.0, 1.0]:
		for k in 4:
			var d := t - when(s, k)
			if d < 0.0:
				continue
			var q := gren(s, k)
			var o: Vector3 = q[0]
			var v: Vector3 = q[1]
			var x := v.normalized()
			if d < 0.06:
				R.puff(pt, o + W + x * 0.12, 0.17, Color(1.0, 0.62, 0.28, 0.5 * (1.0 - d / 0.06)))
			if d < 0.9:      # breath from the tube
				var e := d / 0.9
				for j in 4:
					R.puff(pt, o + W + x * (0.15 + (0.35 + 0.30 * j) * sqrt(e)) + Z * 0.4 * e, 0.07 + (0.20 + 0.05 * j) * sqrt(e), Color(0.80, 0.80, 0.79, 0.20 * (1.0 - e)))
			var at := func(a: float) -> Vector3: return o + v * a - Z * 4.905 * a * a
			if d < FLY:
				var p: Vector3 = at.call(d)
				var u := Vector3(cos(d * 14.0), 0.3, sin(d * 14.0)).normalized()
				M.cyl(M.part(S, 7), T, p + W, u, 0.038, 0.075, 8, V.C.rp(V.C.PODD))
				var pts: Array = []
				var ra: Array = []
				var al: Array = []
				for j in 7:
					var a := maxf(0.0, d - 0.045 * j)
					pts.append((at.call(a) as Vector3) + W + Z * 0.06 * j * d)
					ra.append(0.025 + 0.022 * j)
					al.append(Color(0.82, 0.82, 0.80, 0.34 * (1.0 - j / 6.0) * minf(1.0, d * 6.0)))
				V.FX.tubes(pt, pts, ra, al, 6)
			else:
				var c: Vector3 = at.call(FLY)
				c.z = maxf(0.15, c.z)
				if d - FLY < 0.10:
					R.flash(S, c + W, d - FLY, 0.5, 0.10)
				if d - FLY < 0.6:      # white fingers thrown out of the burst
					for j in 6:
						var h := V.FX.hs(j, k + s * 3.0)
						var a := TAU * j / 6.0 + h
						var e := d - FLY
						var l := 1.9 * (1.0 - exp(-5.0 * e))
						V.FX.tubes(pt, [c + W, c + W + Vector3(cos(a), sin(a), 0.5 * h) * l * 0.55, c + W + Vector3(cos(a), sin(a), 0.35 * h) * l - Z * 1.5 * e * e], [0.10, 0.16 + 0.3 * e, 0.05], [Color(0.88, 0.88, 0.86, 0.32 * (1.0 - e / 0.6)), Color(0.86, 0.86, 0.84, 0.30 * (1.0 - e / 0.6)), Color(0.84, 0.84, 0.82, 0.0)], 6)
				V.cloud(S, Vector3(c.x, c.y, 0.0) + W, d - FLY, [1.75, 1.6, 1.45, 1.35][k], k * 1.7 + s, 14.0, 1.0)
	# enemy fire
	var i := 0
	for r: Array in rows():
		i += 1
		var d := t - float(r[0])
		if d < 0.0 or d > 1.0:
			continue
		var from: Vector3 = r[1]
		var to: Vector3 = r[2]
		var ft := V.FX.fly_time(from, to)
		if r[3]:
			to = V.V.frame(N.body(stand(M.pose(Vector2.ZERO, 0.0), float(r[0]) + ft), car(float(r[0]) + ft))) * to
			var g1 := ground(float(r[0]) + ft)
			to += Vector3(g1.x, g1.y, 0)
			V.FX.ricochet(S, T, to + W, Vector3(-1, 0.3 * signf(to.y), 0.25).normalized(), d - ft, i)
		V.FX.incoming(S, T, t, [[r[0], from + W, to + W, r[3]]])
