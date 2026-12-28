extends SceneTree
## Quick look at the rail cars while modelling: -- --out=<abs png> [--cars=a,b] [--yaws=0,1,2] [--state=json]
const L = preload("res://tools/art/g12_lib.gd")
const R = preload("res://tools/art/g13_rail_model.gd")


func _init() -> void:
	var out := ""
	var cars: Array = R.CARS
	var yaws: Array = [0, 2, 4, 14]
	var st: Array = [{}]
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--out="):
			out = s.substr(6)
		elif s.begins_with("--cars="):
			cars = Array(s.substr(7).split(","))
		elif s.begins_with("--yaws="):
			yaws = Array(s.substr(7).split(",")).map(func(x): return int(x))
		elif s.begins_with("--state="):
			st = JSON.parse_string(s.substr(8))
	var cells: Array = []
	for c in cars:
		for a: Dictionary in st:
			for y in yaws:
				var r := L.render(func(S, T): R.build(S, T, c, a), y * PI / 8.0, 300, 220, Vector2(150, 120), 7)
				cells.append({"img": r.img, "pivot": r.pivot, "label": "%s %d" % [c, y], "figure": true})
	L.sheet(cells, yaws.size(), 3, "RAIL PROBE", out)
	quit()
