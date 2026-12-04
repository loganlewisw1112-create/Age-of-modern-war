extends RefCounted
## G12 slice 8: procedural maps (docs/g12/MAPS_AND_MODES.md). One generator, five presets, each a map id.
## The match seed decides the layout: another seed gives another map of the same kind. Every map is 128 x 128,
## point-symmetric (so every side has the same ground), has four starts and passes the standard map checks
## (sim/maps/map_check.gd): every start and resource reachable on foot and by vehicle.
##   proc_plains_m   temperate: woods, low hills, ponds
##   proc_desert_m   desert: open sand, rock ridges, few trees
##   proc_snow_m     snow: forest belts, frozen-looking lakes, ridges
##   proc_waste_m    wasteland: ruined plants, rock, almost no cover
##   proc_city_m     a town: a street grid of houses and factory blocks in the middle, fields outside
## What is fixed: the four starts, a road from each start to the centre (so routes always exist), base resources.
## What the seed moves: every wood, ridge, pond, hill, dirt patch, contested resource pile, and in the town which
## lots are built on.
## Height: plain ground is level 1 and every hill is level 2 with sloped edges all round (no cliffs).

const MapUtil = preload("res://sim/maps/map_util.gd")
const Elevation = preload("res://sim/systems/elevation.gd")

const W := 128
const H := 128
const SPAWNS := [Vector2i(16, 16), Vector2i(111, 111), Vector2i(108, 22), Vector2i(19, 105)]
const SPAWN_SETS := {"2": [0, 1], "3": [0, 1, 2], "4": [0, 1, 2, 3]}
const BASE := [[6, -2, "salvage", 2000], [7, 3, "salvage", 2000], [-5, 4, "salvage", 2000], [4, 7, "ore", 3000], [-4, -3, "ore", 3000]]
## biome: the terrain layer's tile set (0 temperate, 1 desert, 2 snow, 3 wasteland).
const PRESETS := {
	"proc_plains_m": {"name": "Open Country", "biome": 0, "forest": 30, "dirt": 10, "ridge": 4, "pond": 4, "hill": 8, "ruin": 0, "town": 0.0, "piles": 6},
	"proc_desert_m": {"name": "Dry Basin", "biome": 1, "forest": 4, "dirt": 18, "ridge": 10, "pond": 0, "hill": 10, "ruin": 0, "town": 0.0, "piles": 6},
	"proc_snow_m": {"name": "Frozen Plain", "biome": 2, "forest": 24, "dirt": 4, "ridge": 6, "pond": 7, "hill": 5, "ruin": 0, "town": 0.0, "piles": 6},
	"proc_waste_m": {"name": "Dead Zone", "biome": 3, "forest": 3, "dirt": 14, "ridge": 8, "pond": 1, "hill": 4, "ruin": 7, "town": 0.0, "piles": 8},
	"proc_city_m": {"name": "Township", "biome": 0, "forest": 12, "dirt": 6, "ridge": 0, "pond": 0, "hill": 0, "rise": 5, "ruin": 0, "town": 0.62, "piles": 6},
}
## Town district: streets every STREET cells between TOWN_LO and TOWN_HI on both axes.
const TOWN_LO := 40
const TOWN_HI := 88
const STREET := 8


static func ids() -> Array:
	return PRESETS.keys()


static func gen(id: String, seed_value: int, attempt: int) -> Dictionary:
	var P: Dictionary = PRESETS[id]
	var rng := SimRng.new(seed_value * 7919 + attempt * 104729 + (absi(id.hash()) % 9973))
	var t := PackedByteArray()
	t.resize(W * H)
	t.fill(Terrain.GRASS)
	var none := []
	var decor := []
	var pois := [{"type": "crossroads", "name": "Crossroads", "cell": Vector2i(63, 63)}]
	# roads: each start to the centre by a dog-leg; the mirror start gets the mirrored road
	for si in [0, 2]:
		var s: Vector2i = SPAWNS[si]
		var bend := Vector2i(s.x, 63) if si == 0 else Vector2i(63, s.y)
		MapUtil.road(t, W, H, [s + Vector2i(0, 4 if si == 0 else 0) + Vector2i(0 if si == 0 else -4, 0), bend, Vector2i(63, 63)], 1, -1, none)
	var keep := []   # cells the seeded features must stay clear of
	if float(P.town) > 0.0:
		_town(t, decor, keep, rng, float(P.town))
		pois.append({"type": "town", "name": "Town", "cell": Vector2i(63, 63)})
	MapUtil.base_pads(t, W, H, SPAWNS, 5.5)
	var prot := MapUtil.protect_mask(t, W, H, SPAWNS, 11.0, keep, 1)
	for k in int(P.ruin):
		var o := Vector2i(rng.randi_range(8, W - 12), rng.randi_range(8, 56))
		if _clear(t, prot, o, 3):
			_decor(t, decor, "ruined_plant", o, Vector2i(3, 3))
			pois.append({"type": "ruined_plant", "name": "Ruined plant", "cell": o})
	prot = MapUtil.protect_mask(t, W, H, SPAWNS, 11.0, keep, 1)
	for k in int(P.ridge):
		MapUtil.ridge_line(t, prot, W, H, rng, Vector2(rng.randi_range(8, W - 9), rng.randi_range(8, 58)), rng.randf_range(0.0, PI), rng.randi_range(6, 14), rng.randf_range(0.8, 1.6))
	for k in int(P.pond):
		MapUtil.blob(t, prot, W, H, rng, Vector2i(rng.randi_range(8, W - 9), rng.randi_range(8, 58)), rng.randf_range(2.0, 4.0), Terrain.WATER)
	for k in int(P.hill):
		MapUtil.blob(t, prot, W, H, rng, Vector2i(rng.randi_range(6, W - 7), rng.randi_range(6, 60)), rng.randf_range(2.5, 5.0), Terrain.HILL)
	# Township has no seeded hills of its own, so it gets a few rises outside the streets. They are drawn from their
	# own generator so the rest of the town's layout for a seed stays what it was.
	var rng2 := SimRng.new(seed_value * 7919 + attempt * 104729 + (absi(id.hash()) % 9973) + 17)
	for k in int(P.get("rise", 0)):
		MapUtil.blob(t, prot, W, H, rng2, Vector2i(rng2.randi_range(6, W - 7), rng2.randi_range(6, 34)), rng2.randf_range(2.5, 4.5), Terrain.HILL)
	for k in int(P.dirt):
		MapUtil.blob(t, prot, W, H, rng, Vector2i(rng.randi_range(4, W - 5), rng.randi_range(4, 60)), rng.randf_range(1.5, 3.5), Terrain.DIRT)
	for k in int(P.forest):
		MapUtil.blob(t, prot, W, H, rng, Vector2i(rng.randi_range(4, W - 5), rng.randi_range(4, 60)), rng.randf_range(1.8, 4.2), Terrain.FOREST)
	var resources := []
	var taken := {}
	for si in [0, 2]:
		var s: Vector2i = SPAWNS[si]
		var sx := 1 if s.x <= W / 2 else -1
		var sy := 1 if s.y <= H / 2 else -1
		for b in BASE:
			MapUtil.add_res(t, W, H, SPAWNS, resources, taken, String(b[2]), int(b[3]), s + Vector2i(int(b[0]) * sx, int(b[1]) * sy))
	for k in int(P.piles):
		MapUtil.add_res(t, W, H, SPAWNS, resources, taken, "ore" if k % 2 == 0 else "salvage", 2500,
			Vector2i(rng.randi_range(10, W - 11), rng.randi_range(26, 60)))
	var biome := PackedByteArray()
	biome.resize(W * H)
	biome.fill(int(P.biome))
	var m := {
		"id": id, "name": String(P.name), "size": "m", "w": W, "h": H, "terrain": t, "biome": biome,
		"spawns": SPAWNS.duplicate(), "spawn_sets": SPAWN_SETS.duplicate(true), "max_sides": 4,
		"resources": resources, "bridges": [], "hold_bridge": 0, "bridge_cells": [], "decor": decor, "pois": pois, "seed": seed_value,
		"fair_tol": 3.0, "min_open_frac": 0.45, "procedural": true,
		"height": MapUtil.new_layer(W, H, 1), "ramps": MapUtil.new_layer(W, H, 0),
	}
	# Hills are real high ground (height level 2), the same rule old maps follow when they load (Elevation.migrate_hill):
	# a unit on a hill sees and shoots further. Every edge of a hill is a slope, so there are no cliffs and nothing
	# is cut off. Placement is unchanged: this runs on the finished terrain.
	Elevation.migrate_hill(m)
	return m


## Street grid with houses on the lots. Works on the upper half; every write is mirrored.
static func _town(t: PackedByteArray, decor: Array, keep: Array, rng: SimRng, density: float) -> void:
	var none := []
	for k in range(TOWN_LO, TOWN_HI + 1, STREET):
		MapUtil.road(t, W, H, [Vector2i(k, TOWN_LO), Vector2i(k, TOWN_HI)], 0, -1, none)
		MapUtil.road(t, W, H, [Vector2i(TOWN_LO, k), Vector2i(TOWN_HI, k)], 0, -1, none)
	for by in range(TOWN_LO, TOWN_HI, STREET):
		for bx in range(TOWN_LO, TOWN_HI, STREET):
			var o := Vector2i(bx + 1, by + 1)             # the lot inside the streets: 7 x 7
			var mo := Vector2i(W - 1 - (bx + STREET - 1), H - 1 - (by + STREET - 1))
			if o.y * W + o.x >= mo.y * W + mo.x:
				continue                                  # the mirror lot (or the centre lot): written by its twin
			for y in range(by, by + STREET + 1):
				for x in range(bx, bx + STREET + 1):
					keep.append(Vector2i(x, y))
					keep.append(Vector2i(W - 1 - x, H - 1 - y))
			if rng.randf() > density:
				continue                                  # an empty lot: a square or a yard
			if rng.randf() < 0.22:
				_decor(t, decor, "factory_block", o + Vector2i(2, 2), Vector2i(3, 3))
				continue
			for q in [Vector2i(1, 1), Vector2i(4, 1), Vector2i(1, 4), Vector2i(4, 4)]:
				if rng.randf() < 0.8:
					_decor(t, decor, "town_house", o + q, Vector2i(2, 2))


## A solid decor footprint and its mirror.
static func _decor(t: PackedByteArray, decor: Array, id: String, o: Vector2i, sz: Vector2i) -> void:
	MapUtil.rect(t, W, H, o.x, o.y, o.x + sz.x - 1, o.y + sz.y - 1, Terrain.BUILDING)
	decor.append({"id": id, "cell": o, "size": sz})
	decor.append({"id": id, "cell": Vector2i(W - sz.x - o.x, H - sz.y - o.y), "size": sz})


## True when the n x n footprint at o (with a one-cell margin) is plain, unprotected ground.
static func _clear(t: PackedByteArray, prot: PackedByteArray, o: Vector2i, n: int) -> bool:
	for dy in range(-1, n + 1):
		for dx in range(-1, n + 1):
			var c := o + Vector2i(dx, dy)
			if not MapUtil.inb(c, W, H) or prot[c.y * W + c.x] != 0:
				return false
			var code := t[c.y * W + c.x]
			if code != Terrain.GRASS and code != Terrain.DIRT:
				return false
	return true
