extends "res://tests/test_base.gd"
## G13 SAFE-01 (end): saves and replays across the G13 change.
##  - a save made by the real G12 tree loads, runs 600 ticks to the hash G12 itself reached, and holds no G13 key;
##  - a practice match saved mid-bore and in every trip phase resumes to identical hashes 300 ticks on;
##  - a new replay carries units_hash and reruns.
##
## The G12 fixture (tests/fixtures/g12_save13.sav + .json) is made by the G12 tree, never by this one. To make it again:
##   cd ../../base/game   (commit 979f0fbd, the frozen G12 copy; edit nothing tracked there)
##   put .plan/g13tmp/make_g12_save13.gd there (kept in the G13 repo under tests/fixtures/make_g12_save13.gd.txt) and run
##   godot --headless --path . -s .plan/g13tmp/make_g12_save13.gd -- <abs path of this tests/fixtures folder>
## It is a default 2-side match, one Human A practice bunker (3 floors) built at tick 0, saved at tick 120. The .json beside
## it holds the state hash at the save and the hash G12 reached 600 ticks later, so this file compares against G12's own numbers.

const SaveSystem = preload("res://sim/save_system.gd")
const R = preload("res://sim/replay12.gd")
const Understrike = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Network13 = preload("res://sim/systems/network13.gd")

const FIXTURE := "res://tests/fixtures/g12_save13.sav"
const FIXTURE_META := "res://tests/fixtures/g12_save13.json"
const CFG := {"network13": true, "practice13": true}
const PHASES := ["to_portal", "in_link", "held", "returning", "at_portal", "to_bay"]


func _net13_keys(v, path: String, out: Array) -> void:
	if v is Dictionary:
		for k in v:
			if str(k).begins_with("net13") or str(k) == "network13":
				out.append("%s.%s" % [path, k])
			_net13_keys(v[k], "%s.%s" % [path, k], out)
	elif v is Array:
		for item in v:
			_net13_keys(item, path + "[]", out)


# ---------------------------------------------------------------- the G12 save
func test_a_g12_save_loads_and_runs_to_g12s_own_hashes() -> void:
	var meta = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE_META))
	if not check(meta is Dictionary and FileAccess.file_exists(FIXTURE), "the fixture and its numbers exist (see the header to remake them)"):
		return
	var w: SimWorld = SaveSystem.load(FIXTURE)
	if not check(w != null, "the G12 save loads"):
		return
	check_eq(int(w.tick), int(meta.tick), "it is the saved tick")
	check_eq(w.state_hash(), String(meta.hash), "the loaded state hashes to what G12 saw when it saved")
	check(not w.sys_state.has("network13"), "no network13 key")
	check(not Network13.on(w), "G13 is off")
	var entrance: Dictionary = w.entities.get(int(meta.entrance_id), {})
	check(not entrance.is_empty() and (entrance.understrike_floors as Array).size() == int(meta.floors), "the G12 bunker is there with its floors")
	for i in 600:
		w.step()
		for ev in w.events:
			if String(ev.type) == "CommandRejected":
				check(false, "unexpected rejection at tick %d: %s" % [w.tick, str(ev)])
	check_eq(int(w.tick), int(meta.tick) + 600, "600 ticks ran")
	check_eq(w.state_hash(), String(meta.hash_600), "and the state is the one G12 reached on the same 600 ticks")
	var keys: Array = []
	_net13_keys(w.sys_state, "sys_state", keys)
	_net13_keys(w.entities, "entities", keys)
	check_eq(keys, [], "no G13 key was written anywhere")
	# a G12 save goes round again in this tree
	var path := "user://save13-g12.sav"
	check_eq(SaveSystem.save(w, path), "", "saved by this tree")
	var again: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	check(again != null and again.state_hash() == w.state_hash(), "and loads again to the same state")


# ---------------------------------------------------------------- practice saves
func _world() -> SimWorld:
	return make_world(CFG)


func _bunkers(w: SimWorld) -> Array:
	var ids: Array = w.sys_state.network13.bunkers.keys()
	ids.sort()
	return ids.map(func(id): return w.entities[int(id)])


func _portal_of(w: SimWorld, entrance: Dictionary) -> int:
	var ids: Array = w.sys_state.network13.portals.keys()
	ids.sort()
	for pid in ids:
		if int(w.sys_state.network13.portals[pid].bunker) == int(entrance.id):
			return int(pid)
	return -1


func _vehicle(entrance: Dictionary, def: String) -> Dictionary:
	for floor in entrance.understrike_floors:
		for u in floor.get("vehicles", []):
			if String(u.def) == def:
				return u
	return {}


func _cmd(type: String, building_id: int, extra := {}) -> Dictionary:
	var c := {"type": type, "issuer": 0, "building_id": building_id, "portal_id": -1, "to_portal_id": -1, "link_id": -1,
		"vehicle_id": -1, "to_bunker": -1, "trip_id": -1}
	c.merge(extra, true)
	return c


func _do(w: SimWorld, cmd: Dictionary, why: String) -> bool:
	var reason := w.preview_command(cmd)
	if not check(reason == "", "%s is refused: %s" % [why, reason]):
		return false
	var r := w.submit(cmd)
	if not check(r.ok, "%s was not accepted: %s" % [why, r.reason]):
		return false
	w.step()
	return true


## The path of the first place two state dictionaries differ ("" if none), to name the cause of a hash mismatch.
func _first_diff(a, b, path: String) -> String:
	if a is Dictionary and b is Dictionary:
		var keys: Array = a.keys()
		for k in b.keys():
			if not keys.has(k):
				keys.append(k)
		for k in keys:
			if not a.has(k) or not b.has(k):
				return "%s.%s only in %s" % [path, str(k), "saved" if b.has(k) else "live"]
			var d := _first_diff(a[k], b[k], "%s.%s" % [path, str(k)])
			if d != "":
				return d
		return ""
	if a is Array and b is Array:
		if a.size() != b.size():
			return "%s size %d vs %d" % [path, a.size(), b.size()]
		for i in a.size():
			var d := _first_diff(a[i], b[i], "%s[%d]" % [path, i])
			if d != "":
				return d
		return ""
	return "" if typeof(a) == typeof(b) and a == b else "%s: %s (%s) vs %s (%s)" % [path, str(a), type_string(typeof(a)), str(b), type_string(typeof(b))]


## Saves w, loads it, and proves the load is the same match: equal hash now and 300 ticks on (against a clone made from
## the same state), and the count-once books balance. w itself is not changed.
func _roundtrip(w: SimWorld, label: String) -> void:
	var path := "user://save13-%s.sav" % label
	check_eq(SaveSystem.save(w, path), "", "%s: save" % label)
	var loaded: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	if not check(loaded != null, "%s: loads" % label):
		return
	check_eq(loaded.state_hash(), w.state_hash(), "%s: equal hash after load (first difference: %s)" % [label, _first_diff(w.to_dict(), loaded.to_dict(), "")])
	var twin := SimWorld.from_dict(w.to_dict().duplicate(true))
	loaded.run_ticks(300)
	twin.run_ticks(300)
	check_eq(loaded.state_hash(), twin.state_hash(), "%s: identical hash 300 ticks on" % label)
	check_eq(Network13.count_check(loaded), [], "%s: every unit counted once after the load" % label)


## Steps until `done`; every phase a trip enters for the first time is saved and checked on the spot.
func _watch(w: SimWorld, done: Callable, limit: int, why: String, tag: String, seen: Array) -> bool:
	var net: Dictionary = w.sys_state.network13
	for i in limit:
		if done.call():
			return true
		for tid in net.trips.keys():
			var key := "%s:%s" % [tag, String(net.trips[tid].phase)]
			if not seen.has(key):
				seen.append(key)
				_roundtrip(w, key.replace(":", "-"))
		w.step()
	return check(done.call(), "timed out after %d ticks waiting for %s" % [limit, why])


func test_mid_bore_and_every_trip_phase_resume_identically() -> void:
	var w := _world()
	var net: Dictionary = w.sys_state.network13
	var both := _bunkers(w)
	var a: Dictionary = both[0]
	var b: Dictionary = both[1]
	var pa := _portal_of(w, a)
	var pb := _portal_of(w, b)
	var lev := _vehicle(a, "a_mb_leviathan")
	if not check(pa >= 0 and pb >= 0 and not lev.is_empty(), "the practice match has two portals and the Leviathan"):
		return
	# 1. Connect: save mid-bore (about a third along), and again once it has paid for tiles but is not finished
	if not _do(w, _cmd("network13_connect", int(a.id), {"portal_id": pa, "to_portal_id": pb, "vehicle_id": int(lev.id)}), "Connect"):
		return
	var seen: Array = []
	var bored := func() -> bool:
		return net.links.size() == 1 and String(net.links[net.links.keys()[0]].state) == "boring" \
			and int(net.links[net.links.keys()[0]].get("bore", {}).get("done", 0)) >= 8
	if not _watch(w, bored, 4000, "the bore to be under way", "bore", seen):
		return
	var lid := int(net.links.keys()[0])
	check_eq(String(net.links[lid].state), "boring", "it is mid-bore")
	check(int(net.links[lid].bore.done) < int(net.links[lid].length), "and not finished")
	_roundtrip(w, "mid-bore")
	if not _watch(w, func(): return String(net.links[lid].state) == "open", 9000, "the link to open", "bore", seen):
		return
	# 2. trip 1: a spare IFV goes across untouched (to_portal, in_link, to_bay)
	var floor0: Dictionary = a.understrike_floors[0]
	var spare := Understrike.park_practice_vehicle(w, a, floor0, "ifv")
	if not check(not spare.is_empty(), "a spare IFV parks on B1"):
		return
	if not _do(w, _cmd("network13_send_vehicle", int(a.id), {"vehicle_id": int(spare.id), "to_bunker": int(b.id)}), "send the spare IFV"):
		return
	var first := int(net.trips.keys()[0])
	if not _watch(w, func(): return not net.trips.has(first), 9000, "trip 1 to end", "t1", seen):
		return
	check_eq(String(net.practice.cave_in), "armed", "the cave-in still waits")
	# 3. trip 2: the cave-in holds it, it turns back; with every bay of Bunker 1 taken it waits at the portal
	var ifv := _vehicle(a, "ifv")
	if not _do(w, _cmd("network13_send_vehicle", int(a.id), {"vehicle_id": int(ifv.id), "to_bunker": int(b.id)}), "send the IFV"):
		return
	var second := int(net.trips.keys()[0])
	if not _watch(w, func(): return net.trips.has(second) and String(net.trips[second].phase) == "in_link", 2000, "trip 2 in the link", "t2", seen):
		return
	for floor in a.understrike_floors:
		while Floor11.arrival_free(floor) > 0:
			if Understrike.park_practice_vehicle(w, a, floor, "ifv").is_empty():
				break
	if not _watch(w, func(): return net.trips.has(second) and String(net.trips[second].phase) == "at_portal", 4000, "trip 2 to wait at the portal", "t2", seen):
		return
	# 4. Reopen Link: it goes on into Bunker 2 (to_bay)
	if not _do(w, _cmd("network13_reopen_link", int(a.id), {"link_id": lid}), "Reopen Link"):
		return
	if not _watch(w, func(): return not net.trips.has(second), 9000, "trip 2 to arrive", "t2", seen):
		return
	for p in PHASES:
		check(seen.has("t1:%s" % p) or seen.has("t2:%s" % p), "a save was taken and checked in phase %s" % p)
	check(seen.has("t2:held") and seen.has("t2:returning") and seen.has("t2:at_portal"), "the cave-in route was saved in held, returning and at_portal")
	_roundtrip(w, "end")
	check_eq(Network13.count_check(w), [], "the books balance at the end")

## B-035: the destination bunker has no lift and nothing parked, so the live game does not track it for its operations.
## A load must not track it either (the removed Network13.restore did), or the hashes part while a trip is under way.
func test_load_does_not_track_a_bare_destination_bunker() -> void:
	var T = load("res://tests/test_cut13.gd").new()
	var w := _world_plain()
	var s := _bare_pair(T, w)
	if not check(not s.is_empty(), "fixture: two bunkers and an open link"):
		return
	check(not (w.sys_state.get(Understrike.OPERATIONS, {}) as Dictionary).has(int(s.b.id)), "the live game does not track Bunker B")
	check(not s.b.has("understrike_lift") and (s.b.understrike_floors[0].get("vehicles", []) as Array).is_empty(), "Bunker B has no lift and nothing parked")
	var ev: Array = []
	var er: Array = []
	T._started(w, s, ev, er)
	var checked := 0
	var phases := {}
	for i in 1500:
		if w.sys_state.network13.trips.is_empty():
			break
		if i % 20 == 0:
			var trip: Dictionary = w.sys_state.network13.trips.values()[0]
			phases[String(trip.phase)] = true
			var loaded := SimWorld.from_dict(w.to_dict().duplicate(true))
			checked += 1
			check_eq(loaded.state_hash(), w.state_hash(), "tick %d (%s): the loaded hash equals the live one (first difference: %s)" % [w.tick, String(trip.phase), _first_diff(w.to_dict(), loaded.to_dict(), "")])
			var twin := SimWorld.from_dict(w.to_dict().duplicate(true))
			loaded.run_ticks(60)
			twin.run_ticks(60)
			check_eq(loaded.state_hash(), twin.state_hash(), "tick %d: and 60 ticks on" % w.tick)
		T._step(w, ev, er)
	check(checked >= 8, "the trip was checked at %d points" % checked)
	check(phases.has("to_portal") and phases.has("in_link"), "including to_portal and in_link (%s)" % str(phases.keys()))
	check_eq(er, [], "the books balance throughout")


func _world_plain() -> SimWorld:
	return make_world({"network13": true})


## Bunker A is the practice bunker (a lift, an IFV parked: always tracked); Bunker B is a bare first floor (no lift, nothing
## parked) with a portal each and an open link between them.
func _bare_pair(T, w: SimWorld) -> Dictionary:
	var a: Dictionary = T._bunker(w, true)
	var b: Dictionary = T._entrance(w, 0)
	if a.is_empty() or b.is_empty() or (b.get("understrike_floors", []) as Array).is_empty():
		return {}
	var pa := Network13.Links13.build_portal_now(w, a, a.understrike_floors[0], 3)
	var pb := Network13.Links13.build_portal_now(w, b, b.understrike_floors[0], 3)
	if pa < 0 or pb < 0:
		return {}
	return {"a": a, "b": b, "pa": pa, "pb": pb, "lid": T._link(w, pa, pb), "ifv": a.understrike_floors[0].vehicles[0]}


# ---------------------------------------------------------------- replays
func test_a_new_replay_carries_units_hash_and_reruns() -> void:
	var w := _world()
	var rec := R.start(w, 100)
	check(rec.header.has("units_hash"), "the header has units_hash")
	check_eq(String(rec.header.units_hash).length(), 64, "a sha256 hex string")
	check_eq(String(rec.header.units_hash), R.units_hash(), "of the units in force now")
	var a: Dictionary = _bunkers(w)[0]
	var b: Dictionary = _bunkers(w)[1]
	w.submit(_cmd("network13_connect", int(a.id), {"portal_id": _portal_of(w, a), "to_portal_id": _portal_of(w, b),
		"vehicle_id": int(_vehicle(a, "a_mb_leviathan").id)}))
	w.run_ticks(260)
	R.finish(w)
	check_eq(R.check(rec), "", "a fresh replay checks clean")
	var out := R.play(rec)
	check(bool(out.ok), "it reruns: %s" % String(out.why))
	check_eq((out.world as SimWorld).state_hash(), w.state_hash(), "to the same state")
	# a replay saved without the key (an old replay) still checks; one with a different hash is refused
	var old := rec.duplicate(true)
	old.header.erase("units_hash")
	check_eq(R.check(old), "", "an old replay without units_hash still checks")
	var bad := rec.duplicate(true)
	bad.header.units_hash = "0".repeat(64)
	check(R.check(bad) != "", "a wrong units_hash is refused")
