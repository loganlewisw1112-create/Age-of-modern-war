extends "res://tests/test_base.gd"
## G14 see-inside: every live number follows the simulation, only the player's own building opens, the keys, and the
## match plays on exactly the same with the mode on or off.

const See = preload("res://presentation/view/see_inside14.gd")
const Store = preload("res://presentation/menu/settings.gd")
const B14 = preload("res://sim/systems/blackline14_base.gd")

var _w: SimWorld
var _b: Dictionary


class FakeView extends Node2D:
	var snap := {}
	var paused := false
	var speed := 1.0
	var player_fid := 0
	var bunker_active := false
	var entity_layer := Node2D.new()
	var _world
	func sim_busy() -> bool: return false


class FakeHud extends Node:
	var visible := true
	var _hotkeys := {}


## The window, as far as the mode asks it.
class FakePort extends RefCounted:
	var focus = null
	func get_canvas_transform() -> Transform2D: return Transform2D.IDENTITY
	func get_final_transform() -> Transform2D: return Transform2D.IDENTITY
	func get_visible_rect() -> Rect2: return Rect2(0, 0, 1280, 720)
	func gui_get_hovered_control(): return null
	func gui_get_focus_owner(): return focus
	func set_input_as_handled() -> void: pass


func _site(owner := 0, extra := {}) -> void:
	_w = make_world({"practice14": true}.merged(extra, true))
	for f in _w.factions.values():
		f.is_ai = false
	_w.sys_state["no_ai"] = 1
	_b = _w.entities[_w.spawn_building("a_blacksite", owner, _w.sys_state.practice14.site, true)]
	_w.step()


func _look() -> Dictionary:
	See.live = true
	var d: Dictionary = See.snap(_w, {})
	See.live = false
	return d


func _count(d: Dictionary, stem: String) -> int:
	return See.compose(d, 1.0).filter(func(x): return String(x[0]).begins_with(stem)).size()


func test_numbers_follow_the_sim() -> void:
	_site()
	var l: Dictionary = _b.bl
	var id := int(_b.id)
	l.racks = []
	for i in 7:
		l.racks.append({"d": "a_blackline", "sq": 1, "hp": 0.5 if i < 2 else 1.0})
	l.wait = [{"d": "a_blackline", "sq": 2, "hp": 1.0}, {"d": "a_blackline", "sq": 2, "hp": 1.0}]
	l.wp = 13
	l.ore = 300
	var d: Dictionary = _look()[id]
	check_eq(_count(d, "rk_"), 7, "robots in the racks")
	check_eq(_count(d, "wt_"), 2, "robots waiting")
	check_eq(_count(d, "gun_"), 13, "spare weapons")
	check_eq(See.words("racks", d), "Racks  7 / 48", "rack label")
	check_eq(See.words("wait", d), "Waiting  2 / 36", "waiting label")
	check_eq(See.words("wp", d), "Weapons  13 / 48", "weapon label")
	check_eq(See.words("ore", d), "Ore  300 / 600", "ore label")
	check_eq(_count(d, "lev_4"), 1, "half full ore store")
	l.racks.pop_back()
	l.wp = 12
	d = _look()[id]
	check_eq(_count(d, "rk_"), 6, "one robot left the racks")
	check_eq(_count(d, "gun_"), 12, "one weapon handed out")


func test_line_dropship_and_lost() -> void:
	_site()
	var id := int(_b.id)
	var d: Dictionary = _look()[id]
	check_eq(_count(d, "ln_"), 0, "no robot on an idle line")
	check_eq(See.words("line", d), "Robot line  idle", "idle label")
	check_eq(_count(d, "ship"), 1 if _b.bl.ship != null else 0, "dropship as in the sim")
	_b.queue.append({"item": "a_bl_squad", "progress": 0.43})
	_b.bl.ship = {"id": 1, "cargo": [{}, {}, {}]}
	d = _look()[id]
	check(_count(d, "ln_") > 0, "robots on the line")
	check_eq(See.words("line", d), "Robot line  43%", "line label")
	check_eq(See.words("ship", d), "Dropship  3 / 24", "dropship label")
	check_eq(_count(d, "ship"), 1, "dropship inside")
	_b.bl.ship = null
	d = _look()[id]
	check_eq(_count(d, "ship"), 0, "dropship gone")
	_b.queue[0] = {"item": "a_mastodon", "progress": 0.99}
	d = _look()[id]
	check_eq(_count(d, "v_a_mastodon_5"), 1, "Mastodon nearly done")
	check_eq(See.words("shop", d), "Mastodon  99%", "vehicle label")


func test_ore_stops_the_works() -> void:
	_site()
	_w.factions[0].erase("unlimited")
	_b.bl.wp = 3
	_b.bl.ore = 0
	var d: Dictionary = _look()[int(_b.id)]
	check(not d.works, "no ore, no work")
	if d.on:
		check_eq(See.words("wp", d), "Weapons  no ore", "says why")
	check_eq(_count(d, "lev_") + _count(d, "ore_"), 0, "store and trough empty")
	_b.bl.ore = 200
	d = _look()[int(_b.id)]
	check_eq(d.works, B14.powered(_w, _b), "runs again with ore and power")


func test_tower_counts() -> void:
	_site()
	var t: Dictionary = _w.entities[_w.spawn_building("a_bl_racktower", 0, B14.tower_spot(_w, _b), true)]
	_b.bl.tower = int(t.id)
	for i in 96:
		_b.bl.racks.append({"d": "a_blackline", "sq": 1, "hp": 1.0})
	var n: int = _b.bl.racks.size() - 48
	var d := _look()
	check_eq(See.words("tower", d[int(t.id)]), "Rack tower  %d / 192" % n, "tower label")
	check_eq(_count(d[int(t.id)], "dk_"), ceili(n / 4.0), "a quarter of the docks is in view")
	t.built = false
	check(not _look().has(int(t.id)), "an unfinished tower has no inside")


func test_hole_fits_fog_and_night_shaders() -> void:
	var F = preload("res://presentation/view/fog_layer.gd")
	for c: String in [F.SHADER, F.HSHADER]:
		var n: String = See.hole_code(c)
		check(n.contains("* (1.0 - s14())") and n.contains("s14_p = (MODEL_MATRIX"), "the fog shader gets the hole")
		check_eq(n.count("void vertex()"), 1, "one vertex function")
	check(See.hole_code(preload("res://presentation/view/fac_atmo7.gd").DARK_SHADER).contains("0.9 * s14()"), "the night tint gets the hole")


func test_not_built_or_off() -> void:
	_site()
	See.live = false
	check(See.snap(_w, {}).is_empty(), "nothing is read while the mode is off")
	_b.built = false
	check(not _look().has(int(_b.id)), "under construction: no inside")


func test_every_live_piece_lies_in_one_sheet() -> void:
	for f in 4:
		for a in ["site", "tower"]:
			var box := {}
			See._read(a + str(f), box)
			var bad := 0
			for g in box.i.p.values():
				var pg := int(g[1]) / See.TILE
				if pg >= box.im_live.size() or int(g[1]) - pg * See.TILE + int(g[3]) > See.TILE:
					bad += 1
			check_eq(bad, 0, "pieces of %s%d across two sheets" % [a, f])


func test_every_picture_exists() -> void:
	for f in 4:
		for a in ["site", "tower"]:
			for e in [".json", "_base.webp", "_live.webp"]:
				check(FileAccess.file_exists(See.DIR + a + str(f) + e), "picture file %s%d%s" % [a, f, e])


func _key(n, code: int, shift := false) -> void:
	var k := InputEventKey.new()
	k.keycode = code
	k.pressed = true
	k.shift_pressed = shift
	n._unhandled_input(k)


func _node(owner: int) -> Array:
	_site(owner)
	var mv := FakeView.new()
	mv._world = _w
	mv.add_child(mv.entity_layer)
	var hud := FakeHud.new()
	mv.add_child(hud)
	See.attach(mv, hud)
	See.me.view = FakePort.new()
	See.me._ready()
	return [mv, hud, See.me]


func test_keys_and_owner() -> void:
	var path := Store.current_path()
	Store.use_path("user://test_see14.cfg")
	var a := _node(0)
	var n = a[2]
	_key(n, KEY_TAB)
	check(n.on, "TAB opens it")
	_key(n, KEY_TAB)
	check(not n.on, "TAB closes it")
	a[1]._hotkeys["TAB"] = 1
	_key(n, KEY_TAB)
	check(not n.on, "a card with tabs keeps TAB")
	_key(n, KEY_F6)
	check(n.on, "F6 always works")
	var le := LineEdit.new()
	n.view.focus = le
	_key(n, KEY_F6)
	check(n.on, "typing in a text field: the key does nothing")
	n.view.focus = null
	le.free()
	var r: float = n.radius
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_WHEEL_UP
	mb.pressed = true
	n._unhandled_input(mb)
	check_eq(n.radius, r, "plain wheel stays zoom")
	mb.shift_pressed = true
	n._unhandled_input(mb)
	check(n.radius > r, "SHIFT + wheel makes it bigger")
	n._process(1.0)
	check_eq(float(Store.get_value("game", "see_inside_r")), roundf(n.radius), "size is remembered")
	# own building opens, the same building in enemy hands stays shut
	for who in [0, 1]:
		_b.owner = who
		n.open = 0.0
		n._cut.clear()
		n._fetch()
		n._seen[int(_b.id)] = ["a_blacksite", Vector2(400, 300), Engine.get_process_frames()]
		n._mouse = Vector2(400, 250)
		n._process(0.05)
		check_eq(n._cut.has(int(_b.id)) or n.open > 0.0, who == 0, "building of player %d" % who)
	n._exit_tree()      # ends the picture reader (no tree in this test)
	a[0].free()
	See.live = false
	Store.use_path(path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_see14.cfg"))


func test_same_match_with_and_without() -> void:
	var h := []
	for on in [false, true]:
		_site()
		See.register()
		See.live = on
		_b.queue.append({"item": "a_bl_squad", "progress": 0.1})
		for i in 200:
			_w.step()
			if on:
				See.snap(_w, {})
		h.append(_w.state_hash())
	See.live = false
	check_eq(h[0], h[1], "the simulation does not notice the mode")
