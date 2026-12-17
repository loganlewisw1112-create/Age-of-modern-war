extends RefCounted
## G13 LOG-01a: the tunnel behind the portal's opening, painted per pixel. ONE painter for the game sprites (g13_portal_sprites.gd, back_launch and
## back_service) and the contact sheets and loops (g13_floor_portal_render.gd), so the sheet shows exactly what the game shows (B-050).
## `paint(img, o, kind)` repaints every pixel of `img` that is still the eye's black (14, 14, 16) in the game's projection, side o "n" or "w".
const K = preload("res://tools/art/g13_floor_kit.gd")
const PO = preload("res://tools/art/g13_floor_portal.gd")
const M = K.M
const P = K.P


## The tunnel inside the opening, painted per pixel in the game's own projection (parallel: depth rings do not shrink). A pixel of the opening is
## a ray into the bore: it runs away from the camera along (-1, -1 tiles, falling 3.27 m per tile) until it meets the invert (z = 0) or the round
## lining, and that point's depth along the axis (-y) decides its light: the view's own fall (portal_view13.gd fade_at: cubed over FADE_DEPTH
## 1.6 tiles) down to the eye's black, so a vehicle driving in is lit like the floor it stands on. Service: Atlas lining (ring joints every
## 1.5 m, segment joints, staggered), a slab invert with expansion joints, the lane's dashed centre line carried on from the wing, wall lamps.
## Launch: raw bored rock with cutter scoring and a muck-strewn floor. Only pixels that are still the eye's black are touched.
const BORE_BLACK := PO.BORE_BLACK
const RING_PITCH := 1.5    # m: one lining ring (Atlas segments are 1.5 m long)
const LAMP_PITCH := 3.0    # m: wall lamps along the bore
const LAMP_FIRST := 2.1
const BORE_SEGS := 7


static func _basis(o: String) -> Dictionary:
	var p0 := _scr(Vector3(0, 0, 0), o)
	return {"o": p0, "x": _scr(Vector3(1, 0, 0), o) - p0, "y": _scr(Vector3(0, 1, 0), o) - p0, "z": _scr(Vector3(0, 0, 1), o) - p0}


static func _is_eye_black(c: Color) -> bool:
	return c.a > 0.9 and absf(c.r8 - 14) <= 5 and absf(c.g8 - 14) <= 5 and absf(c.b8 - 16) <= 5


## Paint the bore into `img` (a back layer) for side o; kind "service" or "launch".
static func paint(img: Image, o: String, kind: String, inside := PackedVector2Array()) -> void:
	# `inside`: when given, only pixels inside this screen polygon (eye_poly) are repainted, for a whole-hall frame whose background is
	# also near the eye's black; the sprites pass nothing (their layer holds only the wing)
	var B := _basis(o)
	var X: Vector2 = B.x
	var Y: Vector2 = B.y
	var Z: Vector2 = B.z
	var t: float = (X + Y).dot(Z) / Z.dot(Z)   # fall per tile of ray (negative), keeps the screen point fixed
	var det: float = X.x * Z.y - X.y * Z.x
	var R: float = PO.EYE_R
	var W := img.get_width()
	var H := img.get_height()
	var ids := PackedInt32Array()
	ids.resize(W * H)
	ids.fill(-1)
	var cols := PackedColorArray()
	cols.resize(W * H)
	var any := false
	var box := Rect2i(0, 0, W, H)
	if not inside.is_empty():
		box = _bounds(inside).intersection(box)
	for py in range(box.position.y, box.end.y):
		for px in range(box.position.x, box.end.x):
			if not _is_eye_black(img.get_pixel(px, py)):
				continue
			if not inside.is_empty() and not Geometry2D.is_point_in_polygon(Vector2(px + 0.5, py + 0.5), inside):
				continue
			var q: Vector2 = Vector2(px + 0.5, py + 0.5) - (B.o as Vector2) - Y * PO.EYE_Y
			var x0: float = (q.x * Z.y - q.y * Z.x) / det
			var z0: float = (X.x * q.y - X.y * q.x) / det
			var u0: float = (x0 - PO.EYE_X) * 4.0
			var dz0: float = z0 - PO.EYE_Z
			var a: float = 16.0 + t * t
			var b: float = 2.0 * (-4.0 * u0 + t * dz0)
			var c: float = u0 * u0 + dz0 * dz0 - R * R
			var disc: float = maxf(b * b - 4.0 * a * c, 0.0)
			var s_c: float = (-b + sqrt(disc)) / (2.0 * a)
			var s_f: float = z0 / -t if z0 > 0.0 else 0.0
			var floor_hit: bool = s_f <= s_c
			var s: float = minf(s_f, s_c)
			var d: float = 4.0 * s                       # metres behind the wall plane
			var u: float = u0 - 4.0 * s                  # across the bore at the hit
			var zz: float = z0 + t * s
			var col: Color
			var id := 0
			if kind == "service":
				var r := _lined(floor_hit, u, zz, d)
				col = r[0]
				id = r[1]
			else:
				var r2 := _bored(floor_hit, u, zz, d, px, py)
				col = r2[0]
				id = r2[1]
			var lit: float = light(d)
			cols[py * W + px] = BORE_BLACK.lerp(col, lit) if lit > 0.0 else BORE_BLACK
			ids[py * W + px] = id
			any = true
	if not any:
		return
	for py in range(maxi(box.position.y, 1), box.end.y):   # joints: a 1 px darker line where the neighbour above or to the left is another piece
		for px in range(maxi(box.position.x, 1), box.end.x):
			var i := py * W + px
			if ids[i] < 0:
				continue
			var cc: Color = cols[i]
			var edge: bool = (ids[i - 1] >= 0 and ids[i - 1] != ids[i]) or (ids[i - W] >= 0 and ids[i - W] != ids[i])
			if edge and ids[i] % 10 == 1:   # id ends in 1: lining and slab pieces have joints, rock and lamps do not
				cc = cc.darkened(0.32)
			img.set_pixel(px, py, cc)
	for py in range(box.position.y, box.end.y):   # row 0 / column 0 and the rest
		if ids[py * W] >= 0:
			img.set_pixel(0, py, cols[py * W])
	for px in range(box.position.x, box.end.x):
		if ids[px] >= 0:
			img.set_pixel(px, 0, cols[px])


static func mul(c: Color, f: float) -> Color:
	return Color(clampf(c.r * f, 0.0, 1.0), clampf(c.g * f, 0.0, 1.0), clampf(c.b * f, 0.0, 1.0), c.a)


## The view's light fall behind the wall plane (portal_view13.gd fade_at), for d metres in.
static func light(d: float) -> float:
	return PO.depth_light(d)


## Lined bore (service). Returns [colour, piece id]; ids end in 1 where a joint line is wanted.
static func _lined(floor_hit: bool, u: float, zz: float, d: float) -> Array:
	var h := P.hn(int(floor(u * 3.0)), int(floor(d * 3.0)), 211)
	if floor_hit:
		var base := Color8(122, 122, 116)
		if absf(u) > 3.85:
			base = Color8(88, 90, 88)                       # kerb strip along the foot of the lining
		var col := base.lightened(0.05 * (h - 0.5))
		var ph := fposmod(d - 0.8, 2.0)
		if absf(u) < 0.14 and d >= 0.8 and ph < 1.0:        # the wing's dashed centre line, carried on
			col = Color8(226, 216, 186)
		var slab := int(floor(d / 6.0))
		return [mul(col, _pool(d, u, zz)), 1 + 10 * (2000 + slab * 3 + (1 if absf(u) > 3.85 else 0))]
	var phi := rad_to_deg(atan2(zz - PO.EYE_Z, u)) + 360.0
	var ring := int(floor(d / RING_PITCH))
	var seg := int(floor(phi / (360.0 / BORE_SEGS) + 0.5 * float(ring % 2)))
	var col2 := Color8(116, 118, 112).lightened(0.05 * (h - 0.5))
	if seg % 2 == 0:
		col2 = col2.darkened(0.04)
	var shade := 0.74 + 0.26 * clampf((zz - 1.0) / 6.0, 0.0, 1.0)   # the invert corner is darker, the shoulder takes the lamp light
	var lamp := _lamp_patch(zz, u, d)
	if lamp > 0.0:
		return [Color8(255, 236, 190).lerp(col2, 1.0 - lamp), 7]
	return [mul(col2, shade * _pool(d, u, zz)), 1 + 10 * (ring * 16 + seg % 16 + 1000)]


## A wall lamp: a 0.7 m x 0.4 m fixture on the lining at 5.2 m, every LAMP_PITCH along the bore. 1 when the point is on one.
static func _lamp_patch(zz: float, u: float, d: float) -> float:
	if u > 0.0:
		return 0.0
	var k := roundf((d - LAMP_FIRST) / LAMP_PITCH)
	if k < 0.0:
		return 0.0
	return 1.0 if absf(d - LAMP_FIRST - k * LAMP_PITCH) < 0.35 and absf(zz - 5.0) < 0.28 else 0.0


## Light pools of the lamps on lining and invert: up to +22 % within 2 m of a lamp along the bore.
static func _pool(d: float, _u: float, _zz: float) -> float:
	var k := roundf((d - LAMP_FIRST) / LAMP_PITCH)
	var dd := absf(d - LAMP_FIRST - maxf(k, 0.0) * LAMP_PITCH)
	return 1.0 + 0.22 * clampf(1.0 - dd / 2.0, 0.0, 1.0)


## Raw bored rock (launch): grey-brown rock with cutter scoring rings every 0.4 m of advance and a muck-strewn floor.
static func _bored(floor_hit: bool, u: float, zz: float, d: float, px: int, py: int) -> Array:
	var h := P.hn(px, py, 217)
	var n1 := _vn(u * 6.0, d * 6.0 + zz * 3.0, 4.0, 219)
	if floor_hit:
		# muck surface: warm, lighter than the rock, with the crawlers' two compacted tracks and a dark rubble kerb where it meets the wall (B-065)
		var f := Color8(132, 114, 88).lerp(Color8(100, 86, 66), n1)
		if absf(u) > 3.85:
			f = Color8(58, 52, 44).lerp(Color8(80, 70, 58), n1)   # kerb of fines and broken rock along the foot of the wall
		elif absf(u) > 2.6 and absf(u) < 3.7:
			f = f.darkened(0.22)                           # compacted track of a crawler
		elif absf(u) < 0.5:
			f = f.lightened(0.06)
		if h < 0.12 and absf(u) <= 3.85:
			f = Color8(164, 146, 118)                      # a lump of muck
		elif h > 0.9:
			f = f.darkened(0.3)
		return [f, 3]
	var rock := Color8(82, 80, 78).lerp(Color8(58, 56, 56), n1)   # cool grey, darker than the muck floor
	var sc := fposmod(d, 0.4)
	if sc < 0.07:
		rock = rock.darkened(0.3)                          # scoring left by the cutter head
	elif h < 0.08:
		rock = rock.lightened(0.18)
	return [rock, 5]


static func _vn(x: float, y: float, sc: float, sd: int) -> float:
	var fx := x / sc
	var fy := y / sc
	var ix := int(floor(fx))
	var iy := int(floor(fy))
	var tx := smoothstep(0.0, 1.0, fx - ix)
	var ty := smoothstep(0.0, 1.0, fy - iy)
	var a := lerpf(P.hn(ix, iy, sd), P.hn(ix + 1, iy, sd), tx)
	var b := lerpf(P.hn(ix, iy + 1, sd), P.hn(ix + 1, iy + 1, sd), tx)
	return lerpf(a, b, ty)


static func _scr(p: Vector3, o: String) -> Vector2:
	var w := Vector3(p.x * 4.0, p.y * 4.0, p.z)
	if o == "w":
		w = Vector3(w.y, w.x, w.z)
	K._T = M.pose(K.ORG, 0.0)
	return M.scr(K._T, w)


static func _bounds(poly: PackedVector2Array) -> Rect2i:
	var lo := Vector2(1.0e9, 1.0e9)
	var hi := Vector2(-1.0e9, -1.0e9)
	for q in poly:
		lo = lo.min(q)
		hi = hi.max(q)
	return Rect2i(int(lo.x) - 2, int(lo.y) - 2, int(hi.x - lo.x) + 5, int(hi.y - lo.y) + 5)


## The opening's outline on the screen for side o (the arch the eye's black fills: the ring's circle cut by the floor), grown by `grow` px.
static func eye_poly(o: String, grow := 1.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in PO.arch_pts(PO.EYE_X, PO.EYE_Y, PO.EYE_Z, PO.EYE_R, 64):
		out.append(_scr(q, o))
	var c := Vector2.ZERO
	for q in out:
		c += q
	c /= float(out.size())
	for i in out.size():
		out[i] = c + (out[i] - c) * (1.0 + grow / maxf(1.0, (out[i] - c).length()))
	return out


## 1 (alpha) on every pixel of `img` inside `poly` that is still the eye's black: the opening as nothing in front of it hides it.
static func eye_mask(img: Image, poly: PackedVector2Array) -> Image:
	var m := Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_L8)
	var box := _bounds(poly).intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
	for py in range(box.position.y, box.end.y):
		for px in range(box.position.x, box.end.x):
			if _is_eye_black(img.get_pixel(px, py)) and Geometry2D.is_point_in_polygon(Vector2(px + 0.5, py + 0.5), poly):
				m.set_pixel(px, py, Color.WHITE)
	return m
