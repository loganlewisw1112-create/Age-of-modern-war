extends RefCounted
## The support pair: DEADLINE (heavy, 2.5 m, HR-25) and SIGHTLINE (spotter, 2.1 m, PR-20S). Both start from the approved Blackline parts, read-only.
## heavy(S, T, p, o)   p = a rig pose in Blackline size; everything is then enlarged by KH round the ground point. The rifle is given in real metres:
##                     p.hr = {"p","x","z"} (butt, bore, up); hands go to it by themselves. o: spades [l, r] ground points (Blackline size) or [], recoil, rounds, bipod
## spotter(S, T, p, o) p = a rig pose; o: lens 0 folded .. 1 over the eye, plate (shield still on the back), wand 0..1
const R = preload("rig.gd")
const B = preload("blackline_model.gd")
const O = preload("heavy_rifle.gd")
const H = preload("breaker_gun.gd")
const D = preload("smg45.gd")
const M = R.M
const KH := 1.225
const HEAD := 0.90       # the heavy's head is not enlarged as much: the body looks bigger

# ---------------------------------------------------------------- reshaping finished parts
static func warp(S: Array, a: int, b: int, fp: Callable, fn: Callable, rs := 1.0) -> void:
	for i in range(a, b):
		var pt: Dictionary = S[i]
		if pt.n > 0:
			pt.sum = fp.call(pt.sum / float(pt.n)) * float(pt.n)
		for fc in pt.f:
			var w: PackedVector3Array = fc.w
			for j in w.size():
				w[j] = fp.call(w[j])
			fc.w = w
			fc.n = fn.call(fc.n)
			fc.c = fp.call(fc.c)
		for d in pt.dec:
			for k in ["a", "b"]:
				if d.has(k):
					d[k] = fp.call(d[k])
			if d.has("w"):
				var w: PackedVector3Array = d.w
				for j in w.size():
					w[j] = fp.call(w[j])
				d.w = w
			if d.has("r"):
				d.r *= rs
			if d.n != Vector3.ZERO:
				d.n = fn.call(d.n)

## Frame at a local point of F with the same axes. (M.sub frames are nested; B.bd is only right for plain ones.)
static func at(F: Dictionary, q: Vector3) -> Dictionary:
	return B.fx(F.par, B.bp(F, q), B.bd(F, Vector3(1, 0, 0)), B.bd(F, Vector3(0, 0, 1)))

## Stretch along the axes of frame F about its local point c.
static func stretch(S: Array, a: int, b: int, F: Dictionary, sc: Vector3, c := Vector3.ZERO) -> void:
	var o := B.bp(F, c)
	var x := B.bd(F, Vector3(1, 0, 0))
	var y := B.bd(F, Vector3(0, 1, 0))
	var z := B.bd(F, Vector3(0, 0, 1))
	warp(S, a, b, func(q: Vector3) -> Vector3: return o + x * x.dot(q - o) * sc.x + y * y.dot(q - o) * sc.y + z * z.dot(q - o) * sc.z,
		func(n: Vector3) -> Vector3: return (x * x.dot(n) / sc.x + y * y.dot(n) / sc.y + z * z.dot(n) / sc.z).normalized())

## Thicken round a chain of bones: every point moves away from its nearest bone.
static func fatten(S: Array, a: int, b: int, bones: Array, k: float) -> void:
	warp(S, a, b, func(q: Vector3) -> Vector3:
		var best := Vector3.ZERO
		var bd := 1e9
		for i in bones.size() - 1:
			var c := Geometry3D.get_closest_point_to_segment(q, bones[i], bones[i + 1])
			if c.distance_to(q) < bd:
				bd = c.distance_to(q)
				best = c
		return best + (q - best) * k, func(n: Vector3) -> Vector3: return n)

static func hand_at(F: Dictionary, w: Vector3, s: float) -> Dictionary:
	return {"p": B.bp(F, w), "x": B.bd(F, Vector3(0.95, 0, -0.12)), "z": B.bd(F, Vector3(0, s, 0)), "curl": 0.95}

# ---------------------------------------------------------------- DEADLINE
static func heavy_eye(p0: Dictionary) -> Vector3:       # real metres
	return B.bp(R.frames(p0).head, Vector3(0.112, -0.032, 0.041) * HEAD) * KH

## Lay the rifle in front of the eye.
static func heavy_sight(p: Dictionary, rd: Vector3, back := 0.0) -> Dictionary:
	var d := rd.normalized()
	var z := (Vector3(0, 0, 1) - d * d.z).normalized()
	p["hr"] = {"p": heavy_eye(R.full(p)) - d * (H.EYE.x + back) - z * H.EYE.z, "x": d, "z": z}
	return p

## Waist rail: a quarter ring from the right hip to the middle of the back. Pelvis frame, Blackline size.
const RX := 0.262
const RY := 0.262
const RZ := 0.118
const TH0 := 1.42
const TH1 := 3.05
static func rail_at(F, th: float) -> Array:      # [point, outward, along the rail toward the front]
	var n := B.bd(F, Vector3(cos(th) / RX, sin(th) / RY, 0).normalized())
	return [B.bp(F, Vector3(RX * cos(th), RY * sin(th), RZ)), n, n.cross(B.bd(F, Vector3(0, 0, 1))).normalized()]

## Gun held by the rail: u = 0 at the right hip, level, ready to fire from the hands .. 1 = locked upright on the back. Its left side always faces the body.
static func rail_gun(p: Dictionary, u: float) -> Dictionary:
	var F: Dictionary = R.frames(R.full(p)).pelvis
	var q := rail_at(F, lerpf(TH0, TH1, smoothstep(0.15, 0.95, u)))
	var ph := lerpf(float(p.get("hipdown", -0.13)), 1.98, smoothstep(0.0, 0.85, u))
	var up := B.bd(F, Vector3(0, 0, 1))
	var y: Vector3 = q[1]
	var x: Vector3 = q[2] * cos(ph) + up * sin(ph)
	if u < 0.5:      # muzzle turned a little inward at the hip
		var w := lerpf(float(p.get("hipin", 0.20)), 0.0, u * 2.0)
		x = (x * cos(w) - y * sin(w)).normalized()
		y = (y - x * y.dot(x)).normalized()
	var z := x.cross(y).normalized()
	var m: Vector3 = (q[0] + q[1] * 0.034) * KH
	p["hr"] = {"p": m - x * H.MT.x - y * H.MT.y - z * H.MT.z, "x": x, "z": z}
	p["railu"] = u
	return p

static func _rail(S, T, F, u: float) -> void:
	var pt := M.part(S, 4)
	var N := 14
	var a := []
	for i in N + 1:
		a.append(rail_at(F, lerpf(TH0 - 0.16, TH1 + 0.14, float(i) / N)))
	var up := B.bd(F, Vector3(0, 0, 1))
	for i in N:
		for z: float in [-0.016, 0.016]:
			B.rod(pt, T, a[i][0] + up * z, a[i + 1][0] + up * z, 0.0095, O.DS, 8)
		B.rod(pt, T, a[i][0] - a[i][1] * 0.012, a[i + 1][0] - a[i + 1][1] * 0.012, 0.0150, B.GN, 6)
	for i in [1, 5, 9, 13]:      # brackets to the belt
		var c: Vector3 = a[i][0] - a[i][1] * 0.016
		B.rod(pt, T, c, c - a[i][1] * 0.100 - up * 0.012, 0.017, B.PL, 8)
	# carriage with its turning lock
	var q := rail_at(F, lerpf(TH0, TH1, smoothstep(0.15, 0.95, u)))
	var C := B.fx(T, q[0], q[2], up)
	B.bx(pt, C, -0.046, 0.046, -0.016 if (q[2] as Vector3).cross(up).dot(q[1]) < 0.0 else -0.016, 0.016, -0.034, 0.034, B.PH, 0.006)
	M.cyl(pt, T, q[0] + q[1] * 0.012, q[1], 0.038, 0.014, 14, B.PL)
	M.cyl(pt, T, q[0] + q[1] * 0.028, q[1], 0.027, 0.006, 14, B.KN)

## Two jaws high on the back that close on the gun's cradle. Their place is worked out once from the upright pose.
static func _jaws(S, T, chest, out: float, shut: float, held := {}) -> void:      # out 0 = folded flat on the back plate
	var p := rail_gun({"pel": Vector3(0, 0, 1.10)}, 1.0)
	var c0: Dictionary = R.frames(R.full(p)).chest
	var g: Dictionary = p.hr
	var gy: Vector3 = (g.z as Vector3).cross(g.x)
	var w: Vector3 = (g.p + g.x * H.CK.x + gy * H.CK.y + g.z * H.CK.z) / KH - B.bp(c0, Vector3.ZERO)
	var to := func(v: Vector3) -> Vector3:      # upright-pose direction -> this chest
		return B.bd(chest, Vector3(v.dot(B.bd(c0, Vector3(1, 0, 0))), v.dot(B.bd(c0, Vector3(0, 1, 0))), v.dot(B.bd(c0, Vector3(0, 0, 1)))))
	var at0: Vector3 = B.bp(chest, Vector3.ZERO) + to.call(w)
	var gx: Vector3 = to.call(g.x)
	if not held.is_empty():      # gun locked in: the sprung arm follows it when the body leans
		g = held
		gy = (g.z as Vector3).cross(g.x)
		to = func(v: Vector3) -> Vector3: return v
		gx = g.x
		at0 = (g.p + g.x * H.CK.x + gy * H.CK.y + g.z * H.CK.z) / KH
	if out < 0.5:
		at0 = B.bp(chest, Vector3(-0.222, 0.0, 0.215))
		shut = 1.0
	var gz: Vector3 = to.call(g.z)
	var o: Vector3 = to.call(gy)
	var F := B.fx(T, at0, gx, gz)
	var pt := M.part(S, 4)
	var root := B.bp(chest, Vector3(-0.170, 0.0, 0.225))
	if out > 0.5:
		B.rod(pt, T, root, at0 - o * 0.020, 0.030, B.GN, 10)
	B.bx(pt, F, -0.052, 0.052, -0.030, -0.006, -0.108, 0.088, B.PL, 0.008)
	for e: float in [-1.0, 1.0]:
		var z0 := -0.104 if e < 0.0 else 0.082
		var h := Vector3(0, -0.014, z0)
		var a := lerpf(0.95, 0.0, shut)
		var v := Vector3(0, cos(a), e * sin(a))
		B.joint(pt, F, h, 0.017, 0.054) if false else M.cyl(pt, F, h, Vector3(1, 0, 0), 0.017, 0.054, 10, B.PH)
		for x: float in [-0.034, 0.034]:
			B.rod(pt, F, h + Vector3(x, 0, 0), h + Vector3(x, 0, 0) + v * 0.110, 0.0125, B.GN, 8)
			B.rod(pt, F, h + Vector3(x, 0, 0) + v * 0.104, h + Vector3(x, 0, 0) + v * 0.122 - Vector3(0, 0, e * 0.028), 0.0115, B.KN, 8)
	B.bar(pt, F, Vector3(0, -0.018, 0.0885), Vector3(0.016, 0, 0), Vector3(0, 0.004, 0), Vector3(0, 0, 1))

## Carbine held the close-quarters way: brace seated on the padded block at the inner right shoulder, both hands on it, elbows down.
## aim: the head comes to the sight (the neck shift is printed). Otherwise the brace stays seated and the muzzle just drops.
const POCKET := Vector3(0.168, 0.080, 0.312)      # chest frame, Blackline size
static func smg_sight(p: Dictionary, rd: Vector3, aim := true) -> Dictionary:
	p = R.full(p)
	var d := rd.normalized()
	var z := (Vector3(0, 0, 1) - d * d.z).normalized()
	var y := z.cross(d)
	var pk := B.bp(R.frames(p).chest, POCKET) * KH
	var o: Vector3 = pk - d * D.PAD.x - y * D.PAD.y - z * D.PAD.z
	p["sg"] = {"p": o, "x": d, "z": z}
	if aim:
		var add: Vector3 = (o + d * D.EYE.x + z * D.EYE.z - heavy_eye(p)) / KH
		p["hoff"] = (p.hoff as Vector3) + add
		print("INFO neck shift ", p.hoff)
	var F := B.fx(R._T(), o / KH, d, z)
	p["rh"] = {"p": B.bp(F, D.GR / KH), "x": B.bd(F, Vector3(0.97, -0.05, -0.04)), "z": B.bd(F, Vector3(0, 1, -0.10)), "curl": 0.95}
	p["lh"] = {"p": B.bp(F, D.GL / KH), "x": B.bd(F, Vector3(0.97, 0.10, 0.16)), "z": B.bd(F, Vector3(0.08, -0.95, -0.28)), "curl": 0.95}
	return p

static func heavy(S: Array, T: Dictionary, p0: Dictionary, o := {}) -> void:
	var p := R.full(p0)
	B.rng.seed = 43
	B.lit = float(p.lit)
	var first := S.size()
	var f := R.frames(p, T)
	var hr: Dictionary = p.hr
	var n := S.size()
	# hips and waist
	B.pelvis(S, f.pelvis)
	stretch(S, n, S.size(), f.pelvis, Vector3(1.10, 1.22, 1.05))
	n = S.size()
	B.abdomen(S, T, f.pelvis, f.chest)
	stretch(S, n, S.size(), f.chest, Vector3(1.20, 1.28, 1.0))
	_belt(S, f.pelvis)
	# chest
	n = S.size()
	B.chest(S, f.chest)
	stretch(S, n, S.size(), f.chest, Vector3(1.20, 1.26, 1.0))
	_chest(S, f.chest)
	n = S.size()
	B.head(S, T, f.chest, f.head)
	stretch(S, n, S.size(), f.head, Vector3.ONE * HEAD)
	_brow(S, f.head)
	# legs, set wider
	for s: float in [-1.0, 1.0]:
		var k := "l" if s < 0.0 else "r"
		var ft := R._foot(p, k)
		var hip := B.bp(f.pelvis, Vector3(0, s * 0.150, 0))
		n = S.size()
		var fr := B.leg(S, T, hip, f["ankle_goal_" + k], ft[1], ft[2], f["kd_" + k], s)
		var an := B.bp(fr[1], Vector3.ZERO)
		var kn := B.bp(fr[0], Vector3.ZERO)
		stretch(S, n, n + 1, fr[0], Vector3(1.22, 1.24, 1.0))                # thigh
		stretch(S, n + 1, n + 2, fr[1], Vector3(1.30, 1.34, 1.0))            # shin
		stretch(S, n + 2, n + 3, B.fz(T, kn, hip - an, f["kd_" + k]), Vector3(1.18, 1.22, 1.12))
		stretch(S, n + 3, n + 4, B.fz(T, an, ft[2], ft[1]), Vector3(1.10, 1.34, 1.0))
		fatten(S, n + 4, S.size(), [hip, kn, an], 1.22)
		o["knee_" + k] = kn.z * KH
		_leg(S, fr[0], fr[1], s)
		if s > 0.0:
			pass
		else:
			_mags(S, fr[0])
	# the rifle and the hands on it (rifle in real metres, hands in Blackline size)
	var Fr := B.fx(T, hr.p, hr.x, hr.z)
	var Fu := B.fx(T, (hr.p as Vector3) / KH, hr.x, hr.z)
	for s: float in [1.0, -1.0]:
		var k := "l" if s < 0.0 else "r"
		var h: Dictionary = p[k + "h"] if p[k + "h"] is Dictionary else (hand_at(Fu, (H.GR if s > 0.0 else H.GL) / KH, s) if s > 0.0 or not p.has("railu") else {"p": B.bp(Fu, H.GT / KH), "x": B.bd(Fu, Vector3(0.05, 0.93, -0.35)), "z": B.bd(Fu, Vector3(0, 0.35, 0.93)), "curl": 1.0})
		var Fc := at(f.chest, Vector3(0, s * 0.062, 0.006))
		n = S.size()
		var r := B.arm(S, T, Fc, h.p, p["pole" + k], s, s < 0.0)
		var sh := B.bp(Fc, Vector3(-0.005, s * 0.222, 0.300))
		var el := B.bp(r[0], Vector3.ZERO)
		o["reach_" + k] = sh.distance_to(h.p) / (B.UA + B.FA)
		o["elbow_" + k] = (el.z - sh.z) * KH
		fatten(S, n, S.size(), [sh, el, r[2]], 1.24)
		_forearm(S, r[1], s)
		B.hand(S, B.fx(T, r[2], h.x, h.z), s, float(h.get("curl", 0.95)))
	_pauldrons(S, f.chest)
	_spades(S, T, f.pelvis, o.get("spades", []))
	_rail(S, T, f.pelvis, float(p.get("railu", 0.0)))
	_jaws(S, T, f.chest, 1.0 if float(p.get("railu", 0.0)) > 0.6 else 0.0, float(o.get("jaw", 1.0 if float(p.get("railu", 0.0)) > 0.97 else 0.0)), p.hr if float(p.get("railu", 0.0)) > 0.97 and not o.has("jaw") else {})
	warp(S, first, S.size(), func(q: Vector3) -> Vector3: return q * KH, func(v: Vector3) -> Vector3: return v, KH)
	if p.get("rifle", true):
		var on_rail := p.has("railu")
		o["handle"] = clampf(1.0 - 4.0 * float(p.get("railu", 0.0)), 0.0, 1.0) if on_rail else 0.0
		o["side"] = 0.0 if on_rail else 1.0
		if on_rail:      # the barrel is locked back for carrying: 20 cm shorter
			o["recoil"] = 0.20 * smoothstep(0.0, 0.3, float(p.railu))
		H.rifle(S, Fr, o)
	if p.has("sg"):
		D.smg(S, B.fx(T, p.sg.p, p.sg.x, p.sg.z), {"brace": 1.0, "grip": 1.0})
	else:
		_smg_waist(S, T, f.pelvis)
	if p.has("root"):
		R._move(S, first, S.size(), p.root)

static func _belt(S, F) -> void:
	var pt := M.part(S, 3)
	B.lz(pt, F, [[0.060, 0, 0, 0.100, 0.138, 0.030], [0.104, 0, 0, 0.100, 0.138, 0.030]], B.FR)
	for s: float in [-1.0, 1.0]:      # front hip guards
		var n := Vector3(1, s * 0.35, 0.10)
		var t := B.plate(pt, F, [Vector3(0.088, s * 0.052, -0.070), Vector3(0.078, s * 0.118, -0.050), Vector3(0.070, s * 0.146, 0.060), Vector3(0.094, s * 0.046, 0.072)], n, 0.026, 0.014, B.PH)
		B.wearp(pt, F, t, n.normalized(), 0.45)

static func _chest(S, F) -> void:
	var pt := M.part(S, 4)
	# gorget: a raised armour collar the head sits in
	for s: float in [-1.0, 1.0]:
		var m := Vector3(0.10, s, 0.45)
		var t := B.plate(pt, F, [Vector3(-0.100, s * 0.112, 0.345), Vector3(0.070, s * 0.112, 0.335), Vector3(0.050, s * 0.100, 0.378), Vector3(-0.090, s * 0.100, 0.398)], m, 0.030, 0.012, B.PH)
		B.wearp(pt, F, t, m.normalized(), 0.5)
		# thick outer breast armour, stepped over the approved chest
		var n := Vector3(1, s * 0.30, 0.05)
		var u := B.plate(pt, F, [Vector3(0.150, s * 0.070, 0.105), Vector3(0.120, s * 0.158, 0.120), Vector3(0.104, s * 0.196, 0.205), Vector3(0.122, s * 0.182, 0.262), Vector3(0.156, s * 0.112, 0.176)], n, 0.022, 0.012, B.PH)
		B.wearp(pt, F, u, n.normalized(), 0.45)
		B.bolt(pt, F, u[1].lerp(u[4], 0.25), n.normalized(), 0.007)
	# back frame that carries the split rifle: spine plate with two clamps
	B.bx(pt, F, -0.186, -0.132, -0.066, 0.066, 0.02, 0.34, B.PL, 0.012)
	for i in 5:
		B.seam(pt, F, [Vector3(-0.187, -0.044, 0.125 + i * 0.022), Vector3(-0.187, 0.044, 0.125 + i * 0.022)], Vector3(-1, 0, 0), Color8(70, 73, 80))

static func _brow(S, F) -> void:      # heavier brim and cheek armour, the eye stays free
	var pt := M.part(S, 5)
	var n := Vector3(1, 0, 0.35)
	var t := B.plate(pt, F, [Vector3(0.122, -0.086, 0.130), Vector3(0.122, 0.086, 0.130), Vector3(0.104, 0.080, 0.176), Vector3(0.104, -0.080, 0.176)], n, 0.016, 0.010, B.PH)
	B.wearp(pt, F, t, n.normalized(), 0.6)
	for s: float in [-1.0, 1.0]:
		var m := Vector3(0.1, s, -0.05)
		var u := B.plate(pt, F, [Vector3(-0.040, s * 0.058, -0.010), Vector3(0.052, s * 0.050, -0.006), Vector3(0.066, s * 0.066, 0.066), Vector3(-0.050, s * 0.078, 0.066)], m, 0.016, 0.010, B.PL)
		B.wearp(pt, F, u, m.normalized(), 0.4)

static func _leg(S, Ft, Fs, s: float) -> void:
	var pt := M.part(S, 3)
	var n := Vector3(1, 0, -0.05)
	var t := B.plate(pt, Ft, [Vector3(0.106, -0.046, 0.150), Vector3(0.106, 0.046, 0.150), Vector3(0.116, 0.066, 0.300), Vector3(0.106, 0.044, 0.405), Vector3(0.106, -0.044, 0.405), Vector3(0.116, -0.066, 0.300)], n, 0.020, 0.012, B.PH)
	B.wearp(pt, Ft, t, n, 0.5)
	B.seam(pt, Ft, [t[0].lerp(t[5], 0.5), t[1].lerp(t[2], 0.5)], n)
	var m := Vector3(1, 0, 0.05)
	t = B.plate(pt, Fs, [Vector3(0.088, -0.040, 0.105), Vector3(0.088, 0.040, 0.105), Vector3(0.096, 0.062, 0.330), Vector3(0.090, 0.040, 0.425), Vector3(0.090, -0.040, 0.425), Vector3(0.096, -0.062, 0.330)], m, 0.020, 0.012, B.PH)
	B.wearp(pt, Fs, t, m, 0.5)
	B.seam(pt, Fs, [t[0].lerp(t[5], 0.62), t[1].lerp(t[2], 0.62)], m)
	B.rod(pt, Fs, Vector3(-0.092, 0, 0.06), Vector3(-0.112, 0, 0.36), 0.015, B.ST, 8)      # heavy calf ram
	B.rod(pt, Fs, Vector3(-0.100, 0, 0.18), Vector3(-0.112, 0, 0.38), 0.023, B.PL, 8)

static func _forearm(S, F, s: float) -> void:
	var pt := M.part(S, 5)
	for e: float in [-1.0, 1.0]:
		var n := Vector3(0, e, 0)
		var t := B.plate(pt, F, [Vector3(-0.036, e * 0.060, 0.070), Vector3(0.034, e * 0.060, 0.060), Vector3(0.050, e * 0.070, 0.205), Vector3(0.0, e * 0.070, 0.262), Vector3(-0.048, e * 0.070, 0.215)], n, 0.012, 0.010, B.PH)
		B.wearp(pt, F, t, n, 0.45)

static func _pauldrons(S, F) -> void:
	var pt := M.part(S, 6)
	# right: big stepped recoil shoulder, and the padded block the butt sits against
	var Fr := at(F, Vector3(-0.008, 0.300, 0.345))
	B.lz(pt, Fr, [[-0.115, 0.0, 0.052, 0.070, 0.022, 0.012], [-0.030, 0.0, 0.050, 0.100, 0.044, 0.022], [0.048, 0.0, 0.022, 0.100, 0.070, 0.028], [0.086, 0.0, -0.006, 0.070, 0.060, 0.024]], B.PH)
	var n := Vector3(0, 1, 0.12).normalized()
	var t := B.plate(pt, Fr, [Vector3(-0.066, 0.086, -0.085), Vector3(0.066, 0.086, -0.085), Vector3(0.082, 0.094, -0.005), Vector3(0.050, 0.092, 0.036), Vector3(-0.050, 0.092, 0.036), Vector3(-0.082, 0.094, -0.005)], n, 0.018, 0.012, B.PL)
	B.wearp(pt, Fr, t, n, 0.6)
	B.seam(pt, Fr, [t[5], t[2]], n)
	for i in 3:
		B.bar(pt, Fr, Vector3(-0.022 + i * 0.022, 0.1125, -0.052), Vector3(0.0065, 0, 0), Vector3(0, 0, 0.009), n)
	B.wear(pt, Fr, Vector3(-0.10, 0.090, 0.046), Vector3(0.10, 0.090, 0.046), n, 0.5)
	B.bx(pt, F, 0.128, 0.166, 0.046, 0.200, 0.222, 0.362, B.CB, 0.010)
	for z: float in [0.235, 0.300]:
		B.rod(pt, F, Vector3(0.090, 0.168, z), Vector3(0.130, 0.168, z), 0.013, B.ST, 8)
	# left: a narrow crest above the owner's team plate, which stays in plain view
	var Fl := at(F, Vector3(-0.008, -0.290, 0.372))
	B.lz(pt, Fl, [[0.002, 0.0, -0.016, 0.078, 0.056, 0.022], [0.036, 0.0, 0.0, 0.082, 0.062, 0.024], [0.062, 0.0, 0.014, 0.058, 0.048, 0.020]], B.PH)
	B.wear(pt, Fl, Vector3(-0.07, -0.062, 0.030), Vector3(0.07, -0.062, 0.030), Vector3(0, -1, 0), 0.6)

## Folded submachine gun on a clip at the left side of the waist, muzzle forward and a little down (drawn after the body is enlarged: real metres).
static func _smg_waist(S, T, F) -> void:
	var c := B.bp(F, Vector3(-0.330, -0.245, 0.165)) * KH
	D.smg(S, B.fx(T, c, B.bd(F, Vector3(0.95, 0.0, -0.31)), B.bd(F, Vector3(0.31, 0.0, 0.95))), {})
	var pt := M.part(S, 5)
	var a := B.bp(F, Vector3(-0.010, -0.120, 0.090)) * KH
	B.rod(pt, T, a, a + B.bd(F, Vector3(0, -1, 0)) * 0.110, 0.022, B.PL, 8)
	B.rod(pt, T, a + B.bd(F, Vector3(0.06, 0, -0.06)), a + B.bd(F, Vector3(0.06, -0.110, -0.05)), 0.016, B.GN, 8)

static func _mags(S, F) -> void:      # one spare three-round magazine along the left thigh, real size
	var n: int = S.size()
	var Fm := B.fx(F.par, B.bp(F, Vector3(0.112, -0.132, 0.225)), B.bd(F, Vector3(0, 0, 1)), B.bd(F, Vector3(1, 0, 0)))
	H.magazine(S, Fm)
	stretch(S, n, S.size(), Fm, Vector3.ONE / KH)
	var pt := M.part(S, 4)
	for z: float in [0.095, 0.350]:
		B.bx(pt, F, -0.140, 0.125, -0.186, -0.080, z - 0.012, z + 0.012, B.FR, 0.005)

## Two folding legs with spade tips at the back of the hips.
static func _spades(S, T, F, at: Array) -> void:
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var pt := M.part(S, 4)
		var P := B.bp(F, Vector3(-0.150, s * 0.095, 0.075))
		var bk := B.bd(F, Vector3(-1, 0, 0))
		var up := B.bd(F, Vector3(0, 0, 1))
		var sd := B.bd(F, Vector3(0, s, 0))
		B.bx(pt, F, -0.176, -0.104, minf(s * 0.050, s * 0.130), maxf(s * 0.050, s * 0.130), 0.030, 0.120, B.PL, 0.010)
		var e := P + bk * 0.045 + sd * 0.030 + up * 0.300
		var g := P + bk * 0.115 + sd * 0.040 - up * 0.080
		var dn := (g - e).normalized()
		var fw := -bk
		if at.size() == 2:
			g = at[i]
			var r := B.ik(P, g + Vector3(0, 0, 0.055), 0.36, 0.60, (bk * 0.5 + sd * 0.5 + up).normalized())
			e = r[0]
			dn = (g - e).normalized()
			fw = Vector3(-bk.x, -bk.y, 0).normalized()
		B.joint(pt, B.fz(T, P, up, fw), Vector3.ZERO, 0.034, 0.030)
		B.rod(pt, T, P, e, 0.024, B.GN, 8)
		B.rod(pt, T, P.lerp(e, 0.18), P.lerp(e, 0.82), 0.032, B.PL, 8)
		B.joint(pt, B.fz(T, e, up, fw), Vector3.ZERO, 0.028, 0.026)
		var tip := g - dn * 0.075
		B.rod(pt, T, e, e.lerp(tip, 0.55), 0.023, B.GN, 8)
		B.rod(pt, T, e.lerp(tip, 0.5), tip, 0.014, B.ST, 8)
		B.rod(pt, T, P.lerp(e, 0.45) + bk * 0.036, e.lerp(tip, 0.22) + bk * 0.030, 0.009, B.ST, 6)      # folding ram
		# spade: broad blade with a point, and a stop plate that keeps it from sinking
		var u := dn.cross(fw).normalized()
		var v := u.cross(dn).normalized()
		B.plate(pt, T, [tip - u * 0.055, tip + u * 0.055, tip + u * 0.050 + dn * 0.075, tip + dn * 0.125, tip - u * 0.050 + dn * 0.075], v, 0.014, 0.008, B.KN)
		M.cyl(pt, T, tip, dn, 0.034, 0.012, 10, B.PH)

# ---------------------------------------------------------------- SIGHTLINE
static func spotter(S: Array, T: Dictionary, p0: Dictionary, o := {}) -> void:
	var p := R.full(p0)
	var X: Transform3D = p.get("root", Transform3D.IDENTITY)
	p.erase("root")
	var gun: bool = p.rifle
	p["rifle"] = false
	p["sheathed"] = true
	p["holstered"] = false
	var first := S.size()
	R.build(S, T, p)
	var f := R.frames(p, T)
	if gun:
		support_rifle(S, f.rifle, float(o.get("bipod", 0.0)))
	_lens(S, f.head, float(o.get("lens", 0.0)))
	_pack(S, f.chest, o)
	R._move(S, first, S.size(), X)

## PR-20S: the PR-20 with a longer heavy barrel, a folding bipod and twin 60-round drums either side of the well.
static func support_rifle(S, F, bip := 0.0) -> void:
	var n: int = S.size()
	B.rifle(S, F, [false, false])
	var o := B.bp(F, Vector3.ZERO)
	var x := B.bd(F, Vector3(1, 0, 0))
	var far := 0.17
	for fc in S[n].f:      # suppressor and muzzle move forward
		if x.dot((fc.c as Vector3) - o) > 0.784:
			var w: PackedVector3Array = fc.w
			for j in w.size():
				w[j] += x * far
			fc.w = w
			fc.c += x * far
	for d in S[n].dec:
		var c: Vector3 = d.a if d.has("a") else d.w[0]
		if x.dot(c - o) > 0.784:
			for k in ["a", "b"]:
				if d.has(k):
					d[k] += x * far
			if d.has("w"):
				var w: PackedVector3Array = d.w
				for j in w.size():
					w[j] += x * far
				d.w = w
	var pt := M.part(S, 6)
	var X := Vector3(1, 0, 0)
	B.rod(pt, F, Vector3(0.770, 0, -0.004), Vector3(0.985, 0, -0.004), 0.0165, O.DS, 12)
	for i in 4:
		M.cyl(pt, F, Vector3(0.820 + i * 0.030, 0, -0.004), X, 0.0205, 0.005, 12, B.PL)
	# drums
	B.bx(pt, F, 0.415, 0.515, -0.026, 0.026, -0.150, -0.076, B.GN, 0.006)
	for e: float in [-1.0, 1.0]:
		var c := Vector3(0.465, e * 0.066, -0.142)
		M.cyl(pt, F, c, X, 0.058, 0.044, 16, B.PL)
		for k: float in [-1.0, 1.0]:
			M.cyl(pt, F, c + X * k * 0.047, X * k, 0.050, 0.005, 16, B.FR)
			B.disc(pt, F, c + X * k * 0.0535, X * k, 0.030, Color8(26, 27, 31), 14)
			B.disc(pt, F, c + X * k * 0.0545, X * k, 0.014, Color8(62, 65, 72), 12)
		for i in 3:
			var a := -0.5 + i * 0.5
			var nn := Vector3(0, e * cos(a), sin(a))
			B.bar(pt, F, c + nn * 0.0580, Vector3(0.022, 0, 0), Vector3(0, -e * sin(a), cos(a)) * 0.0045, nn)
	# bipod
	for e: float in [-1.0, 1.0]:
		var h := Vector3(0.740, e * 0.022, -0.066)
		var dd := Vector3(1, e * 0.02, -0.02).normalized().slerp(Vector3(0.12, e * 0.45, -0.88).normalized(), bip)
		B.joint(pt, F, h, 0.013, 0.008)
		B.rod(pt, F, h, h + dd * 0.15, 0.0085, B.GN, 8)
		B.rod(pt, F, h + dd * 0.14, h + dd * 0.235, 0.0060, B.ST, 8)
		M.cyl(pt, F, h + dd * 0.240, dd, 0.011, 0.007, 8, B.PH)

## Second eye on an arm at the right side of the head: 0 stands up beside the housing, 1 swings down in front of the red eye.
static func _lens(S, F, w: float) -> void:
	var pt := M.part(S, 6)
	var P := Vector3(0.030, 0.126, 0.140)
	B.joint(pt, F, P, 0.024, 0.016)
	var c := Vector3(0.090, 0.152, 0.052).lerp(Vector3(0.222, -0.032, 0.040), w)
	var x := Vector3(1, 0, 0)
	var el := Vector3(0.020, 0.152, 0.085).lerp(Vector3(0.185, 0.120, 0.062), w)
	B.rod(pt, F, P + Vector3(0, 0.012, 0), el, 0.0105, B.GN, 8)
	B.joint(pt, F, el, 0.015, 0.012)
	B.rod(pt, F, el, c - x * 0.020, 0.0095, B.GN, 8)
	M.cyl(pt, F, c - x * 0.034, x, 0.026, 0.026, 14, B.GN)
	M.cyl(pt, F, c + x * 0.010, x, 0.031, 0.022, 14, B.PL, {}, 0.0, 0.041)
	M.cyl(pt, F, c + x * 0.040, x, 0.043, 0.010, 16, B.PH)
	B.disc(pt, F, c + x * 0.0510, x, 0.037, Color8(18, 6, 7), 16)
	B.disc(pt, F, c + x * 0.0520, x, 0.032, Color8(150, 26, 20), 16)
	B.disc(pt, F, c + x * 0.0530, x, 0.017, B.RED, 14)
	B.disc(pt, F, c + x * 0.0540, x, 0.008, B.HOT, 10)

## Backpack: ten 60 mm shells in side racks (five a side), spare magazines on the back, a radar that rises on a mast, and a four-tube launcher for Wisp drones.
## o: radar 0 folded flat .. 1 up, ryaw, lids 0..4 tubes open (empty), plate folded on the back
static func _pack(S, F, o: Dictionary) -> void:
	var X := Vector3(1, 0, 0)
	var Z := Vector3(0, 0, 1)
	var pt := M.part(S, 5)
	B.bx(pt, F, -0.232, -0.112, -0.112, 0.112, -0.080, 0.330, B.PL, 0.018)
	B.bx(pt, F, -0.222, -0.118, -0.120, 0.120, 0.235, 0.300, B.PH, 0.012)
	for e: float in [-1.0, 1.0]:      # shoulder straps, frame tubes
		B.rod(pt, F, Vector3(-0.105, e * 0.088, -0.05), Vector3(-0.105, e * 0.088, 0.335), 0.011, B.ST, 8)
		if o.get("straps", true):
			B.cable(pt, F, [Vector3(-0.115, e * 0.105, 0.320), Vector3(-0.040, e * 0.122, 0.372), Vector3(0.050, e * 0.112, 0.352), Vector3(0.108, e * 0.098, 0.285)], 0.0125)
		var n := Vector3(0, e, 0)
		# shell rack: three against the pack, two nested outside
		for i in 5:
			var c := Vector3(-0.072 - i * 0.073, e * 0.150, -0.085) if i < 3 else Vector3(-0.1085 - (i - 3) * 0.073, e * 0.2135, -0.085)
			H.shell(pt, B.fx(F.par, B.bp(F, c), B.bd(F, Z), B.bd(F, X)))
		for z: float in [-0.078, 0.085]:
			B.plate(pt, F, [Vector3(-0.026, e * 0.112, z), Vector3(-0.026, e * 0.190, z), Vector3(-0.078, e * 0.256, z), Vector3(-0.212, e * 0.256, z), Vector3(-0.262, e * 0.190, z), Vector3(-0.262, e * 0.112, z)], Z, 0.018, 0.004, B.GN)
		B.bar(pt, F, Vector3(-0.145, e * 0.257, 0.093), Vector3(0.026, 0, 0), Vector3(0, 0, 0.004), n)
	# spare magazines on the back face: one twin drum for the PR-20S, four sticks for the heavy's .45
	for e: float in [-1.0, 1.0]:
		var c := Vector3(-0.266, e * 0.056, -0.012)
		M.cyl(pt, F, c, X, 0.053, 0.034, 16, B.PL)
		M.cyl(pt, F, c - X * 0.036, -X, 0.044, 0.005, 16, B.PH)
		B.disc(pt, F, c - X * 0.0415, -X, 0.026, Color8(26, 27, 31), 14)
		B.disc(pt, F, c - X * 0.0425, -X, 0.012, Color8(80, 84, 92), 12)
		B.bar(pt, F, c - X * 0.0425 + Vector3(0, 0, -0.036), Vector3(0, 0.012, 0), Vector3(0, 0, 0.0035), -X)
	B.bx(pt, F, -0.300, -0.230, -0.012, 0.012, -0.050, 0.045, B.FR, 0.004)
	for i in 4:
		var y := -0.069 + i * 0.046
		B.bx(pt, F, -0.280, -0.232, y - 0.0165, y + 0.0165, 0.050, 0.262, B.PL, 0.005)
		B.bx(pt, F, -0.284, -0.230, y - 0.0205, y + 0.0205, 0.256, 0.276, B.PH, 0.004)
		B.bar(pt, F, Vector3(-0.2845, y, 0.266), Vector3(0, 0.008, 0), Vector3(0, 0, 0.0035), -X)
	B.bx(pt, F, -0.288, -0.230, -0.100, 0.100, 0.120, 0.142, B.FR, 0.004)
	_radar(S, F, o)
	_launcher(S, F, int(o.get("lids", 0)))
	if o.get("plate", true):
		for e: float in [-1.0, 1.0]:
			B.rod(pt, F, Vector3(-0.225, e * 0.095, 0.292), Vector3(-0.325, e * 0.095, 0.292), 0.012, B.ST, 8)
		shield(S, F, true)

## Radar: flat panel of small cells on a telescoping mast at the left of the pack. Folded it lies on the pack's lid.
static func _radar(S, F, o: Dictionary) -> void:
	var w := float(o.get("radar", 0.0))
	var pt := M.part(S, 7)
	var a := Vector3(-0.172, -0.062, 0.325)
	M.cyl(pt, F, a + Vector3(0, 0, 0.012), Vector3(0, 0, 1), 0.030, 0.014, 14, B.PH)
	var tp := a + Vector3(0, 0, 0.030 + 0.44 * w)
	if w > 0.02:
		B.rod(pt, F, a, a + Vector3(0, 0, 0.03 + 0.24 * w), 0.0145, B.GN, 10)
		B.rod(pt, F, a + Vector3(0, 0, 0.03 + 0.20 * w), tp, 0.0095, B.ST, 10)
		M.cyl(pt, F, a + Vector3(0, 0, 0.03 + 0.24 * w), Vector3(0, 0, 1), 0.0185, 0.010, 12, B.PH)
	var yaw := float(o.get("ryaw", 0.0)) * w
	var tilt := lerpf(-PI / 2, 0.10, w)      # panel looks up when folded, ahead when raised
	var fx := Vector3(cos(yaw) * cos(tilt), sin(yaw) * cos(tilt), -sin(tilt))
	var up := Vector3(cos(yaw) * sin(tilt), sin(yaw) * sin(tilt), cos(tilt))
	var P := B.fx(F.par, B.bp(F, tp + (up * 0.075 + Vector3(0, 0, 0.012)) * w + Vector3(0.0, 0.012, 0.0) * (1.0 - w)), B.bd(F, fx), B.bd(F, up))
	B.bx(pt, P, -0.016, 0.012, -0.112, 0.112, -0.070, 0.070, B.PL, 0.008)
	B.bx(pt, P, -0.030, -0.014, -0.050, 0.050, -0.040, 0.040, B.GN, 0.006)
	for i in 8:
		for j in 5:
			M.dpoly(pt, P, [Vector3(0.0130, -0.100 + i * 0.0255, -0.058 + j * 0.0240), Vector3(0.0130, -0.080 + i * 0.0255, -0.058 + j * 0.0240), Vector3(0.0130, -0.080 + i * 0.0255, -0.040 + j * 0.0240), Vector3(0.0130, -0.100 + i * 0.0255, -0.040 + j * 0.0240)], Color8(74, 79, 88) if (i + j) % 2 == 0 else Color8(58, 62, 70), X_)
	B.bar(pt, P, Vector3(0.0132, 0, -0.064), Vector3(0, 0.040, 0), Vector3(0, 0, 0.003), X_)
	if w > 0.5:      # wind cups on top
		var t2 := B.bp(P, Vector3(0, 0.085, 0.070))
		var u := B.bd(F, Vector3(0, 0, 1))
		B.rod(pt, F.par, t2, t2 + u * 0.075, 0.0045, B.ST, 6)
		for i in 3:
			var g := TAU * i / 3.0 + 0.5
			var q := t2 + u * 0.075 + Vector3(cos(g), sin(g), 0) * 0.028
			B.rod(pt, F.par, t2 + u * 0.075, q, 0.0034, B.ST, 5)
			M.cyl(pt, F.par, q, Vector3(-sin(g), cos(g), 0), 0.0105, 0.007, 8, B.PH)
const X_ := Vector3(1, 0, 0)

## Launcher: four short tubes in a block at the right of the pack's lid, tipped back a little. Each holds one folded Wisp.
static func launch_frame(F) -> Dictionary:
	var up := Vector3(-0.22, 0.06, 1).normalized()
	return B.fx(F.par, B.bp(F, Vector3(-0.168, 0.066, 0.322)), B.bd(F, X_), B.bd(F, up))

static func _launcher(S, F, lids: int) -> void:
	var L := launch_frame(F)
	var pt := M.part(S, 7)
	B.bx(pt, L, -0.074, 0.074, -0.070, 0.070, -0.02, 0.030, B.GN, 0.010)
	for i in 4:
		var c := Vector3(0.035 * (1 if i < 2 else -1), 0.034 * (1 if i % 2 == 0 else -1), 0)
		M.cyl(pt, L, c + Vector3(0, 0, 0.075), Vector3(0, 0, 1), 0.0335, 0.060, 16, B.PL)
		M.cyl(pt, L, c + Vector3(0, 0, 0.128), Vector3(0, 0, 1), 0.0355, 0.008, 16, B.PH)
		if i < lids:      # open: dark tube, lid hinged back
			B.disc(pt, L, c + Vector3(0, 0, 0.1365), Vector3(0, 0, 1), 0.0275, Color8(5, 5, 6), 16)
			var s := 1.0 if c.y > 0.0 else -1.0
			M.cyl(pt, L, c + Vector3(0, s * 0.040, 0.166), Vector3(0, s, 0.12).normalized(), 0.0300, 0.004, 16, B.PH)
		else:
			B.disc(pt, L, c + Vector3(0, 0, 0.1365), Vector3(0, 0, 1), 0.0275, Color8(62, 65, 72), 16)
			B.disc(pt, L, c + Vector3(0, 0, 0.1372), Vector3(0, 0, 1), 0.0060, B.RED, 10)
	for e: float in [-1.0, 1.0]:
		B.bx(pt, L, -0.068, 0.068, e * 0.0685 - 0.004, e * 0.0685 + 0.004, 0.060, 0.082, B.FR, 0.002)
	B.bar(pt, L, Vector3(0.0745, 0, 0.004), Vector3(0, 0.030, 0), Vector3(0, 0, 0.004), X_)

## Wisp: palm-sized four-rotor scout.
static func wisp(S, F, k := 1.0) -> void:
	var pt := M.part(S, 7)
	B.bx(pt, F, -0.034 * k, 0.040 * k, -0.018 * k, 0.018 * k, -0.012 * k, 0.012 * k, B.PH, 0.005 * k)
	B.disc(pt, F, Vector3(0.0412 * k, 0, 0), Vector3(1, 0, 0), 0.008 * k, B.RED, 10)
	for i in 4:
		var a := PI / 4.0 + PI / 2.0 * i
		var c := Vector3(cos(a), sin(a), 0.05) * 0.066 * k
		B.rod(pt, F, Vector3.ZERO, c, 0.005 * k, B.GN, 6)
		M.cyl(pt, F, c, Vector3(0, 0, 1), 0.031 * k, 0.005 * k, 14, B.FR)
		B.disc(pt, F, c + Vector3(0, 0, 0.0062 * k), Vector3(0, 0, 1), 0.026 * k, Color8(96, 100, 108), 14)

## Guard plate. Folded: a slab on the back. Planted: frame on the ground under its middle, x toward the enemy; 1.10 m wide, 1.20 m tall, with a padded notch for the rifle.
const PLATE_H := 1.20
static func shield(S, F, folded := false, ext := 0.0) -> void:      # ext = how far the rifle rest is run up on its steel post
	var pt := M.part(S, 5)
	if folded:
		for i in 4:      # the four armour panels, stacked at their true size
			var x := -0.318 - i * 0.017
			B.plate(pt, F, [Vector3(x, -0.255, -0.215), Vector3(x, 0.255, -0.215), Vector3(x, 0.255, 0.270), Vector3(x, 0.175, 0.355), Vector3(x, -0.175, 0.355), Vector3(x, -0.255, 0.270)], Vector3(-1, 0, 0), 0.016, 0.010, B.PL if i % 2 == 0 else B.PH)
		B.bx(pt, F, -0.400, -0.382, -0.060, 0.060, 0.060, 0.090, B.GN, 0.003)
		return
	var hh := PLATE_H
	var lean := func(y: float, z: float) -> Vector3: return Vector3(-0.10 * z - absf(y) * 0.30, y, z)
	for s: float in [-1.0, 1.0]:
		var n := Vector3(1, s * 0.30, 0.10).normalized()
		var back := -n
		# wing: lower and upper armour, hinged on the middle post
		for q in [[[0.040, 0.03], [0.50, 0.10], [0.55, 0.34], [0.55, 0.60], [0.040, 0.60]], [[0.040, 0.62], [0.55, 0.62], [0.55, 0.90], [0.44, 1.16], [0.145, 1.16], [0.085, 1.075], [0.040, 1.075]]]:
			var ps: Array = q.map(func(v): return lean.call(s * v[0], v[1]))
			var t := B.plate(pt, F, ps, n, 0.022, 0.016, B.PL)
			B.wearp(pt, F, t, n, 0.45)
			var u := B.plate(pt, F, ps, back, 0.012, 0.010, B.FR)
			B.seam(pt, F, [u[0], u[2]], back)
			var c: Vector3 = ps.reduce(func(a, b): return a + b) / float(ps.size())
			var ins: Array = ps.map(func(v: Vector3): return c + (v - c) * 0.70)
			var t2 := B.plate(pt, F, ins, n, 0.036, 0.012, B.PH)
			B.wearp(pt, F, t2, n, 0.4)
		for z: float in [0.22, 0.84]:      # hinges
			B.rod(pt, F, lean.call(s * 0.030, z - 0.06), lean.call(s * 0.030, z + 0.06), 0.017, B.ST, 8)
		B.bar(pt, F, lean.call(s * 0.47, 0.80) + n * 0.024, Vector3(-s * 0.30, 1, 0).normalized() * 0.022, Vector3(0, 0, 0.005), n)
		# strut to the ground behind
		var a: Vector3 = lean.call(s * 0.24, 0.78) + back * 0.012
		var g := Vector3(-0.46, s * 0.50, 0.0)
		B.rod(pt, F, a, a.lerp(g, 0.55), 0.015, B.GN, 8)
		B.rod(pt, F, a.lerp(g, 0.5), g, 0.0095, B.ST, 8)
		M.cyl(pt, F, g + Vector3(0, 0, 0.008), Vector3(0, 0, 1), 0.036, 0.008, 10, B.PH)
	B.rod(pt, F, lean.call(0.0, 0.0), lean.call(0.0, 1.05), 0.026, B.GN, 10)
	# padded rest in the notch, on a post that runs up to the height the rifle needs
	if ext > 0.0:
		B.rod(pt, F, Vector3(-0.112, 0, 0.90), Vector3(-0.112, 0, 1.055 + ext), 0.027, B.ST, 10)
		B.rod(pt, F, Vector3(-0.112, 0, 0.86), Vector3(-0.112, 0, 1.075), 0.040, B.GN, 10)
	F = at(F, Vector3(0, 0, ext))
	B.bx(pt, F, -0.180, -0.045, -0.140, 0.140, 1.044, 1.078, B.GN, 0.008)
	B.bx(pt, F, -0.170, -0.055, -0.100, 0.100, 1.076, 1.100, B.CB, 0.006)
	for s: float in [-1.0, 1.0]:
		B.bx(pt, F, -0.165, -0.060, minf(s * 0.112, s * 0.138), maxf(s * 0.112, s * 0.138), 1.075, 1.165, B.CB, 0.006)
const REST_Z := 1.100
const REST_X := -0.112
