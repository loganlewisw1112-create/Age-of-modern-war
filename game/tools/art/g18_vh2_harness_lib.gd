extends RefCounted
## G18 Vhessar v2 harness lib (builder b6-harness, M3): war-harness for the Ritual-soldier Spinecaster and harness
## SCRAPS for the Thrall caste (Thrall, Levy, Saboteur). Owner answers: Q4 "a, b, c dependant on unit type" (ORCH
## mapping: Ritual soldiers + Thralls wear war-harness with bronze/bone plate and trophy skulls, Thralls in scraps),
## Q10 "a - NO horns" (Ritual soldiers: wide war-hood with the eye-mark; Thralls: NO hood, a ragged frill),
## Q2 A (Thralls 2.3 m), Q11 A + C (every unit bites; venom launchers).
## Everything here takes the frames K.predator() returns; nothing in the shared kit is edited. Armour, bone, stone and
## blades are faceted (H.shard_n, H.spike, jittered rock polyhedra), never smooth tubes (anti-toy rule).
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const G = preload("res://tools/art/g18_vh2_gear.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")

const STONE := Color8(112, 102, 84)     # warm field stone (Thrall mattock head, built blocks)
const STONE_D := Color8(74, 66, 54)
const SCAR := Color8(150, 64, 54)       # fresh scar (raw)
const SCAR_H := Color8(160, 150, 104)   # healed scar (pale)
const UPZ := Vector3(0, 0, 1)


static func _up(d: Vector3) -> Vector3:
	return UPZ if absf(d.normalized().z) < 0.9 else Vector3(1, 0, 0)


# ------------------------------------------------------------------ primitives
## Faceted spike with an opt (glass for acid spines). 4 sides, DENS-independent so it stays sharp.
static func gspike(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, r: float, col: Color, glass := true) -> void:
	var saved := K.DENS
	K.DENS = 1
	var ramp: Array = K.rp(col)
	K.tube(pt, T, [a, a.lerp(b, 0.4), b], [Vector2(r, r), Vector2(r * 0.7, r * 0.7), Vector2(r * 0.03, r * 0.03)], _up(b - a),
		func(_t, _a): return ramp, 4, 1, {"caps": false, "glass": glass})
	K.DENS = saved


## Ellipsoid with opt (glass glow pods, charges).
static func gblob(pt: Dictionary, T: Dictionary, c: Vector3, ax: Vector3, col: Color, glass := true, n := 8) -> void:
	var Tb := M.sub(T, c, 0.0)
	var nodes: Array = []
	var radii: Array = []
	for i in 7:
		var u := -1.0 + 2.0 * i / 6.0
		var s := sqrt(maxf(0.0, 1.0 - u * u))
		nodes.append(Vector3(u * ax.x, 0, 0))
		radii.append(Vector2(maxf(0.002, s * ax.y), maxf(0.002, s * ax.z)))
	var ramp: Array = K.rp(col)
	K.tube(pt, Tb, nodes, radii, UPZ, func(_t, _a): return ramp, n, 1, {"caps": false, "glass": glass})


## Jittered faceted polyhedron (stone block / rubble): centre c, half-size s, yaw, seed. 12 triangles, sharp.
static func rock(pt: Dictionary, T: Dictionary, c: Vector3, s: Vector3, seed: int, col: Color, yaw := 0.0) -> void:
	var P: Array = []
	for i in 8:
		var v := Vector3(1.0 if (i & 1) != 0 else -1.0, 1.0 if (i & 2) != 0 else -1.0, 1.0 if (i & 4) != 0 else -1.0)
		var q := Vector3(v.x * s.x * (0.62 + 0.5 * H.rnd(seed * 31 + i)), v.y * s.y * (0.62 + 0.5 * H.rnd(seed * 37 + i + 3)), v.z * s.z * (0.62 + 0.5 * H.rnd(seed * 41 + i + 7)))
		P.append(c + Vector3(q.x * cos(yaw) - q.y * sin(yaw), q.x * sin(yaw) + q.y * cos(yaw), q.z))
	var ramp: Array = K.rp(col)
	var dk: Array = K.rp(col.darkened(0.18))
	var quads := [[0, 2, 6, 4], [1, 3, 7, 5], [0, 1, 5, 4], [2, 3, 7, 6], [0, 1, 3, 2], [4, 5, 7, 6]]
	for qi in quads.size():
		var q: Array = quads[qi]
		M.face(pt, T, [P[q[0]], P[q[1]], P[q[2]]], c, ramp if qi % 2 == 0 else dk)
		M.face(pt, T, [P[q[0]], P[q[2]], P[q[3]]], c, dk if qi % 2 == 0 else ramp)


## A double-sided cloth sheet hanging in world space from a top edge (t0 -> t1), length L, outward dir out.
## Ragged hem, optional team colour; tear 0..1 removes hem cells.
static func cloth(pt: Dictionary, Tw: Dictionary, t0: Vector3, t1: Vector3, out: Vector3, L: float, col: Color, team: bool, seed: int,
		rows := 4, cols := 4, tear := 0.3, flare := 0.12) -> void:
	var ramp: Array = K.rp(col)
	out = Vector3(out.x, out.y, 0.0).normalized()
	for i in rows:
		for j in cols:
			if i == rows - 1 and H.rnd(seed * 7 + j) < tear:
				continue
			var q: Array = []
			for uv: Vector2 in [Vector2(float(i) / rows, float(j) / cols), Vector2(float(i) / rows, float(j + 1) / cols),
					Vector2(float(i + 1) / rows, float(j + 1) / cols), Vector2(float(i + 1) / rows, float(j) / cols)]:
				var tp := t0.lerp(t1, uv.y)
				var hem := 1.0 - 0.25 * absf(sin(uv.y * 11.0 + float(seed))) if uv.x >= 0.999 else 1.0
				q.append(tp + out * (flare * L * uv.x) + Vector3(0, 0, -L * uv.x * hem))
			var c: Vector3 = (q[0] + q[2]) * 0.5
			M.face(pt, Tw, q, c - out, ramp, {"team": team, "edge": false})
			M.face(pt, Tw, q, c + out, ramp, {"team": team, "edge": false})


# ------------------------------------------------------------------ FX (venom light; copied pattern, own code)
static func ground_ring(S: Array, T: Dictionary, c: Vector3, R: float, w: float, col: Color, gaps := 0.0, ticks := 0, seed := 6100) -> void:
	if not K.FX:   # effect-only geometry (SPRITE_BRIEF: skipped in the body pass)
		return
	var gp := M.part(S, 1, 0.04)
	var nseg := 5 if gaps > 0.0 else 1
	for sgi in nseg:
		var a0 := TAU * sgi / nseg + 0.3
		var a1 := a0 + TAU / nseg * (1.0 - gaps)
		var ring: Array = []
		var rr: Array = []
		var m := 24 if gaps <= 0.0 else 8
		for j in m + 1:
			var an := lerpf(a0, a1, float(j) / m)
			ring.append(c + Vector3(cos(an) * R, sin(an) * R, 0.04))
			rr.append(Vector2(w, w * 0.4))
		K.tube(gp, T, ring, rr, UPZ, func(_t, _a): return K.rp(col), 5, 1, {"glass": true})
	for j in ticks:
		var an := TAU * (j + 0.5) / ticks
		var rd := Vector3(cos(an), sin(an), 0)
		H.shard_n(gp, T, c + rd * (R + 0.12) + Vector3(0, 0, 0.05), UPZ, rd, H.blade(0.14, 0.4, 0.8, seed + j), 0.01, K.rp(K.ACID), {"glass": true})


## Star of jagged glowing shards (impact / muzzle flash).
static func burst(S: Array, T: Dictionary, p: Vector3, r: float, seed: int, up_only := false) -> void:
	if not K.FX:   # effect-only geometry (SPRITE_BRIEF: skipped in the body pass)
		return
	var bp := M.part(S, 1, 0.1)
	for i in 9:
		var a := TAU * i / 9.0 + H.rnd(seed + i)
		var e := (H.rnd(seed + 20 + i) - (0.0 if up_only else 0.3)) * 1.4
		var dr := Vector3(cos(a) * cos(e), sin(a) * cos(e), sin(e)).normalized()
		var sd := dr.cross(_up(dr)).normalized()
		H.shard_n(bp, T, p + dr * r * 0.5, sd, dr, H.blade(r * 0.18, r * (0.7 + 0.5 * H.rnd(seed + 40 + i)), 0.8, seed + 60 + i), 0.02,
			K.rp(K.ACID if i % 2 else K.CRYSTAL), {"glass": true})


## Arc of venom light (shriek rings, swing trails): centre c, plane e1/e2, radius R, angles a0..a1.
static func arc(S: Array, T: Dictionary, c: Vector3, e1: Vector3, e2: Vector3, R: float, a0: float, a1: float, w: float, col: Color) -> void:
	if not K.FX:   # effect-only geometry (SPRITE_BRIEF: skipped in the body pass)
		return
	var gp := M.part(S, 1, 0.06)
	var ring: Array = []
	var rr: Array = []
	for j in 17:
		var an := lerpf(a0, a1, j / 16.0)
		ring.append(c + e1 * cos(an) * R + e2 * sin(an) * R)
		rr.append(Vector2(w, w) * (0.4 + 0.6 * sin(PI * j / 16.0)))
	K.tube(gp, T, ring, rr, e1.cross(e2), func(_t, _a): return K.rp(col), 5, 1, {"glass": true})


## Floating venom-light motes.
static func motes(S: Array, T: Dictionary, c: Vector3, R: float, hgt: float, n: int, seed: int) -> void:
	if not K.FX:   # effect-only geometry (SPRITE_BRIEF: skipped in the body pass)
		return
	var gp := M.part(S, 1, 0.08)
	for i in n:
		var a := TAU * H.rnd(seed + i)
		var rr := R * sqrt(H.rnd(seed + 40 + i))
		var z := hgt * H.rnd(seed + 80 + i)
		var s := 0.025 + 0.03 * H.rnd(seed + 120 + i)
		gblob(gp, T, c + Vector3(cos(a) * rr, sin(a) * rr, z), Vector3(s, s, s), K.ACID if i % 3 else K.CRYSTAL, true, 6)


## An acid spine in flight (glass) with streak lines behind it.
static func spine_shot(S: Array, Tw: Dictionary, p: Vector3, d: Vector3, L: float, trail: float, k: float) -> void:
	if not K.FX:   # effect-only geometry (SPRITE_BRIEF: skipped in the body pass)
		return
	var sp := M.part(S, 1, 0.1)
	d = d.normalized()
	gspike(sp, Tw, p - d * L, p, 0.045 * k, K.ACID)
	gspike(sp, Tw, p - d * L * 1.02, p - d * L * 0.5, 0.036 * k, K.CRYSTAL)   # glowing core at the base
	var sd := d.cross(_up(d)).normalized()
	var upv := sd.cross(d).normalized()
	# venom trail: a tapering glass streak and two side streak lines
	var t0 := p - d * L
	var t1 := t0 - d * trail
	K.tube(sp, Tw, [t0, t0.lerp(t1, 0.5), t1], [Vector2(0.022, 0.022) * k, Vector2(0.012, 0.012) * k, Vector2(0.002, 0.002) * k], upv,
		func(_t, _a): return K.rp(K.ACID_D), 5, 1, {"caps": false, "glass": true})
	for i in 2:
		var o := sd * (float(i) * 2.0 - 1.0) * 0.05 * k
		M.dline(sp, Tw, t0 + o, t0 - d * trail * 0.7 + o, K.ACID)


# ------------------------------------------------------------------ the ragged frill (Thrall caste, Q10: no hood)
## A short ring of uneven bone spines with torn membrane around the BACK of the head (head frame Th, kh = head
## scale). Spines are swept back and the top ones are the shortest and asymmetric, so nothing reads as horns.
## bristle 0..1 raises and spreads them (shriek). Returns the spine tips (local to Th).
## flat (M5 fix f1, Saboteur only, default off so every other unit is unchanged): under the rag cowl no spine may point
## UP (Q10 "NO horns"): every spine lies sideways-back and slightly down in the head frame; the top ones stay short,
## buried under the cowl, so only lateral tips poke out through the tears.
static func frill(S: Array, Th: Dictionary, kh: float, bristle: float, seed: int, n := 11, mem := true, flat := false) -> Array:
	var pt := M.part(S, 1, -0.03)
	var c := Vector3(-0.13, 0, 0.0) * kh
	var tips: Array = []
	for i in n:
		var ang := lerpf(-2.15, 2.15, float(i) / (n - 1)) + (H.rnd(seed + i) - 0.5) * 0.18   # 0 = up, +-PI/2 = sides
		var rad := Vector3(0, sin(ang), cos(ang))
		var base := c + Vector3(-0.02 * kh, sin(ang) * 0.15 * kh, cos(ang) * 0.07 * kh)
		var side_k := absf(sin(ang))   # 0 on top, 1 at the sides
		var ln := (0.2 + 0.16 * H.rnd(seed + 30 + i)) * kh * lerpf(0.3, 1.0, side_k * side_k * side_k) * (0.85 + 0.35 * bristle)
		if i % 3 == 1:
			ln *= 0.62   # broken / short spines: uneven ring
		var back := lerpf(0.42, 0.12, bristle) * lerpf(3.2, 1.0, side_k)   # top spines sweep hard back
		var d := (rad * (1.0 + 0.4 * bristle) + Vector3(-back, 0, 0)).normalized()
		if flat:   # M5 (f1): sideways-back and a little down, never up; top spines short, under the cowl
			var sy := signf(sin(ang)) if absf(sin(ang)) > 0.02 else (1.0 if i % 2 == 0 else -1.0)
			d = Vector3(-0.6 - 0.4 * (1.0 - side_k), sy * (0.45 + 0.55 * side_k), -0.2).normalized()
			if side_k < 0.75:
				ln *= 0.45
		var tip := base + d * ln + Vector3(0, 0, -0.02 * kh * side_k)
		H.spike(pt, Th, base, tip, 0.028 * kh, K.rp(K.BONE if i % 2 == 0 else K.BONE_D))
		tips.append(base + d * ln * 0.9)
	if mem:
		H.torn_membrane(pt, Th, c + Vector3(0.02 * kh, 0, -0.01 * kh), tips, K.rp(K.BELLY.darkened(0.12)), seed, 0.45, 0.96)
	return tips


## Scars: triple claw rakes and single slashes on the torso (body frame Tb).
static func scars(S: Array, Tb: Dictionary, k: float, bu: float, seed: int, n := 5) -> void:
	var pt := M.part(S, 1, 0.025)
	for i in n:
		var z := 0.12 + 0.68 * H.rnd(seed + i)
		var a := TAU * H.rnd(seed + 50 + i)
		var col := SCAR if i % 2 == 0 else SCAR_H
		var lines := 3 if i % 3 != 2 else 1
		for j in lines:
			var dz := 0.045 * j
			var p0 := K.torso_pt(k, bu, z + dz, a - 0.22, 1.025)
			var p1 := K.torso_pt(k, bu, z + dz + 0.09, a + 0.05, 1.03)
			var p2 := K.torso_pt(k, bu, z + dz + 0.16, a + 0.3, 1.025)
			var nl := K.torso_pt(k, bu, z, a, 1.5) - K.torso_pt(k, bu, z, a, 1.0)
			M.dline(pt, Tb, p0, p1, col, nl)
			M.dline(pt, Tb, p1, p2, col, nl)


## Long talons over the kit claws (forearm frames Tel / Ter): ln metres of extra reach.
static func talons(S: Array, r: Dictionary, k: float, ln: float) -> void:
	for key in ["Tel", "Ter"]:
		var Te: Dictionary = r[key]
		var pt := M.part(S, 1, 0.025)
		var fa := 0.4 * k
		var hc := Vector3(0, 0, -fa - 0.05 * k)
		for f in 3:
			var fy := (-0.03 + 0.03 * f) * k
			var f1 := hc + Vector3(0.12 * k, fy, -0.1 * k)
			var l := ln * (1.0 if f == 1 else 0.82)
			H.spike(pt, Te, f1, f1 + Vector3(0.55 * l, fy * 0.6, -0.8 * l), 0.026 * k, K.rp(K.BAND))


# ------------------------------------------------------------------ Ritual-soldier war-harness (Fang's, Q4)
## The Fang harness: crossed straps, studs, plated belt, team war-kilt, torc, trophy skulls; pauldron on the left,
## bone vambrace on the left (the right forearm carries the launcher). o: skulls (count).
static func war_harness(S: Array, r: Dictionary, sp: Dictionary, Tw: Dictionary, o := {}) -> void:
	var k: float = r.k
	var bu := float(sp.get("bulk", 1.0))
	var Tb: Dictionary = r.T
	var gp := M.part(S, 1, 0.03)
	var lea: Array = K.rp(K.LEATHER)
	var brz: Array = K.rp(K.BRONZE)
	G.strap(gp, Tb, k, bu, 0.5, 0.3, 0.022 * k, lea)
	G.strap(gp, Tb, k, bu, 0.5, -0.3, 0.022 * k, lea)
	G.studs(gp, Tb, k, bu, 0.5, 0.3, [PI * 0.82, PI * 1.18, PI * 0.15], 0.05 * k, brz)
	G.studs(gp, Tb, k, bu, 0.5, -0.3, [PI * 0.85, PI * 1.15, -PI * 0.15], 0.05 * k, brz)
	G.strap(gp, Tb, k, bu, 0.07, 0.0, 0.05 * k, lea, 1.08)
	G.studs(gp, Tb, k, bu, 0.07, 0.0, [PI * 0.75, PI, PI * 1.25, PI * 0.5, PI * 1.5], 0.07 * k, brz)
	G.kilt(gp, Tb, Tw, k, bu, 0.04, 0.62, [PI, 0.0], 0.55)
	if not K.HD:   # M4, 1x only: short team hip flaps so the team colour reads in the side facings (as the Fang)
		G.kilt(gp, Tb, Tw, k, bu, 0.04, 0.5, [PI * 0.5, -PI * 0.5], 0.45)
	G.torc(gp, Tb, Vector3(0.12 * k, 0, 0.92 * k), 0.2 * k, 0.025 * k, K.rp(K.BRONZE_L))
	for i in int(o.get("skulls", 3)):
		var aa := PI * (1.25 + 0.14 * i)
		var top := M.wm(Tb, K.torso_pt(k, bu, 0.03, aa, 1.12))
		var face := (M.wm(Tb, K.torso_pt(k, bu, 0.03, aa, 1.5)) - top)
		face.z = 0.0
		G.skull(gp, Tw, top, top + face.normalized() * 0.04 * k + Vector3(0, 0, -(0.18 + 0.05 * i) * k), 0.07 * k, face.normalized())
	G.pauldron(gp, r.Tsl, k, bu, -1.0, brz, 3)
	G.vambrace(gp, r.Tel, k, bu, 0.4 * k)
	# right shoulder: three jagged bone blades fanned up and back (breaks the silhouette over the launcher arm)
	var Ts: Dictionary = r.Tsr
	var bp := M.part(S, 1, 0.035)
	for i in 3:
		var c := Vector3((-0.04 - 0.05 * i) * k, 0.16 * k * bu, (0.06 - 0.05 * i) * k)
		H.shard_n(bp, Ts, c, Vector3(-0.2, 1.0, 0.5), Vector3(-0.35 - 0.2 * i, 0.35, 1.0), H.blade(0.09 * k, (0.3 - 0.05 * i) * k, 0.7, 6200 + i), 0.025 * k, K.rp(K.BONE if i != 1 else K.BONE_D))


## Spine quiver on the back (Spinecaster): a bronze-plated case slung diagonally from the right hip over the left
## shoulder, spare acid spines standing out of it, a team pennant at its mouth. From behind it crosses the hood's
## eye-mark (ORCH note: the mark must not read as two cartoon eyes) without hiding it.
static func quiver(S: Array, r: Dictionary, sp: Dictionary, Tw: Dictionary) -> void:
	var k: float = r.k
	var bu := float(sp.get("bulk", 1.0))
	var Tb: Dictionary = r.T
	var qp := M.part(S, 1, -0.01)
	var a := Vector3(-0.3 * k, 0.26 * k * bu, 0.32 * k)
	var b := Vector3(-0.46 * k, -0.3 * k * bu, 1.36 * k)
	var d := (b - a).normalized()
	K.tube(qp, Tb, [a, a.lerp(b, 0.5), b], [Vector2(0.07, 0.07) * k, Vector2(0.08, 0.08) * k, Vector2(0.075, 0.075) * k], Vector3(-1, 0, 0),
		func(t, _a): return K.rp(K.BRONZE) if fposmod(t * 4.0, 1.0) < 0.16 else K.rp(K.LEATHER), 8, 2)
	# overlapping bronze/bone scale plates over the case (faceted)
	for i in 6:
		var c := a.lerp(b, 0.08 + 0.16 * i) + Vector3(-0.075 * k, 0, 0)
		var sd2 := 0.03 * k * (1.0 if i % 2 == 0 else -1.0)
		H.shard_n(qp, Tb, c + Vector3(0, sd2, 0), Vector3(-1, sd2 * 4.0, 0.2), d, H.blade(0.2 * k, 0.3 * k, 0.8, 6300 + i), 0.03 * k, K.rp(K.BRONZE if i % 3 != 1 else K.BONE_D))
	# mouth: a bronze fang-collar and spare acid spines standing out of it
	for s: float in [-1.0, 1.0]:
		H.spike(qp, Tb, b + Vector3(-0.04 * k, s * 0.06 * k, 0), b + d * 0.16 * k + Vector3(-0.05 * k, s * 0.12 * k, 0), 0.025 * k, K.rp(K.BRONZE_L))
	for i in 5:
		var off := Vector3(0, (float(i) - 2.0) * 0.03 * k, 0)
		var dd := (d + Vector3(0, (float(i) - 2.0) * 0.09, 0)).normalized()
		gspike(qp, Tb, b - d * 0.05 * k + off, b + off + dd * (0.3 + 0.06 * (i % 3)) * k, 0.022 * k, K.ACID)
	# team pennant hanging from a bronze cross-bar at the mouth
	var w0 := M.wm(Tb, b + Vector3(-0.06 * k, 0.03 * k, -0.06 * k))
	var w1 := M.wm(Tb, b + Vector3(-0.06 * k, 0.24 * k, -0.06 * k))
	var bk := M.wm(Tb, Vector3(-1, 0, 0)) - M.wm(Tb, Vector3.ZERO)
	K.tube(qp, Tw, [w0 + (w0 - w1) * 0.15, w1 + (w1 - w0) * 0.15], [Vector2(0.014, 0.014) * k, Vector2(0.014, 0.014) * k], UPZ, func(_t, _a): return K.rp(K.BRONZE), 6, 1)
	cloth(qp, Tw, w0, w1, bk, 0.42 * k, K.CLOTH, true, 6400, 4, 3, 0.34, 0.05)


# ------------------------------------------------------------------ the forearm venom launcher (Spinecaster, Q11)
## Bronze-and-alloy shard gauntlet on the forearm (elbow frame Te, forearm runs to -z, -x = back of the forearm):
## a ring of jagged plates, a magazine of glass acid spines along the back of the arm, a caged venom tank at the elbow,
## a fanged bronze muzzle at the wrist. ward 0..1 splays the plates out into a spiked bone-and-bronze ward (kneel cover);
## load 0..1 = spines in the magazine. Returns the muzzle point and fire direction (both local to Te).
static func launcher(S: Array, Te: Dictionary, k: float, bu: float, ward := 0.0, load := 1.0) -> Dictionary:
	var pt := M.part(S, 1, 0.03)
	var fa := 0.4 * k
	var R := 0.15 * k * bu
	var saved := K.DENS
	K.DENS = 1   # faceted alloy sleeve (hex) under the plates
	K.tube(pt, Te, [Vector3(0, 0, -fa * 0.05), Vector3(0, 0, -fa * 0.5), Vector3(0, 0, -fa * 0.95)], [Vector2(R, R) * 0.82, Vector2(R, R) * 0.86, Vector2(R, R) * 0.7],
		Vector3(-1, 0, 0), func(_t, _a): return K.rp(K.ALLOY_K), 6, 1)
	K.DENS = saved
	for ring in 2:
		for i in 7:
			var th := PI + (float(i) - 3.0 + 0.5 * ring) * 0.72   # centred on the back of the forearm (-x)
			var nrm := Vector3(cos(th), sin(th), 0.0)
			var spl := ward * (0.55 + 0.25 * H.rnd(6500 + i + 10 * ring))
			var c := Vector3(0, 0, -fa * (0.3 + 0.42 * ring)) + nrm * (R * (1.0 + 0.12 * ring) + spl * 0.14 * k)
			var v := (Vector3(0, 0, -1) + nrm * (0.3 + spl * 1.6)).normalized()
			var ln := (0.36 + 0.1 * H.rnd(6510 + i + 10 * ring)) * k * (1.0 + 0.6 * ward)
			H.shard_n(pt, Te, c, nrm, v, H.blade(0.13 * k, ln, 0.8, 6520 + i + 10 * ring), 0.026 * k, K.rp(K.ALLOY if (i + ring) % 2 == 0 else K.BRONZE))
	# wrist and elbow bands (bronze)
	for z: float in [-fa * 0.18, -fa * 0.86]:
		var nodes: Array = []
		var radii: Array = []
		for j in 13:
			var an := TAU * j / 12.0
			nodes.append(Vector3(cos(an) * R * 0.95, sin(an) * R * 0.95, z))
			radii.append(Vector2(0.016, 0.022) * k)
		K.tube(pt, Te, nodes, radii, Vector3(0, 0, 1), func(_t, _a): return K.rp(K.BRONZE_L), 5, 1, {"caps": false})
	# magazine: glass acid spines along the back of the forearm, clamped by bronze shards
	var mz := Vector3(-R - 0.06 * k, 0, 0)
	for i in 5:
		if float(i) >= load * 5.0:
			continue
		var y := (float(i) - 2.0) * 0.028 * k
		var x := -absf(float(i) - 2.0) * 0.01 * k
		gspike(pt, Te, mz + Vector3(x, y, -fa * 0.05), mz + Vector3(x, y * 1.4, -fa - 0.34 * k), 0.03 * k, K.ACID)
	for z: float in [-fa * 0.35, -fa * 0.75]:
		H.shard_n(pt, Te, mz + Vector3(-0.035 * k, 0, z), Vector3(-1, 0, 0), Vector3(0, 1, 0), H.blade(0.07 * k, 0.2 * k, 0.4, 6540 + int(z * 100)), 0.02 * k, K.rp(K.BRONZE))
	# venom tank: a glass bulb caged by bronze ribs at the elbow, a hose into the magazine
	var tc := Vector3(-R - 0.05 * k, 0.07 * k, -fa * 0.12)
	gblob(pt, Te, tc, Vector3(0.13, 0.09, 0.09) * k, K.CRYSTAL)
	for j in 4:
		var an := TAU * j / 4.0 + 0.4
		H.spike(pt, Te, tc + Vector3(0.06 * k, cos(an) * 0.075 * k, sin(an) * 0.075 * k), tc + Vector3(-0.11 * k, cos(an) * 0.05 * k, sin(an) * 0.05 * k), 0.012 * k, K.rp(K.BRONZE))
	# fanged muzzle round the spine exits
	var mu := mz + Vector3(0, 0, -fa - 0.12 * k)
	for j in 4:
		var an := TAU * j / 4.0 + PI * 0.25
		var o := Vector3(cos(an) * 0.07 * k, sin(an) * 0.07 * k, 0)
		H.spike(pt, Te, mu + o + Vector3(0, 0, 0.06 * k), mu + o * 0.55 + Vector3(0, 0, -0.16 * k), 0.022 * k, K.rp(K.BRONZE_L if j % 2 else K.FANG))
	return {"muzzle": mu + Vector3(0, 0, -0.32 * k), "dir": Vector3(0, 0, -1)}


# ------------------------------------------------------------------ Thrall-caste scraps (Q4: harness in scraps)
## Thrall body kit after K.predator(): ragged frill, scars, long talons, one frayed strap and a rope belt, a team
## loin-rag (front + back) and a team rag knotted on the left arm, a bronze slave-collar with a chain stub, one bone
## shoulder plate, one small trophy skull. o: frill (bool), bristle, seed, collar, strap, skull, plate.
static func thrall_kit(S: Array, r: Dictionary, sp: Dictionary, Tw: Dictionary, a: Dictionary, o := {}) -> void:
	var k: float = r.k
	var bu := float(sp.get("bulk", 1.0))
	var Tb: Dictionary = r.T
	var seed := int(o.get("seed", 7000))
	var kh := k * float(sp.get("head_k", 1.3))
	if bool(o.get("frill", true)):
		var br := float(a.get("bristle", 0.2))   # M4: at 1x the frill grows as it bristles (up to 1.3x) so it reads at game size
		frill(S, r.Th, kh * (1.0 if K.HD else 1.0 + 0.3 * br), br, seed, 11, true, bool(o.get("frill_flat", false)))
	scars(S, Tb, k, bu, seed + 100, int(o.get("scars", 6)))
	talons(S, r, k, float(o.get("talon", 0.22)) * k)
	var gp := M.part(S, 1, 0.03)
	var lea: Array = K.rp(K.LEATHER)
	if bool(o.get("strap", true)):
		G.strap(gp, Tb, k, bu, 0.5, -0.34, 0.018 * k, lea)
		G.studs(gp, Tb, k, bu, 0.5, -0.34, [PI * 1.15], 0.045 * k, K.rp(K.BRONZE))
	G.strap(gp, Tb, k, bu, 0.06, 0.04, 0.025 * k, K.rp(K.LEATHER.darkened(0.25)), 1.05)   # rope belt
	# M4: at 1x (K.HD false) the team rags are widened (loin-rag, arm rags and their knotted tails) so the team colour
	# reads in every facing at game size (SPRITE_BRIEF: Thrall rags may be widened at 1x); @2x and the concept unchanged
	var w1 := 1.0 if K.HD else 1.5
	G.kilt(gp, Tb, Tw, k, bu, 0.03, float(o.get("rag", 0.5)), [PI, 0.0], 0.32 * w1)          # team loin-rag, front and back
	# team rags knotted round both upper arms (visible from the front, both sides and the back)
	for key in ["Tsl", "Tsr"]:
		var Ts: Dictionary = r[key]
		var sg := -1.0 if key == "Tsl" else 1.0
		var nodes: Array = []
		var radii: Array = []
		for j in 13:
			var an := TAU * j / 12.0
			nodes.append(Vector3(cos(an) * 0.13 * k * bu, sin(an) * 0.14 * k * bu, -0.19 * k + 0.02 * k * sin(an * 2.0)))
			radii.append(Vector2(0.03, 0.05) * k * w1)
		K.tube(gp, Ts, nodes, radii, Vector3(0, 0, 1), func(_t, _a): return K.rp(K.CLOTH), 6, 1, {"caps": false, "team": true})
		var kn := M.wm(Ts, Vector3(0, sg * 0.16 * k * bu, -0.19 * k))
		var kout := M.wdir(Ts, Vector3(0, sg, 0))
		cloth(gp, Tw, kn, kn + M.wdir(Ts, Vector3(1, 0, 0)) * 0.08 * k * w1, kout, 0.2 * k * w1, K.CLOTH, true, seed + 7, 2, 2, 0.0, 0.3)
	if bool(o.get("collar", true)):
		G.torc(gp, Tb, Vector3(0.12 * k, 0, 0.93 * k), 0.19 * k, 0.03 * k, K.rp(K.BRONZE), 0.25)
		var c0 := M.wm(Tb, Vector3(0.3 * k, 0, 0.88 * k))
		H.chain(gp, Tw, c0, c0 + Vector3(0.06, 0.04, -0.32 * k), 0.02, 0.025 * k, K.rp(K.BRONZE))
	if bool(o.get("plate", true)):   # one cracked bone plate lashed on the right shoulder
		var bp := M.part(S, 1, 0.035)
		H.shard_n(bp, r.Tsr, Vector3(0, 0.15 * k * bu, 0.0), Vector3(0, 1, 0.6), Vector3(0.2, 0.1, 1.0), H.blade(0.2 * k, 0.24 * k, 0.9, seed + 9), 0.03 * k, K.rp(K.BONE))
		H.spike(bp, r.Tsr, Vector3(-0.02 * k, 0.2 * k * bu, 0.02 * k), Vector3(-0.16 * k, 0.3 * k * bu, 0.12 * k), 0.025 * k, K.rp(K.BONE_D))
	if bool(o.get("skull", true)):
		var aa := PI * 1.3
		var top := M.wm(Tb, K.torso_pt(k, bu, 0.02, aa, 1.1))
		var face := (M.wm(Tb, K.torso_pt(k, bu, 0.02, aa, 1.5)) - top)
		face.z = 0.0
		G.skull(gp, Tw, top, top + face.normalized() * 0.03 * k + Vector3(0, 0, -0.16 * k), 0.055 * k, face.normalized())


## Saboteur cowl: dark ROBE rag hood draped over the back of the head and the frill (head frame Th); a few frill spine
## tips poke through tears. Ragged edges.
static func cowl(S: Array, Th: Dictionary, kh: float, seed: int) -> void:
	var pt := M.part(S, 1, -0.01)
	var rows := 6
	var cols := 9
	var ramp: Array = K.rp(K.ROBE)
	var rl: Array = K.rp(K.ROBE_L)
	var grid: Array = []
	for i in rows + 1:
		var u := float(i) / rows                   # 0 front edge (over the brow) .. 1 back (drapes down the neck)
		var row: Array = []
		for j in cols + 1:
			var v := lerpf(-1.75, 1.75, float(j) / cols)   # around over the top
			var ry := (0.2 + 0.16 * u) * kh
			var rz := (0.13 + 0.1 * u) * kh
			var x := lerpf(0.1, -0.42, u) * kh
			var drop := -0.32 * kh * u * u
			var jit := (H.rnd(seed + i * 17 + j) - 0.5) * 0.03 * kh
			row.append(Vector3(x + jit, sin(v) * ry, cos(v) * rz + drop + 0.02 * kh))
		grid.append(row)
	var cen := Vector3(-0.1 * kh, 0, -0.02 * kh)
	for i in rows:
		for j in cols:
			if (i == rows - 1 or j == 0 or j == cols - 1) and H.rnd(seed + 500 + i * 13 + j) < 0.4:
				continue   # ragged edge
			var q := [grid[i][j], grid[i][j + 1], grid[i + 1][j + 1], grid[i + 1][j]]
			var rp2: Array = rl if (i + j) % 5 == 0 else ramp
			M.face(pt, Th, q, cen, rp2, {"edge": false})
			M.face(pt, Th, q, cen, rp2, {"edge": false, "flip": true})


## Rag wraps round a limb segment (frame T, segment along -z from z0 to z1, radius r): spiral ROBE bands.
static func wraps(S: Array, T: Dictionary, z0: float, z1: float, r: float, turns: int, k: float) -> void:
	var pt := M.part(S, 1, 0.02)
	var nodes: Array = []
	var radii: Array = []
	var n := turns * 8
	for j in n + 1:
		var u := float(j) / n
		var an := TAU * turns * u
		nodes.append(Vector3(cos(an) * r, sin(an) * r, lerpf(z0, z1, u)))
		radii.append(Vector2(0.018, 0.03) * k)
	K.tube(pt, T, nodes, radii, Vector3(0, 0, 1), func(_t, _a): return K.rp(K.ROBE_L), 5, 1, {"caps": false})


## Darken the scales of every part added since part index i0 (Saboteur crouch-hide: own colours, kit untouched).
## Mamba greens -> near-black greens, belly -> sickly pale; amt 0..1 (1 = full grim set).
static func dim(S: Array, i0: int, amt: float) -> void:
	if amt <= 0.0:
		return
	var mp := [[K.GREEN, K.SKIN_D2], [K.GREEN_D, K.SKIN_K], [K.GREEN_L, K.SKIN_D2], [K.BELLY, K.BELLY_P], [K.BELLY.darkened(0.12), K.BELLY_P]]
	for pi in range(i0, S.size()):
		var pt: Dictionary = S[pi]
		for fc in pt.f:
			var base: Color = (fc.rp as Array)[2]
			for m: Array in mp:
				var c0: Color = m[0]
				if absf(base.r - c0.r) < 0.01 and absf(base.g - c0.g) < 0.01 and absf(base.b - c0.b) < 0.01:
					fc.rp = K.rp(c0.lerp(m[1], amt)) if amt < 1.0 else K.rp(m[1])
					break
		for d in pt.dec:
			var col: Color = d.col
			if absf(col.g - K.GREEN_D.g) < 0.02 and absf(col.r - K.GREEN_D.r) < 0.02:
				d.col = K.SKIN_K


# ------------------------------------------------------------------ Thrall tools and loads
## Heavy bone-and-stone mattock (world frame): grip g, haft along d, pick to side. Faceted haft (a long bone, 5 sides),
## a lashed stone head, a long bone pick, a bronze wedge. Returns head / pick tip points.
static func mattock(S: Array, Tw: Dictionary, g: Vector3, d: Vector3, side: Vector3, k: float) -> Dictionary:
	var pt := M.part(S, 1, 0.04)
	d = d.normalized()
	side = (side - d * side.dot(d)).normalized()
	var a := g - d * 0.3 * k
	var h := g + d * 0.82 * k
	var saved := K.DENS
	K.DENS = 1
	K.tube(pt, Tw, [a, g, g.lerp(h, 0.5), h], [Vector2(0.05, 0.05) * k, Vector2(0.042, 0.042) * k, Vector2(0.04, 0.04) * k, Vector2(0.046, 0.046) * k], _up(d),
		func(t, _a): return K.rp(K.LEATHER) if t < 0.3 else K.rp(K.BONE_D), 5, 1)
	K.DENS = saved
	rock(pt, Tw, a - d * 0.03 * k, Vector3(0.07, 0.07, 0.07) * k, 6801, K.BONE)   # knuckle end
	var up2 := d.cross(side).normalized()
	var yw := atan2(side.y, side.x)
	rock(pt, Tw, h, Vector3(0.17, 0.13, 0.14) * k, 6802, STONE, yw)
	rock(pt, Tw, h + up2 * 0.07 * k + side * 0.05 * k, Vector3(0.11, 0.1, 0.1) * k, 6805, STONE_D, yw + 0.7)   # lumpy, knapped
	rock(pt, Tw, h - up2 * 0.07 * k + d * 0.04 * k, Vector3(0.1, 0.11, 0.09) * k, 6806, STONE, yw - 0.5)
	rock(pt, Tw, h - side * 0.22 * k, Vector3(0.1, 0.12, 0.13) * k, 6803, STONE_D, yw + 0.4)   # hammer face
	for e: float in [-1.0, 1.0]:
		H.spike(pt, Tw, h + up2 * e * 0.12 * k, h + up2 * e * 0.27 * k - side * 0.08 * k, 0.035 * k, K.rp(K.BRONZE))
	# the pick: a long curved bone tusk, two faceted segments hooking toward the haft end
	var tip := h + side * 0.68 * k - d * 0.26 * k
	var mid := h + side * 0.38 * k - d * 0.04 * k
	H.spike(pt, Tw, h + side * 0.06 * k, mid + (mid - h).normalized() * 0.03 * k, 0.075 * k, K.rp(K.BONE))
	H.spike(pt, Tw, mid - (mid - h).normalized() * 0.04 * k, tip, 0.05 * k, K.rp(K.BONE))
	H.shard_n(pt, Tw, h + d * 0.1 * k, d, side, H.blade(0.12 * k, 0.2 * k, 0.5, 6804), 0.03 * k, K.rp(K.BRONZE))   # wedge
	for i in 4:   # rawhide lashing
		var o := (up2 * (1.0 if i % 2 == 0 else -1.0) + side * (float(i) - 1.5) * 0.4) * 0.13 * k
		M.dline(pt, Tw, h - d * 0.13 * k + o, h + d * 0.1 * k - o, K.LEATHER, o)
	return {"head": h, "tip": tip}


## Basket / cage of bone slats on the back (body frame Tb), leather bands, shoulder straps, stones inside.
static func basket(S: Array, r: Dictionary, sp: Dictionary) -> void:
	var k: float = r.k
	var bu := float(sp.get("bulk", 1.0))
	var Tb: Dictionary = r.T
	var pt := M.part(S, 1, -0.01)
	var c := Vector3(-0.5 * k, 0, 0.48 * k)
	var hx := 0.17 * k
	var hy := 0.25 * k * bu
	var z0 := 0.14 * k
	var z1 := 0.78 * k
	var n := 11
	for i in n:
		var an := TAU * i / n
		var p := c + Vector3(cos(an) * hx, sin(an) * hy, 0)
		var nrm := Vector3(cos(an) / hx, sin(an) / hy, 0).normalized()
		var top := z1 + (0.05 + 0.12 * H.rnd(6900 + i)) * k
		var L := top - z0
		var o: Array = [Vector2(-0.025 * k, -0.5 * L), Vector2(0.025 * k, -0.5 * L), Vector2(0.03 * k, 0.3 * L), Vector2(0.004 * k, 0.5 * L), Vector2(-0.02 * k, 0.36 * L)]
		H.shard_n(pt, Tb, Vector3(p.x, p.y, (z0 + top) * 0.5), nrm, Vector3(0, 0, 1), o, 0.022 * k, K.rp(K.BONE if i % 3 else K.BONE_D))
	for z: float in [z0 + 0.03 * k, (z0 + z1) * 0.5, z1 - 0.05 * k]:
		var nodes: Array = []
		var radii: Array = []
		for j in 17:
			var an := TAU * j / 16.0
			nodes.append(c + Vector3(cos(an) * hx * 1.12, sin(an) * hy * 1.08, z - c.z))
			radii.append(Vector2(0.018, 0.026) * k)
		K.tube(pt, Tb, nodes, radii, Vector3(0, 0, 1), func(_t, _a): return K.rp(K.LEATHER), 5, 1, {"caps": false})
	# floor + load of rubble showing over the rim
	rock(pt, Tb, c + Vector3(0, 0, z0 - c.z + 0.02 * k), Vector3(hx * 0.9, hy * 0.9, 0.03 * k), 6950, K.BONE_D)
	for i in 3:
		rock(pt, Tb, c + Vector3((float(i) - 1.0) * 0.06 * k, (float(i) - 1.0) * 0.12 * k, z1 - c.z - 0.09 * k + 0.03 * k * (i % 2)), Vector3(0.09, 0.08, 0.07) * k, 6960 + i, STONE if i != 1 else STONE_D, 0.5 * i)
	# carrying straps over the shoulders
	for s: float in [-1.0, 1.0]:
		K.tube(pt, Tb, [c + Vector3(hx * 0.6, s * hy * 0.55, z1 - c.z - 0.04 * k), Vector3(-0.12 * k, s * 0.3 * k * bu, 1.0 * k), Vector3(0.12 * k, s * 0.33 * k * bu, 0.92 * k), Vector3(0.3 * k, s * 0.24 * k * bu, 0.7 * k)],
			[Vector2(0.03, 0.012) * k, Vector2(0.03, 0.012) * k, Vector2(0.03, 0.012) * k, Vector2(0.03, 0.012) * k], Vector3(0, 0, 1), func(_t, _a): return K.rp(K.LEATHER), 5, 2)


## Stepped block of bone and stone rising from the ground (Thrall build), venom-light joints; rise 0..1.
## ntier (M4): tiers built so far (the build signature stacks them one per hammer blow); 3 = the whole block.
static func stepped_block(S: Array, Tw: Dictionary, c: Vector3, k: float, rise: float, seed: int, ntier := 3) -> Vector3:
	var pt := M.part(S, 1, 0.0)
	var gl := M.part(S, 1, 0.05)
	var tiers := [[3, 2, 0.27], [2, 2, 0.24], [1, 1, 0.22]]
	var z := -0.25 * (1.0 - rise)
	var topc := c
	for ti in mini(ntier, tiers.size()):
		var nx: int = tiers[ti][0]
		var ny: int = tiers[ti][1]
		var s: float = tiers[ti][2]
		for ix in nx:
			for iy in ny:
				var p := c + Vector3((float(ix) - (nx - 1) * 0.5) * s * 1.9, (float(iy) - (ny - 1) * 0.5) * s * 1.9, z + s * 0.85)
				var col := STONE if (ix + iy + ti) % 3 else K.BONE_D
				rock(pt, Tw, p, Vector3(s, s, s * 0.85), seed + ti * 10 + ix * 3 + iy, col, 0.15 * H.rnd(seed + ti * 7 + ix + iy))
				topc = p + Vector3(0, 0, s * 0.85)
		# glowing seam over the tier
		var w := nx * s * 1.9 * 0.5
		var dpt := ny * s * 1.9 * 0.5
		var zs := z + s * 1.72
		H.shard_n(gl, Tw, c + Vector3(0, 0, zs), Vector3(0, 0, 1), Vector3(1, 0, 0), [Vector2(-dpt, -w), Vector2(dpt, -w), Vector2(dpt, w), Vector2(-dpt, w)], 0.025, K.rp(K.ACID), {"glass": true})
		z += s * 1.7
	# bone spines driven into the corners (the Vhessar build vocabulary: grown, not masoned)
	for i in 4:
		var an := TAU * i / 4.0 + PI * 0.25
		var b := c + Vector3(cos(an) * 0.62 * k, sin(an) * 0.45 * k, -0.05)
		H.spike(pt, Tw, b, b + Vector3(cos(an) * 0.1, sin(an) * 0.1, (0.5 + 0.2 * H.rnd(seed + 90 + i)) * rise), 0.05, K.rp(K.BONE))
	ground_ring(S, Tw, c, 1.05 * k, 0.03, K.ACID, 0.18, 0, seed + 100)
	motes(S, Tw, c, 0.9 * k, 1.4 * rise, 14, seed + 200)
	return topc


## Stone chips and dust shards thrown up at an impact point.
static func chips(S: Array, Tw: Dictionary, p: Vector3, k: float, seed: int) -> void:
	if not K.FX:   # effect-only geometry (SPRITE_BRIEF: skipped in the body pass)
		return
	var pt := M.part(S, 1, 0.07)
	for i in 8:
		var an := TAU * H.rnd(seed + i)
		var rr := (0.15 + 0.45 * H.rnd(seed + 20 + i)) * k
		var zz := (0.05 + 0.5 * H.rnd(seed + 40 + i)) * k
		var s := (0.025 + 0.035 * H.rnd(seed + 60 + i)) * k
		rock(pt, Tw, p + Vector3(cos(an) * rr, sin(an) * rr, zz), Vector3(s, s, s), seed + 80 + i, STONE if i % 2 else STONE_D, an)
	for i in 6:
		var an := TAU * i / 6.0 + 0.3
		var dr := Vector3(cos(an), sin(an), 0.5).normalized()
		M.dline(pt, Tw, p + dr * 0.15 * k, p + dr * 0.55 * k, K.BONE_D)


# ------------------------------------------------------------------ Levy: bone-tipped spear and hide buckler
## Bone-tipped spear (world frame): grip g, along d; faceted haft, a jagged bone head with barbs, rawhide lashing and a
## team rag knotted under the head. Returns the tip.
static func spear(S: Array, Tw: Dictionary, g: Vector3, d: Vector3, k: float, lo := 0.75, hi := 1.25, seed := 8100) -> Vector3:
	var pt := M.part(S, 1, 0.04)
	d = d.normalized()
	var a := g - d * lo * k
	var b := g + d * hi * k
	var saved := K.DENS
	K.DENS = 1
	K.tube(pt, Tw, [a, g, b], [Vector2(0.028, 0.028) * k, Vector2(0.03, 0.03) * k, Vector2(0.026, 0.026) * k], _up(d),
		func(t, _a): return K.rp(K.LEATHER) if absf(t - 0.4) < 0.07 else K.rp(K.BONE_D), 5, 1)
	K.DENS = saved
	var sd := d.cross(_up(d)).normalized()
	var nrm := sd.cross(d).normalized()
	# head: a long jagged bone blade + two back-barbs
	H.shard_n(pt, Tw, b + d * 0.24 * k, nrm, d, H.blade(0.11 * k, 0.48 * k, 0.9, seed), 0.03 * k, K.rp(K.BONE))
	for s: float in [-1.0, 1.0]:
		H.spike(pt, Tw, b + d * 0.08 * k, b - d * 0.06 * k + sd * s * 0.11 * k, 0.022 * k, K.rp(K.BONE_D))
	for i in 3:
		M.dline(pt, Tw, b - d * (0.02 + 0.03 * i) * k + sd * 0.035 * k, b - d * (0.02 + 0.03 * i) * k - sd * 0.035 * k, K.LEATHER, nrm)
	H.spike(pt, Tw, a, a - d * 0.14 * k, 0.03 * k, K.rp(K.BONE_D))   # butt spike
	# team rag under the head
	var rt := b - d * 0.12 * k
	cloth(pt, Tw, rt, rt - d * 0.1 * k + sd * 0.02 * k, sd, 0.26 * k, K.CLOTH, true, seed + 5, 3, 2, 0.3, 0.2)
	return b + d * 0.5 * k


## Small hide buckler on the forearm (elbow frame Te): torn membrane stretched on radiating bone ribs that jut past the
## rim, a bronze boss, two team rags hanging from the lower edge. nrm = facing (Te-local).
static func buckler(S: Array, Te: Dictionary, k: float, nrm: Vector3, Rr: float, seed := 8200) -> Vector3:
	var pt := M.part(S, 1, 0.035)
	var fa := 0.4 * k
	var Tw := M.pose(Te.o, 0.0)
	nrm = nrm.normalized()   # world facing
	var c := M.wm(Te, Vector3(0, 0, -fa * 0.55)) + nrm * 0.1 * k
	var e1 := nrm.cross(UPZ).normalized() if absf(nrm.z) < 0.9 else Vector3(0, 1, 0)
	var e2 := e1.cross(nrm).normalized()
	var tips: Array = []
	var n := 9
	for i in n + 1:
		var an := TAU * (i % n) / n + 0.2
		var rr := Rr * (0.86 + 0.22 * H.rnd(seed + (i % n)))
		var dir := e1 * cos(an) + e2 * sin(an)
		var tip := c + dir * rr - nrm * 0.05 * k
		tips.append(tip)
		if i < n:
			H.spike(pt, Tw, c + dir * 0.04 * k + nrm * 0.02 * k, c + dir * rr * 1.22 - nrm * 0.07 * k, 0.022 * k, K.rp(K.BONE if i % 2 else K.BONE_D))
	H.torn_membrane(pt, Tw, c + nrm * 0.03 * k, tips, K.rp(K.LEATHER), seed, 0.35, 0.98)
	rock(pt, Tw, c + nrm * 0.05 * k, Vector3(0.06, 0.06, 0.06) * k, seed + 30, K.BRONZE)
	var bot := c - e2 * Rr * 0.7
	cloth(pt, Tw, bot, bot + e1 * 0.12 * k, nrm, 0.26 * k, K.CLOTH, true, seed + 40, 3, 2, 0.3, 0.1)
	return c


## Speed lines behind a running body (world frame): n horizontal streaks behind point p, along -fwd.
static func speed_lines(S: Array, Tw: Dictionary, p: Vector3, fwd: Vector3, L: float, n: int, seed: int) -> void:
	if not K.FX:   # effect-only geometry (SPRITE_BRIEF: skipped in the body pass)
		return
	var pt := M.part(S, 1, 0.08)
	var sd := fwd.cross(UPZ).normalized()
	for i in n:
		var o := sd * (H.rnd(seed + i) - 0.5) * 0.9 + Vector3(0, 0, (H.rnd(seed + 30 + i) - 0.3) * 1.2)
		var a := p + o - fwd * (0.3 + 0.4 * H.rnd(seed + 60 + i))
		M.dline(pt, Tw, a, a - fwd * L * (0.5 + 0.5 * H.rnd(seed + 90 + i)), K.BONE_D)


# ------------------------------------------------------------------ Saboteur: knife, satchel, seed charges, mantle
## Curved bone knife (world frame): grip g, blade along d, curving to side. A faceted sickle of bone with a hooked
## tip, leather-wrapped grip, a fang pommel. Returns the tip.
static func knife(S: Array, Tw: Dictionary, g: Vector3, d: Vector3, side: Vector3, k: float) -> Vector3:
	var pt := M.part(S, 1, 0.04)
	d = d.normalized()
	side = (side - d * side.dot(d)).normalized()
	var nrm := d.cross(side).normalized()
	var saved := K.DENS
	K.DENS = 1
	K.tube(pt, Tw, [g - d * 0.1 * k, g + d * 0.06 * k], [Vector2(0.025, 0.025) * k, Vector2(0.03, 0.03) * k], _up(d), func(_t, _a): return K.rp(K.LEATHER), 5, 1)
	K.DENS = saved
	H.spike(pt, Tw, g - d * 0.1 * k, g - d * 0.2 * k - side * 0.04 * k, 0.025 * k, K.rp(K.FANG))
	var L := 0.48 * k
	var o: Array = []
	var back: Array = []
	for i in 7:
		var t := i / 6.0
		var cv := 0.3 * t * t * k
		var w := 0.09 * k * (1.0 - pow(t, 1.4)) + 0.004
		o.append(Vector2(cv + w * 0.6, t * L - L * 0.5))
		back.append(Vector2(cv - w * 0.4, t * L - L * 0.5))
	back.reverse()
	o.append_array(back)
	# outline u = side, v = d (shard frame: u = v x n)
	var c := g + d * (0.06 * k + L * 0.5)
	H.shard(pt, Tw, c, side, d, o, 0.025 * k, K.rp(K.BONE))
	return c + d * L * 0.5 + side * 0.3 * k


## A seed charge: a glowing glass pod in a bronze claw-cage on a bone stake (world point p on the ground or in a hand).
static func seed_charge(S: Array, Tw: Dictionary, p: Vector3, k: float, pulse := 0.0, s := 1.0) -> void:
	var pt := M.part(S, 1, 0.05)
	var r := 0.07 * k * s
	var cc := p + Vector3(0, 0, r * 1.3)
	gspike(pt, Tw, cc, cc + Vector3(0, 0, r * 2.2), r * 0.95, K.ACID if pulse > 0.0 else K.CRYSTAL)
	gspike(pt, Tw, cc, cc - Vector3(0, 0, r * 1.3), r * 0.95, K.CRYSTAL)
	for j in 5:
		var an := TAU * j / 5.0 + 0.4
		var o := Vector3(cos(an), sin(an), 0)
		H.spike(pt, Tw, p + o * r * 0.5, p + o * r * 1.3 + Vector3(0, 0, r * 3.0), 0.024 * k * s, K.rp(K.BRONZE))
		H.spike(pt, Tw, p + o * r * 0.6, p + o * r * 2.6 - Vector3(0, 0, r * 0.4), 0.02 * k * s, K.rp(K.BONE_D))   # anchor claws
	H.spike(pt, Tw, p + Vector3(0, 0, r * 0.3), p - Vector3(0, 0, r * 1.8), 0.02 * k * s, K.rp(K.BONE_D))
	if pulse > 0.0:
		for i in 2:
			ground_ring(S, Tw, Vector3(p.x, p.y, 0.0), (0.22 + 0.2 * i) * pulse, 0.018, K.ACID, 0.35 * i, 0, 8800 + i)


## Satchel of seed charges at the hip (body frame Tb): a leather bag with three glowing pods in bronze collars.
static func satchel(S: Array, r: Dictionary, sp: Dictionary, Tw: Dictionary, n := 3) -> void:
	var k: float = r.k
	var bu := float(sp.get("bulk", 1.0))
	var Tb: Dictionary = r.T
	var pt := M.part(S, 1, 0.03)
	var c := K.torso_pt(k, bu, 0.02, PI * 0.62, 1.25)
	K.blob(pt, Tb, c, Vector3(0.13, 0.08, 0.12) * k, K.rp(K.LEATHER), 0.0, 0.0, 0.0, 8)
	H.shard_n(pt, Tb, c + Vector3(0, 0.07 * k, 0.06 * k), Vector3(0, 1, 0.5), Vector3(1, 0, 0), H.blade(0.16 * k, 0.24 * k, 0.6, 8900), 0.02 * k, K.rp(K.LEATHER.darkened(0.2)))   # flap
	for i in n:
		var p := M.wm(Tb, c + Vector3((float(i) - 1.0) * 0.08 * k, 0.04 * k, 0.11 * k))
		gblob(pt, Tw, p, Vector3(0.035, 0.035, 0.045) * k, K.ACID)
		H.spike(pt, Tw, p + Vector3(0, 0, -0.02 * k), p + Vector3(0, 0, 0.08 * k), 0.012 * k, K.rp(K.BRONZE))
	G.strap(pt, Tb, k, bu, 0.45, 0.38, 0.016 * k, K.rp(K.LEATHER))   # bandolier


## Emerald acid blast: a fireball of glass lobes, two shock rings, radial shards, thrown debris.
static func blast(S: Array, Tw: Dictionary, p: Vector3, R: float, seed: int) -> void:
	if not K.FX:   # effect-only geometry (SPRITE_BRIEF: skipped in the body pass)
		return
	var pt := M.part(S, 1, 0.1)
	for i in 9:
		var an := TAU * H.rnd(seed + i)
		var el := 0.2 + 1.1 * H.rnd(seed + 20 + i)
		var dd := Vector3(cos(an) * cos(el), sin(an) * cos(el), sin(el))
		var s := R * (0.3 + 0.25 * H.rnd(seed + 40 + i))
		gblob(pt, Tw, p + dd * R * 0.45 + Vector3(0, 0, R * 0.35), Vector3(s, s, s * 1.1), K.ACID if i % 3 else K.CRYSTAL)
	gblob(pt, Tw, p + Vector3(0, 0, R * 0.5), Vector3(R * 0.55, R * 0.55, R * 0.6), K.CRYSTAL)
	burst(S, Tw, p + Vector3(0, 0, R * 0.5), R * 2.0, seed + 60)
	ground_ring(S, Tw, Vector3(p.x, p.y, 0.0), R * 1.5, 0.04, K.ACID, 0.0, 0, seed + 70)
	ground_ring(S, Tw, Vector3(p.x, p.y, 0.0), R * 2.3, 0.025, K.ACID_D, 0.3, 8, seed + 80)
	chips(S, Tw, Vector3(p.x, p.y, 0.0), R * 2.0, seed + 90)


## Ragged rag mantle over the shoulders and back (body frame Tb, hangs in world z); the hem row is team cloth.
## spread 0..1 lets it close round the body (crouch-hide).
static func mantle(S: Array, r: Dictionary, sp: Dictionary, Tw: Dictionary, L: float, seed: int, spread := 0.0) -> void:
	var k: float = r.k
	var bu := float(sp.get("bulk", 1.0))
	var Tb: Dictionary = r.T
	var pt := M.part(S, 1, -0.005)
	var cols := 10
	var rows := 5
	var a0 := -1.95 - 0.5 * spread
	var a1 := 1.95 + 0.5 * spread
	var robe: Array = K.rp(K.ROBE)
	var robel: Array = K.rp(K.ROBE_L)
	var team: Array = K.rp(K.CLOTH)
	var zt := 0.93
	for j in cols:
		var aa := lerpf(a0, a1, float(j) / cols)
		var ab := lerpf(a0, a1, float(j + 1) / cols)
		var ln := L * (0.8 + 0.35 * H.rnd(seed + j))   # in body-height units (/k), measured down the back
		for i in rows:
			var u0 := float(i) / rows
			var u1 := float(i + 1) / rows
			if (i == rows - 1 and H.rnd(seed + 50 + j) < 0.25) or (i >= 2 and i < rows - 1 and H.rnd(seed + 70 + i * 13 + j) < 0.16):
				continue   # ragged hem and tears
			var q: Array = []
			for uv: Vector2 in [Vector2(u0, aa), Vector2(u0, ab), Vector2(u1, ab), Vector2(u1, aa)]:
				var zz := zt - ln * uv.x
				var off := 1.4 + 0.12 * uv.x + 0.09 * sin(uv.y * 9.0) * uv.x
				var p := K.torso_pt(k, bu, zz, uv.y, off)
				if zz < -0.04:   # past the hips: keep falling along the body axis
					p = K.torso_pt(k, bu, -0.04, uv.y, off) + Vector3(0, 0, (zz + 0.04) * k)
				if uv.x >= 0.999:
					p += Vector3(0, 0, 0.06 * k * H.rnd(seed + 90 + int(uv.y * 10.0)))
				q.append(M.wm(Tb, p))
			var c: Vector3 = (q[0] + q[2]) * 0.5
			var cin := M.wm(Tb, Vector3(0, 0, (zt - ln * (u0 + u1) * 0.5) * k))
			var rp2: Array = team if i == rows - 1 else (robel if i == 0 else robe)
			M.face(pt, Tw, q, cin, rp2, {"team": i == rows - 1, "edge": false})
			M.face(pt, Tw, q, cin, rp2, {"team": i == rows - 1, "edge": false, "flip": true})


# ------------------------------------------------------------------ M4 animation helpers (sets())
## Lerp two pose dicts (floats, Vector3 and [a, b, c] arm arrays; other values switch at t = 0.5).
static func mix(p: Dictionary, q: Dictionary, t: float) -> Dictionary:
	var o := {}
	for key in p.keys() + q.keys():
		if o.has(key):
			continue
		if not (p.has(key) and q.has(key)):
			o[key] = p[key] if p.has(key) else q[key]
			continue
		var x = p[key]
		var y = q[key]
		if (x is float or x is int) and (y is float or y is int):
			o[key] = lerpf(float(x), float(y), t)
		elif x is Vector3 and y is Vector3:
			o[key] = (x as Vector3).lerp(y, t)
		elif x is Array and y is Array and (x as Array).size() == 3 and (x[0] is float or x[0] is int):
			o[key] = [lerpf(float(x[0]), float(y[0]), t), lerpf(float(x[1]), float(y[1]), t), lerpf(float(x[2]), float(y[2]), t)]
		else:
			o[key] = x if t < 0.5 else y
	return o


## Pose p with keys overridden (a key set to null is removed).
static func with(p: Dictionary, o: Dictionary) -> Dictionary:
	var d := p.duplicate()
	for key in o:
		if o[key] == null:
			d.erase(key)
		else:
			d[key] = o[key]
	return d


## Venom-light swing trail (M4, FX pass only): ar = [a0, a1, plane "h" (horizontal) / "v" (vertical, forward-up),
## radius m (scaled by k), centre height m (scaled by k)], two nested arcs round the body.
static func swing_arc(S: Array, Tw: Dictionary, yaw: float, k: float, ar: Array) -> void:
	if not K.FX:
		return
	var fwd := Vector3(1, 0, 0).rotated(UPZ, yaw)
	var sd := Vector3(0, 1, 0).rotated(UPZ, yaw)
	var c := M.wm(Tw, Vector3(0, 0, float(ar[4]) * k)) + fwd * 0.15 * k
	var e2 := sd if String(ar[2]) == "h" else UPZ
	for i in 2:
		arc(S, Tw, c + Vector3(0, 0, -0.07 * i), fwd, e2, (float(ar[3]) - 0.14 * i) * k, float(ar[0]), float(ar[1]), 0.035 - 0.012 * i, K.ACID if i == 0 else K.CRYSTAL)


## Ground grit kicked up round point c (M4, FX pass only), amount 0..1.
static func grit(S: Array, Tw: Dictionary, c: Vector3, k: float, amt: float, seed: int) -> void:
	if not K.FX:
		return
	var dp := M.part(S, 1, 0.0)
	for i in 6:
		var an := TAU * i / 6.0 + 0.4
		var p := c + Vector3(cos(an), sin(an), 0) * (0.4 + 0.3 * amt) * k + Vector3(0, 0, 0.05 + 0.15 * amt)
		rock(dp, Tw, p, Vector3(0.035, 0.035, 0.035), seed + i, STONE_D, an)


## 1x readability (M4, SPRITE_BRIEF: key silhouette parts may be thickened slightly at 1x): at 1x (K.HD false) the
## war-hood grows with its flare (up to 1.35x wide, 1.2x tall fully flared) so the flare before a strike reads at game
## size; @2x and the concept renderer get sp unchanged.
static func hood1x(sp: Dictionary, a: Dictionary) -> Dictionary:
	if K.HD:
		return sp
	var f := clampf(float(a.get("flare", 0.3)), 0.0, 1.0)
	var o := sp.duplicate()
	o["hood_w"] = float(sp.hood_w) * (1.0 + 0.35 * f)
	o["hood_h"] = float(sp.hood_h) * (1.0 + 0.2 * f)
	return o
