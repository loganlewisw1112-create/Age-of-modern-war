extends RefCounted
## Patrol walk, and there is somebody lying across the way. It does not slow down, does not look: both feet simply go higher for one stride. Three strides of walk.gd; joins the walk at any multiple of its cycle, start and end.
const R = preload("../rig.gd")
const H = preload("power_up.gd")
const W = preload("walk.gd")
const V = preload("../victims.gd")
const LEN := 3.12           # 3 * W.CYC
const BODY := 2.440         # metres ahead at t = 0: between the left foot that lands at 1.04 s and the right at 1.56 s
const HIGH := 0.30
static var lay := {}

static func info() -> Dictionary:
	return {"title": "Step over", "len": LEN, "loop": false, "cw": 76, "ch": 46, "px": 0.46, "py": 0.64}

static func ground(t: float) -> Vector2:
	return W.ground(t)

static func look(t: float) -> float:      # a check of the far side while its feet deal with the near
	return H.trk([[0.62, -0.10], [0.84, 0.44], [2.26, 0.44], [2.46, -0.10]], t)

static func swing(t: float, k: String) -> float:      # 0..1 of the swing that crosses the body
	var land := 1.56 if k == "r" else 2.08
	var d := W.CYC * (1.0 - W.DUTY)
	return clampf((t - land + d) / d, 0.0, 1.0)

static func pose(t: float) -> Dictionary:
	var p := W.pose(t)
	var ph := fposmod(t / W.CYC, 1.0)
	var y := look(t)
	p.cyaw = float(p.cyaw) + 0.14 * ((look(t - 0.16) + 0.10) - (W.scan(t - 0.16) + 0.10))
	p.hyaw = y
	p.hpitch = -0.13 - 0.03 * absf(y)
	p.hroll = 0.05 * y
	var sr := swing(t, "r")
	var sl := swing(t, "l")
	var br := pow(sin(PI * pow(sr, 1.18)), 1.25)
	var bl := pow(sin(PI * pow(sl, 0.74)), 1.25)
	p.fr = (p.fr as Vector3) + Vector3(0, 0.012, HIGH) * br
	p.fl = (p.fl as Vector3) + Vector3(0, -0.020, HIGH + 0.02) * bl
	p.frpitch = float(p.frpitch) * (1.0 - 0.75 * br) + 0.10 * br
	p.flpitch = float(p.flpitch) * (1.0 - 0.55 * bl) - 0.10 * bl
	p.pel = (p.pel as Vector3) + Vector3(-0.012 * br + 0.010 * bl, -0.016 * br + 0.016 * bl, 0.012 * (br + bl))
	p.proll = float(p.proll) + 0.045 * br - 0.045 * bl
	p.cpitch = float(p.cpitch) - 0.03 * (br + bl)
	W.carry(p, R.ready(), Vector3(0.0, 0.0, 0.007 * cos(2.0 * TAU * (ph - 0.38))), 0.022 * cos(2.0 * TAU * (ph - 0.42)))
	return p

static func victim(t: float) -> Dictionary:      # on his back, square across the path, long dead
	if lay.is_empty():
		var up := Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0))      # chest to the sky, head to the left of the path
		var tl := func(a: float) -> Basis: return Basis(Vector3(0, -1, 0), a)
		var d := V.full({"pel": Vector3(0, 0.10, 0.130), "pB": tl.call(0.10) * up, "cB": tl.call(-0.06) * up, "hB": tl.call(0.75) * up, "hoff": Vector3.ZERO,
			"fl": Vector3(0.20, 1.02, 0.075), "fr": Vector3(-0.07, 1.05, 0.075), "flB": tl.call(0.75) * up, "frB": tl.call(-0.95) * up, "kl": Vector3(0.45, 0, 1), "kr": Vector3(-0.3, 0, 1),
			"lh": {"p": Vector3(0.545, -0.60, 0.050), "x": Vector3(0.75, -0.55, -0.04), "z": Vector3(0, 0, -1), "curl": 0.45}, "rh": {"p": Vector3(-0.42, -0.66, 0.050), "x": Vector3(-0.45, -0.85, -0.04), "z": Vector3(0, 0, -1), "curl": 0.45},
			"polel": Vector3(0.6, 0.8, 0), "poler": Vector3(-0.6, 0.8, 0)})
		var G := Transform3D(Basis(Vector3(0.50, 0.86, 0.0).normalized(), Vector3(0, 0, 1), Vector3(0.86, -0.50, 0.0).normalized()), Vector3(-0.62, 0.50, 0.045))
		V.put_gun(d, G)
		d["wet"] = [["chest", Vector3(0.150, 0.04, 0.22), Vector3(1, 0, 0), 0.055], ["chest", Vector3(0.150, -0.05, 0.14), Vector3(1, 0, 0), 0.045]]
		d["die"] = 1.0
		lay["pose"] = d
	var o: Dictionary = (lay.pose as Dictionary).duplicate()
	o["root"] = Transform3D(Basis(), Vector3(BODY - ground(t).x, 0, 0))
	return o

static func props(S: Array, T: Dictionary, t: float) -> void:
	if V.none():
		return
	V.stain(S, T, Vector3(BODY - ground(t).x + 0.06, -0.26, 0), 0.30)
	V.build(S, T, victim(t))

static func effects(_S: Array, _T: Dictionary, _t: float) -> void:
	pass
