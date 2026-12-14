extends "res://tools/art/g13_floor_security.gd"
## G13 security + command (bunker floor 1) - EMERGENCY state (see STATE in tools/art/g13_floor_security.gd).
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=security_emergency --frames=0-31 --out=<abs dir>
const BASE = preload("res://tools/art/g13_floor_security.gd")


static func spec() -> Dictionary:
	var s: Dictionary = BASE.spec()
	STATE = "emergency"
	s.file = "floor_security_emergency"
	s.name = "SECURITY + COMMAND - EMERGENCY: RAID LOCKDOWN"
	s.sub = "RAID ALARM FROM THE SURFACE: THE FLOOR LOCKS DOWN - BOTH GATES AND BOTH LOCK DOORS SHUT - EVERY POST ON THE LIFT DOOR AND THE RAID ENTRY - SEARCHLIGHT HELD ON THE LANDING - QRF STACKED AT ITS APC - INNER LINE IN SPINE A - CREW MASKED - SECURITY CONTROL + COMMAND POST AT FULL ALERT"
	s.closeups = [
		{"at": [5.8, 5.0, 0.1], "size": [430, 260], "frame": 4, "title": "THE KILL ZONE: FOUR POSTS ON THE LIFT DOOR AND THE RAID ENTRY"},
		{"at": [13.2, 2.6, 0.1], "size": [430, 260], "frame": 12, "title": "QRF STACKED AT ITS APC - AMMUNITION FROM THE ARMORY"},
		{"at": [12.8, 5.2, 0.1], "size": [430, 260], "frame": 20, "title": "THE LOCK SEALED (BOTH LAMPS RED) - THE INNER LINE - CREW MASKED"},
		{"at": [16.6, 12.2, 0.1], "size": [430, 260], "frame": 26, "title": "COMMAND POST: THE RAID ON THE PICTURE"},
	]
	s.strip = [
		{"frame": 2, "text": "SIRENS AND STROBES: A RAID IS COMING DOWN THE LIFT", "at": [5.0, 3.6, 0.1]},
		{"frame": 6, "text": "GATES AND LOCK DOORS LOCKED FROM THE GATEHOUSE", "at": [8.8, 4.8, 0.1]},
		{"frame": 10, "text": "EVERY POST AIMS ON THE LIFT DOOR AND THE RAID ENTRY", "at": [5.0, 6.0, 0.1]},
		{"frame": 14, "text": "THE QRF DRAWS AMMUNITION AND WAITS AT ITS APC", "at": [13.8, 3.0, 0.1]},
		{"frame": 20, "text": "INSIDE: THE INNER LINE COVERS THE VESTIBULE; CREW MASK UP", "at": [13.5, 4.8, 0.1]},
		{"frame": 26, "text": "SECURITY CONTROL AND THE COMMAND POST TRACK THE RAID", "at": [14.5, 10.0, 0.1]},
	]
	return s
