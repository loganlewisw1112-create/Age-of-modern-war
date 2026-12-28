extends RefCounted
## HERO CLIP. Behind enemy lines, silent. The ship comes in low from the right, stands on its tail, brakes to a hover, drops the rear door level. Twelve robots run off the edge
## two files wide, fall, brake with one short burn, land, throw their jetpacks off. The first pair kills a sentry pair with aimed suppressed shots while the rest are still in the air.
## The ring closes robot by robot; the ship turns, dips its nose and leaves over them. One-shot. World metres, landing zone at 0,0; the engine is drop_kit.gd.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const M = R.M
const K = preload("../veh_kit.gd")
const V = preload("../victims.gd")
const FX = preload("../ship_fx.gd")
const DK = preload("../drop_kit.gd")
const Q = preload("squad_patrol.gd")
const LEN := 19.9
const Z := Vector3(0, 0, 1)
const HOVER := Vector2(14.4, 0)

static func info() -> Dictionary:
	return {"title": "Dropship: jetpack drop behind enemy lines", "len": LEN, "loop": false, "cw": 400, "ch": 270, "px": 0.5, "py": 0.72, "views": [180, 270], "K": 4.5}

static func ground(_t: float) -> Vector2:
	return Vector2.ZERO

# ================================================================ the ship
static func keys() -> Array:      # [t, x, y, z, yaw]
	var o := []
	for q: Array in [[0.0, 52.0, 8.6], [0.6, 39.6, 7.8], [1.5, 22.3, 6.7], [2.4, 9.9, 5.9], [3.3, 2.5, 5.4], [4.2, 0.0, 5.2]]:      # way still to go, height
		o.append([q[0], HOVER.x - 0.7071 * float(q[1]), HOVER.y + 0.7071 * float(q[1]), q[2], -45.0 * (1.0 - R.ss(1.8, 4.4, q[0]))])
	o.append_array([[11.2, HOVER.x, 0.0, 5.2, 0.0], [12.9, HOVER.x + 1.4, 1.6, 6.2, 52.0], [14.3, HOVER.x - 0.8, 4.2, 7.0, 128.0], [15.3, HOVER.x - 7.0, 5.9, 7.2, 162.0], [16.3, HOVER.x - 18.5, 8.8, 7.4, 166.0], [17.3, HOVER.x - 35.0, 12.9, 8.2, 166.0], [18.3, HOVER.x - 56.0, 18.1, 9.8, 166.0]])
	return o

static func st(t: float) -> Dictionary:
	var P := FX.path("jet_drop", keys(), LEN, {"in": true, "out": true})
	var d := R.ss(2.35, 3.35, t)
	d += 0.018 * exp(-5.0 * (t - 3.35)) * sin(30.0 * (t - 3.35)) if t > 3.35 else 0.0
	d *= 1.0 - R.ss(11.05, 12.2, t)
	var y0 := PI
	return FX.fly(P, t, {"gear": 0.0, "door": d, "grip": 1.0 - R.ss(2.7, 3.1, t), "guns": {
		"rear_l": Vector2(y0 + 0.25 + 0.32 * sin(t * 0.83 + 0.4) * R.ss(1.0, 3.0, t), -0.34 + 0.10 * sin(t * 1.7)), "rear_r": Vector2(y0 - 0.27 + 0.32 * sin(t * 0.71 + 2.6) * R.ss(1.0, 3.0, t), -0.32 + 0.10 * sin(t * 1.3 + 1.0)),
		"chin": Vector2(0.7 * sin(t * 0.67 + 1.0), -0.35 + 0.12 * sin(t * 1.1))}})

# ================================================================ the robots
static func ringp(deg: float, r: float) -> Vector2:
	return Vector2(-1.0, 0.0) + Vector2.from_angle(deg_to_rad(deg)) * r

static func aim_at(i: int, z := 1.20) -> Vector3:
	return Vector3(FOES[i].at.x, FOES[i].at.y, z)

static func plan() -> Array:
	var d := func(x: float) -> float: return deg_to_rad(x)
	return [
		{"rack": 11, "y": 0.62, "off": 4.98, "land": Vector2(-1.9, 1.25), "H": d.call(150), "hop": 0.75, "free": 0.86, "v2": 2.3, "h3": 0.95, "fist": 0.0, "pop": 1.62, "side": 0.54, "up": 0.80,
			"mv": [[0.40, 0.62, [Vector2(-2.85, 1.85)], d.call(142), 0.0, {"n": 2}], [2.05, 1.93, [ringp(152, 6.4)], d.call(152), 1.0, {"n": 7}]], "fire": [[0.92, 3, aim_at(1)], [1.34, 2, aim_at(1, 0.9)]], "sweep": [[11.0, 0.0], [12.2, -0.30], [14.6, 0.25], [17.0, -0.12]]},
		{"rack": 5, "y": -0.60, "off": 5.26, "land": Vector2(-1.2, -1.15), "H": d.call(156), "hop": 0.55, "free": 0.92, "v2": 2.1, "h3": 0.90, "fist": 1.0, "pop": 1.30, "side": -1.08, "up": 0.86,
			"mv": [[0.44, 0.58, [Vector2(-2.15, -0.85)], d.call(150), 0.0, {"n": 2, "ft": "l"}], [1.72, 2.15, [ringp(-172, 6.3)], d.call(-172), 0.0, {"n": 8}]], "fire": [[0.90, 3, aim_at(0)], [1.26, 1, aim_at(0, 1.45)]], "sweep": [[10.4, 0.0], [11.4, 0.35], [13.8, -0.20], [16.4, 0.10]]},
		{"rack": 10, "y": 0.55, "off": 5.74, "land": Vector2(-0.3, 1.55), "H": d.call(150), "hop": 0.85, "free": 0.90, "v2": 2.4, "h3": 1.00, "fist": 1.0, "pop": 0.74, "side": -0.72, "up": 1.15,
			"mv": [[0.46, 2.15, [ringp(103, 6.0)], d.call(103), 1.0, {"n": 8}]], "sweep": [[11.6, 0.0], [13.0, 0.30], [15.6, -0.28], [18.2, 0.0]]},
		{"rack": 4, "y": -0.66, "off": 6.22, "land": Vector2(-1.9, -1.45), "H": d.call(-160), "hop": 0.60, "free": 0.84, "v2": 2.0, "h3": 0.85, "fist": 0.0, "pop": 0.92, "side": 0.9, "up": 1.30,
			"mv": [[0.40, 1.98, [ringp(-112, 6.2)], d.call(-112), 0.0, {"n": 7}]], "sweep": [[11.0, 0.0], [12.6, -0.32], [15.0, 0.22], [17.5, 0.0]]},
		{"rack": 9, "y": 0.58, "off": 6.80, "land": Vector2(-2.3, 0.95), "H": d.call(165), "hop": 0.50, "free": 0.95, "v2": 2.5, "h3": 0.95, "fist": 0.0, "pop": 0.66, "side": -0.9, "up": 1.05,
			"mv": [[0.38, 2.05, [ringp(127, 6.7)], d.call(127), 0.0, {"n": 8}]], "sweep": [[10.8, 0.0], [12.0, 0.25], [14.2, -0.30], [16.8, 0.14]]},
		{"rack": 3, "y": -0.56, "off": 7.28, "land": Vector2(-0.8, -1.35), "H": d.call(-165), "hop": 0.90, "free": 0.88, "v2": 2.2, "h3": 0.92, "fist": 1.0, "pop": 1.25, "side": -1.08, "up": 1.40,
			"mv": [[0.48, 2.56, [ringp(-141, 6.6)], d.call(-141), 1.0, {"n": 10}]], "sweep": [[12.2, 0.0], [13.6, 0.28], [16.0, -0.24], [18.4, 0.0]]},
		{"rack": 8, "y": 0.64, "off": 7.84, "land": Vector2(-1.3, 1.60), "H": d.call(100), "hop": 0.70, "free": 0.86, "v2": 2.1, "h3": 0.88, "fist": 0.0, "pop": 0.82, "side": 0.9, "up": 1.20,
			"mv": [[0.40, 1.79, [ringp(76, 5.9)], d.call(76), 0.0, {"n": 7}]], "sweep": [[12.0, 0.0], [13.2, -0.30], [15.4, 0.26], [17.8, 0.05]]},
		{"rack": 2, "y": -0.62, "off": 8.38, "land": Vector2(-2.2, -1.10), "H": d.call(-150), "hop": 0.65, "free": 0.93, "v2": 2.4, "h3": 1.00, "fist": 1.0, "pop": 0.70, "side": -0.54, "up": 1.10,
			"mv": [[0.46, 2.09, [ringp(-83, 6.0)], d.call(-83), 1.0, {"n": 8}]], "sweep": [[12.8, 0.0], [14.0, 0.22], [16.4, -0.30], [18.6, 0.0]]},
		{"rack": 7, "y": 0.56, "off": 8.84, "land": Vector2(-0.4, 1.20), "H": d.call(74), "hop": 0.80, "free": 0.90, "v2": 2.2, "h3": 0.90, "fist": 1.0, "pop": 0.95, "side": 0.9, "up": 1.35,
			"mv": [[0.46, 1.79, [ringp(49, 5.7)], d.call(49), 1.0, {"n": 7}]], "sweep": [[13.0, 0.0], [14.4, -0.26], [16.6, 0.24], [18.8, 0.0]]},
		{"rack": 1, "y": -0.60, "off": 9.40, "land": Vector2(-1.1, -1.50), "H": d.call(-125), "hop": 0.55, "free": 0.85, "v2": 2.0, "h3": 0.86, "fist": 0.0, "pop": 0.78, "side": 0.36, "up": 1.15,
			"mv": [[0.38, 2.05, [ringp(-55, 5.8)], d.call(-55), 0.0, {"n": 8}]], "sweep": [[13.4, 0.0], [14.6, 0.30], [16.9, -0.20], [18.9, 0.0]]},
		{"rack": 6, "y": 0.60, "off": 9.90, "land": Vector2(-1.0, 0.95), "H": d.call(48), "hop": 0.70, "free": 0.92, "v2": 2.3, "h3": 0.96, "fist": 0.0, "pop": 0.88, "side": 0.72, "up": 1.25,
			"mv": [[0.40, 2.31, [ringp(21, 5.6)], d.call(21), 0.0, {"n": 9}]], "sweep": [[14.0, 0.0], [15.2, 0.20], [17.2, -0.24], [19.0, 0.0]]},
		{"rack": 0, "y": -0.58, "off": 10.46, "land": Vector2(-1.6, -1.05), "H": d.call(-100), "hop": 0.60, "free": 0.90, "v2": 2.2, "h3": 0.92, "fist": 1.0, "pop": 0.84, "side": -0.9, "up": 1.25,
			"mv": [[0.48, 2.56, [ringp(-24, 5.7)], d.call(-24), 1.0, {"n": 10}]], "sweep": [[14.6, 0.0], [15.8, -0.24], [17.8, 0.18], [19.2, 0.0]]}]

static func setup() -> void:
	DK.bay_open = 2.3
	DK.setup(plan(), st)
	if falls.is_empty():
		for i in 2:
			var e := fend(i)
			var p := foe_up(i, e)
			var u: Vector3 = FOES[i].push
			falls.append(V.ragdoll(p, {"all": u * 0.30, "chest": u, "sh_l": u * 0.8, "neck": u * 0.8, "crown": u * 0.5}, 2.4, {"tone": 0.40, "fade": 0.20}))
			guns.append(V.toss(V.gun_x(p), u * 0.4 + Z * 0.8, Vector3(1.5, 2.5 - i, 1.0), 2.2))

static func squad(t: float) -> Array:
	setup()
	var o := []
	for i in DK.bots.size():
		if t > float(DK.bots[i].off) + 0.35:      # still aboard: drawn in effects(), the hull's shadow already covers them
			o.append(DK.rob(i, t))
	return o

# ================================================================ the sentries
static var falls: Array = []
static var guns: Array = []
# turns: [from, to, yaw]
static func fend(i: int) -> float:      # the first round of the robot that has him lands
	for s: Dictionary in DK.rounds:
		if int(s.i) == 1 - i:
			return float(s.t) + float(s.L) / DK.VT
	return 99.0
const FOES := [
	{"at": Vector2(-9.4, 4.4), "yaw": 2.75, "turns": [[1.75, 2.45, 0.15], [2.75, 3.25, -0.18]], "push": Vector3(-2.0, 1.1, 0.2)},
	{"at": Vector2(-8.2, 7.1), "yaw": -1.75, "turns": [[1.45, 2.15, -0.75]], "push": Vector3(-1.5, 1.7, 0.2)}]

static func foe_up(i: int, t: float) -> Dictionary:
	var f: Dictionary = FOES[i]
	var w := R.ss(2.6, 3.7, t)      # the wind
	var gust := w * (0.5 + 0.5 * sin(t * 5.3 + i * 2.0)) * 0.10
	var a := V.stand()      # talking, rifle low
	a["cyaw"] = 0.06 * sin(t * 1.1 + i)
	a["hyaw"] = [0.35, -0.15][i] + 0.10 * sin(t * 1.7 + i * 2.0)
	var look := R.ss([1.15, 0.95][i], [1.45, 1.25][i], t) * (1.0 - R.ss(1.8, 2.4, t))
	a["hyaw"] = lerpf(a.hyaw, [-1.0, 1.1][i], look)
	a["hpitch"] = 0.45 * look
	var b := V.full({"pel": Vector3(0.05, 0, 0.80), "ppitch": -0.18, "cpitch": -0.34 - gust, "cyaw": 0.25, "hyaw": 0.12, "hpitch": 0.10, "fl": Vector3(0.24, -0.14, 0), "fr": Vector3(-0.28, 0.15, 0), "fryaw": 0.5,
		"rp": Vector3(0.12, 0.20, 1.16), "rd": Vector3(0.62, -0.30, -0.72), "ru": Vector3(0.5, -0.1, 0.85),
		"lh": {"p": Vector3(0.40, -0.02, 1.50 + 0.02 * sin(t * 9.0)), "x": Vector3(0.0, 0.9, 0.35), "z": Vector3(1, 0, 0.1), "curl": 0.35}, "polel": Vector3(0.4, -1.0, -0.5)})      # braced, forearm before his face
	if i == 1:
		b.merge({"pel": Vector3(0.0, 0, 0.72), "cpitch": -0.50 - gust, "hpitch": 0.20, "lh": {"p": Vector3(0.30, -0.10, 1.42), "x": Vector3(-0.2, 0.75, 0.6), "z": Vector3(0.5, -0.6, 0.6), "curl": 0.5}}, true)
	var c := V.aim()      # sees them, too late
	c["cpitch"] = -0.10
	c.merge({"rd": Vector3(0.96, -0.05, -0.12), "rp": Vector3(0.12, 0.10, 1.33)}, true)
	var p := R.mix(R.mix(a, b, R.ss(2.35 + 0.2 * i, 3.2 + 0.2 * i, t)), c, R.ss(fend(i) - [0.80, 0.55][i], fend(i) + [0.05, 0.15][i], t))
	# feet: each one stays where it stands until its own step
	var yaw := func(x: float) -> float:
		var y: float = f.yaw
		for q: Array in f.turns:
			y = lerpf(y, y + wrapf(float(q[2]) - y, -PI, PI), R.ss(q[0], q[1], x))
		return y
	var at := Vector3(f.at.x, f.at.y, 0)
	var X := V.place(yaw.call(t), at)
	var steps := {"l": [], "r": []}
	for q: Array in f.turns:
		var m := (float(q[0]) + float(q[1])) * 0.5
		(steps.l as Array).append([float(q[0]) - 0.05, m + 0.02])
		(steps.r as Array).append([m, float(q[1]) + 0.10])
	(steps.l as Array).append([3.35, 3.60])
	(steps.r as Array).append([3.62, 3.90])
	var spot := func(k: String, x: float) -> Vector3:
		var e := R.ss(2.6, 3.3, x)
		return V.place(yaw.call(x), at) * (a["f" + k] as Vector3).lerp(b["f" + k], e)
	for k: String in ["l", "r"]:
		var pos: Vector3 = spot.call(k, 0.0)
		var fy: float = yaw.call(0.0)
		var lift := 0.0
		for q: Array in steps[k]:
			if t >= float(q[1]):
				pos = spot.call(k, q[1])
				fy = yaw.call(q[1])
			elif t > float(q[0]):
				var s := R.ss(q[0], q[1], t)
				pos = pos.lerp(spot.call(k, q[1]), s)
				fy = lerpf(fy, yaw.call(q[1]), s)
				lift = 0.10 * sin(PI * s)
				break
			else:
				break
		p["f" + k] = X.affine_inverse() * pos + Z * lift
		p["f" + k + "yaw"] = wrapf(fy - float(yaw.call(t)), -PI, PI) + (0.25 if k == "r" else -0.10)
	p["root"] = X
	return p

static func foe(i: int, t: float) -> Dictionary:
	var d := t - fend(i)
	if d < 0.0:
		return foe_up(i, t)
	var p := V.at(falls[i], d)
	V.put_gun(p, V.at_x(guns[i], d))
	return p

# ================================================================ scenery and drawing
const OLIVE := [Color8(38, 42, 28), Color8(58, 63, 43), Color8(78, 84, 58), Color8(98, 104, 74), Color8(116, 122, 88), Color8(144, 150, 112)]
static func props(S: Array, T: Dictionary, t: float) -> void:
	setup()
	scenery(S, T, t)
	FX.shadow(S, st(t))
	DK.packs(S, T, t, true)

static func scenery(S: Array, T: Dictionary, t: float) -> void:
	# the relay the pair was guarding: crates, a radio and a whip aerial that bends in the downwash
	R.block(S, T, Vector3(-6.5, 9.0, 0.32), Vector3(0.36, 0.60, 0.32), OLIVE)
	R.block(S, T, Vector3(-6.45, 8.85, 0.86), Vector3(0.26, 0.36, 0.22), OLIVE)
	R.block(S, T, Vector3(-7.3, 9.75, 0.24), Vector3(0.30, 0.42, 0.24), OLIVE)
	R.block(S, T, Vector3(-6.73, 8.85, 0.88), Vector3(0.02, 0.24, 0.12), R.STEEL, 0.005)
	var pt := M.part(S, 0)
	var w := FX.wash(st(t)) * R.ss(1.2, 2.8, t) * (1.0 - R.ss(15.2, 17.4, t))
	var a := Vector3(-6.42, 9.0, 1.06)
	var d := Vector3(-0.8, 0.45, 0) * (0.9 * w + 0.05 * sin(t * 13.0) * w)
	for i in 6:
		var b := a + (Z + d * (i + 1) * 0.36).normalized() * 0.42
		B.rod(pt, T, a, b, 0.018 - 0.002 * i, B.ST, 5)
		a = b
	for i in 2:
		V.build(S, T, foe(i, t))

static func effects(S: Array, T: Dictionary, t: float) -> void:
	setup()
	if FX.layered:      # the top picture is laid over the first: what stands in front of a robot must be in it too
		scenery(S, T, t)
	FX.ship(S, T, st(t))
	DK.aboard(S, T, t)
	DK.packs(S, T, t)
	DK.fx(S, T, t)
	FX.downwash(S, T, t, st)
	for i in 2:
		var d := t - fend(i)
		if d > 0.0 and d < 1.6:
			V.hurt(S, T, (falls[i][0].root as Transform3D) * ((falls[i][0].pel as Vector3) + Vector3(0.05, 0, 0.40)) if (falls[i][0] as Dictionary).has("root") else (falls[i][0].pel as Vector3) + Z * 0.40, (FOES[i].push as Vector3).normalized() * -0.4 + Z * 0.3, d, 0.6, i + 2)
			V.thud(S, (V.at(falls[i], 0.7).pel as Vector3) * Vector3(1, 1, 0), d - 0.55, 0.30, 0.8)
