extends "res://tools/art/g13_floor_storage_rooms.gd"
## G13 storage back rooms - EMERGENCY state (see STATE in tools/art/g13_floor_storage.gd).
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=storage_rooms_emergency --frames=0-31 --out=<abs dir>
const BASE = preload("res://tools/art/g13_floor_storage_rooms.gd")


static func spec() -> Dictionary:
	var s: Dictionary = BASE.spec()
	STATE = "emergency"
	s.file = "floor_storage_rooms_emergency"
	s.name = "STORAGE - BACK ROOMS - EMERGENCY: BELT FIRE"
	s.sub = "BELT FIRE ON THE LINE: DUST FAN STOPPED, EXPLOSION ISOLATION SHUT - BACK ROOMS EVACUATED - THE CONTROL ROOM STAYS MANNED AS THE FIRE CONTROL POINT - STROBES"
	s.strip = []
	return s
