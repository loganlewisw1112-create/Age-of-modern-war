extends "res://tools/art/g13_life_kit.gd"
## G13 slice 6 (RES-03-R, DISC-01-R, DISC-R1, IND-R1, XG-03-R): the kit for everything that lies in the rock instead of in the
## fixed 20 x 14 hall. It draws floors cut out of solid rock (tunnels, add-on lab bays, caverns, digs) with the approved
## floor tiles, walls, camera and scale (4 m tile, 9.8 px per metre of height, a 1.8 m person = 18 px).
## A scene is a Dictionary: canvas [w, h], org [x, y], ground Callable(img), paint [...], hall Callable(S), machines, lamps.
const ST := preload("res://tools/art/g13_stage_storage.gd")
const LB := preload("res://tools/art/g13_floor_lab.gd")
const SH := preload("res://tools/art/g12_lib.gd")

const LOOP_S := 18.0          # one loop of the lab in seconds
const SHEET_BG := Color8(22, 24, 24)
const AMBER := Color8(227, 168, 58)
static var WRECK := false     # the destroyed picture
static var INGAME := false    # the picture is cut for the game (tools/art/g13_s6_rooms.gd): no access drive, no visitor, no door that the wing rules do not give
static var _grounds := {}


static func rock_tile(img: Image, x: float, y: float, z: float, k: float, a := 1.0) -> void:
	_blit(img, _tile("rock", int(floor(x)), int(floor(y))), iso(x, y, z) - Vector2(32, 0), Color(k, k, k, a))


static func floor_tiles(img: Image, x0: float, x1: float, y0: float, y1: float, k := 1.0, a := 1.0) -> void:
	var y := y0
	while y < y1 - 0.01:
		var x := x0
		while x < x1 - 0.01:
			_blit(img, _tile("conc", int(x), int(y)), iso(x, y) - Vector2(32, 0), Color(k, k, k, a) if k < 1.0 or a < 1.0 else Color.WHITE)
			x += 1.0
		y += 1.0


## Concrete back walls (the approved wall sprites) along the north and west side of a dug room, whole tiles.
static func back_walls(img: Image, x0: int, x1: int, y0: int, y1: int) -> void:
	_sprite(img, "wall_corner", Vector2(x0, y0))
	for x in range(x0, x1):
		_sprite(img, "wall_x_" + _wall_deco(x), Vector2(x, y0))
	for y in range(y0, y1):
		_sprite(img, "wall_y_" + _wall_deco(y + 3), Vector2(x0, y))


## Solid rock standing at wall-top height north of y1 (fades out over 7 tiles), as every bunker floor draws it.
static func rock_back(img: Image, x0: int, x1: int, y1: int, depth := 7) -> void:
	for y in range(y1 - depth, y1):
		for x in range(x0, x1):
			var d := float(y1 - y)
			var e := minf(float(x - x0) + 1.0, float(x1 - x)) / 3.0
			rock_tile(img, x, y, WH, 0.78, clampf(1.05 - d * 0.15, 0.0, 1.0) * clampf(e, 0.0, 1.0))


## Draws a scene at loop phase ph; crop (screen pixels) limits the work to a window. Returns {img, labels}.
static func shoot(sc: Dictionary, state := "work", stage := 4, ph := 0.0, crop := Rect2i()) -> Dictionary:
	LSTATE = state
	BSTAGE = stage
	PH = fposmod(ph, 1.0)
	WPH = PH
	BRIGHT = []
	_labels = []
	SIGNS = []
	CLIPS = []
	var cv: Array = sc.canvas
	CW = int(cv[0])
	CH = int(cv[1])
	ORG = Vector2(float(sc.org[0]), float(sc.org[1]))
	if crop.size.x > 0:
		ORG -= Vector2(crop.position)
		CW = crop.size.x
		CH = crop.size.y
	_T = M.pose(ORG, 0.0)
	var key := "%s/%s/%d/%s/%s" % [sc.name, state, stage, str(crop), str(WRECK)]
	if not _grounds.has(key):
		var g := Image.create(CW, CH, false, Image.FORMAT_RGBA8)
		g.fill(BG)
		(sc.ground as Callable).call(g)
		_paint(g, sc.get("paint", []) if stage >= 4 else [])
		_grounds[key] = g
	var img: Image = (_grounds[key] as Image).duplicate()
	var S: Array = []
	(sc.hall as Callable).call(S)
	if crop.size.x > 0:
		_prune(S, Rect2(-40, -40, CW + 80, CH + 140))
	_blit(img, _render(S, true, 3), Vector2.ZERO)
	if WRECK:
		_dim(img, Color(0.03, 0.02, 0.02, 0.36))
	else:
		light(img, sc, state, stage)
	if sc.has("sign") and stage >= 4 and state != "work" and not WRECK:   # the lit board over the dimmed scene
		var Sg: Array = []
		var at: Vector2 = sc.sign
		var t0 := _T
		_T = M.sub(t0, w(Vector3(at.x - 1.0, at.y - 1.0, 0.0)), 0.0)
		state_sign(Sg)
		_blit(img, _render(Sg, false, 3), Vector2.ZERO)
		_T = t0
	return {"img": img, "labels": _labels.duplicate(true)}


# ------------------------------------------------------------------ pages
static func page(wd: int, h: int, title: String, sub := "") -> Image:
	var out := Image.create(wd, h, false, Image.FORMAT_RGBA8)
	out.fill(SHEET_BG)
	SH.text(out, title, 14, 12, AMBER, 3)
	if sub != "":
		SH.text(out, sub, 14, 38, SH.TEXT_DIM, 2)
	return out


static func put(out: Image, im: Image, x: int, y: int) -> void:
	out.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(x, y))


static func zoomed(im: Image, k: int) -> Image:
	var o := im.duplicate() as Image
	o.resize(im.get_width() * k, im.get_height() * k, Image.INTERPOLATE_NEAREST)
	return o


## Text wrapped to max_w pixels; returns the y below it.
static func para(out: Image, s: String, x: int, y: int, max_w: int, col: Color, k := 2) -> int:
	var cur := ""
	for word in s.split(" ", false):
		var t := word if cur == "" else cur + " " + word
		if SH.text_w(t, k) > max_w and cur != "":
			SH.text(out, cur, x, y, col, k)
			y += 8 * k
			cur = word
		else:
			cur = t
	if cur != "":
		SH.text(out, cur, x, y, col, k)
		y += 8 * k
	return y


static func badge(img: Image, n: int, c: Vector2i) -> void:
	var s := str(n)
	var wdt := 7 + 8 * s.length()
	var r := Rect2i(c.x - wdt / 2, c.y - 8, wdt, 17)
	img.fill_rect(r.grow(1), Color8(20, 20, 18))
	img.fill_rect(r, AMBER)
	SH.text(img, s, r.position.x + 4, r.position.y + 4, Color8(20, 20, 18), 2)


# ------------------------------------------------------------------ rock shapes
## An irregular facet (crystal, slab, boulder): a tapered prism from base a to tip b (tiles, metres), n sides.
static func shard(pt: Dictionary, a: Vector3, b: Vector3, r0: float, r1: float, col: Color, n := 6, turn := 0.0) -> void:
	var ax := (w(b) - w(a)).normalized()
	var u := ax.cross(Vector3(0, 0, 1))
	if u.length() < 0.05:
		u = Vector3(1, 0, 0)
	u = u.normalized()
	var v := ax.cross(u).normalized()
	var lo: Array = []
	var hi: Array = []
	for i in n:
		var t := TAU * i / n + turn
		var d := u * cos(t) + v * sin(t)
		lo.append(a + Vector3(d.x * r0 / 4.0, d.y * r0 / 4.0, d.z * r0))
		hi.append(b + Vector3(d.x * r1 / 4.0, d.y * r1 / 4.0, d.z * r1) - Vector3(ax.x / 4.0, ax.y / 4.0, ax.z) * r0 * 0.5)
	for i in n:
		var j := (i + 1) % n
		var t2 := TAU * (i + 0.5) / n + turn
		var out := u * cos(t2) + v * sin(t2)
		if out.dot(Vector3(1, 1, 0.82)) < -0.05:   # faces turned away from the camera
			continue
		pg(pt, [lo[i], lo[j], hi[j], hi[i]], ST.shade(col, out), Vector3.ZERO)
		if ax.dot(Vector3(1, 1, 0.82)) > -0.4:
			pg(pt, [hi[i], hi[j], b], ST.shade(col.lightened(0.12), (out + ax).normalized()), Vector3.ZERO)
	rec(a, b, r0)


## The rock where the two back walls meet: both faces run on behind the corner, so the notch between their tops no longer stands open and black.
static func rock_corner(pt: Dictionary, cols: Array, h := 7.3, sy := 21, sx := 22) -> void:
	ST.rock_wall(pt, "y", 0.0, -0.62, 0.03, 0.0, h, sy, cols)
	ST.rock_wall(pt, "x", 0.0, -0.62, 0.03, 0.0, h, sx, cols)


static func rec(a: Vector3, b: Vector3, r: float) -> void:
	if REC_ON:
		REC.append([minf(a.x, b.x) - r / 8.0, maxf(a.x, b.x) + r / 8.0, minf(a.y, b.y) - r / 8.0, maxf(a.y, b.y) + r / 8.0, minf(a.z, b.z), maxf(a.z, b.z), REC_SRC + ":rock"])


static func steam(S: Array, x: float, y: float, z: float, h := 4.0, k := 1.0, col := Color(0.86, 0.9, 0.9)) -> void:
	var pt := M.part(S, 3)
	for i in 6:
		var u := fposmod(PH * 3.0 + i / 6.0 + x * 0.37, 1.0)
		glow(pt, Vector3(x + 0.12 * sin(i * 2.1 + u * 3.0) + 0.2 * u, y - 0.12 * u, z + h * u), (0.35 + 1.3 * u) * k, Color(col.r, col.g, col.b, 0.34 * (1.0 - u) * minf(1.0, u * 6.0)))
