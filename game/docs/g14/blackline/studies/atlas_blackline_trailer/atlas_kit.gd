extends RefCounted
## Atlas Heavy Industries paint, tyres and lettering for the HT-90 and its trailers. Metres: x forward, y right, z up.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const C = preload("../blackline_study/mastodon.gd")

const GRA := Color8(74, 75, 77)       # graphite body
const GRL := Color8(92, 93, 95)       # lighter panels
const GRD := Color8(52, 53, 56)       # dark panels
const CHS := Color8(38, 39, 41)       # chassis
const RUB := Color8(36, 36, 38)
const RIM := Color8(66, 68, 72)
const STL := Color8(120, 124, 130)
const GOLD := Color8(196, 124, 22)
const WHT := Color8(176, 178, 177)
const BLK := Color8(16, 17, 19)
const GLS := Color8(26, 34, 44)
const AMB := Color8(214, 122, 22)
const LMP := Color8(255, 246, 214)
const ZU := Vector3(0, 0, 1)
const XU := Vector3(1, 0, 0)

static func g(c: Color) -> Array:
	var o: Array = []
	for m: float in [0.40, 0.66, 1.0, 1.34, 1.66, 2.3]:
		m = minf(m, 0.86 / maxf(c.r, maxf(c.g, c.b)))      # bright paint keeps its hue
		o.append(Color(c.r * m, c.g * m, c.b * m))
	return o

## Flat plate, th thick behind its face, with a little wear on the rim.
static func plate(S, T, pts: Array, th: float, col: Color, up: Vector3, den := 0.18, dt := 0) -> Dictionary:
	var pt := M.part(S, 1)
	var n := C.nrm(pts)
	if n.dot(up) < 0.0:
		n = -n
	M.prism(pt, T, pts, -n * th, g(col), {"dt": dt})
	var c := Vector3.ZERO
	for p in pts:
		c += p
	c /= pts.size()
	for i in pts.size():
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[(i + 1) % pts.size()]
		C.wear(pt, T, a, b, n, c - (a + b) * 0.5, 0.025, den, Color8(150, 152, 156))
	return pt

static func q(pt, T, pts: Array, col: Color, n: Vector3, e := 0.008, team := false) -> void:
	M.dpoly(pt, T, pts.map(func(p): return p + n * e), col, n, team)

## Off-road tyre with side lugs, deep rim and bolted hub. T origin = wheel centre, s = side facing out.
static func tyre(S, T, s: float, R: float, w: float) -> void:
	var p := M.part(S, 2)
	var h := w * 0.5
	C.shade = 1.0
	var n := 26
	_lathe(p, T, [Vector2(R * 0.60, -h), Vector2(R * 0.90, -h), Vector2(R * 0.97, -h * 0.80), Vector2(R * 0.97, h * 0.80), Vector2(R * 0.90, h), Vector2(R * 0.64, h), Vector2(R * 0.60, h * 0.86)], s, R * 0.75, 0.0, n, RUB)
	_lathe(p, T, [Vector2(R * 0.60, h * 0.90), Vector2(R * 0.52, h * 0.30)], s, R, h * 1.6, n, RIM.darkened(0.25), true)
	_lathe(p, T, [Vector2(R * 0.52, h * 0.30), Vector2(R * 0.30, h * 0.36), Vector2(R * 0.27, h * 0.80)], s, 0.0, -h, n, RIM)
	_lathe(p, T, [Vector2(R * 0.27, h * 0.80), Vector2(0.0, h * 0.82)], s, 0.0, -h, 16, RIM.lightened(0.10))
	for i in 10:
		var t := TAU * i / 10.0
		C.disc(p, T, Vector3(cos(t) * R * 0.41, s * h * 0.36, sin(t) * R * 0.41), Vector3(0, s, 0), 0.020, STL, 6)
	for i in 6:
		var t := TAU * i / 6.0
		C.disc(p, T, Vector3(cos(t) * R * 0.17, s * (h * 0.82 + 0.004), sin(t) * R * 0.17), Vector3(0, s, 0), 0.016, BLK, 6)
	for r: float in [0.70, 0.80]:      # sidewall rings
		for i in n:
			var a := TAU * i / n
			var b := TAU * (i + 1) / n
			M.dline(p, T, Vector3(cos(a) * R * r, s * (h + 0.004), sin(a) * R * r), Vector3(cos(b) * R * r, s * (h + 0.004), sin(b) * R * r), RUB.lightened(0.16), Vector3(0, s, 0))
	var k := 22
	for i in k:
		for e: float in [-1.0, 1.0]:
			var a := TAU * (i + (0.5 if e > 0.0 else 0.0)) / k
			var d := TAU / k * 0.29
			var sk := d * 0.9 * e
			var ps: Array = []
			for v in [[a - d - sk, 0.04], [a + d - sk, 0.04], [a + d + sk * 0.2, h * 0.99], [a - d + sk * 0.2, h * 0.99]]:
				ps.append(Vector3(cos(v[0]) * R, e * float(v[1]), sin(v[0]) * R))
			var u := Vector3(cos(a), 0, sin(a))
			M.prism(p, T, ps, -u * R * 0.055, g(RUB.lightened(0.05)), {"edge": false})
			M.prism(p, T, [u.rotated(Vector3(0, 1, 0), 0.0) * R * 0.985 + Vector3(-sin(a), 0, cos(a)) * R * d * 0.8 + Vector3(0, e * h * 0.98, 0), u * R * 0.985 - Vector3(-sin(a), 0, cos(a)) * R * d * 0.8 + Vector3(0, e * h * 0.98, 0), u * R * 0.86 - Vector3(-sin(a), 0, cos(a)) * R * d * 0.6 + Vector3(0, e * h * 1.02, 0), u * R * 0.86 + Vector3(-sin(a), 0, cos(a)) * R * d * 0.6 + Vector3(0, e * h * 1.02, 0)], Vector3(0, -e * 0.03, 0), g(RUB.lightened(0.05)), {"edge": false})

static func _lathe(pt, T, prof: Array, s: float, rc: float, yc: float, n: int, col: Color, flip := false) -> void:
	for i in n:
		var t0 := TAU * i / n
		var t1 := TAU * (i + 1) / n
		var tm := (t0 + t1) * 0.5
		var c0 := Vector3(cos(t0), 0, sin(t0))
		var c1 := Vector3(cos(t1), 0, sin(t1))
		var ref := Vector3(cos(tm) * rc, s * (yc if not flip else 0.0), sin(tm) * rc)
		for j in prof.size() - 1:
			var p: Vector2 = prof[j]
			var r: Vector2 = prof[j + 1]
			var a := Vector3(0, s * p.y, 0)
			var b := Vector3(0, s * r.y, 0)
			M.face(pt, T, [c0 * p.x + a, c1 * p.x + a, c1 * r.x + b, c0 * r.x + b], ref, g(col), {"edge": false})

## The Atlas mark: a gold peak with a grey right leg. o = middle of its foot, u = reading direction, v = up, h = height.
static func logo(pt, T, o: Vector3, u: Vector3, v: Vector3, h: float, n: Vector3) -> void:
	var f := func(x: float, y: float) -> Vector3: return o + u * x * h + v * y * h
	q(pt, T, [f.call(-0.52, 0.0), f.call(-0.30, 0.0), f.call(0.06, 0.78), f.call(0.0, 1.0)], GOLD, n)
	q(pt, T, [f.call(0.0, 1.0), f.call(-0.04, 0.90), f.call(0.30, 0.16), f.call(0.52, 0.0)], WHT.darkened(0.12), n)
	q(pt, T, [f.call(0.02, 0.44), f.call(0.17, 0.12), f.call(0.02, 0.0), f.call(-0.13, 0.12)], GOLD.darkened(0.15), n)

const GLY := {"A": [[0, 0, .36, 1], [.36, 1, .72, 0], [.16, .30, .56, .30]], "T": [[0, .92, .70, .92], [.35, .9, .35, 0]], "L": [[.08, 1, .08, 0], [.08, .08, .60, .08]],
	"S": [[.62, .92, .08, .92], [.08, .92, .08, .52], [.08, .50, .60, .50], [.60, .50, .60, .08], [.60, .08, .02, .08]],
	"H": [[.08, 1, .08, 0], [.62, 1, .62, 0], [.08, .52, .62, .52]], "E": [[.08, 1, .08, 0], [.08, .92, .60, .92], [.08, .52, .54, .52], [.08, .08, .60, .08]],
	"V": [[0, 1, .35, 0], [.35, 0, .70, 1]], "Y": [[0, 1, .35, .46], [.35, .46, .70, 1], [.35, .50, .35, 0]], "I": [[.35, 1, .35, 0]], "N": [[.08, 1, .08, 0], [.08, 1, .62, 0], [.62, 1, .62, 0]],
	"D": [[.08, 1, .08, 0], [.08, .92, .56, .92], [.60, .86, .60, .14], [.08, .08, .56, .08]], "U": [[.08, 1, .08, .08], [.08, .08, .62, .08], [.62, 1, .62, .08]],
	"R": [[.08, 1, .08, 0], [.08, .92, .60, .92], [.60, .92, .60, .50], [.08, .50, .60, .50], [.28, .48, .62, 0]], " ": [],
	"0": [[.08, .92, .62, .92], [.08, .08, .62, .08], [.08, .92, .08, .08], [.62, .92, .62, .08]], "1": [[.36, 1, .36, 0]], "2": [[.08, .92, .62, .92], [.62, .92, .62, .50], [.08, .50, .62, .50], [.08, .50, .08, .08], [.08, .08, .62, .08]],
	"4": [[.08, 1, .08, .42], [.08, .42, .66, .42], [.54, 1, .54, 0]], "6": [[.62, .92, .08, .92], [.08, .92, .08, .08], [.08, .08, .62, .08], [.62, .08, .62, .50], [.08, .50, .62, .50]], "7": [[.08, .92, .62, .92], [.60, .9, .30, 0]]}
static func text(pt, T, s: String, o: Vector3, u: Vector3, v: Vector3, h: float, n: Vector3, col := WHT, w := 0.155) -> void:
	var x := 0.0
	for ch in s:
		if ch in "I1":
			x -= 0.22
		for k in GLY[ch]:
			var a := Vector2(k[0] + x, k[1])
			var b := Vector2(k[2] + x, k[3])
			var d := (b - a).normalized()
			var c := Vector2(-d.y, d.x) * w * 0.5
			if absf(d.y) > 0.4 and absf(d.x) > 0.1:      # slanted legs: cut flat at top and foot
				c = Vector2(w * 0.55, 0)
			else:
				a -= d * w * 0.5 * (1.0 if absf(d.x) > 0.9 else 0.0)
				b += d * w * 0.5 * (1.0 if absf(d.x) > 0.9 else 0.0)
			q(pt, T, [a + c, b + c, b - c, a - c].map(func(p): return o + u * p.x * h + v * p.y * h), col, n)
		x += 0.64 if ch in "I1" else (0.42 if ch == " " else 0.86)
	return

## Small unreadable stencil rows.
static func marks(pt, T, o: Vector3, u: Vector3, v: Vector3, len: float, h: float, rows: int, n: Vector3, col := WHT) -> void:
	for r in rows:
		var x := 0.0
		while x < len:
			var w := C.rng.randf_range(0.5, 1.2) * h
			var a := o + u * x - v * r * h * 1.7
			q(pt, T, [a, a + u * w, a + u * w + v * h, a + v * h], col, n)
			x += w + h * (0.35 if C.rng.randf() < 0.8 else 1.1)

## Black and gold warning stripes on a strip from a to b, w wide along v.
static func hazard(pt, T, a: Vector3, b: Vector3, v: Vector3, n: Vector3, pitch := 0.16) -> void:
	var d := (b - a).normalized()
	var k := int(a.distance_to(b) / pitch)
	q(pt, T, [a, b, b + v, a + v], BLK, n, 0.006)
	for i in k:
		var p := a + d * (i + 0.05) * a.distance_to(b) / k
		q(pt, T, [p, p + d * pitch * 0.45, p + d * pitch * 0.95 + v, p + d * pitch * 0.5 + v], GOLD, n, 0.010)

static func lamp(pt, T, c: Vector3, n: Vector3, r: float, col: Color, glow := 0.0) -> void:
	C.disc(pt, T, c + n * 0.004, n, r * 1.25, BLK, 14)
	C.disc(pt, T, c + n * 0.008, n, r, col, 14)
	if glow > 0.0:
		C.disc(pt, T, c + n * 0.014, n, r * 2.0, Color(col.r, col.g, col.b, glow), 16)
