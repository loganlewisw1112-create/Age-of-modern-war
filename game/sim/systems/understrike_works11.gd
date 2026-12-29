extends RefCounted
## G11.1 UNDERSTRIKE expansion works: corridors, wing templates and stairways dug into the rock behind a floor's two
## back walls, the geological faults crews find on the way, and the stair collapse a successful raid leaves behind.
## The floor itself keeps its fixed 20 x 14 layout (understrike_floor11.gd); works add cells with negative coordinates:
##   north zone  y = -1 .. -REACH behind the y = 0 wall (x up to NORTH_MAX_X: the surface-exit tunnel owns the rest)
##   west zone   x = -1 .. -REACH behind the x = 0 wall
## State, all deterministic and saved with the entrance:
##   floor.works     [{id, kind: corridor | wing | stair | foot, template, origin, size, cells (dig order), done,
##                     doors (cells that open through the hall wall), state: digging | fault | fitting | done,
##                     cell_ticks, fit_ticks, fault, shored, link (stair <-> foot on the floor below), linked}]
##   floor.faults    fault cells crews have found (known to later plans)
##   floor.blockage  {since, clearing}: the main stair flight from this floor down to the next has collapsed
## Cells open one at a time in dig order, so a passage is usable as far as it has been dug.

const U = preload("res://sim/systems/understrike11.gd")
const Content13 = preload("res://sim/systems/content13.gd")   # G13 wing templates (template_def)

const W := 20
const D := 14
const REACH := 6
const NORTH_MAX_X := 13
const MAX_CORRIDOR := 40
const GALLERY_COST := {"credits": 30, "ore": 8}   # G12: per tile of a vehicle-width gallery (a Leviathan-class borer digs it)
const CELL_COST := {"credits": 10, "ore": 2}
const SHORING_COST := {"credits": 60, "ore": 40}
const STAIR_COST := {"credits": 150, "ore": 40}
const STAIR_SIZE := Vector2i(3, 3)          # a 2 x 3 stairwell with a landing strip on its east side
const STAIR_FIT_TICKS := 60
const DIG_TICKS := {"soft rock": 12, "hard rock": 20, "fault": 48}
const REOPEN_COST := {"credits": 60, "ore": 10}
const REOPEN_TICKS := 400
const BYPASS_COST := {"credits": 140, "ore": 50}
const BYPASS_SITES := [Vector2i(-4, 8), Vector2i(-4, 4), Vector2i(-5, 10), Vector2i(4, -4), Vector2i(8, -4)]

## Wing templates. size: footprint (x, y). props: [sprite, dx, dy, fw, fh] in footprint tiles; fw > 0 blocks movement.
## vehicles: the wing has a two-tile vehicle door, so it must stand against the hall wall.
const TEMPLATES := {
	"workshop": {"name": "Workshop Wing", "size": Vector2i(5, 4), "cost": {"credits": 200, "ore": 45}, "fit_ticks": 120,
		"vehicles": true, "icon": "us_workshop", "bay": Vector2(2.5, 2.0),
		"function": "Service bay: repairs a vehicle parked inside and gives this floor a third vehicle space",
		"props": [["ws_bench", 0.0, 0.0, 2, 1], ["ws_bench", 3.0, 0.0, 2, 1], ["ws_rack", 0.0, 1.0, 1, 2],
			["ws_welder", 4.2, 1.2, 0, 0], ["ws_engine", 4.2, 3.1, 0, 0]]},
	"barracks": {"name": "Barracks Wing", "size": Vector2i(4, 4), "cost": {"credits": 150, "ore": 25}, "fit_ticks": 100,
		"vehicles": false, "icon": "us_barracks", "bay": Vector2(2.6, 2.6),
		"function": "Rest area: infantry standing inside recover health",
		"props": [["bk_bunk", 0.0, 0.0, 1, 2], ["bk_bunk", 1.0, 0.0, 1, 2], ["bk_lockers", 2.0, 0.0, 2, 1],
			["bk_table", 0.0, 2.0, 2, 1]]},
	"security": {"name": "Security Junction", "size": Vector2i(3, 3), "cost": {"credits": 130, "ore": 30}, "fit_ticks": 80,
		"vehicles": false, "icon": "us_security", "bay": Vector2(2.4, 2.0),
		"function": "Guard post: weakens raids on this floor and seals its blast doors when one arrives",
		"props": [["sc_console", 0.0, 0.0, 3, 1], ["sc_sandbags", 0.0, 1.0, 2, 1]]},
	"utility": {"name": "Utility Wing", "size": Vector2i(4, 3), "cost": {"credits": 120, "ore": 20}, "fit_ticks": 80,
		"vehicles": false, "icon": "us_power", "bay": Vector2(2.2, 2.0),
		"function": "Ventilation and stores: faster digging on this floor and salvage from every tile dug",
		"props": [["pw_batt", 0.0, 0.0, 2, 1], ["air_filter", 2.0, 0.0, 2, 1], ["st_barrels", 0.3, 1.5, 0, 0],
			["gen_crates", 3.2, 2.1, 0, 0]]},
}


## G13 (A1): a wing template by id, G12's own table first, then G13's (Content13). Every template read goes through it.
static func template_def(id: String) -> Dictionary:
	return TEMPLATES.get(id, SimWorld.Life13.C3.WINGS.get(id, Content13.template(id)))


# ---------------------------------------------------------------- geometry
static func is_hall(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < W and c.y < D


## Rock the crews may dig: the two zones behind the back walls (kept inside the fixed view frame).
static func diggable(c: Vector2i) -> bool:
	if c.y < 0 and c.x >= 0:
		return c.y >= -REACH and c.x <= NORTH_MAX_X and c.x + c.y >= -3
	if c.x < 0 and c.y >= 0:
		return c.x >= -REACH and c.y < D and c.x + c.y >= -3
	return false


## A rock cell that touches the hall through a back wall.
static func hall_adjacent(c: Vector2i) -> bool:
	return (c.y == -1 and c.x >= 0 and c.x < W) or (c.x == -1 and c.y >= 0 and c.y < D)


static func rect_of(work: Dictionary) -> Rect2i:
	return Rect2i(work.get("origin", Vector2i.ZERO), work.get("size", Vector2i.ZERO))


static func well_of(work: Dictionary) -> Rect2i:
	return Rect2i(work.origin, Vector2i(2, 3)) if String(work.kind) in ["stair", "foot"] else Rect2i()


## Where squads step on and off a dug stairway (the middle of its landing strip; the same spot on both floors).
static func landing_of(work: Dictionary) -> Vector2:
	var o: Vector2i = work.origin
	return Vector2(o.x + 2.5, o.y + 1.5)


static func floor_index(entrance: Dictionary, floor_id: int) -> int:
	var floors: Array = entrance.get("understrike_floors", [])
	for i in floors.size():
		if int(floors[i].id) == floor_id:
			return i
	return -1


## Rock cells of this floor's works: 2 = dug, 1 = planned.
static func cells_state(floor: Dictionary) -> Dictionary:
	var out := {}
	for work in floor.get("works", []):
		var cells: Array = work.cells
		for i in cells.size():
			out[cells[i]] = 2 if i < int(work.done) else 1
	return out


## Deterministic geology of one rock cell. Faults are rare and unknown until crews reach them.
static func cell_rock(w: SimWorld, entrance: Dictionary, floor: Dictionary, c: Vector2i) -> String:
	var o: Vector2i = entrance.cell
	var h := ((w.seed_value & 0xffff) * 73856093) ^ ((c.x + 64) * 19349663) ^ ((c.y + 64) * 83492791) \
		^ ((-int(floor.origin.y)) * 2654435) ^ (o.x * 40503) ^ (o.y * 65599)
	h = (h ^ (h >> 15)) & 0x7fffffff
	var r := h % 61
	if r == 0:
		return "fault"
	return "hard rock" if r < 20 else "soft rock"


static func find_work(floor: Dictionary, id: int) -> Dictionary:
	for work in floor.get("works", []):
		if int(work.id) == id:
			return work
	return {}


static func faulted(floor: Dictionary) -> Dictionary:
	for work in floor.get("works", []):
		if String(work.state) == "fault":
			return work
	return {}


## The newest work on this floor that crews have not finished (what "Cancel Plan" withdraws).
static func unfinished(floor: Dictionary) -> Dictionary:
	var works: Array = floor.get("works", [])
	for i in range(works.size() - 1, -1, -1):
		if String(works[i].state) != "done":
			return works[i]
	return {}


static func _sum(a: Dictionary, b: Dictionary, times: int = 1) -> Dictionary:
	var out := a.duplicate()
	for k in b:
		out[k] = int(out.get(k, 0)) + int(b[k]) * times
	return out


# ---------------------------------------------------------------- planning
## How a footprint is reached: a door in the hall wall when it stands against it, a neighbouring passage, or a straight
## access corridor to the wall. `entries` are the footprint cells that may connect (a stairway: its landing strip).
## Returns {error, corridor (dig order, from the access side), doors, entry}.
## `door`: tiles of a vehicle door (G12 wings 2; a G13 link portal 3, the middle three cells against the wall).
static func _access(state: Dictionary, rect: Rect2i, entries: Array, wide: bool, door := 2) -> Dictionary:
	var at_wall := entries.filter(func(c): return hall_adjacent(c))
	if wide and door == 3:
		if at_wall.size() < 3:
			return {"error": "This wing needs a 3-tile vehicle door: place it against the hall wall."}
		var mid := int(at_wall.size() / 2.0)
		return {"error": "", "corridor": [], "doors": [at_wall[mid - 1], at_wall[mid], at_wall[mid + 1]], "entry": at_wall[mid]}
	if wide and at_wall.size() < 2:
		return {"error": "This wing needs a vehicle door: place it against the hall wall."}
	if not at_wall.is_empty():
		var m := int(at_wall.size() / 2.0)
		var doors: Array = [at_wall[m]]
		if wide:
			doors.append(at_wall[m - 1])
		return {"error": "", "corridor": [], "doors": doors, "entry": at_wall[m]}
	for c in entries:
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if not rect.has_point(n) and state.has(n):
				return {"error": "", "corridor": [], "doors": [], "entry": c}
	# a straight access corridor from the edge nearest the hall
	var north := rect.position.y < 0 and rect.position.x >= 0
	var dir := Vector2i(0, 1) if north else Vector2i(1, 0)
	var edge: Array = []
	var best := -999
	for c in entries:
		var k: int = c.y if north else c.x
		if k > best:
			best = k
			edge = [c]
		elif k == best:
			edge.append(c)
	var entry: Vector2i = edge[int(edge.size() / 2.0)]
	var corridor: Array = []
	var c2 := entry + dir
	while true:
		if is_hall(c2):
			return {"error": "", "corridor": _reversed(corridor), "doors": [corridor.back()], "entry": entry}
		if state.has(c2):
			return {"error": "", "corridor": _reversed(corridor), "doors": [], "entry": entry}
		if not diggable(c2):
			return {"error": "There is no room for an access corridor from here."}
		corridor.append(c2)
		c2 += dir
	return {"error": "There is no room for an access corridor from here."}


static func _reversed(a: Array) -> Array:
	var out := a.duplicate()
	out.reverse()
	return out


## Footprint cells in the order crews dig them: outward from the entry (4-neighbour, fixed order).
static func _fill_order(rect: Rect2i, entry: Vector2i) -> Array:
	var out: Array = [entry]
	var seen := {entry: true}
	var head := 0
	while head < out.size():
		var c: Vector2i = out[head]
		head += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if rect.has_point(n) and not seen.has(n):
				seen[n] = true
				out.append(n)
	return out


static func _footprint_error(state: Dictionary, rect: Rect2i) -> String:
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var c := Vector2i(x, y)
			if not diggable(c):
				return "Place this in the rock behind one of the two back walls."
			if state.has(c):
				return "Another passage or wing is already here."
	return ""


static func _site(floor: Dictionary, rect: Rect2i, entries: Array, wide: bool, door := 2) -> Dictionary:
	var state := cells_state(floor)
	var err := _footprint_error(state, rect)
	if err != "":
		return {"error": err}
	var acc := _access(state, rect, entries, wide, door)
	if String(acc.error) != "":
		return acc
	var cells: Array = (acc.corridor as Array).duplicate()
	cells.append_array(_fill_order(rect, acc.entry))
	return {"error": "", "cells": cells, "doors": acc.doors, "extra": (acc.corridor as Array).size()}


static func _stair_entries(origin: Vector2i) -> Array:
	return [Vector2i(origin.x + 2, origin.y), Vector2i(origin.x + 2, origin.y + 1), Vector2i(origin.x + 2, origin.y + 2)]


## The plan a command describes, without changing anything: {error, kind, template, origin, size, cells, doors,
## lower (the matching works on the floor below a stairway: {cells, doors}), cost, seconds}.
## cmd: {kind: corridor | wing | stair, template, x, y, cells, from_hall, to_hall}
static func plan(w: SimWorld, entrance: Dictionary, floor: Dictionary, cmd: Dictionary) -> Dictionary:
	var kind := String(cmd.get("kind", ""))
	var known: Array = floor.get("faults", [])
	var tile_cost: Dictionary = CELL_COST
	var out := {"error": "", "kind": kind, "template": "", "origin": Vector2i.ZERO, "size": Vector2i.ZERO, "cells": [],
		"doors": [], "lower": {}, "cost": {}, "seconds": 0, "bypass": bool(cmd.get("bypass", false))}
	match kind:
		"corridor", "gallery":
			if kind == "gallery":
				if U._borer_support(floor, "vehicle_gallery") <= 0:
					return out.merged({"error": SimWorld.Network13.BorerParts13.support_error(floor, "vehicle_gallery", "A vehicle gallery needs a Leviathan-class borer on this floor.")}, true)
				tile_cost = GALLERY_COST
			var state := cells_state(floor)
			var cells: Array = []
			for raw in cmd.get("cells", []):
				cells.append(Vector2i(raw))
			if cells.is_empty():
				return out.merged({"error": "Drag across the rock to draw a corridor."}, true)
			if cells.size() > MAX_CORRIDOR:
				return out.merged({"error": "A corridor can be %d tiles long at most." % MAX_CORRIDOR}, true)
			var seen := {}
			for i in cells.size():
				var c: Vector2i = cells[i]
				if not diggable(c):
					return out.merged({"error": "Corridors run through the rock behind the two back walls."}, true)
				if state.has(c) or seen.has(c):
					return out.merged({"error": "Another passage or wing is already here."}, true)
				if i > 0 and absi(c.x - cells[i - 1].x) + absi(c.y - cells[i - 1].y) != 1:
					return out.merged({"error": "Draw the corridor as one connected line."}, true)
				seen[c] = true
			var first: Vector2i = cells[0]
			var last: Vector2i = cells.back()
			var joined := false
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				joined = joined or state.has(first + d)
			var doors: Array = []
			if hall_adjacent(first) and (bool(cmd.get("from_hall", false)) or not joined):
				doors.append(first)
			elif not joined:
				return out.merged({"error": "Start the corridor at the hall wall or at a passage."}, true)
			if hall_adjacent(last) and bool(cmd.get("to_hall", false)) and not doors.has(last):
				doors.append(last)
			out.cells = cells
			out.doors = doors
			out.cost = _sum({}, tile_cost, cells.size())
		"wing":
			var template := String(cmd.get("template", ""))
			var def := template_def(template)
			if def.is_empty() or (Content13.is_g13_template(template) and not w.sys_state.has("network13")):
				return out.merged({"error": "Choose a wing."}, true)
			var rect := Rect2i(Vector2i(int(cmd.get("x", 0)), int(cmd.get("y", 0))), def.size)
			var entries: Array = []
			for y in range(rect.position.y, rect.end.y):
				for x in range(rect.position.x, rect.end.x):
					entries.append(Vector2i(x, y))
			out.template = template
			out.origin = rect.position
			out.size = rect.size
			if template == "portal":   # G13 link portal (LOG-01a): one a floor, against the north wall, 3-tile door
				var portal_error := _portal_error(floor, rect)
				if portal_error != "":
					return out.merged({"error": portal_error}, true)
			var site := _site(floor, rect, entries, bool(def.vehicles), int(def.get("door", 2)))
			if String(site.error) != "":
				return out.merged({"error": site.error}, true)
			out.cells = site.cells
			out.doors = site.doors
			out.cost = _sum(def.cost, CELL_COST, int(site.extra))
		"stair":
			var floors: Array = entrance.understrike_floors
			var index := floors.find(floor)
			var origin := Vector2i(int(cmd.get("x", 0)), int(cmd.get("y", 0)))
			var rect := Rect2i(origin, STAIR_SIZE)
			out.origin = origin
			out.size = STAIR_SIZE
			if index < 0 or index >= floors.size() - 1:
				return out.merged({"error": "Excavate the floor below first: the stairway leads down to it."}, true)
			var site := _site(floor, rect, _stair_entries(origin), false)
			if String(site.error) != "":
				return out.merged({"error": site.error}, true)
			var below := _site(floors[index + 1], rect, _stair_entries(origin), false)
			if String(below.error) != "":
				return out.merged({"error": "B%d has no room for the foot of this stairway." % (index + 2)}, true)
			out.cells = site.cells
			out.doors = site.doors
			out.lower = {"cells": below.cells, "doors": below.doors}
			known = known + (floors[index + 1].get("faults", []) as Array)
			out.cost = _sum(BYPASS_COST if bool(cmd.get("bypass", false)) else STAIR_COST, CELL_COST, int(site.extra) + int(below.extra))
		_:
			return out.merged({"error": "Choose what to dig."}, true)
	# G12: a scout borer on the floor (support reveal_geology) shows the faults on the way before the plan is approved
	out["faults"] = []
	if U._borer_support(floor, "reveal_geology") > 0:
		known = known.duplicate()
		for c in out.cells:
			if cell_rock(w, entrance, floor, c) == "fault":
				out.faults.append(c)
				if not known.has(c):
					known.append(c)
	out["known"] = known
	# faults already found on the way are shored as part of the plan
	var shoring := 0
	for c in (out.cells as Array) + (out.lower.get("cells", []) as Array):
		if known.has(c):
			shoring += 1
	if U._borer_support(floor, "pre_shored") > 0:
		shoring = 0   # G12: a lining borer shores as it goes; it charges ore per tile instead
	out.cost = _sum(out.cost, shoring_cost(floor, U.plain_side(w, entrance)), shoring)
	var lining := lining_ore(floor)
	if lining > 0:
		out.cost = _sum(out.cost, {"ore": lining}, (out.cells as Array).size())
	var ticks := (out.cells as Array).size() * 16
	if kind == "gallery":
		ticks = ticks * gallery_percent(w, entrance, floor) / 100   # G13 slice 7: Second Shift
	if kind == "wing":
		ticks += int(template_def(out.template).fit_ticks)
	elif kind == "stair":
		ticks = maxi(ticks, (out.lower.cells as Array).size() * 16) + STAIR_FIT_TICKS
	out.seconds = ceili(ticks * SimWorld.DT)
	return out


## G13 link portal placement (LOG-01a): against the north wall (origin y = -REACH), left of the surface exit, one a floor.
static func _portal_error(floor: Dictionary, rect: Rect2i) -> String:
	for work in floor.get("works", []):
		if String(work.get("template", "")) == "portal":
			return "This floor already has a portal."
	if rect.position.y != -REACH or not diggable(rect.position) or rect.end.x - 1 > NORTH_MAX_X:   # x 3..9
		return "Place the portal against the north wall, left of the surface exit."
	return ""


## G13 (C5 refusals 2-3, FCT): only a live Modern Human side builds G13 works.
static func _g13_side_error(w: SimWorld, fid: int) -> String:
	if not w.factions.has(fid) or not bool(w.factions[fid].alive):
		return "Your side has been defeated."
	if String(w.factions[fid].faction_def) != "human_a":
		return "Only Modern Human bunkers can do this."
	return ""


# ---------------------------------------------------------------- commands
static func validate_command(w: SimWorld, cmd: Dictionary) -> String:
	var fid := int(cmd.issuer)
	if w.sys_state.has("network13") and Content13.is_g13_template(String(cmd.get("template", ""))):
		var side_error := _g13_side_error(w, fid)   # G13 (C5 refusals 2-3): G12 templates keep their checks unchanged
		if side_error != "":
			return side_error
	if SimWorld.Life13.C3.WINGS.has(String(cmd.get("template", ""))) and not SimWorld.Life13.may_build(w, fid):
		return "Choose a wing."   # G13 civil13: the clinic is Human A's, in civilian matches
	if String(cmd.get("kind", "")) == "wing" and SimWorld.Finds13.not_a_plan(w, String(cmd.get("template", ""))):
		return "Choose a wing."   # G13 slice 6: a find's chamber is opened by find13_open only
	var entrance: Dictionary = w.entities.get(int(cmd.get("building_id", -1)), {})
	if entrance.get("def") != U.ENTRANCE or int(entrance.get("owner", -1)) != fid:
		return "Select a bunker entrance you control."
	var floor := U._floor(entrance, int(cmd.get("floor_id", -1)))
	if floor.is_empty():
		return "Select an excavated floor."
	if cmd.type == "understrike_work_decision":
		var work := find_work(floor, int(cmd.get("work_id", -1)))
		if work.is_empty() or String(work.state) == "done":
			return "There is no unfinished work to decide on."
		if String(cmd.get("choice", "")) == "approve":
			if String(work.state) != "fault":
				return "Crews are not waiting on a fault here."
			return w.can_afford(fid, shoring_cost(floor, U.plain_side(w, entrance)))
		return ""
	if bool(w.cfg.get("live_mode", false)):
		return "Excavation is unavailable in Live mode."
	if cmd.type == "understrike_blockage" and floor.has("blockage") and floor.has("occupied_by") and w.sys_state.has("network13"):
		return _from_below_error(w, entrance, floor, cmd)
	if not U.sector_operational(floor) or floor.has("raid"):
		return "Secure this sector before digging."
	if not U.bunker_has_power(w, entrance):
		return "Restore bunker power before digging."
	if cmd.type == "understrike_blockage":
		var b: Dictionary = floor.get("blockage", {})
		if b.is_empty():
			return "The main stairs are open."
		if String(cmd.get("choice", "")) == "reopen":
			if b.has("clearing"):
				return "Crews are already clearing the stairs."
			return w.can_afford(fid, REOPEN_COST)
		if b.has("bypass"):
			return "A bypass has already been dug here." if _stair_linked(floor, int(b.bypass)) else "Crews are already digging the bypass."
		var site := _bypass_plan(w, entrance, floor)
		if site.is_empty():
			return "There is no room for a bypass. Reopen the stairs instead."
		return w.can_afford(fid, site.cost)
	var p := plan(w, entrance, floor, cmd)
	if String(p.error) == "" and w.sys_state.has("network13"):
		p.error = SimWorld.Network13.Rail13.plan_error(w, entrance, floor, p)   # G13 slice 4: stations and freight shafts
		if String(p.error) == "":
			p.error = SimWorld.Network13.AirTube13.plan_error(w, entrance, floor, p)   # G13 slice 5: the launch tube
	if String(p.error) != "":
		return p.error
	if _g13_local(w, p):
		return SimWorld.Network13.Stock13.can_spend_at(w, entrance, p.cost)   # G13 (A39): the portal is paid where it is dug
	return w.can_afford(fid, p.cost)


## G13 slice 6 (review F-2): raiders hold this floor and its stairs have collapsed. Infantry on the floor below clears them from there, by hand (no power
## needed), at the price and in the time of a reopening. "" when it can, else why not.
static func below_error(entrance: Dictionary, floor: Dictionary) -> String:
	var floors: Array = entrance.understrike_floors
	var i: int = SimWorld.UnderstrikeFloor11.floor_index(entrance, int(floor.id))
	if i + 1 >= floors.size():
		return "No stairs lead down from here."
	var below: Dictionary = floors[i + 1]
	if below.has("raid") or below.has("occupied_by"):
		return "Raiders are on B%d too: secure that floor first." % (i + 2)
	if U.infantry_on_floor(entrance, int(below.id)).is_empty():
		return "Raiders hold B%d: station infantry on B%d to clear the stairs from below." % [i + 1, i + 2]
	return ""


static func _from_below_error(w: SimWorld, entrance: Dictionary, floor: Dictionary, cmd: Dictionary) -> String:
	if String(cmd.get("choice", "")) != "reopen":
		return "Raiders hold this end of the stairs: reopen the stairs from the floor below instead."
	var why := below_error(entrance, floor)
	if why != "":
		return why
	return "Infantry is already clearing the stairs." if floor.blockage.has("clearing") else w.can_afford(int(cmd.issuer), REOPEN_COST)


## G12: what shoring one fault costs on this floor (a Titan-class borer's rock bolting makes it cheaper).
static func shoring_cost(floor: Dictionary, plain := false) -> Dictionary:
	var cut := clampi(U._borer_support(floor, "shoring_discount", plain), 0, 90)
	if cut == 0:
		return SHORING_COST
	var out := {}
	for k in SHORING_COST:
		out[k] = int(int(SHORING_COST[k]) * (100 - cut) / 100.0)
	return out


## G13 slice 7: percent of the plain time a vehicle gallery's tile takes on this floor: the best of its whole gallery borers (Second Shift), else 100.
static func gallery_percent(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> int:
	var best := 100
	if not w.sys_state.has("design13") or floor.has("occupied_by") or U.plain_side(w, entrance):
		return best
	for unit in floor.get("vehicles", []):
		best = mini(best, SimWorld.Design13.tile_percent(unit, "gallery_tile"))
	return best


## G12: extra ore per dug tile while a lining borer (definition field understrike_lining_ore) is parked on the floor.
static func lining_ore(floor: Dictionary) -> int:
	if floor.has("occupied_by"):
		return 0
	var best := 0
	for unit in floor.get("vehicles", []):
		best = maxi(best, int(Content.unit(String(unit.def)).get("understrike_lining_ore", 0)))
	return best


static func _stair_linked(floor: Dictionary, id: int) -> bool:
	return bool(find_work(floor, id).get("linked", false))


static func _bypass_plan(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> Dictionary:
	for site in BYPASS_SITES:
		var p := plan(w, entrance, floor, {"kind": "stair", "x": site.x, "y": site.y, "bypass": true})
		if String(p.error) == "":
			return p
	return {}


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	var entrance: Dictionary = w.entities[int(cmd.building_id)]
	var floor := U._floor(entrance, int(cmd.floor_id))
	var fid := int(cmd.issuer)
	if cmd.type == "understrike_work_decision":
		var work := find_work(floor, int(cmd.work_id))
		if String(cmd.get("choice", "")) == "approve":
			if w.spend(fid, shoring_cost(floor, U.plain_side(w, entrance)), "understrike_shoring"):
				if not work.has("shored"):
					work.shored = []
				work.shored.append(work.fault)
				work.erase("fault")
				work.state = "digging"
				w.emit("UnderstrikeWorkResumed", {"building_id": entrance.id, "floor_id": floor.id, "work_id": work.id})
		else:
			_cancel(w, entrance, floor, work, fid)
		return
	if cmd.type == "understrike_blockage":
		var b: Dictionary = floor.blockage
		if String(cmd.get("choice", "")) == "reopen":
			if w.spend(fid, REOPEN_COST, "understrike_reopen"):
				b.clearing = REOPEN_TICKS
				w.emit("UnderstrikeBlockageChoice", {"building_id": entrance.id, "floor_id": floor.id, "choice": "reopen"})
		else:
			var p := _bypass_plan(w, entrance, floor)
			if not p.is_empty() and w.spend(fid, p.cost, "understrike_bypass"):
				b.bypass = _start(w, entrance, floor, p)
				w.emit("UnderstrikeBlockageChoice", {"building_id": entrance.id, "floor_id": floor.id, "choice": "bypass"})
		return
	var p2 := plan(w, entrance, floor, cmd)
	if String(p2.error) != "":
		return
	var paid := SimWorld.Network13.Stock13.spend_at(w, entrance, p2.cost, "understrike_works") if _g13_local(w, p2) \
		else w.spend(fid, p2.cost, "understrike_works")
	if paid:
		_start(w, entrance, floor, p2)


## G13 (A39): the price of a link portal (and of a slice 6 wing) comes from this bunker's located stock first (Stock13.spend_at). G12 works and G13 off
## keep the plain ledger spend.
static func _g13_local(w: SimWorld, p: Dictionary) -> bool:
	return w.sys_state.has("network13") and Content13.is_g13_template(String(p.get("template", "")))


## Open a planned work (and, for a stairway, its foot on the floor below). Returns the work id.
static func _start(w: SimWorld, entrance: Dictionary, floor: Dictionary, p: Dictionary) -> int:
	if not floor.has("works"):
		floor.works = []
	var known: Array = p.get("known", floor.get("faults", []))
	var urgent := bool(p.get("bypass", false))   # an emergency bypass is shored as it goes: its price covers it
	var work := {"id": w._new_id(), "kind": String(p.kind), "template": String(p.template), "origin": p.origin,
		"size": p.size, "cells": p.cells, "doors": p.doors, "done": 0, "state": "digging",
		"shored": (p.cells as Array).filter(func(c): return urgent or known.has(c))}
	floor.works.append(work)
	if String(p.kind) == "stair":
		var floors: Array = entrance.understrike_floors
		var below: Dictionary = floors[floors.find(floor) + 1]
		if not below.has("works"):
			below.works = []
		var known_below: Array = below.get("faults", [])
		var foot := {"id": w._new_id(), "kind": "foot", "template": "", "origin": p.origin, "size": p.size,
			"cells": p.lower.cells, "doors": p.lower.doors, "done": 0, "state": "digging", "link": int(work.id),
			"shored": (p.lower.cells as Array).filter(func(c): return urgent or known_below.has(c))}
		work.link = int(foot.id)
		below.works.append(foot)
	U._track(w, entrance)
	w.emit("UnderstrikeWorkStarted", {"building_id": entrance.id, "floor_id": floor.id, "work_id": work.id, "kind": work.kind})
	return int(work.id)


## Withdraw an unfinished work: what has been dug stays as a plain passage, the undug tiles are refunded.
static func _cancel(w: SimWorld, entrance: Dictionary, floor: Dictionary, work: Dictionary, fid: int, refund := true) -> void:
	var pairs: Array = [[floor, work]]
	if work.has("link"):
		for other in entrance.understrike_floors:
			var partner := find_work(other, int(work.link))
			if not partner.is_empty() and other != floor:
				pairs.append([other, partner])
	if w.sys_state.has("finds13"):
		SimWorld.Finds13.on_work_cancelled(w, work)   # G13 slice 6: a half-dug chamber of a find
	for pair in pairs:
		var f: Dictionary = pair[0]
		var item: Dictionary = pair[1]
		var undug := (item.cells as Array).size() - int(item.done)
		if undug > 0 and refund:
			w.credit(fid, _sum({}, CELL_COST, undug), "understrike_works_refund")
		item.cells = (item.cells as Array).slice(0, int(item.done))
		item.doors = (item.doors as Array).filter(func(c): return (item.cells as Array).has(c))
		for k in ["cell_ticks", "fit_ticks", "fault", "link", "linked"]:
			item.erase(k)
		item.kind = "corridor"
		item.template = ""
		item.state = "done"
		if (item.cells as Array).is_empty():
			(f.works as Array).erase(item)
		for level in entrance.understrike_floors:   # a bypass that was withdrawn can be chosen again
			if int(level.get("blockage", {}).get("bypass", -1)) == int(item.id):
				level.blockage.erase("bypass")
	w.emit("UnderstrikeWorkCancelled", {"building_id": entrance.id, "floor_id": floor.id})


## G13 (B-037): a side that is not Modern Human cannot finish a G13 asset another side began, nor cancel it for a refund.
## The unfinished work is withdrawn as a plain passage (what was dug stays), nothing is registered and nothing is paid back.
static func _forfeit_g13_works(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> void:
	if not w.sys_state.has("network13") or SimWorld.Network13.plays(w, int(entrance.owner)):
		return
	for work in (floor.get("works", []) as Array).duplicate():
		if Content13.is_g13_template(String(work.template)) and String(work.state) != "done":
			_cancel(w, entrance, floor, work, int(entrance.owner), false)


# ---------------------------------------------------------------- tick
static func tick_floor(w: SimWorld, entrance: Dictionary, floor: Dictionary, powered: bool) -> void:
	_forfeit_g13_works(w, entrance, floor)
	var b: Dictionary = floor.get("blockage", {})
	if b.has("clearing") and floor.has("occupied_by") and w.sys_state.has("network13") and below_error(entrance, floor) == "":
		_clear_stairs(w, entrance, floor)   # slice 6 (review F-2): from below
	if not powered or not U.sector_operational(floor) or floor.has("raid"):
		return
	if b.has("clearing"):
		_clear_stairs(w, entrance, floor)
	var works: Array = floor.get("works", [])
	if works.is_empty():
		return
	var rate := U._work_rate(w, entrance)
	if w.tick % 2 == 1 and U.wing_online(floor, "utility"):
		rate += 1
	rate += U._borer_support(floor, "dig_work")   # G12: a works borer on the floor digs its plans faster
	var instant := SimWorld.Construction.instant(w)   # G12 editor "Instant build": every tile dug and fitted in this pass
	if instant:
		rate = 1 << 20
	var state := {}
	for work in works:
		match String(work.state):
			"digging":
				if state.is_empty():
					state = cells_state(floor)
				_dig(w, entrance, floor, work, state, rate)
				var dug := -1
				while instant and String(work.state) == "digging" and int(work.done) > dug:
					dug = int(work.done)
					_dig(w, entrance, floor, work, state, rate)
				if instant and String(work.state) == "fitting":
					work.erase("fit_ticks")
					work.state = "done"
					_finished(w, entrance, floor, work)
			"fitting":
				work.fit_ticks = maxi(0, int(work.fit_ticks) - rate)
				if int(work.fit_ticks) == 0:
					work.erase("fit_ticks")
					work.state = "done"
					_finished(w, entrance, floor, work)


static func _clear_stairs(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> void:
	var b: Dictionary = floor.blockage
	b.clearing = maxi(0, int(b.clearing) - 1)
	if int(b.clearing) == 0:
		floor.erase("blockage")
		w.emit("UnderstrikeStairsReopened", {"building_id": entrance.id, "floor_id": floor.id})


static func _dig(w: SimWorld, entrance: Dictionary, floor: Dictionary, work: Dictionary, state: Dictionary, rate: int) -> void:
	var cells: Array = work.cells
	var i := int(work.done)
	if i < cells.size():
		var c: Vector2i = cells[i]
		if not work.has("cell_ticks"):
			# crews reach a tile from a finished one next to it, or through its door in the hall wall
			var reachable: bool = (work.doors as Array).has(c)
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				reachable = reachable or int(state.get(c + d, 0)) == 2
			if not reachable:
				return
			var rock := cell_rock(w, entrance, floor, c)
			if rock == "fault" and not (work.get("shored", []) as Array).has(c) and U._borer_support(floor, "pre_shored") <= 0:
				work.state = "fault"
				work.fault = c
				if not floor.has("faults"):
					floor.faults = []
				if not (floor.faults as Array).has(c):
					floor.faults.append(c)
				w.emit("UnderstrikeFault", {"building_id": entrance.id, "floor_id": floor.id, "work_id": work.id, "cell": c})
				return
			if w.sys_state.has("finds13") and SimWorld.Finds13.hit(w, entrance, floor, work, c):
				return   # G13 slice 6: something lies here, the crew waits for a decision
			work.cell_ticks = int(DIG_TICKS[rock])
			if String(work.kind) == "gallery":
				work.cell_ticks = SimWorld.Design13.share(int(work.cell_ticks), gallery_percent(w, entrance, floor), i)   # G13 slice 7
		work.cell_ticks = maxi(0, int(work.cell_ticks) - rate)
		if int(work.cell_ticks) > 0:
			return
		work.erase("cell_ticks")
		work.done = i + 1
		state[c] = 2
		if U.wing_online(floor, "utility"):
			w.credit(int(entrance.owner), {"salvage": 2}, "understrike_works_recovery")
		if int(work.done) < cells.size():
			return
	if String(work.kind) in ["corridor", "gallery"]:
		work.state = "done"
		_finished(w, entrance, floor, work)
	else:
		work.state = "fitting"
		work.fit_ticks = int(template_def(work.template).fit_ticks) if String(work.kind) == "wing" else STAIR_FIT_TICKS


static func _finished(w: SimWorld, entrance: Dictionary, floor: Dictionary, work: Dictionary) -> void:
	var linked := false
	if work.has("link"):
		for other in entrance.understrike_floors:
			var partner := find_work(other, int(work.link))
			if not partner.is_empty() and other != floor and String(partner.state) == "done":
				work.linked = true
				partner.linked = true
				linked = true
		if not linked:
			return   # the other half of the stairway is still being dug: one report when both are open
	w.emit("UnderstrikeWorkDone", {"building_id": entrance.id, "floor_id": floor.id, "work_id": work.id,
		"kind": work.kind, "template": work.template})
	if w.sys_state.has("network13") and String(work.template) == "portal":
		SimWorld.Network13.Links13.on_portal_built(w, entrance, floor, work)   # G13 (C9): the link portal is ready
	elif w.sys_state.has("network13") and String(work.template) == "station":
		SimWorld.Network13.Rail13.on_station_built(w, entrance, floor, work)   # G13 slice 4
	if w.sys_state.has("finds13"):
		SimWorld.Finds13.on_work_done(w, entrance, work)   # G13 slice 6: a find's chamber stands


# ---------------------------------------------------------------- G13 fill-in (slice 2, D7; FULL_FLOORS section 3 Proposed)
## What a finished work cost: a wing its template price, a corridor or gallery its tiles.
static func work_price(work: Dictionary) -> Dictionary:
	match String(work.kind):
		"wing":
			return (template_def(String(work.template)).get("cost", {}) as Dictionary).duplicate()
		"gallery":
			return _sum({}, GALLERY_COST, (work.cells as Array).size())
	return _sum({}, CELL_COST, (work.cells as Array).size())


## Fills a dug wing, gallery or corridor back in for half its price: the work is removed, a portal's record goes with it
## (FullFloor13 refuses a portal with a link first). The ledger is credited and the goods go into this bunker's Storage
## (overflow stays in the surface pool). Returns the refund.
static func fill_in(w: SimWorld, entrance: Dictionary, floor: Dictionary, work: Dictionary) -> Dictionary:
	var price := work_price(work)
	var refund := {}
	for k in price:
		if int(price[k]) / 2 > 0:
			refund[k] = int(price[k]) / 2
	(floor.works as Array).erase(work)
	if String(work.get("template", "")) == "portal" and w.sys_state.has("network13"):
		(w.sys_state.network13.get("portals", {}) as Dictionary).erase(int(work.id))
	SimWorld.Network13.Rail13.on_filled(w, entrance, work)   # G13 slice 4: a station's record and shaft
	if w.sys_state.has("finds13"):
		SimWorld.Finds13.on_work_filled(w, work)   # G13 slice 6
	if not refund.is_empty():
		w.credit(int(entrance.owner), refund, "network13_fill_refund")
		for key in SimWorld.Network13.Stock13.KEYS:
			if int(refund.get(key, 0)) > 0:
				SimWorld.Network13.Stock13.put(w, entrance, key, int(refund[key]))
	U._track(w, entrance)
	return refund
