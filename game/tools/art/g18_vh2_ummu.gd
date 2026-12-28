extends RefCounted
## G18 Vhessar v2 Ummu, the brood-queen (builder b3-beasts-b). SPEC_v2 row: a bloated serpent body ~16 m on short
## legs with egg sacs along its flanks; hatches Ugallu (Q12 A: one serpent bloodline, Mesopotamian silhouette kept,
## spines and frills replace horns, NO horns). Look: the approved Shedu bar (12:52 redesign: horror war-beast, darkened
## venom palette, split-jaw viper head, jagged bone, scars, torn membrane). v1 sets kept (ummu.md): crawl, bite, hatch
## (signature: sacs burst, Ugallu hatchlings spill out), protective_curl (defense). War-fittings minimal: a living
## siege nest; team colour = a war-banner and cloth on chains.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")
const B = preload("res://tools/art/g18_vh2_beasts_b_lib.gd")

const NAME := "Ummu"
const SIZE_M := 16.9
const CELL := Vector2i(322, 200)
const PIV := Vector2(161, 121)
const SPRITE_CANVAS := Vector2i(210, 130)
const LEN := 15.0    # back of the skull to the tail tip; the split-jaw head adds ~2 m in front
const N := 90
const WX := 1.15     # bloated: wider than deep
const LEGS := [3.6, 7.0, 10.4]
const CURL_C := Vector3(-3.6, 0, 0)
const SAC_GLOW := Color8(60, 96, 18)


static func rad(s: float) -> float:
	var t := s / LEN
	if t < 0.06:
		return 0.85
	if t < 0.3:
		return lerpf(0.85, 1.75, smoothstep(0.06, 0.3, t))
	if t < 0.66:
		return 1.75
	return lerpf(1.75, 0.14, pow((t - 0.66) / 0.34, 1.1))


static func keys(a: Dictionary) -> Array:
	var ks: Array = keys0(a)
	var md := String(a.get("mode", "stand"))
	if md == "curl":
		return ks
	# M4 animation: head lift / swing / rear-back / lunge on the first four keys, tail sway and body sway travelling down
	# with ph, drop sinks the whole body toward the ground (legs buckle). Bare concept poses() carry none of these keys.
	var ph := float(a.get("sph", a.get("ph", 0.0)))   # sway phase (sph: sway without stepping the legs)
	var hz := float(a.get("hz", 0.0))
	var hy := float(a.get("hy", 0.0))
	var rr := float(a.get("rear", 0.0))
	var lu := float(a.get("lunge", 0.0))
	var tsw := float(a.get("tsw", 0.0))
	var bsw := float(a.get("bsw", 0.0))
	var drop := float(a.get("drop", 0.0))
	var w := [1.0, 0.8, 0.5, 0.2]
	for i in ks.size():
		var k: Vector3 = ks[i]
		var hw: float = float(w[i]) if i < w.size() else 0.0
		k += Vector3(-2.2 * rr + 1.2 * lu, hy, hz + 1.1 * rr - 1.0 * lu) * hw
		var tw := clampf((-k.x - 6.0) / 8.0, 0.0, 1.0)
		k.y += tsw * tw * sin(TAU * (ph + k.x / 9.0)) + bsw * sin(TAU * (ph + k.x / 12.0)) * (1.0 - hw)
		k.z = maxf(0.0, k.z - 0.72 * drop * (1.0 if k.z > 0.3 else k.z / 0.3))
		ks[i] = k
	return ks


static func keys0(a: Dictionary) -> Array:
	var md := String(a.get("mode", "stand"))
	var tail := [Vector3(-5.0, 0, 0.9), Vector3(-7.5, 0, 0.9), Vector3(-10.0, 0, 0.85), Vector3(-11.8, -0.3, 0.4), Vector3(-13.3, 0.1, 0), Vector3(-15.0, 0.9, 0), Vector3(-16.5, 1.2, 0)]
	match md:
		"crawl":
			return [Vector3(2.2, 0.5, 1.5), Vector3(0.9, 0.4, 1.6), Vector3(-0.8, 0.1, 1.15), Vector3(-2.6, -0.4, 0.95), Vector3(-5.0, -0.6, 0.9), Vector3(-7.5, 0, 0.9),
				Vector3(-10.0, 0.6, 0.85), Vector3(-11.8, 0.5, 0.4), Vector3(-13.4, -0.4, 0), Vector3(-15.0, -1.0, 0), Vector3(-16.5, -1.0, 0)]
		"bite":
			return [Vector3(4.0, 0, 2.5), Vector3(2.6, 0, 3.1), Vector3(1.0, 0, 3.3), Vector3(-0.5, 0, 2.6), Vector3(-2.0, 0, 1.35), Vector3(-3.5, 0, 0.95),
				Vector3(-5.8, 0, 0.9), Vector3(-8.3, 0, 0.9), Vector3(-10.6, 0, 0.8), Vector3(-12.3, -0.4, 0.3), Vector3(-13.8, 0, 0), Vector3(-15.4, 0.8, 0)]
		"hatch":
			return [Vector3(1.2, 0, 3.5), Vector3(0.2, 0, 3.1), Vector3(-1.1, 0, 1.9), Vector3(-2.6, 0, 1.0)] + tail
		"curl":
			var ks: Array = [CURL_C + Vector3(5.6, -1.6, 1.9)]
			for k in 13:
				var an := -0.15 + k * 0.3
				var z := 1.2 if k == 0 else (0.9 if k < 9 else (0.4 if k == 9 else 0.0))
				var R := 4.2 if k < 10 else 4.2 + 0.3 * (k - 9)
				ks.append(CURL_C + Vector3(cos(an) * R, sin(an) * R, z))
			return ks
	return [Vector3(1.6, 0, 2.4), Vector3(0.4, 0, 2.3), Vector3(-1.0, 0, 1.5), Vector3(-2.6, 0, 0.95)] + tail


static func build(S: Array, T: Dictionary, a: Dictionary) -> Dictionary:
	var md := String(a.get("mode", "stand"))
	var radf := func(s: float) -> float: return rad(s)
	var P: Array = B.lift(B.path(keys(a), LEN, N), LEN, radf)
	if a.has("mode_b"):   # M4 transitions: blend the resampled centrelines of two modes
		var b2 := a.duplicate()
		b2["mode"] = a.mode_b
		var P2: Array = B.lift(B.path(keys(b2), LEN, N), LEN, radf)
		for i in P.size():
			P[i] = (P[i] as Vector3).lerp(P2[i], float(a.get("mix", 0.0)))
	var F: Array = B.frames(P)
	var bri := float(a.get("bristle", 0.0))
	var bo := {"wx": WX, "rings": 15, "arc": 0.5, "np": 3, "pw": 1.3, "ycyc": 2, "keel": 0.75, "jag": 0.5,
		"plate_l": 1.3, "spk": 3, "a_from": 0.32, "a_to": 0.95, "scars": 10, "bristle": bri}
	if not K.HD:   # 1x: no sub-pixel scar lines (M4 readability)
		bo["scars"] = 0
	var anchors := B.body(S, T, F, LEN, radf, bo)
	B.chains(S, T, anchors, K.HD, true)
	# ---- neck frill: a crest of bone spines down the neck with torn membrane (the frill crest; NO horns)
	var bases: Array = []
	var tips: Array = []
	for i in 9:
		var s := 0.5 + 0.48 * i
		var f: Array = B.at(F, LEN, s)
		var up: Vector3 = f[3]
		var b: Vector3 = (f[0] as Vector3) + up * rad(s) * 0.95
		var ln := lerpf(1.6, 0.8, i / 8.0)
		bases.append(b)
		tips.append(b + (up * 1.0 - (f[1] as Vector3) * 0.55).normalized() * ln)
		H.spike(M.part(S, 1, 0.02), T, b - up * 0.1, tips[i], 0.09, K.rp(K.BONE_Y))
	B.sail(S, T, bases, tips, 3, 0.3)
	# ---- ribs pressing through the stretched hide (Shedu bloodline: exposed ribs, scars)
	var rp := M.part(S, 1, 0.0)
	for i in 14:
		var s := 3.0 + 0.62 * i
		var f: Array = B.at(F, LEN, s)
		var r := rad(s)
		for sd: float in [-1.0, 1.0]:
			var rn: Array = []
			var rr: Array = []
			for j in 6:
				var an := sd * lerpf(0.5, 2.45, j / 5.0)
				rn.append((f[0] as Vector3) + (f[2] as Vector3) * sin(an) * r * WX * 1.0 + (f[3] as Vector3) * cos(an) * r * 1.0 - (f[1] as Vector3) * 0.15 * j / 5.0)
				rr.append(Vector2(0.075, 0.075))
			K.tube(rp, T, rn, rr, f[3], func(_t, _a): return K.rp(K.SKIN_D2), 6, 1)
	# ---- flank spines: a row of bone spikes along each upper flank breaks the bloated outline
	var fp := M.part(S, 1, 0.02)
	for i in 11:
		var s := 3.2 + 0.85 * i
		var f: Array = B.at(F, LEN, s)
		var r := rad(s)
		for sd: float in [-1.0, 1.0]:
			var an := sd * 0.9
			var nrm: Vector3 = ((f[2] as Vector3) * sin(an) + (f[3] as Vector3) * cos(an)).normalized()
			var b0: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * sin(an) * r * WX * 0.95 + (f[3] as Vector3) * cos(an) * r * 0.95
			H.spike(fp, T, b0, b0 + (nrm * (1.0 + bri) - (f[1] as Vector3) * 0.6).normalized() * (0.55 + 0.35 * H.rnd(i * 7 + int(sd))) * (1.0 + 0.3 * bri), 0.1, K.rp(K.BONE_Y if i % 2 else K.BONE_S))
	# ---- head: the Shedu bloodline split jaw, scaled up and cavernous
	var fh: Array = F[0]
	var h0: Vector3 = fh[0]
	var hd: Vector3 = ((fh[1] as Vector3) + Vector3(0, 0, -float(a.get("hp", 0.0)))).normalized()
	var Th := M.sub(T, h0 + hd * 0.75, atan2(hd.y, hd.x), asin(clampf(hd.z, -1.0, 1.0)))
	B.split_head(M.part(S, 1, 0.05), Th, 1.75, float(a.get("jaw", 0.0)), float(a.get("flare", 0.5)), K.W(T), 11, float(a.get("glow", 1.0)))
	var out := {"T": T, "focus": M.wm(Th, Vector3(0.45, 0, 0.1))}
	# ---- short heavy legs
	legs(S, T, F, a)
	# ---- egg sacs along both flanks
	var burst: Array = a.get("burst", [])
	var emerge: Array = []
	for sd: float in [-1.0, 1.0]:
		for row in 2:
			for k in 7:
				var id0 := (1 if sd > 0.0 else 0) * 100 + row * 10 + k
				var s := 4.0 + 1.1 * k + 0.55 * row + (H.rnd(id0 * 3 + 1) - 0.5) * 0.45
				if row == 1 and absf(s - 7.0) < 0.6:
					continue
				var an := sd * ((1.3 if row == 0 else 1.95) + (H.rnd(id0 * 5 + 2) - 0.5) * 0.22)
				var f: Array = B.at(F, LEN, s)
				var p: Vector3 = f[0]
				var r := rad(s)
				var nrm: Vector3 = ((f[2] as Vector3) * sin(an) * WX + (f[3] as Vector3) * cos(an)).normalized()
				var c: Vector3 = p + (f[2] as Vector3) * sin(an) * r * WX * 0.97 + (f[3] as Vector3) * cos(an) * r * 0.97
				var id := (1 if sd > 0.0 else 0) * 100 + row * 10 + k
				var is_b := burst.has(id)
				var pu := float(a.get("pulse", 0.0)) * (0.6 + 0.4 * sin(TAU * (H.rnd(id * 11) + float(a.get("sph", a.get("ph", 0.0))))))
				sac(S, T, c, nrm, f[1], (1.0 - 0.12 * row) * lerpf(0.72, 1.15, H.rnd(id * 7 + 3)) * (1.0 + 0.08 * pu), is_b, id, float(a.get("glow", 1.0)))
				if is_b and row == 0 and k == 2:
					emerge.append([c, nrm])
	# ---- team war-banner lashed to the hump
	var fb: Array = B.at(F, LEN, 7.6)
	var upb: Vector3 = fb[3]
	B.banner(S, T, (fb[0] as Vector3) + upb * (rad(7.6) * 0.9) + (fb[2] as Vector3) * 0.3, upb - (fb[1] as Vector3) * 0.25, 3.2, float(a.get("wind", 0.4)))
	# ---- team cloth hung on chains over both flanks (shoulder and haunch), so the colour reads from the side too
	for sv: float in [2.6, 5.8, 11.2]:
		var fs: Array = B.at(F, LEN, sv)
		var rs := rad(sv)
		for sd: float in [-1.0, 1.0]:
			var top: Vector3 = (fs[0] as Vector3) + (fs[2] as Vector3) * sd * rs * WX * 1.12 + (fs[3] as Vector3) * rs * 0.45
			if top.z > 0.5:
				B.strip(S, T, top, fs[1], 1.2, minf(1.7, top.z - 0.3), 70 + int(sv) + int(sd), (fs[2] as Vector3) * sd * 0.55)
				H.chain(M.part(S, 1, 0.03), T, top + (fs[1] as Vector3) * 0.5, top - (fs[1] as Vector3) * 0.5, 0.05, 0.05, K.rp(K.BRONZE))
	# ---- hatchlings
	if a.has("spill") or a.has("guard"):   # M4: hatch (spill out of the burst flank sacs and run, kept close) / curl guard
		var sp := float(a.get("spill", 0.0))
		var rnp := float(a.get("run", 0.0))
		if sp > 0.0:
			for hh: Array in [[Vector3(-4.6, 3.7, 0), 1.25, 0.1, -4.4], [Vector3(-6.6, 4.1, 0), 0.75, 0.55, -6.2], [Vector3(-8.4, 3.6, 0), 1.9, 0.8, -8.0],
					[Vector3(-5.6, 5.0, 0), 0.4, 0.3, -5.3], [Vector3(-2.9, 4.5, 0), 1.0, 0.7, -3.2]]:
				var o := Vector3(float(hh[3]), 2.3, 1.4)
				var tg: Vector3 = hh[0]
				var yw: float = hh[1]
				tg += Vector3(cos(yw), sin(yw), 0) * 0.9 * rnp
				var q := clampf(sp, 0.0, 1.0)
				var pos := o.lerp(tg, q) + Vector3(0, 0, 0.6 * sin(PI * q))
				pos.z = maxf(0.0, pos.z - 1.35 * (1.0 - q))
				B.hatchling(S, T, pos, yw if q > 0.5 else PI * 0.5, 1.3, (float(hh[2]) + rnp) if q >= 1.0 else -1.0, 0.7, -0.6 * (1.0 - q))
		if float(a.get("emerge", 0.0)) > 0.0:
			for e: Array in emerge:
				var c: Vector3 = e[0]
				var nrm: Vector3 = e[1]
				B.hatchling(S, T, c + nrm * 0.55 * float(a.emerge) + Vector3(0, 0, -1.35), atan2(nrm.y, nrm.x), 1.2, -1.0, 0.9, -0.75)
		if float(a.get("slime", 0.0)) > 0.0:
			B.venom(S, T, Vector3(-5.5, 2.4, 2.0), Vector3(0, 1, -0.6), int(14 * float(a.slime)), 1.6, 31 + int(a.get("seed", 0)))
		if float(a.get("guard", 0.0)) > 0.0:
			var gq := float(a.guard)
			for hh: Array in [[CURL_C + Vector3(0.3, -0.5, 0), 2.6, 0.9], [CURL_C + Vector3(-0.6, 0.4, 0), 0.9, 0.85], [CURL_C + Vector3(0.7, 0.8, 0), -0.4, 0.8]]:
				B.hatchling(S, T, hh[0], hh[1], float(hh[2]) * 1.25 * gq, -1.0, 0.4)
	else:
		match md:
			"hatch":
				for hh: Array in [[Vector3(-4.4, 3.9, 0), 1.25, 1.0, 0.1], [Vector3(-6.4, 5.0, 0), 0.7, 0.95, 0.55], [Vector3(-8.3, 3.7, 0), 2.0, 1.05, 0.8],
						[Vector3(-5.2, 6.9, 0), 0.35, 1.0, 0.3], [Vector3(-2.6, 5.6, 0), 1.0, 0.9, 0.7]]:
					B.hatchling(S, T, hh[0], hh[1], float(hh[2]) * 1.3, hh[3], 0.7)
				for e: Array in emerge:
					var c: Vector3 = e[0]
					var nrm: Vector3 = e[1]
					B.hatchling(S, T, c + nrm * 0.55 + Vector3(0, 0, -1.35), atan2(nrm.y, nrm.x), 1.2, -1.0, 0.9, -0.75)
				B.venom(S, T, Vector3(-5.5, 2.4, 2.0), Vector3(0, 1, -0.6), 14, 1.6, 31)
			"curl":
				for hh: Array in [[CURL_C + Vector3(0.3, -0.5, 0), 2.6, 0.9], [CURL_C + Vector3(-0.6, 0.4, 0), 0.9, 0.85], [CURL_C + Vector3(0.7, 0.8, 0), -0.4, 0.8]]:
					B.hatchling(S, T, hh[0], hh[1], float(hh[2]) * 1.25, -1.0, 0.4)
			"bite":
				if not a.has("venom"):
					B.venom(S, T, M.wm(Th, Vector3(1.6, 0, -0.3)), hd + Vector3(0, 0, -0.3), 18, 2.4, 33)
	if float(a.get("venom", 0.0)) > 0.0:   # M4 bite: venom spray from the split jaws (FX)
		B.venom(S, T, M.wm(Th, Vector3(1.6, 0, -0.3)), hd + Vector3(0, 0, -0.3), int(18 * float(a.venom)), 2.4 * float(a.venom), 33 + int(a.get("seed", 0)))
	if float(a.get("drip", 0.0)) > 0.0:   # feral: venom flung from the split jaws (FX)
		B.venom(S, T, M.wm(Th, Vector3(1.2, 0, -0.4)), hd + Vector3(0, 0, -0.8), 10, 1.4, 50 + int(a.get("seed", 0)))
	if float(a.get("dust", 0.0)) > 0.0:   # stamp / crash dust (FX)
		B.spray(S, T, Vector3(-5.0, 0, 0.3), Vector3(0, 0, 1), 1.0, int(22 * float(a.dust)), 2.6, 40 + int(a.get("seed", 0)), 0.1, 1.0)
	return out


## Short heavy pillar legs: thick thigh with a bone knee plate and spur, column shin, broad clawed foot.
static func legs(S: Array, T: Dictionary, F: Array, a: Dictionary) -> void:
	var lp := M.part(S, 1, 0.01)
	var ph := float(a.get("ph", -1.0))
	var bone: Array = K.rp(K.BONE_Y)
	var bone_s: Array = K.rp(K.BONE_S)
	var fang: Array = K.rp(K.FANG)
	for li in 3:
		var s: float = LEGS[li]
		var f: Array = B.at(F, LEN, s)
		var p: Vector3 = f[0]
		var t: Vector3 = f[1]
		var up: Vector3 = f[3]
		var r := rad(s)
		for sd: float in [-1.0, 1.0]:
			var sdv: Vector3 = (f[2] as Vector3) * sd
			var hip := p + sdv * r * WX * 0.78 - up * r * 0.38
			var sh := Vector3(sdv.x, sdv.y, 0).normalized()
			var th := Vector3(t.x, t.y, 0).normalized()
			var g := Vector2.ZERO
			if ph >= 0.0:
				g = K.gait(ph + 0.33 * li + (0.0 if sd > 0.0 else 0.5), 1.2, 0.4)
			var foot := Vector3(hip.x, hip.y, 0) + sh * 1.05 + th * g.x + Vector3(0, 0, g.y)
			var ank := foot + Vector3(0, 0, 0.35)
			var knee := K.ik(hip, ank, 1.05, 0.95, (sh + Vector3(0, 0, 0.7)).normalized())
			K.tube(lp, T, [hip, hip.lerp(knee, 0.5), knee], [Vector2(0.85, 0.9), Vector2(0.7, 0.7), Vector2(0.55, 0.55)], Vector3(0, 0, 1), B.grim_col(0.0), 10, 2)
			K.tube(lp, T, [knee, knee.lerp(ank, 0.5), ank], [Vector2(0.55, 0.55), Vector2(0.48, 0.48), Vector2(0.45, 0.42)], Vector3(0, 0, 1), B.grim_col(0.0), 9, 2)
			K.tube(lp, T, [ank, foot + Vector3(0, 0, 0.12) + sh * 0.12], [Vector2(0.46, 0.36), Vector2(0.6, 0.18)], Vector3(0, 0, 1), func(_t, _a): return K.rp(K.SKIN_K), 9, 1)
			H.shard_n(lp, T, knee + sh * 0.4 - th * 0.2 + Vector3(0, 0, 0.15), (sh + Vector3(0, 0, 0.4)).normalized(), (-th + Vector3(0, 0, 0.5)).normalized(), H.blade(0.55, 1.0, 0.8, 400 + li * 3 + int(sd)), 0.12, bone_s)
			H.spike(lp, T, knee, knee + (sh * 0.6 + Vector3(0, 0, 0.6) - th * 0.3).normalized() * 0.55, 0.1, bone_s)
			for c in 4:
				var lat := sh.cross(Vector3(0, 0, 1)).normalized()
				var cb := foot + Vector3(0, 0, 0.12) + lat * (c - 1.5) * 0.24 + sh * 0.35
				H.spike(lp, T, cb, cb + (sh * 0.75 + Vector3(0, 0, -0.2)), 0.1, fang)


## An egg sac pushed out through the flank: faceted acid-glowing bulge (glass) under dark veins, a lip of torn stretched
## skin round it. Burst: a raw cavity, skin petals splayed open, acid slime running down.
static func sac(S: Array, T: Dictionary, c: Vector3, nrm: Vector3, t: Vector3, sc: float, burst: bool, seed: int, glow := 1.0) -> void:
	var sp := M.part(S, 1, 0.03)
	var bn := nrm.cross(t).normalized()
	var skd: Array = K.rp(K.SKIN_D2)
	if not burst:
		# acid glow (glass) seen only through gaps in the stretched hide that is splitting over the sac
		var cc := c + nrm * 0.1 * sc
		var lng := 0.55 + 0.1 * H.rnd(seed)
		K.tube(sp, T, [cc - t * lng * sc, cc - t * lng * 0.5 * sc + nrm * 0.12 * sc, cc + t * lng * 0.5 * sc + nrm * 0.12 * sc, cc + t * lng * sc],
			[Vector2(0.1, 0.08) * sc, Vector2(0.4, 0.3) * sc, Vector2(0.4, 0.3) * sc, Vector2(0.1, 0.08) * sc], nrm, func(_t, _a): return K.rp(K.SKIN_K.lerp(SAC_GLOW, clampf(glow, 0.0, 1.0))), 6, 2, {"glass": true})
		var k := 0
		for u: float in [-0.62, 0.0, 0.62]:
			for v: float in [-0.55, 0.0, 0.55]:
				k += 1
				if H.rnd(seed * 13 + k) < 0.22:
					continue   # a split: the glow shows through
				var ju := (H.rnd(seed * 5 + k) - 0.5) * 0.2
				var jv := (H.rnd(seed * 3 + k) - 0.5) * 0.2
				var bulge := (1.0 - (u * u + v * v) * 0.9)
				var pc := cc + t * (u + ju) * lng * sc + bn * (v + jv) * 0.42 * sc + nrm * (0.47 - 0.12 * absf(v) / 0.55 - 0.08 * absf(u) / 0.62 - 0.12 * absf(u * v)) * sc
				var sn := (nrm + t * u * 0.8 + bn * v * 1.0).normalized()
				H.shard_n(sp, T, pc, sn, (t + bn * (H.rnd(seed + k) - 0.5)).normalized(), H.blade(0.46 * sc, 0.52 * sc, 0.8, seed * 7 + k), 0.03, skd)
		for k2 in 2:   # dark veins and a pale stretch mark
			var o := bn * (k2 - 0.5) * 0.5 * sc
			M.dline(sp, T, cc - t * lng * 1.1 * sc + o, cc + nrm * 0.3 * sc + o * 0.3, K.BAND, nrm)
		M.dline(sp, T, c + bn * 0.5 * sc, c + bn * 0.95 * sc - t * 0.25, K.BELLY_P, nrm)
	else:
		K.tube(sp, T, [c - nrm * 0.25 * sc, c + nrm * 0.05 * sc], [Vector2(0.38, 0.3) * sc, Vector2(0.42, 0.34) * sc], nrm, func(_t, _a): return K.rp(K.RAW), 8, 1, {"caps": true})
		for k in 6:   # skin petals torn open
			var an := TAU * k / 6.0 + 0.4 * H.rnd(seed + k)
			var rd := (t * cos(an) + bn * sin(an)).normalized()
			var pc := c + rd * 0.48 * sc + nrm * 0.22 * sc
			H.shard_n(sp, T, pc, (rd + nrm * 0.25).normalized() * -1.0 + nrm * 1.2, (rd + nrm * 0.7).normalized(), H.blade(0.34 * sc, 0.55 * sc, 0.9, seed * 11 + k), 0.04, skd if k % 2 else K.rp(K.RAW))
		for k in 4:   # acid slime running down
			var a0 := c + (t * (k - 1.5) * 0.18) * sc - Vector3(0, 0, 0.2) * sc
			M.dline(sp, T, a0, a0 + Vector3(0, 0, -0.6 - 0.4 * H.rnd(seed + k)) + nrm * 0.15, K.ACID, nrm)
		K.tube(sp, T, [c - nrm * 0.1, c + nrm * 0.06], [Vector2(0.16, 0.12), Vector2(0.1, 0.08)], nrm, func(_t, _a): return K.rp(K.ACID), 6, 1, {"glass": true})


static func poses() -> Dictionary:
	return {
		"neutral": {"mode": "stand", "jaw": 0.15, "flare": 0.55, "hp": 0.1, "wind": 0.4},
		"crawl": {"mode": "crawl", "jaw": 0.25, "flare": 0.35, "hp": 0.3, "ph": 0.3, "wind": 0.8},
		"bite": {"mode": "bite", "jaw": 1.0, "flare": 1.0, "hp": 0.0, "wind": 0.6},
		"hatch": {"mode": "hatch", "jaw": 0.85, "flare": 1.0, "hp": -0.3, "burst": [1, 2, 3, 12, 14], "wind": 0.6},
		"protective_curl": {"mode": "curl", "jaw": 0.55, "flare": 1.0, "hp": 0.1, "wind": 0.3},
	}


## Kit close-up: one Ugallu hatchling on its own (same scale as in the hatch pose).
static func kit() -> Dictionary:
	return {"hatchling": func(S: Array) -> void: B.hatchling(S, M.pose(Vector2.ZERO, 0.0), Vector3.ZERO, 0.0, 1.3, 0.25, 0.8)}


## M4 in-game sets (shot list: /home/claude/vh18/v2/shotlists_v2.json). Key frames are the approved concept poses.
static func sets() -> Dictionary:
	var idle: Array = []
	for j in 4:   # breathing: sacs pulse, crest frill breathes, head sways and the split jaw works, tail sways, banner stirs
		var t := TAU * j / 4.0
		idle.append({"mode": "stand", "sph": j / 4.0, "hz": 0.12 * sin(t), "hy": 0.25 * sin(t + 1.0), "jaw": [0.15, 0.4, 0.2, 0.35][j],
			"flare": 0.55 + 0.1 * sin(t), "hp": 0.1, "pulse": 1.0, "tsw": 0.25, "wind": 0.4 + 0.2 * sin(t)})
	var cr: Array = []
	for j in 8:   # slow pillar-leg walk (three leg pairs in a wave), body and tail sway, head low, banner streaming
		var t := TAU * j / 8.0
		cr.append({"mode": "crawl", "ph": j / 8.0, "tsw": 0.45, "bsw": 0.2, "hz": -0.08 * cos(2.0 * t), "jaw": 0.25, "flare": 0.35, "hp": 0.3,
			"pulse": 0.5, "wind": 0.8 + 0.15 * sin(t)})
	# bite: rears, coils the neck back with the four jaws parting (wind-up), lunges with the jaws split wide and venom
	# spraying, the jaws slam shut, recoil, recover
	var bi := [
		{"mode": "bite", "rear": 0.3, "jaw": 0.3, "flare": 0.7, "hp": 0.05, "wind": 0.5},
		{"mode": "bite", "rear": 1.0, "jaw": 0.8, "flare": 1.0, "hp": -0.2, "wind": 0.6},
		{"mode": "bite", "lunge": 0.75, "jaw": 1.0, "flare": 1.0, "hp": 0.05, "venom": 1.0, "wind": 0.7, "seed": 1},
		{"mode": "bite", "lunge": 0.9, "jaw": 0.1, "flare": 1.0, "hp": 0.15, "venom": 0.6, "wind": 0.7, "seed": 2},
		{"mode": "bite", "rear": 0.2, "lunge": 0.3, "jaw": 0.5, "flare": 0.85, "hp": 0.05, "venom": 0.25, "wind": 0.6, "seed": 3},
		{"mode": "bite", "rear": 0.3, "jaw": 0.2, "flare": 0.6, "hp": 0.05, "wind": 0.5}]
	# hatch: the flank sacs swell and pulse, she rears, the sacs burst one after another, hatchlings push out, drop
	# wet to the ground beside her and run; she roars over them
	var ha := [
		{"mode": "stand", "mode_b": "hatch", "mix": 0.0, "spill": 0.0, "pulse": 1.5, "jaw": 0.3, "flare": 0.7, "hp": 0.1},
		{"mode": "stand", "mode_b": "hatch", "mix": 0.55, "spill": 0.0, "pulse": 2.5, "sph": 0.3, "jaw": 0.6, "flare": 0.9, "hp": -0.1},
		{"mode": "stand", "mode_b": "hatch", "mix": 1.0, "spill": 0.0, "burst": [2, 12], "emerge": 0.4, "slime": 1.0, "pulse": 2.0, "jaw": 0.85, "flare": 1.0, "hp": -0.3, "seed": 1},
		{"mode": "stand", "mode_b": "hatch", "mix": 1.0, "spill": 0.35, "burst": [1, 2, 3, 12, 14], "emerge": 1.0, "slime": 0.8, "jaw": 0.85, "flare": 1.0, "hp": -0.3, "seed": 2},
		{"mode": "stand", "mode_b": "hatch", "mix": 1.0, "spill": 0.75, "burst": [1, 2, 3, 12, 14], "emerge": 0.6, "slime": 0.4, "jaw": 1.0, "flare": 1.0, "hp": -0.35, "seed": 3},
		{"mode": "stand", "mode_b": "hatch", "mix": 1.0, "spill": 1.0, "run": 0.0, "burst": [1, 2, 3, 12, 14], "jaw": 0.85, "flare": 1.0, "hp": -0.3},
		{"mode": "stand", "mode_b": "hatch", "mix": 0.9, "spill": 1.0, "run": 0.5, "burst": [1, 2, 3, 12, 14], "jaw": 0.5, "flare": 0.9, "hp": -0.2},
		{"mode": "stand", "mode_b": "hatch", "mix": 0.75, "spill": 1.0, "run": 1.0, "burst": [1, 2, 3, 12, 14], "jaw": 0.3, "flare": 0.8, "hp": -0.1}]
	var pc: Array = []
	for j in 4:   # protective curl: wraps into a C round the brood, jaws out, crest flared; holds
		var u: float = [0.25, 0.6, 0.9, 1.0][j]
		pc.append({"mode": "stand", "mode_b": "curl", "mix": u, "jaw": lerpf(0.15, 0.55, u), "flare": lerpf(0.6, 1.0, u), "hp": 0.1, "wind": 0.3,
			"guard": clampf((u - 0.5) * 2.0, 0.0, 1.0)})
	var fe: Array = []
	for j in 6:   # feral (network cut): thrashing, head whipping, jaws snapping, crest flared, spines bristling, stamping
		var t := TAU * j / 6.0
		var snap := j % 2 == 0
		fe.append({"mode": "stand", "ph": j / 6.0, "hy": 1.2 * sin(t), "hz": 0.4 * cos(t), "jaw": 1.0 if snap else 0.2, "flare": 1.0, "bristle": 1.0,
			"tsw": 1.0, "bsw": 0.3, "hp": -0.1 + 0.2 * cos(t + 0.5), "pulse": 2.0, "wind": 1.0, "drip": 1.0 if snap else 0.0, "dust": 0.5, "seed": 11 + j})
	# death: recoils rearing with the jaws wide, staggers, the legs buckle, she slumps onto her belly, the head crashes
	# down, a last tail twitch, lies still; eyes and sacs go dark
	var de := [
		{"mode": "stand", "hz": 1.0, "rear": 0.4, "jaw": 1.0, "flare": 1.0, "hp": -0.3, "glow": 1.0, "wind": 0.6},
		{"mode": "stand", "hz": 0.3, "hy": 0.8, "bsw": 0.4, "drop": 0.1, "jaw": 0.7, "flare": 0.8, "glow": 0.9, "wind": 0.5},
		{"mode": "stand", "hz": -0.3, "hy": 1.0, "bsw": 0.3, "drop": 0.45, "jaw": 0.6, "flare": 0.6, "hp": 0.2, "glow": 0.75, "wind": 0.4},
		{"mode": "stand", "hz": -0.9, "hy": 1.2, "drop": 0.8, "jaw": 0.6, "flare": 0.45, "hp": 0.3, "glow": 0.55, "dust": 1.0, "seed": 21, "wind": 0.3},
		{"mode": "stand", "hz": -1.4, "hy": 1.3, "drop": 1.0, "jaw": 0.7, "flare": 0.35, "hp": 0.3, "glow": 0.4, "dust": 0.6, "seed": 22, "wind": 0.2},
		{"mode": "stand", "hz": -1.6, "hy": 1.3, "drop": 1.0, "tsw": 0.6, "sph": 0.2, "jaw": 0.6, "flare": 0.3, "hp": 0.3, "glow": 0.25, "wind": 0.1},
		{"mode": "stand", "hz": -1.6, "hy": 1.3, "drop": 1.0, "tsw": 0.25, "sph": 0.4, "jaw": 0.55, "flare": 0.25, "hp": 0.3, "glow": 0.1, "wind": 0.0},
		{"mode": "stand", "hz": -1.6, "hy": 1.3, "drop": 1.0, "jaw": 0.5, "flare": 0.2, "hp": 0.3, "glow": 0.0, "wind": 0.0}]
	return {
		"idle": {"kind": "idle", "fps": 5, "loop": true, "frames": idle},
		"crawl": {"kind": "move", "fps": 8, "loop": true, "frames": cr},
		"bite": {"kind": "attack", "fps": 10, "loop": false, "frames": bi},
		"hatch": {"kind": "signature", "fps": 8, "loop": false, "frames": ha},
		"protective_curl": {"kind": "defense", "fps": 8, "loop": false, "frames": pc},
		"feral": {"kind": "feral", "fps": 10, "loop": true, "frames": fe},
		"death": {"kind": "death", "fps": 8, "loop": false, "frames": de},
	}
