extends "res://tests/air13_base.gd"
## G13 slice 5 AIR-01 (tube, portal, guns, collar, pad, pad lift, what each loss stops) and the match side of AIR-02 (book, events, orders, saves).
## The timetable rules themselves: test_air_plan13.gd. AIR13_COST in the log: tick cost with every air floor in one bunker.

const SaveSystem = preload("res://sim/save_system.gd")
var evs: Array = []


func _go(w: SimWorld, n: int, done := Callable()) -> void:
	evs = _run(w, n, done)


func _seen(type: String) -> int:
	return _count(evs, type)


## One bunker with `floors` floors and a finished tube down to the last, portal and pad.
func _ready(w: SimWorld, floors := 8, pad := true) -> Dictionary:
	var e: Dictionary = _bunkers(w, 1)[0]
	_dig(w, e, floors)
	check(AirTube13.build_now(w, e, floors - 1, pad), "portal%s placed" % (" and pad" if pad else ""))
	return e


func _launch(w: SimWorld, e: Dictionary, floor: int, who := 1) -> Dictionary:
	return AirTube13.book(w, int(e.owner), int(e.id), "launch", Plan.launch(floor), {"who": who, "floor": floor})


func _why(w: SimWorld, cmd: Dictionary) -> String:
	return w.preview_command(cmd)


## The bunker's own power room and the side's surface power, both.
func _power(w: SimWorld, e: Dictionary, on: bool) -> void:
	e.understrike_floors[1].room.enabled = on
	for id in w.entities:
		var b: Dictionary = w.entities[id]
		if b.kind == "building" and int(b.owner) == 0 and int(Content.building(String(b.def)).get("power", 0)) > 0:
			b.built = on


func test_nothing_without_the_rule() -> void:
	var w := _world()
	var e: Dictionary = _bunkers(w, 1)[0]
	check(not w.sys_state.has(AirTube13.KEY), "no state without the rule")
	check_eq(_why(w, _air(e, "air_tube", {"floor_id": _floor_id(e, 0)})), AirTube13.NOT_ON, "and no orders")
	check_eq(AirTube13.book(w, 0, int(e.id), "launch", Plan.launch(0)).error, AirTube13.NOT_ON, "and no bookings")
	check_eq(AirTube13.page(w, int(e.id), 0), {}, "and no card")
	var c := SimWorld.default_config()
	c.airwing13 = true
	check_eq(SimWorld.validate_config(c), "airwing13 needs network13.", "the rule needs the network")
	c.airwing13 = 1
	check(SimWorld.validate_config(c) != "", "and must be true or false")


func test_built_in_order_and_paid() -> void:
	var w := _air_world()
	var e: Dictionary = _bunkers(w, 1)[0]
	_dig(w, e, 5)
	var order := _air(e, "air_tube", {"floor_id": _floor_id(e, 3)})
	w.factions[0].stage = 9
	check_eq(_why(w, order), "Reach Stage 10 first.", "stage")
	w.factions[0].stage = 10
	check_eq(_why(w, _air(e, "air_pad")), "Build the launch tube and its portal first: the pad stands beside it.", "pad last")
	check_eq(_why(w, _air(e, "air_floor", {"floor_id": _floor_id(e, 3), "floor_type": "air_wyvern"})), "Bring the launch tube down to B4 first.", "a hangar needs the tube")
	check_eq(_why(w, _air(e, "air_portal", {"mode": "shut"})), AirTube13.NO_TUBE, "no portal to shut")
	check_eq(_why(w, _air(e, "air_tube", {"floor_id": 999999})), "Choose the deepest floor the launch tube shall reach.", "unknown floor")
	check_eq(_why(w, _air(e, "air_tube", {"floor_id": "x"})), AirTube13.NOT_VALID, "nonsense")
	check(_why(w, _air(e, "air_tube", {"floor_id": _floor_id(e, 3), "cell": Vector2i(0, 0)})).begins_with("Clear 13 x 13 tiles"), "a place far off")
	check(_why(w, order.merged({"issuer": 1}, true)) != "", "not the enemy's to order")
	var cost := AirTube13.tube_cost(w, int(e.id), _floor_id(e, 3))
	check_eq(cost, {"credits": 1600 + 4 * 120, "ore": 500 + 4 * 60, "timber": 400 + 4 * 30}, "portal and four sections")
	for part in ["portal", "section", "pad"]:
		check_eq(int(C5.part(part).cost.timber) * 4, int(C5.part(part).cost.credits), "%s: timber is a quarter of the credits" % part)
	var had := int(w.factions[0].credits)
	_ok(w, order, "tube ordered")
	check(had - int(w.factions[0].credits) >= int(cost.credits), "paid")
	check_eq(_why(w, order), "Crews are already building here.", "one job at a time")
	var tube := _tube(w, e)
	var site := int(tube.job.site)
	_go(w, 4 * 160 + 5, func(): return int(tube.bottom) == 3)
	check_eq([int(tube.bottom), _seen("AirTubeStep"), w.entities[site].built], [3, 4, false], "sections first, one by one")
	var portal: Dictionary = w.entities[site]
	var hp := float(portal.hp)
	_go(w, 600)
	check(float(portal.hp) > hp and float(portal.progress) > 0.4, "then the portal grows")
	_power(w, e, false)
	_go(w, 3)
	var left := int(tube.job.ticks)
	_go(w, 3)
	check_eq([Understrike.bunker_has_power(w, e), String(tube.job.pause), int(tube.job.ticks)], [false, "Paused: no bunker power.", left], "no power, no work")
	_power(w, e, true)
	_go(w, 700, func(): return int(tube.portal) >= 0)
	check_eq([int(tube.portal), portal.built, _seen("AirTubeBuilt")], [site, true, 1], "portal ready")
	_ok(w, _air(e, "air_pad"), "pad ordered")
	_go(w, 700, func(): return int(tube.pad) >= 0)
	check(int(tube.pad) >= 0, "pad ready")
	check_eq(_why(w, _air(e, "air_pad")), "This bunker already has an aircraft pad.", "one pad")
	check_eq(_why(w, order), "The launch tube already reaches B4.", "nothing to add")
	check_eq(AirTube13.tube_cost(w, int(e.id), _floor_id(e, 4)), {"credits": 120, "ore": 60, "timber": 30}, "a deeper section alone")
	_ok(w, _air(e, "air_tube", {"floor_id": _floor_id(e, 4)}), "extended")
	had = int(w.factions[0].credits)
	_ok(w, _air(e, "air_cancel"), "and called off")
	check(int(w.factions[0].credits) >= had + 60 and int(w.factions[0].credits) < had + 110, "half paid back")
	check_eq(_why(w, _air(e, "air_cancel")), "Nothing is being built on the launch tube.", "once")
	_books_ok()


## What is called off, or stops because the bunker is taken, never stood: no wreck of it. One that stood leaves its ruin.
func test_a_site_given_up_leaves_no_ruin() -> void:
	var w := _air_world()
	var e: Dictionary = _bunkers(w, 1)[0]
	_dig(w, e, 3)
	var ruins := func(): return w.entities.values().filter(func(x): return x.kind == "wreck" and x.def in [C5.PORTAL, C5.PAD]).size()
	for how in ["cancelled", "abandoned"]:
		_ok(w, _air(e, "air_tube", {"floor_id": _floor_id(e, 2)}), "tube ordered")
		var site := int(_tube(w, e).job.site)
		_go(w, 5)
		check(w.entities.has(site), "the site is there")
		if how == "cancelled":
			_ok(w, _air(e, "air_cancel"), "called off")
		else:
			e.owner = 1
			_go(w, 1)
		check_eq([w.entities.has(site), ruins.call()], [false, 0], "%s: gone, and no ruin" % how)
		e.owner = 0
		_go(w, 1)
	check(AirTube13.build_now(w, e, 2, true), "portal and pad")
	w.destroy(int(_tube(w, e).portal), "test", 1)
	check_eq(ruins.call(), 1, "a portal that stood leaves one")


func test_the_seven_floors_stand_in_the_owners_order() -> void:
	var w := _air_world()
	var e := _ready(w, 10)
	for i in 7:
		var floor_id := _floor_id(e, 3 + i)
		var type: String = C5.ORDER[i]
		if i > 0:
			check(_why(w, _air(e, "air_floor", {"floor_id": floor_id, "floor_type": C5.ORDER[i - 1]})) != "", "%s not twice" % C5.ORDER[i - 1])
		if i == 4:
			var wrong := _why(w, _air(e, "air_floor", {"floor_id": floor_id, "floor_type": "air_seraph"}))
			check(wrong != "", "a second Seraph below: %s" % wrong)
		if not _ok(w, _air(e, "air_floor", {"floor_id": floor_id, "floor_type": type}), type):
			continue
		var floor: Dictionary = e.understrike_floors[3 + i]
		check_eq(int(floor.room.remaining_ticks) >= int(C5.FLOORS[type].ticks) - 2, true, "%s takes its time" % type)
		floor.room.remaining_ticks = 5
		_go(w, 30)
		check_eq([String(floor.room.get("full13", "")), _seen("AirFloorBuilt")], [type, 1], "%s opened" % type)
	var w2 := _air_world()
	var f := _ready(w2, 6)
	AirTube13.build_floor_now(w2, f, f.understrike_floors[4], "air_gryphon")
	check_eq(_why(w2, _air(f, "air_floor", {"floor_id": _floor_id(f, 3), "floor_type": "air_wyvern"})), "The Wyvern floor goes below the Gryphon floor.", "order from below")
	check_eq(_why(w2, _air(f, "air_floor", {"floor_id": _floor_id(f, 5), "floor_type": "air_basilisk"})), "The Basilisk floor goes above the Gryphon floor.", "order from above")
	check(_why(w2, _air(f, "air_floor", {"floor_id": _floor_id(f, 0), "floor_type": "air_basilisk"})).contains("already has a room"), "a whole floor")
	_books_ok()


func test_nothing_is_dug_into_the_tube() -> void:
	var w := _air_world()
	var e := _ready(w, 5)
	var hit := {"cells": [Vector2i(-10, 5)], "lower": {}}
	var miss := {"cells": [Vector2i(-10, -5)], "lower": {"cells": [Vector2i(-10, 5)]}}
	check_eq(AirTube13.plan_error(w, e, e.understrike_floors[2], hit), "The launch tube runs here.", "a wing")
	check_eq(AirTube13.plan_error(w, e, e.understrike_floors[2], miss), "The launch tube runs here.", "a stairway's lower half")
	miss.lower = {}
	check_eq(AirTube13.plan_error(w, e, e.understrike_floors[2], miss), "", "beside it")
	check_eq(w.sys_state.network13.bunkers[int(e.id)].shafts.filter(func(s): return s.name == FT.SHAFTS.central_tube.name).size(), 1, "the tube is in the bunker's shaft list once")


func test_launches_and_returns_in_a_match() -> void:
	var w := _air_world()
	var e := _ready(w)
	var id := int(e.id)
	check_eq(AirTube13.tube_error(w, id, 7), "", "B8 can launch")
	check_eq(_launch(w, e, 9).get("id", -1) >= 0, true, "a booking")
	AirTube13.cancel(w, id, int(_tube(w, e).lanes.central.rows.keys()[0]))
	var strike := _launch(w, e, 7, 11)
	var transport := _launch(w, e, 5, 12)
	var drones := AirTube13.book(w, 0, id, "eject", Plan.eject(1, 6), {"who": 13, "floor": 1})
	strike = AirTube13.booking(w, id, strike.id)
	transport = AirTube13.booking(w, id, transport.id)
	check(drones.start < strike.start and transport.start < strike.start, "the shallow floors go first whoever asked first")
	var back := AirTube13.book(w, 0, id, "return", Plan.descend(5), {"who": 14, "floor": 5, "gap": true})
	check_eq([back.id, back.error], [-1, "A launch is booked first."], "a return without a gap is sent to the pad")
	var order: Array = []
	var depth := 99.0
	for i in 500:
		_go(w, 1)
		for ev in evs:
			if ev.type == "AirBookingEnded":
				order.append(int(ev.who))
			if ev.type == "AirBookingBegan" and int(ev.who) == 11:
				check_eq([int(ev.floor), String(ev.kind), ev.owners], [7, "launch", [0]], "the event says who")
		var row := AirTube13.booking(w, id, strike.id)
		if row.get("state", "") == "run":
			check(row.depth <= depth + 0.0001, "the strike fighter only climbs")
			depth = row.depth
	check_eq(order, [13, 12, 11], "all three left, in this order")
	check(depth < 0.0, "out of the portal (%.2f)" % depth)
	check_eq(int(_tube(w, e).lanes.central.iris.pos), 0, "and the portal is shut again")
	# the pad and its lift
	check(AirTube13.pad_take(w, id, 21), "an aircraft stands on the pad")
	check_eq(AirTube13.pad_take(w, id, 22), false, "one only")
	var down := AirTube13.book(w, 0, id, "pad", Plan.pad_move(5), {"who": 22, "floor": 5})
	check_eq([down.start, down.error], [-1, "Another aircraft stands on the pad."], "the next waits above")
	var own := AirTube13.book(w, 0, id, "pad", Plan.pad_move(5), {"who": 21, "floor": 5})
	check(own.start >= 0, "the one that stands there may ride")
	AirTube13.pad_free(w, id, 21)
	_go(w, 1500, func(): return AirTube13.booking(w, id, down.id).is_empty() and AirTube13.booking(w, id, own.id).is_empty())
	check_eq(_seen("AirBookingEnded"), 2, "both rode down")
	for kind in ["climb", ""]:
		check_eq(AirTube13.book(w, 0, id, kind, Plan.launch(2)).error, AirTube13.NOT_VALID, "unknown kind")
	check_eq(AirTube13.book(w, 1, id, "launch", Plan.launch(2)).error, "Not your bunker.", "not the enemy's")
	check(AirTube13.add_lane(w, id, "ramp", "interceptor ramp") and not AirTube13.add_lane(w, id, "ramp", "interceptor ramp"), "a floor's own tube, once")
	var ramp := AirTube13.book(w, 0, id, "launch", [[-1, 40, 60, 1]], {"who": 31, "floor": 3, "lane": "ramp"})
	_go(w, 120)
	check_eq([ramp.start >= 0, _seen("AirBookingEnded"), _seen("AirPortalOpened")], [true, 1, 1], "it works beside the central tube")
	_books_ok()


func test_what_each_loss_stops() -> void:
	var w := _air_world()
	var e := _ready(w)
	var id := int(e.id)
	var tube := _tube(w, e)
	check(AirTube13.damage_part(w, id, 4, 9999), "the section at B5 breaks")
	_go(w, 2)
	check_eq(AirTube13.tube_error(w, id, 3), "", "B4 above it launches")
	for floor in [4, 7]:
		check(AirTube13.tube_error(w, id, floor).contains("damaged at B5"), "B%d does not" % (floor + 1))
	var deep := _launch(w, e, 7)
	var high := _launch(w, e, 3)
	check_eq([deep.start, high.start >= 0], [-1, true], "the deep one waits, the high one goes")
	_go(w, 1500, func(): return AirTube13.booking(w, id, deep.id).is_empty())
	check_eq([_seen("AirSectionRepaired"), _seen("AirBookingEnded")], [1, 2], "crews repair it and the deep one follows")
	# the portal jams
	var portal: Dictionary = w.entities[int(tube.portal)]
	portal.hp = float(portal.max_hp) * 0.25
	var waits := _launch(w, e, 2)
	_go(w, 1)
	check_eq([_seen("AirPortalJammed"), _seen("AirCollarLost"), _seen("AirGunLost")], [1, 1, 1], "jammed, the collar and guns gone")
	check(int(tube.sects[0]) < int(C5.part("section").hp), "the blast went on into the tube")
	check_eq(AirTube13.booking(w, id, waits.id).start, -1, "nothing gets a time")
	check(AirTube13.stops(w, tube).size() >= 2, "the card says so: %s" % [AirTube13.stops(w, tube)])
	_go(w, 6000, func(): return AirTube13.booking(w, id, waits.id).is_empty())
	check_eq([_seen("AirPortalFreed"), _seen("AirBookingEnded")], [1, 1], "crews free it, and it launches")
	# the portal is destroyed with one in the tube and one still on its floor
	var flying := _launch(w, e, 7, 41)
	var waiting := _launch(w, e, 7, 42)
	_go(w, 400, func(): return AirTube13.booking(w, id, flying.id).get("moving", false))
	w.destroy(int(tube.portal), "test", 1)
	_go(w, 1)
	var lost: Array = evs.filter(func(ev): return ev.type == "AirBookingLost")
	check_eq([_seen("AirPortalLost"), lost.map(func(ev): return [int(ev.who), ev.flying])], [1, [[41, true]]], "what flew is lost, the other stays")
	_go(w, 200)
	check_eq([AirTube13.booking(w, id, waiting.id).start, AirTube13.tube_error(w, id, 2)], [-1, "The launch portal is not built."], "it waits")
	_ok(w, _air(e, "air_tube", {"floor_id": _floor_id(e, 7)}), "a new portal")
	_go(w, 2500, func(): return AirTube13.booking(w, id, waiting.id).is_empty())
	check_eq([_seen("AirTubeBuilt"), _seen("AirBookingEnded")], [1, 1], "and leaves through it")
	# pad and lift
	check(AirTube13.damage_part(w, id, "lift", 9999), "the pad lift breaks")
	check_eq([AirTube13.pad_error(w, id), AirTube13.lift_error(w, id) != ""], ["", true], "landing goes on, the way down does not")
	var ride := AirTube13.book(w, 0, id, "pad", Plan.pad_move(2), {"who": 5, "floor": 2})
	_go(w, 2500, func(): return AirTube13.booking(w, id, ride.id).is_empty())
	check_eq([_seen("AirLiftRepaired"), _seen("AirBookingEnded")], [1, 1], "repaired, it rides")
	w.destroy(int(tube.pad), "test", 1)
	_go(w, 1)
	check_eq([_seen("AirPadLost"), AirTube13.pad_error(w, id)], [1, "Build the aircraft pad first."], "the pad is gone")
	# a floor switched off shuts its own gate only
	AirTube13.build_floor_now(w, e, e.understrike_floors[5], "air_gryphon")
	e.understrike_floors[5].room.off13 = true
	_go(w, 1)
	check_eq([AirTube13.tube_error(w, id, 5), AirTube13.tube_error(w, id, 6)], ["The B6 floor is switched off.", ""], "its own gate only")
	var raided := {"understrike_floors": [{"raid": {"owner": 1}}]}
	check_eq(AirTube13.gate_error(raided, 0), "Raiders are on B1: its launch gate is shut.", "raiders too")
	# the bunker goes, and all with it
	var last := _launch(w, e, 7, 43)
	check(last.id >= 0, "booked")
	var portal_id := int(tube.portal)
	w.destroy(id, "test", 1)
	check([AirTube13.tube_of(w, id).is_empty(), w.entities.has(portal_id)] == [true, false], "nothing is left of it")
	_go(w, 5)
	_books_ok()


func test_a_shut_portal_is_undiscovered() -> void:
	var w := _air_world()
	var e := _ready(w)
	var tube := _tube(w, e)
	var portal: Dictionary = w.entities[int(tube.portal)]
	var scout := w.spawn_unit("rifleman", 1, portal.pos + Vector2(0, 11.5))
	w.entities[scout].order = {}
	_go(w, 45)
	check(SimWorld.Fog._entity_visible0(w, 1, portal), "the scout looks right at it")
	check_eq([SimWorld.Fog.entity_visible(w, 1, portal), AirTube13.found_by(w, 1, int(e.id)), AirTube13.targets(w, 1, 0).size()], [false, false, 1], "and sees nothing: only the pad is a target")
	check_eq(SimWorld.Fog.entity_visible(w, 0, portal), true, "its owner sees it")
	check_eq([int(tube.guns.up), float(portal.hp)], [0, float(portal.max_hp)], "its guns stay down, they would give it away; and nobody shoots at it")
	_ok(w, _air(e, "air_portal", {"mode": "open"}), "opened")
	_go(w, 80, func(): return AirTube13.found_by(w, 1, int(e.id)))
	check_eq([SimWorld.Fog.entity_visible(w, 1, portal), AirTube13.found_by(w, 1, int(e.id))], [true, true], "open, it is found")
	_go(w, 400, func(): return not w.entities.has(scout))
	check(_seen("AirGunsFired") > 0 and not w.entities.has(scout), "and its guns fire")
	_ok(w, _air(e, "air_portal", {"mode": "auto"}), "shut again")
	_go(w, 200)
	w.spawn_unit("rifleman", 1, portal.pos + Vector2(0, 12.5))
	_go(w, 12)
	check_eq([int(tube.lanes.central.iris.pos), SimWorld.Fog.entity_visible(w, 1, portal)], [0, true], "shut, it stays found")
	var w2 := _air_world()
	var f := _ready(w2)
	var p2: Dictionary = w2.entities[int(_tube(w2, f).portal)]
	w2.spawn_unit("rifleman", 1, p2.pos + Vector2(0, 8.5))
	_go(w2, 25)
	check(AirTube13.found_by(w2, 1, int(f.id)), "troops right beside it find it")


## Slice 8's buildings are not all square: nothing of the launch works stands on their long end.
func test_not_on_a_long_building() -> void:
	const Foot13 = preload("res://sim/systems/foot13.gd")
	var w := _air_world({"strike13": true})
	var e: Dictionary = _bunkers(w, 1)[0]
	_dig(w, e, 4)
	var n := int(Content.building(C5.PORTAL).size)
	var own := Rect2i(Vector2i(e.cell) + Vector2i(-6, 8), Foot13.of_def(Content.building("a_ugv_works")))
	check(own.size.x != own.size.y, "a UGV Works is not square")
	var open := func() -> Array:
		var out: Array = []
		for y in range(own.position.y - n + 1, own.end.y):
			for x in range(own.position.x - n + 1, own.end.x):
				if w.preview_command(_air(e, "air_tube", {"floor_id": _floor_id(e, 3), "cell": Vector2i(x, y)})) == "":
					out.append(Vector2i(x, y))
		return out
	check(not open.call().is_empty(), "open ground before")
	w.spawn_building("a_ugv_works", 0, own.position, true)
	check_eq(open.call(), [], "no place on it afterwards")


func test_guns_and_point_defence() -> void:
	var w := _air_world()
	var e := _ready(w)
	var tube := _tube(w, e)
	var portal: Dictionary = w.entities[int(tube.portal)]
	check_eq(AirTube13.guards(w, portal), false, "shut: no point defence")
	AirTube13.mark_found(w, 1, int(e.id))
	_ok(w, _air(e, "air_guns", {"mode": "hold"}), "hold fire")
	var foe := w.spawn_unit("rifleman", 1, portal.pos + Vector2(0, 10))
	_go(w, 60)
	check_eq([_seen("AirGunsFired"), int(tube.guns.up)], [0, 0], "held")
	check_eq(_why(w, _air(e, "air_guns", {"mode": "hold"})), "This order already stands.", "once")
	_ok(w, _air(e, "air_guns", {"mode": "auto"}), "free")
	_go(w, 400, func(): return not w.entities.has(foe))
	check(_seen("AirGunsFired") > 0 and not w.entities.has(foe), "the rifleman is shot")
	_ok(w, _air(e, "air_portal", {"mode": "open"}), "open")
	_go(w, 70)
	check_eq(AirTube13.guards(w, portal), true, "open: the point defence works")


func test_shut_by_order_and_captured() -> void:
	var w := _air_world()
	var e := _ready(w)
	var id := int(e.id)
	var tube := _tube(w, e)
	_ok(w, _air({"id": int(tube.portal), "owner": 0}, "air_portal", {"mode": "shut"}), "the order may name the portal itself")
	var row := _launch(w, e, 3)
	check_eq([row.start, row.error], [-1, "The portal is held shut."], "held shut")
	_ok(w, _air(e, "air_portal", {"mode": "auto"}), "auto")
	_go(w, 60 + 80 + 60, func(): return AirTube13.booking(w, id, row.id).get("state", "") == "run")
	e.owner = 1
	_go(w, 1)
	check_eq([_seen("AirBookingLost"), AirTube13.page(w, id, 1).get("stops", []).size() >= 0], [1, true], "taken: what flew is lost")
	check(_why(w, _air(e, "air_portal", {"mode": "shut"})) != "", "it does not work for the new holder")
	check_eq(AirTube13.book(w, 1, id, "launch", Plan.launch(2)).error, "Not your bunker.", "nor launch")
	e.owner = 0
	_go(w, 1)
	check(_launch(w, e, 2).start >= 0, "taken back, it works again")
	for order in ["air_tube", "air_pad", "air_floor", "air_cancel", "air_portal", "air_guns", "air_repair"]:
		var had: String = w.factions[0].faction_def
		w.factions[0].faction_def = "human_b"
		check(_why(w, _air(e, order, {"floor_id": _floor_id(e, 0), "mode": "shut", "part": "tube", "floor_type": "air_wyvern"})) != "", "%s: Human A only" % order)
		w.factions[0].faction_def = had


func test_saved_in_the_middle_of_a_launch() -> void:
	var w := _air_world()
	var e := _ready(w)
	var id := int(e.id)
	for floor in [7, 5, 2]:
		_launch(w, e, floor, floor)
	AirTube13.book(w, 0, id, "return", Plan.descend(4), {"who": 9, "floor": 4})
	AirTube13.book(w, 0, id, "pad", Plan.pad_move(3), {"who": 8, "floor": 3})
	AirTube13.damage_part(w, id, 6, 9999)
	for at in [1, 65, 110, 300]:
		_go(w, at)
		var path := "user://air13-%d.sav" % at
		check_eq(SaveSystem.save(w, path), "", "save")
		var loaded: SimWorld = SaveSystem.load(path)
		DirAccess.remove_absolute(path)
		if not check(loaded != null, "loads"):
			return
		check_eq(loaded.state_hash(), w.state_hash(), "%d: equal hash after load" % w.tick)
		var twin := SimWorld.from_dict(w.to_dict().duplicate(true))
		loaded.run_ticks(400)
		twin.run_ticks(400)
		check_eq(loaded.state_hash(), twin.state_hash(), "%d: equal hash 400 ticks on" % w.tick)
		check_eq(Network13.count_check(loaded), [], "sound")
	_go(w, 1)
	var a := _air_world()
	var b := _air_world()
	for x in [a, b]:
		var f := _ready(x)
		_launch(x, f, 6)
		x.run_ticks(200)
	check_eq(a.state_hash(), b.state_hash(), "two equal matches stay equal")
	_books_ok()


func test_cost_with_all_floors_stacked() -> void:
	var w := _air_world()
	var e := _ready(w, 15)
	for i in 7:
		AirTube13.build_floor_now(w, e, e.understrike_floors[3 + i], C5.ORDER[i])
	for name in ["ramp", "cradle", "cells"]:
		AirTube13.add_lane(w, int(e.id), name, name)
	var total := 0
	var worst := 0
	var most := 0
	var n := 4000
	for t in n:
		var t0 := 0
		if t % 90 == 0:
			t0 = Time.get_ticks_usec()
			for floor in [6, 7, 8]:
				_launch(w, e, floor, t)
			AirTube13.book(w, 0, int(e.id), "eject", Plan.eject(8, 6), {"floor": 8})
			for name in ["ramp", "cradle", "cells"]:
				AirTube13.book(w, 0, int(e.id), "launch", Plan.launch(4), {"floor": 4, "lane": name})
			t0 = Time.get_ticks_usec() - t0
			most = maxi(most, t0)
			if _tube(w, e).lanes.central.rows.size() > 24:
				for id in Plan.sorted_ids(_tube(w, e).lanes.central).slice(-4):
					AirTube13.cancel(w, int(e.id), id)
		w.tick += 1
		var t1 := Time.get_ticks_usec()
		AirTube13.tick(w)
		t1 = Time.get_ticks_usec() - t1
		total += t1
		worst = maxi(worst, t1)
	print("AIR13_COST tick average %.4f ms, worst %.3f ms; seven bookings at once, worst %.3f ms; %d ticks, 5 lanes, up to 28 bookings in the central one" % [total / 1000.0 / n, worst / 1000.0, most / 1000.0, n])
	check(total / 1000.0 / n < 0.5, "under half a millisecond on average")


## An owner sees his own pads and portals whole, and two tiles around them; a shut portal stays ground to the other side.
func test_the_owner_sees_his_own_sites_whole() -> void:
	for def in C5.buildings():
		var size := int(C5.buildings()[def].size)
		var w := _air_world()
		var cell := Vector2i(40, 40)
		var b: Dictionary = w.entities[w.spawn_building(def, 0, cell, true)]
		var before := {}
		w.run_ticks(20)
		var dark: Array = []
		for y in range(-2, size + 2):
			for x in range(-2, size + 2):
				if not SimWorld.Fog.is_visible(w, 0, Vector2(cell + Vector2i(x, y)) + Vector2(0.5, 0.5)):
					dark.append(Vector2i(x, y))
		check_eq(dark, [], "%s: its owner sees all of it and two tiles around" % def)
		check(not SimWorld.Fog.is_visible(w, 1, Vector2(cell) + Vector2(0.5, 0.5)), "%s: the other side sees nothing by it" % def)
		check(before.is_empty() and w.entities.has(int(b.id)), "it stands")
