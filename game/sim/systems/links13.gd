extends RefCounted
## G13 bored links between bunker portals (CONTRACTS C6). WP1 wrote usable, eye, route, build_portal_now, cut and the
## portal record of on_portal_built; WP2a owns the file from `fact wp1.done` and fills the stubs (bore, lining, reopen,
## damage, validate/apply). State lives in sys_state.network13 (C3); every loop runs over sorted ids.
## Calls back into G13 through SimWorld.Network13 (no cyclic preload). Bores and linings pay ore tile by tile at each
## tile's start (no timber, nothing up front, nothing to refund); the tick runs per link, never per unit.

const U = preload("res://sim/systems/understrike11.gd")
const Works = preload("res://sim/systems/understrike_works11.gd")
const Content13 = preload("res://sim/systems/content13.gd")

const KEY := "network13"
const PORTAL := "portal"
const PORTAL_Y := -6   # a portal stands in the north dig zone, its back face at y = -6 (C12)
const MOVING := "~moving"   # _job_check: the borer is still driving to the portal: no work yet, and no pause
const AT_EYE := 0.75   # a borer works the face while it stands within this many tiles of the portal's eye (C4, C6)


static func _net(w: SimWorld) -> Dictionary:
	return w.sys_state[KEY]


static func _sorted(d: Dictionary) -> Array:
	var ids := d.keys()
	ids.sort()
	return ids


static func _name(w: SimWorld, entrance_id: int) -> String:
	var name := SimWorld.Network13.bunker_name(w, entrance_id)
	return name if name != "" else "The far bunker"


## "B%d" number of the floor a portal stands on (1-based), or 0.
static func _b(w: SimWorld, portal_id: int) -> int:
	var portal: Dictionary = _net(w).portals.get(portal_id, {})
	var entrance: Dictionary = w.entities.get(int(portal.get("bunker", -1)), {})
	return Works.floor_index(entrance, int(portal.get("floor_id", -1))) + 1


## This bunker's end of a link (portal id), or -1.
static func _end_here(w: SimWorld, link: Dictionary, entrance: Dictionary) -> int:
	var portals: Dictionary = _net(w).portals
	for end in [int(link.a), int(link.b)]:
		if portals.has(end) and int(portals[end].bunker) == int(entrance.id):
			return end
	return -1


## A parked borer of the given class on this portal's floor ({} when the id names none). `benefit`: "gallery" or "lining".
static func _borer_on(w: SimWorld, entrance: Dictionary, portal_id: int, unit_id: int, kind: String) -> Dictionary:
	var floor := _portal_floor(w, portal_id)
	var unit := SimWorld.UnderstrikeFloor11.find_unit(entrance, unit_id)
	if floor.is_empty() or unit.is_empty() or not (floor.get("vehicles", []) as Array).has(unit):
		return {}
	var def := Content.unit(String(unit.def))
	var fits := int(def.get("understrike_support", {}).get("vehicle_gallery", 0)) > 0 if kind == "gallery" \
		else int(def.get("understrike_lining_ore", 0)) > 0
	return unit if fits else {}


## Busy (A3), except with the very job it is being given back (resume).
static func _busy(w: SimWorld, unit_id: int, link: Dictionary) -> bool:
	if not SimWorld.Network13.busy(w, unit_id):
		return false
	return not (int(link.get("bore", {}).get("borer", -2)) == unit_id or int(link.get("lining", {}).get("atlas", -2)) == unit_id)


# ---------------------------------------------------------------- orders (C5)
const NOT_BORED_BY_YOU := "That tunnel was bored by another side: a capture does not hand over its link."   # A23


## A24 (B-052 follow-up): the link an order names belongs to another side (a captured end hands over nothing).
static func _foreign(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> bool:
	var net := _net(w)
	var lid := int(cmd.get("link_id", -1))
	if String(cmd.type) == "network13_connect":
		lid = int(net.portals.get(int(cmd.get("portal_id", -1)), {}).get("link", -1))
	var link: Dictionary = net.links.get(lid, {})
	return not link.is_empty() and link.has("owner") and int(link.owner) != int(entrance.owner)


static func validate(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> String:
	if _foreign(w, cmd, entrance):
		return NOT_BORED_BY_YOU
	match String(cmd.type):
		"network13_connect":
			return _validate_connect(w, cmd, entrance)
		"network13_line_link":
			return _validate_line(w, cmd, entrance)
		"network13_reopen_link":
			return _validate_reopen(w, cmd, entrance)
	return "Unknown network order."


static func _validate_connect(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> String:
	var net := _net(w)
	var pid := int(cmd.get("portal_id", -1))
	var portal: Dictionary = net.portals.get(pid, {})
	if portal.is_empty() or int(portal.bunker) != int(entrance.id):
		return "Choose a finished portal in this bunker."
	var link: Dictionary = net.links.get(int(portal.link), {})
	var resume := not link.is_empty() and String(link.state) == "boring"
	var vid := int(cmd.get("vehicle_id", -1))
	if resume:   # R14: only from the bunker it started in, and only when paused or its borer is lost
		var from_bunker := int(net.portals.get(int(link.bore.from), {}).get("bunker", -1))
		if from_bunker != int(entrance.id):
			return "This link is being bored from %s." % _name(w, from_bunker)
		var borer := int(link.bore.borer)
		if borer >= 0 and (borer != vid or String(link.bore.pause) == ""):
			return "The Leviathan is already boring this link."
	else:
		var to: Dictionary = net.portals.get(int(cmd.get("to_portal_id", -1)), {})
		var far: Dictionary = w.entities.get(int(to.get("bunker", -1)), {})
		if to.is_empty() or far.is_empty() or int(far.owner) != int(entrance.owner):
			return "Choose a finished portal in another bunker."
		if int(to.bunker) == int(entrance.id):
			return "The two portals are in the same bunker."
		if int(portal.link) >= 0 or int(to.link) >= 0:
			return "That portal already has a link."
	if _borer_on(w, entrance, pid, vid, "gallery").is_empty():
		return "Park a Leviathan-class borer on B%d, the portal's floor." % _b(w, pid)
	if SimWorld.Network13.BorerParts13.job_error(entrance, vid) != "":
		return SimWorld.Network13.BorerParts13.job_error(entrance, vid)   # slice 4 DEF-05
	if _busy(w, vid, link):
		return "This borer is busy with another job."
	if not U.bunker_has_power(w, entrance):
		return "Restore bunker power."
	if not resume:
		var far: Dictionary = w.entities[int(net.portals[int(cmd.to_portal_id)].bunker)]
		var r := route(w, Vector2i(entrance.cell), Vector2i(far.cell))
		if String(r.error) != "":
			return String(r.error)
	var ore := int(Content13.rule("BORE_ORE"))
	if SimWorld.Stock13.can_spend_at(w, entrance, {"ore": ore}) != "":   # slice 2 (Q3): paid at this bunker
		return "Not enough ore for the first tile (%d)." % ore
	return ""


static func _validate_line(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> String:
	var link: Dictionary = _net(w).links.get(int(cmd.get("link_id", -1)), {})
	if link.is_empty() or String(link.state) != "open" or bool(link.get("lined", false)):
		return "Only an open, unlined link can be lined."
	if link.has("lining") and int(link.lining.get("atlas", -1)) >= 0:
		return "This link is already being lined."
	var here := _end_here(w, link, entrance)
	if here < 0:
		return "This link does not end at this bunker."
	var vid := int(cmd.get("vehicle_id", -1))
	if _borer_on(w, entrance, here, vid, "lining").is_empty():
		return "Park an Atlas-class borer on B%d, the floor of this link's portal." % _b(w, here)
	if SimWorld.Network13.BorerParts13.job_error(entrance, vid) != "":
		return SimWorld.Network13.BorerParts13.job_error(entrance, vid)   # slice 4 DEF-05
	if _busy(w, vid, link):
		return "This borer is busy with another job."
	if not U.bunker_has_power(w, entrance):
		return "Restore bunker power."
	return ""


static func _validate_reopen(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> String:
	var link: Dictionary = _net(w).links.get(int(cmd.get("link_id", -1)), {})
	if link.is_empty() or not String(link.state) in ["blocked", "collapsed"]:
		return "This link is not blocked."
	var here := _end_here(w, link, entrance)
	if here < 0:
		return "This link does not end at this bunker."
	if String(link.state) == "blocked":
		if link.has("clear"):
			return "Crews are already clearing this link."
		var need := int(Content13.rule("REOPEN_COST").ore)
		return SimWorld.Stock13.can_spend_at(w, entrance, {"ore": need - SimWorld.Network13.Spoil13.saves(w, entrance, need)})   # slice 6: spoil for up to half of it
	var vid := int(cmd.get("vehicle_id", -1))
	if _borer_on(w, entrance, here, vid, "gallery").is_empty():
		return "A collapsed link must be re-bored: park a Leviathan-class borer on B%d." % _b(w, here)
	if SimWorld.Network13.BorerParts13.job_error(entrance, vid) != "":
		return SimWorld.Network13.BorerParts13.job_error(entrance, vid)   # slice 4 DEF-05
	if _busy(w, vid, link):
		return "This borer is busy with another job."
	if not U.bunker_has_power(w, entrance):
		return "Restore bunker power."
	var ore := int(Content13.rule("BORE_ORE"))
	if SimWorld.Stock13.can_spend_at(w, entrance, {"ore": ore}) != "":   # slice 2 (Q3): paid at this bunker
		return "Not enough ore for the first tile (%d)." % ore
	return ""


static func apply(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> void:
	SimWorld.Network13.Trips13.player_command(w, cmd)   # B-303 (orch round22): first, for every link command
	var net := _net(w)
	match String(cmd.type):
		"network13_connect":
			var pid := int(cmd.portal_id)
			var link: Dictionary = net.links.get(int(net.portals[pid].link), {})
			if link.is_empty():
				link = _new_link(w, entrance, pid, int(cmd.to_portal_id))
				w.emit("Network13BoreStarted", {"building_id": int(entrance.id), "link_id": int(link.id), "length": int(link.length)})
			link.bore.borer = int(cmd.vehicle_id)   # a new bore, or a paused one resumed from `done` (same bunker, R14)
			link.bore.owner = int(entrance.owner)
			_send_to_eye(w, entrance, pid, int(cmd.vehicle_id), "net13_bore", int(link.id))
		"network13_line_link":
			var link: Dictionary = net.links[int(cmd.link_id)]
			var here := _end_here(w, link, entrance)
			if not link.has("lining"):
				link.lining = {"atlas": -1, "from": here, "done": 0, "ticks": int(Content13.rule("LINE_TICKS")), "pause": ""}
			link.lining.atlas = int(cmd.vehicle_id)
			link.lining.from = here
			link.lining.owner = int(entrance.owner)
			_send_to_eye(w, entrance, here, int(cmd.vehicle_id), "net13_line", int(link.id))
		"network13_reopen_link":
			var link: Dictionary = net.links[int(cmd.link_id)]
			if String(link.state) == "blocked":
				var stone: int = SimWorld.Network13.Spoil13.saves(w, entrance, int(Content13.rule("REOPEN_COST").ore))   # slice 6
				if SimWorld.Stock13.spend_at(w, entrance, {"ore": int(Content13.rule("REOPEN_COST").ore) - stone}, "network13_reopen"):
					SimWorld.Network13.Spoil13.use(w, entrance, stone)
					link.clear = {"ticks": int(Content13.rule("REOPEN_TICKS"))}
				return
			var here := _end_here(w, link, entrance)   # collapsed: re-bore the span round the cut (C6)
			var half := int(Content13.rule("COLLAPSE_SPAN")) / 2
			var last := maxi(0, int(link.length) - 1)
			var at := int(link.get("cut", {}).get("at", int(link.length) / 2))
			var span := [clampi(at - half, 0, last), clampi(at + half, 0, last)]
			link.state = "boring"
			link.bore = {"from": here, "borer": int(cmd.vehicle_id), "owner": int(entrance.owner), "done": int(span[0]),
				"ticks": int(Content13.rule("BORE_TICKS")), "pause": "", "span": span}
			w.emit("Network13BoreStarted", {"building_id": int(entrance.id), "link_id": int(link.id),
				"length": int(span[1]) - int(span[0]) + 1})
			_send_to_eye(w, entrance, here, int(cmd.vehicle_id), "net13_bore", int(link.id))


## A new link record (C3) between portal `pid` of this bunker and `to_pid`: a < b, route from a's entrance to b's.
static func _new_link(w: SimWorld, entrance: Dictionary, pid: int, to_pid: int) -> Dictionary:
	var net := _net(w)
	var a := mini(pid, to_pid)
	var b := maxi(pid, to_pid)
	var cell_a := Vector2i(w.entities[int(net.portals[a].bunker)].cell)
	var cell_b := Vector2i(w.entities[int(net.portals[b].bunker)].cell)
	var cells: Array = route(w, cell_a, cell_b).cells
	var length := cells.size() - 1
	var hp := int(Content13.rule("LINK_HP")) + int(Content13.rule("LINK_HP_PER_TILE")) * length
	var link := {"id": w._new_id(), "owner": int(entrance.owner), "a": a, "b": b, "route": cells, "length": length, "state": "boring",
		"hp": hp, "max_hp": hp, "lined": false,
		"bore": {"from": pid, "borer": -1, "done": 0, "ticks": int(Content13.rule("BORE_TICKS")), "pause": ""}}
	net.links[int(link.id)] = link
	net.portals[a].link = int(link.id)
	net.portals[b].link = int(link.id)
	return link


## Order a borer to drive to the portal's eye (C6): a floor move carrying its job key.
static func _send_to_eye(w: SimWorld, entrance: Dictionary, portal_id: int, unit_id: int, job: String, link_id: int) -> void:
	var unit := SimWorld.UnderstrikeFloor11.find_unit(entrance, unit_id)
	var floor_id := int(_net(w).portals[portal_id].floor_id)
	var goal := eye(w, portal_id)
	unit.uorder = {"type": "move", "floor_id": floor_id, "target": goal, "path": [], "phase": "plan", job: link_id}
	unit.erase(SimWorld.Network13.Trips13.PARK_WHY)   # B-297 (orch round21): a player's bore or line order ends G13's park wait for good
	var path := _eye_path(w, entrance, portal_id, unit)
	if not path.is_empty():
		unit.uorder.path = path
		unit.uorder.phase = "final"
	U._track(w, entrance)


## B-081: a machine already on the portal's floor comes in along the eye's own axis: the floor path to the staging point on
## that axis (Trips13.approach_point, as a trip drives), then one straight run onto the eye. [] = plan it the plain way
## (another floor, already at the eye, or no clean route to the staging point).
static func _eye_path(w: SimWorld, entrance: Dictionary, portal_id: int, unit: Dictionary) -> Array:
	var floor := _portal_floor(w, portal_id)
	var goal := eye(w, portal_id)
	if floor.is_empty() or not unit.has("ufp") or int(SimWorld.UnderstrikeFloor11.floor_of(entrance, unit).get("id", -1)) != int(floor.id):
		return []
	if (unit.ufp as Vector2).distance_to(goal) <= AT_EYE:
		return []
	var stage: Vector2 = SimWorld.Network13.Trips13.approach_point(w, portal_id, unit)
	var path: Array = SimWorld.UnderstrikeFloor11.find_path(floor, unit.ufp, stage, true)
	if path.is_empty() or not (path.back() as Vector2).is_equal_approx(stage):
		return []
	path.append(goal)
	return path


## A borer whose job is over drives back to its bay (no net13 key). B-260: where every G13 path parks it (Trips13._park_spot: a two-bay
## borer across G12's two bays, B-249). Links only exist with network13 on, so G13 off never comes here.
static func _send_home(w: SimWorld, portal_id: int, unit_id: int) -> void:
	var floor := _portal_floor(w, portal_id)
	if floor.is_empty() or unit_id < 0:
		return
	var entrance: Dictionary = w.entities[int(_net(w).portals[portal_id].bunker)]
	var unit := SimWorld.UnderstrikeFloor11.find_unit(entrance, unit_id)
	if unit.is_empty() or not (floor.get("vehicles", []) as Array).has(unit):
		return
	SimWorld.Network13.Trips13._park_order(int(floor.id), unit, SimWorld.Network13.Trips13._park_spot(entrance, floor, unit, w))   # B-304: checked every tick
	U._track(w, entrance)


# ---------------------------------------------------------------- tick (C9 step 2): per link, never per unit or cell
static func tick(w: SimWorld) -> void:
	var net := _net(w)
	for lid in _sorted(net.links):
		var link: Dictionary = net.links.get(lid, {})
		if link.is_empty():
			continue
		if link.has("bore"):
			_tick_bore(w, link)
		elif link.has("lining"):
			_tick_lining(w, link)
		if link.has("clear"):
			_tick_clear(w, link)
		if String(link.get("state", "")) == "severed":
			_tick_severed(w, link)


## Why the borer cannot work the face this tick ("" = it can), and whether it is lost (C6, A3).
static func _job_check(w: SimWorld, job: Dictionary, who_key: String, job_key: String, link_id: int, machine: String,
		order_name: String) -> String:
	var pid := int(job.from)
	var portal: Dictionary = _net(w).portals.get(pid, {})
	var entrance: Dictionary = w.entities.get(int(portal.get("bunker", -1)), {})
	var floor := _portal_floor(w, pid)
	if floor.is_empty():
		return "Paused: the %s was lost." % machine
	var lost := "Paused: the %s was lost. Park another on B%d and order %s again." % [machine, _b(w, pid), order_name]
	if int(job[who_key]) < 0:
		return lost
	var unit := SimWorld.UnderstrikeFloor11.find_unit(entrance, int(job[who_key]))
	if unit.is_empty() or not (floor.get("vehicles", []) as Array).has(unit):
		job[who_key] = -1
		return lost
	if (unit.ufp as Vector2).distance_to(eye(w, pid)) > AT_EYE:
		if int(unit.get("uorder", {}).get(job_key, -1)) != link_id:
			job[who_key] = -1   # the player gave it another order
			return lost
		return MOVING   # still on its way (B-016): not a pause
	var out: String = SimWorld.Network13.BorerParts13.stop(w, entrance, floor, unit)   # slice 4 DEF-05
	if out != "":
		return "Paused: " + out
	if not U.bunker_has_power(w, entrance):
		return "Paused: no power in %s." % _name(w, int(entrance.id))
	return ""


## True while the borer of this link's job is still driving to the portal (B-016).
static func arriving(w: SimWorld, link: Dictionary) -> bool:
	var job: Dictionary = link.get("bore", link.get("lining", {}))
	if job.is_empty():
		return false
	var who_key := "borer" if link.has("bore") else "atlas"
	var job_key := "net13_bore" if link.has("bore") else "net13_line"
	var pid := int(job.from)
	var entrance: Dictionary = w.entities.get(int(_net(w).portals.get(pid, {}).get("bunker", -1)), {})
	var floor := _portal_floor(w, pid)
	if entrance.is_empty() or floor.is_empty() or int(job[who_key]) < 0:
		return false
	var unit := SimWorld.UnderstrikeFloor11.find_unit(entrance, int(job[who_key]))
	if unit.is_empty() or not (floor.get("vehicles", []) as Array).has(unit):
		return false
	return (unit.ufp as Vector2).distance_to(eye(w, pid)) > AT_EYE and int(unit.get("uorder", {}).get(job_key, -1)) == int(link.id)


## G13 slice 7: ticks of the tile in work for the borer at work: `field` gallery_tile or lining_tile (Second Shift, Continuous Liner). job.pace: the percent
## its ticks were counted in, absent = 100. When another borer takes the job over, the tile in work keeps the share that is done and is not paid twice.
static func _tile_ticks(w: SimWorld, job: Dictionary, who_key: String, field: String, base: int, entrance: Dictionary) -> int:
	var was := int(job.get("pace", 100))
	var now := 100
	if w.sys_state.has("design13") and SimWorld.Design13.plays(w, int(entrance.owner)):
		now = SimWorld.Design13.tile_percent(SimWorld.UnderstrikeFloor11.find_unit(entrance, int(job[who_key])), field)
	var ticks: int = SimWorld.Design13.share(base, now, int(job.done))
	if now != was:
		var old: int = SimWorld.Design13.share(base, was, int(job.done))
		job.ticks = ticks if int(job.ticks) >= old else clampi(int(job.ticks) * ticks / old, 1, ticks - 1)
		job.pace = now
		if now == 100:
			job.erase("pace")
	return ticks


## One tile of work, paid in ore at the tile's start (nothing up front, nothing to refund). True when a tile finished.
## Slice 2 (Q3): the ore comes from the working bunker's stock first, the surface pool while its entrance is open.
static func _work_tile(w: SimWorld, job: Dictionary, ore: int, base: int, cause: String, entrance: Dictionary) -> String:
	var tile_ticks := _tile_ticks(w, job, "borer", "gallery_tile", base, entrance) if cause == "network13_bore" else _tile_ticks(w, job, "atlas", "lining_tile", base, entrance)
	var steps: int = SimWorld.Network13.Signature13.work(w, entrance, job)   # slice 4: 1 without DEF-05 and DEF-06
	if steps <= 0:
		return ""
	if int(job.ticks) >= tile_ticks:
		var stone: int = SimWorld.Network13.Spoil13.saves(w, entrance, ore) if cause == "network13_line" or job.has("span") else 0   # slice 6: spoil for up to half the ore
		if not SimWorld.Stock13.spend_at(w, entrance, {"ore": ore - stone}, cause):
			return "Paused: not enough ore (%d a tile)." % ore
		SimWorld.Network13.Spoil13.use(w, entrance, stone)
	job.ticks = int(job.ticks) - steps
	if int(job.ticks) <= 0:
		job.done = int(job.done) + 1
		job.ticks = SimWorld.Design13.share(base, int(job.get("pace", 100)), int(job.done))
		return "tile"
	return ""


static func _set_pause(w: SimWorld, link: Dictionary, job: Dictionary, reason: String) -> void:
	if String(job.pause) == reason:
		return
	job.pause = reason
	if reason != "":
		var portal: Dictionary = _net(w).portals.get(int(job.from), {})
		w.emit("Network13BorePaused", {"building_id": int(portal.get("bunker", -1)), "link_id": int(link.id), "reason": reason})


static func _tick_bore(w: SimWorld, link: Dictionary) -> void:
	var net := _net(w)
	var bore: Dictionary = link.bore
	var near: Dictionary = w.entities.get(int(net.portals.get(int(bore.from), {}).get("bunker", -1)), {})
	if near.is_empty():
		return
	var owner := int(bore.get("owner", near.owner))
	if not bore.has("span"):   # R14: a first bore fails when either end changes hands, naming the captured bunker
		var far_pid := int(link.b) if int(link.a) == int(bore.from) else int(link.a)
		var far: Dictionary = w.entities.get(int(net.portals.get(far_pid, {}).get("bunker", -1)), {})
		for end in [near, far]:
			if not end.is_empty() and int(end.owner) != owner:
				_fail_bore(w, link, int(bore.from), "%s was captured." % _name(w, int(end.id)))
				return
	elif int(near.owner) != owner:   # R14: a re-bore whose bunker changed hands is dropped; the link stays collapsed
		link.erase("bore")
		link.state = "collapsed"
		return
	var why := _job_check(w, bore, "borer", "net13_bore", int(link.id), "Leviathan", "Connect")
	if why == MOVING:
		why = ""
	elif why == "":
		why = _work_tile(w, bore, int(Content13.rule("BORE_ORE")), int(Content13.rule("BORE_TICKS")), "network13_bore", near)
		if why == "tile":
			why = ""
			w.emit("Network13BoreProgress", {"building_id": int(near.id), "link_id": int(link.id), "done": int(bore.done),
				"length": int(link.length)})
			if w.sys_state.has("finds13"):
				SimWorld.Finds13.on_tile(w, link, int(bore.done))   # slice 6: the bore may cut through a find
				SimWorld.Network13.Spoil13.bored(w, near, int(net.portals[int(bore.from)].floor_id), int(bore.done))
			var end := int(bore.span[1]) + 1 if bore.has("span") else int(link.length)
			if int(bore.done) >= end:
				_bore_done(w, link)
				return
	_set_pause(w, link, bore, why)


static func _bore_done(w: SimWorld, link: Dictionary) -> void:
	var bore: Dictionary = link.bore
	link.erase("bore")
	link.state = "open"
	if bore.has("span"):   # a collapsed span re-bored: the link is whole again
		link.erase("cut")
		link.hp = int(link.max_hp)
		w.emit("Network13LinkReopened", {"link_id": int(link.id)})
	else:
		w.emit("Network13LinkOpened", {"link_id": int(link.id), "a": int(link.a), "b": int(link.b)})
	_send_home(w, int(bore.from), int(bore.borer))


## The bore cannot go on (an end lost or captured before the link ever opened): the link is removed, no refund (C6).
static func _fail_bore(w: SimWorld, link: Dictionary, live_pid: int, reason: String) -> void:
	var net := _net(w)
	var bore: Dictionary = link.get("bore", {})
	for end in [int(link.a), int(link.b)]:
		if net.portals.has(end):
			net.portals[end].link = -1
	net.links.erase(int(link.id))
	w.emit("Network13BoreFailed", {"building_id": int(net.portals.get(live_pid, {}).get("bunker", -1)), "link_id": int(link.id),
		"reason": reason, "owners": _link_owner(link)})
	if not bore.is_empty() and net.portals.has(int(bore.from)):
		_send_home(w, int(bore.from), int(bore.borer))


static func _tick_lining(w: SimWorld, link: Dictionary) -> void:
	var lining: Dictionary = link.lining
	var near: Dictionary = w.entities.get(int(_net(w).portals.get(int(lining.from), {}).get("bunker", -1)), {})
	if near.is_empty() or int(near.owner) != int(lining.get("owner", near.get("owner", -1))):
		link.erase("lining")   # R14: a lining whose bunker changed hands is dropped
		return
	var why := "Paused: the link is %s." % String(link.state) if String(link.state) != "open" else ""
	if why == "":
		why = _job_check(w, lining, "atlas", "net13_line", int(link.id), "Atlas", "Line Link")
	if why == MOVING:
		why = ""
	elif why == "":
		var entrance: Dictionary = w.entities[int(_net(w).portals[int(lining.from)].bunker)]
		why = _work_tile(w, lining, int(Content13.rule("LINE_ORE")), int(Content13.rule("LINE_TICKS")), "network13_line", entrance)
		if why == "tile":
			why = ""
			if int(lining.done) >= int(link.length):
				link.erase("lining")
				link.lined = true
				w.emit("Network13LinkLined", {"link_id": int(link.id)})
				_send_home(w, int(lining.from), int(lining.atlas))
				return
	_set_pause(w, link, lining, why)


## Crews clear a blocked link while either end bunker has power (C6).
static func _tick_clear(w: SimWorld, link: Dictionary) -> void:
	var powered := false
	for end in [int(link.a), int(link.b)]:
		var entrance: Dictionary = w.entities.get(int(_net(w).portals.get(end, {}).get("bunker", -1)), {})
		powered = powered or (not entrance.is_empty() and U.bunker_has_power(w, entrance))
	if not powered:
		return
	link.clear.ticks = int(link.clear.ticks) - 1
	if int(link.clear.ticks) > 0:
		return
	link.erase("clear")
	link.erase("cut")
	link.state = "open"
	w.emit("Network13LinkReopened", {"link_id": int(link.id)})


## A severed link is erased once no trip is inside it; its live portal is free again (C6, R14).
static func _tick_severed(w: SimWorld, link: Dictionary) -> void:
	var trips: Dictionary = _net(w).trips
	for tid in _sorted(trips):   # R14: only trips INSIDE the link keep it (in_link, held, returning on this leg)
		var trip: Dictionary = trips[tid]
		var route: Array = trip.get("route", [])
		var leg := int(trip.get("leg", 0))
		if String(trip.phase) in ["in_link", "held", "returning"] and leg >= 0 and leg < route.size() and int(route[leg]) == int(link.id):
			return
	if not SimWorld.Network13.Rail13.in_link(w, int(link.id)):   # slice 4: a train inside keeps it too
		_lose(w, link)


static func _link_owner(link: Dictionary) -> Array:
	return [int(link.owner)] if link.has("owner") else []


static func _lose(w: SimWorld, link: Dictionary) -> void:
	var net := _net(w)
	var owners := _link_owner(link)   # who is told: the side that bored it, and whoever holds a surviving end (B-015)
	for end in [int(link.a), int(link.b)]:
		var holder: Dictionary = w.entities.get(int(net.portals.get(end, {}).get("bunker", -1)), {})
		if not holder.is_empty() and not owners.has(int(holder.owner)):
			owners.append(int(holder.owner))
		if net.portals.has(end) and int(net.portals[end].link) == int(link.id):
			net.portals[end].link = -1
	net.links.erase(int(link.id))
	w.emit("Network13LinkLost", {"link_id": int(link.id), "owners": owners})
	SimWorld.Network13.Trips13.on_link_lost(w, int(link.id))
	SimWorld.Network13.Rail13.on_link_lost(w, int(link.id))   # slice 4


## A finished portal wing: its record in sys_state.network13.portals (C3) and Network13PortalBuilt.
static func on_portal_built(w: SimWorld, entrance: Dictionary, floor: Dictionary, work: Dictionary) -> void:
	if not w.sys_state.has(KEY) or not SimWorld.Network13.plays(w, int(entrance.owner)):   # B-037: no portal for a side that is not Modern Human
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


## A link is USABLE (A9) iff it is open, both end bunkers belong to the same Modern Human side, that side bored the link
## (A23: a capture never hands over the network, scope rule 6), and both portal floors are in working order with no raid on them.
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
	if link.has("owner") and int(link.owner) != owner:
		return false
	for end in [int(link.a), int(link.b)]:   # G13 civil13: the isolation run
		if SimWorld.Supply13.cut_off(w, int(w.sys_state[KEY].portals[end].bunker)):
			return false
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


## A27: the Links13 functions that write nothing. Presentation calls no other (test_trips13 checks every call in presentation/).
const PURE := ["eye", "arriving", "route", "usable"]


## Floor-local point where vehicles enter and leave the link (the portal's `bay`, C12). Vector2(-1, -1) when gone.
static func eye(w: SimWorld, portal_id: int) -> Vector2:
	var floor := _portal_floor(w, portal_id)
	var work := Works.find_work(floor, portal_id) if not floor.is_empty() else {}
	if work.is_empty():
		return Vector2(-1, -1)
	var bay: Vector2 = Content13.template(PORTAL).bay
	if Vector2i(work.origin).y >= 0:   # A26: a west wing is the north wing with x and y swapped (Trips13.portal_zone "w")
		bay = Vector2(bay.y, bay.x)
	return Vector2(Works.rect_of(work).position) + bay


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
	link.state = "collapsed" if cause == "damage" else "blocked"   # "cave_in" and "sabotage" (Raids13, D12) block; crews can clear it
	link.cut = {"at": where, "cause": cause, "tick": w.tick}
	w.emit("Network13LinkCut", {"link_id": link_id, "cause": cause, "state": link.state, "at": where})
	SimWorld.Network13.Trips13.on_cut(w, link, where)
	SimWorld.Network13.Rail13.on_link_cut(w, link, where)   # slice 4: its track goes with the road
	return ""


## Lined links floor hp at 1; an unlined open link is cut ("damage", so collapsed) at hp <= 0 (C6). Raids13 hits with cause
## "sabotage" (D12): a lined link never drops below 1 hp; a blocked unlined one kept under attack collapses at 0 (R14).
static func damage(w: SimWorld, link_id: int, amount: int, _cause: String) -> void:
	if not w.sys_state.has(KEY):
		return
	var link: Dictionary = _net(w).links.get(link_id, {})
	if link.is_empty() or String(link.state) == "severed":
		return
	link.hp = int(link.hp) - maxi(0, amount)
	if bool(link.get("lined", false)):
		link.hp = maxi(1, int(link.hp))
	elif int(link.hp) <= 0:
		link.hp = 0
		if String(link.state) == "blocked":   # R14: clearing stops, the cut stays where it is
			link.erase("clear")
			link.state = "collapsed"
			w.emit("Network13LinkCut", {"link_id": link_id, "cause": "damage", "state": "collapsed", "at": int(link.cut.at)})
		else:
			cut(w, link_id, "damage")


## The bunker record's portals are already erased (Network13.on_entrance_destroyed) and Trips13 has run. A link that
## never opened is removed (Network13BoreFailed, no refund); an opened one is severed, or lost when both ends are gone.
static func on_entrance_destroyed(w: SimWorld, entrance: Dictionary, _killer: int) -> void:
	var net := _net(w)
	var dead := _name(w, int(entrance.id))
	for lid in _sorted(net.links):
		var link: Dictionary = net.links[lid]
		var live: Array = []
		for end in [int(link.a), int(link.b)]:
			if net.portals.has(end):
				live.append(end)
		if live.size() == 2:
			continue
		if link.has("bore") and not link.bore.has("span"):
			_fail_bore(w, link, int(live[0]) if not live.is_empty() else -1, "%s was destroyed." % dead)
			continue
		for job in ["bore", "lining"]:
			if link.has(job) and net.portals.has(int(link[job].from)):
				_send_home(w, int(link[job].from), int(link[job].get("borer", link[job].get("atlas", -1))))
			link.erase(job)
		link.erase("clear")
		if live.is_empty():
			_lose(w, link)
		else:
			link.state = "severed"
