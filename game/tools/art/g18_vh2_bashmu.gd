extends RefCounted
## G18 Vhessar v2 Bashmu, the siege-burrower (builder b3-beasts-b). SPEC_v2 row: burrowing armoured serpent ~12 m,
## drill-plated snout, spade forelimbs, armoured hood (Q12 A: one serpent bloodline, Mesopotamian silhouette kept,
## spines and frills replace horns, NO horns). Look: the approved Shedu bar (12:52 redesign: horror war-beast,
## darkened venom palette, jagged bone plate, scars, layered fangs, nothing round). v1 sets kept (bashmu.md): burrow,
## tunnel, coil_crush, venom_bite, burst_out (signature), armor_curl (defense).
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")
const B = preload("res://tools/art/g18_vh2_beasts_b_lib.gd")

const NAME := "Bashmu"
const SIZE_M := 11.9
const CELL := Vector2i(240, 166)
const PIV := Vector2(120, 102)
const SPRITE_CANVAS := Vector2i(160, 110)
const LEN := 10.0    # head base (back of the skull) to the tail tip; the drill snout adds ~2.2 m in front
const N := 70


static func rad(s: float) -> float:
	var t := s / LEN
	if t < 0.05:
		return 0.62
	if t < 0.24:
		return lerpf(0.62, 0.95, (t - 0.05) / 0.19)
	if t < 0.6:
		return 0.95
	return lerpf(0.95, 0.1, pow((t - 0.6) / 0.4, 1.2))


## Key points (belly line, nose first) for each pose mode.
static func keys(a: Dictionary) -> Array:
	var md := String(a.get("mode", "ground"))
	var ph := float(a.get("ph", 0.0))
	if md in ["ground", "burrow", "bite", "crush", "burst"] and (a.has("hz") or a.has("rear") or a.has("sq") or a.has("rise") or a.has("ph")):
		return keys_m4(md, a)   # M4 animation keys; the bare concept poses() keep the exact keys below
	match md:
		"tunnel":   # M4: belly line sunk so only the plated back breaches; head deep under the leading dirt bulge
			var ks: Array = []
			var xs := [1.4, 0.2, -1.1, -2.5, -4.0, -5.5, -7.0, -8.5, -10.0]
			var zs := [-2.0, -1.55, -1.4, -1.36, -1.36, -1.3, -1.1, -0.85, -0.7]
			for i in xs.size():
				var x: float = xs[i]
				ks.append(Vector3(x, 0.35 * minf(1.0, 0.2 + i * 0.15) * sin(TAU * (x / 6.5 + ph)), zs[i]))
			return ks
		"burrow":
			return [Vector3(1.3, 0, -0.25), Vector3(0.2, 0, 0.55), Vector3(-1.0, 0, 1.15), Vector3(-2.4, 0.2, 0.8), Vector3(-3.6, 0.6, 0.1),
				Vector3(-5.2, 0.8, 0), Vector3(-6.8, -0.4, 0), Vector3(-8.4, -0.9, 0), Vector3(-10.0, -0.3, 0)]
		"burst":
			return [Vector3(2.1, 0, 4.0), Vector3(1.4, 0, 5.0), Vector3(0.3, 0, 5.3), Vector3(-0.45, 0, 4.3), Vector3(-0.45, 0, 2.7),
				Vector3(-0.15, 0, 1.2), Vector3(0.0, 0, -0.3), Vector3(-0.2, 0, -1.9), Vector3(-0.8, 0, -3.6), Vector3(-2.2, 0, -5.0)]
		"bite":
			return [Vector3(2.7, 0, 2.7), Vector3(1.7, 0, 3.3), Vector3(0.6, 0, 3.4), Vector3(-0.5, 0, 2.6), Vector3(-1.3, 0.1, 1.3),
				Vector3(-2.3, 0.4, 0.1), Vector3(-4.1, 1.0, 0), Vector3(-5.8, 0.3, 0), Vector3(-7.4, -0.9, 0), Vector3(-9.0, -0.7, 0), Vector3(-10.5, 0.2, 0)]
		"crush":
			var ks: Array = [Vector3(1.0, 0.3, 2.7), Vector3(0.3, 1.0, 2.5), Vector3(-0.5, 1.35, 1.7)]
			for k in 10:
				var an := PI * 0.5 + 0.62 * (k + 1)
				ks.append(Vector3(cos(an) * 1.5, sin(an) * 1.5, lerpf(1.3, 0.0, clampf((k + 1) / 8.0, 0.0, 1.0))))
			ks.append(Vector3(1.2, -2.6, 0))
			ks.append(Vector3(2.4, -3.6, 0))
			return ks
		"curl":
			var ks: Array = [Vector3(1.25, 0.25, 1.15), Vector3(0.6, 0.35, 1.25)]
			for k in 15:
				var u := (k + 1) / 15.0
				var an := 0.5 - 0.55 * (k + 1)
				var r := lerpf(0.6, 2.05, u)
				ks.append(Vector3(cos(an) * r, sin(an) * r, lerpf(1.2, 0.0, smoothstep(0.0, 0.75, u))))
			return ks
	# neutral / ground: head raised a little, S-wave behind
	return [Vector3(0.6, 0, 1.0), Vector3(-0.5, 0.05, 0.85), Vector3(-1.6, 0.2, 0.25), Vector3(-2.9, -0.4, 0), Vector3(-4.4, -1.1, 0),
		Vector3(-6.0, -0.6, 0), Vector3(-7.5, 0.7, 0), Vector3(-9.0, 1.2, 0), Vector3(-10.5, 0.8, 0)]


## M4 animation keys: the concept keys with animation parameters (legacy poses() keep the exact concept keys).
static func keys_m4(md: String, a: Dictionary) -> Array:
	var ph := float(a.get("ph", 0.0))
	match md:
		"burrow":   # head dived into the mound, a hump rolling down the arched back, tail lashing
			var ks: Array = [Vector3(1.3, 0, -0.25 - 0.12 * sin(TAU * ph)), Vector3(0.2, 0, 0.55), Vector3(-1.0, 0, 1.15 + 0.12 * sin(TAU * ph)),
				Vector3(-2.4, 0.2, 0.8 + 0.2 * sin(TAU * ph - 0.8)), Vector3(-3.6, 0.6, 0.1 + 0.35 * maxf(0.0, sin(TAU * ph - 1.6))),
				Vector3(-5.2, 0.8, 0.8 + 0.3 * sin(TAU * ph - 2.4))]
			for x: float in [-6.8, -8.4, -10.0]:
				ks.append(Vector3(x, -0.3 + 0.7 * sin(TAU * (x / 6.0 + ph)), 0))
			return ks
		"bite":   # rear: reared back high (wind-up); lunge: struck further forward and down
			var rr := float(a.get("rear", 0.0))
			var lu := float(a.get("lunge", 0.0))
			var ks: Array = [Vector3(2.7, 0, 2.7), Vector3(1.7, 0, 3.3), Vector3(0.6, 0, 3.4), Vector3(-0.5, 0, 2.6), Vector3(-1.3, 0.1, 1.3),
				Vector3(-2.3, 0.4, 0.1), Vector3(-4.1, 1.0, 0), Vector3(-5.8, 0.3, 0), Vector3(-7.4, -0.9, 0), Vector3(-9.0, -0.7, 0), Vector3(-10.5, 0.2, 0)]
			var w := [1.0, 0.85, 0.65, 0.4, 0.2, 0.05]
			for i in w.size():
				ks[i] = (ks[i] as Vector3) + Vector3(-2.0 * rr + 0.9 * lu, 0.25 * rr, 0.9 * rr - 1.0 * lu) * float(w[i])
			return ks
		"crush":   # sq tightens the coil round the pier; hl pulls the head back up (wind-up) or down (strike, < 0)
			var sq := float(a.get("sq", 0.0))
			var hl := float(a.get("hl", 0.0))
			var ks: Array = [Vector3(1.0, 0.3, 2.7) + Vector3(-0.9, 0, 0.8) * hl + Vector3(0, -0.1, 0) * sq, Vector3(0.3, 1.0, 2.5) + Vector3(-0.5, 0, 0.5) * hl,
				Vector3(-0.5, 1.35, 1.7) + Vector3(-0.15, 0, 0.2) * hl]
			var cr := 1.5 * (1.0 - 0.14 * sq)
			for k in 10:
				var an := PI * 0.5 + 0.62 * (k + 1)
				ks.append(Vector3(cos(an) * cr, sin(an) * cr, lerpf(1.3, 0.0, clampf((k + 1) / 8.0, 0.0, 1.0))))
			ks.append(Vector3(1.2, -2.6, 0) + Vector3(0.3, 0.2, 0) * sin(TAU * ph))
			ks.append(Vector3(2.4, -3.6, 0) + Vector3(0.4, 0.6, 0) * sin(TAU * ph + 0.7))
			return ks
		"burst":   # rise 0..1: the column comes up out of the crater; lean tips the head forward
			var rz := (1.0 - float(a.get("rise", 1.0))) * 6.4
			var ln := float(a.get("lean", 0.0))
			var ks: Array = [Vector3(2.1, 0, 4.0), Vector3(1.4, 0, 5.0), Vector3(0.3, 0, 5.3), Vector3(-0.45, 0, 4.3), Vector3(-0.45, 0, 2.7),
				Vector3(-0.15, 0, 1.2), Vector3(0.0, 0, -0.3), Vector3(-0.2, 0, -1.9), Vector3(-0.8, 0, -3.6), Vector3(-2.2, 0, -5.0)]
			# while it is still coming up the column runs straight up, auger first (it arches over at full height)
			var vk: Array = [Vector3(0.25, 0, 6.2), Vector3(0.1, 0, 5.1), Vector3(0.0, 0, 4.0), Vector3(-0.1, 0, 2.9), Vector3(-0.2, 0, 1.8),
				Vector3(-0.15, 0, 0.8), Vector3(0.0, 0, -0.3), Vector3(-0.2, 0, -1.9), Vector3(-0.8, 0, -3.6), Vector3(-2.2, 0, -5.0)]
			var bl := smoothstep(0.55, 1.0, float(a.get("rise", 1.0)))
			var w := [1.0, 0.8, 0.55, 0.3, 0.1]
			for i in ks.size():
				var lw: float = float(w[i]) if i < w.size() else 0.0
				ks[i] = (vk[i] as Vector3).lerp(ks[i], bl) + Vector3(0.9 * ln * lw, 0, -rz - 0.6 * ln * lw)
			return ks
	# ground: the travelling S-wave (ph slides it back down the body), head height hz, head swing hy, wave amplitude amp
	var hz := float(a.get("hz", 1.0))
	var hy := float(a.get("hy", 0.0))
	var amp := float(a.get("amp", 1.0))
	var xs := [0.6, -0.5, -1.6, -2.9, -4.4, -6.0, -7.5, -9.0, -10.5]
	var zs := [hz, hz * 0.85, hz * 0.28, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	var am := [0.1, 0.15, 0.3, 0.55, 0.8, 0.95, 1.05, 1.15, 1.2]
	var hw := [1.0, 0.7, 0.3, 0.08, 0.0, 0.0, 0.0, 0.0, 0.0]
	var ks: Array = []
	for i in xs.size():
		var x: float = xs[i]
		ks.append(Vector3(x, amp * float(am[i]) * sin(TAU * (x / 7.0 + ph)) + hy * float(hw[i]), zs[i]))
	return ks


static func build(S: Array, T: Dictionary, a: Dictionary) -> Dictionary:
	var md := String(a.get("mode", "ground"))
	var radf := func(s: float) -> float: return rad(s)
	var P: Array = B.lift(B.path(keys(a), LEN, N), LEN, radf)
	var rk := 0.75 if md == "curl" else 0.0
	if a.has("mode_b"):   # M4 transitions: blend the resampled centrelines of two modes (same arc length, same count)
		var b2 := a.duplicate()
		b2["mode"] = a.mode_b
		var P2: Array = B.lift(B.path(keys(b2), LEN, N), LEN, radf)
		var mx := float(a.get("mix", 0.0))
		for i in P.size():
			P[i] = (P[i] as Vector3).lerp(P2[i], mx)
		rk = lerpf(rk, 0.75 if String(a.mode_b) == "curl" else 0.0, mx)
	var F: Array = B.frames(P, Vector3.ZERO, rk)
	var bri := float(a.get("bristle", 0.0))
	# 1x (K.HD false): the plate clutter merged into fewer, larger plates so the silhouette reads as an armoured serpent
	# instead of pale speckle (M4 readability; the @2x / concept look is unchanged)
	var bo := {"rings": 17, "arc": 0.85, "np": 3, "pw": 1.45, "ycyc": 3, "keel": 0.6, "jag": 0.3, "plate_l": 1.55, "spk": 4, "a_from": 0.1, "a_to": 0.97, "scars": 7, "bands": 0.0, "bristle": bri}
	if not K.HD:
		bo.merge({"rings": 10, "np": 2, "pw": 1.75, "ycyc": 4, "keel": 0.75, "jag": 0.12, "plate_l": 2.0, "spk": 3, "scars": 0, "scutes": false}, true)
	if md == "tunnel":
		bo.merge({"hide": false, "cut": 1.3, "scutes": false}, true)
	var anchors := B.body(S, T, F, LEN, radf, bo)
	var out := {"T": T}
	if md == "tunnel":
		ridge(S, T, F, a)
		out["focus"] = (F[0][0] as Vector3) + Vector3(0, 0, 0.5)
		return out
	B.chains(S, T, anchors, K.HD, true)
	# ---- the head: drill-plated snout over a fanged lower jaw
	var fh: Array = F[0]
	var h0: Vector3 = fh[0]
	var hdir: Vector3 = (fh[1] as Vector3)
	hdir = (hdir + Vector3(0, 0, -float(a.get("hp", 0.0)))).normalized()
	var hs := hdir.cross(Vector3(0, 0, 1))
	if hs.length() < 0.1:
		hs = fh[2]
	hs = hs.normalized()
	var hu := hs.cross(hdir).normalized()
	if h0.z > -0.3:
		head(S, T, h0, hdir, hs, hu, a)
	out["focus"] = h0 + hdir * 0.9
	# ---- hood + spade forelimbs + team collar
	hood(S, T, F, float(a.get("flare", 0.35)) + 0.25 * bri)
	limbs(S, T, F, a)
	collar(S, T, F)
	# ---- ground fx (sprays and venom are FX-pass only, gated in the lib)
	var sd0 := int(a.get("seed", 0))
	match md:
		"burrow":
			var tip := h0 + hdir * 2.0
			var c := Vector3(tip.x, tip.y, 0)
			B.mound(S, T, c, 1.5, 0.9, 3 + sd0)
			B.spray(S, T, c + Vector3(-0.3, 0, 0.6), Vector3(-0.2, 0, 1), 0.6, 44, 4.5 * float(a.get("sp", 1.0)), 5 + sd0, 0.1, 1.6)
		"burst":
			var rs := float(a.get("rise", 1.0))
			B.mound(S, T, Vector3(0.0, 0, 0), 1.7, 1.0 * clampf(rs * 2.0, 0.4, 1.0), 7, true, 15)
			var sp := float(a.get("sp", 1.0))
			if sp > 0.0:
				B.spray(S, T, Vector3(0, 0, 0.6 + float(a.get("sp_h", 0.0))), Vector3(0, 0, 1), 0.85, int(80 * sp), 6.5 * minf(sp, 0.85), 9 + sd0, 0.25, 1.5)
		"bite":
			var vn := float(a.get("venom", 1.0))
			if vn > 0.0:
				B.venom(S, T, h0 + hdir * 1.9 - hu * 0.3, hdir - hu * 0.2, int(16 * vn), 2.2 * vn, 11 + sd0)
				B.spray(S, T, h0 + hdir * 2.6 + Vector3(0, 0, -h0.z + 0.1), Vector3(0.4, 0, 1), 0.7, int(16 * vn), 1.6, 13 + sd0)
		"crush":
			pillar(S, T, float(a.get("crack", 1.0)), sd0)
	if float(a.get("dust", 0.0)) > 0.0:   # thrash / crash dust (FX)
		B.spray(S, T, Vector3(-3.5, 0, 0.3), Vector3(0, 0, 1), 1.0, int(18 * float(a.dust)), 2.2, 40 + sd0, 0.1, 0.9)
	if float(a.get("drip", 0.0)) > 0.0:   # venom flung from the jaws (FX)
		B.venom(S, T, h0 + hdir * 1.2 - hu * 0.5, -hu + hdir * 0.4, 8, 1.2, 50 + sd0)
	return out


## M4 tunnel: the dirt ridge heaved up along the buried body, a leading bulge where the auger pushes, clods rolling off.
## Only the plated back, keel and spines breach it, with two team-enamelled hood plates folded flat behind the head.
static func ridge(S: Array, T: Dictionary, F: Array, a: Dictionary) -> void:
	var gp := M.part(S, 1, -0.01)
	var ph := float(a.get("ph", 0.0))
	var cols: Array = [K.rp(B.EARTH), K.rp(B.EARTH_D), K.rp(B.EARTH_L)]
	var n := F.size() - 1
	var stp := 3 if K.HD else 4
	var i := 1
	while i < int(n * 0.86):
		var f: Array = F[i]
		var s := LEN * i / float(n)
		var p: Vector3 = f[0]
		var t: Vector3 = Vector3((f[1] as Vector3).x, (f[1] as Vector3).y, 0).normalized()
		var sd := t.cross(Vector3(0, 0, 1)).normalized()
		var hh := (0.38 + 0.14 * sin(TAU * (s / 2.6 + ph))) * clampf(rad(s) / 0.9, 0.45, 1.0)
		var w := 0.55 + 0.6 * rad(s)
		for k: float in [-1.0, 1.0]:
			var id := i * 13 + int(k + 1.0) * 5 + int(ph * 4.0) * 7
			var c := Vector3(p.x, p.y, 0) + sd * k * w * 0.62 + Vector3(0, 0, hh * 0.45)
			var nrm := (sd * k * 0.8 + Vector3(0, 0, 1)).normalized()
			H.shard_n(gp, T, c, nrm, (-t + Vector3(0, 0, 0.1)).normalized(), H.blade(w * 0.9, 0.75, 0.6, 900 + id), 0.1, cols[(i / stp + int(k + 1.0)) % 3])
		i += stp
	# the leading bulge over the head and the dirt shoved off it
	var h0: Vector3 = F[0][0]
	var hd := Vector3((F[0][1] as Vector3).x, (F[0][1] as Vector3).y, 0).normalized()
	B.mound(S, T, Vector3(h0.x, h0.y, 0) + hd * 0.6, 1.05, 0.75 + 0.12 * sin(TAU * ph), 61 + int(ph * 4.0), false, 9)
	B.spray(S, T, Vector3(h0.x, h0.y, 0.5) + hd * 1.0, (hd + Vector3(0, 0, 1.2)).normalized(), 0.6, 10, 1.6, 63 + int(ph * 4.0), 0.1, 0.8)
	# team-enamelled hood plates folded flat behind the buried skull, and bronze rim spikes (team read while tunnelling)
	var hp := M.part(S, 1, 0.0)
	for sv: float in [1.3, 2.1]:
		var f: Array = B.at(F, LEN, sv)
		var p: Vector3 = f[0]
		var up: Vector3 = f[3]
		var t: Vector3 = f[1]
		for k: float in [-1.0, 1.0]:
			var sdv: Vector3 = (f[2] as Vector3) * k
			var c := p + up * (rad(sv) + 0.05) + sdv * 0.35
			c.z = maxf(c.z, 0.42)
			H.shard_n(hp, T, c, (up + sdv * 0.5).normalized(), (-t + sdv * 0.45).normalized(), H.blade(0.8, 1.1, 0.5, 700 + int(sv * 10.0) + int(k)), 0.1, K.rp(K.CLOTH), {"team": true})
			H.spike(hp, T, c + sdv * 0.3, c + (sdv * 0.6 - t * 0.6 + up * 0.5).normalized() * 0.6 + sdv * 0.3, 0.06, K.rp(K.BRONZE_L))


## Drill snout: five rings of overlapping bone shards twisted into a spiral, pointing at the tip (spin turns it);
## two pairs of deep-set slit acid eyes under brow shards; a fanged lower jaw on a raw gullet; forked tongue.
static func head(S: Array, T: Dictionary, h0: Vector3, hd: Vector3, hs: Vector3, hu: Vector3, a: Dictionary) -> void:
	var hp := M.part(S, 1, 0.06)
	var bone: Array = K.rp(K.BONE_Y)
	var bone_s: Array = K.rp(K.BONE_S)
	var fang: Array = K.rp(K.FANG)
	var raw: Array = K.rp(K.RAW)
	var jaw := float(a.get("jaw", 0.0))
	var spin := float(a.get("spin", 0.0))
	# skull core (hide) and the raw gullet under it
	K.tube(hp, T, [h0 - hd * 0.55, h0, h0 + hd * 0.35], [Vector2(0.62, 0.5), Vector2(0.62, 0.48), Vector2(0.5, 0.4)],
		hu, B.grim_col(0.0), 10, 2)
	K.tube(hp, T, [h0 - hd * 0.4 - hu * 0.22, h0 + hd * 0.4 - hu * 0.25, h0 + hd * 0.9 - hu * 0.25], [Vector2(0.36, 0.22), Vector2(0.32, 0.2), Vector2(0.22, 0.14)], hu,
		func(t, _a): return raw if fposmod(t * 6.0, 1.0) > 0.25 else K.rp(K.RAW.darkened(0.5)), 8, 2)
	# the drill (auger): a faceted cone of stained bone wound with three jagged spiral flutes of yellowed bone, a collar
	# of overlapping plates at its root; spin turns it (v1 drill snout, rebuilt as bone shards)
	var ax0 := h0 + hu * 0.08
	var dl := 2.25
	var cn: Array = []
	var cr: Array = []
	for k in 6:
		var u := k / 5.0
		cn.append(ax0 + hd * (0.1 + dl * u))
		var r0 := lerpf(0.56, 0.04, pow(u, 0.85))
		cr.append(Vector2(r0, r0 * 0.92))
	K.tube(hp, T, cn, cr, hu, func(_t, _a): return bone_s, 7, 1)
	var nfk := 10 if K.HD else 5   # 1x: fewer, longer flute shards (less speckle)
	for fl in 3:
		for k in nfk:
			var u0 := 0.04 + 0.9 * k / float(nfk)
			var u1 := 0.04 + 0.9 * (k + 1) / float(nfk)
			var um := (u0 + u1) * 0.5
			var an := TAU * fl / 3.0 + um * TAU * 1.25 + spin
			var rd := hs * cos(an) + hu * sin(an)
			var rc := lerpf(0.56, 0.04, pow(um, 0.85))
			var fh := lerpf(0.34, 0.1, um)
			var p0 := ax0 + hd * (0.1 + dl * u0) + (hs * cos(an - 0.5 * TAU * 1.25 / nfk) + hu * sin(an - 0.5 * TAU * 1.25 / nfk)) * rc
			var p1 := ax0 + hd * (0.1 + dl * u1) + (hs * cos(an + 0.5 * TAU * 1.25 / nfk) + hu * sin(an + 0.5 * TAU * 1.25 / nfk)) * rc
			var ht := (p1 - p0).normalized()
			var c := (p0 + p1) * 0.5 + rd * fh * 0.4
			H.shard_n(hp, T, c, rd.cross(ht).normalized(), ht, H.blade(fh, p0.distance_to(p1) * 1.35, 0.6, 40 + fl * 11 + k), 0.05, bone)
	var ncp := 7 if K.HD else 5
	for j in ncp:
		var an := TAU * (j + 0.5) / ncp + 0.3
		if sin(an) < -0.75:
			continue   # the mouth opens underneath
		var rd := hs * cos(an) + hu * sin(an)
		H.shard_n(hp, T, ax0 + hd * 0.05 + rd * 0.6, (rd + hd * 0.25).normalized(), hd, H.blade(0.55 if K.HD else 0.75, 0.75, 0.4, 70 + j), 0.08, bone if j % 2 else bone_s)
	H.spike(hp, T, ax0 + hd * (dl - 0.1), ax0 + hd * (dl + 0.45), 0.08, bone)
	# upper fang row under the drill, pointing down into the mouth
	for sd: float in [-1.0, 1.0]:
		for i in (5 if K.HD else 0):   # small fang rows only at @2x (sub-pixel speckle at 1x); the tusks stay
			var b0 := h0 + hd * (0.35 + 0.22 * i) + hs * sd * (0.36 - 0.04 * i) - hu * 0.22
			H.spike(hp, T, b0, b0 - hu * (0.28 + 0.08 * (i % 2)) + hd * 0.05, 0.05, fang)
		var tb := h0 + hd * 1.25 + hs * sd * 0.2 - hu * 0.2
		H.spike(hp, T, tb, tb - hu * 0.6 + hd * 0.12, 0.08, fang)
		# two pairs of slit eyes, deep-set behind the drill, under jagged brow shards
		for e in 2:
			var e0 := h0 + hd * (0.15 - 0.28 * e) + hs * sd * (0.58 - 0.03 * e) + hu * (0.18 - 0.03 * e)
			M.dpoly(hp, T, [e0 + hd * 0.15, e0 + hu * 0.06, e0 - hd * 0.13, e0 - hu * 0.06], K.BAND.lerp(K.ACID, clampf(float(a.get("glow", 1.0)), 0.0, 1.0)), hs * sd)
			M.dline(hp, T, e0 + hu * 0.055 + hs * sd * 0.01, e0 - hu * 0.055 + hs * sd * 0.01, K.BAND, hs * sd)
			if K.HD:
				H.shard_n(hp, T, e0 + hu * 0.14 - hd * 0.05, (hs * sd * 0.5 + hu).normalized(), -hd + hs * sd * 0.25, H.blade(0.24, 0.5, 0.8, 80 + e + int(sd) * 3), 0.05, bone_s)
	# lower jaw: hinged at the back of the skull, drops open
	var hinge := h0 - hd * 0.3 - hu * 0.32
	var jd := (hd * cos(0.85 * jaw) - hu * sin(0.85 * jaw)).normalized()
	var ju := hs.cross(jd).normalized()
	if ju.dot(hu) < 0.0:
		ju = -ju
	K.tube(hp, T, [hinge, hinge + jd * 0.7, hinge + jd * 1.45], [Vector2(0.48, 0.2), Vector2(0.4, 0.16), Vector2(0.18, 0.08)], ju,
		func(_t, a2): return K.rp(K.SKIN_D2) if cos(a2) < -0.2 else raw, 8, 2)
	H.shard_n(hp, T, hinge + jd * 0.75 - ju * 0.14, -ju, jd, H.blade(0.7, 1.5, 0.6, 90), 0.08, K.rp(K.BELLY_P))
	for sd: float in [-1.0, 1.0]:
		H.shard_n(hp, T, hinge + jd * 0.55 + hs * sd * 0.38, (hs * sd + ju * 0.2).normalized(), jd, H.blade(0.3, 1.0, 0.8, 92 + int(sd)), 0.06, bone)
		for i in (6 if K.HD else 0):
			var b0 := hinge + jd * (0.35 + 0.18 * i) + hs * sd * (0.3 - 0.03 * i) + ju * 0.12
			H.spike(hp, T, b0, b0 + ju * (0.22 + 0.06 * (i % 2)), 0.045, fang)
		var tb := hinge + jd * 1.35 + hs * sd * 0.12 + ju * 0.08
		H.spike(hp, T, tb, tb + ju * 0.5 + jd * 0.08, 0.07, fang)
	# forked tongue and venom strings when open (M4: "tongue" flicks it out under the drill with the jaw shut)
	var tg := float(a.get("tongue", 0.0))
	if jaw > 0.3 or tg > 0.0:
		var t0 := h0 + hd * 0.4 - hu * 0.3
		var t1 := t0 + jd * 0.9 * jaw + hd * (0.4 + 1.1 * tg) - hu * 0.12 * tg
		K.tube(hp, T, [t0, t0.lerp(t1, 0.5) + hu * 0.05, t1], [Vector2(0.06, 0.035), Vector2(0.05, 0.03), Vector2(0.04, 0.02)], hu, func(_t, _a): return K.rp(K.TONGUE), 6, 1)
		for sd2: float in [-1.0, 1.0]:
			H.spike(hp, T, t1, t1 + (hd * 0.3 + hs * sd2 * 0.14), 0.035, K.rp(K.TONGUE))
	if jaw > 0.5:
		for sd: float in [-1.0, 1.0]:
			for k in 2:
				var up0 := h0 + hd * (0.6 + 0.4 * k) + hs * sd * 0.3 - hu * 0.4
				var lo0 := hinge + jd * (0.9 + 0.3 * k) + hs * sd * 0.25 + ju * 0.2
				M.dline(hp, T, up0, up0.lerp(lo0, 0.5) + hd * 0.08, K.ACID)
				M.dline(hp, T, up0.lerp(lo0, 0.5) + hd * 0.08, lo0, K.ACID)


## Armoured hood: two fans of heavy bone plates from the neck behind the skull, layered, the outer ones enamelled in
## team colour. Folded they lie back along the neck as armour; flared they stand out sideways as a shield. Fans
## spread sideways and back, never upward pairs (NO horns).
static func hood(S: Array, T: Dictionary, F: Array, flare: float) -> void:
	var hp := M.part(S, 1, -0.02)
	var bone: Array = K.rp(K.BONE_Y)
	var bone_s: Array = K.rp(K.BONE_S)
	var f0: Array = F[0]
	if (f0[0] as Vector3).z < -0.3:
		return
	for sd: float in [-1.0, 1.0]:
		for layer in (2 if K.HD else 1):   # 1x: the outer fan only, wider plates
			var nb := 4 if layer == 0 else 3
			for i in nb:
				var u := (float(i) + 0.5 * layer) / 3.0
				var s := 0.35 + 1.4 * u
				var f: Array = B.at(F, LEN, s)
				var p: Vector3 = f[0]
				var t: Vector3 = f[1]
				var sdv: Vector3 = (f[2] as Vector3) * sd
				var up: Vector3 = f[3]
				var beta := lerpf(0.5, -0.75, u)
				var lat := (sdv * cos(beta) + up * sin(beta)).normalized()
				var folded := (-t * 0.85 + sdv * 0.4 + up * 0.15).normalized()
				var dirb := folded.lerp(lat, clampf(flare * 1.1, 0.0, 1.0)).normalized()
				var ln := lerpf(1.0, 1.75, sin(PI * clampf(u * 0.9 + 0.1, 0.0, 1.0))) * (1.0 if layer == 0 else 0.72)
				var root := p + sdv * rad(s) * 0.55 + up * rad(s) * 0.35
				var c := root + dirb * ln * 0.5 - t * 0.12 * layer
				var nrm := (t - dirb * t.dot(dirb)).normalized()
				if c.z < 0.05:
					continue
				var team := layer == 0 and (i == 1 or i == 2)
				H.shard_n(hp, T, c, nrm, dirb, H.blade((0.95 if K.HD else 1.2) if layer == 0 else 0.7, ln, 0.6 if K.HD else 0.35, 140 + layer * 20 + i + int(sd) * 50), 0.11,
					K.rp(K.CLOTH) if team else (bone if layer == 0 else bone_s), {"team": team})
				if layer == 0 and i % 2 == 0 and K.HD:   # bronze spikes driven through the hood rim
					var e := c + dirb * ln * 0.42
					H.spike(hp, T, e - dirb * 0.15, e + dirb * 0.35 + nrm * 0.1, 0.05, K.rp(K.BRONZE_L))
	# nape plates over the top of the neck
	for k in 2:
		var f: Array = B.at(F, LEN, 0.35 + 0.5 * k)
		var p: Vector3 = f[0]
		var up: Vector3 = f[3]
		H.shard_n(hp, T, p + up * (rad(0.35 + 0.5 * k) + 0.1), up, -(f[1] as Vector3) + up * 0.2, H.blade(1.0 - 0.1 * k, 1.0, 0.5, 170 + k), 0.16, bone if k % 2 == 0 else bone_s)


## Stubby spade forelimbs: short heavy arm, bone-plated, a spade palm of bone and four huge curved digging claws.
static func limbs(S: Array, T: Dictionary, F: Array, a: Dictionary) -> void:
	var lp := M.part(S, 1, 0.01)
	var reach := float(a.get("reach", 0.0))
	var bone: Array = K.rp(K.BONE_Y)
	var bone_s: Array = K.rp(K.BONE_S)
	var fang: Array = K.rp(K.FANG)
	var f: Array = B.at(F, LEN, 2.0)
	var p: Vector3 = f[0]
	var t: Vector3 = f[1]
	var up: Vector3 = f[3]
	var r := rad(2.0)
	if p.z < -0.2:
		return
	for sd: float in [-1.0, 1.0]:
		var sdv: Vector3 = (f[2] as Vector3) * sd
		var sh := p + sdv * r * 0.8 - up * r * 0.25
		var foot := Vector3(sh.x, sh.y, 0.0) + Vector3(t.x, t.y, 0).normalized() * 0.75 + Vector3(sdv.x, sdv.y, 0).normalized() * 0.75
		if float(a.get("tuck", 0.0)) > 0.0:
			foot = sh + t * 0.75 + sdv * 0.25 - up * 0.55
		elif reach > 0.0 or sh.z > 1.7:
			var fr := sh + t * 1.0 + sdv * 0.55 - up * 0.35 + Vector3(0, 0, 0.15 * reach)
			foot = foot.lerp(fr, maxf(reach, 1.0 if sh.z > 1.7 else 0.0))
		if a.has("gph"):   # M4: the spade claws paddle / rake in turn
			var gp := TAU * (float(a.gph) + (0.0 if sd > 0.0 else 0.5))
			foot += Vector3(t.x, t.y, 0).normalized() * 0.45 * sin(gp) + Vector3(0, 0, 0.3 * maxf(0.0, cos(gp)) * float(a.get("glift", 1.0)))
		var wrist := foot + Vector3(0, 0, 0.25)
		var el := K.ik(sh, wrist, 0.85, 0.8, (sdv * 0.8 - t * 0.4 + Vector3(0, 0, 0.3)).normalized())
		K.tube(lp, T, [sh, sh.lerp(el, 0.5), el], [Vector2(0.4, 0.42), Vector2(0.36, 0.36), Vector2(0.3, 0.3)], Vector3(0, 0, 1), B.grim_col(0.0), 9, 2)
		K.tube(lp, T, [el, el.lerp(wrist, 0.5), wrist], [Vector2(0.3, 0.3), Vector2(0.27, 0.26), Vector2(0.24, 0.22)], Vector3(0, 0, 1), B.grim_col(0.0), 9, 2)
		var fd := (wrist - el).normalized()
		var fo := fd.cross(Vector3(0, 0, 1))
		if fo.length() < 0.1:
			fo = sdv
		fo = fo.normalized()
		if fo.dot(sdv) < 0.0:
			fo = -fo
		H.shard_n(lp, T, sh + sdv * 0.32 + up * 0.15, (sdv + up * 0.6).normalized(), -t, H.blade(0.85, 0.95, 0.7, 200 + int(sd)), 0.14, bone)   # shoulder plate
		for i in (2 if K.HD else 0):
			H.shard_n(lp, T, el.lerp(wrist, 0.25 + 0.45 * i) + fo * 0.27, (fo + Vector3(0, 0, 0.3)).normalized(), -fd, H.blade(0.4, 0.55, 0.6, 210 + i + int(sd) * 4), 0.07, bone_s if i else bone)
		H.spike(lp, T, el, el + (-t * 0.7 + sdv * 0.3 + up * 0.2).normalized() * 0.45, 0.1, bone)   # elbow spur
		# spade palm and claws
		var fw := (foot - el)
		fw = Vector3(fw.x, fw.y, fw.z * 0.4).normalized()
		var lat := fw.cross(Vector3(0, 0, 1)).normalized()
		if lat.length() < 0.1:
			lat = sdv
		H.shard_n(lp, T, foot + Vector3(0, 0, 0.22) + fw * 0.05, (Vector3(0, 0, 1) + fw * 0.2).normalized(), fw, H.blade(0.75, 0.6, 0.5, 220 + int(sd)), 0.1, bone_s)
		for c in 4:
			var cb := foot + Vector3(0, 0, 0.18) + lat * (c - 1.5) * 0.17 + fw * 0.25
			var cm := cb + fw * 0.4 + Vector3(0, 0, 0.06)
			var ct := cm + fw * 0.3 + Vector3(0, 0, -0.32)
			K.tube(lp, T, [cb, cm], [Vector2(0.075, 0.07), Vector2(0.06, 0.055)], Vector3(0, 0, 1), func(_t, _a): return fang, 4, 1)
			H.spike(lp, T, cm, ct, 0.06, fang)


## Bronze collar behind the hood with tattered team cloth strips hanging on both flanks.
static func collar(S: Array, T: Dictionary, F: Array) -> void:
	var f: Array = B.at(F, LEN, 2.6)
	var p: Vector3 = f[0]
	if p.z < 0.0:
		return
	var t: Vector3 = f[1]
	var sdv: Vector3 = f[2]
	var up: Vector3 = f[3]
	var r := rad(2.6)
	var cp := M.part(S, 1, 0.025)
	var nk := 9 if K.HD else 5
	for k in nk:
		var an := lerpf(-1.9, 1.9, k / float(nk - 1))
		var nrm := (sdv * sin(an) + up * cos(an)).normalized()
		H.shard_n(cp, T, p + nrm * (r * 1.06), nrm, -t, H.blade(0.42 if K.HD else 0.7, 0.34, 0.2, 250 + k), 0.06, K.rp(K.BRONZE))
	for sd: float in [-1.0, 1.0]:
		var top := p + sdv * sd * r * 1.02 + up * r * 0.1
		B.strip(S, T, top, t, 0.6, 1.0 + 0.0 * sd, 260 + int(sd), -t * 0.15 + sdv * sd * 0.1)


## Coil-crush target: a broken bunker pier of stone and rebar, cracked, chunks spalling off. crack 0..1 (M4) shears the
## upper courses sideways and throws chunks (the chunk spray is FX-pass only).
static func pillar(S: Array, T: Dictionary, crack := 1.0, seed := 0) -> void:
	var gp := M.part(S, 1, -0.01)
	var st: Array = K.rp(B.STONE)
	var sd: Array = K.rp(B.STONE_D)
	for lv in 7:
		var sh := Vector3(0.12, -0.08, 0) * crack * maxf(0.0, lv - 3.0)
		for k in 5:
			if crack > 0.6 and lv == 6 and k % 2 == 0:
				continue   # crown broken away
			var an := TAU * (k + 0.5 * lv) / 5.0 + 0.2 * H.rnd(lv * 9 + k)
			var rd := Vector3(cos(an), sin(an), 0)
			var c := rd * 0.52 + Vector3(0, 0, 0.35 + 0.62 * lv) + sh
			H.shard_n(gp, T, c, rd, Vector3(0, 0, 1).rotated(rd, (H.rnd(lv * 13 + k) - 0.5) * (0.5 + 0.5 * crack)), H.blade(0.72, 0.8, 0.8, 500 + lv * 7 + k), 0.18, st if (lv + k) % 3 else sd)
	for k in 4:
		var b0 := Vector3(0.2 * cos(k * 1.6), 0.2 * sin(k * 1.6), 4.1) + Vector3(0.36, -0.24, 0) * crack
		H.spike(gp, T, b0, b0 + Vector3(0.3 * cos(k * 1.6), 0.3 * sin(k * 1.6), 0.7), 0.035, K.rp(K.CABLE))
	if crack > 0.0:
		B.spray(S, T, Vector3(0, 0, 2.6), Vector3(0.3, -0.6, 0.6), 0.6, int(16 * crack), 2.6, 21 + seed, 0.9)
	B.mound(S, T, Vector3.ZERO, 1.2, 0.2, 23, true, 9)


static func poses() -> Dictionary:
	return {
		"neutral": {"mode": "ground", "flare": 0.3, "jaw": 0.0, "hp": 0.1, "spin": 0.0},
		"burrow": {"mode": "burrow", "flare": 0.15, "jaw": 0.1, "hp": 0.85, "spin": 0.6, "reach": 1.0},
		"burst_out": {"mode": "burst", "flare": 1.0, "jaw": 1.0, "hp": -0.45, "spin": 1.2, "reach": 1.0},
		"venom_bite": {"mode": "bite", "flare": 0.9, "jaw": 1.0, "hp": -0.1, "reach": 1.0},
		"coil_crush": {"mode": "crush", "flare": 0.8, "jaw": 0.7, "hp": 0.55, "reach": 0.6},
		"armor_curl": {"mode": "curl", "flare": 1.0, "jaw": 0.0, "hp": 0.2, "tuck": 1.0},
	}


## M4 in-game sets (shot list: /home/claude/vh18/v2/shotlists_v2.json). Key frames are the approved concept poses.
static func sets() -> Dictionary:
	var idle: Array = []
	for j in 4:   # breathing: hood plates lift and settle, head bobs, tongue flicks under the auger
		var t := TAU * j / 4.0
		idle.append({"mode": "ground", "hz": 1.0 + 0.07 * sin(t), "hy": 0.1 * sin(t + 1.0), "flare": 0.3 + 0.1 * sin(t), "hp": 0.1 + 0.05 * sin(t),
			"tongue": [0.0, 0.8, 0.15, 0.9][j], "spin": 0.12 * j, "amp": 1.0, "ph": 0.02 * sin(t)})
	var sl: Array = []
	for j in 8:   # the S-wave slides back down the body, spade claws paddle, head held steady
		var ph := j / 8.0
		sl.append({"mode": "ground", "ph": ph, "amp": 1.0, "hz": 0.9, "hy": -0.25 * sin(TAU * ph), "flare": 0.3, "hp": 0.15, "gph": ph * 2.0,
			"glift": 0.6, "tongue": 0.7 if j % 4 == 2 else 0.0})
	var bu: Array = []
	for j in 6:   # auger dives head first into the mound: it spins, the hump rolls down the arched back, earth fountains
		var ph := j / 6.0
		bu.append({"mode": "burrow", "ph": ph, "flare": 0.15, "jaw": 0.1, "hp": 0.85, "spin": TAU / 3.0 * ph * 2.0, "reach": 1.0, "gph": ph * 2.0,
			"sp": 0.8 + 0.2 * sin(TAU * ph), "seed": j})
	var tu: Array = []
	for j in 4:   # underground: only the dirt ridge, plated back and spines breach; the bulge rolls forward
		tu.append({"mode": "tunnel", "ph": j / 4.0})
	# coil crush: coiled on the pier, head pulls back (wind-up), squeeze + strike down, bite as the pier cracks, chunks
	# fly, recover
	var cc := [
		{"mode": "crush", "sq": 0.0, "hl": 0.0, "jaw": 0.2, "flare": 0.6, "hp": 0.4, "reach": 0.6, "crack": 0.0, "ph": 0.0},
		{"mode": "crush", "sq": 0.3, "hl": 1.0, "jaw": 0.7, "flare": 1.0, "hp": 0.1, "reach": 0.8, "crack": 0.0, "ph": 0.15},
		{"mode": "crush", "sq": 1.0, "hl": -0.3, "jaw": 1.0, "flare": 1.0, "hp": 0.65, "reach": 0.6, "crack": 0.5, "ph": 0.3, "seed": 1},
		{"mode": "crush", "sq": 1.0, "hl": -0.6, "jaw": 0.15, "flare": 0.9, "hp": 0.8, "reach": 0.6, "crack": 1.0, "ph": 0.45, "seed": 2},
		{"mode": "crush", "sq": 0.8, "hl": -0.3, "jaw": 0.5, "flare": 0.8, "hp": 0.6, "reach": 0.6, "crack": 1.0, "ph": 0.6, "seed": 3},
		{"mode": "crush", "sq": 0.2, "hl": 0.2, "jaw": 0.2, "flare": 0.7, "hp": 0.45, "reach": 0.6, "crack": 0.8, "ph": 0.8}]
	# venom bite: rears, coils back high with the jaw gaping (wind-up), strikes down with venom, follow-through, recover
	var vb := [
		{"mode": "bite", "rear": 0.35, "lunge": 0.0, "jaw": 0.2, "flare": 0.6, "hp": 0.0, "reach": 0.5, "venom": 0.0},
		{"mode": "bite", "rear": 1.0, "lunge": 0.0, "jaw": 0.75, "flare": 1.0, "hp": -0.25, "reach": 1.0, "venom": 0.0},
		{"mode": "bite", "rear": 0.0, "lunge": 0.6, "jaw": 1.0, "flare": 1.0, "hp": -0.1, "reach": 1.0, "venom": 1.0, "seed": 1},
		{"mode": "bite", "rear": 0.0, "lunge": 1.0, "jaw": 0.25, "flare": 0.95, "hp": 0.1, "reach": 1.0, "venom": 0.7, "seed": 2},
		{"mode": "bite", "rear": 0.3, "lunge": 0.35, "jaw": 0.55, "flare": 0.8, "hp": 0.0, "reach": 0.8, "venom": 0.3, "seed": 3},
		{"mode": "bite", "rear": 0.4, "lunge": 0.0, "jaw": 0.1, "flare": 0.55, "hp": 0.0, "reach": 0.5, "venom": 0.0}]
	# burst-out: the ridge reaches the target, the auger breaks the ground, the column erupts amid flying earth, rears
	# full height with the jaw wide (the concept key), roars, earth rains down, leans over the crater
	var bo := [
		{"mode": "tunnel", "ph": 0.5},
		{"mode": "burst", "rise": 0.3, "flare": 0.2, "jaw": 0.0, "hp": -0.6, "spin": 0.6, "reach": 1.0, "sp": 0.5, "seed": 1},
		{"mode": "burst", "rise": 0.58, "flare": 0.5, "jaw": 0.4, "hp": -0.5, "spin": 1.2, "reach": 1.0, "sp": 0.85, "seed": 2},
		{"mode": "burst", "rise": 0.85, "flare": 0.9, "jaw": 0.8, "hp": -0.45, "spin": 1.8, "reach": 1.0, "sp": 1.0, "seed": 3},
		{"mode": "burst", "rise": 1.0, "flare": 1.0, "jaw": 1.0, "hp": -0.45, "spin": 2.4, "reach": 1.0, "sp": 1.0},
		{"mode": "burst", "rise": 1.0, "flare": 1.0, "jaw": 0.85, "hp": -0.3, "spin": 2.6, "reach": 1.0, "sp": 0.55, "sp_h": -0.3, "seed": 5},
		{"mode": "burst", "rise": 0.95, "lean": 0.5, "flare": 0.9, "jaw": 0.5, "hp": -0.1, "spin": 2.7, "reach": 1.0, "sp": 0.25, "sp_h": -0.4, "seed": 6},
		{"mode": "burst", "rise": 0.9, "lean": 0.8, "flare": 0.75, "jaw": 0.25, "hp": 0.1, "spin": 2.8, "reach": 1.0, "sp": 0.0}]
	var ac: Array = []
	for j in 4:   # armour curl: rolls up tight, bone ridge outward, the hood flares as a shield; holds
		var u: float = [0.2, 0.55, 0.85, 1.0][j]
		ac.append({"mode": "ground", "hz": 0.8, "mode_b": "curl", "mix": u, "flare": lerpf(0.4, 1.0, u), "jaw": 0.0, "hp": lerpf(0.1, 0.2, u),
			"tuck": 1.0 if u > 0.5 else 0.0, "bristle": 0.25 * u})
	var fe: Array = []
	for j in 6:   # feral (network cut): thrashing, head whipping, jaw snapping, hood crest flared, plates bristling
		var t := TAU * j / 6.0
		var snap := j % 2 == 0
		fe.append({"mode": "ground", "ph": 0.12 * sin(t), "amp": 1.35 + 0.3 * sin(2.0 * t), "hy": 1.0 * sin(t), "hz": 1.35 + 0.3 * cos(t),
			"hp": -0.2 + 0.25 * cos(t + 0.5), "jaw": 1.0 if snap else 0.15, "flare": 1.0, "bristle": 1.0, "tongue": 0.0 if snap else 0.8,
			"gph": j / 6.0, "glift": 1.0, "spin": 0.5 * j, "dust": 0.5, "drip": 1.0 if snap else 0.0, "seed": 11 + j})
	# death: hit recoil (head thrown up), sways, head drops, crashes into the dust, last twitch, lies still; eyes fade
	var de := [
		{"mode": "ground", "hz": 1.8, "hy": 0.0, "amp": 1.0, "jaw": 0.9, "flare": 0.9, "hp": -0.35, "glow": 1.0},
		{"mode": "ground", "hz": 1.4, "hy": 0.7, "amp": 1.15, "jaw": 0.6, "flare": 0.6, "hp": 0.0, "glow": 0.8},
		{"mode": "ground", "hz": 0.7, "hy": 1.0, "amp": 1.0, "jaw": 0.5, "flare": 0.35, "hp": 0.35, "glow": 0.6},
		{"mode": "ground", "hz": 0.0, "hy": 1.1, "amp": 0.8, "jaw": 0.6, "flare": 0.2, "hp": 0.25, "glow": 0.4, "dust": 1.0, "seed": 21},
		{"mode": "ground", "hz": 0.0, "hy": 1.15, "amp": 0.62, "ph": 0.03, "jaw": 0.45, "flare": 0.12, "hp": 0.25, "glow": 0.15},
		{"mode": "ground", "hz": 0.0, "hy": 1.15, "amp": 0.58, "ph": 0.03, "jaw": 0.4, "flare": 0.1, "hp": 0.25, "glow": 0.0}]
	return {
		"idle": {"kind": "idle", "fps": 6, "loop": true, "frames": idle},
		"slither": {"kind": "move", "fps": 10, "loop": true, "frames": sl},
		"burrow": {"kind": "move", "fps": 10, "loop": true, "frames": bu},
		"tunnel": {"kind": "move", "fps": 8, "loop": true, "frames": tu},
		"coil_crush": {"kind": "attack", "fps": 10, "loop": false, "frames": cc},
		"venom_bite": {"kind": "attack", "fps": 10, "loop": false, "frames": vb},
		"burst_out": {"kind": "signature", "fps": 10, "loop": false, "frames": bo},
		"armor_curl": {"kind": "defense", "fps": 8, "loop": false, "frames": ac},
		"feral": {"kind": "feral", "fps": 12, "loop": true, "frames": fe},
		"death": {"kind": "death", "fps": 8, "loop": false, "frames": de},
	}
