extends RefCounted
## G18 Vhessar v2 grim shape kit (owner 2026-12-10 12:52: Shedu + Lancer "look like toys", rebuild; Q12 rebuilt 3D
## kit). The anti-toy vocabulary: hard ridged shards with jagged outlines, angular spikes, chains, torn membranes,
## cables. Faceted on purpose: the concept renderer keeps creases sharp (normals only smooth under ~57 deg).
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")


static func rnd(i: int) -> float:   # deterministic 0..1
	var h := (i * 73856093) ^ 0x5bd1e995
	h = (h ^ (h >> 13)) * 1274126177
	return float(h & 0xffff) / 65535.0


## A ridged plate in the plane (u, v) at c, normal u x v (outward), outline in metres (CCW, centred), thickness th.
## The top rises to a ridge along the plate's long axis (v), so plates read as forged / grown blades, never pillows.
static func shard(pt: Dictionary, T: Dictionary, c: Vector3, u: Vector3, v: Vector3, outline: Array, th: float, ramp: Array, opt := {}) -> void:
	var nn := u.cross(v).normalized()
	var top: Array = []
	var bot: Array = []
	for q: Vector2 in outline:
		var p := c + u * q.x + v * q.y
		top.append(p + nn * th * 0.35)
		bot.append(p - nn * th * 0.5)
	var n := outline.size()
	# ridge: two raised points along v so the top breaks into facets
	var vmin := 1e9
	var vmax := -1e9
	for q: Vector2 in outline:
		vmin = minf(vmin, q.y)
		vmax = maxf(vmax, q.y)
	var r0 := c + v * lerpf(vmin, vmax, 0.18) + nn * th
	var r1 := c + v * lerpf(vmin, vmax, 0.78) + nn * th
	for i in n:
		var a: Vector3 = top[i]
		var b: Vector3 = top[(i + 1) % n]
		var mid := (a + b) * 0.5
		var ridge := r0 if (mid - c).dot(v) < lerpf(vmin, vmax, 0.48) else r1
		M.face(pt, T, [a, b, ridge], c - nn * th * 6.0, ramp, opt)
		M.face(pt, T, [a, bot[i], bot[(i + 1) % n], b], c, ramp, opt)
	M.face(pt, T, bot, c + nn * th * 6.0, ramp, opt)


## Shard by outward normal nrm and long axis v (v is re-orthogonalised).
static func shard_n(pt: Dictionary, T: Dictionary, c: Vector3, nrm: Vector3, v: Vector3, outline: Array, th: float, ramp: Array, opt := {}) -> void:
	nrm = nrm.normalized()
	var u := v.cross(nrm).normalized()
	var vv := nrm.cross(u).normalized()
	shard(pt, T, c, u, vv, outline, th, ramp, opt)


## A blade-plate outline: width w, length l (pointing +v), jag 0..1 notches, seed.
static func blade(w: float, l: float, jag: float, seed: int) -> Array:
	var o: Array = []
	o.append(Vector2(-0.5 * w, -0.5 * l))
	o.append(Vector2(-0.1 * w, -0.55 * l))
	o.append(Vector2(0.5 * w, -0.5 * l))
	o.append(Vector2((0.55 + 0.1 * rnd(seed)) * w, 0.0))
	if jag > 0.0:
		o.append(Vector2(0.3 * w, (0.18 + 0.05 * rnd(seed + 1)) * l))   # notch
		o.append(Vector2((0.38 + 0.1 * jag) * w, 0.24 * l))
	o.append(Vector2(0.06 * w, 0.5 * l + 0.25 * l * (0.6 + 0.4 * rnd(seed + 2))))   # the point
	o.append(Vector2(-0.45 * w, (0.12 + 0.06 * rnd(seed + 3)) * l))
	return o


## Angular spike (4 sides).
static func spike(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, r: float, ramp: Array) -> void:
	var saved := K.DENS
	K.DENS = 1
	K.tube(pt, T, [a, a.lerp(b, 0.45), b], [Vector2(r, r), Vector2(r * 0.6, r * 0.6), Vector2(r * 0.03, r * 0.03)],
		Vector3(0, 0, 1) if absf((b - a).normalized().z) < 0.9 else Vector3(1, 0, 0), func(_t, _a): return ramp, 4, 1, {"caps": false})
	K.DENS = saved


## A sagging chain of links between a and b.
static func chain(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, sag: float, lr: float, ramp: Array) -> void:
	var L := a.distance_to(b) * (1.0 + 0.4 * sag)
	var nl := maxi(3, int(L / (lr * 3.2)))
	var saved := K.DENS
	K.DENS = 1
	for i in nl:
		var t0 := float(i) / nl
		var t1 := float(i + 1) / nl
		var p0 := a.lerp(b, t0) + Vector3(0, 0, -sag * 4.0 * t0 * (1.0 - t0))
		var p1 := a.lerp(b, t1) + Vector3(0, 0, -sag * 4.0 * t1 * (1.0 - t1))
		var d := (p1 - p0).normalized()
		var side := d.cross(Vector3(0, 0, 1)).normalized() if i % 2 == 0 else Vector3(0, 0, 1).cross(d).cross(d).normalized()
		var c := (p0 + p1) * 0.5
		var ring: Array = []
		var rr: Array = []
		for k in 7:
			var an := TAU * (k % 6) / 6.0
			ring.append(c + d * cos(an) * (p0.distance_to(p1) * 0.62) + side * sin(an) * lr)
			rr.append(Vector2(lr * 0.32, lr * 0.32))
		K.tube(pt, T, ring, rr, d.cross(side), func(_t, _a): return ramp, 4, 1, {"caps": false})
	K.DENS = saved


## Torn membrane between ribs: root r0, rib tips (ordered), with tears (holes) and a ragged trailing edge.
static func torn_membrane(pt: Dictionary, T: Dictionary, r0: Vector3, tips: Array, ramp: Array, seed: int, tear := 0.35, reach := 0.92) -> void:
	var rows := 5
	for s in tips.size() - 1:
		var A: Vector3 = tips[s]
		var B: Vector3 = tips[s + 1]
		for i in rows:
			var u0 := float(i) / rows * reach
			var u1 := float(i + 1) / rows * reach
			# the outer row is scalloped back toward the root between ribs
			var sc := 0.22 if i == rows - 1 else 0.0
			var a0 := r0.lerp(A, u0)
			var b0 := r0.lerp(B, u0)
			var a1 := r0.lerp(A, u1)
			var b1 := r0.lerp(B, u1)
			var m1 := (a1 + b1) * 0.5
			m1 = m1.lerp(r0, sc)
			var cells := [[a0, b0, m1], [a0, m1, a1], [b0, b1, m1]]
			for k in cells.size():
				var id := seed * 997 + s * 131 + i * 17 + k
				if i >= 2 and rnd(id) < tear * (float(i) / rows):
					continue   # a tear
				var q: Array = cells[k]
				var cc: Vector3 = (q[0] + q[1] + q[2]) / 3.0
				var nrm: Vector3 = (q[1] - q[0]).cross(q[2] - q[0]).normalized()
				M.face(pt, T, q, cc - nrm, ramp, {"edge": false})
				M.face(pt, T, q, cc + nrm, ramp, {"edge": false})
