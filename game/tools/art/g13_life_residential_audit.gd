extends SceneTree
## Way audit of the residential floor: every solid box the floor draws is laid on a 20 cm grid (bodies 0.25 m half width), then a
## flood fill from the lift's edge must reach every cabin doorway, every cabin floor and the front of every berth rack.

const R = preload("res://tools/art/g13_life_residential.gd")
const STEP := 0.05


func _init() -> void:
	R.set_canvas(R.spec())
	R._load_art()
	R.LSTATE = "idle"
	R.BSTAGE = 4
	R.REC = []
	R.REC_ON = true
	R.REC_ONLY = true
	R._T = R.M.pose(R.ORG, 0.0)
	var S: Array = []
	R._hall_life(S)
	var nx := int(20.0 / STEP)
	var ny := int(14.0 / STEP)
	var block := PackedByteArray()
	block.resize(nx * ny)
	var grow := 0.25 / 4.0
	for b in R.REC:
		if float(b[4]) > 1.7 or float(b[5]) < 0.3 or String(b[6]) == "residents":
			continue
		for y in range(maxi(0, int(ceil((float(b[2]) - grow) / STEP))), mini(ny - 1, int(floor((float(b[3]) + grow) / STEP))) + 1):
			for x in range(maxi(0, int(ceil((float(b[0]) - grow) / STEP))), mini(nx - 1, int(floor((float(b[1]) + grow) / STEP))) + 1):
				block[y * nx + x] = 1
	var reach := PackedByteArray()
	reach.resize(nx * ny)
	var q: Array = [Vector2i(int(5.5 / STEP), int(5.8 / STEP))]
	reach[q[0].y * nx + q[0].x] = 1
	while not q.is_empty():
		var p: Vector2i = q.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = p + d
			if n.x < 0 or n.y < 0 or n.x >= nx or n.y >= ny or block[n.y * nx + n.x] == 1 or reach[n.y * nx + n.x] == 1:
				continue
			reach[n.y * nx + n.x] = 1
			q.append(n)
	var near := func(x0: float, x1: float, y0: float, y1: float) -> int:
		var c := 0
		for y in range(int(y0 / STEP), int(y1 / STEP) + 1):
			for x in range(int(x0 / STEP), int(x1 / STEP) + 1):
				c += reach[y * nx + x]
		return c
	var cabins := 0
	var racks := 0
	var missed: Array = []
	for r in 3:
		for c in 2:
			for i in 5:
				var x: float = R.COL_X[c] + R.CW_ * i
				var y: float = R.ROW_Y[r]
				if near.call(x + 0.3, x + 0.8, y + 0.3, y + 0.85) > 0:
					cabins += 1
				else:
					missed.append("cabin %d" % (r * 10 + c * 5 + i))
	for r in 4:
		for i in 10:
			if near.call(R.RACK_X + R.RACK_W * i + 0.1, R.RACK_X + R.RACK_W * i + 0.45, R.RACK_Y[r] + 0.3, R.RACK_Y[r] + 0.5) > 0:
				racks += 1
			else:
				missed.append("rack %d" % (r * 10 + i))
	print("WAYS solids %d; cabins reached %d of 30, racks reached %d of 40; berths with a way to the lift %d of 240; stairs %d; missed %s" % [R.REC.size(), cabins, racks, cabins * 4 + racks * 3, near.call(3.2, 3.6, 9.2, 11.8), str(missed)])
	quit()
