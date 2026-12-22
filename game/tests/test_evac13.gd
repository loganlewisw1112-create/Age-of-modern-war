extends "res://tests/test_base.gd"
## G13 slice 3 POP-05: evacuation over a link: groups, books, a cut route, refusals, and a save in the middle.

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


const Replay12 = preload("res://sim/replay12.gd")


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


func _order(w: SimWorld, fid: int, cmd: Dictionary) -> String:
	return rejected_reason(do_cmd(w, fid, cmd))


## The practice civil match: two linked bunkers, the second civilian and full of floors. [world, civil, other]
func _linked(extra: int = 200) -> Array:
	var w := make_world(ON.merged({"practice13": true, "practice13_s3": true}))
	w.step()   # the neighbour is founded on the first tick
	var ids: Array = w.sys_state.network13.bunkers.keys()
	ids.sort()
	var a: Dictionary = w.entities[ids[1]]
	var b: Dictionary = w.entities[ids[0]]
	w.sys_state.food12.sides[0].food = 100000
	Xeno.place_arrive(w.sys_state.people13[int(a.id)], "adult", "idle", extra)
	return [w, a, b]


func _everyone(w: SimWorld) -> Array:
	var out: Array = []
	for id in w.sys_state.people13:
		var p: Dictionary = w.sys_state.people13[id]
		for k in p.cohorts:
			out.append_array(p.cohorts[k])
	out.sort()
	return out


func _evac(w: SimWorld, from: Dictionary, to: Dictionary, count: Variant = "all") -> String:
	return _order(w, 0, {"type": "evac13_start", "from": from.id, "to": to.id, "count": count})


func test_residents_move_in_groups_with_identity_and_books() -> void:
	var m := _linked()
	var w: SimWorld = m[0]
	var a: Dictionary = m[1]
	var b: Dictionary = m[2]
	var from: Dictionary = w.sys_state.people13[int(a.id)]
	var to: Dictionary = w.sys_state.people13[int(b.id)]
	var everyone := _everyone(w)
	var born := int(from.born) + int(to.born)
	var died := int(from.died) + int(to.died)
	var children := Xeno.band_total(from, "child")
	var one: int = from.cohorts.values()[0].back()
	var name_was := People13.resident_name(one)
	var total := Xeno.place_total(from)
	from.health = 60
	check_eq(_evac(w, a, b), "", "ordered")
	w.run_ticks(C3.EVAC_TICKS)
	var first := int(Evac13.page(w, 0, int(a.id)).get("moved", 0))
	check_eq(first, C3.EVAC_GROUP, "one group")
	check(Xeno.band_total(to, "child") > 0, "children go with the first group")
	check(Evac13.page(w, 0, int(a.id)).over > 0 and Evac13.page(w, 0, int(a.id)).effect != "", "over the bunks, and it says so")
	for i in 80:
		w.run_ticks(C3.EVAC_TICKS)
		if not w.sys_state.has("evac13"):
			break
	check(not w.sys_state.has("evac13"), "finished")
	check_eq(Xeno.place_total(from), 0, "all %d gone" % total)
	var now := _everyone(w)
	var new_born := int(from.born) + int(to.born) - born
	var new_dead := int(from.died) + int(to.died) - died
	check_eq(now.size(), everyone.size() + new_born - new_dead, "nobody lost or doubled")
	var seen := {}
	for id in now:
		check(not seen.has(id), "id %d twice" % id)
		seen[id] = true
	check(Xeno.band_total(to, "child") >= children - new_dead, "children arrived")
	check(seen.has(one) and People13.resident(w, 0, int(b.id), one).get("name", "") == name_was, "same person, same name")
	check(int(to.health) < 100, "their health came with them: %d" % int(to.health))
	check_eq(int(from.moved_out), total, "moved out booked")
	check(int(w.sys_state.life13[int(b.id)].parts.get("policy", 0)) <= C3.CROWD_MORALE, "crowding lowers morale")


func test_a_cut_route_holds_the_rest_and_it_goes_on_after() -> void:
	var m := _linked()
	var w: SimWorld = m[0]
	var a: Dictionary = m[1]
	var b: Dictionary = m[2]
	var everyone := _everyone(w).size()
	check_eq(_evac(w, a, b), "", "ordered")
	w.run_ticks(C3.EVAC_TICKS)
	var link: Dictionary = w.sys_state.network13.links.values()[0]
	link.state = "broken"
	var left := Xeno.place_total(w.sys_state.people13[int(a.id)])
	w.run_ticks(C3.EVAC_TICKS * 6)
	check_eq(Xeno.place_total(w.sys_state.people13[int(a.id)]), left, "the rest stay")
	check(String(Evac13.page(w, 0, int(a.id)).reason).begins_with("No open link from"), "and it says why")
	check_eq(_everyone(w).size(), everyone, "nobody lost")
	link.state = "open"
	w.run_ticks(C3.EVAC_TICKS * 3)
	check(Xeno.place_total(w.sys_state.people13[int(a.id)]) < left, "on again")
	check_eq(_order(w, 0, {"type": "evac13_stop", "from": a.id}), "", "stopped")
	var stay := Xeno.place_total(w.sys_state.people13[int(a.id)])
	w.run_ticks(C3.EVAC_TICKS * 3)
	check(stay > 0 and Xeno.place_total(w.sys_state.people13[int(a.id)]) == stay, "they stay")


func test_a_count_moves_that_many() -> void:
	var m := _linked()
	var w: SimWorld = m[0]
	check_eq(_evac(w, m[1], m[2], 33), "", "ordered")
	var was := Xeno.place_total(w.sys_state.people13[int(m[2].id)])
	w.run_ticks(C3.EVAC_TICKS * 6)
	check_eq(int(w.sys_state.people13[int(m[2].id)].moved_in), 33 + 18, "33 more than the founding 18")
	check(not w.sys_state.has("evac13") and was >= 18, "done")


func test_refusals_give_a_plain_reason() -> void:
	var m := _linked()
	var w: SimWorld = m[0]
	var a: Dictionary = m[1]
	var b: Dictionary = m[2]
	check_eq(_evac(w, a, a), "Choose another bunker to move to.", "itself")
	check_eq(_evac(w, a, b, 0), "This order is not valid.", "zero")
	check_eq(_order(w, 0, {"type": "evac13_stop", "from": a.id}), "No evacuation is running from this bunker.", "nothing to stop")
	w.sys_state.network13.links.values()[0].state = "broken"
	check(_evac(w, a, b).begins_with("There is no open link to "), "no link")
	w.sys_state.network13.links.values()[0].state = "open"
	check_eq(_evac(w, a, b), "", "ordered")
	check_eq(_evac(w, a, b), "An evacuation is already running here: stop it first.", "twice")
	check(_evac(w, b, a).ends_with("is being evacuated: stop that first."), "back the way it came")


func test_save_mid_evacuation_runs_on_identically() -> void:
	var m := _linked()
	var w: SimWorld = m[0]
	_evac(w, m[1], m[2])
	w.run_ticks(C3.EVAC_TICKS * 2 + 7)
	check(w.sys_state.has("evac13"), "mid-evacuation")
	var path := "user://evac13.sav"
	check_eq(SaveSystem.save(w, path), "", "save")
	var loaded: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	check_eq(loaded.state_hash(), w.state_hash(), "equal after load")
	w.run_ticks(1500)
	loaded.run_ticks(1500)
	check_eq(loaded.state_hash(), w.state_hash(), "equal 1500 ticks on")


func test_replay_of_an_evacuation() -> void:
	var w := make_world(ON.merged({"practice13": true, "practice13_s3": true}))
	var ids: Array = w.sys_state.network13.bunkers.keys()
	ids.sort()
	var rec := Replay12.start(w, 100)
	w.run_ticks(50)
	do_cmd(w, 0, {"type": "gov13_set", "scope": "network", "bunker_id": ids[0], "policy": "rations", "value": "short"})
	do_cmd(w, 0, {"type": "evac13_start", "from": ids[1], "to": ids[0], "count": "all"})
	w.run_ticks(850)
	Replay12.finish(w)
	var out := Replay12.play(rec)
	check(out.ok and int(out.checked) >= 8, "replay: %s, %d marks" % [out.why, out.checked])


func test_health_and_bands_travel_with_the_group() -> void:
	var a := Xeno.place_new(1)
	var b := Xeno.place_new(2)
	Xeno.place_arrive(a, "adult", "idle", 6)
	Xeno.place_arrive(a, "child", "none", 3)
	Xeno.place_arrive(a, "elder", "none", 1)
	Xeno.place_arrive(b, "adult", "idle", 10)
	a.health = 40
	check_eq(Evac13.move_group(a, b, 10), 10, "all ten")
	check_eq(int(b.health), 70, "the average by heads")
	check_eq([Xeno.band_total(b, "adult"), Xeno.band_total(b, "child"), Xeno.band_total(b, "elder"), Xeno.place_total(a)], [16, 3, 1, 0], "bands")
