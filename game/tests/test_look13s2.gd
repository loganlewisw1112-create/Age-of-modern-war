extends "res://tests/test_base.gd"
## G13 slice 2 fix round 22 (B-289, B-290, B-292, B-293, B-294, card.vehicle_spaces): what the bunker views and cards show. NOT YET RUN (fx99 stopped at its call cap).

const Orders = preload("res://tests/test_orders13s2.gd")
const PortalView13 = preload("res://presentation/view/portal_view13.gd")
const UnderFloorView = preload("res://presentation/view/under_floor_view.gd")
const FFV = preload("res://presentation/view/full_floor_view13.gd")
const BunkerHud = preload("res://presentation/hud/bunker_hud.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Trips13 = preload("res://sim/systems/trips13.gd")
const UiKitFx = preload("res://presentation/ui5/kit/ui_kit.gd")


func _noop() -> void:
	pass


func test_b289_a_hull_under_the_gantry_rail_draws_over_it() -> void:
	var lev := {"rect": Rect2(3.6, 1.585, 7.4, 2.03), "h": 8.7}
	var rail := [{"rect": Rect2(7.35, 2.9, 0.65, 0.24), "h": 10.4}]
	var post := [{"rect": Rect2(7.43, 2.25, 0.24, 0.3), "h": 8.5}]
	check(PortalView13.passes_under(lev, rail), "the hull's ground box lies under the rail")
	check(not PortalView13.passes_under(lev, post), "a post is not a rail")
	var items := [[3.0, Callable(self, "_noop"), lev, "u"], [5.0, Callable(self, "_noop"), rail, "p"]]
	check_eq(PortalView13.order_items(items)[0][3], "p", "the rail draws first, the hull over it")
	var past_end := [{"rect": Rect2(11.0, 2.9, 0.65, 0.24), "h": 10.4}]   # the real game: the rail segment 0.78 tiles past the hull's end drew over its rear flank
	check(PortalView13.passes_under({"rect": Rect2(2.58, -1.28, 7.63, 4.56), "h": 8.66}, past_end), "a segment just past the hull end still draws behind it")
	check(not PortalView13.passes_under({"rect": Rect2(2.58, -1.28, 5.0, 4.56), "h": 8.66}, past_end), "a segment well clear of the hull is not under it")
	var clear := [[3.0, Callable(self, "_noop"), {"rect": Rect2(3.6, 0.2, 7.4, 1.0), "h": 8.7}, "u"], [5.0, Callable(self, "_noop"), rail, "p"]]
	check_eq(PortalView13.order_items(clear)[0][3], "u", "a hull clear of the rail keeps the key order")


func test_b293_a_label_box_over_a_hull_is_refused() -> void:
	var hull := {"rect": Rect2(100, 100, 64, 48)}
	var crew := {"rect": Rect2(300, 100, 18, 28)}
	check(UnderFloorView.label_hits_vehicle(Rect2(120, 120, 80, 14), [hull], 1.0), "a tag over a hull hits it")
	check(not UnderFloorView.label_hits_vehicle(Rect2(120, 200, 80, 14), [hull], 1.0), "a tag clear of the hull does not")
	check(not UnderFloorView.label_hits_vehicle(Rect2(290, 110, 80, 14), [crew], 1.0), "a crew figure is no hull")


func _fixture() -> Dictionary:
	var o = Orders.new()
	var s: Dictionary = o._scene()
	var a: Dictionary = s.bunkers[0]
	var tank: Dictionary = o._park(s.w, a, "a_old_tank", 0)
	var v: Node2D = UnderFloorView.new()
	v.mv = {"_world": s.w}
	v.entrance_id = int(a.id)
	v.content_rect = Rect2(0, 60, 1500, 640)
	return {"s": s, "a": a, "tank": tank, "v": v, "o": o}


func test_b292_the_cabin_rider_is_drawn_and_selectable_on_its_floor() -> void:
	var f := _fixture()
	var a: Dictionary = f.a
	var tank: Dictionary = f.tank
	var fl: Array = a.understrike_floors
	a.understrike_transfer = {"unit_ids": [int(tank.id)], "from": int(fl[0].id), "to": int(fl[1].id), "ticks": 0, "total": 300}
	var v: Node2D = f.v
	v.floor_index = 1
	v._update_cabin()
	check(bool(v._cabin.visible) and bool(v._cabin.here), "the cabin waits at B2: drawn, level with the floor")
	check_eq(v._lift_words(a), "waiting at B2", "the label says where the cabin is")
	var riders: Array = v._unit_slots(fl[1]).filter(func(sl): return int(sl.unit.id) == int(tank.id))
	check_eq(riders.size(), 1, "the rider has a slot on B2")
	check(riders.size() == 1 and riders[0].has("z"), "drawn in the cabin")
	check(v.floor_units().any(func(u): return int(u.id) == int(tank.id)), "selectable on B2")
	a.understrike_transfer.ticks = 150
	v.floor_index = 0
	v._update_cabin()
	check_eq(v._lift_words(a), "moving B1 to B2", "mid-trip words")
	a.erase("understrike_transfer")
	v._update_cabin()
	check_eq(v._lift_words(a), "idle", "no trip: idle, never 'at surface'")
	v.free()


func test_b294_repairing_wins_over_on_its_way() -> void:
	var f := _fixture()
	var w: SimWorld = f.s.w
	var a: Dictionary = f.a
	var u: Dictionary = f.tank
	u.hp = 10
	var trips: Dictionary = w.sys_state[Network13.KEY].trips
	trips[777] = {"id": 777, "unit_id": int(u.id), "from": int(a.id) + 1, "to": int(a.id), "phase": "to_portal", "reason": ""}
	check(BunkerHud.activity(w, a, u, false).begins_with("On its way"), "on a trip: the trip line")
	check(not BunkerHud.activity(w, a, u, true).begins_with("On its way"), "repairing in this bunker: no trip line")
	trips[777].to = int(a.id) + 1
	check(BunkerHud.activity(w, a, u, true).begins_with("On its way"), "a trip to another bunker still says so")
	f.v.free()


func test_vehicle_spaces_line_only_where_there_are_bays() -> void:
	var f := _fixture()
	var o = f.o
	var a: Dictionary = f.a
	var fl: Dictionary = a.understrike_floors[1]
	fl.room = {"id": 5151, "type": "storage", "full13": "storage", "remaining_ticks": 0}
	check_eq(Floor11.vehicle_capacity(fl), 0, "a full Storage has no vehicle spaces")
	var hud: Object = o._hud(f.s.w, a, "floor", [], 1)
	hud.bunker.inspect(hud, f.s.w)
	check(not String(hud._insp_info.text).contains("Vehicle spaces"), "no 'Vehicle spaces' on a bay-less floor")
	check(String(hud._insp_info.text).contains("Troops"), "the troops count stays")
	o._free(hud)
	var hud2: Object = o._hud(f.s.w, a, "floor", [], 0)
	hud2.bunker.inspect(hud2, f.s.w)
	check(String(hud2._insp_info.text).contains("Vehicle spaces"), "a floor with bays keeps the line")
	o._free(hud2)
	f.v.free()


func test_b290_the_rooms_pictures_split_out_the_bay_vehicles() -> void:
	var man := FFV.manifest("workshop")
	for state in ["running", "emergency", "shutdown"]:
		var props: Array = man.draws.rooms[state].props
		check(props.any(func(p): return bool(p.get("standin", false))), "rooms %s has the stand-in layer the view skips" % state)


func test_b294_card_shows_one_state_line_when_repairing() -> void:
	var f := _fixture()
	var a: Dictionary = f.a
	var u: Dictionary = f.tank
	u.hp = 10
	var home: Dictionary = Floor11.floor_of(a, u)
	home.room = {"id": 6161, "type": "workshop", "full13": "workshop", "remaining_ticks": 0}
	var pts: Array = SimWorld.FullFloor13.bay_points(home)
	if not check(not pts.is_empty(), "fixture: the full Workshop has repair bays"):
		f.v.free()
		return
	u.ufp = SimWorld.FullFloor13._run_spot(pts, 0, SimWorld.FullFloor13._size(u))   # parked in its repair bay
	u.erase("uorder")
	check(SimWorld.FullFloor13.in_repair_bay(home, u), "fixture: the sim repairs it there (B-294 gate)")
	var hud: Object = f.o._hud(f.s.w, a, "floor", [u], Floor11.floor_index(a, int(home.id)))
	hud.bunker.inspect(hud, f.s.w)
	var lines: PackedStringArray = String(hud._insp_info.text).split("\n")
	check(lines.has("Repairing"), "a vehicle under repair says Repairing")
	check(not lines.has("Ready"), "and not Ready as well")
	# B-300 (orch round21): driving to its bay on a full Workshop the sim gives it no hp: its Moving line, never Repairing
	u.uorder = {"type": "move", "floor_id": int(home.id), "target": (u.ufp as Vector2) + Vector2(0.0, 3.0), "path": [], "phase": "plan"}
	check(not SimWorld.FullFloor13.in_repair_bay(home, u), "fixture: driving, the sim does not repair it")
	check(BunkerHud.activity(f.s.w, a, u, false).begins_with("Moving"), "the fixture does give a Moving line")
	hud.bunker.inspect(hud, f.s.w)
	lines = String(hud._insp_info.text).split("\n")
	check(not lines.has("Repairing"), "not Repairing while the sim does not repair it: %s" % str(lines))
	check(Array(lines).any(func(l): return l.begins_with("Moving")), "its Moving line shows: %s" % str(lines))
	f.o._free(hud)
	f.v.free()


## f5.card (B-295): a vehicle that waits for a free bay (Trips13.PARK_WHY on the unit, written and cleared by the sim) says why on its card: once, a whole row.
func test_f5_a_vehicle_waiting_for_a_bay_shows_the_reason_once_and_loses_it_when_cleared() -> void:
	var f := _fixture()
	var a: Dictionary = f.a
	var tank: Dictionary = f.tank
	var why: String = Trips13.WAIT_NO_BAY % "B2"
	var hud: Object = f.o._hud(f.s.w, a, "floor", [tank], 0)
	hud.bunker.inspect(hud, f.s.w)
	check(not String(hud._insp_info.text).contains("Waiting: no free bay"), "no reason on a vehicle that is not waiting: %s" % hud._insp_info.text)
	tank[Trips13.PARK_WHY] = why
	hud.bunker.inspect(hud, f.s.w)
	var text := String(hud._insp_info.text)
	check_eq(text.count(why), 1, "the whole sentence once: %s" % text)
	check(text.contains("A attack-move · S stop · H hold"), "the controls line stays: %s" % text)
	tank.erase(Trips13.PARK_WHY)   # the sim cleared it (_park_spot / retry_parks erase it)
	hud.bunker.inspect(hud, f.s.w)
	check(not String(hud._insp_info.text).contains("Waiting: no free bay"), "gone once the sim clears it: %s" % hud._insp_info.text)
	f.o._free(hud)
	f.v.free()


func test_f5_the_longest_bay_reason_is_one_row_of_the_card() -> void:
	var font: Font = UiKitFx.font(false)
	var longest: String = Trips13.WAIT_NO_BAY % "B99"
	var rows := font.get_multiline_string_size(longest, HORIZONTAL_ALIGNMENT_LEFT, 335.0, 14).y / font.get_height(14)   # the card width test_b275 holds the state lines to
	check(rows <= 1.01, "'%s' is one row at 335 px (%.1f)" % [longest, rows])


## B-299 (orch round21, reva37 V1): a vehicle riding the cabin, selected on the floor the cabin waits at (B-292), right-clicked on the stairs
## or the lift: a vehicle order (through the normal command path) or nothing, never an infantry deploy.
func test_b299_a_cabin_vehicle_right_clicked_on_the_lift_or_stairs_is_never_an_infantry_deploy() -> void:
	var f := _fixture()
	var a: Dictionary = f.a
	var tank: Dictionary = f.tank
	var fl: Array = a.understrike_floors
	a.understrike_transfer = {"unit_ids": [int(tank.id)], "from": int(fl[0].id), "to": int(fl[1].id), "ticks": 0, "total": 300}
	var v: Node2D = f.v
	v.floor_index = 1
	v._update_cabin()
	var got: Array = []
	v.command_requested.connect(func(c): got.append(c))
	v.selection = [int(tank.id)]
	check(v.floor_units().has(tank), "fixture: the rider is selectable on the cabin's floor (B-292)")
	for area in ["stairs", "lift"]:
		got.clear()
		v.hover_area = area
		v._right_click(Vector2(8.0, 6.0))   # dbg39: aimed at a floor cell (headless: no mouse), so a click that is no deploy reaches the order path
		var types := got.map(func(c): return String(c.get("type", "")))
		check(not types.has("understrike_deploy_infantry"), "never an infantry deploy (%s: %s)" % [area, str(types)])
		check(types.size() > 0, "a command is given (%s: %s)" % [area, str(types)])
		check(types.all(func(t): return t == "understrike_order"), "only the normal order path (%s: %s)" % [area, str(types)])
	v.free()


func test_b302_the_lift_label_stands_clear_of_a_cabin_rider() -> void:
	var p := Vector2(400, 300)
	var rider := {"rect": Rect2(330, 285, 140, 60)}
	var at := UnderFloorView.clear_label_spot(p, 150.0, 13, true, [rider], 1.0)
	check(at.is_finite() and at != p, "a tag over the rider moves off its spot")
	check(not UnderFloorView.label_hits_vehicle(Rect2(at.x - 77.0, at.y - 13.0, 154.0, 18.0), [rider], 1.0), "the moved tag is clear of the rider")
	check_eq(UnderFloorView.clear_label_spot(p, 150.0, 13, true, [{"rect": Rect2(330, 285, 18, 28)}], 1.0), p, "a crew figure leaves the tag where it is")
	check_eq(UnderFloorView.clear_label_spot(p, 150.0, 13, true, [{"rect": Rect2(0, 0, 900, 900)}], 1.0), Vector2.INF, "nowhere clear: the tag is left out")


func test_b302_the_transit_tag_stays_under_a_moved_lift_tag() -> void:
	var p := Vector2(400, 316)
	check_eq(UnderFloorView.tag_below(p, Vector2(400, 332)), Vector2(400, 347), "under a lift tag that moved down")
	check_eq(UnderFloorView.tag_below(p, Vector2(400, 284)), p, "a lift tag that moved up leaves it")
	check_eq(UnderFloorView.tag_below(p, Vector2.INF), p, "a lift tag left out leaves it")
