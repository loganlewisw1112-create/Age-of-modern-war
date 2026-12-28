extends RefCounted
## Throwing and blast helpers for the back charges (made by `gren`; used by throw_frag, roll_charge, kick_grenade_back, throw_emp, smoke_screen).   const C = preload("../charge_fx.gd")
## HAND   C.track(X, ks, t)        item from keys [[t, centre, knuckle direction, back of the hand], ...] given in frame X (C.chest(d), or Transform3D.IDENTITY for body space).
##        C.held(d, i, off, ks, t) the same, but it starts in dock i at time off: 6 cm straight off the magnet, then round to the keys. G.hold(item, -item.x, curl) is the hand for both.
##        C.reach(d, k, h)         a hand pulled within the arm's reach.
## THROW  C.disc(key, X, v, w, secs, e, mu)  rigid 12 cm disc under 9.81 m/s2: bounces, tumbles, rolls, stops by friction (soil = speed kept at each knock: 0.55 earth, 0.85 concrete). Cached Array of Transform3D at 480 Hz; read with C.at(list, age).
## BLAST  C.frag(S, T, p, age, size)  hard flash (2 frames), pressure dust ring, fragments, thin smoke.   C.scorch(S, T, p, r, age)
##        C.emp(S, T, p, age, r)      ice-blue pulse ring.   C.arcs(S, T, points, t, amount, seed)  short arcs that crawl between points on metal.
##        C.fume(S, can, slot, half, age, n, a, ...)  smoke from a smoke charge: thin puffs that leave the can one by one and fill an ellipsoid (centre slot, half sizes half). They have real depth, so a body sinks into it.
##        C.bank(S, c, r, t, grow, n, a, ...)  a standing bank of dust or smoke.   C.bowl(...)  a disc rolled along the floor on its edge.
const R = preload("rig.gd")
const B = preload("blackline_model.gd")
const G = preload("gear.gd")
const K = preload("terrain_kit.gd")
const UP := Vector3(0, 0, 1)

static func hs(i: float, k := 0.0) -> float:
	return fposmod(sin(i * 12.9898 + k * 78.233 + 1.7) * 43758.5453, 1.0)

# ---------------------------------------------------------------- frames, hands
static func chest(d: Dictionary) -> Transform3D:
	var f: Dictionary = R.frames(d).chest
	return Transform3D(K.basf(f), f.pos)

static func pelvis(d: Dictionary) -> Transform3D:
	var f: Dictionary = R.frames(d).pelvis
	return Transform3D(K.basf(f), f.pos)

static func track(X: Transform3D, ks: Array, t: float) -> Dictionary:
	var a := K.frm(ks.map(func(q): return [q[0], q[1], K.bas(-(q[2] as Vector3), q[3])]), t)
	var b: Basis = X.basis * (a[1] as Basis)
	return {"p": X * (a[0] as Vector3), "x": b.x, "z": b.z}

static func held(d: Dictionary, i: int, off: float, ks: Array, t: float) -> Dictionary:
	var a := G.dock(d, i, 0.10 * R.ss(off, off + 0.13, t))
	var w := R.ss(off + 0.07, float(ks[0][0]) + 0.02, t)
	return a if w <= 0.0 else R.mix_item(a, track(chest(d), ks, t), w)

static func hand(it: Dictionary, curl := 0.62) -> Dictionary:
	return G.hold(it, -(it.x as Vector3), curl)

static func reach(d: Dictionary, k: String, h, mx := 0.597) -> Dictionary:
	var g := R.grip(d, h, k).duplicate()
	var s: Vector3 = R.frames(d)["shoulder_" + k]
	g.p = s + ((g.p as Vector3) - s).limit_length(mx)
	return g

## Rifle in the left hand while the right one works: keys [[t, butt, bore, top], ...] in the chest's frame; w = 1 is the aimed rifle in front of the eye.
static func gun(d: Dictionary, w: float, rd: Vector3, rec: float, ks: Array, t: float) -> void:
	var a := K.frm(ks.map(func(q): return [q[0], q[1], K.bas(q[2], q[3])]), t)
	K.gun(d, w, rd, rec, a[0], (a[1] as Basis).x, (a[1] as Basis).z)

static func pole(d: Dictionary, k: String, v: Vector3) -> void:      # elbow direction given in the chest's frame
	d["pole" + k] = chest(d).basis * v

# ---------------------------------------------------------------- the thing in the air
static var cache := {}
static func disc(key: String, X: Transform3D, v: Vector3, w: Vector3, secs: float, e := 0.28, mu := 0.50, r := 0.062, h := 0.0165, soil := 0.55) -> Array:
	if cache.has(key):
		return cache[key]
	const DT := 1.0 / 480.0
	var pts: Array = []
	for i in 16:
		for z: float in [-h, h]:
			pts.append(Vector3(cos(TAU * i / 16.0) * r, sin(TAU * i / 16.0) * r, z))
	var ix := 1.0 / ((3.0 * r * r + 4.0 * h * h) / 12.0)
	var ii := Vector3(ix, ix, 2.0 / (r * r))
	var b := X.basis.orthonormalized()
	var o := X.origin
	var out: Array = [X]
	var free := 1.0
	for n in int(secs / DT):
		v.z -= 9.81 * DT
		var touch := false
		if o.z < r + 0.01:
			var bt := b.transposed()
			for it in 4:
				for q: Vector3 in pts:
					var p := b * q
					if o.z + p.z > 0.0003:
						continue
					touch = true
					var vp := v + w.cross(p)
					if vp.z >= 0.0:
						continue
					var kn: float = 1.0 + (b * ((bt * p.cross(UP)) * ii)).cross(p).z
					var j := -vp.z * (1.0 + (e if it == 0 and vp.z < -0.30 else 0.0)) / kn
					v += UP * j
					w += b * ((bt * p.cross(UP * j)) * ii)
					vp = v + w.cross(p)
					var vt := Vector3(vp.x, vp.y, 0)
					if vt.length() > 0.0001:
						var u := vt.normalized()
						var kt: float = 1.0 + (b * ((bt * p.cross(u)) * ii)).cross(p).dot(u)
						var f := -u * minf(mu * j, vt.length() / kt)
						v += f
						w += b * ((bt * p.cross(f)) * ii)
		if touch and free > 0.03 :      # earth gives under a hard knock and eats part of the speed
			v = Vector3(v.x * soil, v.y * soil, v.z)
			w *= soil
		free = 0.0 if touch else free + DT
		if touch:
			v *= 0.996
			w *= 0.982
			if v.length() < 0.05 and w.length() < 1.2 and absf(b.z.z) > 0.97:
				v *= 0.9
				w *= 0.85
		o += v * DT
		if w.length() > 0.0001:
			b = (Basis(w.normalized(), w.length() * DT) * b).orthonormalized()
		var low := 0.0
		for q: Vector3 in pts:
			low = minf(low, o.z + (b * q).z)
		o.z -= low
		out.append(Transform3D(b, o))
	cache[key] = out
	return out

static func at(a: Array, d: float) -> Transform3D:
	var f := clampf(d * 480.0, 0.0, a.size() - 1.001)
	return (a[int(f)] as Transform3D).interpolate_with(a[int(f) + 1], f - int(f))

## Moments a flight touches the ground: [[age, point], ...] (first n hard knocks), for dust and sound-like details.
static func knocks(a: Array, n := 3) -> Array:
	var o: Array = []
	var up := true
	for i in range(1, a.size()):
		var z: float = (a[i] as Transform3D).origin.z
		var z0: float = (a[i - 1] as Transform3D).origin.z
		if z < z0:
			up = false
		elif z > z0 + 0.0004 and not up:
			up = true
			o.append([i / 480.0, (a[i] as Transform3D).origin * Vector3(1, 1, 0)])
			if o.size() >= n:
				break
	return o

# ---------------------------------------------------------------- blasts
static func frag(S: Array, T: Dictionary, p: Vector3, d: float, size := 1.0) -> void:
	if d < 0.0 or d > 2.6:
		return
	var pt := R.M.part(S, 8)
	var sd := p.x * 3.1 + p.y * 1.7
	if d < 0.075:      # the flash: hard, white, gone in two frames
		var g := d / 0.075
		for e: Array in [[0.62, Color(1.0, 0.55, 0.22, 0.26)], [0.42, Color(1.0, 0.80, 0.45, 0.45)], [0.24, Color(1.0, 0.97, 0.88, 0.85)]]:
			var c: Color = e[1]
			R.puff(pt, p + UP * 0.10 * size, float(e[0]) * size * (0.75 + 0.45 * g), Color(c.r, c.g, c.b, c.a * (1.0 - 0.75 * g)))
		for j in 6:      # the case bursting
			var a := j * TAU / 6.0 + 1.6 * hs(j, sd)
			var u := Vector3(cos(a), sin(a), 0.15 + 0.8 * hs(j, sd + 3.0)).normalized()
			R.M.dline(pt, T, p + UP * 0.06 + u * 0.25 * size, p + UP * 0.06 + u * (0.45 + 0.55 * hs(j, sd + 5.0)) * size * (0.7 + 0.5 * g), Color(1.0, 0.88, 0.62, 0.9 - 0.5 * g))
	if d < 0.62:      # pressure ring: dust torn off the ground, very fast, then hanging
		var g := d / 0.62
		var rr := (0.25 + 1.75 * (1.0 - exp(-8.5 * d))) * size
		for j in 44:
			var a := TAU * j / 44.0 + 0.1 * hs(j, sd)
			R.puff(pt, p * Vector3(1, 1, 0) + Vector3(cos(a), sin(a), 0) * rr * (0.80 + 0.26 * hs(j, sd + 1.0)) + UP * (0.05 + 0.16 * g * hs(j, sd + 2.0)), (0.13 + 0.26 * sqrt(g) * (0.6 + 0.8 * hs(j, sd + 4.0))) * size, Color(0.70, 0.68, 0.59, 0.10 * pow(1.0 - g, 1.2)))
	if d > 0.045 and d < 1.1:      # soil in fingers
		var g := d / 1.1
		for j in 8:
			var h := hs(j, sd + 7.0)
			var a := j * 0.785 + h
			var v := Vector3(cos(a), sin(a), 0) * (0.7 + 1.6 * h) + UP * (3.0 + 2.2 * hs(j, sd + 8.0))
			for i in 5:
				var b := d * (1.0 - 0.16 * i)
				var q := v * (1.0 - exp(-3.2 * b)) / 3.2 - UP * 2.6 * b * b
				if q.z > -0.02:
					R.puff(pt, p + (q + UP * 0.05) * size, (0.07 + 0.045 * i + 0.16 * g) * size, Color(0.37, 0.38, 0.29, 0.25 * pow(1.0 - g, 1.1)))
	for j in 34:      # fragments: the fast ones are only a line, the clods fall back
		var h := hs(j, sd + 9.0)
		var h2 := hs(j, sd + 11.0)
		var fast := j < 14
		var v := Vector3(cos(h * TAU), sin(h * TAU), 0.10 + 0.9 * h2 * h2).normalized() * ((26.0 + 22.0 * h2) if fast else (2.2 + 4.2 * h2)) + (Vector3.ZERO if fast else UP * (1.6 + 2.2 * h))
		var q := p + UP * 0.05 + v * d - UP * 4.905 * d * d
		if fast:
			if d < 0.07:
				R.M.dline(pt, T, q - v * 0.013, q, Color8(255, 196, 120) if j % 2 else Color8(70, 62, 50))
		elif q.z > 0.0 and d < 1.4:
			var c := Vector3(cos(d * 21.0 + j), sin(d * 21.0 + j), sin(d * 17.0 + j)) * (0.010 + 0.016 * h) * size
			R.M.dpoly(pt, T, [q - c, q + c.cross(UP) * 1.2, q + c, q - c.cross(UP) * 1.2], Color8(48, 42, 34))
	for j in 12:      # the dust it stands in: a low heap that swells fast and then only thins out
		var h := hs(j, sd + 13.0)
		var g := d / (1.8 + 0.8 * h)
		if g < 1.0 and d > 0.045:
			var u := Vector3(cos(j * 2.399 + 0.6), sin(j * 2.399 + 0.6), 0) * (0.18 + 0.55 * sqrt(j / 12.0)) * (1.0 - exp(-9.0 * d))
			R.puff(pt, p + (u + UP * (0.10 + (0.25 + 0.75 * h) * (1.0 - exp(-4.5 * d))) + Vector3(0.05, 0.10, 0) * d) * size, (0.14 + 0.30 * (1.0 - exp(-6.0 * d)) + 0.12 * g) * size, Color(0.53, 0.54, 0.45, 0.26 * pow(1.0 - g, 1.2)))
	for j in 9:      # smoke: thin, grey, it drifts
		var h := hs(j, sd + 5.0)
		var a := d - 0.03 - 0.05 * h
		if a < 0.0:
			continue
		var g := clampf(a / 2.4, 0.0, 1.0)
		var u := Vector3(cos(j * 2.399), sin(j * 2.399), 0) * (0.15 + 0.60 * h) * (1.0 - exp(-4.0 * a))
		R.puff(pt, p + (u + UP * (0.12 + (0.55 + 0.75 * h) * (1.0 - exp(-1.5 * a))) + Vector3(0.10, 0.16, 0) * a) * size, (0.20 + 0.42 * sqrt(g)) * size, Color(0.36, 0.39, 0.36, 0.22 * minf(1.0, a * 9.0) * pow(1.0 - g, 1.3)))

static func scorch(S: Array, T: Dictionary, p: Vector3, r: float, d: float) -> void:
	if d < 0.03:
		return
	var pt := R.M.part(S, -1)
	for e: Array in [[1.0, 0.16, 1.0], [0.68, 0.22, 4.0], [0.36, 0.28, 7.0]]:
		var w: Array = []
		for i in 18:
			var a := TAU * i / 18.0
			var k := 1.0 + 0.20 * sin(a * 3.0 + float(e[2])) + 0.13 * sin(a * 7.0 + float(e[2]) * 2.0)
			w.append(Vector3(p.x + cos(a) * r * k * float(e[0]), p.y + sin(a) * r * k * float(e[0]), 0.002 + 0.001 * float(e[0])))
		R.M.dpoly(pt, T, w, Color(0.10, 0.09, 0.075, e[1]))

## EMP: one sharp ice-blue pulse: a core glint, a thin shell that runs out along the ground, gone in a quarter of a second.
static func emp(S: Array, T: Dictionary, p: Vector3, d: float, r := 2.2) -> void:
	if d < 0.0 or d > 0.34:
		return
	var pt := R.M.part(S, 8)
	var ice := Color(0.38, 0.77, 1.0)
	if d < 0.10:
		var g := d / 0.10
		R.puff(pt, p, 0.34 * (0.6 + 0.6 * g), Color(ice.r, ice.g, ice.b, 0.34 * (1.0 - g)))
		R.puff(pt, p, 0.17, Color(0.86, 0.96, 1.0, 0.85 * (1.0 - g)))
	var g := d / 0.34
	var rr := 0.10 + r * (1.0 - pow(1.0 - g, 2.2))
	for e: Array in [[0.0, 0.95], [-0.06, 0.45], [-0.13, 0.22]]:
		var q := maxf(0.02, rr + float(e[0]))
		for i in 48:
			var a := TAU * i / 48.0
			var b := TAU * (i + 1) / 48.0
			R.M.dline(pt, T, Vector3(p.x + cos(a) * q, p.y + sin(a) * q, 0.03), Vector3(p.x + cos(b) * q, p.y + sin(b) * q, 0.03), Color(0.62, 0.88, 1.0, float(e[1]) * pow(1.0 - g, 1.1)))
			if q > 0.15:      # the shell above the ground, thinner with height
				for z: float in [0.35, 0.70]:
					var c := sqrt(maxf(0.0, 1.0 - z * z))
					R.M.dline(pt, T, p * Vector3(1, 1, 0) + Vector3(cos(a) * q * c, sin(a) * q * c, q * z), p * Vector3(1, 1, 0) + Vector3(cos(b) * q * c, sin(b) * q * c, q * z), Color(0.62, 0.88, 1.0, float(e[1]) * 0.26 * (1.0 - g) * (1.0 - g)))

## Short arcs crawling over metal: each lives about 0.05 s between two neighbouring points of pts (world space).
static func arcs(S: Array, T: Dictionary, pts: Array, t: float, amount := 1.0, seed := 0) -> void:
	if amount <= 0.0:
		return
	var pt := R.M.part(S, 8)
	var n := int(t / 0.05)
	for i in 5:
		if hs(i, n + seed) > 0.75 * amount:
			continue
		var j := int(hs(i + 9.0, n + seed) * (pts.size() - 1))
		var a: Vector3 = pts[j]
		var b: Vector3 = a.lerp(pts[j + 1], 0.5 + 0.5 * hs(i + 3.0, n))
		var last := a
		for m in range(1, 6):
			var q := a.lerp(b, m / 5.0) + Vector3(hs(m, i + n) - 0.5, hs(m + 7.0, i + n) - 0.5, hs(m + 13.0, i + n) - 0.5) * 0.10 * (1.0 if m < 5 else 0.2)
			R.M.dline(pt, T, last, q, Color(0.72, 0.92, 1.0, 0.95))
			last = q
		R.puff(pt, a, 0.035, Color(0.45, 0.80, 1.0, 0.40))

static func flash(S: Array, T: Dictionary, m: Vector3, dir: Vector3, d: float) -> void:      # an unsilenced enemy carbine
	if d < 0.0 or d > 0.035:
		return
	var pt := R.M.part(S, 8)
	R.puff(pt, m + dir * 0.06, 0.075, Color(1.0, 0.62, 0.28, 0.45))
	R.puff(pt, m + dir * 0.05, 0.040, Color(1.0, 0.93, 0.75, 0.85))
	R.M.dline(pt, T, m, m + dir * 0.24, Color(1.0, 0.85, 0.5, 0.9))

static func chip(S: Array, T: Dictionary, p: Vector3, n: Vector3, d: float, seed := 1) -> void:      # a round strikes concrete
	if d < 0.0 or d > 0.5:
		return
	R.sparks(S, T, p, d, 5, 2.4, n, 0.16, seed)
	K.dust(S, p, d, 0.07, n * 0.22, 0.5, 0.16)
	var pt := R.M.part(S, 8)
	for i in 5:
		var v := n * (0.8 + 1.4 * hs(i, seed)) + Vector3(hs(i, seed + 2.0) - 0.5, hs(i, seed + 3.0) - 0.5, 0.2 + hs(i, seed + 4.0)) * 1.8
		var q := p + v * d - UP * 4.905 * d * d
		if q.z > 0.0:
			R.M.dline(pt, T, q, q - v * 0.010, Color8(150, 150, 142))

# ---------------------------------------------------------------- a disc bowled along the floor on its edge
## C.bowl(key, p0, dir, v0, brake, bend, fall, T_FALL): p0 = first ground point, dir = heading (rad), v0 m/s, brake m/s2, bend = [[metres, curvature 1/m (minus = to the left)], ...], fall = age at which it
## starts to topple, then it rings down like a coin for tf seconds and lies flat, lid up. Cached Array of Transform3D at 480 Hz: read with C.at.
static func bowl(key: String, p0: Vector3, dir: float, v0: float, brake: float, bend: Array, fall: float, tf := 0.5, x0 := Vector3(1, 0, 0)) -> Array:
	if cache.has(key):
		return cache[key]
	const DT := 1.0 / 480.0
	const RR := 0.0635
	const H := 0.0165
	var out: Array = []
	var p := p0
	var h := dir
	var s := 0.0
	var v := v0
	var lean := 0.0
	var spin := 0.0
	var az := 0.0
	var tilt0 := 0.0
	var c := Vector3.ZERO
	var u0 := (x0 - Vector3(0, 1, 0) * x0.y).normalized()      # the way its top pointed in the hand
	spin = atan2(-u0.z, u0.x)
	for n in int((fall + tf + 0.3) / DT):
		var t := n * DT
		var nn: Vector3
		if t < fall:
			var k: float = R.curve(bend, s)
			v = maxf(0.25, v - brake * DT)
			h += k * v * DT
			p += Vector3(cos(h), sin(h), 0) * v * DT
			s += v * DT
			spin += v / RR * DT
			var want := atan(-k * v * v / 9.81) + 0.30 * R.ss(fall - 0.25, fall, t)
			lean = lerpf(lean, want, 1.0 - exp(-DT / 0.05)) + 0.0010 * sin(t * 31.0) * (1.0 if v < 1.5 else 0.3)
			az = h + PI * 0.5
			nn = Vector3(cos(az), sin(az), 0) * cos(lean) + UP * sin(lean)
			c = p + (UP * cos(lean) - Vector3(cos(az), sin(az), 0) * sin(lean)) * RR
			tilt0 = PI * 0.5 - lean
		else:
			var g := minf(1.0, (t - fall) / tf)
			var tl := tilt0 * pow(1.0 - g, 0.55)
			if g < 1.0:
				az -= (7.0 / sqrt(maxf(0.04, tl / tilt0))) * DT
				spin += v / RR * DT * (1.0 - g)
			v *= exp(-DT * 7.0)
			p += Vector3(cos(h), sin(h), 0) * v * DT
			nn = Vector3(cos(az), sin(az), 0) * sin(tl) + UP * cos(tl)
			var goal := p + UP * (RR * sin(tl) + H * cos(tl))
			c = Vector3(lerpf(c.x, goal.x, 0.02), lerpf(c.y, goal.y, 0.02), goal.z)
		var x := Vector3(cos(h), sin(h), 0)
		x = (x - nn * x.dot(nn)).normalized()
		out.append(Transform3D(Basis(x, nn.cross(x), nn) * Basis(UP, spin), c))
	cache[key] = out
	return out

## A bank of smoke or dust: n thin puffs filling an ellipsoid (r = half sizes) round c, each one turning over slowly. grow 0..1 = how far it has filled, a = opacity of one puff.
static func bank(S: Array, c: Vector3, r: Vector3, t: float, grow: float, n: int, a: float, col := Color(0.62, 0.64, 0.62), size := 0.42, seed := 0.0, drift := Vector3.ZERO) -> void:
	if grow <= 0.0 or a <= 0.0:
		return
	var pt := R.M.part(S, 8)
	for j in n:
		var h := hs(j, seed + 1.0)
		var an := j * 2.399 + t * (0.25 + 0.35 * h) * (1.0 if j % 2 else -1.0)
		var q := sqrt((j + 0.5) / n)
		var zz := hs(j, seed + 2.0)
		var o := Vector3(cos(an) * r.x * q, sin(an) * r.y * q, 0) * (0.25 + 0.75 * grow) * sqrt(maxf(0.0, 1.0 - 0.55 * zz * zz))
		var p := c + o + UP * (0.12 + zz * r.z * (0.25 + 0.75 * grow) + 0.05 * sin(t * 1.3 + j)) + drift * t * (0.6 + 0.8 * zz)
		var rad := size * (0.65 + 0.7 * hs(j, seed + 3.0)) * (0.35 + 0.65 * grow)
		var sh := 0.84 + 0.22 * zz + 0.06 * (hs(j, seed + 4.0) - 0.5)
		R.puff(pt, p, rad, Color(col.r * sh, col.g * sh, col.b * sh, a * (0.7 + 0.6 * hs(j, seed + 5.0)) * minf(1.0, grow * 2.5)))

## Smoke pouring out of a can: puff j leaves at j * pour / n, rushes out, slows, swells and turns over in its place. clear = [point, radius, share kept] thins it round one spot. drift = m/s of the whole bank.
static func fume(S: Array, can: Vector3, slot: Vector3, half: Vector3, age: float, n: int, a: float, pour := 1.1, size := 0.50, col := Color(0.60, 0.62, 0.60), seed := 0.0, drift := Vector3.ZERO, clear := []) -> void:
	if age <= 0.0:
		return
	var pt := R.M.part(S, 8)
	for j in n:
		var b := age - pour * pow(float(j) / n, 1.15)
		if b <= 0.0:
			continue
		var h := hs(j, seed + 1.0)
		var zz := fposmod(j * 0.618034 + h * 0.2, 1.0)
		var an := j * 2.399963 + b * 0.22 * (1.0 if j % 2 else -1.0)
		var q := sqrt(fposmod(j * 0.754878 + 0.31, 1.0)) * sqrt(maxf(0.12, 1.0 - 0.75 * zz * zz))
		var goal := slot + Vector3(cos(an) * half.x * q, sin(an) * half.y * q, (zz * 2.0 - 1.0) * half.z)
		var o := 1.0 - exp(-2.9 * b)
		var p := can.lerp(goal, o) + drift * age * (0.6 + 0.8 * zz) + Vector3(0.05 * sin(b * 1.1 + j), 0.05 * cos(b * 0.9 + j * 1.7), 0.04 * sin(b * 1.4 + j * 0.6)) * o
		var rad := size * (0.72 + 0.56 * hs(j, seed + 3.0)) * (0.16 + 0.84 * o) * (1.0 + 0.05 * b)
		p.z = maxf(p.z, rad * 0.45)
		var k := a * (0.75 + 0.5 * hs(j, seed + 5.0)) * minf(1.0, b * 6.0)
		if not clear.is_empty():
			k *= lerpf(float(clear[2]), 1.0, R.ss(float(clear[1]) * 0.4, float(clear[1]), p.distance_to(clear[0])))
		var sh := 0.80 + 0.26 * zz + 0.08 * (h - 0.5)      # lighter where the sky reaches it
		R.puff(pt, p, rad, Color(col.r * sh, col.g * sh, col.b * sh, k))
