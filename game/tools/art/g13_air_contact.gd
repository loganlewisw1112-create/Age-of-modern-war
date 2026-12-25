extends SceneTree
## G13 slice 5 (s5-imp1): contact sheets of the imported air wing art, drawn from the packs through the game's own reader (presentation/art/air_art13.gd).
##   godot --headless --path . -s tools/art/g13_air_contact.gd -- --out=<dir> [--only=wyvern,floors]
## air_<set>.png: the first sequence in every facing with team colour, then the middle frame of every sequence and the effects. floors_<view>.png: key frame, half size.

const Art = preload("res://presentation/art/air_art13.gd")
const GROUND := Color8(122, 118, 96)


func _init() -> void:
	var out := ""
	var only: Array = Art.SETS + ["floors"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		if a.begins_with("--only="):
			only = Array(a.substr(7).split(","))
	var art = Art.new()
	for id in only:
		if id == "floors":
			for v in art._floors().get("views", {}):
				_floor(art.floor_view(v), out.path_join("floor_%s.png" % v))
		elif art.open(id) == "":
			_sheet(art, id, out.path_join("air_%s.png" % id))
	quit()


func _job(art, id: String, sheet: String, group: String, row: int, team := Color.TRANSPARENT) -> Dictionary:
	var p: Dictionary = art.manifest(id).packs["1"]
	var c: Array = p.index[sheet][group][row]
	var out := {}
	Art._work({"kind": "air", "path": art._sets[id].dir + String(p.file), "at": int(c[0]), "len": int(c[1]), "k": 1, "lut": Art._lut(team)}, out)
	return out


func _draw(img: Image, art, id: String, j: Dictionary, i: int, at: Vector2) -> void:
	var p: Dictionary = Art._cut({"tab": j.tab, "k": 1, "tex": null, "sh": null}, i, art.manifest(id))
	if p.sh_src.size.x > 0.0:
		var sh: Image = (j.sh as Image).get_region(p.sh_src)
		sh.convert(Image.FORMAT_RGBA8)
		for y in sh.get_height():
			for x in sh.get_width():
				if sh.get_pixel(x, y).a > 0.0:
					sh.set_pixel(x, y, p.sh_col)
		img.blend_rect(sh, Rect2i(Vector2i.ZERO, sh.get_size()), Vector2i(at + p.sh_at))
	if p.src.size.x > 0.0:
		img.blend_rect(j.img, Rect2i(p.src), Vector2i(at + p.at))


func _sheet(art, id: String, path: String) -> void:
	var m: Dictionary = art.manifest(id)
	var cells: Array = []      # [job, frame in it, cell size, ground point]
	var firsts: Array = [m.sequences.keys()[0]]
	if id == "furies":
		firsts = m.sheets.keys().map(func(s): return m.sequences.keys().filter(func(q): return m.sequences[q].sheet == s)[0])
	for q in firsts:
		var f: Dictionary = art.frame_at(id, q, 0.0)
		for row in int(m.facings):
			cells.append(_cell(art, id, f.sheet, f.frame, row, Color(0.2, 0.4, 0.9)))
	for q in m.sequences:
		var f: Dictionary = art.frame_at(id, q, art.seconds_of(id, q) * 0.5)
		cells.append(_cell(art, id, f.sheet, f.frame, int(m.facings) / 8, Color(0.8, 0.2, 0.15)))
	for x in m.fx:
		for row in m.fx[x].rows.size():
			var d: Dictionary = m.fx[x]
			cells.append([_job(art, id, "fx/" + x, "0", row), int(d.n) / 2, Vector2(d.fw, d.fh), Vector2(d.pivot[0], d.pivot[1])])
	var at := Vector2.ZERO
	var line := 0.0
	var places: Array = []
	for c in cells:
		if at.x + c[2].x > 2400.0:
			at = Vector2(0.0, at.y + line)
			line = 0.0
		places.append(at + c[3])
		at.x += c[2].x
		line = maxf(line, c[2].y)
	var img := Image.create(2400, int(at.y + line), false, Image.FORMAT_RGBA8)
	img.fill(GROUND)
	for i in cells.size():
		_draw(img, art, id, cells[i][0], cells[i][1], places[i])
	img.save_png(path)
	print("AIR_CONTACT ", path.get_file(), " cells=", cells.size(), " size=", img.get_size())


func _cell(art, id: String, sheet: String, frame: String, row: int, team: Color) -> Array:
	var g: Array = art._sets[id].at[sheet + "/" + frame]
	var d: Dictionary = art.manifest(id).sheets[sheet]
	return [_job(art, id, sheet, g[0], row, team if bool(d.team) else Color.TRANSPARENT), int(g[1]), Vector2(d.fw, d.fh), Vector2(d.pivot[0], d.pivot[1])]


func _floor(d: Dictionary, path: String) -> void:
	var img: Image = load("res://tests/test_air_art13.gd").new()._compose(d, int(d.key))
	img.resize(img.get_width() / 2, img.get_height() / 2, Image.INTERPOLATE_LANCZOS)
	img.save_png(path)
	print("AIR_CONTACT ", path.get_file())
