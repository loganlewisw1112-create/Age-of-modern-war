extends "res://tests/test_base.gd"
## B-114: a trip's yellow "Waiting" alert goes as soon as the wait ends; no other alert is touched.

const Network13 = preload("res://sim/systems/network13.gd")
const Page13 = preload("res://presentation/hud/network_page13.gd")
const HudScript = preload("res://presentation/hud/hud.gd")


func _world_with_trip(reason: String) -> SimWorld:
	var w := make_world({"network13": true})
	w.sys_state[Network13.KEY].trips[77] = {"id": 77, "owner": 0, "from": -1, "reason": reason, "phase": "at_portal"}
	return w


func _hud_with_alerts() -> Object:
	var hud = HudScript.new()
	hud._alerts = [
		{"text": "Waiting: another vehicle is driving across the hall.", "color": Color.YELLOW, "born": 0.0, "key": "trip:77"},
		{"text": "Link A - B is open.", "color": Color.GREEN, "born": 0.0, "key": "link:3:Network13LinkOpened"},
		{"text": "Construction complete: Barracks", "color": Color.GREEN, "born": 0.0, "key": ""},
		{"text": "Waiting: another trip", "color": Color.YELLOW, "born": 0.0, "key": "trip:78"},
	]
	return hud


func _keys(hud: Object) -> Array:
	return hud._alerts.map(func(a): return String(a.key))


func test_waiting_line_stays_while_the_wait_holds() -> void:
	var w := _world_with_trip("Waiting: another vehicle is driving across the hall.")
	w.sys_state[Network13.KEY].trips[78] = {"id": 78, "owner": 0, "from": -1, "reason": "Waiting: x", "phase": "at_portal"}
	var hud := _hud_with_alerts()
	for i in 3:
		hud.drop_ended_trip_alerts(w, 0)
	check_eq(_keys(hud), ["trip:77", "link:3:Network13LinkOpened", "", "trip:78"], "all four lines stay while both trips wait")
	hud.free()


func test_waiting_line_goes_when_the_reason_clears() -> void:
	var w := _world_with_trip("Waiting: another vehicle is driving across the hall.")
	w.sys_state[Network13.KEY].trips[78] = {"id": 78, "owner": 0, "from": -1, "reason": "Waiting: x", "phase": "at_portal"}
	var hud := _hud_with_alerts()
	w.sys_state[Network13.KEY].trips[77].reason = ""   # the vehicle moves on
	hud.drop_ended_trip_alerts(w, 0)   # one HUD update
	check_eq(_keys(hud), ["link:3:Network13LinkOpened", "", "trip:78"], "only trip:77 is gone; other alerts and the other trip stay")
	hud.free()


func test_waiting_line_goes_when_the_trip_ends() -> void:
	var w := _world_with_trip("Waiting: a vehicle is driving clear of the portal eye.")
	var hud := _hud_with_alerts()
	w.sys_state[Network13.KEY].trips.erase(77)   # arrived or cancelled
	hud.drop_ended_trip_alerts(w, 0)
	check(not _keys(hud).has("trip:77"), "an ended trip's line is gone")
	check(_keys(hud).has("trip:78") == false, "a trip that never existed has no live wait either")
	check_eq(_keys(hud), ["link:3:Network13LinkOpened", ""], "non-trip alerts are untouched")
	hud.free()


func test_turned_back_line_stays() -> void:
	var w := _world_with_trip("Turned back: the link is cut.")
	var gone := Page13.ended_trip_keys(w, 0, ["trip:77"])
	check_eq(gone, [], "a turned-back reason is still a reason: its line stays")
	check_eq(Page13.ended_trip_keys(w, 1, ["trip:77"]), ["trip:77"], "another side's trip is not this side's line")
