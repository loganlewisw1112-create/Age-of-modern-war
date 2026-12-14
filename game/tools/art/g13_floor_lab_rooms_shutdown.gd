extends "res://tools/art/g13_floor_lab_rooms.gd"
## G13 lab floor rooms laid open - SHUTDOWN state: the hot lab sealed and fumigated, breathing air locked out, one
## HEPA fan keeps the suite negative, the effluent plant runs its last heat cycle, the test cell idle.
const BASE = preload("res://tools/art/g13_floor_lab_rooms.gd")


static func spec() -> Dictionary:
	var s: Dictionary = BASE.spec()
	STATE = "shutdown"
	s.name = "LAB FLOOR ROOMS - SHUTDOWN PHASE"
	s.file = "floor_lab_rooms_shutdown"
	s.sub = "PLANNED SHUTDOWN: HOT LAB SEALED AND FUMIGATED - BREATHING AIR LOCKED OUT - ONE HEPA FAN KEEPS IT NEGATIVE - LAST EFFLUENT HEAT CYCLE - TEST CELL IDLE"
	s.closeups = [
		{"at": [11.5, -6.5, 1.2], "size": [430, 260], "frame": 6, "title": "HOT LAB FUMIGATION - SEALED - NO ENTRY"},
		{"at": [16.5, -5.0, 1.6], "size": [430, 260], "frame": 10, "title": "COMPRESSORS LOCKED OUT - ONE HEPA FAN - EFFLUENT HEATING"},
		{"at": [-5.5, 9.5, 1.4], "size": [430, 260], "frame": 14, "title": "TEST CELL IDLE - ONE OPERATOR SHUTS THE CONSOLES DOWN"},
	]
	s.strip = [
		{"frame": 4, "text": "VAPOUR FILLS THE EMPTY HOT LAB", "at": [11.5, -6.5, 1.2]},
		{"frame": 12, "text": "THE PLANT TECH LOCKS THE COMPRESSORS OUT", "at": [15.4, -4.3, 1.0]},
		{"frame": 20, "text": "THE EFFLUENT PLANT HEATS ITS LAST BATCH", "at": [17.5, -5.0, 1.2]},
		{"frame": 28, "text": "THE SHUTDOWN CREW LEAD WALKS THE HALL ROUND", "at": [10.0, 8.35, 1.0]},
	]
	return s
