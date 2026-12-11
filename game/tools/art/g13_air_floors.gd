extends SceneTree
## G13 slice 5, air-wing floors round 2: the driver. A floor is a script tools/art/g13_floor_<name>.gd that extends
## the kit (tools/art/g13_floor_kit.gd) and has `static func spec() -> Dictionary`. This renders its loop frames, its
## contact sheet (labelled floor, double-size close-ups, numbered "how it runs" strip) and the cropped preview frames
## that tools/art/g13_floor_gif.py turns into the looping preview.
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=<name> --frames=<a>-<b> [--out=<abs dir>]
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=<name> --frame=<k>
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=<name> --sheet
## Frames go to <out>/frames/<file>_fNN.png (full 1800 x 960); the key frame's labels to <out>/frames/<file>.json;
## the sheet to <out>/<file>_sheet.png. Default out: res://docs/g13/contact/floors.
const K = preload("res://tools/art/g13_floor_kit.gd")
const L = preload("res://tools/art/g12_lib.gd")

const SHEET_BG := Color8(22, 24, 24)
const AMBER := Color8(227, 168, 58)


func _init() -> void:
	var out := String(K.OUT)
	var name := ""
	var a := -1
	var b := -1
	var sheet := false
	for arg in OS.get_cmdline_user_args():
		var s := String(arg)
		if s.begins_with("--out="):
			out = s.substr(6)
		elif s.begins_with("--floor="):
			name = s.substr(8)
		elif s.begins_with("--frame="):
			a = int(s.substr(8))
			b = a
		elif s.begins_with("--frames="):
			var ab := s.substr(9).split("-")
			a = int(ab[0])
			b = int(ab[1])
		elif s == "--sheet":
			sheet = true
	var dir := ProjectSettings.globalize_path(out) if out.begins_with("res://") else out
	DirAccess.make_dir_recursive_absolute(dir.path_join("frames"))
	var scr = load("res://tools/art/g13_floor_%s.gd" % name)
	if scr == null:
		push_error("no floor script for '%s'" % name)
		quit(1)
		return
	var spec: Dictionary = scr.spec()
	K.set_canvas(spec)
	var n := int(spec.get("frames", 24))
	var stem := String(spec.file)
	if a >= 0:
		K._load_art()
		for k in range(a, mini(b, n - 1) + 1):
			var r: Dictionary = K.build(spec, float(k) / float(n))
			(r.img as Image).save_png(dir.path_join("frames/%s_f%02d.png" % [stem, k]))
			if k == int(spec.get("key", 0)):
				var f := FileAccess.open(dir.path_join("frames/%s.json" % stem), FileAccess.WRITE)
				f.store_string(JSON.stringify({"labels": r.labels}))
			print("G13_FLOOR %s frame %d/%d" % [stem, k, n])
	if sheet:
		_sheet(spec, dir)
	quit()


static func _frame(dir: String, stem: String, k: int) -> Image:
	var im := Image.load_from_file(dir.path_join("frames/%s_f%02d.png" % [stem, k]))
	if im == null:
		im = Image.create(K.CW, K.CH, false, Image.FORMAT_RGBA8)
		im.fill(Color8(60, 20, 20))
	im.convert(Image.FORMAT_RGBA8)
	return im


## Source rect of size px centred on a tile point (z metres up), kept inside the frame.
static func _view(at: Array, size: Array) -> Rect2i:
	var c := K.iso(float(at[0]), float(at[1]), float(at[2]) * 9.8 if at.size() > 2 else 0.0)
	var sz := Vector2i(int(size[0]), int(size[1]))
	var p := Vector2i(int(c.x) - sz.x / 2, int(c.y) - sz.y / 2)
	p.x = clampi(p.x, 0, K.CW - sz.x)
	p.y = clampi(p.y, 0, K.CH - sz.y)
	return Rect2i(p, sz)


static func _wrap(s: String, max_w: int, k: int) -> Array:
	var lines: Array = []
	var cur := ""
	for word in s.split(" ", false):
		var t := word if cur == "" else cur + " " + word
		if L.text_w(t, k) > max_w and cur != "":
			lines.append(cur)
			cur = word
		else:
			cur = t
	if cur != "":
		lines.append(cur)
	return lines


static func _badge(img: Image, n: int, c: Vector2i) -> void:
	var s := str(n)
	var wdt := 7 + 4 * s.length()
	var r := Rect2i(c.x - wdt / 2, c.y - 6, wdt, 13)
	img.fill_rect(r.grow(1), Color8(20, 20, 18))
	img.fill_rect(r, AMBER)
	L.text(img, s, r.position.x + 4, r.position.y + 4, Color8(20, 20, 18), 1)


static func _sheet(spec: Dictionary, dir: String) -> void:
	var stem := String(spec.file)
	var key := int(spec.get("key", 0))
	var crop: Rect2i = K.CROP
	var wd := crop.size.x + 24
	var out := Image.create(wd, 9000, false, Image.FORMAT_RGBA8)
	out.fill(SHEET_BG)
	L.text(out, "G13 AIR WING - " + String(spec.name), 14, 12, AMBER, 3)
	L.text(out, String(spec.get("sub", "FIXED 20 X 14 HALL - 4 M TILE - A 1.8 M SOLDIER IS 18 PX - EVERYTHING SHOWN COMES WITH THE FLOOR")), 14, 36, L.TEXT_DIM, 2)
	var y := 58
	# --- the floor as the game shows it, with numbered labels
	var js = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join("frames/%s.json" % stem)))
	var labels: Array = js.labels if js != null else []
	var still := _frame(dir, stem, key).get_region(crop)
	still.save_png(dir.path_join(stem + ".png"))
	for lb in labels:
		var at: Array = lb.at
		var s := K.iso(float(at[0]), float(at[1]), float(at[2]) * 9.8) - Vector2(crop.position)
		_badge(still, int(lb.n), Vector2i(int(s.x), int(s.y)))
	out.blit_rect(still, Rect2i(Vector2i.ZERO, still.get_size()), Vector2i(12, y))
	y += crop.size.y + 8
	var rows := int(ceil(labels.size() / 2.0))
	for i in labels.size():
		var lb: Dictionary = labels[i]
		var txt := "%d  %s" % [int(lb.n), String(lb.text)]
		var col := i / maxi(1, rows)
		L.text(out, txt, 20 + col * 884, y + (i % maxi(1, rows)) * 16, L.TEXT, 1 if L.text_w(txt, 2) > 868 else 2)
	y += rows * 16 + 14
	# --- close-ups at double size
	var ups: Array = spec.get("closeups", [])
	if not ups.is_empty():
		L.text(out, "CLOSE-UPS - DOUBLE SIZE", 14, y, AMBER, 2)
		y += 20
		var x := 12
		var row_h := 0
		for u in ups:
			var r := _view(u.at, u.size)
			var im := _frame(dir, stem, int(u.get("frame", key))).get_region(r)
			im.resize(r.size.x * 2, r.size.y * 2, Image.INTERPOLATE_NEAREST)
			if x + im.get_width() > wd - 12:
				x = 12
				y += row_h + 10
				row_h = 0
			out.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(x, y + 14))
			L.text(out, String(u.title), x, y, L.TEXT, 2 if L.text_w(String(u.title), 2) <= im.get_width() else 1)
			row_h = maxi(row_h, im.get_height() + 14)
			x += im.get_width() + 10
		y += row_h + 14
	# --- how it runs: the numbered strip
	var strip: Array = spec.get("strip", [])
	if not strip.is_empty():
		L.text(out, "HOW IT RUNS", 14, y, AMBER, 2)
		y += 20
		var cols := 4
		var cw := (wd - 24 - (cols - 1) * 8) / cols
		var i := 0
		while i < strip.size():
			var row_h2 := 0
			for c in cols:
				if i + c >= strip.size():
					break
				var st: Dictionary = strip[i + c]
				var size: Array = st.get("size", spec.get("strip_size", [cw, 280]))
				var r2 := _view(st.get("at", spec.get("strip_at", [10, 7, 0])), [mini(int(size[0]), cw), int(size[1])])
				var im2 := _frame(dir, stem, int(st.frame)).get_region(r2)
				var px := 12 + c * (cw + 8)
				out.blit_rect(im2, Rect2i(Vector2i.ZERO, im2.get_size()), Vector2i(px, y))
				_badge(out, i + c + 1, Vector2i(px + 10, y + 9))
				var ty := y + im2.get_height() + 5
				for line in _wrap(String(st.text), cw - 4, 1):
					L.text(out, String(line), px + 2, ty, L.TEXT, 1)
					ty += 8
				row_h2 = maxi(row_h2, ty - y)
			y += row_h2 + 10
			i += cols
	out = out.get_region(Rect2i(0, 0, wd, y + 6))
	out.save_png(dir.path_join(stem + "_sheet.png"))
	print("G13_FLOOR sheet %s %dx%d" % [stem, out.get_width(), out.get_height()])
