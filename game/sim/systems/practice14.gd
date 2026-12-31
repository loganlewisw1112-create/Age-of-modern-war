extends RefCounted
## G14 practice match (cfg.practice14): the first Human A side starts at Stage 10, rich, powered, with a Motor Pool, a
## barracks and open ground beside the base for the Blackline building. The rest is an ordinary match.

const Construction = preload("res://sim/systems/construction.gd")
const Movement = preload("res://sim/systems/movement.gd")
const Practice12 = preload("res://sim/systems/practice12.gd")

const START := {"credits": 60000, "salvage": 25000, "ore": 12000, "ammo": 20000, "fuel": 20000}


static func setup(w: SimWorld) -> void:
	w.cfg["ai_difficulty"] = "easy"   # room to try things
	var ids: Array = w.factions.keys()
	ids.sort()
	for fid in ids:
		if String(w.factions[fid].get("faction_def", "")) != "human_a" or bool(w.factions[fid].get("is_ai", false)):
			continue
		w.factions[fid].stage = 10
		w.factions[fid].pop_cap_floor = 1000000 if w.factions[fid].has("unlimited") else 400   # 1000000 = "NO CAP" on the top bar
		w.credit(fid, START, "practice14")
		var hqs := w.buildings_of(fid, "hq")
		if hqs.is_empty():
			return
		var hq: Dictionary = hqs[0]
		var keep := site(w, fid, hq)
		var taken := Practice12._taken(w)
		if keep.x >= 0:   # hold the ground for the Blackline building and its tower
			Practice12._reserve(taken, keep + Vector2i(-12, -5), 24, 0)
		var cells := Practice12._cells_by_distance(w, hq.cell)
		for def in ["generator", "generator", "generator", "generator", "motor_pool", "barracks", "depot"]:
			var size := int(Content.building(def).size)
			for c in cells:
				if Practice12._area_free(w, taken, c, size, 1) and w.spawn_building(def, fid, c, true) >= 0:
					Practice12._reserve(taken, c, size, 1)
					break
		if keep.x >= 0:
			w.sys_state["practice14"] = {"site": keep}
			_outpost(w, fid, Vector2(keep) + Vector2(6, 6), hq.pos)
		return


## The first enemy side keeps a small camp within a short walk, so weapons can be tried at once.
static func _outpost(w: SimWorld, fid: int, home: Vector2, hq: Vector2) -> void:
	var foe := -1
	for f in w.factions:
		if w.is_enemy(fid, int(f)):
			foe = int(f)
			break
	if foe < 0:
		return
	var goal := home + Vector2(38, 0)
	for b in w.entities.values():
		if b.kind == "building" and int(b.owner) == foe:
			goal = b.pos
			break
	var at := home + (goal - home).normalized() * 38.0
	var taken := Practice12._taken(w)
	var mach := String(w.factions[foe].get("faction_def", "")) == "machine"
	var n := 0
	for def in (["m_arc_pylon", "m_sentry_mine", "generator"] if mach else ["guard_tower", "guard_tower", "generator"]):
		if Content.building(def).is_empty():
			continue
		for c in Practice12._cells_by_distance(w, Vector2i(at)):
			if Vector2(c).distance_to(home) > 32.0 and Vector2(c).distance_to(hq) > 30.0 and Practice12._area_free(w, taken, c, int(Content.building(def).size), 2):
				if w.spawn_building(def, foe, c, true) >= 0:
					Practice12._reserve(taken, c, int(Content.building(def).size), 2)
					at = Vector2(c) if n == 0 else at
					n += 1
					break
	var us: Array = ["m_walker", "m_tracked", "m_scout_crawler", "m_scout_crawler", "m_scout_crawler", "m_jackal"] if mach else ["b_rhomboid", "rifleman", "rifleman", "rifleman", "rifleman"]
	for i in us.size():
		var p := at + Vector2.from_angle(TAU * i / us.size()) * 4.0
		var cc := Movement.nearest_free_cell(w, w.cell_of(p), "vehicle")
		var id := w.spawn_unit(String(us[i]), foe, Vector2(cc) + Vector2(0.5, 0.5))
		w.entities[id].order = {"type": "hold"}
	w.sys_state["practice14"]["camp"] = at


static func reveal(w: SimWorld) -> void:
	if not w.sys_state.has("practice14"):
		return
	var c := Vector2(w.sys_state.practice14.site) + Vector2(2, 5)
	for fid in w.factions:
		if bool(w.factions[fid].is_ai):
			continue
		var ex: PackedByteArray = w.fog[fid].explored
		for y in int(w.map.h):
			for x in int(w.map.w):
				if Vector2(x, y).distance_to(c) <= 24.0:
					ex[y * int(w.map.w) + x] = 1
		w.fog[fid].explored = ex


## The nearest spot where the building fits, with free ground for its tower.
static func site(w: SimWorld, fid: int, hq: Dictionary) -> Vector2i:
	var best := Vector2i(-1, -1)
	var bd := INF
	var d := Content.building("a_blacksite")
	var td := Content.building("a_bl_racktower")
	for y in range(hq.cell.y - 26, hq.cell.y + 27):
		for x in range(hq.cell.x - 26, hq.cell.x + 27):
			var c := Vector2i(x, y)
			var s := Vector2(c + Vector2i(6, 6)).distance_to(hq.pos)
			if s >= bd:
				continue
			var ok := true
			for q in Content.rects("a_blacksite", c, 12):
				if Construction._ground_error(w, fid, "a_blacksite", d, q[0], Vector2i(int(q[1]), int(q[1]))) != "":
					ok = false
					break
			if not ok or Construction._ground_error(w, fid, "a_bl_racktower", td, c + Vector2i(5, -5), Vector2i(5, 5)) != "":
				continue
			best = c
			bd = s
	return best
