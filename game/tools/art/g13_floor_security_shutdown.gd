extends "res://tools/art/g13_floor_security.gd"
## G13 security + command (bunker floor 1) - SHUTDOWN state (see STATE in tools/art/g13_floor_security.gd).
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=security_shutdown --frames=0-31 --out=<abs dir>
const BASE = preload("res://tools/art/g13_floor_security.gd")


static func spec() -> Dictionary:
	var s: Dictionary = BASE.spec()
	STATE = "shutdown"
	s.file = "floor_security_shutdown"
	s.name = "SECURITY + COMMAND - SHUTDOWN: NIGHT WATCH"
	s.sub = "STAND-DOWN / MAINTENANCE NIGHT: VEHICLES PARKED - GATES AND LOCK DOORS LOCKED, GATES TAGGED OUT - SKELETON WATCH ON P1, THE TOWER AND THE GATEHOUSE - THE OUTER LOCK DOOR'S HYDRAULICS SERVICED - THE NIGHT SERGEANT'S ROUND - SECURITY CONTROL + COMMAND POST ON MINIMUM STAFF"
	s.closeups = [
		{"at": [11.4, 5.4, 0.1], "size": [430, 260], "frame": 8, "title": "OUTER LOCK DOOR: RAM ISOLATED AND TAGGED, FITTER AT THE SLAB"},
		{"at": [9.6, 2.2, 0.1], "size": [430, 260], "frame": 14, "title": "SALLY PORT LOCKED OUT - THE APCS PARKED"},
		{"at": [16.0, 7.5, 0.1], "size": [430, 260], "frame": 10, "title": "THE NIGHT SERGEANT'S ROUND"},
		{"at": [16.6, 12.4, 0.1], "size": [430, 260], "frame": 26, "title": "COMMAND POST ON MINIMUM STAFF"},
	]
	s.strip = [
		{"frame": 2, "text": "NIGHT WATCH: P1, THE TOWER AND THE GATEHOUSE; P2 AND SCREENING CLOSED", "at": [5.0, 6.0, 0.1]},
		{"frame": 6, "text": "BOTH GATES LOCKED OUT AND TAGGED; THE APCS PARKED IN THEIR BAYS", "at": [11.0, 2.0, 0.1]},
		{"frame": 12, "text": "THE OUTER LOCK DOOR'S RAM IS SERVICED", "at": [11.4, 5.6, 0.1]},
		{"frame": 16, "text": "THE SERGEANT WALKS SPINE A, THE LINK AND SPINE B", "at": [17.0, 7.0, 0.1]},
		{"frame": 24, "text": "AND BACK THE SAME WAY", "at": [15.0, 8.0, 0.1]},
		{"frame": 28, "text": "SECURITY CONTROL AND THE COMMAND POST ON MINIMUM STAFF", "at": [14.0, 10.5, 0.1]},
	]
	return s
