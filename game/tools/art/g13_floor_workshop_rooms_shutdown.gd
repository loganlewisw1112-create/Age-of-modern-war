extends "res://tools/art/g13_floor_workshop_rooms.gd"
## G13 vehicle workshop (workshop_rooms) - SHUTDOWN state (see STATE in tools/art/g13_floor_workshop.gd).
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=workshop_rooms_shutdown --frames=0-31 --out=<abs dir>
const BASE = preload("res://tools/art/g13_floor_workshop_rooms.gd")


static func spec() -> Dictionary:
	var s: Dictionary = BASE.spec()
	STATE = "shutdown"
	s.file = "floor_workshop_rooms_shutdown"
	s.name = "VEHICLE WORKSHOP BACK SHOPS - SHUTDOWN (END OF SHIFT)"
	s.sub = "END OF SHIFT: COMPRESSORS AND POL PUMPS LOCKED OUT - WELD GAS CLOSED AND TAGGED - BATTERIES CHARGE OVERNIGHT - PAINT BOOTH IDLE"
	s.closeups = [
		{"at": [-5.0, 2.0, 1.4], "size": [430, 260], "frame": 6, "title": "COMPRESSORS LOCKED OUT BY THE PLANT TECH"},
		{"at": [17.5, -4.6, 1.2], "size": [430, 260], "frame": 14, "title": "BATTERIES CHARGE OVERNIGHT - HYDROGEN FAN STAYS ON"},
	]
	s.strip = [
		{"frame": 4, "text": "THE PLANT TECH LOCKS OUT THE COMPRESSORS", "at": [-4.4, 2.0, 1.2]},
		{"frame": 20, "text": "ONLY THE CHARGERS AND THE HYDROGEN FAN RUN", "at": [17.5, -4.6, 1.2]},
	]
	return s
