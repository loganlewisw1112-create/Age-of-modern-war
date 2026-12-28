extends SceneTree
## G13 UGV fleet look check: every variant at two facings, braced, and with both tier-3 kits, true scale, on one
## contact sheet (with the 1.8 m soldier for scale).
##   godot --headless --path . -s tools/art/g13_ugv_preview.gd -- --out=<png> [--zoom=3] [--ids=a,b]
const U = preload("res://tools/art/g13_ugv_models.gd")
const L = preload("res://tools/art/g12_lib.gd")
const V7 = preload("res://tools/art/g7_cn_vehicles.gd")
const SH = preload("res://tools/art/g13_ugv_sheet.gd")
const H6 = preload("res://tools/art/g6_lib.gd")


func _init() -> void:
	var args := {}
	for s in OS.get_cmdline_user_args():
		var t := String(s).trim_prefix("--")
		var i := t.find("=")
		args[t if i < 0 else t.substr(0, i)] = "" if i < 0 else t.substr(i + 1)
	var out := String(args.get("out", "/tmp/ugv_preview.png"))
	var ids: Array = U.IDS if not args.has("ids") else Array(String(args.ids).split(","))
	var cells: Array = []
	var t0 := Time.get_ticks_msec()
	for id in ids:
		for spec in [[1, {}, "idle"], [5, {"D": 0.3, "bob": 0.25}, "move"], [3, {"brace": 1.0, "elev": 0.25}, "brace"], [1, {"ow": true, "oa": true, "flash": 1.5, "rec": 1.0}, "t3 kits+fire"]]:
			var a: Dictionary = spec[1]
			var r: int = spec[0]
			var c: Array = SH.cell(id, r, a, 1)
			var cd: Array = SH.CANVAS[U.hull_of(id)]
			cells.append({"img": H6.tint(c[0], c[1], L.TEAM), "pivot": cd[2], "label": U.NAMES[id], "sub": "row %d %s" % [r, spec[2]], "figure": true})
	var dt := Time.get_ticks_msec() - t0
	L.sheet(cells, 4, int(args.get("zoom", "2")), "G13 UGV FLEET - LOOK CHECK", out, {"grid": true})
	print("G13_UGV_PREVIEW %d cells %d ms -> %s" % [cells.size(), dt, out])
	quit()
