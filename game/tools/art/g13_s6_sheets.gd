extends SceneTree
## G13 slice 6: contact sheets and loop strips of the rooms, put together from the shipped files the way a view does (ground, then the layers band by band).
## Also the loop check: how many pixels change from each frame to the next, the last to the first included; a jump stands out from the loop's median.
##   godot --headless --path . -s tools/art/g13_s6_sheets.gd -- --out=<abs dir> [--only=chambers,refinery,geolab]
const T := 16
const ATLAS_W := 2048
const ORDER := ["wallx", "wally", "still", "store", "motion", "crew0", "crew1", "crew2", "crew3", "crew4", "crew5", "fish", "bats"]
const BG := Color8(11, 15, 18)
const KINDS := ["ore_body", "crystal_body", "quartz_vein", "void", "cavern", "hot_ground", "cut_stone", "ribs", "plates"]
var _out := ""


func _initialize() -> void:
	var only: Array = ["chambers", "refinery", "geolab"]
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--out="):
			_out = String(a).substr(6)
		if String(a).begins_with("--only="):
			only = Array(String(a).substr(7).split(","))
	DirAccess.make_dir_recursive_absolute(_out)
	if only.has("chambers"):
		var man := _man("g13_finds")
		var cells: Array = []
		for k in KINDS:
			for l in (["open", "harmed", "dead", "lost"] if k == "cavern" else ["fresh", "open", "worked", "lost"]):
				var row: Dictionary = man.chambers[k].looks.get(l, {})
				cells.append([] if row.is_empty() else [_open("g13_finds", row), 0])
		_grid(cells, 4, "finds_chambers")
		for k in KINDS:
			for l in man.chambers[k].looks:
				var row: Dictionary = man.chambers[k].looks[l]
				if int(row.frames) > 1:
					_loop(_open("g13_finds", row), int(row.frames), "loop_chamber_%s_%s" % [k, l], l == "open" or l == "harmed")
	for r in ["refinery", "geolab"]:
		if not only.has(r):
			continue
		var man := _man("g13_" + r)
		var cells: Array = []
		for l in man.looks:
			cells.append([_open("g13_" + r, man.looks[l]), 0])
		_grid(cells, 2 if r == "geolab" else 4, r + "_states")
		for l in man.looks:
			if int(man.looks[l].frames) > 1:
				_loop(_open("g13_" + r, man.looks[l]), int(man.looks[l].frames), "loop_%s_%s" % [r, l], true)
	quit()


func _man(dir: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/%s/manifest.json" % dir))


func _img(path: String) -> Image:
	var im := Image.load_from_file(ProjectSettings.globalize_path(path))
	im.convert(Image.FORMAT_RGBA8)
	return im


func _open(dir: String, row: Dictionary) -> Dictionary:
	var d := "res://assets/art/%s/" % dir
	return {"name": row.ground, "ground": _img(d + row.ground), "atlas": _img(d + row.atlas),
		"layers": bytes_to_var(FileAccess.get_file_as_bytes(d + row.quads).decompress(int(row.bytes), FileAccess.COMPRESSION_ZSTD))}


func _frame(p: Dictionary, f: int, store := 3) -> Image:
	var img: Image = p.ground.duplicate()
	for b in range(-1, 41):
		for name in ORDER:
			if not p.layers.has(name) or not (p.layers[name].bands as Dictionary).has(b):
				continue
			var fr: Array = p.layers[name].bands[b]
			var q: PackedInt32Array = fr[mini(store, fr.size() - 1) if name == "store" else f % int(p.layers[name].frames)]
			for i in range(0, q.size(), 3):
				img.blend_rect(p.atlas, Rect2i(Vector2i(q[i] % (ATLAS_W / T), q[i] / (ATLAS_W / T)) * T, Vector2i(T, T)), Vector2i(q[i + 1], q[i + 2]) * T)
	return img


func _lay(ims: Array, cols: int, path: String) -> void:
	var cw := 0
	var ch := 0
	for im in ims:
		if im != null:
			cw = maxi(cw, (im as Image).get_width())
			ch = maxi(ch, (im as Image).get_height())
	var sheet := Image.create(cols * (cw + 6), int(ceil(ims.size() / float(cols))) * (ch + 6), false, Image.FORMAT_RGBA8)
	sheet.fill(BG)
	for i in ims.size():
		if ims[i] != null:
			sheet.blend_rect(ims[i], Rect2i(Vector2i.ZERO, (ims[i] as Image).get_size()), Vector2i((i % cols) * (cw + 6) + 3, (i / cols) * (ch + 6) + 3))
	if sheet.get_width() > 2400:
		sheet.resize(2400, int(sheet.get_height() * 2400.0 / sheet.get_width()), Image.INTERPOLATE_LANCZOS)
	sheet.save_png(_out.path_join(path + ".png"))
	print("S6SHEET %s %dx%d" % [path, sheet.get_width(), sheet.get_height()])


func _grid(cells: Array, cols: int, path: String) -> void:
	_lay(cells.map(func(c): return null if c.is_empty() else _frame(c[0], c[1])), cols, path)


## The loop: changed pixels frame to frame, the box in which anything moves, and ten frames of that box.
func _loop(p: Dictionary, n: int, path: String, strip: bool) -> void:
	var ims: Array = []
	for f in n:
		ims.append(_frame(p, f))
	var w: int = ims[0].get_width()
	var box := Rect2i()
	var ch: Array = []
	for f in n:
		var a: PackedInt32Array = (ims[f] as Image).get_data().to_int32_array()
		var b: PackedInt32Array = (ims[(f + 1) % n] as Image).get_data().to_int32_array()
		var c := 0
		for i in a.size():
			if a[i] != b[i]:
				c += 1
				var at := Rect2i(i % w, i / w, 1, 1)
				box = at if box.size.x == 0 else box.merge(at)
		ch.append(c)
	var so := ch.duplicate()
	so.sort()
	var med: int = maxi(1, so[n / 2])
	var worst: int = ch.max()
	print("S6LOOP %s frames=%d median=%d worst=%d at %d (%.1f x) seam=%d still_frames=%d box=%s" % [path, n, med, worst, ch.find(worst), worst / float(med), ch[n - 1], ch.count(0), box])
	if strip and box.size.x > 0:
		var pick: Array = []
		var m := mini(10, n)
		for i in m:
			pick.append((ims[i * n / m] as Image).get_region(box))
		_lay(pick, clampi(2400 / (box.size.x + 6), 1, 5), path)
