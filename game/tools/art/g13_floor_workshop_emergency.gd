extends "res://tools/art/g13_floor_workshop.gd"
## G13 vehicle workshop (workshop) - EMERGENCY state (see STATE in tools/art/g13_floor_workshop.gd).
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=workshop_emergency --frames=0-31 --out=<abs dir>
const BASE = preload("res://tools/art/g13_floor_workshop.gd")


static func spec() -> Dictionary:
	var s: Dictionary = BASE.spec()
	STATE = "emergency"
	s.file = "floor_workshop_emergency"
	s.name = "VEHICLE WORKSHOP - EMERGENCY: FIRE ALARM"
	s.sub = "FIRE ALARM: HALL EVACUATED TO THE MUSTER POINT IN THE DRIVE AISLE - CRANE, LINES AND AMR STOPPED - CO2 FLOOD IN THE TEST CELL - FIRE TEAM - STROBES"
	s.paint = (s.paint as Array) + hatch_segs(MUSTER_WS[0], MUSTER_WS[2], MUSTER_WS[1], MUSTER_WS[3], Color(0.3, 0.85, 0.4, 0.55), 0.35)
	s.closeups = [
		{"at": [6.9, 7.0, 1.0], "size": [430, 260], "frame": 8, "title": "MUSTER POINT - THE WARDEN COUNTS HEADS"},
		{"at": [9.6, 11.0, 1.4], "size": [430, 260], "frame": 14, "title": "TEST CELL CO2 FLOOD - FIRE TEAM AT THE DOOR"},
		{"at": [16.0, 3.0, 4.0], "size": [430, 260], "frame": 20, "title": "BAYS STOPPED WHERE THEY STOOD - CRANE HOLDS"},
	]
	s.strip = [
		{"frame": 2, "text": "STROBES: EVERYONE TO THE MUSTER POINT", "at": [6.9, 7.0, 1.0]},
		{"frame": 10, "text": "THE WARDEN WALKS THE ROWS AND COUNTS", "at": [8.15, 7.0, 1.0]},
		{"frame": 18, "text": "CO2 FLOODS THE ENGINE TEST CELL", "at": [9.4, 11.8, 1.4]},
		{"frame": 26, "text": "THE FIRE TEAM STANDS BY WITH THE EXTINGUISHER TROLLEY", "at": [10.9, 9.8, 1.0]},
	]
	return s
