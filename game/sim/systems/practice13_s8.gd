extends RefCounted
## G13 PLAY-08: the slice 8 practice match (PLAY_G13_S8.bat), built from the match config so a recorded match replays.
## cfg.practice13_s8_base (needs strike13; practice13_s8 lifts the Juggernaut's Last Protocol limits): the lowest side that plays Modern
## Human starts at Stage 10 with an Anvil Drop Facility and its two ships, the R&D Hangar with a Juggernaut on the line, a UGV Works and
## Bay at level 2 with a stored fleet, and a bunker entrance some distance off; a Machine EW party stands in the field.
## Every building goes where a real build may go (Construction.placement_error). What found no room is listed in prac.missing.
## State: sys_state.strike13.prac = {bay, hangar, ew: [ids], at: [x, y] of the party, missing}. All numbers PROPOSED (no source gives them), PROVISIONAL.
## No class_name: preload by const.

const Construction = preload("res://sim/systems/construction.gd")
const Practice12 = preload("res://sim/systems/practice12.gd")
const Practice13 = preload("res://sim/systems/practice13.gd")
const Foot13 = preload("res://sim/systems/foot13.gd")
const Movement = preload("res://sim/systems/movement.gd")
const U = preload("res://sim/systems/understrike11.gd")
const Terrain = preload("res://sim/terrain.gd")

const START := {"credits": 20000, "salvage": 8000, "ore": 8000, "timber": 3000, "fuel": 4000, "ammo": 4000}
const GAP := 3                 # free tiles round every building: a Juggernaut has to pass
const RANGE := 42              # tiles from the HQ the search goes
const POWER_SPARE := 60        # power left over once everything runs
const TUNNEL := [34, 58]       # Manhattan tiles from the Bay to the bunker entrance (tunnel deploy reaches 60)
const FAR := 22                # and from every other building of the side
const EW_AT := 30.0            # tiles from the HQ towards the enemy where the EW party stands
const EW := ["m_ew_node", "m_ew_node", "m_scout_crawler", "m_scout_crawler"]
const TANKS := 3               # something for the Anvils to lift
const STORED := {"a_ugv_l_picket": 4, "a_ugv_l_skyward": 2, "a_ugv_m_breaker": 1, "a_ugv_m_picket": 1}
const FIRST_LEFT_S := 40       # seconds until the first Juggernaut stands
const READY := 12              # ticks until every building has its row


static func setup(w: SimWorld) -> void:
	var fid := Practice13._human_a(w)
	if fid < 0 or not w.sys_state.has("strike13"):
		return
	var f: Dictionary = w.factions[fid]
	f.stage = Practice13.STAGE
	f.pop_cap_floor = maxi(int(f.get("pop_cap_floor", 0)), 200)
	w.credit(fid, START, "strike13_practice")
	var hq: Dictionary = w.buildings_of(fid, Content.role(String(f.faction_def), "hq"))[0]
	var p := {"ew": [], "missing": []}
	var cells := _cells(w, hq.cell)
	_needs(w, fid, "a_anvil_drop_facility", cells, p)
	var yard := _put(w, fid, "a_anvil_drop_facility", cells, p)
	_needs(w, fid, "a_juggernaut_hangar", cells, p)
	p.hangar = _put(w, fid, "a_juggernaut_hangar", cells, p)
	var bay_w: int = Foot13.of_def(Content.building("a_ugv_bay")).x
	_needs(w, fid, "a_ugv_works", cells, p)
	var works := _put(w, fid, "a_ugv_works", cells, p, bay_w)
	p.bay = -1
	if works >= 0:
		p.bay = w.spawn_building("a_ugv_bay", fid, Vector2i(w.entities[works].cell) + Vector2i(Foot13.of(w.entities[works]).x, 0), true)
	_power(w, fid, cells, p)
	if int(p.bay) >= 0:
		_tunnel(w, fid, w.entities[p.bay].cell, p)
	if yard >= 0:
		var b: Dictionary = w.entities[yard]
		for i in TANKS:
			w.spawn_unit("mbt", fid, Vector2(b.cell) + Vector2(4.5 + 3.0 * i, Foot13.of(b).y + 1.5))
	_party(w, fid, hq, p)
	w.sys_state.strike13.prac = p


## Cells by distance from the HQ, then y, then x.
static func _cells(w: SimWorld, at: Vector2i) -> Array:
	var out := []
	for dy in range(-RANGE, RANGE + 1):
		for dx in range(-RANGE, RANGE + 1):
			if dx * dx + dy * dy <= RANGE * RANGE and w.in_bounds(at + Vector2i(dx, dy)):
				out.append([dx * dx + dy * dy, dy, dx])
	out.sort()
	return out.map(func(c): return at + Vector2i(c[2], c[1]))


## What def requires, and what that requires, before it.
static func _needs(w: SimWorld, fid: int, def: String, cells: Array, p: Dictionary) -> void:
	for r in Content.building(def).get("requires", []):
		if w.buildings_of(fid, String(r)).is_empty():
			_needs(w, fid, String(r), cells, p)
			_put(w, fid, String(r), cells, p)


## Spawns def at the nearest cell that a real build may use, with room round it (and `more` tiles kept on its +x end). -1: no room.
static func _put(w: SimWorld, fid: int, def: String, cells: Array, p: Dictionary, more := 0) -> int:
	var wh: Vector2i = Foot13.of_def(Content.building(def))
	var all := wh + Vector2i(more, 0)
	var used := []
	var walls := []   # without the gap: paving may run past a building, not under it
	for e in w.entities.values():
		if e.kind == "building":
			used.append(Rect2i(Foot13.rect(e)).grow(GAP))
			used.append_array(_paving(String(e.def), Vector2i(e.cell)))
			walls.append(Rect2i(Foot13.rect(e)).grow(1))
		elif e.kind == "resource" or e.kind == "wreck":
			used.append(Rect2i(Vector2i(Vector2(e.pos).floor()), Vector2i.ONE).grow(1))
	if not _paving(def, Vector2i.ZERO).is_empty():
		cells = _rear(w, cells)
	for c in cells:
		var o: Vector2i = c - all / 2
		var r := Rect2i(o, all)
		if used.any(func(x): return (x as Rect2i).intersects(r)) or not _open(w, r.grow(1)):
			continue
		if _paving(def, o).any(func(x): return not _open(w, x) or walls.any(func(y): return (y as Rect2i).intersects(x))):
			continue   # the apron and the runway need clear ground too: they ran under the HQ (review F4)
		if Construction.placement_error(w, fid, def, o) != "":
			continue
		var id := w.spawn_building(def, fid, o, true)
		if id >= 0:
			return id
	p.missing.append(def)
	return -1


## The same cells, the map corner behind the HQ first: a runway in front of it takes the place of the drop facility.
static func _rear(w: SimWorld, cells: Array) -> Array:
	var size := Vector2i(int(w.map.w), int(w.map.h))
	var hq: Vector2i = cells[0]
	var corner := Vector2i(0 if hq.x * 2 < size.x else size.x - 1, 0 if hq.y * 2 < size.y else size.y - 1)
	var out := cells.map(func(c): return [(c - corner).length_squared(), c.y, c.x])
	out.sort()
	return out.map(func(c): return Vector2i(c[2], c[1]))


## The apron, the landing spot and the runway of an airfield at `cell`, in tiles; [] for every other building.
static func _paving(def: String, cell: Vector2i) -> Array:
	var lo: Dictionary = SimWorld.Airfield.layout_for(def, cell, 0)
	var out := []
	for r in [lo.get("apron", Rect2()), lo.get("spot", Rect2())] + lo.get("runways", []).map(func(l): return Rect2(l[0], Vector2.ZERO).expand(l[1]).grow(1.0)):
		if r.size.x > 0.0 and r.size.y > 0.0:
			out.append(Rect2i(Vector2i(r.position.floor()), Vector2i(r.end.ceil()) - Vector2i(r.position.floor())))
	return out


static func _open(w: SimWorld, r: Rect2i) -> bool:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if not w.in_bounds(Vector2i(x, y)) or not Terrain.buildable(w.terrain_at(Vector2i(x, y))):
				return false
	return true


static func _power(w: SimWorld, fid: int, cells: Array, p: Dictionary) -> void:
	var def := Content.role(String(w.factions[fid].faction_def), "power")
	var each := int(Content.building(def).get("power", 0))
	var sum := 0
	for b in w.buildings_of(fid):
		sum += int(Content.building(String(b.def)).get("power", 0))
	while each > 0 and sum < POWER_SPARE:
		if _put(w, fid, def, cells, p) < 0:
			return
		sum += each


## The far entrance: three floors, no rooms (Practice13's second bunker, without the network).
static func _tunnel(w: SimWorld, fid: int, from: Vector2i, p: Dictionary) -> void:
	var wh: Vector2i = Foot13.of_def(Content.building(U.ENTRANCE))
	for d in range(TUNNEL[0], TUNNEL[1] + 1):
		for c in Practice13._ring(from, d):
			if not _open(w, Rect2i(c, wh).grow(2)):
				continue
			var why := Construction.placement_error(w, fid, U.ENTRANCE, c)
			if why != "" and not why.begins_with("Too far from your base"):   # an outpost: it was dug from buildings long gone
				continue
			if w.entities.values().any(func(e): return e.kind == "building" and Vector2(e.pos).distance_to(Vector2(c)) < (Practice13.ENEMY_GAP if int(e.owner) != fid else FAR)):
				continue
			var id := w.spawn_building(U.ENTRANCE, fid, c, true)
			if id >= 0:
				Practice13._three_floors(w, w.entities[id])
				p.exit = id
				return
	p.missing.append(U.ENTRANCE)


## Machine EW in the field, on the way to the enemy. Only against a side that plays the Machine.
static func _party(w: SimWorld, fid: int, hq: Dictionary, p: Dictionary) -> void:
	for foe in w.factions:
		if not w.is_enemy(fid, int(foe)) or String(w.factions[foe].faction_def) != "machine":
			continue
		var theirs := w.buildings_of(int(foe))
		if theirs.is_empty():
			return
		var aim: Vector2 = Vector2(hq.pos) + (Vector2(theirs[0].pos) - Vector2(hq.pos)).normalized() * EW_AT
		var n := 0
		for c in Practice13._ring(Vector2i(aim.floor()), 0) + Practice13._ring(Vector2i(aim.floor()), 3) + Practice13._ring(Vector2i(aim.floor()), 6):
			if n < EW.size() and w.in_bounds(c) and _open(w, Rect2i(c, Vector2i.ONE).grow(1)):
				p.ew.append(w.spawn_unit(EW[n], int(foe), Vector2(c) + Vector2(0.5, 0.5)))
				n += 1
		return


## World step, while prac is there: the Juggernaut on the line and the fleet in the Bay once the buildings have their rows; the EW party stays.
static func tick(w: SimWorld) -> void:
	var p: Dictionary = w.sys_state.strike13.prac
	if w.tick == READY:
		var row = SimWorld.Jugg13.row_of(w, w.entities.get(int(p.hangar)))
		if row != null and not row.has("b"):
			var d := Content.production(SimWorld.Jugg13.UNIT)
			row.b = {"left": FIRST_LEFT_S * SimWorld.TICK_RATE, "total": int(d.train_time) * SimWorld.TICK_RATE, "paid": d.cost.duplicate()}
		var b = w.entities.get(int(p.bay))
		var bay = w.sys_state.ugv13.get("bays", {}).get(int(p.bay))
		if b != null and bay != null:
			bay.lvl = 2
			w.sys_state.ugv13.works[int(SimWorld.Ugv13.Bay13.works_of(w, b).id)].lvl = 2
			for def in STORED:
				for i in int(STORED[def]):
					var e: Dictionary = w.entities[w.spawn_unit(def, int(b.owner), b.pos)]
					e.ugv13 = {"home": -1, "ln": true}
					SimWorld.Ugv13.Bay13.store(w, b, bay, e)
	for id in p.ew:   # runs right after the step's orders: the Machine's AI would call them home
		var e = w.entities.get(int(id))
		if e != null and String(e.order.get("type", "")) != "hold":
			Movement.stop_path(e)
			e.order = {"type": "hold"}
