extends RefCounted
## Victims for the takedown and hand-to-hand clips: a generic human soldier (1.80 m in his helmet) and a rival machine (2.0 m to its aerials).
##
## USE   const V = preload("../victims.gd")
##       static func props(S, T, t):  V.build(S, T, victim(t))      # draws nothing when VICTIM=none
##   V.kind: environment variable VICTIM = soldier (default) | blood | robot | none.   VICTIM=blood python -I sheet.py my_clip
##   Both bodies share ONE skeleton (all joints in the same place), so one pose and one set of hand contacts fits every kind.
##
## POSE  the same keys as the rig (rig.gd / CLIP_GUIDE.md): pel, pyaw.. | pB, cyaw.. | cB, hyaw.. | hB, hoff, fl fr flyaw flpitch | flB, kl kr,
##   rp rd ru lgrip rifle, rh lh ("rifle" or {"p","x","z","curl"} or [a, b, w]), polel poler, root, lit. R.mix / R.keys / R.curve work, but start
##   from V.full({...}), V.stand() or V.aim(): the numbers are a man's. Standing hip height 0.92 (legs reach 0.86 hip to ankle, ankle 0.09 above the
##   sole), shoulders 1.39, chin 1.55, arm reach 0.55 shoulder to wrist. `root` also places him: V.place(yaw, pos) (PI = he faces Blackline).
##   Extra keys:  "wet": [[frame, local point, normal, radius], ...] = wounds on the body (blood: dark patch; robot: scorched hole, torn cables; soldier: nothing).
##                "die": 0..1 the machine's lights go out,  "gone": true = not drawn.
## CONTACT  V.pt(pose, "head", V.MOUTH) = a world point on him (root included). Ready-made local points:
##   head: MOUTH NAPE CROWN JAW_L JAW_R    chest: COLLAR (drag handle behind the neck) STERNUM BACK NECK_L NECK_R
##   V.frames(pose): pelvis chest head rifle, points hip_l knee_l ankle_l shoulder_l elbow_l wrist_l (.._r), frames thigh_l shin_l uarm_l farm_l foot_l hand_l. World space.
## FALL  V.ragdoll(pose0, vel, secs, opt) -> Array of poses at 120 Hz; read with V.at(list, t - t0). Physical, deterministic, starts exactly at pose0.
##   vel: Vector3 for the whole body, or {"all": v, "crown": v, "hip_l": v ...} added per point (names in POINTS below).
##   opt: "pin": func(t) -> {"neck": world point, ...}   points held by somebody; leave a point out to let go of it
##        "balls": func(t) -> [[centre, radius], ...]    things he rests on or is pushed by (an arm, a knee, a boot)
##        "tone": 0..1 muscle left at the start, "fade": seconds it lasts, "grip": friction on the ground (0.55)
##   Cache the result in a static var. V.toss(V.gun_x(pose), v, w, secs) -> Array of Transform3D, V.put_gun(pose, V.at_x(list, age)) lays the dropped rifle.
## FX    V.hurt(S, T, point, dir, age, power, seed): blood = a few dark drops that land and stay; robot = sparks and oil; soldier = nothing.
##       V.stain(S, T, ground point, radius): slow pool (blood / oil).    V.thud(S, point, age, size): soft dust where the body lands (not for none).
const M = preload("res://tools/art/g7_cn_mesh.gd")
const B = preload("blackline_model.gd")
const R = preload("rig.gd")

const TH := 0.43
const SH := 0.43
const ANK := 0.09
const UA := 0.29
const FA := 0.26
const HIPW := 0.095
const SPINE := 0.19
const SHZ := 0.275
const SHW := 0.185
const NECK := Vector3(0.012, 0, 0.405)
const MOUTH := Vector3(0.108, 0, 0.055)
const NAPE := Vector3(-0.075, 0, 0.040)
const CROWN := Vector3(-0.01, 0, 0.275)
const JAW_L := Vector3(0.055, -0.066, 0.040)
const JAW_R := Vector3(0.055, 0.066, 0.040)
const COLLAR := Vector3(-0.140, 0, 0.342)
const STERNUM := Vector3(0.150, 0, 0.18)
const BACK := Vector3(-0.150, 0, 0.18)
const NECK_L := Vector3(0.012, -0.060, 0.385)
const NECK_R := Vector3(0.012, 0.060, 0.385)

static var kind: String = OS.get_environment("VICTIM") if OS.get_environment("VICTIM") != "" else "soldier"
static func none() -> bool: return kind == "none"
static func robot() -> bool: return kind == "robot"

const NEUTRAL := {"pel": Vector3(0, 0, 0.920), "pyaw": 0.0, "ppitch": 0.0, "proll": 0.0, "cyaw": 0.0, "cpitch": -0.04, "croll": 0.0,
	"hyaw": 0.0, "hpitch": 0.0, "hroll": 0.0, "hoff": Vector3.ZERO,
	"fl": Vector3(0.05, -0.12, 0), "fr": Vector3(-0.05, 0.12, 0), "flyaw": -0.15, "fryaw": 0.22, "flpitch": 0.0, "frpitch": 0.0,
	"rp": Vector3(0.150, 0.150, 1.330), "rd": Vector3(0.50, -0.62, -0.60), "ru": Vector3(0.45, -0.45, 0.77), "lgrip": 0.50,
	"polel": Vector3(-0.5, -0.8, -0.8), "poler": Vector3(-0.7, 0.7, -0.6), "lit": 1.0, "rh": "rifle", "lh": "rifle", "rifle": true, "die": 0.0}

static func full(p: Dictionary) -> Dictionary: return p.merged(NEUTRAL)
## Relaxed sentry: weight on both feet, carbine slung low across the body.
static func stand() -> Dictionary: return full({})
## Shouldered aim.
static func aim() -> Dictionary:
	return full({"pel": Vector3(-0.02, 0, 0.850), "pyaw": 0.35, "ppitch": -0.05, "cyaw": 0.45, "cpitch": -0.20, "hyaw": 0.03, "hpitch": -0.10, "hroll": 0.16, "hoff": Vector3(0.03, 0.03, -0.03),
		"fl": Vector3(0.28, -0.11, 0), "fr": Vector3(-0.27, 0.13, 0), "flyaw": -0.03, "fryaw": 0.7, "rp": Vector3(0.115, 0.085, 1.385), "rd": Vector3(1, 0, 0), "ru": Vector3(0, 0, 1),
		"polel": Vector3(0.1, -0.4, -1), "poler": Vector3(-0.35, 0.7, -0.8)})
static func place(yaw: float, pos := Vector3.ZERO) -> Transform3D: return Transform3D(Basis(Vector3(0, 0, 1), yaw), pos)

# ---------------------------------------------------------------- frames
static func fb(F: Dictionary) -> Basis:
	return Basis(B.bd(F, Vector3(1, 0, 0)), B.bd(F, Vector3(0, 1, 0)), B.bd(F, Vector3(0, 0, 1)))

## Pose with "root" folded into every key: plain world-space bases and points.
static func bake(p0: Dictionary) -> Dictionary:
	var p := full(p0)
	if not p.has("root"):
		return p
	var X: Transform3D = p.root
	p.erase("root")
	var f := _frames(p, R._T())
	for q in [["p", "pelvis"], ["c", "chest"], ["h", "head"]]:
		p[q[0] + "B"] = X.basis * fb(f[q[1]])
	for k in ["l", "r"]:
		var ft := R._foot(p, k)
		p["f" + k + "B"] = X.basis * Basis(ft[1], (ft[2] as Vector3).cross(ft[1]), ft[2])
		p["f" + k] = X * (p["f" + k] as Vector3)
		p["k" + k] = X.basis * (f["kd_" + k] as Vector3)
		p["pole" + k] = X.basis * (p["pole" + k] as Vector3)
		if not (p[k + "h"] is String):
			var h: Dictionary = grip(f.pose, p[k + "h"], k).duplicate()
			h.p = X * (h.p as Vector3)
			h.x = X.basis * (h.x as Vector3)
			h.z = X.basis * (h.z as Vector3)
			p[k + "h"] = h
	p.pel = X * (p.pel as Vector3)
	p.hoff = X.basis * (p.hoff as Vector3)
	p.rp = X * (p.rp as Vector3)
	p.rd = X.basis * (p.rd as Vector3)
	p.ru = X.basis * (p.ru as Vector3)
	return p

static func frames(p0: Dictionary, T := {}) -> Dictionary:
	return _frames(bake(p0), R._T() if T.is_empty() else T)

static func grip(p: Dictionary, h, side: String) -> Dictionary:
	if h is Array:
		return R.mix_item(grip(p, h[0], side), grip(p, h[1], side), h[2])
	if h is Dictionary:
		return h
	var F := B.fx(R._T(), p.rp, p.rd, p.ru)
	if side == "r":
		return R._g(F, Vector3(0.155, 0.036, -0.082), Vector3(0.95, 0, -0.15), Vector3(0, 1, 0), 0.95)
	return R._g(F, Vector3(float(p.lgrip) - 0.055, -0.026, -0.078), Vector3(0.75, 0.65, 0.1), Vector3(0, 0, -1), 0.85)

static func _frames(p: Dictionary, T: Dictionary) -> Dictionary:
	var o := {"pose": p.duplicate()}
	o.pelvis = R._bf(T, p.pel, p, "p")
	o.chest = R._bf(T, B.bp(o.pelvis, Vector3(0, 0, SPINE)), p, "c")
	o.head = R._bf(T, B.bp(o.chest, NECK) + (p.hoff as Vector3), p, "h")
	o.rifle = B.fx(T, p.rp, p.rd, p.ru)
	for s: float in [-1.0, 1.0]:
		var k := "l" if s < 0.0 else "r"
		var f := R._foot(p, k)
		var hip: Vector3 = B.bp(o.pelvis, Vector3(0, s * HIPW, 0))
		var kd: Vector3 = p["k" + k] if p.has("k" + k) else ((f[1] as Vector3) * Vector3(1, 1, 0)).normalized() * 0.65 + B.bd(o.pelvis, Vector3(1, 0, 0)) * 0.35
		var goal: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * ANK
		var r := B.ik(hip, goal, TH, SH, kd)
		o["hip_" + k] = hip
		o["knee_" + k] = r[0]
		o["ankle_" + k] = r[1]
		o["ankle_goal_" + k] = goal
		o["kd_" + k] = kd
		o["foot_" + k] = B.fz(T, r[1], f[2], f[1])
		o["thigh_" + k] = B.fz(T, r[0], hip - r[0], kd)
		o["shin_" + k] = B.fz(T, r[1], r[0] - r[1], kd)
		var sh: Vector3 = B.bp(o.chest, Vector3(-0.005, s * SHW, SHZ))
		var h := grip(p, p[k + "h"], k)
		var a := B.ik(sh, h.p, UA, FA, p["pole" + k])
		o["shoulder_" + k] = sh
		o["elbow_" + k] = a[0]
		o["wrist_" + k] = a[1]
		o["hand_goal_" + k] = h.p
		var out: Vector3 = B.bd(o.chest, Vector3(0, s, 0))
		var side: Vector3 = ((a[0] as Vector3) - sh).cross(a[1] - a[0])
		var ax := side.normalized() if side.length() > 0.001 else out
		if ax.dot(out) * s < 0.0:
			ax = -ax
		var u: Vector3 = sh - a[0]
		var w: Vector3 = a[0] - a[1]
		o["uarm_" + k] = B.fz(T, a[0], u, ax.cross(u.normalized()))
		o["farm_" + k] = B.fz(T, a[1], w, ax.cross(w.normalized()))
		o["hand_" + k] = B.fx(T, a[1], h.x, h.z)
		o["curl_" + k] = float(h.get("curl", 0.9))
	return o

static func pt(p: Dictionary, frame: String, q := Vector3.ZERO) -> Vector3:
	return B.bp(frames(p)[frame], q)

# ---------------------------------------------------------------- colours
static var UN := B.ramp([[45, 49, 43], [66, 72, 62], [90, 97, 84], [113, 121, 105], [135, 143, 125], [170, 177, 157]])   # uniform
static var CR := B.ramp([[22, 25, 22], [34, 38, 33], [47, 52, 45], [61, 67, 58], [80, 86, 75], [116, 122, 108]])       # carrier, pouches
static var HM := B.ramp([[34, 38, 33], [52, 57, 49], [72, 78, 67], [93, 100, 86], [116, 123, 107], [156, 163, 144]])   # helmet
static var BT := B.ramp([[20, 18, 16], [32, 29, 26], [45, 41, 37], [60, 55, 49], [78, 72, 64], [106, 99, 89]])         # boots
static var SK := B.ramp([[92, 64, 50], [126, 90, 70], [158, 116, 92], [184, 140, 112], [204, 162, 134], [226, 190, 164]])
static var GV := B.ramp([[22, 23, 22], [36, 37, 35], [52, 53, 50], [68, 70, 66], [88, 90, 85], [116, 118, 112]])       # gloves
static var GU := B.ramp([[17, 17, 17], [30, 30, 30], [46, 46, 45], [64, 64, 62], [87, 87, 84], [140, 140, 136]])       # gun
static var TA := B.ramp([[52, 48, 41], [80, 74, 63], [109, 101, 87], [135, 126, 109], [160, 151, 133], [204, 196, 178]]) # rival armour
static var TB := B.ramp([[36, 35, 33], [56, 54, 50], [78, 75, 70], [100, 96, 89], [124, 120, 111], [168, 162, 150]])     # rival second armour
static var COPPER := B.ramp([[70, 30, 10], [110, 52, 16], [150, 76, 24], [184, 100, 34], [206, 126, 56], [230, 170, 100]])
const AMBER := Color8(255, 172, 44)
const AMBER_HOT := Color8(255, 226, 160)
const STITCH := Color8(34, 37, 32)
const WEB := Color8(38, 42, 37)
const TCHIP := Color8(206, 198, 180)
const BLOOD := Color8(58, 7, 8)
const OIL := Color8(16, 14, 12)
static var lit := 1.0

static func amber(pt, F, c: Vector3, u: Vector3, v: Vector3, n: Vector3, halo := 0.0) -> void:
	M.dpoly(pt, F, [c - u - v + n * 0.004, c + u - v + n * 0.004, c + u + v + n * 0.004, c - u + v + n * 0.004], Color8(58, 38, 12).lerp(AMBER, lit), n)
	if lit > 0.3:
		M.dpoly(pt, F, [c - u * 0.7 - v * 0.4 + n * 0.006, c + u * 0.7 - v * 0.4 + n * 0.006, c + u * 0.7 + v * 0.4 + n * 0.006, c - u * 0.7 + v * 0.4 + n * 0.006], AMBER_HOT, n)
		for i in 2:
			if halo > 0.0:
				B.disc(pt, F, c + n * (0.010 + 0.002 * i), n, halo * (1.0 + 0.6 * i), Color(1.0, 0.62, 0.14, 0.12 * lit), 12)

static func chip(pt, F, a: Vector3, b: Vector3, n: Vector3, den := 0.35) -> void:   # worn paint on the rival
	var ln := a.distance_to(b)
	var x := 0.0
	while x < ln:
		var l := B.rng.randf_range(0.006, 0.028)
		if B.rng.randf() < den:
			M.dline(pt, F, a.lerp(b, x / ln) + n * 0.004, a.lerp(b, minf(1.0, (x + l) / ln)) + n * 0.004, TCHIP.darkened(B.rng.randf_range(0.0, 0.3)), n)
		x += l + 0.007

static func fold(pt, F, a: Vector3, b: Vector3, n: Vector3) -> void:   # cloth crease
	M.dline(pt, F, a + n * 0.003, b + n * 0.003, UN[1], n)

# ---------------------------------------------------------------- drawing
static func build(S: Array, T: Dictionary, p0: Dictionary) -> void:
	if kind == "none" or p0.get("gone", false):
		return
	var p := bake(p0)
	B.rng.seed = 77
	lit = float(p.lit) * (1.0 - float(p.die))
	var f := _frames(p, T)
	if kind == "robot":
		_robot(S, T, f)
	else:
		_soldier(S, T, f)
	if p.rifle:
		if kind == "robot":
			gun2(S, f.rifle)
		else:
			gun1(S, f.rifle)
	for w: Array in p.get("wet", []):
		wound(S, T, f[w[0]], w[1], w[2], w[3])

static func _soldier(S, T, f) -> void:
	for s: float in [-1.0, 1.0]:
		var k := "l" if s < 0.0 else "r"
		_boot(S, f["foot_" + k])
		_leg1(S, f["thigh_" + k], f["shin_" + k], s)
		_arm1(S, f, k, s)
	# hips, belt, belly
	var pt := M.part(S, 2)
	var F: Dictionary = f.pelvis
	B.lz(pt, F, [[-0.085, 0.0, 0, 0.075, 0.095, 0.04], [-0.02, -0.005, 0, 0.105, 0.158, 0.055], [0.06, 0.0, 0, 0.100, 0.150, 0.055], [0.12, 0.0, 0, 0.092, 0.138, 0.05]], UN)
	B.lz(pt, F, [[0.070, 0.0, 0, 0.106, 0.156, 0.056], [0.112, 0.0, 0, 0.104, 0.152, 0.056]], CR)   # belt
	B.bx(pt, F, 0.100, 0.114, -0.026, 0.026, 0.074, 0.108, GU, 0.004)
	B.bx(pt, F, -0.060, 0.050, 0.150, 0.196, 0.000, 0.105, CR, 0.012)      # right hip pouch
	B.bx(pt, F, -0.125, -0.095, -0.080, 0.080, 0.020, 0.115, CR, 0.012)    # first aid pouch behind
	B.bx(pt, F, -0.040, 0.040, -0.190, -0.150, 0.010, 0.100, CR, 0.010)
	B.seam(pt, F, [Vector3(-0.060, 0.197, 0.070), Vector3(0.050, 0.197, 0.070)], Vector3(0, 1, 0), WEB)
	B.seam(pt, F, [Vector3(-0.126, -0.075, 0.080), Vector3(-0.126, 0.075, 0.080)], Vector3(-1, 0, 0), WEB)
	fold(pt, F, Vector3(0.10, -0.10, 0.03), Vector3(0.09, -0.03, -0.05), Vector3(1, 0, 0))
	fold(pt, F, Vector3(0.10, 0.10, 0.03), Vector3(0.09, 0.03, -0.05), Vector3(1, 0, 0))
	var a := B.bp(F, Vector3(0, 0, 0.09))
	var c := B.bp(f.chest, Vector3(0, 0, 0.07))
	var Fa := B.fz(T, a, c - a, B.bd(F, Vector3(1, 0, 0)) + B.bd(f.chest, Vector3(1, 0, 0)))
	var h := a.distance_to(c)
	B.lz(pt, Fa, [[0.0, 0.0, 0, 0.094, 0.140, 0.05], [h * 0.5, 0.004, 0, 0.098, 0.138, 0.05], [h, 0.0, 0, 0.100, 0.145, 0.05]], UN)
	for i in 2:
		fold(pt, Fa, Vector3(0.10, -0.08, h * (0.3 + 0.3 * i)), Vector3(0.10, 0.07, h * (0.25 + 0.3 * i)), Vector3(1, 0, 0))
	_chest1(S, T, f.chest)
	_head1(S, T, f.chest, f.head)

static func _boot(S, F) -> void:
	var pt := M.part(S, 1)
	B.lz(pt, F, [[-ANK, 0.045, 0, 0.140, 0.046, 0.03], [-ANK + 0.022, 0.045, 0, 0.138, 0.045, 0.03]], GU)
	B.lz(pt, F, [[-ANK + 0.022, 0.044, 0, 0.134, 0.043, 0.03], [-0.045, 0.036, 0, 0.122, 0.041, 0.03], [-0.020, 0.0, 0, 0.078, 0.038, 0.025], [0.05, -0.012, 0, 0.056, 0.044, 0.022], [0.11, -0.012, 0, 0.058, 0.048, 0.024]], BT)
	for i in 4:
		var x := 0.085 - i * 0.028
		var z := -0.036 + i * 0.024
		M.dline(pt, F, Vector3(x, -0.026, z), Vector3(x - 0.006, 0.026, z + 0.004), BT[5].darkened(0.25), Vector3(0.6, 0, 0.8))

static func _leg1(S, Ft, Fs, s: float) -> void:
	var pt := M.part(S, 2)
	B.lz(pt, Fs, [[0.055, -0.010, 0, 0.056, 0.050, 0.024], [0.10, -0.012, 0, 0.064, 0.056, 0.028], [0.27, -0.018, 0, 0.070, 0.062, 0.030], [0.38, -0.004, 0, 0.062, 0.060, 0.028], [SH, 0.0, 0, 0.060, 0.060, 0.028]], UN)
	B.lz(pt, Ft, [[0.0, 0.002, 0, 0.062, 0.061, 0.028], [0.08, 0.004, 0, 0.068, 0.066, 0.030], [0.28, 0.0, 0, 0.086, 0.080, 0.036], [TH - 0.02, -0.004, 0, 0.090, 0.082, 0.038]], UN)
	var n := Vector3(1, 0, 0)
	B.lz(pt, Fs, [[SH - 0.075, 0.056, 0, 0.018, 0.036, 0.014], [SH - 0.01, 0.068, 0, 0.020, 0.046, 0.016], [SH + 0.055, 0.054, 0, 0.016, 0.036, 0.014]], CR)    # knee pad
	B.seam(pt, Fs, [Vector3(0.088, -0.03, SH - 0.02), Vector3(0.088, 0.03, SH - 0.02)], n, WEB)
	for z in [SH - 0.07, SH + 0.035]:
		for e: float in [-1.0, 1.0]:
			B.seam(pt, Fs, [Vector3(0.05, e * 0.062, z), Vector3(-0.05, e * 0.062, z)], Vector3(0, e, 0), WEB)
	var m := Vector3(0, s, 0)
	B.bx(pt, Ft, -0.050, 0.046, s * 0.090 - 0.016, s * 0.090 + 0.016, 0.13, 0.27, UN, 0.010)     # cargo pocket
	B.seam(pt, Ft, [Vector3(-0.050, s * 0.107, 0.235), Vector3(0.046, s * 0.107, 0.235)], m, STITCH)
	B.seam(pt, Ft, [Vector3(-0.002, s * 0.107, 0.235), Vector3(-0.002, s * 0.107, 0.135)], m, STITCH)
	fold(pt, Ft, Vector3(0.08, -0.04, 0.34), Vector3(0.075, 0.05, 0.31), n)
	fold(pt, Ft, Vector3(0.072, -0.04, 0.12), Vector3(0.072, 0.04, 0.10), n)
	fold(pt, Fs, Vector3(0.052, -0.04, 0.20), Vector3(0.052, 0.04, 0.17), n)
	fold(pt, Fs, Vector3(0.050, -0.04, 0.12), Vector3(0.050, 0.04, 0.135), n)
	fold(pt, Fs, Vector3(-0.088, -0.04, 0.30), Vector3(-0.088, 0.04, 0.27), -n)

static func _chest1(S, T, F) -> void:
	var pt := M.part(S, 3)
	B.lz(pt, F, [[0.03, 0.0, 0, 0.100, 0.145, 0.05], [0.14, 0.0, 0, 0.108, 0.160, 0.055], [0.25, -0.004, 0, 0.104, 0.172, 0.055], [0.315, -0.008, 0, 0.082, 0.150, 0.05], [0.350, -0.010, 0, 0.056, 0.080, 0.035]], UN)
	B.lz(pt, F, [[0.055, 0.0, 0, 0.112, 0.158, 0.055], [0.165, 0.0, 0, 0.116, 0.168, 0.055]], CR)     # cummerbund
	var n := Vector3(1, 0, 0)
	B.plate(pt, F, [Vector3(0.100, -0.120, 0.045), Vector3(0.100, 0.120, 0.045), Vector3(0.104, 0.122, 0.225), Vector3(0.094, 0.082, 0.300), Vector3(0.094, -0.082, 0.300), Vector3(0.104, -0.122, 0.225)], n, 0.034, 0.014, CR)
	B.plate(pt, F, [Vector3(-0.100, -0.120, 0.045), Vector3(-0.100, 0.120, 0.045), Vector3(-0.104, 0.122, 0.235), Vector3(-0.096, 0.082, 0.310), Vector3(-0.096, -0.082, 0.310), Vector3(-0.104, -0.122, 0.235)], -n, 0.034, 0.014, CR)
	for i in 3:   # three magazine pouches
		var y := -0.078 + i * 0.078
		B.bx(pt, F, 0.130, 0.162, y - 0.034, y + 0.034, 0.040, 0.150, CR, 0.008)
		B.bx(pt, F, 0.136, 0.156, y - 0.026, y + 0.026, 0.150, 0.172, GU, 0.004)
		B.seam(pt, F, [Vector3(0.163, y - 0.030, 0.118), Vector3(0.163, y + 0.030, 0.118)], n, WEB)
		M.dline(pt, F, Vector3(0.164, y, 0.150), Vector3(0.164, y, 0.105), CR[5].darkened(0.2), n)
	for z in [0.195, 0.222, 0.249]:   # webbing rows front and back
		B.seam(pt, F, [Vector3(0.137, -0.095, z), Vector3(0.137, 0.095, z)], n, WEB)
		B.seam(pt, F, [Vector3(-0.137, -0.095, z), Vector3(-0.137, 0.095, z)], -n, WEB)
	B.bx(pt, F, -0.180, -0.134, -0.080, 0.080, 0.050, 0.185, CR, 0.014)   # flat back pouch
	B.seam(pt, F, [Vector3(-0.181, -0.075, 0.145), Vector3(-0.181, 0.075, 0.145)], -n, WEB)
	B.seam(pt, F, [Vector3(-0.181, 0.0, 0.145), Vector3(-0.181, 0.0, 0.055)], -n, WEB)
	for s: float in [-1.0, 1.0]:   # shoulder straps
		B.lz(pt, F, [[0.285, 0.0, s * 0.092, 0.102, 0.028, 0.012], [0.325, -0.004, s * 0.090, 0.090, 0.027, 0.012], [0.352, -0.008, s * 0.084, 0.058, 0.024, 0.010]], CR)
	B.cable(pt, T, [B.bp(F, Vector3(-0.112, -0.034, 0.300)), B.bp(F, Vector3(-0.140, -0.026, 0.342)), B.bp(F, Vector3(-0.140, 0.026, 0.342)), B.bp(F, Vector3(-0.112, 0.034, 0.300))], 0.009, CR)  # drag handle
	B.bx(pt, F, 0.128, 0.160, -0.128, -0.090, 0.180, 0.270, GU, 0.006)    # radio
	B.rod(pt, F, Vector3(0.140, -0.118, 0.270), Vector3(0.128, -0.126, 0.390), 0.004, GU)

static func _head1(S, T, Fc, F) -> void:
	var pt := M.part(S, 4)
	B.rod(pt, T, B.bp(Fc, Vector3(-0.012, 0, 0.325)), B.bp(F, Vector3(-0.010, 0, 0.050)), 0.056, SK, 10)
	B.rod(pt, T, B.bp(Fc, Vector3(-0.012, 0, 0.330)), B.bp(Fc, Vector3(-0.004, 0, 0.378)), 0.067, UN, 10)      # collar / scarf
	B.lz(pt, F, [[-0.005, 0.048, 0, 0.034, 0.030, 0.016], [0.030, 0.032, 0, 0.066, 0.055, 0.028], [0.085, 0.022, 0, 0.082, 0.068, 0.032], [0.160, 0.012, 0, 0.088, 0.073, 0.035]], SK)
	B.bx(pt, F, 0.098, 0.122, -0.011, 0.011, 0.066, 0.098, SK, 0.005)      # nose
	M.dline(pt, F, Vector3(0.106, -0.022, 0.050), Vector3(0.106, 0.022, 0.050), SK[0], Vector3(1, 0, 0))
	B.bx(pt, F, 0.080, 0.112, -0.066, 0.066, 0.094, 0.136, GU, 0.010)      # ballistic glasses
	M.dline(pt, F, Vector3(0.113, -0.055, 0.126), Vector3(0.113, -0.015, 0.126), Color8(128, 138, 140), Vector3(1, 0, 0))
	B.lz(pt, F, [[0.130, -0.004, 0, 0.128, 0.110, 0.050], [0.170, -0.004, 0, 0.133, 0.114, 0.054], [0.215, -0.006, 0, 0.124, 0.106, 0.056], [0.252, -0.010, 0, 0.092, 0.080, 0.044], [0.276, -0.012, 0, 0.046, 0.042, 0.022]], HM)
	B.lz(pt, F, [[0.065, -0.080, 0, 0.040, 0.082, 0.026], [0.135, -0.072, 0, 0.056, 0.106, 0.040]], HM)    # back of the helmet reaches down
	for s: float in [-1.0, 1.0]:
		var m := Vector3(0, s, 0)
		M.cyl(pt, F, Vector3(-0.002, s * 0.090, 0.092), m, 0.036, 0.020, 10, GU)      # ear cups
		B.bx(pt, F, -0.045, 0.050, s * 0.114 - 0.005, s * 0.114 + 0.005, 0.146, 0.164, GU, 0.002)
		B.seam(pt, F, [Vector3(0.020, s * 0.076, 0.120), Vector3(0.045, s * 0.062, 0.040), Vector3(0.060, s * 0.030, 0.000)], m, WEB)
		B.seam(pt, F, [Vector3(-0.045, s * 0.080, 0.100), Vector3(0.045, s * 0.064, 0.036)], m, WEB)
	B.bx(pt, F, 0.118, 0.140, -0.022, 0.022, 0.158, 0.202, GU, 0.005)      # night sight mount
	B.bx(pt, F, -0.140, -0.122, -0.032, 0.032, 0.150, 0.190, CR, 0.005)
	B.seam(pt, F, [Vector3(0.095, -0.05, 0.236), Vector3(-0.09, -0.05, 0.240)], Vector3(0, 0, 1), HM[1])
	B.seam(pt, F, [Vector3(0.095, 0.05, 0.236), Vector3(-0.09, 0.05, 0.240)], Vector3(0, 0, 1), HM[1])

static func _arm1(S, f, k: String, s: float) -> void:
	var pt := M.part(S, 4)
	var Fu: Dictionary = f["uarm_" + k]
	var Ff: Dictionary = f["farm_" + k]
	B.lz(pt, Fu, [[0.0, 0, 0, 0.043, 0.043, 0.020], [0.10, 0, 0, 0.050, 0.049, 0.024], [0.21, 0, 0, 0.060, 0.058, 0.028], [0.285, 0, 0, 0.066, 0.064, 0.030], [0.325, 0, -s * 0.004, 0.044, 0.042, 0.022]], UN)
	B.lz(pt, Ff, [[0.020, 0, 0, 0.031, 0.030, 0.014], [0.10, 0, 0, 0.040, 0.038, 0.018], [0.20, 0, 0, 0.047, 0.045, 0.022], [FA, 0, 0, 0.043, 0.043, 0.020]], UN)
	B.lz(pt, Ff, [[FA - 0.05, -0.034, 0, 0.018, 0.034, 0.012], [FA + 0.02, -0.040, 0, 0.018, 0.034, 0.012]], CR)       # elbow pad
	B.lz(pt, Ff, [[-0.005, 0, 0, 0.033, 0.032, 0.014], [0.028, 0, 0, 0.034, 0.033, 0.014]], GV)
	for e: float in [-1.0, 1.0]:
		fold(pt, Fu, Vector3(-0.035, e * 0.052, 0.10), Vector3(0.035, e * 0.052, 0.13), Vector3(0, e, 0))
		fold(pt, Fu, Vector3(-0.035, e * 0.058, 0.18), Vector3(0.035, e * 0.058, 0.20), Vector3(0, e, 0))
		fold(pt, Ff, Vector3(-0.03, e * 0.042, 0.13), Vector3(0.03, e * 0.042, 0.11), Vector3(0, e, 0))
	B.bx(pt, Fu, -0.032, 0.032, s * 0.060 - 0.004, s * 0.060 + 0.004, 0.165, 0.225, CR, 0.002)    # plain patch
	_hand(S, f["hand_" + k], s, f["curl_" + k], GV, GV, 0.90)

static func _hand(S, F, s: float, curl: float, a0: Array, b0: Array, z := 1.0) -> void:
	var pt := M.part(S, 5)
	B.bx(pt, F, 0.0, 0.074 * z, -0.037 * z, 0.037 * z, -0.015 * z, 0.015 * z, a0, 0.007)
	B.plate(pt, F, [Vector3(0.010, -0.028, 0.013) * z, Vector3(0.066, -0.031, 0.013) * z, Vector3(0.066, 0.031, 0.013) * z, Vector3(0.010, 0.028, 0.013) * z], Vector3(0, 0, 1), 0.007, 0.008, b0)
	for i in 4:
		var y := (-0.029 + i * 0.0193) * z
		var p := Vector3(0.074 * z, y, 0.002)
		var a := 0.15
		for j in 3:
			a += curl * float([0.75, 1.15, 0.9][j])
			var q: Vector3 = p + Vector3(cos(a), 0, -sin(a)) * float([0.036, 0.028, 0.022][j]) * z
			B.rod(pt, F, p, q, (0.0104 - j * 0.0008) * z, a0, 6)
			p = q
	var a := Vector3(0.012, -s * 0.036, -0.004) * z
	var b := a + Vector3(0.030, -s * 0.018, -0.020) * z
	B.rod(pt, F, a, b, 0.0125 * z, a0)
	B.rod(pt, F, b, b + Vector3(0.024, s * 0.012 * curl, -0.024 * curl) * z, 0.0110 * z, a0)

# ---------------------------------------------------------------- the rival machine
static func joint2(pt, F, c: Vector3, r: float, hw: float) -> void:
	M.cyl(pt, F, c, Vector3(0, 1, 0), r, hw, 12, TB)
	for e: float in [-1.0, 1.0]:
		var n := Vector3(0, e, 0)
		M.cyl(pt, F, c + n * (hw + 0.004), n, r * 0.70, 0.006, 6, TA)
		B.disc(pt, F, c + n * (hw + 0.012), n, r * 0.32, B.SEAM, 6)

static func plate2(pt, F, q: Array, n: Vector3, th: float, bev: float, rp: Array, den := 0.35) -> Array:
	var t := B.plate(pt, F, q, n, th, bev, rp)
	n = n.normalized()
	for i in t.size():
		chip(pt, F, t[i], t[(i + 1) % t.size()], n, den)
	return t

static func _robot(S, T, f) -> void:
	for s: float in [-1.0, 1.0]:
		var k := "l" if s < 0.0 else "r"
		_leg2(S, T, f, k, s)
		_arm2(S, T, f, k, s)
	var pt := M.part(S, 2)
	var F: Dictionary = f.pelvis
	B.lz(pt, F, [[-0.090, 0.0, 0, 0.055, 0.050, 0.02], [-0.03, 0.0, 0, 0.095, 0.085, 0.03], [0.05, 0.0, 0, 0.115, 0.150, 0.03], [0.11, 0.0, 0, 0.105, 0.145, 0.03]], TB)
	plate2(pt, F, [Vector3(0.080, -0.030, -0.095), Vector3(0.080, 0.030, -0.095), Vector3(0.108, 0.075, 0.02), Vector3(0.108, 0.070, 0.095), Vector3(0.108, -0.070, 0.095), Vector3(0.108, -0.075, 0.02)], Vector3(1, 0, -0.1), 0.026, 0.014, TA)
	for s: float in [-1.0, 1.0]:
		plate2(pt, F, [Vector3(-0.070, s * 0.150, -0.055), Vector3(0.065, s * 0.150, -0.055), Vector3(0.080, s * 0.148, 0.095), Vector3(-0.080, s * 0.148, 0.095)], Vector3(0, s, 0.1), 0.034, 0.016, TA)   # hip skirts
		B.bolt(pt, F, Vector3(0.04, s * 0.186, 0.06), Vector3(0, s, 0), 0.008)
		B.bolt(pt, F, Vector3(-0.04, s * 0.186, 0.06), Vector3(0, s, 0), 0.008)
	B.bx(pt, F, -0.150, -0.095, -0.090, 0.090, 0.000, 0.110, TB, 0.012)
	for i in 4:
		B.seam(pt, F, [Vector3(-0.151, -0.07, 0.025 + i * 0.020), Vector3(-0.151, 0.07, 0.025 + i * 0.020)], Vector3(-1, 0, 0))
	var a := B.bp(F, Vector3(0, 0, 0.09))
	var c := B.bp(f.chest, Vector3(0, 0, 0.05))
	var Fa := B.fz(T, a, c - a, B.bd(F, Vector3(1, 0, 0)) + B.bd(f.chest, Vector3(1, 0, 0)))
	var h := a.distance_to(c)
	for i in 3:   # rubber bellows
		B.lz(pt, Fa, [[h * (0.02 + 0.32 * i), 0.0, 0, 0.082, 0.112, 0.04], [h * (0.18 + 0.32 * i), 0.0, 0, 0.096, 0.128, 0.045], [h * (0.33 + 0.32 * i), 0.0, 0, 0.082, 0.112, 0.04]], B.FR)
	for s: float in [-1.0, 1.0]:
		B.rod(pt, T, B.bp(F, Vector3(0.07, s * 0.125, 0.09)), B.bp(f.chest, Vector3(0.085, s * 0.130, 0.07)), 0.013, B.ST)
		B.cable(pt, T, [B.bp(F, Vector3(-0.07, s * 0.08, 0.10)), B.bp(Fa, Vector3(-0.115, s * 0.10, h * 0.5)), B.bp(f.chest, Vector3(-0.08, s * 0.10, 0.06))], 0.013)
	_chest2(S, T, f.chest)
	_head2(S, T, f.chest, f.head)

static func _leg2(S, T, f, k: String, s: float) -> void:
	var F: Dictionary = f["foot_" + k]
	var pt := M.part(S, 1)
	B.lz(pt, F, [[-ANK, 0.040, 0, 0.150, 0.066, 0.025], [-ANK + 0.030, 0.040, 0, 0.150, 0.066, 0.025], [-0.030, 0.012, 0, 0.095, 0.056, 0.022], [0.0, -0.010, 0, 0.050, 0.044, 0.015]], TB)
	plate2(pt, F, [Vector3(0.186, -0.050, -0.062), Vector3(0.186, 0.050, -0.062), Vector3(0.070, 0.046, -0.022), Vector3(0.070, -0.046, -0.022)], Vector3(0.4, 0, 1), 0.016, 0.012, TA)
	for e: float in [-1.0, 1.0]:
		B.seam(pt, F, [Vector3(-0.09, e * 0.067, -0.075), Vector3(0.17, e * 0.067, -0.075)], Vector3(0, e, 0))
	joint2(pt, F, Vector3.ZERO, 0.042, 0.050)
	pt = M.part(S, 2)
	var Fs: Dictionary = f["shin_" + k]
	var Ft: Dictionary = f["thigh_" + k]
	var n := Vector3(1, 0, 0)
	var m := Vector3(0, s, 0)
	B.rod(pt, Fs, Vector3.ZERO, Vector3(0, 0, SH), 0.030, B.FR, 8)
	B.lz(pt, Fs, [[0.045, 0.0, 0, 0.052, 0.052, 0.014], [0.12, -0.004, 0, 0.072, 0.066, 0.018], [0.29, -0.012, 0, 0.086, 0.076, 0.020], [0.355, -0.008, 0, 0.066, 0.062, 0.018]], TA)
	var t := plate2(pt, Fs, [Vector3(0.062, -0.040, 0.06), Vector3(0.062, 0.040, 0.06), Vector3(0.074, 0.056, 0.27), Vector3(0.066, 0.040, 0.36), Vector3(0.066, -0.040, 0.36), Vector3(0.074, -0.056, 0.27)], n, 0.022, 0.012, TA)
	B.seam(pt, Fs, [t[0].lerp(t[5], 0.5), t[1].lerp(t[2], 0.5)], n)
	for e: float in [-1.0, 1.0]:
		B.rod(pt, Fs, Vector3(-0.070, e * 0.030, 0.03), Vector3(-0.092, e * 0.030, 0.25), 0.013, B.ST)
		B.bolt(pt, Fs, Vector3(0.0, e * 0.076, 0.27), Vector3(0, e, 0), 0.008)
		B.seam(pt, Fs, [Vector3(-0.06, e * 0.072, 0.19), Vector3(0.05, e * 0.072, 0.21)], Vector3(0, e, 0))
	amber(pt, Fs, Vector3(0.030, s * 0.076, 0.315), Vector3(0.012, 0, 0), Vector3(0, 0, 0.005), m)
	joint2(pt, Fs, Vector3(0, 0, SH), 0.058, 0.060)
	B.lz(pt, Fs, [[SH - 0.06, 0.056, 0, 0.018, 0.034, 0.010], [SH, 0.070, 0, 0.022, 0.046, 0.012], [SH + 0.06, 0.056, 0, 0.016, 0.034, 0.010]], TB)
	B.rod(pt, Ft, Vector3.ZERO, Vector3(0, 0, TH), 0.036, B.FR, 8)
	B.lz(pt, Ft, [[0.075, 0.0, 0, 0.060, 0.056, 0.016], [0.15, 0.0, 0, 0.080, 0.072, 0.020], [0.32, 0.0, 0, 0.092, 0.080, 0.024], [0.39, 0.0, 0, 0.078, 0.070, 0.024]], TA)
	t = plate2(pt, Ft, [Vector3(0.074, -0.042, 0.09), Vector3(0.074, 0.042, 0.09), Vector3(0.090, 0.058, 0.29), Vector3(0.080, 0.044, 0.38), Vector3(0.080, -0.044, 0.38), Vector3(0.090, -0.058, 0.29)], Vector3(1, 0, -0.05), 0.020, 0.012, TA)
	B.seam(pt, Ft, [t[0].lerp(t[5], 0.6), t[1].lerp(t[2], 0.6)], n)
	plate2(pt, Ft, [Vector3(-0.055, s * 0.076, 0.14), Vector3(0.050, s * 0.074, 0.12), Vector3(0.058, s * 0.082, 0.29), Vector3(-0.058, s * 0.082, 0.31)], m, 0.018, 0.012, TB)
	for e: float in [-1.0, 1.0]:
		B.cable(pt, T, [B.bp(Ft, Vector3(-0.07, e * 0.03, 0.14)), B.bp(Ft, Vector3(-0.105, e * 0.036, 0.02)), B.bp(Fs, Vector3(-0.085, e * 0.036, SH - 0.13))], 0.010)

static func _chest2(S, T, F) -> void:
	var pt := M.part(S, 3)
	var n := Vector3(1, 0, 0)
	B.lz(pt, F, [[0.02, 0.0, 0, 0.095, 0.120, 0.035], [0.09, 0.0, 0, 0.125, 0.160, 0.040], [0.23, 0.0, 0, 0.140, 0.182, 0.045], [0.31, -0.006, 0, 0.122, 0.176, 0.045], [0.360, -0.015, 0, 0.088, 0.120, 0.035]], TA)
	var t := plate2(pt, F, [Vector3(0.118, -0.105, 0.075), Vector3(0.118, 0.105, 0.075), Vector3(0.138, 0.140, 0.20), Vector3(0.122, 0.120, 0.305), Vector3(0.122, -0.120, 0.305), Vector3(0.138, -0.140, 0.20)], n, 0.030, 0.018, TA, 0.45)
	B.seam(pt, F, [t[0].lerp(t[5], 0.55), t[1].lerp(t[2], 0.55)], n)
	B.seam(pt, F, [(t[0] + t[1]) * 0.5, (t[0].lerp(t[5], 0.55) + t[1].lerp(t[2], 0.55)) * 0.5], n)
	for y: float in [-0.10, 0.10]:
		for z: float in [0.11, 0.275]:
			B.bolt(pt, F, Vector3(0.165, y, z), n, 0.009)
	B.bx(pt, F, 0.160, 0.182, 0.022, 0.092, 0.215, 0.262, TB, 0.006)
	amber(pt, F, Vector3(0.182, 0.057, 0.238), Vector3(0, 0.026, 0), Vector3(0, 0, 0.011), n, 0.05)
	for i in 4:   # cooling slots
		B.seam(pt, F, [Vector3(0.168, -0.095, 0.215 + i * 0.014), Vector3(0.168, -0.025, 0.215 + i * 0.014)], n)
	B.bx(pt, F, -0.195, -0.120, -0.110, 0.110, 0.070, 0.300, TB, 0.020)   # square back pack
	for i in 6:
		B.seam(pt, F, [Vector3(-0.196, -0.080, 0.11 + i * 0.026), Vector3(-0.196, 0.080, 0.11 + i * 0.026)], Vector3(-1, 0, 0))
	for s: float in [-1.0, 1.0]:
		M.cyl(pt, F, Vector3(-0.165, s * 0.078, 0.315), Vector3(0, 0, 1), 0.022, 0.030, 8, B.ST)        # exhaust stubs
		B.disc(pt, F, Vector3(-0.165, s * 0.078, 0.347), Vector3(0, 0, 1), 0.015, B.SEAM, 8)
		plate2(pt, F, [Vector3(-0.080, s * 0.080, 0.352), Vector3(0.070, s * 0.080, 0.348), Vector3(0.090, s * 0.165, 0.310), Vector3(-0.090, s * 0.170, 0.312)], Vector3(0, s * 0.35, 1), 0.026, 0.014, TB)
	B.lz(pt, F, [[0.340, -0.008, 0, 0.078, 0.088, 0.030], [0.395, -0.008, 0, 0.064, 0.072, 0.026]], B.FR)
	B.cable(pt, T, [B.bp(F, Vector3(-0.130, -0.034, 0.300)), B.bp(F, Vector3(-0.140, -0.026, 0.342)), B.bp(F, Vector3(-0.140, 0.026, 0.342)), B.bp(F, Vector3(-0.130, 0.034, 0.300))], 0.010, B.ST)  # lifting eye

static func _head2(S, T, Fc, F) -> void:
	var pt := M.part(S, 4)
	B.rod(pt, T, B.bp(Fc, Vector3(-0.010, 0, 0.36)), B.bp(F, Vector3(-0.008, 0, 0.04)), 0.044, B.FR, 10)
	for s: float in [-1.0, 1.0]:
		B.cable(pt, T, [B.bp(Fc, Vector3(-0.04, s * 0.06, 0.37)), B.bp(F, Vector3(-0.075, s * 0.062, -0.005)), B.bp(F, Vector3(-0.070, s * 0.050, 0.06))], 0.011)
	B.lz(pt, F, [[0.000, 0.022, 0, 0.066, 0.050, 0.020], [0.050, 0.020, 0, 0.096, 0.076, 0.026], [0.095, 0.010, 0, 0.108, 0.098, 0.030], [0.175, 0.002, 0, 0.122, 0.110, 0.036], [0.235, -0.006, 0, 0.104, 0.092, 0.034], [0.268, -0.012, 0, 0.066, 0.060, 0.022]], TA)
	var n := Vector3(1, 0, 0)
	B.bx(pt, F, 0.098, 0.134, -0.084, 0.084, 0.098, 0.150, B.FR, 0.010)     # visor slot
	amber(pt, F, Vector3(0.134, 0, 0.126), Vector3(0, 0.066, 0), Vector3(0, 0, 0.009), n, 0.055)
	plate2(pt, F, [Vector3(0.118, -0.080, 0.158), Vector3(0.118, 0.080, 0.158), Vector3(0.088, 0.066, 0.232), Vector3(0.088, -0.066, 0.232)], Vector3(1, 0, 0.35), 0.016, 0.010, TA, 0.5)     # brow
	plate2(pt, F, [Vector3(0.084, -0.030, 0.006), Vector3(0.084, 0.030, 0.006), Vector3(0.110, 0.052, 0.080), Vector3(0.110, -0.052, 0.080)], n, 0.012, 0.010, TB)  # jaw
	for i in 3:
		B.seam(pt, F, [Vector3(0.118, -0.028, 0.030 + i * 0.015), Vector3(0.118, 0.028, 0.030 + i * 0.015)], n)
	for s: float in [-1.0, 1.0]:
		var m := Vector3(0, s, 0)
		M.cyl(pt, F, Vector3(-0.020, s * 0.104, 0.135), m, 0.038, 0.016, 10, TB)
		B.disc(pt, F, Vector3(-0.020, s * 0.122, 0.135), m, 0.018, B.SEAM, 8)
	B.rod(pt, F, Vector3(-0.060, 0.105, 0.150), Vector3(-0.085, 0.112, 0.460), 0.0055, B.FR)       # aerials
	B.rod(pt, F, Vector3(-0.085, 0.094, 0.150), Vector3(-0.105, 0.098, 0.360), 0.0055, B.FR)
	B.bx(pt, F, -0.120, 0.060, -0.014, 0.014, 0.262, 0.290, TB, 0.006)      # crest rail

static func _arm2(S, T, f, k: String, s: float) -> void:
	var pt := M.part(S, 4)
	var Fu: Dictionary = f["uarm_" + k]
	var Ff: Dictionary = f["farm_" + k]
	var m := Vector3(0, s, 0)
	joint2(pt, Fu, Vector3(0, -s * 0.010, UA), 0.060, 0.044)
	B.lz(pt, Fu, [[0.205, 0, s * 0.026, 0.074, 0.052, 0.018], [0.285, 0, s * 0.028, 0.088, 0.058, 0.022], [0.345, 0, s * 0.010, 0.074, 0.056, 0.022], [0.372, 0, -s * 0.006, 0.050, 0.040, 0.016]], TA)     # square shoulder
	plate2(pt, Fu, [Vector3(-0.050, s * 0.080, 0.215), Vector3(0.050, s * 0.080, 0.215), Vector3(0.060, s * 0.086, 0.295), Vector3(0.040, s * 0.068, 0.345), Vector3(-0.040, s * 0.068, 0.345), Vector3(-0.060, s * 0.086, 0.295)], m, 0.014, 0.010, TB, 0.45)
	B.rod(pt, Fu, Vector3.ZERO, Vector3(0, 0, UA), 0.028, B.FR, 8)
	B.lz(pt, Fu, [[0.050, 0, 0, 0.044, 0.042, 0.012], [0.11, 0, 0, 0.056, 0.052, 0.016], [0.19, 0, 0, 0.056, 0.052, 0.016]], TA)
	joint2(pt, Fu, Vector3.ZERO, 0.048, 0.050)
	B.rod(pt, Ff, Vector3.ZERO, Vector3(0, 0, FA), 0.026, B.FR, 8)
	B.lz(pt, Ff, [[0.012, 0, 0, 0.044, 0.042, 0.012], [0.06, 0, 0, 0.060, 0.056, 0.016], [0.17, 0, 0, 0.066, 0.060, 0.018], [0.215, 0, 0, 0.048, 0.046, 0.014]], TA)   # heavy forearm
	for e: float in [-1.0, 1.0]:
		var n := Vector3(0, e, 0)
		var t := plate2(pt, Ff, [Vector3(-0.040, e * 0.054, 0.045), Vector3(0.040, e * 0.054, 0.045), Vector3(0.046, e * 0.058, 0.17), Vector3(-0.046, e * 0.058, 0.17)], n, 0.014, 0.010, TB)
		B.bolt(pt, Ff, t[0].lerp(t[2], 0.18), n, 0.007)
		B.bolt(pt, Ff, t[0].lerp(t[2], 0.82), n, 0.007)
	amber(pt, Ff, Vector3(0.0, s * 0.074, 0.14), Vector3(0.012, 0, 0), Vector3(0, 0, 0.005), m)
	B.cable(pt, T, [B.bp(Fu, Vector3(-0.045, s * 0.02, 0.12)), B.bp(Fu, Vector3(-0.078, s * 0.02, 0.0)), B.bp(Ff, Vector3(-0.055, s * 0.02, FA - 0.08))], 0.010)
	_hand(S, f["hand_" + k], s, f["curl_" + k], B.FR, TB, 1.08)

# ---------------------------------------------------------------- weapons: x along the bore, 0 = butt
static func gun1(S, F) -> void:   # plain carbine, 0.84 m
	var pt := M.part(S, 6)
	B.bx(pt, F, 0.0, 0.022, -0.020, 0.020, -0.105, 0.028, GU, 0.005)
	M.prism(pt, F, [Vector3(0.020, -0.017, 0.026), Vector3(0.130, -0.017, 0.020), Vector3(0.130, -0.017, -0.020), Vector3(0.020, -0.017, -0.095)], Vector3(0, 0.034, 0), GU)
	B.rod(pt, F, Vector3(0.10, 0, 0.0), Vector3(0.18, 0, 0.0), 0.016, GU, 8)
	B.bx(pt, F, 0.170, 0.390, -0.022, 0.022, -0.040, 0.034, GU, 0.008)
	B.bx(pt, F, 0.390, 0.620, -0.025, 0.025, -0.034, 0.034, GU, 0.012)
	for e: float in [-1.0, 1.0]:
		for i in 5:
			B.seam(pt, F, [Vector3(0.415 + i * 0.040, e * 0.026, 0.0), Vector3(0.437 + i * 0.040, e * 0.026, 0.0)], Vector3(0, e, 0))
		B.seam(pt, F, [Vector3(0.18, e * 0.023, -0.008), Vector3(0.385, e * 0.023, -0.008)], Vector3(0, e, 0))
	M.prism(pt, F, [Vector3(0.195, -0.015, -0.035), Vector3(0.245, -0.015, -0.035), Vector3(0.215, -0.015, -0.140), Vector3(0.170, -0.015, -0.132)], Vector3(0, 0.030, 0), GU)
	M.prism(pt, F, [Vector3(0.300, -0.013, -0.035), Vector3(0.362, -0.013, -0.035), Vector3(0.378, -0.013, -0.120), Vector3(0.402, -0.013, -0.200), Vector3(0.340, -0.013, -0.215), Vector3(0.314, -0.013, -0.125)], Vector3(0, 0.026, 0), CR)
	for i in 9:
		B.bx(pt, F, 0.185 + i * 0.048, 0.210 + i * 0.048, -0.011, 0.011, 0.033, 0.044, GU)
	B.bx(pt, F, 0.255, 0.335, -0.020, 0.020, 0.044, 0.090, GU, 0.010)
	B.disc(pt, F, Vector3(0.254, 0, 0.068), Vector3(-1, 0, 0), 0.013, Color8(70, 92, 96), 8)
	B.rod(pt, F, Vector3(0.62, 0, 0.0), Vector3(0.80, 0, 0.0), 0.0095, GU, 8)
	B.rod(pt, F, Vector3(0.79, 0, 0.0), Vector3(0.84, 0, 0.0), 0.0135, GU, 8)
	B.bx(pt, F, 0.590, 0.600, -0.004, 0.004, 0.034, 0.075, GU)

static func gun2(S, F) -> void:   # the rival's square machine carbine, same grips
	var pt := M.part(S, 6)
	B.bx(pt, F, 0.0, 0.17, -0.026, 0.026, -0.080, 0.034, TB, 0.010)
	B.bx(pt, F, 0.165, 0.420, -0.030, 0.030, -0.045, 0.044, GU, 0.010)
	B.bx(pt, F, 0.420, 0.660, -0.036, 0.036, -0.046, 0.046, TA, 0.016)
	M.prism(pt, F, [Vector3(0.195, -0.016, -0.040), Vector3(0.248, -0.016, -0.040), Vector3(0.215, -0.016, -0.145), Vector3(0.168, -0.016, -0.137)], Vector3(0, 0.032, 0), GU)
	B.bx(pt, F, 0.285, 0.390, -0.040, 0.040, -0.175, -0.042, TB, 0.010)       # box magazine
	B.bx(pt, F, 0.230, 0.350, -0.022, 0.022, 0.044, 0.092, GU, 0.008)
	M.cyl(pt, F, Vector3(0.735, 0, 0.0), Vector3(1, 0, 0), 0.022, 0.080, 10, GU)
	M.cyl(pt, F, Vector3(0.835, 0, 0.0), Vector3(1, 0, 0), 0.028, 0.026, 10, B.ST)
	for e: float in [-1.0, 1.0]:
		var n := Vector3(0, e, 0)
		for i in 5:
			B.seam(pt, F, [Vector3(0.450 + i * 0.038, e * 0.037, -0.022), Vector3(0.462 + i * 0.038, e * 0.037, 0.022)], n)
		amber(pt, F, Vector3(0.300, e * 0.031, 0.010), Vector3(0.022, 0, 0), Vector3(0, 0, 0.005), n)
		B.bolt(pt, F, Vector3(0.395, e * 0.031, 0.020), n)

# ---------------------------------------------------------------- wounds and fluids
static func _disc(pt, T, c: Vector3, n: Vector3, r: float, col: Color, seed := 1) -> void:   # uneven round patch
	var u := n.cross(Vector3(0, 0, 1))
	if u.length() < 0.05:
		u = Vector3(0, 1, 0)
	u = u.normalized()
	var v := n.cross(u).normalized()
	var p: Array = []
	for i in 14:
		var a := TAU * i / 14.0
		var k := 1.0 + 0.16 * sin(a * 3.0 + seed) + 0.09 * sin(a * 5.0 + seed * 2.3)
		p.append(c + (u * cos(a) + v * sin(a)) * r * k)
	M.dpoly(pt, T, p, col, n)

static func wound(S: Array, T: Dictionary, F: Dictionary, q: Vector3, n: Vector3, r: float) -> void:
	if r <= 0.0 or kind == "soldier" or kind == "none":
		return
	var pt := M.part(S, 7)
	n = n.normalized()
	if kind == "blood":
		_disc(pt, F, q + n * 0.006, n, r, BLOOD.lightened(0.05), 2)
		_disc(pt, F, q + n * 0.008 - Vector3(0, 0, r * 0.2), n, r * 0.55, BLOOD.darkened(0.35), 3)
		return
	_disc(pt, F, q + n * 0.006, n, r, Color8(34, 30, 26), 2)
	_disc(pt, F, q + n * 0.008, n, r * 0.55, B.SEAM, 4)
	var k := minf(1.0, r / 0.04)
	for i in 3:
		var a := i * 2.1 + 0.4
		var o := Vector3(0, cos(a), sin(a)) if absf(n.x) > 0.5 else Vector3(cos(a), 0, sin(a))
		B.cable(pt, T, [B.bp(F, q), B.bp(F, q + (n * 0.045 + o * 0.02) * k), B.bp(F, q + (n * 0.065 + o * 0.05 - Vector3(0, 0, 0.03)) * k)], 0.006, B.CB if i != 1 else COPPER, 3)

## A hit: c = point, dir = where it sprays, d = age in seconds.
static func hurt(S: Array, T: Dictionary, c: Vector3, dir: Vector3, d: float, power := 1.0, seed := 1) -> void:
	if d < 0.0 or kind == "soldier" or kind == "none":
		return
	var pt := M.part(S, 8)
	if kind == "robot":
		R.sparks(S, T, c, d, int(16 * power), 2.6, dir, 0.42, seed)
		R.flash(S, c, d, 0.09 * power, 0.06)
	var n := int((9 if kind == "blood" else 6) * power)
	var col: Color = BLOOD if kind == "blood" else OIL
	for i in n:
		var h := fposmod(sin((i + seed * 13) * 12.9898) * 43758.5453, 1.0)
		var g := fposmod(sin((i + seed * 29) * 78.233) * 24634.6345, 1.0)
		var v := (dir.normalized() + Vector3(cos(h * TAU), sin(h * TAU), g - 0.3) * 0.45) * (0.7 + 1.5 * g)
		var a := d - 0.05 * h
		if a < 0.0:
			continue
		var land := (v.z + sqrt(maxf(0.0, v.z * v.z + 19.62 * c.z))) / 9.81
		var r := 0.0045 + 0.005 * h
		if a < land:
			var w := v - Vector3(0, 0, 9.81 * a)
			M.cyl(pt, T, c + v * a - Vector3(0, 0, 4.905 * a * a), w, r, r + 0.006 * minf(1.5, w.length() * 0.4), 5, R.flat(col), {"edge": false})
		else:
			var q := c + v * land
			_disc(pt, T, Vector3(q.x, q.y, 0.003), Vector3(0, 0, 1), r * 2.0, col, i)

static func stain(S: Array, T: Dictionary, c: Vector3, r: float) -> void:
	if r <= 0.0 or kind == "soldier" or kind == "none":
		return
	var pt := M.part(S, -1)
	var col: Color = BLOOD if kind == "blood" else OIL
	_disc(pt, T, Vector3(c.x, c.y, 0.002), Vector3(0, 0, 1), r, col.darkened(0.15), 5)
	_disc(pt, T, Vector3(c.x + r * 0.1, c.y, 0.003), Vector3(0, 0, 1), r * 0.72, col.darkened(0.35), 6)

static func thud(S: Array, c: Vector3, d: float, size := 0.25, life := 0.7) -> void:
	if d < 0.0 or d > life or kind == "none":
		return
	var pt := M.part(S, 8)
	var g := d / life
	for j in 6:
		var a := j * 2.399 + c.x * 9.0
		var o := Vector3(cos(a), sin(a), 0) * size * (0.35 + 0.90 * sqrt(g)) * (0.6 + 0.1 * j) + Vector3(0, 0, size * (0.10 + 0.40 * g) * (0.5 + 0.12 * j))
		R.puff(pt, Vector3(c.x, c.y, 0.02) + o, size * (0.20 + 0.36 * sqrt(g)), Color(0.66, 0.63, 0.55, 0.11 * (1.0 - g)))

# ---------------------------------------------------------------- physics: a body of 20 points
const POINTS := ["hip_l", "hip_r", "groin", "spine", "sh_l", "sh_r", "neck", "chest", "crown", "face", "el_l", "el_r", "wr_l", "wr_r", "kn_l", "kn_r", "an_l", "an_r", "toe_l", "toe_r"]
const RAD := [0.105, 0.105, 0.100, 0.115, 0.075, 0.075, 0.070, 0.140, 0.125, 0.085, 0.050, 0.050, 0.038, 0.038, 0.066, 0.066, 0.055, 0.055, 0.038, 0.038]
const MASS := [9.0, 9.0, 8.0, 8.0, 7.0, 7.0, 5.0, 10.0, 4.0, 2.0, 2.0, 2.0, 1.2, 1.2, 5.0, 5.0, 2.2, 2.2, 0.9, 0.9]
const CROWN_L := Vector3(-0.005, 0, 0.155)
const FACE_L := Vector3(0.085, 0, 0.070)

static func points(p0: Dictionary) -> PackedVector3Array:
	var f := frames(p0)
	return PackedVector3Array([f.hip_l, f.hip_r, B.bp(f.pelvis, Vector3(0.09, 0, -0.03)), B.bp(f.pelvis, Vector3(0, 0, SPINE)), f.shoulder_l, f.shoulder_r, B.bp(f.chest, NECK), B.bp(f.chest, Vector3(0.03, 0, 0.17)),
		B.bp(f.head, CROWN_L), B.bp(f.head, FACE_L), f.elbow_l, f.elbow_r, f.wrist_l, f.wrist_r, f.knee_l, f.knee_r, f.ankle_l, f.ankle_r,
		B.bp(f.foot_l, Vector3(0.14, 0, -ANK + 0.03)), B.bp(f.foot_r, Vector3(0.14, 0, -ANK + 0.03))])

static func _b3(x: Vector3, z: Vector3) -> Basis:   # x wins
	x = x.normalized()
	z = (z - x * z.dot(x)).normalized()
	return Basis(x, z.cross(x), z)

static func _zy(z: Vector3, y: Vector3) -> Basis:   # up wins, then right
	z = z.normalized()
	y = (y - z * y.dot(z)).normalized()
	return Basis(y.cross(z), y, z)

static func _pose(q: PackedVector3Array, p0: Dictionary, w: float) -> Dictionary:
	var p := p0.duplicate()
	p.pB = _zy(q[3] - (q[0] + q[1]) * 0.5, q[1] - q[0])
	p.pel = (q[0] + q[1]) * 0.5
	p.cB = _zy(q[6] - q[3], q[5] - q[4])
	var up := q[8] - q[6]
	p.hB = _zy(up, up.cross(q[9] - q[6]))
	p.hoff = (p0.hoff as Vector3) * (1.0 - w)
	for s in 2:
		var k := "l" if s == 0 else "r"
		var sh := q[4 + s]
		var el := q[10 + s]
		var wr := q[12 + s]
		p["pole" + k] = el - (sh + wr) * 0.5
		var fx := (wr - el).normalized()
		var h0: Dictionary = p0[k + "h"]
		var ax := (p.cB as Basis).y * (1.0 if s == 1 else -1.0)
		var hz := (ax - fx * ax.dot(fx)).normalized()
		p[k + "h"] = {"p": wr, "x": R._dir(h0.x, fx - hz * 0.25, w), "z": R._dir(h0.z, hz, w), "curl": lerpf(h0.get("curl", 0.9), 0.42, w)}
		var kn := q[14 + s]
		var an := q[16 + s]
		p["k" + k] = kn - (q[s] + an) * 0.5
		if (p["k" + k] as Vector3).length() < 0.004:
			p["k" + k] = (p.pB as Basis).x
		var b := _b3(q[18 + s] - an, kn - an)
		b = Basis(b.y, -atan2(ANK - 0.03, 0.14)) * b      # the toe point sits below the ankle: turn the foot back level
		p["f" + k + "B"] = b
		p["f" + k] = an - b.z * ANK
	p.erase("cl")
	p.erase("cr")
	return p

## See the header. Physical fall from pose0. 120 poses per second.
static func ragdoll(pose0: Dictionary, vel, secs: float, opt := {}) -> Array:
	var p0 := bake(pose0)
	for k in ["l", "r"]:
		p0[k + "h"] = grip(p0, p0[k + "h"], k)
	var x := points(p0)
	var v0: Dictionary = vel if vel is Dictionary else {"all": vel}
	var n := x.size()
	var old := PackedVector3Array(x)
	const DT := 1.0 / 240.0
	for i in n:
		var v: Vector3 = v0.get("all", Vector3.ZERO)
		v += v0.get(POINTS[i], Vector3.ZERO)
		old[i] = x[i] - v * DT
	var con: Array = []      # [a, b, shortest, longest]
	var idl := points(full({}))
	for g in [[0, 1, 2, 3], [3, 4, 5, 6, 7], [6, 8, 9]]:
		for i in g.size():
			for j in range(i + 1, g.size()):
				var d := idl[g[i]].distance_to(idl[g[j]])
				con.append([g[i], g[j], d, d])
	for s in 2:
		var td := idl[16 + s].distance_to(idl[18 + s])
		con.append_array([[4 + s, 10 + s, UA, UA], [10 + s, 12 + s, FA, FA], [s, 14 + s, TH, TH], [14 + s, 16 + s, SH, SH], [16 + s, 18 + s, td, td],
			[18 + s, 14 + s, 0.415, 0.545],                               # ankle
			[4 + s, 12 + s, 0.17, 0.545], [s, 16 + s, 0.30, 0.855],       # elbow, knee
			[s, 4 + s, 0.38, 0.53], [s, 5 - s, 0.40, 0.60],               # waist: side bend, twist
			[2, 14 + s, 0.20, 0.60],
			[8, 4 + s, 0.235, 0.42], [9, 4 + s, 0.185, 0.38],             # head: ear and jaw to the shoulder
			[14 + s, 4 + s, 0.36, 1.2]])
	con.append_array([[8, 7, 0.330, 0.60], [9, 7, 0.215, 0.60], [2, 7, 0.30, 0.45], [14, 15, 0.13, 0.80], [16, 17, 0.12, 1.1], [12, 13, 0.10, 1.2]])
	var hard := con.size()
	for g in [[6, 14], [6, 15], [4, 14], [5, 15], [0, 16], [1, 17], [4, 12], [5, 13], [8, 0], [8, 1], [16, 17], [10, 0], [11, 1]]:   # what is left of his muscles
		var d := x[g[0]].distance_to(x[g[1]])
		con.append([g[0], g[1], d, d])
	var ca := PackedInt32Array()
	var cb := PackedInt32Array()
	var lo := PackedFloat32Array()
	var hi := PackedFloat32Array()
	for c: Array in con:
		ca.append(c[0])
		cb.append(c[1])
		lo.append(c[2])
		hi.append(c[3])
	var tone := float(opt.get("tone", 0.25))
	var fade := maxf(0.01, float(opt.get("fade", 0.25)))
	var pin: Callable = opt.get("pin", Callable())
	var balls: Callable = opt.get("balls", Callable())
	var fric := float(opt.get("grip", 0.55))
	var im := PackedFloat32Array()
	for i in n:
		im.append(1.0 / MASS[i])
	var out: Array = [p0.duplicate()]
	for st in int(secs * 120.0):
		for sub in 2:
			var t := (st * 2 + sub + 1) * DT
			var held := {}
			if pin.is_valid():
				var hd: Dictionary = pin.call(t)
				for k in hd:
					held[POINTS.find(k)] = hd[k]
			var bl: Array = balls.call(t) if balls.is_valid() else []
			var pre := PackedVector3Array(x)
			for i in n:
				x[i] += (x[i] - old[i]) * 0.9985 - Vector3(0, 0, 9.81 * DT * DT)
			var tw := tone * maxf(0.0, 1.0 - t / fade)
			var m2 := ca.size() if tw > 0.0 else hard
			for it in 9:
				for c in m2:
					var a := ca[c]
					var b := cb[c]
					var d := x[b] - x[a]
					var l := d.length()
					var e := 0.0
					if l < lo[c]:
						e = l - lo[c]
					elif l > hi[c]:
						e = l - hi[c]
					else:
						continue
					if c >= hard:
						e *= tw * 0.25
					var q := d * (e / (maxf(l, 0.0001) * (im[a] + im[b])))
					x[a] += q * im[a]
					x[b] -= q * im[b]
				# knees fold one way, thighs do not go far behind the hips
				var f := (x[1] - x[0]).cross(x[3] - (x[0] + x[1]) * 0.5).normalized()
				for s in 2:
					var g := (x[14 + s] - (x[s] + x[16 + s]) * 0.5).dot(f)
					if g < 0.012:
						x[14 + s] += f * (0.012 - g) * 0.6
						x[16 + s] -= f * (0.012 - g) * 0.5
					g = (x[14 + s] - x[s]).dot(f)
					if g < -0.13:
						x[14 + s] += f * (-0.13 - g) * 0.7
						x[s] -= f * (-0.13 - g) * 0.2
				for i in [10, 11, 12, 13]:    # arms stay out of the ribs
					var d := x[i] - x[7]
					var l := d.length()
					var mn := 0.185 if i < 12 else 0.170
					if l < mn:
						x[i] += d * ((mn - l) / maxf(l, 0.001))
				for q: Array in bl:
					for i in n:
						var d := x[i] - (q[0] as Vector3)
						var mn: float = float(q[1]) + RAD[i]
						var l := d.length()
						if l < mn:
							x[i] += d * ((mn - l) / maxf(l, 0.001))
				for i in n:
					if x[i].z < RAD[i]:
						x[i].z = RAD[i]
				for i in held:
					x[i] = held[i]
			for i in n:
				old[i] = pre[i]
				if x[i].z <= RAD[i] + 0.0005 and not held.has(i):      # on the ground: no bounce, friction along it
					var d := x[i] - pre[i]
					var sl := Vector3(d.x, d.y, 0)
					old[i] += sl.normalized() * minf(sl.length(), (fric if i < 14 else fric * 0.35) * (maxf(0.0, pre[i].z - x[i].z) * 0.8 + 9.81 * DT * DT * 6.0))
					old[i].z = x[i].z
		out.append(_pose(x, p0, R.ss(0.0, 0.14, (st + 1) / 120.0)))
	return out

static func at(a: Array, t: float) -> Dictionary:
	var f := clampf(t * 120.0, 0.0, a.size() - 1.0)
	var i := int(f)
	if i >= a.size() - 1:
		return a[-1].duplicate()
	return _mix(a[i], a[i + 1], f - i)

static func _mix(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	var o := a.duplicate()
	for k in b:
		if k in ["lh", "rh"]:
			o[k] = R.mix_item(a[k], b[k], w)
		elif a.has(k) and k in ["pel", "fl", "fr", "kl", "kr", "polel", "poler", "hoff"]:
			o[k] = (a[k] as Vector3).lerp(b[k], w)
		elif a.has(k) and b[k] is Basis:
			o[k] = (a[k] as Basis).orthonormalized().slerp((b[k] as Basis).orthonormalized(), w)
	return o

# ---------------------------------------------------------------- a dropped rifle: rigid body on the ground plane
const GC := Vector3(0.36, 0, -0.02)
static func gun_x(p0: Dictionary) -> Transform3D:
	var p := bake(p0)
	return Transform3D(fb(B.fx(R._T(), p.rp, p.rd, p.ru)), p.rp)

static func at_x(a: Array, d: float) -> Transform3D:
	var f := clampf(d * 240.0, 0.0, a.size() - 1.001)
	return (a[int(f)] as Transform3D).interpolate_with(a[int(f) + 1], f - int(f))

static func put_gun(p: Dictionary, X: Transform3D) -> void:   # world transform -> rifle keys (pose without root)
	p.rp = X.origin
	p.rd = X.basis.x
	p.ru = X.basis.z

static func toss(G: Transform3D, v: Vector3, w: Vector3, secs: float, e := 0.22, mu := 0.45) -> Array:
	var pts: Array = []
	for y: float in [-0.028, 0.028]:
		for q: Vector2 in [Vector2(0, 0.03), Vector2(0, -0.10), Vector2(0.19, -0.14), Vector2(0.35, -0.21), Vector2(0.84, 0.012), Vector2(0.84, -0.012), Vector2(0.26, 0.09), Vector2(0.33, 0.09)]:
			pts.append(Vector3(q.x, y, q.y) - GC)
	var hs := Vector3(0.38, 0.03, 0.09)
	const Z := Vector3(0, 0, 1)
	const DT := 1.0 / 240.0
	var ii := Vector3(3.0 / (hs.y * hs.y + hs.z * hs.z), 3.0 / (hs.x * hs.x + hs.z * hs.z), 3.0 / (hs.x * hs.x + hs.y * hs.y))
	var b := G.basis.orthonormalized()
	var o := G * GC
	var out: Array = [G]
	for n in int(secs * 240.0):
		v.z -= 9.81 * DT
		var touch := false
		for it in 5:
			for q: Vector3 in pts:
				var r := b * q
				if o.z + r.z > 0.0005:
					continue
				touch = true
				var vp := v + w.cross(r)
				if vp.z >= 0.0:
					continue
				var I := func(a: Vector3) -> Vector3: return b * ((b.transposed() * a) * ii)
				var kn: float = 1.0 + (I.call(r.cross(Z)) as Vector3).cross(r).z
				var j := -vp.z * (1.0 + (e if it == 0 and vp.z < -0.35 else 0.0)) / kn
				v += Z * j
				w += I.call(r.cross(Z * j))
				vp = v + w.cross(r)
				var vt := Vector3(vp.x, vp.y, 0)
				if vt.length() > 0.0001:
					var u := vt.normalized()
					var kt: float = 1.0 + (I.call(r.cross(u)) as Vector3).cross(r).dot(u)
					var f := -u * minf(mu * j, vt.length() / kt)
					v += f
					w += I.call(r.cross(f))
		if touch:
			v *= 0.990
			w *= 0.970
		o += v * DT
		if w.length() > 0.0001:
			b = (Basis(w.normalized(), w.length() * DT) * b).orthonormalized()
		var low := 0.0
		for q: Vector3 in pts:
			low = minf(low, o.z + (b * q).z)
		o.z -= low
		out.append(Transform3D(b, o - b * GC))
	return out
