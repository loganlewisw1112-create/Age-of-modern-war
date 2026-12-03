extends "res://tests/test_base.gd"
## G12 slice 8: procedural maps (sim/maps/procedural12.gd).

const MapGen = preload("res://sim/map_gen.gd")
const P = preload("res://sim/maps/procedural12.gd")
const MapCheck = preload("res://sim/maps/map_check.gd")


func _count(m: Dictionary, code: int) -> int:
	var n := 0
	for b in (m.terrain as PackedByteArray):
		if b == code:
			n += 1
	return n


func test_every_preset_is_listed_and_valid() -> void:
	var defs: Dictionary = MapGen.defs()
	for id in P.ids():
		check(MapGen.has_map(id), id + " is a map id")
		check(defs.has(id), id + " is in content/maps.json")
		for seed in [1, 2026]:
			var m: Dictionary = MapGen.generate(seed, id)
			check(m.has("gen_attempt"), "%s seed %d generates a valid map (%s)" % [id, seed, String(m.get("last_validation_error", ""))])
			check_eq(MapCheck.validate(m), "", "%s seed %d passes the map checks" % [id, seed])
			check_eq((m.biome as PackedByteArray).size(), int(m.w) * int(m.h), id + " has a biome layer")
			check_eq(int(m.biome[0]), int(P.PRESETS[id].biome), id + " uses its biome")
			check((m.resources as Array).size() >= 20, id + " has resources for every start")
			if defs.has(id):
				var listed: Array = []
				for sp in defs[id].spawns:
					listed.append(Vector2i(int(sp[0]), int(sp[1])))
				check_eq(str(listed), str(P.SPAWNS), id + " lists its starts")


func test_seed_changes_the_map_and_same_seed_repeats_it() -> void:
	for id in P.ids():
		var a: Dictionary = MapGen.generate(5, id)
		var b: Dictionary = MapGen.generate(5, id)
		var c: Dictionary = MapGen.generate(6, id)
		check(a.terrain == b.terrain and str(a.resources) == str(b.resources), id + ": the same seed gives the same map")
		check(a.terrain != c.terrain, id + ": another seed gives another map")


func test_presets_differ_in_kind() -> void:
	var plains: Dictionary = MapGen.generate(3, "proc_plains_m")
	var desert: Dictionary = MapGen.generate(3, "proc_desert_m")
	var snow: Dictionary = MapGen.generate(3, "proc_snow_m")
	var waste: Dictionary = MapGen.generate(3, "proc_waste_m")
	var city: Dictionary = MapGen.generate(3, "proc_city_m")
	check(_count(plains, Terrain.FOREST) > _count(desert, Terrain.FOREST) * 3, "plains are far more wooded than desert")
	check(_count(desert, Terrain.RIDGE) > _count(plains, Terrain.RIDGE), "desert has more rock")
	check(_count(desert, Terrain.WATER) == 0 and _count(snow, Terrain.WATER) > 0, "no ponds in the desert, lakes in the snow")
	check((waste.decor as Array).size() > 0 and _count(waste, Terrain.BUILDING) > 0, "the wasteland has ruins")
	check(_count(city, Terrain.BUILDING) >= 150, "the town has buildings (%d cells)" % _count(city, Terrain.BUILDING))
	check(_count(city, Terrain.ROAD) > _count(plains, Terrain.ROAD) + 600, "and a street grid")
	var houses := 0
	for d in city.decor:
		if String(d.id) == "town_house":
			houses += 1
			check(Vector2i(d.cell).x >= P.TOWN_LO and Vector2i(d.cell).x <= P.TOWN_HI, "a house stands in the town district")
	check(houses >= 20, "at least twenty houses (%d)" % houses)


func test_a_match_starts_on_each() -> void:
	for id in P.ids():
		var c := SimWorld.default_config()
		c.map = id
		c.sides[1].ai = false
		check_eq(SimWorld.validate_config(c), "", id + " config is valid")
		var w := SimWorld.new_match(c)
		if not check(w != null, id + " match starts"):
			continue
		check(not w.buildings_of(0).is_empty() and not w.buildings_of(1).is_empty(), id + ": both sides have a base")
		for i in 40:
			w.step()
		var hq: Dictionary = w.buildings_of(0)[0]
		var a := w.spawn_unit("rifleman", 0, (hq.pos as Vector2) + Vector2(0, float(hq.size) * 0.5 + 1.5))
		w.submit({"type": "move", "issuer": 0, "unit_ids": [a], "target": Vector2(63.5, 63.5)})
		var start: Vector2 = w.entities[a].pos
		for i in 200:
			w.step()
		check((w.entities[a].pos as Vector2).distance_to(start) > 8.0, id + ": a soldier ordered to the crossroads sets off")


func test_winter_and_four_sides_work_on_a_generated_map() -> void:
	var c := SimWorld.default_config()
	c.map = "proc_snow_m"
	c.env = {"season": "winter"}
	c.sides.append({"faction": "human_a", "stage": 8, "credits": 1000, "ai": false, "name": "Three", "team": 2})
	c.sides.append({"faction": "human_a", "stage": 8, "credits": 1000, "ai": false, "name": "Four", "team": 3})
	c.sides[1].ai = false
	check_eq(SimWorld.validate_config(c), "", "four sides on a generated map")
	var w := SimWorld.new_match(c)
	if check(w != null, "match starts"):
		check_eq(_count(w.map, Terrain.WATER), 0, "the lakes are frozen in winter")
		for fid in 4:
			check(not w.buildings_of(fid).is_empty(), "side %d has a base" % fid)
