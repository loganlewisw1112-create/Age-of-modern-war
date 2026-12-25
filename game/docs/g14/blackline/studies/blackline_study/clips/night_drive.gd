extends RefCounted
## Fast and quiet: swerves round broken barriers at speed, runs over rubble, brakes hard, turns tight and pulls away.
const R = preload("../rig.gd")
const N = preload("../nightline.gd")
const V = preload("../nightmove.gd")
const LD = preload("life_drive.gd")      # broken concrete
const M = R.M
const LEN := 9.0
# barriers it goes round, then low rubble it runs over: x, y, half length, half width, height, turn
const BAR := [[17.6, 1.05, 1.15, 0.36, 0.85, 0.35], [20.3, 1.8, 1.0, 0.36, 0.80, -0.25], [29.4, 4.2, 1.2, 0.36, 0.85, 0.15], [15.2, 1.9, 0.35, 0.30, 0.42, 0.9]]
const ROCK := [[7.6, 1.19, 0.42, 0.36, 0.13, 0.05], [9.6, -1.19, 0.46, 0.36, 0.15, -0.05], [31.6, 0.0, 0.0, 0.0, 0.0, 0.0]]
const SPD := [[0.0, 10.0], [3.55, 10.0], [4.85, 3.6], [6.0, 3.9], [9.0, 9.2]]
const STR := [[0.0, 0.0], [0.62, 0.0], [1.02, -0.26], [1.36, -0.22], [1.88, 0.26], [2.22, 0.23], [2.66, -0.03], [3.1, 0.0], [3.9, 0.03], [4.65, 0.42], [6.55, 0.40], [7.35, 0.0], [9.0, 0.0]]

static func info() -> Dictionary:
	return {"title": "Nightline: swerve, rubble, hard brake, tight turn", "len": LEN, "loop": false, "cw": 156, "ch": 112, "px": 0.52, "py": 0.59, "K": 9, "views": [315, 25]}
static func speed(t: float) -> float:
	return V.V.path(SPD, t)
static func steer(t: float) -> float:
	return V.V.path(STR, t)
static func tab() -> Array:
	return V.drive("drive", LEN, speed, steer)
static func ground(t: float) -> Vector2:
	var p := V.place(tab(), t)
	return Vector2(p.x, p.y)
static func lift(x: float, y: float) -> float:
	var g := 0.0
	for r: Array in ROCK:
		var dy := absf(y - float(r[1])) - float(r[3])
		var dx := maxf(0.0, absf(x - float(r[0])) - float(r[2]))
		if float(r[4]) > 0.0 and dy < 0.2 and dx < N.WR:
			g = maxf(g, (float(r[4]) + sqrt(N.WR * N.WR - dx * dx) - N.WR) * (1.0 - R.ss(0.0, 0.2, dy)))
	return g
static func gs(t: float) -> Array:
	return V.wheels(tab(), t, lift)
static func load_(t: float) -> Array:
	return V.want(tab(), t, gs(t))
static func car(t: float) -> Dictionary:
	var q := V.V.spring("ndrive", load_, t, 9.0, 0.42)
	return {"light": "off", "g": gs(t), "steer": steer(t), "spin": V.spin(tab(), t), "heave": q[0], "pitch": q[1], "roll": q[2]}
static func squad(_t: float) -> Array:
	return []
static func props(S: Array, T: Dictionary, t: float) -> void:
	var g := ground(t)
	for i in BAR.size() + ROCK.size():
		var r: Array = BAR[i] if i < BAR.size() else ROCK[i - BAR.size()]
		var c := Vector3(float(r[0]) - g.x, float(r[1]) - g.y, 0)
		if c.length() > 10.5 or float(r[4]) <= 0.0:
			continue
		var F := M.sub(T, c, r[5])
		LD.lump(S, F, r[2], r[3], r[4], i + 3)
		for k in 5:
			var h := V.FX.hs(i, k + 20.0)
			var an := k * 1.26 + h
			LD.lump(S, M.sub(F, Vector3(cos(an) * (float(r[2]) + 0.16), sin(an) * (float(r[3]) + 0.14), 0), h * 6.0), 0.05 + 0.07 * h, 0.04 + 0.05 * h, 0.04 + 0.06 * h, i * 7 + k + 30)
	N.nightline(S, M.sub(T, Vector3.ZERO, V.place(tab(), t).z), car(t))
static func effects(S: Array, _T: Dictionary, t: float) -> void:
	V.dust(S, tab(), ground, t, 0.42)
	for i in 8:      # tyres bite when it brakes
		var b := 3.75 + 0.13 * i
		for k in [0, 1]:
			var q := V.hub(tab(), b, k) - ground(t)
			R.dust(S, Vector3(q.x, q.y, 0.05), t - b, 0.42, Vector3(0.25, 0, 0), 1.0)
static func dbg() -> void:
	for i in 19:
		var t := i * 0.5
		var p := V.place(tab(), t)
		var q := V.V.spring("ndrive", load_, t, 9.0, 0.42)
		print("CHK t %.1f at %.1f %.1f heading %.2f  heave %.3f pitch %.3f roll %.3f" % [t, p.x, p.y, p.z, q[0], q[1], q[2]])
