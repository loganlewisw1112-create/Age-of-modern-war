extends "res://tools/art/g13_floor_lab.gd"
## G13 lab floor - EMERGENCY state (containment alarm): the hall evacuated to the muster point and counted by the
## warden, an exposed worker under the safety shower, the line and the AMR stopped, every clean door locked, strobes.
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=lab_emergency --frames=0-31 --out=<abs dir>
const BASE = preload("res://tools/art/g13_floor_lab.gd")


static func spec() -> Dictionary:
	var s: Dictionary = BASE.spec()
	STATE = "emergency"
	s.name = "LAB FLOOR - EMERGENCY: CONTAINMENT ALARM"
	s.file = "floor_lab_emergency"
	s.sub = "ALARM: HALL EVACUATED TO THE MUSTER POINT - LINE, AMR AND DOSING STOPPED - CLEAN DOORS LOCKED - STROBES - SAFETY SHOWER IN USE"
	s.paint = (s.paint as Array) + hatch_segs(MUSTER[0], MUSTER[2], MUSTER[1], MUSTER[3], Color(0.3, 0.85, 0.4, 0.55), 0.35)
	s.closeups = [
		{"at": [6.5, 6.8, 1.0], "size": [430, 260], "frame": 8, "title": "MUSTER POINT - THE WARDEN COUNTS HEADS"},
		{"at": [0.8, 5.9, 1.2], "size": [430, 260], "frame": 4, "title": "SAFETY SHOWER - EXPOSED WORKER, A COLLEAGUE TIMES IT"},
		{"at": [14.5, 5.5, 1.2], "size": [430, 260], "frame": 11, "title": "CLEAN ROOM EMPTY - LINE STOPPED - DOORS LOCKED"},
	]
	s.strip = [
		{"frame": 2, "text": "STROBES: THE HALL IS EMPTIED TO THE MUSTER POINT", "at": [6.5, 6.8, 1.0]},
		{"frame": 10, "text": "THE WARDEN WALKS THE ROWS AND COUNTS", "at": [7.6, 6.8, 1.0]},
		{"frame": 18, "text": "AN EXPOSED WORKER STAYS UNDER THE SAFETY SHOWER", "at": [0.7, 5.8, 1.2]},
		{"frame": 26, "text": "THE AMR WAITS ON ITS CHARGER - DISPATCH HALTED", "at": [15.6, 10.0, 0.6]},
	]
	return s
