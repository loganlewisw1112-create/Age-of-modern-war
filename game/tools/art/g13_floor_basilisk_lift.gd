extends "res://tools/art/g13_floor_basilisk.gd"
## UA-03 Basilisk weapons lift room, seen ATTACHED to the live Basilisk floor: the same spec, things and tube crosses as
## the floor, with the lift room behind the north wall door [5, 7] opened from above (rect x 2.9..7.9, y -3..0).
## Same 32-frame loop as the floor: the blast door closes .25-.32, the lift takes the spent rack down .32-.50, brings a
## full rack up .85-.97, the door opens and the racks roll out and in .00-.15. While the lift is down the buffer robot
## gives one reserve rack its built-in test (.38-.88) and puts it back.

const RX0 := 2.9
const RX1 := 7.65
const RY0 := -3.0
const RAIL_X := 4.7
const SLOT := Vector3(3.7, -0.8, 1.5)
const STAND := Vector3(3.7, -2.55, 0.9)


static func spec() -> Dictionary:
	FOCUS = "lift"
	var sp: Dictionary = preload("res://tools/art/g13_floor_basilisk.gd").spec()
	sp.name = "UA-03 BASILISK WEAPONS LIFT ROOM - ATTACHED TO THE LIVE FLOOR"
	sp.file = "floor_basilisk_lift"
	sp.key = 6
	sp.sub = "THE ROOM BEHIND THE FLOOR NORTH WALL DOOR 5-7 - OPEN FROM ABOVE - 20 X 12 M - SAME 4 M TILE - SOLDIER 18 PX"
	for i in sp.tubes.size():
		if sp.tubes[i].get("gate", []) == [5, 7]:
			sp.tubes[i] = {"kind": "ramp", "axis": "n", "rect": [RX0, RX1, RY0, 0.0], "gate": [3, 8], "build": _lift_open, "cross": _wlift_cross}
	sp.closeups = [
		{"at": [5.8, -1.4, 1.2], "size": [430, 260], "frame": 2, "title": "LIFT AT THE TOP - FULL RACK ROLLS OUT ON LANE A - SPENT RACK ROLLS IN ON LANE B"},
		{"at": [5.9, -1.4, -0.5], "size": [430, 260], "frame": 14, "title": "BLAST DOOR SHUT - LIFT RUNS DOWN THE SHAFT TO THE DEEP MAGAZINE"},
		{"at": [3.9, -2.4, 1.5], "size": [430, 260], "frame": 18, "title": "RACK BUFFER - ROBOT GIVES A RESERVE RACK ITS BUILT-IN TEST"},
	]
	sp.strip_at = [5.0, -2.3, 1.5]
	sp.strip = [
		{"frame": 1, "text": "FULL RACK ROLLS OUT - SPENT RACK ROLLS IN", "at": [6.0, -0.6, 0.5]},
		{"frame": 6, "text": "LANES CLEAR - INTERLOCK GREEN", "at": [6.0, -1.0, 0.5]},
		{"frame": 9, "text": "BLAST DOOR COMES DOWN", "at": [6.0, -0.2, 2.0]},
		{"frame": 13, "text": "LIFT TAKES THE SPENT RACK DOWN", "at": [6.0, -1.3, -2.0]},
		{"frame": 15, "text": "ROBOT LIFTS A RESERVE RACK OFF THE BUFFER", "at": [4.0, -1.0, 1.5]},
		{"frame": 20, "text": "RESERVE RACK ON THE TEST STAND", "at": [4.0, -2.2, 1.0]},
		{"frame": 28, "text": "LIFT BRINGS A FULL RACK UP", "at": [6.0, -1.3, -1.5]},
		{"frame": 31, "text": "DOOR OPENS - READY TO ROLL", "at": [6.0, -0.6, 1.5]},
	]
	return sp


static func _ry() -> float:
	return float(trk([[0.38, -1.35], [0.44, -0.8], [0.47, -0.8], [0.53, -2.25], [0.71, -2.25], [0.77, -0.8], [0.82, -0.8], [0.88, -1.35]]))


static func _lift_open(S: Array, _t: Dictionary) -> void:
	var pt := M.part(S, 0)
	bx(pt, RX0, RX1, RY0, 0.0, -0.5, 0.0, Color8(92, 96, 92), Vector3.ZERO, {"edge": false})
	bx(pt, RX0 - 0.3, RX0, RY0 - 0.3, 0.0, 0.0, WHM, Color8(150, 152, 146), Vector3.ZERO, {"edge": false})
	bx(pt, RX0 - 0.3, RX1, RY0 - 0.3, RY0, 0.0, WHM, Color8(150, 152, 146), Vector3.ZERO, {"edge": false})
	bx(pt, 5.0, 7.0, -2.45, -0.15, -0.5, 0.0, Color8(28, 30, 32))   # the shaft mouth (platform covers it when up)
	_wlift_build(S, {})   # the two linear-motor guide columns
	var p1 := M.part(S, 1)
	bx(p1, 5.05, 6.95, -2.45, -2.3, 4.3, 4.55, STEEL_D)   # top tie between the guide columns
	ln(p1, Vector3(RX0 + 0.02, -2.9, 6.6), Vector3(RX0 + 0.02, -0.1, 6.6), FOAMC, Vector3(1, 0, 0))   # foam deluge pipes
	ln(p1, Vector3(RX0, RY0 + 0.02, 6.6), Vector3(RX1, RY0 + 0.02, 6.6), FOAMC, Vector3(0, 1, 0))
	for k in 3:
		cz(p1, RX0 + 1.2 + k * 1.6, RY0 + 0.1, 6.3, 6.6, 0.07, FOAMC, 6)
		pg(p1, [Vector3(RX0 + 0.7 + k * 1.7, RY0 + 0.01, 5.6), Vector3(RX0 + 1.1 + k * 1.7, RY0 + 0.01, 5.6),
			Vector3(RX0 + 1.1 + k * 1.7, RY0 + 0.01, 5.9), Vector3(RX0 + 0.7 + k * 1.7, RY0 + 0.01, 5.9)], LAMP, Vector3(0, 1, 0))
	# rack buffer: steel shelving, two levels, two slots each
	for y in [-2.05, -0.35]:
		for x in [3.15, 4.2]:
			bx(p1, x, x + 0.08, y - 0.04, y + 0.04, 0.0, 2.3, BLUE)
	for z in [0.3, 1.5]:
		bx(p1, 3.15, 4.28, -2.09, -0.31, z - 0.08, z, ORANGE)
	var u := PH
	for i in 4:
		var sp := Vector3(3.7, -1.65 + (i % 2) * 0.85, 0.3 if i < 2 else 1.5)
		if i == 3 and u >= 0.45 and u < 0.81:
			continue
		_srack(S, sp, PI * 0.5, true)
	# buffer robot on its floor rail
	ln(M.part(S, -1), Vector3(RAIL_X, -2.6, 0.01), Vector3(RAIL_X, -0.4, 0.01), STEEL_L, Vector3(0, 0, 1))
	var ry := _ry()
	bx(p1, RAIL_X - 0.2, RAIL_X + 0.2, ry - 0.2, ry + 0.2, 0.0, 0.5, ORANGE)
	var tip: Vector3 = trk([[0.38, Vector3(4.4, -1.35, 2.2)], [0.44, SLOT + Vector3(0.25, 0, 0.5)], [0.47, SLOT + Vector3(0.25, 0, 0.6)],
		[0.53, STAND + Vector3(0.25, 0.3, 0.6)], [0.56, STAND + Vector3(0.25, 0.3, 0.5)], [0.71, STAND + Vector3(0.25, 0.3, 0.5)],
		[0.74, STAND + Vector3(0.25, 0.3, 0.6)], [0.79, SLOT + Vector3(0.25, 0, 0.6)], [0.82, SLOT + Vector3(0.25, 0, 0.5)], [0.88, Vector3(4.4, -1.35, 2.2)]])
	_arm(p1, Vector3(RAIL_X, ry, 0.5), tip)
	if (u >= 0.45 and u < 0.55) or (u >= 0.71 and u < 0.81):
		_srack(S, tip - Vector3(0.25, 0, 0.6), PI * 0.5, true)
	bx(p1, 3.35, 4.05, -2.75, -2.3, 0.0, 0.85, STEEL_D)   # test stand
	cz(p1, 3.35, -2.75, 0.85, 1.6, 0.04, STEEL_L, 4)
	cz(p1, 4.05, -2.75, 0.85, 1.6, 0.04, STEEL_L, 4)
	bx(p1, 3.35, 4.05, -2.79, -2.71, 1.5, 1.6, STEEL_L)
	if u >= 0.55 and u < 0.71:
		_srack(S, STAND, PI * 0.5, true)
		glow(p1, Vector3(3.7, -2.75, 1.55), 0.5, Color8(110, 220, 255))
	_lift_kit(S, u)
	_lift_marks()


## Blast door seen from inside, interlocks, light curtains, controls and the crew.
static func _lift_kit(S: Array, u: float) -> void:
	var p1 := M.part(S, 1)
	var op := _wdoor()
	for x in [4.85, 7.05]:   # inner door jambs and the interlock lamp on each
		bx(p1, x, x + 0.1, -0.25, -0.02, 0.0, 0.7, Color8(70, 76, 72))   # cut at 0.7 m with the wall
		cz(p1, x + 0.05, -0.3, 0.7, 0.95, 0.08, Color8(110, 220, 120) if op > 0.98 else Color8(230, 60, 50), 6)
	for x in [5.1, 6.9]:   # light curtains across the shaft mouth: trip if anyone steps on while the lift runs
		cz(p1, x, -2.55, 0.0, 1.6, 0.04, Color8(240, 200, 60), 4)
	if u >= 0.25 and u < 0.97:
		ln(p1, Vector3(5.1, -2.55, 1.2), Vector3(6.9, -2.55, 1.2), Color8(230, 60, 50, 160), Vector3(0, 1, 0))
	beacon(p1, 7.27, -2.67, 2.0, u >= 0.25 and u < 0.97)
	cabinet(p1, 7.0, 7.55, -2.95, -2.4, 2.0, Color8(80, 88, 96), Color8(120, 190, 240))   # lift drive and interlock cabinet
	bx(p1, 7.05, 7.5, -2.3, -1.95, 0.0, 1.1, Color8(196, 40, 36))                       # foam hose station
	cz(p1, 7.27, -2.12, 1.1, 1.3, 0.16, Color8(196, 40, 36), 8)
	fig(S, WORKER, 7.25, -1.7, 2, "act_0")                      # lift operator at the cabinet
	bx(p1, 3.0, 5.0, -0.02, 0.3, 0.0, 0.7, Color8(150, 152, 146))   # the hall north wall, cut away 3-5 to show the room
	pg(p1, [Vector3(3.0, -0.02, 0.71), Vector3(5.0, -0.02, 0.71), Vector3(5.0, 0.3, 0.71), Vector3(3.0, 0.3, 0.71)], HAZ_K)
	walk(S, WORKER, [Vector2(3.0 + 1.3, -2.9 + 0.3), Vector2(4.35, -0.3)], 0.5 + 0.5 * osc(1.0, 0.2))   # rack checker


static func _lift_marks() -> void:
	mark(101, 6.0, -1.25, 4.8, "WEAPONS LIFT - LINEAR-MOTOR PLATFORM ON TWO GUIDE COLUMNS - 24 M SHAFT TO THE DEEP MAGAZINE")
	mark(102, 6.0, -2.4, 4.4, "GUIDE COLUMNS - STATOR STRIPS ON THE INNER FACE - THE PLATFORM CARRIES THE MOVING MAGNETS")
	mark(103, LANE_A, -0.6, 0.6, "LANE A - POWERED ROLLERS - FULL RACKS ROLL OUT TO THE PREP BAY")
	mark(104, LANE_B, -0.6, 1.2, "LANE B - SPENT RACKS ROLL BACK ONTO THE PLATFORM TO GO DOWN")
	mark(105, 3.7, -1.2, 2.6, "RACK BUFFER - FOUR RESERVE RACKS ON TWO LEVELS - COVERS A LIFT FAULT")
	mark(106, RAIL_X, -1.4, 2.4, "BUFFER ROBOT ON A FLOOR RAIL - MOVES RESERVE RACKS - TEST STAND AT THE RAIL END")
	mark(107, 3.7, -2.55, 1.9, "TEST STAND - BUILT-IN TEST OF A RESERVE RACK WHILE THE LIFT IS DOWN")
	mark(108, 6.0, -0.15, 1.0, "BLAST DOOR FROM INSIDE - SHUTS BEFORE THE LIFT MOVES - LAMPS RED WHILE SHUT")
	mark(109, 6.0, -2.55, 1.8, "LIGHT CURTAINS ACROSS THE SHAFT MOUTH - INTERLOCK STOPS THE LIFT IF BROKEN")
	mark(111, 4.0, 0.15, 1.2, "HALL NORTH WALL AND RAMP GATE CUT AWAY 3-11 TO SHOW THE ROOM - THE REAL WALL IS 7 M HIGH")
	mark(110, 7.27, -2.67, 2.6, "LIFT DRIVE AND INTERLOCK CABINET - OPERATOR - FOAM HOSE STATION - DELUGE PIPES ON THE WALLS")
