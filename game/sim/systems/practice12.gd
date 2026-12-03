extends RefCounted
## G12 PLAY-01: the "Tunnel Fleet" practice match setup, and the placement check that goes with it.
## Everything it puts on the map is placed on clear, buildable ground with room around it: no building overlaps
## another building, a resource pile or a unit; no unit stands inside a building, in trees or water, or on top of
## another unit. `placement_errors` checks the same rules for every building and unit on the map.

const Understrike = preload("res://sim/systems/understrike11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Movement = preload("res://sim/systems/movement.gd")

const POWER_PLANTS := 6        # the display buildings draw power; the bunker must stay powered
const BUILDING_GAP := 2        # clear tiles kept round every display building (tall art hides the tile behind it)
const UNIT_GAP := 1.2          # clear distance kept between two display units, on top of their radii
const AIRCRAFT_SPACE := 2.2   # display radius, in tiles, given to helicopters, VTOLs and jets
const SEARCH := 34             # how far from the bunker a place may be


## Sets the practice match up for `fid` round its bunker `entrance`. `show_buildings` / `show_units` are the
## definitions to put on display; `power_def` is the faction's power plant. Returns {buildings, units, skipped}.
static func setup(w: SimWorld, fid: int, entrance: Dictionary, show_buildings: Array, show_units: Array, power_def: String) -> Dictionary:
	w.factions[fid].stage = 10
	w.credit(fid, {"credits": 60000, "ore": 25000, "salvage": 8000}, "tunnel_fleet_practice")
	var floors: Array = entrance.understrike_floors
	var parked := {"dig_work": false, "site": false}
	for recipe in Content.building(String(entrance.def)).get("produces", []):
		var d := Content.unit(String(recipe))
		if not Understrike.is_borer(String(recipe)) or floors.size() < 3:
			continue
		if not parked.dig_work and int(d.get("understrike_support", {}).get("dig_work", 0)) > 0:
			parked.dig_work = not Understrike.park_practice_vehicle(w, entrance, floors[2], String(recipe)).is_empty()
		elif not parked.site and bool(d.get("understrike_bore_site", false)):
			parked.site = not Understrike.park_practice_vehicle(w, entrance, floors[2], String(recipe)).is_empty()
	var out := {"buildings": 0, "units": 0, "skipped": []}
	var taken := _taken(w)
	var list: Array = []
	for i in POWER_PLANTS:
		list.append(power_def)
	list.append_array(show_buildings)
	var anchor: Vector2i = entrance.cell + Vector2i(12, -4)
	var cells := _cells_by_distance(w, anchor)
	for id in list:
		var size := int(Content.building(String(id)).get("size", 2))
		var placed := false
		for c in cells:
			if _area_free(w, taken, c, size, BUILDING_GAP):
				if w.spawn_building(String(id), fid, c, true) >= 0:
					_reserve(taken, c, size, BUILDING_GAP)
					out.buildings += 1
					placed = true
				break
		if not placed:
			out.skipped.append(String(id))
	var spots: Array = []   # [pos, radius] of the units placed so far
	for u in w.entities.values():
		if String(u.get("kind", "")) == "unit":
			spots.append([u.pos, float(Content.unit(String(u.def)).get("radius", 0.4))])
	var park := _cells_by_distance(w, entrance.cell + Vector2i(4, 12))
	for id in show_units:
		var d := Content.unit(String(id))
		var r := float(d.get("radius", 0.4))
		if d.has("aircraft"):   # a parked aircraft is drawn far wider than its hit circle: leave room for wings and rotors
			r = maxf(r, AIRCRAFT_SPACE)
		var placed := false
		for c in park:
			var p := Vector2(c) + Vector2(0.5, 0.5)
			if taken.has(c) or not Terrain.buildable(w.terrain_at(c)) or not Movement.is_passable(w, c, String(d.get("move_class", "foot"))):
				continue
			if spots.any(func(s): return (s[0] as Vector2).distance_to(p) < float(s[1]) + r + UNIT_GAP):
				continue
			if w.spawn_unit(String(id), fid, p) >= 0:
				spots.append([p, r])
				out.units += 1
				placed = true
			break
		if not placed:
			out.skipped.append(String(id))
	return out


## Every placement fault on the map, as plain sentences. Empty when all is well.
static func placement_errors(w: SimWorld) -> Array:
	var errors: Array = []
	var owner_of := {}   # cell -> building id
	var buildings: Array = []
	var units: Array = []
	for e in w.entities.values():
		match String(e.get("kind", "")):
			"building": buildings.append(e)
			"unit": units.append(e)
	for b in buildings:
		var size := int(Content.building(String(b.def)).get("size", 1))
		for dy in size:
			for dx in size:
				var c: Vector2i = b.cell + Vector2i(dx, dy)
				if not w.in_bounds(c):
					errors.append("%s (%d) hangs off the map at %s" % [b.def, b.id, c])
				elif owner_of.has(c):
					errors.append("%s (%d) overlaps building %d at %s" % [b.def, b.id, owner_of[c], c])
				owner_of[c] = int(b.id)
	for i in units.size():
		var u: Dictionary = units[i]
		var d := Content.unit(String(u.def))
		var mc := String(d.get("move_class", "foot"))
		var c := Vector2i(floori(u.pos.x), floori(u.pos.y))
		var flying := Movement.is_air(mc)
		if not w.in_bounds(c):
			errors.append("%s (%d) is off the map at %s" % [u.def, u.id, u.pos])
			continue
		if owner_of.has(c) and not flying:
			errors.append("%s (%d) stands inside building %d" % [u.def, u.id, owner_of[c]])
		elif not flying and not Movement.is_passable(w, c, mc):
			errors.append("%s (%d) stands on ground it cannot cross at %s" % [u.def, u.id, c])
		var r := float(d.get("radius", 0.4))
		for j in range(i + 1, units.size()):
			var o: Dictionary = units[j]
			var ro := float(Content.unit(String(o.def)).get("radius", 0.4))
			if Movement.is_air(String(Content.unit(String(o.def)).get("move_class", "foot"))) != flying:
				continue
			if (u.pos as Vector2).distance_to(o.pos) < (r + ro) * 0.5:
				errors.append("%s (%d) and %s (%d) stand on top of each other" % [u.def, u.id, o.def, o.id])
	return errors


## Cells that may not be built or parked on: every building footprint with a one-tile border, and the tiles
## round every resource pile and every unit already on the map.
static func _taken(w: SimWorld) -> Dictionary:
	var taken := {}
	for e in w.entities.values():
		match String(e.get("kind", "")):
			"building":
				_reserve(taken, e.cell, int(Content.building(String(e.def)).get("size", 1)), 2)
			"resource", "unit", "wreck":
				var c := Vector2i(floori(e.pos.x), floori(e.pos.y))
				_reserve(taken, c, 1, 1)
	return taken


static func _reserve(taken: Dictionary, cell: Vector2i, size: int, gap: int) -> void:
	for dy in range(-gap, size + gap):
		for dx in range(-gap, size + gap):
			taken[cell + Vector2i(dx, dy)] = true


static func _area_free(w: SimWorld, taken: Dictionary, cell: Vector2i, size: int, gap: int) -> bool:
	for dy in range(-gap, size + gap):
		for dx in range(-gap, size + gap):
			var c := cell + Vector2i(dx, dy)
			if not w.in_bounds(c) or not Terrain.buildable(w.terrain_at(c)):
				return false
			if dx >= 0 and dy >= 0 and dx < size and dy < size and (taken.has(c) or Construction.building_at_cell(w, c)):
				return false
	return true


static func _cells_by_distance(w: SimWorld, anchor: Vector2i) -> Array:
	var cells: Array = []
	for dy in range(-SEARCH, SEARCH + 1):
		for dx in range(-SEARCH, SEARCH + 1):
			var c := anchor + Vector2i(dx, dy)
			if w.in_bounds(c):
				cells.append(c)
	cells.sort_custom(func(a: Vector2i, b: Vector2i):
		var da: int = (a - anchor).length_squared()
		var db: int = (b - anchor).length_squared()
		return da < db if da != db else (a.y < b.y if a.y != b.y else a.x < b.x))
	return cells
