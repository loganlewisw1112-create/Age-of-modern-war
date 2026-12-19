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
		# B-129: the largest 0.25 step: the frame fits the content area now and would not at the next step up
		var fr := Rect2(v.position + r.position * v.scale.x, r.size * v.scale.x)
		check(CONTENT.encloses(fr), "%s: the whole frame %s fits the content area" % [type, str(fr)])
		var up: float = v.scale.x + 0.25
		check(r.size.x * up > CONTENT.size.x or r.size.y * up > CONTENT.size.y, "%s: scale %.2f is the largest step (%.2f would not fit)" % [type, v.scale.x, up])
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


## A52: a synthetic stage manifest, so the test needs no 25 s renders: one loop per stage, one flag per type and phase.
func _stage_man(storage_dig: bool, workshop_dig := false) -> Dictionary:
	var g := {"file": "x.png", "cell": [10, 10], "cols": 1, "rows": 1, "frames": 1, "pos": [0, 0]}
	var loop := {"frames": 1, "ms": 1000}
	var one := {"loop": loop, "ground": g}
	var view := {"crop": [0, 0, 10, 10], "origin": [0, 0]}
	return {"ad_pass": {"storage": {"dig": storage_dig, "fit": storage_dig}, "workshop": {"dig": workshop_dig, "fit": workshop_dig}},
		"views": {"storage": {"hall": view, "rooms": view}, "workshop": {"hall": view, "rooms": view}},
		"draws": {"storage": {"hall": {"dig1": one, "dig2": one, "fit1": one, "fit2": one}, "rooms": {"dig1": one, "dig2": one, "fit1": one, "fit2": one}},
			"workshop": {"hall": {"dig1": one, "dig2": one}, "rooms": {"dig1": one, "dig2": one}}}}


func _scaffold(v: Node2D, f: Dictionary) -> bool:
	v._dig = {"open": {}, "planned": {}, "doors": {}, "shown": {}, "cut": {}, "blueprint": false}
	return _keys(v, f).map(func(k): return str(k[2])).any(func(n): return n.contains("cn_scaffold"))


func test_stage_art_is_drawn_only_with_the_art_director_pass() -> void:
	var s := _fixture(true)
	for phase in ["dig", "fit"]:
		_small(s.f, "storage")
		s.f.room.up13 = {"type": "storage", "phase": phase, "ticks": 100, "total": 300, "paid": {}, "owner": 0}
		FFV.set_stage_manifest(_stage_man(false))
		check_eq(FFV.stage_art(s.f, "hall"), "", "%s: ad_pass false: no stage art" % phase)
		check(not FFV.uses(s.f, "hall"), "%s: G12 draws it" % phase)
		var v := _view(s.w, s.e)
		check(_scaffold(v, s.f), "%s: the G12 _building props stand there" % phase)
		v.free()
		FFV.set_stage_manifest(_stage_man(true))   # the flag is the only difference
		check_eq(FFV.stage_art(s.f, "hall"), phase, "%s: ad_pass true: the stage is drawn" % phase)
		check(FFV.uses(s.f, "hall") and FFV.uses(s.f, "rooms"), "%s: hall and Back Rooms views draw it" % phase)
		v = _view(s.w, s.e)
		check(not _scaffold(v, s.f), "%s: no G12 building site over the stage art" % phase)
		v.free()
	# workshop: false until the art director accepts, then the flag alone switches it on
	_small(s.f, "workshop")
	s.f.room.up13 = {"type": "workshop", "phase": "dig", "ticks": 100, "total": 300, "paid": {}, "owner": 0}
	FFV.set_stage_manifest(_stage_man(true, false))
	check_eq(FFV.stage_art(s.f, "hall"), "", "workshop ad_pass false: _building props")
	FFV.set_stage_manifest(_stage_man(true, true))
	check_eq(FFV.stage_art(s.f, "hall"), "dig", "workshop ad_pass true: its stage is drawn, no other change")
	s.f.room.erase("up13")
	_full(s.f, "workshop")
	check_eq(FFV.stage_art(s.f, "hall"), "", "a finished full floor has no stage")
	FFV.set_stage_manifest({})


func test_stage_loop_follows_the_sims_progress() -> void:
	var s := _fixture(true)
	_small(s.f, "storage")
	FFV.set_stage_manifest(_stage_man(true))
	var want := [[300, "dig", "dig1"], [160, "dig", "dig1"], [140, "dig", "dig2"], [1, "dig", "dig2"], [290, "fit", "fit1"], [10, "fit", "fit2"]]
	for w in want:
		s.f.room.up13 = {"type": "storage", "phase": w[1], "ticks": w[0], "total": 300, "paid": {}, "owner": 0}
		check_eq(FFV.stage_sub(s.f, "hall"), String(w[2]), "%s with %d of 300 ticks left" % [w[1], w[0]])
		check_eq(String(FFV.drawn(s.f, "rooms").get("stage", "")), String(w[2]), "the Back Rooms view picks the same loop")
	FFV.set_stage_manifest({})


func test_shipped_stage_manifest_flags_and_files() -> void:
	FFV.set_stage_manifest({})
	var m := FFV.stage_manifest()
	check(bool(m.ad_pass.storage.dig) and bool(m.ad_pass.storage.fit), "storage dig and fit: ART DIRECTOR PASS (ad29)")
	check(not bool(m.ad_pass.workshop.dig) and not bool(m.ad_pass.workshop.fit), "workshop: no pass yet")
	for view in ["hall", "rooms"]:
		for sub in ["dig1", "dig2", "fit1", "fit2"]:
			var d: Dictionary = m.draws.storage[view][sub]
			check(FileAccess.file_exists("res://assets/art/g13_floor_stages/" + String(d.ground.file)), "%s %s: sheet exists" % [view, sub])
			check_eq(int(d.ground.frames), int(d.loop.frames), "%s %s: one cell a picked frame" % [view, sub])


## A53 (B-144): the carrier's deck frame is read from the sim's portal_view fields: kneel / rise play the manifest clips, the work stage the pallets
## clip by the sim's own pallet_step (empty bed only at 0), goods aboard off the portal draw the strapped deck.
func test_deck_frame_follows_the_sims_view_fields() -> void:
	var clips: Dictionary = FFV.carrier_entry().get("clips", {})
	var pal: Array = clips.pallets.frames
	check_eq(pal.size(), 6, "the manifest pallets clip has 6 steps")
	for step in range(1, 7):
		check_eq(FFV.deck_frame({"stage": "work", "cargo": step * 40, "capacity": 240, "pallet_step": step, "shown": step * 40, "progress": 500}, step * 40), String(pal[step - 1]), "work, pallet_step %d: pallets_%d" % [step, step])
	# ORCH: the view computes the step from cargo itself, ceil(6*cargo/capacity), 1..6 when cargo > 0; empty only at cargo 0
	for c in [[0, 0], [1, 1], [40, 1], [41, 2], [100, 3], [200, 5], [239, 6], [240, 6], [300, 6]]:
		check_eq(FFV.pallet_step_of(int(c[0]), 240), int(c[1]), "cargo %d of 240: step %d" % [c[0], c[1]])
	check_eq(FFV.deck_frame({"stage": "work", "cargo": 1, "capacity": 240, "pallet_step": 0}), String(pal[0]), "one unit aboard is already pallets_1, not a bare bed")
	check_eq(FFV.deck_frame({"stage": "work", "cargo": 100, "capacity": 240, "pallet_step": 0}), String(pal[2]), "100 of 240 aboard: pallets_3 (ceil), whatever the sim's pallet_step says")
	# the sim moves goods in the first tick of the work stage: an unload's cargo is already 0 while 250 are still shown, a load's cargo is already 250 while 0 are shown
	check_eq(FFV.deck_frame({"stage": "work", "op": "unload", "cargo": 0, "shown": 250, "capacity": 450, "pallet_step": 3}), String(pal[3]), "unload work, 250 of 450 still shown, cargo 0: pallets_4 (ceil), not a bare bed")
	check_eq(FFV.deck_frame({"stage": "work", "op": "unload", "cargo": 0, "shown": 0, "capacity": 450, "pallet_step": 0}), "kneel_3", "unload work finished: the empty bed (cargo 0, nothing shown)")
	check_eq(FFV.deck_frame({"stage": "work", "op": "load", "cargo": 250, "shown": 0, "capacity": 450, "pallet_step": 0}), String(pal[0]), "load work start: goods aboard, never a bare bed (pallets_1)")
	check_eq(FFV.deck_frame({"stage": "work", "op": "load", "cargo": 250, "shown": 200, "capacity": 450, "pallet_step": 3}), String(pal[2]), "load work, 200 of 450 shown: pallets_3 (ceil)")
	check_eq(FFV.deck_frame({"stage": "work", "pallet_step": 0, "shown": 0, "progress": 0}, 0), "kneel_3", "work with nothing shown: the empty kneeled bed")
	var kn: Array = clips.kneel.frames
	for i in kn.size():
		check_eq(FFV.deck_frame({"stage": "kneel", "shown": 0, "progress": int(1000.0 * (float(i) + 0.5) / float(kn.size()))}), String(kn[i]), "kneel, step %d" % i)
	var ri: Array = clips.rise.frames
	check_eq(FFV.deck_frame({"stage": "rise", "shown": 0, "progress": 0}), String(ri[0]), "rise starts at the kneeled frame")
	check_eq(FFV.deck_frame({"stage": "rise", "shown": 0, "progress": 1000}), String(ri[ri.size() - 1]), "rise ends at the standing frame")
	check_eq(FFV.deck_frame({"stage": "rise", "shown": 6, "progress": 500}), "goods_travel", "a loaded deck rises strapped, not empty")
	check_eq(FFV.deck_frame({"stage": "kneel", "shown": 6, "progress": 0}), "goods_travel", "an unload starts with the goods still aboard")
	check_eq(FFV.deck_frame({"stage": "kneel", "shown": 0, "cargo": 250, "progress": 0}), "goods_travel", "an unload kneel: the sim shows 0 but the deck holds 250: strapped goods, not a bare bed")
	check_eq(FFV.deck_frame({"stage": "kneel", "shown": 0, "cargo": 0, "progress": 0}), String(kn[0]), "a load kneel with nothing aboard: the kneel clip")
	check_eq(FFV.deck_frame({}, 40), "goods_travel", "off the portal, goods aboard: never a bare bed")
	check_eq(FFV.deck_frame({}, 0), "", "empty and not at the portal: the body is left alone")
	check(FFV.carrier_states() != null and FFV.state_pic("kneel_0", 2) != null and FFV.state_pic("nope", 2) == null, "the states sheet loads, a frame is its own texture")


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
	# B-145: the button works during an upgrade once the stage art is drawn (not on a finished floor's rule alone)
	check(FloorCard13.rooms_enabled(s.f) == (FFV.stage_art(s.f, "hall") != ""), "upgrading: enabled exactly when stage art is drawn")
	s.f.room.up13.type = "storage"
	var stage_drawn: bool = FFV.stage_art(s.f, "hall") != ""
	check(stage_drawn and FloorCard13.rooms_enabled(s.f), "an upgrading storage floor with drawn stage art: Back Rooms enabled")
	s.f.room.up13.type = "nonsense"
	check(not FloorCard13.rooms_enabled(s.f), "no stage art for the type: still disabled")
	s.f.room.up13.type = "workshop"
	var wsd: bool = FFV.stage_art(s.f, "hall") != ""
	check(FloorCard13.rooms_enabled(s.f) == wsd, "workshop stage follows its ad_pass (%s)" % str(wsd))
	var off := _fixture(false)
	_full(off.f, "workshop")
	check_eq(FloorCard13.floor_lines(off.w, off.e, off.f), [], "G13 off: no line")


# ---------------------------------------------------------------- A46 / B-128 bay stand-ins
const WS_DIR := "res://assets/art/g13_floor_workshop/"
## SHA-256 of frame 0 of the Workshop hall composite WITH the stand-ins, per state: the approved art,
## taken from a fresh kit build (K.build phase 0, seed 3, cropped to the preview crop) of the approved generators, NOT from the exported assets:
## .plan/g13/run/tmp/s2-wp11i/kit_hash.gd, evidence/s2/wp11i-kit-hash.log; export check evidence/s2/wp11i-verify-*.log).
const APPROVED_F0 := {"running": "25c16aec9fdd42cb543749fbf237dfc6a9b8e9a9748042cfe3337ba25d9ba3d3", "emergency": "e77d28b77a36800a16f9ed29dd624c3da1bd1459fa0d4ce1bd734842d42b1f1b", "shutdown": "4ed73b74629ac6d96f1f9400cded4ece67fd75aa91e380b3a87ae06b74e6c336"}


func _sheet_cell0(rec: Dictionary) -> Image:
	var im := Image.load_from_file(ProjectSettings.globalize_path(WS_DIR + String(rec.file)))
	im.convert(Image.FORMAT_RGBA8)
	return im.get_region(Rect2i(0, 0, int(rec.cell[0]), int(rec.cell[1])))


## Frame 0 of a hall picture as the manifest composes it (ground, shadow, props in order); the stand-in layer only with `standins`.
func _composite0(lay: Dictionary, standins: bool) -> Image:
	var comp := Image.load_from_file(ProjectSettings.globalize_path(WS_DIR + String(lay.ground.file)))
	comp.convert(Image.FORMAT_RGBA8)
	var order: Array = [lay.shadow]
	order.append_array(lay.props)
	for rec in order:
		if rec.is_empty() or (bool(rec.get("standin", false)) and not standins):
			continue
		var c := _sheet_cell0(rec)
		comp.blend_rect(c, Rect2i(Vector2i.ZERO, c.get_size()), Vector2i(int(rec.pos[0]), int(rec.pos[1])))
	return comp


func _sha(im: Image) -> String:
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	hc.update(im.get_data())
	return hc.finish().hex_encode()


func test_bay_standins_are_their_own_props() -> void:
	for st in ["running", "emergency", "shutdown"]:
		var props: Array = FFV.manifest("workshop").draws.hall[st].props
		var n := 0
		for i in props.size():
			if bool(props[i].get("standin", false)):
				n += 1
				check_eq(i, props.size() - 1, "%s: the stand-in layer is drawn last" % st)
				check(String(props[i].file).ends_with("/standin.png"), "%s: its own sheet (%s)" % [st, props[i].file])
		check_eq(n, 1, "%s: exactly one stand-in layer" % st)
		for i in props.size() - 1:
			check(not String(props[i].file).contains("standin"), "%s: props_%d is plain" % [st, i])
	for type in ["storage", "workshop"]:
		for mode in ["hall", "rooms"]:
			for st in ["running", "emergency", "shutdown"]:
				if type == "workshop" and mode == "hall":
					continue
				for p in FFV.manifest(type).draws[mode][st].props:
					check(not bool(p.get("standin", false)), "%s %s %s: no stand-in layer" % [type, mode, st])


func test_no_standin_is_drawn() -> void:
	FFV.threaded = false
	FFV._tex.clear()
	var lay: Dictionary = FFV.manifest("workshop").draws.hall.running
	var sd := {}
	var plain := 0
	for p in lay.props:
		if bool(p.get("standin", false)):
			sd = p
		else:
			plain += 1
	check(not sd.is_empty() and FFV.skipped(sd), "the stand-in layer is skipped")
	var base := 0
	for key in ["ground", "ground_anim", "shadow"]:
		base += 1 if lay.get(key, {}).has("file") else 0
	check_eq(FFV._layer_files(lay).size(), base + plain, "ground, ground_anim (when the picture has one), shadow and the plain props only")
	check(FFV.ready("workshop", lay), "the picture is ready without it")
	check(not FFV._tex.has(WS_DIR + String(sd.file)), "the stand-in sheet is never loaded")
	FFV.show_standins = true
	check(not FFV.skipped(sd) and FFV._layer_files(lay).has(String(sd.file)), "the flag brings it back")
	FFV.show_standins = false
	var ci := Node2D.new()
	var s := _fixture(true)
	_full(s.f, "workshop")
	var items: Array = FFV.prop_items(ci, s.f, "hall", s.w, s.e, 0.0, Color.WHITE)
	check_eq(items.size(), plain, "the sorted pass gets the plain props only (%d)" % items.size())
	ci.free()
	FFV._tex.clear()
	FFV.threaded = true


func test_composite_with_standins_is_the_approved_art() -> void:
	for st in ["running", "emergency", "shutdown"]:
		var lay: Dictionary = FFV.manifest("workshop").draws.hall[st]
		var full := _composite0(lay, true)
		check_eq(_sha(full), APPROVED_F0[st], "%s: frame 0 with the stand-ins is the approved picture" % st)
		var bare := _composite0(lay, false)
		var sd: Dictionary = lay.props[lay.props.size() - 1]
		var box := Rect2i(int(sd.pos[0]), int(sd.pos[1]), int(sd.cell[0]), int(sd.cell[1]))
		var inside := 0
		var outside := 0
		var da := full.get_data().to_int32_array()
		var db := bare.get_data().to_int32_array()
		for i in da.size():
			if da[i] != db[i]:
				if box.has_point(Vector2i(i % full.get_width(), i / full.get_width())):
					inside += 1
				else:
					outside += 1
		check(inside > 1000, "%s: dropping the layer removes the vehicles (%d px)" % [st, inside])
		check_eq(outside, 0, "%s: and nothing outside the layer's box" % st)


func test_layers_decode_off_the_main_thread() -> void:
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
	check(not FFV._tex.has(WS_DIR + "hall_running/standin.png"), "the stand-in sheet is not decoded")
	FFV._tex.clear()


# ---------------------------------------------------------------- B-131 the lockdown seal line on a full floor
const BunkerHud = preload("res://presentation/hud/bunker_hud.gd")


func test_sealed_line_follows_the_full_floor_back_rooms() -> void:
	var s := _fixture(true)
	_full(s.f, "workshop")
	var hall := Vector2.ZERO
	var back := Vector2.ZERO
	for y in range(-10, 60):
		for x in range(-10, 60):
			var p := Vector2(x + 0.5, y + 0.5)
			var in_back: bool = FT.back_room_at("workshop", Vector2i(x, y)) != ""
			if hall == Vector2.ZERO and Floor11.in_room(p) and not in_back:
				hall = p
			if back == Vector2.ZERO and in_back:
				back = p
	check(hall != Vector2.ZERO and back != Vector2.ZERO, "the layout has a hall point the G12 room test claims and a back room point")
	s.f.lockdown = true
	for case in [[hall, false], [back, true]]:
		var u := {"id": 9001, "ufp": case[0], "uorder": {"phase": "blocked", "floor_id": int(s.f.id) + 1}}
		(s.f.vehicles as Array).append(u)
		var line := BunkerHud.activity(s.w, s.e, u)
		check_eq(line.begins_with("Sealed in by the lockdown"), bool(case[1]), "%s point at %s: %s" % ["back room" if bool(case[1]) else "hall", str(case[0]), line])
		(s.f.vehicles as Array).erase(u)
	s.f.lockdown = false
	var u2 := {"id": 9002, "ufp": back, "uorder": {"phase": "blocked", "floor_id": int(s.f.id) + 1}}
	(s.f.vehicles as Array).append(u2)
	check(not BunkerHud.activity(s.w, s.e, u2).begins_with("Sealed in"), "no lockdown: never sealed")
