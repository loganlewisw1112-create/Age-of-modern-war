extends SceneTree
## Driver for tests/test_reload13.gd, run in its own Godot process: the real main scene, a match torn down and loaded twice,
## a new match, then keys and the switcher. Prints "RELOAD13 <tag> ..." lines and "RELOAD13 DONE fails=N".
## Args after "--": g13 | g12 <temp save path>. Saves only to that path; matches are paused so no replay is kept.

var main: Node
var g13 := true
var tmp := ""
var started := false
var fails := 0
var _responses := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	g13 = args.size() > 0 and args[0] == "g13"
	tmp = args[1] if args.size() > 1 else OS.get_temp_dir().path_join("reload13_driver.sav")
	main = load("res://presentation/main.tscn").instantiate()
	if not g13:
		main._args["understrike-practice"] = "1"   # the G12 practice bunker
	root.add_child(main)


func _process(_d: float) -> bool:
	if started or Engine.get_process_frames() < 30:
		return false
	started = true
	_go()
	return false


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _check(cond: bool, msg: String) -> void:
	if not cond:
		fails += 1
	print("RELOAD13 %s %s" % ["ok  " if cond else "FAIL", msg])


func _cfg() -> Dictionary:
	var cfg := SimWorld.default_config()
	var proto: Dictionary = cfg.sides[0]
	var sides: Array = []
	for i in 2:
		var s: Dictionary = proto.duplicate(true)
		s.faction = ["human_a", "machine"][i]
		s.ai = i != 0
		s.team = i
		s.name = "You" if i == 0 else "Machine AI"
		s.stage = 10
		sides.append(s)
	cfg.sides = sides
	if g13:
		cfg["network13"] = true
		cfg["practice13"] = true
	return cfg


func _inventory() -> Array:
	var out: Array = []
	for c in main.get_children():
		if not c.is_queued_for_deletion():
			var script: Script = c.get_script()   # a node added while its predecessor is still queued gets an "@Node@12" name: name it by its script
			out.append("%s:%s" % [script.resource_path.get_file() if script != null else String(c.name), c.get_class()])
	out.sort()
	return out


func _switches() -> int:
	var n := 0
	for c in main.get_children():
		if not c.is_queued_for_deletion() and c.get_script() == load("res://presentation/view/under_view_switch.gd"):
			n += 1
	return n


func _key(code: Key) -> void:
	for down in [true, false]:
		var k := InputEventKey.new()
		k.keycode = code
		k.physical_keycode = code
		k.pressed = down
		Input.parse_input_event(k)
		await _frames(3)


## One B press: the view of this match toggles exactly once.
func _press_b() -> int:
	_responses = 0
	var sw = main.match_view.under_switch
	var f := func(_v): _responses += 1
	sw.view_changed.connect(f)
	await _key(KEY_B)
	await _frames(4)
	sw.view_changed.disconnect(f)
	return _responses


func _go() -> void:
	var tag := "G13-on" if g13 else "G13-off"
	if main.match_view != null:
		main.match_view.paused = true
	_check(main.start_match(_cfg()), "%s: a match starts" % tag)
	main.match_view.paused = true
	await _frames(6)
	var first := _inventory()
	print("RELOAD13 %s inventory under Main after the first match: %s" % [tag, str(first)])
	_check(_switches() == 1, "%s: one switch after the first match (%d)" % [tag, _switches()])
	var S = main._save_system()
	S.save(main.match_view.world, tmp)
	for round in [1, 2]:
		var why: String = main.load_from(tmp)
		main.match_view.paused = true
		await _frames(6)
		_check(why == "", "%s: load %d ('%s')" % [tag, round, why])
		_check(_switches() == 1, "%s: one switch after load %d (%d)" % [tag, round, _switches()])
		_check(_inventory() == first, "%s: the same children under Main after load %d: %s" % [tag, round, str(_inventory())])
	main.start_match(_cfg())
	main.match_view.paused = true
	await _frames(6)
	_check(_switches() == 1, "%s: one switch after a new match (%d)" % [tag, _switches()])
	_check(_inventory() == first, "%s: the same children after a new match: %s" % [tag, str(_inventory())])
	var sw = main.match_view.under_switch
	_check(await _press_b() == 1 and sw.active(), "%s: B opens the bunker with one response" % tag)
	_check(main.hud.bunker.active, "%s: the HUD follows into bunker mode" % tag)
	if g13:
		var st = main.hud.bunker.stack
		_check(st.bunkers.size() == 2, "%s: the stack lists both bunkers (%d)" % [tag, st.bunkers.size()])
		_check(st.switch == sw, "%s: the stack reads this match's switch" % tag)
		await _frames(4)
		var layout: Dictionary = st._sw_lay
		_check((layout.get("buttons", []) as Array).size() == 2, "%s: the header draws two switcher buttons (%d)" % [tag, (layout.get("buttons", []) as Array).size()])
		var here := int(sw.entrance_id())
		for b in layout.get("buttons", []):
			if int(b.id) != here:
				var rect: Rect2 = b.rect
				var click := InputEventMouseButton.new()
				click.button_index = MOUSE_BUTTON_LEFT
				click.pressed = true
				click.position = rect.get_center()
				st._gui_input(click)
				await _frames(4)
				_check(int(sw.entrance_id()) == int(b.id), "%s: clicking its button enters the other bunker" % tag)
				break
	_check(await _press_b() == 1 and not sw.active(), "%s: B closes it with one response" % tag)
	print("RELOAD13 DONE fails=%d" % fails)
	quit(1 if fails > 0 else 0)
