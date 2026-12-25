extends "res://tests/test_base.gd"
## G13 SAFE-S2 a1 to a3 and a6: saves across the slice 2 change.
##  - a1 a match saved in every state of a freight shipment resumes to identical hashes 300 ticks on, the books balanced;
##  - a2 saved mid-upgrade, in the dig and in the fit-out, of a Storage and a Workshop;
##  - a3 saved mid-repair (and queued) in a full Workshop;
##  - a6 the slice 1 save (tests/fixtures/s1_save13.sav, made by the slice 1 close commit 74999cb9) loads in the slice 2 tree.
## The matches are the slice 2 practice (practice13_s2); each save goes to user:// and is removed again.

const SaveSystem = preload("res://sim/save_system.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")

const FIXTURE := "res://tests/fixtures/s1_save13.sav"
const FIXTURE_META := "res://tests/fixtures/s1_save13.json"
const SHIP_STATES := ["assigned", "loading", "moving", "unloading", "returning"]   # to_source needs a carrier away from its source: not in this practice


func _world() -> SimWorld:
	var c := SimWorld.default_config()
	c.sides[1].faction = "machine"
	c.sides[1].ai = true
	c.network13 = true
	c.practice13 = true
	c.practice13_s2 = true
	return SimWorld.new_match(c)


func _bunkers(w: SimWorld) -> Array:
	var ids: Array = w.sys_state.network13.bunkers.keys()
	ids.sort()
	return ids.map(func(id): return w.entities[int(id)])


func _cmd(type: String, e: Dictionary, extra := {}) -> Dictionary:
	return {"type": type, "issuer": 0, "building_id": int(e.id)}.merged(extra, true)


func _do(w: SimWorld, cmd: Dictionary, why: String) -> bool:
	var reason := w.preview_command(cmd)
	if not check(reason == "", "%s is refused: %s" % [why, reason]):
		return false
	if not check(bool(w.submit(cmd).ok), "%s was not accepted" % why):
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


## Saves w, loads it, and proves the load is the same match: equal hash now and 300 ticks on (against a clone made from the
## same state), and the count-once and stock books balance. w itself is not changed.
## `spend` (B-139): the caller is done with w, so w itself is also stepped 300 ticks and the loaded world must match the LIVE world,
## not only a from_dict twin: state the live world keeps and a load drops (a cache outside sys_state) shows here. Mid-loop calls
## cannot spend w; the terminal call of each test does.
func _roundtrip(w: SimWorld, label: String, spend := false) -> void:
	var path := "user://save13s2-%s.sav" % label
	check_eq(SaveSystem.save(w, path), "", "%s: save" % label)
	var loaded: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	if not check(loaded != null, "%s: loads" % label):
		return
	check_eq(loaded.state_hash(), w.state_hash(), "%s: equal hash after load (first difference: %s)" % [label, _first_diff(w.to_dict(), loaded.to_dict(), "")])
	var twin := SimWorld.from_dict(w.to_dict().duplicate(true))
	loaded.run_ticks(300)
	twin.run_ticks(300)
	check_eq(loaded.state_hash(), twin.state_hash(), "%s: identical hash 300 ticks on (first difference: %s)" % [label, _first_diff(twin.to_dict(), loaded.to_dict(), "")])
	if spend:
		w.run_ticks(300)
		check_eq(loaded.state_hash(), w.state_hash(), "%s: identical hash to the live world stepped on 300 ticks (first difference: %s)" % [label, _first_diff(w.to_dict(), loaded.to_dict(), "")])
	check_eq(Network13.count_check(loaded), [], "%s: every unit counted once after the load" % label)
	check_eq(Stock13.check(loaded), [], "%s: the stock books balance after the load" % label)


func _ship_states(w: SimWorld) -> Array:
	var out: Array = []
	for ship in (w.sys_state.network13.get("shipments", {}) as Dictionary).values():
		out.append(String(ship.state))
	return out


# ---------------------------------------------------------------- a1: mid-shipment
func test_a1_saved_in_every_shipment_state_resumes_identically() -> void:
	var w := _world()
	var both := _bunkers(w)
	if not _do(w, _cmd("network13_keep", both[1], {"key": "fuel", "amount": 200, "source": int(both[0].id)}), "keep 200 fuel"):
		return
	var seen: Array = []
	for i in 3000:
		for s in _ship_states(w):
			if not seen.has(s):
				seen.append(s)
				_roundtrip(w, "ship-" + s)
		if (w.sys_state.network13.get("shipments", {}) as Dictionary).is_empty() and i > 20:
			break
		w.step()
	# a second order (ore), so the unloading and returning states are met after the link is open again
	var net: Dictionary = w.sys_state.network13
	var lid: int = net.links.keys()[0]
	if not _do(w, _cmd("network13_reopen_link", both[0], {"link_id": lid}), "Reopen Link"):
		return
	for i in 4000:   # the raid script's cut is cleared by the crews
		if String(net.links[lid].state) == "open":
			break
		w.step()
	check_eq(String(net.links[lid].state), "open", "the link is open again")
	if _do(w, _cmd("network13_keep", both[1], {"key": "ore", "amount": 100, "source": int(both[0].id)}), "keep 100 ore at Bunker 2 from Bunker 1"):
		var started := false
		for i in 3000:
			for s in _ship_states(w):
				started = true
				if not seen.has(s):
					seen.append(s)
					_roundtrip(w, "ship-" + s)
			if started and (w.sys_state.network13.get("shipments", {}) as Dictionary).is_empty():
				break
			w.step()
	print("  a1: shipment states saved: %s" % str(seen))
	for s in SHIP_STATES:
		check(seen.has(s), "a save was taken and checked in shipment state %s (seen: %s)" % [s, str(seen)])
	_roundtrip(w, "ship-end", true)


## A cut link ahead of a moving carrier holds the shipment (state held): saved there too.
func test_a1_saved_while_a_cut_holds_the_shipment() -> void:
	var w := _world()
	var both := _bunkers(w)
	if not _do(w, _cmd("network13_keep", both[1], {"key": "fuel", "amount": 200, "source": int(both[0].id)}), "keep 200 fuel"):
		return
	var net: Dictionary = w.sys_state.network13
	var lid: int = net.links.keys()[0]
	var cut := false
	var held := false
	for i in 3000:
		var states := _ship_states(w)
		if not cut and states.has("moving") and net.trips.values().any(func(t): return String(t.phase) == "in_link"):
			cut = true
			check_eq(SimWorld.Network13.Links13.cut(w, lid, "cave_in", int(net.links[lid].length) / 2), "", "the link is cut ahead of the carrier")
		if states.has("held"):
			held = true
			_roundtrip(w, "ship-held", true)
			break
		w.step()
	check(cut and held, "the shipment was held by the cut (cut %s, held %s)" % [str(cut), str(held)])


# ---------------------------------------------------------------- a2, a3: upgrades and repair
func test_a2_a3_saved_mid_upgrade_and_mid_repair() -> void:
	var w := _world()
	var both := _bunkers(w)
	var a: Dictionary = both[0]
	var b: Dictionary = both[1]
	var b4: Dictionary = a.understrike_floors[3]
	var b1: Dictionary = a.understrike_floors[0]
	if not _do(w, _cmd("network13_upgrade_floor", a, {"floor_id": int(b4.id)}), "upgrade B4"):
		return
	if not _do(w, _cmd("network13_upgrade_floor", a, {"floor_id": int(b1.id)}), "upgrade B1"):
		return
	var seen: Array = []
	for i in 12000:
		for f in [b4, b1]:
			var phase := String(f.room.get("up13", {}).get("phase", ""))
			if phase != "" and not seen.has("%s-%d" % [phase, int(f.id)]) and int(f.room.up13.ticks) < int(f.room.up13.total) * 3 / 4:
				seen.append("%s-%d" % [phase, int(f.id)])
				_roundtrip(w, "up-%s-%d" % [phase, int(f.id)])
		if String(b1.room.get("full13", "")) == "workshop" and String(b4.room.get("full13", "")) == "storage":
			break
		w.step()
	check_eq(seen.size(), 4, "a save was taken in the dig and the fit-out of both floors (%s)" % str(seen))
	check_eq(String(b1.room.get("full13", "")), "workshop", "B1 is a full Workshop")
	check_eq(String(b4.room.get("full13", "")), "storage", "B4 is a full Storage")
	# repair: two damaged vehicles come in; save while one is being repaired and the next waits
	var sent := 0
	for floor in b.understrike_floors:
		for u in floor.get("vehicles", []).duplicate():
			var cmd := _cmd("network13_send_vehicle", b, {"vehicle_id": int(u.id), "to_bunker": int(a.id)})
			for t in 600:
				if w.preview_command(cmd) == "":
					break
				w.step()
			if w.preview_command(cmd) == "" and bool(w.submit(cmd).ok):
				sent += 1
				w.step()
	check_eq(sent, 4, "four damaged vehicles were sent")
	var repair := false
	var queued := false
	for i in 9000:
		var hurt := false
		for u in _damaged(a):
			hurt = hurt or float(u.hp) > float(u.max_hp) * 0.45
		if not repair and hurt and _damaged(a).size() > 0 and w.sys_state.network13.trips.is_empty():
			repair = true
			_roundtrip(w, "repair")
		if not queued and (b1.room.get("queue13", []) as Array).size() > 0:
			queued = true
			_roundtrip(w, "repair-queue")
		if w.sys_state.network13.trips.is_empty() and _damaged(a).is_empty() and i > 100:
			break
		w.step()
	check(repair, "a save was taken while a vehicle was being repaired")


## Vehicles of the bunker below full health.
func _damaged(e: Dictionary) -> Array:
	var out: Array = []
	for floor in e.understrike_floors:
		for u in floor.get("vehicles", []):
			if float(u.hp) < float(u.max_hp) - 1.0:
				out.append(u)
	return out


# ---------------------------------------------------------------- a6: the slice 1 save
func test_a6_a_slice_1_save_loads_and_plays_on() -> void:
	var meta = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE_META))
	if not check(meta is Dictionary and FileAccess.file_exists(FIXTURE), "the slice 1 fixture and its numbers exist (see make_s1_save13.gd.txt)"):
		return
	var w: SimWorld = SaveSystem.load(FIXTURE)
	if not check(w != null, "the slice 1 save loads"):
		return
	check_eq(int(w.tick), int(meta.tick), "it is the saved tick")
	check(Network13.on(w), "G13 is on")
	check(not (w.sys_state.network13.practice as Dictionary).has("s2"), "the slice 1 practice has no slice 2 script state")
	var same := w.state_hash() == String(meta.hash)
	print("  a6: the loaded state hashes %s the slice 1 hash" % ("to" if same else "differently from"))
	for i in 600:
		w.step()
		for ev in w.events:
			if String(ev.type) == "CommandRejected":
				check(false, "unexpected rejection at tick %d: %s" % [w.tick, str(ev)])
	check_eq(int(w.tick), int(meta.tick) + 600, "600 ticks ran")
	check_eq(Network13.count_check(w), [], "every unit is counted once")
	check_eq(Stock13.check(w), [], "the stock books balance")
	var b: Dictionary = w.entities[int(meta.bunkers[1])]
	var arrived := 0
	for floor in b.understrike_floors:
		arrived += (floor.get("vehicles", []) as Array).size()
	check_eq(arrived, int(meta.ifv_in_b), "the IFV that was in the link arrived at Bunker 2 as it did in slice 1")
	check_eq(w.sys_state.network13.trips.size(), int(meta.trips_after), "no trip is left")
	# Slice 2 adds one key, link.load (0 here), so the hash 600 ticks on differs from slice 1's only by that key: without it they are equal.
	var d: Dictionary = w.to_dict().duplicate(true)
	for link in d.sys_state.network13.links.values():
		check_eq(int(link.get("load", -1)), 0, "the new link.load key is 0 (nothing rides this link)")
		link.erase("load")
	check_eq(SimWorld.from_dict(d).state_hash(), String(meta.hash_600), "and without link.load the state is the one slice 1 reached on the same 600 ticks")
	_roundtrip(w, "s1-after", true)
