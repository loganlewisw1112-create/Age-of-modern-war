extends SceneTree
## G13 slice 6 (DISC-01-R, IND-R1): the small pictures round the finds, for the game: survey marks, surface signs, the two animals' cards, the pallets of the
## two new goods (quartz in big bags, unclassified material in casks), the steel tub the splitter empties into, the heaps the ejector truck leaves, icons.
## Marks, signs and animals are drawn by the approved sheets' own functions (g13_finds.gd, g13_cave_life.gd); pallets, tub, heaps and icons are new.
##   godot --headless --path . -s tools/art/g13_s6_props.gd [-- --sheet=<abs png>]
## Writes assets/art/g13_finds/{mark_*,sign_*,cave_salamander,horseshoe_bat}.png, props/, icons/ and assets/art/g13_ejector/props/, and their manifest entries.
## Art state: ART DIRECTOR PASS PENDING - OWNER REVIEW PENDING.
const F = preload("res://tools/art/g13_finds.gd")
const CL = preload("res://tools/art/g13_cave_life.gd")
const OUT := "res://assets/art/g13_finds/"
const EJ := "res://assets/art/g13_ejector/"
## the rules' name of a find -> the sheet's
const KIND := {"ore_body": "ore", "crystal_body": "coarse", "quartz_vein": "quartz", "void": "void", "cavern": "cavern", "hot_ground": "hot", "cut_stone": "worked", "ribs": "ribs", "plates": "plates"}
## what the surface sign does to the ground under it: [reach in tiles, colour, strength], strongest last
const STAIN := {"ore": [[2.1, Color8(150, 78, 44), 0.75]], "hot": [[2.5, Color8(196, 176, 110), 0.8], [1.5, Color8(230, 200, 70), 0.6]], "cavern": [[1.9, Color8(150, 138, 112), 0.7]],
	"coarse": [[1.8, Color8(136, 122, 96), 0.7]], "quartz": [[1.8, Color8(136, 122, 96), 0.7]]}
const WOOD := Color8(150, 116, 74)
const BAG := Color8(226, 226, 216)
const CASKC := Color8(222, 184, 40)
const ROCK := [Color8(122, 114, 104), Color8(106, 98, 90), Color8(136, 128, 116), Color8(94, 88, 82)]
const GOOD := {"ore_body": [Color8(140, 70, 42), Color8(168, 88, 48), Color8(112, 58, 40)], "crystal_body": [Color8(222, 178, 160), Color8(232, 218, 206), Color8(150, 130, 124)],
	"quartz_vein": [Color8(236, 238, 232), Color8(210, 214, 210), Color8(150, 144, 134)]}
var _sheet: Array = []


func _initialize() -> void:
	F.INGAME = true
	for d in [OUT + "props/", OUT + "icons/", EJ + "props/"]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(d))
	var man := {"marks": {}, "signs": {}, "cards": {}, "props": {}, "icons": {}}
	_marks(man)
	_signs(man)
	_cards(man)
	_props(man)
	_icons(man)
	_merge(OUT, man)
	_merge(EJ, {"props": _heaps()})
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--sheet="):
			_contact(String(a).substr(8))
	print("S6PROPS pictures=%d" % _sheet.size())
	quit()


# ------------------------------------------------------------------ helpers
func _begin(cw: int, ch: int, org: Vector2) -> void:
	F.CW = cw
	F.CH = ch
	F.ORG = org
	F._T = F.M.pose(org, 0.0)


func _shot(draw: Callable, shadow := true) -> Image:
	var S: Array = []
	draw.call(S)
	return F._render(S, shadow, 3)


## The frames cut to what is drawn in any of them, laid in a grid. Returns the manifest entry; `at` = the pixel of the frame that stands on the place.
func _save(imgs: Array, dir: String, name: String, org: Vector2, hz := 0, cols := 6) -> Dictionary:
	var r := Rect2i()
	for im in imgs:
		var u: Rect2i = (im as Image).get_used_rect()
		r = u if r.size.x == 0 else (r if u.size.x == 0 else r.merge(u))
	cols = mini(cols, imgs.size())
	var rows := int(ceil(imgs.size() / float(cols)))
	var out := Image.create(r.size.x * cols, r.size.y * rows, false, Image.FORMAT_RGBA8)
	for i in imgs.size():
		out.blit_rect(imgs[i], r, Vector2i((i % cols) * r.size.x, (i / cols) * r.size.y))
	out.save_png(ProjectSettings.globalize_path(dir + name + ".png"))
	_sheet.append([name, imgs[0].get_region(r)])
	var e := {"file": name + ".png", "size": [r.size.x, r.size.y], "at": [int(org.x) - r.position.x, int(org.y) - r.position.y]}
	if imgs.size() > 1:
		e.merge({"frames": imgs.size(), "cols": cols, "hz": hz})
	return e


func _merge(dir: String, add: Dictionary) -> void:
	var p := dir + "manifest.json"
	var m: Dictionary = {}
	if FileAccess.file_exists(p):
		m = _ints(JSON.parse_string(FileAccess.get_file_as_string(p)))
	for k in add:
		m[k] = add[k]
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(JSON.stringify(m, "\t"))
	f.close()


func _ints(v):
	if v is Dictionary:
		for k in v:
			v[k] = _ints(v[k])
	elif v is Array:
		for i in v.size():
			v[i] = _ints(v[i])
	elif v is float and v == floorf(v):
		return int(v)
	return v


# ------------------------------------------------------------------ marks, signs, animals
func _marks(man: Dictionary) -> void:
	_begin(200, 120, Vector2(100, 60))
	var ring := func(S: Array, k: String, st: int) -> void: F.survey_mark(F.M.part(S, 1), 0.0, 0.0, k, st, 0.0, 1.15)
	man.marks["unknown"] = _save([_shot(ring.bind("void", 0), false)], OUT, "mark_unknown", F.ORG)
	man.marks["tentative"] = _save([_shot(ring.bind("void", 1), false)], OUT, "mark_tentative", F.ORG)
	man.marks["supported"] = _save([_shot(func(S: Array) -> void:
		var pt: Dictionary = F.M.part(S, 1)
		for i in 24:
			for k in [1.15, 1.2]:
				F.ln(pt, Vector3(k * cos(TAU * i / 24.0), k * sin(TAU * i / 24.0), 0.0), Vector3(k * cos(TAU * (i + 1) / 24.0), k * sin(TAU * (i + 1) / 24.0), 0.0), Color8(120, 226, 150)), false)], OUT, "mark_supported", F.ORG)
	for id in KIND:
		man.marks["tentative_" + id] = _save([_shot(ring.bind(KIND[id], 1), false)], OUT, "mark_tentative_" + id, F.ORG)
		man.marks["supported_" + id] = _save([_shot(ring.bind(KIND[id], 2), false)], OUT, "mark_supported_" + id, F.ORG)


func _stain(k: String, org: Vector2) -> Image:
	var img := Image.create(F.CW, F.CH, false, Image.FORMAT_RGBA8)
	for py in img.get_height():
		for px in img.get_width():
			var v := Vector2(px, py) - org
			var tx := v.x / 64.0 + v.y / 32.0
			var ty := v.y / 32.0 - v.x / 64.0
			var n: float = F.P.vnoise(tx * 40.0, ty * 40.0, 30.0, 5) * 0.6 + F.P.vnoise(tx * 40.0, ty * 40.0, 9.0, 8) * 0.4
			var d := Vector2(tx - 3.0, ty - 3.0).length()
			var c := Color(0, 0, 0, 0)
			for s in STAIN.get(k, []):
				var dn: float = d + n * (0.4 if k == "cavern" else 1.0)
				if dn < s[0]:
					var a: float = s[2] * clampf((float(s[0]) - dn) / 0.25, 0.35, 1.0)
					c = Color(s[1].r, s[1].g, s[1].b, a) if c.a == 0.0 else c.blend(Color(s[1].r, s[1].g, s[1].b, a))
			match k:
				"void":
					if d < 2.0:
						c = Color(0.05, 0.05, 0.03, 0.4 * (1.0 - d / 2.0) + (0.3 if fposmod(d * 2.6, 1.0) < 0.14 else 0.0))
				"plates":
					if d < 1.9:
						c = Color(Color8(196, 206, 206), 0.5)
				"ribs":
					if d > 1.35 and d < 1.6:
						c = Color(Color8(140, 134, 110), 0.55)
			if c.a > 0.0:
				var g: float = 0.09 if F.P.hn(px, py, 3) > 0.86 else (-0.1 if F.P.hn(px, py, 4) > 0.9 else 0.0)
				var q := c.lightened(g) if g > 0.0 else c.darkened(-g)
				img.set_pixel(px, py, Color(q.r, q.g, q.b, c.a))
	return img


func _signs(man: Dictionary) -> void:
	for id in KIND:
		var k: String = KIND[id]
		_begin(400, 300, Vector2(200, 80))
		F.KIND = k
		var ground := _stain(k, F.ORG)
		var imgs: Array = []
		var nf := 12 if k == "hot" else 1
		for i in nf:
			F.PH = i / (3.0 * nf)      # the steam runs three times round in one PH
			var im: Image = ground.duplicate()
			im.blend_rect(_shot(F._surface), Rect2i(0, 0, F.CW, F.CH), Vector2i.ZERO)
			imgs.append(im)
		F.PH = 0.0
		man.signs[id] = _save(imgs, OUT, "sign_" + id, F.iso(3.0, 3.0), 6 if nf > 1 else 0, 4)


func _cards(man: Dictionary) -> void:
	var sal: Array = []
	var bat: Array = []
	for i in 12:
		var a = F.P.Canvas.new(380, 220)
		CL.salamander(a, Vector2(330, 110), 0.0, 1100.0, i / 12.0, 1.0, 1.0)
		CL.C.selout(a)
		sal.append(a.img)
		var b = F.P.Canvas.new(240, 280)
		CL.bat(b, Vector2(120, 145), 540.0, i / 12.0)
		CL.C.selout(b)
		bat.append(b.img)
	man.cards["cave_salamander"] = _save(sal, OUT, "cave_salamander", Vector2.ZERO, 8, 4)
	man.cards["horseshoe_bat"] = _save(bat, OUT, "horseshoe_bat", Vector2.ZERO, 12, 4)


# ------------------------------------------------------------------ goods. Lengths in tiles (4 m), heights in metres; `k` blows a model up for an icon.
func _deck(pt: Dictionary, k: float) -> void:
	for y in [-0.27, 0.0, 0.27]:
		F.bx(pt, -0.3 * k, 0.3 * k, (y - 0.02) * k, (y + 0.02) * k, 0.0, 0.1 * k, WOOD.darkened(0.25))
	for i in 6:
		F.bx(pt, (-0.3 + 0.1 * i + 0.01) * k, (-0.3 + 0.1 * i + 0.09) * k, -0.29 * k, 0.29 * k, 0.1 * k, 0.15 * k, WOOD.darkened(0.06 * (i % 2)))


## One big bag: woven sack, bulging, white sand in the open neck, four lifting loops.
func _bag(pt: Dictionary, x: float, y: float, z: float, k: float) -> void:
	F.bx(pt, x - 0.115 * k, x + 0.115 * k, y - 0.115 * k, y + 0.115 * k, z, z + 0.12 * k, BAG.darkened(0.1))
	F.bx(pt, x - 0.125 * k, x + 0.125 * k, y - 0.125 * k, y + 0.125 * k, z + 0.12 * k, z + 0.75 * k, BAG)
	F.bx(pt, x - 0.11 * k, x + 0.11 * k, y - 0.11 * k, y + 0.11 * k, z + 0.75 * k, z + 0.86 * k, BAG.darkened(0.05))
	F.cz(pt, x, y, z + 0.86 * k, z + 0.98 * k, 0.32 * k, Color8(246, 246, 240), 8, 0.1 * k)
	for c in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
		F.rod(pt, Vector3(x + 0.1 * c[0] * k, y + 0.1 * c[1] * k, z + 0.8 * k), Vector3(x + 0.075 * c[0] * k, y + 0.075 * c[1] * k, z + 1.12 * k), 0.035 * k, Color8(60, 92, 150))


## One cask for unclassified material: the cask truck's in small, thick yellow wall, clamped lid, red straps, no label.
func _cask(pt: Dictionary, x: float, y: float, z: float, k: float) -> void:
	F.cz(pt, x, y, z, z + 0.08 * k, 0.4 * k, F.PLATE.lightened(0.2), 12)
	F.cz(pt, x, y, z + 0.08 * k, z + 0.86 * k, 0.4 * k, CASKC, 12)
	for h in [0.28, 0.6]:
		F.cz(pt, x, y, z + h * k, z + (h + 0.06) * k, 0.43 * k, CASKC.darkened(0.25), 12)
	F.cz(pt, x, y, z + 0.86 * k, z + 1.0 * k, 0.44 * k, CASKC.lightened(0.12), 12)
	F.cz(pt, x, y, z + 1.0 * k, z + 1.06 * k, 0.16 * k, Color8(40, 44, 48), 8)
	for a in [0.4, 1.9]:
		F.rod(pt, Vector3(x + 0.108 * k * cos(a), y + 0.108 * k * sin(a), z + 0.05 * k), Vector3(x + 0.108 * k * cos(a), y + 0.108 * k * sin(a), z + 1.0 * k), 0.04 * k, Color8(190, 44, 36))


func _props(man: Dictionary) -> void:
	var spots := [[-0.145, -0.145], [0.145, -0.145], [-0.145, 0.145], [0.145, 0.145]]
	for g in ["quartz", "exotics"]:
		for n in 5:
			_begin(120, 100, Vector2(60, 60))
			man.props["pallet_%s_%d" % [g, n]] = _save([_shot(func(S: Array) -> void:
				var pt: Dictionary = F.M.part(S, 1)
				_deck(pt, 1.0)
				for i in n:
					if g == "quartz":
						_bag(pt, spots[i][0], spots[i][1], 0.15, 1.0)
					else:
						_cask(pt, spots[i][0], spots[i][1], 0.15, 1.0))], OUT + "props/", "pallet_%s_%d" % [g, n], F.ORG)
	for id in GOOD:      # the tub the splitter unloads into, by what was broken out
		for n in 5:
			_begin(160, 120, Vector2(80, 70))
			man.props["tub_%s_%d" % [id, n]] = _save([_shot(_tub.bind(GOOD[id], n))], OUT + "props/", "tub_%s_%d" % [id, n], F.ORG)


## A steel tub 3.2 x 2.0 x 1.1 m, open on top, with lifting eyes; n of 4 parts full.
func _tub(S: Array, cols: Array, n: int) -> void:
	var pt: Dictionary = F.M.part(S, 1)
	var st := Color8(92, 98, 104)
	F.bx(pt, -0.4, 0.4, -0.25, 0.25, 0.06, 0.12, st.darkened(0.3))
	F.bx(pt, -0.4, 0.4, -0.25, -0.235, 0.1, 1.1, st.darkened(0.1))
	F.bx(pt, -0.4, -0.385, -0.25, 0.25, 0.1, 1.1, st.darkened(0.1))
	if n > 0:
		var top := 0.12 + 0.22 * n
		F.bx(pt, -0.38, 0.38, -0.23, 0.23, 0.12, top, (cols[2] as Color).darkened(0.15))
		var many := 5 + 4 * n
		for i in many:
			var u := (i * 0.618) - floorf(i * 0.618)
			var v := (i * 0.381 + 0.2) - floorf(i * 0.381 + 0.2)
			var r := 0.13 + 0.05 * (i % 3)
			var at := Vector3(-0.31 + 0.62 * u, -0.16 + 0.32 * v, top - 0.05)
			F.shard(pt, at, at + Vector3(0.01, -0.01, r * 2.0 + (0.22 if n == 4 and absf(u - 0.5) < 0.25 else 0.0)), r * 1.6, r * 0.7, cols[i % cols.size()], 5 + i % 3, i * 0.9)
	F.bx(pt, 0.385, 0.4, -0.25, 0.25, 0.1, 1.1, st)
	F.bx(pt, -0.4, 0.4, 0.235, 0.25, 0.1, 1.1, st)
	for x in [-0.2, 0.0, 0.2]:
		F.bx(pt, x - 0.012, x + 0.012, 0.25, 0.265, 0.1, 1.1, st.lightened(0.1))
	F.bx(pt, -0.41, 0.41, 0.235, 0.262, 1.05, 1.15, Color8(214, 150, 40))
	F.bx(pt, 0.385, 0.412, -0.26, 0.26, 1.05, 1.15, Color8(214, 150, 40))


## What the ejector truck leaves behind its gate, growing with the pushes of one load: level 1..4, and 0 = the dust left when it was cleared.
func _heaps() -> Dictionary:
	var out := {}
	for n in 5:
		_begin(200, 130, Vector2(100, 70))
		out["heap_%d" % n] = _save([_shot(func(S: Array) -> void:
			var pt: Dictionary = F.M.part(S, 1)
			var many: int = [14, 16, 26, 38, 52][n]
			var rx: float = [0.42, 0.34, 0.45, 0.55, 0.62][n]
			for i in many:
				var a := i * 2.399
				var q := sqrt((i + 0.5) / many)
				var r: float = 0.05 + 0.02 * (i % 3) if n == 0 else 0.2 + 0.09 * (i % 4)
				var h: float = 0.0 if n == 0 else (0.35 + 0.3 * n) * (1.0 - q * q)
				var at := Vector3(rx * q * cos(a), rx * 0.8 * q * sin(a), maxf(0.0, h - r * 0.5))
				if h > 0.3:      # rock under the outer stones, so nothing floats
					F.cz(pt, at.x, at.y, 0.0, h, r * 1.3, ROCK[(i + 1) % 4].darkened(0.12), 6)
				F.shard(pt, at, at + Vector3(0.012, -0.01, r * 1.5), r * 1.5, r * 0.7, ROCK[i % 4], 5 + i % 3, i * 0.9))], EJ + "props/", "heap_%d" % n, F.ORG)
	return out


# ------------------------------------------------------------------ icons, cut close; the game scales them into its 32 x 32 card
func _icons(man: Dictionary) -> void:
	var draw := {
		"quartz": func(S: Array) -> void:
			var pt: Dictionary = F.M.part(S, 1)
			_bag(pt, 0.0, 0.0, 0.0, 2.0)
			for c in [[0.36, 0.1, 1.5, 0.3], [0.3, 0.3, 0.9, 0.24], [0.46, 0.22, 0.7, 0.2]]:
				F.shard(pt, Vector3(c[0], c[1], 0.0), Vector3(c[0] + 0.03, c[1], c[2]), c[3], c[3] * 0.7, Color8(236, 240, 236), 6, c[0]),
		"exotics": func(S: Array) -> void: _cask(F.M.part(S, 1), 0.0, 0.0, 0.0, 2.2),
		"geolab": func(S: Array) -> void:      # a tray of drill cores and a stone under the lamp
			var pt: Dictionary = F.M.part(S, 1)
			F.bx(pt, -0.4, 0.4, -0.3, 0.3, 0.0, 0.25, WOOD)
			for i in 4:
				F.rod(pt, Vector3(-0.36, -0.22 + 0.147 * i, 0.42), Vector3(0.36, -0.22 + 0.147 * i, 0.42), 0.2, [ROCK[0], GOOD.ore_body[1], GOOD.quartz_vein[0], ROCK[3]][i])
			F.rod(pt, Vector3(-0.38, -0.34, 0.0), Vector3(-0.38, -0.34, 2.2), 0.1, Color8(176, 182, 188))
			F.rod(pt, Vector3(-0.38, -0.34, 2.2), Vector3(0.0, 0.0, 2.0), 0.1, Color8(176, 182, 188))
			F.cz(pt, 0.0, 0.0, 1.75, 2.05, 0.42, Color8(250, 226, 130), 10, 0.2),
		"refinery": func(S: Array) -> void:      # tank, column, pipe
			var pt: Dictionary = F.M.part(S, 1)
			F.cz(pt, -0.16, 0.1, 0.0, 1.5, 1.0, Color8(176, 184, 190), 14)
			F.cz(pt, -0.16, 0.1, 1.5, 1.75, 1.0, Color8(200, 206, 210), 14, 0.3)
			F.cz(pt, -0.16, 0.1, 0.55, 0.75, 1.03, Color8(214, 150, 40), 14)
			F.cz(pt, 0.26, -0.22, 0.0, 2.9, 0.4, Color8(150, 158, 164), 10)
			F.rod(pt, Vector3(-0.16, 0.1, 1.9), Vector3(0.26, -0.22, 2.3), 0.16, Color8(204, 92, 44)),
		"lab": func(S: Array) -> void:      # a glovebox: steel bench, glass front, two dark ports
			var pt: Dictionary = F.M.part(S, 1)
			F.bx(pt, -0.42, 0.42, -0.2, 0.2, 0.0, 0.9, Color8(196, 202, 206))
			F.bx(pt, -0.42, 0.42, -0.2, 0.2, 0.9, 1.9, Color8(130, 178, 200))
			F.bx(pt, -0.42, 0.42, -0.2, 0.2, 1.9, 2.05, Color8(226, 230, 230))
			for x in [-0.2, 0.2]:
				F.bx(pt, x - 0.07, x + 0.07, 0.2, 0.215, 1.1, 1.55, Color8(28, 32, 36)),
	}
	for id in draw:
		_begin(160, 140, Vector2(80, 90))
		man.icons[id] = _save([_shot(draw[id], false)], OUT + "icons/", id, F.ORG).file


## Every picture of this file on the game's ground colour, twice its size, wrapped at 2400 px.
func _contact(path: String) -> void:
	var x := 8
	var y := 8
	var rowh := 0
	var out := Image.create(2400, 3000, false, Image.FORMAT_RGBA8)
	out.fill(Color8(92, 100, 82))
	for s in _sheet:
		var im: Image = (s[1] as Image).duplicate()
		var k := 1 if im.get_width() > 200 else 2
		im.resize(im.get_width() * k, im.get_height() * k, Image.INTERPOLATE_NEAREST)
		if x + im.get_width() + 8 > 2400:
			x = 8
			y += rowh + 12
			rowh = 0
		out.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(x, y))
		x += im.get_width() + 12
		rowh = maxi(rowh, im.get_height())
	out.get_region(Rect2i(0, 0, 2400, y + rowh + 8)).save_png(path)
