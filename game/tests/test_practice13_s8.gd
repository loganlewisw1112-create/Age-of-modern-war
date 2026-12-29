extends "res://tests/test_base.gd"
## G13 PLAY-08: the slice 8 practice match (practice13_s8.gd), as PLAY_G13_S8.bat starts it, and the owner's five steps by orders.

const Strike13 = preload("res://sim/systems/strike13.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Foot13 = preload("res://sim/systems/foot13.gd")


func _cfg(more := {}) -> Dictionary:
	var c := SimWorld.default_config()
	c.map = "proc_plains_m"
	c.dev_map = true
	c.sides[0].faction = "human_a"
	c.sides[1].faction = "machine"
	c.sides[0].stage = 10
	c.sides[1].stage = 10
	c.strike13 = true
	c.practice13_s8 = true
	c.practice13_s8_base = true
	c.merge(more, true)
	return c


func _until(w: SimWorld, cond: Callable, limit := 6000) -> bool:
	for i in limit / 5:
		if cond.call():
			return true
		w.run_ticks(5)
	return cond.call()


func _one(w: SimWorld, def: String) -> Dictionary:
	var l := w.buildings_of(0, def)
	return l[0] if l.size() == 1 else {}


func test_setup() -> void:
	check(SimWorld.validate_config(_cfg()) == "", "a valid match: %s" % SimWorld.validate_config(_cfg()))
	check(SimWorld.validate_config(_cfg({"strike13": false})).contains("needs strike13"), "not without the rule")
	var w := SimWorld.new_match(_cfg())
	var p: Dictionary = w.sys_state.strike13.prac
	check_eq(p.missing, [], "room for everything")
	var list := []
	for def in ["a_anvil_drop_facility", "a_juggernaut_hangar", "a_ugv_works", "a_ugv_bay", "motor_pool", "a_airfield"]:
		check(not _one(w, def).is_empty(), "one %s" % def)
	for b in w.buildings_of(0):
		for r in w.entities.values():
			if r.kind == "resource" or r.kind == "wreck":
				check(not Rect2(Foot13.rect(b)).has_point(r.pos), "%s stands on no pile" % b.def)
			elif r.kind == "building" and int(r.id) != int(b.id):
				check(not Rect2(Foot13.rect(b)).intersects(Rect2(Foot13.rect(r))), "%s apart from %s" % [b.def, r.def])
	var field := _one(w, "a_airfield")
	var lo: Dictionary = SimWorld.Airfield.layout(w, int(field.id))
	var paved: Array = [lo.apron] + lo.runways.map(func(l): return Rect2(l[0], Vector2.ZERO).expand(l[1]).grow(0.9))
	check(paved.size() >= 2 and paved.all(func(r): return r.has_area()), "an apron and a runway: %s" % str(paved))
	for b in w.buildings_of(0):
		for r in paved:
			check(not (r as Rect2).intersects(Foot13.rectf(b)), "%s stands clear of the airfield's paving %s" % [b.def, r])
	w.run_ticks(40)
	check(int(w.factions[0].power_prod) >= int(w.factions[0].power_use), "power %d of %d" % [w.factions[0].power_use, w.factions[0].power_prod])
	var bay: Dictionary = w.sys_state.ugv13.bays[int(p.bay)]
	check_eq([int(bay.lvl), SimWorld.Ugv13.Bay13.inside(bay).size()], [2, 8], "the Bay at level 2 with its fleet")
	check(SimWorld.Jugg13.row_of(w, w.entities[p.hangar]).has("b"), "a Juggernaut on the line")
	check_eq(p.ew.size(), 4, "the EW party")
	check(p.ew.all(func(id): return w.entities.has(id) and w.entities[id].order.type == "hold"), "it stands")
	var called: Dictionary = w.entities[p.ew[0]]
	called.order = {"type": "move", "target": Vector2(called.pos) + Vector2(20, 0)}   # what the AI does
	w.run_ticks(2)
	check_eq(called.order.type, "hold", "called away, it holds again")
	var spots: Array = p.ew.map(func(id): return Vector2(w.entities[id].pos))
	w.run_ticks(300)
	check(p.ew.all(func(id): return not w.entities.has(id) or w.entities[id].pos.distance_to(spots[p.ew.find(id)]) < 1.0), "and stays, whatever the AI orders")
	check(w.entities.has(int(p.exit)) and Vector2(w.entities[p.exit].pos).distance_to(w.entities[p.bay].pos) <= 60.0, "the entrance within the tunnel's reach")
	var w2 := SimWorld.new_match(_cfg())
	w2.run_ticks(40)
	w2.entities[p.ew[0]].order = {"type": "move", "target": Vector2(w2.entities[p.ew[0]].pos) + Vector2(20, 0)}
	w2.run_ticks(302)
	check_eq(w2.state_hash(), w.state_hash(), "the same match again")
	check(not SimWorld.new_match(_cfg({"practice13_s8_base": false})).sys_state.strike13.has("prac"), "nothing without the flag")


## The owner's five steps, by the orders the buttons and clicks send.
func test_the_five_steps() -> void:
	var w := SimWorld.new_match(_cfg())
	var p: Dictionary = w.sys_state.strike13.prac
	w.run_ticks(20)
	var yard: Dictionary = w.sys_state.anvil13.yards.values()[0]
	var ship: Dictionary = w.entities[int(yard.ships[0])]
	var give := func(c: Dictionary) -> void:
		c.issuer = 0
		check_eq(w.preview_command(c), "", "%s allowed" % c.type)
		w.submit(c)
	# 1 the hangar finishes a Juggernaut, it walks out, an Anvil lifts it
	var jug := func() -> int:
		return w.sys_state.jugg13.ids[0] if not w.sys_state.jugg13.ids.is_empty() else -1
	check(_until(w, func(): return jug.call() >= 0, 2000), "finished")
	var j: int = jug.call()
	w.run_ticks(200)
	give.call({"type": "anvil_carry", "unit_ids": [int(ship.id)], "target_id": j})
	check(_until(w, func(): return SimWorld.Anvil13.load_of(ship) != null and ship.anvil13.ph == "air"), "lifted")
	# 2 down at the front, brace, home to refuel
	var front := Vector2(-1, -1)
	for r in range(2, 30):
		for a in 16:
			var at: Vector2 = Vector2(w.entities[p.ew[0]].pos) + Vector2.from_angle(a * PI / 8.0) * (9.0 + r)
			if front.x < 0 and w.preview_command({"type": "anvil_drop", "issuer": 0, "unit_ids": [int(ship.id)], "target": at}) == "":
				front = at
	check(front.x >= 0, "a place at the front")
	give.call({"type": "anvil_drop", "unit_ids": [int(ship.id)], "target": front})
	check(_until(w, func(): return w.entities.has(j) and SimWorld.Anvil13.load_of(ship) == null), "set down")
	w.run_ticks(60)
	give.call({"type": "jugg_brace", "unit_ids": [j], "on": true})
	give.call({"type": "anvil_home", "unit_ids": [int(ship.id)]})
	check(_until(w, func(): return ship.anvil13.ph == "pad"), "home (%s, tick %d, %s)" % [ship.anvil13, w.tick, w.preview_command({"type": "jugg_smoke", "issuer": 0, "unit_ids": [j]})])
	check(_until(w, func(): return p.ew.any(func(id): return not w.entities.has(id)), 3000), "the Juggernaut's guns reach the party")
	# 3 a fleet target: a lost drone comes back with no click
	var works: int = int(SimWorld.Ugv13.Bay13.works_of(w, w.entities[p.bay]).id)
	give.call({"type": "ugv_target", "building_id": works, "item": "a_ugv_l_picket", "count": 5})
	var fleet := func() -> int: return SimWorld.Ugv13.fleet_count(w, w.sys_state.ugv13, w.entities[works], w.sys_state.ugv13.works[works], "a_ugv_l_picket")
	check(_until(w, func(): return SimWorld.Ugv13.Bay13.inside(w.sys_state.ugv13.bays[p.bay]).filter(func(e): return e.def == "a_ugv_l_picket").size() + w.units_of(0).filter(func(e): return e.def == "a_ugv_l_picket").size() >= 5, 4000), "five Pickets (%d)" % fleet.call())
	# 4 the stored fleet comes out
	give.call({"type": "ugv_sortie", "building_id": int(p.bay)})
	check(_until(w, func(): return w.units_of(0).filter(func(e): return e.has("ugv13")).size() >= 6), "out on the map")
	var d: Dictionary = w.units_of(0).filter(func(e): return e.has("ugv13"))[0]
	w.destroy(int(d.id), "killed", 1)
	# 5 through the tunnel to the far entrance
	for e in w.units_of(0).filter(func(e): return e.has("ugv13")).slice(0, 2):
		w.submit({"type": "ugv_store", "issuer": 0, "unit_ids": [int(e.id)]})
	check(_until(w, func(): return w.preview_command({"type": "ugv_deploy", "issuer": 0, "building_id": int(p.bay), "exit_id": int(p.exit)}) == ""), "some in the Bay again")
	give.call({"type": "ugv_deploy", "building_id": int(p.bay), "exit_id": int(p.exit)})
	check(_until(w, func(): return not w.sys_state.ugv13.nodes.is_empty(), 3000), "up at the far entrance, with a relay node")
