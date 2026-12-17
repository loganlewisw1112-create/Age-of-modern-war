extends "res://tests/test_base.gd"
## B-115: a trip's waiting line names the bunker where the vehicle is. B-116: a trip the sim cancels says so; the player's own orders do not.

const Network13 = preload("res://sim/systems/network13.gd")
const Page13 = preload("res://presentation/hud/network_page13.gd")


func _world() -> SimWorld:
	var w := make_world({"network13": true})
	var net: Dictionary = w.sys_state[Network13.KEY]
	net.bunkers[1] = {"owner": 0, "name": "Bunker 1"}
	net.bunkers[2] = {"owner": 0, "name": "Bunker 2"}
	net.portals[10] = {"bunker": 1}
	net.portals[20] = {"bunker": 2}
	w.entities[1] = {"id": 1, "owner": 0}
	w.entities[2] = {"id": 2, "owner": 0}
	return w


func _trip(w: SimWorld, phase: String, portal: int) -> void:
	w.sys_state[Network13.KEY].trips[7] = {"id": 7, "owner": 0, "unit_id": -1, "from": 1, "to": 2, "portal": portal, "phase": phase,
		"route": [], "leg": 0, "reason": "Waiting at the portal: another vehicle is driving across the hall."}


## Names a trip the way the HUD does each frame (`remember_trip_names` syncs the memory to this world first).
func _remember(w: SimWorld, id: int, name: String) -> void:
	Page13._sync_names(w)
	Page13._trip_names[id] = name


## A world whose trip 7 is a live trip of the vehicle `def`, as `_world()` plus the floor that holds the vehicle.
func _world_with(def: String) -> SimWorld:
	var w := _world()
	w.entities[1]["understrike_floors"] = [{"id": 100, "vehicles": [{"id": 50, "def": def}]}]
	w.sys_state[Network13.KEY].trips[7] = {"id": 7, "owner": 0, "unit_id": 50, "from": 1, "to": 2, "portal": 10, "phase": "to_portal", "route": [], "leg": 0, "reason": ""}
	return w


func _cancel_line(w: SimWorld) -> String:
	w.sys_state[Network13.KEY].trips.erase(7)
	return String(_ended(w, "cancelled", "The way there is blocked.").get("text", ""))


func _waiting(w: SimWorld) -> Dictionary:
	return Page13.alert(w, {"type": "Network13TripWaiting", "trip_id": 7, "reason": "Waiting at the portal: x."}, 0)


func _ended(w: SimWorld, result: String, reason: String) -> Dictionary:
	return Page13.alert(w, {"type": "Network13TripEnded", "building_id": 2, "trip_id": 7, "result": result, "reason": reason}, 0)


func test_waiting_line_names_the_bunker_where_the_vehicle_waits() -> void:
	var w := _world()
	_trip(w, "at_portal", 20)   # origin Bunker 1, waiting at Bunker 2's portal
	var line := _waiting(w)
	check(String(line.get("text", "")).begins_with("Bunker 2 · "), "waits at Bunker 2's portal: the line says Bunker 2, not the origin: %s" % line.get("text", ""))
	check_eq(int(line.get("building_id", -1)), 2, "the jump target is the bunker where it waits")
	_trip(w, "at_portal", 10)
	check(String(_waiting(w).get("text", "")).begins_with("Bunker 1 · "), "waits at its own portal: Bunker 1")


func test_vehicle_in_the_link_names_both_ends() -> void:
	var w := _world()
	_trip(w, "in_link", 10)
	check(String(_waiting(w).get("text", "")).begins_with("Bunker 1 → Bunker 2 · "), "in the link it is on the way from 1 to 2: %s" % _waiting(w).get("text", ""))


func test_system_cancel_says_which_vehicle_and_why() -> void:
	var w := _world()
	_trip(w, "to_portal", 10)
	_remember(w, 7, "IFV")
	var line := _ended(w, "cancelled", "The way there is blocked.")
	var text := String(line.get("text", ""))
	check(text.contains("IFV") and text.contains("trip cancelled") and text.contains("The way there is blocked."), "names the vehicle, the cancel and the reason: %s" % text)
	check_eq(String(line.get("key", "")), "end:7", "its own key, so the waiting-line cleanup keeps it")
	w.sys_state[Network13.KEY].trips.erase(7)
	check_eq(Page13.ended_trip_keys(w, 0, [String(line.get("key", ""))]), [], "the cleanup never drops an end line")


func test_player_ordered_ends_say_nothing() -> void:
	var w := _world()
	for reason in ["New orders given.", "Sent to the surface.", "Trip cancelled."]:
		_remember(w, 7, "IFV")
		check_eq(_ended(w, "cancelled", reason), {}, "no alert for: %s" % reason)


func test_arrival_and_return_are_not_doubled() -> void:
	var w := _world()
	check_eq(_ended(w, "returned", "Turned back: the link is cut."), {}, "a returned trip has no end line")
	check_eq(_ended(w, "lost", "Lost in the link: IFV. Both ends were destroyed."), {}, "a loss the Units-lost alert already reports has no second line")


func test_lost_vehicle_is_reported_once() -> void:
	var w := _world()
	_remember(w, 7, "IFV")
	var text := String(_ended(w, "lost", "The vehicle was lost.").get("text", ""))
	check(text.contains("IFV") and text.contains("lost"), "a plain loss is told: %s" % text)


func test_other_side_hears_nothing() -> void:
	var w := _world()
	w.entities[2].owner = 1
	check_eq(_ended(w, "cancelled", "The way there is blocked."), {}, "another side's trip is not this side's line")


func test_new_world_with_a_reused_trip_id_names_the_new_vehicle() -> void:
	var a := _world_with("ifv")
	Page13.remember_trip_names(a)
	a.sys_state[Network13.KEY].trips.erase(7)
	var b := _world_with("a_mb_atlas")   # a new match: the same id 7, another vehicle
	Page13.remember_trip_names(b)
	var text := _cancel_line(b)
	check(not text.contains("IFV") and text.contains("MB-12 Atlas"), "the new match's vehicle, not the old one: %s" % text)
	var c := _world_with("a_mb_atlas")   # a new match that never remembered: no old name leaks in
	check(_cancel_line(c).contains("A vehicle"), "a world with no memory says A vehicle, not the last match's name")


func test_load_to_an_earlier_tick_drops_the_memory() -> void:
	var w := _world_with("ifv")
	w.tick = 500
	Page13.remember_trip_names(w)
	check_eq(Page13._trip_names.get(7, ""), String(Network13._unit_name(w, w.sys_state[Network13.KEY].trips[7])), "remembered while live")
	# the same world object reloaded to an earlier tick, trip 7 now another vehicle that is gone before it is remembered
	w.tick = 120
	w.entities[1].understrike_floors[0].vehicles[0].def = "a_mb_atlas"
	w.sys_state[Network13.KEY].trips.erase(7)
	check(_cancel_line(w).contains("A vehicle"), "the tick went backwards: the old name is not used")
	w.tick = 130
	w.sys_state[Network13.KEY].trips[7] = {"id": 7, "owner": 0, "unit_id": 50, "from": 1, "to": 2, "portal": 10, "phase": "to_portal", "route": [], "leg": 0, "reason": ""}
	Page13.remember_trip_names(w)
	check(Page13._trip_names.has(7) and Page13._trip_names[7] != "", "later frames remember the new trip again")


func test_a_live_trip_overwrites_its_id() -> void:
	var w := _world_with("ifv")
	Page13.remember_trip_names(w)
	var first: String = Page13._trip_names[7]
	w.entities[1].understrike_floors[0].vehicles[0].def = "a_mb_atlas"
	Page13.remember_trip_names(w)
	check(Page13._trip_names[7] != first, "the live trip's name replaces the stale one for the same id")


func test_arrived_trips_are_dropped_so_the_memory_stays_bounded() -> void:
	var w := _world_with("ifv")
	for i in range(100, 160):
		w.sys_state[Network13.KEY].trips[i] = {"id": i, "owner": 0, "unit_id": 50, "from": 1, "to": 2, "portal": 10, "phase": "to_portal", "route": [], "leg": 0, "reason": ""}
	Page13.remember_trip_names(w)
	check_eq(Page13._trip_names.size(), 61, "every live trip is remembered")
	for i in range(100, 160):
		w.sys_state[Network13.KEY].trips.erase(i)
		Page13.alert(w, {"type": "Network13TripArrived", "building_id": 1, "trip_id": i, "floor_id": 100}, 0)
	check_eq(Page13._trip_names.size(), 1, "only the live trip 7 is left after sixty arrivals")
