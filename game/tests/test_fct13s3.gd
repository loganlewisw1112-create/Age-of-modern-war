extends "res://tests/test_base.gd"
## G13 slice 3 FCT-S3: one table of every order of the slice against every side that may not give it.

const C3 = preload("res://sim/systems/content13_s3.gd")
const Power13 = preload("res://sim/systems/power13.gd")
const People13 = preload("res://sim/systems/people13.gd")
const Life13 = preload("res://sim/systems/life13.gd")
const Gov13 = preload("res://sim/systems/gov13.gd")
const Evac13 = preload("res://sim/systems/evac13.gd")
const Supply13 = preload("res://sim/systems/supply13.gd")
const Day13 = preload("res://sim/systems/day13.gd")
const U = preload("res://sim/systems/understrike11.gd")
const Construction = preload("res://sim/systems/construction.gd")

const SIDES := ["human_b", "machine", "shadow", "vhessar", "unbound"]
const ORDERS := ["civil13_set", "civil13_job", "gov13_set", "evac13_start", "evac13_stop"]
const CIVIL_OFF := "Civilian rules are not part of this match."
const NOT_A := "Only Modern Human bunkers can do this."
const SIDE_GATE := "Excavation requires Stage 8 Modern Human engineering."


func _entrance(w: SimWorld, owner_side: int) -> Dictionary:
	var fid := 0   # placed for side 0, then handed over (as the editor gives a building to a side)
	w.factions[fid].stage = 8
	w.factions[fid].credits = 100000
	var hq: Dictionary = w.buildings_of(fid, "hq")[0]
	for ring in [4, 6, 8, 10, 12]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if Construction.placement_error(w, fid, U.ENTRANCE, cell).is_empty():
				var b: Dictionary = w.entities[w.spawn_building(U.ENTRANCE, fid, cell, true)]
				b.owner = owner_side
				return b
	return {}


## Floor 1 bare, floor 2 a Water Plant (as if a Human A had built it before the side changed hands).
func _fit(w: SimWorld, b: Dictionary) -> void:
	while (b.understrike_floors as Array).size() < 2:
		b.understrike_floors.append(U._new_floor(w, b, b.understrike_floors.size() + 1, "soft rock"))
	b.understrike_floors[1].room = {"id": w._new_id(), "type": "water_plant", "remaining_ticks": 0}


## Every order of the slice for this bunker: [name, command].
func _orders(b: Dictionary) -> Array:
	var bare := int(b.understrike_floors[0].id)
	var plant := int(b.understrike_floors[1].id)
	var out := [
		["civil13_set", {"type": "civil13_set", "bunker_id": b.id, "on": true}],
		["civil13_job", {"type": "civil13_job", "bunker_id": b.id, "resident_id": 1, "job": ""}],
		["gov13_set", {"type": "gov13_set", "scope": "bunker", "bunker_id": b.id, "policy": "rations", "value": "short"}],
		["gov13_network", {"type": "gov13_set", "scope": "network", "bunker_id": b.id, "policy": "rations", "value": "short"}],
		["evac13_start", {"type": "evac13_start", "from": b.id, "to": b.id, "count": "all"}],
		["evac13_stop", {"type": "evac13_stop", "from": b.id}],
		["switch", {"type": "understrike_toggle_utility", "building_id": b.id, "floor_id": plant}],
		["clinic", {"type": "understrike_plan", "building_id": b.id, "floor_id": bare, "kind": "wing", "template": "clinic", "x": -4, "y": 2}],
	]
	for type in C3.FLOORS:
		out.append(["build " + type, {"type": "understrike_build_room", "building_id": b.id, "floor_id": bare, "room": type}])
	return out


func _check_table(w: SimWorld, fid: int, b: Dictionary, how: String, civil_on: bool) -> void:
	var rooms := var_to_bytes(b.understrike_floors)
	for row in _orders(b):
		var name := String(row[0])
		var want: String = NOT_A if civil_on else CIVIL_OFF
		if civil_on and (name == "switch" or name.begins_with("build ")):
			want = SIDE_GATE   # the bunker orders of any other side stop at the G11 gate, before slice 3 is asked
		elif name == "switch":
			want = "Select a completed utility module."
		elif name == "clinic":
			want = "Choose a wing."
		elif name.begins_with("build "):
			want = "Civilian floors are not part of this match."
		var cmd: Dictionary = (row[1] as Dictionary).duplicate()
		check_eq(rejected_reason(do_cmd(w, fid, cmd)), want, "%s: %s" % [how, name])
	check_eq(var_to_bytes(b.understrike_floors), rooms, how + ": the floors are untouched")
	for key in ["gov13", "evac13"]:
		check(not w.sys_state.has(key), "%s: no %s state" % [how, key])
	var id := int(b.id)
	check(Life13.floors_page(w, fid, id, int(b.understrike_floors[0].id)).is_empty(), how + ": nothing offered to build")
	for page in [Life13.page(w, fid, id), Life13.services(w, fid, id), Gov13.page(w, fid, id), Evac13.page(w, fid, id),
			Supply13.page(w, fid, id), People13.page(w, fid, id), Power13.page(w, fid, id), Day13.floor_view(w, fid, id, int(b.understrike_floors[1].id))]:
		check(page.is_empty(), "%s: no page %s" % [how, str(page).left(80)])



func test_every_order_is_refused_for_every_other_side() -> void:
	for def in SIDES:
		var w := make_world({"network13": true, "civil13": true, "land": true})
		w.factions[1].faction_def = def
		var b := _entrance(w, 1)
		_fit(w, b)
		w.run_ticks(C3.PEOPLE_TICKS)
		check(not w.sys_state.people13.has(int(b.id)), def + ": no residents")
		_check_table(w, 1, b, def, true)


func test_every_order_is_refused_with_civil13_or_g13_off() -> void:
	for cfg in [{"network13": true, "land": true}, {"land": true}]:
		var w := make_world(cfg.duplicate())
		var b := _entrance(w, 0)
		_fit(w, b)
		w.step()
		check(not w.sys_state.has("people13") and not w.sys_state.has("life13"), "no state: %s" % str(cfg))
		_check_table(w, 0, b, str(cfg), false)


func test_the_other_sides_ai_runs_in_a_civil_match() -> void:
	for def in SIDES:
		var w := make_world({"network13": true, "civil13": true, "land": true}, true)
		w.factions[1].faction_def = def
		var refused: Array = []
		for i in 2000:
			w.step()
			for e in w.events:
				if e.type == "CommandRejected" and String(e.get("reason", "")) in [NOT_A, CIVIL_OFF]:
					refused.append(e)
		check(refused.is_empty(), "%s: the AI gives no slice 3 order: %s" % [def, str(refused.slice(0, 2))])
		check(w.sys_state.get("people13", {}).keys().all(func(id): return int(w.entities[id].owner) == 0), def + ": no residents")


## FCT-S3 (scope rule 2): the editor's cheats and every difficulty let no other side past the same table.
func test_instant_build_unlimited_and_difficulty_change_nothing() -> void:
	Content.load_all()
	var difficulties: Array = Content.rules().ai_difficulties.keys()
	difficulties.sort()
	for difficulty in difficulties:
		var sides: Array = SimWorld.default_config().sides.duplicate(true)
		sides[1].ai = false
		sides[0].unlimited = true
		var w := make_world({"network13": true, "civil13": true, "land": true, "instant_build": true, "ai_difficulty": difficulty, "sides": sides})
		var b := _entrance(w, 0)
		_fit(w, b)
		w.factions[0].faction_def = "machine"
		w.run_ticks(C3.PEOPLE_TICKS)
		check(not w.sys_state.get("people13", {}).has(int(b.id)), "%s: no residents" % difficulty)
		_check_table(w, 0, b, "%s with cheats" % difficulty, true)
