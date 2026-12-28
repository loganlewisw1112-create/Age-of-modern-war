extends RefCounted
## G13 slice 9, the Maglev tab: terminal, tracks, trains, bays, modules, and their alerts (job V3). hud.gd, bunker_hud.gd and network_page13.gd already call every function
## here. Each answers only while the match has the maglev and the player's side plays it. What it shows: Maglev13.page(w, fid); what an order costs or why it is refused: preview_command.

const PAGE := "maglev"


## hud._build_card: true when a maglev card is open and was built.
static func build(_hud, _e: Dictionary) -> bool:
	return false


## hud card signature: "" when no maglev card is open.
static func sig(_hud, _w: SimWorld) -> String:
	return ""


## bunker_hud, the lines beside the card: true when a maglev card is open.
static func inspect(_hud, _w: SimWorld) -> bool:
	return false


## hud, each refresh: things that wait without a new event.
static func watch(_hud, _w: SimWorld) -> void:
	pass


## The Network page's tab.
static func tab_button(_hud) -> void:
	pass


## The floor card: build the terminal on this floor, or open its card.
static func add_floor_buttons(_hud, _e: Dictionary, _floor: Dictionary) -> void:
	pass


## The alerts of Mag13 events: true when this event is a maglev one (dealt with, told or not).
static func event(_hud, _w: SimWorld, ev: Dictionary) -> bool:
	return String(ev.get("type", "")).begins_with("Mag13")


## network_page13, Send: {"by": "maglev"} when the player chose it, else {}.
static func by(_hud) -> Dictionary:
	return {}


## network_page13, Send: how long the maglev takes, or why it does not take this vehicle (C9.car_error); "" when there is nothing to say.
static func send_words(_w: SimWorld, _fid: int, _from: int, _to: int, _unit: Dictionary) -> String:
	return ""
