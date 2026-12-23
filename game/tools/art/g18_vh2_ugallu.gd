extends RefCounted
## G18 Vhessar v2 war-beast: UGALLU, the frilled pack-raptor (~2.5 m). SPEC_v2 row + Q12 A: one serpent bloodline,
## the Ugallu silhouette kept (upright digitigrade lion-demon hunter) with a bone-spined ruff where the lion mane
## was, long claws, released in packs; NO horns. Look direction from the approved Shedu redesign 2 (12:52): horror
## war-beast, darkened venom palette, jagged bone plates, scars, layered fangs. Team colour = war-painted shoulder
## plates and cloth strips. v1 sets kept: idle, run, claw, pack_leap, storm_howl (now the storm hiss), crouch.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const G = preload("res://tools/art/g18_vh2_gear.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")
const B = preload("res://tools/art/g18_vh2_beasts_a_lib.gd")

const SPRITE_CANVAS := Vector2i(56, 48)
const NAME := "Ugallu"
const SIZE_M := 4.0
const CELL := Vector2i(84, 82)
const PIV := Vector2(42, 62)

# torso along the leaning spine (body frame: x up the spine from the hips, z dorsal): [x, z, across r, dorsal r]
const TORSO := [[-0.25, 0.0, 0.22, 0.22], [0.05, 0.0, 0.28, 0.27], [0.35, -0.01, 0.2, 0.21], [0.65, 0.02, 0.29, 0.31],
	[0.9, 0.0, 0.33, 0.27], [1.05, -0.05, 0.17, 0.17]]


static func tor(x: float) -> Vector4:
	var xx := clampf(x, -0.25, 1.05)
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


static func v3(a: Dictionary, k: String, d: Vector3) -> Vector3:
	if not a.has(k):
		return d
	var arr: Array = a[k]
	return Vector3(float(arr[0]), float(arr[1]), float(arr[2]))


## Long clawed arm: shoulder sh, hand target hd (world), claw direction cd (world), side sd.
static func claw_arm(lp: Dictionary, Tw: Dictionary, T: Dictionary, sh: Vector3, hd: Vector3, cd: Vector3, sd: float, spread: float) -> void:
	var up := Vector3(0, 0, 1)
	var side := M.wdir(T, Vector3(0, 1, 0)) * sd
	var fwd := M.wdir(T, Vector3(1, 0, 0))
	var bone: Array = K.rp(K.BONE_Y)
	var bone_s: Array = K.rp(K.BONE_S)
	var el := K.ik(sh, hd, 0.5, 0.47, -fwd + side * 0.7 - up * 0.2)
	K.blob(lp, Tw, sh, Vector3(0.18, 0.15, 0.17), K.rp(K.SKIN_K), float(T.yaw))
	K.tube(lp, Tw, [sh, sh.lerp(el, 0.5), el], [Vector2(0.14, 0.15), Vector2(0.12, 0.13), Vector2(0.08, 0.09)], up, B.grim_col(0.0), 8, 2)
	K.tube(lp, Tw, [el, el.lerp(hd, 0.5), hd], [Vector2(0.085, 0.09), Vector2(0.075, 0.075), Vector2(0.055, 0.05)], up, B.grim_col(0.0), 8, 2)
	var fd := (hd - el).normalized()
	var ou := fd.cross(up)
	if ou.length() < 0.1:
		ou = side
	ou = ou.normalized()
	if ou.dot(side) < 0.0:
		ou = -ou
	H.spike(lp, Tw, el, el + (el - hd).normalized() * 0.22 + ou * 0.06, 0.04, bone)   # elbow spur
	for i in 2:   # forearm bone plates, jagged edge back toward the elbow
		var c := el.lerp(hd, 0.3 + 0.35 * i) + ou * 0.07
		H.shard_n(lp, Tw, c, ou + up * 0.2, -fd, H.blade(0.12, 0.24, 0.7, 300 + i + int(sd) * 3), 0.025, bone if i == 0 else bone_s)
	# hand: narrow palm, three long sickle claws and a thumb hook
	var cdn := cd.normalized()
	var cx := cdn.cross(up)
	if cx.length() < 0.1:
		cx = side
	cx = cx.normalized()
	var cdown := cx.cross(cdn).normalized()   # the side the claws curl to
	var palm := hd + cdn * 0.1
	K.tube(lp, Tw, [hd, palm], [Vector2(0.06, 0.045), Vector2(0.075, 0.035)], up, B.flat(K.SKIN_K), 6, 1)
	var fg: Array = K.rp(K.FANG)
	for t in 3:
		var o := cx * (t - 1) * (0.045 + 0.05 * spread)
		var b0 := palm + o
		var dd := (cdn + o * 2.5).normalized()
		B.hook(lp, Tw, b0, b0 + dd * 0.22 - cdown * 0.04, b0 + dd * 0.4 + cdown * 0.12, 0.028, fg)
	var tb := hd + cdn * 0.04 - cx * sd * 0.06
	B.hook(lp, Tw, tb, tb - cx * sd * 0.08 + cdn * 0.05, tb - cx * sd * 0.1 + cdn * 0.16 + cdown * 0.06, 0.022, fg)


static func build(S: Array, T: Dictionary, a: Dictionary) -> Dictionary:
	var T0 := T
	if a.has("air"):   # airborne (pack leap)
		T = M.pose(T.o, float(T.yaw), (T.pos as Vector3) + Vector3(0, 0, float(a.air)))
	var Tw := K.W(T)
	var ph := float(a.get("ph", -1.0))
	var stride := float(a.get("stride", 0.6))
	var lift := float(a.get("lift", 0.25))
	var hz := float(a.get("hz", 1.12))
	var lean := float(a.get("lean", 0.8))   # spine elevation (rad): 0 = horizontal, PI/2 = upright
	var Tb := M.sub(T, Vector3(0, 0, hz), 0.0, lean, float(a.get("roll", 0.0)))   # M4: roll (death fall, feral thrash)
	var out := {"T": Tb}
	var bone: Array = K.rp(K.BONE_Y)
	var bone_s: Array = K.rp(K.BONE_S)
	var lp := M.part(S, 1, 0.01)
	# ---- raptor legs (scaled), sickle claws raised
	var tuck := float(a.get("tuck", 0.0))
	for sd: float in [-1.0, 1.0]:
		var hip := M.wm(Tb, Vector3(0.0, sd * 0.22, -0.04))
		var g := Vector2.ZERO
		if ph >= 0.0:
			g = K.gait(ph + (0.0 if sd > 0.0 else 0.5), stride, lift)
		var fo: Vector3 = v3(a, "lf" if sd < 0.0 else "rf", Vector3(0.02 + g.x, sd * 0.28, g.y))
		var foot := M.wm(T, fo)
		if tuck > 0.0:
			foot = foot.lerp(hip + B.wv(T, Vector3(0.35, sd * 0.08, -0.62)), tuck)
		B.raptor_leg(lp, Tw, T, hip, foot, sd, 0.78, float(a.get("sickle", 0.5)), 0.72, false)
	var pt := M.part(S, 1)
	# ---- torso: gaunt, ribbed, leaning forward
	var nodes: Array = []
	var radii: Array = []
	for r: Array in TORSO:
		nodes.append(Vector3(float(r[0]), 0, float(r[1])))
		radii.append(Vector2(float(r[2]), float(r[3])))
	K.tube(pt, Tb, nodes, radii, Vector3(0, 0, 1), B.grim_col(4.0, 0.2), 12, 3)
	for sd: float in [-1.0, 1.0]:
		for i in 5:
			var x := 0.5 + 0.08 * i
			var rn: Array = []
			var rr: Array = []
			for j in 5:
				rn.append(surf(x - 0.06 * j / 4.0, sd * lerpf(0.5, 2.3, j / 4.0), 1.0))
				rr.append(Vector2(0.022, 0.022))
			K.tube(pt, Tb, rn, rr, Vector3(1, 0, 0), B.flat(K.SKIN_D2), 5, 1)
		for i in 2:   # scars
			var x0 := 0.15 + 0.35 * i + 0.1 * H.rnd(i + int(sd) * 3)
			M.dline(pt, Tb, surf(x0, sd * 1.0, 1.03), surf(x0 + 0.22, sd * 1.8, 1.03), K.BELLY_P, Vector3(0, sd, 0))
			M.dline(pt, Tb, surf(x0 + 0.03, sd * 1.05, 1.03), surf(x0 + 0.25, sd * 1.82, 1.03), K.RAW, Vector3(0, sd, 0))
	for i in 4:   # jagged bone breast plates over the pale belly
		var x := 0.78 - 0.17 * i
		var c := surf(x, PI, 0.98)
		var w := 0.3 - 0.04 * i
		H.shard_n(pt, Tb, c, Vector3(0, 0, -1), Vector3(-1, 0, 0), H.blade(w, 0.24, 0.6, 390 + i), 0.04, bone_s if i % 2 == 0 else bone)
		if i == 0 or i == 2:   # war-paint (team colour) daubed on the breast plates, seen from the front
			H.shard_n(pt, Tb, c + Vector3(0.01, 0, -0.035), Vector3(0, 0, -1), Vector3(-1, 0, 0), H.blade(w * 0.6, 0.15, 0.6, 395 + i), 0.02, K.rp(K.CLOTH), {"team": true})
	# ---- neck and head (neck built in the level ground frame from the top of the spine)
	var p := lean
	var nr := Vector3(0, 0, hz) + Vector3(1.0 * cos(p) + 0.02 * sin(p), 0, 1.0 * sin(p) - 0.02 * cos(p))
	var nk := float(a.get("nk", 0.0))
	var nup := float(a.get("nup", 0.0))
	var n1 := nr + Vector3(0.16 + 0.12 * nk - 0.05 * nup, 0, 0.12 + 0.12 * nup - 0.05 * nk)
	var n2 := nr + Vector3(0.32 + 0.25 * nk - 0.14 * nup, 0, 0.14 + 0.3 * nup - 0.08 * nk)
	var nsp: Array = K.tube(pt, T, [nr - Vector3(0.12 * cos(p), 0, 0.12 * sin(p)), nr, n1, n2], [Vector2(0.2, 0.2), Vector2(0.16, 0.17), Vector2(0.13, 0.13), Vector2(0.12, 0.11)], Vector3(0, 0, 1), B.grim_col(6.0), 9, 3)
	var nd := (n2 - n1).normalized()
	var Th := M.sub(T, n2 + nd * 0.04, float(a.get("hy", 0.0)), -float(a.get("hp", 0.1)))
	out["Th"] = Th
	out["focus"] = M.wm(Th, Vector3(0.12, 0, 0.02))
	# the ruff: a near-full ring of bone spines with torn membrane where the lion mane was
	var vh: Dictionary = B.viper_head(M.part(S, 1, 0.05), Th, Tw, 0.55, float(a.get("jaw", 0.0)), float(a.get("flare", 0.55)), float(a.get("tongue", 0.0)), 15, 1.45, 9, Vector2(2.55, 2.95),
		float(a.get("glow", 1.0)), S)
	var ap := M.part(S, 1, 0.03)
	var nP: Array = nsp[0]
	var nR: Array = nsp[1]
	B.crest(ap, T, nP, nR, Vector3(0, 0, 1), 1, nP.size() - 3, 2, 0.1, 0.2, 320, 0.4)
	# ---- dorsal crest down the spine
	for i in 8:
		var x := 0.95 - 0.15 * i
		var c := surf(x, 0.0, 0.95)
		var big := 1.0 - absf(x - 0.75) * 0.5
		H.shard_n(ap, Tb, c, Vector3(0, 1, 0), Vector3(-0.6, 0, 1).normalized(), H.blade(0.18 * big, 0.36 * big, 0.6, 340 + i), 0.035, bone if i % 2 == 0 else bone_s)
	# ---- arms
	var cl: Array = K.rp(K.CLOTH)
	var tk := 1.0 if K.HD else 1.35   # M4: team paint and strips a little bigger at 1x so the team colour reads (brief: thicken at 1x)
	for sd: float in [-1.0, 1.0]:
		var sh := M.wm(Tb, Vector3(0.86, sd * 0.3, -0.06))
		var k := "lh" if sd < 0.0 else "rh"
		var hd := M.wm(T, v3(a, k, Vector3(0.62, sd * 0.36, 0.92)))
		var cd := B.wv(T, v3(a, k + "c", Vector3(0.5, sd * 0.1, -1.0)))
		claw_arm(lp, Tw, T, sh, hd, cd, sd, float(a.get("spread", 0.3)))
		# war-painted shoulder plates (team colour) over a bone plate
		var sc := surf(0.86, sd * 1.05, 1.08)
		var nrm := (sc - Vector3(sc.x, 0, tor(sc.x).y)).normalized()
		H.shard_n(ap, Tb, sc, nrm, Vector3(-1, 0, 0.1), H.blade(0.3, 0.42, 0.7, 360 + int(sd)), 0.05, bone_s)
		H.shard_n(ap, Tb, sc + nrm * 0.035 + Vector3(-0.05, 0, 0), nrm, Vector3(-1, 0, 0.1), H.blade(0.2 * tk, 0.3 * tk, 0.7, 362 + int(sd)), 0.03, cl, {"team": true})
	# ---- tail: long balance tail, barbed tip
	var tsw := float(a.get("tsw", 0.0))
	var tup := float(a.get("tup", 0.0))
	var tn: Array = []
	for i in 6:
		var f := float(i) / 5.0
		tn.append(Vector3(-0.2 - 2.0 * f, tsw * f * f, hz - 0.02 - 0.35 * sin(f * 2.2) + (0.6 * tup + 0.1) * f * f))
	var tsp: Array = K.tube(pt, T, tn, [Vector2(0.2, 0.21), Vector2(0.15, 0.16), Vector2(0.11, 0.11), Vector2(0.08, 0.08), Vector2(0.055, 0.055), Vector2(0.03, 0.03)], Vector3(0, 0, 1), B.grim_col(8.0, 0.3), 8, 3)
	var tP: Array = tsp[0]
	B.crest(ap, T, tP, tsp[1], Vector3(0, 0, 1), 1, tP.size() - 3, 2, 0.09, 0.18, 380, 0.5)
	var te: Vector3 = tn[5]
	var tdir: Vector3 = (te - (tn[4] as Vector3)).normalized()
	for k2 in 3:
		H.spike(ap, T, te - tdir * 0.05, te + (tdir + Vector3(0, (k2 - 1) * 0.6, 0.25 * (1 - absf(k2 - 1)))).normalized() * 0.22, 0.03, bone)
	# ---- team cloth: torn strips front and back of the hips (seen from every side)
	var hipf := M.wm(Tb, surf(0.1, PI * 0.82, 1.02))
	B.cloth(ap, Tw, hipf, B.wv(T, Vector3(0.15, 0, -1)), B.wv(T, Vector3(0, 1, 0)), 0.26 * tk, 0.55 * tk, 21, 3)
	var hipb := M.wm(T, Vector3(-0.24, 0, hz + 0.18))
	B.cloth(ap, Tw, hipb, B.wv(T, Vector3(-0.35, 0, -1)), B.wv(T, Vector3(0, 1, 0)), 0.3 * tk, 0.6 * tk, 23, 3)
	# ---- storm hiss: a mist of venom spat from the jaws
	var mist := float(a.get("mist", 0.0))
	if mist > 0.0 and K.FX:   # M4: the mist is an effect (FX pass only)
		var m0 := M.wm(Th, Vector3(0.45, 0, -0.05))
		var md := M.wdir(Th, Vector3(1, 0, -0.15))
		for k2 in 14:
			var u := float(k2) / 13.0
			var off := Vector3(0, sin(k2 * 2.7) * 0.5 * u, cos(k2 * 1.9) * 0.35 * u)
			var q0 := m0 + md * (0.25 + 1.3 * u) * mist + off
			B.drop(ap, Tw, q0, q0 + md * 0.12, 0.035 * (1.0 - 0.4 * u))
	_fx(S, T0, Tw, Th, vh, a)
	return out


## M4 effects (FX pass only). slash: claw trail arc (sign = which hand); rings: storm-hiss sonic rings from the jaws;
## burst: acid impact at the hands (pack leap landing); venom: spray from the fangs; dust: earth kicked up.
static func _fx(S: Array, T0: Dictionary, Tw: Dictionary, Th: Dictionary, hd: Dictionary, a: Dictionary) -> void:
	if not K.FX:
		return
	var sd0 := int(a.get("seed", 3))
	var fwd := M.wdir(T0, Vector3(1, 0, 0))
	var side := M.wdir(T0, Vector3(0, 1, 0))
	var sl := float(a.get("slash", 0.0))
	if sl != 0.0:
		var e2 := (Vector3(0, 0, 1) * 0.8 + side * signf(sl) * 0.6).normalized()
		B.fx_arc(S, Tw, M.wm(T0, Vector3(0.55, 0, 1.05)), fwd, e2, 0.95, -1.4, 1.1, 0.05 * absf(sl), K.ACID)
	var rg := float(a.get("rings", 0.0))
	if rg > 0.0:
		var m0 := M.wm(Th, Vector3(0.45, 0, -0.05))
		var md := M.wdir(Th, Vector3(1, 0, -0.1))
		var e1 := md.cross(Vector3(0, 0, 1)).normalized()
		var e2 := e1.cross(md).normalized()
		for i in 3:
			var d := (0.35 + 0.55 * i) * rg
			B.fx_arc(S, Tw, m0 + md * d, e1, e2, 0.18 + 0.28 * i * rg, 0.0, TAU, 0.035 - 0.006 * i, K.ACID if i % 2 == 0 else K.ACID_D)
	var bu := float(a.get("burst", 0.0))
	if bu > 0.0:
		B.fx_burst(S, Tw, M.wm(T0, Vector3(1.2, 0, 0.2)), 0.8 * bu, 601 + sd0, 7)
	var vn := float(a.get("venom", 0.0))
	if vn > 0.0:
		var tips: Array = hd.tips
		for i in tips.size():
			B.fx_venom(S, Tw, tips[i], M.wdir(Th, Vector3(1, 0, -0.3)), 3, 0.6 * vn, 61 + i * 5 + sd0)
	var dust := float(a.get("dust", 0.0))
	if dust > 0.0:
		for p: Vector3 in [Vector3(0.1, 0.3, 0), Vector3(0.1, -0.3, 0)]:
			B.fx_dust(S, Tw, M.wm(T0, p), 0.35 * dust, sd0 * 11 + int(p.y * 5.0), 5, -fwd * 0.6, 0.5 * dust)


static func sets() -> Dictionary:
	var idle: Array = []
	for j in 4:
		var t := TAU * j / 4.0
		idle.append({"flare": 0.45 + 0.12 * sin(t), "tongue": [0.0, 0.7, 0.1, 0.8][j], "hp": 0.15 + 0.04 * sin(t), "tsw": 0.2 + 0.2 * sin(t),
			"hz": 1.12 + 0.02 * sin(t), "lean": 0.8 + 0.03 * sin(t), "hy": 0.12 * sin(t + 1.0),
			"rh": [0.62, 0.36, 0.92 + 0.03 * sin(t)], "lh": [0.62, -0.36, 0.92 + 0.03 * sin(t)]})
	var run: Array = []
	for j in 8:
		var t := TAU * j / 8.0
		run.append({"ph": j / 8.0, "stride": 1.0, "lift": 0.35, "hz": 1.06 + 0.05 * cos(2.0 * t), "lean": 0.5, "flare": 0.55, "hp": 0.25,
			"nk": 0.3, "tsw": 0.3 * sin(t), "tup": 0.25, "tongue": 0.0,
			"rh": [0.7 - 0.22 * sin(t), 0.36, 0.85 + 0.08 * cos(t)], "lh": [0.7 + 0.22 * sin(t), -0.36, 0.85 - 0.08 * cos(t)]})
	# claw: ready; wind-up (lunges, right claws cocked high, ruff up); right rake down and across (trail); left rakes
	# (trail); follow-through; recover
	var claw := [
		{"flare": 0.6, "hp": 0.15, "lean": 0.75, "spread": 0.5},
		{"lean": 0.55, "hz": 1.0, "flare": 0.95, "jaw": 0.8, "hp": 0.1, "nk": 0.6, "spread": 1.0, "sickle": 1.0,
			"rh": [0.05, 0.85, 2.2], "rhc": [0.4, 0.5, 1.0], "lh": [1.05, -0.3, 1.05], "lhc": [1.0, 0.1, -0.3], "lf": [0.55, -0.3, 0.0], "rf": [-0.45, 0.3, 0.0], "tsw": -0.5, "tup": 0.4},
		{"lean": 0.45, "hz": 0.98, "flare": 1.0, "jaw": 1.0, "hp": 0.15, "nk": 0.8, "spread": 1.0, "sickle": 1.0, "slash": 1.0,
			"rh": [1.2, -0.25, 0.55], "rhc": [0.5, -0.6, -0.9], "lh": [0.3, -0.5, 1.2], "lhc": [0.6, -0.2, 0.6], "lf": [0.55, -0.3, 0.0], "rf": [-0.45, 0.3, 0.0], "tsw": 0.5, "tup": 0.3},
		{"lean": 0.45, "hz": 0.98, "flare": 1.0, "jaw": 0.6, "hp": 0.15, "nk": 0.8, "spread": 1.0, "sickle": 1.0, "slash": -1.0,
			"rh": [0.4, 0.5, 0.8], "rhc": [0.2, 0.5, -1.0], "lh": [1.2, 0.25, 0.6], "lhc": [0.5, 0.6, -0.9], "lf": [0.55, -0.3, 0.0], "rf": [-0.45, 0.3, 0.0], "tsw": -0.4, "tup": 0.3},
		{"lean": 0.55, "hz": 1.02, "flare": 0.8, "jaw": 0.3, "hp": 0.15, "nk": 0.4, "spread": 0.7, "slash": -0.4,
			"rh": [0.5, 0.45, 0.8], "lh": [0.9, 0.1, 0.7], "lf": [0.3, -0.3, 0.0], "tsw": -0.2},
		{"flare": 0.55, "hp": 0.15, "lean": 0.75, "spread": 0.4}]
	# pack_leap: crouch (wind-up), spring, airborne with all claws forward and legs tucked, drop, claws slam down with an
	# acid burst and dust, recover
	var leap := [
		{"lean": 0.45, "hz": 0.78, "flare": 0.8, "jaw": 0.3, "hp": 0.3, "nk": 0.2, "sickle": 1.0, "rh": [0.3, 0.4, 0.7], "lh": [0.3, -0.4, 0.7], "tsw": 0.3, "dust": 0.3, "seed": 1},
		{"air": 0.45, "lean": 0.3, "hz": 1.1, "flare": 1.0, "jaw": 0.7, "hp": 0.25, "nk": 0.7, "tuck": 0.5, "spread": 1.0, "sickle": 1.0,
			"rh": [1.0, 0.4, 1.3], "rhc": [1.0, 0.0, 0.0], "lh": [1.0, -0.4, 1.3], "lhc": [1.0, 0.0, 0.0], "tup": 0.4, "dust": 0.8, "seed": 2},
		{"air": 1.0, "lean": 0.35, "hz": 1.05, "flare": 1.0, "jaw": 1.0, "hp": 0.25, "nk": 1.0, "tuck": 1.0, "spread": 1.0, "sickle": 1.0,
			"rh": [1.15, 0.38, 1.25], "rhc": [1.0, 0.0, -0.4], "lh": [1.15, -0.38, 1.25], "lhc": [1.0, 0.0, -0.4], "tup": 0.6},
		{"air": 0.45, "lean": 0.3, "hz": 1.05, "flare": 1.0, "jaw": 1.0, "hp": 0.35, "nk": 1.0, "tuck": 0.6, "spread": 1.0, "sickle": 1.0,
			"rh": [1.3, 0.35, 0.95], "rhc": [0.8, 0.0, -0.8], "lh": [1.3, -0.35, 0.95], "lhc": [0.8, 0.0, -0.8], "tup": 0.5},
		{"lean": 0.3, "hz": 0.8, "flare": 1.0, "jaw": 0.2, "hp": 0.4, "nk": 0.8, "spread": 1.0, "sickle": 1.0, "rh": [1.25, 0.3, 0.15], "rhc": [0.6, 0.0, -1.0],
			"lh": [1.25, -0.3, 0.15], "lhc": [0.6, 0.0, -1.0], "tup": 0.3, "burst": 1.0, "venom": 0.6, "dust": 1.0, "seed": 3},
		{"lean": 0.6, "hz": 1.02, "flare": 0.7, "jaw": 0.2, "hp": 0.2, "nk": 0.3, "rh": [0.7, 0.36, 0.8], "lh": [0.7, -0.36, 0.8], "tsw": 0.2}]
	# storm_howl (id kept; shows the approved storm hiss): head drawn down, ruff bristling (wind-up); rears up, arms
	# spread; hisses a venom mist with sonic rings; the mist carries further; recover
	var howl := [
		{"flare": 0.5, "hp": 0.15, "lean": 0.8},
		{"lean": 0.9, "hz": 1.05, "flare": 0.85, "jaw": 0.3, "hp": 0.45, "nup": -0.3, "nk": -0.2, "rh": [0.45, 0.3, 1.1], "lh": [0.45, -0.3, 1.1], "tsw": -0.3},
		{"lean": 1.15, "hz": 1.2, "flare": 1.0, "jaw": 0.7, "hp": -0.45, "nup": 0.9, "spread": 1.0, "rh": [0.25, 0.85, 1.5], "rhc": [0.2, 1.0, 0.4], "lh": [0.25, -0.85, 1.5], "lhc": [0.2, -1.0, 0.4], "tsw": 0.3, "tup": 0.3},
		{"lean": 1.2, "hz": 1.22, "flare": 1.0, "jaw": 1.0, "hp": -0.55, "nup": 1.0, "mist": 1.0, "rings": 0.7, "spread": 1.0,
			"rh": [0.25, 0.85, 1.55], "rhc": [0.2, 1.0, 0.4], "lh": [0.25, -0.85, 1.55], "lhc": [0.2, -1.0, 0.4], "tsw": 0.4, "tup": 0.3},
		{"lean": 1.2, "hz": 1.22, "flare": 1.0, "jaw": 0.9, "hp": -0.5, "nup": 1.0, "mist": 1.4, "rings": 1.1, "spread": 1.0,
			"rh": [0.3, 0.8, 1.5], "rhc": [0.2, 1.0, 0.4], "lh": [0.3, -0.8, 1.5], "lhc": [0.2, -1.0, 0.4], "tsw": 0.5, "tup": 0.3},
		{"lean": 0.85, "hz": 1.12, "flare": 0.6, "jaw": 0.2, "hp": 0.1, "nup": 0.2, "tsw": 0.2}]
	# crouch: drops low, arms across the face, ruff bristled; holds
	var cr: Array = []
	var cp := {"lean": 0.65, "hz": 0.82, "flare": 1.0, "jaw": 0.5, "hp": 0.45, "nk": -0.3, "tongue": 0.4, "rh": [0.75, -0.12, 1.35], "rhc": [0.2, -1.0, 0.5],
		"lh": [0.72, 0.14, 1.2], "lhc": [0.2, 1.0, 0.6], "tsw": 0.9}
	for j in 4:
		var t := minf(1.0, j / 2.0)
		var f := {"lean": lerpf(0.8, 0.65, t), "hz": lerpf(1.12, 0.82, t), "flare": lerpf(0.45, 1.0, t), "jaw": 0.5 * t, "hp": lerpf(0.15, 0.45, t),
			"nk": -0.3 * t, "tongue": 0.4 if j == 3 else 0.0, "tsw": 0.9 * t}
		for k in ["rh", "lh"]:
			var d0: Array = [0.62, 0.36 if k == "rh" else -0.36, 0.92]
			var d1: Array = cp[k]
			f[k] = [lerpf(d0[0], d1[0], t), lerpf(d0[1], d1[1], t), lerpf(d0[2], d1[2], t)]
			var c0: Array = [0.5, 0.1 if k == "rh" else -0.1, -1.0]
			var c1: Array = cp[k + "c"]
			f[k + "c"] = [lerpf(c0[0], c1[0], t), lerpf(c0[1], c1[1], t), lerpf(c0[2], c1[2], t)]
		cr.append(f)
	# feral (network cut): thrashing wild, ruff flared, jaws snapping, claws flailing, eyes blazing
	var fer: Array = []
	for j in 6:
		var t := TAU * j / 6.0
		var snap := j % 2 == 0
		var hi := j % 3 == 0
		fer.append({"lean": 0.85 + 0.25 * sin(t), "hz": 1.08 + 0.05 * sin(2.0 * t), "roll": 0.12 * sin(t + 0.5), "flare": 1.0, "jaw": 1.0 if snap else 0.15,
			"hp": 0.1 + 0.25 * cos(t), "hy": 0.5 * sin(t), "nk": 0.4 * sin(2.0 * t), "spread": 1.0, "sickle": 1.0, "tsw": 1.0 * sin(t + 1.5), "tup": 0.4 + 0.3 * sin(t),
			"rh": [0.5 + 0.5 * sin(t), 0.6, 1.0 + 0.7 * cos(t)], "rhc": [0.5, 0.4, -0.8 + 1.4 * sin(t)], "lh": [0.5 - 0.5 * sin(t), -0.6, 1.0 - 0.7 * cos(t)],
			"lhc": [0.5, -0.4, -0.8 - 1.4 * sin(t)], "glow": 1.6, "venom": 0.8 if snap else 0.0, "slash": (1.0 if j == 1 else (-1.0 if j == 4 else 0.0)),
			"mist": 0.5 if j == 3 else 0.0, "dust": 0.4, "seed": 11 + j})
	# death: hit recoil (head thrown back), stagger, knees buckle, pitches forward onto the ground rolled to one side,
	# still; eyes fade
	var death := [
		{"lean": 1.2, "hz": 1.12, "flare": 0.9, "jaw": 0.8, "hp": -0.4, "nup": 0.6, "rh": [0.2, 0.6, 1.3], "lh": [0.2, -0.6, 1.3], "tsw": 0.4, "glow": 1.0},
		{"lean": 0.95, "hz": 0.95, "roll": 0.1, "flare": 0.6, "jaw": 0.6, "hp": 0.1, "rh": [0.5, 0.5, 0.8], "lh": [0.4, -0.5, 0.9], "tsw": 0.6, "glow": 0.8},
		{"lean": 0.55, "hz": 0.68, "roll": 0.2, "flare": 0.4, "jaw": 0.5, "hp": 0.3, "nup": -0.3, "rh": [0.9, 0.45, 0.4], "lh": [0.8, -0.5, 0.5], "tsw": 0.8, "glow": 0.55, "dust": 0.5, "seed": 21},
		{"lean": 0.15, "hz": 0.42, "roll": 0.35, "flare": 0.2, "jaw": 0.3, "hp": 0.4, "nup": -0.8, "nk": 0.2, "rh": [1.2, 0.5, 0.08], "rhc": [1.0, 0.3, -0.1], "lh": [1.15, -0.55, 0.1], "lhc": [1.0, -0.3, -0.1], "tsw": 0.9, "glow": 0.3, "dust": 0.9, "seed": 22},
		{"lean": 0.08, "hz": 0.38, "roll": 0.42, "flare": 0.1, "jaw": 0.25, "hp": 0.45, "nup": -0.9, "nk": 0.2, "rh": [1.25, 0.55, 0.06], "rhc": [1.0, 0.3, -0.1], "lh": [1.2, -0.6, 0.08], "lhc": [1.0, -0.3, -0.1], "tsw": 0.95, "glow": 0.1},
		{"lean": 0.08, "hz": 0.38, "roll": 0.42, "flare": 0.05, "jaw": 0.25, "hp": 0.45, "nup": -0.9, "nk": 0.2, "rh": [1.25, 0.55, 0.06], "rhc": [1.0, 0.3, -0.1], "lh": [1.2, -0.6, 0.08], "lhc": [1.0, -0.3, -0.1], "tsw": 0.95, "glow": 0.0}]
	return {
		"idle": {"kind": "idle", "fps": 4, "loop": true, "frames": idle},
		"run": {"kind": "move", "fps": 12, "loop": true, "frames": run},
		"claw": {"kind": "attack", "fps": 11, "loop": false, "frames": claw},
		"pack_leap": {"kind": "attack", "fps": 10, "loop": false, "frames": leap},
		"storm_howl": {"kind": "signature", "fps": 8, "loop": false, "frames": howl},
		"crouch": {"kind": "defense", "fps": 8, "loop": false, "frames": cr},
		"feral": {"kind": "feral", "fps": 10, "loop": true, "frames": fer},
		"death": {"kind": "death", "fps": 7, "loop": false, "frames": death},
	}


static func poses() -> Dictionary:
	return {
		"neutral": {"flare": 0.45, "jaw": 0.0, "tongue": 0.6, "hp": 0.15, "tsw": 0.2},
		"claw": {"lean": 0.55, "hz": 1.0, "flare": 0.95, "jaw": 0.8, "hp": 0.1, "nk": 0.6, "spread": 1.0, "sickle": 1.0,
			"rh": [0.05, 0.85, 2.2], "rhc": [0.4, 0.5, 1.0], "lh": [1.05, -0.3, 1.05], "lhc": [1.0, 0.1, -0.3],
			"lf": [0.55, -0.3, 0.0], "rf": [-0.45, 0.3, 0.0], "tsw": -0.5, "tup": 0.4},
		"pack_leap": {"air": 1.0, "lean": 0.35, "hz": 1.05, "flare": 1.0, "jaw": 1.0, "hp": 0.25, "nk": 1.0, "tuck": 1.0, "spread": 1.0, "sickle": 1.0,
			"rh": [1.15, 0.38, 1.25], "rhc": [1.0, 0.0, -0.4], "lh": [1.15, -0.38, 1.25], "lhc": [1.0, 0.0, -0.4], "tup": 0.6},
		"storm_hiss": {"lean": 1.2, "hz": 1.22, "flare": 1.0, "jaw": 1.0, "hp": -0.55, "nup": 1.0, "mist": 1.0, "spread": 1.0,
			"rh": [0.25, 0.85, 1.55], "rhc": [0.2, 1.0, 0.4], "lh": [0.25, -0.85, 1.55], "lhc": [0.2, -1.0, 0.4], "tsw": 0.4, "tup": 0.3},
		"crouch": {"lean": 0.65, "hz": 0.82, "flare": 1.0, "jaw": 0.5, "hp": 0.45, "nk": -0.3, "tongue": 0.4,
			"rh": [0.75, -0.12, 1.35], "rhc": [0.2, -1.0, 0.5], "lh": [0.72, 0.14, 1.2], "lhc": [0.2, 1.0, 0.6], "tsw": 0.9},
	}
