extends RefCounted
## Swings in on a rope at 6 m/s, boots first through the glass, lets go, arms over the face, lands on both feet, skids to a stop in a low crouch while the rifle comes off the back, and is aiming before the glass has settled.
## Ends exactly in R.combat() at x = GE from the wall. World origin: middle of the wall, floor level.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const K = preload("../terrain_kit.gd")
const LEN := 2.4
const HIT := 0.245           # boots meet the glass
const OFF := 0.31            # lets go of the rope
const TL := 0.655            # left boot lands, right one 0.045 later
const GE := 2.212
const Z0 := 0.45             # opening
const Z1 := 2.40
const YO := 0.80
const PX := [[-0.15, -3.20], [0.0, -2.30], [0.15, -1.40], [0.25, -0.82], [0.36, -0.28], [0.655, 1.23], [0.75, 1.62], [0.86, 1.93], [1.00, 2.10], [1.20, 2.15], [1.45, GE - 0.05], [1.70, GE - 0.055]]
const PZ := [[-0.10, 1.86], [0.0, 1.73], [0.15, 1.52], [0.30, 1.42], [0.42, 1.350], [0.55, 1.115], [0.655, 0.815], [0.74, 0.625], [0.85, 0.525], [0.98, 0.540], [1.22, 0.710], [1.50, 0.915], [1.66, 0.952], [1.85, 0.945]]
const PT := [[0.0, 0.0, 0.40, 0.0], [0.20, 0.0, 0.75, 0.0], [0.34, 0.0, 0.55, 0.0], [0.50, 0.0, 0.32, 0.0], [0.655, 0.05, 0.12, 0.0], [0.82, 0.12, -0.22, 0.0], [1.05, 0.18, -0.28, 0.0], [1.40, 0.24, -0.18, 0.0], [1.66, 0.24, -0.16, 0.0]]
const CT := [[0.0, 0.0, 0.20, 0.0], [0.20, 0.0, 0.50, 0.0], [0.34, 0.0, 0.28, 0.0], [0.50, -0.03, 0.02, 0.0], [0.655, 0.0, -0.10, 0.0], [0.82, 0.06, -0.58, 0.0], [1.05, 0.26, -0.62, 0.0], [1.40, 0.36, -0.48, 0.0], [1.66, 0.36, -0.46, 0.0]]
const HT := [[0.0, 0.0, -0.05, 0.0], [0.20, 0.0, 0.10, 0.0], [0.34, 0.0, -0.40, 0.0], [0.50, 0.0, -0.45, 0.0], [0.66, 0.0, -0.18, 0.0], [0.82, 0.0, 0.02, 0.0], [1.05, 0.02, -0.06, 0.06], [1.28, 0.02, -0.20, K.HROLL]]
const HO := [[0.0, 0.02, 0.0, 0.0], [0.85, 0.02, 0.0, 0.0], [1.26, 0.045, 0.060, -0.062]]
# boots in the air: sole from the hips
const AL := [[0.0, 0.62, -0.10, -0.42], [0.14, 0.80, -0.09, -0.28], [0.245, 0.86, -0.09, -0.24], [0.34, 0.68, -0.10, -0.34], [0.50, 0.55, -0.12, -0.55], [0.655, 0.37, -0.12, -0.80]]
const AR := [[0.0, 0.52, 0.11, -0.50], [0.14, 0.72, 0.10, -0.36], [0.245, 0.80, 0.10, -0.31], [0.34, 0.60, 0.12, -0.42], [0.50, 0.22, 0.14, -0.62], [0.70, -0.40, 0.15, -0.72]]
const TA := [[0.0, 0.0, 0.70, 0.0], [0.14, 0.0, 1.15, 0.0], [0.30, 0.0, 1.10, 0.0], [0.50, 0.0, 0.50, 0.0], [0.655, 0.0, 0.10, 0.0]]
const ANCHOR := Vector3(-1.1, 0, 10.5)
const GLASS := Color(0.74, 0.88, 0.90)

static func info() -> Dictionary:
	return {"title": "Through the window", "len": LEN, "loop": false, "cw": 70, "ch": 56, "px": 0.44, "py": 0.82}

static func ground(t: float) -> Vector2:
	return Vector2(K.c1(PX, t) + lerpf(0.0, 0.055, R.ss(1.2, 1.7, t)), 0)

static func skid(t: float) -> float:      # way the boots slide after touch-down: 4.2 m/s, braked at about one g
	var u := clampf(t - TL, 0.0, 0.42)
	return 4.2 * u - 5.0 * u * u

static func rope_at(t: float, s: float) -> Vector3:      # point on the rope, s metres above the right fist
	var p := Vector3(K.c1(PX, minf(t, OFF)) - 0.02, 0.0, K.c1(PZ, minf(t, OFF)) + 0.86)
	return p + (ANCHOR - p).normalized() * s

static func pose(t: float) -> Dictionary:
	var g := Vector3(ground(t).x, 0, 0)
	var pel := Vector3(K.c1(PX, t), 0.0, K.c1(PZ, t))
	var d := {"pel": pel - g, "pB": K.trk(PT, t), "cB": K.trk(CT, t), "hB": K.trk(HT, t), "hoff": K.c3(HO, t)}
	for q: Array in [["l", AL, TL, 0.27, -0.12, -0.04], ["r", AR, TL + 0.045, -0.31, 0.15, 0.55]]:
		var k: String = q[0]
		var on: float = q[2]
		var w := R.ss(on - 0.16, on, t)
		var s := Vector3(GE - 0.882 + float(q[3]) + skid(maxf(t, on)), q[4], 0)
		var pit: float = K.c1([[on, 0.10], [on + 0.05, 0.0], [on + 0.08, 0.0]] if k == "l" else [[on, -0.45], [on + 0.12, -0.55], [1.10, -0.42], [1.42, 0.0], [1.6, 0.0]], t)
		var b := K.trn(q[5], pit, 0)
		var piv := 0.135 if pit < 0.0 else -0.11
		var fl := s + Vector3(cos(float(q[5])), sin(float(q[5])), 0) * piv - b.x * piv
		var a := pel + K.c3(q[1], t)
		d["f" + k] = a.lerp(fl, w) - g
		d["f" + k + "B"] = K.trk(TA, t).orthonormalized().slerp(b, w)
		if t >= TL + 0.43:
			d["c" + k] = "flat" if absf(pit) < 0.004 else "ball"
	var up := R.ss(1.05, 1.5, t)
	var air := 1.0 - R.ss(0.50, 0.75, t)
	d["kl"] = K.kbase(d, "l").lerp(Vector3(0.45, -0.25, 1.0), air).lerp(Vector3(0.9, -0.35, 0.25), (1.0 - air) * (1.0 - up))
	d["kr"] = K.kbase(d, "r").lerp(Vector3(0.45, 0.25, 1.0), air).lerp(Vector3(0.85, 0.55, 0.0), (1.0 - air) * (1.0 - up))
	K.fit(d, [])
	d["lgrip"] = 0.63
	d["poler"] = K.c3([[0.0, 0.2, 0.9, -0.6], [0.36, 0.1, 0.9, -0.7], [0.60, -0.6, 0.8, 0.0], [0.90, -0.8, 0.8, 0.2], [1.28, -0.25, 0.42, -1.0]], t)
	d["polel"] = K.c3([[0.0, 0.2, -0.9, -0.6], [0.36, 0.1, -0.9, -0.7], [0.80, -0.5, -0.8, 0.0], [1.22, 0.15, -0.30, -1.0]], t)
	var hr := K.grab(rope_at(t, 0.0), Vector3(0.80, -0.35, 0.45), Vector3(0.1, 1.0, 0.3))
	var hl := K.grab(rope_at(t, -0.24), Vector3(0.85, 0.35, 0.40), Vector3(0.1, -1.0, 0.3))
	for n in 2:
		R.sight(d, Vector3(1, 0, 0))
		K.sling(d, 1.0 - R.ss(0.76, 1.22, t))
		K.hands(d, "r", [{"a": -1.0, "b": OFF, "h": hr}, {"a": 0.39, "b": 0.47, "h": K.off_hand(Vector3(0.27, 0.10, 0.47), Vector3(-0.1, -0.55, 0.85), Vector3(1.0, 0.1, 0.1), 0.9), "in": "chest", "arc": Vector3(-0.08, 0.16, 0.10)}, {"a": 0.74, "b": 9.0, "h": "rifle"}], t, g, false)
		K.hands(d, "l", [{"a": -1.0, "b": OFF, "h": hl}, {"a": 0.39, "b": 0.50, "h": K.off_hand(Vector3(0.31, -0.09, 0.40), Vector3(-0.1, 0.55, 0.85), Vector3(1.0, -0.1, 0.1), 0.9), "in": "chest", "arc": Vector3(0.04, -0.10, 0.0)}, {"a": 0.78, "b": 0.94, "h": K.off_hand(Vector3(0.24, -0.42, 0.10), Vector3(0.9, -0.3, -0.1), Vector3(0.1, -0.3, 1.0), 0.15), "in": "chest", "arc": Vector3(0.04, 0.0, -0.06)}, {"a": 1.24, "b": 9.0, "h": "rifle"}], t, g, false)
		if t < 0.74:
			K.clamp_hand(d, "r")
		if t < 1.24:
			K.clamp_hand(d, "l")
	return R.full(d)

static func boxes(t: float) -> Array:
	var g := ground(t).x
	return [[Vector3(-g, 0, Z0 * 0.5), Vector3(0.11, 2.0, Z0 * 0.5)], [Vector3(-g, 0, Z1 + 0.4), Vector3(0.11, 2.0, 0.4)]]

static func props(S: Array, T: Dictionary, t: float) -> void:
	var g := Vector3(ground(t).x, 0, 0)
	R.block(S, T, Vector3(0, -0.37, Z0 * 0.5) - g, Vector3(0.11, 1.33, Z0 * 0.5))
	R.block(S, T, Vector3(0, -0.37, Z1 + 0.30) - g, Vector3(0.11, 1.33, 0.30))
	R.block(S, T, Vector3(0, -YO - 0.45, (Z0 + Z1) * 0.5) - g, Vector3(0.11, 0.45, (Z1 - Z0) * 0.5))
	R.block(S, T, Vector3(0, YO + 0.08, (Z0 + Z1) * 0.5) - g, Vector3(0.11, 0.08, (Z1 - Z0) * 0.5))
	# rope: with the hands, then swinging back outside
	var p := rope_at(t, 0.0)
	var u := t - OFF
	if u > 0.0:
		p += Vector3(0.22 * sin(u * 4.5) * exp(-u * 0.9), 0.10 * sin(u * 3.0) * exp(-u), 0)
	var last := p + Vector3(0.05 * sin(t * 9.0) - 0.18, 0, -0.95)
	for i in range(1, 9):
		var q := last.lerp(p, i / 8.0) + Vector3(0.05 * sin(i * 0.8 + t * 8.0) * (1.0 - i / 8.0), 0, 0)
		K.rod(S, T, last - g, q - g, 0.013, R.CONCRETE, 6)
		last = q
	K.rod(S, T, p - g, ANCHOR - g, 0.013, R.CONCRETE, 6)

static func tri(pt: Dictionary, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	pt.dec.append({"k": "poly", "w": PackedVector3Array([a, b, c]), "col": col, "n": Vector3.ZERO})

static func effects(S: Array, T: Dictionary, t: float) -> void:
	var g := Vector3(ground(t).x, 0, 0)
	var pt := R.M.part(S, 8)
	if t < HIT:
		pt.dec.append({"k": "poly", "w": PackedVector3Array([Vector3(0, -YO, Z0) - g, Vector3(0, YO, Z0) - g, Vector3(0, YO, Z1) - g, Vector3(0, -YO, Z1) - g]), "col": Color(GLASS.r, GLASS.g, GLASS.b, 0.30), "n": Vector3.ZERO})
		for i in 3:
			var y := -0.45 + 0.16 * i
			tri(pt, Vector3(0.01, y, 1.35) - g, Vector3(0.01, y + 0.05, 1.35) - g, Vector3(0.01, y + 0.55, 2.2) - g, Color(1, 1, 1, 0.35))
		return
	for i in 26:         # teeth left in the frame
		var u := i / 26.0 * 4.0
		var e := fposmod(u, 1.0)
		var c: Vector3 = [Vector3(0, lerpf(-YO, YO, e), Z0), Vector3(0, YO, lerpf(Z0, Z1, e)), Vector3(0, lerpf(YO, -YO, e), Z1), Vector3(0, -YO, lerpf(Z1, Z0, e))][int(u)]
		var inn: Vector3 = [Vector3(0, 0, 1), Vector3(0, -1, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)][int(u)]
		var al: Vector3 = inn.cross(Vector3(1, 0, 0)) * (0.05 + 0.05 * K.hsh(i))
		tri(pt, c - al - g, c + al - g, c + inn * (0.05 + 0.13 * K.hsh(i + 40)) + al * (K.hsh(i + 9) - 0.5) - g, Color(GLASS.r, GLASS.g, GLASS.b, 0.55))
	for i in 110:
		var y0 := (K.hsh(i) - 0.5) * 2.0 * YO * 0.95
		var z0 := lerpf(Z0 + 0.05, Z1 - 0.05, K.hsh(i + 200))
		var c := Vector3(0.02, y0, z0)
		var off := Vector3(0, y0, z0 - 1.18)
		var far := off.length()
		var d := t - HIT - far / 12.0
		var sz := 0.035 + 0.085 * pow(K.hsh(i + 400), 1.6)
		var v := Vector3((5.0 * exp(-far * far * 2.2) + 0.9) * (0.55 + 0.8 * K.hsh(i + 500)), off.y * 2.2 + 0.8 * (K.hsh(i + 600) - 0.5), off.z * 1.3 + 1.2 * (K.hsh(i + 700) - 0.2))
		var p := c
		var x := Vector3(0, cos(i * 1.7), sin(i * 1.7))
		var w := Vector3(0, -sin(i * 1.7), cos(i * 1.7))
		var a := 0.45
		if d > 0.0:
			var r: Array = R.bounce(c, v, d, 0.010, 0.35, 0.22, i * 1.31, 11.0 + 9.0 * K.hsh(i + 800))
			p = r[0]
			x = r[1]
			if p.z <= 0.022:
				w = Vector3(-x.y, x.x, 0)
				a = 0.42
			else:
				w = x.cross(Vector3(sin(i * 2.2), cos(i * 2.2), 0.3)).normalized()
				a = 0.58 if fposmod(d * (3.0 + 4.0 * K.hsh(i + 900)) + K.hsh(i), 1.0) < 0.35 else 0.42      # flashes as it turns
		var col := Color(GLASS.r, GLASS.g, GLASS.b, a) if a < 0.5 else Color(1, 1, 1, 0.58)
		tri(pt, p - x * sz - w * sz * 0.5 - g, p + x * sz * (0.6 + K.hsh(i + 33)) - w * sz * 0.4 - g, p + w * sz * (0.6 + 0.8 * K.hsh(i + 44)) - g, col)
	for i in 30:         # splinters
		var a := i * 2.4
		var d := t - HIT
		var v := Vector3(3.0 + 3.5 * K.hsh(i + 70), 1.8 * cos(a), 0.6 + 1.8 * sin(a))
		var p := Vector3(0.05, 0.15 * cos(a), 1.15 + 0.15 * sin(a)) + v * d - Vector3(0, 0, 4.905 * d * d)
		if d < 0.6 and p.z > 0.0:
			R.M.dline(pt, T, p - g, p - v * 0.012 - g, Color(0.90, 0.97, 1.0, 0.9))
	K.dust(S, Vector3(GE - 0.55, -0.12, 0) - g, t - TL, 0.18, Vector3(0.35, -0.10, 0), 0.7)
	K.dust(S, Vector3(GE - 0.95, 0.15, 0) - g, t - TL - 0.05, 0.18, Vector3(0.35, 0.12, 0), 0.7)
	K.dust(S, Vector3(GE + 0.15, -0.12, 0) - g, t - TL - 0.22, 0.15, Vector3(0.10, -0.12, 0), 0.6)
