extends "res://tests/test_base.gd"
## G13 slice 2, last play review (B-337, B-338, B-339): full floors lie on the hall's own grid, goods that find no room are told, plain card texts.

const Orders = preload("res://tests/test_orders13s2.gd")
const Understrike11 = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const Trips13 = preload("res://sim/systems/trips13.gd")
const Freight13 = preload("res://sim/systems/freight13.gd")
const FFV = preload("res://presentation/view/full_floor_view13.gd")
const UnderFloorView = preload("res://presentation/view/under_floor_view.gd")
const FloorCard13 = preload("res://presentation/hud/floor_card13.gd")
const FreightPage13 = preload("res://presentation/hud/freight_page13.gd")
const NetworkPage13 = preload("res://presentation/hud/network_page13.gd")
const BunkerStack = preload("res://presentation/hud/bunker_stack.gd")
const BunkerHud = preload("res://presentation/hud/bunker_hud.gd")
const Kit = preload("res://tools/art/g13_floor_kit.gd")
const PortalView13 = preload("res://presentation/view/portal_view13.gd")


## Calls a static function by name, so an older game without it (or with fewer arguments) fails the check that asks, not the whole file.
func _ask(script: GDScript, method: String, args: Array) -> Variant:
	for m in script.get_script_method_list():
		if String(m.name) == method and (m.args as Array).size() >= args.size():
			return script.callv(method, args)
	check(false, "the game has no %s with %d arguments" % [method, args.size()])
	return {"label_box": Rect2(), "clear_label_spot": Vector2.INF, "overflow_alerts": [], "head_line": "", "stock_words": "", "bays_text": "", "bays_passing": -1, "room_count": -1, "scaffold_stands": null}[method]


## The same, with only as many arguments as the game's function takes: an older game is then judged by what it answers.
func _ask_any(script: GDScript, method: String, args: Array) -> Variant:
	for m in script.get_script_method_list():
		if String(m.name) == method:
			return script.callv(method, args.slice(0, (m.args as Array).size()))
	check(false, "the game has no %s" % method)
	return null


## The floor view with every tag it draws written down: [{text, box (screen)}]. Units are given, as the last frame's drawing would leave them.
class TagView extends "res://presentation/view/under_floor_view.gd":
	var drawn: Array = []
	func _label(p: Vector2, text: String, _col: Color, size: int, bold := true, center := false) -> void:
		var wd: float = UiKit.font(bold).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		drawn.append({"text": text, "box": Rect2(p.x - (wd * 0.5 if center else 0.0), p.y - float(size), wd, float(size) + 2.0)})


# ---------------------------------------------------------------- B-337
## Tile (0, 0) of every full floor and stage picture lies on the view's own tile (0, 0): the kit's drawing origin less the crop it is cut to.
func test_b337_every_full_floor_picture_lies_on_the_halls_grid() -> void:
	var at: Vector2 = Kit.ORG - Vector2(Kit.CROP.position)
	for type in ["workshop", "storage"]:
		for mode in FFV.MODES:
			check_eq(FFV._origin_shift(FFV.manifest(type), mode), -at, "%s %s" % [type, mode])
			check_eq(FFV._origin_shift({"views": FFV.stage_manifest().views[type]}, mode), -at, "%s %s stage" % [type, mode])


## The picture itself: along the hall's right-hand edge (x = 20 tiles, where bay 4's crane posts stand) concrete lies just inside and cut rock just outside.
func test_b337_the_floor_reaches_the_halls_edge_under_bay_four() -> void:
	for type in ["workshop", "storage"]:
		for mode in FFV.MODES:
			var man := FFV.manifest(type)
			var img := Image.load_from_file(ProjectSettings.globalize_path(FFV.DIR % type + String(man.draws[mode].running.ground.file)))
			var shift := FFV._origin_shift(man, mode)
			var inside := 0.0
			var outside := 0.0
			for i in 60:
				var y := 6.0 + 0.05 * float(i)
				inside += _light(img, UnderFloorView.iso(19.7, y) - shift)
				outside += _light(img, UnderFloorView.iso(20.4, y) - shift)
			check(inside > outside * 2.0, "%s %s: floor inside the edge (%.1f), rock outside (%.1f)" % [type, mode, inside, outside])


func _light(img: Image, p: Vector2) -> float:
	return img.get_pixelv(Vector2i(p.round())).get_luminance()


## The G12 lips are not drawn over a full floor's own front edge; a small module's floor keeps them.
func test_b337_a_full_floor_has_no_second_front_edge() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var a: Dictionary = s.bunkers[0]
	var v: Node2D = UnderFloorView.new()
	v.mv = {"_world": s.w}
	v.entrance_id = int(a.id)
	check(not v.has_method("has_lips") or v.has_lips(a.understrike_floors[1]), "a small Workshop has the hall's lips")
	a.understrike_floors[1].room.full13 = "workshop"
	check(v.has_method("has_lips") and not v.has_lips(a.understrike_floors[1]), "a full Workshop has its picture's")
	v.free()


## Nor the G12 walls: the picture has its own, with the approved gates to the back rooms. The portal and a bored way out stay.
func test_b337_a_full_floor_has_one_set_of_walls() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var floor: Dictionary = s.bunkers[0].understrike_floors[1]
	var v: Node2D = UnderFloorView.new()
	v.mv = {"_world": s.w}
	v.entrance_id = int(s.bunkers[0].id)
	v.floor_index = 1
	v._cabin = {"visible": false}
	floor.surface_exit = Vector2i(3, 3)
	check(_sprites(v, floor).any(func(n): return n.begins_with("wall_")), "a small Workshop has the hall's walls")
	floor.room.full13 = "workshop"
	var t0 := Time.get_ticks_msec()   # slice 4: the plain walls stand until the picture is loaded
	while UnderFloorView.FFV.standing(floor, v.shown_mode(), s.w, s.bunkers[0]).is_empty() and Time.get_ticks_msec() - t0 < 20000:
		OS.delay_msec(25)
	var names := _sprites(v, floor)
	check(not names.any(func(n): return n.begins_with("wall_") or n.begins_with("part_")), "a full Workshop has its picture's only: %s" % str(names))
	check(names.has("tunnel") and names.has("stairs_rail") and names.has("lift_rim"), "the way out, the stairs and the lift stay: %s" % str(names))
	v.free()


## The view as the game runs it, with what each frame's two passes drew. `late` holds the frame between them until the sheets are decoded.
class PassView extends "res://presentation/view/under_floor_view.gd":
	var frames: Array = []
	var late := true
	func _object_items(floor: Dictionary, look = null) -> Array:
		var names: Array = super(floor, look).filter(func(it): return String((it[1] as Callable).get_method()) == "_sprite").map(func(it): return String((it[1] as Callable).get_bound_arguments()[0]))
		frames.append({"walls": names.any(func(n): return n.begins_with("wall_")), "picture": null})
		return []   # nothing is drawn outside the tree
	## One frame: the wall pass, then the floor pass, in the engine's order. The frame counter stands still in the suite, so the frame is ended by hand.
	func frame(floor: Dictionary) -> void:
		_look_key = []
		_draw_objects(floor)
		var t0 := Time.get_ticks_msec()
		while late and not FFV._jobs.values().all(func(id): return WorkerThreadPool.is_task_completed(int(id))) and Time.get_ticks_msec() - t0 < 20000:
			OS.delay_msec(5)
		_draw_floor(floor)
	func _draw_picture_ground(_floor: Dictionary, look: Dictionary, _mod: Color) -> void:
		frames[-1].picture = not look.is_empty()
	func _sprite(_name: String, _cell: Vector2, _z := 0.0, _mod := Color.WHITE) -> void:
		pass


## Frame by frame while a full floor's picture loads: the plain walls or the picture, never both and never neither, also when the last sheet is
## decoded between the wall pass and the floor pass.
func test_s4_every_frame_has_one_set_of_walls_while_the_picture_loads() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var floor: Dictionary = s.bunkers[0].understrike_floors[1]
	floor.room.full13 = "workshop"
	for late in [true, false]:
		FFV.finish_jobs()
		FFV._tex.clear()
		FFV._whole = {}
		var v := PassView.new()
		v.late = late
		v.mv = {"_world": s.w}
		v.entrance_id = int(s.bunkers[0].id)
		v.floor_index = 1
		v.content_rect = Rect2(0, 34, 1280, 510)
		v._cabin = {"visible": false}
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 20000 and (v.frames.size() < 3 or v.frames[-1].picture != true or v.frames[-2].picture != true):
			v.frame(floor)
			OS.delay_msec(5)
		var tell := "sheets decoded between the passes" if late else "as it comes"
		check(v.frames.size() >= 3 and v.frames[0].walls and v.frames[0].picture == false, "%s: the first frame has the plain walls (%s)" % [tell, str(v.frames.slice(0, 2))])
		check(v.frames[-1].picture == true and not v.frames[-1].walls, "%s: the last has the picture (%s)" % [tell, str(v.frames[-1])])
		for i in v.frames.size():
			check(v.frames[i].picture != null and bool(v.frames[i].walls) != bool(v.frames[i].picture), "%s: frame %d has one set of walls (%s)" % [tell, i, str(v.frames[i])])
		v.free()


func _sprites(v: Node2D, floor: Dictionary) -> Array:
	return v._object_items(floor).filter(func(it): return String((it[1] as Callable).get_method()) == "_sprite").map(func(it): return String((it[1] as Callable).get_bound_arguments()[0]))


# ---------------------------------------------------------------- B-338
## A carrier back in Bunker 1 with 200 fuel, kneeling to unload it: {o, s, w, a, car, trip}.
func _turned_back() -> Dictionary:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var car: Dictionary = o._park(w, a, Freight13.CARRIER)
	Stock13.put(w, a, "fuel", 200)
	car.cargo = {"goods": {"fuel": 200}}
	var trip := {"id": 9001, "owner": 0, "unit_id": int(car.id), "portal": int(s.portals[0]), "kind": "carrier", "phase": "to_bay", "job": 9002, "from": int(a.id), "to": int(s.bunkers[1].id),
		"route": [], "leg": 0, "returned": true, "reason": "", "kneel": {"op": "unload", "stage": "work", "at": w.tick, "until": w.tick + 100, "moved": 200, "total": 100}}
	w.sys_state.network13.trips[9001] = trip
	w.sys_state.network13.shipments = {9002: {"id": 9002, "owner": 0, "order": -1, "from": int(a.id), "to": int(s.bunkers[1].id), "carrier": int(car.id), "trip": 9001, "state": "returning",
		"goods": {"fuel": 200}, "want": {"fuel": 200}, "ticks": 0, "reason": ""}}   # the books find a load by its shipment
	return {"o": o, "s": s, "w": w, "a": a, "car": car, "trip": trip}


## A turned-back carrier unloads while the fit-out starts: what finds no room is in the surface pool to the last unit, and the player is told once.
func test_b338_fuel_that_finds_no_room_is_told_and_none_is_lost() -> void:
	var q := _turned_back()
	var w: SimWorld = q.w
	var a: Dictionary = q.a
	var car: Dictionary = q.car
	var trip: Dictionary = q.trip
	check_eq(Stock13.check(w), [], "the fixture's books are right")
	var ledger := Stock13.ledger(w, 0, "fuel")
	var pool := Stock13.surface_pool(w, 0, "fuel")
	check_eq(_ask(NetworkPage13, "overflow_alerts", [w, 0]), [], "goods still aboard: nothing to say")
	var room: Dictionary = a.understrike_floors[2].room
	var said: Array = []
	for i in 100:
		if i == 62:
			room.up13 = {"type": "storage", "phase": "fit", "ticks": 400, "total": 1200}
		w.tick += 1
		Trips13._turn_back_step(w, trip, car, trip.kneel)
		check_eq(Stock13.stock_of(w, a, "fuel") + int(Trips13.goods_of(car).get("fuel", 0)) + Stock13.surface_pool(w, 0, "fuel"), ledger, "tick %d: every unit is somewhere" % i)
		if i % 7 == 6 or i == 99:   # the HUD looks once a frame, not every tick
			said.append_array(_ask(NetworkPage13, "overflow_alerts", [w, 0]))
	var up := Stock13.surface_pool(w, 0, "fuel") - pool
	check(up > 0 and up < 200, "part of the load found no room (%d)" % up)
	check_eq(Stock13.stock_of(w, a, "fuel") + up, 400, "the rest is in Storage")
	check_eq(said.size(), 1, "one line: %s" % str(said))
	if said.size() == 1:
		check(String(said[0].text).contains(": %d fuel went up to the surface stock, its Storage is being fitted out." % up), String(said[0].text))
	check_eq(_ask(NetworkPage13, "overflow_alerts", [w, 0]), [], "said once")
	check_eq(Stock13.check(w), [], "the books are right after it")
	check(_ask(FreightPage13, "head_line", [w, a, "fuel"]).contains("Goods coming in now go to the surface stock: its Storage is being fitted out."), _ask(FreightPage13, "head_line", [w, a, "fuel"]))
	check(_ask(FreightPage13, "stock_words", [w, a, "fuel"]).contains("On the surface: %d." % (pool + up)), _ask(FreightPage13, "stock_words", [w, a, "fuel"]))
	room.erase("up13")
	check(not _ask(FreightPage13, "head_line", [w, a, "fuel"]).contains("surface stock"), "room again: the plan line")


## The same on the player's screen: the HUD's own alert list and the Stock page's heading.
func test_b338_the_player_reads_it_on_the_screen() -> void:
	var q := _turned_back()
	var w: SimWorld = q.w
	var a: Dictionary = q.a
	var hud: Object = q.o._hud(w, a, "stock", [])
	hud.set_meta(FreightPage13.META_KEY, "fuel")
	for i in 100:
		if i == 62:
			a.understrike_floors[2].room.up13 = {"type": "storage", "phase": "fit", "ticks": 400, "total": 1200}
		w.tick += 1
		Trips13._turn_back_step(w, q.trip, q.car, q.trip.kneel)
		if i % 7 == 6 or i == 99:
			hud._process(0.0)
	var up := 400 - Stock13.stock_of(w, a, "fuel")
	var said: Array = hud._alerts.map(func(x): return String(x.text)).filter(func(t): return t.contains("surface stock"))
	check_eq(said.size(), 1, "one alert: %s" % str(hud._alerts.map(func(x): return x.text)))
	check(said.size() == 1 and String(said[0]).contains("%d fuel" % up), "it says how much (%d): %s" % [up, str(said)])
	q.o._redo(hud, a)
	check(String(hud._card_title.text).contains("go to the surface stock"), "the Stock page: %s" % hud._card_title.text)
	q.o._free(hud)


## A load that fits says nothing, and neither do goods lost with their carrier or spent from Storage in the same moment.
func test_b338_no_line_for_goods_that_fit_or_died() -> void:
	for how in ["fits", "died", "spent", "spent and earned"]:
		var o = Orders.new()
		var s: Dictionary = o._scene()
		var w: SimWorld = s.w
		var a: Dictionary = s.bunkers[0]
		var car: Dictionary = o._park(w, a, Freight13.CARRIER)
		Stock13.put(w, a, "fuel", 100)
		car.cargo = {"goods": {"fuel": 200}}
		w.sys_state.network13.trips[9001] = {"id": 9001, "owner": 0, "unit_id": int(car.id), "portal": int(s.portals[0]), "kind": "carrier", "phase": "to_bay"}
		_ask(NetworkPage13, "overflow_alerts", [w, 0])
		if how == "died":
			a.understrike_floors[0].vehicles.erase(car)
			w.spend(0, {"fuel": 200}, "test")
		else:
			car.erase("cargo")
			Stock13.put(w, a, "fuel", 200)
			if how.begins_with("spent"):
				Stock13.spend_at(w, a, {"fuel": 150}, "test")
			if how == "spent and earned":   # a derrick pays into the surface pool in the same moment
				w.credit(0, {"fuel": 90}, "test")
		check_eq(_ask(NetworkPage13, "overflow_alerts", [w, 0]), [], how)


## B-344: a real delivery, sim and HUD side by side: the target's Storage is switched off, filled or cleared while the carrier is under way. One alert with the
## amount and the bunker, the Stock page says it, and a purchase from the surface stock in the same moment does not hide it.
func test_b344_a_delivery_that_finds_the_storage_shut_is_told_once() -> void:
	for q in [["off", "its Storage is switched off."], ["full", "its Storage is full."], ["gone", "it has no working Storage."], ["open", ""]]:
		var o = Orders.new()
		var s: Dictionary = o._scene()
		var w: SimWorld = s.w
		var a: Dictionary = s.bunkers[0]
		var b: Dictionary = s.bunkers[1]
		o._fill(w, a, "fuel", 200)
		o._park(w, a, Freight13.CARRIER)
		var room: Dictionary = b.understrike_floors[2].room
		room.full13 = "storage"
		do_cmd(w, 0, {"type": "network13_keep", "building_id": b.id, "key": "fuel", "amount": 200, "source": int(a.id)})
		var hud: Object = o._hud(w, b, "stock", [])
		hud.set_meta(FreightPage13.META_KEY, "fuel")
		var net: Dictionary = w.sys_state.network13
		var shut := false
		var aboard := 0
		var had := 0
		var pool := 0
		for i in 4000:
			var ship: Dictionary = {} if net.get("shipments", {}).is_empty() else net.shipments.values()[0]
			if not shut and String(ship.get("state", "")) == "moving":
				shut = true
				aboard = int(ship.goods.get("fuel", 0))
				match q[0]:
					"off": room.off13 = true
					"full": Stock13.put(w, b, "fuel", Stock13.capacity(w, b, "fuel"))
					"gone": b.understrike_floors[2].room = {}
				o._redo(hud, b)
				check_eq(String(hud._card_title.text).contains("Goods coming in now go to the surface stock"), q[0] != "open", "%s, under way: %s" % [q[0], hud._card_title.text])
			had = Stock13.stock_of(w, b, "fuel")
			pool = Stock13.surface_pool(w, 0, "fuel")
			w.step()
			if bool(ship.get("delivered", false)):
				w.spend(0, {"fuel": 500}, "test")
			hud._process(0.0)
			if shut and bool(ship.get("delivered", false)):
				break
		if not check(shut and aboard > 0, "%s: a load was under way" % q[0]):
			o._free(hud)
			continue
		var kept := Stock13.stock_of(w, b, "fuel") - had
		for i in 20:
			w.step()
			hud._process(0.0)
		var said: Array = hud._alerts.map(func(x): return String(x.text)).filter(func(t): return t.contains("surface stock"))
		if q[0] == "open":
			check_eq(kept, aboard, "open: all of it is in Storage")
			check_eq(said, [], "open: nothing to say")
		else:
			check_eq(kept, 0, "%s: nothing went into Storage" % q[0])
			check_eq(said, ["Bunker 2: %d fuel went up to the surface stock, %s" % [aboard, q[1]]], "%s: one plain line" % q[0])
		check_eq(Stock13.check(w), [], "%s: the books are right" % q[0])
		o._free(hud)


# ---------------------------------------------------------------- B-339
func test_b339_stock_and_network_say_hold_while_the_carrier_is_on_hold() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var b: Dictionary = s.bunkers[1]
	o._fill(w, a, "fuel", 150)
	var car: Dictionary = o._park(w, a, Freight13.CARRIER)
	do_cmd(w, 0, {"type": "network13_keep", "building_id": b.id, "key": "fuel", "amount": 100, "source": int(a.id)})
	var net: Dictionary = w.sys_state.network13
	for i in 60:
		if not net.get("shipments", {}).is_empty() and int(net.shipments.values()[0].get("trip", -1)) >= 0:
			break
		w.run_ticks(1)
	if not check(not net.get("shipments", {}).is_empty(), "a shipment has its carrier"):
		return
	var ship: Dictionary = net.shipments.values()[0]
	check(FreightPage13.plan_line(w, b, "fuel").begins_with("Goods on the way"), FreightPage13.plan_line(w, b, "fuel"))
	car.uorder = {"type": "hold"}
	check_eq(FreightPage13.plan_line(w, b, "fuel"), "The carrier is on Hold: take it off Hold.", "the Stock page")
	var row := NetworkPage13._ship_row(w, ship, [])
	check(String(row.text).contains("carrier on Hold"), "the Network page: %s / %s" % [row.text, row.sub])
	check_eq(String(FreightPage13.SHIP_SHORT.get("hold", "")), "on Hold", "its short word on the Freight page")
	car.erase("uorder")
	check(not String(NetworkPage13._ship_row(w, ship, []).text).contains("Hold"), "off Hold: its own words again")


func test_b339_back_rooms_are_counted_without_corridors() -> void:
	for q in [["storage", 4], ["workshop", 7]]:
		check_eq(_ask(FloorCard13, "room_count", [q[0]]), q[1], "%s: the approved layout's rooms" % q[0])
		var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://docs/g13/%s/layout_%s_v1.json" % [q[0], q[0]]))
		check_eq(_ask(FloorCard13, "room_count", [q[0]]), layout["items"].filter(func(i): return i.level == "behind" and i.kind != "passage").size(), "%s: as the layout file counts them" % q[0])


## The inspector's own line, as the player reads it.
func test_b339_the_inspector_counts_the_rooms_the_player_sees() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var a: Dictionary = s.bunkers[0]
	for q in [["workshop", 7], ["storage", 4]]:
		a.understrike_floors[1].room = {"id": 4242, "type": q[0], "full13": q[0], "remaining_ticks": 0}
		var hud: Object = o._hud(s.w, a, "floor", [], 1)
		hud.bunker.inspect(hud, s.w)
		check(String(hud._insp_info.text).contains("\n%d back rooms" % q[1]), "%s: %s" % [q[0], hud._insp_info.text])
		o._free(hud)


## A small Workshop's floor as drawn at 1280x720 while a carrier stands under the lift and vehicles ride it: every tag is there, none covers another tag
## or the carrier. At each spot of the carrier, "vehicles in transit" may move but not disappear.
func test_b339_every_tag_is_drawn_and_none_covers_another() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var a: Dictionary = s.bunkers[0]
	a.understrike_transfer = {"unit_ids": [], "stage": "move", "ticks": 10}
	var v := TagView.new()
	v.mv = {"_world": s.w}
	v.entrance_id = int(a.id)
	v.floor_index = 1
	v.show()
	v.content_rect = Rect2(0, 34, 1280, 510)
	v._scale = 0.75
	v.position = Vector2(592, 130)
	var lift: Vector2 = v.to_screen(Vector2(UnderFloorView.LIFT.position) + Vector2(2.5, 5.5))
	for off in [Vector2(-20, -30), Vector2(0, -10), Vector2(-60, -50), Vector2(10, 5), Vector2(-90, -60)]:
		var hull := Rect2(lift + off - Vector2(20, 20), Vector2(100, 80))
		v._units = [{"id": 1, "rect": hull}]
		v.drawn.clear()
		v._draw_labels()
		var tags := v.drawn.filter(func(t): return ["LIFT", "vehicles in", "BAY", "STAIRS", "VEHICLE WORKSHOP"].any(func(x): return String(t.text).begins_with(x)) and t.box.position.y > 90.0)
		var words := tags.map(func(t): return t.text)
		for want in ["LIFT", "vehicles in transit", "BAY 1", "BAY 2", "STAIRS", "VEHICLE WORKSHOP"]:
			check(words.any(func(t): return String(t).begins_with(want)), "carrier at %s: '%s' is drawn (%s)" % [str(off), want, str(words)])
		for i in tags.size():
			check(String(tags[i].text).begins_with("STAIRS") or not hull.intersects(tags[i].box), "carrier at %s: '%s' is not on it" % [str(off), tags[i].text])
			check(v.content_rect.encloses(tags[i].box), "'%s' is on the screen" % tags[i].text)
			for k in i:
				check(not (tags[i].box as Rect2).intersects(tags[k].box), "carrier at %s: '%s' and '%s' are apart" % [str(off), tags[i].text, tags[k].text])
	v.free()


## Slice 4: a floor where everything happens at once (raiders on it, doors shut, vehicles on the lift), at both sizes. The lockdown line stood
## over "BAY 1": the tag that found no room near its place went back onto it.
func test_s4_a_busy_floor_has_no_word_over_another() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var a: Dictionary = s.bunkers[0]
	a.understrike_transfer = {"unit_ids": [], "stage": "move", "ticks": 10}
	var seen := {}
	for size in [[Rect2(0, 34, 1280, 510), 0.75, Vector2(592, 130)], [Rect2(0, 34, 1920, 780), 1.12, Vector2(868, 150)]]:
		for what in ["quiet", "raid", "occupied_by"]:
			for room in [{}, {"id": 4242, "type": "workshop", "remaining_ticks": 0}]:
				for shut in [false, true]:
					var v := TagView.new()
					v.mv = {"_world": s.w}
					v.entrance_id = int(a.id)
					v.floor_index = 1
					v.show()
					v.content_rect = size[0]
					v._scale = size[1]
					v.position = size[2]
					v._intel_live = false
					var f: Dictionary = a.understrike_floors[1]
					f.room = room
					for k in ["raid", "occupied_by", "lockdown"]:
						f.erase(k)
					if what != "quiet":
						f[what] = {"owner": 1, "strength": 3, "pressure": 0} if what == "raid" else 1
					if shut:
						f["lockdown"] = true
					v._units = []
					v._draw_labels()
					var tell := "%s, %s, %s, doors %s" % [str(size[0].size), what, "module" if not room.is_empty() else "empty", "shut" if shut else "open"]
					check_eq(v.drawn.any(func(t): return String(t.text).begins_with("LOCKDOWN")), shut, tell + ": the lockdown line")
					check_eq(v.drawn.any(func(t): return String(t.text).begins_with("Build a module")), room.is_empty() and what == "quiet", tell + ": the building line only where one can build")
					if not room.is_empty() and what == "quiet" and not shut:
						var lift: Rect2 = v.drawn.filter(func(t): return String(t.text).begins_with("LIFT"))[0].box
						var transit: Rect2 = v.drawn.filter(func(t): return String(t.text).begins_with("vehicles"))[0].box
						check(absf(transit.position.y - lift.position.y) <= 34.0 and absf(transit.get_center().x - lift.get_center().x) <= 64.0, "%s: 'vehicles in transit' stands under the lift's line (%s, %s)" % [tell, transit, lift])
					for i in v.drawn.size():
						seen[String(v.drawn[i].text).get_slice(" ", 0)] = true
						for k in i:
							check(not (v.drawn[i].box as Rect2).intersects(v.drawn[k].box), "%s: '%s' and '%s' are apart" % [tell, v.drawn[i].text, v.drawn[k].text])
					v.free()
	for word in ["LOCKDOWN", "BAY", "LIFT", "vehicles", "SECTOR", "RAID", "NO", "MODULE", "STAIRS"]:
		check(seen.has(word), "'%s' was among the words tested (%s)" % [word, str(seen.keys())])


## The floor of the play where the fault was seen (1280x720): an empty B3 with a rail station and a portal, held by raiders behind shut doors. The line
## has its place there, and "BAY 1", whose own place is under it, stands clear.
func test_s4_the_lockdown_line_of_a_held_station_is_not_over_bay_1() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var a: Dictionary = s.bunkers[0]
	var fid := int(s.w.sys_state.network13.portals[int(s.portals[0])].floor_id)
	var index := 0
	while int(a.understrike_floors[index].id) != fid:
		index += 1
	var f: Dictionary = a.understrike_floors[index]
	f.room = {}
	f.vehicles = []
	SimWorld.Network13.Rail13.build_station_now(s.w, a, f)
	f["occupied_by"] = 1
	f["occupation_strength"] = 8
	f["lockdown"] = true
	var v := TagView.new()
	v.mv = {"_world": s.w}
	v.entrance_id = int(a.id)
	v.floor_index = index
	v.show()
	v.content_rect = Rect2(0, 34, 1280, 510)
	v._fit()
	v._portals = PortalView13.scan(s.w, f)
	v._units = []
	v._draw_labels()
	var words := v.drawn.map(func(t): return "%s %s" % [t.text, t.box])
	var line: Array = v.drawn.filter(func(t): return String(t.text).begins_with("LOCKDOWN"))
	check_eq(line.size(), 1, "the lockdown line is drawn (%s)" % str(words))
	var R4 = UnderFloorView.ROOM
	var own: Vector2 = v.to_screen(Vector2(R4.position.x + 6.5, R4.position.y + 0.2), 62.0)
	check(absf(line[0].box.get_center().x - own.x) < 1.0 and absf(line[0].box.position.y + 13.0 - own.y) < 1.0, "it stands at its own place %s (%s)" % [own, line[0].box])
	var bay: Vector2 = v.to_screen(v.Floor11.bay_points(f)[0] + Vector2(1.2, 1.9))
	check(absf(bay.x - line[0].box.get_center().x) < 40.0 and absf(bay.y - line[0].box.position.y) < 30.0, "and BAY 1 belongs right beside it (%s, %s)" % [bay, line[0].box])
	print("  HELD STATION ", str(words))
	for want in ["SECTOR OCCUPIED", "BAY 1", "BAY 2", "LIFT", "STAIRS", "MODULE SLOT"]:
		check(v.drawn.any(func(t): return String(t.text).begins_with(want)), "'%s' is drawn (%s)" % [want, str(words)])
	for i in v.drawn.size():
		for k in i:
			check(not (v.drawn[i].box as Rect2).intersects(v.drawn[k].box), "'%s' and '%s' are apart (%s, %s)" % [v.drawn[i].text, v.drawn[k].text, v.drawn[i].box, v.drawn[k].box])
	v.free()


## On a full floor the lockdown line stands above the picture (it lay on a vehicle in the hall), clear of the banner; on a small one where it was.
func test_s4_the_lockdown_line_lies_on_no_vehicle_of_a_full_floor() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var a: Dictionary = s.bunkers[0]
	var f: Dictionary = a.understrike_floors[0]
	f["lockdown"] = true
	for full in [false, true]:
		f.room = {"id": 4242, "type": "security", "remaining_ticks": 0}
		if full:
			f.room["full13"] = "security"
		for what in ["quiet", "raid"]:
			for live in [true, false]:
				var v := TagView.new()
				v.mv = {"_world": s.w}
				v.entrance_id = int(a.id)
				v.show()
				v.content_rect = Rect2(0, 34, 1280, 510)
				v._scale = 0.75
				v.position = Vector2(592, 130)
				v._intel_live = live
				f.erase("raid")
				if what == "raid":
					f["raid"] = {"owner": 1, "strength": 3, "pressure": 0}
				v._units = []
				v._draw_labels()
				var line: Rect2 = v.drawn.filter(func(t): return String(t.text).begins_with("LOCKDOWN"))[0].box
				var tell := "%s, %s, %s" % ["full" if full else "small", what, "seen" if live else "not seen"]
				check_eq(line.end.y < 135.0, full, tell + ": the line is above the hall only on a full floor (%s)" % line)
				check(v.drawn.all(func(t): return t.box == line or not (t.box as Rect2).intersects(line)), tell + ": on no other word")
				v.free()


## "vehicles in transit" belongs to the lift's line: with a hull on its place it takes the free spot nearest to that place, sideways too, and does
## not drop to the far side of the hull among the soldiers (720 play, a reaction force in the lift).
func test_s4_vehicles_in_transit_stays_by_the_lift() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var a: Dictionary = s.bunkers[0]
	a.understrike_transfer = {"unit_ids": [], "stage": "move", "ticks": 10}
	var v := TagView.new()
	v.mv = {"_world": s.w}
	v.entrance_id = int(a.id)
	v.floor_index = 1
	v.show()
	v.content_rect = Rect2(0, 34, 1280, 510)
	v._fit()
	var own := Rect2()
	var one_step := 0
	for hull in [Rect2()] + range(24).map(func(n): return Rect2(-40.0 + 24.0 * float(n % 8), -40.0 + 16.0 * float(n / 8), 34.0, 60.0)):
		if n_a(hull):
			v._units = []
		else:
			v._units = [{"id": 1, "rect": Rect2(hull.position + own.position, hull.size)}]
		v.drawn.clear()
		v._draw_labels()
		var box: Rect2 = v.drawn.filter(func(t): return String(t.text).begins_with("vehicles"))[0].box
		if n_a(hull):
			own = box
			continue
		var others: Array = v.drawn.filter(func(t): return t.box != box).map(func(t): return t.box) + [v._units[0].rect]
		check(not others.any(func(r): return (r as Rect2).intersects(box)), "hull %s: on nothing (%s)" % [v._units[0].rect, box])
		# its own place: under the lift, never less than 15 px below the lift's line, which steps aside for the hull too
		var lift: Rect2 = v.drawn.filter(func(t): return String(t.text).begins_with("LIFT"))[0].box
		var base: Vector2 = v.to_screen(Vector2(UnderFloorView.LIFT.position.x + 2.5, UnderFloorView.LIFT.position.y + 5.5))
		var place := Vector2(base.x - own.size.x * 0.5, maxf(base.y, lift.position.y + 13.0 + 15.0) - 12.0)
		var near := INF   # how far the nearest free spot is, with the margin the view keeps round its words (label_box: 2 px at the sides, 3 below)
		var here := false
		for col in range(-2, 3):
			for row in range(-4, 5):
				var spot := Rect2(place + Vector2(32.0 * float(col), 16.0 * float(row)), own.size).grow_individual(2.0, 0.0, 2.0, 3.0)
				if v.content_rect.encloses(spot) and not v._units[0].rect.intersects(spot) \
						and not v.drawn.any(func(t): return t.box != box and (t.box as Rect2).grow_individual(2.0, 0.0, 2.0, 3.0).intersects(spot)):
					near = minf(near, Vector2(32.0 * float(col), 16.0 * float(row)).length())
					here = here or (col == 0 and row == 0)
		if is_finite(near):
			one_step += 0 if here else 1
			check(box.position.distance_to(place) < near + 0.5, "hull %s: a free spot is %.1f px from its place, it went %.1f (%s)" % [v._units[0].rect, near, box.position.distance_to(place), box.position - place])
	check(one_step >= 2, "hulls with a free spot beside the place were seen (%d)" % one_step)
	v.free()


func n_a(r: Rect2) -> bool:
	return r.size == Vector2.ZERO


## A tag whose whole column is taken goes sideways; it was drawn over the others before.
func test_s4_a_tag_goes_sideways_when_its_column_is_taken() -> void:
	var v := TagView.new()
	v.content_rect = Rect2(0, 34, 1280, 510)
	v._scale = 0.75
	var p := Vector2(600, 300)
	var wall := Rect2(p.x - 40.0, p.y - 80.0, 80.0, 160.0)   # further up and down than clear_label_spot looks
	v._tags = [wall]
	v._tag(p, "STAIRS", Color.WHITE, 12, true, true)
	check_eq(v.drawn.size(), 1, "it is drawn")
	var box: Rect2 = v.drawn[0].box
	check(not box.intersects(wall), "beside the others, not over them (%s)" % box)
	check(v.content_rect.encloses(box), "and on the screen")
	v.free()


## A line with a fixed place keeps it: the tag that wants the same spot steps clear.
func test_s4_a_tag_makes_way_for_a_fixed_line() -> void:
	var v := TagView.new()
	v.content_rect = Rect2(0, 34, 1280, 510)
	v._scale = 0.5
	var p := Vector2(600, 300)
	v._fixed(p, "RAID", Color.WHITE, 16, true, true)
	v._tag(p, "LIFT", Color.WHITE, 13, true, true)
	check_eq(v.drawn.size(), 2, "both are drawn")
	check(not (v.drawn[1].box as Rect2).intersects(v.drawn[0].box), "apart (%s, %s)" % [v.drawn[0].box, v.drawn[1].box])
	v.free()


func test_b339_a_floor_tag_never_covers_another() -> void:
	var p := Vector2(400, 300)
	var first: Rect2 = _ask(UnderFloorView, "label_box", [p, 90.0, 14, false])
	var at: Vector2 = _ask(UnderFloorView, "clear_label_spot", [p + Vector2(20, 4), 40.0, 12, true, [], 1.0, [first]])
	check(at.is_finite() and not _ask(UnderFloorView, "label_box", [at, 40.0, 12, true]).intersects(first), "the second tag steps clear (%s)" % str(at))
	check_eq(_ask(UnderFloorView, "clear_label_spot", [p + Vector2(300, 0), 40.0, 12, true, [], 1.0, [first]]), p + Vector2(300, 0), "a tag clear of it stays")
	var area := Rect2(0, 0, 800, 320)   # the bottom panel starts just under the carrier: the free spot below it is not on the screen
	var hull := Rect2(340, 250, 120, 62)
	var wide = _ask_any(UnderFloorView, "wide_label_spot", [p, 90.0, 12, true, [{"rect": hull}], 1.0, [], area])
	if wide != null:
		var box := Rect2(wide.x - 45.0, wide.y - 12.0, 90.0, 14.0)
		check(area.encloses(box) and not box.intersects(hull), "the wide search stays on the screen, off the carrier (%s)" % str(box))


func test_b339_vehicle_spaces_never_exceed_the_floor() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var floor: Dictionary = a.understrike_floors[0]
	var one: Dictionary = o._park(w, a, "a_old_tank")
	o._park(w, a, "a_old_tank")
	w.sys_state.network13.trips[9001] = {"id": 9001, "owner": 0, "unit_id": int(one.id), "portal": int(s.portals[0]), "kind": "vehicle", "phase": "to_bay", "to": int(a.id), "reason": ""}
	floor.net13_reserved = {9001: 1}
	check_eq(_ask(BunkerStack, "bays_text", [floor, true, w]), "2/2", "a vehicle on the floor and the bay it drives to count once")
	check_eq(_ask(BunkerStack, "bays_passing", [floor, w]), 0, "nobody passes")
	floor.net13_reserved[9002] = 1
	check_eq(_ask_any(BunkerStack, "bays_text", [floor, true, w]), "2/2", "never 3/2")
	var hud: Object = o._hud(w, a, "floor", [])
	hud.bunker.inspect(hud, w)
	check(String(hud._insp_info.text).contains("Vehicle spaces 2 / 2 + 1 passing"), hud._insp_info.text)
	o._free(hud)


func test_b339_the_leviathan_is_not_offered_the_lift() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var a: Dictionary = s.bunkers[0]
	for q in [["a_mb_leviathan", false], ["a_old_tank", true]]:
		a.understrike_floors[0].vehicles = []
		var u: Dictionary = o._park(s.w, a, q[0])
		var hud: Object = o._hud(s.w, a, "floor", [u])
		hud.bunker.inspect(hud, s.w)
		var text := String(hud._insp_info.text)
		check_eq(text.contains("Right-click the lift"), q[1], "%s: %s" % [q[0], text])
		check_eq(text.contains("Too big for the lift"), not bool(q[1]), "%s says why" % q[0])
		o._free(hud)


## The longest card the review saw (a damaged carrier on a held trip) and a full Workshop floor, at the panel widths of 1280x720 and 1600x900.
func test_b339_the_inspector_fits_its_panel() -> void:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var car: Dictionary = o._park(w, a, Freight13.CARRIER)
	car.hp = float(car.max_hp) * 0.4
	car.uorder = {"type": "hold"}
	w.sys_state.network13.trips[9001] = {"id": 9001, "owner": 0, "unit_id": int(car.id), "portal": int(s.portals[0]), "kind": "carrier", "phase": "to_portal", "to": int(s.bunkers[1].id),
		"reason": Trips13.WAIT_HOLD % "Dray Freight Carrier"}
	a.understrike_floors[1].room.full13 = "workshop"
	for wide in [1280.0, 1600.0]:
		for q in [[[car], 0], [[], 1]]:
			var hud: Object = o._hud(w, a, "floor", q[0], q[1])
			hud._insp_scroll.custom_minimum_size.x = clampf(floorf(wide * 0.22), hud.INSP_MIN_W, 380.0)
			hud.bunker.inspect(hud, w)
			var label: Label = hud._insp_info
			var fs := label.get_theme_font_size("font_size")
			var p := TextParagraph.new()
			p.width = hud._insp_scroll.custom_minimum_size.x
			p.add_string(label.text, label.get_theme_font("font"), fs)
			var high := p.get_size().y + float(p.get_line_count() - 1) * float(label.get_theme_constant("line_spacing"))
			var free: float = float(hud.BOTTOM_H) - 16.0 - 44.0 - (18.0 if hud._insp_hp.visible else 0.0)
			check(high <= free, "%d px, floor %d: %.0f of %.0f px at size %d: %s" % [int(wide), int(q[1]), high, free, fs, label.text])
			check(fs >= 12, "still readable (%d)" % fs)
			o._free(hud)


# ---------------------------------------------------------------- B-346
## sha256 of hall frames 16 and 24 with the painted vehicles, taken from the approved layers before the scaffold became a sheet of its own (frame 0: test_floor_view13).
const B346_WHOLE := {
	"running": {16: "ee6a966c827f166c9f1fd164fbb3aae4d192483ddb99b890c46b121c1eb88238", 24: "36b4063f13d7a058ac363f5250e441201b66ee61fc9503a575e1b182e09badcc"},
	"emergency": {16: "c74ab96cf84fb5ac4efd2f4232958a426bb3832749dee1bc59a3cde54353b065", 24: "79b095e6840a466af607f9d29c452a9dc0bfc599d637d3d268a746291dd93d04"},
	"shutdown": {16: "627f5373187aa2e955c92de9df0514d6d1eca6c0c79a38c82a4275595112d639", 24: "2b67de1888f6e63f1659c16da4b213af1597f363e14bb80df84c3d4c8a1ed9eb"},
}


## The Workshop's picture `k` put together as the view does it: with the scaffold (and the painted vehicles, for the approved picture), or without both.
func _workshop_pic(draw: Dictionary, k: int, scaffold: bool) -> Image:
	var out := _sheet(draw.ground)
	for layer in [draw.shadow] + (draw.props as Array):
		if bool(layer.get("standin", false)) and not scaffold:
			continue
		for rec in [layer, layer.get("scaffold" if scaffold else "scaffold_off", {})]:
			if rec.is_empty():
				continue
			var c := Vector2i(int(rec.cell[0]), int(rec.cell[1]))
			var f := k % int(rec.frames)
			out.blend_rect(_sheet(rec), Rect2i(Vector2i(f % int(rec.cols), f / int(rec.cols)) * c, c), Vector2i(int(rec.pos[0]), int(rec.pos[1])))
	return out


func _sheet(rec: Dictionary) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(FFV.DIR % "workshop" + String(rec.file)))
	img.convert(Image.FORMAT_RGBA8)
	return img


## With its scaffold the Workshop is the approved picture to the pixel; without it no plank is left over bay 4, and the crane still stands.
func test_b346_the_scaffold_is_a_sheet_of_its_own() -> void:
	var man := FFV.manifest("workshop")
	var org := -FFV._origin_shift(man, "hall")
	for st in B346_WHOLE:
		var draw: Dictionary = man.draws.hall[st]
		for k in B346_WHOLE[st]:
			var whole := _workshop_pic(draw, k, true)
			var hc := HashingContext.new()
			hc.start(HashingContext.HASH_SHA256)
			hc.update(whole.get_data())
			check_eq(hc.finish().hex_encode(), B346_WHOLE[st][k], "%s frame %d with the scaffold is the approved picture" % [st, k])
			var bare := _workshop_pic(draw, k, false)
			var planks := [0, 0]
			for z in [2.4, 4.8, 7.2]:
				for i in 12:
					var at := Vector2i((org + UnderFloorView.iso(19.3, 2.1 + 0.16 * i, z * 9.8)).round())
					for q in [[0, whole], [1, bare]]:
						var c: Color = (q[1] as Image).get_pixelv(at)
						planks[q[0]] += 1 if c.r - c.b > 0.25 and c.r < 0.85 and c.g < 0.68 else 0
			check(planks[0] >= 24, "%s frame %d: the decks are there with it (%d of 36)" % [st, k, planks[0]])
			check(planks[1] <= 2, "%s frame %d: and gone without it (%d of 36)" % [st, k, planks[1]])
			for x in [17.25, 19.85]:
				var post := Vector2i((org + UnderFloorView.iso(x, 5.05, 5.0 * 9.8)).round())
				var c2 := bare.get_pixelv(post)
				check(c2.r > 0.6 and c2.b < 0.35, "%s frame %d: the crane's post at %.2f stays (%s)" % [st, k, x, str(c2)])


## Both pictures of the floor, all three looks: the scaffold's sheets are there, and loaded and kept with the picture.
func test_b346_every_workshop_picture_has_the_scaffold_sheets() -> void:
	FFV.threaded = false
	for mode in FFV.MODES:
		for st in ["running", "emergency", "shutdown"]:
			var draw: Dictionary = FFV.manifest("workshop").draws[mode][st]
			var files: Array = []
			for layer in [draw.shadow] + (draw.props as Array):
				for part in ["scaffold", "scaffold_off"]:
					if layer.has(part):
						files.append(String(layer[part].file))
			check(draw.shadow.has("scaffold"), "%s %s: its shadow goes with it" % [mode, st])
			check(files.size() >= 4, "%s %s: %s" % [mode, st, str(files)])
			for f in files:
				check(FileAccess.file_exists(FFV.DIR % "workshop" + f), f)
	var lay: Dictionary = FFV.manifest("workshop").draws.hall.emergency
	check(FFV.ready("workshop", lay), "the picture loads")
	FFV._keep([{"type": "workshop", "mode": "hall", "state": "emergency"}])
	if check(lay.shadow.has("scaffold"), "a scaffold sheet"):
		check(FFV._tex.has(FFV.DIR % "workshop" + String(lay.shadow.scaffold.file)), "its sheet is loaded and kept")
	FFV._tex.clear()
	FFV.threaded = true


## What is drawn of a layer: the scaffold while it stands, the pixels it hides while it is away, both on the way.
func test_b346_a_layer_shows_the_scaffold_or_what_is_behind_it() -> void:
	if not check((FFV as GDScript).get_script_method_list().any(func(m): return m.name == "layer_parts"), "the parts of a layer"):
		return
	var layer := {"file": "a", "scaffold": {"file": "b"}, "scaffold_off": {"file": "c"}}
	for q in [[1.0, [["a", 1.0], ["b", 1.0]]], [0.0, [["a", 1.0], ["c", 1.0]]], [0.25, [["a", 1.0], ["b", 0.25], ["c", 0.75]]]]:
		var got: Array = (FFV as GDScript).callv("layer_parts", [layer, q[0]]).map(func(p): return [p[0].file, p[1]])
		check_eq(got, q[1], "scaffold %.2f" % q[0])
	check_eq((FFV as GDScript).callv("layer_parts", [{"file": "a"}, 0.5]).size(), 1, "a layer without one")


func _workshop() -> Dictionary:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var a: Dictionary = s.bunkers[0]
	var f: Dictionary = a.understrike_floors[0]
	f.room = {"id": 4242, "type": "workshop", "full13": "workshop", "remaining_ticks": 0}
	f.vehicles = []
	return {"o": o, "w": s.w, "a": a, "f": f}


## Who has bay 4 decides: empty or a Leviathan, the scaffold stands; a smaller vehicle in it, or with the order to drive there, and it is rolled away.
func test_b346_the_scaffold_makes_room_for_a_smaller_vehicle() -> void:
	var s := _workshop()
	var f: Dictionary = s.f
	var a: Dictionary = s.a
	var stands := func() -> Variant: return _ask(FFV, "scaffold_stands", [f, a])
	check_eq(stands.call(), true, "nobody here")
	var pts: Array = SimWorld.FullFloor13.bay_points(f)
	for def in ["ifv", "a_old_tank", Freight13.CARRIER, "a_mb_viper"]:
		f.vehicles = []
		var u: Dictionary = s.o._park(s.w, a, def)
		for b in 4:
			u.ufp = pts[b]
			check_eq(stands.call(), b != 3, "%s in bay %d" % [def, b + 1])
		u.ufp = pts[0]
		for q in [["move", pts[3], false], ["attack_move", pts[3], false], ["move", pts[2], true], ["move", Vector2(18.6, 8.0), true], ["hold", pts[3], true]]:
			u.uorder = {"type": q[0], "floor_id": int(f.id), "target": q[1]}
			check_eq(stands.call(), q[2], "%s in bay 1 with the order %s to %s" % [def, q[0], str(q[1])])
		u.uorder = {"type": "move", "floor_id": int(f.id), "target": pts[0]}
		u.ufp = Vector2(18.6, 5.0)
		check_eq(stands.call(), false, "%s still on its way out of bay 4" % def)
		u.ufp = Vector2(18.6, 6.5)
		check_eq(stands.call(), true, "%s out in the aisle" % def)
	f.vehicles = []
	var lev: Dictionary = s.o._park(s.w, a, "a_mb_leviathan")
	lev.ufp = Vector2(17.25, 3.0)
	check_eq(stands.call(), true, "the Leviathan over bays 3 and 4 is worked on from it")
	lev.ufp = pts[0]
	lev.uorder = {"type": "move", "floor_id": int(f.id), "target": Vector2(17.25, 3.0)}
	check_eq(stands.call(), true, "and it stands while the Leviathan drives there")
	f.vehicles = []
	var other: Dictionary = s.o._park(s.w, a, "ifv", 1)
	other.uorder = {"type": "move", "floor_id": int(f.id), "target": pts[3]}
	check_eq(stands.call(), false, "a vehicle on another floor starts for bay 4")
	other.uorder.floor_id = int(a.understrike_floors[1].id)
	check_eq(stands.call(), true, "the same spot on its own floor is not this bay")
	other.erase("uorder")
	other.ufp = pts[3]
	check_eq(stands.call(), true, "nor is standing there on another floor")


## The view outside a window: nothing to ask where the mouse is.
class NoMouseView extends "res://presentation/view/under_floor_view.gd":
	func _update_hover() -> void:
		pass


## The view: the scaffold goes and comes in steps, never at once; a floor just opened shows it as it is. What is drawn is that share, on every layer.
func test_b346_the_scaffold_never_pops() -> void:
	var s := _workshop()
	var u: Dictionary = s.o._park(s.w, s.a, "ifv")
	var pts: Array = SimWorld.FullFloor13.bay_points(s.f)
	var v = NoMouseView.new()
	if not check(v.has_method("_update_scaffold"), "the view moves the scaffold"):
		v.free()
		return
	v._ready()
	v.content_rect = Rect2(0, 34, 1280, 510)
	v.open({"_world": s.w}, 0, int(s.a.id), 0)
	v._process(0.05)
	check_eq(v._scaffold, 1.0, "bay 4 empty: it stands")
	u.uorder = {"type": "move", "floor_id": int(s.f.id), "target": pts[3]}
	var before: String = var_to_str(s.a.understrike_floors)
	var last := 1.0
	var steps := 0
	while v._scaffold > 0.0 and steps < 100:
		v._process(0.05)
		check(last - v._scaffold < 0.2, "no jump (%.2f to %.2f)" % [last, v._scaffold])
		last = v._scaffold
		steps += 1
	check(steps >= 5 and steps <= 30, "gone in %d steps of 0.05 s" % steps)
	check_eq(var_to_str(s.a.understrike_floors) == before, true, "the view only reads")
	FFV.threaded = false
	var ci := Node2D.new()
	for q in [0.0, 0.5, 1.0]:
		for item in (FFV as GDScript).callv("prop_items", [ci, s.f, "hall", s.w, s.a, 0.0, Color.WHITE, q]):
			check_eq((item[1] as Callable).get_bound_arguments().back(), q, "every layer is drawn with it at %.1f" % q)
	ci.free()
	u.erase("uorder")
	u.ufp = pts[3]
	v.set_floor(1)
	v._process(0.05)
	check_eq(v._scaffold, 1.0, "another floor")
	v.set_floor(0)
	v._process(0.05)
	check_eq(v._scaffold, 0.0, "back on the floor: the vehicle stands there, so it is gone at once")
	u.ufp = pts[0]
	v._process(0.05)
	check(v._scaffold > 0.0 and v._scaffold < 0.3, "it comes back in steps too (%.2f)" % v._scaffold)
	v.close()
	v.open({"_world": s.w}, 0, int(s.a.id), 0)
	v._process(0.05)
	check_eq(v._scaffold, 1.0, "opened again: as it is")
	FFV._tex.clear()
	FFV.threaded = true
	v.free()


# ---------------------------------------------------------------- B-347: the vehicle under the pointer
## The view as it draws its units, without a window: the pictures go nowhere, what _draw_unit notes down for the pointer stays.
class HandView extends "res://presentation/view/under_floor_view.gd":
	func _update_hover() -> void:
		pass
	func _blit(_pic: Dictionary, _mod: Color) -> void:
		pass
	func _draw_in_ring(_tex: Texture2D, _at: Vector2, _flip: bool, _mod: Color, _ring: Dictionary, _size := Vector2.ZERO) -> void:
		pass
	func show_units(floor: Dictionary) -> void:
		_units.clear()
		var slots := _unit_slots(floor)
		slots.sort_custom(func(p, q): return p.cell.x + p.cell.y < q.cell.x + q.cell.y)
		for slot in slots:
			_draw_unit(slot)


func _hand_view(s: Dictionary) -> Node2D:
	var v := HandView.new()
	v._ready()
	v.content_rect = Rect2(0, 34, 1280, 510)
	v.open({"_world": s.w}, 0, int(s.a.id), 0)
	v._process(0.05)
	return v


## Who is seen at a screen point, worked out here from the pictures themselves: the last drawn unit with a solid pixel there, -1 for none. `slots` in drawing order.
func _seen_at(v, pics: Array, at: Vector2) -> int:
	var p: Vector2 = (at - v.position) / v._scale
	for i in range(pics.size() - 1, -1, -1):
		var pic: Dictionary = pics[i][1]
		if Rect2(pic.at, pic.size).has_point(p):
			var img: Image = pics[i][2]
			var q := Vector2i((p - pic.at) / pic.size * Vector2(img.get_size()))
			if img.get_pixelv(q).a >= 0.5:
				return int(pics[i][0])
	return -1


## True when a drawn pixel lies within `r` screen px of the point, looked for at every half px: so give it half a px more than the margin (the rings above can miss a thin one).
func _seen_within(v, pics: Array, at: Vector2, r: float) -> bool:
	var n := ceili(r * 2.0)
	return range(-n, n + 1).any(func(y): return range(-n, n + 1).any(func(x): return Vector2(x, y).length() * 0.5 <= r and _seen_at(v, pics, at + Vector2(x, y) * 0.5) >= 0))


func _pictures(v) -> Array:
	return v._units.map(func(rec): return [rec.id, rec.pics[0], (rec.pics[0].texture as Texture2D).get_image()])


## Every point of the bays, with the carrier in each of them once: the pointer takes the vehicle that is seen there, and nothing where nothing is near.
func test_b347_the_pointer_takes_the_vehicle_that_is_seen_there() -> void:
	for type in ["workshop", "storage", ""]:
		var s := _workshop()
		var workshop: Dictionary = s.f.room
		var v = _hand_view(s)
		if not check(v.has_method("_unit_at"), "the view tells the vehicle under a point"):
			v.free()
			return
		var pts: Array = SimWorld.FullFloor13.bay_points(_workshop().f)
		for big in 4:
			s.f.vehicles = []
			s.f.room = workshop   # they are parked in its four bays; then the floor becomes the one asked for (Storage has no bays)
			var small := ["ifv", "a_old_tank", "a_mb_viper"]
			for b in 4:
				var u: Dictionary = s.o._park(s.w, s.a, Freight13.CARRIER if b == big else small.pop_front())
				u.ufp = pts[b]
			s.f.room = {} if type == "" else {"id": 4242, "type": type, "full13": type, "remaining_ticks": 0}
			v.show_units(s.f)
			if not check_eq(v._units.size(), 4, "%s floor: four are drawn" % type):
				v.free()
				return
			var pics := _pictures(v)
			var area := Rect2(v._units[0].rect)
			for rec in v._units:
				area = area.merge(rec.rect)
			var seen := {}
			var wrong := 0
			var far := 0
			for y in range(int(area.position.y), int(area.end.y), 3):
				for x in range(int(area.position.x), int(area.end.x), 3):
					var at := Vector2(x, y)
					var want := _seen_at(v, pics, at)
					if want >= 0:
						seen[want] = int(seen.get(want, 0)) + 1
						wrong += 1 if v._unit_at(at) != want else 0
					elif range(16).all(func(k): return _seen_at(v, pics, at + Vector2.from_angle(k * PI / 8.0) * 5.0) < 0 and _seen_at(v, pics, at + Vector2.from_angle(k * PI / 8.0) * 9.0) < 0) \
							and range(8).all(func(k): return _seen_at(v, pics, at + Vector2.from_angle(k * PI / 4.0) * 2.0) < 0):
						far += 1
						wrong += 1 if v._unit_at(at) >= 0 and v._units.all(func(r): return not (r.rect as Rect2).grow(-9.0).has_point(at)) and not _seen_within(v, pics, at, v.PICK_MARGIN + 0.5) else 0
			check_eq(seen.size(), 4, "%s floor, carrier in bay %d: all four are seen (%s)" % [type, big + 1, str(seen)])
			check_eq(wrong, 0, "%s floor, carrier in bay %d: points that take another vehicle (%d empty ones)" % [type, big + 1, far])
		v.free()


## Vehicles that stand so close that one hides part of the other: the one in front takes the click.
func test_b347_the_front_vehicle_takes_the_click() -> void:
	var s := _workshop()
	var pts: Array = SimWorld.FullFloor13.bay_points(s.f)
	var ids: Array = []
	for kind in [Freight13.CARRIER, "a_old_tank"]:
		var u: Dictionary = s.o._park(s.w, s.a, kind)
		u.ufp = (pts[1] as Vector2) + Vector2(0.0, 0.7) * float(ids.size())   # the tank nearer to the viewer
		ids.append(int(u.id))
	var v = _hand_view(s)
	if not check(v.has_method("_unit_at"), "the view tells the vehicle under a point"):
		v.free()
		return
	v.show_units(s.f)
	var pics := _pictures(v)
	var both := 0
	var wrong := 0
	var area: Rect2 = (v._units[0].rect as Rect2).merge(v._units[1].rect)
	for y in range(int(area.position.y), int(area.end.y), 2):
		for x in range(int(area.position.x), int(area.end.x), 2):
			var at := Vector2(x, y)
			if pics.all(func(p): return _seen_at(v, [p], at) >= 0):
				both += 1
				wrong += 1 if v._unit_at(at) != ids[1] else 0
	check(both >= 20, "they overlap (%d points)" % both)
	check_eq(wrong, 0, "points where the hidden one is taken")
	v.free()


## A click beside a vehicle still takes it, one farther off does not; a drag box takes who it touches, not who only has an empty corner of its cell there.
func test_b347_a_small_margin_and_the_drag_box() -> void:
	var s := _workshop()
	var u: Dictionary = s.o._park(s.w, s.a, Freight13.CARRIER)
	u.ufp = SimWorld.FullFloor13.bay_points(s.f)[2]
	var v = _hand_view(s)
	if not check(v.has_method("_unit_at") and v.has_method("_shows_in"), "the view tells the vehicle under a point"):
		v.free()
		return
	v.show_units(s.f)
	var pics := _pictures(v)
	var rect: Rect2 = v._units[0].rect
	var mid := rect.get_center().floor()
	var edge := mid
	while _seen_at(v, pics, edge) >= 0 or _seen_at(v, pics, edge + Vector2(1, 0)) >= 0 or _seen_at(v, pics, edge + Vector2(2, 0)) >= 0:
		edge.x += 1.0
	check(edge.x > mid.x and rect.has_point(edge + Vector2(16, 0)), "the cell reaches far past the hull (edge %s, cell %s)" % [str(edge), str(rect)])
	check_eq(v._unit_at(edge + Vector2(3, 0)), int(u.id), "3 px beside it")
	check_eq(v._unit_at(edge + Vector2(14, 0)), -1, "14 px beside it")
	for q in [[Rect2(rect.position + Vector2(1, 1), Vector2(12, 12)), []], [Rect2(mid - Vector2(8, 8), Vector2(16, 16)), [int(u.id)]], [rect.grow(5.0), [int(u.id)]],
			[Rect2(edge + Vector2(4, -6), Vector2(12, 12)), []]]:
		v._drag_from = q[0].position
		v._finish_select(q[0].end, false)
		check_eq(v.selection, q[1], "box %s" % str(q[0]))
	v._drag_from = null
	v.free()


## A vehicle in a tunnel mouth: what the ring hides cannot be clicked, what stands in the room can.
func test_b347_a_vehicle_in_a_tunnel_mouth() -> void:
	var s := _workshop()
	var u: Dictionary = s.o._park(s.w, s.a, Freight13.CARRIER)
	u.ufp = Vector2(15.5, -0.3)
	u.ufacing = PI * 0.5
	var v = _hand_view(s)
	if not check(v.has_method("_unit_at"), "the view tells the vehicle under a point"):
		v.free()
		return
	var cut: Dictionary = UnderFloorView.PortalView13.cut_for("n", Vector2(15.5, 1.2), u.ufp, Trips13.half_len(u))
	if not check(not cut.is_empty(), "it stands in the wall plane"):
		v.free()
		return
	v.show_units(s.f)
	var rec: Dictionary = v._units[0]
	var pics := _pictures(v)
	rec["ring"] = v._ring_box(cut, u)
	var pieces: Array = v._ring_cut(pics[0][1].at, pics[0][1].size, rec.ring)
	var out := 0
	var hidden := 0
	var wrong := 0
	for y in range(int(rec.rect.position.y), int(rec.rect.end.y), 2):
		for x in range(int(rec.rect.position.x), int(rec.rect.end.x), 2):
			var at := Vector2(x, y) + Vector2(0.3, 0.3)
			if _seen_at(v, pics, at) < 0:
				continue
			var p: Vector2 = (at - v.position) / v._scale
			var there := pieces.any(func(pc): return Geometry2D.is_point_in_polygon(p, pc.pts))
			out += 1 if there else 0
			hidden += 0 if there else 1
			wrong += 1 if v._shows_at(rec, at) != there else 0
	check(out > 50 and hidden > 20, "part of it is out in the room (%d points) and part is hidden (%d)" % [out, hidden])
	check_eq(wrong, 0, "points told wrongly")
	v.free()


## Without G13 the bunker picks as G12 did: the last drawn cell.
func test_b347_without_g13_the_last_drawn_cell_as_before() -> void:
	var v = NoMouseView.new()
	if not check(v.has_method("_unit_at"), "the view tells the vehicle under a point"):
		v.free()
		return
	var empty := BitMap.new()
	empty.create(Vector2i(60, 60))
	var recs: Array = []
	for i in 2:
		var r := Rect2(i * 20.0, 0, 60, 60)
		recs.append({"id": 7 + i, "rect": r, "pics": [{"texture": null, "at": r.position, "size": r.size, "flip": false, "solid": empty}]})
	v._units = recs
	v._scale = 1.0
	v.mv = {"_world": make_world()}
	check_eq(v._unit_at(Vector2(30, 30)), 8, "G13 off")
	check_eq(v._unit_at(Vector2(10, 30)), 7, "G13 off, one cell there")
	v.mv = {"_world": make_world({"network13": true})}
	check_eq(v._unit_at(Vector2(30, 30)), -1, "G13 on: nothing is drawn there")
	v.free()


# ---------------------------------------------------------------- B-348: flat floor art lies under the vehicles
## Spots that are floor in every state: [picture, name, tile rect]. The lube pit of bay 1, the wash bay's and the shops' slabs, the marked floors of Storage.
const FLAT_SPOTS := {"workshop": [["the lube pit", Rect2(10.15, 2.6, 0.45, 2.0)], ["the powerpack shop's slab", Rect2(4.4, 13.1, 3.0, 0.3)]],
	"storage": [["the rack store's slab", Rect2(9.3, 9.3, 0.4, 1.8)], ["the parcel line's slab", Rect2(10.5, 3.3, 1.0, 0.25)]],
	"security": [["the slab of reaction bay 1", Rect2(11.7, 0.9, 1.7, 1.5)], ["the slab of reaction bay 2", Rect2(13.7, 0.9, 1.6, 1.5)]]}   # s4.tank_hidden


func _band_share(type: String, draw: Dictionary, k: int, org: Vector2, spot: Rect2) -> float:
	var held := 0
	var all := 0
	for layer in draw.props:
		if bool(layer.get("standin", false)):
			continue
		var img := _type_sheet(type, layer)
		var c := Vector2i(int(layer.cell[0]), int(layer.cell[1]))
		var f := k % int(layer.frames)
		var from := Vector2i(f % int(layer.cols), f / int(layer.cols)) * c - Vector2i(int(layer.pos[0]), int(layer.pos[1]))
		for i in 12:
			for j in 12:
				var t := spot.position + spot.size * Vector2((i + 0.5) / 12.0, (j + 0.5) / 12.0)
				var at := Vector2i(org + Vector2((t.x - t.y) * 32.0, (t.x + t.y) * 16.0))
				var q := at + from
				if Rect2i(q - Vector2i(f % int(layer.cols), f / int(layer.cols)) * c, Vector2i.ONE).intersects(Rect2i(Vector2i.ZERO, c)):
					held += 1 if img.get_pixelv(q).a > 0.0 else 0
	all = 144
	return float(held) / all


var _sheets := {}
func _type_sheet(type: String, rec: Dictionary) -> Image:
	var path := FFV.DIR % type + String(rec.file)
	if not _sheets.has(path):
		_sheets[path] = Image.load_from_file(ProjectSettings.globalize_path(path))
	return _sheets[path]


func test_b348_flat_floor_art_lies_under_the_vehicles() -> void:
	for type in FLAT_SPOTS:
		var man := FFV.manifest(type)
		var org := -FFV._origin_shift(man, "hall")
		for view in ["hall", "rooms"]:
			for st in ["running", "emergency", "shutdown"]:
				for spot in FLAT_SPOTS[type]:
					for k in [0, 11]:
						var share := _band_share(type, man.draws[view][st], k, org, spot[1])
						check(share < 0.2, "%s %s %s frame %d: %s is not drawn over a vehicle (%.0f %% of it is)" % [type, view, st, k, spot[0], share * 100.0])
			_sheets.clear()
