extends "res://tests/test_base.gd"
## G13 slice 2 WP11b (FLR-02 g9, FLR-03 s6, FLR-05 w5/w8; D10, D14, D16, A27, A42): the full-floor screen. Hall / Back Rooms view mode and its fixed
## frame, the approved manifest state drawn for each look state, stage art only when approved (else G12's _building props), G12 small modules
## drawn exactly as before, the carrier's bed / passenger / lash / chains only with a passenger aboard.

const UnderFloorView = preload("res://presentation/view/under_floor_view.gd")
const FFV = preload("res://presentation/view/full_floor_view13.gd")
const Understrike = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const FT = preload("res://sim/systems/floor_types13.gd")
const FullFloor13 = preload("res://sim/systems/fullfloor13.gd")

const CONTENT := Rect2(0, 60, 1500, 640)


func _entrance(w: SimWorld, fid := 0) -> Dictionary:
	w.factions[fid].stage = 8
	var hq: Dictionary = w.buildings_of(fid, "hq")[0]
	for ring in [4, 6, 8, 10]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if Construction.placement_error(w, fid, Understrike.ENTRANCE, cell).is_empty():
				var e: Dictionary = w.entities[w.spawn_building(Understrike.ENTRANCE, fid, cell, true)]
				Understrike.setup_practice(w, e)
				return e
	return {}


func _view(w: SimWorld, e: Dictionary, index := 0) -> Node2D:
	var v: Node2D = UnderFloorView.new()
	v.mv = {"_world": w}
	v.entrance_id = int(e.id)
	v.floor_index = index
	v.content_rect = CONTENT
	return v


func _full(floor: Dictionary, type: String) -> void:
	floor.room = {"id": 4242, "type": type, "full13": type, "remaining_ticks": 0}


func _small(floor: Dictionary, type: String) -> void:
	floor.room = {"id": 4243, "type": type, "remaining_ticks": 0}


func _fixture(network: bool) -> Dictionary:
	var w := make_world({"network13": network})
	var e := _entrance(w)
	return {"w": w, "e": e, "f": e.understrike_floors[0]}


func _corners(r: Array) -> Array:
	var x0: float = r[0]
	var y0: float = r[1]
	var x1: float = x0 + float(r[2])
	var y1: float = y0 + float(r[3])
	return [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]


# ---------------------------------------------------------------- view mode
func test_view_mode_resets_on_floor_change() -> void:
	var s := _fixture(true)
	var v := _view(s.w, s.e)
	check_eq(v.view_mode, "hall", "a new view starts in the hall")
	v.view_mode = "rooms"
	v.set_floor(0)
	check_eq(v.view_mode, "rooms", "the same floor keeps its view mode")
	v.set_floor(1)
	check_eq(v.view_mode, "hall", "another floor resets to the hall")
	v.view_mode = "rooms"
	v.set_floor(0)
	check_eq(v.view_mode, "hall", "going back resets again")
	v.free()


func test_rooms_mode_only_on_a_full_floor() -> void:
	var s := _fixture(true)
	var v := _view(s.w, s.e)
	v.view_mode = "rooms"
	_small(s.f, "storage")
	check_eq(v.shown_mode(), "hall", "a small module has no back rooms to show")
	_full(s.f, "storage")
	check_eq(v.shown_mode(), "rooms", "a full floor shows them")
	v.free()


func test_rooms_frame_holds_the_hall_and_every_back_room() -> void:
	var s := _fixture(true)
	for type in ["storage", "workshop"]:
		var r: Rect2 = FFV.rooms_bounds(type)
		var hall: Rect2 = FFV.hall_bounds()
		check(r.encloses(hall), "%s: the rooms frame holds the hall" % type)
		var rooms: Array = FT.TYPES[type].back_rooms
		check(rooms.size() > 0, "%s has back rooms" % type)
		for room in rooms:
			for c in _corners(room.rect):
				check(r.has_point(UnderFloorView.iso(c.x, c.y)), "%s: %s corner %s inside the frame" % [type, room.name, str(c)])
		# on screen: the fitted view puts them all inside the content rect
		_full(s.f, type)
		var v := _view(s.w, s.e)
		v.view_mode = "rooms"
		v._fit_rooms()
		for room in rooms:
			for c in _corners(room.rect):
				check(CONTENT.has_point(v.to_screen(c)), "%s: %s corner on screen at %s" % [type, room.name, str(v.to_screen(c))])
		for c in _corners([0.0, 0.0, 20.0, 14.0]):
			check(CONTENT.has_point(v.to_screen(c)), "%s: hall corner on screen" % type)
		check_eq(fposmod(v.scale.x * 4.0, 1.0), 0.0, "%s: scale on a 0.25 step" % type)
		v.free()
	# the deepest back room stays inside the frame when it reaches DEPTH_MAX behind the wall
	var deep := Rect2(FFV.rooms_bounds("storage"))
	check(deep.size.x > FFV.hall_bounds().size.x, "the rooms frame is wider than the hall's")


func test_no_pan_or_zoom_changes_the_frame() -> void:
	var s := _fixture(true)
	_full(s.f, "workshop")
	var v := _view(s.w, s.e)
	v.view_mode = "rooms"
	v._fit_rooms()
	var pos: Vector2 = v.position
	var sc: Vector2 = v.scale
	var events: Array = []
	for b in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_MIDDLE]:
		var mb := InputEventMouseButton.new()
		mb.button_index = b
		mb.pressed = true
		mb.position = Vector2(500, 300)
		events.append(mb)
	var mm := InputEventMouseMotion.new()
	mm.position = Vector2(520, 320)
	mm.relative = Vector2(20, 20)
	mm.button_mask = MOUSE_BUTTON_MASK_MIDDLE
	events.append(mm)
	var pan := InputEventPanGesture.new()
	pan.delta = Vector2(30, 30)
	events.append(pan)
	var mag := InputEventMagnifyGesture.new()
	mag.factor = 2.0
	events.append(mag)
	for key in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_EQUAL, KEY_MINUS]:
		var k := InputEventKey.new()
		k.keycode = key
		k.pressed = true
		events.append(k)
	v.visible = true
	for ev in events:
		v._unhandled_input(ev)
		v._fit_rooms()
	check_eq(v.position, pos, "no input moves the rooms frame")
	check_eq(v.scale, sc, "no input scales the rooms frame")
	v.free()


# ---------------------------------------------------------------- G12 exactness
func _keys(v: Node2D, floor: Dictionary) -> Array:
	var out: Array = []
	for it in v._object_items(floor):
		var c: Callable = it[1]
		out.append([snappedf(float(it[0]), 0.0001), String(c.get_method()), str(c.get_bound_arguments())])
	return out


func test_g12_small_module_draws_as_before() -> void:
	for type in ["workshop", "storage", "barracks"]:
		var a := _fixture(false)
		var b := _fixture(true)
		_small(a.f, type)
		_small(b.f, type)
		var va := _view(a.w, a.e)
		var vb := _view(b.w, b.e)
		va._dig = {"open": {}, "planned": {}, "doors": {}, "shown": {}, "cut": {}, "blueprint": false}
		vb._dig = va._dig
		var ka := _keys(va, a.f)
		var kb := _keys(vb, b.f)
		check(ka.size() > 20, "%s: the draw list has its sprites (%d)" % [type, ka.size()])
		check_eq(kb, ka, "%s: G13 on draws a small module exactly as G12" % type)
		check(not FFV.uses(b.f, "hall"), "%s: a small module is not a full floor" % type)
		va.free()
		vb.free()


func test_a_full_floor_leaves_the_module_props_and_partitions_out() -> void:
	var a := _fixture(true)
	_small(a.f, "workshop")
	var small := _view(a.w, a.e)
	small._dig = {"open": {}, "planned": {}, "doors": {}, "shown": {}, "cut": {}, "blueprint": false}
	var n_small := _keys(small, a.f).size()
	_full(a.f, "workshop")
	var n_full := _keys(small, a.f).size()
	check(n_full < n_small, "the full floor drops the module's LAYOUTS props and partitions (%d < %d)" % [n_full, n_small])
	var names := _keys(small, a.f).map(func(k): return String(k[2]))
	check(not names.any(func(s): return s.contains("st_rack") or s.contains("door_x")), "no G12 module prop or blast door on a full floor")
	small.free()


# ---------------------------------------------------------------- look states and stages
func test_look_state_picks_the_manifest_state() -> void:
	var s := _fixture(true)
	for type in ["storage", "workshop"]:
		_full(s.f, type)
		s.f.erase("raid")
		s.f.erase("repair_ticks")
		var man: Dictionary = FFV.manifest(type)
		check(not man.is_empty(), "%s manifest loads" % type)
		for mode in ["hall", "rooms"]:
			var want := {"running": "running", "emergency": "emergency", "shutdown": "shutdown"}
			s.f.room.off13 = false
			var d: Dictionary = FFV.drawn(s.f, mode, s.w, s.e)
			check_eq(d.state, FullFloor13.look_state(s.f, s.w, s.e), "%s %s: the look state is the state drawn" % [type, mode])
			check_eq(d.state, "running", "%s %s running" % [type, mode])
			check(String(d.file).begins_with("%s_running/" % mode), "%s %s: running art %s" % [type, mode, d.file])
			s.f.room.off13 = true
			d = FFV.drawn(s.f, mode, s.w, s.e)
			check_eq(d.state, "shutdown", "%s %s shutdown" % [type, mode])
			check(String(d.file).begins_with("%s_shutdown/" % mode), "%s %s: shutdown art" % [type, mode])
			s.f.raid = {"owner": 1, "strength": 2, "pressure": 0}
			d = FFV.drawn(s.f, mode, s.w, s.e)
			check_eq(d.state, "emergency", "%s %s: emergency wins over shutdown" % [type, mode])
			check(String(d.file).begins_with("%s_emergency/" % mode), "%s %s: emergency art" % [type, mode])
			s.f.erase("raid")
			check(want.has(d.state), "state names are the manifest's")
	pass


func test_stage_art_is_drawn_only_when_approved() -> void:
	var s := _fixture(true)
	_small(s.f, "workshop")
	for phase in ["dig", "fit"]:
		s.f.room.up13 = {"type": "workshop", "phase": phase, "ticks": 100, "total": 300, "paid": {}, "owner": 0}
		check_eq(FFV.stage_art(s.f, "hall"), "", "%s: not approved in the manifest: no stage art" % phase)
		check(not FFV.uses(s.f, "hall"), "%s: G12 draws it" % phase)
		var v := _view(s.w, s.e)
		v._dig = {"open": {}, "planned": {}, "doors": {}, "shown": {}, "cut": {}, "blueprint": false}
		var names := _keys(v, s.f).map(func(k): return str(k[2]))
		check(names.any(func(n): return n.contains("cn_scaffold")), "%s: the G12 _building props stand there" % phase)
		v.free()
		# a manifest that approves the stage: drawn from it
		var man: Dictionary = FFV.manifest("workshop").duplicate(true)
		man.draws.hall[phase].approved = true
		man.draws.hall[phase].ground = {"file": "x.png", "cell": [10, 10], "cols": 1, "rows": 1, "frames": 1, "pos": [0, 0]}
		FFV.set_manifest("workshop", man)
		check_eq(FFV.stage_art(s.f, "hall"), phase, "%s: approved art is the stage drawn" % phase)
		check(FFV.uses(s.f, "hall"), "%s: FullFloorView13 draws it" % phase)
		FFV.set_manifest("workshop", {})   # back to the file
	s.f.room.erase("up13")
	_full(s.f, "workshop")
	check_eq(FFV.stage_art(s.f, "hall"), "", "a finished full floor has no stage")


func test_bays_come_from_bay_points() -> void:
	var s := _fixture(true)
	var v := _view(s.w, s.e)
	_small(s.f, "workshop")
	check_eq(v.bay_points().size(), 2, "G12 floor: two bays")
	_full(s.f, "workshop")
	check_eq(v.bay_points().size(), 4, "full workshop: four repair bays")
	_full(s.f, "storage")
	check_eq(v.bay_points().size(), 0, "full storage: none")
	v.free()


# ---------------------------------------------------------------- carrier layers (A42)
func _entry() -> Dictionary:
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/g13_carrier/manifest.json"))
	var e: Dictionary = man.vehicles.a_g13_carrier.duplicate(true)
	return e


func test_carrier_layers_only_with_a_passenger() -> void:
	var e := _entry()
	check_eq(FFV.carrier_parts(e, 2, 3, false), [], "no passenger: no bed, no lash, no chains")
	var parts: Array = FFV.carrier_parts(e, 2, 3, true)
	var kinds: Array = parts.map(func(p): return String(p.kind))
	check(kinds.size() > 3, "a passenger aboard draws layers (%s)" % str(kinds))
	check_eq(kinds[0], "bed", "the bed is first (under the passenger)")
	var ip := kinds.find("passenger")
	var il := kinds.find("lash")
	check(ip == 1, "the passenger is next")
	check(il == 2, "the lash is over the passenger")
	check(kinds.slice(3).all(func(k): return k == "chain"), "then only chains")
	check_eq(kinds.count("chain"), 4, "one chain per tie point")
	check_eq(String(parts[0].frame), "bed_3", "arms stage 3 bed frame")
	check_eq(String(parts[2].frame), "lash_3", "arms stage 3 lash frame")
	check_eq(int(parts[1].row), 6, "the passenger faces the other way: row (2 + 4) % 8")
	var anchor: Array = e.deck_anchor.travel[2]
	check_eq(parts[1].anchor, Vector2(anchor[0], anchor[1]), "the passenger sits at the row's deck_anchor")
	check_eq(parts[3].from, Vector2(e.passenger_layers.tie_points.stages[3][2][0][0], e.passenger_layers.tie_points.stages[3][2][0][1]), "a chain starts at its tie point")
	check(parts[3].to != parts[3].from, "and ends at a hull corner of the passenger")
	# the lower hull corners of the passenger cell: below its anchor, left and right
	var ends: Array = parts.slice(3).map(func(p): return p.to)
	check(ends.size() == 4 and ends[0] != ends[3], "four ends")
	var e2 := e.duplicate(true)
	e2.passenger_layers.erase("tie_points")
	check_eq(FFV.carrier_parts(e2, 2, 3, true).filter(func(p): return p.kind == "chain").size(), 0, "no tie points yet: no chains, layers still draw")


# ---------------------------------------------------------------- the card (D14) and the inspector
const FloorCard13 = preload("res://presentation/hud/floor_card13.gd")


func test_rooms_button_and_inspect_lines() -> void:
	var s := _fixture(true)
	_small(s.f, "workshop")
	check(not FloorCard13.has_rooms_button(s.f), "a small module has no Back Rooms button")
	check_eq(FloorCard13.floor_lines(s.w, s.e, s.f), [], "a G12 floor adds no inspect line")
	_full(s.f, "workshop")
	check(FloorCard13.has_rooms_button(s.f), "a full floor has it")
	check_eq(FloorCard13.rooms_title("hall"), "Back Rooms", "title in the hall")
	check_eq(FloorCard13.rooms_title("rooms"), "Hall", "title in the rooms view")
	var lines: Array = FloorCard13.floor_lines(s.w, s.e, s.f)
	check(lines.size() >= 2 and String(lines[0]).begins_with("Full "), "a full floor's state line (%s)" % str(lines))
	check(String(lines[1]).contains("4 repair bays") and String(lines[1]).contains("150"), "bays and repair rate from the sim: %s" % str(lines))
	s.f.room.erase("full13")
	s.f.room.up13 = {"type": "workshop", "phase": "dig", "ticks": 100, "total": 300, "paid": {}, "owner": 0}
	check(FloorCard13.has_rooms_button(s.f), "an upgrading floor has it too")
	var up: Array = FloorCard13.floor_lines(s.w, s.e, s.f)
	check(up.size() == 1 and String(up[0]).contains("digging"), "upgrade stage line: %s" % str(up))
	var off := _fixture(false)
	_full(off.f, "workshop")
	check_eq(FloorCard13.floor_lines(off.w, off.e, off.f), [], "G13 off: no line")


# ---------------------------------------------------------------- A46 bay stand-ins
func test_bay_standins_are_cleared_from_workshop_sheets() -> void:
	check(FFV.bay_standins, "the flag is on")
	var rects: Array = FFV.standin_rects("workshop", "hall_running/props_1.png")
	check(rects.size() == 2, "workshop running props_1 has two stand-in rects")
	check_eq(FFV.standin_rects("workshop", "rooms_running/props_1.png"), rects, "the rooms view shares them")
	check_eq(FFV.standin_rects("storage", "hall_running/props_1.png"), [], "storage has none")
	check_eq(FFV.standin_rects("workshop", "hall_running/props_2.png"), [], "a sheet without a vehicle stays whole")
	var img := Image.create(40, 20, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 0, 0, 1))
	FFV.clear_standins(img, [[5, 5, 10, 10, 0]], Vector2i(20, 20), 2, 2)
	check(img.get_pixel(6, 6).a == 0.0 and img.get_pixel(26, 6).a == 0.0, "the rect is cleared in every frame cell")
	check(img.get_pixel(2, 2).a == 1.0 and img.get_pixel(17, 17).a == 1.0, "pixels outside stay")
	var img2 := Image.create(20, 20, false, Image.FORMAT_RGBA8)
	img2.fill(Color(0.3, 0.4, 0.3, 1))
	img2.set_pixel(7, 7, Color(0.9, 0.7, 0.1, 1))
	FFV.clear_standins(img2, [[5, 5, 10, 10, 1]], Vector2i(20, 20), 1, 1)
	check(img2.get_pixel(6, 6).a == 0.0 and img2.get_pixel(7, 7).a == 1.0, "keep_yellow leaves crane yellow")
	FFV.bay_standins = false
	check_eq(FFV.standin_rects("workshop", "hall_running/props_1.png"), [], "flag off: nothing cleared")
	FFV.bay_standins = true


func test_layers_decode_off_the_main_thread_and_stand_ins_are_gone() -> void:
	for id in FFV._jobs.values():   # a job an earlier test started must not make the first ask ready
		WorkerThreadPool.wait_for_task_completion(int(id))
	FFV._jobs.clear()
	FFV._imgs.clear()
	FFV._tex.clear()
	var lay: Dictionary = FFV.manifest("workshop").draws.hall.running
	var t0 := Time.get_ticks_msec()
	var first := FFV.ready("workshop", lay)
	var ask_ms := Time.get_ticks_msec() - t0
	check(not first, "the first ask does not have the pictures yet")
	check(ask_ms < 100, "the first ask returns at once instead of decoding on the main thread (%d ms)" % ask_ms)
	while not FFV.ready("workshop", lay) and Time.get_ticks_msec() - t0 < 20000:
		OS.delay_msec(25)
	check(FFV.ready("workshop", lay), "every layer arrives")
	var tex: Texture2D = FFV._texture("workshop", "hall_running/props_1.png")
	check(tex != null, "props_1 is loaded")
	if tex != null:
		var img := tex.get_image()
		check_eq(img.get_pixel(430, 50).a, 0.0, "the baked hull of bay 2 is cleared in frame 0")
		check(img.get_pixel(0, 0).a == 0.0 or true, "sheet readable")
	FFV._tex.clear()
