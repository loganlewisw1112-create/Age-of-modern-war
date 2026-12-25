extends RefCounted
## G18 Vhessar v2, M7 machine redesign 3 (owner interview 2026-12-10 21:02-22:14, MQ1-MQ9): shared AI-construct
## library (builder b1). Used by the 4 Vhessar AI machines: Lancer, Throne Sled, Sentinel Obelisk, Strider.
## MQ1 hovering construct, no ground contact (hover_shadow). MQ2 crystal-lattice brain (lattice). MQ3 separated
## floating scale-plate shards held by fields (plate, field_arc). MQ5 mounted military hardware (ion_turret,
## ion_cannon, missile_tubes, flak_pod). MQ6 worn black-green alloy, bronze edges, venom-green light. MQ7/MQ8 faction
## marks on the plates: the coiled-serpent sigil (a snake coiled round a crystal lattice) and original invented runes.
## FROZEN API (board fact ai_lib_frozen): only add functions; never change an existing signature.
## Convention: every point / direction argument and every returned point is in the local frame of the T passed in.
## Effects (beam, charge, missile, flash, sparks, field arcs, the ground glow ring) are gated by K.FX.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")

const DARK := Color8(24, 38, 27)      # a venom light gone dark (EMP / death): near-black green, never Machine grey
const SHADE := Color8(9, 14, 10)      # hover shadow core
const SHADE_L := Color8(16, 22, 16)   # hover shadow rim


## Venom light by glow level: lit (hi) above th, dim (lo) down to 0.12, dark below.
static func gc(glow: float, hi: Color, lo: Color, th := 0.3) -> Color:
	return hi if glow > th else (lo if glow > 0.12 else DARK)


## Plate frame [u, v, n] exactly as H.shard_n builds it (n outward normal, v long axis toward the tip, u across).
static func pframe(nrm: Vector3, axis: Vector3) -> Array:
	var n := nrm.normalized()
	var u := axis.cross(n).normalized()
	var v := n.cross(u).normalized()
	return [u, v, n]


## Vector in plate frame coordinates (x along u, y along v, z along n) and back.
static func to_pf(fr: Array, d: Vector3) -> Vector3:
	return Vector3(d.dot(fr[0]), d.dot(fr[1]), d.dot(fr[2]))


static func from_pf(fr: Array, l: Vector3) -> Vector3:
	return (fr[0] as Vector3) * l.x + (fr[1] as Vector3) * l.y + (fr[2] as Vector3) * l.z


## Pose [c, n, v] blend (positions lerp, directions nlerp).
static func lerp_pose(p: Array, q: Array, t: float) -> Array:
	if t <= 0.0:
		return p
	if t >= 1.0:
		return q
	var n: Vector3 = (p[1] as Vector3).lerp(q[1], t)
	var v: Vector3 = (p[2] as Vector3).lerp(q[2], t)
	if n.length() < 0.01:
		n = q[1]
	if v.length() < 0.01:
		v = q[2]
	return [(p[0] as Vector3).lerp(q[0], t), n.normalized(), v.normalized()]


## Plate outlines (metres, centred, tip toward +v): blade, scale, kite, slab, fang (hooked, serrated), sliver.
static func outline(kind: String, w: float, l: float, seed: int) -> Array:
	var j := 0.06 * H.rnd(seed)
	match kind:
		"blade":
			return H.blade(w, l, 0.7, seed)
		"kite":
			return [Vector2(0.0, -0.5 * l), Vector2(0.42 * w, -0.2 * l), Vector2((0.5 + j) * w, 0.02 * l), Vector2(0.2 * w, 0.24 * l),
				Vector2(0.3 * w, 0.3 * l), Vector2(0.05 * w, 0.5 * l), Vector2(-0.14 * w, 0.34 * l), Vector2(-0.5 * w, 0.06 * l), Vector2(-0.38 * w, -0.22 * l)]
		"slab":
			return [Vector2(-0.42 * w, -0.5 * l), Vector2(0.06 * w, -0.5 * l), Vector2(0.14 * w, -0.4 * l), Vector2(0.3 * w, -0.5 * l),
				Vector2(0.5 * w, -0.24 * l), Vector2((0.46 + j) * w, 0.3 * l), Vector2(0.2 * w, 0.5 * l), Vector2(-0.3 * w, 0.44 * l),
				Vector2(-0.5 * w, 0.12 * l), Vector2(-0.5 * w, -0.3 * l)]
		"fang":
			var r: Array = []
			var l2: Array = []
			for i in 7:
				var t := i / 6.0
				var xc := w * (0.55 * t * t - 0.15)
				var hw := 0.5 * w * pow(1.0 - t, 0.85) + 0.02
				var y := (t - 0.5) * l
				r.append(Vector2(xc + hw, y))
				var ser := 0.12 * w if (i % 2 == 1 and i < 6) else 0.0   # serrated inner edge
				l2.append(Vector2(xc - hw + ser, y + 0.04 * l * float(i % 2)))
			l2.reverse()
			return r + l2.slice(1)
		"sliver":
			return [Vector2(-0.3 * w, -0.5 * l), Vector2(0.4 * w, -0.46 * l), Vector2(0.5 * w, 0.1 * l), Vector2(0.1 * w, 0.5 * l), Vector2(-0.5 * w, 0.0)]
	# "scale": a war-scale shard: notched base, broad shoulders, a jag, a point
	return [Vector2(-0.5 * w, -0.42 * l), Vector2(-0.22 * w, -0.5 * l), Vector2(-0.04 * w, -0.36 * l), Vector2(0.16 * w, -0.5 * l),
		Vector2(0.5 * w, -0.44 * l), Vector2((0.56 + j) * w, -0.02 * l), Vector2(0.36 * w, 0.2 * l), Vector2(0.44 * w, 0.26 * l),
		Vector2(0.05 * w, 0.5 * l), Vector2(-0.34 * w, 0.24 * l), Vector2(-0.54 * w, -0.04 * l)]


## One floating scale-plate (MQ3): a dark faceted H.shard_n plate over a slightly larger bronze backing shard (the
## bronze edge, MQ6), optional team enamel band along the ridge (team), etched runes (count, MQ8) and the coiled
## serpent sigil (MQ8). opt: col (plate colour, default K.ALLOY_K), rim (bronze lip m, 0.08), seed, bias, glow
## (rune light), lit (runes glow green instead of bronze), emit (Vector3 point the field emitter faces), mirror (flip
## the outline across v: the left twin of a hooked shape).
## Returns {c, u, v, n, th, top (ridge point), emit (emitter point under the plate)}.
static func plate(S: Array, T: Dictionary, c: Vector3, nrm: Vector3, axis: Vector3, w: float, l: float, th: float, kind := "scale",
		runes_n := 0, sigil_on := false, team := false, opt := {}) -> Dictionary:
	var fr := pframe(nrm, axis)
	var u: Vector3 = fr[0]
	var v: Vector3 = fr[1]
	var n: Vector3 = fr[2]
	var seed := int(opt.get("seed", 0))
	var ol: Array = outline(kind, w, l, seed)
	if bool(opt.get("mirror", false)):   # mirrored twin (left/right pairs of hooked shapes)
		var mo: Array = []
		for k in range(ol.size() - 1, -1, -1):
			var q: Vector2 = ol[k]
			mo.append(Vector2(-q.x, q.y))
		ol = mo
	var pt := M.part(S, 1, float(opt.get("bias", 0.0)))
	var col: Color = opt.get("col", K.ALLOY_K)
	shard_x(pt, T, c, n, v, ol, th, K.rp(col))
	var rim := float(opt.get("rim", 0.08))
	if rim > 0.0:
		var ob: Array = []
		var sx := 1.0 + 2.0 * rim / w
		var sy := 1.0 + 2.0 * rim / l
		for q: Vector2 in ol:
			ob.append(Vector2(q.x * sx, q.y * sy))
		H.shard_n(pt, T, c - n * th * 0.1, n, v, ob, th * 0.5, K.rp(K.BRONZE))
	if team:   # enamel band along the ridge
		var band := [Vector2(-0.17 * w, -0.34 * l), Vector2(0.17 * w, -0.34 * l), Vector2(0.21 * w, 0.14 * l), Vector2(0.0, 0.3 * l), Vector2(-0.21 * w, 0.14 * l)]
		shard_x(pt, T, c + n * th * 0.95, n, v, band, th * 0.45, K.rp(K.CLOTH), {"team": true})
	var glow := float(opt.get("glow", 0.6))
	var rc: Color = gc(glow, K.ACID, K.ACID_D) if bool(opt.get("lit", false)) else K.BRONZE_L
	var lift := 0.0
	var pc := c
	var pj := func(p: Vector3) -> Vector3:
		var d := p - pc
		var q := Vector2(d.dot(u), d.dot(v))
		return pc + u * q.x + v * q.y + n * (surf_h(ol, th, q) + 0.012)
	if runes_n > 0 and K.HD:
		var gs := minf(0.2 * w, 0.17 * l)
		var side := 1.0 if (seed % 2 == 0) else -1.0
		var ux := (0.31 if not team else 0.33) * w * side
		for i in runes_n:
			var y := lerpf(-0.3, 0.12, (i + 0.5) / float(runes_n)) * l
			runes(pt, T, c + u * ux + v * y, u, v, n, gs, 1, seed * 7 + i, rc, gs * 0.13, pj)
		if not team and not sigil_on:   # a second column on the other side
			for i in maxi(1, runes_n - 1):
				var y := lerpf(-0.26, 0.04, (i + 0.5) / float(maxi(1, runes_n - 1))) * l
				runes(pt, T, c - u * ux + v * y, u, v, n, gs * 0.9, 1, seed * 7 + 40 + i, rc, gs * 0.12, pj)
	if sigil_on and K.HD:
		sigil(pt, T, c - v * 0.04 * l, u, v, n, 0.42 * minf(w, l), K.BRONZE_L, gc(glow, K.ACID, K.ACID_D), pj)
	# field emitter: a bronze stud under the plate with a venom-green node, facing the lattice (light in the gap)
	var e0 := c - n * th * 0.55
	var ed: Vector3 = -n
	if opt.has("emit"):
		ed = ((opt.emit as Vector3) - e0).normalized()
	var em := e0 + ed * 0.1
	var ep := M.part(S, 1, float(opt.get("bias", 0.0)) + 0.01)
	H.spike(ep, T, e0, em + ed * 0.06, 0.07 * maxf(1.0, th * 6.0), K.rp(K.BRONZE))
	if glow > 0.12:
		K.blob(ep, T, em + ed * 0.05, Vector3(0.06, 0.06, 0.06) * maxf(1.0, th * 6.0), K.rp(gc(glow, K.ACID, K.ACID_D)), 0.0, 0.0, 0.0, 6)
	return {"c": c, "u": u, "v": v, "n": n, "th": th, "top": c + n * th, "emit": em + ed * 0.08}


## H.shard_n plus the two missing top facets: H.shard joins each outline edge to one of two ridge points and leaves a
## diamond hole between them (wide plates show a dark window); shard_x closes it. Same arguments as H.shard_n.
static func shard_x(pt: Dictionary, T: Dictionary, c: Vector3, nrm: Vector3, axis: Vector3, ol: Array, th: float, ramp: Array, opt := {}) -> void:
	H.shard_n(pt, T, c, nrm, axis, ol, th, ramp, opt)
	var fr := pframe(nrm, axis)
	var u: Vector3 = fr[0]
	var v: Vector3 = fr[1]
	var n: Vector3 = fr[2]
	var vmin := 1e9
	var vmax := -1e9
	for o: Vector2 in ol:
		vmin = minf(vmin, o.y)
		vmax = maxf(vmax, o.y)
	var R0 := c + v * lerpf(vmin, vmax, 0.18) + n * th
	var R1 := c + v * lerpf(vmin, vmax, 0.78) + n * th
	var cnt := ol.size()
	var mid := lerpf(vmin, vmax, 0.48)
	for i in cnt:
		var a: Vector2 = ol[i]
		var b: Vector2 = ol[(i + 1) % cnt]
		var d: Vector2 = ol[(i + 2) % cnt]
		var lo1 := (a.y + b.y) * 0.5 < mid
		var lo2 := (b.y + d.y) * 0.5 < mid
		if lo1 != lo2:
			var pb := c + u * b.x + v * b.y + n * th * 0.35
			M.face(pt, T, [pb, R0, R1], c - n * th * 6.0, ramp, opt)


## Height of an H.shard top surface (outline ol, thickness th) above its centre plane at outline point q: the exact
## facet under q (edge points at 0.35 th, ridge points at th), so decals sit on the faceted face (vh2r decal depth test).
static func surf_h(ol: Array, th: float, q: Vector2) -> float:
	var vmin := 1e9
	var vmax := -1e9
	for o: Vector2 in ol:
		vmin = minf(vmin, o.y)
		vmax = maxf(vmax, o.y)
	var r0 := Vector2(0.0, lerpf(vmin, vmax, 0.18))
	var r1 := Vector2(0.0, lerpf(vmin, vmax, 0.78))
	var n := ol.size()
	for i in n:
		var a: Vector2 = ol[i]
		var b: Vector2 = ol[(i + 1) % n]
		var r := r0 if (a.y + b.y) * 0.5 < lerpf(vmin, vmax, 0.48) else r1
		var den := (b.y - r.y) * (a.x - r.x) + (r.x - b.x) * (a.y - r.y)
		if absf(den) < 1e-9:
			continue
		var wa := ((b.y - r.y) * (q.x - r.x) + (r.x - b.x) * (q.y - r.y)) / den
		var wb := ((r.y - a.y) * (q.x - r.x) + (a.x - r.x) * (q.y - r.y)) / den
		var wr := 1.0 - wa - wb
		if wa >= -0.001 and wb >= -0.001 and wr >= -0.001:
			return th * (0.35 * (wa + wb) + wr)
	# the band between the ridge points (closed by shard_x): triangles [switch vertex, r0, r1]
	for i in n:
		var a: Vector2 = ol[i]
		var b: Vector2 = ol[(i + 1) % n]
		var d: Vector2 = ol[(i + 2) % n]
		var mid := lerpf(vmin, vmax, 0.48)
		if ((a.y + b.y) * 0.5 < mid) == ((b.y + d.y) * 0.5 < mid):
			continue
		var den := (r0.y - r1.y) * (b.x - r1.x) + (r1.x - r0.x) * (b.y - r1.y)
		if absf(den) < 1e-9:
			continue
		var wb := ((r0.y - r1.y) * (q.x - r1.x) + (r1.x - r0.x) * (q.y - r1.y)) / den
		var w0 := ((r1.y - b.y) * (q.x - r1.x) + (b.x - r1.x) * (q.y - r1.y)) / den
		var w1 := 1.0 - wb - w0
		if wb >= -0.001 and w0 >= -0.001 and w1 >= -0.001:
			return th * (0.35 * wb + w0 + w1)
	return th * 0.6


## A thick decal stroke in a plate plane (n = facing for cull); proj (optional) lays each point onto the surface.
static func _stroke(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, lw: float, col: Color, n: Vector3, proj := Callable()) -> void:
	var d := b - a
	if d.length() < 0.0001:
		return
	var s := d.normalized().cross(n).normalized() * lw * 0.5
	if not proj.is_valid():
		M.dpoly(pt, T, [a + s, b + s, b - s, a - s], col, n)
		return
	var k := maxi(1, int(ceil(d.length() / 0.12)))
	for i in k:
		var p0 := a + d * (i / float(k))
		var p1 := a + d * ((i + 1) / float(k))
		M.dpoly(pt, T, [proj.call(p0 + s), proj.call(p1 + s), proj.call(p1 - s), proj.call(p0 - s)], col, n)


## Original invented Vhessar rune glyphs (MQ8; no real-world script): `count` glyphs in a row along u from c, each
## glyph size gs, built from a stem plus seeded strokes (hooks, chevrons, bars, a fang, a lozenge). Decals; lw width;
## proj (optional Callable(Vector3) -> Vector3) lays the points onto a faceted surface (plate() passes its own).
static func runes(pt: Dictionary, T: Dictionary, c: Vector3, u: Vector3, v: Vector3, n: Vector3, gs: float, count: int, seed: int, col: Color, lw: float, proj := Callable()) -> void:
	var prims := [
		[Vector2(0.0, 0.5), Vector2(-0.34, 0.24)], [Vector2(0.0, -0.5), Vector2(0.34, -0.26)], [Vector2(-0.34, 0.16), Vector2(0.0, 0.46), Vector2(0.34, 0.16)],
		[Vector2(-0.3, 0.0), Vector2(0.3, 0.0)], [Vector2(0.0, 0.06), Vector2(0.2, -0.14), Vector2(0.0, -0.34), Vector2(-0.2, -0.14), Vector2(0.0, 0.06)],
		[Vector2(0.14, 0.42), Vector2(0.32, -0.08), Vector2(0.1, -0.36)], [Vector2(-0.34, -0.46), Vector2(0.34, 0.08)],
		[Vector2(-0.3, -0.5), Vector2(-0.3, -0.2), Vector2(0.0, -0.32)], [Vector2(0.3, 0.5), Vector2(0.3, 0.18), Vector2(0.06, 0.24)]]
	for g in count:
		var gc0 := c + u * (g - (count - 1) * 0.5) * gs * 0.9
		var strokes: Array = [[Vector2(0.0, -0.5), Vector2(0.0, 0.5)]]
		var k0 := int(H.rnd(seed * 13 + g) * prims.size()) % prims.size()
		var k1 := (k0 + 1 + int(H.rnd(seed * 13 + g + 5) * (prims.size() - 1))) % prims.size()
		strokes.append(prims[k0])
		strokes.append(prims[k1])
		if H.rnd(seed * 17 + g) > 0.55:
			strokes.append(prims[(k1 + 3) % prims.size()])
		var flip := -1.0 if H.rnd(seed * 19 + g) > 0.5 else 1.0
		for st: Array in strokes:
			for i in st.size() - 1:
				var p0: Vector2 = st[i]
				var p1: Vector2 = st[i + 1]
				_stroke(pt, T, gc0 + u * p0.x * flip * gs * 0.8 + v * p0.y * gs, gc0 + u * p1.x * flip * gs * 0.8 + v * p1.y * gs, lw, col, n, proj)


## The coiled-serpent sigil (MQ8): a faceted lattice lozenge (lit) with a serpent coiled round it, hooded head on top.
## c centre, radius sz, coil colour col, lattice colour lat. Decals in the (u, v) plane.
static func sigil(pt: Dictionary, T: Dictionary, c: Vector3, u: Vector3, v: Vector3, n: Vector3, sz: float, col: Color, lat: Color, proj := Callable()) -> void:
	var J := func(p: Vector3) -> Vector3: return proj.call(p) if proj.is_valid() else p
	var P := func(x: float, y: float) -> Vector3: return c + u * x * sz + v * y * sz
	var dia := [P.call(0.0, 0.62), P.call(0.36, 0.0), P.call(0.0, -0.62), P.call(-0.36, 0.0)]
	M.dpoly(pt, T, dia.map(func(p): return J.call(p)), lat, n)
	_stroke(pt, T, P.call(0.0, 0.62), P.call(0.0, -0.62), sz * 0.05, DARK, n, proj)
	_stroke(pt, T, P.call(-0.36, 0.0), P.call(0.36, 0.0), sz * 0.05, DARK, n, proj)
	_stroke(pt, T, P.call(-0.18, 0.31), P.call(0.18, -0.31), sz * 0.04, DARK, n, proj)
	# the coil: 1.6 turns tightening upward, thick body tapering to the tail
	var prev := Vector3.ZERO
	var nseg := 40
	for i in nseg + 1:
		var t := i / float(nseg)
		var th := -PI * 0.5 + t * TAU * 1.6
		var rr := lerpf(0.9, 0.55, t)
		var p: Vector3 = P.call(cos(th) * rr * 0.95, sin(th) * rr * 0.55 + lerpf(-0.55, 0.45, t))
		if i > 0:
			_stroke(pt, T, prev, p, sz * lerpf(0.07, 0.2, t), col, n, proj)
		prev = p
	# hooded head at the top of the coil, facing the lattice
	var hd: Vector3 = prev
	M.dpoly(pt, T, [hd + (P.call(-0.28, 0.14) - c), hd + (P.call(0.04, 0.4) - c), hd + (P.call(0.3, 0.1) - c), hd + (P.call(0.02, -0.16) - c)].map(func(p): return J.call(p)), col, n)
	M.dpoly(pt, T, [hd + (P.call(0.12, 0.08) - c), hd + (P.call(-0.16, -0.06) - c), hd + (P.call(-0.12, -0.24) - c)].map(func(p): return J.call(p)), col, n)


## Faceted crystal: bipyramid from tip a to tip b, belt of `sides` at fraction bt with radius r (rot: belt twist).
static func crystal(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, r: float, sides: int, ramp: Array, opt := {}, bt := 0.5, rot := 0.0) -> void:
	var d := (b - a).normalized()
	var e1 := d.cross(Vector3(0, 0, 1))
	if e1.length() < 0.1:
		e1 = d.cross(Vector3(1, 0, 0))
	e1 = e1.normalized()
	var e2 := d.cross(e1).normalized()
	var m := a.lerp(b, bt)
	var belt: Array = []
	for i in sides:
		var an := rot + TAU * i / float(sides)
		belt.append(m + (e1 * cos(an) + e2 * sin(an)) * r)
	for i in sides:
		var p0: Vector3 = belt[i]
		var p1: Vector3 = belt[(i + 1) % sides]
		M.face(pt, T, [a, p0, p1], m, ramp, opt)
		M.face(pt, T, [b, p1, p0], m, ramp, opt)


## The crystal-lattice mind (MQ2): a central hexagonal crystal, a ring of satellite crystals (a geode), and an
## icosahedral cage of glowing struts with octahedral nodes: a grown circuit. size ~ cage radius (m); pulse 0..1 swells
## the nodes and the inner light; glow 0..1 lights it (dark below 0.12). opt: c (centre, default origin), spin (rad),
## crack 0..1 (death: crystals split apart, struts break), flick (int seed: disrupted stutter, some nodes dark),
## up (Vector3 main axis), floor (z clamp for every lattice point: death on the ground). Returns {c, nodes, tips}.
static func lattice(S: Array, T: Dictionary, size: float, pulse: float, glow: float, opt := {}) -> Dictionary:
	var c: Vector3 = opt.get("c", Vector3.ZERO)
	var spin := float(opt.get("spin", 0.0))
	var crack := float(opt.get("crack", 0.0))
	var flick := int(opt.get("flick", -1))
	var up: Vector3 = (opt.get("up", Vector3(0, 0, 1)) as Vector3).normalized()
	var pt := M.part(S, 1, 0.02)
	var lit := glow > 0.12
	var main: Array = K.rp(gc(glow, K.CRYSTAL, K.ACID_D, 0.25))
	var sat: Array = K.rp(gc(glow, K.ACID, K.ACID_D, 0.25))
	var dk: Array = K.rp(DARK)
	var gopt := {"glass": true} if lit else {}
	var bx := Basis(up, spin)
	var sx := up.cross(Vector3(1, 0, 0) if absf(up.x) < 0.9 else Vector3(0, 1, 0)).normalized()
	var sy := up.cross(sx).normalized()
	var fl := float(opt.get("floor", -1.0e9))
	var L := func(p: Vector3) -> Vector3:
		var q: Vector3 = c + bx * (sx * p.x + sy * p.y + up * p.z)
		q.z = maxf(q.z, fl)
		return q
	# central crystal (split in two halves on crack)
	var ch := size * (0.7 + 0.08 * pulse)
	var cr := size * 0.34
	if crack > 0.0:
		var off := size * 0.22 * crack
		crystal(pt, T, L.call(Vector3(off, 0, ch * 0.9 - off)), L.call(Vector3(off * 0.6, 0, 0.0)), cr * 0.9, 6, dk, {}, 0.45, 0.3)
		crystal(pt, T, L.call(Vector3(-off, 0, -0.1 * off)), L.call(Vector3(-off * 1.4, off, -ch + 0.4 * off)), cr * 0.85, 6, dk, {}, 0.4, 0.1)
	else:
		crystal(pt, T, L.call(Vector3(0, 0, ch)), L.call(Vector3(0, 0, -ch)), cr, 6, main, gopt, 0.52, 0.2)
		if lit and pulse > 0.0:   # inner light swelling inside the main crystal
			K.blob(pt, T, c, Vector3(1, 1, 1) * size * (0.12 + 0.1 * pulse), K.rp(K.ACID), 0.0, 0.0, 0.0, 6)
	# satellite crystals: a geode ring pointing outward
	var tips: Array = []
	var dirs := [Vector3(1, 0, 0.35), Vector3(0.5, 0.86, -0.3), Vector3(-0.5, 0.86, 0.4), Vector3(-1, 0, -0.25), Vector3(-0.5, -0.86, 0.38),
		Vector3(0.5, -0.86, -0.32), Vector3(0.2, 0.3, 0.95), Vector3(-0.15, -0.25, -0.95)]
	for i in dirs.size():
		var dd: Vector3 = (dirs[i] as Vector3).normalized()
		var r0 := size * 0.22 + size * 0.35 * crack * H.rnd(i + 3)
		var ln := size * (0.5 + 0.12 * H.rnd(i + 11)) * (1.0 + 0.15 * pulse)
		var a0: Vector3 = L.call(dd * r0)
		var b0: Vector3 = L.call(dd * (r0 + ln) + Vector3(0, 0, -0.5 * size * crack * crack))
		var dark_i := crack > 0.0 or (flick >= 0 and H.rnd(flick * 7 + i) < 0.45)
		crystal(pt, T, a0, b0, size * 0.13, 4 if i % 2 == 0 else 5, dk if dark_i else sat, {} if dark_i else gopt, 0.35, 0.4 * i)
		tips.append(b0)
	# icosahedral cage: 12 nodes, 30 struts
	var ph := (1.0 + sqrt(5.0)) * 0.5
	var iv: Array = []
	for s1: float in [-1.0, 1.0]:
		for s2: float in [-1.0, 1.0]:
			iv.append(Vector3(0, s1, s2 * ph))
			iv.append(Vector3(s1, s2 * ph, 0))
			iv.append(Vector3(s2 * ph, 0, s1))
	var R := size * (0.95 + 0.05 * pulse)
	var nodes: Array = []
	for i in iv.size():
		var p: Vector3 = (iv[i] as Vector3).normalized() * R * (1.0 + 0.5 * crack * H.rnd(i + 40))
		p += Vector3(0, 0, -size * 0.9 * crack * crack)
		nodes.append(L.call(p))
	var sp := M.part(S, 1, 0.025)
	var saved := K.DENS
	K.DENS = 1
	var strut: Array = K.rp(gc(glow, K.ACID, K.ACID_D, 0.25)) if crack == 0.0 else dk
	for i in iv.size():
		for k in range(i + 1, iv.size()):
			if (iv[i] as Vector3).distance_to(iv[k]) > 2.1:
				continue
			if crack > 0.0 and H.rnd(i * 31 + k) < 0.3 + 0.6 * crack:
				continue   # broken strut
			if flick >= 0 and H.rnd(flick * 11 + i * 31 + k) < 0.35:
				continue   # stutter: a strut's light gone
			var p0: Vector3 = nodes[i]
			var p1: Vector3 = nodes[k]
			K.tube(sp, T, [p0, p1], [Vector2(1, 1) * size * 0.03, Vector2(1, 1) * size * 0.03], Vector3(0, 0, 1),
				func(_t, _a): return strut, 4, 1, ({"glass": true, "caps": false} if lit and crack == 0.0 else {"caps": false}))
	K.DENS = saved
	for i in nodes.size():
		var p: Vector3 = nodes[i]
		var nr := size * (0.085 + 0.04 * pulse)
		var dark_n := crack > 0.0 or not lit or (flick >= 0 and H.rnd(flick * 5 + i) < 0.4)
		crystal(pt, T, p + up * nr * 1.3, p - up * nr * 1.3, nr, 4, dk if dark_n else K.rp(K.CRYSTAL), {} if dark_n else {"glass": true}, 0.5, 0.78)
	return {"c": c, "nodes": nodes, "tips": tips}


## Field arc (MQ3: green light between the plates): a jagged venom-light bolt from a to b. Effect (K.FX) unless
## opt.body. opt: r (0.03), amp (jag amplitude fraction, 0.12), n (segments, 6). Nothing below glow 0.12.
static func field_arc(S: Array, a: Vector3, b: Vector3, T: Dictionary, glow: float, seed: int, opt := {}) -> void:
	if glow <= 0.12 or not (K.FX or bool(opt.get("body", false))):
		return
	var pt := M.part(S, 1, 0.05)
	var d := b - a
	var L := d.length()
	if L < 0.05:
		return
	var e1 := d.cross(Vector3(0, 0, 1))
	if e1.length() < 0.01:
		e1 = d.cross(Vector3(1, 0, 0))
	e1 = e1.normalized()
	var e2 := d.normalized().cross(e1)
	var ns := int(opt.get("n", 6))
	var amp := float(opt.get("amp", 0.12)) * L
	var r := float(opt.get("r", 0.03))
	var ramp: Array = K.rp(gc(glow, K.ACID, K.ACID_D))
	var saved := K.DENS
	K.DENS = 1
	var prev := a
	for i in range(1, ns + 1):
		var t := i / float(ns)
		var p := a + d * t
		if i < ns:
			p += (e1 * (H.rnd(seed * 23 + i) - 0.5) + e2 * (H.rnd(seed * 29 + i) - 0.5)) * 2.0 * amp * sin(PI * t)
		K.tube(pt, T, [prev, p], [Vector2(r, r), Vector2(r, r) * 0.8], Vector3(0, 0, 1), func(_t, _a): return ramp, 4, 1, {"glass": true, "caps": false})
		prev = p
	K.DENS = saved


## Hover mark (MQ1: no ground contact, a ground shadow only): a broken venom-light field ring on the ground under c
## (z ignored), radii r (x, y) = the footprint. The cast shadow itself comes from the renderers (vh2r ground shadow,
## M.shadow in the sprite tools). The ring is an effect (K.FX). opt: yaw.
static func hover_shadow(S: Array, T: Dictionary, c: Vector3, r: Vector2, glow: float, opt := {}) -> void:
	var yaw := float(opt.get("yaw", 0.0))
	var ax := Vector3(cos(yaw), sin(yaw), 0)
	var ay := Vector3(-sin(yaw), cos(yaw), 0)
	var g := Vector3(c.x, c.y, 0.0)
	if K.FX and glow > 0.12:
		var gp := M.part(S, 0, -0.4)
		var ramp: Array = K.rp(gc(glow, K.ACID_D, DARK, 0.5))
		var r0 := 0.5
		var r1 := 0.53
		for i in 36:
			if i % 6 == 5:
				continue   # broken ring: field gaps
			var a0 := TAU * i / 36.0
			var a1 := TAU * (i + 1) / 36.0
			var q := [g + (ax * cos(a0) * r.x + ay * sin(a0) * r.y) * r0, g + (ax * cos(a1) * r.x + ay * sin(a1) * r.y) * r0,
				g + (ax * cos(a1) * r.x + ay * sin(a1) * r.y) * r1, g + (ax * cos(a0) * r.x + ay * sin(a0) * r.y) * r1]
			for k in 4:
				q[k] = (q[k] as Vector3) + Vector3(0, 0, 0.02)
			M.face(gp, T, q, g - Vector3(0, 0, 1), ramp, {"edge": false, "glass": true})


## Ion cannon (MQ5, heavy main gun): barrel from base along fwd, `length`, bore radius r; faceted breech shards,
## bronze ion-coil rings with venom-green bands, three forward muzzle prongs. opt: coils (5), glow, recoil (0..1).
## Returns {muzzle, dir}.
static func ion_cannon(S: Array, T: Dictionary, base: Vector3, fwd: Vector3, up: Vector3, length: float, r: float, opt := {}) -> Dictionary:
	var pt := M.part(S, 1, 0.03)
	fwd = fwd.normalized()
	var side := fwd.cross(up).normalized()
	var uu := side.cross(fwd).normalized()
	var glow := float(opt.get("glow", 0.6))
	var b0 := base - fwd * float(opt.get("recoil", 0.0)) * r * 2.0
	var mz := b0 + fwd * length
	K.tube(pt, T, [b0, b0.lerp(mz, 0.5), mz], [Vector2(r, r) * 1.15, Vector2(r, r), Vector2(r, r) * 0.85], uu, func(_t, _a): return K.rp(K.ALLOY_K), 10, 2)
	# breech: a faceted wedge of shards round the rear third
	for k in 4:
		var an := PI * 0.25 + PI * 0.5 * k
		var nn := side * cos(an) + uu * sin(an)
		shard_x(pt, T, b0 + fwd * length * 0.16 + nn * r * 1.45, nn, fwd, outline("blade", r * 2.6, length * 0.34, 300 + k), r * 0.5, K.rp(K.ALLOY if k % 2 == 0 else K.ALLOY_K))
	var nc := int(opt.get("coils", 5))
	var lit: Array = K.rp(gc(glow, K.ACID, K.ACID_D))
	for i in nc:
		var t := lerpf(0.36, 0.84, i / float(maxi(1, nc - 1)))
		var p := b0 + fwd * length * t
		K.tube(pt, T, [p - fwd * r * 0.45, p + fwd * r * 0.45], [Vector2(r, r) * 1.75, Vector2(r, r) * 1.75], uu, func(_t, _a): return K.rp(K.BRONZE), 8, 1)
		K.tube(pt, T, [p - fwd * r * 0.12, p + fwd * r * 0.12], [Vector2(r, r) * 1.86, Vector2(r, r) * 1.86], uu, func(_t, _a): return lit, 8, 1, {"glass": glow > 0.12})
	for k in 3:   # muzzle prongs
		var an := PI * 0.5 + TAU * k / 3.0
		var nn := side * cos(an) + uu * sin(an)
		H.spike(pt, T, mz - fwd * r * 2.5 + nn * r * 1.2, mz + fwd * r * 3.2 + nn * r * 0.55, r * 0.45, K.rp(K.BRONZE_L))
	if glow > 0.85:   # the bore blazes only when firing (never a lone glowing disc at rest)
		K.blob(pt, T, mz + fwd * r * 0.1, Vector3(r, r, r) * 0.7, lit, 0.0, 0.0, 0.0, 6)
	return {"muzzle": mz + fwd * r * 0.4, "dir": fwd}


## Ion turret (MQ5): bronze turret ring on `up`, a faceted mantlet of shards, twin barrels with glowing coils.
## size ~1 = a 1 m turret. opt: elev (rad, barrels up), glow. Returns {muzzles, dir}.
static func ion_turret(S: Array, T: Dictionary, base: Vector3, fwd: Vector3, up: Vector3, size := 1.0, opt := {}) -> Dictionary:
	var pt := M.part(S, 1, 0.04)
	var s := size
	up = up.normalized()
	fwd = (fwd - up * fwd.dot(up)).normalized()
	var side := fwd.cross(up).normalized()
	var glow := float(opt.get("glow", 0.6))
	K.tube(pt, T, [base, base + up * 0.16 * s], [Vector2(0.46, 0.46) * s, Vector2(0.42, 0.42) * s], fwd, func(_t, _a): return K.rp(K.BRONZE), 8, 1)
	var hc := base + up * 0.36 * s
	for sd: float in [-1.0, 1.0]:
		shard_x(pt, T, hc + side * sd * 0.27 * s, (side * sd + up * 0.55).normalized(), fwd, outline("slab", 0.42 * s, 1.0 * s, 310 + int(sd)), 0.08 * s, K.rp(K.ALLOY_K))
	shard_x(pt, T, hc + up * 0.2 * s - fwd * 0.1 * s, up + fwd * 0.2, fwd, outline("kite", 0.56 * s, 1.05 * s, 313), 0.09 * s, K.rp(K.ALLOY))
	var el := float(opt.get("elev", 0.0))
	var aim := (fwd * cos(el) + up * sin(el)).normalized()
	var lit: Array = K.rp(gc(glow, K.ACID, K.ACID_D))
	var mz: Array = []
	for sd: float in [-1.0, 1.0]:
		var b0 := hc + fwd * 0.3 * s + side * sd * 0.14 * s + up * 0.04 * s
		var b1 := b0 + aim * 1.05 * s
		K.tube(pt, T, [b0, b1], [Vector2(0.065, 0.065) * s, Vector2(0.055, 0.055) * s], up, func(_t, _a): return K.rp(K.ALLOY_K), 8, 1)
		for k in 2:
			var p := b0.lerp(b1, 0.35 + 0.3 * k)
			K.tube(pt, T, [p - aim * 0.05 * s, p + aim * 0.05 * s], [Vector2(0.11, 0.11) * s, Vector2(0.11, 0.11) * s], up, func(_t, _a): return lit, 8, 1, {"glass": glow > 0.12})
		K.tube(pt, T, [b1 - aim * 0.08 * s, b1 + aim * 0.02 * s], [Vector2(0.09, 0.09) * s, Vector2(0.09, 0.09) * s], up, func(_t, _a): return K.rp(K.BRONZE_L), 8, 1)
		mz.append(b1 + aim * 0.05 * s)
	return {"muzzles": mz, "dir": aim}


## Missile tubes (MQ5): rows x cols launch tubes (length, radius r) along fwd, bronze mouth rings, warheads with
## venom-green tips, faceted cheek shards either side. opt: fired (Array of spent tube indices), open 0..1 (cheeks
## swing out, wind-up), cheeks (bool, default true), back (bool: armoured breech plate), glow. Returns {tips, dir}.
static func missile_tubes(S: Array, T: Dictionary, base: Vector3, fwd: Vector3, up: Vector3, rows: int, cols: int, length: float, r: float, opt := {}) -> Dictionary:
	var pt := M.part(S, 1, 0.04)
	fwd = fwd.normalized()
	var side := fwd.cross(up).normalized()
	var uu := side.cross(fwd).normalized()
	var sp := r * 2.35
	var glow := float(opt.get("glow", 0.6))
	var fired: Array = opt.get("fired", [])
	var tips: Array = []
	var lift := uu * ((rows - 1) * 0.5 * sp + r * 1.2)
	for i in rows:
		for j in cols:
			var off := side * (j - (cols - 1) * 0.5) * sp + uu * (i - (rows - 1) * 0.5) * sp + lift
			var p0 := base + off - fwd * length * 0.5
			var p1 := p0 + fwd * length
			K.tube(pt, T, [p0, p1], [Vector2(r, r), Vector2(r, r)], uu, func(_t, _a): return K.rp(K.ALLOY_K), 8, 1)
			K.tube(pt, T, [p1 - fwd * r * 0.5, p1 + fwd * r * 0.1], [Vector2(r, r) * 1.18, Vector2(r, r) * 1.18], uu, func(_t, _a): return K.rp(K.BRONZE), 8, 1, {"caps": false})
			var idx := i * cols + j
			if not fired.has(idx):
				K.cone(pt, T, p1 - fwd * r * 0.2, p1 + fwd * r * 1.0, r * 0.82, K.rp(K.BRONZE_L), 6)
				K.cone(pt, T, p1 + fwd * r * 0.55, p1 + fwd * r * 1.25, r * 0.3, K.rp(gc(glow, K.ACID, K.ACID_D)), 4)
			tips.append(p1 + fwd * r * 1.3)
	var opn := float(opt.get("open", 0.0))
	for sd: float in ([-1.0, 1.0] if bool(opt.get("cheeks", true)) else []):
		var nn := (side * sd + fwd * 0.0).rotated(uu, -sd * 0.5 * opn).normalized()
		var cc := base + lift + side * sd * ((cols * 0.5) * sp + r * 0.35) - fwd * length * 0.12
		shard_x(pt, T, cc, nn, fwd + uu * 0.12, outline("blade", rows * sp + r * 1.4, length * 0.95, 320 + int(sd)), r * 0.55, K.rp(K.ALLOY))
	if bool(opt.get("back", false)):   # armoured breech plate over the rear ends
		var bw := cols * sp + r * 1.6
		var bh := rows * sp + r * 2.2
		var bc := base + lift + uu * r * 0.4
		shard_x(pt, T, bc - fwd * (length * 0.5 + r * 0.2), -fwd, uu, outline("scale", bw, bh + 0.3, 327), r * 0.6, K.rp(K.ALLOY_K))
		H.shard_n(pt, T, bc - fwd * (length * 0.5 + r * 0.1), -fwd, uu, outline("scale", bw + 0.12, bh + 0.42, 327), r * 0.3, K.rp(K.BRONZE))
	return {"tips": tips, "dir": fwd}


## Flak pod (MQ5, anti-air): a rotary cluster of `nb` short barrels round a drum inside 4 faceted shroud shards,
## bronze clamp ring. size ~1 = 1 m pod. opt: spin (rad), nb (6), glow. Returns {muzzles, dir}.
static func flak_pod(S: Array, T: Dictionary, base: Vector3, fwd: Vector3, up: Vector3, size := 1.0, opt := {}) -> Dictionary:
	var pt := M.part(S, 1, 0.04)
	var s := size
	fwd = fwd.normalized()
	var side := fwd.cross(up).normalized()
	var uu := side.cross(fwd).normalized()
	var glow := float(opt.get("glow", 0.6))
	K.tube(pt, T, [base, base + fwd * 0.55 * s], [Vector2(0.3, 0.3) * s, Vector2(0.27, 0.27) * s], uu, func(_t, _a): return K.rp(K.ALLOY_K), 8, 1)
	var nb := int(opt.get("nb", 6))
	var spn := float(opt.get("spin", 0.0))
	var mz: Array = []
	for i in nb:
		var an := spn + TAU * i / float(nb)
		var o := (side * cos(an) + uu * sin(an)) * 0.16 * s
		var b0 := base + fwd * 0.5 * s + o
		var b1 := b0 + fwd * 0.95 * s
		K.tube(pt, T, [b0, b1], [Vector2(0.045, 0.045) * s, Vector2(0.04, 0.04) * s], uu, func(_t, _a): return K.rp(K.ALLOY), 6, 1)
		mz.append(b1)
	var cl := base + fwd * 1.15 * s
	K.tube(pt, T, [cl - fwd * 0.06 * s, cl + fwd * 0.06 * s], [Vector2(0.26, 0.26) * s, Vector2(0.26, 0.26) * s], uu, func(_t, _a): return K.rp(K.BRONZE), 8, 1)
	K.tube(pt, T, [base + fwd * 0.56 * s, base + fwd * 0.62 * s], [Vector2(0.3, 0.3) * s, Vector2(0.3, 0.3) * s], uu, func(_t, _a): return K.rp(gc(glow, K.ACID, K.ACID_D)), 8, 1, {"glass": glow > 0.12})
	for k in 4:
		var an := PI * 0.25 + PI * 0.5 * k
		var nn := side * cos(an) + uu * sin(an)
		shard_x(pt, T, base + fwd * 0.45 * s + nn * 0.34 * s, nn, fwd, outline("blade", 0.3 * s, 0.95 * s, 330 + k), 0.05 * s, K.rp(K.ALLOY if k % 2 else K.ALLOY_K))
	return {"muzzles": mz, "dir": fwd}


## Ion beam (effect): a crystal-light core from a along dir, three crackling venom arcs spiralling round it, and a
## spiky muzzle bloom. opt: reserved.
static func beam(S: Array, T: Dictionary, a: Vector3, dir: Vector3, length: float, r: float, opt := {}) -> void:
	if not K.FX or length <= 0.0:
		return
	var pt := M.part(S, 1, 0.1)
	dir = dir.normalized()
	var b := a + dir * length
	var up := Vector3(0, 0, 1) if absf(dir.z) < 0.9 else Vector3(1, 0, 0)
	K.tube(pt, T, [a, a.lerp(b, 0.5), b], [Vector2(r, r), Vector2(r, r) * 0.85, Vector2(r, r) * 0.55], up, func(_t, _a): return K.rp(K.ACID), 8, 2, {"glass": true})
	# three venom arcs spiral round the core (crackling, not rings)
	var e1 := dir.cross(up).normalized()
	var e2 := dir.cross(e1).normalized()
	var ns := int(length / 0.45) + 2
	var arc: Array = K.rp(K.ACID)
	var saved := K.DENS
	K.DENS = 1
	for s3 in 3:
		var prev := a
		for i in range(1, ns + 1):
			var t := i / float(ns)
			var th := TAU * s3 / 3.0 + t * length * 1.1
			var rr := r * (2.6 - 0.8 * t) * (0.7 + 0.6 * H.rnd(s3 * 97 + i))
			var p := a + dir * length * t + (e1 * cos(th) + e2 * sin(th)) * rr
			K.tube(pt, T, [prev, p], [Vector2(r, r) * 0.2, Vector2(r, r) * 0.15], up, func(_t, _a): return arc, 4, 1, {"glass": true, "caps": false})
			prev = p
	K.DENS = saved
	muzzle_flash(S, T, a, dir, r * 4.0)


## Charge-up (effect, wind-up): an orb of venom light at p growing with t (0..1), motes and arcs drawn into it.
static func charge(S: Array, T: Dictionary, p: Vector3, size: float, t: float, seed := 0) -> void:
	if not K.FX or t <= 0.0:
		return
	var pt := M.part(S, 1, 0.12)
	K.blob(pt, T, p, Vector3(1, 1, 1) * size * (0.25 + 0.75 * t), K.rp(K.CRYSTAL), 0.0, 0.0, 0.0, 8)
	for i in 10:
		var an := TAU * i / 10.0 + t * 2.0
		var d := Vector3(cos(an), sin(an) * 0.6, sin(an * 1.7) * 0.7).normalized()
		var q := p + d * size * (1.4 + 2.6 * (1.0 - t))
		K.blob(pt, T, q, Vector3(1, 1, 1) * size * 0.13, K.rp(K.ACID), 0.0, 0.0, 0.0, 5)
		if i % 2 == 0:
			field_arc(S, q, p, T, 1.0, seed * 17 + i, {"r": size * 0.04, "amp": 0.18})


## Muzzle flash (effect): a spiky star of venom light at p along dir.
static func muzzle_flash(S: Array, T: Dictionary, p: Vector3, dir: Vector3, size: float) -> void:
	if not K.FX:
		return
	var pt := M.part(S, 1, 0.12)
	dir = dir.normalized()
	var e1 := dir.cross(Vector3(0, 0, 1))
	if e1.length() < 0.1:
		e1 = dir.cross(Vector3(1, 0, 0))
	e1 = e1.normalized()
	var e2 := dir.cross(e1)
	K.blob(pt, T, p + dir * size * 0.2, Vector3(1, 1, 1) * size * 0.35, K.rp(K.CRYSTAL), 0.0, 0.0, 0.0, 6)
	H.spike(pt, T, p, p + dir * size * 1.4, size * 0.2, K.rp(K.ACID))
	for i in 5:
		var an := TAU * i / 5.0 + 0.3
		H.spike(pt, T, p, p + (dir * 0.6 + (e1 * cos(an) + e2 * sin(an))).normalized() * size * 0.8, size * 0.12, K.rp(K.ACID))


## A missile in flight (effect): alloy body, bronze nose, venom exhaust and a fading trail behind (trail m).
static func missile(S: Array, T: Dictionary, p: Vector3, dir: Vector3, length: float, trail := 2.0) -> void:
	if not K.FX:
		return
	var pt := M.part(S, 1, 0.1)
	dir = dir.normalized()
	var r := length * 0.09
	var up := Vector3(0, 0, 1) if absf(dir.z) < 0.9 else Vector3(1, 0, 0)
	K.tube(pt, T, [p - dir * length, p - dir * length * 0.2], [Vector2(r, r), Vector2(r, r)], up, func(_t, _a): return K.rp(K.ALLOY_K), 6, 1)
	K.cone(pt, T, p - dir * length * 0.22, p, r, K.rp(K.BRONZE_L), 6)
	K.blob(pt, T, p - dir * length * 1.05, Vector3(1, 1, 1) * r * 1.6, K.rp(K.CRYSTAL), 0.0, 0.0, 0.0, 6)
	var n := 5
	for i in n:
		var t := (i + 1) / float(n)
		K.blob(pt, T, p - dir * (length * 1.1 + trail * t), Vector3(1, 1, 1) * r * (1.3 - 0.9 * t), K.rp(K.ACID if i < 2 else K.ACID_D), 0.0, 0.0, 0.0, 5)


## Field-failure sparks (effect, disrupted): short kinked streaks jumping off the given points.
static func sparks(S: Array, T: Dictionary, pts: Array, seed: int, amount: float) -> void:
	if not K.FX or amount <= 0.0:
		return
	var pt := M.part(S, 1, 0.12)
	var cnt := mini(pts.size(), int(3 + 9 * amount))
	for i in cnt:
		var p0: Vector3 = pts[(i * 7 + seed) % pts.size()]
		var d := Vector3(H.rnd(seed * 3 + i) - 0.5, H.rnd(seed * 5 + i) - 0.5, H.rnd(seed * 7 + i) * 0.6).normalized()
		var p1 := p0 + d * (0.35 + 0.4 * H.rnd(seed * 11 + i))
		var kink := p0.lerp(p1, 0.5) + Vector3(H.rnd(seed * 13 + i) - 0.5, H.rnd(seed * 17 + i) - 0.5, 0) * 0.3
		H.spike(pt, T, p0, kink, 0.06, K.rp(K.CRYSTAL if i % 2 else K.ACID))
		H.spike(pt, T, kink, p1, 0.05, K.rp(K.ACID))


## Death helper: where plate i (rest centre c, length l, thickness th) comes to rest on the ground, scattered away
## from `from` (xy) by `spread`; lying near-flat with a seeded tilt and yaw. Returns a pose [c, n, v].
static func fallen(c: Vector3, l: float, th: float, from: Vector3, i: int, seed: int, spread := 1.2) -> Array:
	var d := Vector3(c.x - from.x, c.y - from.y, 0.0)
	if d.length() < 0.1:
		d = Vector3(cos(i * 2.4), sin(i * 2.4), 0.0)
	d = d.normalized()
	var g := Vector3(c.x, c.y, 0.0) + d * spread * (0.4 + 0.8 * H.rnd(seed * 3 + i)) + Vector3(H.rnd(seed * 5 + i) - 0.5, H.rnd(seed * 7 + i) - 0.5, 0) * 0.6
	var tilt := 0.08 + 0.3 * H.rnd(seed * 11 + i)
	var yaw := TAU * H.rnd(seed * 13 + i)
	var v := Vector3(cos(yaw) * cos(tilt), sin(yaw) * cos(tilt), sin(tilt))
	var nn := Vector3(0, 0, 1) - v * v.z
	g.z = th * 0.6 + 0.8 * l * sin(tilt) + 0.16   # resting on its emitter stud
	return [g, nn.normalized(), v.normalized()]
