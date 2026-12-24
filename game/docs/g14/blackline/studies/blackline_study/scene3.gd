extends RefCounted
## One frame of a big scene for dump3.gd / fast3: things that move are drawn from ready-made meshes (one transform each), so sixty robots cost little.
## Same drawings as blackline_model.gd, victims.gd and ship_fx.gd; only the thin hoses that bend between two parts are left out of the robots.
##   D.robot(pose, planes)   D.man(pose, planes, look)   D.ship(st)   D.mesh(key, func(S, T), X, planes)   D.pack(X, o)   planes = heights its shadow may fall on
##   D.S = other solid parts, D.E = effects (drawn as their own layer, so flames stay hot)
const M = preload("res://tools/art/g7_cn_mesh.gd")
const B = preload("blackline_model.gd")
const R = preload("rig.gd")
const V = preload("victims.gd")
const FX = preload("ship_fx.gd")
const SD = preload("dropship2.gd")
const J = preload("jetpack.gd")
const GR = preload("gear.gd")
const Z := Vector3(0, 0, 1)
static var ids := {}
static var lib: Array = []
static var T0 := M.pose(Vector2.ZERO, 0.0)
static var T := M.sub(T0, Vector3.ZERO)
var S: Array = []
var E: Array = []
var I: Array = []

func mesh(key: String, make: Callable, X := Transform3D.IDENTITY, planes := [0.0]) -> void:
	I.append([id(key, make), planes, X])
static func id(key: String, make: Callable) -> int:
	if not ids.has(key):
		var P: Array = []
		B.rng.seed = 41
		B.lit = 1.0
		B.fine = true
		make.call(P)
		ids[key] = lib.size()
		lib.append(P)
	return ids[key]
static func xf(F: Dictionary) -> Transform3D: return Transform3D(V.fb(F), F.pos)
static func fz(o: Vector3, z: Vector3, xh: Vector3) -> Transform3D:
	var c := z.normalized()
	var a := (xh - c * xh.dot(c)).normalized()
	return Transform3D(Basis(a, c.cross(a), c), o)
static func fx(o: Vector3, x: Vector3, zh: Vector3) -> Transform3D:
	var a := x.normalized()
	var c := (zh - a * zh.dot(a)).normalized()
	return Transform3D(Basis(a, c.cross(a), c), o)
static func arm3(el: Vector3, sh: Vector3, w: Vector3, out: Vector3, s: float) -> Array:
	var side := (el - sh).cross(w - el)
	var ax := side.normalized() if side.length() > 0.001 else out
	if ax.dot(out) * s < 0.0:
		ax = -ax
	return [fz(el, sh - el, ax.cross((sh - el).normalized())), fz(w, el - w, ax.cross((el - w).normalized()))]

# ================================================================ Blackline
func robot(p0: Dictionary, planes := [0.0], o := {}) -> void:
	var p := R.full(p0)
	var f := R.frames(p, T)
	var X: Transform3D = p.get("root", Transform3D.IDENTITY)
	var put := func(k: String, x: Transform3D, make: Callable) -> void: I.append([id(k, make), planes, X * x])
	var hp := xf(f.pelvis)
	var ch := xf(f.chest)
	put.call("pelvis", hp, func(P): B.pelvis(P, T))
	var a := hp * Vector3(0, 0, 0.09)
	var b := ch * Vector3(0, 0, 0.03)
	var ab := fz(a, b - a, hp.basis.x + ch.basis.x)
	put.call("belly", ab * Transform3D(Basis.from_scale(Vector3(1, 1, a.distance_to(b) / 0.205)), Vector3.ZERO), func(P): B.abdomen(P, T, M.sub(T, Vector3(0, 0, -0.09)), M.sub(T, Vector3(0, 0, 0.175))))
	put.call("chest", ch, func(P): B.chest(P, T))
	put.call("head", xf(f.head), func(P): B.head(P, T, M.sub(T, Vector3(-0.018, 0, -0.482)), T))
	for s: float in [-1.0, 1.0]:
		var k := "l" if s < 0.0 else "r"
		var ft := R._foot(p, k)
		var hip: Vector3 = f["hip_" + k]
		var kn: Vector3 = f["knee_" + k]
		var an: Vector3 = f["ankle_" + k]
		var kd: Vector3 = f["kd_" + k]
		var th := fz(kn, hip - kn, kd)
		put.call("thigh" + k, th, func(P): B.thigh(P, T, s))
		put.call("shin" + k, fz(an, kn - an, kd), func(P): B.shin(P, T, s))
		put.call("knee" + k, fz(kn, (hip - kn).normalized() + (kn - an).normalized(), kd), func(P): B.knee(P, T, s))
		put.call("foot", fz(an, ft[2], ft[1]), func(P): B.foot(P, T))
		if s > 0.0:
			var g: bool = not p.has("pistol") and p.get("holstered", true)
			put.call("holster%d" % int(g), th, func(P): B.carry(P, T, M.sub(T, Vector3(0, 0, -90)), g, false); _near(P))
		else:
			var g: bool = not p.has("knife") and p.get("sheathed", true)
			put.call("sheath%d" % int(g), th, func(P): B.carry(P, M.sub(T, Vector3(0, 0, -90)), T, false, g); _near(P))
		var h := R.grip(p, p[k + "h"], k, T)
		var sh: Vector3 = f["shoulder_" + k]
		var r := B.ik(sh, h.p, B.UA, B.FA, p["pole" + k])
		var el: Vector3 = r[0]
		var w: Vector3 = r[1]
		var ar := arm3(el, sh, w, ch.basis.y * s, s)
		put.call("cap" + k, fz(sh, (sh - el).normalized() * 0.6 + ch.basis.z * 0.4, ch.basis.x), func(P): _cap(P, s))
		put.call("uarm" + k, ar[0], func(P): _uarm(P, s))
		put.call("farm" + k, ar[1], func(P): _farm(P, s))
		var cu := snappedf(float(h.get("curl", 0.9)), 0.1)
		put.call("hand%.1f" % cu, fx(w, h.x, h.z), func(P): B.hand(P, T, 1.0, cu))
	if p.rifle:
		put.call("rifle", xf(f.rifle), func(P): B.rifle(P, T, [true, true]))
	if p.has("knife"):
		put.call("knife", fx(p.knife.p, p.knife.x, p.knife.z), func(P): B.knife(M.part(P, 6), T, 0.0))
	if o.has("load"):      # charges on the lower back
		put.call("load" + "-".join(PackedStringArray(o.load)), hp, func(P):
			var c := R.combat()
			c.erase("root")
			GR.mount(P, T, c, o.load)
			R._move(P, 0, P.size(), xf(R.frames(c, T).pelvis).affine_inverse()))

static func _near(P: Array) -> void:      # drops what was drawn for the other leg, 90 m away
	for p in P:
		p.f = p.f.filter(func(q): return absf((q.c as Vector3).z) < 30.0)
		p.dec = p.dec.filter(func(q): return absf(((q.w[0] if q.has("w") else q.a) as Vector3).z) < 30.0)
		p.sum = Vector3.ZERO
		p.n = p.f.size()
		for q in p.f:
			p.sum += q.c
static func _cap(P: Array, s: float) -> void:
	var pt := M.part(P, 4)
	var Fs := T
	var team := s < 0.0
	B.joint(pt, Fs, Vector3(0, -s * 0.020, 0), 0.052, 0.040)
	B.lz(pt, Fs, [[-0.055, 0.0, s * 0.026, 0.046, 0.034, 0.014], [0.0, 0.0, s * 0.028, 0.056, 0.042, 0.016], [0.045, 0.0, s * 0.014, 0.050, 0.042, 0.016], [0.068, 0.0, -s * 0.004, 0.036, 0.030, 0.014]], B.PH)
	var m := Vector3(0, s, 0.05).normalized()
	B.wear(pt, Fs, Vector3(-0.044, s * 0.073, 0.0), Vector3(0.044, s * 0.073, 0.0), m, 0.6)
	B.seam(pt, Fs, [Vector3(-0.045, s * 0.073, 0.002), Vector3(0.045, s * 0.073, 0.002)], m)
	if team:   # the one owner-colour mark: a small metal plate on the left shoulder
		var o := {"team": true}
		var q := B.plate(pt, Fs, [Vector3(-0.043, s * 0.070, -0.050), Vector3(0.043, s * 0.070, -0.050), Vector3(0.048, s * 0.074, 0.030), Vector3(0.030, s * 0.066, 0.046), Vector3(-0.030, s * 0.066, 0.046), Vector3(-0.048, s * 0.074, 0.030)], m, 0.014, 0.008, B.TM, o)
		for c in [q[0] + Vector3(0.009, 0, 0.009), q[1] + Vector3(-0.009, 0, 0.009)]:
			B.bolt(pt, Fs, c, m)
static func _uarm(P: Array, s: float) -> void:
	var pt := M.part(P, 4)
	var Fu := T
	# upper arm
	B.rod(pt, Fu, Vector3.ZERO, Vector3(0, 0, B.UA), 0.024, B.FR, 8)
	B.lz(pt, Fu, [[0.055, 0, 0, 0.034, 0.032, 0.010], [0.11, 0, 0, 0.045, 0.041, 0.014], [0.20, 0, 0, 0.047, 0.043, 0.014], [0.24, 0, 0, 0.036, 0.034, 0.010]], B.PL)
	for e: float in [-1.0, 1.0]:
		var n := Vector3(0, e, 0)
		var q := B.plate(pt, Fu, [Vector3(-0.030, e * 0.040, 0.085), Vector3(0.030, e * 0.040, 0.085), Vector3(0.034, e * 0.043, 0.19), Vector3(-0.034, e * 0.043, 0.19)], n, 0.012, 0.010, B.PH)
		B.wearp(pt, Fu, q, n, 0.3)
		B.bolt(pt, Fu, q[0].lerp(q[2], 0.16), n)
		B.bolt(pt, Fu, q[0].lerp(q[2], 0.84), n)
	B.rod(pt, Fu, Vector3(0.046, 0, 0.03), Vector3(0.050, 0, 0.20), 0.009, B.ST)
	# elbow and forearm
	B.joint(pt, Fu, Vector3.ZERO, 0.040, 0.040)
static func _farm(P: Array, s: float) -> void:
	var pt := M.part(P, 4)
	var Ff := T
	B.rod(pt, Ff, Vector3.ZERO, Vector3(0, 0, B.FA), 0.022, B.FR, 8)
	B.lz(pt, Ff, [[0.030, 0, 0, 0.030, 0.030, 0.010], [0.10, 0, 0, 0.038, 0.037, 0.012], [0.21, 0, 0, 0.050, 0.046, 0.015], [0.255, 0, 0, 0.040, 0.038, 0.012]], B.PL)
	for e: float in [-1.0, 1.0]:
		var n := Vector3(0, e, 0)
		var q := B.plate(pt, Ff, [Vector3(-0.024, e * 0.034, 0.055), Vector3(0.024, e * 0.034, 0.055), Vector3(0.038, e * 0.045, 0.20), Vector3(0.0, e * 0.045, 0.245), Vector3(-0.036, e * 0.045, 0.21)], n, 0.012, 0.009, B.PH)
		B.wearp(pt, Ff, q, n, 0.35)
		B.seam(pt, Ff, [q[0].lerp(q[4], 0.6), q[1].lerp(q[2], 0.6)], n)
		B.bolt(pt, Ff, q[3] + Vector3(0, 0, -0.016), n)
	M.cyl(pt, Ff, Vector3(0, 0, 0.012), Vector3(0, 0, 1), 0.029, 0.010, 10, B.PH)   # wrist ring

# ================================================================ people
## look "" = soldier, "boss" = the man they came for: bare grey head, short beard, white shirt, dark waistcoat, no gear
func man(p0: Dictionary, planes := [0.0], look := "") -> void:
	if p0.get("gone", false):
		return
	var p := V.bake(p0)
	var f := V._frames(p, T)
	var put := func(k: String, x: Transform3D, make: Callable) -> void:
		I.append([id("man" + look + k, func(P):
			V.lit = 1.0
			dressed(look, func(): make.call(P))), planes, x])
	var hp := xf(f.pelvis)
	var ch := xf(f.chest)
	var bo := look == "boss"
	put.call("pelvis", hp, func(P): _hips(P, bo))
	var a := hp * Vector3(0, 0, 0.09)
	var b := ch * Vector3(0, 0, 0.07)
	put.call("belly", fz(a, b - a, hp.basis.x + ch.basis.x) * Transform3D(Basis.from_scale(Vector3(1, 1, a.distance_to(b) / 0.17)), Vector3.ZERO), func(P): B.lz(M.part(P, 2), T, [[0.0, 0.0, 0, 0.094, 0.140, 0.05], [0.085, 0.004, 0, 0.098, 0.138, 0.05], [0.17, 0.0, 0, 0.100, 0.145, 0.05]], V.UN))
	put.call("chest", ch, func(P): _shirt(P) if bo else V._chest1(P, T, T))
	put.call("head", xf(f.head), func(P): _bare(P) if bo else V._head1(P, T, M.sub(T, Vector3(-0.012, 0, -0.405)), T))
	for s: float in [-1.0, 1.0]:
		var k := "l" if s < 0.0 else "r"
		put.call("boot", xf(f["foot_" + k]), func(P): V._boot(P, T))
		var far := M.sub(T, Vector3(0, 0, -90))
		put.call("thigh" + k, xf(f["thigh_" + k]), func(P): _leg(P, bo, T, far, s); _near(P))
		put.call("shin" + k, xf(f["shin_" + k]), func(P): _leg(P, bo, far, T, s); _near(P))
		var d := {"uarm_" + k: far, "farm_" + k: far, "hand_" + k: far, "curl_" + k: 0.9}
		put.call("uarm" + k, xf(f["uarm_" + k]), func(P): V._arm1(P, d.merged({"uarm_" + k: T}, true), k, s); _near(P))
		put.call("farm" + k, xf(f["farm_" + k]), func(P): V._arm1(P, d.merged({"farm_" + k: T}, true), k, s); _near(P))
		var cu := snappedf(float(f["curl_" + k]), 0.2)
		put.call("hand%s%.1f" % [k, cu], xf(f["hand_" + k]), func(P): V._hand(P, T, s, cu, V.SK if bo else V.GV, V.SK if bo else V.GV, 0.90))
	if p.rifle:
		put.call("gun", xf(f.rifle), func(P): V.gun1(P, T))

static var SHIRT := B.ramp([[104, 102, 96], [138, 136, 128], [170, 168, 159], [194, 191, 182], [212, 209, 200], [230, 228, 220]])
static var VEST := B.ramp([[30, 20, 18], [46, 31, 27], [64, 43, 37], [82, 57, 48], [98, 70, 59], [124, 92, 79]])
static var TROU := B.ramp([[46, 42, 36], [66, 61, 52], [87, 80, 69], [107, 99, 86], [124, 115, 101], [150, 140, 124]])
static var HAIR := B.ramp([[58, 58, 58], [82, 82, 82], [108, 108, 107], [132, 132, 130], [152, 152, 149], [180, 180, 176]])
static func _leg(P: Array, bo: bool, a: Dictionary, b: Dictionary, s: float) -> void:
	var u = V.UN
	if bo:
		V.UN = TROU
	V._leg1(P, a, b, s)
	V.UN = u
static func dressed(look: String, go: Callable) -> void:
	if look != "boss":
		go.call()
		return
	var keep := [V.UN, V.CR, V.GV, V.GU]
	V.UN = SHIRT
	V.CR = SHIRT
	V.GV = SHIRT
	go.call()
	V.UN = keep[0]
	V.CR = keep[1]
	V.GV = keep[2]
static func _hips(P: Array, bo: bool) -> void:
	var pt := M.part(P, 2)
	B.lz(pt, T, [[-0.085, 0.0, 0, 0.075, 0.095, 0.04], [-0.02, -0.005, 0, 0.105, 0.158, 0.055], [0.06, 0.0, 0, 0.100, 0.150, 0.055], [0.12, 0.0, 0, 0.092, 0.138, 0.05]], V.UN)
	if bo:      # shirt worn long over the trousers
		B.lz(pt, T, [[-0.24, 0.0, 0, 0.128, 0.175, 0.055], [-0.08, 0.0, 0, 0.118, 0.168, 0.055], [0.08, 0.0, 0, 0.102, 0.152, 0.055]], SHIRT)
		return
	B.lz(pt, T, [[0.070, 0.0, 0, 0.106, 0.156, 0.056], [0.112, 0.0, 0, 0.104, 0.152, 0.056]], V.CR)
	B.bx(pt, T, -0.060, 0.050, 0.150, 0.196, 0.000, 0.105, V.CR, 0.012)
	B.bx(pt, T, -0.125, -0.095, -0.080, 0.080, 0.020, 0.115, V.CR, 0.012)
	B.bx(pt, T, -0.040, 0.040, -0.190, -0.150, 0.010, 0.100, V.CR, 0.010)
static func _shirt(P: Array) -> void:
	var pt := M.part(P, 3)
	B.lz(pt, T, [[0.02, 0.0, 0, 0.112, 0.156, 0.05], [0.14, 0.0, 0, 0.120, 0.170, 0.055], [0.25, -0.004, 0, 0.114, 0.180, 0.055], [0.318, -0.008, 0, 0.088, 0.154, 0.05]], VEST)
	B.lz(pt, T, [[0.300, -0.008, 0, 0.086, 0.150, 0.05], [0.350, -0.010, 0, 0.058, 0.082, 0.035]], SHIRT)
	M.dpoly(pt, T, [Vector3(0.128, -0.035, 0.03), Vector3(0.128, 0.035, 0.03), Vector3(0.122, 0.055, 0.26), Vector3(0.122, -0.055, 0.26)], SHIRT[4], Vector3(1, 0, 0))
static func _bare(P: Array) -> void:
	var pt := M.part(P, 4)
	B.rod(pt, T, Vector3(-0.024, 0, -0.080), Vector3(-0.010, 0, 0.050), 0.056, V.SK, 10)
	B.lz(pt, T, [[-0.005, 0.048, 0, 0.034, 0.030, 0.016], [0.030, 0.032, 0, 0.066, 0.055, 0.028], [0.085, 0.022, 0, 0.082, 0.068, 0.032], [0.160, 0.012, 0, 0.088, 0.073, 0.035], [0.215, 0.000, 0, 0.074, 0.062, 0.035]], V.SK)
	B.bx(pt, T, 0.098, 0.122, -0.011, 0.011, 0.066, 0.098, V.SK, 0.005)
	B.lz(pt, T, [[-0.022, 0.052, 0, 0.036, 0.034, 0.016], [0.022, 0.044, 0, 0.064, 0.060, 0.028], [0.058, 0.036, 0, 0.076, 0.071, 0.030]], HAIR)      # beard
	B.lz(pt, T, [[0.060, -0.030, 0, 0.066, 0.076, 0.034], [0.150, -0.014, 0, 0.080, 0.081, 0.036], [0.205, -0.004, 0, 0.092, 0.080, 0.040], [0.245, -0.008, 0, 0.058, 0.052, 0.028]], HAIR)      # hair
	for s: float in [-1.0, 1.0]:
		M.dpoly(pt, T, [Vector3(0.107, s * 0.020, 0.108), Vector3(0.104, s * 0.048, 0.108), Vector3(0.104, s * 0.048, 0.122), Vector3(0.107, s * 0.020, 0.122)], Color8(40, 32, 28), Vector3(1, 0, 0))

# ================================================================ the ship and its kit
static func _a(v: float, st := 0.02) -> float: return snappedf(v, st)
func ship(st: Dictionary, planes := [0.0], flames := true) -> void:
	var p := FX.full(st)
	var X: Transform3D = p.X
	var fi := float(p.fine)
	var w := snappedf(float(p.wake), 0.1)
	p.door = _a(p.door)
	p.ramp = _a(p.ramp)
	p.aa = _a(p.aa)
	p.missiles = _a(p.missiles)
	p.gun = _a(p.gun)
	var put := func(nm: String, make: Callable, x: Transform3D) -> void: I.append([id("ship%s/%.1f/%.0f" % [nm, w, fi], func(P):
		for q in make.call(): FX._one(P, q, Transform3D.IDENTITY, w)), planes, x])
	put.call("fix", func(): return FX._piece("fix", [fi], true, func(P: Array) -> void:
		SD.fore(P, T)
		for s: float in [-1.0, 1.0]:
			SD.side(P, T, s)
			SD.fin(P, T, s)
			SD.wing_pod(P, T, s)
		SD.roof(P, T)
		SD.boom(P, T)), X)
	var hd := func(): return FX._piece("head", [fi], true, func(P: Array) -> void:
		SD.head(P, T)
		FX._split(P, FX._chin))
	put.call("head", func(): return [hd.call()[0]], X)
	put.call("chin", func(): return [hd.call()[1]], X * FX._about(FX.tp(FX.CHIN), FX._basis(p.guns.get("chin", FX.REST.chin)) * FX._basis(FX.REST.chin).inverse()))
	for s: float in [-1.0, 1.0]:
		var nm := "rear_l" if s < 0.0 else "rear_r"
		var tu := func(): return FX._piece(nm, [fi], true, func(P: Array) -> void:
			SD.turret(P, T, s, 0.0)
			FX._split(P, func(k: String, i: int, ps: Array) -> bool: return i >= 34 if k == "f" else (ps[0] as Vector3).z > 1.36))
		put.call(nm + "a", func(): return [tu.call()[0]], X)
		var a: Vector2 = p.guns.get(nm, Vector2(PI + s * (0.25 + float(p.gun)), 0.0))
		put.call(nm + "b", func(): return [tu.call()[1]], X * FX._about(FX.tp(Vector3(-5.5, s * 2.12, 1.82)), FX._basis(a) * Basis(Z, PI + s * 0.25).inverse()))
		put.call("launch%d/%.2f" % [int(s), p.missiles], func(): return FX._piece("launch%d" % int(s), [fi, p.missiles], true, func(P: Array) -> void: SD.launcher(P, T, s, float(p.missiles))), X)
	put.call("roof%.2f/%.2f" % [p.aa, p.aa_yaw], func(): return FX._piece("roof", [fi, p.aa, p.aa_yaw], true, func(P: Array) -> void: SD.roof_bay(P, T, float(p.aa), float(p.aa_yaw))), X)
	put.call("door%.2f/%.2f" % [p.door, p.ramp], func(): return FX._piece("door", [fi, p.door, p.ramp], true, func(P: Array) -> void: SD.door(P, T, float(p.door), float(p.ramp))), X)
	for i in 4:
		var th := func(): return FX._piece("eng%d" % i, [fi], true, func(P: Array) -> void: SD.thruster(P, T, SD.ENG[i][0], SD.ENG[i][1], 0.0, 0.0))
		put.call("eng%da" % i, func(): return [th.call()[0]], X)
		put.call("eng%db" % i, func(): return [th.call()[1]], X * FX.nozzle(i, p.tilts[i]))
		var gd := _a(clampf(float(p.gear), 0.0, 1.0), 0.04)
		var mv: Vector3 = FX.pad(p, i) if gd >= 0.97 else Vector3(0, 0, -0.22 * R.ss(0.75, 0.97, gd))
		mv = mv.snapped(Vector3.ONE * 0.02)
		I.append([id("leg%d/%.2f/%s/%.1f" % [i, gd, str(mv), w], func(P): FX._put_leg(P, FX._piece("leg%d" % i, [fi, gd], true, func(Q: Array) -> void: SD.leg(Q, T, i, gd)), i, Transform3D.IDENTITY, w, mv)), planes, X])
	if float(p.door) > 0.0:
		put.call("cabin%.1f" % p.grip, func(): return FX._piece("cabin", [fi, p.grip], false, func(P: Array) -> void: SD.cabin(P, T, float(p.grip))), X)
	for i in 6:
		put.call("tube%d" % i, func(): return FX._piece("tube%d" % i, [fi, 0.0], false, func(P: Array) -> void:
			SD.tube(P, T, i, 0.0)
			SD.draw_pod(P, T, i, 0.0)), X)
	if flames:
		for i in 4:
			if float(p.plumes[i]) > 0.01:
				var j := FX.jet(p, i)
				FX.flame(E, j.p, j.x, 0.86 * FX.U, float(p.plumes[i]), float(p.t), i, 6.0, float(st.get("dim", 1.0)))

func pack(X: Transform3D, o := {}, planes := [0.0]) -> void:      # jetpack
	mesh("pack" + str(o), func(P): J.build(P, T, Transform3D.IDENTITY, o), X, planes)
