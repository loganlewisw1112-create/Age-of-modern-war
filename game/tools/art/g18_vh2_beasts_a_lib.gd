extends RefCounted
## G18 Vhessar v2, builder b1-beasts-a: shared parts for the war-beasts Mushhushshu, Ugallu and Anzu.
## One serpent bloodline (Q12 A): same darkened venom palette, frills and spines instead of horns (NO horns).
## Look bar = the approved Shedu redesign 2 (12:52 interview): horror war-beast, jagged bone plates, spikes, torn
## membranes, scars, layered fangs, nothing round. Code copied and adapted from g18_vh2_shedu.gd (grim_col, chains,
## torn membrane crown, banner cloth) so the pilot file is never imported.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const G = preload("res://tools/art/g18_vh2_gear.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")


static func wv(T: Dictionary, v: Vector3) -> Vector3:   # a local vector in world space, length kept
	return M.wm(T, v) - M.wm(T, Vector3.ZERO)


static func grim_col(bands: float, phase := 0.0) -> Callable:
	var k: Array = K.rp(K.SKIN_K)
	var d: Array = K.rp(K.SKIN_D2)
	var b: Array = K.rp(K.BELLY_P)
	var bd: Array = K.rp(K.BAND)
	return func(t: float, a: float) -> Array:
		var ca := cos(a)
		if ca < -0.62:
			return b
		if ca < 0.15:
			return d
		if bands > 0.0 and fposmod(t * bands + phase, 1.0) < 0.16:
			return bd
		return k


static func dark_col() -> Callable:   # limbs without the pale belly (keeps thighs from reading as padded)
	var k: Array = K.rp(K.SKIN_K)
	var d: Array = K.rp(K.SKIN_D2)
	return func(_t: float, a: float) -> Array:
		return k if cos(a) > 0.15 else d


static func flat(c: Color) -> Callable:
	var r: Array = K.rp(c)
	return func(_t: float, _a: float) -> Array:
		return r


## A hooked claw / talon: faceted (4 sides), from a through the knuckle b to the point c.
static func hook(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, c: Vector3, r: float, ramp: Array) -> void:
	var saved := K.DENS
	K.DENS = 1
	var d := (c - a).normalized()
	K.tube(pt, T, [a, b, c], [Vector2(r, r), Vector2(r * 0.6, r * 0.6), Vector2(r * 0.04, r * 0.04)],
		Vector3(0, 0, 1) if absf(d.z) < 0.9 else Vector3(1, 0, 0), func(_t, _a): return ramp, 4, 2, {"caps": false})
	K.DENS = saved


## A venom drop / spray bead (glowing acid glass) from a to b.
static func drop(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, r: float) -> void:
	var d := (b - a).normalized()
	K.tube(pt, T, [a, a.lerp(b, 0.55), b], [Vector2(r * 0.3, r * 0.3), Vector2(r, r), Vector2(r * 0.15, r * 0.15)],
		Vector3(0, 0, 1) if absf(d.z) < 0.9 else Vector3(1, 0, 0), flat(K.ACID), 6, 1, {"glass": true})


## Ragged team cloth (K.CLOTH, team mask) hanging from `top` along `down` (length l), `across` (width w), torn hem.
static func cloth(pt: Dictionary, Tw: Dictionary, top: Vector3, down: Vector3, across: Vector3, w: float, l: float, seed: int, rows := 4) -> void:
	var cl: Array = K.rp(K.CLOTH)
	var dn := down.normalized()
	var ac := across.normalized()
	var nrm := ac.cross(dn).normalized()
	var cols := 3
	for j in cols:
		var v0 := float(j) / cols - 0.5
		var v1 := float(j + 1) / cols - 0.5
		for i in rows:
			var u0 := float(i) / rows
			var u1 := float(i + 1) / rows
			var hem0 := 1.0 - (0.35 * H.rnd(seed * 31 + j) if i == rows - 1 else 0.0)
			var hem1 := 1.0 - (0.35 * H.rnd(seed * 31 + j + 1) if i == rows - 1 else 0.0)
			if i > 0 and H.rnd(seed * 97 + j * 7 + i) < 0.12:
				continue   # a hole torn through it
			var wav0 := nrm * 0.04 * sin(u0 * 5.0 + j)
			var wav1 := nrm * 0.04 * sin(u1 * 5.0 + j)
			var q := [top + ac * w * v0 + dn * l * u0 + wav0, top + ac * w * v1 + dn * l * u0 + wav0,
				top + ac * w * v1 + dn * l * u1 * hem1 + wav1, top + ac * w * v0 + dn * l * u1 * hem0 + wav1]
			var cc: Vector3 = (q[0] + q[2]) * 0.5
			M.face(pt, Tw, q, cc - nrm, cl, {"team": true, "edge": false})
			M.face(pt, Tw, q, cc + nrm, cl, {"team": true, "edge": false})


## Bloodline viper head in Th (x forward along the snout, z up), size s (skull ~1.15 s long). Triangular venom-gland
## skull, brow shards, two pairs of slit acid eyes (bloodline mark shared with the Shedu), a hinged lower jaw, two
## long folding viper fangs plus two rows of fangs per jaw, raw mouth, black forked tongue, venom strings, and a frill
## of bone spines with torn membrane around the back of the skull (Q12: frills replace horns; the top spine is the
## shortest so nothing reads as a horn pair). Returns {"tips": fang tips (world), "Tj": lower-jaw frame}.
static func viper_head(pt: Dictionary, Th: Dictionary, Tw: Dictionary, s: float, jaw: float, flare: float, tongue: float,
		nfr := 11, frl := 1.0, fseed := 5, fspan := Vector2(2.0, 2.3), glow := 1.0, S: Array = []) -> Dictionary:
	# M4: glow 1 = normal acid eyes, < 1 fades them to dark (death), > 1 adds blazing flares in the FX pass (feral)
	var eye_c: Color = K.ACID if glow >= 1.0 else K.SKIN_K.lerp(K.ACID, clampf(glow, 0.0, 1.0))
	var sk: Array = K.rp(K.SKIN_K)
	var skd: Array = K.rp(K.SKIN_D2)
	var bel: Array = K.rp(K.BELLY_P)
	var bone: Array = K.rp(K.BONE_Y)
	var bone_s: Array = K.rp(K.BONE_S)
	var fang: Array = K.rp(K.FANG)
	var raw: Array = K.rp(K.RAW)
	var cr := func(t: float, a: float) -> Array:
		var ca := cos(a)
		if ca < -0.55:
			return raw if (t > 0.3 and jaw > 0.15) else bel
		if ca < 0.1:
			return skd
		return sk
	K.tube(pt, Th, [Vector3(-0.52, 0, 0.02) * s, Vector3(-0.3, 0, 0.05) * s, Vector3(0.0, 0, 0.04) * s, Vector3(0.35, 0, 0.0) * s, Vector3(0.64, 0, -0.04) * s],
		[Vector2(0.22, 0.19) * s, Vector2(0.36, 0.22) * s, Vector2(0.27, 0.17) * s, Vector2(0.16, 0.12) * s, Vector2(0.06, 0.05) * s], Vector3(0, 0, 1), cr, 9, 2)
	# lower jaw, hinged under the venom glands
	var Tj := M.sub(Th, Vector3(-0.4, 0, -0.1) * s, 0.0, -0.95 * jaw)
	var lj := func(_t: float, a: float) -> Array:
		var ca := cos(a)
		if ca > 0.45:
			return raw
		if ca > -0.4:
			return skd
		return bel
	K.tube(pt, Tj, [Vector3(0, 0, 0), Vector3(0.35, 0, 0.0) * s, Vector3(0.72, 0, 0.0) * s, Vector3(0.98, 0, 0.02) * s],
		[Vector2(0.3, 0.1) * s, Vector2(0.24, 0.09) * s, Vector2(0.15, 0.07) * s, Vector2(0.05, 0.04) * s], Vector3(0, 0, 1), lj, 8, 2)
	# the gullet, ribbed raw flesh
	if jaw > 0.2:
		K.tube(pt, Th, [Vector3(-0.55, 0, -0.08) * s, Vector3(-0.3, 0, -0.1) * s], [Vector2(0.16, 0.14) * s, Vector2(0.18, 0.15) * s], Vector3(0, 0, 1),
			func(t, _a): return raw if fposmod(t * 4.0, 1.0) > 0.25 else K.rp(K.RAW.darkened(0.5)), 8, 1)
	var tips: Array = []
	for sd: float in [-1.0, 1.0]:
		# brow: a stack of jagged bone shards lying back over the eyes
		for i in 3:
			var c := Vector3(0.1 - 0.19 * i, sd * (0.21 + 0.035 * i), 0.18 + 0.02 * i) * s
			H.shard_n(pt, Th, c, Vector3(0, sd * 0.35, 1), Vector3(-1, sd * 0.04, 0.05), H.blade(0.12 * s, 0.3 * s, 0.6, 31 + i + int(sd) * 7), 0.04 * s, bone if i != 1 else bone_s)
		# lip plates: a row of small jagged bone scutes along the upper jaw line, pointing back
		for i in 4:
			var x := lerpf(0.5, -0.12, float(i) / 3.0)
			var c := Vector3(x, sd * lerpf(0.11, 0.3, float(i) / 3.0), -0.02) * s
			H.shard_n(pt, Th, c, Vector3(0.1, sd, 0.3), Vector3(-1, 0, 0.1), H.blade(0.07 * s, 0.2 * s, 0.7, 61 + i + int(sd) * 4), 0.025 * s, bone_s)
		# cheek plates over the venom glands
		H.shard_n(pt, Th, Vector3(-0.32, sd * 0.36, -0.02) * s, Vector3(0, sd, 0.1), Vector3(-1, 0, -0.2), H.blade(0.16 * s, 0.34 * s, 0.7, 41 + int(sd)), 0.04 * s, bone_s)
		# two pairs of slit-pupil acid eyes
		for e in 2:
			var ez := 0.1 - 0.035 * e
			var e0 := Vector3(0.06 - 0.17 * e, sd * (0.27 - 0.01 * e) - sd * ez * 0.0, ez) * s
			var ew := (0.085 - 0.03 * e) * s
			var eh := (0.045 - 0.014 * e) * s
			var nl := Vector3(0.25, sd, 0.35)
			M.dpoly(pt, Th, [e0 + Vector3(ew, 0, -0.005 * s), e0 + Vector3(0, sd * 0.01 * s, eh), e0 + Vector3(-ew, 0, 0.0), e0 + Vector3(0, sd * 0.01 * s, -eh)], eye_c, nl)
			if glow > 1.0 and e == 0:
				fx_eye(S, Tw, M.wm(Th, e0 + Vector3(0, sd * 0.02, 0) * s), M.wdir(Th, nl), 0.07 * s * glow)
			var e1 := e0 + Vector3(0, sd * 0.012 * s, 0)
			M.dpoly(pt, Th, [e1 + Vector3(0.008 * s, 0, eh * 0.95), e1 + Vector3(-0.008 * s, 0, eh * 0.95), e1 + Vector3(-0.008 * s, 0, -eh * 0.95), e1 + Vector3(0.008 * s, 0, -eh * 0.95)], K.TONGUE, nl)
		# nostril pit
		M.dpoly(pt, Th, [Vector3(0.55, sd * 0.05, 0.04) * s, Vector3(0.5, sd * 0.07, 0.06) * s, Vector3(0.47, sd * 0.06, 0.04) * s], K.TONGUE, Vector3(0.6, sd * 0.4, 0.5))
		# upper fang rows: outer and an inner layered row
		for i in 7:
			var u := float(i) / 6.0
			var x := lerpf(-0.18, 0.48, u) * s
			var y := sd * lerpf(0.28, 0.1, u) * s
			H.spike(pt, Th, Vector3(x, y, -0.09 * s), Vector3(x + 0.02 * s, y * 0.96, -(0.19 + 0.04 * (i % 2)) * s), 0.022 * s, fang)
			if i % 2 == 0:
				H.spike(pt, Th, Vector3(x + 0.04 * s, y * 0.68, -0.08 * s), Vector3(x + 0.05 * s, y * 0.64, -0.17 * s), 0.018 * s, fang)
		# the long viper fang: folds back when shut, swings forward when the jaw opens
		var fb := Vector3(0.44, sd * 0.09, -0.06) * s
		var fd := Vector3(0.08 + 0.55 * jaw, 0, -1).normalized()
		var ft := fb + fd * 0.42 * s
		hook(pt, Th, fb, fb + fd * 0.22 * s + Vector3(0.02, 0, 0) * s, ft, 0.04 * s, fang)
		tips.append(M.wm(Th, ft))
		# lower fang rows
		for i in 6:
			var u := float(i) / 5.0
			var x := lerpf(0.15, 0.82, u) * s
			var y := sd * lerpf(0.22, 0.06, u) * s
			H.spike(pt, Tj, Vector3(x, y, 0.06 * s), Vector3(x + 0.01 * s, y, (0.15 + 0.04 * (i % 2)) * s), 0.02 * s, fang)
			if i % 2 == 1:
				H.spike(pt, Tj, Vector3(x - 0.03 * s, y * 0.65, 0.05 * s), Vector3(x - 0.02 * s, y * 0.62, 0.13 * s), 0.016 * s, fang)
	# nasal ridge: low bone scutes down the snout
	for i in 4:
		var x := lerpf(0.52, 0.0, float(i) / 3.0)
		var c := Vector3(x, 0, lerpf(0.06, 0.2, float(i) / 3.0)) * s
		H.shard_n(pt, Th, c, Vector3(0.15, 0, 1), Vector3(-1, 0, 0.1), H.blade(0.09 * s, 0.2 * s, 0.6, 71 + i), 0.03 * s, bone_s if i % 2 == 0 else bone)
	# venom strings from the fangs to the lower jaw, drips
	if jaw > 0.3:
		for sd: float in [-1.0, 1.0]:
			var a: Vector3 = tips[0 if sd < 0.0 else 1]
			var b := M.wm(Tj, Vector3(0.7, sd * 0.1, 0.05) * s)
			for k in 4:
				var t0 := k / 4.0
				var t1 := (k + 1) / 4.0
				var sag := Vector3(0, 0, -0.1 * s)
				M.dline(pt, Tw, a.lerp(b, t0) + sag * sin(PI * t0), a.lerp(b, t1) + sag * sin(PI * t1), K.ACID)
			drop(pt, Tw, a, a + Vector3(0, 0, -0.14 * s), 0.025 * s)
	# forked black tongue
	if tongue > 0.05:
		var t0 := Vector3(0.25, 0, -0.1) * s
		var t1 := t0 + Vector3(0.55 * tongue + 0.2, 0, -0.06 - 0.25 * jaw) * s
		K.tube(pt, Th, [t0, t0.lerp(t1, 0.5) + Vector3(0, 0, 0.05) * s, t1], [Vector2(0.04, 0.025) * s, Vector2(0.035, 0.022) * s, Vector2(0.025, 0.016) * s], Vector3(0, 0, 1), flat(K.TONGUE), 6, 1)
		for sd: float in [-1.0, 1.0]:
			H.spike(pt, Th, t1, t1 + Vector3(0.22, sd * 0.1, 0.03 * sd) * s, 0.025 * s, K.rp(K.TONGUE))
	# frill: bone spines fanned round the back of the skull, torn membrane between, barbs on the spines
	var r0 := Vector3(-0.42, 0, 0.04) * s
	var spines: Array = []
	for i in nfr:
		var u := float(i) / (nfr - 1) * 2.0 - 1.0
		var th := u * lerpf(fspan.x, fspan.y, flare)
		var rad := Vector3(0, sin(th), cos(th))
		var dirn := (Vector3(-lerpf(0.95, 0.32, flare), 0, 0) + rad * lerpf(0.38, 1.0, flare)).normalized()
		var ln := s * frl * (0.42 + 0.7 * sin(clampf(absf(th) * 0.9, 0.0, PI))) * lerpf(0.8, 1.0, flare)
		var tip := r0 + dirn * ln
		spines.append(M.wm(Th, tip))
		H.spike(pt, Th, r0 + dirn * 0.12 * s, tip, 0.05 * s, bone if i % 2 == 0 else bone_s)
		if i % 2 == 1:
			var bk := r0 + dirn * ln * 0.62
			H.spike(pt, Th, bk, bk + (Vector3(-0.6, 0, 0) + rad * 0.4).normalized() * 0.18 * s, 0.025 * s, bone)
	H.torn_membrane(pt, Tw, M.wm(Th, r0), spines, K.rp(K.SKIN_D2), fseed, 0.35, 0.9)
	return {"tips": tips, "Tj": Tj}


## Lion foreleg (Q12: Mesopotamian silhouette kept): heavy shoulder, elbow back, bone-plated forearm, broad paw,
## four long hooked claws and a dewclaw spur. World points: sh shoulder, foot paw contact. claw 0..1 splays them.
static func lion_leg(lp: Dictionary, Tw: Dictionary, T: Dictionary, sh: Vector3, foot: Vector3, sd: float, sc: float, claw := 0.0) -> void:
	var up := Vector3(0, 0, 1)
	var fwd := M.wdir(T, Vector3(1, 0, 0))
	var side := M.wdir(T, Vector3(0, 1, 0)) * sd
	var bone: Array = K.rp(K.BONE_Y)
	var bone_s: Array = K.rp(K.BONE_S)
	var wrist := foot + up * 0.2 * sc - fwd * 0.05 * sc
	var elbow := K.ik(sh, wrist, 0.72 * sc, 0.66 * sc, -fwd + up * 0.1)
	K.blob(lp, Tw, sh + up * 0.04 * sc, Vector3(0.34, 0.26, 0.36) * sc, K.rp(K.SKIN_K), float(T.yaw), -0.6, 0.0)
	K.tube(lp, Tw, [sh, sh.lerp(elbow, 0.5), elbow], [Vector2(0.3, 0.34) * sc, Vector2(0.25, 0.28) * sc, Vector2(0.17, 0.19) * sc], -fwd, grim_col(0.0), 9, 2)
	K.tube(lp, Tw, [elbow, elbow.lerp(wrist, 0.5), wrist], [Vector2(0.17, 0.19) * sc, Vector2(0.15, 0.15) * sc, Vector2(0.11, 0.11) * sc], -fwd, grim_col(0.0), 9, 2)
	H.spike(lp, Tw, elbow, elbow + (-fwd * 0.8 + side * 0.25 + up * 0.25).normalized() * 0.36 * sc, 0.07 * sc, bone)   # elbow spur
	var fd := (wrist - elbow).normalized()
	for i in 2:   # forearm bone plating on the front-outer face
		var c := elbow.lerp(wrist, 0.3 + 0.35 * i) + (fwd * 0.75 + side * 0.55).normalized() * 0.14 * sc
		H.shard_n(lp, Tw, c, fwd * 0.75 + side * 0.55, -fd, H.blade(0.2 * sc, 0.34 * sc, 0.6, 70 + i + int(sd) * 3), 0.04 * sc, bone if i == 0 else bone_s)
	# paw
	K.tube(lp, Tw, [wrist, foot + up * 0.09 * sc + fwd * 0.12 * sc], [Vector2(0.12, 0.11) * sc, Vector2(0.18, 0.08) * sc], up, flat(K.SKIN_K), 8, 1)
	var fg: Array = K.rp(K.FANG)
	for t in 4:
		var spread := (t - 1.5) * (0.075 + 0.04 * claw) * sc
		var tb := foot + up * 0.07 * sc + fwd * 0.2 * sc + side * spread
		var cd := (fwd + side * spread * 1.5).normalized()
		hook(lp, Tw, tb, tb + cd * (0.17 + 0.08 * claw) * sc + up * 0.04 * sc, tb + cd * (0.28 + 0.1 * claw) * sc - up * 0.12 * sc, 0.035 * sc, fg)
	var dw := wrist - fwd * 0.06 * sc - side * 0.04 * sc
	hook(lp, Tw, dw, dw - fwd * 0.12 * sc - up * 0.02 * sc, dw - fwd * 0.2 * sc - up * 0.12 * sc, 0.03 * sc, fg)


## Raptor hind leg (Q12): heavy thigh with bone-quill plates (the old feathers), knee forward, high hock, long
## metatarsus, three hooked talons and a raised sickle killing claw. World points: hip, foot. sc = size.
static func raptor_leg(lp: Dictionary, Tw: Dictionary, T: Dictionary, hip: Vector3, foot: Vector3, sd: float, sc: float, sickle := 0.0, tk := 1.0, pale := true) -> void:
	var up := Vector3(0, 0, 1)
	var fwd := M.wdir(T, Vector3(1, 0, 0))
	var side := M.wdir(T, Vector3(0, 1, 0)) * sd
	var bone: Array = K.rp(K.BONE_Y)
	var bone_s: Array = K.rp(K.BONE_S)
	var fg: Array = K.rp(K.FANG)
	var ank := foot + up * 0.5 * sc - fwd * 0.2 * sc
	var knee := K.ik(hip, ank, 0.72 * sc, 0.78 * sc, fwd + up * 0.2)
	var lc: Callable = grim_col(0.0) if pale else dark_col()
	K.tube(lp, Tw, [hip + up * 0.1 * sc, hip.lerp(knee, 0.45), knee], [Vector2(0.3, 0.34) * sc * tk, Vector2(0.27, 0.29) * sc * tk, Vector2(0.14, 0.15) * sc], -fwd, lc, 9, 2)
	K.tube(lp, Tw, [knee, knee.lerp(ank, 0.5), ank], [Vector2(0.14, 0.15) * sc, Vector2(0.1, 0.1) * sc, Vector2(0.075, 0.075) * sc], -fwd, lc, 8, 2)
	K.tube(lp, Tw, [ank, ank.lerp(foot, 0.5), foot + up * 0.06 * sc], [Vector2(0.075, 0.075) * sc, Vector2(0.065, 0.06) * sc, Vector2(0.075, 0.05) * sc], -fwd, flat(K.SKIN_K), 7, 1)
	# bone quills over the thigh, pointing down and back
	var td := (knee - hip).normalized()
	for i in 4:
		var c := hip.lerp(knee, 0.25 + 0.17 * i) + side * 0.24 * sc * tk - fwd * (0.06 * i) * sc + up * 0.05 * sc
		H.shard_n(lp, Tw, c, side + up * 0.2 - fwd * 0.3, (td - fwd * 0.6).normalized(), H.blade(0.2 * sc, 0.48 * sc, 0.7, 80 + i + int(sd) * 5), 0.045 * sc, bone_s if i % 2 == 0 else bone)
	H.spike(lp, Tw, ank, ank - fwd * 0.26 * sc + up * 0.08 * sc, 0.05 * sc, bone)   # hock spur
	for i in 3:   # scutes down the front of the metatarsus
		var c := ank.lerp(foot, 0.2 + 0.28 * i) + fwd * 0.07 * sc
		H.shard_n(lp, Tw, c, fwd, (ank - foot).normalized(), H.blade(0.1 * sc, 0.16 * sc, 0.3, 90 + i), 0.025 * sc, bone_s)
	for t in 3:
		var tb := foot + up * 0.06 * sc + fwd * 0.05 * sc + side * (t - 1) * 0.08 * sc
		var cd := (fwd + side * (t - 1) * 0.3).normalized()
		hook(lp, Tw, tb, tb + cd * 0.2 * sc + up * 0.03 * sc, tb + cd * 0.32 * sc - up * 0.1 * sc, 0.04 * sc, fg)
	# the sickle claw, held up off the ground (raised to strike when sickle > 0)
	var sb := foot + up * 0.12 * sc - side * 0.06 * sc + fwd * 0.04 * sc
	var sa := lerpf(0.0, 0.6, sickle)
	var sdir := (fwd * cos(sa) + up * sin(sa)).normalized()
	hook(lp, Tw, sb, sb + sdir * 0.16 * sc + up * 0.14 * sc, sb + sdir * 0.34 * sc + up * 0.06 * sc, 0.05 * sc, fg)


## Dorsal bone crest along a tube spine P (local to Tf; returned by K.tube), from index i0 to i1 every `step`.
static func crest(pt: Dictionary, Tf: Dictionary, P: Array, R: Array, upv: Vector3, i0: int, i1: int, step: int, w: float, l: float, seed: int, back_bias := 0.3) -> void:
	var bone: Array = K.rp(K.BONE_Y)
	var bone_s: Array = K.rp(K.BONE_S)
	var i := i0
	var n := 0
	while i <= i1 and i < P.size():
		var p: Vector3 = P[i]
		var tg: Vector3 = ((P[mini(i + 1, P.size() - 1)] as Vector3) - (P[maxi(i - 1, 0)] as Vector3)).normalized()
		var sdv := tg.cross(upv).normalized()
		var dors := sdv.cross(tg).normalized()
		var rr: Vector2 = R[i]
		var c := p + dors * rr.y * 0.92
		var k := float(n % 3) * 0.12
		H.shard_n(pt, Tf, c, sdv, (dors - tg * back_bias).normalized(), H.blade(w * (0.9 + k), l * (0.85 + k * 1.5), 0.6, seed + n), 0.04 + w * 0.12, bone if n % 2 == 0 else bone_s)
		i += step
		n += 1


# ------------------------------------------------------------------ M4 effects (s2-beasts-a). Effect-only geometry:
# every helper below draws nothing when K.FX is false (the sheet tool lays the FX pass over the outlined body).
const EARTH := Color8(104, 78, 48)       # kicked-up earth (brown, never a Machine grey)
const EARTH_D := Color8(70, 52, 32)
const EARTH_L := Color8(146, 112, 70)
const UPZ := Vector3(0, 0, 1)


static func _upv(d: Vector3) -> Vector3:
	return UPZ if absf(d.normalized().z) < 0.9 else Vector3(1, 0, 0)


## Earth clods and dust shards kicked up round c (radius R0), thrown back along `back` if given.
static func fx_dust(S: Array, Tw: Dictionary, c: Vector3, R0: float, seed: int, n := 9, back := Vector3.ZERO, sz := 1.0) -> void:
	if not K.FX:
		return
	var pt := M.part(S, 1, 0.05)
	var cols: Array = [K.rp(EARTH), K.rp(EARTH_D), K.rp(EARTH_L)]
	for i in n:
		var an := TAU * i / float(n) + H.rnd(seed + i)
		var dr := (Vector3(cos(an), sin(an), 0.0) + back).normalized()
		var p := c + dr * R0 * (0.6 + 0.6 * H.rnd(seed + 20 + i)) + UPZ * (0.1 + 0.45 * H.rnd(seed + 40 + i)) * sz
		var s := (0.12 + 0.16 * H.rnd(seed + 60 + i)) * sz
		H.shard_n(pt, Tw, p, dr, (dr + UPZ * 1.5).normalized(), H.blade(s, s * 2.0, 0.8, seed + 80 + i), 0.03, cols[i % 3])


## Arc of venom light (shock rings, sonic rings, swing trails): centre c, plane e1/e2, radius R, angles a0..a1, width w.
static func fx_arc(S: Array, Tw: Dictionary, c: Vector3, e1: Vector3, e2: Vector3, R: float, a0: float, a1: float, w: float, col := K.ACID) -> void:
	if not K.FX:
		return
	var gp := M.part(S, 1, 0.06)
	var ring: Array = []
	var rr: Array = []
	for j in 17:
		var an := lerpf(a0, a1, j / 16.0)
		ring.append(c + e1 * cos(an) * R + e2 * sin(an) * R)
		rr.append(Vector2(w, w) * (0.35 + 0.65 * sin(PI * j / 16.0)))
	var ramp: Array = K.rp(col)
	K.tube(gp, Tw, ring, rr, e1.cross(e2).normalized(), func(_t, _a): return ramp, 5, 1, {"glass": true})


## Star of jagged venom-light shards (impact flash).
static func fx_burst(S: Array, Tw: Dictionary, p: Vector3, r: float, seed: int, n := 9) -> void:
	if not K.FX:
		return
	var bp := M.part(S, 1, 0.1)
	for i in n:
		var a := TAU * i / float(n) + H.rnd(seed + i)
		var e := (H.rnd(seed + 20 + i) - 0.3) * 1.4
		var dr := Vector3(cos(a) * cos(e), sin(a) * cos(e), sin(e)).normalized()
		var sd := dr.cross(_upv(dr)).normalized()
		H.shard_n(bp, Tw, p + dr * r * 0.45, sd, dr, H.blade(r * 0.16, r * (0.6 + 0.5 * H.rnd(seed + 40 + i)), 0.8, seed + 60 + i), 0.02,
			K.rp(K.ACID if i % 2 else K.ACID_D), {"glass": true})


## Venom spray: acid glass slivers thrown from c along dir.
static func fx_venom(S: Array, Tw: Dictionary, c: Vector3, dir: Vector3, n: int, reach: float, seed: int, spread := 0.7) -> void:
	if not K.FX:
		return
	var vp := M.part(S, 1, 0.08)
	var dn := dir.normalized()
	var ramp: Array = K.rp(K.ACID)
	for i in n:
		var id := seed * 97 + i * 5
		var rv := Vector3(H.rnd(id) - 0.5, H.rnd(id + 1) - 0.5, H.rnd(id + 2) - 0.5) * spread
		var d := (dn + rv).normalized()
		var p := c + d * reach * (0.2 + 0.8 * H.rnd(id + 3))
		var ln := (0.14 + 0.3 * H.rnd(id + 4)) * reach / 1.5
		K.tube(vp, Tw, [p - d * ln, p, p + d * ln * 0.4], [Vector2(0.02, 0.02), Vector2(0.06, 0.06), Vector2(0.012, 0.012)], _upv(d),
			func(_t, _a): return ramp, 5, 1, {"glass": true, "caps": false})


## Blazing eye flare: a glowing acid diamond round world point p (normal nl), size r.
static func fx_eye(S: Array, Tw: Dictionary, p: Vector3, nl: Vector3, r: float) -> void:
	if not K.FX:
		return
	var ep := M.part(S, 1, 0.12)
	var sd := nl.cross(UPZ).normalized()
	if sd.length() < 0.1:
		sd = Vector3(1, 0, 0)
	M.dpoly(ep, Tw, [p + sd * r * 1.6, p + UPZ * r * 0.7, p - sd * r * 1.6, p - UPZ * r * 0.7], K.ACID, nl)
