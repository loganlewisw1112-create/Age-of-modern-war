extends "res://tests/test_base.gd"
## Shared fixture of the slice 4 tests (test_rail13, test_hub13, test_freight_lift13, test_fct13s4, test_save13s4): grass, Stage 10, practice bunkers of side 0
## with a workshop on B1, power on B2, Storage on B3, open links without a surface route, stations on B1. count_check and Stock13.check after every tick.

const Understrike = preload("res://sim/systems/understrike11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Links13 = preload("res://sim/systems/links13.gd")
const Trips13 = preload("res://sim/systems/trips13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const Freight13 = preload("res://sim/systems/freight13.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Rail13 = preload("res://sim/systems/rail13.gd")
const Trains13 = preload("res://sim/systems/trains13.gd")
const Lift13 = preload("res://sim/systems/lift13.gd")
const C4 = preload("res://sim/systems/content13_s4.gd")

const FREIGHT := ["engine", "freight"]
const MOTORAIL := ["engine", "vehicle", "vehicle"]

var first_error := ""


func _world(overrides := {}) -> SimWorld:
	first_error = ""
	Freight13.fake_trips = null
	var w := make_world({"network13": true, "rail13": true, "seed": 1}.merged(overrides, true))
	for i in int(w.map.w) * int(w.map.h):
		w.map.terrain[i] = Terrain.GRASS
	w.factions[0].stage = 10
	w.factions[0].credits = 50000
	for key in ["ore", "timber"]:
		w.factions[0].stock[key] = 50000
	return w


func _bunker(w: SimWorld, cell: Vector2i, owner := 0) -> Dictionary:
	var e: Dictionary = w.entities[w.spawn_building(Understrike.ENTRANCE, owner, cell, true)]
	Understrike.setup_practice(w, e)
	e.understrike_floors[1].room = {"id": w._new_id(), "type": "power", "remaining_ticks": 0}
	e.understrike_floors[2].room = {"id": w._new_id(), "type": "storage", "remaining_ticks": 0}
	for floor in e.understrike_floors:
		floor.vehicles = []
	return e


func _bunkers(w: SimWorld, n: int) -> Array:
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	var out: Array = []
	for ring in range(4, 40, 2):
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if out.size() >= n or not Construction.placement_error(w, 0, Understrike.ENTRANCE, cell).is_empty():
				continue
			if out.all(func(o): return absi(cell.x - o.cell.x) + absi(cell.y - o.cell.y) >= 9):
				out.append(_bunker(w, cell))
	check_eq(out.size(), n, "%d bunkers placed" % n)
	return out


func _portal(w: SimWorld, e: Dictionary) -> int:
	var net: Dictionary = w.sys_state.network13
	for pid in net.portals:
		if int(net.portals[pid].bunker) == int(e.id) and int(net.portals[pid].link) < 0:
			return int(pid)
	for floor in e.understrike_floors:
		var pid := Links13.build_portal_now(w, e, floor, 3)
		if pid >= 0:
			return pid
	return -1


## An open link; `track`: whole rail in it.
func _link(w: SimWorld, a: Dictionary, b: Dictionary, length := 20, track := true) -> int:
	var net: Dictionary = w.sys_state.network13
	var pa := _portal(w, a)
	var pb := _portal(w, b)
	if not check(pa >= 0 and pb >= 0, "a free portal at both ends"):
		return -1
	var lid := w._new_id()
	var cells: Array = []
	for i in length + 1:
		cells.append(Vector2i(i, 0))
	net.links[lid] = {"id": lid, "owner": 0, "a": mini(pa, pb), "b": maxi(pa, pb), "route": cells, "length": length, "state": "open", "hp": 800, "max_hp": 800, "lined": false}
	net.portals[pa].link = lid
	net.portals[pb].link = lid
	if track:
		_track(w, lid)
	return lid


func _track(w: SimWorld, lid: int) -> Dictionary:
	var link: Dictionary = w.sys_state.network13.links[lid]
	var ends := Rail13._ends(w, link)
	Rail13._lay(w, lid, int(ends[0]), "rail")
	var t: Dictionary = w.sys_state.rail13.tracks[lid]
	t.done = int(link.length)
	t.laying = false
	return t


func _station(w: SimWorld, e: Dictionary, floor := 0) -> Dictionary:
	check(Rail13.build_station_now(w, e, e.understrike_floors[floor]), "a station fits on B%d" % (floor + 1))
	return w.sys_state.rail13.stations.get(int(e.id), {})


func _train(w: SimWorld, e: Dictionary, cars: Array) -> Dictionary:
	return w.sys_state.rail13.trains[Trains13.add(w, w.sys_state.rail13.stations[int(e.id)], cars)]


func _hub(w: SimWorld, e: Dictionary) -> void:
	e.understrike_floors.append(Understrike._new_floor(w, e, 4, Understrike.rock_at(w, e.cell, 4)))
	Rail13.build_hub_now(w, e, e.understrike_floors[-1])


func _park(w: SimWorld, e: Dictionary, def: String, floor := 0) -> Dictionary:
	var unit := Understrike.park_practice_vehicle(w, e, e.understrike_floors[floor], def)
	check(not unit.is_empty(), "%s parked on B%d" % [def, floor + 1])
	return unit


func _fill(w: SimWorld, e: Dictionary, key: String, n: int) -> void:
	w.factions[int(e.owner)].stock[key] = int(w.factions[int(e.owner)].stock.get(key, 0)) + n
	check_eq(Stock13.put(w, e, key, n), n, "%d %s stored" % [n, key])


func _cmd(type: String, e: Dictionary, extra := {}) -> Dictionary:
	return {"type": type, "issuer": 0, ("building_id" if type.begins_with("network13") or type.begins_with("understrike") else "bunker_id"): int(e.id)}.merged(extra, true)


func _ok(w: SimWorld, cmd: Dictionary, what: String) -> bool:
	if not check_eq(w.preview_command(cmd), "", what):
		return false
	return check_eq(rejected_reason(do_cmd(w, int(cmd.issuer), cmd)), "", what + " applied")


func _run(w: SimWorld, n: int, done := Callable()) -> Array:
	var evs: Array = []
	for i in n:
		w.step()
		evs.append_array(w.events)
		_check_books(w)
		if done.is_valid() and done.call():
			break
	return evs


func _check_books(w: SimWorld) -> void:
	if first_error == "":
		var errs := Network13.count_check(w)
		errs.append_array(Stock13.check(w))
		if not errs.is_empty():
			first_error = "tick %d: %s" % [w.tick, errs[0]]


func _books_ok() -> void:
	check_eq(first_error, "", "every unit, bay and good counted once on every tick")


func _count(evs: Array, type: String) -> int:
	return evs.filter(func(ev): return String(ev.type) == type).size()


func _on_floor(e: Dictionary, id: int) -> int:
	var unit := Floor11.find_unit(e, id)
	return -1 if unit.is_empty() else Floor11.floor_index(e, int(Floor11.floor_of(e, unit).get("id", -1)))
