extends RefCounted
## G13 slice 9, the Grid tab: who shares power with whom, reserves, lines, and the alerts (job V3). The shared files already call every function here.

const PAGE := "grid"


static func build(_hud, _e: Dictionary) -> bool:
	return false


static func sig(_hud, _w: SimWorld) -> String:
	return ""


static func inspect(_hud, _w: SimWorld) -> bool:
	return false


static func tab_button(_hud) -> void:
	pass


## The alerts of Grid13 events: true when this event is a grid one.
static func event(_hud, _w: SimWorld, ev: Dictionary) -> bool:
	return String(ev.get("type", "")).begins_with("Grid13")
