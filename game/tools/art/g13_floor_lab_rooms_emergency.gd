extends "res://tools/art/g13_floor_lab_rooms.gd"
## G13 lab floor rooms laid open - EMERGENCY state: suit-lab staff leave through the chemical shower back to back,
## breathing air on the backup cylinders, both HEPA fans, test cell sealed under extraction, strobes.
const BASE = preload("res://tools/art/g13_floor_lab_rooms.gd")


static func spec() -> Dictionary:
	var s: Dictionary = BASE.spec()
	STATE = "emergency"
	s.name = "LAB FLOOR ROOMS - EMERGENCY: CONTAINMENT ALARM"
	s.file = "floor_lab_rooms_emergency"
	s.sub = "ALARM: SUIT LAB EVACUATED THROUGH THE CHEMICAL SHOWER - BREATHING AIR ON BACKUP - BOTH HEPA FANS - TEST CELL SEALED - HALL AT THE MUSTER POINT"
	s.closeups = [
		{"at": [12.2, -5.2, 1.2], "size": [430, 260], "frame": 6, "title": "QUEUE FOR THE CHEMICAL SHOWER - DECON BACK TO BACK"},
		{"at": [16.5, -5.0, 1.6], "size": [430, 260], "frame": 10, "title": "BACKUP BREATHING AIR - BOTH HEPA FANS RUNNING"},
		{"at": [-5.5, 9.5, 1.4], "size": [430, 260], "frame": 14, "title": "TEST CELL SEALED - EXTRACTION ON - CONTROL ROOM WATCHING"},
	]
	s.strip = [
		{"frame": 3, "text": "THE SUIT LAB EMPTIES: ONE IN THE SHOWER, TWO WAITING", "at": [12.5, -5.0, 1.2]},
		{"frame": 12, "text": "ONE DOFFS THE SUIT IN THE INNER CHANGE", "at": [11.2, -4.0, 1.2]},
		{"frame": 20, "text": "BREATHING AIR SWITCHED TO THE BACKUP CYLINDERS", "at": [15.3, -3.3, 1.2]},
		{"frame": 28, "text": "THE TEST CELL STAYS SEALED UNDER FULL EXTRACTION", "at": [-5.5, 9.0, 1.2]},
	]
	return s
