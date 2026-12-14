extends "res://tools/art/g13_floor_lab.gd"
## G13 lab floor - SHUTDOWN state (planned end of operations): line stopped, reactors and dosing locked out and
## tagged, pass box under UV, the last autoclave cycle running, AMR on its charger, a shutdown crew doing its round;
## freezers and compute stay on.
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=lab_shutdown --frames=0-31 --out=<abs dir>
const BASE = preload("res://tools/art/g13_floor_lab.gd")


static func spec() -> Dictionary:
	var s: Dictionary = BASE.spec()
	STATE = "shutdown"
	s.name = "LAB FLOOR - SHUTDOWN PHASE"
	s.file = "floor_lab_shutdown"
	s.sub = "PLANNED SHUTDOWN: LINE STOPPED - LOCKOUT / TAGOUT ON THE REACTORS AND DOSING - PASS BOX UV - LAST AUTOCLAVE CYCLE - FREEZERS STAY ON"
	s.closeups = [
		{"at": [12.6, 4.4, 1.2], "size": [430, 260], "frame": 6, "title": "LOCKOUT / TAGOUT ON BOTH REACTORS"},
		{"at": [3.0, 7.0, 1.2], "size": [430, 260], "frame": 9, "title": "DOSING SKID LOCKED OUT - BAY VALVE CLOSED AND TAGGED"},
		{"at": [9.7, 3.0, 1.2], "size": [430, 260], "frame": 14, "title": "PASS BOX UNDER UV - AMR ON ITS CHARGER"},
	]
	s.strip = [
		{"frame": 2, "text": "THE SHUTDOWN CREW LEAD STARTS THE ROUND FROM THE OFFICE", "at": [15.0, 10.0, 1.0]},
		{"frame": 7, "text": "REAGENT BAY: ISOLATION VALVE CLOSED, PUMPS LOCKED", "at": [4.0, 7.2, 1.0]},
		{"frame": 12, "text": "AUTOCLAVE: THE LAST CYCLE RUNS WITH THE DOOR SHUT", "at": [13.0, 1.0, 1.0]},
		{"frame": 24, "text": "CLEAN ROOM: AN OPERATOR RE-CHECKS EACH LOCKED HMI", "at": [12.6, 4.4, 1.0]},
	]
	return s
