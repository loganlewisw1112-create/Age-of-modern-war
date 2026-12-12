extends "res://tools/art/g13_floor_storage.gd"
## G13 storage (floor 13) - SHUTDOWN state (see STATE in tools/art/g13_floor_storage.gd).
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=storage_shutdown --frames=0-31 --out=<abs dir>
const BASE = preload("res://tools/art/g13_floor_storage.gd")


static func spec() -> Dictionary:
	var s: Dictionary = BASE.spec()
	STATE = "shutdown"
	s.file = "floor_storage_shutdown"
	s.name = "STORAGE - SHUTDOWN: END OF SHIFT"
	s.sub = "END OF SHIFT: BELTS RUN EMPTY - STACKER CRANES HOME - SKIP HANDLER AND FORKLIFT PARKED - LOCKOUT TAGS - FLOOR SCRUBBER - CHECKLIST ROUND"
	s.closeups = [
		{"at": [10.8, 2.0, 1.6], "size": [430, 260], "frame": 6, "title": "LOCKOUT - THE FITTER TAGS THE JAW CRUSHER"},
		{"at": [11.8, 6.0, 1.0], "size": [430, 260], "frame": 12, "title": "PARKED MACHINES - THE SCRUBBER DOES THE AISLE"},
		{"at": [5.8, 8.0, 1.4], "size": [430, 260], "frame": 20, "title": "STACKER CRANES HOME AND LOCKED OUT"},
	]
	s.strip = [
		{"frame": 2, "text": "THE BELTS RUN EMPTY, THEN THE LINE STOPS", "at": [11.0, 2.3, 1.4]},
		{"frame": 8, "text": "LOCKS AND TAGS ON THE FEEDER, CRUSHERS, BALER, CRANES", "at": [10.5, 2.0, 1.4]},
		{"frame": 16, "text": "SKIP HANDLER AND FORKLIFT PARKED IN THE AISLE", "at": [11.8, 5.8, 1.0]},
		{"frame": 24, "text": "THE SUPERVISOR WALKS THE LINE WITH THE CHECKLIST", "at": [12.0, 3.8, 1.0]},
	]
	return s
