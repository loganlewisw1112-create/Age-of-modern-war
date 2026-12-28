extends SceneTree
## Checks the g13_juggernaut art group (res://assets/art/g13_juggernaut/): every unit sheet has 8 facings, sheet = fw x frames
## by fh x 8, mask the same size, @2x exactly twice the size with its mask, a wreck, an icon, air shadows for the Anvil,
## frames 24..256 px (tests/test_art_g3b limit); every building has 4 rotations x built / damaged / build_0..2 with
## masks and an icon; the one-piece facility (manifest.composites) has 4 rotations x 4 pad variants x built / damaged
## with masks, comes with 2 Anvils, and has an icon. Prints one line per entry and "G13_JVERIFY PASS" or "G13_JVERIFY FAIL n=<count>".
##   godot --headless --path . -s tools/art/g13_juggernaut_verify.gd
const ROOT := "res://assets/art/g13_juggernaut/"
var fails := 0


func _ok(c: bool, msg: String) -> void:
	if not c:
		fails += 1
		print("FAIL ", msg)


func _img(rel: String) -> Image:
	var im := Image.load_from_file(ProjectSettings.globalize_path(ROOT + rel))
	return im


func _init() -> void:
	var man = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "manifest.json"))
	_ok(man is Dictionary, "manifest loads")
	if not (man is Dictionary):
		print("G13_JVERIFY FAIL n=%d" % fails)
		quit(1)
		return
	for id in (man.get("vehicles", {}) as Dictionary):
		var e: Dictionary = man.vehicles[id]
		var n: int = (e.frames as Array).size()
		var fw := int(e.fw)
		var fh := int(e.fh)
		var im := _img(String(e.file))
		var mk := _img(String(e.mask))
		_ok(int(e.facings) == 8, "%s 8 facings" % id)
		_ok(im != null and im.get_size() == Vector2i(fw * n, fh * 8), "%s sheet size" % id)
		_ok(mk != null and im != null and mk.get_size() == im.get_size(), "%s mask size" % id)
		_ok(fw >= 24 and fw <= 256 and fh >= 24 and fh <= 256, "%s frame %dx%d within 24..256" % [id, fw, fh])
		var hd: Dictionary = e.get("hd", {})
		var hi := _img(String(hd.get("file", "")))
		var hm := _img(String(hd.get("mask", "")))
		_ok(hi != null and im != null and hi.get_size() == im.get_size() * 2, "%s @2x size" % id)
		_ok(hm != null and hi != null and hm.get_size() == hi.get_size(), "%s @2x mask" % id)
		_ok((man.get("vehicle_wrecks", {}) as Dictionary).has(id) and _img(String(man.vehicle_wrecks[id].file)) != null, "%s wreck" % id)
		_ok(_img(String(man.icons.get(id, ""))) != null, "%s icon" % id)
		if bool(e.get("air", false)):
			_ok(_img(String(e.shadow.file)) != null and _img(String(e.shadow_sheet.file)) != null, "%s air shadows" % id)
		var a61: Dictionary = e.get("anim61", {})
		for st in ["idle12", "move12", "fire12", "reload12", "brace12", "crouch12", "board12", "ml12", "mlr12", "pods12", "ciws12", "stomp12"]:
			var ns: Array = a61.get(st, [])
			_ok(ns.size() > 0, "%s anim61 %s" % [id, st])
			for nm in ns:
				_ok((e.frames as Array).has(nm), "%s %s frame %s in sheet" % [id, st, nm])
		_ok((a61.get("move", []) as Array).size() == 6, "%s walk selector walk_0..5" % id)
		_ok(e.has("juggernaut13"), "%s juggernaut13 block" % id)
		print("G13_JVERIFY unit %s cell=%dx%d frames=%d" % [id, fw, fh, n])
	for id in (man.get("buildings", {}) as Dictionary):
		var e: Dictionary = man.buildings[id]
		for r in 4:
			for s in ["", "_damaged", "_build_0", "_build_1", "_build_2"]:
				var st = (e.states as Dictionary).get("rot_%d%s" % [r, s])
				_ok(st is Dictionary and _img(String(st.file)) != null and _img(String(st.mask)) != null, "%s rot_%d%s" % [id, r, s])
		_ok(_img(String(man.icons.get(id, ""))) != null, "%s icon" % id)
		print("G13_JVERIFY building %s size=%d cell=%dx%d" % [id, int(e.size), int(e.fw), int(e.fh)])
	for id in (man.get("composites", {}) as Dictionary):
		var e: Dictionary = man.composites[id]
		var n := 0
		for r in 4:
			for v in ["", "_away1", "_away2", "_empty"]:
				for s in ["", "_damaged"]:
					var st = (e.states as Dictionary).get("rot_%d%s%s" % [r, v, s])
					_ok(st is Dictionary and _img(String(st.file)) != null and _img(String(st.mask)) != null, "%s rot_%d%s%s" % [id, r, v, s])
					n += 1
		_ok((e.get("comes_with", []) as Array).size() == 2, "%s comes with 2 Anvils" % id)
		_ok(_img(String(man.icons.get(id, ""))) != null, "%s icon" % id)
		print("G13_JVERIFY composite %s footprint=%s cell=%dx%d states=%d" % [id, str(e.footprint), int(e.fw), int(e.fh), n])
	print("G13_JVERIFY PASS" if fails == 0 else "G13_JVERIFY FAIL n=%d" % fails)
	quit(0 if fails == 0 else 1)
