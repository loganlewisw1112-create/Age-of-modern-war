extends "res://tests/test_base.gd"
## G14 Blackline: the building, its robots, vehicles, dropship and ore, played through real commands.

const BL = preload("res://sim/systems/blackline14.gd")
const B14 = preload("res://sim/systems/blackline14_base.gd")

const TANK := "b_rhomboid"

var _w: SimWorld
var _b: Dictionary


func _cmd(c: Dictionary, why := "", ticks := 1) -> bool:
	c["issuer"] = 0
	var r := _w.preview_command(c)
	if not check(r == "", "%s refused: %s" % [why if why != "" else String(c.type), r]):
		return false
	check(_w.submit(c).ok, "submit " + String(c.type))
	for i in ticks:
		_w.step()
	return true


func _until(done: Callable, limit: int, why: String) -> bool:
	for i in limit:
		if done.call():
			return true
		_w.step()
	return check(false, "timed out: " + why)


func _site(built := true, extra := {}) -> void:
	_w = make_world({"practice14": true}.merged(extra, true))
	for f in _w.factions.values():
		f.is_ai = false
	_w.sys_state["no_ai"] = 1
	var spot: Vector2i = _w.sys_state.practice14.site
	if built:
		var id := _w.spawn_building("a_blacksite", 0, spot, true)
		_b = _w.entities[id]
		_w.step()


func _mine(def: String) -> Array:
	var out := []
	for e in _w.entities.values():
		if e.kind == "unit" and String(e.def) == def and int(e.owner) == 0:
			out.append(e)
	return out


func _ids(a: Array) -> Array:
	return a.map(func(e): return int(e.id))


func _spawn(def: String, p: Vector2, owner := 0) -> Dictionary:
	var c := Vector2(BL.Movement.nearest_free_cell(_w, _w.cell_of(p), "foot")) + Vector2(0.5, 0.5)
	var e: Dictionary = _w.entities[_w.spawn_unit(def, owner, c)]
	if e.has("bl") and not _b.is_empty():
		e.bl.home = int(_b.id)
	return e


func _train(item: String) -> bool:
	return _cmd({"type": "queue_unit", "building_id": int(_b.id), "item": item}, "train " + item)


func _fast(n: int) -> void:   # finishes whatever is on the lines
	for i in n:
		for q in _b.queue:
			q.progress = maxf(float(q.progress), 0.98)
		_w.step()


func test_place_and_build() -> void:
	_site(false)
	var spot: Vector2i = _w.sys_state.practice14.site
	check(spot.x >= 0, "practice match has a place for the building")
	var crew := []
	for e in _w.entities.values():
		if e.kind == "unit" and int(e.owner) == 0 and bool(Content.unit(String(e.def)).get("can_build", false)):
			crew.append(int(e.id))
	check(not crew.is_empty(), "there is a Work Crew")
	if not _cmd({"type": "build", "unit_ids": crew, "def": "a_blacksite", "origin": spot}, "place the building"):
		return
	var id := -1
	for b in _w.buildings_of(0, "a_blacksite"):
		id = int(b.id)
	check(id >= 0, "site placed")
	if id < 0:
		return
	_b = _w.entities[id]
	_until(func(): return bool(_b.built), 6000, "building finished")
	print("    built after %d ticks" % _w.tick)
	# the works block is solid too
	check(not BL.passable(_w, Vector2(B14.works(_b).pos)), "nobody walks through the weapons works")


func test_robots_arm_and_walk_out() -> void:
	_site()
	check(_train("a_bl_squad") and _train("a_bl_pair"), "orders")
	_fast(4)
	_until(func(): return _mine("a_blackline").size() == 6 and _mine("a_sightline").size() == 1 and _mine("a_deadline").size() == 1, 700, "six robots and a pair outside")
	var g: Dictionary = _mine("a_deadline")[0]
	check(int(g.bl.mate) == int(_mine("a_sightline")[0].id), "the pair know each other")
	# no weapons and no ore: robots wait unarmed until the area is full
	_b.bl.wp = 0
	_b.bl.ore = 0
	for i in 6:
		_b.bl.wait.append({"d": "a_blackline", "sq": 99, "hp": 1.0})
	for i in 24:
		_b.bl.wait.append({"d": "a_blackline", "sq": 99, "hp": 1.0})
	for i in 60:
		_w.step()
	check_eq(_b.bl.wait.size(), 30, "nobody leaves without a weapon")
	_b.bl.wait.append({"d": "a_blackline", "sq": 99, "hp": 1.0})
	check(B14.line_blocked(_w, _b, "a_bl_squad") != "", "the line stops when the waiting area is full")
	_b.bl.ore = 100
	_until(func(): return int(_b.bl.ore) == 0, 900, "ore becomes weapons")
	_until(func(): return _b.bl.wait.size() <= 21, 300, "ten robots armed")


## Unlimited practice: no population cap and no ore stop, so an army far past 400 supply walks out armed.
func test_unlimited_has_no_cap() -> void:
	var c := SimWorld.default_config()
	c.sides[0].unlimited = true
	_site(true, {"sides": c.sides})
	_b.bl.wp = 0
	_b.bl.ore = 0
	for i in 1000:
		_w.spawn_unit("a_blackline", 0, Vector2(_w.sys_state.practice14.site) + Vector2(-16 + i % 40, 14 + (i / 40) % 12))
		if i % 100 == 99:
			_w.step()
			if int(_w.factions[0].pop) > 420:
				break
	var f: Dictionary = _w.factions[0]
	print("    pop %d of %d, power %d of %d" % [int(f.pop), int(f.pop_cap), int(f.power_use), int(f.power_prod)])
	check(int(f.pop) > 400, "an army past the old cap")
	check_eq(int(f.pop_cap), 1000000, "no cap")
	var n := _mine("a_blackline").size()
	if _train("a_bl_squad"):
		_fast(4)
		_until(func(): return _mine("a_blackline").size() >= n + 6, 900, "a new squad walks out armed with no ore delivered")


func test_limits_and_vehicles() -> void:
	_site()
	_w.factions[0].pop_cap_floor = 900
	for k in [["a_bl_truck", 2], ["a_bl_lifeline", 1], ["a_mastodon", 1], ["a_nightline", 2]]:
		for i in int(k[1]):
			_train(String(k[0]))
			_fast(4)
			_fast(4)
	for k in ["a_bl_truck", "a_bl_lifeline", "a_mastodon", "a_nightline"]:
		check(_w.preview_command({"type": "queue_unit", "issuer": 0, "building_id": int(_b.id), "item": k}) != "", k + " is at its limit")
		check(not _mine(k).is_empty(), k + " rolled out")
	_w.destroy(int(_mine("a_bl_lifeline")[0].id), "test", 1)
	check_eq(_w.preview_command({"type": "queue_unit", "issuer": 0, "building_id": int(_b.id), "item": "a_bl_lifeline"}), "", "another Lifeline after the first is lost")
	_train("a_bl_dropship")
	_fast(4)
	_until(func(): return _mine("a_bl_dropship").size() == 1, 200, "dropship on the roof lift")
	check(_w.preview_command({"type": "queue_unit", "issuer": 0, "building_id": int(_b.id), "item": "a_bl_dropship"}) != "", "one dropship a building")
	var s: Dictionary = _mine("a_bl_dropship")[0]
	_until(func(): return float(s.bl.alt) >= 1.0 and int(_b.bl.rf) == -1, 400, "it flies off and the roof shuts")
	for i in 200:
		_w.step()
	_cmd({"type": "bl_drop", "unit_ids": [int(s.id)], "how": "home"})
	_until(func(): return _b.bl.ship != null and int(_b.bl.rf) == -1, 900, "back inside, roof shut")
	for i in 12:
		_b.bl.racks.append({"d": "a_blackline", "sq": 7, "hp": 1.0})
	_cmd({"type": "bl_ship", "building_id": int(_b.id), "act": "load"})
	_cmd({"type": "bl_ship", "building_id": int(_b.id), "act": "load"})
	check_eq(_b.bl.ship.cargo.size(), 12, "two squads boarded inside")
	_cmd({"type": "bl_ship", "building_id": int(_b.id), "act": "launch"})
	_until(func(): return _mine("a_bl_dropship").size() == 1, 200, "launched")
	s = _mine("a_bl_dropship")[0]
	check_eq(s.cargo.size(), 12, "its robots are aboard")


func _loaded_ship(n: int) -> Dictionary:
	var s := _spawn("a_bl_dropship", Vector2(_b.rally) + Vector2(4, 0))
	s.cargo = []
	for i in n:
		var u := _spawn("a_blackline", s.pos)
		BL.stow(_w, u)
		s.cargo.append(u)
	return s


func _open_ground(from: Vector2, r: float) -> Vector2:
	for a in 40:
		var p := from + Vector2.from_angle(a * 0.61) * r
		if _w.in_bounds(_w.cell_of(p)) and BL.lz_ok(_w, p):
			return p
	return from


func test_dropship_three_drops() -> void:
	_site()
	for how in ["land", "jet", "pods"]:
		var s := _loaded_ship(14)
		var before := _mine("a_blackline").size()
		var p := _open_ground(s.pos, 9.0)
		if not _cmd({"type": "bl_drop", "unit_ids": [int(s.id)], "how": how, "target": p}, "drop " + how):
			continue
		var want := before + (12 if how == "pods" else 14)
		_until(func(): return _mine("a_blackline").size() == want, 1200, how + ": robots on the ground")
		_until(func(): return float(s.bl.alt) >= 1.0 and s.bl.op.is_empty(), 400, how + ": it lifts off again")
		if how == "pods":
			check_eq(int(s.bl.pods), 0, "six pods fired")
			check(_w.preview_command({"type": "bl_drop", "issuer": 0, "unit_ids": [int(s.id)], "how": "pods", "target": p}) != "", "no pods left")
	# boarding a flying dropship: it comes down for them
	var s2 := _loaded_ship(0)
	var sq := []
	for i in 6:
		sq.append(_spawn("a_blackline", Vector2(s2.pos) + Vector2(3, i * 0.6)))
	_cmd({"type": "load", "unit_ids": _ids(sq), "carrier": int(s2.id), "carrier_id": int(s2.id)}, "board the dropship")
	_until(func(): return (s2.get("cargo", []) as Array).size() == 6, 900, "six robots boarded")


func test_charges() -> void:
	_site()
	var c := Vector2(_b.rally) + Vector2(6, 0)
	var r := _spawn("a_blackline", c)
	for k in BL.KINDS:
		r.bl.ch = {k: 3}
		r.hp = r.max_hp
		var t: Dictionary
		if k in ["breach"]:
			var cell: Vector2i = _w.cell_of(Vector2(r.pos)) + Vector2i(4, 2)
			t = _w.entities[_w.spawn_building("guard_tower", 1, cell, true)]
		else:
			t = _spawn(TANK, Vector2(r.pos) + Vector2(5, 1), 1)
		_w.step()
		var hp := float(t.hp)
		t.blnf = true
		_cmd({"type": "bl_throw", "unit_ids": [int(r.id)], "kind": k, "target": Vector2(t.pos)}, "throw " + k)
		_until(func(): return not r.bl.has("thr"), 400, k + " thrown")
		if k == "smoke":
			_until(func(): return not _w.sys_state.blackline14.smoke.is_empty(), 60, "smoke cloud")
		elif k == "emp":
			_until(func(): return _w.sys_state.blackline14.emp.has(int(t.id)), 60, "EMP")
		else:
			_until(func(): return not _w.entities.has(int(t.id)) or float(t.hp) < hp - 20.0, 300, k + " hurts the target")
		_w.sys_state.blackline14.smoke = []
		if _w.entities.has(int(t.id)):
			_w.destroy(int(t.id), "test", 0)
		_w.step()


func test_ore_three_ways() -> void:
	_site()
	_b.bl.ore = 0
	_b.bl.wp = 48
	var t := _spawn("a_bl_oretruck", Vector2(_b.rally) + Vector2(3, 3))
	_cmd({"type": "bl_haul", "unit_ids": [int(t.id)]})
	_until(func(): return int(_b.bl.ore) >= 40, 3000, "ore truck hauls stored ore")
	_cmd({"type": "stop", "unit_ids": [int(t.id)]})
	_b.bl.ore = 0
	_cmd({"type": "bl_station", "unit_ids": [int(t.id)]})
	_until(func(): return int(_b.bl.ore) >= 40, 9000, "ore truck mines for the works")
	var tl := _spawn("a_bl_oretrailer", Vector2(t.pos) + Vector2(3, 3))
	_b.bl.ore = 0
	_cmd({"type": "bl_fill", "unit_ids": [int(t.id)]})
	_until(func(): return int(tl.carry.amt) >= 40, 9000, "belt fills the trailer")
	tl.carry = {"res": "ore", "amt": 90}
	_until(func(): return int(_b.bl.ore) >= 100, 9000, "full trailer delivers")
	var crew := []
	for e in _w.entities.values():
		if e.kind == "unit" and int(e.owner) == 0 and String(e.def) == "worker_crew":
			crew.append(int(e.id))
	if not crew.is_empty():
		_b.bl.ore = 0
		_cmd({"type": "bl_haul", "unit_ids": crew})
		_until(func(): return int(_b.bl.ore) >= 10, 3000, "Work Crew hauls")


func test_racks_guards_tower_rebuild() -> void:
	_site()
	var sq := []
	for i in 12:
		sq.append(_spawn("a_blackline", Vector2(_b.rally) + Vector2(i % 4, i / 4)))
	_cmd({"type": "bl_store", "unit_ids": _ids(sq)})
	_until(func(): return _b.bl.racks.size() == 12, 900, "twelve robots racked")
	for i in 4:
		_cmd({"type": "bl_guards", "building_id": int(_b.id), "n": 1})
	_until(func(): return _b.bl.gids.size() == 4, 600, "four guards posted")
	_cmd({"type": "bl_deploy", "building_id": int(_b.id), "n": 6})
	_until(func(): return _mine("a_blackline").size() == 10, 600, "a squad deployed")
	_cmd({"type": "bl_guards", "building_id": int(_b.id), "n": -1})
	_until(func(): return _b.bl.racks.size() == 3, 900, "a guard goes back")
	_cmd({"type": "bl_tower", "building_id": int(_b.id)})
	_until(func(): return B14.rack_room(_w, _b) == 240, 5000, "rack tower built")
	_w.destroy(int(_mine("a_blackline")[0].id), "test", 1)
	_w.step()
	_cmd({"type": "bl_rebuild", "building_id": int(_b.id)})
	_fast(4)
	_until(func(): return _b.bl.lost.is_empty() and _b.queue.is_empty(), 100, "rebuilt")


func test_lifeline_recovers() -> void:
	_site()
	var c := Vector2(_b.rally) + Vector2(8, 0)
	var l := _spawn("a_bl_lifeline", c)
	var a := _spawn("a_blackline", c + Vector2(5, 0))
	var d := _spawn("a_blackline", c + Vector2(5, 2))
	a.hp = 5.0
	_w.step()
	check(bool(a.bl.crip), "badly hurt robot is crippled")
	_w.destroy(int(d.id), "test", 1)
	_w.step()
	_cmd({"type": "bl_sweep", "unit_ids": [int(l.id)], "target": c + Vector2(5, 0)})
	_until(func(): return not bool(a.bl.crip), 900, "crippled robot repaired")
	_until(func(): return l.bl.rk.size() + int(l.bl.pcs) > 0 or _mine("a_blackline").size() == 2, 900, "body or pieces taken")
	l.bl.rk = ["a_blackline"]
	_until(func(): return _mine("a_blackline").size() >= 2, 900, "rebuilt in the field")
	l.bl.rk = ["a_blackline"]
	_cmd({"type": "bl_return", "unit_ids": [int(l.id)]})
	_until(func(): return int(_b.bl.bodies) >= 1, 1500, "body delivered")


func test_marking_sightline_stays_with_gun() -> void:
	_site()
	var w := _w
	var o: Vector2 = Vector2(_b.pos) + Vector2(10.5, -3.5)
	var g: Dictionary = w.entities[w.spawn_unit("a_deadline", 0, o)]
	var s: Dictionary = w.entities[w.spawn_unit("a_sightline", 0, o + Vector2(1, 0))]
	g.bl.mate = int(s.id)
	s.bl.mate = int(g.id)
	w.submit({"type": "attack_move", "issuer": 0, "unit_ids": [int(g.id)], "target": o + Vector2(0, 11)})
	var far := 0.0
	for i in 160:
		w.step()
		if i > 20:
			far = maxf(far, Vector2(s.pos).distance_to(g.pos))
	check(Vector2(g.pos).distance_to(o) > 4.0, "the gun moves up (%.1f tiles)" % Vector2(g.pos).distance_to(o))
	check(far < 5.0, "the unarmed Sightline stays by its gun (%.1f tiles at most)" % far)


func test_truck_nightline_pair() -> void:
	_site()
	var c := Vector2(_b.rally) + Vector2(6, 0)
	var t := _spawn("a_bl_truck", c)
	for i in 8:
		_w.step()
	check(bool(t.get("hid", false)) and t.has("blnf"), "truck is disguised and holds fire")
	_cmd({"type": "bl_open", "unit_ids": [int(t.id)]}, "", 8)
	check(not t.has("blnf"), "weapons free")
	_cmd({"type": "bl_park", "unit_ids": [int(t.id)]}, "", 70)
	check_eq(int(t.bl.park), 2, "parked")
	_cmd({"type": "bl_unhitch", "unit_ids": [int(t.id)]}, "", 5)
	var tr: Dictionary = _mine("a_bl_tractor")[0]
	_cmd({"type": "move", "unit_ids": [int(tr.id)], "target": _open_ground(tr.pos, 8.0)}, "", 80)
	_cmd({"type": "bl_hitch", "unit_ids": [int(tr.id)]})
	_until(func(): return bool(t.bl.hit), 900, "hitched")
	_cmd({"type": "bl_park", "unit_ids": [int(t.id)]}, "", 5)
	check_eq(int(t.bl.park), 0, "ready to drive")
	var n := _spawn("a_nightline", c + Vector2(0, 5))
	_cmd({"type": "bl_silent", "unit_ids": [int(n.id)]}, "", 8)
	check(bool(n.get("hid", false)), "silent running hides it")
	_cmd({"type": "bl_smoke", "unit_ids": [int(n.id)]})
	check_eq(int(n.bl.smk), 2, "smoke used")
	var sq := []
	for i in 6:
		sq.append(_spawn("a_blackline", Vector2(n.pos) + Vector2(2, i * 0.5)))
	_cmd({"type": "load", "unit_ids": _ids(sq), "carrier": int(n.id), "carrier_id": int(n.id)}, "board the Nightline")
	_until(func(): return (n.get("cargo", []) as Array).size() == 6, 600, "six aboard")
	_cmd({"type": "unload", "unit_ids": [int(n.id)], "carrier": int(n.id), "carrier_id": int(n.id), "target": Vector2(n.pos)}, "unload the Nightline")
	_until(func(): return (n.get("cargo", []) as Array).is_empty(), 600, "all out")
	# rifleman cannot ride
	var rf := _spawn("rifleman", Vector2(n.pos) + Vector2(1, 1))
	check(_w.preview_command({"type": "load", "issuer": 0, "unit_ids": [int(rf.id)], "carrier": int(n.id), "carrier_id": int(n.id)}) != "", "only Blackline robots ride")
	# the pair
	var g := _spawn("a_deadline", c + Vector2(6, 0))
	var s := _spawn("a_sightline", c + Vector2(7, 0))
	g.bl.mate = int(s.id)
	s.bl.mate = int(g.id)
	var e := _spawn(TANK, _open_ground(g.pos, 11.0), 1)
	e.blnf = true
	_until(func(): return not _w.entities.has(int(e.id)) or float(e.hp) < float(e.max_hp), 400, "Deadline hits what the Sightline marks")
	g.ammo = 5
	_until(func(): return int(s.bl.shells) < 10, 300, "Sightline hands over shells")
	_w.destroy(int(g.id), "test", 1)
	_until(func(): return _mine("a_deadline").size() == 1 and _mine("a_sightline").is_empty(), 400, "Sightline takes over the gun")


func test_modes_and_magazines() -> void:
	_site()
	var c := Vector2(_b.rally) + Vector2(8, 0)
	var r := _spawn("a_blackline", c)
	_cmd({"type": "bl_mode", "unit_ids": [int(r.id)], "mode": "creep"}, "", 8)
	check(bool(r.get("hid", false)), "creeping robot is hidden")
	_cmd({"type": "bl_mode", "unit_ids": [int(r.id)], "mode": "run"}, "", 8)
	check(not bool(r.get("hid", false)), "a running robot is not")
	var ammo := int(r.ammo)
	var e := _spawn(TANK, c + Vector2(4, 0), 1)
	e.max_hp = 9000.0
	e.hp = 9000.0
	e.blnf = true
	_until(func(): return ammo - int(r.ammo) >= 30, 900, "thirty rounds fired")
	_until(func(): return int(r.bl.mags) == 0, 200, "second magazine in")
	r.ammo = 0
	var near := _spawn("rifleman", Vector2(r.pos) + Vector2(1, 0), 1)
	near.blnf = true
	_until(func(): return not _w.entities.has(int(near.id)) or bool(near.get("wounded", false)), 400, "pistol or blade up close")


func test_save_and_replay_match() -> void:
	_site()
	_train("a_bl_squad")
	_train("a_bl_dropship")
	_fast(6)
	for i in 40:
		_w.step()
	var w2 := SimWorld.from_dict(_w.to_dict().duplicate(true)) if SimWorld.new().has_method("to_dict") else null
	if w2 == null:
		return
	for i in 300:
		_w.step()
		w2.step()
	check_eq(w2.state_hash(), _w.state_hash(), "a saved match plays on the same")


func test_other_matches_untouched() -> void:
	var w := make_world({})
	for i in 40:
		w.step()
	check(not w.sys_state.has("blackline14"), "no Blackline state without Blackline units")
