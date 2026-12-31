extends RefCounted
## The "Hours In" match (cfg.hours_in14): Great Basin, a 256 x 256 desert with a flat building ground at each end. No class_name: preload by const.
## The roads inside the player's base, its headquarters cell and every building come from content13/hours_in/base.json (sim/systems/hours_in14.gd reads the same file),
## so the base stands on the ground made for it. Everything outside the two building grounds is seeded: ridges, hills, dirt, a few dry woods, ore and salvage.
## Point-symmetric like every other map: (x, y) <-> (255 - x, 255 - y).

const MapUtil = preload("res://sim/maps/map_util.gd")
const Elevation = preload("res://sim/systems/elevation.gd")

const ID := "great_basin_l"
const W := 256
const H := 256
const BASE_FILE := "res://content13/hours_in/base.json"
const GROUND := Rect2i(2, 100, 146, 153)   # the player's end, kept flat and clear; its mirror is the Machine's
const PILES := [[60, 60], [30, 40], [90, 20], [24, 84], [110, 70], [84, 88], [120, 30], [12, 60], [70, 14], [100, 48]]

static var _file: Dictionary = {}


static func base() -> Dictionary:
	if _file.is_empty():
		_file = JSON.parse_string(FileAccess.get_file_as_string(BASE_FILE))
	return _file


static func try_gen(seed_value: int, attempt: int) -> Dictionary:
	var rng := SimRng.new(seed_value * 5003 + attempt * 104729 + 1414)
	var t := PackedByteArray()
	t.resize(W * H)
	t.fill(Terrain.GRASS)
	var plan := base()
	var hq := Vector2i(int(plan.hq[0]), int(plan.hq[1]))
	var spawns := [hq, MapUtil.mirror(hq, W, H)]
	var none := []
	# the long road between the two bases, and a side road round the middle
	for r in plan.get("open_roads", [[[126, 188], [150, 188], [150, 127], [127, 127]], [[66, 126], [66, 104], [105, 104], [105, 127], [127, 127]]]):
		var pts := []
		for c in r:
			pts.append(Vector2i(int(c[0]), int(c[1])))
		MapUtil.road(t, W, H, pts, 1, -1, none)
	var margin := []
	for y in range(GROUND.position.y, GROUND.end.y, 2):
		for x in range(GROUND.position.x, GROUND.end.x, 2):
			if x + y * 1 > 0 and not (x > 128 and y < 128):
				margin.append(Vector2i(x, y))
				margin.append(MapUtil.mirror(Vector2i(x, y), W, H))
	for r in plan.get("keep", []):   # forts and minefields outside the walls: x0, y0, x1, y1
		for y in range(int(r[1]), int(r[3]) + 1):
			for x in range(int(r[0]), int(r[2]) + 1):
				if x >= 0 and y >= 0 and x < W and y < H:
					margin.append(Vector2i(x, y))
					margin.append(MapUtil.mirror(Vector2i(x, y), W, H))
	var prot := MapUtil.protect_mask(t, W, H, spawns, 6.0, margin, 1)
	for k in 26:
		MapUtil.ridge_line(t, prot, W, H, rng, Vector2(rng.randi_range(6, W - 7), rng.randi_range(6, 126)), rng.randf_range(0.0, PI), rng.randi_range(6, 16), rng.randf_range(0.8, 1.6))
	for k in 24:
		MapUtil.blob(t, prot, W, H, rng, Vector2i(rng.randi_range(6, W - 7), rng.randi_range(6, 124)), rng.randf_range(2.5, 6.0), Terrain.HILL)
	for k in 46:
		MapUtil.blob(t, prot, W, H, rng, Vector2i(rng.randi_range(4, W - 5), rng.randi_range(4, 124)), rng.randf_range(1.5, 4.0), Terrain.DIRT)
	for k in 12:
		MapUtil.blob(t, prot, W, H, rng, Vector2i(rng.randi_range(4, W - 5), rng.randi_range(4, 124)), rng.randf_range(1.8, 3.6), Terrain.FOREST)
	var resources := []
	var taken := {}
	for i in PILES.size():
		MapUtil.add_res(t, W, H, spawns, resources, taken, "ore" if i % 2 == 0 else "salvage", 6000, Vector2i(PILES[i][0], PILES[i][1]))
	for r in plan.get("piles", []):
		MapUtil.add_res(t, W, H, spawns, resources, taken, String(r[0]), 9000, Vector2i(int(r[1]), int(r[2])))
	for r in plan.roads:   # the player's own streets, and the same for the other side
		MapUtil.rect(t, W, H, int(r[0]), int(r[1]), int(r[2]), int(r[3]), Terrain.ROAD)
	var biome := PackedByteArray()
	biome.resize(W * H)
	biome.fill(1)
	var m := {
		"id": ID, "name": "Great Basin", "size": "l", "w": W, "h": H, "terrain": t, "biome": biome,
		"spawns": spawns, "spawn_sets": {"2": [0, 1]}, "max_sides": 2,
		"resources": resources, "bridges": [], "hold_bridge": 0, "bridge_cells": [], "decor": [], "pois": [{"type": "crossroads", "name": "Crossroads", "cell": Vector2i(127, 127)}], "seed": seed_value,
		"fair_tol": 3.0, "min_open_frac": 0.45, "procedural": true,
		"height": MapUtil.new_layer(W, H, 1), "ramps": MapUtil.new_layer(W, H, 0),
	}
	Elevation.migrate_hill(m)
	return m
