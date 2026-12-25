extends RefCounted
## G18 Vhessar v2 pilot 2, redesign 2 (owner 2026-12-10 12:52: "shedu and lancer look like fucking toys -- lets
## completely rethink both"). Shedu answers: Q1 horror war-beast (gaunt, sinewy, jagged bone-plate, exposed ribs,
## layered fang rows, scars, venom; nothing round), Q2 hunched quadruped (huge raised shoulders, longer clawed
## forelimbs, low head on a thick armoured neck), Q3 split-jaw viper (jaw opens in four sections lined with fang rows,
## venom strings, spined hood), Q4 torn bone-spine wings (folded like a tattered cloak, spread to threaten), Q5 bone
## plate + war-fittings (bronze spikes driven into the plates, chains, trophy skulls, team war-banner), Q6 darkened
## venom palette. Lamassu kept as silhouette (Q12 A of the first v2 interview): bull-heavy forequarters, crown (hood),
## beard (throat spines), wings. NO horns. Signature (v1 slot): gate-breaker charge.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const G = preload("res://tools/art/g18_vh2_gear.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")
const B = preload("res://tools/art/g18_vh2_beasts_a_lib.gd")   # M4: effect helpers only (s2-beasts-a)

const NAME := "Shedu"
const SIZE_M := 12.2
const CELL := Vector2i(188, 140)
const PIV := Vector2(95, 90)

const SPRITE_CANVAS := Vector2i(160, 120)

# torso cross-sections in the body frame (x forward from the hips, z up): [x, z centre, across r, dorsal r]
const TORSO := [[-0.5, 0.05, 0.62, 0.6], [0.2, 0.08, 0.8, 0.78], [1.2, 0.35, 0.66, 0.82], [2.2, 0.85, 1.0, 1.1],
	[3.1, 1.1, 1.18, 1.12], [3.8, 0.75, 0.85, 0.9]]


static func tor(x: float) -> Vector4:
	var xx := clampf(x, -0.5, 3.8)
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


## Four-section split jaw on the head frame Th (x forward). jaw 0..1 opens all four sections; returns tips (world).
static func split_head(pt: Dictionary, Th: Dictionary, s: float, jaw: float, flare: float, Tw: Dictionary, glow := 1.0, S: Array = []) -> Dictionary:
	var eye_c: Color = K.ACID if glow >= 1.0 else K.SKIN_K.lerp(K.ACID, clampf(glow, 0.0, 1.0))   # M4: eyes fade on death
	var sk: Array = K.rp(K.SKIN_K)
	var skd: Array = K.rp(K.SKIN_D2)
	var bone: Array = K.rp(K.BONE_Y)
	var fang: Array = K.rp(K.FANG)
	var raw: Array = K.rp(K.RAW)
	# cranium: low, wide at the hinges, angular brow shards; throat of raw flesh behind the jaws
	K.tube(pt, Th, [Vector3(-0.6, 0, 0.05) * s, Vector3(-0.35, 0, 0.12) * s, Vector3(-0.12, 0, 0.1) * s, Vector3(-0.02, 0, 0.06) * s],
		[Vector2(0.42, 0.3) * s, Vector2(0.5, 0.32) * s, Vector2(0.44, 0.26) * s, Vector2(0.3, 0.18) * s], Vector3(0, 0, 1), grim_col(0.0), 8, 2)
	# the throat: a raw, ribbed gullet in the middle of the four jaws, a black forked tongue lashing out of it
	K.tube(pt, Th, [Vector3(-0.5, 0, -0.02) * s, Vector3(-0.2, 0, -0.02) * s, Vector3(-0.05, 0, -0.02) * s],
		[Vector2(0.22, 0.2) * s, Vector2(0.2, 0.18) * s, Vector2(0.17, 0.15) * s], Vector3(0, 0, 1), func(t, _a): return raw if fposmod(t * 6.0, 1.0) > 0.2 else K.rp(K.RAW.darkened(0.5)), 8, 2)
	if jaw > 0.3:
		var t0 := Vector3(0.2, 0, -0.04) * s
		var t1 := t0 + Vector3(0.75 * jaw, 0, -0.12) * s
		K.tube(pt, Th, [t0, t0.lerp(t1, 0.5) + Vector3(0, 0, 0.06) * s, t1], [Vector2(0.05, 0.03) * s, Vector2(0.045, 0.028) * s, Vector2(0.035, 0.02) * s], Vector3(0, 0, 1), func(_t, _a): return K.rp(K.TONGUE), 6, 1)
		for sd2: float in [-1.0, 1.0]:
			H.spike(pt, Th, t1, t1 + Vector3(0.25, sd2 * 0.12, 0.03) * s, 0.03 * s, K.rp(K.TONGUE))
	for sd: float in [-1.0, 1.0]:
		# brow ridge: a stack of jagged bone shards sweeping back over the eyes
		for i in 3:
			var c := Vector3(0.05 - 0.22 * i, sd * (0.32 + 0.04 * i), 0.3 + 0.03 * i) * s
			H.shard_n(pt, Th, c, Vector3(0, sd * 0.6, 1), Vector3(-1, 0, 0.25), H.blade(0.18 * s, 0.42 * s, 0.6, 31 + i + int(sd) * 7), 0.05 * s, bone)
		# two pairs of deep-set eyes (a predator that watches in front and to the side)
		for e in 2:
			var e0 := Vector3(0.1 - 0.2 * e, sd * (0.4 - 0.03 * e), 0.17 - 0.03 * e) * s
			M.dpoly(pt, Th, [e0 + Vector3(0.06, 0, -0.01) * s, e0 + Vector3(0, sd * 0.005, 0.025) * s, e0 + Vector3(-0.06, 0, 0.0) * s, e0 + Vector3(0, -sd * 0.005, -0.025) * s],
				eye_c, Vector3(0.3, sd, 0.3))
			if glow > 1.0 and e == 0:   # M4 feral: blazing eyes (FX pass only)
				B.fx_eye(S, Tw, M.wm(Th, e0 + Vector3(0, sd * 0.03, 0) * s), M.wdir(Th, Vector3(0.3, sd, 0.3)), 0.09 * s * glow)
	# the four jaw sections, hinged at the back of the cranium; each lined with a fang row, big fang at the tip
	var tips: Array = []
	for up: float in [1.0, -1.0]:
		for sd: float in [-1.0, 1.0]:
			var open_y := sd * ((0.5 if up > 0.0 else 0.3) * jaw)
			var open_p := up * (0.28 * jaw if up > 0.0 else 0.85 * jaw)
			var Tj := M.sub(Th, Vector3(-0.35, sd * 0.18, up * 0.02) * s, open_y, open_p)
			var len := (1.15 if up > 0.0 else 1.05) * s
			var w := 0.2 * s
			K.tube(pt, Tj, [Vector3(0, 0, 0), Vector3(len * 0.45, sd * 0.03 * s, up * 0.02 * s), Vector3(len * 0.85, sd * -0.02 * s, up * -0.02 * s), Vector3(len, sd * -0.06 * s, up * -0.05 * s)],
				[Vector2(w, 0.16 * s), Vector2(w * 0.9, 0.13 * s), Vector2(w * 0.55, 0.08 * s), Vector2(w * 0.2, 0.04 * s)], Vector3(0, 0, up),
				func(_t, a2): return (skd if up > 0.0 else K.rp(K.BELLY_P)) if cos(a2) > 0.2 else (sk if cos(a2) > -0.5 else raw), 7, 2)
			# outer bone plating on the upper sections
			if up > 0.0:
				H.shard_n(pt, Tj, Vector3(len * 0.5, sd * 0.1 * s, 0.13 * s), Vector3(0, sd * 0.4, 1), Vector3(1, 0, 0), H.blade(0.2 * s, len * 0.7, 0.5, 51 + int(sd)), 0.04 * s, bone)
			# fang row on the inner edge (pointing into the mouth), one long fang at the tip
			for i in 6:
				var f := len * (0.25 + 0.11 * i)
				var base := Vector3(f, -sd * 0.08 * s, -up * 0.07 * s)
				H.spike(pt, Tj, base, base + Vector3(0.02 * s, -sd * 0.04 * s, -up * (0.12 + 0.02 * (i % 2)) * s), 0.025 * s, fang)
			var tb := Vector3(len * 0.95, -sd * 0.04 * s, -up * 0.04 * s)
			var tt := tb + Vector3(0.12 * s, -sd * 0.06 * s, -up * 0.38 * s)
			H.spike(pt, Tj, tb, tt, 0.05 * s, fang)
			tips.append(M.wm(Tj, tt))
	# venom strings between the open sections
	if jaw > 0.35:
		var vp := M.part([], 0)
		for i in 4:
			var a: Vector3 = tips[i]
			var b: Vector3 = tips[(i + 1) % 4]
			for k in 4:
				var t0 := k / 4.0
				var t1 := (k + 1) / 4.0
				var sag := Vector3(0, 0, -0.15 * s)
				M.dline(pt, Tw, a.lerp(b, t0) + sag * sin(PI * t0), a.lerp(b, t1) + sag * sin(PI * t1), K.ACID)
	# spined hood: bone spines radiating from behind the skull, torn membrane between (the lamassu crown)
	var r0 := Vector3(-0.55, 0, 0.1) * s
	var spines: Array = []
	var nsp := 9
	for i in nsp:
		var u := float(i) / (nsp - 1) * 2.0 - 1.0
		var spread := lerpf(0.45, 1.55, flare) * u
		var ln := lerpf(1.9, 1.2, absf(u)) * s * lerpf(0.75, 1.0, flare)
		var dirn := Vector3(-lerpf(0.9, 0.35, flare), sin(spread), cos(spread) * lerpf(0.5, 1.0, flare)).normalized()
		var tip := r0 + dirn * ln
		spines.append(M.wm(Th, tip))
		H.spike(pt, Th, r0 + dirn * 0.15 * s, tip, 0.07 * s, bone)
	H.torn_membrane(pt, Tw, M.wm(Th, r0), spines, K.rp(K.SKIN_D2), 7, 0.35, 0.9)
	# beard: throat spines hanging under the jaw hinge
	for i in 5:
		var y := (-0.3 + 0.15 * i) * s
		var b0 := Vector3(-0.35 * s, y, -0.22 * s)
		H.spike(pt, Th, b0, b0 + Vector3(0.2 * s, y * 0.3, -(0.7 - absf(y) * 0.8) * s), 0.05 * s, bone)
	return {"tips": tips}


static func build(S: Array, T: Dictionary, a: Dictionary) -> Dictionary:
	var Tw := K.W(T)
	var ph := float(a.get("ph", -1.0))
	var stride := float(a.get("stride", 1.6))
	var lift := float(a.get("lift", 0.5))
	var hz := float(a.get("hz", 2.25))
	var pitch := float(a.get("pitch", 0.0))
	var Tb := M.sub(T, Vector3(-1.8, 0, hz), 0.0, pitch, float(a.get("roll", 0.0)))   # body frame at the hips
	var out := {"T": Tb}
	var bone: Array = K.rp(K.BONE_Y)
	var bone_s: Array = K.rp(K.BONE_S)
	var brz: Array = K.rp(K.BRONZE)
	var lp := M.part(S, 1, 0.01)
	# ---- forelimbs: long, heavy, clawed (elbows back), bone plates on the forearm
	var rake := float(a.get("rake", 0.0))   # right foreleg raised for a claw strike
	for sd: float in [-1.0, 1.0]:
		var sh := M.wm(Tb, Vector3(3.2, sd * 0.95, 0.55))
		var g := Vector2.ZERO
		if ph >= 0.0:
			g = K.gait(ph + (0.25 if sd > 0.0 else 0.75), stride, lift)
		var foot := M.wm(T, Vector3(1.75 + g.x, sd * 1.35, g.y))
		if sd > 0.0 and rake > 0.0:
			foot = foot.lerp(sh + wv(Tb, Vector3(1.9, 0.3, 0.5)), rake)
		var wrist := foot + Vector3(0, 0, 0.32)
		var elbow := K.ik(sh, wrist, 1.45, 1.45, M.wdir(T, Vector3(-1, sd * 0.3, 0.1)))
		K.blob(lp, Tw, sh + Vector3(0, 0, 0.1), Vector3(0.6, 0.55, 0.6), K.rp(K.SKIN_K))   # shoulder mass
		K.tube(lp, Tw, [sh, sh.lerp(elbow, 0.5), elbow], [Vector2(0.48, 0.52), Vector2(0.4, 0.44), Vector2(0.3, 0.3)], M.wdir(T, Vector3(-1, 0, 0)), grim_col(0.0), 9, 2)
		K.tube(lp, Tw, [elbow, elbow.lerp(wrist, 0.5), wrist], [Vector2(0.3, 0.3), Vector2(0.26, 0.24), Vector2(0.2, 0.18)], M.wdir(T, Vector3(-1, 0, 0)), grim_col(0.0), 9, 2)
		H.spike(lp, Tw, elbow, elbow + M.wdir(T, Vector3(-0.8, sd * 0.2, 0.3)) * 0.55, 0.12, bone)   # elbow spur
		var fd := (wrist - elbow).normalized()
		var fo := fd.cross(Vector3(0, 0, 1)).normalized() * sd
		for i in 3:   # forearm bone plating
			var c := elbow.lerp(wrist, 0.2 + 0.25 * i) + fo * 0.27 + Vector3(0, 0, 0.05)
			H.shard_n(lp, Tw, c, fo + Vector3(0, 0, 0.3), -fd, H.blade(0.34, 0.5, 0.6, 70 + i), 0.06, bone)
		# hand: broad palm, four long hooked talons
		K.tube(lp, Tw, [wrist, foot + Vector3(0.15, 0, 0.12)], [Vector2(0.22, 0.18), Vector2(0.3, 0.12)], Vector3(0, 0, 1), func(_t, _a): return K.rp(K.SKIN_K), 8, 1)
		var fwd := M.wdir(T, Vector3(1, 0, 0)) if rake <= 0.0 or sd < 0.0 else (foot - elbow).normalized()
		var sdd := M.wdir(T, Vector3(0, 1, 0))
		for t in 4:
			var tb := foot + Vector3(0, 0, 0.1) + sdd * (t - 1.5) * 0.14 + fwd * 0.2
			H.spike(lp, Tw, tb, tb + fwd * 0.55 + Vector3(0, 0, -0.22), 0.07, K.rp(K.FANG))
	# ---- hind legs: thick thigh, digitigrade, three talons
	for sd: float in [-1.0, 1.0]:
		var hip := M.wm(Tb, Vector3(0.0, sd * 0.78, -0.05))
		var g := Vector2.ZERO
		if ph >= 0.0:
			g = K.gait(ph + (0.0 if sd > 0.0 else 0.5), stride, lift)
		var foot := M.wm(T, Vector3(-1.75 + g.x, sd * 1.1, g.y))
		var ank := foot + M.wdir(T, Vector3(-0.35, 0, 0.6))
		var knee := K.ik(hip, ank, 1.25, 1.2, M.wdir(T, Vector3(1, 0, 0.2)))
		K.tube(lp, Tw, [hip + Vector3(0, 0, 0.2), hip.lerp(knee, 0.45), knee], [Vector2(0.62, 0.66), Vector2(0.55, 0.5), Vector2(0.3, 0.3)], M.wdir(T, Vector3(-1, 0, 0)), grim_col(0.0), 9, 2)
		K.tube(lp, Tw, [knee, knee.lerp(ank, 0.5), ank], [Vector2(0.28, 0.28), Vector2(0.22, 0.2), Vector2(0.17, 0.16)], M.wdir(T, Vector3(-1, 0, 0)), grim_col(0.0), 8, 2)
		K.tube(lp, Tw, [ank, foot + Vector3(0, 0, 0.1)], [Vector2(0.16, 0.15), Vector2(0.2, 0.12)], Vector3(1, 0, 0), func(_t, _a): return K.rp(K.SKIN_K), 8, 1)
		H.spike(lp, Tw, knee, knee + M.wdir(T, Vector3(0.5, sd * 0.2, 0.5)) * 0.4, 0.1, bone)
		for t in 3:
			var tb := foot + Vector3(0, 0, 0.08) + M.wdir(T, Vector3(0, 1, 0)) * (t - 1) * 0.16
			H.spike(lp, Tw, tb, tb + M.wdir(T, Vector3(0.5, (t - 1) * 0.1, -0.2)), 0.07, K.rp(K.FANG))
	var pt := M.part(S, 1)
	# ---- torso: gaunt waist, ribcage, huge raised shoulders
	var nodes: Array = []
	var radii: Array = []
	for r: Array in TORSO:
		nodes.append(Vector3(float(r[0]), 0, float(r[1])))
		radii.append(Vector2(float(r[2]), float(r[3])))
	K.tube(pt, Tb, nodes, radii, Vector3(0, 0, 1), grim_col(0.0), 16, 3)
	for sd: float in [-1.0, 1.0]:   # exposed ribs under the hide
		for i in 7:
			var x := 1.15 + 0.27 * i
			var rn: Array = []
			var rr: Array = []
			for j in 6:
				var an := sd * lerpf(0.55, 2.25, j / 5.0)
				rn.append(surf(x - 0.12 * j / 5.0, an, 1.0))
				rr.append(Vector2(0.055, 0.055))
			K.tube(pt, Tb, rn, rr, Vector3(1, 0, 0), func(_t, _a): return K.rp(K.SKIN_D2), 6, 1)
		# scars: pale slashes across the flank
		for i in 3:
			var x0 := 0.6 + 1.0 * i + 0.3 * H.rnd(i + int(sd) * 5)
			M.dline(pt, Tb, surf(x0, sd * 1.1, 1.02), surf(x0 + 0.6, sd * 1.6, 1.02), K.BELLY_P, Vector3(0, sd, 0))
	# ---- neck: thick, armoured, thrust low and forward; head low
	var nk := float(a.get("neck", 0.0))
	var nl := float(a.get("nl", 0.0))
	var n0 := Vector3(3.7, 0, 1.0)
	var ny := float(a.get("ny", 0.0))   # M4: neck swung sideways (feral thrash, tearing shake)
	var n1 := Vector3(4.5 + 0.5 * nk, 0.4 * ny, 0.85 + 0.6 * nl - 0.2 * nk)
	var n2 := Vector3(5.2 + 1.1 * nk - 0.3 * absf(ny), 1.0 * ny, 0.55 + 1.2 * nl - 0.35 * nk)
	K.tube(pt, Tb, [Vector3(3.3, 0, 1.0), n0, n1, n2], [Vector2(0.95, 0.9), Vector2(0.8, 0.8), Vector2(0.62, 0.6), Vector2(0.5, 0.46)], Vector3(0, 0, 1), grim_col(0.0), 12, 3)
	var hp := float(a.get("hp", 0.0))
	var Th := M.sub(Tb, n2 + Vector3(0.35, 0.3 * ny, 0.0), float(a.get("hy", 0.0)) + 0.6 * ny, -0.1 + 0.4 * nl - 0.2 * nk - hp - pitch)
	out["Th"] = Th
	out["focus"] = M.wm(Th, Vector3(0.4, 0, 0.1))
	var hd := split_head(M.part(S, 1, 0.05), Th, 1.35, float(a.get("jaw", 0.0)), float(a.get("flare", 0.25)), Tw, float(a.get("glow", 1.0)), S)
	_fx(S, T, Tw, Th, hd, a)
	# ---- tail: long, spined, ending in a cluster of bone spikes
	var sw := float(a.get("tail", 0.0))
	var tn := [Vector3(-0.4, 0, 0.0), Vector3(-1.4, sw * 0.4, -0.6), Vector3(-2.6, 0.4 + sw * 1.0, -1.45), Vector3(-3.9, 1.0 + sw * 1.3, -1.95), Vector3(-5.0, 1.5 + sw * 1.3, -1.95)]
	K.tube(pt, Tb, tn, [Vector2(0.58, 0.55), Vector2(0.44, 0.4), Vector2(0.3, 0.27), Vector2(0.17, 0.15), Vector2(0.06, 0.06)], Vector3(0, 0, 1), grim_col(8.0, 0.2), 10, 3)
	for i in 4:
		var c: Vector3 = tn[4] + Vector3(0.1 * i - 0.1, 0, 0.08)
		H.spike(pt, Tb, c, c + Vector3(-0.3 - 0.15 * i, (i - 1.5) * 0.25, 0.35 - 0.1 * i), 0.08, bone)
	# ---- dorsal armour: overlapping jagged bone shards from the neck to the tail, pointing back
	var ap := M.part(S, 1, 0.03)
	var spikes: Array = []
	for i in 15:
		var x := 4.6 - 0.36 * i
		var c: Vector3
		var up: Vector3
		if x > 3.7:
			c = n0.lerp(n2, (x - 3.7) / 1.5) + Vector3(0, 0, 0.55)
			up = Vector3(0.3, 0, 1).normalized()
		else:
			c = surf(x, 0.0, 1.02)
			up = Vector3(0, 0, 1)
		var w := 0.95 if (x > 1.8 and x < 3.7) else 0.62
		H.shard_n(ap, Tb, c, up, Vector3(-1, 0, 0.25), H.blade(w, 0.8, 0.5, 100 + i), 0.18, bone_s if i % 2 == 0 else bone)
		if i % 3 == 0 and x > 0.2 and x < 3.7:   # bronze spikes driven into the plates
			var sp := c + up * 0.08
			H.spike(ap, Tb, sp, sp + up * 0.55 + Vector3(-0.15, 0, 0), 0.07, K.rp(K.BRONZE_L))
			spikes.append(M.wm(Tb, sp + up * 0.25))
	for sd: float in [-1.0, 1.0]:   # shoulder plates: big layered shards over the hump
		for i in 3:
			var x := 2.5 + 0.38 * i
			var c := surf(x, sd * (0.75 + 0.18 * i), 1.03)
			var nrm := (c - Vector3(x, 0, tor(x).y)).normalized()
			H.shard_n(ap, Tb, c, nrm, Vector3(-1, 0, -0.2), H.blade(0.85, 1.0, 0.5, 120 + i + int(sd) * 9), 0.18, bone_s if i == 1 else bone)
	# chains slung between the bronze spikes, trophy skulls hanging from them
	for i in spikes.size() - 1:
		for sd: float in [-1.0, 1.0]:
			var a0: Vector3 = spikes[i] + M.wdir(T, Vector3(0, sd * 0.3, 0))
			var a1: Vector3 = spikes[i + 1] + M.wdir(T, Vector3(0, sd * 1.0, -0.6))
			H.chain(ap, Tw, a0, a1, 0.35, 0.055, brz)
		var mid: Vector3 = (spikes[i] + spikes[i + 1]) * 0.5 + M.wdir(T, Vector3(0, 0.9, -0.9))
		G.skull(ap, Tw, mid + Vector3(0, 0, 0.25), mid, 0.13, M.wdir(T, Vector3(0, 1, 0)))
	# team war-banner: a pole lashed to the hump, a tattered team cloth
	var bb := M.wm(Tb, Vector3(1.7, -0.35, 1.7))
	var bt := bb + M.wdir(T, Vector3(-0.35, 0, 1)) * 2.5
	K.tube(ap, Tw, [bb, bt], [Vector2(0.06, 0.06), Vector2(0.05, 0.05)], Vector3(1, 0, 0), func(_t, _a): return K.rp(K.BONE_S), 6, 1)
	H.spike(ap, Tw, bt, bt + M.wdir(T, Vector3(-0.1, 0, 1)) * 0.5, 0.07, K.rp(K.BRONZE_L))
	var cross0 := bt - M.wdir(T, Vector3(-0.35, 0, 1)) * 0.25 + M.wdir(T, Vector3(0, 1, 0)) * 0.5
	var cross1 := bt - M.wdir(T, Vector3(-0.35, 0, 1)) * 0.25 - M.wdir(T, Vector3(0, 1, 0)) * 0.5
	K.tube(ap, Tw, [cross0, cross1], [Vector2(0.04, 0.04), Vector2(0.04, 0.04)], Vector3(0, 0, 1), func(_t, _a): return K.rp(K.BONE_S), 5, 1)
	var cl: Array = K.rp(K.CLOTH)
	var bw := M.wdir(T, Vector3(-1, 0, 0)) * (0.25 + 0.2 * float(a.get("wind", 0.3)))
	for j in 5:
		var v0 := float(j) / 5.0
		var v1 := float(j + 1) / 5.0
		for i in 4:
			var u0 := float(i) / 4.0
			var u1 := float(i + 1) / 4.0
			var hem := 1.0 - 0.3 * H.rnd(j * 7 + 3) if i == 3 else 1.0
			var q := [cross0.lerp(cross1, v0) + Vector3(0, 0, -1.15 * u0) + bw * u0, cross0.lerp(cross1, v1) + Vector3(0, 0, -1.15 * u0) + bw * u0,
				cross0.lerp(cross1, v1) + Vector3(0, 0, -1.15 * u1 * hem) + bw * u1, cross0.lerp(cross1, v0) + Vector3(0, 0, -1.15 * u1 * hem) + bw * u1]
			var cc: Vector3 = (q[0] + q[2]) * 0.5
			var nn: Vector3 = (q[1] - q[0]).cross(q[3] - q[0]).normalized()
			if (j + i) % 7 == 5:
				continue   # a hole torn through the banner
			M.face(ap, Tw, q, cc - nn, cl, {"team": true, "edge": false})
			M.face(ap, Tw, q, cc + nn, cl, {"team": true, "edge": false})
	# ---- torn bone-spine wings: folded over the back like a tattered cloak, spread wide to threaten
	var wing := float(a.get("wing", 0.0))
	for sd: float in [-1.0, 1.0]:
		var wp := M.part(S, 1, 0.02)
		var r0 := M.wm(Tb, Vector3(2.75, sd * 0.55, 1.95))
		var tips: Array = []
		for i in 5:
			var u := float(i) / 4.0
			var folded := Vector3(-1.2 - 3.0 * u, sd * (0.9 + 0.6 * u), -0.6 - 1.2 * u)
			var spread := Vector3(0.8 - 2.6 * u, sd * (2.6 + 1.2 * sin(u * PI)), 2.6 - 1.8 * u)
			var brace := Vector3(1.6 + 1.3 * u, sd * (1.7 + 0.9 * sin(u * PI)), 1.4 - 2.6 * u)   # M4 wing_brace: swept forward
			var tip := r0 + wv(Tb, folded.lerp(spread, wing).lerp(brace, float(a.get("wb", 0.0))))
			var knuckle := r0.lerp(tip, 0.35) + M.wdir(Tb, Vector3(0.2, sd * 0.4, 0.6)) * (0.4 + 0.5 * wing)
			tips.append(tip)
			K.tube(wp, Tw, [r0, knuckle], [Vector2(0.13, 0.13), Vector2(0.09, 0.09)], Vector3(0, 0, 1), func(_t, _a): return bone, 5, 1)
			H.spike(wp, Tw, knuckle, tip, 0.08, bone)
			H.spike(wp, Tw, knuckle, knuckle + (knuckle - r0).normalized() * 0.3 + Vector3(0, 0, 0.15), 0.06, bone_s)   # knuckle claw
		H.torn_membrane(wp, Tw, r0, tips, K.rp(K.SKIN_D2), 3 + int(sd), 0.45, 0.95)
	return out


static func poses() -> Dictionary:
	return {
		"neutral": {"flare": 0.2, "jaw": 0.0, "wing": 0.0, "hp": 0.05},
		"threat": {"flare": 1.0, "jaw": 1.0, "wing": 1.0, "nl": 0.8, "hp": 0.25, "pitch": 0.08, "tail": 0.5, "wind": 0.8},
		"charge": {"flare": 0.7, "jaw": 0.35, "wing": 0.25, "ph": 0.1, "stride": 2.8, "lift": 0.8, "pitch": -0.1, "neck": 0.35, "hp": -0.25, "tail": -0.5, "hz": 2.1, "wind": 1.0},
		"bite": {"flare": 1.0, "jaw": 1.0, "wing": 0.5, "neck": 1.0, "nl": 0.1, "hp": -0.15, "pitch": -0.05},
		"rake": {"flare": 0.8, "jaw": 0.6, "wing": 0.7, "rake": 1.0, "nl": 0.4, "hp": 0.1, "roll": -0.08, "pitch": 0.1, "tail": 0.6},
	}


## M4 effects (FX pass only): dust under the stamping feet, impact burst and shock ring at the brow, venom spray
## from the jaw tips. Keys: dust 0..1, burst 0..1, ring 0..1, venom 0..1.
static func _fx(S: Array, T: Dictionary, Tw: Dictionary, Th: Dictionary, hd: Dictionary, a: Dictionary) -> void:
	if not K.FX:
		return
	var dust := float(a.get("dust", 0.0))
	if dust > 0.0:
		for p: Vector3 in [Vector3(1.9, 1.3, 0), Vector3(1.9, -1.3, 0), Vector3(-1.6, 1.0, 0), Vector3(-1.6, -1.0, 0)]:
			B.fx_dust(S, Tw, M.wm(T, p), 0.7 * dust, int(a.get("seed", 3)) * 13 + int(p.x * 7.0 + p.y * 3.0), 5, M.wdir(T, Vector3(-0.8, 0, 0)), dust)
	var front := M.wm(Th, Vector3(1.0, 0, 0.1) * 1.35)
	var fwd := M.wdir(Th, Vector3(1, 0, 0))
	var bu := float(a.get("burst", 0.0))
	if bu > 0.0:
		B.fx_burst(S, Tw, front, 1.6 * bu, 401 + int(a.get("seed", 3)))
	var rg := float(a.get("ring", 0.0))
	if rg > 0.0:
		var e1 := M.wdir(T, Vector3(0, 1, 0))
		B.fx_arc(S, Tw, front, e1, Vector3(0, 0, 1), 0.8 + 1.4 * rg, 0.0, TAU, 0.09 * (1.2 - rg), K.ACID)
		B.fx_arc(S, Tw, M.wm(T, Vector3(4.5, 0, 0.05)), M.wdir(T, Vector3(1, 0, 0)), e1, 1.2 + 1.8 * rg, 0.0, TAU, 0.08 * (1.2 - rg), K.ACID_D)
	var vn := float(a.get("venom", 0.0))
	if vn > 0.0:
		var tips: Array = hd.tips
		for i in tips.size():
			B.fx_venom(S, Tw, tips[i], fwd + Vector3(0, 0, -0.2), 3, 1.4 * vn, 31 + i * 5 + int(a.get("seed", 3)))


static func sets() -> Dictionary:
	var idle: Array = []
	for j in 4:
		var t := TAU * j / 4.0
		idle.append({"flare": 0.2 + 0.1 * sin(t), "jaw": 0.06 + 0.06 * sin(t), "wing": 0.04 + 0.04 * sin(t), "hp": 0.05 + 0.04 * sin(t),
			"hz": 2.25 + 0.05 * sin(t), "tail": 0.25 * sin(t), "hy": 0.08 * sin(t + 1.0), "wind": 0.3 + 0.1 * sin(t)})
	var walk: Array = []
	for j in 8:
		var t := TAU * j / 8.0
		walk.append({"ph": j / 8.0, "stride": 1.6, "lift": 0.5, "hz": 2.25 + 0.07 * cos(2.0 * t), "pitch": 0.025 * sin(2.0 * t),
			"flare": 0.3, "hp": 0.05 + 0.05 * sin(2.0 * t), "tail": 0.4 * sin(t), "hy": 0.07 * sin(t), "wing": 0.05, "wind": 0.5})
	# gore: the split-jaw bite. Ready, rear back with jaws split and crown flared (wind-up), lunge, four jaws slam
	# shut on the prey with a venom burst, tearing shake, recover.
	var gore := [
		{"flare": 0.4, "jaw": 0.2, "wing": 0.1, "hp": 0.05, "nl": 0.2},
		{"flare": 1.0, "jaw": 1.0, "wing": 0.45, "neck": -0.4, "nl": 0.9, "hp": 0.3, "pitch": 0.08, "hz": 2.15, "tail": 0.5},
		{"flare": 1.0, "jaw": 1.0, "wing": 0.5, "neck": 1.0, "nl": 0.1, "hp": -0.15, "pitch": -0.05, "tail": -0.3, "dust": 0.5, "seed": 1},
		{"flare": 0.9, "jaw": 0.1, "wing": 0.4, "neck": 1.0, "nl": 0.0, "hp": -0.1, "pitch": -0.06, "burst": 1.0, "venom": 1.0, "tail": -0.4, "seed": 2},
		{"flare": 0.8, "jaw": 0.15, "wing": 0.3, "neck": 0.8, "nl": 0.05, "hp": -0.05, "ny": 0.35, "hy": 0.25, "roll": 0.05, "venom": 0.5, "tail": 0.4, "seed": 3},
		{"flare": 0.5, "jaw": 0.2, "wing": 0.1, "neck": 0.2, "nl": 0.2, "hp": 0.05}]
	# gate_breaker_charge: wind-up crouch with a pawing foreleg, five gallop frames (head low, plated brow first,
	# dust), the brow ram impact with a burst and shock rings, recover.
	var chg: Array = [{"flare": 0.8, "jaw": 0.3, "wing": 0.3, "hz": 1.95, "pitch": 0.08, "nl": 0.5, "hp": 0.25, "rake": 0.45, "tail": 0.6, "wind": 0.5, "neck": -0.3}]
	for j in 5:
		var t := TAU * j / 5.0
		chg.append({"flare": 0.7, "jaw": 0.35, "wing": 0.25 + 0.06 * sin(t), "ph": j / 5.0, "stride": 2.8, "lift": 0.8, "pitch": -0.1 + 0.05 * sin(t),
			"neck": 0.35, "hp": -0.25, "tail": -0.5 + 0.2 * sin(t), "hz": 2.1 + 0.15 * sin(t), "wind": 1.0, "dust": 1.0, "seed": j})
	chg.append({"flare": 0.9, "jaw": 0.2, "wing": 0.45, "pitch": -0.16, "neck": 0.6, "hp": -0.4, "nl": -0.1, "tail": 0.3, "hz": 2.0, "wind": 1.0,
		"burst": 1.0, "ring": 0.3, "dust": 1.0, "seed": 7})
	chg.append({"flare": 0.6, "jaw": 0.2, "wing": 0.2, "pitch": -0.04, "neck": 0.2, "hp": -0.05, "nl": 0.1, "tail": 0.0, "hz": 2.15, "ring": 0.9, "seed": 8})
	# wing_brace: the torn wings swing forward and down round the head as a shield; body crouches behind them; holds
	var brace: Array = []
	for j in 4:
		var t := minf(1.0, j / 2.0)
		brace.append({"flare": lerpf(0.2, 1.0, t), "jaw": 0.3 * t, "wing": lerpf(0.0, 0.7, minf(1.0, j / 1.0)) * (1.0 - t * 0.3), "wb": t,
			"hz": lerpf(2.25, 1.95, t), "nl": -0.1 * t, "neck": -0.3 * t, "hp": 0.15 * t, "tail": 0.5 * t, "wind": 0.6})
	# feral (network cut): thrashing wild, crown flared, jaws snapping, wings beating, eyes blazing
	var fer: Array = []
	for j in 6:
		var t := TAU * j / 6.0
		var snap := j % 2 == 0
		fer.append({"flare": 1.0, "jaw": 1.0 if snap else 0.1, "wing": 0.65 + 0.35 * sin(2.0 * t), "ny": 0.55 * sin(t), "hy": 0.35 * sin(t + 0.8),
			"nl": 0.35 + 0.3 * cos(t), "neck": 0.3 * sin(2.0 * t), "hp": 0.1 * cos(t), "roll": 0.07 * sin(t), "pitch": 0.05 * cos(t),
			"tail": sin(t + 1.5), "rake": 0.7 if j == 1 or j == 4 else 0.0, "hz": 2.2 + 0.08 * sin(2.0 * t), "glow": 1.6, "wind": 1.0,
			"venom": 0.8 if snap else 0.0, "dust": 0.5, "seed": 11 + j})
	# death: hit recoil, stagger, forelegs buckle, crash onto its side, still; eyes fade out
	var death := [
		{"flare": 0.9, "jaw": 0.9, "wing": 0.6, "nl": 0.7, "hp": 0.35, "pitch": 0.08, "tail": 0.6, "glow": 1.0},
		{"flare": 0.6, "jaw": 0.6, "wing": 0.45, "nl": 0.3, "hp": 0.1, "roll": 0.08, "hz": 2.0, "pitch": -0.05, "tail": 0.3, "glow": 0.85},
		{"flare": 0.4, "jaw": 0.5, "wing": 0.35, "nl": -0.2, "hp": -0.1, "roll": 0.14, "hz": 1.55, "pitch": -0.15, "tail": 0.0, "glow": 0.65, "dust": 0.6, "seed": 21},
		{"flare": 0.25, "jaw": 0.4, "wing": 0.3, "nl": -0.45, "hp": -0.15, "roll": 0.24, "hz": 1.15, "pitch": -0.12, "tail": -0.3, "glow": 0.4, "dust": 0.9, "seed": 22},
		{"flare": 0.1, "jaw": 0.35, "wing": 0.25, "nl": -0.6, "hp": -0.2, "roll": 0.32, "hz": 0.9, "pitch": -0.08, "tail": -0.4, "glow": 0.15},
		{"flare": 0.05, "jaw": 0.3, "wing": 0.25, "nl": -0.6, "hp": -0.2, "roll": 0.34, "hz": 0.88, "pitch": -0.08, "tail": -0.4, "glow": 0.0}]
	return {
		"idle": {"kind": "idle", "fps": 4, "loop": true, "frames": idle},
		"walk": {"kind": "move", "fps": 9, "loop": true, "frames": walk},
		"gore": {"kind": "attack", "fps": 9, "loop": false, "frames": gore},
		"gate_breaker_charge": {"kind": "signature", "fps": 10, "loop": false, "frames": chg},
		"wing_brace": {"kind": "defense", "fps": 7, "loop": false, "frames": brace},
		"feral": {"kind": "feral", "fps": 9, "loop": true, "frames": fer},
		"death": {"kind": "death", "fps": 7, "loop": false, "frames": death},
	}
