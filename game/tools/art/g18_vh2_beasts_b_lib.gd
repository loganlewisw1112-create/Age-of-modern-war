extends RefCounted
## G18 Vhessar v2 beasts B (builder b3-beasts-b): shared code for Bashmu and Ummu. One serpent bloodline (Q12 A) at
## the approved Shedu bar (12:52 redesign: horror war-beast, darkened venom palette, jagged bone plate, scars, layered
## fangs, nothing round or cute). Serpent centreline adapted from the Lancer / machines lib, but rebuilt as flesh,
## scale and bone plate: a free path through key points (nose first), resampled to a fixed arc length, with frames
## carried along it so a body can rear straight out of the ground or roll its back outward in a coil.
## Ground fx (mounds, crater lips, flying earth) are plain earth-coloured shards (concept export skips layer < 0).
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")
const G = preload("res://tools/art/g18_vh2_gear.gd")

const EARTH := Color8(70, 56, 40)
const EARTH_D := Color8(44, 36, 27)
const EARTH_L := Color8(104, 86, 60)
const STONE := Color8(96, 84, 68)     # M4: warm brown-grey stone (v2 palette check: no Machine greys)
const STONE_D := Color8(60, 52, 42)


## Copied from the Shedu: near-black back, dark flank, sickly belly, optional black bands.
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


## n+1 points spaced L/n along a Catmull-Rom path through keys (nose first). Past the last key it runs straight on.
static func path(keys: Array, L: float, n: int) -> Array:
	var dummy: Array = []
	for _k in keys:
		dummy.append(Vector2.ONE)
	var sp: Array = K.spline(keys, dummy, 16)
	var D: Array = sp[0]
	var step := L / n
	var pts: Array = [D[0]]
	var cur: Vector3 = D[0]
	var j := 1
	var rem := step
	var last_d: Vector3 = ((D[D.size() - 1] as Vector3) - (D[D.size() - 2] as Vector3)).normalized()
	var guard := 0
	while pts.size() < n + 1 and guard < 100000:
		guard += 1
		var nxt: Vector3
		if j < D.size():
			nxt = D[j]
		else:
			nxt = cur + last_d * rem
		var seg := cur.distance_to(nxt)
		if seg >= rem and seg > 0.0:
			cur = cur.lerp(nxt, rem / seg)
			pts.append(cur)
			rem = step
		else:
			rem -= seg
			cur = nxt
			j += 1
	return pts


## Lift a belly line by the body radius so the keys can be written as belly heights (0 = lying on the ground).
static func lift(P: Array, L: float, rad: Callable) -> Array:
	var out: Array = []
	var n := P.size() - 1
	for i in P.size():
		var s := L * i / float(n)
		var r: float = rad.call(s)
		out.append((P[i] as Vector3) + Vector3(0, 0, r * 0.85 + 0.08))
	return out


## Frames [point, tangent toward the nose, side, up]. up relaxes toward the reference (world up, or radially out from
## roll_c by roll_k) and is carried along where the body runs vertical, so a rearing column keeps its back facing back.
static func frames(P: Array, roll_c := Vector3.ZERO, roll_k := 0.0) -> Array:
	var F: Array = []
	var m := P.size()
	var up_prev := Vector3(0, 0, 1)
	for i in m:
		var t: Vector3 = ((P[maxi(i - 1, 0)] as Vector3) - (P[mini(i + 1, m - 1)] as Vector3)).normalized()
		var p: Vector3 = P[i]
		var upr := Vector3(0, 0, 1)
		if roll_k > 0.0:
			var rd := Vector3(p.x - roll_c.x, p.y - roll_c.y, 0.0)
			if rd.length() > 0.05:
				upr = upr.lerp(rd.normalized(), roll_k).normalized()
		var w := 1.0 if i == 0 else 0.3
		var u := up_prev.lerp(upr, w)
		u = u - t * u.dot(t)
		if u.length() < 0.05:
			u = up_prev - t * up_prev.dot(t)
		if u.length() < 0.05:
			u = t.cross(Vector3(0, 1, 0))
		u = u.normalized()
		var side := t.cross(u).normalized()
		F.append([p, t, side, u])
		up_prev = u
	return F


static func at(F: Array, L: float, s: float) -> Array:
	var n := F.size() - 1
	return F[clampi(int(round(s / L * n)), 0, n)]


## The flesh body: scaled hide (core tube, cut where it goes underground), scars, and the bone armour:
## o.rings rings of jagged bone shards over the back (o.arc half-angle, o.np per ring), a jagged keel (o.keel height),
## pale belly scutes, bronze spikes driven in every o.spk rings. Returns the bronze-spike anchor points (local).
static func body(S: Array, T: Dictionary, F: Array, L: float, rad: Callable, o: Dictionary) -> Array:
	var n := F.size() - 1
	var wx := float(o.get("wx", 1.0))
	var s0 := float(o.get("s0", 0.0))
	var pt := M.part(S, 1)
	# hide: rings built on the carried frames (so vertical and rolled sections keep back / belly the right way round)
	# (M4: o.hide false = only the armour breaches, e.g. Bashmu tunnelling; o.cut = how deep a ring may sink and still
	# get plates, in radii; o.bristle lifts the plates off the hide; o.scutes false drops the belly scutes)
	if bool(o.get("hide", true)):
		hide(pt, T, F, L, rad, wx, s0, grim_col(float(o.get("bands", 0.0)), 0.1))
	var cut := float(o.get("cut", 0.2))
	var bri := float(o.get("bristle", 0.0))
	# scars: pale slashes across the flanks
	for k in int(o.get("scars", 6)):
		var s := lerpf(L * 0.15, L * 0.7, H.rnd(k * 13 + 5))
		var f: Array = at(F, L, s)
		var f2: Array = at(F, L, s + 0.7)
		var sd := -1.0 if k % 2 == 0 else 1.0
		var r: float = rad.call(s)
		var a0: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * sd * r * wx * 0.92 * 1.03 + (f[3] as Vector3) * r * 0.25
		var a1: Vector3 = (f2[0] as Vector3) + (f2[2] as Vector3) * sd * r * wx * 0.92 * 1.03 - (f2[3] as Vector3) * r * 0.25
		if a0.z > 0.1 and a1.z > 0.1:
			M.dline(pt, T, a0, a1, K.BELLY_P, (f[2] as Vector3) * sd)
	# armour
	var ap := M.part(S, 1, 0.02)
	var bone: Array = K.rp(K.BONE_Y)
	var bone_s: Array = K.rp(K.BONE_S)
	var belly: Array = K.rp(K.BELLY_P)
	var rings := int(o.get("rings", 22))
	var arc := float(o.get("arc", 1.25))
	var np := int(o.get("np", 5))
	var keel := float(o.get("keel", 0.45))
	var spk := int(o.get("spk", 4))
	var a_from := float(o.get("a_from", 0.06))
	var a_to := float(o.get("a_to", 0.97))
	var plate_l := float(o.get("plate_l", 1.5))
	var anchors: Array = []
	for i in rings:
		var s := L * lerpf(a_from, a_to, float(i) / (rings - 1))
		var f: Array = at(F, L, s)
		var p: Vector3 = f[0]
		var t: Vector3 = f[1]
		var sdv: Vector3 = f[2]
		var up: Vector3 = f[3]
		var r: float = rad.call(s)
		if p.z < -r * cut:
			continue
		var dr := L * (a_to - a_from) / (rings - 1)
		for j in np:
			var an := lerpf(-arc, arc, float(j) / (np - 1))
			var nrm: Vector3 = (sdv * sin(an) * wx + up * cos(an)).normalized()
			var c: Vector3 = p + sdv * sin(an) * r * wx * 0.97 + up * cos(an) * r * 0.97
			if c.z < -0.1:
				continue
			var wd := r * wx * arc * 2.0 / np * float(o.get("pw", 1.25))
			H.shard_n(ap, T, c, nrm, -t + nrm * (0.12 + bri * 0.9), H.blade(wd, dr * plate_l, float(o.get("jag", 0.4)), i * 17 + j), 0.1 + r * 0.06, bone if (i + j) % int(o.get("ycyc", 2)) == 0 else bone_s)
		if keel > 0.0:
			var kh := keel * clampf(r / 0.9, 0.35, 1.2)
			var top: Vector3 = p + up * (r + kh * 0.35)
			if top.z > 0.0:
				H.shard_n(ap, T, top, sdv, up * (0.55 + bri * 0.8) - t, H.blade(kh * 0.8, kh * 1.7, 0.9, 300 + i), 0.08, bone if i % 2 == 0 else bone_s)
		for j in (2 if bool(o.get("scutes", true)) else 0):   # belly scutes
			var an := PI + (0.32 if j == 0 else -0.32)
			var nrm: Vector3 = (sdv * sin(an) + up * cos(an)).normalized()
			var c: Vector3 = p + sdv * sin(an) * r * wx * 0.9 + up * cos(an) * r * 0.9
			if c.z > 0.05:
				H.shard_n(ap, T, c, nrm, -t, H.blade(r * 0.7, dr * 1.2, 0.0, 600 + i * 2 + j), 0.05, belly)
		if spk > 0 and i % spk == 1 and s < L * 0.75:
			var sd := 1.0 if (i / spk) % 2 == 0 else -1.0
			var b0: Vector3 = p + up * r * 0.95 + sdv * sd * r * 0.45
			var b1: Vector3 = b0 + (up * 0.9 + sdv * sd * 0.35 - t * 0.35).normalized() * 0.65
			H.spike(ap, T, b0, b1, 0.08, K.rp(K.BRONZE_L))
			anchors.append(b0.lerp(b1, 0.45))
	return anchors


## Scaled hide: a ring per frame sample (side, up), cut where the body is underground. col(t, angle) -> ramp.
static func hide(pt: Dictionary, T: Dictionary, F: Array, L: float, rad: Callable, wx: float, s0: float, col: Callable) -> void:
	var n := F.size() - 1
	var nr := 12 * K.DENS
	var prev: Array = []
	var prev_ok := false
	for i in n + 1:
		var s := L * i / float(n)
		var f: Array = F[i]
		var p: Vector3 = f[0]
		var r: float = maxf(rad.call(s), 0.03)
		var ok := s >= s0 and p.z > -r * 0.9
		var ring: Array = []
		for k in nr:
			var an := TAU * k / nr
			ring.append(p + (f[2] as Vector3) * sin(an) * r * wx + (f[3] as Vector3) * cos(an) * r)
		if ok and prev_ok:
			var pc: Vector3 = (p + (F[i - 1][0] as Vector3)) * 0.5
			for k in nr:
				var k2 := (k + 1) % nr
				M.face(pt, T, [prev[k], ring[k], ring[k2], prev[k2]], pc, col.call(s / L, TAU * (k + 0.5) / nr))
		if ok and not prev_ok:
			M.face(pt, T, ring, p - (f[1] as Vector3), col.call(s / L, 0.0))
		prev = ring
		prev_ok = ok
	if prev_ok:
		M.face(pt, T, prev, (F[n - 1][0] as Vector3), col.call(1.0, 0.0))


## Chains slung between bronze-spike anchors (local), trophy skulls and tattered team cloth hanging from them.
static func chains(S: Array, T: Dictionary, anchors: Array, skulls := true, cloth := true) -> void:
	var ap := M.part(S, 1, 0.03)
	var Tw := K.W(T)
	var brz: Array = K.rp(K.BRONZE)
	for i in anchors.size() - 1:
		var a0: Vector3 = anchors[i]
		var a1: Vector3 = anchors[i + 1]
		if a0.distance_to(a1) > 3.2:
			continue
		H.chain(ap, T, a0, a1, 0.3, 0.05, brz)
		var mid := (a0 + a1) * 0.5 + Vector3(0, 0, -0.45)
		var sd := 1.0 if i % 2 == 0 else -1.0
		if skulls and i % 2 == 0:
			var side := (a1 - a0).cross(Vector3(0, 0, 1)).normalized() * sd
			G.skull(ap, Tw, M.wm(T, mid + Vector3(0, 0, 0.25)), M.wm(T, mid + side * 0.1), 0.14, M.wdir(T, side))
		if cloth and i % 2 == 1:
			strip(S, T, mid + Vector3(0, 0, 0.2), (a1 - a0).normalized(), 0.55, 1.1, 40 + i)


## A tattered team-cloth strip hanging from `top` (local), width along `across`, ragged hem, holes.
static func strip(S: Array, T: Dictionary, top: Vector3, across: Vector3, w: float, h: float, seed: int, sway := Vector3(-0.12, 0, 0)) -> void:
	var cp := M.part(S, 1, 0.04)
	var cl: Array = K.rp(K.CLOTH)
	var ac := across.normalized() * w
	for j in 3:
		for i in 4:
			if (i + j + seed) % 6 == 4 and i > 0:
				continue
			var v0 := float(i) / 4.0
			var v1 := float(i + 1) / 4.0
			var hem := (1.0 - 0.35 * H.rnd(seed * 7 + j)) if i == 3 else 1.0
			var x0 := float(j) / 3.0 - 0.5
			var x1 := float(j + 1) / 3.0 - 0.5
			var q := [top + ac * x0 + Vector3(0, 0, -h * v0) + sway * v0, top + ac * x1 + Vector3(0, 0, -h * v0) + sway * v0,
				top + ac * x1 + Vector3(0, 0, -h * v1 * hem) + sway * v1, top + ac * x0 + Vector3(0, 0, -h * v1 * hem) + sway * v1]
			var cc: Vector3 = ((q[0] as Vector3) + (q[2] as Vector3)) * 0.5
			var nn: Vector3 = ((q[1] as Vector3) - (q[0] as Vector3)).cross((q[3] as Vector3) - (q[0] as Vector3)).normalized()
			M.face(cp, T, q, cc - nn, cl, {"team": true, "edge": false})
			M.face(cp, T, q, cc + nn, cl, {"team": true, "edge": false})


## Torn-up earth: rings of broken earth slabs. crater: slabs stand on edge tilted outward round a hole (burst-out lip);
## otherwise they lie on a heaped mound (burrow). Scattered clods round it.
static func mound(S: Array, T: Dictionary, c: Vector3, R: float, h: float, seed: int, crater := false, n := 13) -> void:
	var gp := M.part(S, 1, -0.01)
	var cols: Array = [K.rp(EARTH), K.rp(EARTH_D), K.rp(EARTH_L)]
	var zr := [1.0, 0.65, 0.25]
	var rs := [0.55, 0.85, 1.15]
	if not crater:   # heaped core of broken dirt
		K.tube(gp, T, [c + Vector3(0, 0, -0.1), c + Vector3(0, 0, h * 0.55), c + Vector3(0, 0, h)],
			[Vector2(R * 0.75, R * 0.75), Vector2(R * 0.5, R * 0.5), Vector2(R * 0.12, R * 0.12)], Vector3(1, 0, 0), func(_t, _a): return cols[1], 7, 1, {"caps": false})
	for ring in 3:
		var rr: float = R * float(rs[ring])
		for k in n + ring * 3:
			var id := seed * 101 + ring * 37 + k
			var an := TAU * (k + 0.5 * ring + 0.4 * H.rnd(id)) / (n + ring * 3)
			var rd := Vector3(cos(an), sin(an), 0)
			var sz := (0.45 + 0.4 * H.rnd(id + 1)) * R * (0.55 if ring == 2 else 0.8)
			var p: Vector3
			var nrm: Vector3
			var v: Vector3
			if crater:
				p = c + rd * rr + Vector3(0, 0, h * float(zr[ring]) * 0.45)
				nrm = (rd + Vector3(0, 0, 0.35 + 0.3 * H.rnd(id + 2))).normalized()
				v = (Vector3(0, 0, 1) - rd * 0.3 + Vector3(0, 0.0, 0)).normalized()
			else:
				p = c + rd * rr * 0.9 + Vector3(0, 0, h * float(zr[ring]) * 0.6)
				nrm = (rd * 0.7 + Vector3(0, 0, 1)).normalized()
				v = (-rd + Vector3(0, 0, 0.4)).normalized()
			v = v.rotated(nrm, (H.rnd(id + 3) - 0.5) * 0.8)
			H.shard_n(gp, T, p, nrm, v, H.blade(sz * 0.8, sz, 0.7, id), 0.08 + 0.06 * H.rnd(id + 4), cols[(k + ring) % 3])
	for k in 14:   # clods
		var id := seed * 53 + k
		var an := TAU * H.rnd(id)
		var d := R * (1.2 + 1.1 * H.rnd(id + 1))
		var p := c + Vector3(cos(an) * d, sin(an) * d, 0.04)
		var sz := 0.12 + 0.2 * H.rnd(id + 2)
		H.shard_n(gp, T, p, Vector3(0.2 * H.rnd(id + 3), 0.2, 1), Vector3(cos(an + 1.0), sin(an + 1.0), 0), H.blade(sz, sz * 1.3, 0.5, id), 0.07, cols[k % 3])


## Flying earth: n broken shards thrown from c along dir (spread 0..1), up to `reach` metres, with streak lines.
static func spray(S: Array, T: Dictionary, c: Vector3, dir: Vector3, spread: float, n: int, reach: float, seed: int, stone := 0.15, big := 1.0) -> void:
	if not K.FX:
		return   # effect geometry: FX pass only (M4)
	var gp := M.part(S, 1, 0.05)
	var cols: Array = [K.rp(EARTH), K.rp(EARTH_D), K.rp(EARTH_L), K.rp(STONE)]
	var dn := dir.normalized()
	for i in n:
		var id := seed * 211 + i * 7
		var rv := Vector3(H.rnd(id) - 0.5, H.rnd(id + 1) - 0.5, H.rnd(id + 2) - 0.5) * 2.0
		var d := (dn + rv * spread).normalized()
		var dist := reach * (0.25 + 0.75 * H.rnd(id + 3))
		var p := c + d * dist
		var sz := (0.14 + 0.36 * H.rnd(id + 4)) * (1.2 - 0.5 * dist / reach) * big
		var nrm := Vector3(H.rnd(id + 5) - 0.5, H.rnd(id + 6) - 0.5, H.rnd(id + 7) - 0.3).normalized()
		var ci := 3 if H.rnd(id + 8) < stone else i % 3
		H.shard_n(gp, T, p, nrm, d, H.blade(sz * 0.7, sz, 0.8, id), 0.06 + sz * 0.12, cols[ci])
		if i % 3 == 0:
			M.dline(gp, T, p - d * minf(dist * 0.5, 1.0), p - d * sz * 0.6, EARTH_L)


## Venom spray / droplets: acid glass slivers thrown along dir.
static func venom(S: Array, T: Dictionary, c: Vector3, dir: Vector3, n: int, reach: float, seed: int) -> void:
	if not K.FX:
		return   # effect geometry: FX pass only (M4)
	var vp := M.part(S, 1, 0.08)
	var dn := dir.normalized()
	for i in n:
		var id := seed * 97 + i * 5
		var rv := Vector3(H.rnd(id) - 0.5, H.rnd(id + 1) - 0.5, H.rnd(id + 2) - 0.5) * 0.7
		var d := (dn + rv).normalized()
		var p := c + d * reach * (0.15 + 0.85 * H.rnd(id + 3))
		var ln := 0.12 + 0.25 * H.rnd(id + 4)
		K.tube(vp, T, [p - d * ln, p, p + d * ln * 0.4], [Vector2(0.015, 0.015), Vector2(0.05, 0.05), Vector2(0.01, 0.01)], Vector3(0, 0, 1) if absf(d.z) < 0.9 else Vector3(1, 0, 0),
			func(_t, _a): return K.rp(K.ACID), 5, 1, {"glass": true, "caps": false})


## Four-section split jaw on the head frame Th (x forward), copied from the approved Shedu. jaw 0..1 opens all four
## sections; flare 0..1 spreads the crest of bone spines with torn membrane behind the skull (spreads sideways and
## back, never a pair of horns). Returns {"tips": jaw tips (world)}.
static func split_head(pt: Dictionary, Th: Dictionary, s: float, jaw: float, flare: float, Tw: Dictionary, nsp := 9, glow := 1.0) -> Dictionary:
	var sk: Array = K.rp(K.SKIN_K)
	var skd: Array = K.rp(K.SKIN_D2)
	var bone: Array = K.rp(K.BONE_Y)
	var fang: Array = K.rp(K.FANG)
	var raw: Array = K.rp(K.RAW)
	K.tube(pt, Th, [Vector3(-0.6, 0, 0.05) * s, Vector3(-0.35, 0, 0.12) * s, Vector3(-0.12, 0, 0.1) * s, Vector3(-0.02, 0, 0.06) * s],
		[Vector2(0.42, 0.3) * s, Vector2(0.5, 0.32) * s, Vector2(0.44, 0.26) * s, Vector2(0.3, 0.18) * s], Vector3(0, 0, 1), grim_col(0.0), 8, 2)
	K.tube(pt, Th, [Vector3(-0.5, 0, -0.02) * s, Vector3(-0.2, 0, -0.02) * s, Vector3(-0.05, 0, -0.02) * s],
		[Vector2(0.22, 0.2) * s, Vector2(0.2, 0.18) * s, Vector2(0.17, 0.15) * s], Vector3(0, 0, 1), func(t, _a): return raw if fposmod(t * 6.0, 1.0) > 0.2 else K.rp(K.RAW.darkened(0.5)), 8, 2)
	if jaw > 0.3:
		var t0 := Vector3(0.2, 0, -0.04) * s
		var t1 := t0 + Vector3(0.75 * jaw, 0, -0.12) * s
		K.tube(pt, Th, [t0, t0.lerp(t1, 0.5) + Vector3(0, 0, 0.06) * s, t1], [Vector2(0.05, 0.03) * s, Vector2(0.045, 0.028) * s, Vector2(0.035, 0.02) * s], Vector3(0, 0, 1), func(_t, _a): return K.rp(K.TONGUE), 6, 1)
		for sd2: float in [-1.0, 1.0]:
			H.spike(pt, Th, t1, t1 + Vector3(0.25, sd2 * 0.12, 0.03) * s, 0.03 * s, K.rp(K.TONGUE))
	for sd: float in [-1.0, 1.0]:
		for i in 3:
			var c := Vector3(0.05 - 0.22 * i, sd * (0.32 + 0.04 * i), 0.3 + 0.03 * i) * s
			H.shard_n(pt, Th, c, Vector3(0, sd * 0.6, 1), Vector3(-1, 0, 0.25), H.blade(0.18 * s, 0.42 * s, 0.6, 31 + i + int(sd) * 7), 0.05 * s, bone)
		for e in 2:
			var e0 := Vector3(0.1 - 0.2 * e, sd * (0.4 - 0.03 * e), 0.17 - 0.03 * e) * s
			M.dpoly(pt, Th, [e0 + Vector3(0.07, 0, -0.01) * s, e0 + Vector3(0, sd * 0.005, 0.03) * s, e0 + Vector3(-0.07, 0, 0.0) * s, e0 + Vector3(0, -sd * 0.005, -0.03) * s],
				K.BAND.lerp(K.ACID, clampf(glow, 0.0, 1.0)), Vector3(0.3, sd, 0.3))   # M4: glow fades in death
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
			if up > 0.0:
				H.shard_n(pt, Tj, Vector3(len * 0.5, sd * 0.1 * s, 0.13 * s), Vector3(0, sd * 0.4, 1), Vector3(1, 0, 0), H.blade(0.2 * s, len * 0.7, 0.5, 51 + int(sd)), 0.04 * s, bone)
			for i in 6:
				var f := len * (0.25 + 0.11 * i)
				var base := Vector3(f, -sd * 0.08 * s, -up * 0.07 * s)
				H.spike(pt, Tj, base, base + Vector3(0.02 * s, -sd * 0.04 * s, -up * (0.12 + 0.02 * (i % 2)) * s), 0.025 * s, fang)
			var tb := Vector3(len * 0.95, -sd * 0.04 * s, -up * 0.04 * s)
			var tt := tb + Vector3(0.12 * s, -sd * 0.06 * s, -up * 0.38 * s)
			H.spike(pt, Tj, tb, tt, 0.05 * s, fang)
			tips.append(M.wm(Tj, tt))
	if jaw > 0.35:
		for i in 4:
			var a: Vector3 = tips[i]
			var b: Vector3 = tips[(i + 1) % 4]
			for k in 4:
				var t0 := k / 4.0
				var t1 := (k + 1) / 4.0
				var sag := Vector3(0, 0, -0.15 * s)
				M.dline(pt, Tw, a.lerp(b, t0) + sag * sin(PI * t0), a.lerp(b, t1) + sag * sin(PI * t1), K.ACID)
	var r0 := Vector3(-0.55, 0, 0.1) * s
	var spines: Array = []
	for i in nsp:
		var u := float(i) / (nsp - 1) * 2.0 - 1.0
		var spread := lerpf(0.55, 1.6, flare) * u
		var ln := lerpf(1.6, 1.2, absf(u)) * s * lerpf(0.8, 1.0, flare)
		var dirn := Vector3(-lerpf(0.9, 0.4, flare), sin(spread), cos(spread) * lerpf(0.45, 0.9, flare)).normalized()
		var tip := r0 + dirn * ln
		spines.append(M.wm(Th, tip))
		H.spike(pt, Th, r0 + dirn * 0.15 * s, tip, 0.07 * s, bone)
	torn_membrane2(pt, Tw, M.wm(Th, r0), spines, K.rp(K.SKIN_D2), 7, 0.35, 0.9)
	for i in 5:
		var y := (-0.3 + 0.15 * i) * s
		var b0 := Vector3(-0.35 * s, y, -0.22 * s)
		H.spike(pt, Th, b0, b0 + Vector3(0.2 * s, y * 0.3, -(0.55 - absf(y) * 0.8) * s), 0.05 * s, bone)
	return {"tips": tips}


static func torn_membrane2(pt: Dictionary, T: Dictionary, r0: Vector3, tips: Array, ramp: Array, seed: int, tear := 0.35, reach := 0.92) -> void:
	H.torn_membrane(pt, T, r0, tips, ramp, seed, tear, reach)


## A frill sail along a row of spines: bases b[i], tips t[i] (local), torn membrane between neighbours.
static func sail(S: Array, T: Dictionary, bases: Array, tips: Array, seed: int, tear := 0.3) -> void:
	var sp := M.part(S, 1, 0.01)
	var mem: Array = K.rp(K.SKIN_D2)
	for i in bases.size() - 1:
		var b0: Vector3 = bases[i]
		var b1: Vector3 = bases[i + 1]
		var t0: Vector3 = tips[i]
		var t1: Vector3 = tips[i + 1]
		for r in 4:
			var v0 := r / 4.0 * 0.92
			var v1 := (r + 1) / 4.0 * 0.92
			var sc := 0.25 if r == 3 else 0.0
			var q0 := b0.lerp(t0, v0)
			var q1 := b1.lerp(t1, v0)
			var q2 := b1.lerp(t1, v1)
			var q3 := b0.lerp(t0, v1)
			var m := ((q2 + q3) * 0.5).lerp((b0 + b1) * 0.5, sc)
			for cell: Array in [[q0, q1, m], [q0, m, q3], [q1, q2, m]]:
				var id := seed * 991 + i * 37 + r * 7 + cell.size()
				if r >= 2 and H.rnd(id + int((cell[2] as Vector3).x * 100.0)) < tear:
					continue
				var cc: Vector3 = ((cell[0] as Vector3) + (cell[1] as Vector3) + (cell[2] as Vector3)) / 3.0
				var nrm: Vector3 = ((cell[1] as Vector3) - (cell[0] as Vector3)).cross((cell[2] as Vector3) - (cell[0] as Vector3)).normalized()
				M.face(sp, T, cell, cc - nrm, mem, {"edge": false})
				M.face(sp, T, cell, cc + nrm, mem, {"edge": false})


## Team war-banner (Shedu bloodline fitting): bone pole from `base` (local) along `up_d`, crossbar, tattered team cloth.
static func banner(S: Array, T: Dictionary, base: Vector3, up_d: Vector3, ln: float, wind: float) -> void:
	var ap := M.part(S, 1, 0.03)
	var bt := base + up_d.normalized() * ln
	K.tube(ap, T, [base, bt], [Vector2(0.07, 0.07), Vector2(0.06, 0.06)], Vector3(1, 0, 0), func(_t, _a): return K.rp(K.BONE_S), 6, 1)
	H.spike(ap, T, bt, bt + up_d.normalized() * 0.6, 0.08, K.rp(K.BRONZE_L))
	var c0 := bt - up_d.normalized() * 0.3 + Vector3(0, 0.7, 0)
	var c1 := bt - up_d.normalized() * 0.3 - Vector3(0, 0.7, 0)
	K.tube(ap, T, [c0, c1], [Vector2(0.045, 0.045), Vector2(0.045, 0.045)], Vector3(0, 0, 1), func(_t, _a): return K.rp(K.BONE_S), 5, 1)
	var cl: Array = K.rp(K.CLOTH)
	var bw := Vector3(-1, 0, 0) * (0.3 + 0.3 * wind)
	for j in 6:
		var v0 := float(j) / 6.0
		var v1 := float(j + 1) / 6.0
		for i in 4:
			var u0 := float(i) / 4.0
			var u1 := float(i + 1) / 4.0
			var hem := 1.0 - 0.35 * H.rnd(j * 7 + 3) if i == 3 else 1.0
			if (j + i) % 7 == 5:
				continue
			var q := [c0.lerp(c1, v0) + Vector3(0, 0, -1.5 * u0) + bw * u0, c0.lerp(c1, v1) + Vector3(0, 0, -1.5 * u0) + bw * u0,
				c0.lerp(c1, v1) + Vector3(0, 0, -1.5 * u1 * hem) + bw * u1, c0.lerp(c1, v0) + Vector3(0, 0, -1.5 * u1 * hem) + bw * u1]
			var cc: Vector3 = ((q[0] as Vector3) + (q[2] as Vector3)) * 0.5
			var nn: Vector3 = ((q[1] as Vector3) - (q[0] as Vector3)).cross((q[3] as Vector3) - (q[0] as Vector3)).normalized()
			M.face(ap, T, q, cc - nn, cl, {"team": true, "edge": false})
			M.face(ap, T, q, cc + nn, cl, {"team": true, "edge": false})


## Newborn hide: the bloodline's dark flank on the back, deep green sides, sickly belly (wet, lighter than the mother).
static func newborn_col() -> Callable:
	var d: Array = K.rp(K.SKIN_D2)
	var g: Array = K.rp(K.GREEN_D)
	var b: Array = K.rp(K.BELLY_P)
	return func(_t: float, a: float) -> Array:
		var ca := cos(a)
		if ca < -0.5:
			return b
		if ca < 0.3:
			return g
		return d


## Ugallu hatchling: a small simplified frilled raptor (same bloodline), wet with acid slime. pos/yaw local to T,
## k scale (1.0 ~ 1.8 m to the frill top), ph run phase, lean forward, pitch (nose down when emerging).
static func hatchling(S: Array, T: Dictionary, pos: Vector3, yaw: float, k: float, ph: float, jaw := 0.6, pitch := 0.0) -> void:
	var Tk := M.sub(T, pos, yaw, pitch)
	var pt := M.part(S, 1, 0.02)
	var bone: Array = K.rp(K.BONE_Y)
	var fang: Array = K.rp(K.FANG)
	var sk := newborn_col()
	# body: tail - hips - chest - neck - head, leaning forward
	K.tube(pt, Tk, [Vector3(-1.5, 0, 0.55) * k, Vector3(-0.7, 0, 0.8) * k, Vector3(0, 0, 0.95) * k, Vector3(0.5, 0, 1.15) * k, Vector3(0.8, 0, 1.45) * k, Vector3(1.0, 0, 1.6) * k],
		[Vector2(0.03, 0.03) * k, Vector2(0.13, 0.13) * k, Vector2(0.22, 0.24) * k, Vector2(0.24, 0.26) * k, Vector2(0.12, 0.12) * k, Vector2(0.11, 0.1) * k], Vector3(0, 0, 1), sk, 8, 2)
	for i in 5:   # back spines
		var b := Vector3(-0.9 + 0.35 * i, 0, 0.92 + 0.06 * i) * k + Vector3(0, 0, 0.14 * k)
		H.spike(pt, Tk, b, b + Vector3(-0.15, 0, 0.18) * k, 0.04 * k, bone)
	# head: wedge skull, split jaws, fangs, acid eyes
	var hb := Vector3(1.0, 0, 1.62) * k
	K.tube(pt, Tk, [hb, hb + Vector3(0.3, 0, 0.02) * k, hb + Vector3(0.48, 0, -0.03) * k], [Vector2(0.12, 0.1) * k, Vector2(0.09, 0.07) * k, Vector2(0.04, 0.03) * k], Vector3(0, 0, 1), sk, 7, 1)
	var jd := Vector3(cos(0.7 * jaw), 0, -sin(0.7 * jaw))
	K.tube(pt, Tk, [hb + Vector3(0, 0, -0.06) * k, hb + Vector3(0, 0, -0.06) * k + jd * 0.42 * k], [Vector2(0.08, 0.04) * k, Vector2(0.03, 0.02) * k], Vector3(0, 0, 1),
		func(_t, a2): return K.rp(K.RAW) if cos(a2) > 0.0 else K.rp(K.BELLY_P), 6, 1)
	for sd: float in [-1.0, 1.0]:
		for i in 3:
			var f0 := hb + Vector3(0.12 + 0.11 * i, sd * 0.05, -0.05) * k
			H.spike(pt, Tk, f0, f0 + Vector3(0.01, 0, -0.09) * k, 0.018 * k, fang)
			var f1 := hb + Vector3(0, 0, -0.06) * k + jd * (0.12 + 0.1 * i) * k + Vector3(0, sd * 0.04, 0) * k
			H.spike(pt, Tk, f1, f1 + Vector3(0, 0, 0.08) * k, 0.016 * k, fang)
		var e0 := hb + Vector3(0.12, sd * 0.1, 0.05) * k
		M.dpoly(pt, Tk, [e0 + Vector3(0.05, 0, 0) * k, e0 + Vector3(0, 0, 0.02) * k, e0 + Vector3(-0.05, 0, 0) * k, e0 + Vector3(0, 0, -0.02) * k], K.ACID, Vector3(0, sd, 0.2))
	# frill ruff: bone spines fanned round the neck with torn membrane (no horns: spread sideways and back)
	var r0 := Vector3(0.85, 0, 1.5) * k
	var tips: Array = []
	for i in 7:
		var u := float(i) / 6.0 * 2.0 - 1.0
		var d := Vector3(-0.55, sin(u * 1.45), cos(u * 1.45) * 0.75).normalized()
		var tip := r0 + d * (0.55 - 0.12 * absf(u)) * k
		H.spike(pt, Tk, r0 + d * 0.06 * k, tip, 0.035 * k, bone)
		tips.append(tip)
	H.torn_membrane(pt, Tk, r0, tips, K.rp(K.SKIN_D2), 5, 0.3, 0.9)
	# legs: digitigrade, three talons
	for sd: float in [-1.0, 1.0]:
		var g := Vector2.ZERO
		if ph >= 0.0:
			g = K.gait(ph + (0.0 if sd > 0.0 else 0.5), 0.6, 0.25)
		var hip := Vector3(0, sd * 0.17, 0.9) * k
		var foot := Vector3(0.1 + g.x, sd * 0.24, g.y) * k
		var ank := foot + Vector3(-0.2, 0, 0.26) * k
		var knee := K.ik(hip, ank, 0.45 * k, 0.42 * k, Vector3(1, 0, 0.1))
		K.tube(pt, Tk, [hip, knee], [Vector2(0.13, 0.15) * k, Vector2(0.07, 0.07) * k], Vector3(1, 0, 0), sk, 7, 1)
		K.tube(pt, Tk, [knee, ank, foot + Vector3(0, 0, 0.03) * k], [Vector2(0.06, 0.06) * k, Vector2(0.045, 0.045) * k, Vector2(0.05, 0.03) * k], Vector3(1, 0, 0), sk, 6, 1)
		for c in 3:
			var cb := foot + Vector3(0.05, (c - 1) * 0.06, 0.02) * k
			H.spike(pt, Tk, cb, cb + Vector3(0.2, (c - 1) * 0.04, -0.05) * k, 0.025 * k, fang)
		# small clawed arms
		var sh := Vector3(0.5, sd * 0.2, 1.1) * k
		var hd := sh + Vector3(0.3, sd * 0.05, -0.2) * k
		K.tube(pt, Tk, [sh, hd], [Vector2(0.06, 0.06) * k, Vector2(0.035, 0.035) * k], Vector3(0, 0, 1), sk, 6, 1)
		for c in 2:
			H.spike(pt, Tk, hd, hd + Vector3(0.12, sd * 0.02 * c, -0.1) * k, 0.02 * k, fang)
	# birth slime
	for i in 4:
		var a := Vector3(-0.3 + 0.35 * i, 0.22 * (1 if i % 2 else -1), 1.15 - 0.05 * i) * k
		M.dline(pt, Tk, a, a + Vector3(0.02, 0, -0.35) * k, K.ACID_D)
