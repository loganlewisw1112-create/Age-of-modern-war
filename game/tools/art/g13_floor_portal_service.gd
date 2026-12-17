extends "res://tools/art/g13_floor_portal.gd"
## G13 LOG-01a-R tunnel portal contact sheet - SERVICE state: the link bored and lined, traffic through the portal.
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=portal_service --frames=0-31 --out=<abs dir>
const BASE = preload("res://tools/art/g13_floor_portal.gd")


static func spec() -> Dictionary:
	var s: Dictionary = BASE.spec()
	STATE = "service"
	s.file = "floor_portal_service"
	s.name = "TUNNEL PORTAL - CONTACT SHEET (LOG-01a-R) - IN SERVICE"
	s.sub = "PROPOSAL FOR REVIEW - THE LINK BORED AND LINED: LAUNCH RAILS AND FRAME REMOVED, ONE LANE THROUGH THE MOUTH, ENTRANCE LIGHTING AND JET FANS AT THE EYE, BLAST DOORS OPEN, BOOMS UP - ONE APC LEAVES INTO THE LINK, ONE ARRIVES"
	s.closeups = [
		{"at": [9.5, -4.0, 0.3], "size": [430, 260], "frame": 20, "title": "THE EYE IN SERVICE - LINED BORE, ENTRANCE LIGHTING, JET FANS"},
		{"at": [9.5, 0.6, 0.2], "size": [430, 260], "frame": 8, "title": "LANE SIGNALS AND HEIGHT DETECTOR OVER THE APPROACH"},
	]
	s.strip = [
		{"frame": 6, "text": "THE OUTBOUND LANE TURNS GREEN; THE APC PULLS OUT", "at": [9.5, 2.4, 1.0]},
		{"frame": 7, "text": "THROUGH THE BLAST DOORS AND INTO THE LINK", "at": [9.5, -1.5, 0.2]},
		{"frame": 19, "text": "THE INBOUND LANE TURNS GREEN; AN APC ARRIVES", "at": [9.5, -3.0, 0.2]},
		{"frame": 31, "text": "IT LOOPS ROUND AND PARKS WHERE THE FIRST ONE STOOD", "at": [14.0, 4.6, 0.2]},
	]
	return s
