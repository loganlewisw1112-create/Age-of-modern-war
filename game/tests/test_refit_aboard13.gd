extends "res://tests/wing13_base.gd"
## G13 slice 7 (review s7-rev1): a vehicle that is being refitted is taken aboard by nothing that drives or flies out of the bunker: its price would be
## lost and its mark would stay for ever.

const Companies := preload("res://sim/systems/companies.gd")
const PLATES := {"drive": "engine"}


func _shop7() -> SimWorld:
	var w := _air_world({"design13": true})
	w.factions[0].stock.salvage = 50000
	return w


func _start(w: SimWorld, e: Dictionary, u: Dictionary) -> void:
	_ok(w, {"type": "retrofit13_order", "issuer": 0, "building_id": int(e.id), "vehicle_id": int(u.id), "packs": PLATES}, "refit")
	_run(w, 60, func(): return _phase(w, u) == "work")
	check_eq(_phase(w, u), "work", "at work")


func _phase(w: SimWorld, u: Dictionary) -> String:
	return String(w.sys_state.get("retrofit13", {}).get("jobs", {}).get(int(u.id), {}).get("phase", ""))


func test_an_aircraft_does_not_take_it() -> void:
	var w := _shop7()
	var e := _base(w)
	var c := _craft(w, e, G)
	_ok(w, _to(c, "air_setup", {"setup": "vehicle"}), "cabin")
	var u := _park(w, e, "a_recon_car")
	_run(w, 600, func(): return int(c.get("hold", 0)) == 0)
	var cmd := _to(c, "air_load", {"vehicle_id": int(u.id)})
	check_eq(w.preview_command(cmd), "", "before the refit it can board")
	_start(w, e, u)
	var why := "The %s is being refitted. Cancel the refit first." % Content.unit("a_recon_car").name
	check_eq(w.preview_command(cmd), why, "the button says why")
	check_eq(rejected_reason(do_cmd(w, 0, cmd)), why, "refused")
	check(not AirWing13._boarding(w, c, cmd).any(func(p): return p[0] == u), "nor is it on the list")
	check((c.unit.get("cargo", []) as Array).is_empty() and _phase(w, u) == "work" and u.has("refit13"), "it stays at work")
	_run(w, 3000, func(): return not u.has("refit13"))
	check(not u.has("refit13") and not SimWorld.Design13.packs_of(u).is_empty(), "finished with its package")
	check_eq(rejected_reason(do_cmd(w, 0, cmd)), "", "then it boards")


func test_a_carrier_that_drives_out_leaves_it() -> void:
	for busy in [false, true]:
		var w := _shop7()
		var e: Dictionary = _bunkers(w, 1)[0]
		var floor: Dictionary = e.understrike_floors[0]
		var big := _park(w, e, "a_mb_ironclad")
		var u := _park(w, e, "a_recon_car")
		_run(w, 3)
		for r in range(6, 20):
			for cell in Construction.ring_cells(e.cell, int(e.size), r):
				if floor.get("surface_exit", Vector2i(-1, -1)) == Vector2i(-1, -1) and Construction.placement_error(w, 0, "generator", cell) == "":
					floor.surface_exit = cell
		floor.exit_clearance = 2
		if busy:
			_start(w, e, u)
		_ok(w, _cmd("understrike_emerge_vehicle", e, {"floor_id": int(floor.id), "vehicle_id": int(big.id)}), "drive out")
		_run(w, 40)
		check(w.entities.has(int(big.id)), "the carrier is outside")
		check_eq((floor.vehicles as Array).has(u), busy, "at work it stays, otherwise it goes along")
		check_eq((big.get("cargo", []) as Array).size(), 0 if busy else 1, "aboard")
		check_eq(_phase(w, u), "work" if busy else "", "its job goes on")


## A company vehicle that dies on a bunker floor is counted at once, in the running match as in the loaded one.
func test_a_death_below_is_counted_at_once() -> void:
	var w := _shop7()
	var e: Dictionary = _bunkers(w, 1)[0]
	var cid := Companies.spawn_company_at(w, 0, {"name": "T", "slots": [{"def": "ifv", "count": 3}]}, "company", e.cell + Vector2i(10, 0), Vector2(e.cell) + Vector2(13, 3))
	var c: Dictionary = w.sys_state.companies.companies[cid]
	var ids: Array = Companies.units_of(w, c).filter(func(i): return String(w.entities[i].def) == "ifv")
	var u: Dictionary = w.entities[ids[0]]
	u.order = {"type": "idle"}
	w.entities.erase(ids[0])
	e.understrike_floors[0].vehicles.append(u)
	Understrike.Transport._invalidate(w)
	w.cache.erase("transport")
	Understrike._track(w, e)
	_run(w, 20)
	check_eq(int(c.losses), 0, "alive below")
	e.understrike_floors[0].vehicles.erase(u)   # as Command13.hurt does it in a raid
	w.factions[0].stats.lost += 1
	Understrike._track(w, e)
	var twin := SimWorld.from_dict(w.to_dict().duplicate(true))
	for i in 3:
		w.step()
		twin.step()
	check_eq(int(c.losses), 1, "counted")
	check_eq(twin.state_hash(), w.state_hash(), "the loaded match goes on as the running one")
