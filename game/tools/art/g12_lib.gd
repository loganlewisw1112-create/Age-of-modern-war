extends RefCounted
## G12 "Tunnel Fleet" art helpers (docs/G12_FIRST_SLICE_SCOPE.md, ART-02 / BOR-01 / BOR-02). Thin shorthands over the
## project's metre-scale model kit (tools/art/g7_cn_mesh.gd: 4 m per 64x32 tile, 9.8 px per metre of height, light from
## the upper left, tone ramps from g7_cn_lib.gd, hard selective outline), plus the contact-sheet composer the design
## reviews use. Models are built in local metres: f = forward, r = right, z = up. Pure and deterministic.
const P = preload("res://tools/art/pix.gd")
const C = preload("res://tools/art/g7_cn_lib.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const H = preload("res://tools/art/g6_lib.gd")
const FIG = preload("res://tools/art/g7_cn_fig.gd")

const GROUND := Color8(92, 104, 70)
const GRID := Color8(84, 96, 64)
const PANEL := Color8(30, 34, 30)
const TEXT := Color8(230, 230, 220)
const TEXT_DIM := Color8(160, 168, 150)
const TEAM := Color("#4f7db0")
const TEAMG := Color8(152, 152, 152)
const FONT := {"A": 0x2BED, "B": 0x6BAE, "C": 0x7927, "D": 0x6B6E, "E": 0x79A7, "F": 0x79A4, "G": 0x796F,
	"H": 0x5BED, "I": 0x7497, "J": 0x126F, "K": 0x5BAD, "L": 0x4927, "M": 0x5FED, "N": 0x6B6D, "O": 0x7B6F,
	"P": 0x7BE4, "Q": 0x7B79, "R": 0x7BAD, "S": 0x79CF, "T": 0x7492, "U": 0x5B6F, "V": 0x5B6A, "W": 0x5BFD,
	"X": 0x5AAD, "Y": 0x5A92, "Z": 0x72A7, "0": 0x7B6F, "1": 0x2C97, "2": 0x73E7, "3": 0x73CF, "4": 0x5BC9,
	"5": 0x79CF, "6": 0x79EF, "7": 0x7249, "8": 0x7BEF, "9": 0x7BCF, "_": 0x0007, "-": 0x01C0, " ": 0,
	".": 0x0002, "/": 0x12A4, "+": 0x05D0, ":": 0x0410, "(": 0x2922, ")": 0x224A}


## Cutter rotation for animation frames, as a fraction (0..1) of the angle between two cutter spokes, so a short
## run of frames loops. 0 is the pose of the approved design sheets.
static var SPIN := 0.0
## Body wave for the worm-like borers (Delver, Phantom): phase 0..1 of one travelling wave, or -1 for the still
## design pose. Three frames a third of a phase apart loop.
static var WAVE := -1.0
## The wave runs up and down (climbing or diving) instead of side to side (level travel).
static var WAVE_V := false
## Head pitch in degrees for a borer with a pitching head (Phantom); negative = the design pose.
static var HEAD := -1.0


## Wave offset (-1..1) for body section i (0 = head) at the current WAVE phase; 0 when the wave is off.
static func wave(i: float) -> float:
	return 0.0 if WAVE < 0.0 else sin(TAU * (WAVE - i / 3.0))


static func rp(c: Color) -> Array:
	return C.ramp(c)


# ------------------------------------------------------------------ solids (local metres)
## Cylinder along the forward axis from f0 to f1 at (rc, zc). r1 >= 0 gives a cone (radius r at f0, r1 at f1).
static func cylf(pt: Dictionary, T: Dictionary, f0: float, f1: float, r: float, zc: float, ramp: Array,
		n := 14, opt := {}, r1 := -1.0, rc := 0.0) -> void:
	M.cyl(pt, T, Vector3((f0 + f1) * 0.5, rc, zc), Vector3(1, 0, 0), r, (f1 - f0) * 0.5, n, ramp, opt, PI / n, r1)


## Upright cylinder at (f, r) from z0 to z1. r1 >= 0 = top radius.
static func cylz(pt: Dictionary, T: Dictionary, f: float, r: float, z0: float, z1: float, rad: float, ramp: Array,
		n := 10, opt := {}, r1 := -1.0) -> void:
	M.cyl(pt, T, Vector3(f, r, (z0 + z1) * 0.5), Vector3(0, 0, 1), rad, (z1 - z0) * 0.5, n, ramp, opt, PI / n, r1)


## Cylinder across the vehicle (wheel, reel, drum) centred at (f, z) from r0 to r1.
static func cylr(pt: Dictionary, T: Dictionary, f: float, z: float, r0: float, r1: float, rad: float, ramp: Array,
		n := 10, opt := {}) -> void:
	M.cyl(pt, T, Vector3(f, (r0 + r1) * 0.5, z), Vector3(0, 1, 0), rad, absf(r1 - r0) * 0.5, n, ramp, opt, PI / n)


## Box from its extents. ti = top inset (front, back, side) for sloped faces.
static func bx(pt: Dictionary, T: Dictionary, f0: float, f1: float, r0: float, r1: float, z0: float, z1: float,
		ramp: Array, ti := Vector3.ZERO, opt := {}) -> void:
	M.box(pt, T, Vector3((f0 + f1) * 0.5, (r0 + r1) * 0.5, (z0 + z1) * 0.5),
		Vector3((f1 - f0) * 0.5, (r1 - r0) * 0.5, (z1 - z0) * 0.5), ramp, ti, opt)


## Rod / strut between two local points.
static func rod(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, r: float, ramp: Array, n := 5) -> void:
	if a.distance_to(b) < 0.01:
		return
	M.cyl(pt, T, (a + b) * 0.5, b - a, r, a.distance_to(b) * 0.5, n, ramp, {"edge": false})


## Square beam between two local points (booms, masts, conveyors): w wide, h deep.
static func beam(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, w: float, h: float, ramp: Array, opt := {}) -> void:
	var d := b - a
	var yaw := atan2(d.y, d.x)
	var pitch := atan2(d.z, Vector2(d.x, d.y).length())
	var T2 := M.sub(T, (a + b) * 0.5, yaw, pitch)
	M.box(pt, T2, Vector3.ZERO, Vector3(d.length() * 0.5, w * 0.5, h * 0.5), ramp, Vector3.ZERO, opt)


## One crawler track: dark belt with sloped ends, road-wheel dots on its outer side. rc = centre line, w = width.
static func track(S: Array, T: Dictionary, f0: float, f1: float, rc: float, w: float, h: float, col := Color8(46, 46, 42)) -> void:
	var pt := M.part(S, 0)
	var tr: Array = rp(col)
	bx(pt, T, f0, f1, rc - w * 0.5, rc + w * 0.5, 0.0, h, tr, Vector3(h * 0.7, h * 0.7, 0.0), {"edge": false})
	var s := signf(rc) if rc != 0.0 else 1.0
	var n := maxi(2, int(round((f1 - f0 - h * 1.4) / 0.6)))
	for i in n:
		var f := lerpf(f0 + h * 0.8, f1 - h * 0.8, float(i) / float(maxi(1, n - 1)))
		M.dpx(pt, T, Vector3(f, rc + s * (w * 0.5 + 0.02), h * 0.45), tr[3], Vector3(0, s, 0))
	M.dline(pt, T, Vector3(f0 + h * 0.7, rc + s * (w * 0.5 + 0.02), h - 0.02), Vector3(f1 - h * 0.7, rc + s * (w * 0.5 + 0.02), h - 0.02),
		tr[3], Vector3(0, s, 0))


static func tracks(S: Array, T: Dictionary, f0: float, f1: float, half_gauge: float, w: float, h: float) -> void:
	track(S, T, f0, f1, -half_gauge, w, h)
	track(S, T, f0, f1, half_gauge, w, h)


## Tyre + hub across the vehicle at (f, r), radius wr, width ww.
static func wheel(S: Array, T: Dictionary, f: float, r: float, wr: float, ww := 0.4) -> void:
	var pt := M.part(S, 0)
	var s := signf(r)
	cylr(pt, T, f, wr, r - ww * 0.5, r + ww * 0.5, wr, rp(Color8(40, 40, 38)), 10, {"cap_t": 1, "edge": false})
	cylr(pt, T, f, wr, r + s * ww * 0.5, r + s * (ww * 0.5 + 0.03), wr * 0.5, rp(Color8(96, 100, 92)), 8, {"cap_t": 2, "edge": false})


## Point on a cross-section circle of a forward cylinder: angle t (0 = right, PI/2 = up).
static func ring_pt(f: float, zc: float, r: float, t: float, rc := 0.0) -> Vector3:
	return Vector3(f, rc + cos(t) * r, zc + sin(t) * r)


## Ring line around a forward cylinder (panel seam, hazard collar).
static func ring(pt: Dictionary, T: Dictionary, f: float, zc: float, r: float, col: Color, n := 20, rc := 0.0) -> void:
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		M.dline(pt, T, ring_pt(f, zc, r + 0.02, a, rc), ring_pt(f, zc, r + 0.02, b, rc), col, Vector3(0, cos((a + b) * 0.5), sin((a + b) * 0.5)))


## Hazard collar: alternating yellow / black blocks around a forward cylinder between f0 and f1.
static func hazard(pt: Dictionary, T: Dictionary, f0: float, f1: float, zc: float, r: float, n := 16, rc := 0.0) -> void:
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var col: Color = Color8(214, 168, 58) if i % 2 == 0 else Color8(36, 36, 34)
		M.dpoly(pt, T, [ring_pt(f0, zc, r + 0.02, a, rc), ring_pt(f0, zc, r + 0.02, b, rc), ring_pt(f1, zc, r + 0.02, b, rc),
			ring_pt(f1, zc, r + 0.02, a, rc)], col, Vector3(0, cos((a + b) * 0.5), sin((a + b) * 0.5)))


## Colour band over an arc (a0..a1 rad, PI/2 = top) of a forward cylinder between f0 and f1; team = team-colour mask.
static func band(pt: Dictionary, T: Dictionary, f0: float, f1: float, zc: float, r: float, a0: float, a1: float,
		col: Color, team := false, rc := 0.0) -> void:
	var n := 6
	for i in n:
		var a := lerpf(a0, a1, float(i) / n)
		var b := lerpf(a0, a1, float(i + 1) / n)
		M.dpoly(pt, T, [ring_pt(f0, zc, r + 0.02, a, rc), ring_pt(f0, zc, r + 0.02, b, rc), ring_pt(f1, zc, r + 0.02, b, rc),
			ring_pt(f1, zc, r + 0.02, a, rc)], col, Vector3(0, cos((a + b) * 0.5), sin((a + b) * 0.5)), team)


## Pairwise overlap (intersection / union) of two silhouettes aligned on the centres of their solid rects.
static func iou(a: Image, b: Image) -> float:
	var ra := solid_rect(a)
	var rb := solid_rect(b)
	var w := maxi(ra.size.x, rb.size.x)
	var h := maxi(ra.size.y, rb.size.y)
	var oa := ra.position - Vector2i((w - ra.size.x) / 2, (h - ra.size.y) / 2)
	var ob := rb.position - Vector2i((w - rb.size.x) / 2, (h - rb.size.y) / 2)
	var both := 0
	var any := 0
	for y in h:
		for x in w:
			var pa := Vector2i(x, y) + oa
			var pb := Vector2i(x, y) + ob
			var ia := pa.x >= 0 and pa.y >= 0 and pa.x < a.get_width() and pa.y < a.get_height() and a.get_pixelv(pa).a > 0.5
			var ib := pb.x >= 0 and pb.y >= 0 and pb.x < b.get_width() and pb.y < b.get_height() and b.get_pixelv(pb).a > 0.5
			both += int(ia and ib)
			any += int(ia or ib)
	return float(both) / float(maxi(1, any))


## Cutterhead face details on the plane f (facing forward): spokes with disc cutters, muck openings, hub.
## style: "disc" (hard rock disc cutters), "spoke" (soft-ground spokes with openings), "iris" (segmented shutter).
static func cutter_face(pt: Dictionary, T: Dictionary, f: float, zc: float, r: float, spokes: int, style := "disc",
		phase := 0.0, rc := 0.0) -> void:
	var nl := Vector3(1, 0, 0)
	phase += SPIN * TAU / float(maxi(1, spokes))
	var steel: Array = rp(Color8(118, 116, 108))
	var dark := Color8(26, 26, 24)
	var e := f + 0.03
	if style != "disc":
		for i in spokes:   # muck openings between the spokes
			var a := phase + TAU * (i + 0.5) / spokes
			var hw := PI / spokes * (0.55 if style == "spoke" else 0.2)
			M.dpoly(pt, T, [ring_pt(e, zc, r * 0.28, a - hw, rc), ring_pt(e, zc, r * 0.86, a - hw, rc),
				ring_pt(e, zc, r * 0.86, a + hw, rc), ring_pt(e, zc, r * 0.28, a + hw, rc)], dark, nl)
	for i in spokes:
		var a := phase + TAU * i / spokes
		M.dline(pt, T, ring_pt(e, zc, r * 0.12, a, rc), ring_pt(e, zc, r * 0.95, a, rc), steel[2] if style != "iris" else dark, nl)
		if style == "disc":
			var k := maxi(2, int(r / 0.42))
			for j in k:
				M.dpx(pt, T, ring_pt(e + 0.02, zc, r * (0.3 + 0.62 * j / float(maxi(1, k - 1))), a, rc), steel[4], nl)
			M.dpx(pt, T, ring_pt(e + 0.02, zc, r * 0.62, a + PI / spokes, rc), dark, nl)   # bucket opening
	M.dpoly(pt, T, [ring_pt(e, zc, r * 0.16, 0.0, rc), ring_pt(e, zc, r * 0.16, PI * 0.5, rc), ring_pt(e, zc, r * 0.16, PI, rc),
		ring_pt(e, zc, r * 0.16, PI * 1.5, rc)], steel[3], nl)
	for i in 24:   # worn rim
		var a := TAU * i / 24.0
		M.dpx(pt, T, ring_pt(e, zc, r * 0.97, a, rc), steel[3] if i % 3 != 0 else steel[1], nl)


## Glass strip (cab window) as a decal quad on a face with local normal nl.
static func glass(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, c: Vector3, d: Vector3, nl: Vector3) -> void:
	M.dpoly(pt, T, [a, b, c, d], Color8(70, 120, 140), nl)
	M.dline(pt, T, a, b, Color8(150, 200, 214), nl)


# ------------------------------------------------------------------ rendering
## Renders build(S, T) at yaw onto a w x h canvas with the model origin at piv. Returns {img, mask, pivot}.
## The image is team-tinted (blue) where the model set team faces, so sheets read like the game.
static func render(build: Callable, yaw := 0.0, w := 380, h := 280, piv := Vector2(180, 190), seed := 1,
		shadow := true) -> Dictionary:
	var cv = P.Canvas.new(w, h)
	var S: Array = []
	var T := M.pose(piv, yaw)
	build.call(S, T)
	if shadow:
		M.shadow(cv, S, piv)
	M.render_z(cv, S, piv, seed)
	C.selout(cv)
	return {"img": H.tint(cv.img, cv.mask, TEAM), "raw": cv.img, "mask": cv.mask, "pivot": piv}


## A standing Human A soldier (1.8 m = 18 px) for scale, as an image with its foot at `pivot`.
static func scale_figure() -> Dictionary:
	var cv = P.Canvas.new(32, 32)
	var kit := {"role": "scale", "weapon": "carbine", "wlen": 6.5, "pack": "small", "suit": Color8(104, 112, 84),
		"plate": Color8(78, 84, 66), "helm": Color8(92, 98, 76), "visor": Color8(60, 66, 60), "boot": Color8(58, 52, 44),
		"head": "nvg", "bulk": 2.4, "web": Color8(72, 68, 52)}
	FIG.draw(cv, kit, 1, "idle", Vector2(16, 27))
	C.selout(cv)
	return {"img": cv.img, "pivot": Vector2(16, 27)}


static func text(img: Image, s: String, x0: int, y0: int, col: Color = TEXT, k := 2) -> void:
	var x := x0
	for ch in s.to_upper():
		var bits: int = int(FONT.get(ch, 0))
		for row in 5:
			for c in 3:
				if (bits >> (14 - (row * 3 + c))) & 1:
					img.fill_rect(Rect2i(x + c * k, y0 + row * k, k, k), col)
		x += 4 * k


static func text_w(s: String, k := 2) -> int:
	return s.length() * 4 * k


## Flat silhouette of an image (every pixel above alpha 0.5 becomes col).
static func silhouette(img: Image, col := Color8(22, 24, 22)) -> Image:
	var o := Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.5:
				o.set_pixel(x, y, col)
	return o


## Opaque rect of an image ignoring the soft ground shadow.
static func solid_rect(img: Image) -> Rect2i:
	var x0 := img.get_width()
	var y0 := img.get_height()
	var x1 := -1
	var y1 := -1
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.5:
				x0 = mini(x0, x)
				y0 = mini(y0, y)
				x1 = maxi(x1, x)
				y1 = maxi(y1, y)
	if x1 < 0:
		return Rect2i()
	return Rect2i(x0, y0, x1 - x0 + 1, y1 - y0 + 1)


## Contact sheet. cells: [{img, pivot (optional), label, sub (optional), figure (bool)}]. Every cell of a row shares
## one height; every column one width. `zoom` scales the pixel art (nearest); labels are drawn after zooming.
## opt: grid (draw the 64x32 tile lattice under each sprite), cell_w / cell_h (minimum native cell size).
static func sheet(cells: Array, cols: int, zoom: int, title: String, path: String, opt := {}) -> Image:
	var pad := 6
	var crops: Array = []
	var cw := int(opt.get("cell_w", 0))
	var fig := scale_figure()
	for c in cells:
		var im: Image = c.img
		var u := im.get_used_rect()
		u = u.grow(2).intersection(Rect2i(Vector2i.ZERO, im.get_size()))
		crops.append(u)
		cw = maxi(cw, u.size.x + 2 * pad + (14 if bool(c.get("figure", false)) else 0))
	var rows := int(ceil(float(cells.size()) / cols))
	var rh: Array = []
	for r in rows:
		var h := int(opt.get("cell_h", 0))
		for i in range(r * cols, mini(cells.size(), (r + 1) * cols)):
			h = maxi(h, (crops[i] as Rect2i).size.y + 2 * pad)
		rh.append(h)
	var lab := 34   # label band under each cell (final px)
	var head := 30
	var W := cols * cw * zoom + (cols + 1) * 4
	var Hh := head + 4
	for h in rh:
		Hh += int(h) * zoom + lab + 4
	var out := Image.create(W, Hh, false, Image.FORMAT_RGBA8)
	out.fill(PANEL)
	text(out, title, 8, 9, TEXT, 2)
	var y := head
	for r in rows:
		for i in range(r * cols, mini(cells.size(), (r + 1) * cols)):
			var c: Dictionary = cells[i]
			var u: Rect2i = crops[i]
			var cell := Image.create(cw, int(rh[r]), false, Image.FORMAT_RGBA8)
			cell.fill(GROUND)
			var dst := Vector2i((cw - u.size.x) / 2, int(rh[r]) - pad - u.size.y)
			if bool(opt.get("grid", false)) and c.has("pivot"):
				_grid(cell, Vector2(c.pivot) - Vector2(u.position) + Vector2(dst))
			cell.blend_rect(c.img, u, dst)
			if bool(c.get("figure", false)) and c.has("pivot"):
				var fp: Vector2i = Vector2i(Vector2(c.pivot) - Vector2(u.position)) + dst
				var at := Vector2i(mini(cw - 10, dst.x + u.size.x + 9), clampi(fp.y + 10, 30, int(rh[r]) - 3)) - Vector2i(fig.pivot)
				cell.blend_rect(fig.img, Rect2i(Vector2i.ZERO, (fig.img as Image).get_size()), at)
			cell.resize(cw * zoom, int(rh[r]) * zoom, Image.INTERPOLATE_NEAREST)
			var x := 4 + (i - r * cols) * (cw * zoom + 4)
			out.blit_rect(cell, Rect2i(Vector2i.ZERO, cell.get_size()), Vector2i(x, y))
			text(out, String(c.label), x + 4, y + int(rh[r]) * zoom + 3, TEXT, 2)
			if c.has("sub"):
				text(out, String(c.sub), x + 4, y + int(rh[r]) * zoom + 18, TEXT_DIM, 2)
		y += int(rh[r]) * zoom + lab + 4
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	out.save_png(path)
	return out


## Faint 64x32 tile lattice around the pivot (the pivot is a tile corner).
static func _grid(cell: Image, o: Vector2) -> void:
	for i in range(-8, 9):
		for s in [1.0, -1.0]:
			var a := o + Vector2(i * 32.0 * s - 400.0, i * 16.0 - 200.0 * s)
			var b := o + Vector2(i * 32.0 * s + 400.0, i * 16.0 + 200.0 * s)
			var n := 400
			for k in n + 1:
				var p := a.lerp(b, float(k) / n)
				var x := int(floor(p.x))
				var yy := int(floor(p.y))
				if x >= 0 and yy >= 0 and x < cell.get_width() and yy < cell.get_height():
					cell.set_pixel(x, yy, GRID)
