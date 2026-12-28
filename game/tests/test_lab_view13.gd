extends "res://tests/test_base.gd"
## G13 slice 6, the drawn laboratory: the hall that works only while the rules say so, and the strip of add-on bays as a third, panned view mode (lab_view13.gd).

const S = preload("res://tests/test_finds13.gd")
const T = preload("res://tests/test_lab13.gd")
const A = preload("res://tests/test_lab_addon13.gd")
const C6 = preload("res://sim/systems/content13_s6.gd")
const Lab13 = preload("res://sim/systems/lab13.gd")
const UnderFloorView = preload("res://presentation/view/under_floor_view.gd")
const FFV = preload("res://presentation/view/full_floor_view13.gd")
const FloorCard13 = preload("res://presentation/hud/floor_card13.gd")
const FV = preload("res://presentation/view/finds_view13.gd")
const View = preload("res://presentation/view/lab_view13.gd")


func _view(s: Dictionary, mode := "strip", size := Vector2(1500, 640)) -> Node2D:
	View.leave()
	FV.leave()
	FV.threaded = false
	var v: Node2D = UnderFloorView.new()
	v.mv = {"_world": s.w}
	v.entrance_id = int(s.b.id)
	v.floor_index = (s.b.understrike_floors as Array).find(s.floor)
	v._strip_layer = UnderFloorView.StripCanvas13.new()
	v.add_child(v._strip_layer)
	v.content_rect = Rect2(0, 60, size.x, size.y)
	v.view_mode = mode
	v._update_dig()
	_pulse(v, s)
	return v


func _pulse(v: Node2D, s: Dictionary) -> void:
	View._asked.clear()
	View._paged.clear()
	View.pulse(s.w, 0, s.b, v.current_floor(), true, v.view_mode == "strip")
	FV.pump()
	if v.shown_mode() == "strip":
		v._fit_strip()


func _done(v: Node2D) -> void:
	v.free()
	View.leave()
	FV.leave()
	FV.threaded = true


## Facts with these looks in the four bays, "" = solid rock (for the pictures only).
func _bays(v: Node2D, s: Dictionary, looks: Array, crew := 6) -> Dictionary:
	var f: Dictionary = View.facts(s.b, s.floor)
	for k in 4:
		f.strip.bays[k].merge({"id": k + 1 if looks[k] != "" else -1, "type": "geology", "look": looks[k] if looks[k] != "" else "rock", "crew": crew, "percent": 40}, true)
	for frame in 2:      # the look before stands until the new one is whole, and goes with the frame after
		FV.keep("lab", View._ids(FV._key(s.b, s.floor)))
		FV.pump()
	return f


func test_the_strip_is_a_mode_of_the_lab_floor_only() -> void:
	var s := T.lab_scene()
	var v := _view(s)
	check_eq(v.shown_mode(), "strip", "the lab floor shows its strip")
	check_eq(v._pic_mode(), "hall", "beside the hall's own picture")
	v.set_floor(0)
	check_eq(v.view_mode, "hall", "another floor opens in its hall")
	v.view_mode = "strip"
	_pulse(v, s)
	check_eq(v.shown_mode(), "hall", "and has no strip")
	_done(v)
	check_eq(["hall", "rooms", "strip"].map(func(m): return FloorCard13.next_mode(m, true)), ["rooms", "strip", "hall"], "the button goes round three modes on a lab floor")
	check_eq(["hall", "rooms"].map(func(m): return FloorCard13.next_mode(m, false)), ["rooms", "hall"], "and two elsewhere")
	check_eq([FloorCard13.rooms_title("rooms", true), FloorCard13.rooms_title("strip", true), FloorCard13.rooms_title("rooms")], ["Add-on Labs", "Hall", "Hall"], "named for where it goes")
	check(FloorCard13.has_strip(s.w, 0, s.floor) and not FloorCard13.has_strip(s.w, 1, s.floor), "for its owner alone")


func test_nothing_is_read_or_loaded_in_a_match_without_finds() -> void:
	var s := {"w": make_world({"network13": true, "civil13": true})}
	s.b = S.bunker(s.w, 0, 2)
	s.floor = s.b.understrike_floors[1]
	var v := _view(s)
	check(View._facts.is_empty() and FV._looks.is_empty() and View._carts.is_empty(), "no fact, no picture")
	check_eq(v.shown_mode(), "hall", "no strip")
	v._step_strip()
	check(v._strip_layer._cells.is_empty() and not v._strip_layer.visible, "nothing drawn")
	check_eq(View.hall_state(s.b, s.floor, "running"), "running", "and no floor changes its look")
	_done(v)


## The picture's places are the rules' places.
func test_the_bays_lie_where_the_rules_have_them() -> void:
	var m: Dictionary = FV.manifest(View.GROUP)
	check_eq(Vector2i(int(m.hall_tile[0]), int(m.hall_tile[1])), View.HALL_TILE, "the strip's first tile")
	for k in 4:
		var r: Array = C6.ADDON_BAYS[k]
		check_eq(Vector2i(int(m.slots[k].at[0]), int(m.slots[k].at[1])) + View.HALL_TILE, Vector2i(int(r[0]), int(r[1])), "bay %d" % k)
	var box := Rect2()
	for c in [Vector2(20, 0), Vector2(42, 0), Vector2(20, 14), Vector2(42, 14)]:
		box = Rect2(UnderFloorView.iso(c.x, c.y), Vector2.ZERO) if box.size == Vector2.ZERO and box.position == Vector2.ZERO else box.expand(UnderFloorView.iso(c.x, c.y))
	check(View.BOUNDS.grow(80.0).encloses(box), "the frame holds the whole strip: %s in %s" % [str(box), str(View.BOUNDS)])


## The Back Rooms frame holds the hall and the rooms behind its walls, never the strip: with it they were drawn at half the size.
func test_the_back_rooms_frame_leaves_the_strip_out() -> void:
	var r := FFV.rooms_bounds("lab")
	check(r.encloses(Rect2(UnderFloorView.iso(8.0, -10.0), Vector2.ONE)) and r.encloses(Rect2(UnderFloorView.iso(-8.0, 11.0), Vector2.ONE)), "the hot lab and the test cell are in it")
	check(r.end.x < UnderFloorView.iso(30.0, 0.0).x, "the strip is not: %s" % str(r))


func test_the_corridor_grows_with_the_labs() -> void:
	var at := func(used: Array, door := "open", dark := false):
		return View.corridor_look({"door": door, "bays": range(4).map(func(k): return {"bay": k, "id": 1 if used.has(k) else -1})}, dark)
	check_eq(at.call([]), "stub", "no lab: the tunnel's stub")
	check_eq([at.call([0]), at.call([0, 2])], ["short_open", "short_open"], "the two near bays")
	check_eq([at.call([0, 1]), at.call([3])], ["long_open", "long_open"], "a far one")
	check_eq([at.call([0], "shut"), at.call([0, 1], "shut", true)], ["short_shut", "long_shut"], "raiders: the door is shut")
	check_eq([at.call([0], "open", true), at.call([1], "open", true)], ["short_dark", "long_dark"], "no power")
	for look in ["stub", "short_open", "short_shut", "short_dark", "long_open", "long_shut", "long_dark"]:
		check(FV.room_of(View.GROUP, "corridor").looks.has(look), "%s is a picture" % look)


func test_every_bay_has_every_state() -> void:
	var s := A.geo_scene("")
	var v := _view(s)
	for look in ["dug", "fit1", "fit2", "running", "idle", "shutdown", "damaged", "destroyed"]:
		_bays(v, s, [look, look, look, look])
		var pics := View.pictures(s.b, s.floor)
		check(pics.size() == 6 and range(4).all(func(k): return String(pics["bay%d" % k].id).ends_with("/" + ("running" if look == "idle" else look))), "%s in all four" % look)
		check_eq(FV._sheets.keys().filter(func(p): return String(p).contains("running")).size(), 1 if look in ["running", "idle"] else 0, "%s: the four bays share one sheet" % look)
	_bays(v, s, ["running", "", "", ""])
	var pics := View.pictures(s.b, s.floor)
	check(pics.has("bay2") and not pics.has("bay1") and not pics.has("bay3"), "bare rock is drawn round a door on the corridor only")
	_done(v)


func test_a_lab_moves_only_while_its_project_runs() -> void:
	var s := A.geo_scene("")
	var v := _view(s)
	var bay: Dictionary = View.facts(s.b, s.floor).strip.bays[0]
	check_eq(String(bay.look), "idle", "a finished lab with nothing to do")
	var on := func(b): return View.bay_layers(b)
	check(not bool(on.call(bay).motion) and not bool(on.call(bay).crew0), "stands still")
	check_eq(_carts(v, s, 0.0), 0, "no cart rolls")
	var f := _bays(v, s, ["running", "", "", ""], 2)
	bay = f.strip.bays[0]
	check(bool(on.call(bay).motion) and bool(on.call(bay).crew1) and not bool(on.call(bay).crew2), "two people at two posts")
	var carts := 0
	for t in 40:
		carts = maxi(carts, _carts(v, s, t * 0.5))
	check(carts > 0, "and the carts roll")
	check(range(4).map(func(k): return View.bay_frame(k, 0.0)) == [0, 12, 37, 61], "the four bays are not in step")
	_done(v)


func _carts(v: Node2D, s: Dictionary, t: float) -> int:
	return View.cells("bay0", v, s.floor, s.b, t).filter(func(c): return String(c.name).contains("/cart")).size()


## The strip is drawn again when its picture changes and not otherwise: four labs at work cost every frame 9 ms before.
func test_the_strip_is_drawn_again_only_when_it_changes() -> void:
	var s := A.geo_scene("")
	var v := _view(s)
	_bays(v, s, ["running", "", "", ""])
	var key := func(t): return View.draw_keys(v, s.floor, s.b, t)
	var was: Dictionary = key.call(1.0)
	check_eq(key.call(1.1), was, "the same picture of the loop")
	check(key.call(1.3) != was, "the next one")
	v.picked_addon = 1
	check(key.call(1.0) != was, "a bay is picked")
	v.picked_addon = -1
	View.facts(s.b, s.floor).strip.bays[0].crew = 3
	check(key.call(1.0) != was, "somebody left his post")
	View.facts(s.b, s.floor).strip.bays[0].crew = 6
	check_eq(key.call(1.0), was, "and is back")
	_bays(v, s, ["damaged", "", "", ""])
	check(key.call(1.0) != was, "it is damaged")
	check(not v._object_items(s.floor).any(func(i): return i[1].get_method() == "_part_at"), "nothing of it is drawn with the hall")
	_done(v)


## What one step of the canvas painted, by the first word of the part's name; `was` is what every part showed before it.
func _painted(v: Node2D, was: Dictionary) -> Dictionary:
	var out := {}
	for n in v._strip_layer._cells:
		if not was.has(n) or was[n] != v._strip_layer._cells[n][2]:
			var piece := String(n).get_slice("/", 0)
			out[piece] = int(out.get(piece, 0)) + 1
	return out


func _before(a: Array, b: Array) -> bool:
	for i in a.size():
		if a[i] != b[i]:
			return a[i] < b[i]
	return true


func _shows(v: Node2D) -> Dictionary:
	var out := {}
	for n in v._strip_layer._cells:
		out[n] = v._strip_layer._cells[n][2]
	return out


## Four labs at work: the first picture is drawn whole, and from then on only what moves, one bay at a time (all at once made one frame in fifteen twice as long).
func test_the_bays_step_one_after_the_other_and_what_stands_still_stays() -> void:
	var s := A.geo_scene("")
	var v := _view(s)
	_bays(v, s, ["running", "running", "running", "running"])
	var c = v._strip_layer
	v._t = 2.0
	v._step_strip()
	var all: int = c._cells.size()
	check(all > 180 and c.redrawn == all, "every part once: %d of %d" % [c.redrawn, all])
	v._step_strip()
	check_eq(c.redrawn, all, "the same moment: nothing is painted")
	var bays := {}
	for i in range(1, 9):      # two steps of the loop, a quarter at a time
		var was := _shows(v)
		var n: int = c.redrawn
		v._t = 2.0 + (i + 0.5) / 24.0
		v._step_strip()
		var now := _painted(v, was)
		check_eq(now.size(), 1, "quarter %d: one piece steps, %s" % [i, str(now)])
		for piece in now:
			bays[piece] = int(bays.get(piece, 0)) + 1
		check(c.redrawn - n < all / 4, "a small part of the strip: %d of %d" % [c.redrawn - n, all])
		for name in was:
			if String(name).contains("/still/") or not String(name).contains("/"):
				check(c._cells.has(name) and c._cells[name][2] == was[name], "%s stays" % name)
	check_eq(bays, {"bay0": 2, "bay1": 2, "bay2": 2, "bay3": 2}, "each bay takes both steps")
	View.facts(s.b, s.floor).strip.bays[2].crew = 0
	v._step_strip()
	check(not c._cells.keys().any(func(n): return String(n).begins_with("bay2/crew")), "the people of a bay that is left go")
	check(c._cells.keys().any(func(n): return String(n).begins_with("bay3/crew")), "the others stay")
	v.picked_addon = 2
	v._step_strip()
	check(c._cells.has("pick"), "the frame of the bay picked")
	v.picked_addon = -1
	v._step_strip()
	check(not c._cells.has("pick"), "goes with it")
	_bays(v, s, ["running", "", "", ""])
	v._step_strip()
	check(not c._cells.keys().any(func(n): return String(n).begins_with("bay1/")), "a bay behind solid rock at the far end is not there")
	check(not c._cells.has("bay2") and c._cells.keys().any(func(n): return String(n).begins_with("bay2/")), "one at the near end closes the corridor's wall and has no floor")
	v.view_mode = "hall"
	v._step_strip()
	check(c._cells.is_empty() and c._groups.is_empty() and not c.visible, "another mode: nothing is kept")
	v.view_mode = "strip"
	v._step_strip()
	check(not c._cells.is_empty(), "and back")
	v.close()
	check(c._cells.is_empty(), "the view closed: its pictures go, so do the parts that show them")
	_done(v)


## A bay whose lab waits, is being dug or does not exist has no loop: time alone draws nothing.
func test_a_strip_at_rest_is_not_painted_again() -> void:
	var s := A.geo_scene("")
	var v := _view(s)
	_bays(v, s, ["idle", "", "shutdown", ""])
	v._t = 5.0
	v._step_strip()
	var n: int = v._strip_layer.redrawn
	check(n > 20, "it stands: %d parts" % n)
	check(String(View.pictures(s.b, s.floor).get("bay0", {}).get("id", "")).ends_with("/0/running") and v._strip_layer._cells.has("bay0"), "a lab that waits stands there finished")
	for i in 12:
		v._t += 0.05
		v._step_strip()
	var moving: bool = FV.room_of(View.GROUP, "2").looks.shutdown.get("frames", 1) > 1
	check(moving or v._strip_layer.redrawn == n, "and nothing of it is painted again: %d" % (v._strip_layer.redrawn - n))
	_done(v)


## The order on the canvas: the floors, the frame of the bay picked, then band by band from the back: the corridor, the bays 0 to 3, the carts.
func test_the_parts_of_the_strip_lie_from_back_to_front() -> void:
	var s := A.geo_scene("")
	var v := _view(s)
	_bays(v, s, ["running", "running", "running", "running"])
	v.picked_addon = 3
	var rows: Array = []
	for piece in View.draw_keys(v, s.floor, s.b, 3.0):
		rows.append_array(View.cells(piece, v, s.floor, s.b, 3.0))
	rows.sort_custom(func(a, b): return a.order < b.order)
	var places := {}
	for r in rows:
		places[r.order] = true
	check_eq(places.size(), rows.size(), "no two parts share a place")
	var was: Array = []
	for r in rows:
		var bits: PackedStringArray = String(r.name).split("/")
		var turn: int = View.PIECES.find(bits[0])
		var at: Array = [1, 0, 0, 0]      # the frame of the bay picked
		if bits.size() == 1 and bits[0] != "pick":
			at = [0, turn, -99, 0]
		elif bits.size() == 2:            # a cart: after everything of its band
			var row: Array = View.carts().bays[turn - 2][posmod(View.bay_frame(turn - 2, 3.0), 108)]
			var i := int(bits[1].trim_prefix("cart")) * 4
			at = [2, int(row[i + 3]), 9, int(row[i + 2])]      # of two carts the one lower in the picture is nearer
		elif bits.size() == 3:
			at = [0, turn, int(bits[2]), FV.ORDER.find(bits[1])] if int(bits[2]) < 0 else [2, int(bits[2]), turn, FV.ORDER.find(bits[1])]
		check(was.is_empty() or _before(was, at), "%s after %s" % [str(at), str(was)])
		was = at
	_done(v)


func test_a_click_hits_what_is_drawn_after_a_pan() -> void:
	var s := A.geo_scene("")
	for size in [Vector2(1280, 520), Vector2(1920, 760), Vector2(1500, 640)]:
		var v := _view(s, "strip", size)
		_bays(v, s, ["running", "dug", "fit1", "running"])
		var scale := float(v._scale)
		for step in [Vector2.ZERO, Vector2(500, 0), Vector2(400, 200), Vector2(-900, -400), Vector2(9000, 9000), Vector2(-9000, 0)]:
			v.pan_strip(step)
			v._fit_strip()
			check_eq(float(v._scale), scale, "a pan is no zoom")
			var hits := 0
			for b in View.facts(s.b, s.floor).strip.bays:
				var c := Vector2(float(b.rect[0]) + 2.5, float(b.rect[1]) + 1.5)
				var on_screen: Vector2 = v.position + UnderFloorView.iso(c.x, c.y) * v._scale      # where the picture's tile is drawn
				if v.content_rect.has_point(on_screen):
					hits += 1
					v._drag_from = on_screen
					v._finish_select(on_screen, false)
					check_eq(v.picked_addon, int(b.id), "bay %d at %s after %s" % [int(b.bay), str(on_screen), str(step)])
			check(hits > 0, "something to click after %s" % str(step))
			var seen := Rect2((v.content_rect.position - v.position) / v._scale, v.content_rect.size / v._scale)
			check(View.BOUNDS.grow(1.0).encloses(seen) or seen.size.x > View.BOUNDS.size.x or seen.size.y > View.BOUNDS.size.y, "%s: the window stays on the strip" % str(step))
		_done(v)


func test_a_drag_pans_and_picks_nothing() -> void:
	var s := A.geo_scene("")
	var v := _view(s, "strip", Vector2(1300, 800))      # a window narrower than the strip
	check_eq(v._scale, 1.5, "drawn larger than its pixels: a pull of 100 on the screen is 67 of the strip")
	v.selection = [5]
	var was: Vector2 = v.strip_focus
	v._drag_from = Vector2(700, 300)
	var move := InputEventMouseMotion.new()
	move.position = Vector2(600, 300)
	move.relative = Vector2(-100, 0)
	v.show()
	v._unhandled_input(move)
	check_eq(v.strip_focus, View.clamp_focus(was + Vector2(100, 0) / v._scale, v.content_rect.size, v._scale), "the strip follows the hand")
	check(v.strip_focus.x > was.x, "to the east")
	v._finish_select(Vector2(600, 300), false)
	check_eq([v.selection, v.picked_addon], [[5], -1], "a drag selects nothing")
	v.view_mode = "hall"
	was = v.strip_focus
	v.pan_strip(Vector2(50, 0))
	check_eq(v.strip_focus, was, "the hall does not pan")
	_done(v)


func test_the_pan_is_the_views_alone() -> void:
	var s := A.geo_scene("")
	var before: String = str(s.w.state_hash())
	var saved := var_to_str(s.w.to_save()) if s.w.has_method("to_save") else ""
	var v := _view(s)
	var orders: Array = []
	v.command_requested.connect(func(c): orders.append(c))
	for i in 20:
		v.pan_strip(Vector2(60, 25))
		v._fit_strip()
		v._t = float(i)
		v._step_strip()
	v.selection = [1]
	v._right_click(Vector2(30, 5))
	check_eq(orders, [], "no order comes from it")
	check_eq(str(s.w.state_hash()), before, "the same hash")
	check_eq(var_to_str(s.w.to_save()) if s.w.has_method("to_save") else "", saved, "the same save")
	v.set_floor(0)
	check_eq(v.strip_focus, View.START, "a floor opens at the tunnel")
	_done(v)


func test_a_right_click_drives_nobody_into_the_labs() -> void:
	var s := A.geo_scene("")
	var v := _view(s)
	var car := {"id": 990, "type": "apc", "owner": 0, "hp": 100, "x": 6.0, "y": 6.0, "bx": 6.0, "by": 6.0}
	if not s.floor.has("vehicles"):
		s.floor.vehicles = []
	s.floor.vehicles.append(car)
	v.selection = [990]
	check_eq(v.selected_units().size(), 1, "a vehicle on the floor is selected")
	var orders: Array = []
	v.command_requested.connect(func(c): orders.append(c))
	v._right_click(Vector2(UnderFloorView.W + 4.0, 5))
	check_eq(orders, [], "a click in the labs: no order")
	v._right_click(Vector2(UnderFloorView.W, 5))
	check_eq(orders, [], "nor on the line where they begin")
	v._right_click(Vector2(UnderFloorView.W - 1.0, 5))
	check_eq(orders.map(func(o): return [o.type, o.order, o.target_x, o.target_y]), [["understrike_order", "move", UnderFloorView.W - 1.0, 5.0]], "in the hall: it goes there")
	_done(v)


func test_the_title_can_be_read_on_the_white_lab_floor() -> void:
	var s := A.geo_scene("")
	var v := _view(s)
	var plates: Array = v.title_plates(s.floor, "MAIN LAB")
	check_eq(plates.size(), 2, "one plate for the title, one for the keys")
	for i in 4:
		var t: Array = v._title_texts(s.floor, "MAIN LAB")[i]
		var wide: float = UnderFloorView.UiKit.font(t[3]).get_string_size(t[1], HORIZONTAL_ALIGNMENT_LEFT, -1, t[2]).x
		check(plates[0 if i < 3 else 1].encloses(UnderFloorView.label_box(t[0], wide, t[2], false)), "%s lies on its plate" % t[1])
		check(v.content_rect.encloses(plates[0 if i < 3 else 1]), "%s: inside the picture" % t[1])
	check(not plates[0].intersects(plates[1]), "two plates apart")
	check(UnderFloorView.PLATE.get_luminance() < 0.1 and UnderFloorView.PLATE.a > 0.7, "dark enough")
	v.view_mode = "hall"
	check_eq(v.title_plates(s.floor, "MAIN LAB"), [], "the other views stay as they are")
	_done(v)


func test_the_hall_works_only_while_the_rules_say_so() -> void:
	var s := T.lab_scene()
	T.crew_of(s.w, s.b, "researcher", 0)
	var v := _view(s, "hall")
	var f: Dictionary = View.facts(s.b, s.floor)
	f.state = "run"
	f.filled = 0
	check_eq([View.hall_state(s.b, s.floor, "running"), View.hall_state(s.b, s.floor, "shutdown")], ["empty", "empty"], "nobody at the posts, with or without power: the empty hall")
	check_eq(View.hall_state(s.b, s.floor, "emergency"), "emergency", "raiders in an empty hall")
	FFV.threaded = false
	for mode in ["hall", "rooms"]:
		check_eq(String(FFV.drawn(s.floor, mode, s.w, s.b).state), "empty", "%s: drawn" % mode)
		var look := FFV.standing(s.floor, mode, s.w, s.b)
		check(View.light(look).get_luminance() < 0.7, "%s: and dark" % mode)
		check_eq(int(FFV.manifest("lab").draws[mode].empty.loop.frames), 1, "%s: nothing moves in it" % mode)
	check(v._dim(s.floor).get_luminance() < 0.7, "so are the people who pass through")
	var tints := func(): return FFV.prop_items(v, s.floor, "hall", s.w, s.b, 0.0, Color.WHITE).map(func(i): return i[1].get_bound_arguments()[6])
	check(tints.call().size() > 0 and tints.call().all(func(c): return c == View.NOBODY), "and all that stands on the floor")
	var under := func(): return FFV.ground_items(v, s.floor, "hall", s.w, s.b, 0.0, Color.WHITE).map(func(i): return i.get_bound_arguments()[6])
	check_eq(under.call(), [View.NOBODY, View.NOBODY, View.NOBODY], "and the ground under it, with what moves on it and the shadows")
	f.filled = 6
	f.state = "stop"
	check_eq(View.hall_state(s.b, s.floor, "running"), "shutdown", "a crew in a lab that stands")
	f.state = "run"
	check_eq([View.hall_state(s.b, s.floor, "shutdown"), View.light({"state": "shutdown"})], ["shutdown", Color.WHITE], "or without power: the crew closes it down by lamplight")
	check_eq(View.hall_state(s.b, s.floor, "running"), "running", "people: lit")
	check(under.call().all(func(c): return c == Color.WHITE), "the ground too")
	check_eq(String(FFV.drawn(s.floor, "hall", s.w, s.b).state), "running", "and the floor's picture says the same")
	check_eq(View.hall_state(s.b, s.floor, "emergency"), "emergency", "a raid goes first")
	var lay: Dictionary = FFV.manifest("lab").draws.hall.running
	f.busy = false
	check_eq([FFV.drawn(s.floor, "hall", s.w, s.b).state, View.light(FFV.standing(s.floor, "hall", s.w, s.b))], ["running", Color.WHITE], "the crew is back: lit")
	FFV.threaded = true
	check_eq(FFV.frame_at(lay, View.hall_time(s.b, s.floor, lay, 3.0)), FFV.frame_at(lay, View.hall_time(s.b, s.floor, lay, 9.7)), "no project: one still picture")
	f.busy = true
	check_eq(View.hall_time(s.b, s.floor, lay, 9.7), 9.7, "a project: it moves")
	check_eq(View.hall_time(s.b, s.b.understrike_floors[0], lay, 9.7), 9.7, "other floors are not touched")
	for mode in ["hall", "rooms"]:
		for state in ["running", "emergency", "shutdown", "empty"]:
			check(bool(FFV.manifest("lab").draws[mode][state].approved), "%s %s is drawn" % [mode, state])
	for state in ["dig", "fit"]:
		var up := {"id": 9, "room": {"up13": {"type": "lab", "phase": state, "left": 10, "total": 20}}}
		check(FFV.stage_art(up, "hall") != "" and FFV.stage_art(up, "rooms") != "", "%s: the hall and every room behind a door" % state)
	_done(v)


func test_work_is_a_project_a_package_or_a_tier() -> void:
	var page := {"state": "run", "filled": 3, "slots": [{"project": {}, "reason": ""}], "packages": {"queue": []}, "tier": {}}
	check(not View.at_work(page), "nothing to do")
	page.slots[0].project = {"id": "x"}
	check(View.at_work(page), "a project")
	page.slots[0].reason = "No power."
	check(not View.at_work(page), "that stands")
	page.packages.queue = [{}]
	check(View.at_work(page), "a package")
	page.filled = 0
	check(not View.at_work(page), "with nobody there")
	page.filled = 3
	page.state = "stop"
	check(not View.at_work(page), "or a lab that is stopped")


func test_the_strip_keeps_within_its_memory() -> void:
	var s := A.geo_scene("")
	var v := _view(s)
	_bays(v, s, ["running", "", "", ""])
	var page = View.pictures(s.b, s.floor).bay0.pages[1]
	_bays(v, s, ["running", "running", "running", "running"])
	v._step_strip()
	check(is_same(View.pictures(s.b, s.floor).bay0.pages[1], page) and is_same(View.pictures(s.b, s.floor).bay3.pages[1], page), "the four bays share one sheet, read once")
	check(FV.memory() <= FV.LIMIT, "four labs at work: %.1f MB of %.0f" % [FV.memory() / 1048576.0, FV.LIMIT / 1048576.0])
	_bays(v, s, ["destroyed", "damaged", "shutdown", "running"])
	View.pictures(s.b, s.floor)
	check(FV.memory() <= FV.LIMIT, "four different states: %.1f MB" % (FV.memory() / 1048576.0))
	v.view_mode = "hall"
	_pulse(v, s)
	check(not FV._looks.keys().any(func(k): return String(k).begins_with(View.GROUP)), "another mode: the strip's pictures go")
	_done(v)
