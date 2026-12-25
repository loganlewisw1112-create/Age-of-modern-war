extends RefCounted
## For emergencies: rolling, the turret swings out, both armoured boxes rise out of its flanks and four heavy missiles leave one after the other; the boxes sink back flush.
const R = preload("../rig.gd")
const C = preload("../mastodon.gd")
const V = preload("../mastmove.gd")
const FX = preload("../ship_fx.gd")
const M = R.M
const LEN := 8.4
const OUT := 0.75
const IN := 5.55
const YAW := -0.42
const SHOT := [[2.30, 0], [2.85, 3], [3.55, 1], [4.10, 2]]      # time, tube
const OPT := {"v0": 13.0, "acc": 120.0, "speed": 95.0, "bow": 0.30, "size": 1.05, "smoke": 1.15}

static func info() -> Dictionary:
	return {"title": "Mastodon: missile boxes", "len": LEN, "loop": false, "cw": 232, "ch": 166, "px": 0.46, "py": 0.62, "K": 8, "views": [315, 25]}
static func speed(t: float) -> float:
	return 2.6
static func way(_t: float) -> Array:
	return [Vector3(1, 0, 0), Vector3.ZERO, 0.0]
static func tab() -> Dictionary:
	return V.drive("mis", LEN, speed, way)
static func ground(t: float) -> Vector2:
	return V.mid(tab(), t) + Vector2(1.5, 0)
static func load_(t: float) -> Array:
	var o := V.want(tab(), t, V.wheels(tab(), t))
	for s: Array in SHOT:
		var d := t - float(s[0])
		if d >= 0.0 and d < 0.07:
			o[1] += 0.055
			o[2] += 0.050 * (-1.0 if int(s[1]) < 2 else 1.0)
	return o
static func yaw(t: float) -> float:
	return YAW * R.ss(0.35, 1.55, t) * (1.0 - R.ss(6.3, 7.6, t))
static func car(t: float) -> Dictionary:
	var a := V.base(tab(), "mmis", load_, t)
	a["tyaw"] = yaw(t)
	a["elev"] = 0.06 + 0.10 * R.ss(0.8, 1.6, t) * (1.0 - R.ss(6.3, 7.4, t))
	a["mis"] = V.rise(t, OUT, IN, 0.95, 1.15)
	var f: Array = []
	for s: Array in SHOT:
		if t >= float(s[0]):
			f.append(int(s[1]))
	a["fired"] = f
	return a
static func squad(_t: float) -> Array:
	return []
static func props(S: Array, T: Dictionary, t: float) -> void:
	C.mastodon(S, V.stand(T, tab(), t, ground(t)), car(t))
static func effects(S: Array, T: Dictionary, t: float) -> void:
	V.dust(S, tab(), ground, t, 0.50)
	var pt := M.part(S, 8)
	for s: Array in SHOT:
		var t0 := float(s[0])
		var d := t - t0
		if d < 0.0 or d > 3.6:
			continue
		var X := V.hull(tab(), t0, ground(t0), car(t0 - 0.02))
		var q := V.tube(X, yaw(t0), s[1])
		var o: Vector3 = q[0]
		var x: Vector3 = q[1]
		var to := o + Vector3(cos(YAW), sin(YAW), 0) * 80.0 + Vector3(0, (float(s[1]) - 1.5) * 1.6, 3.0)
		var opt := OPT.duplicate()
		opt["t0"] = t0
		opt["ground"] = ground
		FX.missile(S, T, d, o, x, to, opt)
		var back := R.gshift(ground, t0, d)
		if d < 0.9:      # gas thrown out of both ends of the tube
			var g := d / 0.9
			for k in 12:
				var h := FX.hs(k, t0)
				var e := -1.0 if k % 2 == 0 else 1.0
				var p := o - x * (1.25 if e < 0.0 else 0.0)
				R.puff(pt, p + back + x * e * (0.2 + (0.4 + 2.0 * h) * sqrt(g)) + Vector3(0, (h - 0.5) * 0.6 * g, 0.55 * g * h), 0.10 + 0.38 * sqrt(g), Color(0.82, 0.83, 0.84, 0.15 * (1.0 - g)))
		if d < 0.10:
			R.flash(S, o + back + x * 0.2, d, 0.55, 0.10)
			R.flash(S, o + back - x * 1.4, d, 0.45, 0.10)
