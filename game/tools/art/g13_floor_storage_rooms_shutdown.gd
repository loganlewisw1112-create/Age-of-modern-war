extends "res://tools/art/g13_floor_storage_rooms.gd"
## G13 storage back rooms - SHUTDOWN state (see STATE in tools/art/g13_floor_storage.gd).
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=storage_rooms_shutdown --frames=0-31 --out=<abs dir>
const BASE = preload("res://tools/art/g13_floor_storage_rooms.gd")


static func spec() -> Dictionary:
	var s: Dictionary = BASE.spec()
	STATE = "shutdown"
	s.file = "floor_storage_rooms_shutdown"
	s.name = "STORAGE - BACK ROOMS - SHUTDOWN: END OF SHIFT"
	s.sub = "END OF SHIFT: DUST FAN LOCKED OUT WHILE THE FILTER'S LAST CLEANING PULSES RUN - SPLICING PRESS TAGGED - LAB AND MESS ROOM EMPTY - THE CONTROL ROOM LOGS THE STOP"
	s.strip = []
	return s
