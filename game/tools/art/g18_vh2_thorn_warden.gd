extends RefCounted
## G18 Vhessar v2, Thorn-warden (builder b5-robes). Planter-caste beachhead guard, 2.9 m. SPEC_v2 row: "Beachhead guard
## in a robe over bone plate, carrying a thorn flail. Thorn wall; root guard." Q1 A apex predator, Q2 A ~2.9 m, Q4 dark
## robe (Planter caste) worn over faceted bone plate, Q10 A narrow priest hood, NO horns (shoulder spurs point out and
## back, never up), Q11 A every unit bites.
## v1 sets kept: idle, walk, thorn_lash, thorn_wall, root_guard, death; the sheet adds venom_bite (Q11 A).
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")
const R = preload("res://tools/art/g18_vh2_robes_lib.gd")

const SPRITE_CANVAS := Vector2i(96, 64)
const NAME := "Thorn-warden"
const SIZE_M := 2.91
const CELL := Vector2i(108, 84)
const PIV := Vector2(54, 58)
const SP := {"h": 3.3, "bulk": 1.12, "hood_w": 0.8, "hood_h": 1.2, "tail": 1.2, "hunch": 0.25, "head_k": 1.25, "bands": 6.0}
const UPZ := Vector3(0, 0, 1)
const WOOD := Color8(38, 44, 26)
const WOOD_L := Color8(70, 74, 42)
const EARTH := Color8(58, 50, 38)


## a: predator pose keys + fd (flail haft direction, body-yaw frame), fh (flail head offset from the haft tip, body-yaw
## frame; default hangs), lash (swing trail + impact), wall (thorn wall 0..1), roots (root guard 0..1), bite.
static func build(S: Array, T: Dictionary, a: Dictionary) -> Dictionary:
	var r := K.predator(S, T, SP, a)
	var k: float = r.k
	var Tw := K.W(T)
	var yaw := float(T.yaw)
	var base: Vector3 = T.pos
	var fwd := Vector3(1, 0, 0).rotated(UPZ, yaw)
	var sdv := Vector3(0, 1, 0).rotated(UPZ, yaw)
	R.robe_body(S, r, SP, {"v": 0.75, "z1": 0.78})
	bone_plate(S, r, SP, Tw, fwd)
	R.skirt(S, r, SP, Tw, base, {"hem": 0.62, "hem_in": 0.42, "seed": 1710, "flare": 0.24, "ph": float(a.get("ph", -1.0)), "stride": float(a.get("stride", 0.9))})
	R.mantle(S, r, SP, Tw, base, 4900, {"back_drop": 1.05, "front_z": 0.62})
	pauldrons(S, r, SP)
	R.stole(S, r, SP, Tw, base, {"hem": 0.7, "back_hem": 0.9})
	R.cords(S, r, SP, Tw, {"strings": [PI - 1.0, PI + 1.0]})
	R.claws(S, r, 0.22)
	R.eyes(S, r, SP, float(a.get("glow", 1.0)))
	R.cowl(S, r, SP, Tw, {"front": 0.06, "peak": 0.1, "tail": 0.4})
	# ---- thorned flail in the right hand
	var fd: Vector3 = a.get("fd", Vector3(0.6, 0.1, 0.3))
	var wd := fd.normalized().rotated(UPZ, yaw)
	var fh = a.get("fh", null)
	var hoff := Vector3(0, 0, -0.75) if fh == null else (fh as Vector3).rotated(UPZ, yaw)
	var fl := flail(S, Tw, r.rh, wd, hoff, k, base.z)
	r["flail"] = fl.head
	var head: Vector3 = fl.head
	# ---- thorn lash: a three-line trail over the head and down, impact burst and dust
	if a.has("lash"):
		var c2: Vector3 = M.wm(r.Tsr, Vector3.ZERO)
		var R0 := c2.distance_to(head)
		var e1 := fwd
		for i in 3:
			R.arc(S, Tw, c2 + sdv * 0.05 * i, e1, UPZ, R0 * (1.0 - 0.06 * i), 1.85, atan2(head.z - c2.z, (head - c2).dot(e1)) + 0.05, 0.032 - 0.008 * i, K.ACID if i != 1 else K.CRYSTAL, 20)
		var im := float(a.get("impact", 1.0))
		if im > 0.0:
			R.burst(S, Tw, head, 0.75 * im, 2100, 11)
			R.ground_ring(S, Tw, Vector3(head.x, head.y, base.z), 0.7 + 0.35 * (1.0 - im), 0.04, K.ACID_D, 0.3, 8, 2120)
			dust(S, Tw, Vector3(head.x, head.y, base.z), 0.9 + 0.3 * (1.0 - im), 2140)
	# ---- thorn wall: stamps; a row of bone thorns bursts from the ground ahead, centre first
	if a.has("wall"):
		var wl := float(a.wall)
		var c := base + fwd * 1.7 * k
		var n := 7
		for i in n:
			var u := float(i) / (n - 1) * 2.0 - 1.0
			var p := c + sdv * u * 1.9 + fwd * 0.25 * u * u
			var gw := clampf(wl * 1.5 - absf(u) * 0.5, 0.0, 1.0)   # M4: the centre thorn bursts first, the row spreads out
			var hh := (1.55 - 0.55 * absf(u)) * k * gw * (0.85 + 0.3 * H.rnd(2200 + i))
			if hh < 0.08:
				continue
			R.thorn(S, Tw, p, hh, fwd * 0.35 + sdv * u * 0.3, 2210 + i * 13)
			for j in 2:   # smaller thorns crowd each main one
				var q := p + sdv * (float(j) - 0.5) * 0.42 + fwd * (0.18 - 0.3 * H.rnd(2250 + i * 3 + j))
				R.thorn(S, Tw, q, hh * (0.45 + 0.2 * H.rnd(2260 + i * 3 + j)), fwd * 0.5 + sdv * (float(j) - 0.5) * 0.8, 2270 + i * 13 + j)
		if wl > 0.0:   # the stamp: rings, dust and cracks only once the foot comes down
			R.ground_ring(S, Tw, base + fwd * 0.2 * k, 0.9, 0.05, K.ACID, 0.25, 8, 2300)
			R.ground_ring(S, Tw, c, 1.0 + 0.6 * wl, 0.035, K.ACID_D, 0.4, 0, 2310)
			dust(S, Tw, base + fwd * 0.2 * k, 1.1, 2320)
			cracks(S, Tw, base + fwd * 0.2 * k, base.lerp(c, minf(1.0, 0.3 + wl)), sdv, 2330)
	# ---- root guard: hunkers behind the crossed flail; dark roots with bone thorns wrap the legs
	if a.has("roots"):
		var rg := float(a.roots)
		for s in ["l", "r"]:
			var ank: Vector3 = r["ankle" + s]
			var kn: Vector3 = r["knee" + s]
			roots(S, Tw, base, ank, kn, k, rg, 2400 + (0 if s == "l" else 40))
		R.ground_ring(S, Tw, base, 1.25 * k, 0.04, K.ACID_D, 0.3, 10, 2490)
	if a.has("bite") and K.FX:
		_spray(S, Tw, r.mouth, (fwd + Vector3(0, 0, -0.25)).normalized(), 1.0 * k, 2500)
	return r


## Bone plate under the robe: a faceted bone breastplate of overlapping plates showing in the wide V, bone vambraces
## (shards on the forearm backs) and greaves with knee spurs (forward, low: never horn-like).
static func bone_plate(S: Array, r: Dictionary, sp: Dictionary, Tw: Dictionary, fwd: Vector3) -> void:
	var k: float = r.k
	var bu := float(sp.get("bulk", 1.0))
	var Tb: Dictionary = r.T
	var pt := M.part(S, 1, 0.02)
	var by: Array = K.rp(K.BONE_Y)
	var bs: Array = K.rp(K.BONE_S)
	var bn: Array = K.rp(K.BONE)
	for i in 5:
		var z := lerpf(0.36, 0.78, float(i) / 4.0)
		for s: float in [-1.0, 1.0]:
			var ang := PI + s * 0.3
			var c := K.torso_pt(k, bu, z, ang, 1.13)
			var n := (K.torso_pt(k, bu, z, ang, 1.6) - K.torso_pt(k, bu, z, ang, 1.0)).normalized() + Vector3(0, 0, -0.25)
			H.shard_n(pt, Tb, c, n, Vector3(0, -s * 0.25, 1), H.blade(0.2 * k * bu, 0.15 * k, 0.5, 2600 + i * 2 + int(s)), 0.035 * k, by if (i + int(s > 0.0)) % 2 == 0 else bn)
		H.shard_n(pt, Tb, K.torso_pt(k, bu, z, PI, 1.2), Vector3(1, 0, -0.2), UPZ, H.blade(0.06 * k, 0.12 * k, 0.4, 2620 + i), 0.04 * k, bs)   # keel ridge
	# vambraces
	for key in ["Tel", "Ter"]:
		var Te: Dictionary = r[key]
		var fa := 0.4 * k
		for j in 3:
			var an := PI + (float(j) - 1.0) * 0.8
			var nrm := Vector3(cos(an), sin(an), 0.0)
			H.shard_n(pt, Te, nrm * 0.085 * k * bu + Vector3(0, 0, -fa * 0.5), nrm, Vector3(0, 0, -1), H.blade(0.1 * k, fa * 0.8, 0.6, 2640 + j), 0.025 * k, by if j == 1 else bs)
		for j in 2:
			var z := -fa * (0.35 + 0.3 * j)
			H.spike(pt, Te, Vector3(-0.09 * k, 0, z), Vector3(-0.22 * k, 0, z + 0.07 * k), 0.03 * k, bn)
	# greaves
	for s in ["l", "r"]:
		var kn: Vector3 = r["knee" + s]
		var ank: Vector3 = r["ankle" + s]
		var shin := (ank - kn).normalized()
		var fr := (fwd - shin * fwd.dot(shin)).normalized()
		H.shard_n(pt, Tw, kn.lerp(ank, 0.5) + fr * 0.09 * k, fr, -shin, H.blade(0.15 * k, kn.distance_to(ank) * 0.85, 0.6, 2660), 0.03 * k, by)
		H.shard_n(pt, Tw, kn + fr * 0.11 * k, fr - shin * 0.3, -shin, H.blade(0.17 * k, 0.16 * k, 0.0, 2662), 0.03 * k, bn)
		H.spike(pt, Tw, kn + fr * 0.12 * k, kn + fr * 0.3 * k + shin * 0.05 * k, 0.035 * k, bn)   # knee spur, forward


## Bone pauldrons over the mantle: three overlapping bone lames per shoulder and two spurs pointing out and back.
static func pauldrons(S: Array, r: Dictionary, sp: Dictionary) -> void:
	var k: float = r.k
	var bu := float(sp.get("bulk", 1.0))
	var pt := M.part(S, 1, 0.045)
	for s: float in [-1.0, 1.0]:
		var Ts: Dictionary = r["Tsr" if s > 0.0 else "Tsl"]
		for i in 3:
			var c := Vector3(-0.01 * k, s * (0.15 + 0.01 * i) * k * bu, (0.1 - 0.085 * i) * k)
			H.shard_n(pt, Ts, c, Vector3(0, s, 0.7 - 0.3 * i), Vector3(1, 0, 0), H.blade(0.2 * k * bu, 0.34 * k * bu, 0.7, 2700 + i + int(s) * 5), 0.04 * k,
				K.rp(K.BONE_Y if i % 2 == 0 else K.BONE))
		for j in 2:
			var p := Vector3((-0.04 - 0.07 * j) * k, s * 0.2 * k * bu, (0.06 - 0.05 * j) * k)
			H.spike(pt, Ts, p, p + Vector3(-0.16 * k, s * 0.17 * k, -0.02 * k), 0.035 * k, K.rp(K.BONE))


## Thorned flail: grip g, haft along d (bone-bound root-wood, bronze bands, a team rag), chain from the haft tip to the
## head at tip + hoff (world offset), head = bone core with bronze band and thorn spikes with acid tips.
static func flail(S: Array, Tw: Dictionary, g: Vector3, d: Vector3, hoff: Vector3, k: float, gz := -100.0) -> Dictionary:
	var pt := M.part(S, 1, 0.04)
	d = d.normalized()
	var e1 := d.cross(UPZ if absf(d.z) < 0.9 else Vector3(1, 0, 0)).normalized()
	var e2 := e1.cross(d).normalized()
	var a := g - d * 0.18 * k
	var b := g + d * 0.62 * k
	K.tube(pt, Tw, [a, g, b], [Vector2(0.035, 0.035) * k, Vector2(0.038, 0.038) * k, Vector2(0.034, 0.034) * k], e2,
		func(t, _a): return K.rp(K.BRONZE) if fposmod(t * 6.0, 1.0) < 0.15 else K.rp(WOOD_L if fposmod(t * 23.0, 1.0) < 0.3 else WOOD), 7, 2)
	for i in (4 if K.HD else 0):   # thorns on the haft (@2x)
		var an := i * 2.2
		var rd := e1 * cos(an) + e2 * sin(an)
		var p := a.lerp(b, 0.45 + 0.13 * i) + rd * 0.03 * k
		H.spike(pt, Tw, p, p + (rd + d * 0.4).normalized() * 0.07 * k, 0.014 * k, K.rp(K.BONE_Y))
	K.cone(pt, Tw, a, a - d * 0.12 * k, 0.04 * k, K.rp(K.FANG), 5)   # butt fang
	# team rag knotted under the chain ring
	var rp := b - d * 0.06 * k
	for i in 2:
		var dn := Vector3(0, 0, -1) + e1 * (0.3 if i == 0 else -0.2)
		var q := [rp - e1 * 0.03 * k, rp + e1 * 0.03 * k, rp + dn * 0.32 * k + e1 * 0.05 * k, rp + dn * 0.38 * k]
		R._two(pt, Tw, q, K.rp(K.CLOTH), {"team": true, "edge": false})
	var head := b + hoff * k
	head.z = maxf(head.z, gz + 0.2 * k)   # the head strikes the ground, never through it
	H.chain(pt, Tw, b, head + (b - head).normalized() * 0.16 * k, 0.04, 0.03 * k, K.rp(K.BRONZE))
	# head: bone core, bronze band, thorn spikes
	K.blob(pt, Tw, head, Vector3(0.14, 0.14, 0.14) * k, K.rp(K.BONE_S), 0.0, 0.0, 0.0, 7)
	var hd := (head - b).normalized()
	var he1 := hd.cross(UPZ if absf(hd.z) < 0.9 else Vector3(1, 0, 0)).normalized()
	var he2 := he1.cross(hd).normalized()
	var bn: Array = []
	var brr: Array = []
	for i in 13:
		var an := TAU * float(i % 12) / 12.0
		bn.append(head + (he1 * cos(an) + he2 * sin(an)) * 0.14 * k)
		brr.append(Vector2(0.025, 0.035) * k)
	K.tube(pt, Tw, bn, brr, hd, func(_t, _a): return K.rp(K.BRONZE), 5, 1, {"caps": false})
	for i in 14:
		var u := 1.0 - 2.0 * (i + 0.5) / 14.0
		var an := i * 2.39996
		var rr := sqrt(1.0 - u * u)
		var dr := (hd * u + he1 * cos(an) * rr + he2 * sin(an) * rr).normalized()
		var p0 := head + dr * 0.11 * k
		var p1 := head + dr * (0.3 + 0.06 * H.rnd(2800 + i)) * k
		H.spike(pt, Tw, p0, p1, 0.04 * k, K.rp(K.BONE_Y if i % 2 else K.BONE))
		H.spike(pt, Tw, p1 - dr * 0.05 * k, p1 + dr * 0.02 * k, 0.012 * k, K.rp(K.ACID_D))
	return {"head": head, "tip": b, "butt": a}


## Ground cracks from the stamp to the thorn row (dark heaved shards along jagged lines).
static func cracks(S: Array, Tw: Dictionary, p0: Vector3, p1: Vector3, sdv: Vector3, seed: int) -> void:
	if not K.FX:   # glowing cracks: effect pass
		return
	var pt := M.part(S, 1, 0.02)
	for j in 3:
		var tgt := p1 + sdv * (float(j) - 1.0) * 1.2
		var prev := p0
		for i in 5:
			var t := float(i + 1) / 5.0
			var p := p0.lerp(tgt, t) + sdv * (H.rnd(seed + j * 10 + i) - 0.5) * 0.35
			var mid := (prev + p) * 0.5 + Vector3(0, 0, 0.02)
			H.shard_n(pt, Tw, mid, UPZ, p - prev, [Vector2(-0.025, -0.5 * prev.distance_to(p)), Vector2(0.025, -0.5 * prev.distance_to(p)), Vector2(0.0, 0.5 * prev.distance_to(p))], 0.01,
				K.rp(K.ACID_D))
			prev = p


## Dust: low grey-brown shards kicked up in a ring.
static func dust(S: Array, Tw: Dictionary, c: Vector3, R0: float, seed: int) -> void:
	if not K.FX:   # kicked-up dust: effect pass
		return
	var pt := M.part(S, 1, 0.05)
	for i in 14:
		var an := TAU * i / 14.0 + H.rnd(seed + i)
		var dr := Vector3(cos(an), sin(an), 0.0)
		var p := c + dr * R0 * (0.7 + 0.4 * H.rnd(seed + 20 + i)) + Vector3(0, 0, 0.1 + 0.25 * H.rnd(seed + 40 + i))
		H.shard_n(pt, Tw, p, dr, (dr + UPZ * 1.5).normalized(), H.blade(0.12, 0.3, 0.8, seed + 60 + i), 0.02, K.rp(EARTH))


## Root guard roots: dark root tubes spiralling from the ground round the ankle up to the knee, bone thorns on them.
static func roots(S: Array, Tw: Dictionary, base: Vector3, ank: Vector3, kn: Vector3, k: float, g: float, seed: int) -> void:
	var pt := M.part(S, 1, 0.06)
	var foot := Vector3(ank.x, ank.y, base.z)
	for s in 4:
		var nodes: Array = []
		var radii: Array = []
		var a0 := TAU * s / 4.0
		var n := 12
		for i in n + 1:
			var t := float(i) / n * g
			var c: Vector3
			if t < 0.35:
				c = foot.lerp(ank, t / 0.35)
			else:
				c = ank.lerp(kn, (t - 0.35) / 0.65)
			var an := a0 + t * 7.0
			var rr := (0.15 - 0.04 * t) * k
			var p := c + Vector3(cos(an), sin(an), 0.0) * rr
			if i == 0:
				p = foot + Vector3(cos(a0), sin(a0), 0.0) * 0.5 * k
			nodes.append(p)
			radii.append(Vector2(0.05, 0.042) * k * (1.0 - 0.6 * float(i) / n) * (1.0 + 0.35 * H.rnd(seed + s * 20 + i)))
		K.tube(pt, Tw, nodes, radii, UPZ, func(t, _a): return K.rp(WOOD if fposmod(t * 8.0, 1.0) < 0.7 else WOOD_L), 3, 2)   # 5-6 facets at DENS 2: gnarled, never pipes
		for i in 3:
			var p: Vector3 = nodes[3 + i * 3]
			var dr := (p - Vector3(ank.x, ank.y, p.z)).normalized() + Vector3(0, 0, 0.5)
			H.spike(pt, Tw, p, p + dr.normalized() * 0.16 * k, 0.025 * k, K.rp(K.BONE_Y))
			H.spike(pt, Tw, p + dr.normalized() * 0.12 * k, p + dr.normalized() * 0.18 * k, 0.01 * k, K.rp(K.ACID_D))


static func _spray(S: Array, Tw: Dictionary, p0: Vector3, dir: Vector3, L: float, seed: int) -> void:
	var sp := M.part(S, 1, 0.1)
	var e1 := dir.cross(UPZ).normalized()
	for s in 3:
		var nodes: Array = []
		var radii: Array = []
		var off := e1 * (float(s) - 1.0) * 0.08
		for i in 7:
			var t := float(i) / 6.0
			nodes.append(p0 + dir * L * t + off * t + Vector3(0, 0, -0.35 * t * t))
			radii.append(Vector2(0.022, 0.022) * (1.0 - 0.7 * t))
		K.tube(sp, Tw, nodes, radii, e1.cross(dir), func(_t, _a): return K.rp(K.ACID), 6, 2, {"glass": true})
	for i in 3:
		var p := p0 + e1 * (float(i) - 1.0) * 0.05
		K.tube(sp, Tw, [p, p + Vector3(0, 0, -0.12), p + Vector3(0.02, 0, -0.24 - 0.06 * i)], [Vector2(0.01, 0.01), Vector2(0.006, 0.006), Vector2(0.012, 0.012)], Vector3(1, 0, 0),
			func(_t, _a): return K.rp(K.ACID), 5, 1, {"glass": true})
	R.burst(S, Tw, p0 + dir * L, 0.45, seed + 90)


## M4 sprite sets (shot-list ids). The approved concept poses are the key frames; motion is built round them: the hood
## flares in every wind-up, the robe swings with the gait, the flail head swings on its chain, the glow dies with the body.
static func sets() -> Dictionary:
	var P := poses()
	var nt: Dictionary = P.neutral
	var idle: Array = []   # breathing, the hood breathes, tongue flick, the flail head sways on its chain
	for j in 4:
		var t := TAU * j / 4.0
		idle.append(R.with(nt, {"bob": 0.015 * sin(t), "flare": 0.3 + 0.07 * sin(t), "tongue": [0.2, 0.9, 0.3, 0.0][j], "hy": 0.1 * sin(t),
			"tail": 0.3 * sin(t), "fh": Vector3(0.08 * sin(t), 0.04 * cos(t), -0.75), "la": [0.25 + 0.04 * sin(t), 0.35, 0.6]}))
	var walk: Array = []   # gait loop; the flail head swings like a pendulum, free arm swings, tail counter-sways
	for j in 8:
		var t := TAU * j / 8.0
		walk.append(R.with(nt, {"ph": j / 8.0, "stride": 0.9, "bob": 0.035 * cos(2.0 * t), "lean": 0.12, "tail": 0.5 * sin(t), "hy": 0.06 * sin(t),
			"flare": 0.3, "tongue": 0.5 if j == 5 else 0.0, "la": [0.25 - 0.35 * sin(t), 0.35, 0.6], "ra": [0.5 + 0.12 * sin(t), 0.3, 0.9],
			"fh": Vector3(-0.3 * sin(t), 0.05, -0.72)}))
	# thorn lash: hood flares, the flail is raised overhead with the head swinging behind (wind-up), brought over the
	# head and down; impact burst, dust; follow-through; recover
	var tl: Dictionary = P.thorn_lash
	var wind := R.with(nt, {"flare": 1.0, "jaw": 0.5, "crouch": 0.3, "lean": -0.1, "twist": 0.25, "hp": -0.1, "ra": [2.7, 0.3, 0.4], "la": [0.5, 0.6, 0.8],
		"fd": Vector3(-0.25, 0.05, 1.0), "fh": Vector3(-0.65, 0.1, -0.3), "tail": 0.35})
	var over := R.with(R.mix(wind, R.without(tl, ["lash"]), 0.5), {"fd": Vector3(0.55, 0.05, 0.85), "fh": Vector3(0.75, 0.0, 0.3), "lash": true, "impact": 0.0})
	var atk: Array = [R.with(nt, {"flare": 0.7, "jaw": 0.2, "crouch": 0.25, "ra": [1.3, 0.3, 0.8], "fd": Vector3(0.3, 0.1, 0.8), "fh": Vector3(-0.3, 0.0, -0.6)}), wind, over,
		R.with(tl, {"impact": 1.0}), R.with(tl, {"impact": 0.45, "lean": 0.36, "crouch": 0.48, "jaw": 0.5}), R.without(R.mix(tl, nt, 0.6), ["lash", "fh"])]
	atk[5]["flare"] = 0.6
	# thorn wall: rears with the hood full and a foot raised, stamps; the thorn row bursts from the ground centre
	# first and spreads, cracks run out; holds, then settles
	var tw: Dictionary = P.thorn_wall
	var rear := R.with(tw, {"wall": 0.0})
	var stamp := R.with(tw, {"ph": 0.02, "crouch": 0.4, "lean": 0.12, "hp": 0.0, "jaw": 0.7, "ra": [2.2, 0.3, 0.6], "fd": Vector3(0.1, 0.0, 1.0), "fh": Vector3(0.2, 0.2, -0.6)})
	var wall: Array = [R.with(R.mix(nt, rear, 0.5), {"wall": 0.0}), rear, R.with(stamp, {"wall": 0.12}), R.with(stamp, {"wall": 0.4}), R.with(stamp, {"wall": 0.7, "crouch": 0.35}),
		R.with(R.mix(stamp, tw, 0.3), {"wall": 1.0}), R.with(R.mix(stamp, tw, 0.3), {"wall": 1.0, "tongue": 1.0, "jaw": 0.4}), R.with(R.mix(stamp, nt, 0.5), {"wall": 1.0, "flare": 0.6})]
	# root guard: hunkers behind the flail held across as a bar; thorned roots spiral up both legs; holds
	var rg: Dictionary = P.root_guard
	var guard: Array = [R.with(R.mix(nt, rg, 0.4), {"roots": 0.25}), R.with(R.mix(nt, rg, 0.75), {"roots": 0.55}), R.with(rg, {"roots": 0.85}), rg.duplicate()]
	# death: knees buckle, sags onto its knees and slumps forward into a heap; the flail drops; the eyes die
	var death: Array = []
	for j in 6:
		var t := j / 5.0
		var e := 1.0 - pow(1.0 - t, 2.0)
		death.append(R.with(nt, {"crouch": minf(1.0, t * 1.6), "kneel": e, "fall": 0.3 * e, "fall_dir": -1.0, "glow": 1.0 - t,
			"flare": 0.5 * (1.0 - t), "hp": 0.1 + 0.85 * e, "lean": 0.05 - 0.12 * e, "jaw": [0.6, 0.9, 0.7, 0.5, 0.4, 0.4][j], "tongue": 0.6 * (1.0 - t),
			"tail": 0.4 * t, "ra": [0.5 + 0.4 * e, 0.3 + 0.2 * e, 0.9 - 0.6 * e], "la": [0.25 + 0.7 * e, 0.35 + 0.15 * e, 0.6 - 0.3 * e],
			"fd": Vector3(0.75, 0.25, 0.25).lerp(Vector3(0.9, 0.4, -0.3), e).normalized(), "fh": Vector3(0.0, 0.0, -0.75).lerp(Vector3(0.6, 0.3, -0.3), e)}))
	return {
		"idle": {"kind": "idle", "fps": 4, "loop": true, "frames": idle},
		"walk": {"kind": "move", "fps": 10, "loop": true, "frames": walk},
		"thorn_lash": {"kind": "attack", "fps": 10, "loop": false, "frames": atk},
		"thorn_wall": {"kind": "signature", "fps": 8, "loop": false, "frames": wall},
		"root_guard": {"kind": "defense", "fps": 8, "loop": false, "frames": guard},
		"death": {"kind": "death", "fps": 8, "loop": false, "frames": death},
	}


static func poses() -> Dictionary:
	return {
		"neutral": {"flare": 0.3, "tongue": 0.6, "lean": 0.05, "crouch": 0.18, "hp": 0.1, "ra": [0.5, 0.3, 0.9], "la": [0.25, 0.35, 0.6], "fd": Vector3(0.75, 0.25, 0.25)},
		"thorn_lash": {"flare": 0.9, "jaw": 0.8, "lean": 0.3, "crouch": 0.4, "ph": 0.3, "stride": 1.2, "twist": -0.25,
			"ra": [1.2, 0.3, 0.15], "la": [0.3, 0.6, 0.8], "fd": Vector3(0.85, 0.05, -0.45), "fh": Vector3(0.55, 0.05, -0.85), "lash": true},
		"venom_bite": {"flare": 1.0, "jaw": 1.0, "neck": 1.0, "hp": -0.1, "lean": 0.15, "crouch": 0.35, "ph": 0.35, "stride": 1.2,
			"ra": [-0.3, 0.6, 0.8], "la": [0.3, 0.5, 0.9], "fd": Vector3(-0.4, 0.3, 0.6), "bite": true},
		"thorn_wall": {"flare": 1.0, "jaw": 0.9, "tongue": 0.0, "lean": -0.2, "crouch": 0.2, "ph": 0.85, "stride": 0.8, "lift": 0.5, "hp": -0.25,
			"ra": [2.7, 0.3, 0.4], "la": [1.1, 0.7, 0.5], "fd": Vector3(-0.2, 0.0, 1.0), "fh": Vector3(-0.5, 0.2, -0.45), "wall": 1.0},
		"root_guard": {"flare": 0.6, "jaw": 0.3, "lean": 0.25, "crouch": 0.6, "hp": 0.15, "ra": [1.1, -0.25, 1.6], "la": [1.1, -0.3, 1.7],
			"fd": Vector3(0.2, -1.0, 0.25), "fh": Vector3(0.15, -0.2, -0.65), "roots": 1.0},
	}


static func kit() -> Dictionary:
	return {
		"flail": func(S: Array) -> void:
			flail(S, M.pose(Vector2.ZERO, 0.0), Vector3(0, -0.3, 1.1), Vector3(0, 1, 0.15), Vector3(0, 0.1, -0.55), 3.3 / 2.8),
	}
