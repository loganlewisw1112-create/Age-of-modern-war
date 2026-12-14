extends "res://tools/art/g13_floor_storage.gd"
## G13 storage (floor 13) - EMERGENCY state (see STATE in tools/art/g13_floor_storage.gd).
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=storage_emergency --frames=0-31 --out=<abs dir>
const BASE = preload("res://tools/art/g13_floor_storage.gd")


static func spec() -> Dictionary:
	var s: Dictionary = BASE.spec()
	STATE = "emergency"
	s.file = "floor_storage_emergency"
	s.name = "STORAGE - EMERGENCY: BELT FIRE"
	s.sub = "BELT FIRE IN THE PICKING CABIN: PULL-CORD STOPS THE WHOLE LINE - DELUGE - HALL MUSTERED IN THE DRIVE AISLE - HEAD COUNT - FIRE TEAM - THE GUARD HOLDS THE VAULT"
	s.paint = (s.paint as Array) + hatch_segs(MUSTER_ST[0], MUSTER_ST[2], MUSTER_ST[1], MUSTER_ST[3], Color(0.3, 0.85, 0.4, 0.55), 0.35)
	s.closeups = [
		{"at": [11.6, 6.0, 1.0], "size": [430, 260], "frame": 8, "title": "MUSTER POINT - THE SUPERVISOR COUNTS HEADS"},
		{"at": [17.4, 2.6, 1.6], "size": [430, 260], "frame": 14, "title": "DELUGE ON THE PICKING BELT - FIRE TEAM"},
		{"at": [11.2, 2.3, 1.6], "size": [430, 260], "frame": 20, "title": "THE LINE STOPPED WHERE IT STOOD - ROCK ON THE BELTS"},
		{"at": [15.9, 12.1, 1.4], "size": [430, 260], "frame": 26, "title": "THE GUARD HOLDS THE VAULT"},
	]
	s.strip = [
		{"frame": 2, "text": "SMOKE IN THE PICKING CABIN: A PICKER PULLS THE CORD", "at": [17.6, 2.3, 1.4]},
		{"frame": 8, "text": "THE WHOLE LINE STOPS; STROBES; EVERYONE TO THE MUSTER POINT", "at": [11.6, 6.0, 1.0]},
		{"frame": 14, "text": "THE DELUGE OPENS OVER THE BELT", "at": [17.6, 2.3, 2.6]},
		{"frame": 20, "text": "THE FIRE TEAM STANDS BY WITH THE TROLLEY", "at": [17.2, 3.45, 1.0]},
		{"frame": 26, "text": "THE SUPERVISOR COUNTS 13 + 2 + HIMSELF: ALL OUT", "at": [12.7, 6.0, 1.0]},
	]
	return s
