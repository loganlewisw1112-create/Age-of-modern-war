extends RefCounted
## G18 Vhessar v2 war-beast: ANZU, the winged serpent-raptor, the only living flyer (~5 m long, ~8 m span).
## SPEC_v2 row + Q12 A: one serpent bloodline, the Anzu (Imdugud) silhouette kept - eagle-shaped wings, raptor talons
## - but the wings are torn scaled membrane on bone spines and the head is a frilled viper; NO horns. Look direction
## from the approved Shedu redesign 2 (12:52): horror war-beast, darkened venom palette, jagged bone, torn membranes,
## scars, layered fangs. v1 sets kept: perch, takeoff, fly, land, dive_strike, grapple, storm_shriek, wing_shield.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const G = preload("res://tools/art/g18_vh2_gear.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")
const B = preload("res://tools/art/g18_vh2_beasts_a_lib.gd")

const SPRITE_CANVAS := Vector2i(80, 56)
const NAME := "Anzu"
const SIZE_M := 5.2
const CELL := Vector2i(140, 132)
const PIV := Vector2(70, 103)

const TORSO := [[-0.35, 0.0, 0.22, 0.22], [0.1, 0.02, 0.3, 0.32], [0.6, 0.0, 0.34, 0.42], [1.05, 0.1, 0.36, 0.38], [1.38, 0.2, 0.2, 0.22]]
# neck shapes in the level ground frame, relative to the neck root
const NECKS := {
	"perch": [Vector3(0, 0, 0), Vector3(0.25, 0, 0.25), Vector3(0.38, 0, 0.55), Vector3(0.48, 0, 0.78), Vector3(0.74, 0, 0.86)],
	"fly": [Vector3(0, 0, 0), Vector3(0.3, 0, 0.06), Vector3(0.58, 0, 0.1), Vector3(0.82, 0, 0.08), Vector3(1.05, 0, 0.02)],
	"dive": [Vector3(0, 0, 0), Vector3(0.35, 0, -0.08), Vector3(0.68, 0, -0.22), Vector3(0.95, 0, -0.38), Vector3(1.15, 0, -0.55)],
	"shriek": [Vector3(0, 0, 0), Vector3(0.22, 0, 0.28), Vector3(0.3, 0, 0.58), Vector3(0.26, 0, 0.86), Vector3(0.34, 0, 1.06)],
	"tuck": [Vector3(0, 0, 0), Vector3(0.28, 0, 0.12), Vector3(0.42, 0, 0.05), Vector3(0.48, 0, -0.12), Vector3(0.66, 0, -0.2)],
}
# tail shapes in the level ground frame, relative to the tail root
const TAILS := {
	"perch": [Vector3(0, 0, 0), Vector3(-0.5, 0, -0.32), Vector3(-1.0, 0.15, -0.58), Vector3(-1.55, 0.35, -0.7), Vector3(-2.05, 0.5, -0.72)],
	"fly": [Vector3(0, 0, 0), Vector3(-0.55, 0, 0.0), Vector3(-1.1, 0, 0.0), Vector3(-1.65, 0, 0.03), Vector3(-2.15, 0, 0.06)],
	"dive": [Vector3(0, 0, 0), Vector3(-0.5, 0, 0.25), Vector3(-1.0, 0, 0.5), Vector3(-1.5, 0, 0.74), Vector3(-1.95, 0, 0.95)],
	"hang": [Vector3(0, 0, 0), Vector3(-0.35, 0, -0.42), Vector3(-0.6, 0, -0.9), Vector3(-0.75, 0.1, -1.4), Vector3(-0.8, 0.2, -1.88)],
}
# wing skeleton (shoulder frame, +y outward): spread and folded
const EL_S := Vector3(-0.15, 0.95, 0.1)
const WR_S := Vector3(0.15, 1.85, 0.15)
const EL_F := Vector3(-0.45, 0.28, 0.05)
const WR_F := Vector3(0.0, 0.42, 0.16)
const TIPS_S := [Vector3(0.1, 3.75, 0.1), Vector3(-0.45, 3.55, 0.05), Vector3(-0.95, 3.15, 0.0), Vector3(-1.3, 2.6, -0.05), Vector3(-1.5, 2.0, -0.05)]
const TIPS_F := [Vector3(-1.75, 0.55, 0.38), Vector3(-1.9, 0.6, 0.27), Vector3(-2.0, 0.63, 0.15), Vector3(-2.05, 0.6, 0.04), Vector3(-1.98, 0.55, -0.06)]
const TRAIL_S := [Vector3(-1.45, 1.3, 0.0), Vector3(-1.25, 0.6, -0.05), Vector3(-1.05, 0.12, -0.1)]
const TRAIL_F := [Vector3(-1.6, 0.48, -0.06), Vector3(-1.3, 0.36, -0.15), Vector3(-1.05, 0.12, -0.15)]


static func tor(x: float) -> Vector4:
	var xx := clampf(x, -0.35, 1.38)
	var i := 0
	while i < TORSO.size() - 2 and xx > float(TORSO[i + 1][0]):
		i += 1
	var a: Array = TORSO[i]
	var b: Array = TORSO[i + 1]
	var t := (xx - float(a[0])) / (float(b[0]) - float(a[0]))
	return Vector4(xx, lerpf(a[1], b[1], t), lerpf(a[2], b[2], t), lerpf(a[3], b[3], t))


static func surf(x: float, an: float, off := 1.0) -> Vector3:
	var r := tor(x)
	return Vector3(x, sin(an) * r.z * off, r.y + cos(an) * r.w * off)


static func lvl(p: Vector3, hz: float, pitch: float) -> Vector3:   # body-frame point -> level ground frame (no roll)
	return Vector3(p.x * cos(pitch) - p.z * sin(pitch), p.y, hz + p.x * sin(pitch) + p.z * cos(pitch))


static func wing(S: Array, Tb: Dictionary, Tw: Dictionary, sd: float, a: Dictionary) -> void:
	var wp := M.part(S, 1, 0.02)
	var w := float(a.get("wing", 0.0))
	var sweep := float(a.get("sweep", 0.0))
	var mantle := float(a.get("mantle", 0.0))
	var wup := float(a.get("wup", 0.0))
	var sh := Vector3(1.02, sd * 0.28, 0.3)
	var Ts := M.sub(Tb, sh, sd * sweep - sd * mantle, 0.0, sd * wup)
	var fy := Vector3(1, sd, 1)
	var el := M.wm(Ts, EL_F.lerp(EL_S, w) * fy)
	var wr := M.wm(Ts, WR_F.lerp(WR_S, w) * fy)
	var s0 := M.wm(Ts, Vector3.ZERO)
	var bone: Array = K.rp(K.BONE_Y)
	var bone_s: Array = K.rp(K.BONE_S)
	K.blob(wp, Tw, s0, Vector3(0.22, 0.2, 0.2), K.rp(K.SKIN_K))
	K.tube(wp, Tw, [s0, s0.lerp(el, 0.5), el], [Vector2(0.15, 0.13), Vector2(0.11, 0.1), Vector2(0.08, 0.08)], Vector3(0, 0, 1), B.dark_col(), 7, 2)
	K.tube(wp, Tw, [el, el.lerp(wr, 0.5), wr], [Vector2(0.08, 0.08), Vector2(0.065, 0.065), Vector2(0.07, 0.07)], Vector3(0, 0, 1), B.dark_col(), 7, 2)
	var lead := (wr - s0).normalized()
	for i in 4:   # barbs along the leading edge of the arm
		var p := s0.lerp(el, 0.4 + 0.3 * i) if i < 2 else el.lerp(wr, 0.25 + 0.35 * (i - 2))
		var fwd := M.wdir(Ts, Vector3(1, 0, 0.2))
		H.spike(wp, Tw, p, p + (fwd * 0.9 - lead * 0.4).normalized() * 0.2, 0.035, bone if i % 2 == 0 else bone_s)
	H.spike(wp, Tw, wr, wr + M.wdir(Ts, Vector3(0.7, sd * 0.2, 0.3)) * 0.3, 0.05, bone)   # wrist hook
	var tips: Array = []
	for k in TIPS_S.size():
		var t := M.wm(Ts, (TIPS_F[k] as Vector3).lerp(TIPS_S[k], w) * fy)
		tips.append(t)
		var kn := wr.lerp(t, 0.18) + M.wdir(Ts, Vector3(0, 0, 1)) * 0.05
		K.tube(wp, Tw, [wr, kn], [Vector2(0.06, 0.06), Vector2(0.05, 0.05)], Vector3(0, 0, 1), B.flat(K.BONE_S), 5, 1)
		H.spike(wp, Tw, kn, t, 0.045, bone)
		if k % 2 == 0:   # a barb on every other spine
			var bk := kn.lerp(t, 0.55)
			H.spike(wp, Tw, bk, bk + (t - kn).normalized() * 0.12 + M.wdir(Ts, Vector3(-1, 0, 0)) * 0.14, 0.02, bone_s)
	H.torn_membrane(wp, Tw, wr, tips, K.rp(K.SKIN_D2), 13 + int(sd), 0.42, 0.96)
	var inner: Array = [wr, tips[4]]
	for k in TRAIL_S.size():
		inner.append(M.wm(Ts, (TRAIL_F[k] as Vector3).lerp(TRAIL_S[k], w) * fy))
	H.torn_membrane(wp, Tw, s0.lerp(el, 0.2), inner, K.rp(K.SKIN_D2), 17 + int(sd), 0.38, 0.97)
	# team streamer tied round the wrist
	K.tube(wp, Tw, [wr - lead * 0.1, wr + lead * 0.05], [Vector2(0.1, 0.1), Vector2(0.1, 0.1)], lead.cross(Vector3(0, 0, 1)).normalized() if absf(lead.z) < 0.9 else Vector3(1, 0, 0), B.flat(K.CLOTH), 8, 1, {"team": true})
	var trail := M.wdir(Tb, Vector3(-1, 0, -0.35)) if w > 0.5 else Vector3(0, 0, -1)
	B.cloth(wp, Tw, wr, trail, lead, 0.2, 0.6, 31 + int(sd), 3)


static func build(S: Array, T: Dictionary, a: Dictionary) -> Dictionary:
	var T0 := T
	if a.has("air"):   # airborne: the whole body leaves the ground
		T = M.pose(T.o, float(T.yaw), (T.pos as Vector3) + Vector3(0, 0, float(a.air)))
	var air := float(a.get("air", 0.0))
	var Tw := K.W(T)
	var hz := float(a.get("hz", 1.15))
	var pitch := float(a.get("pitch", 0.55))
	var Tb := M.sub(T, Vector3(0, 0, hz), 0.0, pitch, float(a.get("roll", 0.0)))   # M4: roll (death fall, feral)
	var out := {"T": Tb}
	var bone: Array = K.rp(K.BONE_Y)
	var bone_s: Array = K.rp(K.BONE_S)
	var lp := M.part(S, 1, 0.01)
	# ---- raptor legs with heavy talons
	var legs := String(a.get("legs", "perch"))
	for sd: float in [-1.0, 1.0]:
		var hip := M.wm(Tb, Vector3(0.05, sd * 0.24, -0.1))
		var foot := M.wm(T, Vector3(0.1, sd * 0.32, 0.0))
		if legs == "tuck":
			foot = hip + B.wv(Tb, Vector3(-0.75, sd * 0.12, -0.45))
		elif legs == "strike":
			foot = hip + B.wv(Tb, Vector3(0.85, sd * 0.2, -0.75))
		elif legs == "grab":
			foot = hip + B.wv(T, Vector3(0.55, sd * 0.1, -1.05))
		elif legs == "hang":
			foot = hip + B.wv(T, Vector3(0.45, sd * 0.3, -0.95))
		B.raptor_leg(lp, Tw, T, hip, foot, sd, 0.95, float(a.get("sickle", 0.8)), 0.8, false)
	var pt := M.part(S, 1)
	# ---- torso: deep keeled chest, gaunt belly, ribs, scars
	var nodes: Array = []
	var radii: Array = []
	for r: Array in TORSO:
		nodes.append(Vector3(float(r[0]), 0, float(r[1])))
		radii.append(Vector2(float(r[2]), float(r[3])))
	K.tube(pt, Tb, nodes, radii, Vector3(0, 0, 1), B.grim_col(4.0, 0.25), 12, 3)
	H.shard_n(pt, Tb, surf(0.7, PI, 0.95), Vector3(0, 1, 0), Vector3(1, 0, -0.15), H.blade(0.32, 1.05, 0.7, 410), 0.06, bone)   # keel blade
	for sd: float in [-1.0, 1.0]:
		for i in 5:
			var x := 0.3 + 0.12 * i
			var rn: Array = []
			var rr: Array = []
			for j in 5:
				rn.append(surf(x - 0.08 * j / 4.0, sd * lerpf(0.6, 2.4, j / 4.0), 1.0))
				rr.append(Vector2(0.025, 0.025))
			K.tube(pt, Tb, rn, rr, Vector3(1, 0, 0), B.flat(K.SKIN_D2), 5, 1)
		for i in 2:
			var x0 := 0.05 + 0.5 * i + 0.15 * H.rnd(i + int(sd) * 7)
			M.dline(pt, Tb, surf(x0, sd * 1.1, 1.03), surf(x0 + 0.3, sd * 1.9, 1.03), K.BELLY_P, Vector3(0, sd, 0))
			M.dline(pt, Tb, surf(x0 + 0.03, sd * 1.15, 1.03), surf(x0 + 0.33, sd * 1.92, 1.03), K.RAW, Vector3(0, sd, 0))
	# ---- neck and frilled viper head (level ground frame)
	var nroot := lvl(Vector3(1.3, 0, 0.18), hz, pitch)
	var nsh: Array = NECKS[String(a.get("nk", "perch"))]
	var nn: Array = []
	for q: Vector3 in nsh:
		nn.append(nroot + q)
	var nsp: Array = K.tube(pt, T, [lvl(Vector3(1.05, 0, 0.12), hz, pitch)] + nn, [Vector2(0.3, 0.3), Vector2(0.22, 0.23), Vector2(0.18, 0.18), Vector2(0.15, 0.15), Vector2(0.14, 0.13), Vector2(0.13, 0.12)], Vector3(0, 0, 1), B.grim_col(7.0), 9, 3)
	var nl: Vector3 = nn[4]
	var nd: Vector3 = (nl - (nn[3] as Vector3)).normalized()
	var Th := M.sub(T, nl + nd * 0.05, float(a.get("hy", 0.0)), -float(a.get("hp", 0.15)))
	out["Th"] = Th
	out["focus"] = M.wm(Th, Vector3(0.18, 0, 0.0))
	var vh: Dictionary = B.viper_head(M.part(S, 1, 0.05), Th, Tw, 0.72, float(a.get("jaw", 0.0)), float(a.get("flare", 0.3)), float(a.get("tongue", 0.0)), 11, 1.15, 7,
		Vector2(2.0, 2.3), float(a.get("glow", 1.0)), S)
	var ap := M.part(S, 1, 0.03)
	B.crest(ap, T, nsp[0], nsp[1], Vector3(0, 0, 1), 2, (nsp[0] as Array).size() - 4, 2, 0.12, 0.24, 420, 0.45)
	for i in 8:   # dorsal crest between the wings
		var x := 1.2 - 0.2 * i
		H.shard_n(ap, Tb, surf(x, 0.0, 0.95), Vector3(0, 1, 0), Vector3(-0.6, 0, 1).normalized(), H.blade(0.2, 0.4, 0.6, 430 + i), 0.04, bone if i % 2 == 0 else bone_s)
	# ---- spiked bronze collar, team bib
	var nP: Array = nsp[0]
	var nR: Array = nsp[1]
	var ci := int(nP.size() * 0.22)
	var cp: Vector3 = nP[ci]
	var ctg: Vector3 = ((nP[ci + 1] as Vector3) - (nP[ci - 1] as Vector3)).normalized()
	var cR: Vector2 = nR[ci]
	K.tube(ap, T, [cp - ctg * 0.07, cp + ctg * 0.07], [Vector2(cR.x + 0.05, cR.y + 0.05), Vector2(cR.x + 0.04, cR.y + 0.04)], Vector3(0, 0, 1), B.flat(K.BRONZE), 10, 1)
	var csd := ctg.cross(Vector3(0, 0, 1)).normalized()
	var cup := csd.cross(ctg).normalized()
	for k in 7:
		var an := TAU * k / 7.0 + 0.3
		var rd := (cup * cos(an) + csd * sin(an)).normalized()
		var base := cp + cup * cos(an) * (cR.y + 0.05) + csd * sin(an) * (cR.x + 0.05)
		H.spike(ap, T, base, base + (rd - ctg * 0.5).normalized() * 0.18, 0.035, K.rp(K.BRONZE_L))
	var bib := M.wm(T, cp - cup * (cR.y + 0.03))
	B.cloth(ap, Tw, bib, B.wv(T, Vector3(0.1, 0, -1.0)), B.wv(T, Vector3(0, 1, 0)), 0.3, 0.55, 41, 3)
	var sk := M.wm(T, cp + csd * (cR.x + 0.08) - cup * 0.05)
	G.skull(ap, Tw, sk, sk + Vector3(0, 0, -0.2), 0.1, M.wdir(T, Vector3(0.3, 1, 0)))
	# ---- tail: serpent tail ending in a fan of bone blades (the eagle tail)
	var troot := lvl(Vector3(-0.3, 0, 0.0), hz, pitch)
	var tsh: Array = TAILS[String(a.get("tl", "perch"))]
	var tn: Array = []
	var tsw := float(a.get("tsw", 0.0))
	for i in tsh.size():
		var f := float(i) / (tsh.size() - 1)
		tn.append(troot + (tsh[i] as Vector3) * 0.78 + Vector3(0, tsw * f * f, 0))
	var tsp: Array = K.tube(pt, T, [lvl(Vector3(0.0, 0, 0.0), hz, pitch)] + tn, [Vector2(0.24, 0.25), Vector2(0.2, 0.21), Vector2(0.15, 0.15), Vector2(0.11, 0.11), Vector2(0.08, 0.08), Vector2(0.06, 0.06)], Vector3(0, 0, 1), B.grim_col(8.0, 0.3), 8, 3)
	B.crest(ap, T, tsp[0], tsp[1], Vector3(0, 0, 1), 2, (tsp[0] as Array).size() - 3, 2, 0.1, 0.2, 450, 0.5)
	var te: Vector3 = tn[4]
	var td: Vector3 = (te - (tn[3] as Vector3)).normalized()
	var tside := td.cross(Vector3(0, 0, 1))
	if tside.length() < 0.1:
		tside = Vector3(0, 1, 0)
	tside = tside.normalized()
	var tnorm := tside.cross(td).normalized()
	var fan := float(a.get("tfan", 0.5))
	for k in 5:
		var an := (k - 2) * lerpf(0.22, 0.42, fan)
		var dirk := (td * cos(an) + tside * sin(an)).normalized()
		H.shard_n(ap, T, te + dirk * 0.32, tnorm, dirk, H.blade(0.2, 0.7, 0.7, 460 + k), 0.035, bone if k % 2 == 0 else bone_s)
	# team band round the tail root
	var tb0: Vector3 = tn[0]
	K.tube(ap, T, [tb0 + (tn[1] - tb0) * 0.05, tb0 + (tn[1] - tb0) * 0.25], [Vector2(0.23, 0.24), Vector2(0.22, 0.23)], Vector3(0, 0, 1), B.flat(K.CLOTH), 10, 1, {"team": true})
	# ---- wings
	for sd: float in [-1.0, 1.0]:
		wing(S, Tb, Tw, sd, a)
	# ---- storm shriek: shock rings rolling out of the jaws
	var rings := float(a.get("rings", 0.0))
	if rings > 0.0 and K.FX:   # M4: the shriek rings are an effect (FX pass only)
		var mo := M.wm(Th, Vector3(0.5, 0, -0.05))
		var md := M.wdir(Th, Vector3(1, 0, 0))
		var mx := md.cross(Vector3(0, 0, 1)).normalized()
		var my := mx.cross(md).normalized()
		for r in 4:
			var rad := 0.35 + 0.4 * r
			var c := mo + md * (0.5 + 0.75 * r) * rings
			var segs := 18
			for k in segs:
				if k % 6 == 5:
					continue
				var a0 := TAU * k / segs
				var a1 := TAU * (k + 1) / segs
				M.dline(ap, Tw, c + (mx * cos(a0) + my * sin(a0)) * rad, c + (mx * cos(a1) + my * sin(a1)) * rad, K.ACID if r == 0 else K.ACID_D)
	_fx(S, T0, Tw, Tb, Th, vh, a)
	return out


## M4 effects (FX pass only). dust: earth and grit blasted out under the wingbeat (ground); burst: acid impact at the
## talons; venom: spray from the fangs.
static func _fx(S: Array, T0: Dictionary, Tw: Dictionary, Tb: Dictionary, Th: Dictionary, vh: Dictionary, a: Dictionary) -> void:
	if not K.FX:
		return
	var sd0 := int(a.get("seed", 3))
	var dust := float(a.get("dust", 0.0))
	if dust > 0.0:
		B.fx_dust(S, Tw, M.wm(T0, Vector3(0.2, 0, 0)), 1.1 * dust, sd0 * 17, 10, Vector3.ZERO, 0.6 * dust)
	var bu := float(a.get("burst", 0.0))
	if bu > 0.0:
		var legs := String(a.get("legs", "perch"))
		var hp0 := M.wm(Tb, Vector3(0.05, 0, -0.1))
		var fp := hp0 + (B.wv(Tb, Vector3(0.85, 0, -0.75)) if legs == "strike" else B.wv(T0, Vector3(0.55, 0, -1.05)))
		B.fx_burst(S, Tw, fp, 0.9 * bu, 701 + sd0, 8)
	var vn := float(a.get("venom", 0.0))
	if vn > 0.0:
		var tips: Array = vh.tips
		for i in tips.size():
			B.fx_venom(S, Tw, tips[i], M.wdir(Th, Vector3(1, 0, -0.3)), 3, 0.7 * vn, 71 + i * 5 + sd0)


static func sets() -> Dictionary:
	var perch: Array = []
	for j in 4:
		var t := TAU * j / 4.0
		perch.append({"wing": 0.04 + 0.04 * sin(t), "flare": 0.3 + 0.1 * sin(t), "tongue": [0.0, 0.6, 0.1, 0.7][j], "hp": 0.2 + 0.04 * sin(t),
			"hz": 1.15 + 0.02 * sin(t), "pitch": 0.55 + 0.02 * sin(t), "tfan": 0.3, "tsw": 0.15 * sin(t), "hy": 0.12 * sin(t + 1.0)})
	# takeoff: crouch, wings raised, the first downbeat throws it up off the ground (dust), climbing beats, airborne
	var to := [
		{"hz": 0.9, "pitch": 0.7, "wing": 0.35, "flare": 0.5, "hp": 0.3, "tfan": 0.6, "sickle": 1.0},
		{"hz": 0.88, "pitch": 0.6, "wing": 1.0, "wup": 0.7, "sweep": -0.1, "flare": 0.6, "hp": 0.2, "tfan": 0.9, "dust": 0.4, "seed": 1},
		{"air": 0.45, "hz": 1.05, "pitch": 0.45, "wing": 1.0, "wup": -0.45, "legs": "hang", "tl": "fly", "flare": 0.6, "hp": 0.2, "tfan": 1.0, "dust": 1.0, "seed": 2},
		{"air": 1.15, "hz": 1.0, "pitch": 0.32, "wing": 0.85, "wup": 0.6, "legs": "hang", "tl": "fly", "nk": "fly", "flare": 0.6, "hp": 0.15, "tfan": 1.0, "dust": 0.5, "seed": 3},
		{"air": 1.85, "hz": 1.0, "pitch": 0.18, "wing": 1.0, "wup": -0.4, "legs": "tuck", "tl": "fly", "nk": "fly", "flare": 0.6, "hp": 0.1, "tfan": 1.0},
		{"air": 2.5, "hz": 1.0, "pitch": 0.08, "wing": 0.9, "wup": 0.35, "legs": "tuck", "tl": "fly", "nk": "fly", "flare": 0.6, "hp": 0.1, "tfan": 1.0}]
	# fly: a wing-beat loop in the air (upstroke, downstroke), body rising on the downbeat, tail fan steering
	var fly: Array = []
	for j in 8:
		var t := TAU * j / 8.0
		fly.append({"air": 2.6 - 0.12 * cos(t), "hz": 1.0, "pitch": 0.05 + 0.04 * sin(t), "wing": 0.92 + 0.08 * sin(t), "wup": 0.6 * cos(t), "sweep": 0.1 * sin(t),
			"legs": "tuck", "nk": "fly", "tl": "fly", "hp": 0.1, "flare": 0.6, "jaw": 0.2, "tfan": 1.0, "tsw": 0.2 * sin(t)})
	# land: gliding in, wings flared back to brake, talons swung down, touchdown in a dust blast, wings fold
	var land := [
		{"air": 2.4, "hz": 1.0, "pitch": 0.15, "wing": 1.0, "wup": 0.2, "legs": "tuck", "nk": "fly", "tl": "fly", "flare": 0.6, "hp": 0.1, "tfan": 1.0},
		{"air": 1.7, "hz": 1.0, "pitch": 0.5, "wing": 1.0, "wup": 0.6, "sweep": -0.2, "legs": "hang", "tl": "fly", "flare": 0.6, "hp": 0.2, "tfan": 1.0},
		{"air": 0.95, "hz": 1.0, "pitch": 0.6, "wing": 1.0, "wup": -0.45, "sweep": -0.2, "legs": "hang", "tl": "hang", "flare": 0.6, "hp": 0.2, "tfan": 1.0, "dust": 0.4, "seed": 4},
		{"air": 0.3, "hz": 1.05, "pitch": 0.65, "wing": 1.0, "wup": 0.5, "legs": "hang", "flare": 0.6, "hp": 0.25, "tfan": 1.0, "dust": 0.9, "seed": 5},
		{"hz": 0.95, "pitch": 0.65, "wing": 0.8, "wup": 0.3, "flare": 0.5, "hp": 0.3, "tfan": 0.8, "sickle": 1.0, "dust": 1.0, "seed": 6},
		{"hz": 1.1, "pitch": 0.55, "wing": 0.25, "flare": 0.35, "hp": 0.2, "tfan": 0.4}]
	# dive_strike: hovering high on an upstroke (wind-up), folds into the stoop, plunges head and talons first, talons
	# strike (acid burst), rakes through with a bite, climbs away
	var dive := [
		{"air": 2.9, "hz": 1.0, "pitch": 0.3, "wing": 1.0, "wup": 0.6, "legs": "tuck", "nk": "fly", "tl": "fly", "hp": 0.2, "flare": 0.8, "jaw": 0.3, "tfan": 1.0},
		{"air": 2.6, "hz": 1.0, "pitch": -0.3, "wing": 0.6, "sweep": 0.8, "wup": 0.3, "legs": "tuck", "nk": "dive", "tl": "dive", "hp": 0.3, "flare": 1.0, "jaw": 0.6, "tfan": 0.3},
		{"air": 1.8, "hz": 1.0, "pitch": -0.45, "wing": 0.75, "sweep": 0.75, "wup": 0.25, "legs": "strike", "nk": "dive", "tl": "dive", "hp": 0.35, "jaw": 1.0, "flare": 1.0, "sickle": 1.0, "tfan": 0.2},
		{"air": 0.9, "hz": 1.0, "pitch": -0.15, "wing": 1.0, "wup": 0.6, "legs": "strike", "nk": "dive", "tl": "fly", "hp": 0.35, "jaw": 1.0, "flare": 1.0, "sickle": 1.0, "tfan": 1.0, "burst": 1.0, "seed": 1},
		{"air": 0.8, "hz": 1.0, "pitch": 0.1, "wing": 1.0, "wup": -0.4, "legs": "strike", "nk": "dive", "tl": "fly", "hp": 0.4, "jaw": 0.1, "flare": 1.0, "sickle": 1.0, "tfan": 1.0, "burst": 0.5, "venom": 0.8, "seed": 2},
		{"air": 1.6, "hz": 1.0, "pitch": 0.2, "wing": 0.95, "wup": 0.45, "legs": "tuck", "nk": "fly", "tl": "fly", "hp": 0.15, "jaw": 0.2, "flare": 0.7, "tfan": 1.0}]
	# grapple: swoops in low, talons thrown forward (wind-up), clamps the target (burst), mantles the wings over it and
	# bites, shakes it, lets go and lifts
	var grab := [
		{"air": 1.1, "hz": 1.0, "pitch": 0.3, "wing": 1.0, "wup": 0.45, "legs": "tuck", "nk": "fly", "tl": "fly", "hp": 0.2, "flare": 0.8, "jaw": 0.3, "tfan": 1.0},
		{"air": 0.7, "hz": 0.98, "pitch": 0.5, "wing": 1.0, "wup": 0.65, "legs": "strike", "nk": "dive", "tl": "fly", "hp": 0.4, "flare": 1.0, "jaw": 0.6, "sickle": 1.0, "tfan": 1.0},
		{"air": 0.4, "hz": 0.95, "pitch": 0.35, "wing": 1.0, "mantle": 0.3, "wup": 0.35, "legs": "grab", "nk": "dive", "tl": "fly", "hp": 0.5, "jaw": 1.0, "flare": 1.0, "sickle": 1.0, "tfan": 1.0, "burst": 1.0, "seed": 1},
		{"air": 0.4, "hz": 0.95, "pitch": 0.35, "wing": 1.0, "mantle": 0.6, "wup": 0.3, "legs": "grab", "nk": "dive", "tl": "fly", "hp": 0.55, "jaw": 0.05, "flare": 1.0, "sickle": 1.0, "tfan": 1.0, "venom": 0.8, "hy": 0.2, "seed": 2},
		{"air": 0.45, "hz": 0.95, "pitch": 0.3, "wing": 1.0, "mantle": 0.5, "wup": 0.15, "legs": "grab", "nk": "dive", "tl": "fly", "hp": 0.5, "jaw": 0.8, "flare": 1.0, "sickle": 1.0, "tfan": 1.0, "hy": -0.3},
		{"air": 0.8, "hz": 1.0, "pitch": 0.35, "wing": 1.0, "wup": 0.5, "legs": "hang", "nk": "fly", "tl": "fly", "hp": 0.2, "jaw": 0.3, "flare": 0.7, "tfan": 1.0}]
	# storm_shriek: rises into a hover, wings drawn up and head pulled back (wind-up), wings flung open, the shriek
	# rolls out as acid shock rings that spread and fade
	var shriek := [
		{"air": 1.2, "hz": 1.0, "pitch": 0.7, "wing": 1.0, "wup": 0.5, "legs": "hang", "tl": "hang", "flare": 0.7, "hp": 0.2, "tfan": 1.0},
		{"air": 1.7, "hz": 1.0, "pitch": 0.85, "wing": 0.9, "wup": 0.85, "sweep": -0.4, "legs": "hang", "nk": "tuck", "tl": "hang", "hp": 0.3, "jaw": 0.4, "flare": 0.9, "tfan": 1.0, "sickle": 1.0},
		{"air": 1.9, "hz": 1.0, "pitch": 0.95, "wing": 1.0, "wup": 0.55, "sweep": -0.15, "legs": "hang", "nk": "shriek", "tl": "hang", "hp": -0.45, "jaw": 1.0, "flare": 1.0, "rings": 0.35, "tfan": 1.0, "sickle": 1.0},
		{"air": 1.9, "hz": 1.0, "pitch": 0.95, "wing": 1.0, "wup": 0.45, "sweep": -0.15, "legs": "hang", "nk": "shriek", "tl": "hang", "hp": -0.45, "jaw": 1.0, "flare": 1.0, "rings": 0.75, "tfan": 1.0, "sickle": 1.0},
		{"air": 1.9, "hz": 1.0, "pitch": 0.95, "wing": 1.0, "wup": 0.35, "sweep": -0.15, "legs": "hang", "nk": "shriek", "tl": "hang", "hp": -0.45, "jaw": 1.0, "flare": 1.0, "rings": 1.1, "tfan": 1.0, "sickle": 1.0},
		{"air": 1.7, "hz": 1.0, "pitch": 0.85, "wing": 1.0, "wup": 0.55, "legs": "hang", "nk": "shriek", "tl": "hang", "hp": -0.2, "jaw": 0.5, "flare": 0.8, "rings": 1.45, "tfan": 1.0}]
	# wing_shield: the wings wrap forward and down round the body, head tucked behind them, frill flared; holds
	var sh: Array = []
	for j in 4:
		var t := minf(1.0, j / 2.0)
		sh.append({"wing": lerpf(0.0, 0.55, t), "mantle": 1.25 * t, "wup": -0.95 * t, "nk": "tuck" if j >= 2 else "perch", "hp": lerpf(0.2, 0.45, t),
			"flare": lerpf(0.3, 1.0, t), "jaw": 0.4 * t, "tfan": lerpf(0.3, 0.8, t), "tsw": 0.6 * t})
	# feral (network cut): thrashing wild on the ground, wings flailing, frill flared, jaws snapping, eyes blazing
	var fer: Array = []
	var necks := ["shriek", "dive", "perch", "shriek", "dive", "perch"]
	for j in 6:
		var t := TAU * j / 6.0
		var snap := j % 2 == 0
		fer.append({"air": 0.35 if j == 2 else 0.0, "hz": 1.05 + 0.06 * sin(2.0 * t), "pitch": 0.55 + 0.15 * sin(t), "roll": 0.12 * sin(t + 0.5),
			"wing": 0.8 + 0.2 * sin(2.0 * t), "wup": 0.75 * sin(t + 1.0), "sweep": 0.3 * sin(t), "nk": necks[j], "hy": 0.5 * sin(t), "hp": 0.2,
			"jaw": 1.0 if snap else 0.1, "flare": 1.0, "tongue": 0.0 if snap else 0.7, "tsw": 1.0 * sin(t + 1.5), "tfan": 1.0, "sickle": 1.0,
			"glow": 1.6, "venom": 0.8 if snap else 0.0, "dust": 0.5, "seed": 11 + j})
	# death: struck (rears, wings flung up, jaws split), staggers, collapses forward, crashes rolled onto its side with
	# the torn wings sprawled, still; eyes fade
	var death := [
		{"hz": 1.15, "pitch": 0.9, "wing": 1.0, "wup": 0.6, "nk": "shriek", "hp": -0.3, "jaw": 0.9, "flare": 0.9, "tfan": 1.0, "glow": 1.0},
		{"hz": 1.0, "pitch": 0.45, "roll": 0.1, "wing": 0.85, "wup": 0.1, "hp": 0.1, "jaw": 0.6, "flare": 0.6, "tfan": 0.8, "tsw": 0.3, "glow": 0.8},
		{"hz": 0.72, "pitch": 0.15, "roll": 0.22, "wing": 0.75, "wup": -0.1, "nk": "tuck", "hp": 0.3, "jaw": 0.5, "flare": 0.4, "tfan": 0.6, "tsw": 0.5, "glow": 0.55, "dust": 0.6, "seed": 21},
		{"hz": 0.48, "pitch": -0.05, "roll": 0.35, "wing": 0.75, "wup": -0.18, "nk": "dive", "hp": 0.3, "jaw": 0.3, "flare": 0.2, "tfan": 0.4, "tsw": 0.6, "glow": 0.3, "dust": 0.9, "seed": 22},
		{"hz": 0.44, "pitch": -0.08, "roll": 0.4, "wing": 0.75, "wup": -0.2, "nk": "dive", "hp": 0.35, "jaw": 0.25, "flare": 0.1, "tfan": 0.3, "tsw": 0.6, "glow": 0.1},
		{"hz": 0.44, "pitch": -0.08, "roll": 0.4, "wing": 0.75, "wup": -0.2, "nk": "dive", "hp": 0.35, "jaw": 0.25, "flare": 0.05, "tfan": 0.3, "tsw": 0.6, "glow": 0.0}]
	return {
		"perch": {"kind": "idle", "fps": 4, "loop": true, "frames": perch},
		"takeoff": {"kind": "move", "fps": 9, "loop": false, "frames": to},
		"fly": {"kind": "move", "fps": 10, "loop": true, "frames": fly},
		"land": {"kind": "move", "fps": 9, "loop": false, "frames": land},
		"dive_strike": {"kind": "attack", "fps": 10, "loop": false, "frames": dive},
		"grapple": {"kind": "attack", "fps": 9, "loop": false, "frames": grab},
		"storm_shriek": {"kind": "signature", "fps": 8, "loop": false, "frames": shriek},
		"wing_shield": {"kind": "defense", "fps": 7, "loop": false, "frames": sh},
		"feral": {"kind": "feral", "fps": 10, "loop": true, "frames": fer},
		"death": {"kind": "death", "fps": 7, "loop": false, "frames": death},
	}


static func poses() -> Dictionary:
	return {
		"perch": {"wing": 0.0, "flare": 0.3, "jaw": 0.0, "tongue": 0.6, "hp": 0.2, "tfan": 0.3},
		"dive": {"air": 2.4, "hz": 1.0, "pitch": -0.45, "wing": 0.75, "sweep": 0.75, "wup": 0.25, "legs": "strike", "nk": "dive", "tl": "dive", "hp": 0.35, "jaw": 1.0, "flare": 1.0, "sickle": 1.0, "tfan": 0.2},
		"grapple": {"air": 0.4, "hz": 0.95, "pitch": 0.35, "wing": 1.0, "mantle": 0.45, "wup": 0.35, "legs": "grab", "nk": "dive", "tl": "fly", "hp": 0.5, "jaw": 1.0, "flare": 1.0, "sickle": 1.0, "tfan": 1.0},
		"shriek": {"air": 1.9, "hz": 1.0, "pitch": 0.95, "wing": 1.0, "wup": 0.55, "sweep": -0.15, "legs": "hang", "nk": "shriek", "tl": "hang", "hp": -0.45, "jaw": 1.0, "flare": 1.0, "rings": 1.0, "tfan": 1.0, "sickle": 1.0},
		"glide": {"air": 3.0, "hz": 1.0, "pitch": 0.05, "wing": 1.0, "legs": "tuck", "nk": "fly", "tl": "fly", "hp": 0.1, "flare": 0.6, "jaw": 0.2, "tfan": 1.0},
		"shield": {"wing": 0.55, "mantle": 1.25, "wup": -0.95, "nk": "tuck", "hp": 0.45, "flare": 1.0, "jaw": 0.4, "tfan": 0.8, "tsw": 0.6},
	}
