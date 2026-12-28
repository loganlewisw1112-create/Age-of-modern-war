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
			"workshop": {"hall": {"dig1": one, "dig2": one, "fit1": one, "fit2": one}, "rooms": {"dig1": one, "dig2": one, "fit1": one, "fit2": one}}}}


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
	# total 300: the sim's dig is 200 ticks and its fit 100; `ticks` is what is left of the current phase only (B-221)
	var want := [[200, "dig", "dig1"], [101, "dig", "dig1"], [100, "dig", "dig2"], [1, "dig", "dig2"], [100, "fit", "fit1"], [51, "fit", "fit1"], [50, "fit", "fit2"], [1, "fit", "fit2"]]
	for w in want:
		s.f.room.up13 = {"type": "storage", "phase": w[1], "ticks": w[0], "total": 300, "paid": {}, "owner": 0}
		check_eq(FFV.stage_sub(s.f, "hall"), String(w[2]), "%s with %d ticks left of its own phase (total 300)" % [w[1], w[0]])
		check_eq(String(FFV.drawn(s.f, "rooms").get("stage", "")), String(w[2]), "the Back Rooms view picks the same loop")
	FFV.set_stage_manifest({})


## B-221: a real upgrade, every tick sampled: each of dig1, dig2, fit1 and fit2 is shown for half of its own phase (the sim's dig is 2/3 of the order, its fit the rest).
func _sample_upgrade(type: String) -> Dictionary:
	var w := make_world({"network13": true})
	w.factions[0].stage = 8
	w.factions[0].credits = 50000
	for k in ["ore", "timber", "salvage"]:
		w.factions[0].stock[k] = 20000
	var e := _entrance(w)
	var f: Dictionary = e.understrike_floors[0]
	_small(f, type)
	f.room.id = w._new_id()
	FFV.set_stage_manifest(_stage_man(true, true))
	w.submit({"type": "network13_upgrade_floor", "issuer": 0, "building_id": int(e.id), "floor_id": int(f.id)})
	var seen := {}   # sub -> ticks it was drawn
	var phase_len := {"dig": 0, "fit": 0}
	for i in 4000:
		w.step()
		if not f.room.has("up13"):
			break
		var sub := FFV.stage_sub(f, "hall")
		seen[sub] = int(seen.get(sub, 0)) + 1
		var ph := String(f.room.up13.phase)
		phase_len[ph] = maxi(int(phase_len[ph]), int(f.room.up13.ticks) + 1)   # the phase's own length: the most ticks it had left (a parked vehicle can hold it at 0 longer)
	seen["_len"] = phase_len
	seen["_done"] = f.room.has("full13")
	FFV.set_stage_manifest({})
	return seen


func test_every_stage_loop_shows_for_its_share_of_its_own_phase() -> void:
	for type in ["storage", "workshop"]:
		var seen := _sample_upgrade(type)
		check(bool(seen._done), "%s: the upgrade finished" % type)
		var ln: Dictionary = seen._len
		check(int(ln.dig) > 10 and int(ln.fit) > 10, "%s: both phases ran (%s)" % [type, str(ln)])
		for sub in ["dig1", "dig2", "fit1", "fit2"]:
			var plen: int = int(ln[sub.substr(0, 3)])
			var want: int = plen / 2 if sub.ends_with("1") else plen - plen / 2
			var got: int = int(seen.get(sub, 0))
			check(got >= want - 2 and got <= want + (2 if sub.ends_with("1") else 80), "%s %s shown %d ticks of its phase's %d (about %d; the second may also hold while a vehicle is moved off)" % [type, sub, got, plen, want])
		check(not seen.has(""), "%s: some stage was drawn on every upgrading tick" % type)


## B-222: no room label, bay words, bay brackets or lamp pools over a stage picture; G12's stay when the stage art has no pass.
func test_stage_picture_holds_the_room_so_the_g12_overlay_is_hidden() -> void:
	var s := _fixture(true)
	_small(s.f, "storage")
	s.f.room.up13 = {"type": "storage", "phase": "fit", "ticks": 100, "total": 300, "paid": {}, "owner": 0}
	var v := _view(s.w, s.e)
	FFV.set_stage_manifest(_stage_man(false))
	check(not v._picture_holds_room(s.f), "no stage pass: the G12 room label, bays and lamps stay")
	FFV.set_stage_manifest(_stage_man(true))
	check(v._picture_holds_room(s.f), "stage art drawn (fit): the picture holds the room, the overlay is hidden")
	s.f.room.up13.phase = "dig"
	check(v._picture_holds_room(s.f), "stage art drawn (dig): hidden too")
	s.f.room.erase("up13")
	check(not v._picture_holds_room(s.f), "a small module with no upgrade keeps its labels")
	_full(s.f, "workshop")
	check(v._picture_holds_room(s.f), "a finished full floor still hides them")
	FFV.set_stage_manifest({})
	v.free()


func test_shipped_stage_manifest_flags_and_files() -> void:
	FFV.set_stage_manifest({})
	var m := FFV.stage_manifest()
	check(bool(m.ad_pass.storage.dig) and bool(m.ad_pass.storage.fit), "storage dig and fit: ART DIRECTOR PASS (ad29)")
	check(bool(m.ad_pass.workshop.dig) and bool(m.ad_pass.workshop.fit), "workshop dig and fit: ART DIRECTOR PASS (ad35, review 7)")
	for type in ["storage", "workshop"]:
		for view in ["hall", "rooms"]:
			for sub in ["dig1", "dig2", "fit1", "fit2"]:
				var d: Dictionary = m.draws[type][view][sub]
				check(FileAccess.file_exists("res://assets/art/g13_floor_stages/" + String(d.ground.file)), "%s %s %s: sheet exists" % [type, view, sub])
				check_eq(int(d.ground.frames), int(d.loop.frames), "%s %s %s: one cell a picked frame" % [type, view, sub])
				check(int(d.ground.frames) >= 8, "%s %s %s: a real loop (>= 8 picked frames)" % [type, view, sub])


## FLR-02-R (workshop): with the SHIPPED manifest, the Vehicle workshop's dig and fit-out draw their stage frames (the whole hall as one picture, no G12 building
## site over it); with ad_pass false in the same manifest, the G12 `_building` props stand there instead. The flag is the only difference.
func test_workshop_stage_frames_with_the_shipped_manifest() -> void:
	var s := _fixture(true)
	FFV.set_stage_manifest({})
	var shipped: Dictionary = FFV.stage_manifest()
	for phase in ["dig", "fit"]:
		_small(s.f, "workshop")
		s.f.room.up13 = {"type": "workshop", "phase": phase, "ticks": 250, "total": 300, "paid": {}, "owner": 0}
		FFV.set_stage_manifest(shipped.duplicate(true))
		check_eq(FFV.stage_art(s.f, "hall"), phase, "workshop %s: shipped ad_pass true: stage art" % phase)
		for mode in ["hall", "rooms"]:
			var d: Dictionary = FFV.drawn(s.f, mode)
			check_eq(String(d.get("stage", "")), phase + "1", "workshop %s %s: first loop in the first half" % [phase, mode])
			check(String(d.get("file", "")).begins_with("workshop_%s_%s/" % [phase, mode]), "workshop %s %s: the workshop's own sheet (%s)" % [phase, mode, d.get("file", "")])
			s.f.room.up13.ticks = 20
			check_eq(String(FFV.drawn(s.f, mode).get("stage", "")), phase + "2", "workshop %s %s: second loop in the second half" % [phase, mode])
			s.f.room.up13.ticks = 250
		var v := _view(s.w, s.e)
		check(not _scaffold(v, s.f), "workshop %s: no G12 building site over the stage frames" % phase)
		v.free()
		var off: Dictionary = shipped.duplicate(true)
		off.ad_pass.workshop[phase] = false
		FFV.set_stage_manifest(off)
		check_eq(FFV.stage_art(s.f, "hall"), "", "workshop %s: ad_pass false: no stage art" % phase)
		v = _view(s.w, s.e)
		check(_scaffold(v, s.f), "workshop %s: ad_pass false: the G12 _building props stand there" % phase)
		v.free()
	FFV.set_stage_manifest({})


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
	# B-163: with goods aboard, kneel / rise play the loaded clip of the deck's pallet step (kneel_goods_<p> / rise_goods_<p>), never the bare bed
	# and never the standing goods_travel frame while the body is going down or up
	check_eq(FFV.deck_frame({"stage": "rise", "shown": 250, "cargo": 250, "capacity": 450, "progress": 0}), _dkf(clips, "rise_goods_4", 0), "a loaded deck (250 of 450: step 4) starts its rise kneeled, with its pallets")
	check_eq(FFV.deck_frame({"stage": "rise", "shown": 250, "cargo": 250, "capacity": 450, "progress": 999}), _dkf(clips, "rise_goods_4", 3), "and ends it standing, with its pallets")
	check_eq(FFV.deck_frame({"stage": "kneel", "shown": 450, "capacity": 450, "progress": 0}), _dkf(clips, "kneel_goods_6", 0), "an unload starts standing with the goods still aboard (step 6)")
	check_eq(FFV.deck_frame({"stage": "kneel", "shown": 0, "cargo": 250, "capacity": 450, "progress": 600}), _dkf(clips, "kneel_goods_4", 2), "an unload kneel: the sim shows 0 but the deck holds 250: the loaded kneel at step 4, not a bare bed")
	for p in range(1, 7):
		check_eq(clips.get("kneel_goods_%d" % p, {}).get("frames", []), ["kneel_goods_%d_0" % p, "kneel_goods_%d_1" % p, "kneel_goods_%d_2" % p, "kneel_goods_%d_3" % p], "manifest clip kneel_goods_%d" % p)
		var back: Array = (clips.get("kneel_goods_%d" % p, {}).get("frames", []) as Array).duplicate()
		back.reverse()
		check_eq(clips.get("rise_goods_%d" % p, {}).get("frames", []), back, "manifest clip rise_goods_%d plays kneel_goods_%d backwards" % [p, p])
	check_eq(FFV.deck_frame({"stage": "kneel", "shown": 0, "cargo": 0, "progress": 0}), String(kn[0]), "a load kneel with nothing aboard: the kneel clip")
	check_eq(FFV.deck_frame({}, 40), "goods_travel", "off the portal, goods aboard: never a bare bed")
	check_eq(FFV.deck_frame({}, 0), "", "empty and not at the portal: the body is left alone")
	check(FFV.carrier_states() != null and FFV.state_pic("kneel_0", 2) != null and FFV.state_pic("nope", 2) == null, "the states sheet loads, a frame is its own texture")


func _dkf(clips: Dictionary, clip: String, i: int) -> String:
	var f: Array = clips.get(clip, {}).get("frames", [])
	return String(f[i]) if i < f.size() else "<no clip %s>" % clip


# ---------------------------------------------------------------- B-163: the deck walked tick by tick through the sim's own kneels
const DK_LINKS = preload("res://sim/systems/links13.gd")
const DK_TRIPS = preload("res://sim/systems/trips13.gd")
const DK_STOCK = preload("res://sim/systems/stock13.gd")
const DK_WANT := 250
const DK_HAVE := 300


## Bunkers A and B joined by one open link, an empty carrier in A's bay, DK_HAVE fuel in A's Storage, a job A -> B for DK_WANT of it
## (the same fixture as test_portal_load13).
func _dk_job(w: SimWorld, want := DK_WANT, have := DK_HAVE) -> Dictionary:
	w.factions[0].stock["fuel"] = 5000
	var a := _entrance(w)
	var b := _entrance(w)
	if a.is_empty() or b.is_empty():
		return {}
	for e in [a, b]:
		e.understrike_floors[2].room = {"id": w._new_id(), "type": "storage", "remaining_ticks": 0}
		if have > DK_STOCK.CAP_SMALL:   # a full load needs a full Storage
			e.understrike_floors[2].room.full13 = "storage"
		e.understrike_floors[0].vehicles = []
	var pa := DK_LINKS.build_portal_now(w, a, a.understrike_floors[0], 3)
	var pb := DK_LINKS.build_portal_now(w, b, b.understrike_floors[0], 3)
	if pa < 0 or pb < 0:
		return {}
	var net: Dictionary = w.sys_state.network13
	var lid := w._new_id()
	var cells: Array = []
	for i in 21:
		cells.append(Vector2i(i, 0))
	net.links[lid] = {"id": lid, "a": mini(pa, pb), "b": maxi(pa, pb), "route": cells, "length": 20, "state": "open", "hp": 800, "max_hp": 800, "lined": false}
	net.portals[pa].link = lid
	net.portals[pb].link = lid
	var carrier := Understrike.park_practice_vehicle(w, a, a.understrike_floors[0], "a_g13_carrier")
	if carrier.is_empty() or DK_STOCK.put(w, a, "fuel", have) != have:
		return {}
	var ship := {"id": w._new_id(), "owner": 0, "order": -1, "from": int(a.id), "to": int(b.id), "carrier": int(carrier.id), "trip": -1,
		"state": "assigned", "goods": {}, "want": {"fuel": want}, "ticks": 0, "reason": ""}
	if DK_TRIPS.start_carrier(w, ship) != "":
		return {}
	net.shipments = {int(ship.id): ship}
	return {"lid": lid, "carrier": carrier, "ship": ship}


## Body height (0 standing .. 3 kneeled, the kneel clip's frame) and deck step (0 bare .. 6, the pallets clip's step) of a whole-carrier frame.
func _dk_pose(frame: String) -> Vector2i:
	if frame == "":
		return Vector2i(0, 0)
	if frame == "goods_travel":
		return Vector2i(0, 6)
	if frame.begins_with("towers_goods_") or frame.begins_with("ramp_a_goods_"):   # B-203: the kneeled deck with the doors moving, step p aboard
		var g := frame.split("_")
		return Vector2i(3, int(g[g.size() - 2]))
	if frame.begins_with("towers_") or frame.begins_with("ramp_"):   # B-201: the kneeled bed with the doors moving, no goods
		return Vector2i(3, 0)
	if frame.begins_with("pallets_"):
		return Vector2i(3, int(frame.substr(8)))
	if frame.begins_with("kneel_goods_"):
		var p := frame.split("_")
		return Vector2i(int(p[3]), int(p[2]))
	if frame.begins_with("kneel_"):
		return Vector2i(int(frame.substr(6)), 0)
	return Vector2i(-99, -99)


## Steps the sim until `done` (a Callable taking the trip) or the trip ends; one record per tick the carrier kneels at a portal:
## {tick, op, stage, frame, pose}, the frame being exactly what the view draws (FFV.deck_frame of Trips13.portal_view and the cargo).
func _dk_walk(w: SimWorld, s: Dictionary, done: Callable, limit: int) -> Array:
	var out: Array = []
	for i in limit:
		w.step()
		var t: Dictionary = w.sys_state.network13.trips.get(int(s.ship.trip), {})
		if t.is_empty():
			break
		if t.has("kneel"):
			var cargo := 0
			for g in DK_TRIPS.goods_of(s.carrier).values():
				cargo += int(g)
			var f := FFV.deck_frame(DK_TRIPS.portal_view(w, t), cargo)
			out.append({"tick": w.tick, "op": String(t.kneel.op), "stage": String(t.kneel.stage), "frame": f, "pose": _dk_pose(f)})
		if done.call(t):
			break
	return out


## Every pair of consecutive ticks of one kneel moves the body at most one kneel frame and the deck at most one pallet step; every frame is a real
## states-sheet frame; each kneel starts and ends standing and touches the kneeled pose. Returns the "op:stage" order seen.
func _dk_check(rec: Array, what: String) -> Array:
	var jumps: Array = []
	var unknown: Array = []
	var order: Array = []
	for i in rec.size():
		var r: Dictionary = rec[i]
		var key := "%s:%s" % [r.op, r.stage]
		if order.is_empty() or order[-1] != key:
			order.append(key)
		if String(r.frame) != "" and FFV.state_pic(String(r.frame), 2) == null:
			unknown.append("tick %d %s" % [r.tick, r.frame])
		if i > 0 and int(rec[i - 1].tick) == int(r.tick) - 1:
			var a: Vector2i = rec[i - 1].pose
			var b: Vector2i = r.pose
			if absi(b.x - a.x) > 1 or absi(b.y - a.y) > 1:
				jumps.append("tick %d %s: %s %s -> %s %s" % [r.tick, key, rec[i - 1].frame, str(a), r.frame, str(b)])
	check_eq(jumps, [], "%s: body height and deck step never jump between two ticks" % what)
	check_eq(unknown, [], "%s: every deck frame is drawn from the states sheet" % what)
	for op in ["load", "unload"]:
		var mine := rec.filter(func(r): return String(r.op) == op)
		if mine.is_empty():
			continue
		check_eq((mine[0].pose as Vector2i).x, 0, "%s: the %s kneel starts standing" % [what, op])
		check_eq((mine[-1].pose as Vector2i).x, 0, "%s: the %s rise ends standing" % [what, op])
		check(mine.any(func(r): return (r.pose as Vector2i).x == 3), "%s: the %s goes down to the kneeled pose" % [what, op])
	return order


func test_b163_deck_is_continuous_through_a_full_load_and_unload() -> void:
	var w := make_world({"network13": true})
	var s := _dk_job(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var rec := _dk_walk(w, s, func(_t): return false, 4000)
	var order := _dk_check(rec, "load at A, unload at B")
	check_eq(order, ["load:kneel", "load:work", "load:rise", "unload:kneel", "unload:work", "unload:rise"], "both kneels walked")
	var cap := FFV.pallet_step_of(DK_WANT, SimWorld.Network13.Freight13.load_max())
	var rise := rec.filter(func(r): return String(r.op) == "load" and String(r.stage) == "rise")
	var kneel := rec.filter(func(r): return String(r.op) == "unload" and String(r.stage) == "kneel")
	check(not rise.is_empty() and rise.all(func(r): return (r.pose as Vector2i).y == cap), "the loaded rise shows the %d goods at step %d on every tick" % [DK_WANT, cap])
	check(not kneel.is_empty() and kneel.all(func(r): return (r.pose as Vector2i).y == cap), "the unload kneel shows the %d goods at step %d on every tick" % [DK_WANT, cap])


func test_b163_deck_is_continuous_through_a_turn_back_unload() -> void:
	var w := make_world({"network13": true})
	var s := _dk_job(w)
	if not check(not s.is_empty(), "fixture"):
		return
	_dk_walk(w, s, func(t): return String(t.phase) == "in_link" and int(t.pos) > 2000 and int(t.pos) < 18000, 3000)
	if not check_eq(DK_LINKS.cut(w, int(s.lid), "cave_in"), "", "a cave-in ahead"):
		return
	var rec := _dk_walk(w, s, func(_t): return false, 6000)
	var order := _dk_check(rec, "turn-back unload at A")
	check_eq(order, ["unload:kneel", "unload:work", "unload:rise"], "the turned-back carrier kneels, unloads and rises")
	var kneel := rec.filter(func(r): return String(r.stage) == "kneel")
	check(not kneel.is_empty() and kneel.all(func(r): return (r.pose as Vector2i).y > 0), "the turn-back kneel goes down with the goods aboard")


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
		if rec.has("scaffold"):   # B-346: the approved picture has the scaffold, now a sheet of its own on top of its layer
			c = _sheet_cell0(rec.scaffold)
			comp.blend_rect(c, Rect2i(Vector2i.ZERO, c.get_size()), Vector2i(int(rec.scaffold.pos[0]), int(rec.scaffold.pos[1])))
	return comp


func _sha(im: Image) -> String:
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	hc.update(im.get_data())
	return hc.finish().hex_encode()


func test_bay_standins_are_their_own_props() -> void:
	for mode in ["hall", "rooms"]:   # B-290: the Back Rooms picture had painted vehicles too; they are now a stand-in layer of their own, as in the hall
		for st in ["running", "emergency", "shutdown"]:
			var props: Array = FFV.manifest("workshop").draws[mode][st].props
			var n := 0
			for i in props.size():
				if bool(props[i].get("standin", false)):
					n += 1
					check_eq(i, props.size() - 1, "%s %s: the stand-in layer is drawn last" % [mode, st])
					check(String(props[i].file).ends_with("/standin.png"), "%s %s: its own sheet (%s)" % [mode, st, props[i].file])
			check_eq(n, 1, "%s %s: exactly one stand-in layer" % [mode, st])
			for i in props.size() - 1:
				check(not String(props[i].file).contains("standin"), "%s %s: props_%d is plain" % [mode, st, i])
	for mode in ["hall", "rooms"]:
		for st in ["running", "emergency", "shutdown"]:
			for p in FFV.manifest("storage").draws[mode][st].props:
				check(not bool(p.get("standin", false)), "storage %s %s: no stand-in layer" % [mode, st])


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


## Slice 4: a raid or a lockdown changes the look, and the floor went bare, walls and all, until the seven sheets of the new look were decoded.
func test_s4_a_new_look_waits_behind_the_last_whole_picture() -> void:
	var s := _fixture(true)
	_full(s.f, "storage")
	for id in FFV._jobs.values():
		WorkerThreadPool.wait_for_task_completion(int(id))
	FFV._jobs.clear()
	FFV._imgs.clear()
	FFV._tex.clear()
	FFV._whole = {}
	var v := _view(s.w, s.e)
	v._dig = {"open": {}, "planned": {}, "doors": {}, "shown": {}, "cut": {}, "blueprint": false}
	var walls := func() -> int: return _keys(v, s.f).filter(func(k): return String(k[2]).contains("wall_x_")).size()
	check(FFV.standing(s.f, "hall", s.w, s.e).is_empty(), "a floor just opened has no picture yet")
	check(walls.call() > 0, "and shows the plain walls until it has")
	var wait := func(state: String) -> bool:
		var t0 := Time.get_ticks_msec()
		while String(FFV.standing(s.f, "hall", s.w, s.e).get("state", "")) != state and Time.get_ticks_msec() - t0 < 20000:
			OS.delay_msec(25)
		return String(FFV.standing(s.f, "hall", s.w, s.e).get("state", "")) == state
	check(wait.call("running"), "the running picture arrives")
	check_eq(walls.call(), 0, "it has its own walls")
	s.f.raid = {"owner": 1, "strength": 2, "pressure": 0}
	check_eq(FFV.drawn(s.f, "hall", s.w, s.e).state, "emergency", "a raid asks for the emergency look")
	check_eq(FFV.standing(s.f, "hall", s.w, s.e).get("state", ""), "running", "the running picture stands until that one is whole")
	check_eq(walls.call(), 0, "with its own walls")
	check(wait.call("emergency"), "then the emergency picture stands")
	check(FFV._tex.keys().all(func(p): return String(p).contains("hall_emergency/")), "and the old sheets are dropped (%s)" % str(FFV._tex.keys()))
	var other: Dictionary = s.e.understrike_floors[1]
	_full(other, "storage")
	check(FFV.standing(other, "hall", s.w, s.e).is_empty(), "another floor never shows this one's look")
	check(FFV._tex.keys().all(func(p): return not String(p).contains("hall_emergency/")), "whose sheets go at once")
	v.free()
	FFV._tex.clear()
	FFV._whole = {}


## Raiders who hold a full floor darken its picture, ground and all: the colour behind it must follow, or a dark box stands round the hall.
func test_s4_no_box_round_a_full_floor_that_raiders_hold() -> void:
	var s := _fixture(true)
	var bg: Color = UnderFloorView.BG
	var sheets := 0
	for type in ["security", "workshop", "storage"]:
		var man: Dictionary = FFV.manifest(type)
		for mode in man.draws:
			for state in man.draws[mode].keys().filter(func(k): return man.draws[mode][k].has("ground")):
				sheets += 1
				var img := Image.load_from_file(ProjectSettings.globalize_path((FFV.DIR % type) + String(man.draws[mode][state].ground.file)))
				check(img.get_pixel(1, 1).to_rgba32() == bg.to_rgba32() and img.get_pixel(1, img.get_height() - 2).to_rgba32() == bg.to_rgba32(), "%s %s %s: the sheet's own ground is the view's" % [type, mode, state])
	var v := _view(s.w, s.e)
	check_eq(sheets, 18, "three floors, two views, three looks")
	var look := func() -> Color:
		v._look_key = []   # the frame counter stands still in the suite
		return v._behind(s.f)
	_small(s.f, "storage")
	s.f.occupied_by = 1
	check_eq(look.call(), bg, "a small module's floor is drawn tile by tile: nothing to follow")
	_full(s.f, "storage")
	FFV.finish_jobs()
	FFV._tex.clear()
	FFV._whole = {}
	check_eq(look.call(), bg, "no picture yet")
	var t0 := Time.get_ticks_msec()
	while FFV.standing(s.f, "hall", s.w, s.e).is_empty() and Time.get_ticks_msec() - t0 < 20000:
		OS.delay_msec(25)
	check_eq(look.call(), bg * v._dim(s.f), "held by raiders: as dark as the picture's ground")
	check(look.call() != bg, "and that is darker")
	s.f.erase("occupied_by")
	check_eq(look.call(), bg, "taken back: as before")
	v.free()
	FFV.finish_jobs()
	FFV._tex.clear()
	FFV._whole = {}


## The view that goes (the match ends, the game is left) waits for the sheets still decoding: with one in the pool the engine hung in its shutdown.
func test_s4_no_sheet_is_left_decoding_when_the_view_goes() -> void:
	var s := _fixture(true)
	_full(s.f, "storage")
	FFV.finish_jobs()
	FFV._tex.clear()
	FFV._whole = {}
	var v := _view(s.w, s.e)
	check(FFV.standing(s.f, "hall", s.w, s.e).is_empty() and not FFV._jobs.is_empty(), "sheets are decoding (%d)" % FFV._jobs.size())
	v.free()
	check(FFV._jobs.is_empty() and FFV._imgs.is_empty(), "none is left when the view is gone (%d)" % FFV._jobs.size())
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


# ---------------------------------------------------------------- B-200 / B-201: the whole trip, every tick, and the towers and ramp clips
## Like _dk_walk, but one record for EVERY tick (off the portal too), the frame being what the view draws: view_fields at a kneel, {} elsewhere,
## with the goods aboard and the deck's capacity. `op` / `stage` are "" off the portal; `span` is the kneel stage's ticks.
func _dk_walk_all(w: SimWorld, s: Dictionary, done: Callable, limit: int) -> Array:
	var out: Array = []
	var cap: int = SimWorld.Network13.Freight13.load_max()
	for i in limit:
		w.step()
		var t: Dictionary = w.sys_state.network13.trips.get(int(s.ship.trip), {})
		if t.is_empty():
			break
		var cargo := 0
		for g in DK_TRIPS.goods_of(s.carrier).values():
			cargo += int(g)
		var v: Dictionary = FFV.view_fields(w, t) if t.has("kneel") else {}
		var f := FFV.deck_frame(v, cargo, cap)
		out.append({"tick": w.tick, "op": String(v.get("op", "")), "stage": String(v.get("stage", "")), "span": int(v.get("span", 0)), "frame": f, "pose": _dk_pose(f)})
		if done.call(t):
			break
	return out


## Every pair of consecutive ticks moves the body at most one kneel frame and the deck at most one pallet step, off the portal and across its edge.
func _dk_edges(rec: Array, what: String) -> void:
	var jumps: Array = []
	for i in range(1, rec.size()):
		var a: Vector2i = rec[i - 1].pose
		var b: Vector2i = rec[i].pose
		if int(rec[i - 1].tick) == int(rec[i].tick) - 1 and (absi(b.x - a.x) > 1 or absi(b.y - a.y) > 1):
			jumps.append("tick %d %s:%s: %s %s -> %s %s" % [rec[i].tick, rec[i].op, rec[i].stage, rec[i - 1].frame, str(a), rec[i].frame, str(b)])
	check_eq(jumps, [], "%s: body height and deck step never jump between two ticks, edge of the portal included" % what)
	var pops: Array = []      # B-203: the towers and ramp A move one frame a tick at most, and never both at once, goods aboard or not
	for i in range(1, rec.size()):
		var a := _dk_door_pose(String(rec[i - 1].frame))
		var b := _dk_door_pose(String(rec[i].frame))
		if int(rec[i - 1].tick) == int(rec[i].tick) - 1 and absi(b.x - a.x) + absi(b.y - a.y) > 1:
			pops.append("tick %d %s:%s: %s %s -> %s %s" % [rec[i].tick, rec[i].op, rec[i].stage, rec[i - 1].frame, str(a), rec[i].frame, str(b)])
	check_eq(pops, [], "%s: the towers and ramp A never jump between two ticks" % what)
	var unknown := rec.filter(func(r): return String(r.frame) != "" and FFV.state_pic(String(r.frame), 2) == null)
	check_eq(unknown.size(), 0, "%s: every frame drawn is a real states-sheet frame" % what)


## Door state of a whole-carrier frame: x = towers (0 up .. 3 flush, the towers clip's frame), y = ramp A (0 up .. 3 down). Every frame that is not a
## towers, ramp or pallets frame has the towers up and the ramps up.
func _dk_door_pose(frame: String) -> Vector2i:
	var g := frame.split("_")
	if frame.begins_with("towers_"):
		return Vector2i(int(g[g.size() - 1]), 0)
	if frame.begins_with("ramp_a_"):
		return Vector2i(3, int(g[g.size() - 1]))
	if frame.begins_with("pallets_"):
		return Vector2i(3, 3)
	return Vector2i(0, 0)


## The door frames of pallet step p in clip order: towers then ramp A going down, or ramp A then towers going up ("" for p = 0, the empty clips).
func _dk_door_names(p: int, down: bool) -> Array:
	var tag := "" if p == 0 else "goods_%d_" % p
	var t: Array = []
	var r: Array = []
	for i in 4:
		var k := i if down else 3 - i
		t.append("towers_%s%d" % [tag, k])
		r.append("ramp_a_%s%d" % [tag, k])
	return t + r if down else r + t


## The frames of the door clips seen in one kneel's work stage, in order, each once per run of ticks, with how many ticks each was held.
func _dk_doors(rec: Array, op: String) -> Array:
	var seen: Array = []
	for r in rec:
		if String(r.op) != op or String(r.stage) != "work":
			continue
		var f := String(r.frame)
		if not (f.begins_with("towers_") or f.begins_with("ramp_")):
			continue
		if not seen.is_empty() and seen[-1].frame == f:
			seen[-1].ticks = int(seen[-1].ticks) + 1
		else:
			seen.append({"frame": f, "ticks": 1})
	return seen


func test_b200_partial_load_off_the_portal_is_its_standing_loaded_frame() -> void:
	var clips: Dictionary = FFV.carrier_entry().get("clips", {})
	check_eq(FFV.deck_frame({}, 250, 450), _dkf(clips, "kneel_goods_4", 0), "250 of 450 off the portal: kneel_goods_4_0, the frame its rise ends on")
	check_eq(FFV.deck_frame({}, 250, 450), _dkf(clips, "rise_goods_4", 3), "and that is the last frame of rise_goods_4")
	check_eq(FFV.deck_frame({}, 1, 450), _dkf(clips, "kneel_goods_1", 0), "1 of 450: step 1")
	check_eq(FFV.deck_frame({}, 449, 450), _dkf(clips, "kneel_goods_6", 0), "449 of 450: step 6, still not full")
	check_eq(FFV.deck_frame({}, 450, 450), "goods_travel", "a full load stays goods_travel")
	check_eq(FFV.deck_frame({}, 250, 0), "goods_travel", "capacity unknown: goods_travel as before")
	check_eq(FFV.deck_frame({}, 0, 450), "", "empty off the portal: the body is left alone")


func test_b200_partial_load_is_continuous_from_approach_through_the_portal_to_travel() -> void:
	var w := make_world({"network13": true})
	var s := _dk_job(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var rec := _dk_walk_all(w, s, func(t): return String(t.phase) == "in_link" and int(t.pos) > 2000, 3000)
	_dk_edges(rec, "partial load, approach to travel")
	check(rec.any(func(r): return String(r.op) == "load"), "the walk went through the load")
	var travel := rec.filter(func(r): return String(r.op) == "")
	var step := FFV.pallet_step_of(DK_WANT, SimWorld.Network13.Freight13.load_max())
	check(not travel.is_empty() and (travel[-1].pose as Vector2i).y == step, "travelling with %d goods shows deck step %d, the step the rise ended on" % [DK_WANT, step])
	var doors := _dk_doors(rec, "load")
	check_eq(doors.map(func(d): return d.frame), ["towers_0", "towers_1", "towers_2", "towers_3", "ramp_a_0", "ramp_a_1", "ramp_a_2", "ramp_a_3"] + _dk_door_names(step, false),
		"the load opens: towers down, then ramp A, in order, every frame once; B-203: with the %d goods aboard it closes ramp A, then the towers, at step %d" % [DK_WANT, step])
	check(doors.all(func(d): return int(d.ticks) >= 3 and int(d.ticks) <= 4), "each door frame is held 3 or 4 ticks (6 Hz at 20 ticks a second): %s" % str(doors.map(func(d): return d.ticks)))
	var work := rec.filter(func(r): return String(r.op) == "load" and String(r.stage) == "work")
	var rise := rec.filter(func(r): return String(r.op) == "load" and String(r.stage) == "rise")
	check(not work.is_empty() and not rise.is_empty() and String(work[-1].frame) == "towers_goods_%d_0" % step and String(rise[0].frame) == "kneel_goods_%d_3" % step,
		"B-203: the loaded work ends on towers_goods_%d_0 and the rise starts on kneel_goods_%d_3 (the same picture)" % [step, step])


func test_b200_full_unload_from_travel_to_the_portal_is_continuous() -> void:
	var w := make_world({"network13": true})
	var s := _dk_job(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var rec := _dk_walk_all(w, s, func(_t): return false, 4000)
	var from := 0
	for i in rec.size():
		if String(rec[i].op) == "load" and String(rec[i].stage) == "rise":
			from = i
	_dk_edges(rec.slice(from), "travel to the unload at B")
	check(rec.slice(from).any(func(r): return String(r.op) == "unload"), "the walk reached the unload")
	var doors := _dk_doors(rec, "unload")
	var step := FFV.pallet_step_of(DK_WANT, SimWorld.Network13.Freight13.load_max())
	check_eq(doors.map(func(d): return d.frame), _dk_door_names(step, true) + ["ramp_a_3", "ramp_a_2", "ramp_a_1", "ramp_a_0", "towers_3", "towers_2", "towers_1", "towers_0"],
		"B-203: the unload opens with the %d goods aboard (towers, then ramp A, at step %d); it closes before the rise: ramp A up, then towers up, in order" % [DK_WANT, step])
	check(doors.all(func(d): return int(d.ticks) >= 3 and int(d.ticks) <= 4), "each door frame is held 3 or 4 ticks: %s" % str(doors.map(func(d): return d.ticks)))
	var kneel := rec.filter(func(r): return String(r.op) == "unload" and String(r.stage) == "kneel")
	var work := rec.filter(func(r): return String(r.op) == "unload" and String(r.stage) == "work")
	check(not kneel.is_empty() and not work.is_empty() and String(kneel[-1].frame) == "kneel_goods_%d_3" % step and String(work[0].frame) == "towers_goods_%d_0" % step,
		"B-203: the unload kneel ends on kneel_goods_%d_3 and the work starts on towers_goods_%d_0 (the same picture)" % [step, step])
	var last: Dictionary = {}
	for r in rec:
		if String(r.op) == "unload" and String(r.stage) == "work":
			last = r
	check_eq(String(last.get("frame", "")).begins_with("towers_"), true, "the unload work ends on the last towers frame, the kneeled bed the rise starts from")


func test_b200_full_load_stays_goods_travel_and_is_continuous() -> void:
	var w := make_world({"network13": true})
	var cap: int = SimWorld.Network13.Freight13.load_max()
	var s := _dk_job(w, cap, cap + 50)
	if not check(not s.is_empty(), "fixture (a full load of %d)" % cap):
		return
	var rec := _dk_walk_all(w, s, func(t): return String(t.phase) == "in_link" and int(t.pos) > 2000, 3000)
	_dk_edges(rec, "full load, approach to travel")
	var travel := rec.filter(func(r): return String(r.op) == "")
	check(not travel.is_empty() and String(travel[-1].frame) == "goods_travel", "a full deck travels as goods_travel")


func test_b200_turn_back_is_continuous_tick_by_tick() -> void:
	var w := make_world({"network13": true})
	var s := _dk_job(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var pre := _dk_walk_all(w, s, func(t): return String(t.phase) == "in_link" and int(t.pos) > 2000 and int(t.pos) < 18000, 3000)
	if not check_eq(DK_LINKS.cut(w, int(s.lid), "cave_in"), "", "a cave-in ahead"):
		return
	var rec := pre.slice(maxi(0, pre.size() - 3)) + _dk_walk_all(w, s, func(_t): return false, 6000)
	_dk_edges(rec, "turn-back")
	check(rec.any(func(r): return String(r.op) == "unload"), "the turned-back carrier unloads at the portal")
	var doors := _dk_doors(rec, "unload")
	var step := FFV.pallet_step_of(DK_WANT, SimWorld.Network13.Freight13.load_max())
	check_eq(doors.map(func(d): return d.frame), _dk_door_names(step, true) + ["ramp_a_3", "ramp_a_2", "ramp_a_1", "ramp_a_0", "towers_3", "towers_2", "towers_1", "towers_0"],
		"the turn-back unload opens towers then ramp with the goods aboard (B-203, step %d) and closes ramp then towers before the rise" % step)
	check(doors.all(func(d): return int(d.ticks) >= 3 and int(d.ticks) <= 4), "B-203: each turn-back door frame is held 3 or 4 ticks: %s" % str(doors.map(func(d): return d.ticks)))


# ---------------------------------------------------------------- B-330: a damaged carrier
const HT_LEVELS := {"light": 0.40, "heavy": 0.15}


func _ht_unit(frac: float) -> Dictionary:
	return {"id": 7, "def": "a_g13_carrier", "hp": 1000.0 * frac, "max_hp": 1000.0}


func _ht_cell(img: Image, col: int, row: int) -> Image:
	var e := FFV.carrier_entry()
	return img.get_region(Rect2i(col * int(e.fw), row * int(e.fh), int(e.fw), int(e.fh)))


## The lowest row of a cell with 12 solid pixels: where its tyres stand (the shadow is never solid; the approved model's torn-off battery box hangs
## below the tyres of a heavily damaged one and is 7 px wide).
func _ht_foot(img: Image) -> int:
	for y in range(img.get_height() - 1, -1, -1):
		var n := 0
		for x in img.get_width():
			n += int(img.get_pixel(x, y).a > 0.99)
		if n >= 12:
			return y
	return -1


func test_b330_levels_are_the_g12_limits_and_only_for_a_carrier() -> void:
	for p in [[1.0, 0], [0.5, 0], [0.499, 1], [0.25, 1], [0.249, 2], [0.01, 2]]:
		check_eq(FFV.hurt_level(_ht_unit(p[0])), p[1], "hp %s" % str(p[0]))
	check_eq(FFV.hurt_level({"id": 1, "def": "ifv", "hp": 1.0, "max_hp": 100.0}), 0, "another vehicle is left alone")
	check_eq(FFV.hurt_frame("", _ht_unit(0.1)), "", "no deck frame stays none: the body is drawn")
	check_eq(FFV.hurt_frame("kneel_2", _ht_unit(1.0)), "kneel_2", "a repaired carrier: the whole frame")


func test_b330_approved_poses_are_the_approved_pictures_to_the_pixel() -> void:
	var e := FFV.carrier_entry()
	var st: Array = e.sheets.states.frames
	var main := Image.load_from_file(ProjectSettings.globalize_path("res://assets/art/g13_carrier/" + String(e.file)))
	for row in 8:
		var idle := _ht_cell(main, 0, row)
		check(FFV.hurt_cell(idle, null, "idle", "light", row, 1), "row %d: idle has its light layer" % row)
		check(idle.get_data() == _ht_cell(FFV.carrier_states(), st.find("damaged_light"), row).get_data(), "row %d: idle + layer = damaged_light, 0 px differ" % row)
		var goods := _ht_cell(FFV.carrier_states(), st.find("goods_travel"), row)
		FFV.hurt_cell(goods, null, "goods_travel", "light", row, 1)
		check(goods.get_data() == _ht_cell(FFV.carrier_states(), st.find("damaged_light_goods"), row).get_data(), "row %d: goods_travel + layer = damaged_light_goods, 0 px differ" % row)


func test_b330_every_deck_frame_has_both_levels_in_all_facings() -> void:
	var clips: Dictionary = FFV.carrier_entry().clips
	var frames := {"goods_travel": true}
	for c in clips:
		if String(c).begins_with("kneel") or String(c).begins_with("rise") or String(c).begins_with("towers_") or String(c).begins_with("ramp_a_") or c == "pallets":
			for n in clips[c].frames:
				frames[n] = true
	check_eq(frames.size(), 91, "every frame deck_frame can name")
	var st: Array = FFV.carrier_entry().sheets.states.frames
	var bad: Array = []
	var least := {"light": 1 << 30, "heavy": 1 << 30}
	for level in HT_LEVELS:
		for row in 8:
			for f in frames:
				var whole := _ht_cell(FFV.carrier_states(), st.find(f), row)
				var hurt := whole.duplicate() as Image
				if not FFV.hurt_cell(hurt, null, f, level, row, 1):
					bad.append("%s %s %d missing" % [f, level, row])
					continue
				var a := whole.get_data().to_int32_array()
				var b := hurt.get_data().to_int32_array()
				var n := 0
				for i in a.size():
					if a[i] != b[i]:
						n += 1
				least[level] = mini(least[level], n)
				if f in ["kneel_3", "goods_travel"] and absi(_ht_foot(hurt) - _ht_foot(whole)) > 3:
					bad.append("%s %s %d stands at %d, whole at %d" % [f, level, row, _ht_foot(hurt), _ht_foot(whole)])
	check_eq(bad, [], "all drawn, on the same ground")
	check(least.light > 300 and least.heavy > 1000, "the damage is large enough to see: fewest pixels changed %s" % str(least))


func _ht_pics(fires: Array) -> Array:
	return fires.map(func(q): return (q.tex as Texture2D).get_image().get_data())


func test_b330_smoke_moves_only_when_heavy() -> void:
	ArtCatalog.load_all()   # the flames come from the art list: loaded here, so the file also passes on its own
	for row in 8:
		check(FFV.hurt_fires(_ht_unit(1.0), "", row, 0.0).is_empty() and FFV.hurt_fires(_ht_unit(0.4), "", row, 0.0).is_empty(), "row %d: none whole or light" % row)
		var pics: Array = []
		for i in 6:
			var f := FFV.hurt_fires(_ht_unit(0.15), "", row, (float(i) + 0.5) / FFV.HURT_HZ)
			if not check_eq(f.size(), 2, "row %d: heavy smokes from the battery bay and the deck" % row):
				return
			pics.append(_ht_pics(f))
		for i in 6:
			check(pics[i][0] != pics[(i + 1) % 6][0] and pics[i][1] != pics[(i + 1) % 6][1], "row %d: smoke picture %d is not the next one" % [row, i])
	check_eq(FFV.hurt_fires(_ht_unit(0.15), "pallets_3~heavy", 2, 0.0).size(), 2, "three pallet rows leave the deck fire open")
	check_eq(FFV.hurt_fires(_ht_unit(0.15), "pallets_4~heavy", 2, 0.0).size(), 1, "goods on the fire: no flames through them")
	var aboard := _ht_unit(0.15)
	aboard["cargo"] = {"vehicle": {"id": 9, "def": "ifv"}}
	check_eq(FFV.hurt_fires(aboard, "", 2, 0.0).size(), 1, "nor through a vehicle aboard")


## No plume is cut: every smoke picture holds all of what the approved model's smoke draws (the exporter's own _smoke on a canvas with room to spare), and
## picture 0 of the two fires together is the approved smoke.
func test_b330_no_smoke_is_cut_at_its_cell() -> void:
	var X = load("res://tools/art/g13_carrier_sprites.gd")
	var e := FFV.carrier_entry()
	var sm: Dictionary = FFV.hurt_entry().smoke
	var n := int(sm.frames)
	var cell := Rect2i(int(sm.cell[0]), int(sm.cell[1]), int(sm.cell[2]), int(sm.cell[3]))
	var sheet := ArtCatalog.decode(FFV.HURT_DIR + String(sm.file))
	check_eq(sheet.get_size(), Vector2i(cell.size.x * n * 2, cell.size.y * 8), "two fires of %d pictures, 8 facings" % n)
	var off := Vector2i(int(X.PIV.x) - int(e.pivot[0]), int(X.PIV.y) - int(e.pivot[1]))
	var bad: Array = []
	for row in 8:
		var T: Dictionary = X.M.pose(X.PIV, row * PI / 4.0)
		for s in 2:
			for f in n:
				var big := Image.create(X.W, X.HH, false, Image.FORMAT_RGBA8)
				X._smoke(big, T, s, float(f) / n)
				var want := Rect2i(cell.position + off, cell.size)
				var got := sheet.get_region(Rect2i(Vector2i(s * n + f, row) * cell.size, cell.size))
				if not want.encloses(big.get_used_rect()) or X._px_diff(big.get_region(want), got) != 0:
					bad.append([row, s, f])
		var both := Image.create(X.W, X.HH, false, Image.FORMAT_RGBA8)
		X._smoke(both, T, 0, 0.0)
		X._smoke(both, T, 1, 0.0)
		var approved := Image.create(X.W, X.HH, false, Image.FORMAT_RGBA8)
		X.K.smoke_layer(approved, T, {"dmg": 2})
		check_eq(X._px_diff(both, approved), 0, "row %d: picture 0 is the approved smoke" % row)
	check_eq(bad, [], "whole plumes")


## At a tunnel mouth (b330.review2): a fire out in the room smokes whole over the arch, one behind the wall only through the opening, and nothing switches.
## b330.review3: the plume of a fire on the far side is not drawn at the ring at all; on the open floor it is.
func test_b330_portal_smoke_is_whole_in_the_room_and_goes_with_its_fire_behind_the_wall() -> void:
	ArtCatalog.load_all()   # the flames come from the art list: loaded here, so the file also passes on its own
	var far_rows: Array = []
	for i in 8:
		var fires := FFV.fire_pics(i, 0.0, 0, true)
		if not check_eq(fires.size(), 2, "row %d: two fires" % i):
			continue
		if bool(fires[0].far):
			far_rows.append(i)
		check(not bool(fires[1].far), "row %d: the deck fire is seen" % i)
		check_eq(FFV.fire_plan(fires, Vector2.ZERO, Vector2(185, 148), Color.WHITE).map(func(q): return q.tex), fires.map(func(q): return q.tex), "row %d: both plumes on the open floor" % i)
	check_eq(far_rows, [0, 1, 5, 6, 7], "where the blown bay is on the far side")
	for zone in ["n", "w"]:
		for i in 8:
			var facing := float(i) * PI / 4.0
			var fires := FFV.fire_pics(i, 0.0, 0, true)
			for f in fires:
				var last := 1.0
				for step in 60:
					var along := 7.0 - step * 0.1
					var ring := {"zone": zone, "plane": 5.0, "cell": Vector2(5.0, along) if zone == "n" else Vector2(along, 5.0)}
					var plan := FFV.fire_plan(fires, Vector2.ZERO, Vector2(185, 148), Color.WHITE, ring, facing)
					var share := 0.0
					var sum := 0.0
					for q in plan:
						if q.tex == f.tex:
							sum += (q.mod as Color).a
							share += 0.0 if q.cut else (q.mod as Color).a
					if bool(f.far):
						check_eq(sum, 0.0, "%s %d at %.1f: no far-side plume at the ring" % [zone, i, along])
						continue
					var ahead := Vector2.from_angle(facing) * float(f.f) / 4.0
					var at := along + (ahead.y if zone == "n" else ahead.x)
					check(absf(sum - 1.0) < 0.001, "one plume, never doubled or thinned")
					if at >= 5.0:
						check_eq(share, 1.0, "%s %d at %.1f: fire in the room, plume whole" % [zone, i, at])
					if at <= 5.0 - FFV.PortalView13.OUT_FADE - 0.001:
						check_eq(share, 0.0, "%s %d at %.1f: fire behind the wall, plume in the opening only" % [zone, i, at])
					check(share <= last + 0.001 and last - share <= 0.26, "%s %d: it goes evenly" % [zone, i])
					last = share


## What the bunker view itself draws (unit_pictures, _deck13): standing, driving and turning in 8 facings, at both picture sizes, then through a real kneel.
func test_b330_the_view_draws_the_damage_in_every_state_and_repair_takes_it_off() -> void:
	var w := make_world({"network13": true})
	var s := _dk_job(w)
	if not check(not s.is_empty(), "fixture"):
		return
	var u: Dictionary = s.carrier
	var v := _view(w, w.entities[int(s.ship.from)])
	v.mv = {"_world": w}
	var full := float(u.max_hp)
	var was_hd := ArtCatalog.hd_on
	for hd in [true, false]:
		ArtCatalog.hd_on = hd
		for i in 8:
			for moving in [false, true]:
				var slot := {"unit": u, "cell": Vector2(5, 5), "facing": float(i) * PI / 4.0, "side": 0, "moving": moving}
				var seen: Array = []
				for frac in [1.0, 0.40, 0.15, 1.0]:
					u.hp = full * frac
					var p: Dictionary = v.unit_pictures(slot)
					seen.append(p.sprite.texture)
					check_eq(p.at, v.unit_pictures(slot).at, "same place")
				var what := "hd %s facing %d moving %s" % [hd, i, moving]
				check(seen[1] != seen[0] and seen[2] != seen[0] and seen[1] != seen[2], what + ": light and heavy are their own pictures")
				check(seen[3] == seen[0], what + ": repaired, the whole picture again")
				check(seen[1].get_size() == seen[0].get_size() and seen[2].get_size() == seen[0].get_size(), what + ": same size, so no jump")
	ArtCatalog.hd_on = was_hd
	var stages := {}
	for i in 3000:
		w.step()
		var t: Dictionary = w.sys_state.network13.trips.get(int(s.ship.trip), {})
		if t.is_empty() or String(t.phase) == "in_link":
			break
		var slot := {"unit": u, "cell": Vector2(5, 5), "facing": 0.0, "side": 0}
		var pics := {"flip": false}
		u.hp = full
		var whole: String = v._deck13(slot, pics)
		for level in HT_LEVELS:
			u.hp = full * HT_LEVELS[level]
			var want := "" if whole == "" else "%s~%s" % [whole, level]
			if v._deck13(slot, pics) != want:
				check(false, "tick %d: %s drawn as %s" % [w.tick, whole, v._deck13(slot, pics)])
				v.free()
				return
			if whole != "" and FFV.state_pic(want, 0) == FFV.state_pic(whole, 0):
				check(false, "%s is the whole picture" % want)
		u.hp = full
		if t.has("kneel"):
			stages[String(t.kneel.stage)] = whole
	check(stages.has("kneel") and stages.has("work") and stages.has("rise"), "walked kneel, work and rise: %s" % str(stages))
	v.free()


func test_b330_the_layer_is_in_the_manifest_with_all_its_files() -> void:
	check_eq(FFV.carrier_entry().get("damage", ""), "units/damage/damage.json", "the manifest names the layer")
	var h := FFV.hurt_entry()
	check_eq((h.get("frames", []) as Array).size(), 104, "13 body frames and 91 deck frames")
	for level in HT_LEVELS:
		for row in 8:
			for k in ["", "@2x"]:
				var f := "res://assets/art/g13_carrier/" + String(h.file).replace("<level>", level).replace("<row>", str(row)).replace("<k>", k)
				check(FileAccess.file_exists(f), f)


## The approved bent ramp's full travel per facing: the longest path one edge of its outline goes from shut to down, px (its model sampled every 5 percent; the
## exporter's log prints the same numbers).
const HT_RAMP_TRAVEL := [12, 18, 22, 26, 15, 11, 24, 24]


## A damaged carrier keeps the whole one's motion in every clip the game plays: no edge of its outline steps further than the whole one's largest step
## between the same two frames plus 1 px (b330.review). The heavy level's approved bent ramp swings wider than the whole one, so it has its own limit: a third
## of its full travel in that facing, plus 1 px (three steps; b330.review2).
func test_b330_nothing_jumps_from_frame_to_frame() -> void:
	var e := FFV.carrier_entry()
	var clips: Dictionary = e.clips
	var main := Image.load_from_file(ProjectSettings.globalize_path("res://assets/art/g13_carrier/" + String(e.file)))
	var runs := {"move12": clips.move12.frames + [clips.move12.frames[0]], "idle12": clips.idle12.frames}
	for c in clips:
		if String(c).begins_with("kneel") or String(c).begins_with("towers_down") or String(c).begins_with("ramp_a_down") or c == "pallets":   # the rest are these backwards
			runs[c] = clips[c].frames
	check_eq(runs.size(), 24, "the clips the game plays")
	var bad: Array = []
	for level in HT_LEVELS:
		for row in 8:
			for c in runs:
				var last: Array = []
				for f in runs[c]:
					var in_main: bool = (e.frames as Array).has(f)
					var whole := _ht_cell(main if in_main else FFV.carrier_states(), ((e.frames if in_main else e.sheets.states.frames) as Array).find(f), row)
					var hurt := whole.duplicate() as Image
					FFV.hurt_cell(hurt, null, f, level, row, 1)
					var now := [_ht_edges(whole), _ht_edges(hurt)]
					if not last.is_empty():
						var limit := float(_ht_step(last[0], now[0]) + 1)
						if level == "heavy" and String(c).begins_with("ramp_"):
							limit = HT_RAMP_TRAVEL[row] / 3.0 + 1.0
						if _ht_step(last[1], now[1]) > limit:
							bad.append("%s %s row %d at %s: %d px, limit %.2f" % [level, c, row, f, _ht_step(last[1], now[1]), limit])
					last = now
	check(bad.is_empty(), "no jump (%d): %s" % [bad.size(), str(bad.slice(0, 6))])


func _ht_edges(img: Image) -> Array:
	var r := img.get_used_rect()
	return [r.position.x, r.position.y, r.end.x, r.end.y]


func _ht_step(a: Array, b: Array) -> int:
	var n := 0
	for i in 4:
		n = maxi(n, absi(int(b[i]) - int(a[i])))
	return n


## The bent ramp is the approved one at both ends of its travel: shut and down it is the picture the approved model gives, to the pixel.
func test_b330_heavy_ramp_ends_are_the_approved_ramp() -> void:
	var X = load("res://tools/art/g13_carrier_sprites.gd")
	for row in 8:
		var u: Array = X.HURT_RAMP[row]
		check(u.size() == 4 and u[0] == 0.0 and u[3] == 1.0 and u[1] > 0.0 and u[2] > u[1] and u[2] < 1.0, "row %d: shut, two steps, fully down %s" % [row, str(u)])
