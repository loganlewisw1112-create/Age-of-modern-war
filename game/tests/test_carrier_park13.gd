extends "res://tests/test_base.gd"
## A51b: a carrier never parks in a full Workshop's repair bay when it is not being repaired. It goes back to its own floor (the floor it
## left, trip.home_floor); a full workshop is the last floor a carrier is offered. Built on the slice 2 practice match (two linked bunkers).

const Network13 = preload("res://sim/systems/network13.gd")
const CARRIER := "a_g13_carrier"


func _world() -> SimWorld:
	var c := SimWorld.default_config()
	c.sides[1].faction = "machine"
	c.sides[1].ai = true
	c.network13 = true
	c.practice13 = true
	c.practice13_s2 = true
	var w := SimWorld.new_match(c)
	w.sys_state.network13.practice.s2.raid = "done"   # no scripted raid: these tests are about parking
	return w


func _carrier(e: Dictionary) -> Dictionary:
	for floor in e.understrike_floors:
		for u in floor.get("vehicles", []):
			if String(u.def) == CARRIER:
				return u
	return {}


func _floor_id_of(e: Dictionary, unit: Dictionary) -> int:
	for floor in e.understrike_floors:
		if (floor.get("vehicles", []) as Array).has(unit):
			return int(floor.id)
	return -1


func _run_until_idle(w: SimWorld, limit: int) -> bool:
	for i in limit:
		w.step()
		if (w.sys_state.network13.trips as Dictionary).is_empty() and i > 5:
			return true
	return false


## The workshop on B1 is made full (as the upgrade leaves it); B1 is also the portal floor, where a trip arrives first.
func _full_shop(a: Dictionary) -> Dictionary:
	var shop: Dictionary = a.understrike_floors[0]
	shop.room.full13 = "workshop"
	return shop


func test_k1_a_carrier_back_from_a_failed_trip_parks_on_its_own_floor() -> void:
	var w := _world()
	var a: Dictionary = w.entities[39]
	var b: Dictionary = w.entities[61]
	var shop := _full_shop(a)
	var net: Dictionary = w.sys_state.network13
	var lid: int = net.links.keys()[0]
	check(w.submit({"type": "network13_keep", "issuer": 0, "building_id": int(b.id), "key": "fuel", "amount": 200, "source": int(a.id)}).ok, "keep order queued")
	var home := -1
	for i in 1500:
		w.step()
		for t in net.trips.values():
			if String(t.get("kind", "")) == "carrier" and String(t.phase) == "in_link" and home < 0:
				home = int(t.home_floor)
				SimWorld.Network13.Links13.cut(w, lid, "sabotage", 14)   # the link is cut ahead of it: it turns back
		if home >= 0:
			break
	if not check(home >= 0, "the carrier entered the link"):
		return
	check(home != int(shop.id), "it left from a floor other than the workshop (floor %d)" % home)
	check(_run_until_idle(w, 3000), "the trip ended")
	var unit := _carrier(a)
	check(not unit.is_empty(), "the carrier is parked at Bunker 1")
	check_eq(_floor_id_of(a, unit), home, "on the floor it left")
	check(not (shop.vehicles as Array).has(unit), "not in the workshop's bays")


func test_k2_a_carrier_sent_back_to_a_bunker_avoids_its_full_workshop() -> void:
	var w := _world()
	var a: Dictionary = w.entities[39]
	var b: Dictionary = w.entities[61]
	var shop := _full_shop(a)
	var carrier := _carrier(a)
	check(w.submit({"type": "network13_send_vehicle", "issuer": 0, "building_id": int(a.id), "vehicle_id": int(carrier.id), "to_bunker": int(b.id)}).ok, "send to Bunker 2")
	check(_run_until_idle(w, 3000), "it arrived")
	check(not _carrier(b).is_empty(), "the carrier is at Bunker 2")
	check(w.submit({"type": "network13_send_vehicle", "issuer": 0, "building_id": int(b.id), "vehicle_id": int(carrier.id), "to_bunker": int(a.id)}).ok, "send back to Bunker 1")
	check(_run_until_idle(w, 3000), "it arrived")
	var unit := _carrier(a)
	check(not unit.is_empty(), "the carrier is parked at Bunker 1")
	check(not (shop.vehicles as Array).has(unit), "not in the full workshop's bays (the portal floor, tried first for any other vehicle)")
	check_eq(Network13.count_check(w), [], "count-once holds")


func test_k3_a_damaged_vehicle_still_goes_to_the_workshop() -> void:
	var w := _world()
	var a: Dictionary = w.entities[39]
	var b: Dictionary = w.entities[61]
	var shop := _full_shop(a)
	var tank: Dictionary = {}
	for floor in b.understrike_floors:
		for u in floor.get("vehicles", []):
			if String(u.def) == "a_old_tank":
				tank = u
	check(w.submit({"type": "network13_send_vehicle", "issuer": 0, "building_id": int(b.id), "vehicle_id": int(tank.id), "to_bunker": int(a.id)}).ok, "send the damaged tank")
	check(_run_until_idle(w, 4000), "it arrived")
	check((shop.vehicles as Array).has(tank), "the damaged tank is held in the workshop")
