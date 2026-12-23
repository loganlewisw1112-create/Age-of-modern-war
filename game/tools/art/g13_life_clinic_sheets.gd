extends "res://tools/art/g13_life_sheets.gd"
## Sheets of the clinic wing (docs/g13/life/clinic): the wing is composed by g13_life_clinic.gd wing(), so this script replaces
## the render, floor, state and frame steps. --still=<state>:<stage>,... writes 1x pictures only.

const CL = preload("res://tools/art/g13_life_clinic.gd")
const WINGR := Rect2i(232, 104, 292, 236)          # the wing with its walls and the door


func _render(state: String, stage: int, ph: float, wph := -1.0) -> Image:
	CL.canvas()
	if wph < 0.0:
		wph = ph
	var key := "%s%s/%d/%.3f/%.4f" % [CL.SIDE, state, stage, ph, wph]
	if cache.has(key):
		return cache[key]
	var im: Image = CL.wing(spec, state, stage, ph, wph)
	cache[key] = im
	last_labels = CL._labels.duplicate(true)
	return im


func _floor(dir: String) -> void:
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--side="):
			CL.SIDE = String(a).substr(7)
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--still="):
			for one in String(a).substr(8).split(","):
				var p := one.split(":")
				_render(p[0], int(p[1]), 0.3, float(p[2]) if p.size() > 2 else 0.3).save_png(dir.path_join("still_%s%s_%s.png" % ["" if CL.SIDE == "n" else CL.SIDE + "_", p[0], p[1]]))
			return
	var img := _render("work", 4, 0.3)
	var labels: Array = last_labels
	img.save_png(dir.path_join("floor_plain.png"))
	var k := 4
	var big := img.get_region(WINGR)
	big.resize(WINGR.size.x * k, WINGR.size.y * k, Image.INTERPOLATE_NEAREST)
	var w0 := big.get_width()
	var out := _page(w0 + 24 + 560, 58 + big.get_height() + 16 + 12 * spec.steps.size() + 40)
	_title(out, "G13 LIFE - " + String(spec.name), "DUG WING 4 X 3 TILES = 16 X 12 M - 4 X GAME SCALE - DESIGN SHEET, NUMBERS PROVISIONAL")
	_paste(out, big, 12, 58)
	var y := 66
	for l in labels:
		var c: Vector2 = K.iso(float(l.at[0]), float(l.at[1]), float(l.at[2]) * 9.8)
		_badge(out, int(l.n), Vector2i(12 + int((c.x - WINGR.position.x) * k), 58 + int((c.y - WINGR.position.y) * k)))
		_badge(out, int(l.n), Vector2i(w0 + 34, y + 6))
		L.text(out, String(l.text), w0 + 56, y + 2, L.TEXT, 2)
		y += 24
	y += 10
	L.text(out, "GAME SCALE, WITH THE HALL IN FRONT", w0 + 24, y, AMBER, 2)
	var small := img.get_region(Rect2i(110, 70, 540, 380))
	_paste(out, small, w0 + 24, y + 18)
	var yy := 58 + big.get_height() + 12
	for i in spec.steps.size():
		L.text(out, "%d  %s" % [i + 1, spec.steps[i]], 14, yy + 14 * i, L.TEXT, 2)
	out.save_png(dir.path_join("floor.png"))
	_west(dir)
	print("LIFE sheet floor %s" % str(out.get_size()))


## The wing behind the hall's west wall: door on the hall side, everything that must be read on the two walls that face the eye.
func _west(dir: String) -> void:
	CL.SIDE = "w"
	var img := _render("work", 4, 0.3)
	CL.SIDE = "n"
	var big := img.get_region(WINGR)
	big.resize(WINGR.size.x * 4, WINGR.size.y * 4, Image.INTERPOLATE_NEAREST)
	var out := _page(big.get_width() + 24, 58 + big.get_height() + 12)
	_title(out, "G13 LIFE - CLINIC WING BEHIND THE WEST WALL", "SAME ROOM, DOOR AND GREEN CROSS ON THE EAST SIDE - 4 X GAME SCALE")
	_paste(out, big, 12, 58)
	out.save_png(dir.path_join("floor_west.png"))


func _machines(dir: String) -> void:
	var img := _render("work", 4, float(spec.key))
	var list: Array = spec.close
	var k := 7
	var cw := int(list[0].size[0]) * k
	var ch := int(list[0].size[1]) * k
	var out := _page(24 + 2 * (cw + 10), 58 + 2 * (ch + 26))
	_title(out, "G13 LIFE - " + String(spec.name), "FURNITURE AND DEVICES AT 7X")
	for i in list.size():
		var px := 12 + (i % 2) * (cw + 10)
		var py := 58 + (i / 2) * (ch + 26)
		L.text(out, String(list[i].title), px, py, AMBER, 2)
		_paste(out, _crop(img, list[i].at, list[i].size, k), px, py + 16)
	out.save_png(dir.path_join("machines.png"))
	print("LIFE sheet machines %s" % str(out.get_size()))


func _states(dir: String) -> void:
	var list := [["work", 4, "WORKING - BOTH MEDICS TREAT, NO SIGN"], ["idle", 4, "NIGHT - ONE MEDIC AT THE DESK LAMP, MONITORS ON"], ["input", 4, "NO MEDICINE - CABINET EMPTY, STRUCK-OUT VIAL ON THE BOARD"],
		["nocrew", 4, "NO MEDICS - PATIENTS WAIT, PERSON ON THE BOARD"], ["power", 4, "NO POWER - DARK, WORK BY TORCH, BOLT ON THE BOARD"], ["damaged", 4, "DAMAGED - ROCK FALL, FIRE, PATIENTS LED OUT"],
		["build", 1, "BUILDING 1 - DUG, RIBS SET, PLACES MARKED"], ["build", 2, "BUILDING 2 - WALL FRAMES, WATER PIPES"], ["build", 3, "BUILDING 3 - CLAD AND FURNISHED, EMPTY, LIGHTS OFF"]]
	var k := 2
	var wd := WINGR.size.x * k
	var h := WINGR.size.y * k
	var out := _page(3 * (wd + 8) + 16, 58 + 3 * (h + 24) + 8)
	_title(out, "G13 LIFE - " + String(spec.name), "STATES AND CONSTRUCTION STAGES - 2 X GAME SCALE")
	for i in list.size():
		var st: Array = list[i]
		var im := _render(st[0], st[1], 0.3).get_region(WINGR)
		im.resize(wd, h, Image.INTERPOLATE_NEAREST)
		var px := 12 + (i % 3) * (wd + 8)
		var py := 58 + (i / 3) * (h + 24)
		L.text(out, String(st[2]), px, py, AMBER, 2)
		_paste(out, im, px, py + 16)
	out.save_png(dir.path_join("states.png"))
	print("LIFE sheet states %s" % str(out.get_size()))


func _frames(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	CL.canvas()
	var total := int(round(_worker_s() * 8.0))
	K.LSTATE = "work"
	K.BSTAGE = 4
	var bg: Image = CL.ground(4)
	if OS.get_cmdline_user_args().has("--check"):
		var a: Image = _render("work", 4, 20.0 / total, 20.0 / total).get_region(WINGR)
		var b: Image = K.crop_frame(spec, bg, WINGR, 20.0 / total, 20.0 / total)
		var far := 0
		for y in a.get_height():
			for x in a.get_width():
				if absf(a.get_pixel(x, y).v - b.get_pixel(x, y).v) > 0.06:
					far += 1
		print("LIFE check wing: %d of %d pixels differ visibly from the whole picture" % [far, a.get_width() * a.get_height()])
	for f in total:
		if only.is_empty() or only.has("wing"):
			K.crop_frame(spec, bg, WINGR, float(f) / total, float(f) / total).save_png(dir.path_join("wing_%03d.png" % f))
