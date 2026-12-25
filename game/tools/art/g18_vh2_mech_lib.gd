extends RefCounted
## G18 Vhessar v2, M8: shared MECH library (builder b6) for the 4 legged AI mechs: Lattice Trooper (ai_trooper),
## Ravager (ai_ravager), Fang Stalker (ai_stalker), War Ziggurat (ai_ziggurat). Owner M8 interview (SPEC_v2, AQ1-AQ7):
## AQ1 grounded military mech style, super-advanced: riveted armour panels with panel breaks, hydraulic and actuator
## joints, cable bundles, vents, carved coiled-serpent sigils and glowing runes, glowing multi-lens sensor arrays, real
## weapons (missile racks, plasma cannons, gatling plasma, future assault rifles). AQ2 dark black-green armour, tarnished
## bronze trim and rivets, venom-green glow (never Machine grey / orange). AQ3 the armoured crystal-lattice core glimpsed
## through vents and rune-cut slits, flaring on attacks.
## FROZEN API (board fact mech_lib_frozen): only add functions; never change an existing signature.
## Convention: every point / direction argument and every returned point is in the local frame of the T passed in.
## Fine detail (rivets, panel-line decals, rune glyphs, sigils) only at K.HD (concept and @2x); silhouette, glow and team
## pieces always. Effects (muzzle flash, plasma bolts, core bloom, sparks) are gated by K.FX.
## Read-only helpers used: g18_vh2_ai_lib.gd (AL: shard_x, surf_h, pframe, runes, sigil, lattice, gc, charge, ...).
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")
const H = preload("res://tools/art/g18_vh2_hard.gd")
const AL = preload("res://tools/art/g18_vh2_ai_lib.gd")

const DARK := Color8(24, 38, 27)   # a dead light (EMP / death): near-black green, never Machine grey
const RECESS := Color8(20, 30, 23) # recesses, bores, seams: plain near-black green (not a skin colour: no scale cells)


## Venom light by glow level (lit above 0.3, dim to 0.12, dark below).
static func gl(glow: float) -> Color:
	return AL.gc(glow, K.ACID, K.ACID_D)


## Glass option for a light face: glows only while lit.
static func gopt(glow: float) -> Dictionary:
	return {"glass": true} if glow > 0.12 else {}


## Two unit vectors across dir (e1 horizontal-ish, e2 = dir x e1).
static func perp(dir: Vector3) -> Array:
	var d := dir.normalized()
	var e1 := d.cross(Vector3(0, 0, 1))
	if e1.length() < 0.1:
		e1 = d.cross(Vector3(1, 0, 0))
	e1 = e1.normalized()
	return [e1, d.cross(e1).normalized()]


## Panel outline (metres, centred, +v = the long axis): rect (chamfered corners), wedge (narrows toward +v), fang
## (pointed toward +v), hex, trap (narrow at -v). ch = chamfer as a fraction of the short side.
static func outline(kind: String, w: float, l: float, ch := 0.18) -> Array:
	var hw := w * 0.5
	var hl := l * 0.5
	var c := minf(w, l) * ch
	match kind:
		"wedge":
			return [Vector2(-hw, -hl + c), Vector2(-hw + c, -hl), Vector2(hw - c, -hl), Vector2(hw, -hl + c), Vector2(hw * 0.62, hl - c * 0.5),
				Vector2(hw * 0.62 - c, hl), Vector2(-hw * 0.62 + c, hl), Vector2(-hw * 0.62, hl - c * 0.5)]
		"fang":
			return [Vector2(-hw, -hl + c), Vector2(-hw + c, -hl), Vector2(hw - c, -hl), Vector2(hw, -hl + c), Vector2(hw * 0.82, hl * 0.3),
				Vector2(0.0, hl), Vector2(-hw * 0.82, hl * 0.3)]
		"hex":
			return [Vector2(-hw, -hl * 0.5), Vector2(0.0, -hl), Vector2(hw, -hl * 0.5), Vector2(hw, hl * 0.5), Vector2(0.0, hl), Vector2(-hw, hl * 0.5)]
		"trap":
			return [Vector2(-hw * 0.68, -hl), Vector2(hw * 0.68, -hl), Vector2(hw, -hl + c), Vector2(hw, hl - c), Vector2(hw - c, hl),
				Vector2(-hw + c, hl), Vector2(-hw, hl - c), Vector2(-hw, -hl + c)]
	return [Vector2(-hw, -hl + c), Vector2(-hw + c, -hl), Vector2(hw - c, -hl), Vector2(hw, -hl + c), Vector2(hw, hl - c),
		Vector2(hw - c, hl), Vector2(-hw + c, hl), Vector2(-hw, hl - c)]


## Convex outline clipped to the band v0 <= y <= v1.
static func clip_v(ol: Array, v0: float, v1: float) -> Array:
	var out: Array = ol
	for side in 2:
		var lim := v0 if side == 0 else v1
		var src: Array = out
		out = []
		var cnt := src.size()
		for i in cnt:
			var a: Vector2 = src[i]
			var b: Vector2 = src[(i + 1) % cnt]
			var ina := (a.y >= lim) if side == 0 else (a.y <= lim)
			var inb := (b.y >= lim) if side == 0 else (b.y <= lim)
			if ina:
				out.append(a)
			if ina != inb:
				out.append(a.lerp(b, (lim - a.y) / (b.y - a.y)))
	return out


## A thick decal stroke a -> b in a surface (n = facing for cull); proj (optional) lays points onto the surface.
static func stroke(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, lw: float, col: Color, n: Vector3, proj := Callable()) -> void:
	var d := b - a
	if d.length() < 0.0001:
		return
	var s := d.normalized().cross(n).normalized() * lw * 0.5
	var k := 1 if not proj.is_valid() else maxi(1, int(ceil(d.length() / 0.1)))
	for i in k:
		var p0 := a + d * (i / float(k))
		var p1 := a + d * ((i + 1) / float(k))
		var q: Array = [p0 + s, p1 + s, p1 - s, p0 - s]
		if proj.is_valid():
			q = q.map(func(p): return proj.call(p))
		M.dpoly(pt, T, q, col, n)


## Bronze rivets (real geometry): a low 6-sided stud of radius r at each point, axis n.
static func rivets(S: Array, T: Dictionary, pts: Array, n: Vector3, r: float, bias := 0.0) -> void:
	var pt := M.part(S, 1, bias + 0.01)
	for p: Vector3 in pts:
		M.cyl(pt, T, p + n * r * 0.2, n, r, r * 0.35, 6, K.rp(K.BRONZE_L))


## Armour panel (AQ1 rivets and panels): a faceted plate (AL.shard_x) split into `split` pieces with real gaps (panel
## breaks) over a backing lip (bronze when rim > 0, so the seams show bronze), bronze rivets along both long edges, panel-
## line decals, and optional glowing rune row (AQ1 glowing runes), coiled-serpent sigil (AQ1 carved sigils) and team
## enamel inset. c centre, nrm outward normal, axis long axis (+v), w x l, th thickness.
## opt: col (K.ALLOY_K), kind ("rect"), ch, split (1), rim (bronze lip m, 0), rivets (per long edge, 3; 0 none), rr
## (rivet radius), runes (glyph count, 0), lit (true: runes glow green; false: bronze), glow (0.7), rune_at (Vector2
## fraction of (w, l), default (0, -0.18)), sigil (bool), sig_at (Vector2 fraction, (0, 0.12)), sig_k (sigil size
## fraction, 0.36), team (bool), team_k (Vector2 inset fraction, (0.6, 0.55)), team_at (Vector2 fraction, (0, 0)), seed, bias.
## Returns {c, u, v, n, th, ol, top (ridge point), pj (Callable surface projector)}.
static func panel(S: Array, T: Dictionary, c: Vector3, nrm: Vector3, axis: Vector3, w: float, l: float, th: float, opt := {}) -> Dictionary:
	var fr: Array = AL.pframe(nrm, axis)
	var u: Vector3 = fr[0]
	var v: Vector3 = fr[1]
	var n: Vector3 = fr[2]
	var ol: Array = outline(String(opt.get("kind", "rect")), w, l, float(opt.get("ch", 0.18)))
	var bias := float(opt.get("bias", 0.0))
	var pt := M.part(S, 1, bias)
	var col: Color = opt.get("col", K.ALLOY_K)
	var split := maxi(1, int(opt.get("split", 1)))
	if not K.HD:
		split = mini(split, 2)
	var pieces: Array = []
	if split == 1:
		pieces.append(ol)
	else:
		var gap := clampf(0.025 * l, 0.008, 0.06)
		for i in split:
			var v0 := -0.5 * l + l * i / float(split) + (gap * 0.5 if i > 0 else -0.1 * l)
			var v1 := -0.5 * l + l * (i + 1) / float(split) - (gap * 0.5 if i < split - 1 else -0.1 * l)
			var pc := clip_v(ol, v0, v1)
			if pc.size() >= 3:
				pieces.append(pc)
	for pc: Array in pieces:
		AL.shard_x(pt, T, c, n, v, pc, th, K.rp(col))
	var rim := float(opt.get("rim", 0.0))
	if rim > 0.0 or split > 1:
		var ob: Array = []
		var rr := maxf(rim, 0.0)
		for q: Vector2 in ol:
			ob.append(Vector2(q.x * (1.0 + 2.0 * rr / w), q.y * (1.0 + 2.0 * rr / l)))
		H.shard_n(pt, T, c - n * th * 0.2, n, v, ob, th * 0.55, K.rp(K.BRONZE if rim > 0.0 else RECESS))
	var pp: Array = pieces
	var pj := func(p: Vector3) -> Vector3:
		var d := p - c
		var q := Vector2(d.dot(u), d.dot(v))
		var hh := th * 0.6
		for pc: Array in pp:
			var lo := 1e9
			var hi := -1e9
			for o: Vector2 in pc:
				lo = minf(lo, o.y)
				hi = maxf(hi, o.y)
			if q.y >= lo - 0.001 and q.y <= hi + 0.001:
				hh = AL.surf_h(pc, th, q)
				break
		return c + u * q.x + v * q.y + n * (hh + 0.004 + 0.06 * th)
	var glow := float(opt.get("glow", 0.7))
	if bool(opt.get("team", false)):   # enamel inset on the ridge (team colour, K.CLOTH)
		var tk: Vector2 = opt.get("team_k", Vector2(0.6, 0.55))
		var ta: Vector2 = opt.get("team_at", Vector2.ZERO)
		var tc := c + u * ta.x * w + v * ta.y * l
		var io: Array = outline(String(opt.get("kind", "rect")), w * tk.x, l * tk.y, 0.25)
		var hc: Vector3 = pj.call(tc)
		AL.shard_x(pt, T, hc - n * th * 0.25, n, v, io, th * 0.45, K.rp(K.CLOTH), {"team": true})
	if K.HD:
		var dp := M.part(S, 1, bias + 0.005)
		# panel lines: a recessed line across each piece and one down the long axis
		for i in int(opt.get("lines", 1)):
			var y := lerpf(-0.32, 0.3, (i + 0.5) / float(maxi(1, int(opt.get("lines", 1))))) * l
			stroke(dp, T, c + u * (-0.42 * w) + v * y, c + u * (0.42 * w) + v * y, maxf(0.006, 0.012 * w), RECESS, n, pj)
		var nrv := int(opt.get("rivets", 3))
		if nrv > 0:
			var rr := float(opt.get("rr", clampf(0.045 * minf(w, l), 0.012, 0.07)))
			var pts: Array = []
			for sd: float in [-1.0, 1.0]:
				for i in nrv:
					var y := lerpf(-0.38, 0.38, (i + 0.5) / float(nrv)) * l
					var x := sd * 0.4 * w
					if String(opt.get("kind", "rect")) == "fang" or String(opt.get("kind", "rect")) == "wedge":
						x *= lerpf(1.0, 0.55, clampf(y / l + 0.5, 0.0, 1.0))
					pts.append(pj.call(c + u * x + v * y) - n * 0.004)
			rivets(S, T, pts, n, rr, bias)
		var nr := int(opt.get("runes", 0))
		if nr > 0:
			var ra: Vector2 = opt.get("rune_at", Vector2(0.0, -0.18))
			var rcol: Color = gl(glow) if bool(opt.get("lit", true)) else K.BRONZE_L
			var gs := minf(0.22 * w, 0.5 * l / float(nr))
			var rc := c + u * ra.x * w + v * ra.y * l
			AL.runes(dp, T, rc, u, v, n, gs, nr, int(opt.get("seed", 0)), rcol, gs * 0.14, pj)
			stroke(dp, T, rc - u * (nr * 0.5 * gs * 0.9 + 0.02) - v * gs * 0.62, rc + u * (nr * 0.5 * gs * 0.9 + 0.02) - v * gs * 0.62, gs * 0.1, rcol, n, pj)
		if bool(opt.get("sigil", false)):
			var sa: Vector2 = opt.get("sig_at", Vector2(0.0, 0.12))
			AL.sigil(dp, T, c + u * sa.x * w + v * sa.y * l, u, v, n, float(opt.get("sig_k", 0.36)) * minf(w, l), K.BRONZE_L, gl(glow), pj)
	return {"c": c, "u": u, "v": v, "n": n, "th": th, "ol": ol, "top": c + n * th, "pj": pj}


## Glowing rune line (AQ1 glowing runes): a lit groove from a to b on a surface with normal n, glyphs along it at HD.
## Always drawn (it must read at 1x); glyph count n_g, width lw.
static func rune_line(S: Array, T: Dictionary, a: Vector3, b: Vector3, n: Vector3, lw: float, glow: float, n_g := 0, seed := 0) -> void:
	var pt := M.part(S, 1, 0.02)
	var col := gl(glow)
	stroke(pt, T, a, b, lw * (1.0 if K.HD else 2.0), col, n)
	if n_g > 0 and K.HD:
		var d := (b - a)
		var u := d.normalized()
		var v := n.cross(u).normalized()
		var gs := minf(d.length() / (n_g + 1.0), lw * 7.0)
		AL.runes(pt, T, (a + b) * 0.5 + v * gs * 0.75, u, v, n, gs, n_g, seed, col, gs * 0.14)


## Angular armoured sleeve from a to b (AQ1: armour, never a smooth tube): a 5-sided faceted prism with a raised keel
## toward `up` (dorsal) and a flat belly, bevelled ends; r0 / r1 = Vector2(half-width, half-height) at a / b.
## opt: col (K.ALLOY), keel (0.3), bev (0.12 end bevel fraction), bias. Returns {mid, side, dors}.
static func shell(S: Array, T: Dictionary, a: Vector3, b: Vector3, up: Vector3, r0: Vector2, r1: Vector2, opt := {}) -> Dictionary:
	var pt := M.part(S, 1, float(opt.get("bias", 0.0)))
	var col: Color = opt.get("col", K.ALLOY)
	var tg := (b - a).normalized()
	var side := tg.cross(up)
	if side.length() < 0.01:
		side = tg.cross(Vector3(1, 0, 0))
	side = side.normalized()
	var dors := side.cross(tg).normalized()
	var kl := float(opt.get("keel", 0.3))
	var sec := [Vector2(0.0, 1.0 + kl), Vector2(1.0, 0.38), Vector2(0.78, -1.0), Vector2(-0.78, -1.0), Vector2(-1.0, 0.38)]
	var bev := float(opt.get("bev", 0.12))
	var L := a.distance_to(b)
	var rings: Array = []
	var cents: Array = []
	for st: Array in [[0.0, 0.8], [bev, 1.0], [1.0 - bev, 1.0], [1.0, 0.8]]:
		var t: float = st[0]
		var s: float = st[1]
		var rr: Vector2 = r0.lerp(r1, t) * s
		var cc := a + tg * L * t
		var ring: Array = []
		for q: Vector2 in sec:
			ring.append(cc + side * q.x * rr.x + dors * q.y * rr.y)
		rings.append(ring)
		cents.append(cc)
	var ramp: Array = K.rp(col)
	for i in 3:
		var cc: Vector3 = ((cents[i] as Vector3) + (cents[i + 1] as Vector3)) * 0.5
		for k in sec.size():
			var k2 := (k + 1) % sec.size()
			M.face(pt, T, [rings[i][k], rings[i + 1][k], rings[i + 1][k2], rings[i][k2]], cc, ramp)
	M.face(pt, T, rings[0], cents[1], ramp)
	M.face(pt, T, rings[3], cents[2], ramp)
	return {"mid": (a + b) * 0.5, "side": side, "dors": dors, "tg": tg}


## Actuator joint (AQ1): an alloy drum on axis ax (radius r, half-width hw), bronze rings at both faces, a hex bolt cap
## and a venom-green core light on each face (glow). opt: bias.
static func actuator(S: Array, T: Dictionary, c: Vector3, ax: Vector3, r: float, hw: float, glow := 0.7, opt := {}) -> void:
	var pt := M.part(S, 1, float(opt.get("bias", 0.0)))
	ax = ax.normalized()
	M.cyl(pt, T, c, ax, r, hw, 8, K.rp(K.ALLOY_K))
	for sd: float in [-1.0, 1.0]:
		M.cyl(pt, T, c + ax * sd * hw * 0.82, ax, r * 1.1, hw * 0.2, 8, K.rp(K.BRONZE))
		M.cyl(pt, T, c + ax * sd * (hw + r * 0.07), ax, r * 0.52, r * 0.09, 6, K.rp(K.BRONZE_L))
		M.cyl(pt, T, c + ax * sd * (hw + r * 0.17), ax, r * 0.22, r * 0.05, 6, K.rp(gl(glow)), gopt(glow))


## Hydraulic piston (AQ1) from a to b: hex sleeve (radius r) over the first 55 %, a bright bronze rod (0.5 r) to b, bronze
## collars, eye mounts at both ends.
static func piston(S: Array, T: Dictionary, a: Vector3, b: Vector3, r: float, opt := {}) -> void:
	var pt := M.part(S, 1, float(opt.get("bias", 0.0)))
	var d := b - a
	var L := d.length()
	if L < 0.001:
		return
	var ax := d / L
	var sl := L * float(opt.get("sleeve", 0.55))
	M.cyl(pt, T, a + ax * sl * 0.5, ax, r, sl * 0.5, 6, K.rp(K.ALLOY_K))
	M.cyl(pt, T, a + ax * sl, ax, r * 1.18, r * 0.35, 6, K.rp(K.BRONZE))
	M.cyl(pt, T, a + ax * (sl + (L - sl) * 0.5), ax, r * 0.5, (L - sl) * 0.5, 6, K.rp(K.BRONZE_L))
	var e: Array = perp(ax)
	for p: Vector3 in [a, b]:
		M.cyl(pt, T, p, e[0], r * 1.05, r * 0.6, 6, K.rp(K.BRONZE))


## Cable bundle (AQ1): n cables from a to b, fanned across `side` by spacing r*2.3, sagging by sag (m) toward -up;
## bronze clamp bands at 1/3 and 2/3. opt: twist (0.6), bias.
static func cables(S: Array, T: Dictionary, a: Vector3, b: Vector3, n: int, r: float, sag: float, up := Vector3(0, 0, 1), opt := {}) -> void:
	var pt := M.part(S, 1, float(opt.get("bias", 0.0)))
	var d := (b - a)
	var side := d.cross(up)
	if side.length() < 0.001:
		side = d.cross(Vector3(1, 0, 0))
	side = side.normalized()
	var tw := float(opt.get("twist", 0.6))
	var saved := K.DENS
	K.DENS = 1
	for i in n:
		var o := (i - (n - 1) * 0.5) * r * 2.3
		var nodes: Array = []
		var rad: Array = []
		for j in 5:
			var t := j / 4.0
			var oo := o * (1.0 + tw * sin(PI * t) * (1.0 if i % 2 == 0 else -0.6))
			nodes.append(a.lerp(b, t) + side * oo - up * sag * 4.0 * t * (1.0 - t) * (1.0 + 0.15 * i))
			rad.append(Vector2(r, r))
		K.tube(pt, T, nodes, rad, up, K.flat_col(K.CABLE), 6, 2, {"caps": false})
	for t: float in [0.33, 0.67]:
		var cc := a.lerp(b, t) - up * sag * 4.0 * t * (1.0 - t)
		M.cyl(pt, T, cc, d.normalized(), r * (1.3 + n * 1.2), r * 0.9, 6, K.rp(K.BRONZE))
	K.DENS = saved


## Vent grille (AQ1 vents, AQ3 the core glimpsed): a bronze-framed recess (centre c, outward nrm, long axis axis, w x l)
## with `slats` angled louvre blades across it and a glow plate behind (lit by glow). open 0..1 swings the louvres open
## (attack wind-up: more light shows). opt: slats (4), glow (0.7), open (0), col (K.ALLOY_K), frame (true), bias.
static func vent(S: Array, T: Dictionary, c: Vector3, nrm: Vector3, axis: Vector3, w: float, l: float, opt := {}) -> void:
	var fr: Array = AL.pframe(nrm, axis)
	var u: Vector3 = fr[0]
	var v: Vector3 = fr[1]
	var n: Vector3 = fr[2]
	var pt := M.part(S, 1, float(opt.get("bias", 0.0)))
	var glow := float(opt.get("glow", 0.7))
	var op := float(opt.get("open", 0.0)) if K.HD else maxf(0.7, float(opt.get("open", 0.0)))
	var col: Color = opt.get("col", K.ALLOY_K)
	# glow plate behind the louvres
	var hw := w * 0.5
	var hl := l * 0.5
	M.face(pt, T, [c - n * 0.01 + u * hw + v * hl, c - n * 0.01 - u * hw + v * hl, c - n * 0.01 - u * hw - v * hl, c - n * 0.01 + u * hw - v * hl],
		c - n, K.rp(gl(glow) if glow > 0.12 else DARK), gopt(glow).merged({"edge": false}))
	if bool(opt.get("frame", true)):
		var fw := minf(w, l) * 0.14
		for e: Array in [[Vector3.ZERO, hl, true], [Vector3.ZERO, -hl, true], [Vector3.ONE, hw, false], [Vector3.ONE, -hw, false]]:
			var along_u: bool = e[2]
			var off: float = e[1]
			var cc := c + (v * off if along_u else u * off) + n * 0.01
			var ln := (w + fw) if along_u else (l + fw)
			var ax := u if along_u else v
			H.shard_n(pt, T, cc, n, ax, [Vector2(-fw * 0.5, -ln * 0.5), Vector2(fw * 0.5, -ln * 0.5), Vector2(fw * 0.5, ln * 0.5), Vector2(-fw * 0.5, ln * 0.5)],
				fw * 0.6, K.rp(K.BRONZE))
	var ns := int(opt.get("slats", 4))
	for i in ns:
		var y := -hl + l * (i + 0.5) / float(ns)
		var tilt := lerpf(0.5, 1.25, op)
		var sn := (n * cos(tilt) + v * sin(tilt)).normalized()
		var sh := l / float(ns) * 0.5
		H.shard_n(pt, T, c + v * y + n * 0.005, sn, u, [Vector2(-sh, -hw * 0.94), Vector2(sh, -hw * 0.94), Vector2(sh, hw * 0.94), Vector2(-sh, hw * 0.94)],
			sh * 0.25, K.rp(col))


## Sensor array (AQ1 glowing sensor array; M8 rule 2: 3+ lenses and slits, never one eye) on a face plane: centre c,
## looking along fwd, `up` = the plane's up; size = array width (m). layout: "face" (android: 2 large lenses, 4 small in
## a V, 2 cheek slits, a brow slit), "cluster" (8 lenses in a predatory double row, 2 slits), "turret" (3 lenses in a
## triangle + 2 slits). opt: glow, flick (int >= 0: disrupted, some lenses dark), bias.
## Returns {lenses: Array of lens points, slits: Array}.
static func sensor_array(S: Array, T: Dictionary, c: Vector3, fwd: Vector3, up: Vector3, size: float, layout := "face", opt := {}) -> Dictionary:
	var f := fwd.normalized()
	var e1 := up.cross(f).normalized()   # across (left)
	var e2 := f.cross(e1).normalized()   # up in the plane
	var glow := float(opt.get("glow", 0.8))
	var flick := int(opt.get("flick", -1))
	var pt := M.part(S, 1, float(opt.get("bias", 0.0)) + 0.02)
	var L: Array = []   # [x, y, r] in units of size
	var SL: Array = []  # slits [x, y, len, angle]
	match layout:
		"face":
			L = [[0.2, 0.06, 0.13], [-0.2, 0.06, 0.13], [0.39, 0.16, 0.07], [-0.39, 0.16, 0.07], [0.1, -0.2, 0.075], [-0.1, -0.2, 0.075],
				[0.0, 0.3, 0.06]]
			SL = [[0.36, -0.12, 0.22, -0.55], [-0.36, -0.12, 0.22, 0.55]]
		"cluster":
			L = [[0.16, 0.04, 0.12], [-0.16, 0.04, 0.12], [0.4, 0.12, 0.09], [-0.4, 0.12, 0.09], [0.08, 0.28, 0.07], [-0.08, 0.28, 0.07],
				[0.3, -0.14, 0.06], [-0.3, -0.14, 0.06]]
			SL = [[0.0, -0.22, 0.3, 0.0], [0.0, 0.42, 0.24, 0.0]]
		_:
			L = [[0.17, 0.08, 0.11], [-0.17, 0.08, 0.11], [0.0, -0.16, 0.09]]
			SL = [[0.0, 0.3, 0.36, 0.0], [0.0, -0.36, 0.24, 0.0]]
	var lenses: Array = []
	var slits: Array = []
	for i in L.size():
		var q: Array = L[i]
		var p := c + e1 * float(q[0]) * size + e2 * float(q[1]) * size
		var r := float(q[2]) * size * (1.0 if K.HD else 1.4)
		var lit := glow > 0.12 and not (flick >= 0 and H.rnd(flick * 31 + i) < 0.55)
		var gg := glow if lit else 0.0
		M.cyl(pt, T, p + f * r * 0.15, f, r * 1.35, r * 0.32, 8, K.rp(K.BRONZE))          # bronze socket ring
		M.cyl(pt, T, p + f * r * 0.42, f, r * 1.0, r * 0.12, 8, K.rp(RECESS))          # dark iris
		M.cyl(pt, T, p + f * r * 0.56, f, r * 0.82, r * 0.06, 8, K.rp(K.CRYSTAL if lit else DARK), gopt(gg))   # lens glass
		M.cyl(pt, T, p + f * r * 0.66, f, r * 0.36, r * 0.05, 6, K.rp(K.ACID if lit else DARK), gopt(gg))     # hot centre
		lenses.append(p + f * r * 0.7)
	for i in SL.size():
		var q: Array = SL[i]
		var p := c + e1 * float(q[0]) * size + e2 * float(q[1]) * size
		var ln := float(q[2]) * size
		var an := float(q[3])
		var ax := (e1 * cos(an) + e2 * sin(an)).normalized()
		var lit := glow > 0.12 and not (flick >= 0 and H.rnd(flick * 37 + i + 50) < 0.5)
		var hw := 0.035 * size
		H.shard_n(pt, T, p, f, ax, [Vector2(-hw * 1.9, -ln * 0.58), Vector2(hw * 1.9, -ln * 0.58), Vector2(hw * 1.9, ln * 0.58), Vector2(-hw * 1.9, ln * 0.58)],
			hw * 1.2, K.rp(K.BRONZE))
		H.shard_n(pt, T, p + f * hw * 0.9, f, ax, [Vector2(-hw, -ln * 0.5), Vector2(hw, -ln * 0.5), Vector2(hw * 0.4, ln * 0.5), Vector2(-hw * 0.4, ln * 0.5)],
			hw * 0.5, K.rp(gl(glow) if lit else DARK), gopt(glow if lit else 0.0))
		slits.append(p + f * hw)
	return {"lenses": lenses, "slits": slits}


## Lattice core in a vented housing (AQ3): AL.lattice (cage radius 0.55 size) inside an armoured box of riveted panels
## with rune-cut glowing slits on the sides; the front is a louvre vent, so the lattice is glimpsed. flare 0..1 (attack
## wind-up): louvres open, glow rises, FX bloom at the vent. c centre, fwd (out through the vent), up; size = housing
## half-size (m). opt: glow (0.7), pulse (0.4), flare (0), spin, flick, crack (death), team (enamel on the top plate),
## open (louvres, default = flare), bias. Returns {c, vent (front point)}.
static func core(S: Array, T: Dictionary, c: Vector3, fwd: Vector3, up: Vector3, size: float, opt := {}) -> Dictionary:
	var f := fwd.normalized()
	var e1 := up.cross(f).normalized()
	var e2 := f.cross(e1).normalized()
	var glow := float(opt.get("glow", 0.7))
	var fl := float(opt.get("flare", 0.0))
	var g2 := clampf(glow + 0.3 * fl, 0.0, 1.0)
	var bias := float(opt.get("bias", 0.0))
	AL.lattice(S, T, size * 0.62 * (1.0 + 0.12 * fl), clampf(float(opt.get("pulse", 0.4)) + fl * 0.6, 0.0, 1.0), g2,
		{"c": c, "up": e2, "spin": float(opt.get("spin", 0.0)), "flick": int(opt.get("flick", -1)), "crack": float(opt.get("crack", 0.0))})
	var th := size * 0.16
	# housing: top, bottom, two cheeks, back (riveted panels); rune-cut slits glow on the cheeks
	panel(S, T, c + e2 * size * 0.95, e2, f, size * 2.0, size * 2.0, th, {"rivets": 2, "split": 2, "team": bool(opt.get("team", false)), "bias": bias, "kind": "trap"})
	panel(S, T, c - e2 * size * 0.95, -e2, f, size * 1.8, size * 1.9, th, {"rivets": 2, "bias": bias})
	for sd: float in [-1.0, 1.0]:
		var pn: Dictionary = panel(S, T, c + e1 * sd * size * 0.95, e1 * sd, f, size * 1.9, size * 1.9, th, {"rivets": 2, "bias": bias, "kind": "wedge"})
		var pc: Vector3 = pn.top
		var spt := M.part(S, 1, bias + 0.02)
		for k in 3:
			var a := pc + e2 * (k - 1) * size * 0.42 - f * size * 0.5 + e1 * sd * 0.004
			var b := pc + e2 * (k - 1) * size * 0.42 + f * size * 0.35 + e1 * sd * 0.004
			stroke(spt, T, a, b, size * 0.09, gl(g2), e1 * sd)
	panel(S, T, c - f * size * 0.95, -f, e2, size * 1.9, size * 1.9, th, {"rivets": 2, "bias": bias})
	vent(S, T, c + f * size * 0.98 - e2 * size * 0.38, f, e2, size * 1.7, size * 0.95, {"slats": 3, "glow": g2, "open": float(opt.get("open", fl)), "bias": bias + 0.01})
	# upper window: the lattice seen through three rune-cut bronze bars (AQ3 glimpsed)
	var wp := M.part(S, 1, bias + 0.015)
	for k in 3:
		var x := (k - 1) * size * 0.55
		H.shard_n(wp, T, c + f * size * 1.0 + e1 * x + e2 * size * 0.5, f, e2, [Vector2(-size * 0.07, -size * 0.42), Vector2(size * 0.07, -size * 0.42),
			Vector2(size * 0.05, size * 0.42), Vector2(-size * 0.05, size * 0.42)], size * 0.06, K.rp(K.BRONZE))
	H.shard_n(wp, T, c + f * size * 1.0 + e2 * size * 0.92, f, e1, [Vector2(-size * 0.07, -size * 0.95), Vector2(size * 0.07, -size * 0.95),
		Vector2(size * 0.07, size * 0.95), Vector2(-size * 0.07, size * 0.95)], size * 0.07, K.rp(K.BRONZE))
	if fl > 0.05 and K.FX:
		AL.charge(S, T, c + f * size * 1.3, size * 0.5, fl, int(opt.get("seed", 0)))
	return {"c": c, "vent": c + f * size * 1.1}


## Missile rack / pod (AQ1 missiles, rule 4 visible warheads): an armoured housing of riveted panels round rows x cols
## launch tubes with bronze mouth rings and venom-tipped warheads; a hinged armour hatch over the front swings up with
## open (0 shut .. 1 open: the wind-up). base = rear centre, fwd = launch direction, up = hatch hinge side.
## sz = Vector3(length, width, height). opt: fired (Array of spent tube indices), glow, team, sigil (on the hatch),
## runes (on the sides), seed, bias. Returns {tips, dir, mouth}.
static func missile_rack(S: Array, T: Dictionary, base: Vector3, fwd: Vector3, up: Vector3, rows: int, cols: int, sz: Vector3, opt := {}) -> Dictionary:
	var f := fwd.normalized()
	var e1 := up.cross(f).normalized()
	var e2 := f.cross(e1).normalized()
	var glow := float(opt.get("glow", 0.7))
	var op := float(opt.get("open", 0.0))
	var bias := float(opt.get("bias", 0.0))
	var fired: Array = opt.get("fired", [])
	var L := sz.x
	var Wd := sz.y
	var Ht := sz.z
	var c := base + f * L * 0.5
	var th := minf(Wd, Ht) * 0.08
	panel(S, T, c + e2 * Ht * 0.5, e2, f, Wd * 1.04, L, th, {"rivets": 3, "split": 2, "team": bool(opt.get("team", false)), "bias": bias, "lines": 1})
	panel(S, T, c - e2 * Ht * 0.5, -e2, f, Wd, L, th, {"rivets": 2, "bias": bias})
	for sd: float in [-1.0, 1.0]:
		panel(S, T, c + e1 * sd * Wd * 0.5, e1 * sd, f, Ht * 1.02, L, th, {"rivets": 3, "bias": bias, "runes": int(opt.get("runes", 2)), "glow": glow,
			"seed": int(opt.get("seed", 0)) + (1 if sd > 0 else 2), "rune_at": Vector2(0.0, 0.1)})
	panel(S, T, base, -f, e2, Wd, Ht, th, {"rivets": 2, "bias": bias})
	# tube block
	var pt := M.part(S, 1, bias + 0.01)
	var r := minf(Wd / cols, Ht / rows) * 0.36
	var tips: Array = []
	var face := base + f * L * 0.97
	M.face(pt, T, [face + e1 * Wd * 0.47 + e2 * Ht * 0.47, face - e1 * Wd * 0.47 + e2 * Ht * 0.47, face - e1 * Wd * 0.47 - e2 * Ht * 0.47,
		face + e1 * Wd * 0.47 - e2 * Ht * 0.47], c, K.rp(RECESS))
	for i in rows:
		for j in cols:
			var idx := i * cols + j
			var p := face + e1 * (j - (cols - 1) * 0.5) * (Wd / cols) + e2 * (i - (rows - 1) * 0.5) * (Ht / rows)
			M.cyl(pt, T, p + f * r * 0.15, f, r * 1.18, r * 0.25, 8, K.rp(K.BRONZE))
			M.cyl(pt, T, p + f * r * 0.3, f, r * 0.9, r * 0.12, 8, K.rp(RECESS))
			if not fired.has(idx):
				K.cone(pt, T, p + f * r * 0.2, p + f * r * 1.5, r * 0.72, K.rp(K.BRONZE_L), 6)
				K.cone(pt, T, p + f * r * 1.05, p + f * r * 1.65, r * 0.34, K.rp(gl(glow)), 6)
				tips.append(p + f * r * 1.6)
	# hinged hatch: hinge along the top front edge, swings up and back with open
	var hinge := base + f * L + e2 * Ht * 0.5
	var ang := op * 1.9
	var hv := (-e2 * cos(ang) + f * sin(ang)).normalized()   # from hinge down the hatch
	var hn := (f * cos(ang) + e2 * sin(ang)).normalized()
	var hc := hinge + hv * Ht * 0.52 + f * th * 0.8
	panel(S, T, hc, hn, -hv, Wd * 1.06, Ht * 1.04, th, {"rivets": 2, "bias": bias + 0.02, "sigil": bool(opt.get("sigil", false)), "glow": glow,
		"kind": "rect", "rim": th * 0.6})
	M.cyl(pt, T, hinge + f * th * 0.6, e1, th * 1.1, Wd * 0.5, 6, K.rp(K.BRONZE))
	return {"tips": tips, "dir": f, "mouth": face + f * r}


## Plasma cannon (AQ1, rule 4: coils and barrels): a faceted breech of panels, a hex barrel of `length` with `coils`
## bronze coil rings alternating with venom field bands, heat-sink fins on top, a slotted muzzle brake with three prongs.
## base = breech rear, fwd, up; r = bore radius. opt: coils (4), glow, charge 0..1 (wind-up: bands flare, FX orb at the
## muzzle), recoil 0..1 (barrel slides back), fins (true), team (enamel on the breech top), bias. Returns {muzzle, dir}.
static func plasma_cannon(S: Array, T: Dictionary, base: Vector3, fwd: Vector3, up: Vector3, length: float, r: float, opt := {}) -> Dictionary:
	var f := fwd.normalized()
	var e1 := up.cross(f).normalized()
	var e2 := f.cross(e1).normalized()
	var glow := float(opt.get("glow", 0.7))
	var chg := float(opt.get("charge", 0.0))
	var g2 := clampf(glow + 0.4 * chg, 0.0, 1.0)
	var bias := float(opt.get("bias", 0.0))
	var rc := float(opt.get("recoil", 0.0)) * length * 0.08
	var bl := length * 0.28
	var bc := base + f * bl * 0.5
	var bth := r * 0.35
	# breech: four riveted panels round a dark block
	var pt := M.part(S, 1, bias)
	M.cyl(pt, T, bc, f, r * 2.3, bl * 0.5, 6, K.rp(RECESS), {}, PI / 6.0)
	panel(S, T, bc + e2 * r * 2.15, e2, f, r * 4.0, bl * 1.05, bth, {"rivets": 3, "split": 2, "team": bool(opt.get("team", false)), "bias": bias, "runes": 2, "glow": g2, "seed": 4})
	for sd: float in [-1.0, 1.0]:
		panel(S, T, bc + e1 * sd * r * 2.05, e1 * sd, f, r * 3.4, bl, bth, {"rivets": 3, "bias": bias, "kind": "wedge"})
	panel(S, T, bc - e2 * r * 2.0, -e2, f, r * 3.2, bl * 0.95, bth, {"rivets": 2, "bias": bias})
	# barrel
	var b0 := base + f * (bl - rc)
	var b1 := base + f * (length - rc)
	var bp := M.part(S, 1, bias + 0.01)
	M.cyl(bp, T, (b0 + b1) * 0.5, f, r * 1.05, (length - bl) * 0.5, 6, K.rp(K.ALLOY_K), {}, PI / 6.0)
	var nc := int(opt.get("coils", 4))
	for i in nc:
		var t := lerpf(0.1, 0.72, i / float(maxi(1, nc - 1)))
		var p := b0.lerp(b1, t)
		M.cyl(bp, T, p, f, r * 1.62, (length - bl) * 0.035, 8, K.rp(K.BRONZE))
		M.cyl(bp, T, p + f * (length - bl) * 0.07, f, r * 1.4, (length - bl) * 0.022, 8, K.rp(gl(g2)), gopt(g2))
	if bool(opt.get("fins", true)):
		for i in 5:
			var p := b0.lerp(b1, lerpf(0.08, 0.62, i / 4.0)) + e2 * r * 1.3
			H.shard_n(bp, T, p, e1, f, [Vector2(-r * 0.32, 0.0), Vector2(r * 0.32, 0.0), Vector2(r * 0.18, r * 1.0), Vector2(-r * 0.2, r * 0.75)],
				r * 0.08, K.rp(K.ALLOY))
	# muzzle brake: a hex block with side slots (glow) and three prongs
	var mz := b1
	M.cyl(bp, T, mz, f, r * 1.7, r * 0.9, 6, K.rp(K.ALLOY), {}, PI / 6.0)
	for sd: float in [-1.0, 1.0]:
		for k in 2:
			stroke(bp, T, mz + e1 * sd * r * 1.62 - f * r * (0.5 - 0.6 * k), mz + e1 * sd * r * 1.62 - f * r * (0.5 - 0.6 * k) + e2 * r * 0.01,
				r * 0.5, gl(g2), e1 * sd)
	for k in 3:
		var an := TAU * k / 3.0 + PI * 0.5
		var off := (e1 * cos(an) + e2 * sin(an)) * r * 1.25
		H.spike(bp, T, mz + off + f * r * 0.6, mz + off * 0.75 + f * r * 3.0, r * 0.38, K.rp(K.BRONZE))
	if chg > 0.05 and K.FX:
		AL.charge(S, T, mz + f * r * 2.4, r * 2.2, chg, int(opt.get("seed", 0)))
	return {"muzzle": mz + f * r * 2.6, "dir": f}


## Gatling plasma (AQ1, AQ6): nb hex barrels round a drum on fwd, bronze clamp rings, a faceted shroud housing at the rear
## with a glowing power-cell feed, heat 0..1 (barrel tips and bands glow: spun up / firing). base = rear, size = barrel
## length (m), r = barrel-ring radius. opt: nb (6), spin (rad), heat, glow, team, bias. Returns {muzzle, dir, muzzles}.
static func gatling(S: Array, T: Dictionary, base: Vector3, fwd: Vector3, up: Vector3, size: float, r: float, opt := {}) -> Dictionary:
	var f := fwd.normalized()
	var e1 := up.cross(f).normalized()
	var e2 := f.cross(e1).normalized()
	var glow := float(opt.get("glow", 0.7))
	var heat := float(opt.get("heat", 0.0))
	var spin := float(opt.get("spin", 0.0))
	var bias := float(opt.get("bias", 0.0))
	var nb := int(opt.get("nb", 6))
	var hl := size * 0.4
	var hc := base + f * hl * 0.5
	# shroud housing
	panel(S, T, hc + e2 * r * 1.75, e2, f, r * 3.6, hl * 1.1, r * 0.3, {"rivets": 3, "split": 2, "team": bool(opt.get("team", false)), "bias": bias, "runes": 2, "glow": glow, "seed": 9})
	for sd: float in [-1.0, 1.0]:
		panel(S, T, hc + e1 * sd * r * 1.7, e1 * sd, f, r * 3.0, hl, r * 0.28, {"rivets": 2, "bias": bias, "kind": "wedge"})
	panel(S, T, hc - e2 * r * 1.6, -e2, f, r * 3.0, hl, r * 0.28, {"rivets": 2, "bias": bias})
	var pt := M.part(S, 1, bias + 0.01)
	M.cyl(pt, T, hc, f, r * 1.55, hl * 0.5, 8, K.rp(RECESS))
	# power-cell feed: a glass cell on the right of the housing
	M.cyl(pt, T, hc - e1 * r * 2.1 - e2 * r * 0.3, f, r * 0.45, hl * 0.35, 6, K.rp(gl(glow)), gopt(glow))
	# barrels + drum
	var d0 := base + f * hl
	var d1 := base + f * size
	M.cyl(pt, T, d0.lerp(d1, 0.1), f, r * 1.25, size * 0.06, 8, K.rp(K.BRONZE))
	M.cyl(pt, T, d0.lerp(d1, 0.55), f, r * 1.2, size * 0.035, 8, K.rp(K.BRONZE))
	M.cyl(pt, T, d0.lerp(d1, 0.95), f, r * 1.15, size * 0.04, 8, K.rp(K.BRONZE_L))
	var muzzles: Array = []
	var br := r * 0.27
	for i in nb:
		var an := spin + TAU * i / float(nb)
		var off := (e1 * cos(an) + e2 * sin(an)) * r * 0.78
		M.cyl(pt, T, (d0 + d1) * 0.5 + off, f, br, (size - hl) * 0.5, 6, K.rp(K.ALLOY_K))
		if heat > 0.05:
			M.cyl(pt, T, d1 + off - f * size * 0.06, f, br * 1.08, size * 0.05, 6, K.rp(gl(heat)), gopt(heat))
		muzzles.append(d1 + off)
	M.cyl(pt, T, d0.lerp(d1, 0.5), f, r * 0.35, (size - hl) * 0.5, 6, K.rp(K.BRONZE))
	return {"muzzle": d1, "dir": f, "muzzles": muzzles}


## Future assault rifle (AQ1, AQ4): angular receiver of panels, a vented barrel shroud, a plasma-cell magazine (glass,
## glows), a multi-lens optic (2 lenses + slit), skeletal stock, fore-grip, muzzle brake with prongs. grip = pistol-grip
## point (in the hand), fwd = barrel direction, up; size = overall length (m). opt: glow, heat 0..1 (shroud vents glow
## while firing), team (enamel stripe on the receiver), bias. Returns {muzzle, dir, fore (support-hand point)}.
static func rifle(S: Array, T: Dictionary, grip: Vector3, fwd: Vector3, up: Vector3, size: float, opt := {}) -> Dictionary:
	var f := fwd.normalized()
	var e1 := up.cross(f).normalized()
	var e2 := f.cross(e1).normalized()
	var glow := float(opt.get("glow", 0.7))
	var heat := float(opt.get("heat", 0.0))
	var bias := float(opt.get("bias", 0.04))
	var s := size
	var pt := M.part(S, 1, bias)
	var gun: Array = K.rp(K.ALLOY_K)
	var rcv: Array = K.rp(K.ALLOY_K)
	# receiver: a long angular body above the grip (from -0.12 s to +0.3 s along f)
	var rc := grip + e2 * s * 0.06 + f * s * 0.09
	shell(S, T, rc - f * s * 0.24, rc + f * s * 0.2, e2, Vector2(s * 0.035, s * 0.05), Vector2(s * 0.032, s * 0.042), {"col": K.ALLOY_K, "keel": 0.25, "bias": bias})
	panel(S, T, rc + e1 * s * 0.036, e1, f, s * 0.08, s * 0.3, s * 0.01, {"rivets": 3, "rr": s * 0.006, "runes": 3, "glow": glow, "seed": 11, "rune_at": Vector2(0.0, 0.05),
		"bias": bias + 0.01, "team": bool(opt.get("team", false)), "team_k": Vector2(0.35, 0.8), "team_at": Vector2(0.0, -0.05), "lines": 0})
	panel(S, T, rc - e1 * s * 0.036, -e1, f, s * 0.08, s * 0.3, s * 0.01, {"rivets": 3, "rr": s * 0.006, "bias": bias + 0.01, "team": bool(opt.get("team", false)),
		"team_k": Vector2(0.35, 0.8), "team_at": Vector2(0.0, -0.05), "lines": 1})
	# barrel shroud: a hex shroud with glowing vent slots and a bronze band, then the bare barrel and muzzle brake
	var s0 := rc + f * s * 0.2
	var s1 := rc + f * s * 0.5
	M.cyl(pt, T, (s0 + s1) * 0.5, f, s * 0.036, s * 0.15, 6, rcv, {}, PI / 6.0)
	for k in 4:
		var p := s0.lerp(s1, 0.18 + 0.2 * k)
		for sd: float in [-1.0, 1.0]:
			stroke(pt, T, p + e1 * sd * s * 0.034 - f * s * 0.025, p + e1 * sd * s * 0.034 + f * s * 0.025, s * 0.016, gl(maxf(heat, glow * 0.6)) if heat > 0.05 else RECESS, e1 * sd)
	M.cyl(pt, T, s0.lerp(s1, 0.04), f, s * 0.042, s * 0.012, 6, K.rp(K.BRONZE), {}, PI / 6.0)
	var b1 := rc + f * s * 0.6
	M.cyl(pt, T, (s1 + b1) * 0.5, f, s * 0.014, s * 0.05, 6, gun)
	M.cyl(pt, T, b1, f, s * 0.026, s * 0.03, 6, K.rp(K.BRONZE), {}, PI / 6.0)
	for k in 3:
		var an := TAU * k / 3.0 + PI * 0.5
		var off := (e1 * cos(an) + e2 * sin(an)) * s * 0.02
		H.spike(pt, T, b1 + off, b1 + off * 0.8 + f * s * 0.06, s * 0.008, K.rp(K.BRONZE))
	# plasma-cell magazine: angled glass cell in an alloy cage ahead of the grip
	var mg := grip + f * s * 0.13 - e2 * s * 0.02
	var md := (-e2 + f * 0.25).normalized()
	M.cyl(pt, T, mg + md * s * 0.06, md, s * 0.03, s * 0.065, 6, K.rp(gl(glow)), gopt(glow), PI / 6.0)
	for sd: float in [-1.0, 1.0]:
		M.cyl(pt, T, mg + md * s * 0.06 + e1 * sd * s * 0.026, md, s * 0.009, s * 0.07, 4, K.rp(K.BRONZE))
	# pistol grip and trigger guard
	M.cyl(pt, T, grip - e2 * s * 0.02, (-e2 - f * 0.3).normalized(), s * 0.02, s * 0.05, 4, gun)
	# fore-grip
	var fore := rc + f * s * 0.33 - e2 * s * 0.05
	M.cyl(pt, T, fore, e2, s * 0.018, s * 0.035, 6, gun)
	# stock: skeletal, two struts to a butt plate
	var st0 := rc - f * s * 0.24
	var bt := grip - f * s * 0.36 - e2 * s * 0.0
	shell(S, T, st0 + e2 * s * 0.01, bt + e2 * s * 0.0, e2, Vector2(s * 0.026, s * 0.04), Vector2(s * 0.024, s * 0.062), {"col": K.ALLOY, "keel": 0.2, "bias": bias})
	panel(S, T, bt - f * s * 0.012, -f, e2, s * 0.055, s * 0.15, s * 0.014, {"rivets": 0, "lines": 0, "bias": bias + 0.005, "col": K.ALLOY_K, "rim": s * 0.004})
	for sd: float in [-1.0, 1.0]:
		rune_line(S, T, st0.lerp(bt, 0.2) + e1 * sd * s * 0.027, st0.lerp(bt, 0.75) + e1 * sd * s * 0.026, e1 * sd, s * 0.008, glow)
	# top rail (bronze clamp teeth) and under-barrel plasma launcher
	shell(S, T, rc - f * s * 0.14 + e2 * s * 0.05, rc + f * s * 0.36 + e2 * s * 0.045, e2, Vector2(s * 0.014, s * 0.01), Vector2(s * 0.014, s * 0.01), {"col": K.ALLOY, "bias": bias})
	for k in 6:
		M.cyl(pt, T, rc + f * s * (-0.1 + 0.08 * k) + e2 * s * 0.058, e1, s * 0.006, s * 0.016, 4, K.rp(K.BRONZE))
	var ul := rc + f * s * 0.32 - e2 * s * 0.06
	M.cyl(pt, T, ul, f, s * 0.022, s * 0.09, 6, rcv, {}, PI / 6.0)
	M.cyl(pt, T, ul + f * s * 0.09, f, s * 0.026, s * 0.01, 6, K.rp(K.BRONZE), {}, PI / 6.0)
	M.cyl(pt, T, ul + f * s * 0.1, f, s * 0.012, s * 0.005, 6, K.rp(gl(glow)), gopt(glow))
	for k in 3:
		for sd: float in [-1.0, 1.0]:
			H.shard_n(pt, T, rc + f * s * (0.27 + 0.06 * k) + e1 * sd * s * 0.04 + e2 * s * 0.015, e1 * sd, (e2 + f * 0.4).normalized(),
				[Vector2(-s * 0.012, -s * 0.02), Vector2(s * 0.012, -s * 0.02), Vector2(s * 0.008, s * 0.035), Vector2(-s * 0.01, s * 0.03)], s * 0.004, K.rp(K.ALLOY))
	# optic: a short rail block with two lenses and a slit facing the rear (aim) and front
	var op := rc + e2 * s * 0.075 + f * s * 0.02
	M.cyl(pt, T, op, f, s * 0.024, s * 0.06, 6, rcv, {}, PI / 6.0)
	sensor_array(S, T, op + f * s * 0.06, f, e2, s * 0.06, "turret", {"glow": glow, "bias": bias})
	return {"muzzle": b1 + f * s * 0.07, "dir": f, "fore": fore}


## Clawed mech foot (rule 3): a faceted sole plate along fwd (length l), `toes` armoured toe plates fanned forward with
## bronze claw spikes, a rear spur claw, an ankle actuator above. p = sole centre on the ground (z of p = sole bottom).
## opt: toes (3), spread (0.5 rad), side (axis for the actuator, default fwd x up), glow, bias.
static func foot(S: Array, T: Dictionary, p: Vector3, fwd: Vector3, l: float, opt := {}) -> void:
	var f := Vector3(fwd.x, fwd.y, 0.0).normalized()
	var up := Vector3(0, 0, 1)
	var sd := up.cross(f).normalized()
	var bias := float(opt.get("bias", 0.0))
	var th := l * 0.16
	panel(S, T, p + up * th * 0.5, up, f, l * 0.62, l * 0.8, th, {"rivets": 2, "bias": bias, "kind": "wedge", "col": K.ALLOY_K})
	var nt := int(opt.get("toes", 3))
	var spr := float(opt.get("spread", 0.5))
	var pt := M.part(S, 1, bias + 0.01)
	for i in nt:
		var an := (i - (nt - 1) * 0.5) * spr / maxf(1.0, nt - 1.0) * 2.0
		var td := f.rotated(up, an)
		var t0 := p + f * l * 0.2 + up * th * 0.6
		var t1 := t0 + td * l * 0.5
		shell(S, T, t0, t1, up, Vector2(l * 0.09, l * 0.07), Vector2(l * 0.07, l * 0.05), {"col": K.ALLOY, "bias": bias})
		H.spike(pt, T, t1, t1 + td * l * 0.32 - up * th * 0.55, l * 0.06, K.rp(K.BRONZE_L))
	H.spike(pt, T, p - f * l * 0.3 + up * th * 0.7, p - f * l * 0.72 - up * th * 0.3, l * 0.06, K.rp(K.BRONZE))
	actuator(S, T, p + up * th * 1.6, sd, l * 0.14, l * 0.14, float(opt.get("glow", 0.7)), {"bias": bias})


## Mech leg (rule 3: jointed, armoured, actuators, feet or claws). kind "digi": digitigrade (thigh, shin, raised
## metatarsal: the Vhessar predator stance); "plant": two-segment column (heavy walkers). hip -> foot (sole point on the
## ground), fwd = the leg's forward, r = thigh half-width (m). Layered riveted panels on the thigh and shin, actuator
## drums at hip / knee / ankle, a hydraulic piston behind the knee, a cable bundle, clawed foot.
## opt: lens ([la, lb, lc]), kind ("digi"), side (+1 left / -1 right, for the panel sigil side), team (enamel on the
## thigh panel), glow, toes (3), foot_l, sigil (bool, on the thigh), seed, bias, knee_out (0: knee hint sideways).
## Returns {knee, ankle, foot, hip}.
static func leg(S: Array, T: Dictionary, hip: Vector3, foot_p: Vector3, fwd: Vector3, r: float, opt := {}) -> Dictionary:
	var f := Vector3(fwd.x, fwd.y, 0.0).normalized()
	var up := Vector3(0, 0, 1)
	var sd := up.cross(f).normalized()
	var glow := float(opt.get("glow", 0.7))
	var bias := float(opt.get("bias", 0.0))
	var lens: Array = opt.get("lens", [1.0, 1.0, 0.5])
	var la: float = lens[0]
	var lb: float = lens[1]
	var lc: float = lens[2]
	var kind := String(opt.get("kind", "digi"))
	var fl := float(opt.get("foot_l", r * 3.2))
	var sole := foot_p
	var ankle: Vector3
	var knee: Vector3
	var hint := f + sd * float(opt.get("knee_out", 0.0))
	if kind == "digi":
		ankle = sole + up * (lc * 0.92 + fl * 0.2) - f * lc * 0.38
		knee = K.ik(hip, ankle, la, lb, hint)
	else:
		ankle = sole + up * fl * 0.35
		knee = K.ik(hip, ankle, la, lb, hint)
	var col: Color = opt.get("col", K.ALLOY)
	# thigh: sleeve + layered front panels
	var tg := (knee - hip).normalized()
	var tu := (f - tg * f.dot(tg)).normalized()
	shell(S, T, hip, knee, tu, Vector2(r, r * 0.9), Vector2(r * 0.78, r * 0.72), {"col": col, "bias": bias})
	var tp := hip.lerp(knee, 0.47) + tu * r * 0.95
	panel(S, T, tp, tu, -tg, r * 1.7, la * 0.78, r * 0.22, {"split": 2, "rivets": 3, "team": bool(opt.get("team", false)), "team_k": Vector2(0.5, 0.6),
		"team_at": Vector2(0.0, 0.1), "runes": 0 if bool(opt.get("team", false)) else 2, "glow": glow, "seed": int(opt.get("seed", 0)), "bias": bias + 0.01, "kind": "wedge"})
	for s2: float in [-1.0, 1.0]:
		panel(S, T, hip.lerp(knee, 0.42) + sd * s2 * r * 0.98, sd * s2, -tg, r * 1.5, la * 0.6, r * 0.16,
			{"rivets": 2, "bias": bias + 0.005, "sigil": bool(opt.get("sigil", false)) and s2 * float(opt.get("side", 1.0)) > 0.0, "glow": glow, "kind": "trap"})
	# shin
	var sg := (ankle - knee).normalized()
	var su := (f - sg * f.dot(sg)).normalized()
	if su.length() < 0.1:
		su = f
	shell(S, T, knee, ankle, -su if kind == "digi" else su, Vector2(r * 0.8, r * 0.75), Vector2(r * 0.6, r * 0.55), {"col": col, "bias": bias})
	var spn := su if kind != "digi" else (-su)
	panel(S, T, knee.lerp(ankle, 0.5) + spn * r * 0.78, spn, sg, r * 1.35, lb * 0.72, r * 0.18, {"rivets": 3, "runes": 2, "glow": glow, "seed": int(opt.get("seed", 0)) + 3,
		"bias": bias + 0.01, "kind": "fang", "split": 2})
	# knee cop: a riveted fang plate over the knee actuator
	var kn := (tu + (spn if kind != "digi" else su)).normalized()
	if kn.length() < 0.1:
		kn = f
	panel(S, T, knee + kn * r * 0.85, kn, (tg - sg).normalized() if (tg - sg).length() > 0.1 else up, r * 1.3, r * 1.6, r * 0.2,
		{"kind": "fang", "rivets": 2, "rim": r * 0.06, "bias": bias + 0.02, "lines": 0})
	# glowing rune grooves (AQ1): down the outer thigh and the shin front, drawn at every scale
	for s2: float in [-1.0, 1.0]:
		var on := hip.lerp(knee, 0.42) + sd * s2 * r * 1.12
		rune_line(S, T, on - tg * la * 0.22 + tu * r * 0.25, on + tg * la * 0.2 + tu * r * 0.25, sd * s2, r * 0.09, glow, 3, int(opt.get("seed", 0)) + 60)
	var sp0 := knee.lerp(ankle, 0.5) + spn * r * 0.98
	rune_line(S, T, sp0 - sg * lb * 0.26, sp0 + sg * lb * 0.18, spn, r * 0.08, glow, 0)
	# joints, pistons, cables
	actuator(S, T, hip, sd, r * 0.95, r * 0.75, glow, {"bias": bias + 0.01})
	actuator(S, T, knee, sd, r * 0.72, r * 0.68, glow, {"bias": bias + 0.01})
	var back := -f if kind == "digi" else -f
	piston(S, T, hip.lerp(knee, 0.3) + back * r * 0.9, knee.lerp(ankle, 0.35) + back * r * 0.7 * (-1.0 if kind == "digi" else 1.0), r * 0.2, {"bias": bias + 0.005})
	cables(S, T, hip + back * r * 0.6 + sd * r * 0.4, knee + back * r * 0.35 + sd * r * 0.5, 2, r * 0.12, r * 0.3, sg, {"bias": bias})
	if kind == "digi":
		# metatarsal: a narrow armoured bar from the ankle to the sole, with a piston along it
		shell(S, T, ankle, sole + up * fl * 0.2, f, Vector2(r * 0.5, r * 0.45), Vector2(r * 0.42, r * 0.38), {"col": col, "bias": bias})
		actuator(S, T, ankle, sd, r * 0.55, r * 0.5, glow, {"bias": bias + 0.01})
		piston(S, T, knee.lerp(ankle, 0.55) - su * r * 0.45, sole + up * fl * 0.5 - f * r * 0.35, r * 0.14, {"bias": bias + 0.005})
	foot(S, T, sole, f, fl, {"toes": int(opt.get("toes", 3)), "glow": glow, "bias": bias})
	return {"knee": knee, "ankle": ankle, "foot": sole, "hip": hip}


## Mech arm: shoulder -> elbow (K.ik, hint) -> wrist. Armoured upper and fore sleeves with layered panels, an elbow
## actuator, a piston along the upper arm, cable bundle. r = upper-arm half-width. opt: lens ([la, lb]), col, team,
## runes, glow, seed, fore_k (forearm armour scale, 1.0), bias. Returns {elbow, wrist, fdir (forearm dir), up}.
static func arm(S: Array, T: Dictionary, sh: Vector3, wrist: Vector3, hint: Vector3, r: float, opt := {}) -> Dictionary:
	var lens: Array = opt.get("lens", [1.0, 1.0])
	var la: float = lens[0]
	var lb: float = lens[1]
	var glow := float(opt.get("glow", 0.7))
	var bias := float(opt.get("bias", 0.0))
	var col: Color = opt.get("col", K.ALLOY)
	var el := K.ik(sh, wrist, la, lb, hint)
	var ug := (el - sh).normalized()
	var uu := (hint - ug * hint.dot(ug)).normalized()
	if uu.length() < 0.1:
		uu = Vector3(0, 0, 1)
	shell(S, T, sh, el, -uu, Vector2(r, r * 0.95), Vector2(r * 0.8, r * 0.78), {"col": col, "bias": bias})
	panel(S, T, sh.lerp(el, 0.45) - uu * r * 0.9, -uu, -ug, r * 1.5, la * 0.6, r * 0.18, {"rivets": 2, "bias": bias + 0.01, "kind": "trap", "lines": 1})
	var fg := (wrist - el).normalized()
	var fu := (uu - fg * uu.dot(fg)).normalized()
	if fu.length() < 0.1:
		fu = Vector3(0, 0, 1)
	var fk := float(opt.get("fore_k", 1.0))
	shell(S, T, el, wrist, fu, Vector2(r * 0.85, r * 0.8) * fk, Vector2(r * 0.95, r * 0.85) * fk, {"col": col, "bias": bias, "keel": 0.45})
	panel(S, T, el.lerp(wrist, 0.52) + fu * r * 0.95 * fk, fu, fg, r * 1.7 * fk, lb * 0.82, r * 0.2 * fk, {"rivets": 3, "split": 2, "runes": int(opt.get("runes", 2)),
		"glow": glow, "seed": int(opt.get("seed", 0)) + 5, "bias": bias + 0.01, "kind": "fang", "team": bool(opt.get("team", false)), "team_k": Vector2(0.4, 0.5),
		"team_at": Vector2(0.0, -0.18)})
	var es := ug.cross(fg)
	if es.length() < 0.05:
		es = ug.cross(Vector3(0, 0, 1))
	actuator(S, T, el, es.normalized(), r * 0.75, r * 0.7, glow, {"bias": bias + 0.01})
	piston(S, T, sh.lerp(el, 0.2) + uu * r * 0.85, el.lerp(wrist, 0.25) + fu * -r * 0.5, r * 0.17, {"bias": bias + 0.005})
	cables(S, T, sh + uu * r * 0.4, el.lerp(wrist, 0.3) - fu * r * 0.6, 2, r * 0.11, r * 0.25, Vector3(0, 0, 1), {"bias": bias})
	return {"elbow": el, "wrist": wrist, "fdir": fg, "up": fu}


## Plasma bolt in flight (effect): a hot crystal core and a venom sheath stretched along dir, length l, radius r.
static func bolt(S: Array, T: Dictionary, p: Vector3, dir: Vector3, l: float, r: float) -> void:
	if not K.FX:
		return
	var pt := M.part(S, 1, 0.12)
	var d := dir.normalized()
	K.tube(pt, T, [p - d * l, p - d * l * 0.5, p], [Vector2(r * 0.2, r * 0.2), Vector2(r * 0.7, r * 0.7), Vector2(r, r)], Vector3(0, 0, 1) if absf(d.z) < 0.9 else Vector3(1, 0, 0),
		K.flat_col(K.ACID), 6, 1, {"glass": true, "edge": false})
	K.blob(pt, T, p, Vector3(1, 1, 1) * r * 1.25, K.rp(K.CRYSTAL), 0.0, 0.0, 0.0, 6)


## ---- added after the mech_lib_frozen fact (new functions only)
## Child-local point -> parent-local point for a one-level sub pose (M.sub): the parent frame the sub was made in.
static func sub_fwd(Ts: Dictionary, p: Vector3) -> Vector3:
	return M._rot(Ts, p)


## Parent-local point -> child-local point for a one-level sub pose (M.sub) without roll.
static func sub_inv(Ts: Dictionary, q: Vector3) -> Vector3:
	var d: Vector3 = q - (Ts.pos as Vector3)
	var yw: float = Ts.yaw
	var f := d.x * cos(-yw) - d.y * sin(-yw)
	var r := d.x * sin(-yw) + d.y * cos(-yw)
	var pt: float = Ts.pitch
	return Vector3(f * cos(pt) + d.z * sin(pt), r, -f * sin(pt) + d.z * cos(pt))


## Parent-local direction -> child-local direction (sub pose without roll).
static func sub_inv_dir(Ts: Dictionary, d: Vector3) -> Vector3:
	return sub_inv(Ts, (Ts.pos as Vector3) + d)


## Venom-light sweep arc (effect): a ribbon of glass light round centre c in the plane (e1, e2) from angle a0 to a1
## (rad from e1 toward e2), radius r, ribbon width w (along e1 x e2), fading toward a0. For blade sweeps and slams.
static func sweep_arc(S: Array, T: Dictionary, c: Vector3, e1: Vector3, e2: Vector3, r: float, a0: float, a1: float, w: float) -> void:
	if not K.FX:
		return
	var pt := M.part(S, 1, 0.12)
	var nrm := e1.cross(e2).normalized()
	var n := 18
	for i in n:
		var t0 := i / float(n)
		var t1 := (i + 1) / float(n)
		var b0 := lerpf(a0, a1, t0)
		var b1 := lerpf(a0, a1, t1)
		var ww := w * (0.25 + 0.75 * t1)
		var r0 := r - ww * 0.5
		var r1 := r + ww * 0.5
		var p := [c + (e1 * cos(b0) + e2 * sin(b0)) * r0, c + (e1 * cos(b1) + e2 * sin(b1)) * r0, c + (e1 * cos(b1) + e2 * sin(b1)) * r1, c + (e1 * cos(b0) + e2 * sin(b0)) * r1]
		var col: Color = K.ACID if t1 > 0.5 else K.ACID_D
		M.face(pt, T, p, c - nrm, K.rp(col), {"glass": true, "edge": false})
		M.face(pt, T, p, c + nrm, K.rp(col), {"glass": true, "edge": false})


## ---- gun upgrade (owner 03:32 "the guns could be wayyyy better designed"; added after the freeze, new functions only)
## Future assault rifle v2 (AQ1, AQ4): real firearm anatomy at android scale. Chunky faceted receiver with split riveted
## side panels, bronze trim bands, lit rune etching and a serpent sigil (left side), team inset (right side), ejection
## vent; long hex barrel shroud with heat-sink fin rings and glowing plasma coils; muzzle brake with lit side ports and a
## four-prong cluster; top rail with clamp teeth and a multi-lens optic (front array + rear eyepiece); angled fore-grip;
## raked pistol grip with trigger guard; solid stock with cheek plate, recoil piston and rimmed butt plate; a glowing
## plasma-cell magazine in a bronze cage; under-barrel plasma launcher. grip = pistol-grip point, fwd, up; size =
## overall length (m, butt to muzzle ~0.97 size). opt: glow, heat 0..1 (coils and ports blaze while firing), team, bias.
## Returns {muzzle, dir, fore (support-hand point), grip}.
static func rifle_v2(S: Array, T: Dictionary, grip: Vector3, fwd: Vector3, up: Vector3, size: float, opt := {}) -> Dictionary:
	var f := fwd.normalized()
	var e1 := up.cross(f).normalized()   # left
	var e2 := f.cross(e1).normalized()   # up
	var glow := float(opt.get("glow", 0.7))
	var heat := float(opt.get("heat", 0.0))
	var hg := clampf(maxf(glow * 0.8, heat), 0.0, 1.0)
	var bias := float(opt.get("bias", 0.04))
	var s := size
	var team := bool(opt.get("team", false))
	var pt := M.part(S, 1, bias)
	var rc := grip + e2 * s * 0.055 + f * s * 0.02          # receiver centre line
	# receiver: tall faceted body, split side panels, bronze trim bands
	shell(S, T, rc - f * s * 0.2, rc + f * s * 0.2, e2, Vector2(s * 0.045, s * 0.068), Vector2(s * 0.042, s * 0.06), {"col": K.ALLOY_K, "keel": 0.3, "bias": bias})
	for sd: float in [1.0, -1.0]:
		panel(S, T, rc + e1 * sd * s * 0.046 - e2 * s * 0.004, e1 * sd, f, s * 0.1, s * 0.34, s * 0.012, {"split": 2, "rivets": 3, "rr": s * 0.0055, "rim": s * 0.004,
			"runes": 3 if sd > 0.0 else 2, "glow": glow, "seed": 101 + int(sd), "rune_at": Vector2(0.0, -0.22), "sigil": sd > 0.0, "sig_at": Vector2(0.0, 0.2), "sig_k": 0.42,
			"team": team and sd < 0.0, "team_k": Vector2(0.4, 0.3), "team_at": Vector2(0.0, 0.22), "lines": 1, "bias": bias + 0.01})
	for t: float in [-0.2, 0.2]:
		M.cyl(pt, T, rc + f * s * t, f, s * 0.056, s * 0.012, 6, K.rp(K.BRONZE), {}, PI / 6.0)
	vent(S, T, rc - e1 * s * 0.05 + e2 * s * 0.035 - f * s * 0.02, -e1, f, s * 0.04, s * 0.1, {"slats": 3, "glow": hg, "open": heat, "bias": bias + 0.012})
	# barrel shroud: hex, heat-sink fin rings, glowing plasma coils, vent slots
	var s0 := rc + f * s * 0.2 + e2 * s * 0.012
	var s1 := rc + f * s * 0.58 + e2 * s * 0.012
	M.cyl(pt, T, (s0 + s1) * 0.5, f, s * 0.04, s * 0.19, 6, K.rp(K.ALLOY_K), {}, PI / 6.0)
	for i in 6:
		var p := s0.lerp(s1, 0.08 + 0.15 * i)
		M.cyl(pt, T, p, f, s * 0.058, s * 0.006, 6, K.rp(K.ALLOY), {}, PI / 6.0)
		M.cyl(pt, T, p + f * s * 0.024, f, s * 0.046, s * 0.009, 6, K.rp(gl(hg)), gopt(hg), PI / 6.0)
	for sd: float in [1.0, -1.0]:
		stroke(pt, T, s0.lerp(s1, 0.05) + e1 * sd * s * 0.04 + e2 * s * 0.012, s0.lerp(s1, 0.92) + e1 * sd * s * 0.04 + e2 * s * 0.012, s * 0.008, gl(glow * 0.9), e1 * sd)
	M.cyl(pt, T, s0, f, s * 0.062, s * 0.014, 6, K.rp(K.BRONZE), {}, PI / 6.0)
	M.cyl(pt, T, s1, f, s * 0.06, s * 0.014, 6, K.rp(K.BRONZE), {}, PI / 6.0)
	# muzzle brake: hex block, lit side ports, four-prong cluster
	var mz := s1 + f * s * 0.045
	M.cyl(pt, T, mz, f, s * 0.05, s * 0.035, 6, K.rp(K.ALLOY), {}, PI / 6.0)
	for sd: float in [1.0, -1.0]:
		for k in 2:
			stroke(pt, T, mz + e1 * sd * s * 0.048 + f * s * (-0.022 + 0.03 * k), mz + e1 * sd * s * 0.048 + f * s * (-0.012 + 0.03 * k), s * 0.03, gl(hg), e1 * sd)
	for k in 4:
		var an := TAU * k / 4.0 + PI * 0.25
		var off := (e1 * cos(an) + e2 * sin(an)) * s * 0.036
		H.spike(pt, T, mz + off + f * s * 0.03, mz + off * 1.25 + f * s * 0.1, s * 0.012, K.rp(K.BRONZE_L))
	# top rail with clamp teeth, multi-lens optic and rear eyepiece
	var rt := rc + e2 * s * 0.075
	shell(S, T, rt - f * s * 0.17, rt + f * s * 0.42, e2, Vector2(s * 0.016, s * 0.012), Vector2(s * 0.014, s * 0.01), {"col": K.ALLOY, "bias": bias})
	for k in 9:
		M.cyl(pt, T, rt + f * s * (-0.15 + 0.06 * k) + e2 * s * 0.013, e1, s * 0.006, s * 0.019, 4, K.rp(K.BRONZE))
	var op := rt + e2 * s * 0.045 - f * s * 0.02
	shell(S, T, op - f * s * 0.08, op + f * s * 0.08, e2, Vector2(s * 0.028, s * 0.03), Vector2(s * 0.032, s * 0.034), {"col": K.ALLOY_K, "keel": 0.2, "bias": bias + 0.01})
	M.cyl(pt, T, op - e2 * s * 0.03 - f * s * 0.04, e2, s * 0.012, s * 0.016, 4, K.rp(K.BRONZE))
	M.cyl(pt, T, op - e2 * s * 0.03 + f * s * 0.04, e2, s * 0.012, s * 0.016, 4, K.rp(K.BRONZE))
	sensor_array(S, T, op + f * s * 0.083, f, e2, s * 0.07, "turret", {"glow": maxf(glow, 0.5), "bias": bias + 0.01})
	M.cyl(pt, T, op - f * s * 0.088, f, s * 0.017, s * 0.006, 6, K.rp(gl(glow)), gopt(glow))
	# fore-grip (angled) and pistol grip (raked) with trigger guard
	var fore := rc + f * s * 0.34 - e2 * s * 0.1
	shell(S, T, rc + f * s * 0.33 - e2 * s * 0.035, fore - f * s * 0.02 - e2 * s * 0.02, f, Vector2(s * 0.018, s * 0.02), Vector2(s * 0.016, s * 0.018), {"col": K.ALLOY_K, "bias": bias})
	var gd := (-e2 - f * 0.35).normalized()
	shell(S, T, grip + e2 * s * 0.01, grip + gd * s * 0.1, f, Vector2(s * 0.019, s * 0.026), Vector2(s * 0.018, s * 0.024), {"col": K.ALLOY_K, "bias": bias})
	shell(S, T, grip + f * s * 0.075 - e2 * s * 0.01, grip + f * s * 0.02 - e2 * s * 0.05, f, Vector2(s * 0.006, s * 0.005), Vector2(s * 0.006, s * 0.005), {"col": K.BRONZE, "bias": bias})
	# plasma-cell magazine: glowing hex cell in a bronze cage with a cap
	var mg := rc + f * s * 0.11 - e2 * s * 0.07
	var md := (-e2 + f * 0.22).normalized()
	M.cyl(pt, T, mg + md * s * 0.07, md, s * 0.032, s * 0.075, 6, K.rp(gl(glow)), gopt(glow), PI / 6.0)
	for k in 4:
		var an := TAU * k / 4.0 + PI * 0.25
		var off := (e1 * cos(an) + f.cross(e1).normalized() * 0.0 + (md.cross(e1)).normalized() * sin(an)) * s * 0.034
		M.cyl(pt, T, mg + md * s * 0.07 + off, md, s * 0.006, s * 0.08, 4, K.rp(K.BRONZE))
	M.cyl(pt, T, mg + md * s * 0.15, md, s * 0.04, s * 0.008, 6, K.rp(K.BRONZE_L), {}, PI / 6.0)
	# under-barrel plasma launcher
	var ul := rc + f * s * 0.42 - e2 * s * 0.055
	M.cyl(pt, T, ul, f, s * 0.026, s * 0.08, 6, K.rp(K.ALLOY), {}, PI / 6.0)
	M.cyl(pt, T, ul + f * s * 0.08, f, s * 0.03, s * 0.01, 6, K.rp(K.BRONZE), {}, PI / 6.0)
	M.cyl(pt, T, ul + f * s * 0.092, f, s * 0.016, s * 0.004, 6, K.rp(gl(glow)), gopt(glow))
	# stock: solid angular body, cheek plate, recoil piston, rimmed butt plate, rune groove
	var st0 := rc - f * s * 0.2
	var bt := grip - f * s * 0.36 + e2 * s * 0.02
	shell(S, T, st0, bt, e2, Vector2(s * 0.03, s * 0.05), Vector2(s * 0.028, s * 0.068), {"col": K.ALLOY, "keel": 0.25, "bias": bias})
	panel(S, T, st0.lerp(bt, 0.45) + e2 * s * 0.055, e2, -f, s * 0.05, s * 0.12, s * 0.008, {"rivets": 2, "rr": s * 0.005, "lines": 0, "bias": bias + 0.01})
	piston(S, T, st0 - e2 * s * 0.05, bt - e2 * s * 0.06, s * 0.012, {"bias": bias + 0.005})
	panel(S, T, bt - f * s * 0.012, -f, e2, s * 0.06, s * 0.16, s * 0.014, {"rivets": 2, "rr": s * 0.005, "lines": 0, "rim": s * 0.005, "bias": bias + 0.005})
	for sd: float in [1.0, -1.0]:
		rune_line(S, T, st0.lerp(bt, 0.15) + e1 * sd * s * 0.031, st0.lerp(bt, 0.8) + e1 * sd * s * 0.03, e1 * sd, s * 0.008, glow, 3, 120)
	return {"muzzle": mz + f * s * 0.1, "dir": f, "fore": fore, "grip": grip}


## Missile rack v2: missile_rack plus the gun-upgrade hardware: bronze corner rails along the four long edges, launch
## rails with clamp studs on the top, a lit heat vent on each side, stabiliser fin plates on the flanks, a cable connector
## block on the rear plate and a lit rune groove round the mouth. Same arguments and return as missile_rack.
static func missile_rack_v2(S: Array, T: Dictionary, base: Vector3, fwd: Vector3, up: Vector3, rows: int, cols: int, sz: Vector3, opt := {}) -> Dictionary:
	var r := missile_rack(S, T, base, fwd, up, rows, cols, sz, opt)
	var f := fwd.normalized()
	var e1 := up.cross(f).normalized()
	var e2 := f.cross(e1).normalized()
	var glow := float(opt.get("glow", 0.7))
	var bias := float(opt.get("bias", 0.0)) + 0.015
	var L := sz.x
	var Wd := sz.y
	var Ht := sz.z
	var pt := M.part(S, 1, bias)
	var cr := minf(Wd, Ht) * 0.07
	for a: float in [1.0, -1.0]:
		for b: float in [1.0, -1.0]:
			var o := e1 * a * Wd * 0.52 + e2 * b * Ht * 0.52
			shell(S, T, base + o + f * L * 0.02, base + o + f * L * 0.98, e2 * b, Vector2(cr, cr), Vector2(cr, cr), {"col": K.BRONZE, "bias": bias})
	for a: float in [1.0, -1.0]:
		var rp := base + e1 * a * Wd * 0.26 + e2 * Ht * 0.56
		shell(S, T, rp + f * L * 0.08, rp + f * L * 0.9, e2, Vector2(cr * 0.6, cr * 0.5), Vector2(cr * 0.6, cr * 0.5), {"col": K.ALLOY, "bias": bias})
		for k in 4:
			M.cyl(pt, T, rp + f * L * (0.15 + 0.22 * k) + e2 * cr * 0.6, e2, cr * 0.5, cr * 0.25, 6, K.rp(K.BRONZE_L))
		vent(S, T, base + e1 * a * Wd * 0.54 + f * L * 0.3, e1 * a, f, Ht * 0.45, L * 0.28, {"slats": 3, "glow": glow, "bias": bias + 0.01})
		H.shard_n(pt, T, base + e1 * a * Wd * 0.6 + f * L * 0.25 - e2 * Ht * 0.25, e1 * a, (-f + e2 * 0.2).normalized(),
			[Vector2(-Ht * 0.18, -L * 0.2), Vector2(Ht * 0.18, -L * 0.2), Vector2(Ht * 0.1, L * 0.25), Vector2(-Ht * 0.05, L * 0.3)], cr * 0.6, K.rp(K.ALLOY))
	shell(S, T, base - f * cr * 0.5, base - f * L * 0.12, e2, Vector2(Wd * 0.2, Ht * 0.18), Vector2(Wd * 0.16, Ht * 0.14), {"col": K.ALLOY_K, "bias": bias})
	cables(S, T, base - f * L * 0.1 + e1 * Wd * 0.08, base - f * L * 0.3 - e2 * Ht * 0.3, 2, cr * 0.5, cr, e2, {"bias": bias})
	var m := base + f * L * 1.0
	rune_line(S, T, m + e1 * Wd * 0.5 + e2 * Ht * 0.53, m - e1 * Wd * 0.5 + e2 * Ht * 0.53, e2, cr * 0.7, glow)
	return r


## ---- gun upgrade 2 (builder b8, owner 03:32 bar; new functions only, board fact mech_lib_guns_v2)
## Radial heat-sink fin ring: n faceted fins standing out of a barrel of radius r0 at p (axis f), fin height h.
static func fin_ring(S: Array, T: Dictionary, p: Vector3, f: Vector3, r0: float, h: float, n: int, opt := {}) -> void:
	var pt := M.part(S, 1, float(opt.get("bias", 0.0)) + 0.012)
	var e: Array = perp(f)
	var e1: Vector3 = e[0]
	var e2: Vector3 = e[1]
	var a0 := float(opt.get("a0", 0.0))
	var a1 := float(opt.get("a1", TAU))
	var full := absf(a1 - a0 - TAU) < 0.01
	for k in n:
		var an := a0 + (a1 - a0) * (k + (0.0 if full else 0.5)) / float(n)
		var nn := e1 * cos(an) + e2 * sin(an)
		H.shard_n(pt, T, p + nn * r0 * 0.96, f, nn, [Vector2(-h * 0.55, 0.0), Vector2(h * 0.55, 0.0), Vector2(h * 0.3, h), Vector2(-h * 0.38, h * 0.82)],
			h * 0.1, K.rp(K.ALLOY))


## Gatling plasma v2 (AQ1, AQ6; owner 03:32 gun bar): a rotary barrel cluster in a spin housing. Faceted receiver with split
## riveted side panels (serpent sigil + lit runes on the left, team inset on the right), bronze trim bands, a top heat
## vent, a ribbed drive motor with an actuator cap at the rear; a glowing plasma-cell feed (cell in a bronze cage on the
## right flank) with a segmented feed chute into the housing; the spin housing (8-sided drum, lit coil band, bronze rings,
## rivet ring); nb hex barrels with lit heat coils round a bronze spindle through two clamp plates; a half heat shroud
## over the top (riveted plates, heat-sink fins, lit vent slots); a muzzle ring with a prong cluster, barrel tips glowing
## when hot; a turret optic (3-lens array) on the left cheek. base = rear of the receiver, fwd, up; size = overall
## length (m), r = barrel-cluster radius. opt: nb (6), spin (rad), heat 0..1 (spun up), glow, team, bias.
## Returns {muzzle, dir, muzzles, optic}.
static func gatling_v2(S: Array, T: Dictionary, base: Vector3, fwd: Vector3, up: Vector3, size: float, r: float, opt := {}) -> Dictionary:
	var f := fwd.normalized()
	var e1 := up.cross(f).normalized()   # left
	var e2 := f.cross(e1).normalized()   # up
	var glow := float(opt.get("glow", 0.7))
	var heat := float(opt.get("heat", 0.0))
	var hg := clampf(maxf(glow * 0.75, heat), 0.0, 1.0)
	var spin := float(opt.get("spin", 0.0))
	var bias := float(opt.get("bias", 0.0))
	var team := bool(opt.get("team", false))
	var nb := int(opt.get("nb", 6))
	var pt := M.part(S, 1, bias + 0.01)
	var rl := size * 0.34
	var rc := base + f * rl * 0.5
	# receiver
	shell(S, T, base, base + f * rl, e2, Vector2(r * 1.5, r * 1.45), Vector2(r * 1.42, r * 1.35), {"col": K.ALLOY_K, "keel": 0.3, "bias": bias})
	for sd: float in [1.0, -1.0]:
		panel(S, T, rc + e1 * sd * r * 1.48, e1 * sd, f, r * 1.9, rl * 0.92, r * 0.14, {"split": 2, "rivets": 3, "rim": r * 0.05, "runes": 3 if sd > 0.0 else 0,
			"glow": glow, "seed": 131 + int(sd), "rune_at": Vector2(0.0, -0.25), "sigil": sd > 0.0, "sig_at": Vector2(0.0, 0.18), "sig_k": 0.45,
			"team": team and sd < 0.0, "team_k": Vector2(0.55, 0.42), "team_at": Vector2(0.0, 0.12), "bias": bias + 0.01})
	panel(S, T, rc + e2 * r * 1.6, e2, f, r * 2.2, rl * 0.9, r * 0.14, {"split": 2, "rivets": 3, "rim": r * 0.05, "bias": bias + 0.01, "kind": "trap", "lines": 0})
	vent(S, T, rc + e2 * r * 1.8 - f * rl * 0.1, e2, f, r * 1.1, rl * 0.36, {"slats": 4, "glow": hg, "open": heat, "bias": bias + 0.02})
	for t: float in [0.04, 0.96]:
		M.cyl(pt, T, base + f * rl * t, f, r * 1.72, rl * 0.04, 8, K.rp(K.BRONZE), {}, PI / 8.0)
	# drive motor: ribbed drum and an actuator cap
	for k in 3:
		M.cyl(pt, T, base - f * r * (0.16 + 0.22 * k), f, r * (1.15 - 0.12 * k), r * 0.09, 8, K.rp(K.ALLOY if k % 2 == 0 else K.BRONZE), {}, PI / 8.0)
	actuator(S, T, base - f * r * 0.8, f, r * 0.55, r * 0.14, hg, {"bias": bias + 0.01})
	# plasma-cell feed on the right flank + segmented chute
	var cb := rc - e1 * r * 2.45 - e2 * r * 0.3
	M.cyl(pt, T, cb, f, r * 0.6, rl * 0.34, 6, K.rp(gl(glow)), gopt(glow), PI / 6.0)
	for k in 6:
		var an := TAU * k / 6.0
		M.cyl(pt, T, cb + (e1 * cos(an) + e2 * sin(an)) * r * 0.64, f, r * 0.07, rl * 0.36, 4, K.rp(K.BRONZE))
	for t: float in [-0.34, 0.34]:
		M.cyl(pt, T, cb + f * rl * t, f, r * 0.76, r * 0.08, 6, K.rp(K.BRONZE_L), {}, PI / 6.0)
	for k in 4:
		var p := cb.lerp(rc - e1 * r * 1.5 - e2 * r * 0.45, (k + 0.5) / 4.0) + f * rl * 0.38
		M.cyl(pt, T, p, e1, r * 0.3, r * 0.11, 6, K.rp(K.ALLOY if k % 2 == 0 else K.BRONZE), {}, PI / 6.0)
	# spin housing
	var d0 := base + f * rl
	var hz := size * 0.12
	M.cyl(pt, T, d0 + f * hz * 0.5, f, r * 1.4, hz * 0.5, 8, K.rp(K.ALLOY_K), {}, spin)
	M.cyl(pt, T, d0 + f * hz * 0.1, f, r * 1.55, hz * 0.1, 8, K.rp(K.BRONZE), {}, spin)
	M.cyl(pt, T, d0 + f * hz * 0.55, f, r * 1.46, hz * 0.09, 8, K.rp(gl(hg)), gopt(hg), spin)
	M.cyl(pt, T, d0 + f * hz * 0.92, f, r * 1.55, hz * 0.08, 8, K.rp(K.BRONZE_L), {}, spin)
	if K.HD:
		for k in 8:
			var an := spin + TAU * (k + 0.5) / 8.0
			var nn := e1 * cos(an) + e2 * sin(an)
			M.cyl(pt, T, d0 + f * hz * 0.3 + nn * r * 1.36, nn, r * 0.08, r * 0.04, 6, K.rp(K.BRONZE_L))
	# barrels, heat coils, spindle, clamp plates
	var b0 := d0 + f * hz
	var b1 := base + f * size * 0.95
	var bl := b0.distance_to(b1)
	var br := r * 0.25
	var muzzles: Array = []
	for i in nb:
		var an := spin + TAU * i / float(nb)
		var off := (e1 * cos(an) + e2 * sin(an)) * r * 0.72
		M.cyl(pt, T, (b0 + b1) * 0.5 + off, f, br, bl * 0.5, 6, K.rp(K.ALLOY_K), {}, an)
		M.cyl(pt, T, b0.lerp(b1, 0.82) + off, f, br * 1.22, bl * 0.035, 6, K.rp(gl(hg)), gopt(hg), an)
		M.cyl(pt, T, b1 + off - f * bl * 0.025, f, br * 1.1, bl * 0.03, 6, K.rp(gl(heat)) if heat > 0.05 else K.rp(RECESS), gopt(heat), an)
		muzzles.append(b1 + off + f * r * 0.1)
	M.cyl(pt, T, (b0 + b1) * 0.5, f, r * 0.3, bl * 0.5, 6, K.rp(K.BRONZE))
	for t: float in [0.2, 0.7]:
		M.cyl(pt, T, b0.lerp(b1, t), f, r * 1.1, bl * 0.035, 6, K.rp(K.ALLOY), {}, spin)
		M.cyl(pt, T, b0.lerp(b1, t) + f * bl * 0.045, f, r * 1.02, bl * 0.012, 6, K.rp(K.BRONZE), {}, spin)
	# half heat shroud over the top: riveted plates, fin rings, lit vent slots
	var s0 := b0.lerp(b1, 0.03)
	var s1 := b0.lerp(b1, 0.6)
	var sl := s0.distance_to(s1)
	var sm := (s0 + s1) * 0.5
	for k in 3:
		var an := PI * (0.2 + 0.3 * k)
		var nn := e1 * cos(an) + e2 * sin(an)
		var pn := panel(S, T, sm + nn * r * 1.22, nn, f, r * 0.98, sl, r * 0.1, {"split": 2, "rivets": 2, "lines": 0, "rr": r * 0.05, "bias": bias + 0.02,
			"runes": 2 if k == 1 else 0, "glow": hg, "seed": 140 + k, "rune_at": Vector2(0.0, 0.0)})
		if k != 1:
			for i in 3:
				var y := (-0.3 + 0.3 * i) * sl
				stroke(pt, T, sm + nn * r * 1.22 + f * (y - sl * 0.07), sm + nn * r * 1.22 + f * (y + sl * 0.07), r * 0.16, gl(hg), nn, pn.pj)
	for i in 4:
		fin_ring(S, T, s0.lerp(s1, 0.08 + 0.28 * i), f, r * 1.32, r * 0.36, 4, {"a0": PI * 0.08, "a1": PI * 0.92, "bias": bias})
	# muzzle ring + prong cluster
	var mz := b1 - f * bl * 0.08
	M.cyl(pt, T, mz, f, r * 1.2, r * 0.22, 8, K.rp(K.ALLOY), {}, spin)
	M.cyl(pt, T, mz + f * r * 0.24, f, r * 1.28, r * 0.06, 8, K.rp(K.BRONZE_L), {}, spin)
	for k in 4:
		var an := TAU * k / 4.0 + PI * 0.25
		var off := (e1 * cos(an) + e2 * sin(an)) * r * 1.12
		H.spike(pt, T, mz + off, mz + off * 1.18 + f * r * 1.0, r * 0.16, K.rp(K.BRONZE_L))
	# turret optic on the left cheek
	var op := rc + e1 * r * 1.75 + e2 * r * 0.95 + f * rl * 0.2
	shell(S, T, op - f * r * 0.55, op + f * r * 0.45, e2, Vector2(r * 0.36, r * 0.32), Vector2(r * 0.4, r * 0.36), {"col": K.ALLOY_K, "bias": bias + 0.01})
	sensor_array(S, T, op + f * r * 0.5, f, e2, r * 0.72, "turret", {"glow": maxf(glow, 0.5), "bias": bias + 0.01})
	return {"muzzle": b1 + f * r * 0.2, "dir": f, "muzzles": muzzles, "optic": op}


## Plasma cannon v2 (AQ1, AQ7; owner 03:32 gun bar): a massive coil-wrapped siege barrel. Breech block of split riveted
## panels (serpent sigil + lit runes on top, team insets on the flanks), bronze trim bands, a rear breech lock wheel and
## cable connectors; a capacitor bank low on each flank (glowing cells in bronze cradles, brighter with charge); a
## targeting array on a block at the breech top; two recoil dampers (hydraulic) from the breech to a barrel collar; the
## hex barrel: heat-sink fin rings near the breech, then coil packs (bronze windings over lit plasma bands), lit rune
## grooves down both flanks; the emitter crown at the muzzle: a ported collar and a crown of hooked prongs round a glowing
## emitter lens (dark bore, lit only while charging). base = breech rear, fwd, up; length = overall (m), r = bore radius
## (barrel ~1.15 r, breech ~2.3 r).
## opt: coils (5), glow, charge 0..1 (wind-up: cells, coils and the emitter blaze, FX orb), recoil 0..1, team, seed, bias.
## Returns {muzzle, dir, breech}.
static func plasma_cannon_v2(S: Array, T: Dictionary, base: Vector3, fwd: Vector3, up: Vector3, length: float, r: float, opt := {}) -> Dictionary:
	var f := fwd.normalized()
	var e1 := up.cross(f).normalized()
	var e2 := f.cross(e1).normalized()
	var glow := float(opt.get("glow", 0.7))
	var chg := float(opt.get("charge", 0.0))
	var g2 := clampf(glow + 0.4 * chg, 0.0, 1.0)
	var bias := float(opt.get("bias", 0.0))
	var team := bool(opt.get("team", false))
	var rc := float(opt.get("recoil", 0.0)) * length * 0.07
	var bl := length * 0.3
	var bc := base + f * bl * 0.5
	var pt := M.part(S, 1, bias + 0.01)
	# breech block
	shell(S, T, base, base + f * bl, e2, Vector2(r * 2.3, r * 2.2), Vector2(r * 2.1, r * 2.0), {"col": K.ALLOY_K, "keel": 0.22, "bias": bias})
	panel(S, T, bc + e2 * r * 2.5, e2, f, r * 3.4, bl * 0.9, r * 0.3, {"split": 3, "rivets": 3, "rim": r * 0.08, "sigil": true, "sig_at": Vector2(0.0, 0.2), "sig_k": 0.5,
		"runes": 3, "rune_at": Vector2(0.0, -0.3), "glow": g2, "seed": 151, "bias": bias + 0.01, "kind": "trap"})
	for sd: float in [1.0, -1.0]:
		panel(S, T, bc + e1 * sd * r * 2.25, e1 * sd, f, r * 3.0, bl * 0.92, r * 0.3, {"split": 2, "rivets": 3, "rim": r * 0.08, "team": team, "team_k": Vector2(0.4, 0.38),
			"team_at": Vector2(0.0, 0.2), "runes": 2, "rune_at": Vector2(0.0, -0.26), "glow": g2, "seed": 152 + int(sd), "bias": bias + 0.01})
	panel(S, T, bc - e2 * r * 2.1, -e2, f, r * 3.0, bl * 0.85, r * 0.28, {"rivets": 2, "bias": bias + 0.01})
	for t: float in [0.05, 0.95]:
		M.cyl(pt, T, base + f * bl * t, f, r * 2.72, bl * 0.035, 8, K.rp(K.BRONZE), {}, PI / 8.0)
	# breech lock wheel + spokes + cable connectors
	actuator(S, T, base - f * r * 0.3, f, r * 1.25, r * 0.28, g2, {"bias": bias + 0.01})
	for k in 6:
		var an := TAU * k / 6.0
		var nn := e1 * cos(an) + e2 * sin(an)
		H.shard_n(pt, T, base - f * r * 0.62 + nn * r * 1.1, -f, nn, [Vector2(-r * 0.13, -r * 0.45), Vector2(r * 0.13, -r * 0.45), Vector2(r * 0.09, r * 0.5), Vector2(-r * 0.09, r * 0.5)],
			r * 0.12, K.rp(K.BRONZE))
	cables(S, T, base + f * bl * 0.2 - e1 * r * 1.8 + e2 * r * 1.2, base - f * r * 1.6 - e1 * r * 1.2 - e2 * r * 0.8, 3, r * 0.14, r * 0.35, e2, {"bias": bias})
	# capacitor banks low on both flanks
	for sd: float in [1.0, -1.0]:
		var cb := bc + e1 * sd * r * 2.5 - e2 * r * 1.15
		shell(S, T, cb - f * bl * 0.44, cb + f * bl * 0.44, e2, Vector2(r * 0.55, r * 0.6), Vector2(r * 0.55, r * 0.6), {"col": K.ALLOY, "bias": bias + 0.005})
		for k in 4:
			var p := cb + e1 * sd * r * 0.5 + f * bl * (-0.3 + 0.2 * k)
			M.cyl(pt, T, p - e1 * sd * r * 0.05, e1 * sd, r * 0.48, r * 0.07, 6, K.rp(K.BRONZE), {}, PI / 6.0)
			M.cyl(pt, T, p + e1 * sd * r * 0.12, e1 * sd, r * 0.38, r * 0.12, 6, K.rp(gl(g2)), gopt(g2), PI / 6.0)
			M.cyl(pt, T, p + e1 * sd * r * 0.26, e1 * sd, r * 0.2, r * 0.04, 6, K.rp(K.BRONZE_L), {}, PI / 6.0)
	# targeting array block on the breech top (left)
	var tb := bc + e2 * r * 2.95 + e1 * r * 1.2 + f * bl * 0.15
	shell(S, T, tb - f * r * 0.8, tb + f * r * 0.6, e2, Vector2(r * 0.45, r * 0.4), Vector2(r * 0.5, r * 0.45), {"col": K.ALLOY_K, "bias": bias + 0.012})
	sensor_array(S, T, tb + f * r * 0.65, f, e2, r * 0.9, "turret", {"glow": maxf(glow, 0.5), "bias": bias + 0.012})
	# barrel
	var b0 := base + f * (bl - rc)
	var b1 := base + f * (length - rc)
	var L := b0.distance_to(b1)
	M.cyl(pt, T, (b0 + b1) * 0.5, f, r * 1.15, L * 0.5, 6, K.rp(K.ALLOY_K), {}, PI / 6.0)
	for i in 3:
		fin_ring(S, T, b0.lerp(b1, 0.05 + 0.07 * i), f, r * 1.12, r * 0.75, 8, {"bias": bias})
		M.cyl(pt, T, b0.lerp(b1, 0.05 + 0.07 * i), f, r * 1.3, L * 0.008, 8, K.rp(K.BRONZE), {}, PI / 8.0)
	var nc := int(opt.get("coils", 5))
	for i in nc:
		var t := lerpf(0.3, 0.76, i / float(maxi(1, nc - 1)))
		var p := b0.lerp(b1, t)
		M.cyl(pt, T, p + f * L * 0.03, f, r * 1.52, L * 0.036, 8, K.rp(gl(g2)), gopt(g2), PI / 8.0)
		for k in 4:   # windings: dark alloy and tarnished bronze (never a solid gold block at 1x)
			M.cyl(pt, T, p + f * L * 0.019 * k, f, r * 1.62, L * 0.0055, 8, K.rp(K.BRONZE if k % 3 == 0 else K.ALLOY_K), {}, PI / 8.0)
	for sd: float in [1.0, -1.0]:
		rune_line(S, T, b0.lerp(b1, 0.26) + e1 * sd * r * 1.08, b0.lerp(b1, 0.8) + e1 * sd * r * 1.08, e1 * sd, r * 0.16, g2, 6, 160 + int(sd))
	# recoil dampers: breech -> barrel collar
	var cl := b0.lerp(b1, 0.24)
	M.cyl(pt, T, cl, f, r * 1.75, L * 0.025, 8, K.rp(K.BRONZE), {}, PI / 8.0)
	for sd: float in [1.0, -1.0]:
		piston(S, T, bc + f * bl * 0.25 + e1 * sd * r * 1.5 + e2 * r * 1.45, cl + e1 * sd * r * 1.25 + e2 * r * 1.25, r * 0.28, {"bias": bias + 0.012})
	# emitter crown
	var mz := b1
	M.cyl(pt, T, mz - f * r * 0.65, f, r * 1.9, r * 0.65, 8, K.rp(K.ALLOY), {}, PI / 8.0)
	M.cyl(pt, T, mz - f * r * 1.35, f, r * 2.02, r * 0.1, 8, K.rp(K.BRONZE), {}, PI / 8.0)
	for k in 8:
		var an := TAU * k / 8.0
		var nn := e1 * cos(an) + e2 * sin(an)
		stroke(pt, T, mz - f * r * 1.05 + nn * r * 1.9, mz - f * r * 0.3 + nn * r * 1.9, r * 0.36, gl(g2), nn)
	for k in 6:
		var an := TAU * k / 6.0 + PI / 6.0
		var nn := e1 * cos(an) + e2 * sin(an)
		var p0 := mz + nn * r * 1.5
		var p1 := mz + nn * r * 2.0 + f * r * 1.5
		shell(S, T, p0, p1, nn, Vector2(r * 0.24, r * 0.2), Vector2(r * 0.2, r * 0.16), {"col": K.ALLOY, "bias": bias + 0.01})
		H.spike(pt, T, p1, mz + nn * r * 1.15 + f * r * 2.9, r * 0.2, K.rp(K.BRONZE_L))
	M.cyl(pt, T, mz + f * r * 0.08, f, r * 1.3, r * 0.1, 8, K.rp(K.BRONZE_L), {}, PI / 8.0)
	# emitter: a dark bore; the lens lights only while charging (an always-lit round lens read as a single eye head-on)
	M.cyl(pt, T, mz + f * r * 0.22, f, r * 1.0, r * 0.08, 8, K.rp(RECESS), {}, PI / 8.0)
	if chg > 0.05:
		M.cyl(pt, T, mz + f * r * 0.3, f, r * 0.55, r * 0.05, 6, K.rp(K.CRYSTAL), gopt(g2))
	if chg > 0.05 and K.FX:
		AL.charge(S, T, mz + f * r * 2.0, r * 1.8, chg, int(opt.get("seed", 0)))
	return {"muzzle": mz + f * r * 3.0, "dir": f, "breech": bc}


## Heavy plasma mortar / artillery pod v2 (AQ1, AQ5, AQ7; owner 03:32 gun bar): a short, fat siege tube in an armoured
## pod. Pod: faceted cradle housing with split riveted panels (sigil + lit runes on top, team insets on the flanks), bronze
## corner rails, a lit louvre vent low on each flank, trunnion actuators (the elevation axis), a ready-rack of plasma
## shells (bronze casings, venom warheads) on the right flank, cable connector at the rear. Tube: hex barrel with three
## heavy coil packs (bronze windings over lit field bands), a heat-sink fin ring, two recoil cylinders, a flared, ported
## muzzle brake with lit ports and a four-prong cluster. base = pod rear, fwd = the tube's line, up; length = overall (m),
## r = bore radius. opt: glow, charge 0..1 (wind-up), recoil 0..1, team, rounds (3), seed, bias.
## Returns {muzzle, dir, trunnion}.
static func mortar_v2(S: Array, T: Dictionary, base: Vector3, fwd: Vector3, up: Vector3, length: float, r: float, opt := {}) -> Dictionary:
	var f := fwd.normalized()
	var e1 := up.cross(f).normalized()
	var e2 := f.cross(e1).normalized()
	var glow := float(opt.get("glow", 0.7))
	var chg := float(opt.get("charge", 0.0))
	var g2 := clampf(glow + 0.4 * chg, 0.0, 1.0)
	var bias := float(opt.get("bias", 0.0))
	var team := bool(opt.get("team", false))
	var rcl := float(opt.get("recoil", 0.0)) * length * 0.08
	var pl := length * 0.42
	var w := r * 2.4
	var h := r * 2.1
	var pc := base + f * pl * 0.5
	var pt := M.part(S, 1, bias + 0.01)
	shell(S, T, base, base + f * pl, e2, Vector2(w, h), Vector2(w * 0.9, h * 0.86), {"col": K.ALLOY_K, "keel": 0.18, "bias": bias})
	panel(S, T, pc + e2 * h * 1.12, e2, f, w * 1.5, pl * 0.92, r * 0.26, {"split": 2, "rivets": 3, "rim": r * 0.07, "sigil": true, "sig_at": Vector2(0.0, 0.18), "sig_k": 0.5,
		"runes": 3, "rune_at": Vector2(0.0, -0.28), "glow": g2, "seed": 171, "bias": bias + 0.01, "kind": "trap"})
	for sd: float in [1.0, -1.0]:
		panel(S, T, pc + e1 * sd * w * 0.98 + e2 * h * 0.25, e1 * sd, f, h * 1.0, pl * 0.9, r * 0.24, {"split": 2, "rivets": 3, "rim": r * 0.06, "team": team,
			"team_k": Vector2(0.5, 0.42), "team_at": Vector2(0.0, 0.18), "runes": 0 if team else 2, "glow": g2, "seed": 172 + int(sd), "bias": bias + 0.01})
		vent(S, T, pc + e1 * sd * w * 0.93 - e2 * h * 0.55, e1 * sd, f, h * 0.55, pl * 0.6, {"slats": 4, "glow": g2, "open": chg, "bias": bias + 0.02})
		actuator(S, T, pc + f * pl * 0.12 + e1 * sd * (w + r * 0.35), e1, r * 1.0, r * 0.32, g2, {"bias": bias + 0.015})
		for b: float in [1.0, -1.0]:
			var o := e1 * sd * w * 0.97 + e2 * b * h * 0.95
			shell(S, T, base + o + f * pl * 0.03, base + o + f * pl * 0.97, e2 * b, Vector2(r * 0.16, r * 0.16), Vector2(r * 0.16, r * 0.16), {"col": K.BRONZE, "bias": bias + 0.012})
	panel(S, T, base - f * r * 0.1, -f, e2, w * 1.7, h * 1.7, r * 0.22, {"rivets": 2, "rim": r * 0.05, "bias": bias + 0.01})
	shell(S, T, base - f * r * 0.2, base - f * r * 0.75, e2, Vector2(r * 0.7, r * 0.55), Vector2(r * 0.55, r * 0.45), {"col": K.ALLOY, "bias": bias + 0.01})
	# ready-rack: plasma shells on the right flank
	var nrd := int(opt.get("rounds", 3))
	for k in nrd:
		var p := pc - e1 * (w + r * 0.55) + e2 * h * (0.55 - 0.55 * k) - f * pl * 0.2
		M.cyl(pt, T, p, f, r * 0.42, pl * 0.22, 6, K.rp(K.BRONZE), {}, PI / 6.0)
		M.cyl(pt, T, p - f * pl * 0.2, f, r * 0.48, r * 0.08, 6, K.rp(K.BRONZE_L), {}, PI / 6.0)
		K.cone(pt, T, p + f * pl * 0.2, p + f * (pl * 0.2 + r * 1.1), r * 0.4, K.rp(gl(g2)), 6)
	shell(S, T, pc - e1 * (w + r * 0.15) - e2 * h * 0.6 - f * pl * 0.45, pc - e1 * (w + r * 0.15) - e2 * h * 0.6 + f * pl * 0.1, e2, Vector2(r * 0.2, r * 0.12), Vector2(r * 0.2, r * 0.12),
		{"col": K.ALLOY, "bias": bias + 0.01})
	# tube
	var b0 := base + f * (pl * 0.9 - rcl)
	var b1 := base + f * (length - rcl)
	var L := b0.distance_to(b1)
	M.cyl(pt, T, (b0 + b1) * 0.5, f, r * 1.35, L * 0.5, 6, K.rp(K.ALLOY_K), {}, PI / 6.0)
	M.cyl(pt, T, b0, f, r * 1.8, L * 0.05, 8, K.rp(K.BRONZE), {}, PI / 8.0)
	fin_ring(S, T, b0.lerp(b1, 0.14), f, r * 1.32, r * 0.7, 8, {"bias": bias})
	for i in 3:
		var p := b0.lerp(b1, 0.3 + 0.2 * i)
		M.cyl(pt, T, p + f * L * 0.035, f, r * 1.62, L * 0.045, 8, K.rp(gl(g2)), gopt(g2), PI / 8.0)
		for k in 3:
			M.cyl(pt, T, p + f * L * 0.035 * k, f, r * 1.8, L * 0.008, 8, K.rp(K.BRONZE if k != 1 else K.BRONZE_L), {}, PI / 8.0)
	for sd: float in [1.0, -1.0]:
		piston(S, T, pc + f * pl * 0.42 + e1 * sd * r * 1.25 + e2 * r * 1.35, b0.lerp(b1, 0.55) + e1 * sd * r * 1.1 + e2 * r * 1.2, r * 0.24, {"bias": bias + 0.012})
	# flared, ported muzzle brake + prongs
	var mz := b1
	M.cyl(pt, T, mz - f * r * 0.5, f, r * 1.75, r * 0.5, 8, K.rp(K.ALLOY), {}, PI / 8.0)
	M.cyl(pt, T, mz + f * r * 0.12, f, r * 1.95, r * 0.12, 8, K.rp(K.BRONZE_L), {}, PI / 8.0)
	for k in 4:
		var an := TAU * k / 4.0
		var nn := e1 * cos(an) + e2 * sin(an)
		stroke(pt, T, mz - f * r * 0.85 + nn * r * 1.78, mz - f * r * 0.2 + nn * r * 1.78, r * 0.42, gl(g2), nn)
		var nq := e1 * cos(an + PI * 0.25) + e2 * sin(an + PI * 0.25)
		H.spike(pt, T, mz + nq * r * 1.5 + f * r * 0.2, mz + nq * r * 1.85 + f * r * 1.4, r * 0.22, K.rp(K.BRONZE_L))
	M.cyl(pt, T, mz + f * r * 0.2, f, r * 1.05, r * 0.05, 8, K.rp(RECESS), {}, PI / 8.0)   # dark bore (no glowing disc: never reads as an eye)
	if chg > 0.05:
		M.cyl(pt, T, mz + f * r * 0.24, f, r * 0.42, r * 0.04, 6, K.rp(gl(g2)), gopt(g2))
	if chg > 0.05 and K.FX:
		AL.charge(S, T, mz + f * r * 1.6, r * 1.5, chg, int(opt.get("seed", 0)))
	return {"muzzle": mz + f * r * 1.5, "dir": f, "trunnion": pc + f * pl * 0.12}
