extends "res://tools/art/g13_floor_security_rooms.gd"
## G13 security back rooms - EMERGENCY state (see STATE in tools/art/g13_floor_security.gd).
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=security_rooms_emergency --frames=0-31 --out=<abs dir>
const BASE = preload("res://tools/art/g13_floor_security_rooms.gd")


static func spec() -> Dictionary:
	var s: Dictionary = BASE.spec()
	STATE = "emergency"
	s.file = "floor_security_rooms_emergency"
	s.name = "SECURITY - BACK ROOMS - EMERGENCY: RAID LOCKDOWN"
	s.sub = "LOCKDOWN: THE CBRN PLANT TO FILTERED MODE - BYPASS SHUT, BOTH FANS, THE FLOOR HELD AT OVERPRESSURE - THE ESCAPE DOOR UNLOCKED AND HELD BY A GUARD - STROBES"
	s.strip = [
		{"frame": 4, "text": "BYPASS SHUT: ALL AIR THROUGH THE FILTER UNITS", "at": [13.2, -5.6, 0.4]},
		{"frame": 12, "text": "BOTH FANS HOLD THE FLOOR AT OVERPRESSURE", "at": [14.5, -4.4, 0.4]},
		{"frame": 20, "text": "THE ESCAPE DOOR UNLOCKED AND HELD", "at": [16.75, -4.4, 0.4]},
	]
	return s
