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
	Page13._trip_names[7] = "IFV"
	var line := _ended(w, "cancelled", "The way there is blocked.")
	var text := String(line.get("text", ""))
	check(text.contains("IFV") and text.contains("trip cancelled") and text.contains("The way there is blocked."), "names the vehicle, the cancel and the reason: %s" % text)
	check_eq(String(line.get("key", "")), "end:7", "its own key, so the waiting-line cleanup keeps it")
	w.sys_state[Network13.KEY].trips.erase(7)
	check_eq(Page13.ended_trip_keys(w, 0, [String(line.get("key", ""))]), [], "the cleanup never drops an end line")


func test_player_ordered_ends_say_nothing() -> void:
	var w := _world()
	for reason in ["New orders given.", "Sent to the surface.", "Trip cancelled."]:
		Page13._trip_names[7] = "IFV"
		check_eq(_ended(w, "cancelled", reason), {}, "no alert for: %s" % reason)


func test_arrival_and_return_are_not_doubled() -> void:
	var w := _world()
	check_eq(_ended(w, "returned", "Turned back: the link is cut."), {}, "a returned trip has no end line")
	check_eq(_ended(w, "lost", "Lost in the link: IFV. Both ends were destroyed."), {}, "a loss the Units-lost alert already reports has no second line")


func test_lost_vehicle_is_reported_once() -> void:
	var w := _world()
	Page13._trip_names[7] = "IFV"
	var text := String(_ended(w, "lost", "The vehicle was lost.").get("text", ""))
	check(text.contains("IFV") and text.contains("lost"), "a plain loss is told: %s" % text)


func test_other_side_hears_nothing() -> void:
	var w := _world()
	w.entities[2].owner = 1
	check_eq(_ended(w, "cancelled", "The way there is blocked."), {}, "another side's trip is not this side's line")
