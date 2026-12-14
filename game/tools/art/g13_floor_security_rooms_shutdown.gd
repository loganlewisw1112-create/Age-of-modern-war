extends "res://tools/art/g13_floor_security_rooms.gd"
## G13 security back rooms - SHUTDOWN state (see STATE in tools/art/g13_floor_security.gd).
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=security_rooms_shutdown --frames=0-31 --out=<abs dir>
const BASE = preload("res://tools/art/g13_floor_security_rooms.gd")


static func spec() -> Dictionary:
	var s: Dictionary = BASE.spec()
	STATE = "shutdown"
	s.file = "floor_security_rooms_shutdown"
	s.name = "SECURITY - BACK ROOMS - SHUTDOWN: NIGHT MAINTENANCE"
	s.sub = "VENTILATION NEVER STOPS: THE DUTY FAN RUNS WHILE FILTER UNIT 3'S CARTRIDGE IS CHANGED - STANDBY FAN LOCKED OUT - MAIN SWITCHBOARD ISOLATED AND TAGGED, A JOINTER SPLICES A CABLE"
	s.strip = [
		{"frame": 4, "text": "UNIT 3'S CARTRIDGE OUT FOR A CHANGE", "at": [13.9, -5.0, 0.4]},
		{"frame": 12, "text": "THE STANDBY FAN LOCKED OUT; THE DUTY FAN KEEPS RUNNING", "at": [14.5, -4.3, 0.4]},
		{"frame": 20, "text": "THE BOARD ISOLATED; A CABLE SPLICED ON THE TRAY", "at": [18.0, -5.0, 0.4]},
	]
	return s
