extends RefCounted
## Born on the line. A bare torso hangs in a gantry; two floor arms push both legs home, then the limbs, a ceiling arm turns the head into its lock. It powers on, the yoke lets go, it lands on its own feet and takes the rifle the machine holds out. Ends at R.ready().
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const H = preload("power_up.gd")
const E = preload("emp_reboot.gd")
const LEN := 7.0
const Z := Vector3(0, 0, 1)
const LEGS := 0.92          # clicks
const ARML := 2.52
const ARMR := 2.74
const HEAD := 3.46
const LOCK := 3.70
const POWER := 3.90
const FREE := 4.72          # the yoke opens
const LAND := 4.995
const TAKE := 5.74          # right hand closes on the grip
const HANG := 1.46
const YOKE := Vector3(-0.150, 0, 0.375)      # chest frame
const AMBER := [Color8(92, 52, 20), Color8(134, 78, 26), Color8(176, 106, 34), Color8(208, 134, 46), Color8(228, 164, 74), Color8(244, 200, 130)]
static var c0 := {}

static func info() -> Dictionary:
	return {"title": "Factory assembly", "len": LEN, "loop": false, "cw": 60, "ch": 56, "px": 0.50, "py": 0.76}

static func bq(v: Vector3) -> Basis:
	return Basis(Z, v.x) * Basis(Vector3(0, 1, 0), -v.y) * Basis(Vector3(1, 0, 0), v.z)

static func bump(t: float, t0: float) -> float:      # a blow and its ringing
	var d := t - t0
	return exp(-d / 0.16) * sin(d * 34.0) if d > 0.0 else 0.0

static func lights(t: float) -> float:
	if t < POWER:
		return 0.0
	for q: Array in [[0.05, 0.4], [0.12, 0.0], [0.16, 0.8], [0.20, 0.1], [0.26, 0.6], [0.31, 0.2]]:
		if t - POWER < float(q[0]):
			return q[1]
	return H.trk([[POWER + 0.31, 0.6], [POWER + 0.55, 1.0]], t)

# ------------------------------------------------ the robot
static func hung() -> Dictionary:      # assembled and dead, in the yoke
	if c0.is_empty():
		var p := R.full({"pel": Vector3(0, 0, HANG), "pB": bq(Vector3(0, 0.05, 0)), "cB": bq(Vector3(0, -0.06, 0)), "hB": bq(Vector3(0, -0.55, 0)), "rifle": true})
		limbs(p, 0.0, 0.0)
		c0 = p
	return c0

static func limbs(p: Dictionary, tense: float, tw: float) -> void:
	var f := R.frames(p)
	for k: String in ["l", "r"]:
		var s := -1.0 if k == "l" else 1.0
		var hp: Vector3 = f["hip_" + k]
		p["f" + k + "B"] = bq(Vector3(0.14 * s, lerpf(-0.42, -0.10, tense), 0))
		p["f" + k] = hp + Vector3(lerpf(0.030, 0.075, tense), 0.020 * s, lerpf(-1.012, -0.985, tense)) - (p["f" + k + "B"] as Basis).z * B.ANK
		p["k" + k] = Vector3(1, 0.10 * s, 0)
		var sh: Vector3 = f["shoulder_" + k]
		p[k + "h"] = {"p": sh + Vector3(lerpf(0.055, 0.16, tense), s * lerpf(0.090, 0.150, tense), lerpf(-0.580, -0.545, tense)), "x": Vector3(0.10 + 0.35 * tense, 0, -1), "z": Vector3(0.25, s, 0), "curl": clampf(lerpf(0.34, 0.55, tense) + 0.42 * tw * (1.0 if k == "r" else -1.0), 0.05, 1.0)}
		p["pole" + k] = Vector3(-1.0, s * 0.45, -0.1)

static func off(o: Vector3, b: Basis, c: Vector3) -> Transform3D:      # turn b about c, then shift by o
	return Transform3D(b, c + o - b * c)

static func legx(t: float) -> Transform3D:
	var f := R.frames(hung())
	var c: Vector3 = ((f.hip_l as Vector3) + (f.hip_r as Vector3)) * 0.5
	var o: Vector3 = H.trk([[0.0, Vector3(0.42, 0, -0.20)], [0.26, Vector3(0.42, 0, -0.20)], [0.62, Vector3(0.02, 0, -0.17)], [0.72, Vector3(0.0, 0, -0.15)], [LEGS, Vector3.ZERO, "x"]], t)
	return off(o, bq(Vector3(0, H.trk([[0.20, 0.16], [0.62, 0.0]], t), 0)), c)

static func limbx(k: String, t: float) -> Transform3D:      # one arm: from the tray, up, in from the side
	var s := -1.0 if k == "l" else 1.0
	var c: Vector3 = R.frames(hung())["shoulder_" + k]
	var t0: float = ARML if k == "l" else ARMR
	var tray := Vector3(0.62, s * 1.12, 0.74) - c
	var o: Vector3 = H.trk([[t0 - 0.80, tray], [t0 - 0.62, tray + Vector3(-0.02, 0, 0.16)], [t0 - 0.24, Vector3(0.02, s * 0.36, 0.02)], [t0 - 0.13, Vector3(0, s * 0.30, 0)], [t0, Vector3.ZERO, "x"]], t)
	var a: float = H.trk([[t0 - 0.74, 1.0], [t0 - 0.24, 0.0]], t)
	return off(o, Basis(Vector3(0, 1, 0), -1.50 * a) * Basis(Vector3(1, 0, 0), s * 0.10 * a), c)

static func headx(t: float) -> Transform3D:
	var f := R.frames(hung())
	var c := B.bp(f.head, Vector3.ZERO)
	var o: Vector3 = H.trk([[2.55, Vector3(0.10, -0.12, 0.50)], [3.05, Vector3(0.01, -0.01, 0.30)], [3.22, Vector3(0, 0, 0.22)], [HEAD, Vector3.ZERO, "x"]], t)
	var y: float = H.trk([[HEAD + 0.06, 1.25], [LOCK, 0.0, "x"]], t)
	return off(o, Basis(Z, y), c)

static func rifle_at(t: float) -> Array:      # [butt, bore, up] while the machine has it
	var r := R.ready()
	var give: Vector3 = (r.rp as Vector3) + Vector3(0.110, 0.170, -0.035)
	var rack := Vector3(-0.98, 1.24, 0.880)
	var o: Vector3 = H.trk([[3.50, rack], [3.66, rack + Vector3(0, 0, 0.12)], [4.10, Vector3(-0.35, 1.02, 1.40)], [4.62, give + Vector3(0.16, 0.42, 0.0)], [5.20, give + Vector3(0.16, 0.42, 0.0)], [5.56, give], [5.85, give]], t)
	var b := H.qt([[3.60, Vector3(1, 0, 0), Z], [4.15, Vector3(0.95, -0.2, 0.05), Z], [4.62, r.rd, r.ru]], t)
	return [o, b.x, b.z]

static func sway(t: float) -> Transform3D:
	if t > FREE + 0.02:
		return Transform3D()
	var a := 0.030 * bump(t, LEGS) + 0.018 * bump(t, HEAD) + 0.012 * bump(t, LOCK)
	var r := 0.030 * bump(t, ARML) - 0.030 * bump(t, ARMR)
	var c := Vector3(-0.2, 0, 3.1)
	return R.turn(Vector3(0, 1, 0), a, c) * R.turn(Vector3(1, 0, 0), r, c)

static func pose(t: float) -> Dictionary:
	var r := R.ready()
	var p: Dictionary
	if t < FREE:
		p = hung().duplicate()
		var tn: float = H.trk([[POWER + 0.10, 0.0], [POWER + 0.42, 1.0]], t)
		var hum := 0.004 * sin(t * 71.0) * R.ss(POWER, POWER + 0.1, t) * (1.0 - R.ss(POWER + 0.35, POWER + 0.6, t))
		p.pB = bq(Vector3(hum, 0.05 - 0.05 * tn, 0))
		p.cB = bq(Vector3(0, -0.06 + 0.02 * tn, hum))
		p.hB = bq(H.trk([[POWER + 0.04, Vector3(0, -0.55, 0)], [POWER + 0.09, Vector3(0.02, -0.40, 0.05)], [POWER + 0.16, Vector3(0, -0.52, 0)], [POWER + 0.24, Vector3(0, -0.50, 0)], [POWER + 0.42, Vector3(0.05, 0.06, 0)], [POWER + 0.52, Vector3(0.50, 0.0, -0.04)], [FREE - 0.10, Vector3(0.55, -0.02, -0.05)], [FREE, Vector3(0.45, -0.10, -0.03)]], t))
		limbs(p, tn, sin((t - POWER - 0.30) * 21.0) * R.ss(POWER + 0.28, POWER + 0.36, t) * (1.0 - R.ss(POWER + 0.62, POWER + 0.74, t)))
		var Y := sway(t)
		p.root = Y
		var I := Y.affine_inverse()
		var xf := {}
		if t < LEGS:
			for k in ["legl", "legr", "carry"]:
				xf[k] = I * legx(t)
		if t < ARML:
			xf["arml"] = I * limbx("l", t)
		if t < ARMR:
			xf["armr"] = I * limbx("r", t)
		if t < LOCK:
			xf["head"] = I * headx(t)
		p.xf = xf
		var g := rifle_at(t)      # on its stand, then in the machine's grip
		p.rp = I * (g[0] as Vector3)
		p.rd = I.basis * (g[1] as Vector3)
		p.ru = I.basis * (g[2] as Vector3)
	else:
		p = r.duplicate()
		var d := t - FREE
		var fz := maxf(HANG - 4.905 * d * d, 0.0)
		var tl := LAND
		var pz: float = H.trk([[tl + 0.17, 0.800], [tl + 0.24, 0.795], [tl + 0.66, 1.118], [tl + 0.80, 1.115]], t)
		if t < tl + 0.17:      # the fall runs on into the knees
			var a := HANG - 4.905 * pow(tl - FREE, 2.0)
			var v := -9.81 * (tl - FREE)
			var s := clampf((t - tl) / 0.17, 0.0, 1.0)
			pz = a * (2 * s * s * s - 3 * s * s + 1) + v * 0.17 * (s * s * s - 2 * s * s + s) + 0.800 * (3 * s * s - 2 * s * s * s)
		p.pel = Vector3(H.trk([[FREE, 0.0], [tl + 0.17, -0.055], [tl + 0.26, -0.050], [tl + 0.68, 0.0]], t), 0, fz if t < tl else pz)
		p.pyaw = 0.0
		p.ppitch = H.trk([[FREE, 0.0], [tl, -0.10], [tl + 0.18, -0.46], [tl + 0.26, -0.44], [tl + 0.70, 0.0]], t)
		p.cpitch = H.trk([[FREE, -0.04], [tl, -0.16], [tl + 0.20, -0.80], [tl + 0.28, -0.78], [tl + 0.70, -0.02], [tl + 0.84, -0.05]], t)
		p.cyaw = H.trk([[FREE, 0.0], [tl + 0.30, 0.0], [tl + 0.70, 0.20], [6.0, 0.18], [6.45, 0.12]], t)
		p.hyaw = H.trk([[FREE, 0.45], [tl, 0.10], [tl + 0.36, 0.05], [tl + 0.60, 0.42], [5.80, 0.40], [6.10, 0.30], [6.45, -0.10]], t)
		p.hpitch = H.trk([[FREE, -0.10], [tl, -0.35], [tl + 0.20, -0.30], [tl + 0.34, 0.02], [tl + 0.60, -0.20], [5.85, -0.16], [6.40, -0.10]], t)
		var w := R.ss(FREE, tl - 0.03, t)
		var q := R.frames(p)
		var tmp := R.full({"pel": Vector3(0, 0, fz), "pB": bq(Vector3(0, 0, 0)), "cB": bq(Vector3(0, -0.04, 0))})
		limbs(tmp, 1.0, 0.0)
		for k: String in ["l", "r"]:
			var kd: Vector3 = (R.frames(r)["kd_" + k] as Vector3).normalized()
			p["k" + k] = kd
			if t < tl:
				p["f" + k + "B"] = (tmp["f" + k + "B"] as Basis).slerp(bq(Vector3(r["f" + k + "yaw"], 0, 0)), w)
				p["f" + k] = (tmp["f" + k] as Vector3).lerp((r["f" + k] as Vector3) + Z * maxf(0.0, 4.905 * (pow(tl - FREE, 2.0) - d * d)), w)
				p.erase("c" + k)
				p["k" + k] = Vector3(1, 0.10 if k == "r" else -0.10, 0).lerp(kd, w)
		var sl: Vector3 = q.shoulder_l
		var sr: Vector3 = q.shoulder_r
		var hl: Dictionary = {"p": sl + (H.trk([[FREE, Vector3(0.16, -0.15, -0.545)], [tl, Vector3(0.18, -0.30, -0.44)], [tl + 0.20, Vector3(0.30, -0.20, -0.46)], [tl + 0.60, Vector3(0.10, -0.12, -0.56)], [5.80, Vector3(0.12, -0.10, -0.56)]], t) as Vector3), "x": Vector3(0.45, 0, -1), "z": Vector3(0.25, -1, 0), "curl": 0.55}
		var hr: Dictionary = {"p": sr + (H.trk([[FREE, Vector3(0.16, 0.15, -0.545)], [tl, Vector3(0.18, 0.30, -0.44)], [tl + 0.20, Vector3(0.30, 0.20, -0.46)], [tl + 0.52, Vector3(0.12, 0.14, -0.55)]], t) as Vector3), "x": Vector3(0.45, 0, -1), "z": Vector3(0.25, 1, 0), "curl": 0.55}
		hr.curl = H.trk([[tl + 0.4, 0.55], [TAKE - 0.16, 0.10], [TAKE, 0.95]], t)
		# the rifle: taken, drawn in
		var g := rifle_at(t)
		var u: float = H.trk([[TAKE + 0.14, 0.0], [6.50, 1.0]], t)
		p.rp = (g[0] as Vector3).lerp(r.rp, u) + Vector3(0.0, 0.0, -0.012) * sin(PI * R.ss(TAKE + 0.16, TAKE + 0.5, t))
		var a: float = H.trk([[tl + 0.40, 0.0], [TAKE, 1.0]], t)
		var b: float = H.trk([[TAKE + 0.10, 0.0], [6.36, 1.0]], t)
		p.rh = hr if a <= 0.0 else ("rifle" if a >= 1.0 else [hr, "rifle", a])
		p.lh = hl if b <= 0.0 else ("rifle" if b >= 1.0 else [hl, "rifle", b])
		p.lgrip = float(r.lgrip) - 0.018 * sin(PI * R.ss(TAKE + 0.10, 6.50, t))
		p.polel = Vector3(-1.0, -0.45, -0.1).lerp(r.polel, b)
		p.poler = Vector3(-1.0, 0.45, -0.1).lerp(r.poler, a)
		if t >= 6.86:
			p = r.duplicate()
	if t > TAKE:
		H.reach(p)
	p.lit = lights(t)
	return p

# ------------------------------------------------ the machine
static func link(S: Array, T: Dictionary, a: Vector3, b: Vector3, r0: float, r1: float) -> void:
	B.rod(R.M.part(S, 0), T, a, b, r0, R.STEEL, 8, r1)

static func hub(S: Array, T: Dictionary, c: Vector3, ax: Vector3, r: float, w: float) -> void:
	var pt := R.M.part(S, 1)
	R.M.cyl(pt, T, c, ax, r, w, 10, R.STEEL)
	R.M.cyl(pt, T, c, ax, r * 0.55, w + 0.012, 8, AMBER)

## A jointed tool arm. tip = where the jaws meet, a = the way they point, open 0..1, up = which way the elbow goes.
static func tool(S: Array, T: Dictionary, base: Vector3, tip: Vector3, a: Vector3, open: float, up: Vector3, L := 1.02, k := 1.0) -> void:
	a = a.normalized()
	var w := tip - a * 0.20
	var j: Array = B.ik(base, w, L, L * 0.94, up)
	var e: Vector3 = j[0]
	w = j[1]
	var ax := (e - base).cross(w - e)
	ax = ax.normalized() if ax.length() > 0.001 else Vector3(0, 1, 0)
	link(S, T, base, e, 0.075 * k, 0.058 * k)
	link(S, T, e, w, 0.056 * k, 0.040 * k)
	B.cable(R.M.part(S, 1), T, [base + ax * 0.09 * k, base.lerp(e, 0.5) + ax * 0.085 * k - Z * 0.03, e + ax * 0.10 * k, e.lerp(w, 0.5) + ax * 0.075 * k - Z * 0.03, w + ax * 0.05 * k], 0.012, B.CB)
	hub(S, T, base, ax, 0.105 * k, 0.085 * k)
	hub(S, T, e, ax, 0.085 * k, 0.075 * k)
	hub(S, T, w, ax, 0.055 * k, 0.055 * k)
	link(S, T, w, tip - a * 0.095, 0.036, 0.046)
	var F := B.fx(T, tip, a, up)
	var g := 0.055 + 0.045 * open
	for s: float in [-1.0, 1.0]:
		B.bx(R.M.part(S, 1), F, -0.105, -0.075, minf(0.0, s * (g + 0.02)), maxf(0.0, s * (g + 0.02)), -0.028, 0.028, R.STEEL, 0.006)
		B.bx(R.M.part(S, 1), F, -0.090, 0.050, s * g - 0.012, s * g + 0.012, -0.024, 0.024, R.STEEL, 0.006)

static func side(k: String, t: float) -> Array:      # [tip, direction, jaws open] of a floor arm
	var s := -1.0 if k == "l" else 1.0
	var f := R.frames(hung())
	var t0: float = ARML if k == "l" else ARMR
	var thigh: Vector3 = (f["hip_" + k] as Vector3).lerp(f["knee_" + k], 0.62) + Vector3(0.02, s * 0.085, 0)
	var A := limbx(k, t)
	var el: Vector3 = B.ik(f["shoulder_" + k], hung()[k + "h"].p, B.UA, B.FA, hung()["pole" + k])[0]
	var grab: Vector3 = el.lerp(f["shoulder_" + k], 0.30) + Vector3(0, s * 0.060, 0)
	var pl: Vector3 = legx(t) * thigh
	var pa: Vector3 = A * grab
	var dl := Vector3(-0.15, -s, 0.10)
	var da := A.basis * Vector3(0.05, -s, 0)
	var rest := Vector3(0.75, s * 1.15, 1.55)
	var dr := Vector3(-0.3, -s, -0.6)
	var w: float = H.trk([[LEGS + 0.26, 0.0], [t0 - 0.92, 1.0]], t)      # legs -> tray
	var v: float = H.trk([[t0 + 0.24, 0.0], [t0 + 0.72, 1.0]], t)        # shoulder -> away
	var tip := pl.lerp(pa, w) + Vector3(0.05, s * 0.28, 0.10) * sin(PI * w)
	var dir: Vector3 = dl.lerp(da, w)
	var open := maxf(R.ss(LEGS + 0.16, LEGS + 0.26, t) * (1.0 - R.ss(t0 - 0.92, t0 - 0.82, t)), R.ss(t0 + 0.14, t0 + 0.24, t))
	if k == "l":
		tip = tip.lerp(rest, v) + Vector3(0, s * 0.12, 0) * sin(PI * v)
		return [tip, dir.normalized().lerp(dr, v), open]
	# the right one goes on for the rifle and holds it out
	var g := rifle_at(t)
	var b: Vector3 = -((g[2] as Vector3).cross(g[1]))
	v = H.trk([[t0 + 0.24, 0.0], [3.42, 1.0]], t)
	var out: float = H.trk([[TAKE + 0.14, 0.0], [6.40, 1.0]], t)
	var pr: Vector3 = (g[0] as Vector3) + (g[1] as Vector3) * 0.80 - b * 0.045
	tip = tip.lerp(pr, v) + Vector3(0, 0.22, 0.05) * sin(PI * v)
	dir = dir.normalized().lerp(b, v)
	tip = tip.lerp(rest + Vector3(0.1, 0.1, 0), out) + Vector3(0, 0.10, 0) * sin(PI * out)
	dir = dir.normalized().lerp(dr, out)
	open = open * (1.0 - R.ss(3.42, 3.50, t)) + R.ss(TAKE + 0.03, TAKE + 0.13, t)
	return [tip, dir, open]

static func props(S: Array, T: Dictionary, t: float) -> void:
	var pt := R.M.part(S, 0)
	# gantry: two posts behind, a beam, a boom to the front
	for s: float in [-1.0, 1.0]:
		R.block(S, T, Vector3(-0.95, s * 0.80, 1.60), Vector3(0.060, 0.060, 1.60), R.STEEL, 0.012)
		R.block(S, T, Vector3(-0.95, s * 0.80, 0.035), Vector3(0.15, 0.15, 0.035), R.CONCRETE, 0.012)
		B.rod(pt, T, Vector3(-0.95, s * 0.80, 2.75), Vector3(-0.95, s * 0.38, 3.18), 0.026, R.STEEL)
	R.block(S, T, Vector3(-0.95, 0, 3.24), Vector3(0.075, 0.95, 0.060), R.STEEL, 0.015)
	R.block(S, T, Vector3(-0.42, 0, 3.32), Vector3(0.62, 0.055, 0.045), R.STEEL, 0.012)
	# yoke: two rods and a hinged claw on each side of the spine
	var Y := sway(t)
	var up: float = H.trk([[FREE + 0.10, 0.0], [FREE + 0.70, 1.0]], t)
	var op := R.ss(FREE - 0.05, FREE + 0.03, t)
	var yc := Y * B.bp(R.frames(hung()).chest, YOKE) + Vector3(-0.10, 0, 0.42) * up
	for s: float in [-1.0, 1.0]:
		B.rod(pt, T, Vector3(-0.20 - 0.10 * up, s * 0.10, 3.28), yc + Vector3(-0.055, s * 0.10, 0.02), 0.016, R.STEEL)
	var F := B.fx(T, yc, Y.basis.x, Y.basis.z)
	B.bx(R.M.part(S, 1), F, -0.085, -0.035, -0.17, 0.17, -0.035, 0.035, R.STEEL, 0.01)
	for s: float in [-1.0, 1.0]:
		var o := Vector3(-0.055, s * (0.150 + 0.05 * op), 0)
		B.rod(R.M.part(S, 1), F, o, o + Vector3(0.10, s * 0.10 * op, 0.045 - 0.01 * op), 0.020, AMBER, 6, 0.012)
	# floor arms on their pedestals, trays and the rifle stand
	for k: String in ["l", "r"]:
		var s := -1.0 if k == "l" else 1.0
		var base := Vector3(-0.30, s * 1.72, 0.80)
		B.rod(pt, T, Vector3(base.x, base.y, 0.0), Vector3(base.x, base.y, 0.10), 0.20, R.CONCRETE, 12)
		B.rod(pt, T, Vector3(base.x, base.y, 0.10), base, 0.125, R.STEEL, 10, 0.095)
		var q := side(k, t)
		tool(S, T, base, q[0], q[1], q[2], Vector3(0.0, s * 0.55, 1.0))
		R.block(S, T, Vector3(0.86, s * 1.12, 0.640), Vector3(0.34, 0.12, 0.018), R.STEEL, 0.006)
		R.block(S, T, Vector3(0.86, s * 1.12, 0.31), Vector3(0.045, 0.045, 0.31), R.STEEL, 0.010)
		R.block(S, T, Vector3(0.86, s * 1.12, 0.02), Vector3(0.17, 0.13, 0.02), R.CONCRETE, 0.008)
	for x: float in [-0.88, -0.28]:
		B.rod(pt, T, Vector3(x, 1.24, 0.0), Vector3(x, 1.24, 0.80), 0.020, R.STEEL)
		for s: float in [-1.0, 1.0]:
			B.rod(pt, T, Vector3(x, 1.24, 0.79), Vector3(x, 1.24 + s * 0.050, 0.885), 0.011, R.STEEL)
	B.rod(pt, T, Vector3(-0.88, 1.24, 0.30), Vector3(-0.28, 1.24, 0.30), 0.016, R.STEEL)
	# ceiling arm with the head
	var top := headx(t) * B.bp(R.frames(hung()).head, Vector3(0.0, 0.0, 0.215))
	var aw: float = H.trk([[LOCK + 0.10, 0.0], [LOCK + 0.55, 1.0]], t)
	var tip := (top if t < LOCK + 0.1 else Y * top).lerp(Vector3(0.28, -0.42, 2.92), aw)
	tool(S, T, Vector3(0.12, -0.02, 3.24), tip, Vector3(0, 0, -1).lerp(Vector3(0.5, -0.5, -0.6), aw), R.ss(LOCK + 0.02, LOCK + 0.10, t), Vector3(-0.5, -1.0, 0.2), 0.50, 0.70)

static func weld(S: Array, T: Dictionary, c: Vector3, d: float, life: float, dir: Vector3, seed: int) -> void:      # hard blue-white stitch, orange spray
	if d < 0.0 or d > life + 0.5:
		return
	var pt := R.M.part(S, 8)
	if d < life and fmod(d, 0.05) < 0.034:
		R.puff(pt, c, 0.030, Color(0.92, 0.97, 1.0, 1.0))
		for i in 4:
			R.puff(pt, c, 0.17 - 0.035 * i, Color(0.62, 0.80, 1.0, 0.13))
	for i in int(life / 0.06):
		R.sparks(S, T, c, d - i * 0.06, 6, 1.9, dir, 0.42, seed + i)

static func effects(S: Array, T: Dictionary, t: float) -> void:
	var f := R.frames(hung())
	for k: String in ["l", "r"]:
		var s := -1.0 if k == "l" else 1.0
		weld(S, T, (f["hip_" + k] as Vector3) + Vector3(0.09, s * 0.06, 0.02), t - LEGS - 0.02, 0.24, Vector3(0.6, s * 0.7, 0.2), 3 + int(s))
		weld(S, T, (f["shoulder_" + k] as Vector3) + Vector3(0.06, s * 0.02, 0.09), t - (ARML if k == "l" else ARMR) - 0.02, 0.22, Vector3(0.5, s * 0.6, 0.5), 13 + int(s))
	weld(S, T, B.bp(f.chest, Vector3(0.05, 0.02, 0.47)), t - LOCK, 0.12, Vector3(0.7, 0.5, 0.2), 23)
	if t > POWER and t < POWER + 0.5 and fmod(t, 0.10) < 0.05:
		E.arcs(S, T, R.frames(pose(t)), int(t / 0.10), 3)
	for s: float in [-1.0, 1.0]:      # the yoke lets go: a hiss of air; the feet land
		var c := B.bp(f.chest, YOKE) + Vector3(-0.03, s * 0.16, 0.0)
		H.haze(S, c, t - FREE + 0.03, 0.10, Vector3(-0.10, s * 0.28, 0.05), 0.5, 0.20)
		H.haze(S, Vector3(0.09 * -s + 0.03, s * 0.175, 0.02), t - LAND, 0.24, Vector3(0, s * 0.12, 0), 0.6, 0.16)
	R.sparks(S, T, Vector3(0.12, 0.0, 0.03), t - LAND, 8, 1.4, Vector3(0.4, 0, 0.5), 0.25, 31)
