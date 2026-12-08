extends "res://tests/test_base.gd"
## G12 close-out ed12y (docs/g12/close12/ed12x.md): the map editor gaps left by ed12x.
## 1) Test Play "Instant build" (match cfg instant_build) also covers the systems with their own build steps:
##    fortification lines, rail, minefields, the bridge layer, hangars, understrike digs and rooms, cn facility
##    upgrades. With the key absent they keep their own speed.
## 2) Free placement also works while Live runs.
## 3) The two Test Play boxes are remembered between editor sessions (user settings, section "editor").

const M = preload("res://presentation/editor/ed2_model.gd")
const S = preload("res://presentation/editor/ed2_scenario.gd")
const Panels = preload("res://presentation/editor/editor_panels.gd")
const Settings = preload("res://presentation/menu/settings.gd")
const EditorLive = preload("res://sim/editor_live.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Movement = preload("res://sim/systems/movement.gd")
const Mines = preload("res://sim/systems/mines.gd")
const Rail = preload("res://sim/systems/rail.gd")
const Mobility = preload("res://sim/systems/mobility.gd")
const Airfield = preload("res://sim/systems/airfield.gd")
const Understrike = preload("res://sim/systems/understrike11.gd")
const LastProtocol = preload("res://sim/systems/last_protocol.gd")
const CnFacility = preload("res://sim/systems/cn_facility.gd")
const WallWalk7 = preload("res://sim/systems/wallwalk7.gd")
const WallTurret7 = preload("res://sim/systems/wallturret7.gd")
const WT_DEF := "a_wt7_wall_turret"
const Works = preload("res://sim/systems/understrike_works11.gd")
const SCENE := "res://presentation/editor/editor_scene.gd"
const TMP_CFG := "user://test_ed12y_settings.cfg"


# ------------------------------------------------------------------ helpers
func _w(instant: bool) -> SimWorld:
	var w := make_world({"instant_build": true} if instant else {})
	w.ai_state = {}
	for fid in w.factions:
		(w.fog[fid].explored as PackedByteArray).fill(1)
	w.credit(0, {"credits": 50000, "salvage": 50000, "ore": 20000, "fuel": 5000, "ammo": 5000}, "test")
	return w


## A 30x30 grass square in the middle of the map, cleared of resources; returns its origin.
func _grass(w: SimWorld) -> Vector2i:
	var mw := int(w.map.w)
	var o := Vector2i(mw / 2 - 15, int(w.map.h) / 2 - 15)
	var r := Rect2i(o, Vector2i(30, 30))
	var t: PackedByteArray = w.map.terrain
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			t[y * mw + x] = Terrain.GRASS
	w.map.terrain = t
	for id in w.entities.keys():
		var e: Dictionary = w.entities[id]
		if e.kind != "unit" and e.kind != "building" and r.grow(2).has_point(w.cell_of(e.pos)):
			w.entities.erase(id)
	Movement.rebuild_nav(w)
	return o


func _c(o: Vector2i, x: int, y: int) -> Vector2:
	return Vector2(o) + Vector2(x, y) + Vector2(0.5, 0.5)


func _hq(w: SimWorld, fid: int) -> Dictionary:
	for b in w.buildings_of(fid):
		if bool(Content.building(String(b.def)).get("is_hq", false)):
			return b
	return {}


## Ticks until ev_type is emitted (0 if already in `first`, the order's own tick; max_ticks + 1 if never).
func _ticks_to(w: SimWorld, ev_type: String, max_ticks: int, first: Array = []) -> int:
	for ev in first:
		if String(ev.type) == ev_type:
			return 0
	for i in max_ticks:
		w.step()
		for ev in w.events:
			if String(ev.type) == ev_type:
				return i + 1
	return max_ticks + 1


# ------------------------------------------------------------------ 1) instant build in every build-step system
func test_instant_fortify_line() -> void:
	for instant in [true, false]:
		var w := _w(instant)
		var hc: Vector2i = _hq(w, 0).cell
		var o := Vector2i(-1, -1)
		for r in range(3, 15):
			for dy in [-r, r]:
				for x0 in range(hc.x - 12, hc.x + 12):
					var ok := o.x < 0
					for i in 5:
						if ok and Construction.placement_error(w, 0, "a_wall", Vector2i(x0 + i, hc.y + dy)) != "":
							ok = false
					if ok:
						o = Vector2i(x0, hc.y + dy)
		if not check(o.x >= 0, "a free row of 5 cells for a wall line"):
			return
		var eng := [w.spawn_unit("engineer", 0, Vector2(o) + Vector2(0.5, 2.5))]
		do_cmd(w, 0, {"type": "build_line", "def": "a_wall", "from": [o.x, o.y], "to": [o.x + 4, o.y], "unit_ids": eng})
		w.run_ticks(2)
		var built := 0
		var laid := 0
		for b in w.buildings_of(0, "a_wall"):
			laid += 1
			if bool(b.built):
				built += 1
		if instant:
			check_eq(laid, 5, "Instant build: 5 wall segments laid")
			check_eq(built, 5, "Instant build: every wall segment of the line stands at once")
		else:
			check(laid >= 1 and built < laid, "option off: the line is still being built (%d of %d)" % [built, laid])


func test_instant_rail() -> void:
	for instant in [true, false]:
		var w := _w(instant)
		var o := _grass(w)
		w.spawn_building("b_rail_yard", 0, o + Vector2i(2, 2), true)
		var eng := w.spawn_unit("engineer", 0, _c(o, 6, 6))
		var j0: int = (w.factions[0].journal as Array).size()
		var evs := do_cmd(w, 0, {"type": "build_rail", "unit_ids": [eng], "from": [o.x + 6, o.y + 4], "to": [o.x + 20, o.y + 4]})
		var n := _ticks_to(w, "RailBuilt", 4000, evs)
		if instant:
			check(n <= 3, "Instant build: the 15-tile rail is laid at once (%d ticks)" % n)
			var tiles := 0
			for x in range(6, 21):
				if Rail.on_rail(w, o + Vector2i(x, 4)):
					tiles += 1
			check_eq(tiles, 15, "Instant build: all 15 rail tiles are there")
			var per: Dictionary = Rail.tile_cost(w, 0)
			var spent := 0
			var jr: Array = w.factions[0].journal
			for i in range(j0, jr.size()):
				if String(jr[i].cause) == "build:rail":
					spent += int(jr[i].get("credits", 0)) + int(jr[i].get("salvage", 0))
			check_eq(spent, -15 * (int(per.get("credits", 0)) + int(per.get("salvage", 0))), "Instant build: all 15 tiles are still paid for")
		else:
			check(n > 40, "option off: rail takes its time (%d ticks)" % n)


func test_instant_minefield() -> void:
	for instant in [true, false]:
		var w := _w(instant)
		var o := _grass(w)
		var eng := w.spawn_unit("engineer", 0, _c(o, 3, 2))
		var evs := do_cmd(w, 0, {"type": "lay_minefield", "unit_ids": [eng], "rect": [o.x + 8, o.y + 8, o.x + 13, o.y + 12], "kind": "mixed"})
		var planned := -1
		for ev in evs:
			if String(ev.type) == "MinefieldPlanned":
				planned = int(ev.count)
		check(planned > 0, "minefield planned (%d mines)" % planned)
		var n := _ticks_to(w, "MinefieldDone", 3000, evs)
		var laid := 0
		for e in w.entities.values():
			if String(e.get("kind", "")) == "mine" or e.has("mine_kind"):
				laid += 1
		if instant:
			check(n <= 3, "Instant build: the minefield is laid at once (%d ticks)" % n)
			check_eq(laid, planned, "Instant build: every planned mine is in the ground")
		else:
			check(n > 40, "option off: the engineer walks the field (%d ticks)" % n)


func test_instant_bridge_layer() -> void:
	for instant in [true, false]:
		var w := _w(instant)
		var o := _grass(w)
		var mw := int(w.map.w)
		var t: PackedByteArray = w.map.terrain
		for y in int(w.map.h):
			for x in range(o.x + 12, o.x + 15):
				t[y * mw + x] = Terrain.WATER
		w.map.terrain = t
		Movement.rebuild_nav(w)
		var bl := w.spawn_unit("a_bridge_layer", 0, _c(o, 10, 15))
		var evs := do_cmd(w, 0, {"type": "deploy_bridge", "unit_id": bl, "cell": [o.x + 11, o.y + 15], "dir": "e"})
		var n := _ticks_to(w, "BridgeDeployed", 600, evs)
		if instant:
			check(n <= 2, "Instant build: the bridge is down at once (%d ticks)" % n)
		else:
			check(n > 20, "option off: the bridge takes its deploy time (%d ticks)" % n)


func test_instant_hangar() -> void:
	for instant in [true, false]:
		var w := _w(instant)
		var hc: Vector2i = _hq(w, 0).cell
		var fb := -1
		for r in range(8, 40):
			for dy in range(-r, r + 1):
				for dx in range(-r, r + 1):
					if fb < 0 and maxi(absi(dx), absi(dy)) == r and Airfield.site_ok(w, "a_airfield", hc + Vector2i(dx, dy), 0) == "":
						fb = w.spawn_building("a_airfield", 0, hc + Vector2i(dx, dy), true)
		if not check(fb >= 0, "an airfield"):
			return
		w.step()
		check(w.submit({"type": "build_hangar", "issuer": 0, "building_id": fb, "class": "light"}).ok, "hangar order accepted")
		w.step()
		var hs: Array = Airfield.field(w, fb).hangars
		if not check(not hs.is_empty(), "hangar started"):
			continue
		var hid := int(hs[hs.size() - 1].bid)
		var n := 0
		while not bool(w.entities[hid].built) and n < 2000:
			w.step()
			n += 1
		if instant:
			check(n <= 2, "Instant build: the hangar is ready at once (%d more ticks)" % n)
		else:
			check(n > 40, "option off: the hangar takes its build time (%d ticks)" % n)


func test_instant_understrike() -> void:
	var w := _w(true)
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	var origin := Vector2i(-1, -1)
	for cell in Construction.ring_cells(hq.cell, int(hq.size), 4):
		if Construction.placement_error(w, 0, Understrike.ENTRANCE, cell).is_empty() and Understrike.rock_at(w, cell, 2) != "fault":
			origin = cell
			break
	if not check(origin.x >= 0, "a bunker site near the HQ"):
		return
	var eng := []
	for u in w.units_of(0):
		if bool(Content.unit(u.def).get("can_build", false)):
			eng.append(u.id)
	w.factions[0].stage = 8
	do_cmd(w, 0, {"type": "build", "def": Understrike.ENTRANCE, "origin": origin, "unit_ids": eng})
	var bunkers := w.buildings_of(0, Understrike.ENTRANCE)
	if not check_eq(bunkers.size(), 1, "the entrance is placed"):
		return
	var bunker: Dictionary = bunkers[0]
	check(bool(bunker.built), "Instant build: the understrike entrance is complete at once")
	do_cmd(w, 0, {"type": "understrike_expand_floor", "building_id": bunker.id})
	w.run_ticks(3)
	check_eq(bunker.understrike_floors.size(), 2, "Instant build: the new floor is dug at once")
	if bunker.understrike_floors.size() < 2:
		return
	var floor: Dictionary = bunker.understrike_floors[1]
	do_cmd(w, 0, {"type": "understrike_build_room", "building_id": bunker.id, "floor_id": floor.id, "room": "workshop"})
	check_eq(int(floor.get("room", {}).get("remaining_ticks", -1)), 0, "Instant build: the room is ready at once")
	# option off: the same dig takes its time
	var w2 := _w(false)
	var b2 := w2.spawn_building(Understrike.ENTRANCE, 0, origin, true)
	w2.factions[0].stage = 8
	w2.step()
	do_cmd(w2, 0, {"type": "understrike_expand_floor", "building_id": b2})
	w2.run_ticks(3)
	check_eq(w2.entities[b2].understrike_floors.size(), 1, "option off: the floor is still being dug")


func test_instant_cn_facility_upgrade() -> void:
	if not preload("res://sim/map_gen.gd").has_map("last_protocol"):
		check(true, "last_protocol map not registered: skipped")
		return
	for instant in [true, false]:
		var c := LastProtocol.make_config(77, "last_protocol")
		if instant:
			c.instant_build = true
		var w := SimWorld.new_match(c)
		if not check(w != null, "the LP match"):
			return
		w.ai_state = {}
		w.run_ticks(25)
		var fid := int(w.sys_state.lp.fid)
		var fl: Array = CnFacility.facilities(w, fid)
		if not check(not fl.is_empty(), "the LP facility"):
			return
		var F: Dictionary = CnFacility.fac(w, int(fl[0]))
		w.credit(fid, {"credits": 50000, "salvage": 50000, "ore": 20000}, "test")
		CnFacility.apply_command(w, {"type": "fac_upgrade", "issuer": fid, "building_id": int(fl[0]), "kind": "bays"})
		if instant:
			check(not F.has("g71upq") and CnFacility.up_tier(F, "bays") == 1, "Instant build: the facility upgrade is done at once")
		else:
			check(F.has("g71upq") and CnFacility.up_tier(F, "bays") == 0, "option off: the upgrade builds first")


## What side fid paid since journal entry j0 under `cause`, as positive amounts per resource.
func _paid(w: SimWorld, fid: int, cause: String, j0: int) -> Dictionary:
	var out := {}
	var jr: Array = w.factions[fid].journal
	for i in range(j0, jr.size()):
		if String(jr[i].get("cause", "")) != cause:
			continue
		for k in ["credits", "salvage", "ore", "fuel", "ammo"]:
			if jr[i].has(k):
				out[k] = int(out.get(k, 0)) - int(jr[i][k])
	return out


func _check_paid(w: SimWorld, cause: String, j0: int, cost: Dictionary, what: String) -> void:
	var paid := _paid(w, 0, cause, j0)
	for k in cost:
		check_eq(int(paid.get(k, 0)), int(cost[k]), "%s: %s paid in full" % [what, k])


## A built Human A airfield near side 0's HQ (-1 when none fits).
func _airfield(w: SimWorld) -> int:
	var hc: Vector2i = _hq(w, 0).cell
	for r in range(8, 40):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) == r and Airfield.site_ok(w, "a_airfield", hc + Vector2i(dx, dy), 0) == "":
					return w.spawn_building("a_airfield", 0, hc + Vector2i(dx, dy), true)
	return -1


## Ticks until `pred` holds (0 if it already does; max_ticks + 1 if never).
func _ticks_until(w: SimWorld, pred: Callable, max_ticks: int) -> int:
	if pred.call():
		return 0
	for i in max_ticks:
		w.step()
		if pred.call():
			return i + 1
	return max_ticks + 1


func test_instant_hangar_upgrade() -> void:
	var cost: Dictionary = (Airfield.R().get("upgrades", {}) as Dictionary).get("hangar_level", {}).get("cost", {})
	check(not cost.is_empty(), "the hangar level upgrade has a price")
	for instant in [true, false]:
		var tag := "Instant build" if instant else "option off"
		var w := _w(instant)
		var fb := _airfield(w)
		if not check(fb >= 0, "an airfield"):
			return
		w.step()
		do_cmd(w, 0, {"type": "build_hangar", "building_id": fb, "class": "light"})
		var hs: Array = Airfield.field(w, fb).hangars
		if not check(not hs.is_empty(), "hangar started"):
			continue
		var hid := int(hs[hs.size() - 1].bid)
		check(_ticks_until(w, func(): return bool(w.entities[hid].built), 2000) <= 2000, "%s: the hangar gets built" % tag)
		var j0: int = (w.factions[0].journal as Array).size()
		var evs := do_cmd(w, 0, {"type": "upgrade_hangar", "building_id": hid, "kind": "level"})
		var n := _ticks_to(w, "HangarUpgraded", 2000, evs)
		if instant:
			check(n <= 1, "Instant build: the hangar upgrade is done at once (%d ticks)" % n)
		else:
			check(n > 200 and n <= 2000, "option off: the hangar upgrade takes its time (%d ticks)" % n)
		check_eq(int(w.entities[hid].get("level", 0)), 1, "%s: the hangar is level 1 after the upgrade" % tag)
		_check_paid(w, "upgrade_hangar", j0, cost, "%s, hangar upgrade" % tag)


func test_instant_extra_airstrip() -> void:
	var cost: Dictionary = (Airfield.R().get("upgrades", {}) as Dictionary).get("extra_strip", {}).get("cost", {})
	check(not cost.is_empty(), "the extra airstrip has a price")
	for instant in [true, false]:
		var tag := "Instant build" if instant else "option off"
		var w := _w(instant)
		var fb := _airfield(w)
		if not check(fb >= 0, "an airfield"):
			return
		w.step()
		var strips0 := (Airfield.field(w, fb).strips as Array).size()
		var j0: int = (w.factions[0].journal as Array).size()
		var evs := do_cmd(w, 0, {"type": "upgrade_airfield", "building_id": fb, "kind": "extra_strip"})
		var n := _ticks_to(w, "AirfieldUpgraded", 3000, evs)
		if instant:
			check(n <= 1, "Instant build: the extra airstrip is laid at once (%d ticks)" % n)
		else:
			check(n > 300 and n <= 3000, "option off: the extra airstrip takes its time (%d ticks)" % n)
		check_eq(int(w.entities[fb].get("extra_strips", 0)), 1, "%s: the airfield has one extra strip" % tag)
		check_eq((Airfield.field(w, fb).strips as Array).size(), strips0 + 1, "%s: one more strip to fly from" % tag)
		_check_paid(w, "upgrade_airfield", j0, cost, "%s, extra airstrip" % tag)


## A finished bunker entrance near side 0's HQ with `floors` floors, dug with Instant build on; the option is then set
## to `instant` for the order under test (Construction.instant reads the cfg each time). Returns [w, bunker] or [].
func _bunker(instant: bool, floors: int) -> Array:
	var w := _w(true)
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	var origin := Vector2i(-1, -1)
	for cell in Construction.ring_cells(hq.cell, int(hq.size), 4):
		if Construction.placement_error(w, 0, Understrike.ENTRANCE, cell).is_empty() and Understrike.rock_at(w, cell, 2) != "fault":
			origin = cell
			break
	if not check(origin.x >= 0, "a bunker site near the HQ"):
		return []
	var eng := []
	for u in w.units_of(0):
		if bool(Content.unit(u.def).get("can_build", false)):
			eng.append(u.id)
	w.factions[0].stage = 9
	do_cmd(w, 0, {"type": "build", "def": Understrike.ENTRANCE, "origin": origin, "unit_ids": eng})
	var bunkers := w.buildings_of(0, Understrike.ENTRANCE)
	if not check_eq(bunkers.size(), 1, "the entrance is placed") or not check(bool(bunkers[0].built), "the entrance is finished"):
		return []
	var bunker: Dictionary = bunkers[0]
	while bunker.understrike_floors.size() < floors:
		var had: int = bunker.understrike_floors.size()
		do_cmd(w, 0, {"type": "understrike_expand_floor", "building_id": bunker.id})
		w.run_ticks(3)
		if not check(bunker.understrike_floors.size() > had, "floor %d dug" % (had + 1)):
			return []
	if not instant:
		w.cfg.erase("instant_build")
	w.step()
	return [w, bunker]


func test_instant_bore_exit() -> void:
	var cost := {"credits": 300, "ore": 100}
	for instant in [true, false]:
		var tag := "Instant build" if instant else "option off"
		var s := _bunker(instant, 1)
		if s.is_empty():
			return
		var w: SimWorld = s[0]
		var bunker: Dictionary = s[1]
		var floor: Dictionary = bunker.understrike_floors[0]
		var j0: int = (w.factions[0].journal as Array).size()
		var evs := do_cmd(w, 0, {"type": "understrike_bore_exit", "building_id": bunker.id, "floor_id": floor.id})
		check(floor.has("boring") or floor.has("surface_exit"), "%s: the breakthrough is under way" % tag)
		var n := _ticks_to(w, "UnderstrikeBreakthroughOpened", 1000, evs)
		if instant:
			check(n <= 1, "Instant build: the breakthrough opens at once (%d ticks)" % n)
		else:
			check(n > 100 and n <= 1000, "option off: the breakthrough takes its time (%d ticks)" % n)
		check(floor.has("surface_exit"), "%s: the floor has its surface exit" % tag)
		_check_paid(w, "understrike_bore_exit", j0, cost, "%s, breakthrough" % tag)


## The borer lock-out: with Instant build the exit opens on the next pass, so the borer waits only its cooldown.
func test_instant_borer_lockout() -> void:
	var bdef := Content.unit("a_mb_striker")
	if not check(bdef.has("understrike_bore_cooldown") and bdef.has("understrike_bore_ticks"), "the Striker borer has a bore time and a cooldown"):
		return
	var cool := int(bdef.understrike_bore_cooldown)
	var bore := int(bdef.understrike_bore_ticks)
	for instant in [true, false]:
		var tag := "Instant build" if instant else "option off"
		var s := _bunker(true, 1)
		if s.is_empty():
			return
		var w: SimWorld = s[0]
		var bunker: Dictionary = s[1]
		var floor: Dictionary = bunker.understrike_floors[0]
		do_cmd(w, 0, {"type": "understrike_build_room", "building_id": bunker.id, "floor_id": floor.id, "room": "workshop"})
		if not instant:
			w.cfg.erase("instant_build")
		var sid := w.spawn_unit("a_mb_striker", 0, bunker.pos)
		Understrike.park_borer(w, bunker, sid)
		if not check_eq((floor.get("vehicles", []) as Array).size(), 1, "%s: the Striker is parked on B1" % tag):
			continue
		var borer: Dictionary = floor.vehicles[0]
		do_cmd(w, 0, {"type": "understrike_bore_exit", "building_id": bunker.id, "floor_id": floor.id, "vehicle_id": sid})
		var t := w.tick   # the tick the order was carried out
		if instant:
			check_eq(int(borer.get("bore_ready_at", -1)), t + 1 + cool, "Instant build: the borer waits only its cooldown after the order")
		else:
			check_eq(int(borer.get("bore_ready_at", -1)), t + bore + cool, "option off: the borer waits its bore time plus its cooldown")


func test_instant_rear_stairway() -> void:
	for instant in [true, false]:
		var tag := "Instant build" if instant else "option off"
		var s := _bunker(instant, 2)
		if s.is_empty():
			return
		var w: SimWorld = s[0]
		var bunker: Dictionary = s[1]
		var floor: Dictionary = bunker.understrike_floors[0]
		var j0: int = (w.factions[0].journal as Array).size()
		var evs := do_cmd(w, 0, {"type": "understrike_build_stairway", "building_id": bunker.id, "floor_id": floor.id})
		if not check(floor.has("rear_stair"), "%s: the rear stairway is started" % tag):
			continue
		var n := _ticks_to(w, "UnderstrikeStairwayOpened", 1000, evs)
		if instant:
			check(n <= 1, "Instant build: the rear stairway opens at once (%d ticks)" % n)
		else:
			check(n > 60 and n <= 1000, "option off: the rear stairway takes its time (%d ticks)" % n)
		check_eq(int(floor.rear_stair.get("remaining_ticks", -1)), 0, "%s: the rear stairway is open" % tag)
		_check_paid(w, "understrike_stairway", j0, {"credits": 120, "ore": 30}, "%s, rear stairway" % tag)


func test_instant_dig_plan() -> void:
	for instant in [true, false]:
		var tag := "Instant build" if instant else "option off"
		var s := _bunker(instant, 1)
		if s.is_empty():
			return
		var w: SimWorld = s[0]
		var bunker: Dictionary = s[1]
		var floor: Dictionary = bunker.understrike_floors[0]
		# a 3-tile corridor west out of the hall, on a row with no fault in the rock (a fault stops crews for a decision)
		var cells := []
		for y in range(2, 13):
			var row := [Vector2i(-1, y), Vector2i(-2, y), Vector2i(-3, y)]
			if cells.is_empty() and row.all(func(c): return Works.cell_rock(w, bunker, floor, c) != "fault"):
				cells = row
		if not check(not cells.is_empty(), "a corridor row without faults"):
			return
		var cmd := {"type": "understrike_plan", "building_id": bunker.id, "floor_id": floor.id, "kind": "corridor",
			"cells": cells, "from_hall": true, "issuer": 0}
		var p := Works.plan(w, bunker, floor, cmd)
		check_eq(String(p.error), "", "%s: the corridor plan is valid" % tag)
		var j0: int = (w.factions[0].journal as Array).size()
		var evs := do_cmd(w, 0, cmd)
		var n := _ticks_to(w, "UnderstrikeWorkDone", 2000, evs)
		if instant:
			check(n <= 1, "Instant build: the corridor is dug at once (%d ticks)" % n)
		else:
			check(n > 20 and n <= 2000, "option off: the crews dig the corridor tile by tile (%d ticks)" % n)
		var works: Array = floor.get("works", [])
		check(works.size() == 1 and String(works[0].state) == "done" and int(works[0].done) == 3, "%s: all 3 tiles dug" % tag)
		check_eq(p.cost, Works._sum({}, Works.CELL_COST, 3), "%s: the plan costs 3 tiles" % tag)
		_check_paid(w, "understrike_works", j0, p.cost, "%s, corridor" % tag)


# ------------------------------------------------------------------ the facility's own wall-turret rebuild (moved from test_wallturret7.gd)
func _wt_ensure_g7() -> void:
	if Content.building("a_cn_facility").is_empty() or Content.building(WT_DEF).is_empty():
		Content._merge_fragment_dir("res://content/g7")


func _wt_run(w: SimWorld, n: int) -> void:
	if SimWorld.SYSTEM_ORDER.has(WallTurret7):
		w.run_ticks(n)
		return
	for i in n:
		w.step()
		WallTurret7.tick(w)


## Inert 2-side world, 60x60 GRASS arena, a complete side-0 facility (stage 10) with its start turrets cleared.
## Returns [w, F, compound origin] (the setup of tests/test_wallturret7.gd).
func _wt_setup() -> Array:
	var w := make_world()
	_wt_ensure_g7()
	w.ai_state = {}
	w.cfg["victory"] = "endless"   # the facility's guards would end the match by killing the other HQ
	var mw := int(w.map.w)
	var mh := int(w.map.h)
	var n := mini(60, mini(mw, mh) - 2)
	var o := Vector2i(mw / 2 - n / 2, mh / 2 - n / 2)
	var r := Rect2i(o, Vector2i(n, n))
	var t: PackedByteArray = w.map.terrain
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			t[y * mw + x] = Terrain.GRASS
	w.map.terrain = t
	for id in w.entities.keys():
		var e: Dictionary = w.entities[id]
		if r.has_point(w.cell_of(e.pos)) and e.kind != "building":
			w.entities.erase(id)
	w.cache.clear()
	Movement.rebuild_nav(w)
	for f in w.factions:
		w.factions[f].stage = 10
	var off: Array = CnFacility.conf().core_offset
	var fid := w.spawn_building("a_cn_facility", 0, o + Vector2i(2, 2) + Vector2i(int(off[0]), int(off[1])), true)
	w.run_ticks(CnFacility.DISCOVER_EVERY + 1)
	WallWalk7.tick(w)
	var F := CnFacility.fac(w, fid)
	for id in w.entities.keys():
		var e: Dictionary = w.entities[id]
		if e.kind == "building" and WallTurret7.is_wt(String(e.def)):
			w.destroy(id, "test", SimWorld.NEUTRAL)
	_wt_run(w, 1)
	if w.sys_state.has(WallTurret7.KEY):
		w.sys_state[WallTurret7.KEY].posts = {}   # the cleared start set is not rebuilt
	return [w, F, CnFacility.origin(F)]


func _wt_at(w: SimWorld, cell: Vector2i) -> int:
	for id in WallTurret7.turret_ids(w):
		if Vector2i(w.entities[id].cell) == cell:
			return int(id)
	return -1


## G12 map editor "Instant build" (ed12x): the facility's own rebuild of a lost wall turret is up at once, paid as
## usual, with no build job for an engineer.
func test_auto_rebuild_instant_build() -> void:
	var s := _wt_setup()
	var w: SimWorld = s[0]
	var O: Vector2i = s[2]
	w.cfg["instant_build"] = true
	var def_id := WallTurret7.def_for(w, 0)
	if def_id == "":
		w.factions[0].faction_def = "human_a"
		def_id = WallTurret7.def_for(w, 0)
	w.credit(0, {"credits": 6000, "ore": 2000}, "test")
	var cell := O + Vector2i(13, 0)
	var tid := w.spawn_building(def_id, 0, cell, true)
	_wt_run(w, 1)
	w.destroy(tid, "test_kill", 1)
	_wt_run(w, 1)
	var delay := roundi(float(WallTurret7.cfg_of(def_id).get("rebuild_delay_s", 15.0)) * SimWorld.TICK_RATE)
	_wt_run(w, delay + 2 * WallTurret7.AUTO_EVERY)
	var site := _wt_at(w, cell)
	check(site >= 0, "the facility rebuilt the lost turret")
	if site < 0:
		return
	check(bool(w.entities[site].built), "Instant build: the rebuilt turret is complete at once")
	check_eq(float(w.entities[site].hp), float(w.entities[site].max_hp), "at full health")
	var paid := 0
	for j in w.factions[0].journal:
		if String(j.get("cause", "")) == "rebuild:" + def_id:
			paid -= int(j.get("credits", 0))
	check_eq(paid, int(Content.building(def_id).cost.credits), "still paid for")


# ------------------------------------------------------------------ 2) Free placement while Live runs
func _pond_editor():
	var n := 40
	var t := PackedByteArray()
	t.resize(n * n)
	t.fill(Terrain.GRASS)
	for y in range(18, 23):
		for x in range(8, 13):
			t[y * n + x] = Terrain.WATER
	var map := {"w": n, "h": n, "terrain": t, "decor": [], "bridges": [], "hold_bridge": 0, "resources": []}
	var sc := {"name": "ed12y", "author": "ed12y", "description": "test", "start_packages": false,
		"players": [{"slot": 0, "faction": "human_a", "team": 0, "stage": 9, "credits": 3000, "ai": false, "start": Vector2i(4, 4)},
			{"slot": 1, "faction": "human_b", "team": 1, "stage": 9, "credits": 3000, "ai": false, "start": Vector2i(35, 35)}],
		"entities": [M.make_entity("unit", "rifleman", 1, Vector2i(30, 30))], "victory": {"victory": "hq_elimination"},
		"regions": [], "triggers": []}
	var ed = load(SCENE).new()
	ed._ready()
	ed.doc.set_doc(map, sc)
	return ed


func _units_at(w: SimWorld, def: String, c: Vector2i) -> Array:
	var out := []
	for e in w.entities.values():
		if String(e.kind) == "unit" and String(e.def) == def and w.cell_of(e.pos) == c:
			out.append(e)
	return out


func test_live_free_placement() -> void:
	Content.load_all()
	var ed = _pond_editor()
	EditorLive.set_speed(1)
	check_eq(ed.live_start(), "", "Live starts")
	var w: SimWorld = ed.live_world
	var ut = ed.tab_panel("units")
	ed.select_tab("units")
	ut.set_player(0)
	check(ut.pick("rifleman"), "rifleman in the palette")
	ut.set_mode("place")
	var pond := Vector2i(10, 20)
	ut.free_place = false
	ed.view.scripted_stroke([pond])
	check_eq(_units_at(w, "rifleman", pond).size(), 0, "Live, Free placement off: a soldier cannot go in the water")
	ut.free_place = true
	ed.view.scripted_stroke([pond])
	var got := _units_at(w, "rifleman", pond)
	check_eq(got.size(), 1, "Live, Free placement on: the soldier goes in the water")
	if got.size() == 1:
		check(got[0].has("free12"), "the Live unit is marked free12")
	var n_doc: int = ut.ents().size()
	ed.live_advance(30)
	check_eq(_units_at(w, "rifleman", pond).size(), 1, "after 30 Live ticks it is still where it was put")
	check_eq(ut.ents().size(), n_doc, "placing during Live does not touch the doc")
	ed.live_stop()
	ed.free()


func _buildings_of(w: SimWorld, def: String, fid: int) -> Array:
	var out := []
	for e in w.entities.values():
		if String(e.kind) == "building" and String(e.def) == def and int(e.owner) == fid:
			out.append(e)
	return out


## A building placed in the pond while Live runs: refused with Free placement off, placed (and kept) with it on.
func test_live_free_placement_building() -> void:
	Content.load_all()
	var ed = _pond_editor()
	EditorLive.set_speed(1)
	check_eq(ed.live_start(), "", "Live starts")
	var w: SimWorld = ed.live_world
	var ut = ed.tab_panel("units")
	ed.select_tab("units")
	ut.set_player(0)
	check(ut.pick("a_company_hq"), "a building in the palette")
	ut.set_mode("place")
	var pond := Vector2i(8, 18)
	var n0 := _buildings_of(w, "a_company_hq", 0).size()
	ut.free_place = false
	ed.view.scripted_stroke([pond])
	check_eq(_buildings_of(w, "a_company_hq", 0).size(), n0, "Live, Free placement off: no building in the water")
	ut.free_place = true
	ed.view.scripted_stroke([pond])
	var got := _buildings_of(w, "a_company_hq", 0)
	check_eq(got.size(), n0 + 1, "Live, Free placement on: the building goes in the water")
	var n_doc: int = ut.ents().size()
	ed.live_advance(30)
	check_eq(_buildings_of(w, "a_company_hq", 0).size(), n0 + 1, "after 30 Live ticks it is still there")
	check_eq(ut.ents().size(), n_doc, "placing during Live does not touch the doc")
	ed.live_stop()
	ed.free()


## A building placed while Live runs on top of a building that stands only in the Live world (the doc does not have
## it): refused with Free placement off (the status says it overlaps), placed with it on.
func test_live_building_overlap() -> void:
	Content.load_all()
	var ed = _pond_editor()
	EditorLive.set_speed(1)
	check_eq(ed.live_start(), "", "Live starts")
	var w: SimWorld = ed.live_world
	var ut = ed.tab_panel("units")
	ed.select_tab("units")
	ut.set_player(0)
	check(ut.pick("a_company_hq"), "a building in the palette")
	ut.set_mode("place")
	ut.free_place = false
	var first := Vector2i(22, 10)
	var n0 := _buildings_of(w, "a_company_hq", 0).size()
	ed.view.scripted_stroke([first])
	check_eq(_buildings_of(w, "a_company_hq", 0).size(), n0 + 1, "Live, Free placement off: the first building goes on open grass")
	var n_doc: int = ut.ents().size()
	# the second one's far corner lands on the first one's corner: only the Live world knows that ground is taken
	var sz := int(Content.building("a_company_hq").get("size", 1))
	var second := first - Vector2i(sz - 1, sz - 1)
	ed.view.scripted_stroke([second])
	check_eq(_buildings_of(w, "a_company_hq", 0).size(), n0 + 1, "Live, Free placement off: no building on top of another")
	var msg := String(ed._p.status_label.text)
	check(msg.contains("Overlaps a building"), "the status says it overlaps (%s)" % msg)
	ut.free_place = true
	ed.view.scripted_stroke([second])
	check_eq(_buildings_of(w, "a_company_hq", 0).size(), n0 + 2, "Live, Free placement on: the building is placed anyway")
	check_eq(ut.ents().size(), n_doc, "placing during Live does not touch the doc")
	ed.live_stop()
	ed.free()


# ------------------------------------------------------------------ 3) the Test Play boxes are remembered
func test_test_play_boxes_remembered() -> void:
	var real_path := Settings.current_path()
	if FileAccess.file_exists(TMP_CFG):
		DirAccess.remove_absolute(TMP_CFG)
	Settings.use_path(TMP_CFG)
	# a headless run without the test switch: boxes start off and nothing is written
	var ed0 = load(SCENE).new()
	ed0._ready()
	var ib0 = ed0.find_child("EdTestInstantBuild", true, false)
	check(ib0 is CheckBox and not (ib0 as CheckBox).button_pressed, "headless: Instant build starts off")
	(ib0 as CheckBox).button_pressed = true
	ed0.free()
	check(not FileAccess.file_exists(TMP_CFG), "headless without the test switch: no settings file written")
	Engine.set_meta(Panels.TP_STORE_META, true)
	# session 1: both boxes start off, the player ticks both
	var ed1 = load(SCENE).new()
	ed1._ready()
	var ib = ed1.find_child("EdTestInstantBuild", true, false)
	var rm = ed1.find_child("EdTestRevealMap", true, false)
	check(ib is CheckBox and rm is CheckBox, "both boxes are CheckBox nodes")
	check(not (ib as CheckBox).button_pressed and not (rm as CheckBox).button_pressed, "first session: both boxes off")
	(ib as CheckBox).button_pressed = true
	(rm as CheckBox).button_pressed = true
	ed1.free()
	var cf := ConfigFile.new()
	check_eq(cf.load(TMP_CFG), OK, "the settings file was saved")
	check(bool(cf.get_value("editor", "test_instant_build", false)) and bool(cf.get_value("editor", "test_reveal_map", false)),
		"both boxes stored in section editor")
	# session 2: a fresh start reads them back and they reach the Test Play cfg
	Settings.reload()
	var ed2 = load(SCENE).new()
	ed2._ready()
	var ib2 = ed2.find_child("EdTestInstantBuild", true, false)
	var rm2 = ed2.find_child("EdTestRevealMap", true, false)
	check((ib2 as CheckBox).button_pressed and (rm2 as CheckBox).button_pressed, "next session: both boxes come back ticked")
	var got: Array = []
	ed2.test_play_requested.connect(func(c: Dictionary): got.append(c))
	check_eq(S.run_test_play(ed2, 5), "", "Test Play")
	check(got.size() == 1 and bool(got[0].get("instant_build", false)) and bool(got[0].get("reveal_map", false)),
		"the remembered boxes feed the Test Play cfg")
	(ib2 as CheckBox).button_pressed = false
	ed2.free()
	# session 3: Instant build off, Reveal map still on
	Settings.reload()
	var ed3 = load(SCENE).new()
	ed3._ready()
	check(not (ed3.find_child("EdTestInstantBuild", true, false) as CheckBox).button_pressed, "unticked Instant build stays off")
	check((ed3.find_child("EdTestRevealMap", true, false) as CheckBox).button_pressed, "Reveal map stays on")
	ed3.free()
	# clean up: back to the real store, nothing of this test left behind
	Engine.remove_meta(Panels.TP_STORE_META)
	DirAccess.remove_absolute(TMP_CFG)
	Settings.use_path(real_path)
	check_eq(Settings.current_path(), real_path, "the settings store points back at the real file")
