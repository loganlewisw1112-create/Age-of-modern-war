extends SceneTree
## Checks the residents' places of the residential floor (doors(), berths(), places() of g13_life_residential.gd): every straight line from a way point
## to its place stays clear of every solid box the floor draws between 0.35 and 1.5 m (a body half 0.2 m wide; the last 0.17 tiles may touch the thing used).
##   godot --headless --path . -s tools/art/g13_life_residential_ways.gd

const R = preload("res://tools/art/g13_life_residential.gd")
const HALF := 0.05

var _boxes: Array = []


func _init() -> void:
	R.set_canvas(R.spec())
	R._load_art()
	R.GAME = true
	R.LSTATE = "work"
	R.BSTAGE = 4
	R.PH = 0.11
	R.WPH = 0.11
	R.CREW = []
	R.REC = []
	R.REC_ON = true
	R.REC_ONLY = true
	R._T = R.M.pose(R.ORG, 0.0)
	R._hall_life([])
	_boxes = R.REC.filter(func(b): return float(b[4]) < 1.5 and float(b[5]) > 0.35)
	var bad: Array = []
	for d in R.doors():
		_line(bad, "door " + d[4], [Vector2(d[2], d[3]), Vector2(d[0], d[3]), Vector2(d[0], d[1])], 0.0)
	for b in R.berths():
		var way := Vector2(b[6], b[7])
		var at := Vector2(b[4], b[5])
		if String(b[8]).begins_with("cabin"):
			var in_y := way.y - 0.34
			_line(bad, "berth " + b[8], [way, Vector2(way.x, in_y), Vector2(at.x, in_y), at], 0.0)
		else:
			_line(bad, "berth " + b[8], [way, at], 0.0)
	for p in R.places():
		var pts: Array = [Vector2(p[3], p[4]), Vector2(p[0], p[4])]
		if p[1] != p[4]:
			pts.append(Vector2(p[0], p[1]))
		_line(bad, "place %s %.2f %.2f" % [p[5], p[0], p[1]], pts, 0.17)
	print("WAYS doors %d berths %d places %d boxes %d, lines through something: %d" % [R.doors().size(), R.berths().size(), R.places().size(), _boxes.size(), bad.size()])
	for s in bad:
		print("  ", s)
	quit()


func _line(bad: Array, what: String, pts: Array, skip: float) -> void:
	var seen := {}
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var len_ := maxf(0.0, a.distance_to(b) - (skip if i == pts.size() - 2 else 0.0))
		for k in int(ceilf(len_ / 0.02)) + 1:
			var p := a.move_toward(b, minf(len_, 0.02 * k))
			for x in _boxes:
				if p.x > float(x[0]) - HALF and p.x < float(x[1]) + HALF and p.y > float(x[2]) - HALF and p.y < float(x[3]) + HALF:
					var s := "%s: %s [%.2f-%.2f, %.2f-%.2f, z %.2f-%.2f]" % [what, x[6], x[0], x[1], x[2], x[3], x[4], x[5]]
					if not seen.has(s):
						seen[s] = true
						bad.append(s)
