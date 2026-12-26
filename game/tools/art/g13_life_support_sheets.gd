extends "res://tools/art/g13_life_sheets.gd"
## Design sheets of the life support floor and the commons (same driver as the first three floors; other states and texts):
##   godot --headless --path . -s tools/art/g13_life_support_sheets.gd -- --module=support --out=docs/g13/life/life_support
##   ... --module=commons --out=docs/g13/life/commons   [--quick] [--frames=<dir>] [--still=<state>:<stage> --png=<file>]
## The states and their captions come from the floor's spec ("states": [[state, stage, caption], ...]).


func _init() -> void:
	var still := ""
	var png := ""
	var module := ""
	for arg in OS.get_cmdline_user_args():
		if String(arg).begins_with("--still="):
			still = String(arg).substr(8)
		elif String(arg).begins_with("--png="):
			png = String(arg).substr(6)
		elif String(arg).begins_with("--module="):
			module = String(arg).substr(9)
	if still == "":
		super._init()
		return
	var scr: GDScript = load("res://tools/art/g13_life_%s.gd" % module)
	if scr == null or not scr.can_instantiate():
		print("module does not load: ", module)
		quit(1)
		return
	spec = scr.spec()
	K.set_canvas(spec)
	K._load_art()
	for one in still.split(","):
		var p := one.split(":")
		var img := _render(p[0], int(p[1]), 0.3 if p[0] != "work" else float(spec.key)).get_region(K.CROP)
		img.save_png(png.replace("%", "%s_%s" % [p[0], p[1]]))
	quit()


func _states(dir: String) -> void:
	var crop: Rect2i = K.CROP
	var list: Array = spec.states
	var w := crop.size.x / 2
	var h := crop.size.y / 2
	var rows := int(ceil(list.size() / 2.0))
	var out := _page(w * 2 + 32, 58 + rows * (h + 24) + 8)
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
