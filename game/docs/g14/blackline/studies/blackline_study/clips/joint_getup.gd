extends RefCounted
## A heavy machine (180 kg) flat on its back gets up against its own weight. The eye lights, the head lifts, the right arm slaps down, the left heel drags in and plants; the leg rolls it over
## onto the right elbow, the arm straightens under it, hand and foot lift the hips, the right leg folds under until the knee takes the load, it shoves off the hand, leans over the
## front foot and drives up through that one leg, catches itself with the right foot, resets the left and brings the rifle up. Joints lock one after another; whatever carries never slides.
## Ends exactly at R.combat(). Centre of mass against the ground contacts was measured with a scratch script: at most 7 cm outside them, except the short left-foot reset at the end.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const K = preload("../terrain_kit.gd")
const LEN := 4.5
const Z := Vector3(0, 0, 1)
const EL := Vector3(-0.800, 0.500, 0.050)      # right elbow on the ground
const HD := Vector3(0.75, 0.66, 0)             # the forearm lies this way
const SLAP := 0.66
const ROLL := 1.10        # on the elbow
const POST := 1.54        # on the straight arm
const LIFT := 1.64        # hips leave the ground
const KNEE := 2.36        # right knee lands
const SHOVE := 2.47       # hand leaves
const DRIVE := 3.25       # knee leaves
const RSTEP := 3.82       # right foot lands
const LSTEP := 4.12       # left foot reset
const L0 := Vector3(0.24, -0.27, 0)
const KN := Vector3(-0.03, 0.165, 0.060)       # right knee on the ground
const TICKS := [0.40, SLAP, ROLL, POST, 3.00, 3.90]
const LP := Vector3(0.195, 0.150, 0.050)
const LD := Vector3(0.16, -0.62, 0.72)
const LU := Vector3(-0.50, 0.42, 0.62)
static var cb: Array = []

static func info() -> Dictionary:
	return {"title": "Gets up joint by joint", "len": LEN, "loop": false, "cw": 58, "ch": 40, "px": 0.60, "py": 0.72}

static func zb(z: Vector3, y: Vector3) -> Basis:      # trunk part from its long axis and where its right side points
	z = z.normalized()
	y = (y - z * y.dot(z)).normalized()
	return Basis(y.cross(z), y, z)

static func look(x: Vector3, up := Z) -> Basis:
	return K.bas(x, up)

static func fin() -> Array:      # trunk of R.combat() as bases
	if cb.is_empty():
		var f := R.frames(R.combat())
		cb = [K.basf(f.pelvis), K.basf(f.chest), K.basf(f.head)]
	return cb

static func ring(t: float) -> float:      # a joint that has just locked rings for a moment
	var o := 0.0
	for q: float in TICKS:
		if t >= q and t < q + 0.25:
			o += sin((t - q) * 62.0) * exp(-(t - q) / 0.045) * R.ss(0.0, 0.012, t - q)
	return o

static func track(t: float) -> Array:      # the keys, rounded off over 0.1 s: mass does not change speed at once
	if t > LEN - 0.05:
		return keys(t)
	var p := Vector3.ZERO
	var a := []
	for i in 5:
		var k := keys(maxf(0.0, t + (i - 2) * 0.025))
		p += (k[0] as Vector3) * 0.2
		a = [k[1], k[2]] if i == 0 else [(a[0] as Basis).slerp(k[1], 1.0 / (i + 1)), (a[1] as Basis).slerp(k[2], 1.0 / (i + 1))]
	return [p, a[0], a[1]]

static func keys(t: float) -> Array:      # [hips, pelvis, chest]
	var c := fin()
	var bk := zb(Vector3(-1, 0, 0.02), Vector3(0, 1, 0))
	var ks := [
		[0.0, Vector3(-0.340, 0.0, 0.122), bk, zb(Vector3(-1, 0, -0.01), Vector3(0, 1, 0))],
		[0.74, Vector3(-0.340, 0.0, 0.122), bk, zb(Vector3(-1, 0, 0.02), Vector3(0, 1, 0))],
		[ROLL, Vector3(-0.350, 0.085, 0.090), zb(Vector3(-0.92, 0.20, 0.22), Vector3(0.05, 0.86, -0.50)), zb(Vector3(-0.725, 0.41, 0.50), Vector3(0, 0.80, -0.60))],
		[1.22, Vector3(-0.350, 0.085, 0.090), zb(Vector3(-0.92, 0.20, 0.22), Vector3(0.05, 0.86, -0.50)), zb(Vector3(-0.725, 0.41, 0.50), Vector3(0, 0.80, -0.60))],
		[POST, Vector3(-0.300, 0.110, 0.095), zb(Vector3(-0.55, 0.36, 0.72), Vector3(0.15, 0.90, -0.38)), zb(Vector3(-0.42, 0.40, 0.80), Vector3(0.15, 0.93, -0.35))],
		[LIFT, Vector3(-0.285, 0.125, 0.150), zb(Vector3(-0.57, 0.36, 0.70), Vector3(0.15, 0.90, -0.38)), zb(Vector3(-0.43, 0.42, 0.79), Vector3(0.15, 0.93, -0.35))],
		[2.04, Vector3(-0.110, 0.185, 0.490), zb(Vector3(-0.63, 0.56, 0.46), Vector3(0.28, 0.80, -0.48)), zb(Vector3(-0.68, 0.64, 0.28), Vector3(0.36, 0.78, -0.48))],
		[KNEE, Vector3(-0.050, 0.140, 0.634), zb(Vector3(-0.68, 0.635, 0.36), Vector3(0.33, 0.71, -0.62)), zb(Vector3(-0.735, 0.68, 0.0), Vector3(0.545, 0.59, -0.595))],
		[2.44, Vector3(-0.045, 0.128, 0.636), zb(Vector3(-0.67, 0.62, 0.38), Vector3(0.31, 0.70, -0.63)), zb(Vector3(-0.725, 0.67, 0.04), Vector3(0.53, 0.59, -0.60))],
		[2.76, Vector3(-0.034, 0.062, 0.606), zb(Vector3(-0.34, 0.31, 0.85), Vector3(0.17, 0.92, -0.32)), zb(Vector3(-0.42, 0.38, 0.72), Vector3(0.22, 0.88, -0.38))],
		[3.04, Vector3(-0.015, 0.000, 0.560), K.trn(0.16, -0.10, -0.03), K.trn(0.14, -0.14, -0.05)],
		[3.09, Vector3(-0.005, -0.005, 0.560), K.trn(0.16, -0.12, -0.01), K.trn(0.14, -0.20, -0.01)],
		[DRIVE + 0.06, Vector3(0.070, -0.105, 0.534), K.trn(0.10, -0.42, 0.0), K.trn(0.06, -0.70, 0.0)],
		[3.54, Vector3(0.075, -0.190, 0.725), K.trn(0.08, -0.36, 0.0), K.trn(0.06, -0.66, 0.0)],
		[3.80, Vector3(0.035, -0.160, 0.925), K.trn(0.12, -0.20, 0.0), K.trn(0.14, -0.42, 0.0)],
		[3.97, Vector3(-0.035, -0.055, 0.945), K.trn(0.20, -0.10, 0.0), K.trn(0.24, -0.30, 0.02)],
		[4.10, Vector3(-0.092, 0.018, 0.936), K.trn(0.22, -0.10, 0.0), K.trn(0.32, -0.34, 0.0)],
		[4.42, Vector3(-0.055, 0.0, 0.945), c[0], c[1]]]
	var a := K.frm(ks.map(func(q): return [q[0], q[1], q[2]]), t)
	var b := K.frm(ks.map(func(q): return [q[0], q[1], q[3]]), t)
	return [a[0], a[1], b[1]]

const SEAT := [[-0.115, 0.070, 0.020, 0.0], [-0.115, 0.070, 0.110, 0.0], [0.0, 0.147, 0.0, 0.034], [-0.055, 0.125, 0.105, 0.012], [-0.055, 0.095, -0.075, 0.012]]

static func seat(b: Basis) -> float:      # height of the hips when they lie on the ground
	var lo := 0.0
	for q: Array in SEAT:
		for s: float in [-1.0, 1.0]:
			lo = minf(lo, (b * Vector3(q[0], s * float(q[1]), q[2])).z - float(q[3]))
	return -lo

## Turns the whole trunk about the hips until the right shoulder is r from a planted point (exact) or within r of it.
static func prop(d: Dictionary, c: Vector3, r: float, w: float, md: int) -> void:      # md 0 exactly r, -1 at most r
	var b0: Basis = d.pB
	var b1: Basis = d.cB
	for n in 14:
		var S: Vector3 = R.frames(d).shoulder_r
		var v := S - c
		if md < 0 and v.length() <= r:
			break
		var a: Vector3 = S - (d.pel as Vector3)
		var b: Vector3 = c + v.normalized() * r - (d.pel as Vector3)
		var ax := a.cross(b)
		if ax.length() < 1e-7:
			break
		var q := Basis(ax.normalized(), a.angle_to(b))
		d["pB"] = q * (d.pB as Basis)
		d["cB"] = q * (d.cB as Basis)
	d["pB"] = b0.orthonormalized().slerp((d.pB as Basis).orthonormalized(), w)
	d["cB"] = b1.orthonormalized().slerp((d.cB as Basis).orthonormalized(), w)

static func pose(t: float) -> Dictionary:
	if t >= LEN - 0.0001:
		return R.combat()
	var c := fin()
	var com := R.full(R.combat())
	var q := track(t)
	var rg := ring(t)
	var strain := R.ss(DRIVE - 0.02, DRIVE + 0.12, t) * (1.0 - R.ss(3.60, 3.74, t)) + 0.6 * R.ss(1.24, 1.32, t) * (1.0 - R.ss(1.46, 1.52, t)) + 0.7 * R.ss(LIFT, 1.74, t) * (1.0 - R.ss(2.12, 2.22, t))
	var d := {"pel": q[0], "pB": q[1], "cB": (q[2] as Basis) * Basis(Vector3(0, 1, 0), 0.014 * rg + 0.004 * strain * sin(t * 71.0))}
	var wr := EL + HD.normalized() * B.FA
	wr.z = 0.042
	var each := func(w: float) -> float: return 1.0 - pow(1.0 - w, 1.0 / 3.0)      # three passes add up to w
	for n in 3:
		if t < 2.2:      # the hips rest on the ground until something lifts them
			var g := seat(d.pB)
			var u: float = float(q[0].z) - g if t > 1.0 else -1.0
			d["pel"] = Vector3(d.pel.x, d.pel.y, g + (0.0 if u < -0.03 else (u if u > 0.03 else pow(u + 0.03, 2) / 0.12)))
		if t > KNEE - 0.24 and t < DRIVE + 0.12:      # the right thigh stands on the planted knee
			var hp: Vector3 = R.frames(d.merged(R.combat())).hip_r
			var e := hp - KN
			var up := sqrt(maxf(0.04, B.TH * B.TH - e.x * e.x - e.y * e.y)) - e.z
			d["pel"] = (d.pel as Vector3) + Z * up * each.call(R.ss(KNEE - 0.24, KNEE, t) * (1.0 - R.ss(DRIVE, DRIVE + 0.12, t)))
		if t > SLAP - 0.10 and t < 1.60:
			prop(d, EL, B.UA, each.call(R.ss(SLAP - 0.10, SLAP, t) * (1.0 - R.ss(1.18, 1.44, t))), 0)
		if t > 1.18 and t < SHOVE + 0.16:
			prop(d, wr, 0.600, each.call(R.ss(1.18, 1.28, t) * (1.0 - R.ss(SHOVE, SHOVE + 0.16, t))), -1)
	# head: lifts, finds the hand it falls on, then holds the front
	d["hB"] = K.frm([[0.0, Vector3.ZERO, K.trn(0.32, 1.42, 0.0)], [0.24, Vector3.ZERO, K.trn(0.32, 1.42, 0.0)], [0.40, Vector3.ZERO, K.trn(0.0, 0.86, 0.0)], [0.78, Vector3.ZERO, K.trn(0.04, 0.84, 0.0)],
		[ROLL, Vector3.ZERO, look(Vector3(0.80, 0.42, 0.34), Vector3(-0.35, 0.05, 0.9))], [1.24, Vector3.ZERO, look(Vector3(0.80, 0.42, 0.32), Vector3(-0.35, 0.05, 0.9))], [POST, Vector3.ZERO, look(Vector3(0.96, 0.10, 0.12), Vector3(-0.1, 0.14, 1))], [2.06, Vector3.ZERO, look(Vector3(0.92, 0.12, -0.25), Vector3(0.1, 0.42, 0.9))],
		[2.40, Vector3.ZERO, look(Vector3(0.96, 0.05, -0.16), Vector3(0.1, 0.36, 0.9))], [2.96, Vector3.ZERO, look(Vector3(1, 0.0, -0.02))], [3.08, Vector3.ZERO, look(Vector3(1, 0, -0.05))], [3.26, Vector3.ZERO, look(Vector3(1, 0, -0.14))], [3.76, Vector3.ZERO, look(Vector3(1, 0, -0.10))], [4.00, Vector3.ZERO, look(Vector3(1, 0.02, -0.14))], [4.38, Vector3.ZERO, c[2]]], t)[1]
	d["hoff"] = K.c3([[0.24, 0, 0, 0.012], [0.40, 0, 0, 0.05], [0.78, 0, 0, 0.05], [ROLL, 0.01, 0, 0.02], [POST, 0, 0, 0], [2.06, 0.02, -0.02, 0], [2.40, 0.02, -0.02, 0], [2.90, 0, 0, 0], [3.26, 0.03, 0, 0.01], [3.90, 0.03, 0, 0], [4.36, 0.045, 0.060, -0.062]], t)
	# feet
	K.feet(d, "l", [{"d": -1.0, "u": 0.46, "s": Vector3(0.825, -0.205, 0), "y": -0.28, "p": [[0.0, 1.34]], "h": 0.035}, {"d": 0.80, "u": 3.98, "s": L0, "y": -0.20, "p": [[0.80, 0.10], [0.87, 0.0], [3.86, 0.0], [3.98, -0.25]], "h": 0.05}, {"d": LSTEP, "u": 9.0, "s": com.fl, "y": com.flyaw, "p": [[LSTEP, 0.12], [LSTEP + 0.08, 0.0]]}], t)
	K.feet(d, "r", [{"d": -1.0, "u": 1.74, "s": Vector3(0.800, 0.225, 0), "y": 0.30, "yk": [[0.78, 0.30], [ROLL, 0.62], [POST, 0.75]], "p": [[0.78, 1.28], [ROLL, 1.10], [POST, 0.95], [1.74, 0.76]], "via": [[0.34, Vector3(0.34, 0.33, 0.07), K.trn(0.45, 0.05, 0.0)], [0.70, Vector3(-0.24, 0.28, 0.12), K.trn(0.22, -0.80, 0.0)]]},
		{"d": KNEE - 0.05, "u": 3.62, "s": Vector3(-0.76, 0.165, 0), "y": 0.10, "L": 0.19, "p": [[KNEE - 0.05, -1.16], [DRIVE, -1.16], [3.50, -0.80], [3.62, -0.95]], "h": 0.07, "tk": 0.1}, {"d": RSTEP, "u": 9.0, "s": com.fr, "y": com.fryaw, "p": [[RSTEP, -0.28], [RSTEP + 0.09, 0.0]]}], t)
	var F0 := R.frames(R.full(d))
	d["kl"] = Vector3(0.50, -0.18, 0.85).lerp(K.kbase(d, "l"), R.ss(2.0, 2.9, t))
	var lg: Vector3 = (F0.ankle_goal_r as Vector3) - (F0.hip_r as Vector3)
	var kd := Vector3(-lg.z, 0.10 + 0.25 * R.ss(1.76, 1.96, t) * (1.0 - R.ss(2.06, 2.26, t)), lg.x).normalized()      # foot in front: knee up; foot under the hips: knee ahead; foot behind: knee down
	kd = kd.lerp((KN - ((F0.hip_r as Vector3) + (F0.ankle_goal_r as Vector3)) * 0.5).normalized(), R.ss(KNEE - 0.12, KNEE, t))
	d["kr"] = K.c3([[0.0, 0.30, 0.30, 0.85], [0.78, 0.30, 0.30, 0.85], [ROLL, 0.35, 0.75, 0.55], [1.70, 0.35, 0.40, 0.80], [3.20, 0.90, 0.02, -0.40], [3.60, 0.95, 0.10, 0.0]], t).lerp(kd, R.ss(1.56, 1.76, t) * (1.0 - R.ss(DRIVE, DRIVE + 0.24, t))).lerp(K.kbase(d, "r"), R.ss(3.56, 3.88, t))
	# the right arm carries: elbow and palm down at SLAP, elbow up after ROLL, palm off at SHOVE
	var pl := {"p": wr, "x": HD.normalized(), "z": Z, "curl": 0.10}
	var w := R.ss(3.92, 4.32, t)
	d["lgrip"] = lerpf(0.60, 0.63, w)
	var F: Dictionary = R.frames(d).chest
	d["polel"] = (B.bd(F, Vector3(-0.35, -0.95, -0.55)) as Vector3).lerp(com.polel, w)
	K.gun(d, w, Vector3(1, 0, 0), 0.0, LP, LD, LU)
	var lift := {"p": B.bp(F, Vector3(0.12, 0.40, 0.02)), "x": B.bd(F, Vector3(0.8, 0.1, -0.5)), "z": B.bd(F, Vector3(0.1, 1, 0.2)), "curl": 0.5}
	K.hands(d, "r", [{"a": -1.0, "b": 0.42, "h": "rifle", "arc": Vector3(0.05, 0.06, 0.16)}, {"a": SLAP, "b": SHOVE, "h": pl, "pin": wr}, {"a": 2.86, "b": 2.88, "h": lift, "in": "body"}, {"a": 3.18, "b": 9.0, "h": "rifle"}], t)
	var sh: Vector3 = R.frames(d).shoulder_r
	var pe := (EL - (sh + wr) * 0.5).normalized()
	d["poler"] = (B.bd(F, Vector3(-0.45, 0.90, -0.55)) as Vector3).lerp(pe, R.ss(0.44, 0.62, t) * (1.0 - R.ss(2.46, 2.80, t))).lerp(com.poler, w)
	if t > 1.18 and t < 1.7:      # the elbow comes off the ground upward
		for n in 20:
			if (B.ik(sh, wr, B.UA, B.FA, d.poler)[0] as Vector3).z >= EL.z:
				break
			d["poler"] = ((d.poler as Vector3) + Z * 0.08).normalized()
	d["lit"] = K.c1([[0.0, 0.0], [0.08, 0.0], [0.11, 0.9], [0.13, 0.1], [0.18, 0.1], [0.21, 1.0]], t)
	return R.full(d)

static func effects(S: Array, _T: Dictionary, t: float) -> void:
	K.dust(S, EL + Vector3(0.12, 0.10, -0.04), t - SLAP, 0.14, Vector3(0, 0.05, 0), 0.60, 0.14)
	K.dust(S, L0 + Vector3(-0.05, 0, 0), t - 0.80, 0.10, Vector3(-0.03, 0, 0), 0.55, 0.16)
	K.dust(S, Vector3(-0.72, 0.30, 0), t - ROLL + 0.04, 0.22, Vector3(-0.03, 0.06, 0), 0.70, 0.13)
	K.dust(S, Vector3(-0.05, 0.22, 0), t - KNEE, 0.26, Vector3(-0.02, 0.06, 0), 0.70, 0.14)
	K.dust(S, Vector3(-0.31, 0.18, 0), t - RSTEP, 0.14, Vector3(-0.03, 0.03, 0), 0.60, 0.14)
	K.dust(S, Vector3(0.27, -0.10, 0), t - LSTEP, 0.13, Vector3(0.03, 0.03, 0), 0.55, 0.16)
