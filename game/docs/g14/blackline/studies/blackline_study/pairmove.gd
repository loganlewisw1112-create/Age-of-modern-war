extends RefCounted
## Motion for the Deadline + Sightline clips. The models in support.gd are only called, never changed.
## Heavy poses are in Blackline size (enlarged by KH when drawn); its gun "hr" and carbine "sg" are items in real metres. Spotter poses are real metres.
const R = preload("rig.gd")
const B = preload("blackline_model.gd")
const U = preload("support.gd")
const H = preload("breaker_gun.gd")
const D = preload("smg45.gd")
const K = preload("veh_kit.gd")
const V = preload("lifemove.gd")
const C = preload("clips/crouch_fire.gd")
const WK = preload("clips/walk.gd")
const O = preload("heavy_rifle.gd")
const M = R.M
const KH := U.KH
const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)

static func ss(a: float, b: float, t: float) -> float:
	return smoothstep(a, b, t)

## Sparse key poses [[t, {key: value}], ...]: every key runs on its own smooth path through the times where it is given.
static func flow(ks: Array, t: float) -> Dictionary:
	var tr := {}
	for q: Array in ks:
		for k in q[1]:
			if not tr.has(k):
				tr[k] = []
			tr[k].append([float(q[0]), q[1][k]])
	var o := {}
	for k in tr:
		o[k] = V.path(tr[k], t)
	return o

## Items one after another: [[t, item], [arrive, item, seconds of travel, arc (Vector3)?], ...]. Items are worked out for the present moment, so a hand can leave one moving thing for another.
static func seq(ks: Array, t: float) -> Dictionary:
	var o: Dictionary = (ks[0][1] as Dictionary).duplicate()
	for i in range(1, ks.size()):
		var q: Array = ks[i]
		var w := ss(float(q[0]) - float(q[2]), float(q[0]), t)
		if w <= 0.0:
			break
		o = mixi(o, q[1], w)
		if q.size() > 3:
			o.p += (q[3] as Vector3) * sin(PI * w)
	return o
static func mixi(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	if w >= 1.0:
		return b.duplicate()
	var x: Vector3 = (a.x as Vector3).normalized()
	var y: Vector3 = (b.x as Vector3).normalized()
	var A := basis(x, a.z)
	var E := basis(y, b.z)
	var q := A.slerp(E, w)
	var o := {"p": (a.p as Vector3).lerp(b.p, w), "x": q.x, "z": q.z}
	for k in ["curl", "fold"]:
		if a.has(k) or b.has(k):
			o[k] = lerpf(float(a.get(k, 0.95)), float(b.get(k, 0.95)), w)
	return o
static func basis(x: Vector3, z: Vector3) -> Basis:
	x = x.normalized()
	z = (z - x * z.dot(x)).normalized()
	return Basis(x, z.cross(x), z)
static func item(p: Vector3, x: Vector3, z := Vector3(0, 0, 1)) -> Dictionary:
	return {"p": p, "x": x, "z": z}
static func fr(i: Dictionary, T := {}) -> Dictionary:
	return B.fx(R._T() if T.is_empty() else T, i.p, i.x, i.z)
## A hand on something: place and directions in the frame of item i.
static func on(i: Dictionary, p: Vector3, x: Vector3, z: Vector3, curl := 0.95, k := 1.0) -> Dictionary:
	var F := fr(i)
	return {"p": B.bp(F, p) * k, "x": B.bd(F, x), "z": B.bd(F, z), "curl": curl}
static func at(F: Dictionary, p: Vector3, x: Vector3, z: Vector3, curl := 0.95) -> Dictionary:
	return {"p": B.bp(F, p), "x": B.bd(F, x), "z": B.bd(F, z), "curl": curl}
## An item seen from a robot with root X, and back.
static func into(X0: Transform3D, i: Dictionary, k := 1.0) -> Dictionary:
	var o := i.duplicate()
	var q := X0.affine_inverse()
	o.p = (q * (i.p as Vector3)) / k
	o.x = q.basis * (i.x as Vector3)
	o.z = q.basis * (i.z as Vector3)
	return o

# ---------------------------------------------------------------- feet
## One foot at cycle phase p (0 = heel strike): [sole, pitch], for a steady walk.
static func gait(p: float, y: float, v: float, cyc: float, duty := 0.62, toe := -0.55, heela := 0.24, lift := 0.050) -> Array:
	var x0 := v * cyc * duty * 0.5 - 0.005
	p = fposmod(p, 1.0)
	if p < duty:
		var u := p / duty
		var gx := x0 - v * cyc * p
		if u < 0.17:
			var a := heela * (1.0 - R.ss(0.0, 0.17, u))
			return [Vector3(gx - 0.11 + cos(a) * 0.11, y, sin(a) * 0.11), a]
		var b := toe * pow(clampf((u - 0.54) / 0.46, 0.0, 1.0), 1.9)
		return [Vector3(gx + 0.135 - cos(b) * 0.135, y, -sin(b) * 0.135), b]
	var s := (p - duty) / (1.0 - duty)
	var q0: Vector3 = gait(duty - 0.00001, y, v, cyc, duty, toe, heela)[0]
	var q1: Vector3 = gait(0.0, y, v, cyc, duty, toe, heela)[0]
	var dv := v * cyc * (1.0 - duty)
	var x := (2*s*s*s - 3*s*s + 1) * q0.x - (s*s*s - 2*s*s + s) * dv + (-2*s*s*s + 3*s*s) * q1.x - (s*s*s - s*s) * dv
	var z := lerpf(q0.z, q1.z, R.ss(0.0, 1.0, s)) + lift * pow(sin(PI * pow(s, 0.72)), 1.4)
	var a2 := lerpf(toe, heela, R.ss(0.10, 0.86, s)) - 0.14 * sin(PI * clampf(s / 0.30, 0.0, 1.0))
	return [Vector3(x, y - signf(y) * 0.016 * sin(PI * s), z), a2]

## Planted spells of one foot along a path. path(t) -> [ground point, yaw]; tt = touchdown times; sw = seconds in the air; a0 / a1 = {"s","y"} given first and last place.
static func plants(path: Callable, side: float, tt: Array, sw: float, a0: Dictionary, a1 := {}, half := 0.13, push := -0.55) -> Array:
	var o := []
	var q := a0.duplicate()
	q["d"] = -9.0
	for i in tt.size():
		var u: float = float(tt[i]) - sw
		q["u"] = u
		q["p"] = (q.get("p", [[float(q.d), 0.20], [float(q.d) + 0.10, 0.0]]) if float(q.d) > -5.0 else [[-9.0, float(q.get("a", 0.0))]]) + [[maxf(u - 0.22, float(q.d) + 0.12), float(q.get("a", 0.0))], [u, push]]
		o.append(q)
		q = {"d": float(tt[i]), "h": 0.07}
		if i == tt.size() - 1 and not a1.is_empty():
			q.merge(a1)
		else:
			var e: float = float(tt[i + 1]) - sw if i < tt.size() - 1 else float(tt[i]) + 0.3
			var P: Array = path.call((float(tt[i]) + e) * 0.5)
			var yw: float = P[1]
			q["s"] = (P[0] as Vector3) + Vector3(-sin(yw), cos(yw), 0) * side * half
			q["y"] = yw + side * 0.10
	q["u"] = 99.0
	if not q.has("p"):
		q["p"] = [[float(q.d), float(q.get("a0", 0.18))], [float(q.d) + 0.12, float(q.get("a", 0.0))]]
	o.append(q)
	return o
## Feet from planted spells given in the world, for a robot with root X0. k = size of the robot's own space.
static func feet(d: Dictionary, X0: Transform3D, yaw: float, l: Array, r: Array, t: float, k := 1.0) -> void:
	C.step(d, "l", l, t)
	C.step(d, "r", r, t)
	var q := X0.affine_inverse()
	for s in ["l", "r"]:
		d["f" + s] = q * (d["f" + s] as Vector3) / k
		d["f" + s + "yaw"] = float(d["f" + s + "yaw"]) - yaw
	d.erase("pins")

# ---------------------------------------------------------------- HEAVY
static func wmove(S: Array, a: int) -> void:
	U.warp(S, a, S.size(), func(q: Vector3) -> Vector3: return q * KH, func(v: Vector3) -> Vector3: return v, KH)
## Where the folded carbine hangs at the left of the waist.
static func waist(p: Dictionary) -> Dictionary:
	var F: Dictionary = R.frames(p).pelvis
	return {"p": B.bp(F, Vector3(-0.330, -0.245, 0.165)) * KH, "x": B.bd(F, Vector3(0.95, 0, -0.31)), "z": B.bd(F, Vector3(0.31, 0, 0.95)), "fold": 0.0}
## Carbine in the shoulder pointing along rd; w = how far the head has come down to its sight. Sets sg, and the neck.
static func carbine(p: Dictionary, rd: Vector3, w: float, back := 0.0) -> Dictionary:
	p = R.full(p)
	var d := rd.normalized()
	var z := (Z - d * d.z).normalized()
	var y := z.cross(d)
	var pk := B.bp(R.frames(p).chest, U.POCKET) * KH
	var o: Vector3 = pk - d * (D.PAD.x + back) - y * D.PAD.y - z * D.PAD.z
	p["sg"] = {"p": o, "x": d, "z": z, "fold": 1.0}
	if w > 0.0:
		p["hoff"] = (p.hoff as Vector3) + (o + d * D.EYE.x + z * D.EYE.z - U.heavy_eye(p)) / KH * w
	return p
static func sg_r(sg: Dictionary) -> Dictionary:      # hands on the carbine, Blackline size
	return on(sg, D.GR, Vector3(0.97, -0.05, -0.04), Vector3(0, 1, -0.10), 0.95, 1.0 / KH)
static func sg_l(sg: Dictionary) -> Dictionary:
	return on(sg, D.GL, Vector3(0.97, 0.10, 0.16), Vector3(0.08, -0.95, -0.28), 0.95, 1.0 / KH)
static func hr_r(hr: Dictionary) -> Dictionary:      # hands on the BG-60
	return on(hr, H.GR, Vector3(0.95, 0, -0.12), Vector3(0, 1, 0), 0.95, 1.0 / KH)
static func hr_l(hr: Dictionary) -> Dictionary:
	return on(hr, H.GL, Vector3(0.95, 0, -0.12), Vector3(0, -1, 0), 0.95, 1.0 / KH)
static func hr_t(hr: Dictionary) -> Dictionary:      # over the raised carry handle
	return on(hr, H.GT, Vector3(0.05, 0.93, -0.35), Vector3(0, 0.35, 0.93), 1.0, 1.0 / KH)
static func rail(p: Dictionary, u: float) -> Dictionary:      # the BG-60 as the rail holds it
	var q := U.rail_gun(p.duplicate(), u)
	return q.hr
static func loose(F: Dictionary, s: float, fwd := 0.08) -> Dictionary:      # a hand hanging free beside the hip (pelvis frame)
	return at(F, Vector3(fwd, s * 0.34, -0.06), Vector3(0.30, 0, -1), Vector3(0, s, 0), 0.45)
## An arm hanging loose from the shoulder of the heavy (s = side), swung forward by fwd.
static func hang(p: Dictionary, f: Dictionary, s: float, fwd := 0.10) -> Dictionary:
	var sh := B.bp(U.at(f.chest, Vector3(0, s * 0.062, 0.006)), Vector3(-0.005, s * 0.222, 0.300))
	var h := B.bd(f.pelvis, X) * Vector3(1, 1, 0)
	return {"p": sh + h.normalized() * fwd + B.bd(f.pelvis, Y) * s * 0.05 - Z * 0.560, "x": Vector3(0.25, 0, -1), "z": B.bd(f.pelvis, Vector3(0, s, 0)), "curl": 0.45}
## Neck shift that brings the heavy's eye to the BG-60's sight.
static func eye_on(p: Dictionary, hr: Dictionary, w := 1.0) -> void:
	p["hoff"] = (p.get("hoff", Vector3.ZERO) as Vector3) + ((B.bp(fr(hr), H.EYE) as Vector3) - U.heavy_eye(R.full(p))) / KH * w
static func thigh_l(p: Dictionary) -> Dictionary:
	var f := R.frames(p)
	var hip := B.bp(f.pelvis, Vector3(0, -0.150, 0))
	var r: Array = B.ik(hip, f.ankle_goal_l, B.TH, B.SH, f.kd_l)
	return B.fz(R._T(), r[0], hip - r[0], f.kd_l)
static func thigh_mag(p: Dictionary) -> Dictionary:      # the spare magazine as it sits on the left thigh, real metres
	var F := thigh_l(p)
	return {"p": B.bp(F, Vector3(0.112, -0.132, 0.225)) * KH, "x": B.bd(F, Z), "z": B.bd(F, X)}

static func chk(nm: String, v: float, lim: float, t: float) -> void:
	if v > lim:
		print("CHK t=%.2f %s %.2f" % [t, nm, v])

## Draws the heavy. p.gun = options of the BG-60; p.sg.fold 0 folded .. 1 open (no sg: at the waist).
## o: out 0..1 back arm unfolded, jaw 0..1 closed on the gun, spw 0..1 and spades [l, r] ground points (Blackline size), mag (spare on the thigh), t (for the checks)
static func heavy(S: Array, T: Dictionary, p0: Dictionary, o := {}) -> void:
	var p := p0.duplicate()
	var X0: Transform3D = p.get("root", Transform3D.IDENTITY)
	p.erase("root")
	p["rifle"] = false
	var first := S.size()
	var q := {"jaw": 1.0}
	U.heavy(S, T, p, q)
	var t: float = o.get("t", 0.0)
	chk("heavy left arm", q.reach_l, 0.99, t)
	chk("heavy right arm", q.reach_r, 0.99, t)
	var f := R.frames(p, T)
	for k in ["l", "r"]:
		chk("heavy leg " + k, (f["hip_" + k] as Vector3).distance_to(f["ankle_goal_" + k]) / 1.03, 0.995, t)
	# own versions of the parts that move
	var tmp := []
	if p.has("sg"):
		D.smg(tmp, B.fx(T, p.sg.p, p.sg.x, p.sg.z), {"brace": 1.0, "grip": 1.0})
	else:
		U._smg_waist(tmp, T, f.pelvis)
	S.resize(S.size() - tmp.size())
	var j := S.size() - 1
	B.rng.seed = 51
	var w := []
	jaws(w, T, f.chest, float(o.get("out", 1.0 if float(p.get("railu", 0.0)) > 0.97 else 0.0)), float(o.get("jaw", 1.0)), p.hr)
	wmove(w, 0)
	S[j] = w[0]
	w = []
	spades(w, T, f.pelvis, o.get("spades", []), float(o.get("spw", 0.0)))
	wmove(w, 0)
	S[j - 3] = w[0]
	S[j - 2] = w[1]
	if not o.get("mag", true):
		drop_part(S, first, thigh_mag(p), Vector3(-0.26, -0.06, -0.31), Vector3(0.26, 0.06, 0.03))
	B.rng.seed = 52
	if not o.get("nogun", false):
		H.rifle(S, B.fx(T, p.hr.p, p.hr.x, p.hr.z), p.get("gun", {}))
	B.rng.seed = 53
	if p.has("sg"):
		D.smg(S, B.fx(T, p.sg.p, p.sg.x, p.sg.z), {"brace": p.sg.fold, "grip": p.sg.fold})
		var pt := M.part(S, 5)
		var a := B.bp(f.pelvis, Vector3(-0.010, -0.120, 0.090)) * KH
		B.rod(pt, T, a, a + B.bd(f.pelvis, Vector3(0, -1, 0)) * 0.110, 0.022, B.PL, 8)
		B.rod(pt, T, a + B.bd(f.pelvis, Vector3(0.06, 0, -0.06)), a + B.bd(f.pelvis, Vector3(0.06, -0.110, -0.05)), 0.016, B.GN, 8)
	else:
		U._smg_waist(S, T, f.pelvis)
	if X0 != Transform3D.IDENTITY:
		R._move(S, first, S.size(), X0)

## Empties the one part whose faces all lie in a box of frame i.
static func drop_part(S: Array, a: int, i: Dictionary, lo: Vector3, hi: Vector3) -> void:
	var F := fr(i)
	for n in range(a, S.size()):
		var c := 0
		for fc in S[n].f:
			if inside(F, fc.c, lo, hi):
				c += 1
		if S[n].f.size() > 30 and c >= S[n].f.size() * 0.97:
			S[n].f = []
			S[n].dec = []
			return
	print("CHK part to remove not found")
static func inside(F: Dictionary, c: Vector3, lo: Vector3, hi: Vector3) -> bool:
	var v := c - B.bp(F, Vector3.ZERO)
	var q := Vector3(v.dot(B.bd(F, X)), v.dot(B.bd(F, Y)), v.dot(B.bd(F, Z)))
	return q.x > lo.x and q.y > lo.y and q.z > lo.z and q.x < hi.x and q.y < hi.y and q.z < hi.z
## Removes the faces inside a box of frame F from one part (a shell taken out of the rack).
static func cut_box(pt: Dictionary, F: Dictionary, lo: Vector3, hi: Vector3) -> void:
	pt.f = (pt.f as Array).filter(func(fc): return not inside(F, fc.c, lo, hi))
	pt.dec = (pt.dec as Array).filter(func(d): return not inside(F, d.w[0] if d.has("w") else d.a, lo, hi))

## The back arm with its two jaws. out 0 folded flat on the back .. 1 at the gun; shut 0 open .. 1 closed. (Approved shape; here it can move.)
static func jaws(S, T, chest, out: float, shut: float, hr: Dictionary) -> void:
	var p := U.rail_gun({"pel": Vector3(0, 0, 1.10)}, 1.0)
	var c0: Dictionary = R.frames(R.full(p)).chest
	var g: Dictionary = p.hr
	var gy: Vector3 = (g.z as Vector3).cross(g.x)
	var w: Vector3 = (g.p + g.x * H.CK.x + gy * H.CK.y + g.z * H.CK.z) / KH - B.bp(c0, Vector3.ZERO)
	var to := func(v: Vector3) -> Vector3: return B.bd(chest, Vector3(v.dot(B.bd(c0, X)), v.dot(B.bd(c0, Y)), v.dot(B.bd(c0, Z))))
	var a1: Vector3 = B.bp(chest, Vector3.ZERO) + to.call(w)
	var ax: Vector3 = to.call(g.x)
	var az: Vector3 = to.call(g.z)
	var ay: Vector3 = to.call(gy)
	if not hr.is_empty():      # near the locked gun the sprung arm goes to it
		var hy: Vector3 = (hr.z as Vector3).cross(hr.x)
		var c: Vector3 = (hr.p + hr.x * H.CK.x + hy * H.CK.y + hr.z * H.CK.z) / KH
		var n := (1.0 - ss(0.10, 0.22, c.distance_to(a1))) * shut
		a1 = a1.lerp(c, n)
		ax = ax.lerp(hr.x, n).normalized()
		az = az.lerp(hr.z, n).normalized()
		ay = az.cross(ax).normalized()
	var a0 := B.bp(chest, Vector3(-0.222, 0.0, 0.215))
	var at0 := a0.lerp(a1, out)
	var F := B.fx(T, at0, ax, az)
	var pt := M.part(S, 4)
	var root := B.bp(chest, Vector3(-0.170, 0.0, 0.225))
	if out > 0.05:
		B.rod(pt, T, root, at0 - ay * 0.020, 0.030, B.GN, 10)
	shut = lerpf(1.0, shut, ss(0.3, 0.9, out))
	B.bx(pt, F, -0.052, 0.052, -0.030, -0.006, -0.108, 0.088, B.PL, 0.008)
	for e: float in [-1.0, 1.0]:
		var h := Vector3(0, -0.014, -0.104 if e < 0.0 else 0.082)
		var a := lerpf(0.95, 0.0, shut)
		var v := Vector3(0, cos(a), e * sin(a))
		M.cyl(pt, F, h, X, 0.017, 0.054, 10, B.PH)
		for x: float in [-0.034, 0.034]:
			B.rod(pt, F, h + Vector3(x, 0, 0), h + Vector3(x, 0, 0) + v * 0.110, 0.0125, B.GN, 8)
			B.rod(pt, F, h + Vector3(x, 0, 0) + v * 0.104, h + Vector3(x, 0, 0) + v * 0.122 - Vector3(0, 0, e * 0.028), 0.0115, B.KN, 8)
	B.bar(pt, F, Vector3(0, -0.018, 0.0885), Vector3(0.016, 0, 0), Vector3(0, 0.004, 0), Z)

## The two back legs with spade tips: w 0 folded behind the hips .. 1 standing on the ground points.
static func spades(S, T, F, gp: Array, w: float) -> void:
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var pt := M.part(S, 4)
		var P := B.bp(F, Vector3(-0.150, s * 0.095, 0.075))
		var bk := B.bd(F, Vector3(-1, 0, 0))
		var up := B.bd(F, Z)
		var sd := B.bd(F, Vector3(0, s, 0))
		B.bx(pt, F, -0.176, -0.104, minf(s * 0.050, s * 0.130), maxf(s * 0.050, s * 0.130), 0.030, 0.120, B.PL, 0.010)
		var e := P + bk * 0.045 + sd * 0.030 + up * 0.300
		var g := P + bk * 0.115 + sd * 0.040 - up * 0.080
		var fw := -bk
		if gp.size() == 2 and w > 0.0:
			var g1: Vector3 = gp[i]
			var r := B.ik(P, g1 + Vector3(0, 0, 0.055), 0.36, 0.60, (bk * 0.5 + sd * 0.5 + up).normalized())
			var a := ss(0.0, 0.75, w)
			var b := ss(0.15, 1.0, w)
			var u0 := e - P
			var u1: Vector3 = r[0] - P
			var e2 := P + u0.normalized().slerp(u1.normalized(), a) * lerpf(u0.length(), u1.length(), a)
			var v0 := g - e
			var v1: Vector3 = g1 - (r[0] as Vector3)
			g = e2 + v0.normalized().slerp(v1.normalized(), b) * lerpf(v0.length(), v1.length(), b)
			if w >= 1.0:
				g = g1
			else:
				g.z = maxf(g.z, 0.01)
			e = e2
			fw = fw.lerp(Vector3(-bk.x, -bk.y, 0).normalized(), w).normalized()
		var dn := (g - e).normalized()
		B.joint(pt, B.fz(T, P, up, fw), Vector3.ZERO, 0.034, 0.030)
		B.rod(pt, T, P, e, 0.024, B.GN, 8)
		B.rod(pt, T, P.lerp(e, 0.18), P.lerp(e, 0.82), 0.032, B.PL, 8)
		B.joint(pt, B.fz(T, e, up, fw), Vector3.ZERO, 0.028, 0.026)
		var tip := g - dn * 0.075
		B.rod(pt, T, e, e.lerp(tip, 0.55), 0.023, B.GN, 8)
		B.rod(pt, T, e.lerp(tip, 0.5), tip, 0.014, B.ST, 8)
		B.rod(pt, T, P.lerp(e, 0.45) + bk * 0.036, e.lerp(tip, 0.22) + bk * 0.030, 0.009, B.ST, 6)
		var u := dn.cross(fw).normalized()
		var v := u.cross(dn).normalized()
		B.plate(pt, T, [tip - u * 0.055, tip + u * 0.055, tip + u * 0.050 + dn * 0.075, tip + dn * 0.125, tip - u * 0.050 + dn * 0.075], v, 0.014, 0.008, B.KN)
		M.cyl(pt, T, tip, dn, 0.034, 0.012, 10, B.PH)

# ---------------------------------------------------------------- SPOTTER
## o: lens, radar, ryaw, plate (folded on its back), bipod, lids [4 x 0..1], full [4 x bool], gone [[side, index], ...] shells taken from the racks, t
static func spotter(S: Array, T: Dictionary, p0: Dictionary, o := {}) -> void:
	var p := R.full(p0)
	var X0: Transform3D = p.get("root", Transform3D.IDENTITY)
	p.erase("root")
	var first := S.size()
	var plate: bool = o.get("plate", true)
	U.spotter(S, T, p, {"lens": o.get("lens", 0.0), "radar": o.get("radar", 0.0), "ryaw": o.get("ryaw", 0.0), "plate": plate, "bipod": o.get("bipod", 0.0)})
	var f := R.frames(p, T)
	var t: float = o.get("t", 0.0)
	for k in ["l", "r"]:
		chk("spotter arm " + k, (f["shoulder_" + k] as Vector3).distance_to(R.grip(p, p[k + "h"], k).p) / 0.61, 0.99, t)
		chk("spotter leg " + k, (f["hip_" + k] as Vector3).distance_to(f["ankle_goal_" + k]) / 1.03, 0.995, t)
	var L := S.size() - (2 if plate else 1)
	if o.has("lids"):
		var w := []
		launcher(w, U.launch_frame(f.chest), o.lids, o.get("full", [true, true, true, true]))
		S[L] = w[0]
	for q: Array in o.get("gone", []):
		cut_box(S[L - 2], fr(rack(f.chest, q[0], q[1])), Vector3(-0.004, -0.0375, -0.0375), Vector3(0.43, 0.0375, 0.0375))
	R._move(S, first, S.size(), X0)

## Shell i (0..4) in the rack on side e, as an item: x from its base to its tip.
static func rack(F: Dictionary, e: float, i: int) -> Dictionary:
	var c := Vector3(-0.072 - i * 0.073, e * 0.150, -0.085) if i < 3 else Vector3(-0.1085 - (i - 3) * 0.073, e * 0.2135, -0.085)
	return {"p": B.bp(F, c), "x": B.bd(F, Z), "z": B.bd(F, X)}
static func tube(i: int) -> Vector3:
	return Vector3(0.035 * (1 if i < 2 else -1), 0.034 * (1 if i % 2 == 0 else -1), 0)
static func launcher(S, L, lids: Array, full: Array) -> void:
	var pt := M.part(S, 7)
	B.bx(pt, L, -0.074, 0.074, -0.070, 0.070, -0.02, 0.030, B.GN, 0.010)
	for i in 4:
		var c := tube(i)
		M.cyl(pt, L, c + Vector3(0, 0, 0.075), Z, 0.0335, 0.060, 16, B.PL)
		M.cyl(pt, L, c + Vector3(0, 0, 0.128), Z, 0.0355, 0.008, 16, B.PH)
		var w: float = lids[i]
		var s := 1.0 if c.y > 0.0 else -1.0
		if w > 0.001:
			B.disc(pt, L, c + Vector3(0, 0, 0.1365), Z, 0.0275, Color8(5, 5, 6) if not full[i] else Color8(40, 42, 47), 16)
			if full[i]:
				B.disc(pt, L, c + Vector3(0, 0, 0.1370), Z, 0.0100, B.RED, 10)
			var a := w * 1.69      # the lid turns on its outer edge
			var h := c + Vector3(0, s * 0.033, 0.139)
			var u := Vector3(0, -s * cos(a), sin(a))
			var n := Vector3(0, s * sin(a), cos(a))
			M.cyl(pt, L, h + u * 0.031, n, 0.0300, 0.004, 16, B.PH)
			B.disc(pt, L, h + u * 0.031 + n * 0.0045, n, 0.0060, B.RED, 10)
		else:
			B.disc(pt, L, c + Vector3(0, 0, 0.1365), Z, 0.0275, Color8(62, 65, 72), 16)
			B.disc(pt, L, c + Vector3(0, 0, 0.1372), Z, 0.0060, B.RED, 10)
	for e: float in [-1.0, 1.0]:
		B.bx(pt, L, -0.068, 0.068, e * 0.0685 - 0.004, e * 0.0685 + 0.004, 0.060, 0.082, B.FR, 0.002)
	B.bar(pt, L, Vector3(0.0745, 0, 0.004), Vector3(0, 0.030, 0), Vector3(0, 0, 0.004), X)

## Both hands free: the PR-20S hangs from the chest, muzzle down (from the approved loading picture).
static func slung(f: Dictionary) -> Dictionary:      # f = frames(pose); returns the rifle as an item
	var c: Dictionary = f.chest
	return {"p": B.bp(c, Vector3(0.175, 0.105, 0.020)), "x": B.bd(c, Vector3(0.02, -0.30, -0.95)), "z": B.bd(c, Vector3(1, 0, 0.1))}
static func put_rifle(p: Dictionary, i: Dictionary) -> void:
	p["rp"] = i.p
	p["rd"] = i.x
	p["ru"] = i.z
static func rifle_item(p: Dictionary) -> Dictionary:
	return {"p": p.rp, "x": p.rd, "z": p.ru}

# ---------------------------------------------------------------- GUARD PLATE, folding
const CS := Vector3(-0.118, -0.29, 0.31)      # middle of the folded slab in the plate's own frame
## w 0 = one slab .. 1 = open and standing; ext = rifle rest run up. F: on the ground under its middle, x toward the enemy.
static func plate(S, F, w: float, ext := 0.0) -> void:
	if w >= 1.0:
		U.shield(S, F, false, ext)
		return
	var pt := M.part(S, 5)
	var lean := func(y: float, z: float) -> Vector3: return Vector3(-0.10 * z - absf(y) * 0.30, y, z)
	var turn := (1.0 - ss(0.05, 0.55, w)) * 2.555
	var rise := (1.0 - ss(0.45, 0.85, w)) * -0.565
	var legs := ss(0.55, 1.0, w)
	var ax := Vector3(-0.10, 0, 1).normalized()
	for s: float in [-1.0, 1.0]:
		var bs := Basis(ax, turn) if s > 0.0 else Basis()
		var gap := (1.0 if s > 0.0 else 0.0) * (1.0 - ss(0.05, 0.4, w)) * 0.055
		var n := Vector3(1, s * 0.30, 0.10).normalized()
		for up in 2:
			var q: Array = [[[0.040, 0.03], [0.50, 0.10], [0.55, 0.34], [0.55, 0.60], [0.040, 0.60]], [[0.040, 0.62], [0.55, 0.62], [0.55, 0.90], [0.44, 1.16], [0.145, 1.16], [0.085, 1.075], [0.040, 1.075]]][up]
			var off := (Vector3(-0.1, 0, 1) * rise + n * -0.030 * (1.0 - ss(0.80, 0.90, w))) if up == 1 else Vector3.ZERO
			var mv := func(v: Vector3) -> Vector3: return bs * (v + off) - (Vector3(1, -0.3, 0).normalized() * gap)
			var nn := bs * n
			var ps: Array = q.map(func(v): return mv.call(lean.call(s * v[0], v[1])))
			var ord := ps
			var t := B.plate(pt, F, ord, nn, 0.022, 0.016, B.PL)
			B.wearp(pt, F, t, nn, 0.45)
			var u := B.plate(pt, F, ord, -nn, 0.012, 0.010, B.FR)
			B.seam(pt, F, [u[0], u[2]], -nn)
			var c: Vector3 = ps.reduce(func(a, b): return a + b) / float(ps.size())
			var t2 := B.plate(pt, F, ps.map(func(v: Vector3): return c + (v - c) * 0.70), nn, 0.036, 0.012, B.PH)
			B.wearp(pt, F, t2, nn, 0.4)
		if legs > 0.0:
			var a: Vector3 = lean.call(s * 0.24, 0.78) - n * 0.012
			var g := a.lerp(Vector3(-0.46, s * 0.50, 0.0), 1.0)
			var g0 := a + Vector3(-0.02, 0, -0.60)
			g = g0.lerp(g, legs)
			B.rod(pt, F, a, a.lerp(g, 0.55), 0.015, B.GN, 8)
			B.rod(pt, F, a.lerp(g, 0.5), g, 0.0095, B.ST, 8)
			M.cyl(pt, F, g + Vector3(0, 0, 0.008), Z, 0.036, 0.008, 10, B.PH)
	B.rod(pt, F, lean.call(0.0, 0.0), lean.call(0.0, lerpf(0.60, 1.05, ss(0.45, 0.85, w))), 0.026, B.GN, 10)
	if w > 0.45:
		var G := U.at(F, Vector3(0, 0, ext - 0.45 * (1.0 - ss(0.45, 0.85, w))))
		B.rod(pt, F, Vector3(-0.112, 0, 0.45), B.bp(U.at(B.fx(R._T(), Vector3.ZERO, X, Z), Vector3(0, 0, 0)), Vector3(-0.112, 0, 1.055 + ext - 0.45 * (1.0 - ss(0.45, 0.85, w)))), 0.027, B.ST, 10)
		B.bx(pt, G, -0.180, -0.045, -0.140, 0.140, 1.044, 1.078, B.GN, 0.008)
		B.bx(pt, G, -0.170, -0.055, -0.100, 0.100, 1.076, 1.100, B.CB, 0.006)
		for s: float in [-1.0, 1.0]:
			B.bx(pt, G, -0.165, -0.060, minf(s * 0.112, s * 0.138), maxf(s * 0.112, s * 0.138), 1.075, 1.165, B.CB, 0.006)
## Place of the plate's frame so that the slab lies where the folded plate sits on the spotter's back (spotter's own space).
static func plate_back(chest: Dictionary) -> Dictionary:
	return slab(B.bp(chest, Vector3(-0.350, 0, 0.055)), B.bd(chest, Vector3(-1, 0, 0)), B.bd(chest, Z))
## Plate frame for a slab with its middle at c, its face looking along n, its top along up.
static func slab(c: Vector3, n: Vector3, up: Vector3) -> Dictionary:
	var b := basis(n, up)
	var x := b * Vector3(cos(0.2915), sin(0.2915), 0)
	var q := basis(x, b.z)
	return {"p": c - q * CS, "x": q.x, "z": q.z}

# ---------------------------------------------------------------- the shared places of the braced pair (real metres)
const SPADE := [Vector3(-0.60, -0.46, 0), Vector3(-0.56, 0.52, 0)]
const KNEEL := Vector3(0.30, -1.30, 0)      # where the spotter kneels
## The approved braced kneel, as keys for flow().
static func k_brace() -> Dictionary:
	return {"pel": Vector3(-0.06, 0, 0.565), "pyaw": 0.16, "ppitch": -0.10, "proll": 0.0, "cyaw": 0.30, "cpitch": -0.42, "croll": 0.0, "hyaw": 0.02, "hpitch": -0.16, "hroll": 0.12, "hoff": Vector3(0.045, 0.060, -0.050),
		"kr": Vector3(0.75, 0.04, -0.75), "kl": Vector3(1.0, -0.16, 0.15), "polel": Vector3(0.1, -0.45, -1.0), "poler": Vector3(-0.3, 0.8, -0.8)}
const BL := {"s": Vector3(0.36, -0.19, 0), "y": -0.10}
const BR := {"s": Vector3(-0.66, 0.24, 0), "y": 0.12}
static func k_cqb(low := 0.0) -> Dictionary:
	return {"pel": Vector3(-0.045, 0, 1.005).lerp(Vector3(-0.030, 0, 1.030), low), "ppitch": lerpf(-0.17, -0.13, low), "pyaw": 0.12, "proll": 0.0, "cyaw": 0.20, "cpitch": lerpf(-0.28, -0.20, low), "croll": 0.0, "hyaw": 0.0, "hpitch": -0.03, "hroll": lerpf(0.10, 0.0, low), "hoff": Vector3.ZERO,
		"kr": Vector3(1.0, 0.20, 0.0), "kl": Vector3(1.0, -0.06, 0.0), "polel": Vector3(0.10, -0.38, -1.0), "poler": Vector3(-0.30, 0.34, -1.0)}
const CL := {"s": Vector3(0.215, -0.185, 0), "y": -0.06}
const CR := {"s": Vector3(-0.205, 0.205, 0), "y": 0.24}
const LOW := Vector3(0.82, -0.04, -0.57)
static var _bg := {}
static func brace_gun() -> Dictionary:      # the BG-60 as it lies on the plate, aimed straight ahead
	if _bg.is_empty():
		var p := R.full(k_brace())
		p.merge({"fl": BL.s, "fr": Vector3(-0.66, 0.24, 0.19), "flyaw": -0.10, "fryaw": 0.12, "frpitch": -1.16}, true)
		_bg = U.heavy_sight(p, X).hr
	return _bg.duplicate()
static func plate_at() -> Array:      # [item, ext] of the standing plate
	var g := brace_gun()
	return [item(Vector3((g.p as Vector3).x + H.REST.x - U.REST_X, (g.p as Vector3).y, 0), X), (g.p as Vector3).z + H.REST.z - U.REST_Z]
## The gun turned on its rest: yaw, pitch, pushed back by k metres.
static func rest_gun(yaw := 0.0, pitch := 0.0, back := 0.0) -> Dictionary:
	var g := brace_gun()
	var c: Vector3 = (g.p as Vector3) + H.REST
	var b := Basis(Z, yaw) * Basis(Y, -pitch)
	return {"p": c - b * (H.REST + Vector3(back, 0, 0)), "x": b.x, "z": b.z}

## Sole point for a planted toe so that the foot of a kneeling leg ends exactly at "to" with yaw y and pitch a.
static func toe(to: Vector3, y: float, a := -1.16, L := 0.19) -> Vector3:
	return to - Vector3(cos(y), sin(y), 0) * L + R.fwd(y, a) * L
static func h_toe() -> Vector3:
	return toe(Vector3(-0.66, 0.24, 0.19), 0.12)
static func s_toe() -> Vector3:
	return toe(KNEEL + Vector3(-0.66, 0.17, 0.19), 0.10)
## Kneeling spotter, as keys for flow(). The hand on the lens is made by lens_hand().
static func k_kneel() -> Dictionary:
	return {"pel": Vector3(-0.04, 0, 0.560), "pyaw": 0.10, "ppitch": -0.05, "proll": 0.0, "cyaw": 0.08, "cpitch": -0.10, "croll": 0.0, "hyaw": 0.0, "hpitch": -0.03, "hroll": 0.0, "hoff": Vector3.ZERO,
		"kr": Vector3(0.75, 0.02, -0.75), "kl": Vector3(1.0, -0.14, 0.15), "polel": Vector3(0.1, -0.35, -1.0), "poler": Vector3(-0.5, 0.8, -0.7)}
const KRIFLE := {"p": Vector3(0.02, 0.27, 0.90), "x": Vector3(0.88, -0.42, -0.22), "z": Vector3(0.2, 0.0, 1.0)}
const SL := {"s": Vector3(0.60, -1.44, 0), "y": -0.10}      # its feet in the world when it kneels at KNEEL
const SR := {"s": Vector3(-0.36, -1.13, 0), "y": 0.10}
static func k_stand() -> Dictionary:
	return {"pel": Vector3(0, 0, 1.085), "pyaw": 0.0, "ppitch": -0.04, "proll": 0.0, "cyaw": 0.12, "cpitch": -0.10, "croll": 0.0, "hyaw": -0.10, "hpitch": -0.10, "hroll": 0.0, "hoff": Vector3.ZERO,
		"kr": Vector3(1.0, 0.15, 0.0), "kl": Vector3(1.0, -0.10, 0.0), "polel": Vector3(-0.35, -1, -0.5), "poler": Vector3(-0.6, 0.9, -0.5)}
static func lens_hand(f: Dictionary) -> Dictionary:
	return at(f.head, Vector3(0.150, -0.135, -0.040), Vector3(0.45, 0.55, 0.62), Vector3(-0.2, -0.85, 0.3), 0.45)
static func rl(p: Dictionary) -> Dictionary:      # hands on the PR-20S
	return R.grip(p, "rifle", "l")
static func rr(p: Dictionary) -> Dictionary:
	return R.grip(p, "rifle", "r")
## The rifle of R.ready(), carried along by the chest of pose p.
static func ready_rifle(p: Dictionary) -> Dictionary:
	var q := p.duplicate()
	WK.carry(q, R.ready())
	return {"p": q.rp, "x": q.rd, "z": q.ru}

# ---------------------------------------------------------------- the 60 mm shot, d seconds after it. m = [muzzle, bore, right, port]
static func shot(S: Array, T: Dictionary, d: float, m: Array, seed := 0) -> void:
	if d < 0.0 or d > 2.2:
		return
	var pt := M.part(S, 8)
	var p: Vector3 = m[0]
	var x: Vector3 = m[1]
	var y: Vector3 = m[2]
	if d < 0.075:      # the shell: gone at once
		var a := 0.3 + 70.0 * d
		R.streak(pt, T, p + x * a, p + x * (a + 1.9), 0.020)
	if d < 0.05:      # the suppressor swallows the flash, only a dull glow in the brake
		for e: float in [-1.0, 1.0]:
			R.puff(pt, p - x * 0.11 + y * e * 0.09, 0.10, Color(1.0, 0.42, 0.16, 0.50))
		R.puff(pt, p + x * 0.06, 0.09, Color(1.0, 0.62, 0.36, 0.45))
	if d < 0.75:      # gas thrown out sideways by the brake, and a little ahead
		var g := d / 0.75
		var s := 1.0 - pow(1.0 - g, 3.0)
		for e: float in [-1.0, 1.0]:
			for j in 6:
				var q := p - x * (0.10 - 0.02 * j) + y * e * (0.12 + (0.18 + 0.16 * j) * s) - x * (0.10 * j * s) + Z * (0.03 * (j % 3) + 0.22 * g)
				R.puff(pt, q, 0.05 + (0.09 + 0.016 * j) * sqrt(s), Color(0.74, 0.76, 0.78, 0.20 * (1.0 - g)))
		for j in 4:
			R.puff(pt, p + x * (0.08 + (0.20 + 0.14 * j) * s) + Z * 0.12 * g, 0.05 + 0.10 * sqrt(s), Color(0.76, 0.78, 0.80, 0.17 * (1.0 - g)))
	var c := Vector3(p.x - 0.15, p.y, 0.0)      # ring of dust that runs out over the ground
	if d > 0.02 and d < 1.7:
		var g := (d - 0.02) / 1.68
		var r := 0.25 + 1.25 * (1.0 - pow(1.0 - g, 2.6))
		for i in 54:
			var h := fposmod(sin((i + seed * 31) * 12.9898) * 43758.5453, 1.0)
			var h2 := fposmod(sin((i + seed * 17) * 78.233) * 24634.6345, 1.0)
			var a := TAU * (i * 0.381966 + 0.1 * h)
			var rr := r * lerpf(0.55, 1.10, sqrt(h2))
			var q := c + Vector3(cos(a), sin(a), 0) * rr + Z * (0.03 + (0.06 + 0.26 * h) * sqrt(g))
			R.puff(pt, q, 0.06 + (0.08 + 0.24 * h) * sqrt(g), Color(0.60, 0.58, 0.50, (0.07 + 0.12 * h2) * pow(1.0 - g, 1.25)))
	# the steel case leaves through the right-hand window
	var e := d - 0.10
	if e > 0.0:
		var h := fposmod(seed * 0.37 + 0.2, 1.0)
		var b := R.bounce(m[3], y * (1.0 + 0.3 * h) - x * (0.5 + 0.3 * h) + Z * 1.5, e, 0.036, 0.38, 0.26, h * 5.0, 11.0)
		casing(S, T, b[0], b[1])
		if e < 0.5:
			R.puff(pt, (b[0] as Vector3) + Z * 0.04, 0.05 + 0.08 * e, Color(0.78, 0.80, 0.82, 0.22 * (1.0 - e / 0.5)))
static func casing(S: Array, T: Dictionary, c: Vector3, ax: Vector3) -> void:
	var pt := M.part(S, 4)
	M.cyl(pt, T, c, ax, 0.034, 0.125, 12, O.DS)
	M.cyl(pt, T, c - ax.normalized() * 0.125, ax, 0.036, 0.007, 12, B.PH)
	B.disc(pt, T, c + ax.normalized() * 0.126, ax, 0.029, Color8(8, 8, 10), 12)
## Cases that lie still after their fall.
static func cases(S: Array, T: Dictionary, t: float, ts: Array, muz: Callable) -> void:
	for i in ts.size():
		var d := t - float(ts[i])
		if d > 2.2:
			var m: Array = muz.call(float(ts[i]) - 0.001)
			var h := fposmod(i * 0.37 + 0.2, 1.0)
			var b := R.bounce(m[3], (m[2] as Vector3) * (1.0 + 0.3 * h) - (m[1] as Vector3) * (0.5 + 0.3 * h) + Z * 1.5, d - 0.10, 0.036, 0.38, 0.26, h * 5.0, 11.0)
			casing(S, T, b[0], b[1])

# ---------------------------------------------------------------- things in the hands
static func well(hr: Dictionary) -> Dictionary:      # the magazine as it sits in the BG-60
	var F := fr(hr)
	return {"p": B.bp(F, Vector3(0.858, 0, -0.158)), "x": hr.x, "z": hr.z}
static func magazine(S: Array, T: Dictionary, i: Dictionary, rounds: int) -> void:
	B.rng.seed = 71
	H.magazine(S, fr(i, T), rounds)
static func under(m: Dictionary, e: float, x := 0.0) -> Dictionary:      # palm under the base plate of a magazine, coming from its side e
	return on(m, Vector3(x, e * 0.105, -0.318), Vector3(0, -e, 0.10), Vector3(0, 0.10 * e, -1), 0.45)
