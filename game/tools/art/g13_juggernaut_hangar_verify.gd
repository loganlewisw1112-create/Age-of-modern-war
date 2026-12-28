extends SceneTree
## Checks the g13_juggernaut_hangar art group: every rotation x state x tier has a day strip (8 frames) and a night
## strip (4 frames) of fw x frames by fh with a same-size mask; damaged day + night strips per rotation and tier;
## build_0..2 per rotation; built / damaged aliases; an icon. Prints "G13_HVERIFY PASS" or "G13_HVERIFY FAIL n=<count>".
##   godot --headless --path . -s tools/art/g13_juggernaut_hangar_verify.gd
const ROOT := "res://assets/art/g13_juggernaut_hangar/"
const ID := "a_juggernaut_hangar"
const STATES := ["idle", "research", "asm1", "asm2", "asm3", "doors", "repair", "damaged"]
var fails := 0


func _ok(c: bool, msg: String) -> void:
	if not c:
		fails += 1
		print("FAIL ", msg)


func _img(rel: String) -> Image:
	return Image.load_from_file(ProjectSettings.globalize_path(ROOT + rel))


func _init() -> void:
	var man = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "manifest.json"))
	_ok(man is Dictionary and (man.get("composites", {}) as Dictionary).has(ID), "manifest + entry")
	if fails > 0:
		print("G13_HVERIFY FAIL n=%d" % fails)
		quit(1)
		return
	var e: Dictionary = man.composites[ID]
	var fw := int(e.fw)
	var fh := int(e.fh)
	var n := 0
	for r in 4:
		for t in [1, 2, 3]:
			for s: String in STATES:
				for night in [false, true]:
					var nm := "rot_%d_%s_t%d%s" % [r, s, t, "_night" if night else ""]
					var st = (e.states as Dictionary).get(nm)
					var want := 4 if night else 8
					_ok(st is Dictionary and int(st.frames) == want, "%s frames %d" % [nm, want])
					if st is Dictionary:
						var im := _img(String(st.file))
						var mk := _img(String(st.mask))
						_ok(im != null and im.get_size() == Vector2i(fw * want, fh), "%s strip size" % nm)
						_ok(mk != null and im != null and mk.get_size() == im.get_size(), "%s mask size" % nm)
					n += 1
		for b in 3:
			var nm2 := "rot_%d_build_%d" % [r, b]
			var sb = (e.states as Dictionary).get(nm2)
			_ok(sb is Dictionary and _img(String(sb.file)) != null and _img(String(sb.mask)) != null, nm2)
	_ok((e.states as Dictionary).has("built") and (e.states as Dictionary).has("damaged"), "built / damaged aliases")
	_ok(_img(String(man.icons.get(ID, ""))) != null, "icon")
	_ok(int(e.footprint[0]) == 12 and int(e.footprint[1]) == 9, "footprint 12 x 9")
	print("G13_HVERIFY composite %s cell=%dx%d strips=%d" % [ID, fw, fh, n])
	print("G13_HVERIFY PASS" if fails == 0 else "G13_HVERIFY FAIL n=%d" % fails)
	quit(0 if fails == 0 else 1)
