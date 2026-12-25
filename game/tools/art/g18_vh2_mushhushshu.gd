extends RefCounted
## G18 Vhessar v2 war-beast: MUSHHUSHSHU, the hooded dragon-hound of the Ishtar Gate (~6 m nose to stinger).
## SPEC_v2 row + Q12 A: one Vhessar serpent bloodline, Mesopotamian silhouette kept (long viper neck and head, lion
## forelegs, raptor hind legs, stinger tail), a frill instead of horns, NO horns. Look direction from the approved
## Shedu redesign 2 (12:52 interview): horror war-beast, darkened venom palette, jagged bone plates, spikes, torn
## membranes, scars, layered fangs. War-fittings lighter than the Shedu (a hunter): spiked bronze collar with a
## broken leash chain, team cloth strips. v1 sets kept: idle, prowl, bite, venom_tail, gate_pounce, coil_guard.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const G = preload("res://tools/art/g18_vh2_gear.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")
const B = preload("res://tools/art/g18_vh2_beasts_a_lib.gd")

const SPRITE_CANVAS := Vector2i(100, 64)
const NAME := "Mushhushshu"
const SIZE_M := 6.7
const CELL := Vector2i(142, 104)
const PIV := Vector2(72, 68)

# torso sections in the body frame (x forward from the hips, z up): [x, z centre, across r, dorsal r]
const TORSO := [[-0.45, 0.02, 0.3, 0.3], [0.0, 0.04, 0.38, 0.4], [0.6, 0.0, 0.3, 0.34], [1.15, 0.04, 0.38, 0.46],
	[1.6, 0.12, 0.38, 0.44], [1.95, 0.3, 0.28, 0.3]]
const NECK_REST := [Vector3(1.75, 0, 0.2), Vector3(2.25, 0, 0.55), Vector3(2.5, 0, 0.95), Vector3(2.5, 0, 1.28), Vector3(2.78, 0, 1.38)]
const NECK_STRIKE := [Vector3(1.75, 0, 0.2), Vector3(2.25, 0, 0.32), Vector3(2.8, 0, 0.36), Vector3(3.3, 0, 0.3), Vector3(3.75, 0, 0.15)]
const NECK_COIL := [Vector3(1.75, 0, 0.2), Vector3(2.3, 0, 0.62), Vector3(2.02, 0, 1.0), Vector3(2.12, 0, 1.36), Vector3(2.5, 0, 1.48)]
const TAIL_REST := [Vector3(-0.35, 0, 0.0), Vector3(-0.9, 0, -0.3), Vector3(-1.5, 0, -0.5), Vector3(-2.05, 0, -0.45), Vector3(-2.45, 0, -0.15), Vector3(-2.6, 0, 0.3)]
const TAIL_ARCH := [Vector3(-0.35, 0, 0.05), Vector3(-0.95, 0, 0.5), Vector3(-1.15, 0, 1.25), Vector3(-0.75, 0, 1.95), Vector3(0.05, 0, 2.3), Vector3(0.75, 0, 2.15)]
const TAIL_STREAM := [Vector3(-0.35, 0, 0.0), Vector3(-0.9, 0, 0.08), Vector3(-1.5, 0, 0.15), Vector3(-2.05, 0, 0.3), Vector3(-2.5, 0, 0.55), Vector3(-2.7, 0, 0.9)]
const TAIL_R := [Vector2(0.28, 0.3), Vector2(0.22, 0.24), Vector2(0.17, 0.18), Vector2(0.13, 0.13), Vector2(0.1, 0.1), Vector2(0.08, 0.08)]


static func tor(x: float) -> Vector4:
	var xx := clampf(x, -0.45, 1.95)
	var i := 0
	while i < TORSO.size() - 2 and xx > float(TORSO[i + 1][0]):
		i += 1
	var a: Array = TORSO[i]
	var b: Array = TORSO[i + 1]
	var t := (xx - float(a[0])) / (float(b[0]) - float(a[0]))
	return Vector4(xx, lerpf(a[1], b[1], t), lerpf(a[2], b[2], t), lerpf(a[3], b[3], t))


static func surf(x: float, an: float, off := 1.0) -> Vector3:   # an: 0 spine, +PI/2 right flank, PI belly
	var r := tor(x)
	return Vector3(x, sin(an) * r.z * off, r.y + cos(an) * r.w * off)


static func blend(base: Array, others: Array, ws: Array) -> Array:
	var out: Array = []
	for i in base.size():
		var p: Vector3 = base[i]
		for j in others.size():
			var o: Array = others[j]
			var w: float = ws[j]
			p = p.lerp(o[i], w)
		out.append(p)
	return out


static func build(S: Array, T: Dictionary, a: Dictionary) -> Dictionary:
	var T0 := T
	if a.has("air"):   # airborne (gate pounce): the whole body leaves the ground
		T = M.pose(T.o, float(T.yaw), (T.pos as Vector3) + Vector3(0, 0, float(a.air)))
	var Tw := K.W(T)
	var ph := float(a.get("ph", -1.0))
	var stride := float(a.get("stride", 1.0))
	var lift := float(a.get("lift", 0.3))
	var hz := float(a.get("hz", 1.42))
	var pitch := float(a.get("pitch", 0.0))
	var Tb := M.sub(T, Vector3(0, 0, hz), 0.0, pitch, float(a.get("roll", 0.0)))
	var out := {"T": Tb}
	var bone: Array = K.rp(K.BONE_Y)
	var bone_s: Array = K.rp(K.BONE_S)
	var brz: Array = K.rp(K.BRONZE)
	var lp := M.part(S, 1, 0.01)
	var reach := float(a.get("reach", 0.0))
	var trail := float(a.get("trail", 0.0))
	var claw := float(a.get("claw", 0.0))
	# ---- lion forelegs
	for sd: float in [-1.0, 1.0]:
		var sh := M.wm(Tb, Vector3(1.55, sd * 0.3, -0.12))
		var g := Vector2.ZERO
		if ph >= 0.0:
			g = K.gait(ph + (0.25 if sd > 0.0 else 0.75), stride, lift)
		var foot := M.wm(T, Vector3(1.68 + g.x, sd * 0.44, g.y))
		if reach > 0.0:
			foot = foot.lerp(sh + B.wv(Tb, Vector3(0.95, sd * 0.12, -0.6)), reach)
		B.lion_leg(lp, Tw, T, sh, foot, sd, 1.0, claw)
	# ---- raptor hind legs
	for sd: float in [-1.0, 1.0]:
		var hip := M.wm(Tb, Vector3(0.05, sd * 0.3, -0.08))
		var g := Vector2.ZERO
		if ph >= 0.0:
			g = K.gait(ph + (0.0 if sd > 0.0 else 0.5), stride, lift)
		var foot := M.wm(T, Vector3(-0.05 + g.x, sd * 0.4, g.y))
		if trail > 0.0:
			foot = foot.lerp(hip + B.wv(Tb, Vector3(-1.15, sd * 0.12, -0.75)), trail)
		B.raptor_leg(lp, Tw, T, hip, foot, sd, 1.0, float(a.get("sickle", 0.4)))
	var pt := M.part(S, 1)
	# ---- torso: lean, gaunt waist, deep ribcage
	var nodes: Array = []
	var radii: Array = []
	for r: Array in TORSO:
		nodes.append(Vector3(float(r[0]), 0, float(r[1])))
		radii.append(Vector2(float(r[2]), float(r[3])))
	K.tube(pt, Tb, nodes, radii, Vector3(0, 0, 1), B.grim_col(5.0, 0.3), 14, 3)
	for sd: float in [-1.0, 1.0]:
		for i in 6:   # exposed ribs
			var x := 0.75 + 0.16 * i
			var rn: Array = []
			var rr: Array = []
			for j in 5:
				rn.append(surf(x - 0.1 * j / 4.0, sd * lerpf(0.5, 2.2, j / 4.0), 1.0))
				rr.append(Vector2(0.035, 0.035))
			K.tube(pt, Tb, rn, rr, Vector3(1, 0, 0), B.flat(K.SKIN_D2), 5, 1)
		for i in 3:   # scars: pale slashes
			var x0 := -0.2 + 0.6 * i + 0.2 * H.rnd(i + int(sd) * 5)
			M.dline(pt, Tb, surf(x0, sd * 1.0, 1.02), surf(x0 + 0.35, sd * 1.7, 1.02), K.BELLY_P, Vector3(0, sd, 0))
			M.dline(pt, Tb, surf(x0 + 0.05, sd * 1.05, 1.02), surf(x0 + 0.38, sd * 1.72, 1.02), K.RAW, Vector3(0, sd, 0))
		# shoulder blade and hip plates
		for i in 2:
			var c := surf(1.35 + 0.25 * i, sd * (0.85 + 0.2 * i), 1.03)
			var nrm := (c - Vector3(c.x, 0, tor(c.x).y)).normalized()
			H.shard_n(pt, Tb, c, nrm, Vector3(-1, 0, -0.3), H.blade(0.42, 0.62, 0.6, 120 + i + int(sd) * 9), 0.07, bone if i == 0 else bone_s)
		var hc := surf(-0.05, sd * 0.9, 1.03)
		H.shard_n(pt, Tb, hc, (hc - Vector3(hc.x, 0, tor(hc.x).y)).normalized(), Vector3(-1, 0, -0.2), H.blade(0.4, 0.55, 0.6, 130 + int(sd)), 0.07, bone_s)
	# ---- neck: long viper S-neck
	var nstrike := float(a.get("nstrike", 0.0))
	var ncoil := float(a.get("ncoil", 0.0))
	var nlift := float(a.get("nlift", 0.0))
	var nside := float(a.get("nside", 0.0))
	var nn := blend(NECK_REST, [NECK_COIL, NECK_STRIKE], [ncoil, nstrike])
	for i in nn.size():
		var f := float(i) / (nn.size() - 1)
		nn[i] = (nn[i] as Vector3) + Vector3(0, nside * f * f, nlift * f)
	var nr := [Vector2(0.3, 0.33), Vector2(0.23, 0.25), Vector2(0.19, 0.2), Vector2(0.17, 0.17), Vector2(0.16, 0.15)]
	var nsp: Array = K.tube(pt, Tb, [Vector3(1.55, 0, 0.12)] + nn, [Vector2(0.36, 0.4)] + nr, Vector3(0, 0, 1), B.grim_col(7.0, 0.1), 11, 3)
	var nP: Array = nsp[0]
	var nR: Array = nsp[1]
	var nl: Vector3 = nn[nn.size() - 1]
	var nd: Vector3 = (nl - (nn[nn.size() - 2] as Vector3)).normalized()
	var hp := float(a.get("hp", 0.0))
	var Th := M.sub(Tb, nl + nd * 0.08, float(a.get("hy", 0.0)), -hp - pitch)
	out["Th"] = Th
	out["focus"] = M.wm(Th, Vector3(0.25, 0, 0.0))
	var hd: Dictionary = B.viper_head(M.part(S, 1, 0.05), Th, Tw, 0.95, float(a.get("jaw", 0.0)), float(a.get("flare", 0.25)), float(a.get("tongue", 0.0)), 11, 1.0, 5,
		Vector2(2.0, 2.3), float(a.get("glow", 1.0)), S)
	var ap := M.part(S, 1, 0.03)
	B.crest(ap, Tb, nP, nR, Vector3(0, 0, 1), 3, nP.size() - 5, 2, 0.16, 0.34, 200, 0.45)
	# ---- dorsal crest along the back: jagged bone blades, tallest over the shoulders
	for i in 11:
		var x := 1.7 - 0.2 * i
		var c := surf(x, 0.0, 0.95)
		var big := 1.0 - absf(x - 1.3) * 0.35
		H.shard_n(ap, Tb, c, Vector3(0, 1, 0), Vector3(-0.5, 0, 1).normalized(), H.blade(0.3 * big, 0.62 * big, 0.6, 140 + i), 0.06, bone if i % 2 == 0 else bone_s)
	# ---- tail: blended between rest, scorpion arch, streaming (leap) and the guard wrap; stinger at the end
	var tarc := float(a.get("tarc", 0.0))
	var tstr := float(a.get("tstr", 0.0))
	var twrap := float(a.get("twrap", 0.0))
	var tsw := float(a.get("tsw", 0.0))
	var wz := -hz + 0.16
	var tail_wrap := [Vector3(-0.35, 0, 0.0), Vector3(-0.9, 0.5, wz * 0.55), Vector3(-0.65, 1.2, wz), Vector3(0.25, 1.45, wz), Vector3(1.15, 1.3, wz + 0.02), Vector3(1.8, 0.85, wz + 0.12)]
	var tn := blend(TAIL_REST, [TAIL_STREAM, TAIL_ARCH, tail_wrap], [tstr, tarc, twrap])
	var tstab := float(a.get("tstab", 0.0))
	for i in tn.size():
		var f := float(i) / (tn.size() - 1)
		tn[i] = (tn[i] as Vector3) + Vector3(0.9 * tstab * f * f * f, tsw * f * f, -0.55 * tstab * f * f * f)
	var tsp: Array = K.tube(pt, Tb, tn, TAIL_R, Vector3(0, 0, 1), B.grim_col(9.0, 0.2), 10, 3)
	var tP: Array = tsp[0]
	var tR: Array = tsp[1]
	B.crest(ap, Tb, tP, tR, Vector3(0, 0, 1), 1, tP.size() - 3, 2, 0.13, 0.26, 230, 0.5)
	for i in range(2, tP.size() - 3, 3):   # lateral barbs down the tail
		var p: Vector3 = tP[i]
		var tg: Vector3 = ((tP[i + 1] as Vector3) - (tP[i - 1] as Vector3)).normalized()
		var sv := tg.cross(Vector3(0, 0, 1)).normalized()
		var rr: Vector2 = tR[i]
		for sd: float in [-1.0, 1.0]:
			H.spike(ap, Tb, p + sv * sd * rr.x * 0.9, p + sv * sd * (rr.x + 0.16) - tg * 0.12, 0.035, bone_s)
	# stinger: armoured venom bulb and a hooked barb curling to the inside of the tail
	var e: Vector3 = tn[5]
	var d: Vector3 = (e - (tn[4] as Vector3)).normalized()
	var v: Vector3 = (tn[3] as Vector3) - e
	var hdir := (v - d * v.dot(d)).normalized()
	K.tube(pt, Tb, [e, e + d * 0.18, e + d * 0.38], [Vector2(0.1, 0.1), Vector2(0.17, 0.16), Vector2(0.07, 0.07)], hdir, B.flat(K.SKIN_K), 8, 2)
	var sx := d.cross(hdir).normalized()
	for k in 4:
		var an := TAU * k / 4.0 + 0.4
		var nrm := (hdir * cos(an) + sx * sin(an)).normalized()
		H.shard_n(ap, Tb, e + d * 0.2 + nrm * 0.14, nrm, d, H.blade(0.16, 0.34, 0.6, 250 + k), 0.03, bone if k % 2 == 0 else bone_s)
	for k in 3:   # venom gland slits glowing through the plates
		var p0 := e + d * (0.1 + 0.08 * k) - hdir * 0.15
		M.face(ap, Tb, [p0 - sx * 0.05, p0 + sx * 0.05, p0 + sx * 0.04 + d * 0.03, p0 - sx * 0.04 + d * 0.03], p0 + hdir * 0.3, K.rp(K.ACID), {"glass": true, "edge": false})
	var b1 := e + d * 0.36
	var stip := b1 + d * 0.3 + hdir * 0.32
	B.hook(ap, Tb, b1, b1 + d * 0.22 + hdir * 0.06, stip, 0.07, K.rp(K.FANG))
	B.drop(ap, Tb, stip, stip + Vector3(0, 0, -0.12), 0.03)
	var spray := float(a.get("spray", 0.0))
	if spray > 0.0 and K.FX:   # venom spray from the barb (FX pass only, M4)
		var sdir := (d * 0.5 + hdir * 0.3 + Vector3(0.9, 0, -0.1)).normalized()
		for k in 7:
			var p0 := stip + sdir * (0.25 + 0.32 * k) * spray + Vector3(0, 0.06 * sin(k * 2.3), -0.035 * k * k)
			B.drop(ap, Tb, p0, p0 + sdir * 0.18, 0.05 - 0.004 * k)
			if k < 6:
				M.dline(ap, Tb, p0, stip + sdir * (0.25 + 0.32 * (k + 1)) * spray, K.ACID)
	# ---- war-fittings: spiked bronze collar, broken leash chain, team cloth, trophy skull
	var ci := int(nP.size() * 0.3)
	var cp: Vector3 = nP[ci]
	var ctg: Vector3 = ((nP[ci + 1] as Vector3) - (nP[ci - 1] as Vector3)).normalized()
	var cR: Vector2 = nR[ci]
	K.tube(ap, Tb, [cp - ctg * 0.09, cp + ctg * 0.09], [Vector2(cR.x + 0.06, cR.y + 0.06), Vector2(cR.x + 0.05, cR.y + 0.05)], Vector3(0, 0, 1), B.flat(K.BRONZE), 10, 1)
	var csd := ctg.cross(Vector3(0, 0, 1)).normalized()
	var cup := csd.cross(ctg).normalized()
	for k in 8:
		var an := TAU * k / 8.0 + 0.2
		var rd := (cup * cos(an) + csd * sin(an)).normalized()
		var base := cp + cup * cos(an) * (cR.y + 0.06) + csd * sin(an) * (cR.x + 0.06)
		H.spike(ap, Tb, base, base + (rd - ctg * 0.5).normalized() * 0.24, 0.045, K.rp(K.BRONZE_L))
	var ring := cp - cup * (cR.y + 0.08)
	var cw := M.wm(Tb, ring)
	H.chain(ap, Tw, cw, cw + B.wv(Tb, Vector3(-0.25, 0.25, -0.55)), 0.12, 0.05, brz)   # the broken leash
	for sd: float in [-1.0, 1.0]:   # team strips hanging from the collar
		var top := M.wm(Tb, cp + csd * sd * (cR.x + 0.07) + cup * 0.05)
		B.cloth(ap, Tw, top, B.wv(Tb, Vector3(-0.2, sd * 0.3, -1.0)), B.wv(Tb, Vector3(1, 0, 0)), 0.34, 0.8, 7 + int(sd), 4)
	var bib := M.wm(Tb, cp - cup * (cR.y + 0.02) + ctg * 0.04)   # front bib: team colour from the front
	B.cloth(ap, Tw, bib, B.wv(Tb, Vector3(0.12, 0, -1.0)), B.wv(Tb, Vector3(0, 1, 0)), 0.36, 0.62, 3, 3)
	var sk := M.wm(Tb, cp - csd * (cR.x + 0.1) - cup * 0.05)
	G.skull(ap, Tw, sk, sk + Vector3(0, 0, -0.22), 0.11, M.wdir(Tb, Vector3(0.3, -1, 0)))
	# team cloth knotted round the tail root (seen from behind)
	K.tube(ap, Tb, [Vector3(-0.38, 0, 0.0), Vector3(-0.52, 0, -0.04)], [Vector2(0.31, 0.32), Vector2(0.29, 0.3)], Vector3(0, 0, 1), B.flat(K.CLOTH), 10, 1, {"team": true})
	for sd: float in [-1.0, 1.0]:
		var top := M.wm(Tb, Vector3(-0.45, sd * 0.28, 0.05))
		B.cloth(ap, Tw, top, B.wv(Tb, Vector3(-0.35, sd * 0.2, -1.0)), B.wv(Tb, Vector3(1, 0, 0)), 0.26, 0.6, 11 + int(sd), 3)
	_fx(S, T0, Tw, Th, hd, a)
	return out


## M4 effects (FX pass only). dust: earth kicked up under the feet; burst: acid impact at the jaws (or at the forepaws
## with "pin"); venom: spray from the fangs; ring: landing shock ring.
static func _fx(S: Array, T0: Dictionary, Tw: Dictionary, Th: Dictionary, hd: Dictionary, a: Dictionary) -> void:
	if not K.FX:
		return
	var sd0 := int(a.get("seed", 3))
	var dust := float(a.get("dust", 0.0))
	if dust > 0.0:
		for p: Vector3 in [Vector3(1.75, 0.45, 0), Vector3(1.75, -0.45, 0), Vector3(0.0, 0.4, 0), Vector3(0.0, -0.4, 0)]:
			B.fx_dust(S, Tw, M.wm(T0, p), 0.45 * dust, sd0 * 13 + int(p.x * 7.0 + p.y * 3.0), 5, M.wdir(T0, Vector3(-0.6, 0, 0)), 0.7 * dust)
	var front := M.wm(Th, Vector3(0.8, 0, -0.1))
	var bu := float(a.get("burst", 0.0))
	if bu > 0.0:
		B.fx_burst(S, Tw, M.wm(T0, Vector3(2.7, 0, 0.3)) if a.has("pin") else front, 1.1 * bu, 501 + sd0)
	var rg := float(a.get("ring", 0.0))
	if rg > 0.0:
		B.fx_arc(S, Tw, M.wm(T0, Vector3(1.6, 0, 0.05)), M.wdir(T0, Vector3(1, 0, 0)), M.wdir(T0, Vector3(0, 1, 0)), 0.8 + 1.4 * rg, 0.0, TAU, 0.07 * (1.2 - rg), K.ACID_D)
	var vn := float(a.get("venom", 0.0))
	if vn > 0.0:
		var tips: Array = hd.tips
		for i in tips.size():
			B.fx_venom(S, Tw, tips[i], M.wdir(Th, Vector3(1, 0, -0.3)), 3, 0.9 * vn, 41 + i * 5 + sd0)


static func sets() -> Dictionary:
	var idle: Array = []
	for j in 4:
		var t := TAU * j / 4.0
		idle.append({"flare": 0.28 + 0.1 * sin(t), "jaw": 0.0, "tongue": [0.0, 0.8, 0.2, 0.9][j], "hp": 0.25 + 0.04 * sin(t),
			"hz": 1.42 + 0.03 * sin(t), "tsw": 0.3 * sin(t), "nside": 0.08 * sin(t + 1.0), "hy": 0.1 * sin(t + 1.0), "nlift": 0.03 * sin(t)})
	var prowl: Array = []
	for j in 8:
		var t := TAU * j / 8.0
		prowl.append({"ph": j / 8.0, "stride": 1.0, "lift": 0.3, "hz": 1.38 - 0.04 * cos(2.0 * t), "pitch": 0.02 * sin(2.0 * t), "flare": 0.3,
			"nlift": -0.15, "hp": 0.3, "nside": 0.15 * sin(t), "hy": -0.1 * sin(t), "tsw": 0.5 * sin(t + 0.6), "tongue": 0.8 if j % 4 == 1 else 0.0})
	# bite: ready, wind-up (neck coils back, jaws part, frill flares), strike low and forward with the jaws wide, the
	# jaws slam shut with an acid burst, tearing shake, recover
	var bite := [
		{"flare": 0.4, "hp": 0.25, "tongue": 0.4},
		{"flare": 1.0, "jaw": 0.6, "ncoil": 0.85, "nlift": 0.2, "hz": 1.3, "pitch": 0.05, "hp": 0.15, "tsw": -0.4, "claw": 0.4},
		{"hz": 1.2, "pitch": -0.1, "nstrike": 1.0, "hp": 0.2, "jaw": 1.0, "flare": 1.0, "ph": 0.35, "stride": 1.3, "lift": 0.2, "tsw": 0.5, "claw": 0.6},
		{"hz": 1.2, "pitch": -0.1, "nstrike": 1.0, "hp": 0.15, "jaw": 0.05, "flare": 1.0, "ph": 0.35, "stride": 1.3, "lift": 0.2, "tsw": 0.5, "claw": 0.6, "burst": 1.0, "seed": 1},
		{"hz": 1.25, "pitch": -0.06, "nstrike": 0.8, "nside": 0.4, "hy": 0.3, "hp": 0.15, "jaw": 0.1, "flare": 0.9, "tsw": -0.3, "venom": 0.6, "seed": 2},
		{"flare": 0.5, "hp": 0.25, "nstrike": 0.2, "jaw": 0.1}]
	# venom_tail: ready, the stinger arches high over the back (wind-up), cocks, stabs forward over the head and sprays,
	# the spray hangs, recover
	var vt := [
		{"flare": 0.4, "hp": 0.25, "tarc": 0.2},
		{"hz": 1.35, "tarc": 0.8, "flare": 0.7, "jaw": 0.3, "hp": 0.2, "nside": -0.3, "pitch": 0.03},
		{"hz": 1.3, "tarc": 1.0, "tstab": -0.2, "flare": 0.85, "jaw": 0.45, "hp": 0.1, "nside": -0.5, "nlift": -0.4, "hy": -0.2, "pitch": 0.05},
		{"hz": 1.3, "pitch": 0.04, "tarc": 1.0, "tstab": 1.6, "spray": 1.0, "flare": 0.85, "jaw": 0.55, "nstrike": 0.35, "nside": -0.6, "nlift": -0.75, "hp": -0.2, "hy": -0.25},
		{"hz": 1.3, "pitch": 0.03, "tarc": 1.0, "tstab": 1.2, "spray": 0.6, "flare": 0.8, "jaw": 0.4, "nstrike": 0.3, "nside": -0.5, "nlift": -0.6, "hp": -0.1, "hy": -0.2},
		{"flare": 0.45, "hp": 0.2, "tarc": 0.35, "nside": -0.15}]
	# gate_pounce: stalking crouch, coil (wind-up), spring, apex with claws spread, drop, land pinning the prey with an
	# acid burst and dust, pinning bite, recover
	var gp := [
		{"hz": 1.05, "pitch": 0.08, "nlift": -0.35, "hp": 0.35, "flare": 0.6, "tstr": 0.3, "tongue": 0.6},
		{"hz": 0.85, "pitch": 0.14, "nlift": -0.45, "ncoil": 0.3, "hp": 0.4, "flare": 0.9, "jaw": 0.3, "tstr": 0.5, "sickle": 1.0, "dust": 0.4, "seed": 1},
		{"air": 0.55, "hz": 1.4, "pitch": -0.2, "reach": 0.6, "trail": 0.9, "claw": 0.6, "nstrike": 0.5, "nlift": 0.15, "hp": 0.3, "jaw": 0.8, "flare": 1.0, "tstr": 1.0, "sickle": 1.0, "dust": 0.8, "seed": 2},
		{"air": 1.25, "hz": 1.3, "pitch": -0.12, "reach": 1.0, "trail": 1.0, "claw": 1.0, "nstrike": 0.85, "nlift": 0.25, "hp": 0.35, "jaw": 1.0, "flare": 1.0, "tstr": 1.0, "sickle": 1.0},
		{"air": 0.6, "hz": 1.3, "pitch": -0.2, "reach": 1.0, "trail": 0.7, "claw": 1.0, "nstrike": 0.9, "nlift": 0.0, "hp": 0.35, "jaw": 1.0, "flare": 1.0, "tstr": 0.8, "sickle": 1.0},
		{"hz": 1.0, "pitch": -0.15, "reach": 0.8, "claw": 1.0, "nstrike": 1.0, "hp": 0.3, "jaw": 1.0, "flare": 1.0, "tstr": 0.5, "tarc": 0.3, "sickle": 1.0, "dust": 1.0, "burst": 1.0, "pin": true, "ring": 0.3, "seed": 3},
		{"hz": 1.0, "pitch": -0.15, "reach": 0.8, "claw": 1.0, "nstrike": 1.0, "nlift": -0.1, "hp": 0.4, "jaw": 0.05, "flare": 1.0, "tarc": 0.4, "sickle": 0.8, "burst": 0.8, "venom": 0.7, "ring": 0.8, "seed": 4},
		{"hz": 1.25, "pitch": -0.04, "reach": 0.2, "nstrike": 0.3, "hp": 0.3, "jaw": 0.2, "flare": 0.6, "tarc": 0.2}]
	# coil_guard: drops low, the tail wraps round the front, neck coils back, frill flares, jaws open; holds
	var cg: Array = []
	for j in 4:
		var t := minf(1.0, j / 2.0)
		cg.append({"hz": lerpf(1.42, 0.98, t), "pitch": 0.05 * t, "twrap": t, "ncoil": t, "nlift": 0.1 * t, "flare": lerpf(0.3, 1.0, t),
			"jaw": 0.75 * t, "tongue": 0.6 if j == 3 else 0.0, "hp": lerpf(0.25, 0.05, t), "claw": 0.5 * t})
	# feral (network cut): thrashing wild, neck whipping side to side, frill flared, jaws snapping, eyes blazing,
	# tail lashing with venom flung from the barb
	var fer: Array = []
	for j in 6:
		var t := TAU * j / 6.0
		var snap := j % 2 == 0
		fer.append({"hz": 1.3 + 0.08 * sin(2.0 * t), "roll": 0.08 * sin(t), "pitch": 0.05 * cos(t), "nside": 0.8 * sin(t), "hy": 0.4 * sin(t + 0.8),
			"nlift": 0.15 * cos(t), "nstrike": 0.3 + 0.3 * sin(2.0 * t), "hp": 0.15, "jaw": 1.0 if snap else 0.1, "flare": 1.0, "tongue": 0.0 if snap else 0.7,
			"tsw": 1.0 * sin(t + 1.5), "tarc": 0.35 + 0.3 * sin(t), "claw": 1.0 if j % 3 == 1 else 0.3, "reach": 0.5 if j == 1 or j == 4 else 0.0,
			"glow": 1.6, "venom": 0.8 if snap else 0.0, "spray": 0.5 if j == 3 else 0.0, "dust": 0.4, "seed": 11 + j})
	# death: hit recoil, stagger, legs buckle, crashes onto its side, still; eyes fade
	var death := [
		{"hz": 1.4, "nlift": 0.3, "hp": -0.2, "jaw": 0.9, "flare": 0.9, "tarc": 0.3, "glow": 1.0},
		{"hz": 1.25, "roll": 0.1, "nlift": 0.0, "nside": 0.3, "hp": 0.0, "jaw": 0.6, "flare": 0.6, "tsw": 0.4, "glow": 0.8},
		{"hz": 0.95, "roll": 0.2, "pitch": -0.1, "nlift": -0.45, "nside": 0.45, "hp": 0.3, "jaw": 0.5, "flare": 0.4, "tsw": 0.6, "glow": 0.55, "dust": 0.6, "seed": 21},
		{"hz": 0.65, "roll": 0.34, "pitch": -0.08, "nlift": -0.85, "nside": 0.6, "hp": 0.5, "jaw": 0.3, "flare": 0.2, "tsw": 0.5, "twrap": 0.35, "glow": 0.3, "dust": 0.9, "seed": 22},
		{"hz": 0.55, "roll": 0.4, "pitch": -0.06, "nlift": -0.95, "nside": 0.65, "hp": 0.55, "jaw": 0.25, "flare": 0.1, "tsw": 0.5, "twrap": 0.45, "glow": 0.1},
		{"hz": 0.55, "roll": 0.4, "pitch": -0.06, "nlift": -0.95, "nside": 0.65, "hp": 0.55, "jaw": 0.25, "flare": 0.05, "tsw": 0.5, "twrap": 0.45, "glow": 0.0}]
	return {
		"idle": {"kind": "idle", "fps": 4, "loop": true, "frames": idle},
		"prowl": {"kind": "move", "fps": 10, "loop": true, "frames": prowl},
		"bite": {"kind": "attack", "fps": 10, "loop": false, "frames": bite},
		"venom_tail": {"kind": "attack", "fps": 9, "loop": false, "frames": vt},
		"gate_pounce": {"kind": "signature", "fps": 9, "loop": false, "frames": gp},
		"coil_guard": {"kind": "defense", "fps": 7, "loop": false, "frames": cg},
		"feral": {"kind": "feral", "fps": 10, "loop": true, "frames": fer},
		"death": {"kind": "death", "fps": 7, "loop": false, "frames": death},
	}


static func poses() -> Dictionary:
	return {
		"neutral": {"flare": 0.3, "jaw": 0.0, "tongue": 0.7, "hp": 0.25},
		"pounce": {"air": 1.25, "hz": 1.3, "pitch": -0.12, "reach": 1.0, "trail": 1.0, "claw": 1.0, "nstrike": 0.85, "nlift": 0.25, "hp": 0.35, "jaw": 1.0, "flare": 1.0, "tstr": 1.0, "sickle": 1.0},
		"bite": {"hz": 1.2, "pitch": -0.1, "nstrike": 1.0, "hp": 0.2, "jaw": 1.0, "flare": 1.0, "ph": 0.35, "stride": 1.3, "lift": 0.2, "tsw": 0.5, "claw": 0.6},
		"venom_tail": {"hz": 1.3, "pitch": 0.04, "tarc": 1.0, "tstab": 1.6, "spray": 1.0, "flare": 0.85, "jaw": 0.55, "nstrike": 0.35, "nside": -0.6, "nlift": -0.75, "hp": -0.2, "hy": -0.25},
		"coil_guard": {"hz": 0.98, "pitch": 0.05, "twrap": 1.0, "ncoil": 1.0, "nlift": 0.1, "flare": 1.0, "jaw": 0.75, "tongue": 0.6, "hp": 0.05, "claw": 0.5},
	}
