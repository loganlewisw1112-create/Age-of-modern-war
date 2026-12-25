extends RefCounted
## Study stills of the support pair and the HR-25. VSTAGE picks the picture: rifle_right, rifle_left, rifle_34, rifle_rear, rifle_split, rifle_recoil, rifle_size, ...
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const K = preload("../veh_kit.gd")
const H = preload("../breaker_gun.gd")
const U = preload("../support.gd")
const D = preload("../smg45.gd")
const M = R.M
const LEN := 1.0
# the camera: right, up and toward the viewer, so a model can be turned to any view
const CR := Vector3(0.70711, -0.70711, 0)
const CU := Vector3(-0.35355, -0.35355, 0.86603)

static func info() -> Dictionary:
	return {"title": "Support pair study", "len": LEN, "loop": false, "cw": 40, "ch": 30, "py": 0.75}

static func squad(_t: float) -> Array:
	return []

static func stage() -> String:
	return K.env("VSTAGE")

## Frame seen from yaw a (0 = muzzle to the right, side on) and tilt b (camera looks down by b), with x = 0.5 of the length in the middle.
static func view(T: Dictionary, a: float, b: float, mid := Vector3(1.375, 0, 0), at := Vector2.ZERO) -> Dictionary:
	var c := CR.cross(CU)
	c = c if c.dot(Vector3(1, 1, 1)) > 0.0 else -c
	var up := CU * cos(b) + c * sin(b)
	var tw := c * cos(b) - CU * sin(b)
	var x := CR * cos(a) + tw * sin(a)
	var F := B.fx(T, Vector3.ZERO, x, up)
	var o := -B.bp(F, mid) + CR * at.x + CU * at.y
	return B.fx(T, o, x, up)

## Hip carry: the waist rail holds the gun, the right hand steers it by the grip, the left by the carry handle.
static func base() -> Dictionary:
	return R.full({"pel": Vector3(0, 0, 1.095), "cyaw": 0.42, "cpitch": -0.14, "hyaw": -0.10, "hpitch": -0.08, "fl": Vector3(0.14, -0.23, 0), "fr": Vector3(-0.14, 0.23, 0),
		"flyaw": -0.20, "fryaw": 0.36, "polel": Vector3(-0.1, -0.8, -0.8), "poler": Vector3(-1.0, 0.5, -0.3)})
static func carry() -> Dictionary:
	return U.rail_gun(base(), 0.0)

static func loose(side: float) -> Dictionary:      # a hand hanging free
	return {"p": Vector3(0.10, side * 0.36, 1.00), "x": Vector3(0.25, 0, -1).normalized(), "z": Vector3(0, side, 0), "curl": 0.45}

## The change-over: 1 muzzle tips up, 2 round to the back, 3 locked, submachine gun drawn and unfolded, up to the eye.
static func swap(n: int) -> Dictionary:
	var p := base()
	if n == 1:
		p.cyaw = 0.20
		p = U.rail_gun(p, 0.38)
		p["lh"] = loose(-1.0)
		return p
	if n == 2:
		p.cyaw = 0.10
		p = U.rail_gun(p, 0.70)
		p["lh"] = loose(-1.0)
		p["rh"] = loose(1.0)
		return p
	return U.smg_sight(U.rail_gun(cqb(), 1.0), Vector3(1, 0, 0))

## Close-quarters stance: square to the target, hips back, knees bent, weight on the front foot, elbows under the gun.
static func cqb() -> Dictionary:
	return R.full({"pel": Vector3(-0.045, 0, 1.005), "ppitch": -0.17, "pyaw": 0.12, "cyaw": 0.20, "cpitch": -0.28, "hyaw": 0.0, "hpitch": -0.03, "hroll": 0.10,
		"fl": Vector3(0.215, -0.185, 0), "fr": Vector3(-0.205, 0.205, 0), "flyaw": -0.06, "fryaw": 0.24,
		"polel": Vector3(0.10, -0.38, -1.0), "poler": Vector3(-0.30, 0.34, -1.0)})

## Walking with the gun up: short heel-to-toe step, knees soak up the step so the sight stays level.
static func cqb_walk() -> Dictionary:
	var p := cqb()
	p.pel = Vector3(0.0, 0.015, 0.975)
	p.fl = Vector3(0.34, -0.145, 0.045)
	p.fr = Vector3(-0.16, 0.150, 0)
	p["flpitch"] = 0.16
	p.fryaw = 0.12
	return U.smg_sight(U.rail_gun(p, 1.0), Vector3(1, 0, 0))

## Low ready: the brace stays in the shoulder, the muzzle drops, the head stays up and looks.
static func cqb_low() -> Dictionary:
	var p := cqb()
	p.pel = Vector3(-0.030, 0, 1.030)
	p.cpitch = -0.20
	p.ppitch = -0.13
	p.hroll = 0.0
	p.hpitch = -0.02
	return U.smg_sight(U.rail_gun(p, 1.0), Vector3(0.82, -0.04, -0.57), false)

## Braced kneel behind the plate: right knee down, spades in the ground, head behind the optic.
static func braced(lift := 0.0, back := 0.0) -> Dictionary:
	var p := R.full({"pel": Vector3(-0.06, 0, 0.520 + lift), "pyaw": 0.16, "ppitch": -0.10, "cyaw": 0.30, "cpitch": -0.42, "hyaw": 0.02, "hpitch": -0.16, "hroll": 0.12,
		"hoff": Vector3(0.045, 0.060, -0.050), "fl": Vector3(0.36, -0.19, 0), "flyaw": -0.10, "fr": Vector3(-0.66, 0.24, 0.19), "fryaw": 0.12, "frpitch": -1.16,
		"kr": Vector3(0.75, 0.04, -0.75), "kl": Vector3(1.0, -0.16, 0.15), "polel": Vector3(0.1, -0.45, -1.0), "poler": Vector3(-0.3, 0.8, -0.8)})
	return U.heavy_sight(p, Vector3(1, 0, 0), back)

static func brace_scene(S: Array, T: Dictionary) -> void:
	# the plate's rest runs up until the rifle's collar lies exactly on its pad
	var p := braced(0.045)
	var ext := (p.hr.p as Vector3).z + H.REST.z - U.REST_Z
	U.shield(S, B.fx(T, Vector3((p.hr.p as Vector3).x + H.REST.x - U.REST_X, (p.hr.p as Vector3).y, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)), false, ext)
	var o := {"spades": [Vector3(-0.60, -0.46, 0), Vector3(-0.56, 0.52, 0)]}
	U.heavy(S, T, p, o)
	var s := spot_kneel()
	s["root"] = K.at(Vector3(0.30, -1.30, 0), 0.0)
	U.spotter(S, T, s, {"lens": 1.0, "radar": 1.0, "ryaw": -0.35, "lids": 1, "plate": false})
	U.wisp(S, B.fx(T, Vector3(0.75, -1.75, 2.45), Vector3(1, -0.1, -0.1), Vector3(0, 0, 1)), 1.3)
	print("INFO ext=%.3f pel=%.3f reach l=%.2f r=%.2f bore=%.2f knees %.2f %.2f" % [ext, (p.pel as Vector3).z, o.reach_l, o.reach_r, (p.hr.p as Vector3).z, o.knee_l, o.knee_r])

## The spotter on one knee: lens over the eye, left hand steadying it, rifle lowered across the raised knee.
static func spot_kneel() -> Dictionary:
	var p := R.full({"pel": Vector3(-0.04, 0, 0.560), "pyaw": 0.10, "ppitch": -0.05, "cyaw": 0.08, "cpitch": -0.10, "hyaw": 0.0, "hpitch": -0.03,
		"fl": Vector3(0.30, -0.14, 0), "flyaw": -0.10, "fr": Vector3(-0.66, 0.17, 0.19), "fryaw": 0.10, "frpitch": -1.16, "kr": Vector3(0.75, 0.02, -0.75), "kl": Vector3(1.0, -0.14, 0.15),
		"rp": Vector3(0.02, 0.27, 0.90), "rd": Vector3(0.88, -0.42, -0.22), "ru": Vector3(0.2, 0.0, 1.0), "polel": Vector3(0.1, -0.35, -1.0), "poler": Vector3(-0.5, 0.8, -0.7)})
	var F: Dictionary = R.frames(p).head
	p["lh"] = {"p": B.bp(F, Vector3(0.150, -0.135, -0.040)), "x": B.bd(F, Vector3(0.45, 0.55, 0.62)), "z": B.bd(F, Vector3(-0.2, -0.85, 0.3)), "curl": 0.45}
	return p

## Packing up: the spotter lifts the gun into the jaws on the heavy's back while the heavy already has its submachine gun up.
static func load_scene(S: Array, T: Dictionary) -> void:
	var p := swap(3)
	p.hr.p += Vector3(-0.17, 0, 0.02)
	U.heavy(S, T, p, {"jaw": 0.0})
	var g := B.fx(R._T(), p.hr.p, p.hr.x, p.hr.z)
	var at := Vector3(-1.02, 0.10, 0)
	var s := R.full({"pel": Vector3(0, 0, 1.105), "cyaw": 0.05, "cpitch": -0.16, "hyaw": 0.0, "hpitch": -0.05, "fl": Vector3(0.20, -0.17, 0), "fr": Vector3(-0.22, 0.18, 0), "flyaw": -0.10, "fryaw": 0.30,
		"rp": Vector3(0.165, 0.115, 1.360), "rd": Vector3(0.10, -0.30, -0.95), "ru": Vector3(1.0, 0.0, 0.1), "polel": Vector3(-0.3, -1.0, -0.6), "poler": Vector3(-0.3, 1.0, -0.6)})
	s["rh"] = {"p": B.bp(g, Vector3(0.330, 0.050, -0.185)) - at, "x": Vector3(0.95, -0.20, 0.15), "z": Vector3(0.1, 1, -0.2), "curl": 0.8}
	s["lh"] = {"p": B.bp(g, Vector3(1.170, 0.070, 0.165)) - at, "x": Vector3(0.95, 0.20, 0.10), "z": Vector3(0.1, -1, 0.2), "curl": 0.8}
	var f := R.frames(s)
	print("INFO loader reach l=%.2f r=%.2f" % [(f.shoulder_l as Vector3).distance_to(s.lh.p) / 0.61, (f.shoulder_r as Vector3).distance_to(s.rh.p) / 0.61])
	s["root"] = K.at(at, 0.0)
	U.spotter(S, T, s, {"plate": true})

static func stand_scene(S: Array, T: Dictionary) -> void:
	var o := {}
	U.heavy(S, T, carry(), o)
	var s := R.ready()
	s["root"] = K.at(Vector3(-0.10, -2.05, 0), 0.10)
	U.spotter(S, T, s, {"lens": 0.0, "plate": true})
	print("INFO reach l=%.2f r=%.2f" % [o.reach_l, o.reach_r])

static func top(S: Array) -> float:
	var z := 0.0
	for pt in S:
		for fc in pt.f:
			for w: Vector3 in fc.w:
				z = maxf(z, w.z)
	return z

static func scene(S: Array, T: Dictionary) -> bool:
	match stage():
		"stand": stand_scene(S, T)
		"load": load_scene(S, T)
		"cqb", "cqb_walk", "cqb_low":
			var o := {}
			U.heavy(S, T, swap(3) if stage() == "cqb" else (cqb_walk() if stage() == "cqb_walk" else cqb_low()), o)
			print("INFO reach l=%.2f r=%.2f elbow below shoulder l=%.2f r=%.2f" % [o.reach_l, o.reach_r, -o.elbow_l, -o.elbow_r])
		"swap1": U.heavy(S, T, swap(1), {})
		"swap2": U.heavy(S, T, swap(2), {})
		"swap3": U.heavy(S, T, swap(3), {})
		"hip":
			var o := {}
			U.heavy(S, T, carry(), o)
			print("INFO reach l=%.2f r=%.2f" % [o.reach_l, o.reach_r])
		"launch":
			var s := spot_kneel()
			U.spotter(S, T, s, {"lens": 1.0, "radar": 1.0, "ryaw": -0.35, "lids": 2, "plate": false})
			var L := U.launch_frame(R.frames(s).chest)
			U.wisp(S, B.fx(T, B.bp(L, Vector3(-0.10, 0.52, 0.50)), Vector3(1, -0.1, 0.06), Vector3(0.05, 0, 1)), 1.3)
			U.wisp(S, B.fx(T, B.bp(L, Vector3(0.75, -0.55, 1.20)), Vector3(1, -0.1, -0.16), Vector3(0.1, 0, 1)), 1.3)
		"brace": brace_scene(S, T)
		"heavy":
			var c := carry()
			c["rifle"] = false
			U.heavy(S, T, c, {})
			print("INFO heavy height %.2f" % top(S))
		"spotter":
			U.spotter(S, T, R.ready(), {"plate": false})
			print("INFO spotter height %.2f" % top(S))
		_: return false
	return true

static func props(S: Array, T: Dictionary, _t: float) -> void:      # shadow only
	if scene(S, T):
		K.shadow_only(S, 0)

static func effects(S: Array, T: Dictionary, _t: float) -> void:
	B.rng.seed = 41
	B.lit = 1.0
	if scene(S, T):
		return
	match stage():
		"rifle_right": H.rifle(S, view(T, 0.0, 0.16))
		"rifle_left": H.rifle(S, view(T, PI, 0.16))
		"rifle_34": H.rifle(S, view(T, 0.75, 0.42), {"bipod": 1.0, "foot": 1.0})
		"rifle_rear": H.rifle(S, view(T, PI + 0.75, 0.42))
		"rifle_recoil": H.rifle(S, view(T, 0.0, 0.16), {"recoil": 0.20, "rounds": 2})
		"smg_open": D.smg(S, view(T, 0.0, 0.16, Vector3(0.32, 0, -0.03)), {"brace": 1.0, "grip": 1.0})
		"smg_fold": D.smg(S, view(T, PI, 0.16, Vector3(0.40, 0, -0.03)), {})
		"smg_34": D.smg(S, view(T, 0.75, 0.42, Vector3(0.32, 0, -0.03)), {"brace": 1.0, "grip": 1.0})
		"smg_size":
			D.smg(S, view(T, 0.0, 0.16, Vector3.ZERO, Vector2(-0.53, 0.25)), {})
			B.rifle(S, view(T, 0.0, 0.16, Vector3.ZERO, Vector2(-0.53, -0.23)))
		"pack_back": U._pack(S, view(T, PI + 0.85, 0.36, Vector3(-0.18, 0, 0.16)), {"plate": false, "straps": false})
		"pack_up": U._pack(S, view(T, 0.85, 0.36, Vector3(-0.18, 0, 0.30)), {"plate": false, "radar": 1.0, "lids": 1, "straps": false})
		"pack_plate": U._pack(S, view(T, PI + 0.85, 0.36, Vector3(-0.18, 0, 0.16)), {"plate": true, "straps": false})
		"gun_carry": H.rifle(S, view(T, PI + 0.6, 0.36), {"handle": 1.0, "side": 0.0, "recoil": 0.20})
		"rifle_mag":
			var o := Vector3.ZERO
			H.magazine(S, view(T, 0.35, 0.30, o, Vector2(-0.52, 0.10)))
			H.magazine(S, view(T, 0.35, 0.30, o, Vector2(0.06, 0.10)), 1)
			H.shell(M.part(S, 6), view(T, 0.35, 0.30, o, Vector2(0.42, 0.0)))
		"rifle_split":
			H.rifle(S, view(T, 0.0, 0.16, Vector3(0.90, 0, 0), Vector2(0, -0.28)), {"only": "body"})
			H.rifle(S, view(T, 0.0, 0.16, Vector3(1.90, 0, 0), Vector2(0, 0.30)), {"only": "barrel"})
		"rifle_size":
			H.rifle(S, view(T, 0.0, 0.16, Vector3(1.375, 0, 0), Vector2(0, 0.28)))
			B.rifle(S, view(T, 0.0, 0.16, Vector3(0, 0, 0), Vector2(-1.375, -0.36)))
