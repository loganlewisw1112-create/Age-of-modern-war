extends "res://tests/test_base.gd"
## G13 slice 8 ANV-01 to ANV-03 (sim/systems/anvil13.gd): the Drop Facility and its two ships, flight, weapons, service, carry and drop,
## recovery, the apron, the pad services (ANV-04); saves in the middle of everything; Modern Human only; nothing without the rule.

const SaveSystem = preload("res://sim/save_system.gd")
const Strike13 = preload("res://sim/systems/strike13.gd")
const Anvil13 = preload("res://sim/systems/anvil13.gd")
const Snap13 = preload("res://sim/systems/strike13_snap.gd")
const Movement = preload("res://sim/systems/movement.gd")
const Combat = preload("res://sim/systems/combat.gd")
const View13 = preload("res://presentation/view/strike13_view.gd")
const Comp13 = preload("res://presentation/art/composite13.gd")
const RenderSnap = preload("res://sim/render_snap.gd")

const YARD := "a_anvil_drop_facility"
const AT := Vector2i(24, 26)
const MECH := "a_g71_heavy_mech"


func _field(extra := {}) -> SimWorld:
	var c := {"strike13": true}
	c.merge(extra, true)
	var w := make_world(c)
	var grass := PackedByteArray()
	grass.resize(w.map.terrain.size())
	grass.fill(Terrain.GRASS)
	w.map.terrain = grass
	for id in w.entities.keys():
		if w.entities[id].kind != "building":
			w.destroy(id, "test")
	Movement.on_terrain_changed(w)
	for fid in w.factions:
		w.factions[fid].pop = 0
		w.factions[fid].pop_cap_floor = 200
	w.credit(0, {"credits": 100000, "salvage": 100000, "ore": 100000, "fuel": 100000, "ammo": 100000}, "test")
	w.run_ticks(2)
	return w


## [world, facility, Anvil 1, Anvil 2], powered.
func _yard(extra := {}) -> Array:
	var w := _field(extra)
	for i in 3:
		w.spawn_building("generator", 0, Vector2i(16, 14 + 4 * i), true)
	var b: Dictionary = w.entities[w.spawn_building(YARD, 0, AT, true)]
	w.run_ticks(2)
	var row: Dictionary = w.sys_state.anvil13.yards[int(b.id)]
	return [w, b, w.entities[int(row.ships[0])], w.entities[int(row.ships[1])]]


func _do(w: SimWorld, type: String, args: Dictionary) -> String:
	var c := {"type": type, "issuer": 0}
	c.merge(args, true)
	var why := w.preview_command(c)
	if why == "":
		w.submit(c)
		w.run_ticks(1)
	return why


func _until(w: SimWorld, f: Callable, most := 1500) -> bool:
	for i in most:
		if f.call():
			return true
		w.run_ticks(1)
	return f.call()


## Every place unit id is held: on the map or in a ship. Always 1 for a living unit.
func _count(w: SimWorld, id: int) -> int:
	var n := int(w.entities.has(id))
	for k in w.entities:
		for u in w.entities[k].get("cargo", []):
			n += int(int(u.id) == id)
	return n


func _again(w: SimWorld) -> SimWorld:
	var r := SaveSystem.decode_bytes(SaveSystem.encode_dict(w.to_dict()))
	return SimWorld.from_dict(r.get("body", r.get("dict", r)))


## The world and a save of it made now stay the same for n ticks.
func _same(w: SimWorld, n: int, what: String) -> void:
	var z := _again(w)
	check(z != null, what + ": the save loads")
	if z == null:
		return
	check_eq(z.state_hash(), w.state_hash(), what + ": same after loading")
	for i in 4:
		w.run_ticks(n / 4)
		z.run_ticks(n / 4)
		check_eq(z.state_hash(), w.state_hash(), what + ": same %d ticks later" % ((i + 1) * n / 4))


# ================================================================ ANV-01
func test_facility_brings_both_ships_once() -> void:
	var g := _yard()
	var w: SimWorld = g[0]
	check_eq([int(g[1].fp13[0]), int(g[1].fp13[1])] if g[1].fp13 is Array else [g[1].fp13.x, g[1].fp13.y], [16, 11], "16 x 11 tiles")
	check_eq([g[2].def, g[3].def], Anvil13.SHIPS, "Anvil 1 and Anvil 2")
	check_eq(int(w.factions[0].pop), 16, "both count in the population")
	for k in 2:
		var e: Dictionary = g[2 + k]
		check_eq(e.anvil13.ph, "pad", "on its pad")
		check(bool(e.air_landed) and Combat.stats(e) != {}, "landed")
		check(Vector2(e.pos).distance_to(Vector2(AT) + Vector2(4.65 + 7.0 * k, 3.03)) < 0.01, "on pad %d" % (k + 1))
	check_eq(int(Snap13.provide(w).b[int(g[1].id)].pads), 3, "the picture shows both")
	w.run_ticks(100)
	check_eq(w.sys_state.anvil13.ids.size(), 2, "only once")
	var z := _again(w)
	z.run_ticks(50)
	check_eq(z.sys_state.anvil13.ids.size(), 2, "a loaded save brings no new ones")


func test_building_it_costs_and_waits() -> void:
	var w := _field()
	w.factions[0].stage = 10
	var cost: Dictionary = w.cost_of(0, YARD)
	check_eq(int(cost.credits), 5200, "int(cost.credits), 5200")
	if cost.has("timber"):
		check_eq(int(cost.timber), 1300, "a quarter of the credits in timber")
	w.spawn_building(YARD, 0, AT, false)
	w.run_ticks(30)
	check_eq(w.sys_state.anvil13.ids.size(), 0, "no ships before it is finished")


func test_a_lost_ship_is_ordered_again() -> void:
	var g := _yard()
	var w: SimWorld = g[0]
	var bid := int(g[1].id)
	check(_do(w, "anvil_order", {"building_id": bid, "ship": 1}).contains("still flying"), "not while it lives")
	w.destroy(int(g[2].id), "test")
	w.run_ticks(1)
	var had := int(w._balance(w.factions[0], "credits"))
	check_eq(_do(w, "anvil_order", {"building_id": bid, "ship": 1}), "", "_do(w, anvil_order, {building_id: bid, ship: 1}), ")
	check_eq(had - int(w._balance(w.factions[0], "credits")), 2000, "pays the ship's price")
	check(_do(w, "anvil_order", {"building_id": bid, "ship": 1}).contains("already on order"), "_do(w, anvil_order, {building_id: bid, ship: 1}).contains(al")
	w.run_ticks(60 * 20 - 10)
	check_eq(w.sys_state.anvil13.ids.size(), 1, "takes its time")
	w.run_ticks(20)
	var id := int(w.sys_state.anvil13.yards[bid].ships[0])
	check(id > 0 and w.entities[id].def == Anvil13.SHIPS[0] and w.entities[id].anvil13.ph == "pad", "the new one stands on pad 1")
	w.destroy(id, "test")
	w.run_ticks(1)
	had = int(w._balance(w.factions[0], "credits"))
	_do(w, "anvil_order", {"building_id": bid, "ship": 1})
	check_eq(_do(w, "anvil_cancel", {"building_id": bid, "ship": 1}), "", "_do(w, anvil_cancel, {building_id: bid, ship: 1}), ")
	check_eq(int(w._balance(w.factions[0], "credits")), had, "cancelling pays it all back")
	check(w.preview_command({"type": "queue_unit", "issuer": 0, "building_id": bid, "item": Anvil13.SHIPS[0]}) != "", "no third ship through the ordinary queue")


# ================================================================ ANV-02
func test_take_off_fly_land() -> void:
	var g := _yard()
	var w: SimWorld = g[0]
	var e: Dictionary = g[2]
	var goal := Vector2(50.5, 44.5)
	check_eq(_do(w, "move", {"unit_ids": [int(e.id)], "target": goal}), "", "_do(w, move, {unit_ids: [int(e.id)], target: goal}), ")
	check_eq(e.anvil13.ph, "lift", "takes off first")
	var p0: Vector2 = e.pos
	w.run_ticks(20)
	check_eq(e.pos, p0, "straight up")
	check(Anvil13.height_m(e) > 2.8 and Anvil13.height_m(e) < 8.0, "on its way up")
	check(not e.has("air_landed"), "no ground target any more")
	check_eq(int(Snap13.provide(w).b[int(g[1].id)].pads), 2, "pad 1 is empty in the picture")
	check(_until(w, func(): return Vector2(e.pos).distance_to(goal) < 0.6), "gets there")
	check_eq(Anvil13.height_m(e), 8.0, "at flying height")
	check(float(e.fuel) < 500.0, "burns fuel")
	check(_do(w, "anvil_land", {"unit_ids": [int(e.id)], "target": Vector2(w.entities[int(g[1].id)].pos)}) != "", "not on a building")
	var t := w.spawn_unit("mbt", 0, Vector2(40.5, 44.5))
	check_eq(_do(w, "anvil_land", {"unit_ids": [int(e.id)], "target": Vector2(40.5, 44.5)}), Anvil13.R_UNITS, "not on a tank")
	w.destroy(t, "test")
	check_eq(_do(w, "anvil_land", {"unit_ids": [int(e.id)], "target": Vector2(40.5, 44.5)}), "", "_do(w, anvil_land, {unit_ids: [int(e.id)], target: Vector2(4")
	check(_until(w, func(): return e.anvil13.ph == "down"), "lands in the open")
	check(bool(e.air_landed), "bool(e.air_landed)")
	check_eq(_do(w, "anvil_home", {"unit_ids": [int(e.id)]}), "", "_do(w, anvil_home, {unit_ids: [int(e.id)]}), ")
	check(_until(w, func(): return e.anvil13.ph == "pad"), "and back on its pad")
	check_eq(int(Snap13.provide(w).b[int(g[1].id)].pads), 3, "int(Snap13.provide(w).b[int(g[1].id)].pads), 3")
	check(Vector2(e.pos).distance_to(p0) < 0.01, "exactly where it stood")


func test_service_only_on_the_pad() -> void:
	var g := _yard()
	var w: SimWorld = g[0]
	var e: Dictionary = g[2]
	e.fuel = 200.0
	e.ammo = 10
	e.anvil13.m = 3
	w.run_ticks(45)
	check(float(e.fuel) > 200.0 and int(e.ammo) > 10, "fuel and pods")
	w.run_ticks(900)
	check_eq([float(e.fuel), int(e.ammo), int(e.anvil13.m)], [500.0, 48, 12], "full again")
	e.fuel = 200.0
	for x in w.buildings_of(0, "generator"):
		w.destroy(int(x.id), "test")
	w.run_ticks(30)
	var f0 := float(e.fuel)
	w.run_ticks(60)
	check_eq(float(e.fuel), f0, "not without power")
	# in the air over the headquarters nothing fills it
	var hq: Dictionary = w.entities[int(w.buildings_of(0, "hq")[0].id)] if not w.buildings_of(0, "hq").is_empty() else g[1]
	_do(w, "move", {"unit_ids": [int(e.id)], "target": Vector2(hq.pos)})
	_until(w, func(): return e.anvil13.ph == "air" and not bool(e.moving), 800)
	var f1 := float(e.fuel)
	w.run_ticks(100)
	check(float(e.fuel) < f1, "no depot fuels a flying Anvil")


func test_low_fuel_goes_home_and_empty_lands() -> void:
	var g := _yard()
	var w: SimWorld = g[0]
	var e: Dictionary = g[2]
	_do(w, "move", {"unit_ids": [int(e.id)], "target": Vector2(50.5, 40.5)})
	_until(w, func(): return Vector2(e.pos).distance_to(Vector2(50.5, 40.5)) < 0.6)
	e.fuel = 99.0
	w.run_ticks(2)
	check_eq(e.anvil13.get("job", {}).get("t", ""), "home", "a fifth left: goes home")
	check(_until(w, func(): return e.anvil13.ph == "pad"), "_until(w, func(): return e.anvil13.ph == pad)")
	var h: Dictionary = g[3]
	_do(w, "move", {"unit_ids": [int(h.id)], "target": Vector2(50.5, 40.5)})
	_until(w, func(): return Vector2(h.pos).distance_to(Vector2(50.5, 40.5)) < 0.6)
	h.anvil13.low = "home"
	h.fuel = 24.0
	check(_until(w, func(): return h.anvil13.ph == "down", 300), "nearly empty: lands where it is")
	check(float(h.fuel) > 0.0, "float(h.fuel) > 0.0")


func test_all_weapons_fire() -> void:
	var g := _yard({"no_fog": true})
	var w: SimWorld = g[0]
	var e: Dictionary = g[2]
	var foe := w.spawn_unit("mbt", 1, Vector2(50.5, 40.5))
	w.entities[foe].hp = 60000.0
	w.entities[foe].max_hp = 60000.0
	w.run_ticks(40)
	check_eq(int(e.anvil13.m), 12, "nothing from the pad")
	_do(w, "attack_move", {"unit_ids": [int(e.id)], "target": Vector2(47.5, 40.5)})
	var seen := {}
	var phases := {}
	for i in 1100:
		if i == 900:   # the pods shoot from further out than the guns reach
			_do(w, "move", {"unit_ids": [int(e.id)], "target": Vector2(47.5, 40.5)})
		w.run_ticks(1)
		if e.anvil13.has("bay"):
			phases[e.anvil13.bay.ph] = true
		for ev in w.events:
			if ev.type == "ShotFired" and int(ev.shooter) == int(e.id):
				seen[String(ev.get("weapon", ev.get("cls", "?")))] = int(seen.get(String(ev.get("weapon", ev.get("cls", "?"))), 0)) + 1
	for wid in ["anvil_pods", "anvil_turret", "anvil_nose", "anvil_bay"]:
		check(int(seen.get(wid, 0)) > 0, "%s fires: %s" % [wid, seen])
	check_eq(phases.keys(), ["rise", "fire", "in"], "the bay rises, fires, goes in")
	check(int(e.anvil13.m) <= 8 and int(e.anvil13.m) >= 4, "four missiles a time, then it reloads: %d left" % int(e.anvil13.m))
	check_eq(_do(w, "anvil_bay", {"unit_ids": [int(e.id)], "on": false}), "", "_do(w, anvil_bay, {unit_ids: [int(e.id)], on: false}), ")
	_until(w, func(): return not e.anvil13.has("bay"))
	var m := int(e.anvil13.m)
	check(m > 0, "with missiles left")
	var out := false
	for i in 500:
		w.run_ticks(1)
		out = out or e.anvil13.has("bay")
	check(not out, "the bay stays shut")
	check_eq(int(e.anvil13.m), m, "held back by order")
	check_eq(_do(w, "anvil_bay", {"unit_ids": [int(e.id)], "on": true}), "", "free again")
	check(_until(w, func(): return e.anvil13.has("bay"), 500), "and out it comes")


func test_smoke_and_lights() -> void:
	var g := _yard()
	var w: SimWorld = g[0]
	var e: Dictionary = g[2]
	check_eq(_do(w, "anvil_smoke", {"unit_ids": [int(e.id)]}), "", "_do(w, anvil_smoke, {unit_ids: [int(e.id)]}), ")
	check_eq(int(e.anvil13.sm), 2, "int(e.anvil13.sm), 2")
	check_eq(w.sys_state.senses7.smoke.size(), 1, "a real cloud")
	check(_do(w, "anvil_smoke", {"unit_ids": [int(e.id)]}) != "", "not two at once")
	w.run_ticks(620)
	check_eq(int(e.anvil13.sm), 3, "the charge comes back")
	check_eq(_do(w, "anvil_lights", {"unit_ids": [int(e.id)], "on": true}), "", "_do(w, anvil_lights, {unit_ids: [int(e.id)], on: true}), ")
	check(bool(Snap13.provide(w).u[int(e.id)].lights), "bool(Snap13.provide(w).u[int(e.id)].lights)")


# ================================================================ ANV-03
func _carry(def_id: String, kind: String) -> void:
	var g := _yard()
	var w: SimWorld = g[0]
	var e: Dictionary = g[2]
	var uid := w.spawn_unit(def_id, 0, Vector2(20.5, 44.5))
	var u: Dictionary = w.entities[uid]
	var hp := float(u.hp)
	w.run_ticks(12)
	var pop := int(w.factions[0].pop)
	var goal := Vector2(50.25, 45.5)
	check_eq(_do(w, "anvil_carry", {"unit_ids": [int(e.id)], "target_id": uid, "target": goal}), "", "one order")
	var hung := false
	for i in 2500:
		w.run_ticks(1)
		if _count(w, uid) != 1:
			check_eq(_count(w, uid), 1, "counted once at tick %d" % w.tick)
			return
		if i % 37 == 0:
			w.cache.erase("eco_pop")
			w.run_ticks(11)
			check_eq(int(w.factions[0].pop), pop, "the population stays the same")
		if not hung and Anvil13.load_of(e) != null and e.anvil13.ph == "air":
			hung = true
			var x: Dictionary = Snap13.provide(w).u[int(e.id)].load
			check_eq([x.kind, x.off, x.def], [kind, -2.5 if kind == "tank" else -5.95, def_id], "drawn below the ship")
			check(Anvil13.height_m(e) + float(x.off) > 2.0, "clear of the ground")
		if hung and w.entities.has(uid):
			break
	check(hung, "it hung under the ship")
	check(w.entities.has(uid), "set down")
	check(Vector2(w.entities[uid].pos).distance_to(goal) < 0.01, "exactly there")
	check_eq(float(w.entities[uid].hp), hp, "unharmed by the engines")
	_do(w, "move", {"unit_ids": [uid], "target": Vector2(46.5, 48.5)})
	check(_until(w, func(): return Vector2(w.entities[uid].pos).distance_to(Vector2(46.5, 48.5)) < 1.0, 600), "and drives on")


func test_carry_a_tank() -> void:
	_carry("mbt", "tank")


func test_carry_a_heavy_mech() -> void:
	_carry(MECH, "mech")


func test_juggernaut_row_is_ready() -> void:
	var c: Dictionary = Strike13.table("rules").anvil.carry
	check_eq(c.units.a_juggernaut.kind, "mech", "c.units.a_juggernaut.kind, mech")
	check(bool(c.units.a_juggernaut.crouch), "bool(c.units.a_juggernaut.crouch)")
	check_eq([float(c.kinds.mech.offset_m), int(c.kinds.mech.bays)], [-5.95, 2], "[float(c.kinds.mech.offset_m), int(c.kinds.mech.bays)], [-5.")


func test_refusals_are_plain() -> void:
	var g := _yard()
	var w: SimWorld = g[0]
	var e := int(g[2].id)
	var tank := w.spawn_unit("mbt", 0, Vector2(20.5, 44.5))
	var men := w.spawn_unit("rifleman", 0, Vector2(18.5, 44.5))
	var foe := w.spawn_unit("mbt", 1, Vector2(60.5, 20.5))
	var gate := Vector2(g[1].pos)
	check(_do(w, "anvil_carry", {"unit_ids": [tank], "target_id": tank}).contains("Anvil"), "needs a ship")
	check(_do(w, "anvil_carry", {"unit_ids": [e], "target_id": men}).contains("cannot lift"), "_do(w, anvil_carry, {unit_ids: [e], target_id: men}).contain")
	check(_do(w, "anvil_carry", {"unit_ids": [e], "target_id": foe}).contains("your own"), "_do(w, anvil_carry, {unit_ids: [e], target_id: foe}).contain")
	check(_do(w, "anvil_carry", {"unit_ids": [e], "target_id": int(g[3].id)}).contains("cannot lift"), "_do(w, anvil_carry, {unit_ids: [e], target_id: int(g[3].id)}")
	check_eq(_do(w, "anvil_carry", {"unit_ids": [e], "target_id": tank, "target": gate}), Anvil13.R_BLOCKED, "not onto a building")
	check_eq(_do(w, "anvil_carry", {"unit_ids": [e], "target_id": tank, "target": Vector2(18.5, 44.5)}), Anvil13.R_UNITS, "not onto men")
	check_eq(_do(w, "anvil_drop", {"unit_ids": [e], "target": Vector2(50.5, 45.5)}), "There is nothing on the hook.", "_do(w, anvil_drop, {unit_ids: [e], target: Vector2(50.5, 45.")
	w.map.terrain[45 * int(w.map.w) + 50] = Terrain.WATER
	Movement.on_terrain_changed(w)
	check_eq(_do(w, "anvil_carry", {"unit_ids": [e], "target_id": tank, "target": Vector2(50.5, 45.5)}), Anvil13.R_BLOCKED, "not into water")
	check_eq(_do(w, "anvil_carry", {"unit_ids": [e], "target_id": tank}), "", "_do(w, anvil_carry, {unit_ids: [e], target_id: tank}), ")
	check(_do(w, "anvil_carry", {"unit_ids": [int(g[3].id)], "target_id": tank}).contains("Another Anvil"), "_do(w, anvil_carry, {unit_ids: [int(g[3].id)], target_id: ta")
	check(_until(w, func(): return not w.entities.has(tank)), "_until(w, func(): return not w.entities.has(tank))")
	check(_do(w, "anvil_home", {"unit_ids": [e]}).contains("load down"), "_do(w, anvil_home, {unit_ids: [e]}).contains(load down)")


func test_a_place_blocked_on_the_way() -> void:
	var g := _yard()
	var w: SimWorld = g[0]
	var e: Dictionary = g[2]
	var goal := Vector2(50.5, 45.5)
	var tank := w.spawn_unit("mbt", 0, Vector2(20.5, 44.5))
	_do(w, "anvil_carry", {"unit_ids": [int(e.id)], "target_id": tank, "target": goal})
	_until(w, func(): return not w.entities.has(tank))
	var other := w.spawn_unit("mbt", 0, goal)
	check(_until(w, func(): return String(e.anvil13.get("msg", "")).begins_with("Waiting"), 900), "hovers and says why")
	w.run_ticks(50)
	check(not w.entities.has(tank), "never on top of another tank")
	w.destroy(other, "test")
	check(_until(w, func(): return w.entities.has(tank), 300), "sets it down when the place is free")


func test_shot_down_with_a_load() -> void:
	var g := _yard()
	var w: SimWorld = g[0]
	var e: Dictionary = g[2]
	var tank := w.spawn_unit("mbt", 0, Vector2(20.5, 44.5))
	_do(w, "anvil_carry", {"unit_ids": [int(e.id)], "target_id": tank})
	_until(w, func(): return not w.entities.has(tank) and e.anvil13.ph == "air")
	w.run_ticks(12)
	var pop := int(w.factions[0].pop)
	w.destroy(int(e.id), "test")
	w.run_ticks(12)
	check_eq(_count(w, tank), 0, "lost with the ship, as in every air transport")
	check_eq(int(w.factions[0].pop), pop - 8 - int(Content.unit("mbt").pop), "neither counts any more")
	check_eq(int(w.sys_state.anvil13.yards[int(g[1].id)].ships[0]), -1, "the yard knows")


func test_a_new_order_breaks_off() -> void:
	var g := _yard()
	var w: SimWorld = g[0]
	var e: Dictionary = g[2]
	var tank := w.spawn_unit("mbt", 0, Vector2(20.5, 44.5))
	_do(w, "anvil_carry", {"unit_ids": [int(e.id)], "target_id": tank, "target": Vector2(50.5, 45.5)})
	check(_until(w, func(): return e.anvil13.ph == "over"), "_until(w, func(): return e.anvil13.ph == over)")
	_do(w, "move", {"unit_ids": [int(e.id)], "target": Vector2(30.5, 48.5)})
	check(_until(w, func(): return Vector2(e.pos).distance_to(Vector2(30.5, 48.5)) < 0.6), "climbs and goes")
	check(w.entities.has(tank) and not e.anvil13.has("job"), "the tank stays")


func test_recover_a_disabled_tank_to_the_apron() -> void:
	var g := _yard()
	var w: SimWorld = g[0]
	var e: Dictionary = g[2]
	var bid := int(g[1].id)
	var tank := w.spawn_unit("mbt", 0, Vector2(20.5, 46.5))
	w.entities[tank].comp.mobility = 0
	check_eq(_do(w, "anvil_carry", {"unit_ids": [int(e.id)], "target_id": tank, "building_id": bid}), "", "_do(w, anvil_carry, {unit_ids: [int(e.id)], target_id: tank,")
	check(_until(w, func(): return e.anvil13.ph == "clamp"), "_until(w, func(): return e.anvil13.ph == clamp)")
	check_eq(int(e.anvil13.n), 60, "the chains take longer than the clamps")
	check(bool(Snap13.provide(w).u[int(e.id)].rec), "drawn as a recovery")
	check(_until(w, func(): return not w.entities.has(tank)) and _until(w, func(): return w.entities.has(tank)), "brought home")
	check(Vector2(w.entities[tank].pos).distance_to(Vector2(AT) + Vector2(3.75, 8.5)) < 0.01, "on the first bay")
	w.run_ticks(40)
	check_eq(int(w.sys_state.anvil13.yards[bid].apron[0]), tank, "int(w.sys_state.anvil13.yards[bid].apron[0]), tank")


func test_the_apron_holds_five() -> void:
	var g := _yard()
	var w: SimWorld = g[0]
	var bid := int(g[1].id)
	var ids := []
	for i in 3:
		ids.append(w.spawn_unit("mbt", 0, Vector2(22.5 + 3 * i, 42.5)))
	var mech := w.spawn_unit(MECH, 0, Vector2(34.5, 42.5))
	check_eq(_do(w, "anvil_park", {"unit_ids": ids + [mech], "building_id": bid}), "", "_do(w, anvil_park, {unit_ids: ids + [mech], building_id: bid")
	var row: Dictionary = w.sys_state.anvil13.yards[bid]
	check_eq(row.apron, [ids[0], ids[1], ids[2], mech, mech], "a mech takes two bays")
	check(_until(w, func(): return ids.all(func(i): return Vector2(w.entities[i].pos).distance_to(Anvil13.bay_pos(row, ids.find(i), 1)) < 0.6), 1200), "they drive in")
	var late := w.spawn_unit("mbt", 0, Vector2(26.5, 46.5))
	check_eq(_do(w, "anvil_park", {"unit_ids": [late], "building_id": bid}), Anvil13.R_FULL, "_do(w, anvil_park, {unit_ids: [late], building_id: bid}), An")
	_do(w, "move", {"unit_ids": [ids[1]], "target": Vector2(22.5, 46.5)})
	w.run_ticks(60)
	check_eq(int(row.apron[1]), -1, "free when it drives off")
	check_eq(_do(w, "anvil_park", {"unit_ids": [late], "building_id": bid}), "", "_do(w, anvil_park, {unit_ids: [late], building_id: bid}), ")
	var foe := w.spawn_unit("mbt", 1, Vector2(40.5, 46.5))
	check(not Movement.is_passable_e(w, w.entities[foe], AT + Vector2i(3, 8)), "no enemy drives in")
	w.destroy(bid, "test")
	w.run_ticks(2)
	check((w.nav.get("gates", {}) as Dictionary).is_empty(), "the gate goes with the building")


# ================================================================ saves, rule, side
func test_saves_in_the_middle() -> void:
	var g := _yard()
	var w: SimWorld = g[0]
	var e: Dictionary = g[2]
	var tank := w.spawn_unit("mbt", 0, Vector2(20.5, 44.5))
	w.spawn_unit("mbt", 1, Vector2(56.5, 40.5))
	_do(w, "anvil_carry", {"unit_ids": [int(e.id)], "target_id": tank, "target": Vector2(50.5, 45.5)})
	for ph in ["lift", "air", "over", "clamp", "up", "air", "lower", "open", "up"]:
		check(_until(w, func(): return e.anvil13.ph == ph), "reaches " + ph)
		w.run_ticks(3)
		_same(w, 8 if ph != "air" else 40, "save in " + ph)
	_same(w, 400, "save after the drop")


func test_off_and_other_sides() -> void:
	var w := make_world({})
	w.run_ticks(5)
	check(not w.sys_state.has("anvil13"), "no state without the rule")
	check_eq(w.preview_command({"type": "anvil_order", "issuer": 0, "building_id": int(w.buildings_of(0)[0].id), "ship": 1}), Strike13.NOT_ON, "w.preview_command({type: anvil_home, issuer: 0, unit_ids: []")
	var sides: Array = SimWorld.default_config().sides.duplicate(true)
	sides[1].faction = "human_b"
	sides[1].ai = false
	var g := _yard({"sides": sides})
	var z: SimWorld = g[0]
	check_eq(String(z.factions[1].faction_def), "human_b", "the other side is no Modern Human one")
	for fid in z.factions:
		if String(z.factions[fid].faction_def) != "human_a":
			check(not Strike13.may_own(z, fid, Anvil13.SHIPS[0]) and not Strike13.may_own(z, fid, YARD), "not Strike13.may_own(z, fid, Anvil13.SHIPS[0]) and not Strik")
			g[1].owner = fid   # taken by the other side
			z.destroy(int(g[2].id), "test")
			z.run_ticks(30)
			var row: Dictionary = z.sys_state.anvil13.yards[int(g[1].id)]
			check_eq([row.ships, int(row.gate)], [[-1, -1], -1], "no ships and a shut apron for them")
			check_eq(int(g[3].owner), 0, "the ship on the pad stays ours")
			check_eq(z.sys_state.anvil13.ids, [int(g[3].id)], "nothing new is made")
			check_eq(z.preview_command({"type": "anvil_order", "issuer": fid, "building_id": int(g[1].id), "ship": 1}), Strike13.NOT_OURS, "no order in a taken facility")
			g[3].owner = fid
			check_eq(z.preview_command({"type": "anvil_smoke", "issuer": fid, "unit_ids": [int(g[3].id)]}), Strike13.NOT_OURS, "nor to a taken ship")
			break


# ================================================================ pictures
func test_frames_follow_the_ship() -> void:
	var x := {"anvil": 1, "ph": "air", "p": 1.0, "h": 8.0, "smoke": false, "lights": false}
	var name := func(more: Dictionary, fl := 0, hp := 1.0, bank := 0) -> String:
		var y := x.duplicate()
		y.merge(more, true)
		return String(View13.frame(y, fl, hp, bank, 0.0)[0])
	check_eq(name.call({}), "idle", "hovers")
	check_eq(name.call({}, RenderSnap.FLAG_MOVING), "move12_0", "flies")
	check_eq([name.call({}, 1, 1.0, -1), name.call({}, 1, 1.0, 1)], ["bank_l", "bank_r"], "banks")
	check_eq([name.call({"ph": "down", "h": 2.76}), name.call({"ph": "lift", "h": 4.0}), name.call({"ph": "land", "h": 5.4})], ["landed", "gear12_1", "gear12_3"], "gear by height")
	check_eq([name.call({}, 0, 0.6), name.call({}, 0, 0.4), name.call({}, 0, 0.1)], ["dmg1", "damaged", "critical"], "three damage looks")
	check_eq([name.call({"bay": ["rise", 0.9]}), name.call({"bay": ["fire", 0.0]}, RenderSnap.FLAG_FIRING), name.call({"bay": ["in", 0.9]})], ["bay12_2", "bay12_3", "bay12_0"], "the roof bay")
	check_eq([name.call({"smoke": true}), name.call({"lights": true})], ["smoke", "lights"], "smoke and floodlights")
	check_eq([name.call({"load": {"kind": "tank", "rec": false}}), name.call({"load": {"kind": "mech", "rec": false}}), name.call({"load": {"kind": "tank", "rec": true}})], ["carry_tank", "carry_mech", "recovery"], "clamps by load")
	for def in Anvil13.SHIPS:
		for r in View13.GEAR:
			check(float(r[1]) < View13.AIR, "every gear frame sits lower than the flying ones")
	check(Comp13.strip_depth(Vector2i(16, 11), 0.0, true) < Comp13.strip_depth(Vector2i(16, 11), 0.0), "vehicles on the apron are drawn on the yard in every view")


func test_the_snapshot_gives_height_and_load() -> void:
	var g := _yard()
	var w: SimWorld = g[0]
	var e: Dictionary = g[2]
	var snap := {"air": {}}
	Snap13.provide(w, snap)
	check_eq(float(snap.air[int(e.id)].alt), 0.0, "on the pad")
	_do(w, "move", {"unit_ids": [int(e.id)], "target": Vector2(50.5, 44.5)})
	w.run_ticks(80)
	snap = {"air": {}}
	Snap13.provide(w, snap)
	check(absf(float(snap.air[int(e.id)].alt) * 20.0 - 2.3 * Snap13.PX_PER_M) < 0.01, "2.3 m of lift over the painted height")
	check(not w.sys_state.has("strike13_snap"), "drawing writes nothing")


func test_holds_its_fire_on_the_pad() -> void:
	var g := _yard({"no_fog": true})
	var w: SimWorld = g[0]
	w.spawn_unit("mbt", 1, Vector2(28.5, 21.5))
	var shots := 0
	for i in 80:
		w.run_ticks(1)
		shots += w.events.filter(func(ev): return ev.type == "ShotFired" and int(ev.shooter) in [int(g[2].id), int(g[3].id)]).size()
	check_eq(shots, 0, "a parked ship shoots at nothing")
	var foe: Dictionary = w.entities.values().filter(func(x): return x.kind == "unit" and int(x.owner) == 1)[0]
	foe.hp = 60000.0
	foe.max_hp = 60000.0
	for i in 80:   # not even when it is hit
		g[2].target = int(foe.id)
		g[2].last_attacker = int(foe.id)
		g[2].last_hit_tick = w.tick
		w.run_ticks(1)
		shots += w.events.filter(func(ev): return ev.type == "ShotFired" and int(ev.shooter) == int(g[2].id)).size()
	check_eq(shots, 0, "nor back")


func test_hit_over_a_load_it_smokes_by_itself() -> void:
	var g := _yard()
	var w: SimWorld = g[0]
	var e: Dictionary = g[2]
	var tank := w.spawn_unit("mbt", 0, Vector2(20.5, 44.5))
	_do(w, "anvil_carry", {"unit_ids": [int(e.id)], "target_id": tank})
	_until(w, func(): return e.anvil13.ph == "over")
	w.run_ticks(3)
	check_eq(int(e.anvil13.sm), 3, "not without a hit")
	e.hp = float(e.hp) - 50.0
	w.run_ticks(2)
	check_eq(int(e.anvil13.sm), 2, "one charge")


func test_no_loaded_transport_on_the_hook() -> void:
	var g := _yard()
	var w: SimWorld = g[0]
	var apc := w.spawn_unit("a_apc", 0, Vector2(20.5, 44.5))
	var man := w.spawn_unit("rifleman", 0, Vector2(21.5, 44.5))
	check(SimWorld.Transport.load_now(w, w.entities[apc], w.entities[man]), "he boards")
	check(_do(w, "anvil_carry", {"unit_ids": [int(g[2].id)], "target_id": apc}).contains("Unload it first"), "its men would not be counted")


# ================================================================ ANV-04: Service Gantry, fuel robots, Repair Mites
const Pad13 = preload("res://sim/systems/anvil_pad13.gd")


func test_gantry_repairs_on_the_pad() -> void:
	var g := _yard()
	var w: SimWorld = g[0]
	var e: Dictionary = g[2]
	var row: Dictionary = w.sys_state.anvil13.yards[int(g[1].id)]
	w.run_ticks(5)
	check_eq(row.gan[0][0], "park", "nothing to do")
	e.hp = 2000.0
	var s0 := int(w.factions[0].stock.salvage)
	w.run_ticks(3)
	check_eq([row.gan[0][0], row.gan[1][0]], ["out", "park"], "only the gantry of the damaged ship rolls")
	check_eq(Anvil13.ship_text(e), "Service Gantry moves in", "the card says it")
	check_eq(float(e.hp), 2000.0, "no repair before it is there")
	_until(w, func(): return float(e.hp) >= 2200.0, 600)
	check_eq(float(e.hp), 2200.0, "whole again")
	check_eq(s0 - int(w.factions[0].stock.salvage), 40, "200 hit points cost 40 salvage")
	w.run_ticks(2)
	check_eq(row.gan[0][0], "back", "it rolls back")
	w.run_ticks(170)
	check_eq(row.gan[0][0], "park", "and parks")
	# no salvage, then no power
	e.hp = 1000.0
	_until(w, func(): return row.gan[0][0] == "work", 300)
	w.factions[0].stock.salvage = 0
	w.run_ticks(41)
	var h := float(e.hp)
	w.run_ticks(100)
	check_eq([float(e.hp), Anvil13.ship_text(e)], [h, "Repair waits: no salvage"], "it waits and says so")
	w.credit(0, {"salvage": 1000}, "test")
	w.run_ticks(40)
	check(float(e.hp) > h, "goes on")
	# taking off breaks it off
	_do(w, "move", {"unit_ids": [int(e.id)], "target": Vector2(e.pos) + Vector2(0, 14)})
	w.run_ticks(40)
	h = float(e.hp)
	check_eq(row.gan[0][0], "back", "the gantry gives way")
	w.run_ticks(100)
	check_eq(float(e.hp), h, "no repair in the air")


func test_gantry_needs_power() -> void:
	var g := _yard()
	var w: SimWorld = g[0]
	g[2].hp = 1000.0
	for x in w.buildings_of(0, "generator"):
		w.destroy(int(x.id), "test")
	w.run_ticks(400)
	check_eq(float(g[2].hp), 1000.0, "no repair without power")


func test_pad_crew_comes_with_it() -> void:
	var g := _yard()
	var w: SimWorld = g[0]
	var row: Dictionary = w.sys_state.anvil13.yards[int(g[1].id)]
	check_eq(row.crew.map(func(i): return w.entities[i].def), Pad13.CREW, "two fuel robots, four Mites")
	check_eq(int(w.factions[0].pop), 16, "they take no population")
	for i in row.crew:
		check(not Rect2(Vector2(AT), Vector2(16, 11)).has_point(w.entities[i].pos), "outside the building")
	w.run_ticks(50)
	check_eq(w.sys_state.anvil13.crew.size(), 6, "only once")
	w.destroy(int(row.crew[3]), "test")
	var c0 := int(w.factions[0].stock.salvage)   # credits also come in from the headquarters
	w.run_ticks(500)
	check_eq(int(row.crew[3]), -1, "a lost Mite takes time")
	w.run_ticks(150)
	check(w.entities.has(int(row.crew[3])) and w.entities[int(row.crew[3])].def == Pad13.MITE, "a new Mite")
	check_eq(c0 - int(w.factions[0].stock.salvage), 60, "paid once")
	var taken: Dictionary = w.entities[int(row.crew[0])]   # one that changed sides has no home here from that moment
	check(Pad13.home_row(w, taken) == row, "at home")
	taken.owner = 1
	check(Pad13.home_row(w, taken) == null, "not the other side's robot")
	taken.owner = 0
	# taken over: the robots stay with their side; a side that is not Modern Human gets none
	var old: Array = row.crew.duplicate()
	g[1].owner = 1
	w.run_ticks(700)
	check(old.all(func(i): return int(w.entities[i].owner) == 0), "the robots are still ours")
	check_eq(w.units_of(1).filter(func(e): return e.has("pad13")).size(), 0, "no robots for the other side")
	check_eq(_do(w, "anvil_crew_home", {"unit_ids": [old[0]]}), Pad13.R_GONE, "no way home into a lost facility")


func test_crew_works_by_itself_at_the_apron() -> void:
	var g := _yard()
	var w: SimWorld = g[0]
	var row: Dictionary = w.sys_state.anvil13.yards[int(g[1].id)]
	var t: Dictionary = w.entities[w.spawn_unit("mbt", 0, Vector2(AT) + Vector2(6.0, 11.7))]
	t.hp = float(t.max_hp) - 60.0
	t.fuel = 100.0
	_until(w, func(): return float(t.hp) >= float(t.max_hp) and float(t.fuel) >= float(Content.unit("mbt").fuel_max) - 0.5, 1500)
	check_eq(float(t.hp), float(t.max_hp), "repaired")
	check(float(t.fuel) >= float(Content.unit("mbt").fuel_max) - 0.5, "fuelled: %s" % t.fuel)
	w.run_ticks(400)
	for i in 6:
		var e: Dictionary = w.entities[row.crew[i]]
		check(Vector2(e.pos).distance_to(Pad13.place(w, row, i)) < 1.5, "robot %d is back at its place: %s" % [i, e.pos])
	# far away it is left alone, and a robot that the player parked stays there
	var far: Dictionary = w.entities[w.spawn_unit("mbt", 0, Vector2(AT) + Vector2(6.0, 22.0))]
	far.fuel = 100.0
	_do(w, "move", {"unit_ids": [row.crew[0]], "target": Vector2(AT) + Vector2(12.0, 21.0)})
	w.run_ticks(600)
	check_eq(String(w.entities[row.crew[0]].order.type), "idle", "it waits where the player put it")
	check(Vector2(w.entities[row.crew[0]].pos).distance_to(Vector2(AT) + Vector2(12.0, 21.0)) < 1.5, "at that place")
	check(float(far.fuel) <= 100.0, "nobody drove to the far tank")
	# with both fuel robots parked out there, a thirsty tank at the apron calls neither of them
	_do(w, "move", {"unit_ids": [row.crew[1]], "target": Vector2(AT) + Vector2(15.0, 21.0)})
	w.run_ticks(600)
	t.fuel = 100.0
	w.run_ticks(600)
	check(float(t.fuel) <= 100.0, "no parked robot came: %s" % t.fuel)
	check(Vector2(w.entities[row.crew[1]].pos).distance_to(Vector2(AT) + Vector2(15.0, 21.0)) < 1.5, "the second one waits there too")


func test_refuel_order() -> void:
	var g := _yard()
	var w: SimWorld = g[0]
	var row: Dictionary = w.sys_state.anvil13.yards[int(g[1].id)]
	var bot: Dictionary = w.entities[row.crew[0]]
	var e: Dictionary = g[2]
	var u := {"unit_ids": [int(bot.id)]}
	check_eq(_do(w, "anvil_refuel", {"unit_ids": [row.crew[2]], "target_id": int(e.id)}), Pad13.R_ROBOT, "a Mite carries no fuel")
	check_eq(_do(w, "anvil_refuel", u.merged({"target_id": int(e.id)})), Pad13.R_PAD, "on its pad")
	check_eq(_do(w, "anvil_refuel", u.merged({"target_id": int(g[1].id)})), Pad13.R_WHAT, "a building")
	_do(w, "anvil_land", {"unit_ids": [int(e.id)], "target": Vector2(AT) + Vector2(8, 18)})
	w.run_ticks(30)
	e.fuel = 300.0
	check_eq(_do(w, "anvil_refuel", u.merged({"target_id": int(e.id)})), Pad13.R_AIR, "in the air")
	_until(w, func(): return e.anvil13.ph == "down", 1500)
	var stock := int(w.factions[0].stock.fuel)
	var f0 := float(e.fuel)
	check_eq(_do(w, "anvil_refuel", u.merged({"target_id": int(e.id)})), "", "landed in the field")
	check(Pad13.text(w, bot).begins_with("On its way to refuel"), "its card: %s" % Pad13.text(w, bot))
	_until(w, func(): return not bot.pad13.has("job"), 1500)
	check(float(e.fuel) >= 499.5, "full: %s" % e.fuel)
	check(absi(stock - int(w.factions[0].stock.fuel) - ceili(500.0 - f0)) <= 1, "out of the stock, not more")
	check_eq(_do(w, "anvil_refuel", u.merged({"target_id": int(e.id)})), Pad13.R_FULL, "full")
	check_eq(_do(w, "anvil_crew_home", u), "", "back")
	w.run_ticks(500)
	check(Vector2(bot.pos).distance_to(Pad13.place(w, row, 0)) < 1.5, "at the apron: %s" % bot.pos)
	# another order ends the job; a save in the middle of one plays on the same
	e.fuel = 100.0
	_do(w, "anvil_refuel", u.merged({"target_id": int(e.id)}))
	w.run_ticks(60)
	g[3].hp = 1500.0
	w.run_ticks(60)
	var z := _again(w)
	w.run_ticks(300)
	z.run_ticks(300)
	check_eq(z.state_hash(), w.state_hash(), "the loaded match is the same")
	_do(w, "anvil_refuel", u.merged({"target_id": int(e.id)}))
	_do(w, "move", u.merged({"target": Vector2(bot.pos) + Vector2(3, 0)}))
	w.run_ticks(20)
	check(not bot.pad13.has("job"), "the player's order wins")
	w.factions[1].faction_def = "machine"
	bot.owner = 1
	check_eq(w.preview_command({"type": "anvil_refuel", "issuer": 1, "unit_ids": [int(bot.id)], "target_id": int(e.id)}), Strike13.NOT_OURS, "Modern Human only")


## After a drop the ship makes room, so that the next click takes the vehicle. An order given meanwhile goes first.
func test_steps_aside_after_a_drop() -> void:
	for own in ["", "open", "up"]:   # the player's own order: none, while it lets go, while it climbs
		var g := _yard()
		var w: SimWorld = g[0]
		var e: Dictionary = g[2]
		var tank := w.spawn_unit("mbt", 0, Vector2(20.5, 44.5))
		_do(w, "anvil_carry", {"unit_ids": [int(e.id)], "target_id": tank, "target": Vector2(50.5, 45.5)})
		for ph in ["open", "up"]:
			check(_until(w, func(): return e.anvil13.ph == ph, 3000), "it sets the tank down and climbs: %s" % ph)
			if own == ph:
				_do(w, "move", {"unit_ids": [int(e.id)], "target": Vector2(60.5, 30.5)})
		var at := Vector2(w.entities[tank].pos)
		w.run_ticks(500)
		if own != "":
			check(Vector2(e.pos).distance_to(Vector2(60.5, 30.5)) < 2.0, "the player's order (%s) goes first: %s" % [own, e.pos])
		else:
			var d := Vector2(e.pos).distance_to(at)
			check(d > 4.0 and d < 8.0, "hovers beside it: %s tiles away" % d)
			check_eq([e.anvil13.ph, String(e.order.type)], ["air", "idle"], "and waits there")
		check_eq(Vector2(w.entities[tank].pos), at, "the tank stands where it was put")
