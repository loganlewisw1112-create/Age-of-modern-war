extends "res://tools/art/g13_floor_workshop_rooms.gd"
## G13 vehicle workshop (workshop_rooms) - EMERGENCY state (see STATE in tools/art/g13_floor_workshop.gd).
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=workshop_rooms_emergency --frames=0-31 --out=<abs dir>
const BASE = preload("res://tools/art/g13_floor_workshop_rooms.gd")


static func spec() -> Dictionary:
	var s: Dictionary = BASE.spec()
	STATE = "emergency"
	s.file = "floor_workshop_rooms_emergency"
	s.name = "VEHICLE WORKSHOP BACK SHOPS - EMERGENCY: FIRE ALARM"
	s.sub = "FIRE ALARM: BACK SHOPS EMPTIED - FOAM DELUGE OVER THE POL TANKS - FIRE DOORS SHUT - STROBES - THE HALL AT ITS MUSTER POINT"
	s.closeups = [
		{"at": [10.2, -5.6, 1.6], "size": [430, 260], "frame": 8, "title": "FOAM DELUGE OVER THE BULK OIL TANKS"},
		{"at": [13.7, -5.2, 1.2], "size": [430, 260], "frame": 14, "title": "WELD SHOP EMPTY - STROBES"},
	]
	s.strip = [
		{"frame": 4, "text": "THE POL STORE DELUGE COVERS THE TANKS IN FOAM", "at": [10.2, -5.6, 1.6]},
		{"frame": 20, "text": "EVERY BACK SHOP EMPTY, ITS STROBE FLASHING", "at": [13.7, -5.2, 1.2]},
	]
	return s
