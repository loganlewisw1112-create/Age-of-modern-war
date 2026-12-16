extends RefCounted
## G13 bored links between bunker portals (CONTRACTS C6). WP1 wrote usable, eye, route, build_portal_now, cut and the
## portal record of on_portal_built; WP2a owns the file from `fact wp1.done` and fills the stubs (bore, lining, reopen,
## damage, validate/apply). State lives in sys_state.network13 (C3); every loop runs over sorted ids.
## Calls back into G13 through SimWorld.Network13 (no cyclic preload).

const U = preload("res://sim/systems/understrike11.gd")
const Works = preload("res://sim/systems/understrike_works11.gd")
const Content13 = preload("res://sim/systems/content13.gd")

const KEY := "network13"
const PORTAL := "portal"
const PORTAL_Y := -6   # a portal stands in the north dig zone, its back face at y = -6 (C12)


static func validate(_w: SimWorld, _cmd: Dictionary, _entrance: Dictionary) -> String:
	return "Not built yet."


static func apply(_w: SimWorld, _cmd: Dictionary, _entrance: Dictionary) -> void:
	pass


## Bores, linings, clearings, severed-link cleanup (WP2a).
static func tick(_w: SimWorld) -> void:
	pass


## A finished portal wing: its record in sys_state.network13.portals (C3) and Network13PortalBuilt.
static func on_portal_built(w: SimWorld, entrance: Dictionary, floor: Dictionary, work: Dictionary) -> void:
	if not w.sys_state.has(KEY):
		return
	var portals: Dictionary = w.sys_state[KEY].portals
	if portals.has(int(work.id)):
		return
	portals[int(work.id)] = {"id": int(work.id), "bunker": int(entrance.id), "floor_id": int(floor.id), "link": -1}
	w.emit("Network13PortalBuilt", {"building_id": int(entrance.id), "floor_id": int(floor.id), "portal_id": int(work.id)})


## Tests and the practice builder: a finished portal wing at north-zone column `x` of `floor`, registered as if dug.
## Returns the portal id (= the work id), or -1 when G13 is off or the footprint does not fit there.
static func build_portal_now(w: SimWorld, entrance: Dictionary, floor: Dictionary, x: int) -> int:
	if not w.sys_state.has(KEY):
		return -1
	var def := Content13.template(PORTAL)
	var size: Vector2i = def.size
	var rect := Rect2i(Vector2i(x, PORTAL_Y), size)
	if x < 0 or rect.end.x > Works.NORTH_MAX_X + 1:   # the corner cut (diggable) is checked per cell below
		return -1
	var state := Works.cells_state(floor)
	var cells: Array = []
	for y in range(rect.position.y, rect.end.y):
		for cx in range(rect.position.x, rect.end.x):
			var c := Vector2i(cx, y)
			if not Works.diggable(c) or state.has(c):
				return -1
			cells.append(c)
	var doors: Array = []
	for i in int(def.door):
		doors.append(Vector2i(x + 1 + i, rect.end.y - 1))
	if not floor.has("works"):
		floor.works = []
	var work := {"id": w._new_id(), "kind": "wing", "template": PORTAL, "origin": rect.position, "size": size,
		"cells": cells, "doors": doors, "done": cells.size(), "state": "done", "shored": []}
	floor.works.append(work)
	on_portal_built(w, entrance, floor, work)
	return int(work.id)


## A link is USABLE (A9) iff it is open, both end bunkers belong to the same Modern Human side, and both portal floors
## are in working order with no raid on them.
static func usable(w: SimWorld, link: Dictionary) -> bool:
	if link.is_empty() or String(link.get("state", "")) != "open":
		return false
	var owner := -2
	for end in [int(link.a), int(link.b)]:
		var floor := _portal_floor(w, end)
		if floor.is_empty() or not U.sector_operational(floor) or floor.has("raid"):
			return false
		var entrance: Dictionary = w.entities.get(int(w.sys_state[KEY].portals[end].bunker), {})
		var fid := int(entrance.owner)
		if owner != -2 and fid != owner:
			return false
		owner = fid
	return w.factions.has(owner) and String(w.factions[owner].faction_def) == "human_a"


## The floor a portal stands on, or {} when the portal, its bunker or its floor is gone.
static func _portal_floor(w: SimWorld, portal_id: int) -> Dictionary:
	var portal: Dictionary = w.sys_state[KEY].portals.get(portal_id, {})
	if portal.is_empty():
		return {}
	var entrance: Dictionary = w.entities.get(int(portal.bunker), {})
	if entrance.is_empty():
		return {}
	return U._floor(entrance, int(portal.floor_id))


## Floor-local point where vehicles enter and leave the link (the portal's `bay`, C12). Vector2(-1, -1) when gone.
static func eye(w: SimWorld, portal_id: int) -> Vector2:
	var floor := _portal_floor(w, portal_id)
	var work := Works.find_work(floor, portal_id) if not floor.is_empty() else {}
	if work.is_empty():
		return Vector2(-1, -1)
	return Vector2(Works.rect_of(work).position) + (Content13.template(PORTAL).bay as Vector2)


## Surface route between two entrance cells (C6, A17): a 4-connected integer line drawn from the lesser cell (x, then y)
## and reversed when asked the other way, so both directions give the same cells. {cells, error}.
static func route(w: SimWorld, cell_a: Vector2i, cell_b: Vector2i) -> Dictionary:
	var flip := cell_b.x < cell_a.x or (cell_b.x == cell_a.x and cell_b.y < cell_a.y)
	var p0 := cell_b if flip else cell_a
	var p1 := cell_a if flip else cell_b
	var cells := _line(p0, p1)
	if flip:
		cells.reverse()
	for c in cells:
		if not w.in_bounds(c):
			return {"cells": cells, "error": "The link would leave the map."}
	for c in cells:
		if Terrain.is_water(w.terrain_at(c)):
			return {"cells": cells, "error": "The link would cross water at %d, %d." % [c.x, c.y]}
	var length := cells.size() - 1
	if length > int(Content13.rule("MAX_LINK")):
		return {"cells": cells, "error": "Too far: a link can be %d tiles at most." % int(Content13.rule("MAX_LINK"))}
	if length < int(Content13.rule("MIN_LINK")):
		return {"cells": cells, "error": "Too close: build the portals further apart."}
	return {"cells": cells, "error": ""}


## Step the major axis (x on a tie); step the minor axis whenever the doubled error passes the major delta.
static func _line(p0: Vector2i, p1: Vector2i) -> Array:
	var d := p1 - p0
	var x_major := absi(d.x) >= absi(d.y)
	var major := absi(d.x) if x_major else absi(d.y)
	var minor := absi(d.y) if x_major else absi(d.x)
	var step_major := Vector2i(signi(d.x), 0) if x_major else Vector2i(0, signi(d.y))
	var step_minor := Vector2i(0, signi(d.y)) if x_major else Vector2i(signi(d.x), 0)
	var c := p0
	var cells: Array = [c]
	var err := 0
	for i in major:
		c += step_major
		cells.append(c)
		err += 2 * minor
		if err > major:   # integer, so a whole line ends exactly on p1
			c += step_minor
			cells.append(c)
			err -= 2 * major
	while c != p1:   # never taken for a straight line; kept so the last cell is always p1
		c += step_minor
		cells.append(c)
	return cells


## The ONE cut entry point (C6; slice 2 raids call it too). "" = cut done; else the plain refusal.
static func cut(w: SimWorld, link_id: int, cause: String, at := -1) -> String:
	var link: Dictionary = w.sys_state[KEY].links.get(link_id, {}) if w.sys_state.has(KEY) else {}
	if link.is_empty():
		return "This link is not open."
	if bool(link.get("lined", false)):
		return "This link is lined and cannot collapse."
	if String(link.state) != "open":
		return "This link is not open."
	var where := int(link.length) / 2 if at < 0 else clampi(at, 0, int(link.length))
	link.state = "collapsed" if cause == "damage" else "blocked"
	link.cut = {"at": where, "cause": cause, "tick": w.tick}
	w.emit("Network13LinkCut", {"link_id": link_id, "cause": cause, "state": link.state, "at": where})
	SimWorld.Network13.Trips13.on_cut(w, link, where)
	return ""


## Lined links floor hp at 1; unlined ones are cut ("damage") at hp <= 0 (WP2a).
static func damage(_w: SimWorld, _link_id: int, _amount: int, _cause: String) -> void:
	pass


## The bunker record and its portals are already erased (Network13.on_entrance_destroyed); links ending there (WP2a).
static func on_entrance_destroyed(_w: SimWorld, _entrance: Dictionary, _killer: int) -> void:
	pass
