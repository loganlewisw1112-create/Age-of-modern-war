extends "res://tests/test_base.gd"
## G13 slice 6 spoil (IND-R1): what digging leaves, the heaps, the ejector truck's trips and orders, what the spoil is used for, what happens when nobody takes
## it away, raids, capture, loss, refusals, pages, random matches with the books checked at every tick, saves, tick cost.

const S = preload("res://tests/test_finds13.gd")
const T = preload("res://tests/test_lab13.gd")
const R = preload("res://tests/test_refine13.gd")
const E = preload("res://tests/test_extract13.gd")
const U = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Finds13 = preload("res://sim/systems/finds13.gd")
const Links13 = preload("res://sim/systems/links13.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const Cave13 = preload("res://sim/systems/cave13.gd")
const Spoil13 = preload("res://sim/systems/spoil13.gd")
const C6 = preload("res://sim/systems/content13_s6.gd")

const NONE: Array[String] = []
const TRUCK := C6.SPOIL_TRUCK


# ---------------------------------------------------------------- helpers
## {w, b, yard, rec}: a bunker with a full Storage floor at the bottom; its counter begun.
static func yard_scene(floors := 4, extra := {}) -> Dictionary:
	var s := S.scene(extra, floors)
	s.yard = s.b.understrike_floors[-1]
	R.storage(s.w, s.yard, true)
	s.rec = Spoil13._rec(s.w, s.b)
	return s


static func truck(s: Dictionary, floor := 0) -> Dictionary:
	return E.machine(s.w, s.b, s.b.understrike_floors[floor], TRUCK)


static func heap(s: Dictionary, floor: int, n := C6.SPOIL_FLOOR) -> int:
	var id := int(s.b.understrike_floors[floor].id)
	Spoil13.made(s.w, s.b, id, n)
	return id


static func haul(s: Dictionary, unit: Dictionary, fields := {}) -> Dictionary:
	return S.cmd(s.b, "haul13_order", {"vehicle_id": int(unit.id), "on": true}.merged(fields, true))


static func until(s: Dictionary, pred: Callable, limit: int) -> int:
	return E.until(s.w, pred, limit)


static func trip(s: Dictionary, unit: Dictionary) -> Dictionary:
	return s.rec.trips.get(int(unit.id), {})


static func phase(s: Dictionary, unit: Dictionary) -> String:
	return String(trip(s, unit).get("phase", ""))


static func page(s: Dictionary) -> Dictionary:
	return Spoil13.page(s.w, 0, int(s.b.id))


func _books(s: Dictionary, what: String) -> void:
	check_eq(Spoil13.check(s.w), NONE, what)


func _say(w: SimWorld, c: Dictionary, want: String, what: String) -> void:
	check_eq(w.preview_command(c), want, what)


## Two linked bunkers: {w, b, far, yard, rec, link, pa, pb}; the portals on B1, the full Storage of `b` on B2.
func _linked() -> Dictionary:
	var s := S.scene({}, 2)
	var w: SimWorld = s.w
	s.far = {}
	for ring in [10, 12, 14, 16, 18]:
		for cell in Construction.ring_cells(s.b.cell, 3, ring):
			if (s.far as Dictionary).is_empty() and absi(cell.x - s.b.cell.x) + absi(cell.y - s.b.cell.y) >= 10 and Construction.placement_error(w, 0, U.ENTRANCE, cell).is_empty():
				s.far = w.entities[w.spawn_building(U.ENTRANCE, 0, cell, true)]
	s.yard = s.b.understrike_floors[1]
	R.storage(w, s.yard, true)
	s.rec = Spoil13._rec(w, s.b)
	s.pa = Links13.build_portal_now(w, s.b, s.b.understrike_floors[0], 7)
	s.pb = Links13.build_portal_now(w, s.far, s.far.understrike_floors[0], 7)
	return s


func _open_link(s: Dictionary) -> Dictionary:
	s.link = Links13._new_link(s.w, s.b, s.pa, s.pb)
	s.link.state = "open"
	s.link.erase("bore")
	S.clear(s.w)
	return s.link


static func ore(w: SimWorld) -> int:
	return int(w.factions[0].stock.ore)


# ---------------------------------------------------------------- made
func test_a_dug_floor_leaves_its_spoil_only_beside_a_full_storage() -> void:
	var s := yard_scene()
	var w: SimWorld = s.w
	w.cfg.instant_build = true
	do_cmd(w, 0, S.cmd(s.b, "understrike_expand_floor"))
	check(until(s, func(): return s.b.understrike_floors.size() == 5, 100) >= 0, "a fifth floor")
	w.cfg.erase("instant_build")
	var id := int(s.b.understrike_floors[4].id)
	check_eq([int(s.rec.made), s.rec.wait], [40, {id: 40}], "40 lie on it")
	check_eq(page(s).heaps, [{"floor_id": id, "n": 40, "full": false}], "the page shows the heap")
	_books(s, "books")
	for full in [false, true]:   # no Storage, or a plain one
		var o := S.scene()
		if full:
			R.storage(o.w, o.b.understrike_floors[2], false)
		Spoil13.made(o.w, o.b, int(o.b.understrike_floors[0].id), 40)
		check_eq(o.w.sys_state.spoil13, {}, "up the lift as before, nothing counted")
		var p := Spoil13.page(o.w, 0, int(o.b.id))
		check_eq([p.yard, p.capacity, p.note], [false, 0, "Without a full Storage floor the rock goes up the lift and is of no use."], "the page says why")
	var m := yard_scene()
	m.w.factions[0].faction_def = "machine"
	Spoil13.made(m.w, m.b, int(m.b.understrike_floors[0].id), 40)
	check_eq(int(m.rec.made), 0, "nothing for the Machine")


func test_a_link_leaves_ten_every_hundred_metres_at_the_near_portal() -> void:
	var o := yard_scene()
	var floor := int(o.b.understrike_floors[0].id)
	for k in range(1, 51):
		Spoil13.bored(o.w, o.b, floor, k)
		if k == 25:
			check_eq(int(o.rec.made), 10, "10 for 25 tiles")
	check_eq([int(o.rec.made), o.rec.wait], [20, {floor: 20}], "20 for 50")
	var s := _linked()
	var w: SimWorld = s.w
	S.clear(w)
	var unit := E.machine(w, s.b, s.b.understrike_floors[0], "a_mb_leviathan")
	do_cmd(w, 0, S.cmd(s.b, "network13_connect", {"portal_id": s.pa, "to_portal_id": s.pb, "vehicle_id": int(unit.id)}))
	var link: Dictionary = w.sys_state.network13.links[int(w.sys_state.network13.portals[s.pa].link)]
	check(until(s, func(): return String(link.state) == "open", 6000) >= 0, "bored: %s" % str(link.get("bore", {})))
	var want := int(link.length) * 2 / 5
	check(want >= 4 and int(s.rec.made) == want, "%d tiles, %d spoil" % [int(link.length), int(s.rec.made)])
	check_eq(s.rec.wait.keys(), [int(s.b.understrike_floors[0].id)] if want > 0 else [], "on the near portal's floor")
	check(not w.sys_state.spoil13.has(int(s.far.id)), "none at the far end")


func test_a_heap_nobody_takes_away_is_full_and_the_rest_is_lost() -> void:
	var s := yard_scene()
	var w: SimWorld = s.w
	w.events.clear()
	var id := heap(s, 1, C6.SPOIL_HEAP - 10)
	check_eq([int(s.rec.lost), S.of_type(w.events, "Spoil13HeapFull").size()], [0, 0], "room for ten more")
	heap(s, 1)
	var evs := S.of_type(w.events, "Spoil13HeapFull")
	check_eq([int(s.rec.wait[id]), int(s.rec.lost), evs.size()], [C6.SPOIL_HEAP, 30, 1], "full, 30 lost, told")
	if not evs.is_empty():
		check_eq([evs[0].owners, int(evs[0].floor_id)], [[0], id], "to the owner")
	heap(s, 1)
	check_eq([int(s.rec.lost), S.of_type(w.events, "Spoil13HeapFull").size()], [70, 1], "all of the next, told once")
	check(String(page(s).note).begins_with("The heap on B2 is full"), page(s).note)
	_books(s, "books")
	var before := w.state_hash()
	page(s)
	check_eq(w.state_hash(), before, "reading changes nothing")


# ---------------------------------------------------------------- trips
func test_a_free_truck_fetches_every_heap_by_itself() -> void:
	var s := yard_scene()
	var w: SimWorld = s.w
	var unit := truck(s)
	var a := heap(s, 0)
	var b := heap(s, 1, 50)
	check_eq(page(s).trucks[0].text, "Free: it fetches spoil by itself.", "free")
	check(until(s, func(): return not trip(s, unit).is_empty(), 200) >= 0, "it sets off by itself")
	check_eq([int(trip(s, unit).from), bool(trip(s, unit).auto)], [b, true], "to the largest heap first")
	check(Network13.busy(w, int(unit.id)), "busy")
	var seen := {}
	var trips := 0
	var last := ""
	for i in 12000:
		w.step()
		var p := phase(s, unit)
		if p != last:
			seen[p] = true
			trips += int(p == "dump")
			last = p
		if p == "load" or p == "dump":
			var row: Dictionary = page(s).trips[int(unit.id)]
			if int(row.part) < 0 or int(row.part) > 1000 or not (unit.ufp as Vector2).distance_to(trip(s, unit).spot) <= C6.WORK_REACH:
				check(false, "%s at its place: %s" % [p, str(row)])
				break
		if not Spoil13.check(w).is_empty():
			break
		if trip(s, unit).is_empty() and (s.rec.wait as Dictionary).is_empty():
			break
	_books(s, "books at every tick")
	check_eq(["back", "load", "drive", "dump"].filter(func(p): return seen.has(p)).size(), 4, "every phase: %s" % str(seen.keys()))
	check_eq([int(s.rec.n), s.rec.wait, trips], [90, {}, 4], "90 stored in 4 trips of 30 at most")
	check(until(s, func(): return not unit.has("uorder"), 1500) >= 0, "and it parks")
	check(Finds13._stands_on(s.b, int(unit.id)) != s.yard, "not in the Storage floor")
	check(not Network13.busy(w, int(unit.id)), "free again")
	check(a != b, "two heaps")


func test_the_page_follows_a_trip() -> void:
	var s := yard_scene()
	var w: SimWorld = s.w
	var unit := truck(s)
	heap(s, 1)
	do_cmd(w, 0, haul(s, unit))
	check_eq(page(s).trips[int(unit.id)], {"phase": "back", "part": 0, "load": 0, "full": 30}, "on its way, empty")
	check_eq(page(s).trucks[0].text, "Drives to B2 for spoil.", "in words")
	until(s, func(): return phase(s, unit) == "load", 3000)
	S.run(w, 100)
	var row: Dictionary = page(s).trips[int(unit.id)]
	check(String(row.phase) == "load" and int(row.part) >= 450 and int(row.part) <= 550 and int(row.load) == 0, "half of ten seconds: %s" % str(row))
	check_eq(page(s).trucks[0].text, "Is loaded with spoil on B2.", "in words")
	until(s, func(): return phase(s, unit) == "drive", 300)
	check_eq([int(page(s).trips[int(unit.id)].load), page(s).trucks[0].text], [30, "Brings 30 spoil to the Storage floor."], "full")
	until(s, func(): return phase(s, unit) == "dump", 3000)
	check_eq(page(s).trucks[0].text, "Tips 30 spoil into the Storage floor.", "tips it")
	check((unit.ufp as Vector2).distance_to(C6.SPOIL_YARD) <= C6.WORK_REACH and is_same(Finds13._stands_on(s.b, int(unit.id)), s.yard), "on the open place of the Storage floor")
	check_eq(int(s.rec.n), 0, "not yet stored")
	S.run(w, C6.SPOIL_TICKS.dump + 10)
	check_eq(int(s.rec.n), 30, "stored")


func test_three_trucks_share_the_one_place_in_the_store() -> void:
	var s := yard_scene(6)
	var w: SimWorld = s.w
	var units := [truck(s, 0), truck(s, 1), truck(s, 2)]
	for i in 5:
		heap(s, i, 100)
	var most := 0
	var at_work := 0
	var waited := false
	for i in 16000:
		w.step()
		most = maxi(most, (s.yard.get("vehicles", []) as Array).size())
		at_work = maxi(at_work, s.rec.trips.size())
		waited = waited or s.rec.trips.values().any(func(t): return String(t.pause) == Spoil13.WAIT_YARD)
		if not Spoil13.check(w).is_empty() or ((s.rec.wait as Dictionary).is_empty() and s.rec.trips.is_empty()):
			break
	_books(s, "books at every tick")
	check_eq([int(s.rec.n), int(s.rec.lost)], [500, 0], "all 500 stored: %s" % str(s.rec))
	check_eq([at_work, most, waited], [3, 1, true], "three at work, one at a time in the store, the others wait")
	for unit in units:
		check(until(s, func(): return not unit.has("uorder"), 2500) >= 0 and Finds13._stands_on(s.b, int(unit.id)) != s.yard, "parked")


func test_a_truck_leaves_less_than_a_load_while_the_borer_works() -> void:
	var s := _linked()
	var w: SimWorld = s.w
	var unit := truck(s)
	var link := _open_link(s)
	link.bore = {"from": s.pa, "done": 1, "owner": 0, "vehicle_id": -1}
	heap(s, 0, 20)
	check(Spoil13._grows(w, int(s.b.understrike_floors[0].id)) and not Spoil13._grows(w, int(s.yard.id)), "the heap still grows")
	check_eq(Spoil13._source(w, s.b, s.rec, unit, -1, true), [-1, Vector2.INF], "it waits for a full load")
	check(int(Spoil13._source(w, s.b, s.rec, unit, -1, false)[0]) >= 0, "unless it is told to")
	heap(s, 0, 10)
	check(int(Spoil13._source(w, s.b, s.rec, unit, -1, true)[0]) >= 0, "a full load")
	link.erase("bore")
	s.rec.wait[int(s.b.understrike_floors[0].id)] = 5
	check(int(Spoil13._source(w, s.b, s.rec, unit, -1, true)[0]) >= 0, "or the borer is done")


# ---------------------------------------------------------------- orders
func test_the_refusals_in_order() -> void:
	var s := yard_scene()
	var w: SimWorld = s.w
	var unit := truck(s)
	var other := E.machine(w, s.b, s.b.understrike_floors[1], "a_g13_splitter")
	_say(w, S.cmd(s.b, "haul13_order", {"on": true}), Spoil13.NO_TRUCK, "no vehicle")
	_say(w, haul(s, other), Spoil13.NO_TRUCK, "another machine")
	_say(w, haul(s, unit, {"on": false}), "This truck hauls no spoil.", "nothing to stop")
	_say(w, haul(s, unit), "No spoil waits in this bunker.", "nothing to do")
	_say(w, haul(s, unit, {"floor_id": 987654}), "Select an excavated floor.", "no such floor")
	var id := heap(s, 1)
	_say(w, haul(s, unit, {"floor_id": int(s.b.understrike_floors[0].id)}), "No spoil waits on this floor.", "another floor")
	s.rec.n = C6.SPOIL_CAP
	s.rec.made = C6.SPOIL_CAP + 40
	_say(w, haul(s, unit), Spoil13.FULL, "no room")
	s.rec.n = 0
	s.rec.made = 40
	s.b.understrike_floors[1].occupied_by = 1
	_say(w, haul(s, unit, {"floor_id": id}), Finds13.SECURE, "raiders there")
	_say(w, haul(s, unit), Spoil13.NO_WAY, "raiders at the only heap")
	s.b.understrike_floors[1].erase("occupied_by")
	s.yard.occupied_by = 1
	_say(w, haul(s, unit), "Secure the Storage floor first.", "raiders in the store")
	s.yard.erase("occupied_by")
	_say(w, haul(s, unit), "", "accepted")
	do_cmd(w, 0, haul(s, unit))
	_say(w, haul(s, unit), "This truck already does that.", "twice")
	_say(w, haul(s, unit, {"floor_id": id}), "", "but this floor alone is another order")
	var second := truck(s)
	_say(w, haul(s, second), "", "ten are left for a second one")
	s.rec.wait[id] = 30
	s.rec.made = 30
	_say(w, haul(s, second), "Other trucks already fetch what waits there.", "nothing is left for it")
	s.yard.room.erase("full13")
	_say(w, haul(s, second), Spoil13.NO_YARD, "a plain Storage is not enough")
	for wrong in [{"on": 1}, {"on": "yes"}, {"vehicle_id": "x"}, {"floor_id": "x"}, {"find_id": []}]:
		check(w.preview_command(haul(s, unit, wrong)) != "", "wrong field %s" % str(wrong))
	var no_on := haul(s, unit)
	no_on.erase("on")
	_say(w, no_on, Spoil13.NOT_VALID, "no yes or no")
	for type in ["spoil13_auto", "haul13_order"]:
		_say(w, S.cmd(s.b, type, {"vehicle_id": int(unit.id), "on": true, "issuer": 1}), "Not your building.", "%s of the enemy" % type)
	w.factions[0].faction_def = "human_b"
	_say(w, haul(s, unit), "Only Modern Human bunkers can do this.", "another faction")
	check_eq(page(s), {}, "and no page")


func test_one_floor_alone_and_auto_off() -> void:
	var s := yard_scene()
	var w: SimWorld = s.w
	_say(w, S.cmd(s.b, "spoil13_auto", {"on": true}), "This is already set.", "on from the start")
	do_cmd(w, 0, S.cmd(s.b, "spoil13_auto", {"on": false}))
	_say(w, S.cmd(s.b, "spoil13_auto", {"on": false}), "This is already set.", "off")
	var unit := truck(s)
	var a := heap(s, 0)
	var b := heap(s, 1, 60)
	S.run(w, 300)
	check_eq([s.rec.trips, page(s).trucks[0].text], [{}, "Free: waits for your order."], "it waits")
	do_cmd(w, 0, haul(s, unit, {"floor_id": a}))
	check(until(s, func(): return trip(s, unit).is_empty(), 6000) >= 0, "done")
	check_eq([s.rec.wait, int(s.rec.n)], [{b: 60}, 40], "that floor alone")
	do_cmd(w, 0, S.cmd(s.b, "spoil13_auto", {"on": true}))
	check(until(s, func(): return not trip(s, unit).is_empty(), 1500) >= 0, "on again")
	do_cmd(w, 0, S.cmd(s.b, "spoil13_auto", {"on": false}))
	check(until(s, func(): return trip(s, unit).is_empty(), 6000) >= 0, "switched off under way")
	check_eq([int(s.rec.n), s.rec.wait], [70, {b: 30}], "it brings its load home and stops")
	_books(s, "books")


func test_an_order_of_the_player_tips_the_load_and_the_truck_rests() -> void:
	var s := yard_scene()
	var w: SimWorld = s.w
	var unit := truck(s)
	var id := heap(s, 1)
	do_cmd(w, 0, haul(s, unit))
	until(s, func(): return phase(s, unit) == "drive", 3000)
	S.run(w, 3)
	var stands := int(Finds13._stands_on(s.b, int(unit.id)).id)
	var order := {"type": "understrike_order", "issuer": 0, "building_id": int(s.b.id), "floor_id": stands, "order": "hold", "bunker_unit_ids": [int(unit.id)]}
	if w.preview_command(order) != "":
		order = order.merged({"order": "move", "target_x": 14.0, "target_y": 5.6}, true)
	do_cmd(w, 0, order)
	check_eq([trip(s, unit), int(s.rec.wait.get(stands, 0))], [{}, 40 if stands == id else 30], "tipped where it stood")
	_books(s, "books")
	check_eq(page(s).trucks[0].text, "Rests: your last order holds it. Order it to haul spoil.", "it rests")
	S.run(w, 600)
	check_eq([trip(s, unit), s.rec.rest], [{}, {int(unit.id): true}], "and does not start again by itself")
	do_cmd(w, 0, haul(s, unit))
	check_eq(s.rec.rest, {}, "until it is told to")
	until(s, func(): return phase(s, unit) == "load", 3000)
	do_cmd(w, 0, haul(s, unit, {"on": false}))
	check_eq([trip(s, unit), int(s.rec.wait[id])], [{}, 40 if stands == id else int(s.rec.wait[id])], "stopped at the loader: nothing taken")
	check(until(s, func(): return not unit.has("uorder"), 1500) >= 0, "it parks")
	for floor in s.b.understrike_floors:
		floor.get("vehicles", []).erase(unit)
	S.run(w, 101)
	check_eq(s.rec.rest, {}, "a truck that is gone is forgotten")


# ---------------------------------------------------------------- uses
func test_trucks_fill_a_chamber_with_spoil() -> void:
	var s := yard_scene(3)
	var w: SimWorld = s.w
	s.floor = S.sound_floor(w, s.b)
	if s.floor == s.yard:
		s.yard.erase("room")
		s.yard = s.b.understrike_floors[0]
		R.storage(w, s.yard, true)
	var find := E.opened(w, s.b, s.floor, "cavern")
	s.rec = Spoil13._rec(w, s.b)
	var need := Spoil13._tiles(find)
	var unit := E.machine(w, s.b, s.floor, TRUCK)
	var order := haul(s, unit, {"find_id": int(find.id)})
	_say(w, haul(s, unit, {"find_id": 987654}), Finds13.UNKNOWN, "no such find")
	_say(w, order, Spoil13.EMPTY, "nothing to fill it with")
	s.rec.n = need + 7
	s.rec.made = need + 7 + int(s.rec.lost) + int(s.rec.used)
	s.rec.wait = {}
	var row: Dictionary = page(s).fills[0]
	check_eq([int(row.find_id), int(row.done), int(row.need), row.orders[int(unit.id)]], [int(find.id), 0, need, ""], "the page offers it")
	check(String(row.confirm).contains("whatever lives there dies"), row.confirm)
	do_cmd(w, 0, order)
	check_eq(int(trip(s, unit).find), int(find.id), "on its way")
	var half := false
	for i in 12000:
		w.step()
		if not half and int(s.rec.fills.get(int(find.id), 0)) >= 30:
			half = true
			check_eq([String(find.state), int(Cave13.page(w, 0).habitats[0].look) < 2], ["open", true], "while it is filled it stays open")
		if not Spoil13.check(w).is_empty() or trip(s, unit).is_empty():
			break
	_books(s, "books at every tick")
	check(need > C6.SPOIL_LOAD and half, "%d tiles: more than one load, and it closes with the last" % need)
	check_eq([String(find.state), int(s.rec.n), int(s.rec.used), s.rec.fills], ["filled", 7, need, {}], "filled in: one a tile")
	check_eq(int(Cave13.page(w, 0).habitats[0].look), 2, "nothing lives there any more")
	_say(w, order, "There is no chamber to fill here.", "once")
	check_eq(page(s).fills, [], "nothing on offer")


func test_a_machine_before_the_chamber_is_named_and_the_truck_goes_on_when_it_leaves() -> void:   # review R3-1
	var s := yard_scene(3)
	var w: SimWorld = s.w
	s.floor = S.sound_floor(w, s.b)
	if s.floor == s.yard:
		s.yard.erase("room")
		s.yard = s.b.understrike_floors[0]
		R.storage(w, s.yard, true)
	var find := E.opened(w, s.b, s.floor, "cavern")
	s.rec = Spoil13._rec(w, s.b)
	var unit := E.machine(w, s.b, s.floor, TRUCK)
	var cask := E.machine(w, s.b, s.floor, "a_g13_cask")
	s.rec.n = 60
	s.rec.made = 60 + int(s.rec.lost) + int(s.rec.used)
	s.rec.wait = {}
	do_cmd(w, 0, haul(s, unit, {"find_id": int(find.id)}))
	var away: Vector2 = cask.ufp
	cask.ufp = Spoil13._spots(s.b, s.floor, find)[0]
	cask.uhold = true
	var want := "Paused: the Cask Carrier stands in the way on B%d. Move it out first." % (s.b.understrike_floors.find(s.floor) + 1)
	check(until(s, func(): return String(trip(s, unit).get("pause", "")) == want, 3000) >= 0, "it names the machine: %s" % str(trip(s, unit)))
	cask.erase("uhold")
	cask.ufp = away
	check(until(s, func(): return int(s.rec.fills.get(int(find.id), 0)) > 0, 3000) >= 0, "and goes on when it has left: %s" % str(trip(s, unit)))


func test_filling_by_hand_uses_the_spoil_that_is_there() -> void:
	for n in [0, 10, 500]:
		var s := yard_scene(3)
		var w: SimWorld = s.w
		s.floor = S.sound_floor(w, s.b)
		if s.floor == s.yard:
			s.yard.erase("room")
			R.storage(w, s.b.understrike_floors[0], true)
		var find := E.opened(w, s.b, s.floor, "cavern")
		s.rec.wait = {}
		s.rec.n = n
		s.rec.made = n + int(s.rec.lost) + int(s.rec.used)
		do_cmd(w, 0, S.cmd(s.b, "network13_fill_work", {"floor_id": int(s.floor.id), "work_id": int(find.work_id)}))
		check_eq([String(find.state), int(s.rec.used)], ["filled", mini(n, Spoil13._tiles(find))], "%d in store" % n)
		_books(s, "books")


func test_lining_takes_spoil_for_half_the_ore() -> void:
	for spoil in [0, 5, 400]:
		var s := _linked()
		var w: SimWorld = s.w
		var link := _open_link(s)
		var unit := E.machine(w, s.b, s.b.understrike_floors[0], "a_mb_atlas")
		var cmd := S.cmd(s.b, "network13_line_link", {"link_id": int(link.id), "vehicle_id": int(unit.id)})
		if not check_eq(w.preview_command(cmd), "", "an Atlas lines it"):
			return
		s.rec.n = spoil
		s.rec.made = spoil
		var before := ore(w)
		do_cmd(w, 0, cmd)
		check(until(s, func(): return bool(link.lined), 6000) >= 0, "lined")
		var full := int(link.length) * int(Links13.Content13.rule("LINE_ORE"))
		var saved := mini(full / 2, spoil / 2)
		check_eq([before - ore(w), int(s.rec.used)], [full - saved, saved * 2], "%d in store: %d ore of %d saved" % [spoil, saved, full])
		_books(s, "books")


func test_reopening_a_cut_link_takes_spoil_too() -> void:
	var s := _linked()
	var w: SimWorld = s.w
	var link := _open_link(s)
	check_eq(Links13.cut(w, int(link.id), "cave_in"), "", "a cave-in")
	s.rec.n = 500
	s.rec.made = 500
	var cost := int(Links13.Content13.rule("REOPEN_COST").ore)
	var cmd := S.cmd(s.b, "network13_reopen_link", {"link_id": int(link.id)})
	w.factions[0].stock.ore = cost / 2
	_say(w, cmd, "", "half the ore is enough")
	do_cmd(w, 0, cmd)
	check_eq([ore(w), int(s.rec.used)], [0, cost / 2 * 2], "%d ore and %d spoil" % [cost / 2, cost])
	_books(s, "books")
	var o := _linked()
	var other := _open_link(o)
	Links13.cut(o.w, int(other.id), "cave_in")
	o.w.factions[0].stock.ore = cost - 1
	check(o.w.preview_command(S.cmd(o.b, "network13_reopen_link", {"link_id": int(other.id)})) != "", "without spoil the full price")


# ---------------------------------------------------------------- trouble
func test_raiders_and_a_dark_store_only_make_it_wait() -> void:
	var s := yard_scene()
	var w: SimWorld = s.w
	var unit := truck(s)
	var id := heap(s, 1)
	do_cmd(w, 0, haul(s, unit))
	until(s, func(): return phase(s, unit) == "load", 3000)
	var left := int(trip(s, unit).left)
	s.b.understrike_floors[1].raid = {"owner": 1, "strength": 1, "pressure": 0, "approach": s.b.cell, "opens_at": w.tick + 100000}
	var evs := S.run(w, 60)
	check_eq([String(trip(s, unit).pause), S.of_type(evs, "Spoil13Paused").size()], ["Paused: secure B2 first.", 1], "a raid at the heap, said once")
	check(int(trip(s, unit).left) >= left - C6.SPOIL_STEP, "it waits")
	check_eq(page(s).trucks[0].text, "Paused: secure B2 first.", "on the page")
	s.b.understrike_floors[1].erase("raid")
	check(until(s, func(): return phase(s, unit) == "drive", 400) >= 0, "goes on")
	s.yard.room.enabled = false
	var off := Stock13.floor_off(s.yard.room)
	if check(off, "the Storage floor is switched off"):
		S.run(w, 1500)
		check(String(trip(s, unit).get("pause", "")).contains("switched off"), "said: %s" % str(trip(s, unit)))
		check_eq([int(s.rec.n), int(trip(s, unit).load)], [0, 30], "the load stays on the truck")
	s.yard.room.erase("enabled")
	check(until(s, func(): return int(s.rec.n) == 30, 3000) >= 0, "and then it is stored")
	_books(s, "books")
	check(id > 0, "")


func test_a_store_cleared_a_truck_lost_a_capture_and_a_dead_bunker() -> void:
	var s := yard_scene()
	var w: SimWorld = s.w
	var unit := truck(s)
	heap(s, 1, 100)
	s.rec.n = 200
	s.rec.made = int(s.rec.made) + 200
	do_cmd(w, 0, haul(s, unit))
	until(s, func(): return phase(s, unit) == "drive", 3000)
	for floor in s.b.understrike_floors:
		floor.get("vehicles", []).erase(unit)
	S.run(w, 6)
	check_eq([s.rec.trips, int(s.rec.lost)], [{}, 30], "the truck is lost with its 30")
	_books(s, "books")
	do_cmd(w, 0, S.cmd(s.b, "spoil13_auto", {"on": false}))
	check_eq(bool(s.rec.auto), false, "no automatic hauling")
	s.b.owner = 1
	S.run(w, 25)
	check_eq([page(s), int(s.rec.owner), int(s.rec.n)], [{}, 1, 200], "captured: it lies there for the new side")
	check_eq([bool(s.rec.auto), s.rec.trips, s.rec.rest, s.rec.fills], [true, {}, {}, {}], "which begins with its own orders, not with those of the old side")
	check_eq(int(Spoil13.page(w, 1, int(s.b.id)).stored), 200, "which sees it")
	s.b.owner = 0
	S.run(w, 25)
	s.yard.erase("room")
	S.run(w, 21)
	check_eq([int(s.rec.n), s.rec.wait, int(s.rec.lost)], [0, {}, 300], "no Storage floor: all of it goes up the lift")
	_books(s, "books")
	Spoil13.on_entrance_destroyed(w, s.b)
	check(not w.sys_state.spoil13.has(int(s.b.id)), "gone with the bunker")


func test_a_full_store_takes_no_more() -> void:
	var s := yard_scene()
	var w: SimWorld = s.w
	var unit := truck(s)
	heap(s, 1, 100)
	s.rec.n = C6.SPOIL_CAP - 40
	s.rec.made = int(s.rec.made) + C6.SPOIL_CAP - 40
	do_cmd(w, 0, haul(s, unit))
	var most := 0
	for i in 9000:
		w.step()
		most = maxi(most, int(s.rec.n))
		if String(trip(s, unit).get("pause", "")).contains("full of spoil"):
			break
	check_eq([int(s.rec.n), int(s.rec.lost), most], [C6.SPOIL_CAP, 0, C6.SPOIL_CAP], "filled to the brim, nothing lost: %s" % str(s.rec.trips))
	check_eq(page(s).note, Spoil13.FULL, "the page says what to do")
	_books(s, "books")
	s.rec.n = int(s.rec.n) - 60
	s.rec.used = 60
	check(until(s, func(): return phase(s, unit) == "drive", 800) >= 0, "room again: it goes on")


## A truck that finds no bay when its work is done stands on the only place of the Storage floor: it leaves as soon as a bay is free.
func test_a_truck_without_a_bay_leaves_the_store_when_one_is_free() -> void:
	var s := yard_scene(2)
	var w: SimWorld = s.w
	var unit := truck(s)
	var first: Dictionary = s.b.understrike_floors[0]
	var casks := [E.machine(w, s.b, first, "a_g13_cask")]
	heap(s, 0, 30)
	do_cmd(w, 0, haul(s, unit))
	check(until(s, func(): return phase(s, unit) == "dump", 3000) >= 0, "it tips its last load")
	casks.append(E.machine(w, s.b, first, "a_g13_cask"))
	S.run(w, 400)
	check(is_same(Finds13._stands_on(s.b, int(unit.id)), s.yard) and trip(s, unit).is_empty() and not unit.has("uorder"), "every bay is taken: it stays: %s" % str(unit.get("uorder", {})))
	first.vehicles.erase(casks[1])
	check(until(s, func(): return is_same(Finds13._stands_on(s.b, int(unit.id)), first) and not unit.has("uorder"), 1500) >= 0, "a bay is free: it parks there")


## What is on the way counts as stored: two trucks never bring more than the store takes.
func test_two_trucks_and_a_store_with_little_room() -> void:
	var s := yard_scene()
	var w: SimWorld = s.w
	var units := [truck(s, 0), truck(s, 1)]
	heap(s, 0, 100)
	heap(s, 1, 100)
	s.rec.n = C6.SPOIL_CAP - 40
	s.rec.made = int(s.rec.made) + C6.SPOIL_CAP - 40
	for unit in units:
		do_cmd(w, 0, haul(s, unit))
	var most := 0
	var both := false
	for i in 6000:
		w.step()
		var loads: Array = s.rec.trips.values().map(func(T): return int(T.load))
		both = both or loads.count(0) == 0 and loads.size() == 2
		most = maxi(most, int(s.rec.n) + loads.reduce(func(a, b): return a + b, 0))
		if int(s.rec.n) == C6.SPOIL_CAP:
			break
	check(both, "both were loaded at once")
	S.run(w, 400)
	check_eq([int(s.rec.n), most, int(s.rec.lost)], [C6.SPOIL_CAP, C6.SPOIL_CAP, 0], "30 and 10, never more than there is room for, nothing lost: %s" % str(s.rec.trips))
	check_eq((s.rec.wait as Dictionary).values().reduce(func(a, b): return a + b, 0), 160, "the rest waits on its floors")
	_books(s, "books")


# ---------------------------------------------------------------- random matches and saves
func _random_move(s: Dictionary, rng: RandomNumberGenerator, units: Array) -> void:
	var w: SimWorld = s.w
	var floors: Array = s.b.understrike_floors
	var floor: Dictionary = floors[rng.randi_range(0, floors.size() - 1)]
	var unit: Dictionary = units[rng.randi_range(0, units.size() - 1)]
	match rng.randi_range(0, 11):
		0, 1:
			Spoil13.made(w, s.b, int(floor.id), rng.randi_range(1, 60))
		2:
			w.submit(haul(s, unit))
		3:
			w.submit(haul(s, unit, {"floor_id": int(floor.id)}))
		4:
			w.submit(haul(s, unit, {"on": false}))
		5:
			w.submit(haul(s, unit, {"find_id": int(s.find.id)}))
		6:
			w.submit(S.cmd(s.b, "spoil13_auto", {"on": rng.randi_range(0, 2) > 0}))
		7:
			w.submit({"type": "understrike_order", "issuer": 0, "building_id": int(s.b.id), "floor_id": int(floor.id), "order": "move", "bunker_unit_ids": [int(unit.id)],
				"target_x": rng.randf_range(2.0, 18.0), "target_y": rng.randf_range(1.0, 14.0)})
		8:
			if floor.has("raid"):
				floor.erase("raid")
			else:
				floor.raid = {"owner": 1, "strength": 1, "pressure": 0, "approach": s.b.cell, "opens_at": w.tick + 100000}
		9:
			for one in floors:
				one.erase("raid")
		10:
			Spoil13.use(w, s.b, Spoil13.saves(w, s.b, rng.randi_range(1, 40)))
		11:
			if rng.randi_range(0, 5) == 0 and String(s.yard.room.get("full13", "")) != "":
				s.yard.room.erase("full13")
			else:
				s.yard.room.full13 = "storage"


## A match of random orders, raids and digging; the books at every tick; a loaded save goes on exactly like the match.
func _random_match(seed_value: int) -> void:
	var s := yard_scene(4)
	var w: SimWorld = s.w
	var sound := S.sound_floor(w, s.b)
	s.find = E.opened(w, s.b, sound, "cavern") if sound != s.yard else {"id": -1}
	var units := [truck(s, 0), truck(s, 1), truck(s, 0)]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var bad: Array[String] = []
	var stored := 0
	var twin: SimWorld
	for i in 9000:
		if i % 90 == 0:
			_random_move(s, rng, units)
		w.step()
		bad = Spoil13.check(w)
		stored = maxi(stored, int(s.rec.n))
		if not bad.is_empty():
			bad.append("tick %d of seed %d: %s" % [i, seed_value, str(s.rec)])
			break
		if i % 1530 == 1:   # between two moves: the match and its save side by side
			twin = S.reloaded(w)
			check_eq(twin.state_hash(), w.state_hash(), "loaded as saved")
		elif i % 1530 == 81:
			S.run(twin, 80)
			check_eq(twin.state_hash(), w.state_hash(), "the save goes on like the match, tick %d" % i)
	check_eq(bad, NONE, "seed %d" % seed_value)
	check(stored >= 30 and int(s.rec.made) > 300, "something happened: %d stored, %s" % [stored, str(s.rec)])


func test_a_random_match_keeps_the_books_and_its_saves_one() -> void:
	_random_match(11)


func test_a_random_match_keeps_the_books_and_its_saves_two() -> void:
	_random_match(12)


func test_a_random_match_keeps_the_books_and_its_saves_three() -> void:
	_random_match(13)


func test_a_save_in_every_phase_goes_on_exactly() -> void:
	var s := yard_scene()
	var w: SimWorld = s.w
	var unit := truck(s)
	heap(s, 1, 60)
	do_cmd(w, 0, haul(s, unit))
	for p in ["back", "load", "drive", "dump"]:
		if not check(until(s, func(): return phase(s, unit) == p, 3000) >= 0, p):
			return
		S.run(w, 3)
		var twin := S.reloaded(w)
		var copy := S.reloaded(w)
		for one in [w, twin]:
			S.run(one, 60)
		check_eq(twin.state_hash(), w.state_hash(), "saved in %s" % p)
		check_eq(Spoil13.check(copy), NONE, "its books")
	var old: Dictionary = bytes_to_var(var_to_bytes(w.to_dict()))
	old.sys_state.erase("spoil13")
	var before := SimWorld.from_dict(old)   # a save of slice 6 without the spoil
	check_eq(before.sys_state.spoil13, {}, "it is completed with no spoil anywhere")
	var p := Spoil13.page(before, 0, int(s.b.id))
	check_eq([p.yard, p.capacity, p.auto, p.stored, p.made, p.used, p.lost, p.heaps, p.trips, p.fills], [true, C6.SPOIL_CAP, true, 0, 0, 0, 0, [], {}, []], "the page of a Storage floor nothing was brought to")
	check_eq(p.trucks.map(func(t): return [int(t.id), bool(t.rest)]), [[int(unit.id), false]], "its truck, free for work")
	Spoil13.made(before, before.entities[int(s.b.id)], int(s.b.understrike_floors[1].id), 60)
	S.run(before, 2500)
	p = Spoil13.page(before, 0, int(s.b.id))
	check_eq([p.stored, p.made, p.lost, Spoil13.check(before)], [60, 60, 0, NONE], "and it is hauled as ever")


# ---------------------------------------------------------------- cost
func test_hauling_costs_next_to_nothing() -> void:
	var s := yard_scene(12)
	var w: SimWorld = s.w
	for i in 8:
		truck(s, i)
	for i in 11:
		heap(s, i, 120)
	S.run(w, 600)
	check(s.rec.trips.size() >= 6, "%d trucks at work" % s.rec.trips.size())
	var best := 1 << 40
	for batch in 6:
		var t0 := Time.get_ticks_usec()
		for i in 100:
			w.tick += 1
			Spoil13.tick(w)
		best = mini(best, Time.get_ticks_usec() - t0)
	print("    spoil13, %d trucks: %.1f us a tick" % [s.rec.trips.size(), best / 100.0])
	check(best / 100.0 < 200.0, "under 0.2 ms: %.1f us" % (best / 100.0))
