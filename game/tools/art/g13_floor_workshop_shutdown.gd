extends "res://tools/art/g13_floor_workshop.gd"
## G13 vehicle workshop (workshop) - SHUTDOWN state (see STATE in tools/art/g13_floor_workshop.gd).
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=workshop_shutdown --frames=0-31 --out=<abs dir>
const BASE = preload("res://tools/art/g13_floor_workshop.gd")


static func spec() -> Dictionary:
	var s: Dictionary = BASE.spec()
	STATE = "shutdown"
	s.file = "floor_workshop_shutdown"
	s.name = "VEHICLE WORKSHOP - SHUTDOWN (END OF SHIFT)"
	s.sub = "END OF SHIFT: CRANE BRIDGES PARKED AND LOCKED OUT - WASH GANTRY AND TEST BED TAGGED - AMR ON CHARGE - FLOOR SCRUBBER - CHECKLIST ROUND"
	s.closeups = [
		{"at": [14.5, 3.0, 6.0], "size": [430, 260], "frame": 6, "title": "CRANE BRIDGES PARKED AT THE RUNWAY ENDS - LOCKED OUT"},
		{"at": [10.0, 8.1, 1.0], "size": [430, 260], "frame": 12, "title": "FLOOR SCRUBBER WORKS THE DRIVE AISLE"},
		{"at": [9.6, 11.0, 1.4], "size": [430, 260], "frame": 20, "title": "TEST BED LOCKED OUT - AMR ON CHARGE AT THE COUNTER"},
	]
	s.strip = [
		{"frame": 2, "text": "THE CREW LEAD STARTS THE CHECKLIST ROUND", "at": [17.6, 12.4, 1.0]},
		{"frame": 10, "text": "THE SCRUBBER WORKS EAST ALONG THE AISLE", "at": [10.0, 8.1, 1.0]},
		{"frame": 16, "text": "BAYS CHECKED: VEHICLES PARKED, CRANE LOCKED", "at": [4.6, 6.5, 1.0]},
		{"frame": 26, "text": "BACK ALONG THE AISLE TO SIGN OFF IN THE OFFICE", "at": [15.4, 9.0, 1.0]},
	]
	return s
