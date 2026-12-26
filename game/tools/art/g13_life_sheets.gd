extends SceneTree
## LIFE-R1 design sheets (g13_life_{water,medicine,hydro}.gd). One process, one module:
##   godot --headless --path . -s tools/art/g13_life_sheets.gd -- --module=water [--quick] [--out=<dir>]
##   godot --headless --path . -s tools/art/g13_life_sheets.gd -- --compare
## Writes docs/g13/life/<module>/{floor,machines,cycle,states}.png. --quick writes only floor.png.
const K = preload("res://tools/art/g13_life_kit.gd")
const L = preload("res://tools/art/g12_lib.gd")

const BG := Color8(22, 24, 24)
const AMBER := Color8(227, 168, 58)
const CYCLE_PH := [0.02, 0.14, 0.3, 0.44, 0.55, 0.68, 0.76, 0.9]

var spec: Dictionary
var raw := ""
var cache := {}
var last_labels: Array = []
var only: Array = []


func _init() -> void:
	var module := ""
	var out := ""
	var quick := false
	var compare := false
	var frames := ""
	for arg in OS.get_cmdline_user_args():
		var s := String(arg)
		if s.begins_with("--module="):
			module = s.substr(9)
		elif s.begins_with("--out="):
			out = s.substr(6)
		elif s.begins_with("--raw="):
			raw = s.substr(6)
		elif s.begins_with("--frames="):
			frames = s.substr(9)
		elif s.begins_with("--only="):
			only = Array(s.substr(7).split(","))
		elif s == "--quick":
			quick = true
		elif s == "--compare":
			compare = true
	if compare:
		_compare()
		quit()
		return
	var dir := out if out != "" else ProjectSettings.globalize_path("res://docs/g13/life/" + module)
	DirAccess.make_dir_recursive_absolute(dir)
	spec = load("res://tools/art/g13_life_%s.gd" % module).spec()
	K.set_canvas(spec)
	K._load_art()
	if frames != "":
		_frames(frames)
		quit()
		return
	_floor(dir)
	if not quick:
		_machines(dir)
		_cycle(dir)
		_states(dir)
	quit()


## ph = machine phase of a still; wph = worker phase (< 0: the same moment, ph / loops).
func _render(state: String, stage: int, ph: float, wph := -1.0) -> Image:
	if wph < 0.0:
		wph = ph * 6.0 / _worker_s()
	var key := "%s/%d/%.3f/%.4f" % [state, stage, ph, wph]
	if cache.has(key):
		return cache[key]
	var r: Dictionary = K.compose(spec, state, stage, ph, wph)
	cache[key] = r.img
	last_labels = r.labels
	print("LIFE rendered %s" % key)
	return r.img


func _worker_s() -> float:
	return float(spec.get("worker_s", 6.0))


## A moment at worker phase wph; the machines run _worker_s / 6 times under it.
func _moment(wph: float) -> Image:
	return _render("work", 4, fposmod(wph * _worker_s() / 6.0, 1.0), wph)


## Crop of size px centred on a tile point (z metres), enlarged by k.
func _crop(img: Image, at: Array, size: Array, k: int) -> Image:
	var c := K.iso(float(at[0]), float(at[1]), float(at[2]) * 9.8)
	var sz := Vector2i(int(size[0]), int(size[1]))
	var p := Vector2i(int(c.x) - sz.x / 2, int(c.y) - sz.y / 2)
	p.x = clampi(p.x, 0, K.CW - sz.x)
	p.y = clampi(p.y, 0, K.CH - sz.y)
	var im := img.get_region(Rect2i(p, sz))
	im.resize(sz.x * k, sz.y * k, Image.INTERPOLATE_NEAREST)
	return im


static func _paste(out: Image, im: Image, x: int, y: int) -> void:
	out.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(x, y))


static func _page(w: int, h: int) -> Image:
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	out.fill(BG)
	return out


static func _badge(img: Image, n: int, c: Vector2i) -> void:
	var s := str(n)
	var wdt := 7 + 8 * s.length()
	var r := Rect2i(c.x - wdt / 2, c.y - 8, wdt, 17)
	img.fill_rect(r.grow(1), Color8(20, 20, 18))
	img.fill_rect(r, AMBER)
	L.text(img, s, r.position.x + 4, r.position.y + 4, Color8(20, 20, 18), 2)


func _title(out: Image, t: String, sub := "") -> void:
	L.text(out, t, 14, 12, AMBER, 3)
	if sub != "":
		L.text(out, sub, 14, 36, L.TEXT_DIM, 2)


## The whole floor at game scale with numbered labels and the process in steps.
func _floor(dir: String) -> void:
	var key := float(spec.get("key", 0.3))
	cache.clear()
	var img := _render("work", 4, key)
	var labels: Array = last_labels
	var crop: Rect2i = K.CROP
	var still := img.get_region(crop)
	still.save_png(dir.path_join("floor_plain.png"))
	for lb in labels:
		var at: Array = lb.at
		_badge(still, int(lb.n), Vector2i(K.iso(float(at[0]), float(at[1]), float(at[2]) * 9.8) - Vector2(crop.position)))
	var steps: Array = spec.get("steps", [])
	var rows := int(ceil(labels.size() / 2.0))
	var out := _page(crop.size.x + 24, 70 + crop.size.y + rows * 16 + 30 + steps.size() * 16 + 20)
	_title(out, "G13 LIFE - " + String(spec.name), String(spec.sub))
	_paste(out, still, 12, 58)
	var y := 58 + crop.size.y + 8
	for i in labels.size():
		var lb: Dictionary = labels[i]
		L.text(out, "%d  %s" % [int(lb.n), String(lb.text)], 20 + (i / maxi(1, rows)) * 884, y + (i % maxi(1, rows)) * 16, L.TEXT, 2)
	y += rows * 16 + 14
	L.text(out, "HOW IT WORKS", 14, y, AMBER, 2)
	for i in steps.size():
		L.text(out, "%d  %s" % [i + 1, steps[i]], 20, y + 18 + i * 16, L.TEXT, 2)
	out.save_png(dir.path_join("floor.png"))
	print("LIFE sheet floor %s" % str(out.get_size()))


func _machines(dir: String) -> void:
	var img := _render("work", 4, float(spec.get("key", 0.3)))
	var list: Array = spec.machines
	var x := 12
	var y := 58
	var row_h := 0
	var out := _page(1784, 3000)
	_title(out, "G13 LIFE - " + String(spec.name), "MAIN MACHINES AT 3X")
	for m in list:
		var im := _crop(img, m.at, m.size, 3)
		if x + im.get_width() > 1772:
			x = 12
			y += row_h + 14
			row_h = 0
		L.text(out, String(m.title), x, y, L.TEXT, 2)
		_paste(out, im, x, y + 16)
		x += im.get_width() + 12
		row_h = maxi(row_h, im.get_height() + 16)
	out = out.get_region(Rect2i(0, 0, 1784, y + row_h + 12))
	out.save_png(dir.path_join("machines.png"))
	print("LIFE sheet machines %s" % str(out.get_size()))


## One row per worker: eight moments of that worker's own loop. The page is as tall as its rows, a row wraps before the
## right edge, so no frame is ever cut.
func _cycle(dir: String) -> void:
	var rows: Array = spec.cycles
	var parts: Array = []
	var total := 58
	for r in rows:
		var k := 3 if int(r.size[0]) <= 130 else 2
		var cw := int(r.size[0]) * k
		var ch := int(r.size[1]) * k
		var cols := mini(8, maxi(1, (1760 + 4) / (cw + 4)))
		cols = 4 if cols >= 4 and cols < 8 else cols
		var lines := int(ceil(8.0 / cols))
		parts.append([k, cw, ch, cols])
		total += 18 + lines * (ch + 4) + 16
	var out := _page(1784, total)
	_title(out, "G13 LIFE - " + String(spec.name), "WORK CYCLES - EIGHT MOMENTS OF EACH WORKER'S LOOP, LEFT TO RIGHT THEN DOWN")
	var y := 58
	var shots := {}
	for n in rows.size():
		var r: Dictionary = rows[n]
		var k: int = parts[n][0]
		var cw: int = parts[n][1]
		var ch: int = parts[n][2]
		var cols: int = parts[n][3]
		var secs := float(r.get("s", _worker_s()))
		L.text(out, "%s  (%d S)" % [String(r.title), int(secs)], 14, y, AMBER, 2)
		y += 18
		for i in CYCLE_PH.size():
			var wph := float(CYCLE_PH[i]) * secs / _worker_s()
			var im := _crop(_moment(wph), r.at, r.size, k)
			var px := 12 + (i % cols) * (cw + 4)
			var py := y + (i / cols) * (ch + 4)
			_paste(out, im, px, py)
			_badge(out, i + 1, Vector2i(px + 14, py + 14))
		y += int(ceil(8.0 / cols)) * (ch + 4) + 16
	out.save_png(dir.path_join("cycle.png"))
	print("LIFE sheet cycle %s" % str(out.get_size()))


func _states(dir: String) -> void:
	var crop: Rect2i = K.CROP
	var list := [["work", 4, "WORKING - LIGHTS AT EVERY MACHINE, GREEN STACK LAMPS, NO SIGN"], ["idle", 4, "IDLE - STORE FULL: WORK LIGHTS OFF, FULL STORE LIT, BARS ON THE MAST BOARD"],
		["power", 4, "NO POWER - DARK, RED EMERGENCY LAMPS, BOLT ON THE MAST BOARD"], ["input", 4, "NO INPUT - AMBER AISLE LIGHTS, SUPPLY EMPTY, STRUCK RING, CREW CHECKING"],
		["damaged", 4, "DAMAGED - RED AISLE LIGHTS, BURST LINE, FIRE, SMOKE, REPAIRS"], ["build", 1, "BUILDING 1 - SET OUT AND CLEARED"],
		["build", 2, "BUILDING 2 - PLINTHS AND SUPPORTS"], ["build", 3, "BUILDING 3 - MACHINES SET, NOT CONNECTED"],
		["nocrew", 4, "NO CREW - LIGHTS DOWN, EVERY POST EMPTY, FIGURE ON THE MAST BOARD"]]
	var w := crop.size.x / 2
	var h := crop.size.y / 2
	var out := _page(w * 2 + 32, 58 + 5 * (h + 24) + 8)
	_title(out, "G13 LIFE - " + String(spec.name), "STATES AND CONSTRUCTION STAGES - HALF SIZE")
	for i in list.size():
		var st: Array = list[i]
		var im := _render(st[0], st[1], 0.3).get_region(crop)
		if raw != "":
			DirAccess.make_dir_recursive_absolute(raw)
			im.save_png(raw.path_join("%s_%d.png" % [st[0], int(st[1])]))
		im.resize(w, h, Image.INTERPOLATE_LANCZOS)
		var px := 12 + (i % 2) * (w + 8)
		var py := 58 + (i / 2) * (h + 24)
		L.text(out, String(st[2]), px, py, AMBER, 2)
		_paste(out, im, px, py + 16)
	out.save_png(dir.path_join("states.png"))
	print("LIFE sheet states %s" % str(out.get_size()))


## The loop of every worker post, cut at game size (8 frames a second); tmp packer makes the GIFs outside Godot. Only the
## crops are rendered (K.crop_frame); --only=<id,id> limits the posts, --check compares frame 0 with the whole floor.
func _frames(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var total := int(round(_worker_s() * 8.0))
	K.LSTATE = "work"
	K.BSTAGE = 4
	var empty := spec.duplicate()
	empty["hall"] = func(_S: Array) -> void: pass
	empty["machines"] = []   # its light pools are laid by crop_frame
	var bg: Image = K.build(empty, 0.0).img
	if OS.get_cmdline_user_args().has("--check"):
		var full := _moment(20.0 / total)
		for r in spec.cycles:
			var a := _crop(full, r.at, r.size, 1)
			var b: Image = K.crop_frame(spec, bg, _rect(r), fposmod(20.0 / total * _worker_s() / 6.0, 1.0), 20.0 / total)
			a.save_png(dir.path_join("check_%s_full.png" % r.id))
			b.save_png(dir.path_join("check_%s_crop.png" % r.id))
			var n := 0
			for y in a.get_height():
				for x in a.get_width():
					if a.get_pixel(x, y).to_html() != b.get_pixel(x, y).to_html():
						n += 1
			print("LIFE check %s: %d of %d pixels differ from the whole floor" % [r.id, n, a.get_width() * a.get_height()])
	for f in total:
		for r in spec.cycles:
			var path := dir.path_join("%s_%03d.png" % [String(r.id), f])
			if (only.is_empty() or only.has(String(r.id))) and f < int(round(float(r.get("s", _worker_s())) * 8.0)) and not FileAccess.file_exists(path):
				K.crop_frame(spec, bg, _rect(r), fposmod(float(f) / total * _worker_s() / 6.0, 1.0), float(f) / total).save_png(path)


func _rect(r: Dictionary) -> Rect2i:
	var c := K.iso(float(r.at[0]), float(r.at[1]), float(r.at[2]) * 9.8)
	var sz := Vector2i(int(r.size[0]), int(r.size[1]))
	return Rect2i(Vector2i(clampi(int(c.x) - sz.x / 2, 0, K.CW - sz.x), clampi(int(c.y) - sz.y / 2, 0, K.CH - sz.y)), sz)


## The three modules beside the approved Storage and Workshop floors, all at game scale.
func _compare() -> void:
	var names := [["APPROVED: STORAGE FLOOR (G13 FULL FLOOR)", "res://tools/art/g13_floor_storage.gd", ""],
		["APPROVED: VEHICLE WORKSHOP FLOOR (G13 FULL FLOOR)", "res://tools/art/g13_floor_workshop.gd", ""],
		["WATER TREATMENT", "", "water"], ["MEDICINE PRODUCTION", "", "medicine"], ["HYDROPONICS", "", "hydro"]]
	var shots: Array = []
	for n in names:
		if String(n[1]) != "":
			var sp: Dictionary = load(n[1]).spec()
			K.set_canvas(sp)
			K._load_art()
			var r: Dictionary = K.build(sp, float(sp.key) / float(sp.frames))
			shots.append((r.img as Image).get_region(K.CROP))
		else:
			var im := Image.load_from_file(ProjectSettings.globalize_path("res://docs/g13/life/%s/floor_plain.png" % n[2]))
			im.convert(Image.FORMAT_RGBA8)
			shots.append(im)
	var w: int = shots[0].get_width()
	var h: int = shots[0].get_height()
	var out := _page(w * 2 + 32, 3 * (h + 26) + 50)
	L.text(out, "G13 LIFE - SCALE BESIDE TWO APPROVED FLOORS - ALL AT GAME SCALE", 14, 12, AMBER, 3)
	for i in names.size():
		var px := 12 + (i % 2) * (w + 8)
		var py := 46 + (i / 2) * (h + 26)
		L.text(out, String(names[i][0]), px, py, AMBER, 2)
		_paste(out, shots[i], px, py + 16)
	out.save_png(ProjectSettings.globalize_path("res://docs/g13/life/scale_compare.png"))
	print("LIFE compare %s" % str(out.get_size()))
