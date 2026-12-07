extends SceneTree
## G12 farms: the four new Human A farm buildings side by side, for the owner's review. Field Farm and Greenhouse
## from tools/art/g12_farm_models_a.gd (lane farm12da), Container Grow Lab and Vertical Grow Tower from
## tools/art/g12_farm_models_b.gd (lane farm12db). Sheets only: nothing is written under assets/.
##   godot --headless --path . -s tools/art/g12_farm_overview.gd [-- --out=<dir>]
## Writes to docs/g12/contact/farm/:
##   farm_overview.png  the four buildings at game size on their tile grids with every worker slot filled, a 1.8 m
##     soldier for scale and a Work Crew standing in front of each plot;
##   farm_outlines.png  the four outlines at game size (what stands on the plot, workers left out), so no two look
##     alike.
## Prints "G12_FARM_OVERVIEW n=4 max_overlap=<pair> <iou>". Deterministic.
const L = preload("res://tools/art/g12_lib.gd")
const A = preload("res://tools/art/g12_farm_models_a.gd")
const B = preload("res://tools/art/g12_farm_models_b.gd")

const PAD := 6
const LAB := 36
const GAP := 6
const HEAD := Color8(240, 226, 170)
const EXTRA := {",": 0x0014, "'": 0x2400, ">": 0x4454, "<": 0x1511, "?": 0x7282, "=": 0x0E38, "%": 0x52A5}

## [model file, key, label, tiles, most workers, sheet]
var _list: Array = []
var _dir := "res://docs/g12/contact/farm"
var _font := {}
var _fig := {}


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--out="):
			_dir = String(a).substr(6)
	_font = L.FONT.duplicate()
	_font.merge(EXTRA)
	_fig = L.scale_figure()
	for e: Array in A.LIST:
		_list.append([A, String(e[0]), String(e[1]), int(e[2]), int(e[4]), "SHEET 1"])
	for e: Array in B.LIST:
		_list.append([B, String(e[0]), String(e[1]), int(e[2]), 6 if String(e[0]) == "a_grow_lab" else 2, "SHEET 2"])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_dir))
	_overview()
	_outlines()
	quit()


## The work step each building shows with its full crew (the default "idle" leaves most workers off the job).
const STEP := {"a_field_farm": "harvest", "a_greenhouse": "pick"}
const GLASS_MIX := 0.42


func _build(e: Array, S: Array, T: Dictionary, crew: int, glass := true) -> void:
	var m = e[0]
	var a := {"crew": crew, "glass": glass}
	if crew > 0 and STEP.has(String(e[1])):
		a["step"] = STEP[String(e[1])]
	m.build(String(e[1]), S, T, a)


## The Greenhouse is drawn with and without its glass and the two mixed where they differ, as on sheet 1, so the
## crop and the workers show through the glass.
func _see_through(a: Image, b: Image) -> Image:
	var out := Image.create(a.get_width(), a.get_height(), false, Image.FORMAT_RGBA8)
	for y in a.get_height():
		for x in a.get_width():
			var c1 := a.get_pixel(x, y)
			var c0 := b.get_pixel(x, y)
			if c1.is_equal_approx(c0):
				out.set_pixel(x, y, c1)
			elif c0.a < 0.5:
				out.set_pixel(x, y, Color(c1.r, c1.g, c1.b, maxf(c1.a * 0.55, c0.a)))
			else:
				var m := c0.lerp(c1, GLASS_MIX)
				m.a = maxf(c0.a, c1.a)
				out.set_pixel(x, y, m)
	return out


func _text(img: Image, s: String, x0: int, y0: int, col: Color, k := 2) -> void:
	var x := x0
	for ch in s.to_upper():
		var bits: int = int(_font.get(ch, 0))
		for row in 5:
			for c in 3:
				if (bits >> (14 - (row * 3 + c))) & 1:
					img.fill_rect(Rect2i(x + c * k, y0 + row * k, k, k), col)
		x += 4 * k


func _cell(c: Dictionary) -> Image:
	var im: Image = c.img
	var u := im.get_used_rect().grow(2).intersection(Rect2i(Vector2i.ZERO, im.get_size()))
	var fig := bool(c.get("figure", false))
	var w := u.size.x + 2 * PAD + (16 if fig else 0)
	var h := u.size.y + 2 * PAD
	var cell := Image.create(w, h, false, Image.FORMAT_RGBA8)
	cell.fill(L.GROUND)
	var dst := Vector2i(PAD, PAD)
	if c.has("grid"):
		L._grid(cell, Vector2(c.pivot) - Vector2(u.position) + Vector2(dst) + Vector2(c.grid))
	cell.blend_rect(im, u, dst)
	if fig:
		var fp := Vector2i(Vector2(c.pivot) - Vector2(u.position)) + dst
		var at := Vector2i(w - 13, clampi(fp.y + 8, 28, h - 3)) - Vector2i(_fig.pivot)
		cell.blend_rect(_fig.img, Rect2i(Vector2i.ZERO, (_fig.img as Image).get_size()), at)
	var z := int(c.get("zoom", 2))
	cell.resize(w * z, h * z, Image.INTERPOLATE_NEAREST)
	var lw := maxi(cell.get_width(), maxi(L.text_w(String(c.label)), L.text_w(String(c.get("sub", "")))) + 8)
	var out := Image.create(lw, cell.get_height() + LAB, false, Image.FORMAT_RGBA8)
	out.fill(L.PANEL)
	out.blit_rect(cell, Rect2i(Vector2i.ZERO, cell.get_size()), Vector2i.ZERO)
	_text(out, String(c.label), 4, cell.get_height() + 4, L.TEXT)
	if c.has("sub"):
		_text(out, String(c.sub), 4, cell.get_height() + 19, L.TEXT_DIM)
	return out


func _row(imgs: Array) -> Image:
	var w := GAP
	var h := 0
	for im: Image in imgs:
		w += im.get_width() + GAP
		h = maxi(h, im.get_height())
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	out.fill(L.PANEL)
	var x := GAP
	for im: Image in imgs:
		out.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(x, h - im.get_height()))
		x += im.get_width() + GAP
	return out


func _page(title: String, rows: Array, path: String) -> void:
	var w := 0
	var h := 34
	for e: Array in rows:
		w = maxi(w, (e[1] as Image).get_width())
		h += 22 + (e[1] as Image).get_height() + GAP
	w = maxi(w, L.text_w(title) + 20)
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	out.fill(L.PANEL)
	_text(out, title, 8, 10, L.TEXT)
	var y := 34
	for e: Array in rows:
		_text(out, String(e[0]), 8, y + 4, HEAD)
		y += 22
		var im: Image = e[1]
		out.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(0, y))
		y += im.get_height() + GAP
	out.save_png(ProjectSettings.globalize_path(path))
	print("G12_FARM_OVERVIEW wrote %s (%dx%d)" % [path, w, h])


## The four buildings at game size, every worker slot filled, a Work Crew standing in front of each plot.
func _overview() -> void:
	var cells: Array = []
	var i := 0
	for e: Array in _list:
		var n: int = e[3]
		var half := n * 2.0
		var r := L.render(func(S, T):
			_build(e, S, T, int(e[4]))
			B.crew(S, T, Vector3(half + 1.4, half - 1.0, 0.0), PI * 0.75), 0.0, 620, 520, Vector2(310, 340), 30 + i)
		if String(e[1]) == "a_greenhouse":
			var r0 := L.render(func(S, T):
				_build(e, S, T, int(e[4]), false)
				B.crew(S, T, Vector3(half + 1.4, half - 1.0, 0.0), PI * 0.75), 0.0, 620, 520, Vector2(310, 340), 30 + i)
			r = {"img": _see_through(r.img, r0.img), "pivot": r.pivot}
		cells.append(_cell({"img": r.img, "pivot": r.pivot, "grid": Vector2.ZERO if n % 2 == 0 else Vector2(0, 16),
			"label": "%s - %d X %d TILES (%d M)" % [String(e[2]), n, n, n * 4],
			"sub": "%d WORK CREWS AT WORK (THE MOST IT TAKES). %s" % [int(e[4]), String(e[5])], "zoom": 2, "figure": true}))
		i += 1
	_page("G12 FARMS - THE FOUR NEW HUMAN A FARM BUILDINGS AT GAME SIZE (DESIGN FOR THE OWNER'S REVIEW)",
		[["EVERY WORKER SLOT FILLED. SOLDIER (RIGHT OF EACH) AND A WORK CREW (IN FRONT OF EACH PLOT) FOR SCALE", _row(cells)]],
		_dir.path_join("farm_overview.png"))


## The four outlines at one scale (what stands on the plot: the ground slab and the workers left out), and the
## closest pair.
func _outlines() -> void:
	var cells: Array = []
	var sil: Array = []
	for e: Array in _list:
		var r := L.render(func(S, T):
			var S2: Array = []
			_build(e, S2, T, 0)
			for p in S2:
				if float(p.layer) != 0.0:
					S.append(p), 0.0, 620, 520, Vector2(310, 340), 7, false)
		var s := L.silhouette(r.img)
		sil.append(s)
		cells.append(_cell({"img": s, "label": String(e[2]), "sub": "%d X %d TILES" % [int(e[3]), int(e[3])], "zoom": 2}))
	_page("G12 FARMS - OUTLINES AT GAME SIZE (WHAT STANDS ON THE PLOT, NO WORKERS)",
		[["EVERY FARM BUILDING HAS ITS OWN OUTLINE", _row(cells)]], _dir.path_join("farm_outlines.png"))
	var worst := 0.0
	var pair := ""
	for i in sil.size():
		for j in range(i + 1, sil.size()):
			var v := L.iou(sil[i], sil[j])
			if v > worst:
				worst = v
				pair = "%s/%s" % [String(_list[i][2]).replace(" ", "_"), String(_list[j][2]).replace(" ", "_")]
	print("G12_FARM_OVERVIEW n=%d max_overlap=%s %.2f" % [sil.size(), pair, worst])
