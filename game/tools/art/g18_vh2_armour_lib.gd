extends RefCounted
## G18 Vhessar v2 armour lib (builder b4-armour): serpent-forged power armour shared by the Hierarch, Exalted and
## Bulwark (Q4 "a, b, c dependant on unit type": power armour for Bulwark / Exalted / Hierarch, the Hierarch with a
## mantle over it). Language (ORCH direction): overlapping angular blade-plates (H.shard_n) of worn black-green alloy
## with tarnished bronze edges; breastplate of stacked belly scutes; segmented gorget under the hood; layered
## pauldrons; faulds and tassets; vambraces and greaves with blade spurs; the scaled limbs and tail show between the
## plates; sparing venom-glow conduits; team enamel on plates (front, side and back).
## Weapons: faceted curved blades (never tubes): beam glaive (Hierarch), sickle fang-glaive (Exalted), fang-blade and
## cobra-hood tower shield (Bulwark). FX: beam, aura rings, venom spray, duel circle, venom-light barrier.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")

const UPZ := Vector3(0, 0, 1)


# ------------------------------------------------------------------ pose helpers for the M4 sprite sets
## Blend two pose dicts (floats, Vector3, float arrays lerp; other values switch at t = 0.5; missing keys inherit).
static func mix(p0: Dictionary, p1: Dictionary, t: float) -> Dictionary:
	var o := {}
	for key in p0.keys() + p1.keys():
		if o.has(key):
			continue
		var v0 = p0.get(key, p1.get(key))
		var v1 = p1.get(key, p0.get(key))
		if v0 is float or v0 is int:
			o[key] = lerpf(float(v0), float(v1), t)
		elif v0 is Vector3:
			o[key] = (v0 as Vector3).lerp(v1, t)
		elif v0 is Array:
			var arr: Array = []
			for i in (v0 as Array).size():
				arr.append(lerpf(float(v0[i]), float(v1[i]), t))
			o[key] = arr
		else:
			o[key] = v1 if t >= 0.5 else v0
	return o


## A copy of pose p with keys overridden; keys mapped to null are removed.
static func with(p: Dictionary, extra: Dictionary) -> Dictionary:
	var o := p.duplicate(true)
	for key in extra:
		if extra[key] == null:
			o.erase(key)
		else:
			o[key] = extra[key]
	return o


# ------------------------------------------------------------------ plate primitives
## Belly-scute outline: straight top, sides tapering into a downward point (overlapping scale), v = up.
static func scute(w: float, h: float, seed: int) -> Array:
	var j := 0.08 * (H.rnd(seed) - 0.5)
	return [Vector2(-0.5 * w, 0.42 * h), Vector2(-0.16 * w, 0.5 * h), Vector2(0.16 * w, 0.5 * h), Vector2(0.5 * w, 0.42 * h),
		Vector2((0.48 + j) * w, -0.1 * h), Vector2(0.22 * w, -0.34 * h), Vector2(0.0, -0.6 * h), Vector2(-0.22 * w, -0.34 * h),
		Vector2((-0.48 - j) * w, -0.1 * h)]


static func scaled(o: Array, s: float) -> Array:
	var r: Array = []
	for q: Vector2 in o:
		r.append(q * s)
	return r


## An alloy plate with a tarnished bronze edge (a slightly larger bronze shard seated just behind it).
static func plate(pt: Dictionary, T: Dictionary, c: Vector3, nrm: Vector3, v: Vector3, outline: Array, th: float, ramp: Array, edge = K.BRONZE, opt := {}) -> void:
	H.shard_n(pt, T, c, nrm, v, outline, th, ramp, opt)
	if edge != null:
		H.shard_n(pt, T, c - nrm.normalized() * th * 0.45, nrm, v, scaled(outline, 1.13), th * 0.5, K.rp(edge))


## A thin venom-glow conduit strip from a to b lying on a surface with normal nrm.
static func conduit(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, nrm: Vector3, w: float, glow := 1.0) -> void:
	var L := a.distance_to(b)
	H.shard_n(pt, T, (a + b) * 0.5, nrm, b - a, [Vector2(-0.5 * w, -0.5 * L), Vector2(0.5 * w, -0.5 * L), Vector2(0.5 * w, 0.5 * L), Vector2(-0.5 * w, 0.5 * L)],
		w * 0.6, K.rp(glow_col(K.ACID, glow)), {"glass": glow > 0.35})


## Venom glow dimmed toward dead alloy (death sets: the glow fades).
static func glow_col(c: Color, glow: float) -> Color:
	return c if glow >= 1.0 else K.ALLOY_K.lerp(c, clampf(glow, 0.0, 1.0))


# ------------------------------------------------------------------ power armour on the kit predator
## r = K.predator() result, Tw = K.W(T), yaw = T.yaw. o: wt (plate weight 0.8 light .. 1.3 heavy), scutes (rows),
## spikes (shoulder spikes), team_cap (enamelled pauldron caps), conduits, lames (pauldron lames), seed.
static func armour(S: Array, r: Dictionary, sp: Dictionary, Tw: Dictionary, yaw: float, o := {}) -> void:
	var k: float = r.k
	var bu := float(sp.get("bulk", 1.0))
	var Tb: Dictionary = r.T
	var wt := float(o.get("wt", 1.0))
	var sd0 := int(o.get("seed", 5000))
	var ap := M.part(S, 1, 0.03)
	var kk: Array = K.rp(K.ALLOY_K)
	var al: Array = K.rp(K.ALLOY)
	var team: Array = K.rp(K.CLOTH)
	var tm := {"team": true}
	var cond := bool(o.get("conduits", true))
	var gl := float(o.get("glow", 1.0))
	# ---- breastplate: stacked belly scutes in two angled halves meeting on a bronze keel; each row is tipped out at
	# the bottom so it overlaps the one below (shingled), the halves wrap the chest so it never reads as a flat box
	var rows := int(o.get("scutes", 6))
	for i in rows:
		var z := lerpf(0.12, 0.74, float(i) / (rows - 1))
		var half: float = K.torso_pt(k, bu, z, PI * 0.5, 1.0).y
		var hh := 0.62 / (rows - 1) * k * 2.0
		for s: float in [-1.0, 1.0]:
			var ang := PI + s * 0.42
			var c := K.torso_pt(k, bu, z, ang, 0.97 + 0.06 * wt)
			var n := K.torso_pt(k, bu, z, ang, 1.6) - K.torso_pt(k, bu, z, ang, 1.0)
			plate(ap, Tb, c, n.normalized() + Vector3(0, 0, -0.22), Vector3(0, -s * 0.18, 1), scute(half * (0.78 + 0.1 * wt), hh, sd0 + i * 2 + int(s)),
				0.05 * k * wt, kk if (i + int(s > 0.0)) % 2 == 0 else al)
		var kc := K.torso_pt(k, bu, z, PI, 1.06 + 0.06 * wt)
		H.shard_n(ap, Tb, kc, Vector3(1, 0, -0.2), UPZ, H.blade(0.08 * k, hh * 0.9, 0.3, sd0 + 30 + i), 0.05 * k, K.rp(K.BRONZE))   # keel
	if cond:   # one venom conduit down the keel
		conduit(ap, Tb, K.torso_pt(k, bu, 0.16, PI, 1.15 + 0.06 * wt), K.torso_pt(k, bu, 0.7, PI, 1.15 + 0.06 * wt), Vector3(1, 0, 0), 0.022 * k, gl)
	# flank plates wrap the ribs; the scaled skin shows in the seams
	for s: float in [-1.0, 1.0]:
		for i in 2:
			var z := 0.3 + 0.28 * i
			var ang := PI + s * 1.1
			var c := K.torso_pt(k, bu, z, ang, 1.08)
			var n := K.torso_pt(k, bu, z, ang, 1.6) - K.torso_pt(k, bu, z, ang, 1.0)
			plate(ap, Tb, c, n + Vector3(0, 0, -0.2), Vector3(0.25, 0, 1), H.blade(0.2 * k * bu, 0.36 * k, 0.6, sd0 + 20 + i + int(s) * 3), 0.04 * k, kk)
	# back: dorsal scutes down the spine with a ridge of short blade-spurs; centre plate enamelled (team, back view)
	for i in 4:
		var z := lerpf(0.2, 0.78, i / 3.0)
		var c := K.torso_pt(k, bu, z, 0.0, 1.07)
		var half: float = K.torso_pt(k, bu, z, PI * 0.5, 1.0).y
		var isteam := i == 2
		plate(ap, Tb, c, Vector3(-1, 0, -0.35), UPZ, scute(half * 0.95, 0.25 * k, sd0 + 40 + i), 0.045 * k * wt, team if isteam else (kk if i % 2 else al),
			K.BRONZE, tm if isteam else {})
		if i < 3:
			H.spike(ap, Tb, c + Vector3(-0.03 * k, 0, 0.1 * k), c + Vector3(-0.17 * k * wt, 0, 0.2 * k), 0.035 * k, K.rp(K.BRONZE))
	# ---- gorget: two rings of segmented plates round the neck base, under the hood
	var n0 := Vector3(0.1 * k, 0, 0.83 * k)
	for row in 2:
		var cnt := 9
		for j in cnt:
			var an := TAU * (j + 0.5 * row) / cnt
			var rr := (0.27 - 0.05 * row) * k * bu
			var c := n0 + Vector3(cos(an) * rr * 0.85, sin(an) * rr, (0.02 + 0.09 * row) * k)
			plate(ap, Tb, c, Vector3(cos(an), sin(an), 0.8 + 0.4 * row), UPZ, H.blade(0.17 * k, 0.17 * k, 0.4, sd0 + 60 + j + 10 * row), 0.03 * k,
				K.rp(K.BRONZE_L) if row == 1 and j % 2 == 0 else kk, K.BRONZE if row == 0 else null)
	# ---- arms: layered pauldrons (enamelled cap), rerebraces, vambraces with blade spurs and elbow spikes
	for s: float in [-1.0, 1.0]:
		var Ts: Dictionary = r["Tsr" if s > 0.0 else "Tsl"]
		var Te: Dictionary = r["Ter" if s > 0.0 else "Tel"]
		var capteam := bool(o.get("team_cap", true))
		plate(ap, Ts, Vector3(0, s * 0.1 * k * bu, 0.07 * k), Vector3(0, s, 1.1), Vector3(1, 0, 0), H.blade(0.34 * k * bu * wt, 0.5 * k * bu, 0.5, sd0 + 80 + int(s)),
			0.06 * k, team if capteam else kk, K.BRONZE, tm if capteam else {})
		var nl := int(o.get("lames", 3))
		for i in nl:
			plate(ap, Ts, Vector3(0, s * (0.17 + 0.025 * i) * k * bu, (-0.04 - 0.085 * i) * k), Vector3(0, s, 0.55 - 0.18 * i), Vector3(1, 0, 0.1),
				H.blade(0.16 * k * wt, (0.46 - 0.05 * i) * k * bu, 0.5, sd0 + 90 + i + int(s) * 7), 0.04 * k, kk if i % 2 == 0 else al)
		if bool(o.get("spikes", true)):
			H.spike(ap, Ts, Vector3(-0.03 * k, s * 0.16 * k * bu, 0.08 * k), Vector3(-0.2 * k, s * 0.42 * k * bu, 0.04 * k), 0.045 * k, K.rp(K.BRONZE_L))
		plate(ap, Ts, Vector3(0.0, s * 0.12 * k * bu, -0.28 * k), Vector3(0, s, 0), Vector3(0, 0, -1), H.blade(0.15 * k, 0.24 * k, 0.5, sd0 + 100 + int(s)), 0.035 * k, al)
		var fa := 0.4 * k
		plate(ap, Te, Vector3(-0.085 * k * bu, 0, -0.5 * fa), Vector3(-1, 0, 0), Vector3(0, 0, -1), H.blade(0.16 * k * bu, 0.38 * k, 0.5, sd0 + 110 + int(s)), 0.04 * k, kk)
		for e: float in [-1.0, 1.0]:
			H.shard_n(ap, Te, Vector3(-0.02 * k, e * 0.085 * k * bu, -0.55 * fa), Vector3(-0.35, e, 0), Vector3(0, 0, -1), H.blade(0.1 * k, 0.3 * k, 0.4, sd0 + 120 + int(e)), 0.03 * k, al)
		H.shard_n(ap, Te, Vector3(-0.17 * k * bu, 0, -0.4 * fa), Vector3(0, 1, 0), Vector3(-0.75, 0, 0.66), H.blade(0.07 * k, 0.34 * k * wt, 0.9, sd0 + 130 + int(s)), 0.025 * k, K.rp(K.BRONZE))
		H.spike(ap, Te, Vector3(-0.07 * k, 0, 0.02 * k), Vector3(-0.24 * k, 0, 0.13 * k), 0.04 * k, kk)
	# ---- faulds (short) and tassets (long) hang in world space from the hip; front and back tassets enamelled
	var angs := [PI, PI - 0.6, PI + 0.6, PI - 1.2, PI + 1.2, 0.55, -0.55, 0.0]
	for row in 2:
		for an: float in angs:
			var top := M.wm(Tb, K.torso_pt(k, bu, 0.03, an, 1.12))
			var out := M.wm(Tb, K.torso_pt(k, bu, 0.03, an, 1.5)) - M.wm(Tb, K.torso_pt(k, bu, 0.03, an, 1.0))
			out.z = 0.0
			out = out.normalized()
			var ln := (0.2 if row == 0 else 0.36 * wt) * k
			var c := top + out * (0.03 + 0.03 * row) * k + Vector3(0, 0, -ln * 0.45 - 0.13 * k * row)
			var isteam := row == 1 and (an == PI or an == 0.0)
			plate(ap, Tw, c, out + Vector3(0, 0, 0.3 + 0.1 * row), Vector3(0, 0, -1), H.blade((0.22 if row == 0 else 0.2) * k * bu, ln, 0.6, sd0 + 140 + int(an * 10.0) + 50 * row),
				0.035 * k, team if isteam else (kk if row == 0 else al), K.BRONZE if row == 1 else null, tm if isteam else {})
	# ---- legs: cuisses on the outer thigh, greaves on the shin, knee cops with forward spurs, calf blades
	var fwd := Vector3(1, 0, 0).rotated(UPZ, yaw)
	for s: float in [-1.0, 1.0]:
		var sk := "r" if s > 0.0 else "l"
		var knee: Vector3 = r["knee" + sk]
		var ank: Vector3 = r["ankle" + sk]
		var hip := M.wm(Tb, Vector3(-0.02 * k, s * 0.19 * k * bu, -0.02 * k))
		var sv := Vector3(0, s, 0).rotated(UPZ, yaw)
		var th_d := (knee - hip).normalized()
		var tn := (sv + Vector3(0, 0, 0.5) + fwd * 0.2)
		tn = (tn - th_d * tn.dot(th_d)).normalized()
		plate(ap, Tw, hip.lerp(knee, 0.5) + tn * 0.2 * k * bu, tn, th_d, H.blade(0.22 * k * bu, hip.distance_to(knee) * 0.75, 0.5, sd0 + 200 + int(s)), 0.04 * k, kk)
		var shd := (ank - knee).normalized()
		var gn := (fwd - shd * fwd.dot(shd)).normalized()
		var Ls := knee.distance_to(ank)
		plate(ap, Tw, knee.lerp(ank, 0.5) + gn * 0.09 * k * bu, gn, shd, H.blade(0.17 * k * bu * wt, Ls * 0.82, 0.6, sd0 + 210 + int(s)), 0.045 * k, al)
		plate(ap, Tw, knee + gn * 0.11 * k * bu + Vector3(0, 0, 0.02 * k), gn + Vector3(0, 0, 0.5), UPZ, H.blade(0.2 * k * bu, 0.2 * k, 0.3, sd0 + 220 + int(s)), 0.04 * k, kk)
		H.spike(ap, Tw, knee + gn * 0.12 * k, knee + gn * 0.3 * k * wt + Vector3(0, 0, 0.06 * k), 0.04 * k, K.rp(K.BRONZE_L))
		H.shard_n(ap, Tw, knee.lerp(ank, 0.45) - gn * 0.08 * k, sv, -gn * 0.7 - shd * 0.3, H.blade(0.07 * k, 0.3 * k * wt, 0.9, sd0 + 230 + int(s)), 0.025 * k, kk)
		if cond:
			conduit(ap, Tw, knee.lerp(ank, 0.25) + gn * 0.125 * k * bu, knee.lerp(ank, 0.75) + gn * 0.125 * k * bu, gn, 0.02 * k, gl)


## Torn dark mantle over the armour (Hierarch, Q4): strips from the shoulders down the back, every third team-dyed.
static func mantle(S: Array, r: Dictionary, sp: Dictionary, Tw: Dictionary, yaw: float, seed := 4100, drop := 0.3) -> void:
	var k: float = r.k
	var bu := float(sp.get("bulk", 1.0))
	var Tb: Dictionary = r.T
	var mp := M.part(S, 1, 0.0)
	var back := Vector3(-1, 0, 0).rotated(UPZ, yaw)
	var n := 7
	for layer in 2:
		for i in n:
			var yy := lerpf(-0.42, 0.42, float(i) / (n - 1)) * k * bu
			# each torn strip drapes over the back (top -> mid, following the stooped spine), then hangs (mid -> bottom)
			var top := M.wm(Tb, Vector3((-0.2 - 0.03 * layer) * k, yy, (0.84 - 0.05 * layer) * k))
			var mid := M.wm(Tb, Vector3((-0.3 - 0.03 * layer) * k, yy * 1.05, (0.12 + 0.12 * layer) * k))
			var bz := drop + 0.3 * H.rnd(seed + i) + 0.45 * layer
			var bot := Vector3(mid.x, mid.y, bz) + back * (0.3 + 0.08 * layer) * k + Vector3(0, yy * 0.25, 0).rotated(UPZ, yaw)
			var isteam := layer == 0 and i % 3 == 0
			var ramp: Array = K.rp(K.CLOTH) if isteam else K.rp(K.ROBE if (i + layer) % 3 else K.ROBE_L)
			var nb := M.wm(Tb, Vector3(-1, 0, 0)) - M.wm(Tb, Vector3.ZERO)
			H.shard_n(mp, Tw, top.lerp(mid, 0.5), nb, mid - top, H.blade(0.27 * k, top.distance_to(mid) * 1.1, 0.0, seed + i + 20 * layer), 0.025, ramp, {"team": isteam})
			if bz < mid.z - 0.1:
				H.shard_n(mp, Tw, mid.lerp(bot, 0.5), back + Vector3(0, 0, 0.15), bot - mid, H.blade(0.25 * k, mid.distance_to(bot) * 1.1, 0.9, seed + 40 + i + 20 * layer), 0.025,
					ramp, {"team": isteam})
	# shoulder cowl: short torn strips over each pauldron's back edge
	for s: float in [-1.0, 1.0]:
		var Ts: Dictionary = r["Tsr" if s > 0.0 else "Tsl"]
		for j in 3:
			var top := M.wm(Ts, Vector3((-0.12 + 0.03 * j) * k, s * (0.08 + 0.06 * j) * k * bu, 0.14 * k))
			var bot := top + back * 0.12 * k + Vector3(0, 0, -(0.45 + 0.08 * j) * k)
			H.shard_n(mp, Tw, top.lerp(bot, 0.5), back + Vector3(0, s, 0).rotated(UPZ, yaw) * 0.6, bot - top, H.blade(0.18 * k, top.distance_to(bot), 0.9, seed + 50 + j + int(s) * 5), 0.02,
				K.rp(K.ROBE))


# ------------------------------------------------------------------ faceted blades
## A curved double-edged blade (diamond section, honed bevels): base point, length axis d, curve side c (in plane),
## length l, root width w, curve (tip offset along c as a fraction of l, quadratic), hook (sine bow: sickle),
## th half-thickness. Venom channel (glass) down the ridge when venom > 0. Returns the tip.
static func curved_blade(pt: Dictionary, T: Dictionary, base: Vector3, d: Vector3, c: Vector3, l: float, w: float, curve: float, hook: float,
		th: float, ramp: Array, venom := 1.0, back_w := 1.0) -> Vector3:
	d = d.normalized()
	c = (c - d * c.dot(d)).normalized()
	var nrm := d.cross(c).normalized()
	var n := 10
	var P: Array = []
	var Pp: Array = []
	var HW: Array = []
	for i in n + 1:
		var u := float(i) / n
		P.append(base + d * l * u + c * l * (curve * u * u + hook * sin(PI * u * 0.92)))
	for i in n + 1:
		var a: Vector3 = P[maxi(i - 1, 0)]
		var b: Vector3 = P[mini(i + 1, n)]
		Pp.append(nrm.cross((b - a).normalized()).normalized())
		var u := float(i) / n
		HW.append(0.5 * w * pow(1.0 - u, 0.75) + 0.002)
	var edge: Array = K.rp(K.ALLOY_L)
	for i in n:
		for sd: float in [-1.0, 1.0]:   # sd: which edge (+perp is the curve's outer side)
			var wk := 1.0 if sd > 0.0 else back_w
			for f: float in [-1.0, 1.0]:   # top / bottom face
				var p0: Vector3 = P[i]
				var p1: Vector3 = P[i + 1]
				var q0: Vector3 = Pp[i]
				var q1: Vector3 = Pp[i + 1]
				var h0: float = HW[i] * wk
				var h1: float = HW[i + 1] * wk
				var e0 := p0 + q0 * sd * h0
				var e1 := p1 + q1 * sd * h1
				var b0 := p0 + q0 * sd * h0 * 0.55 + nrm * f * th * 0.45 * (1.0 - float(i) / n * 0.7)
				var b1 := p1 + q1 * sd * h1 * 0.55 + nrm * f * th * 0.45 * (1.0 - float(i + 1) / n * 0.7)
				var r0 := p0 + nrm * f * th * (1.0 - float(i) / n * 0.7)
				var r1 := p1 + nrm * f * th * (1.0 - float(i + 1) / n * 0.7)
				var cc := (p0 + p1) * 0.5 - nrm * f * th * 8.0
				M.face(pt, T, [e0, e1, b1, b0], cc, edge)
				M.face(pt, T, [b0, b1, r1, r0], cc, ramp)
	if venom > 0.0:
		for i in int(n * 0.8):
			for f: float in [-1.0, 1.0]:
				var p0: Vector3 = P[i]
				var p1: Vector3 = P[i + 1]
				var cw := 0.12 * float(HW[i])
				var z0 := nrm * f * th * (1.0 - float(i) / n * 0.7) * 1.08
				var z1 := nrm * f * th * (1.0 - float(i + 1) / n * 0.7) * 1.08
				var q0: Vector3 = Pp[i]
				var q1: Vector3 = Pp[i + 1]
				M.face(pt, T, [p0 + z0 + q0 * cw, p1 + z1 + q1 * cw * 0.8, p1 + z1 - q1 * cw * 0.8, p0 + z0 - q0 * cw], (p0 + p1) * 0.5 - nrm * f, K.rp(glow_col(K.ACID, venom)), {"glass": venom > 0.35})
	return P[n]


## Haft along d from a to b (alloy, bronze bands).
static func haft(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, r: float) -> void:
	var d := (b - a).normalized()
	var up := Vector3(0, 0, 1) if absf(d.z) < 0.9 else Vector3(1, 0, 0)
	K.tube(pt, T, [a, a.lerp(b, 0.5), b], [Vector2(r, r), Vector2(r, r) * 1.06, Vector2(r, r)], up,
		func(t, _a): return K.rp(K.BRONZE) if fposmod(t * 10.0, 1.0) < 0.12 else K.rp(K.ALLOY), 8, 2)


## Cobra-hood collar: bronze flanges spreading either side of the socket.
static func collar(pt: Dictionary, T: Dictionary, b: Vector3, d: Vector3, side: Vector3, k: float, s := 1.0) -> void:
	var nrm := d.cross(side).normalized()
	for e: float in [-1.0, 1.0]:
		H.shard_n(pt, T, b + side * e * 0.09 * k * s + d * 0.03 * k, nrm, d * 0.8 + side * e * 0.55, H.blade(0.1 * k * s, 0.26 * k * s, 0.7, 7100 + int(e)), 0.03 * k, K.rp(K.BRONZE_L))
	H.shard_n(pt, T, b, side, d, H.blade(0.1 * k * s, 0.2 * k * s, 0.4, 7110), 0.05 * k, K.rp(K.BRONZE))


## Hierarch beam glaive: grip g, haft along d, fang head curving to side; beam 0..1 fires a venom-light beam.
static func beam_glaive(S: Array, Tw: Dictionary, g: Vector3, d: Vector3, side: Vector3, k: float, beam := 0.0, lo := 0.95, glow := 1.0) -> Dictionary:
	var pt := M.part(S, 1, 0.04)
	d = d.normalized()
	side = (side - d * side.dot(d)).normalized()
	var a := g - d * lo * k
	var b := g + d * 1.15 * k
	haft(pt, Tw, a, b, 0.045 * k)
	H.spike(pt, Tw, a, a - d * 0.3 * k, 0.055 * k, K.rp(K.BRONZE))
	collar(pt, Tw, b, d, side, k, 1.2)
	K.blob(pt, Tw, b + d * 0.1 * k, Vector3(0.07, 0.07, 0.07) * k, K.rp(glow_col(K.CRYSTAL, glow)), 0.0, 0.0, 0.0, 8)   # emitter crystal (glows via its colour)
	var tip := curved_blade(pt, Tw, b + d * 0.12 * k, d, side, 0.95 * k, 0.24 * k, 0.24, 0.0, 0.035 * k, K.rp(K.ALLOY), glow)
	# a second, shorter fang curving the other way (paired viper fangs)
	curved_blade(pt, Tw, b + d * 0.1 * k, d, -side, 0.42 * k, 0.12 * k, 0.35, 0.0, 0.025 * k, K.rp(K.ALLOY_K), 0.0)
	if beam > 0.0:
		var bd := (tip - (b + d * 0.12 * k)).normalized().lerp(d, 0.6).normalized()
		bd = Vector3(bd.x, bd.y, clampf(bd.z, -0.12, 0.03)).normalized()   # the beam flies level, not skyward
		beam_fx(S, Tw, tip, bd, 7.0 * beam, 0.08, 3)
	return {"tip": tip, "base": b, "butt": a}


## Venom-light beam (copied from the machine builder's beam, retuned for infantry).
static func beam_fx(S: Array, T: Dictionary, p0: Vector3, dir: Vector3, L: float, w: float, pulses := 0) -> void:
	if not K.FX:   # effect geometry: FX pass only (the sheet tool lays it over the outlined body)
		return
	var bp := M.part(S, 1, 0.1)
	var p1 := p0 + dir * L
	var up := Vector3(0, 0, 1) if absf(dir.z) < 0.9 else Vector3(1, 0, 0)
	K.tube(bp, T, [p0, p0.lerp(p1, 0.5), p1], [Vector2(w, w), Vector2(w, w) * 0.8, Vector2(w, w) * 0.5], up, func(_t, _a): return K.rp(K.CRYSTAL), 8, 2, {"glass": true})
	K.blob(bp, T, p0 + dir * 0.05, Vector3(w, w, w) * 2.6, K.rp(K.ACID), 0.0, 0.0, 0.0, 8)
	var e1 := dir.cross(up).normalized()
	var e2 := e1.cross(dir).normalized()
	for i in pulses:
		var pc := p0 + dir * L * (0.12 + 0.75 * i / float(maxi(pulses, 1)))
		var rw := w * (5.0 - 2.0 * i / float(maxi(pulses, 1)))
		var ring: Array = []
		var rr: Array = []
		for j in 13:
			var a0 := TAU * j / 12.0
			ring.append(pc + (e1 * cos(a0) + e2 * sin(a0)) * rw * (1.0 if j % 2 == 0 else 0.78))
			rr.append(Vector2(0.025, 0.025))
		K.tube(bp, T, ring, rr, dir, func(_t, _a): return K.rp(K.ACID), 5, 1, {"glass": true})
	burst(S, T, p1, 0.5, 7300)


## Impact burst: a star of jagged glowing shards.
static func burst(S: Array, T: Dictionary, p: Vector3, r: float, seed: int) -> void:
	if not K.FX:   # effect geometry: FX pass only (the sheet tool lays it over the outlined body)
		return
	var bp := M.part(S, 1, 0.1)
	for i in 9:
		var a := TAU * i / 9.0 + H.rnd(seed + i)
		var e := (H.rnd(seed + 20 + i) - 0.3) * 1.4
		var dr := Vector3(cos(a) * cos(e), sin(a) * cos(e), sin(e)).normalized()
		var sd := dr.cross(Vector3(0, 0, 1) if absf(dr.z) < 0.9 else Vector3(1, 0, 0)).normalized()
		H.shard_n(bp, T, p + dr * r * 0.5, sd, dr, H.blade(r * 0.18, r * (0.7 + 0.5 * H.rnd(seed + 40 + i)), 0.8, seed + 60 + i), 0.02, K.rp(K.ACID if i % 2 else K.CRYSTAL), {"glass": true})


## Ground ring of venom light (glass) with gaps and tick shards; arcs = gaps 0..1 (0 = full circle).
static func ground_ring(S: Array, T: Dictionary, c: Vector3, R: float, w: float, col: Color, gaps := 0.0, ticks := 0, seed := 7400, rot := 0.0) -> void:
	if not K.FX:   # effect geometry: FX pass only (the sheet tool lays it over the outlined body)
		return
	var gp := M.part(S, 1, 0.04)
	var nseg := 4 if gaps > 0.0 else 1
	for sgi in nseg:
		var a0 := rot + TAU * sgi / nseg
		var a1 := a0 + TAU / nseg * (1.0 - gaps)
		var ring: Array = []
		var rr: Array = []
		var m := 24 if gaps <= 0.0 else 9
		for j in m + 1:
			var an := lerpf(a0, a1, float(j) / m)
			ring.append(c + Vector3(cos(an) * R, sin(an) * R, 0.04))
			rr.append(Vector2(w, w * 0.4))
		K.tube(gp, T, ring, rr, Vector3(0, 0, 1), func(_t, _a): return K.rp(col), 5, 1, {"glass": true})
	for j in ticks:
		var an := rot + TAU * (j + 0.5) / ticks
		var rd := Vector3(cos(an), sin(an), 0)
		H.shard_n(gp, T, c + rd * (R + 0.12) + Vector3(0, 0, 0.05), Vector3(0, 0, 1), rd, H.blade(0.16, 0.45, 0.8, seed + j), 0.01, K.rp(K.ACID), {"glass": true})


## Arc of venom light in a vertical plane: centre c, radius R, plane spanned by e1 (horizontal) and up, from a0..a1.
static func arc(S: Array, T: Dictionary, c: Vector3, e1: Vector3, e2: Vector3, R: float, a0: float, a1: float, w: float, col: Color) -> void:
	if not K.FX:   # effect geometry: FX pass only (the sheet tool lays it over the outlined body)
		return
	var gp := M.part(S, 1, 0.06)
	var ring: Array = []
	var rr: Array = []
	for j in 17:
		var an := lerpf(a0, a1, j / 16.0)
		ring.append(c + e1 * cos(an) * R + e2 * sin(an) * R)
		rr.append(Vector2(w, w))
	K.tube(gp, T, ring, rr, e1.cross(e2), func(_t, _a): return K.rp(col), 5, 1, {"glass": true})


## Exalted sickle fang-glaive (khopesh-like): haft from lo below the grip g to hi above, along d; a long crescent blade
## bows out to side and hooks back; a back spike opposite. Returns tip / base / butt.
static func sickle_glaive(S: Array, Tw: Dictionary, g: Vector3, d: Vector3, side: Vector3, k: float, lo := 0.5, hi := 0.6, venom := 1.0) -> Dictionary:
	var pt := M.part(S, 1, 0.04)
	d = d.normalized()
	side = (side - d * side.dot(d)).normalized()
	var a := g - d * lo * k
	var b := g + d * hi * k
	haft(pt, Tw, a, b, 0.042 * k)
	H.spike(pt, Tw, a, a - d * 0.22 * k, 0.05 * k, K.rp(K.BRONZE))
	collar(pt, Tw, b, d, side, k, 1.0)
	H.spike(pt, Tw, b + d * 0.08 * k, b + d * 0.2 * k - side * 0.32 * k, 0.04 * k, K.rp(K.ALLOY_K))   # back spike
	var tip := curved_blade(pt, Tw, b + d * 0.08 * k, d, side, 1.1 * k, 0.36 * k, -0.05, 0.4, 0.035 * k, K.rp(K.ALLOY), venom, 0.55)
	return {"tip": tip, "base": b, "butt": a}


## Short heavy fang-blade (Bulwark): grip g, blade along d, slight curve to side; bronze hood-collar guard.
static func fang_blade(S: Array, Tw: Dictionary, g: Vector3, d: Vector3, side: Vector3, k: float, glow := 1.0) -> Dictionary:
	var pt := M.part(S, 1, 0.04)
	d = d.normalized()
	side = (side - d * side.dot(d)).normalized()
	var a := g - d * 0.14 * k
	var b := g + d * 0.12 * k
	haft(pt, Tw, a, b, 0.04 * k)
	H.spike(pt, Tw, a, a - d * 0.12 * k, 0.05 * k, K.rp(K.BRONZE))   # pommel spike
	collar(pt, Tw, b, d, side, k, 1.3)
	var tip := curved_blade(pt, Tw, b + d * 0.05 * k, d, side, 0.95 * k, 0.28 * k, 0.1, 0.04, 0.04 * k, K.rp(K.ALLOY), glow)
	return {"tip": tip, "base": b, "butt": a}


## Venom spray (spitting-cobra): from the mouth along dir; three arcing glass streams, droplet shards, a splash.
static func venom_spray(S: Array, Tw: Dictionary, p0: Vector3, dir: Vector3, L: float, seed := 7600) -> Vector3:
	if not K.FX:
		return p0 + dir.normalized() * L
	var vp := M.part(S, 1, 0.08)
	dir = dir.normalized()
	var sd := dir.cross(UPZ).normalized()
	var upv := sd.cross(dir).normalized()
	var land := p0
	for i in 3:
		var sp := (float(i) - 1.0) * 0.16
		var e := dir + sd * sp
		var nodes: Array = []
		var radii: Array = []
		for j in 7:
			var u := j / 6.0
			nodes.append(p0 + e * L * u + upv * L * 0.12 * sin(PI * u) - Vector3(0, 0, L * 0.18 * u * u))
			radii.append(Vector2(0.05, 0.05) * lerpf(0.5, 1.2, u))
		K.tube(vp, Tw, nodes, radii, upv, func(_t, _a): return K.rp(K.ACID if i != 1 else K.CRYSTAL), 6, 2, {"glass": true})
		if i == 1:
			land = nodes[6]
	for j in 16:
		var u := 0.2 + 0.85 * H.rnd(seed + j)
		var off := sd * (H.rnd(seed + 30 + j) - 0.5) * L * 0.45 * u + upv * (H.rnd(seed + 60 + j) - 0.5) * L * 0.25 * u
		var c := p0 + dir * L * u + off - Vector3(0, 0, L * 0.18 * u * u)
		H.shard_n(vp, Tw, c, sd, dir, H.blade(0.05, 0.16 + 0.1 * H.rnd(seed + 90 + j), 0.8, seed + 120 + j), 0.02, K.rp(K.ACID), {"glass": true})
	burst(S, Tw, land, 0.6, seed + 200)
	return land


## Two-handed weapon line: grip at the leading hand, direction from the trailing hand to it.
static func two_hand(r: Dictionary, lead := "rh", trail := "lh") -> Array:
	var g: Vector3 = r[lead]
	var t: Vector3 = r[trail]
	return [g, (g - t).normalized(), g.distance_to(t)]


## Cobra-hood tower shield (Bulwark): overlapping scale-plates on a dished hood outline, bronze rim, team-enamel field,
## the hood's false eyes, a bronze boss and a ground spike. c centre, nrm facing, up. flare 0..1: the plates fan out
## and the hood widens (wall plant). Size 1.9 m x 1.15 m (1.55 m flared). Returns rim points (world) and bottom.
static func shield_hw(v: float, W: float, flare: float) -> float:
	return W * 0.5 * (0.24 + 0.76 * pow(sin(PI * clampf(0.03 + 0.95 * pow(v, 1.35), 0.0, 1.0)), 0.7)) * (1.0 + 0.35 * flare)


static func cobra_shield(S: Array, Tw: Dictionary, c: Vector3, nrm: Vector3, up: Vector3, flare := 0.0, seed := 8000, glow := 1.0) -> Dictionary:
	var pt := M.part(S, 1, 0.05)
	nrm = nrm.normalized()
	up = (up - nrm * up.dot(nrm)).normalized()
	var sd := up.cross(nrm).normalized()
	var Hs := 1.9
	var W := 1.15
	var kk: Array = K.rp(K.ALLOY_K)
	var al: Array = K.rp(K.ALLOY)
	var dish := 0.22
	# outline (rim) points, bottom-left -> top -> bottom-right
	var rim: Array = []
	var nr := 14
	for e: float in [-1.0, 1.0]:
		for j in nr + 1:
			var v := float(j) / nr if e < 0.0 else 1.0 - float(j) / nr
			var hw := shield_hw(v, W, flare)
			var y := (v - 0.5) * Hs
			rim.append(c + sd * e * hw + up * y - nrm * dish * 0.8)
	# backing: a dark dished plate (fan from the centre), seen from behind with its grip straps
	for j in rim.size():
		var p0: Vector3 = rim[j]
		var p1: Vector3 = rim[(j + 1) % rim.size()]
		M.face(pt, Tw, [c - nrm * 0.03, p0, p1], c + nrm * 2.0, kk)
		M.face(pt, Tw, [c - nrm * 0.05, p0 - nrm * 0.02, p1 - nrm * 0.02], c - nrm * 2.0, K.rp(K.ALLOY_K.darkened(0.25)))
	K.tube(pt, Tw, [c - nrm * 0.08 - up * 0.3, c - nrm * 0.16, c - nrm * 0.08 + up * 0.3], [Vector2(0.04, 0.03), Vector2(0.04, 0.03), Vector2(0.04, 0.03)], sd,
		func(_t, _a): return K.rp(K.LEATHER), 6, 1)
	# scale-plates: rows from the bottom up so each row overlaps the one below, tipped out at the bottom
	var R := 7
	for i in R:
		var v := (i + 0.5) / R
		var y := (v - 0.5) * Hs
		var hw := shield_hw(v, W, flare)
		var n := maxi(2, int(round(2.0 * hw / 0.24)))
		var pw := 2.0 * hw / n * 1.15
		var stag := i % 2 == 1
		for j in (n - 1 if stag else n):
			var x := -hw + (2.0 * hw / n) * (float(j) + (1.0 if stag else 0.5))
			var xr := x / (W * 0.5)
			var p := c + sd * x + up * y + nrm * (-dish * xr * xr * 0.6 + 0.02 * i)
			var pn := (nrm - up * 0.28 - sd * xr * 0.45).normalized()
			var pv := (up + sd * xr * 0.45 * flare).normalized()
			var isteam := absf(xr) < 0.42 and i >= 1 and i <= R - 2
			plate(pt, Tw, p, pn, pv, scute(pw, Hs / R * 1.75, seed + i * 17 + j), 0.04, K.rp(K.CLOTH) if isteam else (kk if (i + j) % 2 == 0 else al),
				K.BRONZE, {"team": true} if isteam else {})
	# bronze rim strips round the outline
	for j in rim.size() - 1:
		var p0: Vector3 = rim[j]
		var p1: Vector3 = rim[j + 1]
		var sn := (nrm + (p0 + p1 - c * 2.0).normalized() * 0.4).normalized()
		H.shard_n(pt, Tw, (p0 + p1) * 0.5 + nrm * 0.1, sn, p1 - p0, H.blade(0.09, p0.distance_to(p1) * 1.25, 0.3, seed + 300 + j), 0.04, K.rp(K.BRONZE))
	# the hood's false eyes (eye-mark) staring at the enemy, a bronze boss, a ground spike
	for e: float in [-1.0, 1.0]:
		var ec := c + sd * e * 0.24 * (1.0 + 0.35 * flare) + up * 0.38 + nrm * 0.16
		var ring: Array = []
		var slit: Array = []
		for t in 8:
			var an := TAU * t / 8.0
			ring.append(ec + sd * cos(an) * 0.12 + up * sin(an) * 0.15)
			slit.append(ec + nrm * 0.01 + sd * cos(an) * 0.035 + up * sin(an) * 0.11)
		M.face(pt, Tw, ring, ec - nrm, K.rp(K.BAND))
		M.face(pt, Tw, slit, ec - nrm, K.rp(glow_col(K.ACID, glow)), {"glass": glow > 0.35})
	H.spike(pt, Tw, c + nrm * 0.12 - up * 0.1, c + nrm * 0.38 - up * 0.1, 0.09, K.rp(K.BRONZE_L))
	var bot := c - up * Hs * 0.5 - nrm * dish * 0.5
	H.spike(pt, Tw, bot + up * 0.1, bot - up * 0.3, 0.07, K.rp(K.BRONZE))
	return {"rim": rim, "bottom": bot, "c": c, "sd": sd, "up": up, "nrm": nrm}


## Venom-light barrier rising from the planted shield's edge: bars and scan lines spanning wall_w, height h.
static func barrier(S: Array, Tw: Dictionary, sh: Dictionary, wall_w: float, h: float) -> void:
	if not K.FX:   # effect geometry: FX pass only (the sheet tool lays it over the outlined body)
		return
	var bp := M.part(S, 1, 0.08)
	var sd: Vector3 = sh.sd
	var nrm: Vector3 = sh.nrm
	var c: Vector3 = sh.c
	var g := Vector3(c.x, c.y, 0.03) + nrm * 0.2
	var nb := 9
	for i in nb:
		var x := lerpf(-0.5, 0.5, float(i) / (nb - 1)) * wall_w
		var top := h * (1.0 - 0.35 * absf(x) / (wall_w * 0.5)) * (0.9 + 0.2 * H.rnd(8400 + i))
		K.tube(bp, Tw, [g + sd * x, g + sd * x + Vector3(0, 0, top * 0.5), g + sd * x + Vector3(0, 0, top)], [Vector2(0.03, 0.03), Vector2(0.025, 0.025), Vector2(0.005, 0.005)],
			nrm, func(_t, _a): return K.rp(K.ACID if i % 2 == 0 else K.CRYSTAL), 5, 1, {"glass": true})
	for j in 4:
		var z := 0.35 + 0.55 * j
		var hw := 0.5 * wall_w * (1.0 - 0.3 * z / h)
		K.tube(bp, Tw, [g - sd * hw + Vector3(0, 0, z), g + Vector3(0, 0, z) + nrm * 0.12, g + sd * hw + Vector3(0, 0, z)], [Vector2(0.018, 0.018), Vector2(0.018, 0.018), Vector2(0.018, 0.018)],
			Vector3(0, 0, 1), func(_t, _a): return K.rp(K.CRYSTAL), 5, 1, {"glass": true})
	K.tube(bp, Tw, [g - sd * wall_w * 0.6, g + nrm * 0.25, g + sd * wall_w * 0.6], [Vector2(0.06, 0.02), Vector2(0.06, 0.02), Vector2(0.06, 0.02)], Vector3(0, 0, 1),
		func(_t, _a): return K.rp(K.ACID), 5, 1, {"glass": true})
	var rim: Array = sh.rim
	for j in range(0, rim.size(), 3):   # sparks of venom light lifting off the rim
		var p: Vector3 = rim[j]
		H.shard_n(bp, Tw, p + Vector3(0, 0, 0.22), nrm, Vector3(0, 0, 1), H.blade(0.05, 0.35, 0.8, 8500 + j), 0.01, K.rp(K.ACID), {"glass": true})
