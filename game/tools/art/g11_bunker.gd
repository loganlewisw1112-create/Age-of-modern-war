extends SceneTree
## G11.1 UNDERSTRIKE bunker interior art: floor tiles, back walls, slab lips, lift, stairwell, partitions and the
## props of the six bunker modules, plus their command-card icons. Same pixel kit as the surface art (tools/art/pix.gd:
## 64x32 iso tile, light from the upper left, 3-tone volumes, baked ground shadow, hard 1-px outline), so the bunker
## floor reads as the same game as the surface map. Deterministic: re-running reproduces byte-identical files.
##   godot --headless --path . -s tools/art/g11_bunker.gd                 # writes assets/art/g11_bunker/
##   godot --headless --path . -s tools/art/g11_bunker.gd -- --out=<abs dir>
## Prints "G11_BUNKER files=<n>". Manifest: tiles/<name>_<v>.png, props/<name>.png {file, pivot, fp}, icons.
const P = preload("res://tools/art/pix.gd")
const GEN = preload("res://tools/gen_art.gd")
const GROUP := "g11_bunker"
const WH := 72.0      # back wall height (px)
const WT := 0.5       # back wall thickness (tiles): the cut rock shows on its top
const LIP := 44.0     # slab + rock cross-section under the front edges (px)
const PH := 30.0      # partition height (px)

const CONC := Color8(104, 108, 104)
const CONC_D := Color8(78, 82, 80)
const CONC_L := Color8(128, 130, 124)
const WALL := Color8(156, 156, 146)
const ROCK := Color8(86, 80, 72)
const ROCK_D := Color8(56, 52, 48)
const ROCK_L := Color8(118, 108, 94)
const OCHRE := Color8(118, 96, 66)
const STEEL := Color8(96, 102, 106)
const STEEL_L := Color8(146, 152, 152)
const STEEL_D := Color8(58, 62, 66)
const HAZ_Y := Color8(214, 168, 58)
const HAZ_K := Color8(36, 36, 34)
const OLIVE := Color8(92, 104, 70)
const OLIVE_D := Color8(66, 76, 52)
const KHAKI := Color8(150, 136, 98)
const RUST := Color8(132, 82, 52)
const RED := Color8(176, 52, 40)
const LAMP := Color8(255, 236, 190)
const SCREEN := Color8(120, 214, 176)
const SCREEN_D := Color8(40, 84, 70)
const WOOD := Color8(132, 104, 70)


func _init() -> void:
	var dir := "res://assets/art/%s" % GROUP
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--out="):
			dir = String(a).substr(6)
	var out := build()
	var n := GEN.save(out, dir)
	print("G11_BUNKER files=%d" % n)
	quit()


# ---------------------------------------------------------------- canvas + small helpers
## Canvas for a footprint of fw x fd tiles (local world (0,0,0) = footprint top corner = pivot), `up` px above the
## floor and `down` px below it, with a margin of m tiles for thickness / overhang.
static func _canvas(fw: float, fd: float, up: float, down: float = 0.0, m: float = 0.5) -> Dictionary:
	var ox := int(ceil((fd + 2.0 * m) * 32.0)) + 2
	var oy := int(ceil(2.0 * m * 16.0 + up)) + 2
	var w := int(ceil((fw + fd + 4.0 * m) * 32.0)) + 4
	var h := oy + int(ceil((fw + fd + 2.0 * m) * 16.0 + down)) + 3
	return {"cv": P.Canvas.new(w, h), "o": Vector2(ox, oy)}


static func _pt(o: Vector2, x: float, y: float, z: float) -> Vector2:
	return P.proj(o, Vector3(x, y, z))


static func _quad(o: Vector2, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> PackedVector2Array:
	return PackedVector2Array([P.proj(o, a), P.proj(o, b), P.proj(o, c), P.proj(o, d)])


## Axis-aligned box from its min corner (x, y, z) and size (sx, sy tiles, h px).
static func _bx(cv, o: Vector2, x: float, y: float, z: float, sx: float, sy: float, h: float, col: Color,
		top = null, tex := 0.06, s := 1) -> Dictionary:
	return P.box(cv, o, Vector3(x + sx * 0.5, y + sy * 0.5, z), sx * 0.5, sy * 0.5, h, 0.0, col, tex, s, top)


static func _shadow(cv, o: Vector2, x: float, y: float, sx: float, sy: float, h: float) -> void:
	P.box_shadow(cv, o, Vector3(x + sx * 0.5, y + sy * 0.5, 0.0), sx * 0.5, sy * 0.5, h, 0.0)


## Vertical cylinder (drum, tank, post) of radius r tiles at (x, y), from z to z + h px: 3-tone shaded column + lit cap.
static func _cyl(cv, o: Vector2, x: float, y: float, z: float, r: float, h: float, col: Color) -> void:
	var c := _pt(o, x, y, z)
	var rx := r * 45.0
	var ry := rx * 0.5
	for yy in range(int(floor(c.y - h)), int(ceil(c.y)) + 1):
		for xx in range(int(floor(c.x - rx)), int(ceil(c.x + rx)) + 1):
			var t := (float(xx) + 0.5 - (c.x - rx)) / (2.0 * rx)
			if t < 0.0 or t > 1.0:
				continue
			var k := 1.18 if t < 0.3 else (1.0 if t < 0.7 else 0.74)
			cv.px(xx, yy, P.mul(col, k))
	for yy in range(int(floor(c.y + 0.0)), int(ceil(c.y + ry)) + 1):   # rounded bottom
		for xx in range(int(floor(c.x - rx)), int(ceil(c.x + rx)) + 1):
			var dx := (float(xx) + 0.5 - c.x) / rx
			var dy := (float(yy) + 0.5 - c.y) / ry
			if dx * dx + dy * dy <= 1.0 and yy > c.y:
				cv.px(xx, yy, P.mul(col, 0.8 if dx > 0.2 else 1.0))
	cv.ellipse(c.x, c.y - h, rx, ry, P.mul(col, 1.28))


static func _line3(cv, o: Vector2, a: Vector3, b: Vector3, col: Color) -> void:
	cv.line_v(P.proj(o, a), P.proj(o, b), col)


static func _img(w: int, h: int) -> Image:
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	im.fill(Color(0, 0, 0, 0))
	return im


static func _done(d: Dictionary, outline := true) -> Dictionary:
	if outline:
		d.cv.outline()
	return {"img": d.cv.img, "pivot": [int(d.o.x), int(d.o.y)]}


# ---------------------------------------------------------------- floor tiles (64x32)
static func _tile(kind: String, v: int) -> Image:
	var cv = P.Canvas.new(64, 32)
	var s := 4111 + v * 37 + kind.length() * 101
	for y in 32:
		for x in 64:
			if not P.in_diamond(x, y):
				continue
			var edge := P.diamond_hw(y) - absi(x - 32)   # 1..: distance to the diamond's left/right rim
			var n := P.vnoise(x + v * 53, y * 2 + v * 17, 6.0, s)
			var r := P.hn(x, y, s)
			var c: Color
			match kind:
				"conc":
					c = P.mix(CONC_D, CONC_L, 0.25 + n * 0.55)
					c = P.mul(c, 1.0 + (r - 0.5) * 0.07)
					if (x < 32 and y < 16 and edge <= 1) or (x >= 32 and y < 16 and edge <= 1):
						c = P.mul(c, 0.82)   # expansion joint on the two back edges: the slabs read as a grid
					elif edge <= 1:
						c = P.mul(c, 1.06)
				"steel":
					c = P.mul(STEEL, 0.92 + n * 0.16)
					var tread := posmod(x + y * 2, 8) < 2 and posmod(x - y * 2, 8) < 3
					if tread:
						c = P.mul(STEEL_L, 0.9)
					if edge <= 1:
						c = P.mul(c, 0.8)
				"haz":
					c = HAZ_Y if posmod(x + y * 2, 12) < 6 else HAZ_K
					c = P.mul(c, 0.92 + n * 0.14)
					if r > 0.93:
						c = P.mix(c, CONC_D, 0.6)   # worn paint
				"rock":
					c = P.mix(ROCK_D, ROCK_L, 0.15 + n * 0.7)
					c = P.mul(c, 1.0 + (r - 0.5) * 0.18)
					if r > 0.965:
						c = P.mul(ROCK_L, 1.15)
				_:
					c = CONC
			cv.px(x, y, c)
	if kind == "conc":
		match v:
			1:   # oil stain
				for i in 2:
					cv.ellipse(22.0 + i * 9.0, 15.0 + i * 3.0, 6.5 - i * 2.0, 3.0 - i * 0.8, Color(0.10, 0.10, 0.09, 0.30))
			2:   # floor drain
				cv.rect(27, 13, 10, 6, Color8(46, 48, 48))
				for i in 3:
					cv.rect(28 + i * 3, 14, 1, 4, Color8(24, 26, 26))
				cv.rect(27, 13, 10, 1, CONC_L)
			3:   # hairline crack
				var px := 14
				var py := 12
				for i in 9:
					var nx := px + 3 + P.hi(i, v, 9, 3)
					var ny := py + P.hi(i, v, 11, 3) - 1
					if P.in_diamond(nx, ny):
						cv.line(px, py, nx, ny, P.mul(CONC_D, 0.8))
					px = nx
					py = clampi(ny, 6, 25)
	return cv.img


# ---------------------------------------------------------------- back walls (1 tile long)
## Wall along the x axis on the back edge (front face in the y = 0 plane, facing the viewer's lower left).
## `deco`: plain | light | pipes | vent | panel | sign
static func _wall(axis: String, deco: String, s: int) -> Dictionary:
	var d := _canvas(1.0, 1.0, WH + 4.0, 0.0, 0.6)
	var cv = d.cv
	var o: Vector2 = d.o
	var face: PackedVector2Array
	var fx := func(u: float, v: float) -> Vector2:   # face param: u along the wall 0..1, v up 0..1
		if axis == "x":
			return _pt(o, u, 0.0, v * WH)
		return _pt(o, 0.0, u, v * WH)
	var n := Vector2(0, 1) if axis == "x" else Vector2(1, 0)
	var shade := P.side_shade(n) + 0.28   # lit by the ceiling lamps, not the sun
	if axis == "x":
		face = _quad(o, Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, WH), Vector3(0, 0, WH))
		cv.poly(_quad(o, Vector3(1, -WT, 0), Vector3(1, 0, 0), Vector3(1, 0, WH), Vector3(1, -WT, WH)), P.mul(WALL, 0.55))
		cv.poly(_quad(o, Vector3(0, -WT, WH), Vector3(1, -WT, WH), Vector3(1, 0, WH), Vector3(0, 0, WH)), ROCK, P.speckle(0.35, s))
	else:
		face = _quad(o, Vector3(0, 0, 0), Vector3(0, 1, 0), Vector3(0, 1, WH), Vector3(0, 0, WH))
		cv.poly(_quad(o, Vector3(-WT, 1, 0), Vector3(0, 1, 0), Vector3(0, 1, WH), Vector3(-WT, 1, WH)), P.mul(WALL, 0.55))
		cv.poly(_quad(o, Vector3(-WT, 0, WH), Vector3(0, 0, WH), Vector3(0, 1, WH), Vector3(-WT, 1, WH)), ROCK, P.speckle(0.35, s + 3))
	cv.poly(face, P.mul(WALL, shade), P.speckle(0.07, s + 5))
	# cast-concrete panel: baseboard, mid seam, top bevel, form-tie dots, the joint at the segment start
	var base := PackedVector2Array([fx.call(0, 0), fx.call(1, 0), fx.call(1, 0.09), fx.call(0, 0.09)])
	cv.poly(base, P.mul(WALL, shade * 0.62))
	cv.line_v(fx.call(0, 0.47), fx.call(1, 0.47), P.mul(WALL, shade * 0.70))
	cv.line_v(fx.call(0, 0.49), fx.call(1, 0.49), P.mul(WALL, shade * 1.10))
	cv.line_v(fx.call(0, 0.98), fx.call(1, 0.98), P.mul(WALL, shade * 1.18))
	cv.line_v(fx.call(0.0, 0.0), fx.call(0.0, 1.0), P.mul(WALL, shade * 0.72))
	for i in 2:
		for j in 2:
			var p: Vector2 = fx.call(0.28 + i * 0.44, 0.24 + j * 0.46)
			cv.px(int(p.x), int(p.y), P.mul(WALL, shade * 0.66))
	match deco:
		"pipes":
			for k in 2:
				var vv := 0.80 + k * 0.08
				cv.line_v(fx.call(0, vv), fx.call(1, vv), STEEL_D)
				cv.line_v(fx.call(0, vv + 0.015), fx.call(1, vv + 0.015), STEEL if k == 0 else RUST)
				cv.line_v(fx.call(0, vv + 0.03), fx.call(1, vv + 0.03), STEEL_L if k == 0 else P.mul(RUST, 1.3))
			var bp: Vector2 = fx.call(0.5, 0.78)
			cv.rect(int(bp.x) - 1, int(bp.y) - 1, 3, 9, STEEL_D)
		"light":
			var lp: Vector2 = fx.call(0.5, 0.70)
			cv.rect(int(lp.x) - 7, int(lp.y) - 2, 14, 4, STEEL_D)
			cv.rect(int(lp.x) - 6, int(lp.y) - 1, 12, 2, LAMP)
			cv.rect(int(lp.x) - 5, int(lp.y) + 2, 10, 1, P.mul(LAMP, 0.7))
		"vent":
			cv.poly(PackedVector2Array([fx.call(0.26, 0.14), fx.call(0.74, 0.14), fx.call(0.74, 0.40), fx.call(0.26, 0.40)]), STEEL_D)
			for k in 6:
				var vv := 0.17 + k * 0.04
				cv.line_v(fx.call(0.29, vv), fx.call(0.71, vv), STEEL_L if k % 2 == 0 else STEEL)
		"panel":
			var pp: Vector2 = fx.call(0.42, 0.30)
			cv.rect(int(pp.x) - 6, int(pp.y) - 18, 13, 18, Color8(118, 124, 112))
			cv.rect(int(pp.x) - 6, int(pp.y) - 18, 13, 1, STEEL_L)
			cv.rect(int(pp.x) + 5, int(pp.y) - 17, 2, 17, STEEL_D)
			cv.rect(int(pp.x) - 3, int(pp.y) - 14, 5, 4, HAZ_Y)
			cv.rect(int(pp.x) - 2, int(pp.y) - 13, 3, 2, HAZ_K)
			cv.px(int(pp.x) + 2, int(pp.y) - 7, Color8(120, 220, 120))
			var cp: Vector2 = fx.call(0.42, 0.98)
			cv.line(int(pp.x), int(pp.y) - 18, int(cp.x), int(cp.y), STEEL_D)   # conduit up to the ceiling tray
		"sign":
			var sp: Vector2 = fx.call(0.5, 0.58)
			cv.rect(int(sp.x) - 9, int(sp.y) - 5, 18, 9, HAZ_Y)
			cv.rect(int(sp.x) - 8, int(sp.y) - 4, 16, 7, HAZ_K)
			for i in 4:
				cv.rect(int(sp.x) - 6 + i * 4, int(sp.y) - 2, 2, 3, HAZ_Y)
			var ep: Vector2 = fx.call(0.82, 0.14)   # extinguisher
			cv.rect(int(ep.x) - 2, int(ep.y) - 9, 4, 9, RED)
			cv.rect(int(ep.x) - 2, int(ep.y) - 9, 1, 9, P.mul(RED, 1.4))
			cv.rect(int(ep.x) - 1, int(ep.y) - 11, 2, 2, HAZ_K)
	return _done(d)


static func _wall_corner(s: int) -> Dictionary:
	var d := _canvas(WT, WT, WH + 4.0, 0.0, 0.6)
	_bx(d.cv, d.o, -WT, -WT, 0.0, WT, WT, WH, P.mul(WALL, 0.9), ROCK, 0.1, s)
	return _done(d)


## Slab edge + rock cross-section under the front edges (one tile; `axis` y = front-left edge, x = front-right edge).
static func _lip(axis: String, s: int) -> Dictionary:
	var d := _canvas(1.0, 1.0, 2.0, LIP + 2.0, 0.2)
	var cv = d.cv
	var o: Vector2 = d.o
	var q: PackedVector2Array
	if axis == "y":
		q = _quad(o, Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(1, 1, -LIP), Vector3(0, 1, -LIP))
	else:
		q = _quad(o, Vector3(1, 0, 0), Vector3(1, 1, 0), Vector3(1, 1, -LIP), Vector3(1, 0, -LIP))
	var n := Vector2(0, 1) if axis == "y" else Vector2(1, 0)
	var k := P.side_shade(n)
	var top_y := minf(q[0].y, q[1].y)
	cv.poly(q, ROCK, func(x: int, y: int, _c: Color) -> Color:
		# depth below the slab top at this pixel (the edge is a slanted parallelogram)
		var t := clampf((float(x) - q[0].x) / maxf(1.0, q[1].x - q[0].x), 0.0, 1.0)
		var dz := float(y) - lerpf(q[0].y, q[1].y, t)
		var c: Color
		if dz < 6.0:
			c = CONC_L if dz < 1.0 else CONC   # cast slab
		elif dz < 7.0:
			c = STEEL_D   # rebar line
		else:
			var band := int((dz + P.vnoise(x, 0, 9.0, s) * 5.0) / 7.0)
			c = [ROCK, OCHRE, ROCK_D, ROCK, P.mul(OCHRE, 0.8), ROCK_D][band % 6]
			c = P.mix(c, Color8(20, 20, 20), clampf((dz - 10.0) / (LIP + 6.0), 0.0, 0.75))
			c = P.mul(c, 1.0 + (P.hn(x, y, s) - 0.5) * 0.22)
		return P.mul(c, k + 0.15))
	return _done(d, false)


# ---------------------------------------------------------------- lift (4 x 4 tiles)
static func _lift_pit(s: int) -> Dictionary:
	var deep := 96.0
	var d := _canvas(4.0, 4.0, 2.0, deep + 4.0, 0.3)
	var cv = d.cv
	var o: Vector2 = d.o
	cv.poly(_quad(o, Vector3(0, 0, -deep), Vector3(4, 0, -deep), Vector3(4, 4, -deep), Vector3(0, 4, -deep)), Color8(10, 12, 14))
	# the two far shaft walls (visible from the camera), fading into the dark
	for axis in ["x", "y"]:
		var q: PackedVector2Array = _quad(o, Vector3(0, 0, 0), Vector3(4, 0, 0), Vector3(4, 0, -deep), Vector3(0, 0, -deep)) \
			if axis == "x" else _quad(o, Vector3(0, 0, 0), Vector3(0, 4, 0), Vector3(0, 4, -deep), Vector3(0, 0, -deep))
		var base := P.mul(WALL, 0.55 if axis == "x" else 0.45)
		cv.poly(q, base, func(x: int, y: int, c: Color) -> Color:
			var top := q[0].y + (q[1].y - q[0].y) * clampf((x - q[0].x) / maxf(1.0, q[1].x - q[0].x), 0.0, 1.0)
			var f := clampf((y - top) / deep, 0.0, 1.0)
			return P.mix(P.mul(c, 1.0 + (P.hn(x, y, s) - 0.5) * 0.1), Color8(10, 12, 14), f * 1.1))
		for i in 2:   # guide rails down the shaft
			var u := 0.8 + i * 2.4
			var a := _pt(o, u, 0, 0) if axis == "x" else _pt(o, 0, u, 0)
			var b := _pt(o, u, 0, -deep * 0.75) if axis == "x" else _pt(o, 0, u, -deep * 0.75)
			cv.line_v(a, b, STEEL)
			cv.line_v(a + Vector2(1, 0), b + Vector2(1, 0), STEEL_D)
	return _done(d, false)


## Rim around the pit (hazard paint on the slab edge) drawn after the cabin so a rising cabin appears from inside.
static func _lift_rim(s: int) -> Dictionary:
	var d := _canvas(4.0, 4.0, 2.0, 12.0, 0.3)
	var cv = d.cv
	var o: Vector2 = d.o
	var haz := func(x: int, y: int, _c: Color) -> Color:
		return HAZ_Y if posmod(x + y * 2, 12) < 6 else HAZ_K
	# front lips of the pit (the near shaft walls, seen edge-on) - slab thickness only
	cv.poly(_quad(o, Vector3(4, 0, 0), Vector3(4, 4, 0), Vector3(4, 4, -8), Vector3(4, 0, -8)), P.mul(CONC, 0.62))
	cv.poly(_quad(o, Vector3(0, 4, 0), Vector3(4, 4, 0), Vector3(4, 4, -8), Vector3(0, 4, -8)), P.mul(CONC, 0.72))
	# hazard frame on the floor around the opening (0.22 tile wide)
	var w := 0.22
	cv.poly(_quad(o, Vector3(-w, -w, 0), Vector3(4 + w, -w, 0), Vector3(4 + w, 0, 0), Vector3(-w, 0, 0)), HAZ_Y, haz)
	cv.poly(_quad(o, Vector3(-w, 0, 0), Vector3(0, 0, 0), Vector3(0, 4 + w, 0), Vector3(-w, 4 + w, 0)), HAZ_Y, haz)
	cv.poly(_quad(o, Vector3(4, 0, 0), Vector3(4 + w, 0, 0), Vector3(4 + w, 4 + w, 0), Vector3(4, 4 + w, 0)), HAZ_Y, haz)
	cv.poly(_quad(o, Vector3(0, 4, 0), Vector3(4, 4, 0), Vector3(4, 4 + w, 0), Vector3(0, 4 + w, 0)), HAZ_Y, haz)
	# guide-rail posts at the four corners with banded tops
	for c in [Vector2(-0.12, -0.12), Vector2(4.0, -0.12), Vector2(-0.12, 4.0), Vector2(4.0, 4.0)]:
		_shadow(cv, o, c.x, c.y, 0.14, 0.14, WH)
	cv.flush_shadow()
	for c in [Vector2(-0.12, -0.12), Vector2(4.0, -0.12), Vector2(-0.12, 4.0), Vector2(4.0, 4.0)]:
		_bx(cv, o, c.x, c.y, 0.0, 0.14, 0.14, WH, STEEL, STEEL_L, 0.05, s)
		_bx(cv, o, c.x, c.y, WH - 14.0, 0.14, 0.14, 7.0, HAZ_Y, HAZ_Y, 0.0, s)
		_bx(cv, o, c.x, c.y, 2.0, 0.14, 0.14, 6.0, HAZ_K, HAZ_K, 0.0, s)
	return _done(d)


## The lift platform itself: steel deck, low side rails and the control post. Drawn at a z offset while it travels.
static func _lift_cabin(s: int) -> Dictionary:
	var d := _canvas(4.0, 4.0, 40.0, 10.0, 0.3)
	var cv = d.cv
	var o: Vector2 = d.o
	_bx(cv, o, 0.06, 0.06, -8.0, 3.88, 3.88, 8.0, STEEL_D, STEEL, 0.05, s)
	var deck := _quad(o, Vector3(0.06, 0.06, 0), Vector3(3.94, 0.06, 0), Vector3(3.94, 3.94, 0), Vector3(0.06, 3.94, 0))
	cv.poly(deck, STEEL, func(x: int, y: int, c: Color) -> Color:
		var tread := posmod(x + y * 2, 8) < 2 and posmod(x - y * 2, 8) < 3
		return P.mul(STEEL_L, 0.92) if tread else P.mul(c, 0.96 + P.hn(x, y, s) * 0.08))
	for i in 2:   # chevrons at the roll-on edge
		var u := 1.2 + i * 1.6
		var a := _pt(o, 3.94, u, 0)
		cv.line_v(a + Vector2(-5, -2), a + Vector2(0, 0), HAZ_Y)
		cv.line_v(a + Vector2(-5, 2), a + Vector2(0, 0), HAZ_Y)
	# side rails on the two far edges (vehicles roll on and off the near edges)
	for i in 5:
		var t := 0.1 + i * 0.94
		_bx(cv, o, t, 0.06, 0.0, 0.08, 0.08, 18.0, HAZ_Y, HAZ_Y, 0.0, s)
		_bx(cv, o, 0.06, t, 0.0, 0.08, 0.08, 18.0, HAZ_Y, HAZ_Y, 0.0, s)
	_line3(cv, o, Vector3(0.1, 0.1, 18.0), Vector3(3.9, 0.1, 18.0), P.mul(HAZ_Y, 1.1))
	_line3(cv, o, Vector3(0.1, 0.1, 18.0), Vector3(0.1, 3.9, 18.0), P.mul(HAZ_Y, 0.9))
	# control post
	_bx(cv, o, 0.3, 3.3, 0.0, 0.3, 0.3, 30.0, STEEL_D, STEEL, 0.05, s)
	var cp := _pt(o, 0.62, 3.45, 24.0)
	cv.rect(int(cp.x) - 2, int(cp.y) - 3, 4, 3, Color8(40, 200, 90))
	cv.rect(int(cp.x) - 2, int(cp.y) + 1, 4, 2, RED)
	return _done(d)


# ---------------------------------------------------------------- stairwell (2 x 3 tiles, descending toward +y)
static func _stairs(s: int, rails := false) -> Dictionary:
	var d := _canvas(2.0, 3.0, 30.0, 70.0, 0.3)
	var cv = d.cv
	var o: Vector2 = d.o
	if rails:
		return _stair_rails(d, s)
	var steps := 9
	var drop := 6.0
	cv.poly(_quad(o, Vector3(0, 0, 0), Vector3(0, 3, 0), Vector3(0, 3, -steps * drop), Vector3(0, 0, -steps * drop)), P.mul(WALL, 0.5))
	cv.poly(_quad(o, Vector3(0, 0, 0), Vector3(2, 0, 0), Vector3(2, 0, -20), Vector3(0, 0, -20)), P.mul(WALL, 0.62))
	for i in steps:
		var y0 := 0.15 + float(i) * (2.85 / steps)
		var z := -float(i + 1) * drop
		var tread := P.mul(CONC_L, 1.0 - i * 0.06)
		_bx(cv, o, 0.0, y0, z, 2.0, 2.85 / steps + 0.02, drop * 0.0 + 1.0, P.mul(CONC, 0.8 - i * 0.05), tread, 0.05, s + i)
		var nose := _pt(o, 0.0, y0, z + 1.0)
		var nose2 := _pt(o, 2.0, y0, z + 1.0)
		cv.line_v(nose, nose2, P.mix(HAZ_Y, Color8(20, 20, 20), i * 0.08))
	# near lips of the opening
	cv.poly(_quad(o, Vector3(2, 0, 0), Vector3(2, 3, 0), Vector3(2, 3, -8), Vector3(2, 0, -8)), P.mul(CONC, 0.6))
	return _done(d, false)


## Handrails around the stairwell opening (drawn with the objects, above the floor).
static func _stair_rails(d: Dictionary, s: int) -> Dictionary:
	var cv = d.cv
	var o: Vector2 = d.o
	for i in 4:
		var t := i * 1.0
		_bx(cv, o, 2.0, minf(t, 2.9), 0.0, 0.08, 0.08, 22.0, HAZ_Y, HAZ_Y, 0.0, s)
	for i in 3:
		_bx(cv, o, i * 0.96, 0.0 - 0.04, 0.0, 0.08, 0.08, 22.0, HAZ_Y, HAZ_Y, 0.0, s)
	_line3(cv, o, Vector3(2.04, 0.0, 22.0), Vector3(2.04, 2.98, 22.0), P.mul(HAZ_Y, 0.85))
	_line3(cv, o, Vector3(0.0, 0.0, 22.0), Vector3(2.04, 0.0, 22.0), P.mul(HAZ_Y, 1.05))
	return _done(d)


## A flight rising from this floor to the one above (footprint 2 x 3; `half` = the far tile-wide half, beside a
## stairwell that also goes down). Solid concrete steps climb toward y = 0 to ceiling height, where they meet a piece
## of the upper floor's slab with its own guard rail. Drawn with the objects, not under the floor.
static func _stairs_up(s: int, half := false) -> Dictionary:
	var d := _canvas(2.0, 3.0, WH + 40.0, 0.0, 0.6)
	var cv = d.cv
	var o: Vector2 = d.o
	var w := 1.0 if half else 2.0
	var steps := 12
	var rise := WH / steps
	var run := 2.9 / steps
	_shadow(cv, o, 0.0, 0.0, w, 3.0, 26.0)
	# the slab of the floor above, seen in section at the head of the flight
	_bx(cv, o, -0.15, -0.55, WH, w + 0.3, 0.62, 7.0, P.mul(CONC, 0.9), CONC_L, 0.06, s)
	for k in 3:   # guard rail on the upper floor
		_bx(cv, o, -0.1 + k * (w + 0.12) * 0.5, -0.5, WH + 7.0, 0.07, 0.07, 20.0, HAZ_Y, HAZ_Y, 0.0, s)
	_line3(cv, o, Vector3(-0.1, -0.46, WH + 27.0), Vector3(w + 0.1, -0.46, WH + 27.0), P.mul(HAZ_Y, 1.05))
	# steps, far (highest) to near (lowest): each is solid down to the floor
	for i in steps:
		var y0 := 0.06 + float(i) * run
		var h := WH - float(i) * rise
		_bx(cv, o, 0.0, y0, 0.0, w, run + 0.02, h, P.mul(CONC, 0.92 - i * 0.012), P.mul(CONC_L, 1.02), 0.05, s + i)
		_line3(cv, o, Vector3(0.0, y0 + run, h), Vector3(w, y0 + run, h), P.mul(HAZ_Y, 0.95))
	# hand rail up the open side
	for i in [0, 4, 8, 11]:
		var py := 0.06 + (float(i) + 0.5) * run
		_bx(cv, o, w - 0.09, py, WH - float(i) * rise, 0.07, 0.07, 20.0, HAZ_Y, HAZ_Y, 0.0, s)
	_line3(cv, o, Vector3(w - 0.05, 0.06, WH + 20.0), Vector3(w - 0.05, 2.96, rise + 20.0), P.mul(HAZ_Y, 1.05))
	_line3(cv, o, Vector3(w - 0.05, 0.06, WH + 12.0), Vector3(w - 0.05, 2.96, rise + 12.0), P.mul(HAZ_Y, 0.8))
	# "up" chevrons painted on the side of the flight
	for k in 2:
		var c := _pt(o, w, 1.25 + k * 0.5, 14.0 + (1 - k) * 8.0)
		cv.line(int(c.x) - 4, int(c.y) + 3, int(c.x), int(c.y) - 2, HAZ_Y)
		cv.line(int(c.x), int(c.y) - 2, int(c.x) + 4, int(c.y) + 3, HAZ_Y)
	return _done(d)


# ---------------------------------------------------------------- partitions (low room walls) + door
static func _partition(axis: String, s: int) -> Dictionary:
	var d := _canvas(1.0, 1.0, PH + 4.0, 0.0, 0.4)
	var cv = d.cv
	var o: Vector2 = d.o
	var t := 0.18
	if axis == "x":
		_bx(cv, o, 0.0, -t * 0.5, 0.0, 1.0, t, PH, P.mul(WALL, 1.05), STEEL, 0.06, s)
		_line3(cv, o, Vector3(0.0, t * 0.5, PH * 0.5), Vector3(1.0, t * 0.5, PH * 0.5), P.mul(WALL, 0.6))
		_line3(cv, o, Vector3(0.0, t * 0.5, 3.0), Vector3(1.0, t * 0.5, 3.0), HAZ_Y)
	else:
		_bx(cv, o, -t * 0.5, 0.0, 0.0, t, 1.0, PH, P.mul(WALL, 1.05), STEEL, 0.06, s)
		_line3(cv, o, Vector3(t * 0.5, 0.0, PH * 0.5), Vector3(t * 0.5, 1.0, PH * 0.5), P.mul(WALL, 0.6))
		_line3(cv, o, Vector3(t * 0.5, 0.0, 3.0), Vector3(t * 0.5, 1.0, 3.0), HAZ_Y)
	return _done(d)


## Open blast door frame spanning 2 tiles along `axis`: hazard-striped jambs, a lintel and the retracted door leaf.
static func _door(axis: String, s: int, closed := false) -> Dictionary:
	var dh := 52.0
	var d := _canvas(2.0 if axis == "x" else 0.4, 0.4 if axis == "x" else 2.0, dh + 6.0, 0.0, 0.5)
	var cv = d.cv
	var o: Vector2 = d.o
	var t := 0.24
	var jamb := func(u: float) -> void:
		if axis == "x":
			_bx(cv, o, u, -t * 0.5, 0.0, 0.22, t, dh, STEEL_D, STEEL, 0.05, s)
			for k in 5:
				_bx(cv, o, u, -t * 0.5 + t - 0.01, 4.0 + k * 9.0, 0.22, 0.02, 4.0, HAZ_Y, HAZ_Y, 0.0, s)
		else:
			_bx(cv, o, -t * 0.5, u, 0.0, t, 0.22, dh, STEEL_D, STEEL, 0.05, s)
			for k in 5:
				_bx(cv, o, -t * 0.5 + t - 0.01, u, 4.0 + k * 9.0, 0.02, 0.22, 4.0, HAZ_Y, HAZ_Y, 0.0, s)
	jamb.call(0.0)
	if closed:   # the steel leaf fills the opening: two panels, a hazard band and a centre seam
		var lh := dh - 10.0
		if axis == "x":
			_bx(cv, o, 0.22, -0.07, 0.0, 1.56, 0.14, lh, Color8(110, 116, 118), STEEL_L, 0.05, s + 9)
			_bx(cv, o, 0.22, 0.07, lh * 0.42, 1.56, 0.01, 7.0, HAZ_Y, HAZ_Y, 0.0, s)
			for k in 6:
				_bx(cv, o, 0.3 + k * 0.26, 0.075, lh * 0.42, 0.1, 0.01, 7.0, HAZ_K, HAZ_K, 0.0, s)
			_line3(cv, o, Vector3(1.0, 0.075, 0.0), Vector3(1.0, 0.075, lh), STEEL_D)
		else:
			_bx(cv, o, -0.07, 0.22, 0.0, 0.14, 1.56, lh, Color8(110, 116, 118), STEEL_L, 0.05, s + 9)
			_bx(cv, o, 0.07, 0.22, lh * 0.42, 0.01, 1.56, 7.0, HAZ_Y, HAZ_Y, 0.0, s)
			for k in 6:
				_bx(cv, o, 0.075, 0.3 + k * 0.26, lh * 0.42, 0.01, 0.1, 7.0, HAZ_K, HAZ_K, 0.0, s)
			_line3(cv, o, Vector3(0.075, 1.0, 0.0), Vector3(0.075, 1.0, lh), STEEL_D)
	jamb.call(1.78)
	var lamp := Color8(230, 60, 46) if closed else Color8(60, 220, 110)
	if axis == "x":
		_bx(cv, o, 0.0, -t * 0.5, dh - 10.0, 2.0, t, 10.0, STEEL, STEEL_L, 0.05, s)
		var lp := _pt(o, 1.0, t * 0.5, dh - 5.0)
		cv.rect(int(lp.x) - 2, int(lp.y) - 2, 4, 3, lamp)
	else:
		_bx(cv, o, -t * 0.5, 0.0, dh - 10.0, t, 2.0, 10.0, STEEL, STEEL_L, 0.05, s)
		var lp2 := _pt(o, t * 0.5, 1.0, dh - 5.0)
		cv.rect(int(lp2.x) - 2, int(lp2.y) - 2, 4, 3, lamp)
	return _done(d)


# ---------------------------------------------------------------- module props
## Each returns _done(canvas). Footprints in tiles are listed in build().
static func _prop(name: String, s: int) -> Dictionary:
	match name:
		"ws_gantry":   # gantry crane: two A-frame legs along y, beam, trolley + hook
			var d := _canvas(1.0, 5.0, 74.0)
			for ly in [0.0, 4.6]:
				_shadow(d.cv, d.o, 0.2, ly, 0.6, 0.4, 66.0)
			d.cv.flush_shadow()
			for ly in [0.0, 4.6]:
				_bx(d.cv, d.o, 0.05, ly, 0.0, 0.9, 0.4, 5.0, STEEL_D, STEEL, 0.05, s)
				_bx(d.cv, d.o, 0.1, ly + 0.1, 0.0, 0.14, 0.2, 64.0, HAZ_Y, HAZ_Y, 0.04, s)
				_bx(d.cv, d.o, 0.76, ly + 0.1, 0.0, 0.14, 0.2, 64.0, P.mul(HAZ_Y, 0.85), HAZ_Y, 0.04, s)
			_bx(d.cv, d.o, 0.1, 0.0, 64.0, 0.8, 5.0, 8.0, HAZ_Y, P.mul(HAZ_Y, 1.1), 0.04, s)
			_bx(d.cv, d.o, 0.25, 2.2, 54.0, 0.5, 0.6, 10.0, STEEL_D, STEEL, 0.05, s)
			_line3(d.cv, d.o, Vector3(0.5, 2.5, 54.0), Vector3(0.5, 2.5, 26.0), STEEL_D)
			_bx(d.cv, d.o, 0.38, 2.38, 20.0, 0.24, 0.24, 6.0, HAZ_Y, HAZ_Y, 0.0, s)
			return _done(d)
		"ws_bench":   # workbench with vise, toolbox and pegboard
			var d := _canvas(2.0, 1.0, 40.0)
			_shadow(d.cv, d.o, 0.1, 0.1, 1.8, 0.8, 16.0)
			d.cv.flush_shadow()
			_bx(d.cv, d.o, 0.1, 0.1, 0.0, 1.8, 0.8, 14.0, Color8(70, 76, 78), WOOD, 0.08, s)
			_bx(d.cv, d.o, 0.1, 0.05, 14.0, 1.8, 0.12, 22.0, Color8(130, 122, 96), Color8(150, 140, 110), 0.1, s)
			_bx(d.cv, d.o, 1.2, 0.35, 14.0, 0.55, 0.35, 7.0, RED, P.mul(RED, 1.25), 0.04, s)
			_bx(d.cv, d.o, 0.35, 0.4, 14.0, 0.2, 0.25, 4.0, STEEL_D, STEEL_L, 0.02, s)
			for i in 4:
				var tp := _pt(d.o, 0.3 + i * 0.35, 0.17, 30.0)
				d.cv.rect(int(tp.x), int(tp.y), 1, 6, [STEEL_L, RED, HAZ_Y, STEEL_L][i])
			return _done(d)
		"ws_rack":   # parts shelving with tyres and boxes
			var d := _canvas(1.0, 2.0, 48.0)
			_shadow(d.cv, d.o, 0.15, 0.1, 0.7, 1.8, 44.0)
			d.cv.flush_shadow()
			for lv in 3:
				_bx(d.cv, d.o, 0.15, 0.1, lv * 15.0, 0.7, 1.8, 2.0, STEEL_D, STEEL, 0.03, s)
			for c in [Vector2(0.15, 0.1), Vector2(0.78, 0.1), Vector2(0.15, 1.82), Vector2(0.78, 1.82)]:
				_bx(d.cv, d.o, c.x, c.y, 0.0, 0.07, 0.08, 44.0, STEEL, STEEL_L, 0.02, s)
			for i in 2:
				_cyl(d.cv, d.o, 0.5, 0.55 + i * 0.85, 2.0, 0.3, 11.0, Color8(40, 40, 42))
			_bx(d.cv, d.o, 0.25, 0.3, 17.0, 0.5, 0.6, 8.0, KHAKI, P.mul(KHAKI, 1.15), 0.08, s)
			_bx(d.cv, d.o, 0.25, 1.1, 17.0, 0.5, 0.5, 10.0, OLIVE, P.mul(OLIVE, 1.2), 0.08, s)
			_bx(d.cv, d.o, 0.25, 0.4, 32.0, 0.5, 1.2, 6.0, RUST, P.mul(RUST, 1.2), 0.08, s)
			return _done(d)
		"ws_engine":   # engine block on a stand
			var d := _canvas(1.0, 1.0, 30.0)
			_shadow(d.cv, d.o, 0.2, 0.2, 0.6, 0.6, 20.0)
			d.cv.flush_shadow()
			_bx(d.cv, d.o, 0.25, 0.25, 0.0, 0.5, 0.5, 8.0, STEEL_D, STEEL, 0.03, s)
			_bx(d.cv, d.o, 0.15, 0.2, 8.0, 0.7, 0.6, 14.0, Color8(72, 84, 62), Color8(90, 102, 76), 0.1, s)
			_bx(d.cv, d.o, 0.3, 0.3, 22.0, 0.4, 0.4, 4.0, STEEL, STEEL_L, 0.05, s)
			return _done(d)
		"ws_welder":   # welding cart: two gas cylinders
			var d := _canvas(1.0, 1.0, 34.0)
			_shadow(d.cv, d.o, 0.2, 0.25, 0.6, 0.5, 24.0)
			d.cv.flush_shadow()
			_bx(d.cv, d.o, 0.2, 0.25, 0.0, 0.6, 0.5, 6.0, RED, P.mul(RED, 1.2), 0.05, s)
			_cyl(d.cv, d.o, 0.38, 0.5, 6.0, 0.13, 22.0, Color8(60, 120, 80))
			_cyl(d.cv, d.o, 0.65, 0.5, 6.0, 0.13, 20.0, Color8(150, 150, 140))
			return _done(d)
		"st_rack":   # long storage shelving (3 x 1) with crates on three levels
			var d := _canvas(3.0, 1.0, 50.0)
			_shadow(d.cv, d.o, 0.1, 0.15, 2.8, 0.7, 46.0)
			d.cv.flush_shadow()
			for lv in 3:
				_bx(d.cv, d.o, 0.1, 0.15, lv * 15.0, 2.8, 0.7, 2.0, Color8(62, 70, 96), Color8(80, 90, 120), 0.03, s)
				for i in 4:
					if P.hi(i, lv, s, 5) == 0:
						continue
					var col: Color = [KHAKI, OLIVE, WOOD, Color8(90, 96, 104)][P.hi(i, lv, s + 1, 4)]
					_bx(d.cv, d.o, 0.18 + i * 0.68, 0.22, lv * 15.0 + 2.0, 0.6, 0.56, 9.0 + P.hi(i, lv, s + 2, 4), col, P.mul(col, 1.2), 0.08, s + i)
			for x in [0.1, 1.45, 2.83]:
				for y in [0.15, 0.78]:
					_bx(d.cv, d.o, x, y, 0.0, 0.07, 0.07, 46.0, HAZ_Y, HAZ_Y, 0.02, s)
			return _done(d)
		"st_pallet":
			var d := _canvas(1.0, 1.0, 34.0)
			_shadow(d.cv, d.o, 0.1, 0.1, 0.8, 0.8, 30.0)
			d.cv.flush_shadow()
			_bx(d.cv, d.o, 0.1, 0.1, 0.0, 0.8, 0.8, 4.0, WOOD, P.mul(WOOD, 1.2), 0.1, s)
			_bx(d.cv, d.o, 0.12, 0.12, 4.0, 0.36, 0.76, 13.0, OLIVE, P.mul(OLIVE, 1.2), 0.08, s)
			_bx(d.cv, d.o, 0.5, 0.12, 4.0, 0.38, 0.76, 13.0, OLIVE_D, OLIVE, 0.08, s + 1)
			_bx(d.cv, d.o, 0.2, 0.2, 17.0, 0.6, 0.6, 12.0, KHAKI, P.mul(KHAKI, 1.15), 0.08, s + 2)
			return _done(d)
		"st_barrels":
			var d := _canvas(1.0, 1.0, 26.0)
			for i in 4:
				var cx := 0.3 + (i % 2) * 0.4
				var cy := 0.3 + (i / 2) * 0.4
				_cyl(d.cv, d.o, cx, cy, 0.0, 0.17, 20.0, [Color8(70, 92, 120), OLIVE, Color8(70, 92, 120), RUST][i])
			return _done(d)
		"st_forklift":
			var d := _canvas(1.0, 2.0, 42.0)
			_shadow(d.cv, d.o, 0.15, 0.2, 0.7, 1.5, 22.0)
			d.cv.flush_shadow()
			_bx(d.cv, d.o, 0.15, 0.5, 2.0, 0.7, 1.2, 14.0, HAZ_Y, P.mul(HAZ_Y, 1.1), 0.05, s)
			_bx(d.cv, d.o, 0.2, 0.9, 16.0, 0.6, 0.6, 16.0, P.mul(HAZ_Y, 0.8), STEEL_D, 0.05, s)
			_bx(d.cv, d.o, 0.18, 0.35, 0.0, 0.64, 0.1, 38.0, STEEL_D, STEEL, 0.03, s)
			_bx(d.cv, d.o, 0.25, 0.0, 2.0, 0.1, 0.38, 2.0, STEEL, STEEL_L, 0.02, s)
			_bx(d.cv, d.o, 0.65, 0.0, 2.0, 0.1, 0.38, 2.0, STEEL, STEEL_L, 0.02, s)
			return _done(d)
		"bk_bunk":   # double bunk (1 x 2)
			var d := _canvas(1.0, 2.0, 34.0)
			_shadow(d.cv, d.o, 0.15, 0.1, 0.7, 1.8, 30.0)
			d.cv.flush_shadow()
			for lv in 2:
				var z := 6.0 + lv * 15.0
				_bx(d.cv, d.o, 0.15, 0.1, z, 0.7, 1.8, 3.0, STEEL_D, OLIVE, 0.06, s + lv)
				_bx(d.cv, d.o, 0.2, 0.15, z + 3.0, 0.6, 0.35, 3.0, Color8(196, 192, 176), Color8(214, 210, 194), 0.04, s)
				_bx(d.cv, d.o, 0.18, 0.7, z + 3.0, 0.64, 1.15, 2.0, OLIVE_D, P.mul(OLIVE, 1.1), 0.1, s + 7 + lv)
			for c in [Vector2(0.15, 0.1), Vector2(0.78, 0.1), Vector2(0.15, 1.83), Vector2(0.78, 1.83)]:
				_bx(d.cv, d.o, c.x, c.y, 0.0, 0.07, 0.07, 30.0, STEEL, STEEL_L, 0.02, s)
			return _done(d)
		"bk_lockers":   # row of four lockers along x (2 x 0.5)
			var d := _canvas(2.0, 0.5, 44.0)
			_shadow(d.cv, d.o, 0.05, 0.05, 1.9, 0.4, 40.0)
			d.cv.flush_shadow()
			for i in 4:
				_bx(d.cv, d.o, 0.05 + i * 0.475, 0.05, 0.0, 0.46, 0.4, 40.0, Color8(96, 110, 92), Color8(110, 124, 104), 0.04, s + i)
				var hp := _pt(d.o, 0.05 + i * 0.475 + 0.36, 0.45, 22.0)
				d.cv.rect(int(hp.x), int(hp.y) - 3, 1, 4, STEEL_L)
				for k in 3:
					var vp := _pt(d.o, 0.05 + i * 0.475 + 0.1, 0.45, 34.0 - k * 2.0)
					d.cv.rect(int(vp.x), int(vp.y), 4, 1, Color8(60, 70, 58))
			return _done(d)
		"bk_table":   # mess table with two benches (2 x 1)
			var d := _canvas(2.0, 1.0, 20.0)
			_shadow(d.cv, d.o, 0.2, 0.3, 1.6, 0.4, 14.0)
			d.cv.flush_shadow()
			_bx(d.cv, d.o, 0.2, 0.05, 0.0, 1.6, 0.18, 7.0, WOOD, P.mul(WOOD, 1.15), 0.08, s)
			_bx(d.cv, d.o, 0.2, 0.77, 0.0, 1.6, 0.18, 7.0, WOOD, P.mul(WOOD, 1.15), 0.08, s + 1)
			_bx(d.cv, d.o, 0.2, 0.3, 0.0, 0.08, 0.4, 12.0, STEEL_D, STEEL, 0.02, s)
			_bx(d.cv, d.o, 1.72, 0.3, 0.0, 0.08, 0.4, 12.0, STEEL_D, STEEL, 0.02, s)
			_bx(d.cv, d.o, 0.15, 0.25, 12.0, 1.7, 0.5, 2.0, WOOD, P.mul(WOOD, 1.25), 0.08, s + 2)
			for i in 3:
				var mp := _pt(d.o, 0.5 + i * 0.5, 0.5, 15.0)
				d.cv.rect(int(mp.x) - 1, int(mp.y) - 2, 3, 2, [STEEL_L, KHAKI, STEEL_L][i])
			return _done(d)
		"bk_rack", "sc_rack":   # weapon rack: rifles standing in a frame
			var d := _canvas(1.0, 0.5, 34.0)
			_shadow(d.cv, d.o, 0.1, 0.05, 0.8, 0.35, 26.0)
			d.cv.flush_shadow()
			_bx(d.cv, d.o, 0.1, 0.05, 0.0, 0.8, 0.35, 5.0, WOOD, P.mul(WOOD, 1.2), 0.08, s)
			_bx(d.cv, d.o, 0.1, 0.05, 24.0, 0.8, 0.35, 3.0, WOOD, P.mul(WOOD, 1.2), 0.08, s)
			for i in 5:
				var a := _pt(d.o, 0.18 + i * 0.15, 0.28, 5.0)
				d.cv.line(int(a.x), int(a.y), int(a.x) + 1, int(a.y) - 22, Color8(40, 42, 40))
				d.cv.px(int(a.x), int(a.y) - 10, KHAKI)
			return _done(d)
		"pw_gen":   # diesel generator set (3 x 2) with radiator grille and exhaust stack
			var d := _canvas(3.0, 2.0, 70.0)
			_shadow(d.cv, d.o, 0.1, 0.2, 2.8, 1.6, 30.0)
			d.cv.flush_shadow()
			_bx(d.cv, d.o, 0.05, 0.15, 0.0, 2.9, 1.7, 4.0, STEEL_D, STEEL, 0.03, s)
			_bx(d.cv, d.o, 0.1, 0.2, 4.0, 2.4, 1.6, 26.0, OLIVE, P.mul(OLIVE, 1.15), 0.07, s)
			_bx(d.cv, d.o, 2.5, 0.25, 4.0, 0.45, 1.5, 24.0, STEEL_D, STEEL, 0.05, s + 1)
			for k in 6:   # radiator slats on the +x face
				_line3(d.cv, d.o, Vector3(2.96, 0.35 + k * 0.22, 7.0), Vector3(2.96, 0.35 + k * 0.22, 25.0), Color8(30, 34, 36))
			for k in 3:   # access panels on the +y face
				_line3(d.cv, d.o, Vector3(0.3 + k * 0.75, 1.8, 8.0), Vector3(0.3 + k * 0.75, 1.8, 26.0), OLIVE_D)
			_bx(d.cv, d.o, 0.4, 1.5, 12.0, 0.35, 0.3, 8.0, STEEL_D, STEEL_L, 0.03, s + 3)
			var lp := _pt(d.o, 0.6, 1.82, 17.0)
			d.cv.rect(int(lp.x) - 1, int(lp.y) - 1, 3, 2, Color8(80, 230, 110))
			_cyl(d.cv, d.o, 0.6, 0.6, 30.0, 0.09, 38.0, STEEL)
			_bx(d.cv, d.o, 1.2, 0.5, 30.0, 0.8, 0.6, 6.0, STEEL_D, STEEL, 0.03, s + 4)
			return _done(d)
		"pw_xfmr":   # transformer (2 x 2): cooling fins and three insulators
			var d := _canvas(2.0, 2.0, 52.0)
			_shadow(d.cv, d.o, 0.2, 0.2, 1.6, 1.6, 34.0)
			d.cv.flush_shadow()
			_bx(d.cv, d.o, 0.15, 0.15, 0.0, 1.7, 1.7, 4.0, CONC_D, CONC, 0.05, s)
			_bx(d.cv, d.o, 0.35, 0.35, 4.0, 1.3, 1.3, 30.0, Color8(84, 98, 90), Color8(100, 116, 106), 0.05, s)
			for k in 5:
				_bx(d.cv, d.o, 1.65, 0.45 + k * 0.24, 6.0, 0.18, 0.06, 24.0, Color8(70, 82, 76), Color8(90, 104, 96), 0.02, s)
				_bx(d.cv, d.o, 0.45 + k * 0.24, 1.65, 6.0, 0.06, 0.18, 24.0, Color8(70, 82, 76), Color8(90, 104, 96), 0.02, s)
			for k in 3:
				_cyl(d.cv, d.o, 0.65 + k * 0.35, 0.75, 34.0, 0.07, 14.0, Color8(170, 120, 80))
			var wp := _pt(d.o, 1.0, 1.66, 18.0)
			d.cv.rect(int(wp.x) - 4, int(wp.y) - 4, 8, 7, HAZ_Y)
			d.cv.rect(int(wp.x) - 1, int(wp.y) - 3, 2, 5, HAZ_K)
			return _done(d)
		"pw_batt":   # battery cabinets (2 x 1) with status lamps
			var d := _canvas(2.0, 1.0, 40.0)
			_shadow(d.cv, d.o, 0.1, 0.2, 1.8, 0.6, 36.0)
			d.cv.flush_shadow()
			for i in 3:
				_bx(d.cv, d.o, 0.1 + i * 0.6, 0.2, 0.0, 0.58, 0.6, 36.0, Color8(84, 90, 96), Color8(104, 110, 116), 0.04, s + i)
				for k in 3:
					var lp := _pt(d.o, 0.18 + i * 0.6 + k * 0.12, 0.8, 30.0)
					d.cv.px(int(lp.x), int(lp.y), [Color8(90, 240, 120), Color8(90, 240, 120), HAZ_Y][k])
				_line3(d.cv, d.o, Vector3(0.1 + i * 0.6 + 0.29, 0.8, 4.0), Vector3(0.1 + i * 0.6 + 0.29, 0.8, 26.0), Color8(60, 64, 70))
			return _done(d)
		"air_fan":   # large ventilation fan housing (3 x 3): grille on top, blades beneath
			var d := _canvas(3.0, 3.0, 44.0)
			_shadow(d.cv, d.o, 0.2, 0.2, 2.6, 2.6, 34.0)
			d.cv.flush_shadow()
			_bx(d.cv, d.o, 0.2, 0.2, 0.0, 2.6, 2.6, 30.0, Color8(104, 112, 116), Color8(84, 90, 94), 0.05, s)
			var c := _pt(d.o, 1.5, 1.5, 30.0)
			d.cv.ellipse(c.x, c.y, 54.0, 27.0, Color8(28, 30, 32))
			for k in 6:
				var a := float(k) * TAU / 6.0
				var tip := c + Vector2(cos(a) * 48.0, sin(a) * 24.0)
				var side := c + Vector2(cos(a + 0.45) * 40.0, sin(a + 0.45) * 20.0)
				d.cv.poly(PackedVector2Array([c, tip, side]), Color8(120, 128, 130))
			d.cv.ellipse(c.x, c.y, 7.0, 3.5, HAZ_Y)
			for k in 7:   # grille bars
				var t := -0.75 + k * 0.25
				var hh := sqrt(maxf(0.0, 1.0 - t * t)) * 26.0
				d.cv.line_v(c + Vector2(t * 53.0, -hh), c + Vector2(t * 53.0, hh), Color8(70, 76, 80))
			_bx(d.cv, d.o, 0.2, 0.2, 30.0, 2.6, 0.12, 3.0, STEEL, STEEL_L, 0.03, s)
			_bx(d.cv, d.o, 0.2, 0.2, 30.0, 0.12, 2.6, 3.0, STEEL, STEEL_L, 0.03, s)
			return _done(d)
		"air_duct":   # duct run along x on two supports (2 x 1), high up
			var d := _canvas(2.0, 1.0, 58.0)
			for x in [0.2, 1.6]:
				_bx(d.cv, d.o, x, 0.45, 0.0, 0.1, 0.1, 40.0, STEEL_D, STEEL, 0.02, s)
			_bx(d.cv, d.o, 0.0, 0.25, 40.0, 2.0, 0.5, 14.0, STEEL_L, P.mul(STEEL_L, 1.08), 0.03, s)
			for k in 3:
				_line3(d.cv, d.o, Vector3(0.05 + k * 0.95, 0.75, 41.0), Vector3(0.05 + k * 0.95, 0.75, 53.0), STEEL_D)
			return _done(d)
		"air_filter":   # filter units (2 x 1) with louvres
			var d := _canvas(2.0, 1.0, 38.0)
			_shadow(d.cv, d.o, 0.1, 0.2, 1.8, 0.6, 32.0)
			d.cv.flush_shadow()
			for i in 2:
				_bx(d.cv, d.o, 0.1 + i * 0.92, 0.2, 0.0, 0.86, 0.6, 32.0, Color8(120, 126, 124), Color8(138, 144, 140), 0.04, s + i)
				for k in 6:
					_line3(d.cv, d.o, Vector3(0.2 + i * 0.92, 0.8, 6.0 + k * 4.0), Vector3(0.86 + i * 0.92, 0.8, 6.0 + k * 4.0), Color8(70, 76, 78))
			return _done(d)
		"sc_console":   # command console desk (3 x 1) with three glowing monitors
			var d := _canvas(3.0, 1.0, 40.0)
			_shadow(d.cv, d.o, 0.1, 0.2, 2.8, 0.6, 16.0)
			d.cv.flush_shadow()
			_bx(d.cv, d.o, 0.1, 0.2, 0.0, 2.8, 0.6, 14.0, Color8(60, 66, 70), Color8(80, 86, 90), 0.04, s)
			for i in 3:
				_bx(d.cv, d.o, 0.25 + i * 0.9, 0.22, 14.0, 0.7, 0.1, 18.0, STEEL_D, STEEL_D, 0.02, s)
				var q := _quad(d.o, Vector3(0.3 + i * 0.9, 0.33, 16.0), Vector3(0.9 + i * 0.9, 0.33, 16.0),
					Vector3(0.9 + i * 0.9, 0.33, 30.0), Vector3(0.3 + i * 0.9, 0.33, 30.0))
				d.cv.poly(q, SCREEN, func(x: int, y: int, c: Color) -> Color:
					return SCREEN_D if posmod(y, 3) == 0 else P.mul(c, 0.9 + P.hn(x, y, s + i) * 0.2))
			for k in 8:
				var kp := _pt(d.o, 0.3 + k * 0.3, 0.65, 14.0)
				d.cv.px(int(kp.x), int(kp.y), [HAZ_Y, Color8(90, 230, 110), RED][k % 3])
			return _done(d)
		"sc_monitors":   # CCTV monitor wall on a stand (2 x 0.5)
			var d := _canvas(2.0, 0.5, 56.0)
			_shadow(d.cv, d.o, 0.1, 0.1, 1.8, 0.3, 50.0)
			d.cv.flush_shadow()
			_bx(d.cv, d.o, 0.1, 0.1, 0.0, 1.8, 0.3, 50.0, Color8(50, 54, 58), Color8(70, 74, 78), 0.04, s)
			for r in 3:
				for c in 3:
					var q := _quad(d.o, Vector3(0.18 + c * 0.58, 0.41, 8.0 + r * 14.0), Vector3(0.68 + c * 0.58, 0.41, 8.0 + r * 14.0),
						Vector3(0.68 + c * 0.58, 0.41, 19.0 + r * 14.0), Vector3(0.18 + c * 0.58, 0.41, 19.0 + r * 14.0))
					var tint: Color = SCREEN if (r + c) % 4 != 1 else Color8(200, 120, 90)
					d.cv.poly(q, tint, func(x: int, y: int, cc: Color) -> Color:
						return P.mul(cc, 0.55) if posmod(y, 2) == 0 else P.mul(cc, 0.85 + P.hn(x, y, s + r * 3 + c) * 0.25))
			return _done(d)
		"sc_sandbags":   # sandbag barrier (2 x 1)
			var d := _canvas(2.0, 1.0, 22.0)
			for row in 3:
				for i in 4 - (row % 2):
					var x := 0.1 + i * 0.45 + (0.22 if row % 2 == 1 else 0.0)
					_bx(d.cv, d.o, x, 0.3, row * 6.0, 0.42, 0.4, 6.0, KHAKI, P.mul(KHAKI, 1.12), 0.12, s + row * 5 + i)
			return _done(d)
		"sc_ammo":   # ammo crates (1 x 1)
			var d := _canvas(1.0, 1.0, 26.0)
			_shadow(d.cv, d.o, 0.1, 0.15, 0.8, 0.7, 20.0)
			d.cv.flush_shadow()
			_bx(d.cv, d.o, 0.1, 0.15, 0.0, 0.8, 0.32, 10.0, OLIVE, P.mul(OLIVE, 1.18), 0.08, s)
			_bx(d.cv, d.o, 0.1, 0.52, 0.0, 0.8, 0.32, 10.0, OLIVE_D, OLIVE, 0.08, s + 1)
			_bx(d.cv, d.o, 0.18, 0.3, 10.0, 0.64, 0.36, 9.0, OLIVE, P.mul(OLIVE, 1.2), 0.08, s + 2)
			var sp := _pt(d.o, 0.5, 0.48, 14.0)
			d.cv.rect(int(sp.x) - 3, int(sp.y) - 1, 6, 2, HAZ_Y)
			return _done(d)
		"cn_scaffold":   # scaffold tower (2 x 2) with planks
			var d := _canvas(2.0, 2.0, 60.0)
			for c in [Vector2(0.1, 0.1), Vector2(1.8, 0.1), Vector2(0.1, 1.8), Vector2(1.8, 1.8)]:
				_bx(d.cv, d.o, c.x, c.y, 0.0, 0.08, 0.08, 56.0, STEEL_L, STEEL_L, 0.02, s)
			for lv in 3:
				_bx(d.cv, d.o, 0.1, 0.1, 16.0 + lv * 18.0, 1.8, 1.8, 2.0, WOOD, P.mul(WOOD, 1.2), 0.12, s + lv)
			_line3(d.cv, d.o, Vector3(0.1, 1.9, 2.0), Vector3(1.9, 1.9, 34.0), STEEL)
			_line3(d.cv, d.o, Vector3(1.9, 0.1, 2.0), Vector3(1.9, 1.9, 34.0), STEEL)
			return _done(d)
		"cn_lamp":   # tripod work lamp
			var d := _canvas(1.0, 1.0, 44.0)
			for a in 3:
				var ang := a * TAU / 3.0
				_line3(d.cv, d.o, Vector3(0.5, 0.5, 34.0), Vector3(0.5 + cos(ang) * 0.35, 0.5 + sin(ang) * 0.35, 0.0), STEEL_D)
			_bx(d.cv, d.o, 0.36, 0.4, 34.0, 0.28, 0.2, 9.0, HAZ_Y, P.mul(HAZ_Y, 1.1), 0.03, s)
			var lp := _pt(d.o, 0.5, 0.61, 38.0)
			d.cv.rect(int(lp.x) - 4, int(lp.y) - 2, 8, 4, LAMP)
			return _done(d)
		"cn_cones":
			var d := _canvas(1.0, 1.0, 16.0)
			for i in 3:
				var p := _pt(d.o, 0.25 + i * 0.25, 0.3 + (i % 2) * 0.35, 0.0)
				for k in 10:
					var wdt := int(5 - k * 0.45)
					d.cv.rect(int(p.x) - wdt, int(p.y) - k, wdt * 2 + 1, 1, Color8(220, 110, 40) if k != 4 else Color8(230, 230, 220))
			return _done(d)
		"cn_rubble":   # excavated rock pile
			var d := _canvas(1.0, 1.0, 18.0)
			for i in 9:
				var x := 0.2 + P.hn(i, 1, s) * 0.6
				var y := 0.2 + P.hn(i, 2, s) * 0.6
				var r := 0.08 + P.hn(i, 3, s) * 0.1
				var p := _pt(d.o, x, y, 4.0 + P.hn(i, 4, s) * 6.0)
				d.cv.ellipse(p.x, p.y, r * 64.0, r * 40.0, P.mix(ROCK_D, ROCK_L, P.hn(i, 5, s)))
			return _done(d)
		"cn_pallet":   # cement sacks + rebar bundle
			var d := _canvas(1.0, 1.0, 22.0)
			_shadow(d.cv, d.o, 0.1, 0.1, 0.8, 0.8, 14.0)
			d.cv.flush_shadow()
			_bx(d.cv, d.o, 0.1, 0.1, 0.0, 0.8, 0.8, 3.0, WOOD, P.mul(WOOD, 1.2), 0.1, s)
			for i in 3:
				_bx(d.cv, d.o, 0.14 + i * 0.25, 0.15, 3.0, 0.23, 0.7, 6.0, Color8(196, 186, 160), Color8(212, 204, 180), 0.06, s + i)
			for i in 4:
				_line3(d.cv, d.o, Vector3(0.12, 0.3 + i * 0.08, 10.0), Vector3(0.95, 0.3 + i * 0.08, 10.0), RUST)
			return _done(d)
		"gen_crates":
			var d := _canvas(1.0, 1.0, 30.0)
			_shadow(d.cv, d.o, 0.1, 0.1, 0.8, 0.8, 24.0)
			d.cv.flush_shadow()
			_bx(d.cv, d.o, 0.1, 0.1, 0.0, 0.5, 0.5, 13.0, WOOD, P.mul(WOOD, 1.2), 0.1, s)
			_bx(d.cv, d.o, 0.45, 0.45, 0.0, 0.45, 0.45, 11.0, OLIVE, P.mul(OLIVE, 1.2), 0.08, s + 1)
			_bx(d.cv, d.o, 0.15, 0.15, 13.0, 0.4, 0.4, 10.0, KHAKI, P.mul(KHAKI, 1.15), 0.08, s + 2)
			return _done(d)
		"alarm":   # wall-mounted rotating beacon (small, drawn on a wall face)
			var im := _img(10, 14)
			for y in range(2, 9):
				for x in range(2, 8):
					im.set_pixel(x, y, Color8(220, 50, 36) if y < 7 else Color8(140, 30, 24))
			im.set_pixel(3, 3, Color8(255, 170, 150))
			for x in range(1, 9):
				im.set_pixel(x, 9, STEEL_D)
				im.set_pixel(x, 10, STEEL)
			return {"img": im, "pivot": [5, 10]}
		"tunnel":   # surface-exit tunnel mouth cut through the back wall (3 tiles along x): portal + ramp into the dark
			var d := _canvas(3.0, 1.0, WH + 4.0, 0.0, 0.7)
			var cv = d.cv
			var o: Vector2 = d.o
			cv.poly(_quad(o, Vector3(0, 0, 0), Vector3(3, 0, 0), Vector3(3, 0, WH), Vector3(0, 0, WH)), P.mul(WALL, P.side_shade(Vector2(0, 1)) + 0.28), P.speckle(0.07, s))
			cv.poly(_quad(o, Vector3(0, -WT, WH), Vector3(3, -WT, WH), Vector3(3, 0, WH), Vector3(0, 0, WH)), ROCK, P.speckle(0.35, s))
			var hole := _quad(o, Vector3(0.45, 0, 0), Vector3(2.55, 0, 0), Vector3(2.55, 0, 50), Vector3(0.45, 0, 50))
			cv.poly(hole, Color8(14, 14, 16), func(x: int, y: int, c: Color) -> Color:
				return P.mix(c, Color8(40, 38, 34), clampf((float(y) - hole[3].y) / 60.0, 0.0, 0.6)))
			for k in 5:   # ramp lines receding up into the tunnel
				var t := k * 0.2
				_line3(cv, o, Vector3(0.6, 0.0 - t * 0.0, t * 40.0), Vector3(2.4, 0.0, t * 40.0), P.mul(CONC, 0.5 + t * 0.2))
			for u in [0.3, 2.55]:
				_bx(cv, o, u, -0.1, 0.0, 0.15, 0.2, 56.0, HAZ_Y, HAZ_Y, 0.0, s)
				for k in 4:
					_bx(cv, o, u, 0.09, 6.0 + k * 13.0, 0.15, 0.02, 6.0, HAZ_K, HAZ_K, 0.0, s)
			_bx(cv, o, 0.3, -0.1, 50.0, 2.4, 0.2, 8.0, STEEL_D, STEEL, 0.03, s)
			return _done(d)
		"bore":   # boring in progress: cracked wall patch, drill rig and spoil
			var d := _canvas(2.0, 1.0, 50.0)
			_shadow(d.cv, d.o, 0.3, 0.2, 1.4, 0.6, 26.0)
			d.cv.flush_shadow()
			_bx(d.cv, d.o, 0.3, 0.2, 0.0, 1.4, 0.6, 14.0, HAZ_Y, P.mul(HAZ_Y, 1.1), 0.05, s)
			_bx(d.cv, d.o, 0.4, 0.1, 14.0, 0.8, 0.5, 18.0, STEEL_D, STEEL, 0.05, s + 1)
			_cyl(d.cv, d.o, 0.8, 0.05, 20.0, 0.12, 22.0, STEEL_L)
			for i in 6:
				var p := _pt(d.o, 0.3 + P.hn(i, 7, s) * 1.4, 0.8 + P.hn(i, 8, s) * 0.2, 2.0)
				d.cv.ellipse(p.x, p.y, 5.0, 3.0, P.mix(ROCK_D, ROCK_L, P.hn(i, 9, s)))
			return _done(d)
	push_warning("g11_bunker: unknown prop " + name)
	return {"img": _img(4, 4), "pivot": [2, 2]}


## Banded light pool (additive): ceiling lamps, emergency light, alarm.
static func _glow(w: int, col: Color, strength: float) -> Image:
	var h := w / 2
	var im := _img(w, h)
	for y in h:
		for x in w:
			var dx := (float(x) + 0.5 - w * 0.5) / (w * 0.5)
			var dy := (float(y) + 0.5 - h * 0.5) / (h * 0.5)
			var r := sqrt(dx * dx + dy * dy)
			if r < 1.0:
				var a := pow(1.0 - r, 1.5) * strength
				a = floor(a * 7.0) / 7.0
				im.set_pixel(x, y, Color(col.r, col.g, col.b, a))
	return im


# ---------------------------------------------------------------- manifest
const PROPS := {
	# name: footprint [w, d] in tiles
	"ws_gantry": [1, 5], "ws_bench": [2, 1], "ws_rack": [1, 2], "ws_engine": [1, 1], "ws_welder": [1, 1],
	"st_rack": [3, 1], "st_pallet": [1, 1], "st_barrels": [1, 1], "st_forklift": [1, 2],
	"bk_bunk": [1, 2], "bk_lockers": [2, 1], "bk_table": [2, 1], "bk_rack": [1, 1],
	"pw_gen": [3, 2], "pw_xfmr": [2, 2], "pw_batt": [2, 1],
	"air_fan": [3, 3], "air_duct": [2, 1], "air_filter": [2, 1],
	"sc_console": [3, 1], "sc_monitors": [2, 1], "sc_rack": [1, 1], "sc_sandbags": [2, 1], "sc_ammo": [1, 1],
	"cn_scaffold": [2, 2], "cn_lamp": [1, 1], "cn_cones": [1, 1], "cn_rubble": [1, 1], "cn_pallet": [1, 1],
	"gen_crates": [1, 1], "alarm": [0, 0], "tunnel": [3, 1], "bore": [2, 1],
}
## Command-card icons: id -> the prop whose sprite ArtCatalog fits into the icon box.
const ICONS := {
	"us_workshop": "ws_gantry", "us_storage": "st_rack", "us_security": "sc_console", "us_barracks": "bk_bunk",
	"us_power": "pw_gen", "us_air": "air_fan", "us_dig": "cn_scaffold", "us_lift": "lift_cabin",
	"us_survey": "cn_lamp", "us_exit": "tunnel", "us_defense": "sc_sandbags", "us_stairs": "stairs",
	"us_repair": "ws_bench", "us_guards": "sc_rack",
}


static func build() -> Dictionary:
	var out := {"images": {}, "manifest": {"version": 1, "tile": [64, 32], "group": GROUP,
		"wall_height": WH, "lip": LIP, "props": {}, "tiles": {}, "icons": {}}}
	var tiles := {"conc": 4, "steel": 1, "haz": 1, "rock": 3}
	for kind in tiles:
		out.manifest.tiles[kind] = int(tiles[kind])
		for v in int(tiles[kind]):
			out.images["tiles/%s_%d.png" % [kind, v]] = _tile(kind, v)
	var sprites := {}
	var s := 11
	for axis in ["x", "y"]:
		for deco in ["plain", "light", "pipes", "vent", "panel", "sign"]:
			sprites["wall_%s_%s" % [axis, deco]] = [_wall(axis, deco, s), [1, 1]]
			s += 3
		sprites["lip_" + axis] = [_lip(axis, s), [1, 1]]
		sprites["part_" + axis] = [_partition(axis, s), [1, 1]]
		sprites["door_" + axis] = [_door(axis, s), [2, 1] if axis == "x" else [1, 2]]
		sprites["door_%s_closed" % axis] = [_door(axis, s, true), [2, 1] if axis == "x" else [1, 2]]
	sprites["wall_corner"] = [_wall_corner(s), [1, 1]]
	sprites["lift_pit"] = [_lift_pit(s), [4, 4]]
	sprites["lift_rim"] = [_lift_rim(s), [4, 4]]
	sprites["lift_cabin"] = [_lift_cabin(s), [4, 4]]
	sprites["stairs"] = [_stairs(s), [2, 3]]
	sprites["stairs_rail"] = [_stairs(s, true), [2, 3]]
	sprites["stairs_up"] = [_stairs_up(s), [2, 3]]
	sprites["stairs_up_half"] = [_stairs_up(s, true), [1, 3]]
	for name in PROPS:
		s += 7
		sprites[name] = [_prop(name, s), PROPS[name]]
	var keys := sprites.keys()
	keys.sort()
	for k in keys:
		var f := "props/%s.png" % k
		var rec: Dictionary = sprites[k][0]
		out.images[f] = rec.img
		out.manifest.props[k] = {"file": f, "pivot": rec.pivot, "fp": sprites[k][1]}
	for g in [["glow_cool", 224, Color(0.80, 0.90, 1.00), 0.55], ["glow_warm", 192, Color(1.0, 0.80, 0.50), 0.6],
			["glow_red", 256, Color(1.0, 0.22, 0.14), 0.7], ["glow_amber", 160, Color(1.0, 0.62, 0.2), 0.55]]:
		var f := "props/%s.png" % g[0]
		out.images[f] = _glow(int(g[1]), g[2], float(g[3]))
		out.manifest.props[g[0]] = {"file": f, "pivot": [int(g[1]) / 2, int(g[1]) / 4], "fp": [0, 0]}
	for id in ICONS:
		out.manifest.icons[id] = out.manifest.props[ICONS[id]].file
	return out
