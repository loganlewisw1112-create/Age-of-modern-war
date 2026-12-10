extends "res://tools/art/g13_floor_kit.gd"
## Kit demo and worked example (not one of the seven floors): one of everything the kit does, small enough to read in
## one go. Copy its patterns: a spec, a central tube with a deck that runs through the gate (cross), a hangar room
## with a roll-up door and a jet rolling out (cross), a weapons lift behind the north wall (room build), a vehicle
## lift pit (pit cross), keyframed motion with trk(), walkers, labels, close-ups and the strip.
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=demo --frames=0-23 --out=<abs dir>


static func spec() -> Dictionary:
	var paint: Array = []
	paint += hatch_segs(0.2, 5.0, 1.4, 9.0, PAINT)
	paint += rect_segs(1.4, 5.2, 11.0, 8.8, PAINT_DIM, 0.5)
	return {
		"name": "KIT DEMO FLOOR", "file": "floor_demo", "frames": 24, "key": 2, "paint": paint, "hall": _hall_build,
		"tubes": [
			{"kind": "shaft", "axis": "w", "rect": [-13.5, -1.0, 0.75, 13.25], "gate": [5, 9], "deep": true, "build": _tube, "cross": _deck_cross},
			{"kind": "room", "axis": "n", "rect": [12.0, 16.0, -9.0, 0.0], "gate": [12, 16], "hd": 6.0, "cross": _hangar_cross},
			{"kind": "room", "axis": "n", "rect": [5.0, 7.0, -2.5, 0.0], "gate": [5, 7], "hd": 4.5, "build": _wlift},
			{"kind": "pit", "rect": [16.0, 19.0, 10.0, 12.0], "depth": 5.0, "cross": _vlift_cross},
		],
		"closeups": [
			{"at": [2.0, 7.0, 2.0], "size": [420, 240], "frame": 2, "title": "DECK AT HOME - GATE SHUT"},
			{"at": [17.5, 11.0, 1.0], "size": [300, 220], "frame": 12, "title": "VEHICLE LIFT UP"},
		],
		"strip_at": [1.0, 7.0, 2.0], "strip_size": [434, 280],
		"strip": [
			{"frame": 2, "text": "DECK AT HOME - JET ARMED"},
			{"frame": 7, "text": "GATE OPEN - DECK RUNS OUT"},
			{"frame": 11, "text": "JET LIFTS OFF IN THE TUBE"},
			{"frame": 15, "text": "JET CLIMBS OUT OF THIS FLOOR"},
			{"frame": 19, "text": "DECK COMES HOME", "at": [5.0, 7.0, 2.0]},
			{"frame": 22, "text": "NEXT JET ROLLS OUT OF THE HANGAR", "at": [13.0, 3.0, 2.0]},
		],
	}


# ---- loop timing (PH): gate opens .12-.2, deck out .2-.36, jet lifts .4-.62, deck home .66-.82, gate shuts .84-.92,
# ---- the hangar jet rolls onto the deck .8-1.0 and becomes the deck jet of the next loop.
static func _deck_dx() -> float:
	return float(trk([[0.2, 0.0], [0.36, -12.0], [0.66, -12.0], [0.82, 0.0]]))


static func _deck_cross(S: Array) -> void:
	var dx := _deck_dx()
	deck(S, 7.0, 1.3, 1.5 + dx, 6.5 + dx)
	var alt := float(trk([[0.4, 0.0], [0.62, 16.0]]))
	if PH < 0.63:   # the deck jet; after that it has climbed out of this floor
		var a := WY.hover()
		a.alt = alt
		a.fold = float(trk([[0.22, 1.0], [0.36, 0.0]]))
		a.gear = float(trk([[0.44, 1.0], [0.5, 0.0]]))
		a.thr = float(trk([[0.36, 0.0], [0.4, 1.0]]))
		plane(S, WY, a, 4.0 + dx, 7.0, 2.0, PI)
		jet_wash(M.part(S, 1), 4.0 + dx, 7.0, 2.0, float(a.thr) * clampf(1.0 - alt / 10.0, 0.0, 1.0))


static func _tube(S: Array, _t: Dictionary) -> void:
	mark(1, -8.0, 7.0, 3.0, "CENTRAL TUBE - THE DECK RUNS OUT AND THE JET LIFTS OFF HERE")


static func _hangar_cross(S: Array) -> void:
	# the next jet: waits in the hangar, rolls out on its cart from .8 and ends on the deck's home spot at 1.0
	var t := float(trk([[0.8, 0.0], [1.0, 1.0]], true))
	var q := along([Vector2(14.0, -5.0), Vector2(14.0, 7.0), Vector2(4.0, 7.0)], t)
	var yaw := float(trk([[0.86, PI * 0.5], [0.94, PI]]))
	var p: Vector2 = q.p
	var on_deck := float(trk([[0.9, 0.0], [0.96, 1.0]]))   # the cart hands it to the deck over the last stretch
	if on_deck < 1.0:
		agv(S, p.x, p.y, yaw)
	var a := WY.hover()
	a.alt = 0.0
	a.fold = 1.0
	a.gear = 1.0
	a.thr = 0.0
	plane(S, WY, a, p.x, p.y, lerpf(0.55, 2.0, on_deck), yaw)


static func _wlift(S: Array, _t: Dictionary) -> void:
	# weapons lift behind the north wall: the platform comes up with a packed load, waits, goes down empty
	var z := float(trk([[0.0, -5.0], [0.25, 0.0], [0.7, 0.0], [0.95, -5.0]]))
	lift_platform(S, 5.1, 6.9, -2.3, -0.2, z)
	if PH < 0.5:
		pack(M.part(S, 1), M.sub(_T, w(Vector3(6.0, -1.2, z)), PI * 0.5), 4, 3.6, 0.17, RED, 0.0)


static func _vlift_cross(S: Array) -> void:
	var z := float(trk([[0.1, -5.0], [0.4, 0.0], [0.7, 0.0], [0.95, -5.0]]))
	lift_platform(S, 16.1, 18.9, 10.1, 11.9, z)
	ltv(S, 17.5, 11.0, PI, z)


static func _hall_build(S: Array) -> void:
	var gate := float(trk([[0.12, 0.0], [0.2, 1.0], [0.84, 1.0], [0.92, 0.0]]))
	gate_frame(S, "w", 5.0, 9.0, gate)
	gate_sill(S, 7.0, 1.3)
	deck_rails(S, 7.0, 1.3, 11.0)
	door(S, "n", 12.0, 16.0, float(trk([[0.74, 0.0], [0.8, 1.0], [0.98, 1.0], [1.04, 0.0]])))
	door(S, "n", 5.0, 7.0, float(trk([[0.2, 0.0], [0.28, 1.0], [0.6, 1.0], [0.68, 0.0]])), 4.5)
	wall_services(S, [[12, 16], [5, 7]], [[5, 9]])
	var pt := M.part(S, 1)
	robot2(pt, 9.0, 3.0, PI * 0.5, 1.2, osc(2.0))
	cabinet(pt, 9.6, 11.2, 1.0, 1.5, 2.4, Color8(80, 88, 96))
	beacon(pt, 0.4, 4.6, 6.2, gate > 0.05)
	fuel_arm(S, 6.0, 9.4, -PI * 0.5, float(trk([[0.0, 1.0], [0.1, 0.0], [0.9, 0.0], [1.0, 1.0]])))
	walk(S, WORKER, [Vector2(8.0, 10.0), Vector2(12.0, 10.0), Vector2(12.0, 12.5)], float(trk([[0.1, 0.0], [0.5, 1.0], [0.6, 1.0], [1.0, 0.0]], true)))
	fig(S, WORKER, 10.4, 2.2, 2, "act_0")
	mark(2, 2.5, 7.0, 2.6, "SLIDE-OUT DECK - BASE CARRIAGE STAYS ON THE HALL RAILS")
	mark(3, 14.0, 0.0, 6.2, "HANGAR DOOR - THE NEXT JET ROLLS OUT ON ITS CART")
	mark(4, 6.0, 0.0, 4.8, "WEAPONS LIFT - A PACKED LOAD COMES UP FROM THE STORES FLOOR")
	mark(5, 17.5, 11.0, 1.5, "VEHICLE LIFT PIT")
