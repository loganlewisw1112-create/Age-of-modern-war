extends "res://tests/test_base.gd"
## G13 slice 3 POP-03 and FCT-S3: the civilian flag, the policies and their trade-offs, and who may give these orders.

const Xeno = preload("res://sim/xeno12.gd")
const C3 = preload("res://sim/systems/content13_s3.gd")
const Power13 = preload("res://sim/systems/power13.gd")
const People13 = preload("res://sim/systems/people13.gd")
const Life13 = preload("res://sim/systems/life13.gd")
const Gov13 = preload("res://sim/systems/gov13.gd")
const Evac13 = preload("res://sim/systems/evac13.gd")
const U = preload("res://sim/systems/understrike11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const SaveSystem = preload("res://sim/save_system.gd")

const ON := {"network13": true, "civil13": true, "land": true}


func _entrance(w: SimWorld, fid: int) -> Dictionary:
	w.factions[fid].stage = 8
	var hq: Dictionary = w.buildings_of(fid, "hq")[0]
	for ring in [4, 6, 8, 10, 12]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if Construction.placement_error(w, fid, U.ENTRANCE, cell).is_empty():
				return w.entities[w.spawn_building(U.ENTRANCE, fid, cell, true)]
	return {}


func _fit(w: SimWorld, b: Dictionary, rooms: Array) -> void:
	for i in rooms.size():
		while (b.understrike_floors as Array).size() <= i:
			b.understrike_floors.append(U._new_floor(w, b, b.understrike_floors.size() + 1, "soft rock"))
		if String(rooms[i]) != "":
			b.understrike_floors[i].room = {"id": w._new_id(), "type": String(rooms[i]), "remaining_ticks": 0}


func _pstep(w: SimWorld, n: int = 1) -> void:
	for i in n:
		w.tick = (w.tick / C3.PEOPLE_TICKS + 1) * C3.PEOPLE_TICKS
		Power13.tick(w)
		People13.tick(w)


func _made(rooms: Array) -> Array:
	var w := make_world(ON.duplicate())
	var b := _entrance(w, 0)
	_fit(w, b, rooms)
	w.factions[0].power_prod = 1000
	w.factions[0].power_use = 0
	w.sys_state.food12.sides[0].food = 100000
	_pstep(w)
	return [w, b]


func _order(w: SimWorld, fid: int, cmd: Dictionary) -> String:
	return rejected_reason(do_cmd(w, fid, cmd))


func _policy(w: SimWorld, b: Dictionary, policy: String, value: String, scope := "bunker") -> String:
	return _order(w, 0, {"type": "gov13_set", "scope": scope, "bunker_id": b.id, "policy": policy, "value": value})


func test_every_policy_reads_what_it_gives_and_costs() -> void:
	var m := _made([""])
	var page := Gov13.page(m[0], 0, int(m[1].id))
	check_eq((page.policies as Array).size(), C3.POLICIES.size(), "all policies")
	for row in page.policies:
		check(row.options.size() >= 2 and row.from == "default", "%s: two settings, default in force" % row.name)
		for o in row.options:
			check(o.gives != "" and o.costs != "", "%s %s says both sides" % [row.name, o.name])
	check_eq(Gov13.page(m[0], 1, int(m[1].id)), {}, "not the other side's")


func test_bunker_value_wins_over_the_network_value() -> void:
	var m := _made([""])
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	check_eq(_policy(w, b, "rations", "short", "network"), "", "network order")
	check_eq(Gov13.value(w, int(b.id), "rations"), "short", "network value in force")
	check_eq(_policy(w, b, "rations", "generous"), "", "bunker order")
	check_eq(Gov13.value(w, int(b.id), "rations"), "generous", "bunker wins")
	check_eq(_policy(w, b, "rations", ""), "", "given back")
	check_eq(Gov13.value(w, int(b.id), "rations"), "short", "network again")
	check_eq(_policy(w, b, "rations", "normal", "network"), "", "the default")
	check(not w.sys_state.gov13.net.has(0) and w.sys_state.gov13.bunkers.is_empty(), "no default is stored")


func test_rations_and_shifts_trade() -> void:
	var out := {}
	for case in [["normal", "normal"], ["short", "normal"], ["generous", "normal"], ["normal", "long"]]:
		var m := _made(["water_plant", "power", ""])
		var w: SimWorld = m[0]
		var b: Dictionary = m[1]
		Xeno.place_arrive(w.sys_state.people13[int(b.id)], "adult", "idle", 100)
		_policy(w, b, "rations", case[0])
		_policy(w, b, "shifts", case[1])
		var rec: Dictionary = w.sys_state.life13[int(b.id)]
		_pstep(w)
		var eaten := int(rec.used.food)
		var made := int(rec.made.water)
		for i in 10:
			rec.morale = 50
			rec.sick = 0
			Life13._put_stock(w, b, "water", -Life13.level(w, b, "water"))
			_pstep(w)
		out["%s/%s" % case] = [int(rec.used.food) - eaten, int(rec.made.water) - made, int(rec.parts.get("policy", 0))]
	var plain: Array = out["normal/normal"]
	check(out["short/normal"][0] < plain[0] and out["short/normal"][2] == plain[2] - 12, "short: less eaten, lower morale: %s" % str(out))
	check(out["generous/normal"][0] > plain[0] and out["generous/normal"][2] == plain[2] + 8, "generous: more eaten, higher morale: %s" % str(out))
	check(out["normal/long"][1] > plain[1] and out["normal/long"][2] == plain[2] - 15, "long shifts: more water, lower morale: %s" % str(out))


func test_civilian_bunker_trains_no_soldiers() -> void:
	var m := _made(["barracks"])
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	w.factions[0].credits = 100000
	var recipe := ""
	for item in Content.building(U.ENTRANCE).get("produces", []):
		if recipe == "" and not SimWorld.Production._workshop_recipe(String(item)) \
				and _order(w, 0, {"type": "queue_unit", "building_id": b.id, "item": item}) == "":
			recipe = String(item)
	check(recipe != "", "an ordinary bunker trains")
	check_eq(_order(w, 0, {"type": "civil13_set", "bunker_id": b.id, "on": true}), "", "civilian")
	check_eq(SimWorld.Production._step_head(w, b, Content.building(U.ENTRANCE)), "CIVILIAN", "what was queued waits")
	check_eq(_order(w, 0, {"type": "queue_unit", "building_id": b.id, "item": recipe}), C3.CIVILIAN_REFUSAL, "no new training")
	check_eq(_order(w, 0, {"type": "civil13_set", "bunker_id": b.id, "on": false}), "", "back")
	check_eq(_order(w, 0, {"type": "queue_unit", "building_id": b.id, "item": recipe}), "", "trains again")


func test_refusals_give_a_plain_reason() -> void:
	var m := _made([""])
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	check_eq(_policy(w, b, "taxes", "high"), "There is no such policy.", "unknown policy")
	check_eq(_policy(w, b, "rations", "feast"), "That policy has no such setting.", "unknown value")
	check_eq(_policy(w, b, "rations", "short", "world"), "This order is not valid.", "unknown scope")
	check_eq(_order(w, 0, {"type": "gov13_set", "scope": "bunker", "bunker_id": "x", "policy": "rations", "value": "short"}),
		"This order is not valid.", "bad id")
	check(not w.sys_state.has("gov13"), "nothing was stored")


# ---------------------------------------------------------------- FCT-S3: one test per way
const NOT_HUMAN_A := "Only Modern Human bunkers can do this."


func _orders(b: Dictionary) -> Array:
	return [{"type": "gov13_set", "scope": "bunker", "bunker_id": b.id, "policy": "rations", "value": "short"},
		{"type": "evac13_start", "from": b.id, "to": b.id, "count": "all"}, {"type": "evac13_stop", "from": b.id}]


## Every order refused for side fid with this reason, and no slice 3 state made.
func _refused(w: SimWorld, fid: int, b: Dictionary, reason: String, how: String) -> void:
	for cmd in _orders(b):
		check_eq(_order(w, fid, cmd), reason, "%s: %s" % [how, cmd.type])
	check(not w.sys_state.has("gov13") and not w.sys_state.has("evac13"), how + ": no state")


func test_fct_by_command() -> void:
	var m := _made([""])
	var w: SimWorld = m[0]
	for def in ["human_b", "machine", "shadow", "vhessar", "unbound"]:
		w.factions[1].faction_def = def
		_refused(w, 1, m[1], NOT_HUMAN_A, def)


func test_fct_by_capture() -> void:
	var m := _made([""])
	var w: SimWorld = m[0]
	var b: Dictionary = m[1]
	w.factions[1].faction_def = "machine"
	b.owner = 1
	_refused(w, 1, b, NOT_HUMAN_A, "captor")
	_refused(w, 0, b, "Select a bunker entrance you control.", "old owner")
	var held := var_to_bytes([w.sys_state.people13, w.sys_state.life13])
	_pstep(w, 60)
	check_eq(var_to_bytes([w.sys_state.people13, w.sys_state.life13]), held, "the captor runs nothing")


func test_fct_by_editor() -> void:
	var m := _made([""])
	var w: SimWorld = m[0]
	var theirs: Dictionary = _entrance(w, 0)
	w.factions[1].faction_def = "machine"
	theirs.owner = 1   # placed for them, as the editor gives a building to a side
	_fit(w, theirs, ["water_plant", "residential"])
	_pstep(w, 3)
	check(not w.sys_state.people13.has(int(theirs.id)), "no residents run there")
	_refused(w, 1, theirs, NOT_HUMAN_A, "editor bunker")


func test_fct_by_old_save() -> void:
	var w := make_world({"network13": true})   # a match saved before civil13: none of its state
	var b := _entrance(w, 0)
	var path := "user://gov13-old.sav"
	check_eq(SaveSystem.save(w, path), "", "save")
	w = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	b = w.entities[int(b.id)]
	_refused(w, 0, b, "Civilian rules are not part of this match.", "old save")


func test_fct_by_difficulty() -> void:
	for level in ["easy", "normal", "hard", "brutal"]:
		if not Content.rules().ai_difficulties.has(level):
			continue
		var w := make_world(ON.merged({"ai_difficulty": level}))
		var b := _entrance(w, 0)
		w.factions[1].faction_def = "machine"
		_refused(w, 1, b, NOT_HUMAN_A, level)
