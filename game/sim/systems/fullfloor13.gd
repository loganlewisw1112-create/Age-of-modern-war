extends RefCounted
## G13 slice 2 FLR-02 / FLR-03 / FLR-05 full floors: upgrade, cancel, clear, fill-in, switch, look state, bays, repair (D7-D11).
## Every function answers as G12 for a floor without room.full13 (U3-39 last clause), and G12 files reach it only through
## SimWorld.FullFloor13. WP9a: orders, upgrade states, look state, bays from the FloorTypes13 table. WP9b: storage and
## workshop effects (repair_mult, the repair queue, the full Storage share of digging).
##
## room.up13 = {type, phase: "dig" | "fit", ticks (left in this phase), total, paid {cost}, owner, reason} while upgrading.
## dig: counts down while powered, in working order and not raided; the small module keeps working. At its end every parked
## vehicle is sent to a free bay on another floor (G12 lift, understrike_order issued for the side); the fit-out starts when
## the floor's vehicles list is empty. fit: room_online is false (understrike11.gd hook). done: room.full13 = type.

const U = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Works = preload("res://sim/systems/understrike_works11.gd")
const FloorTypes13 = preload("res://sim/systems/floor_types13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")

const UPGRADABLE := ["storage", "workshop"]   # slice 2; security (slice 4) and lab (slice 6) come later
const MOVE_EVERY := 20   # ticks between move orders for vehicles still parked on a floor waiting for its fit-out
const NOT_VALID := "This order is not valid."
const REPAIR_FULL := 150            # percent repair rate of a full workshop (Q10, PROPOSED; SRC says only "faster")
const SALVAGE_FULL_PER_DEPTH := 24  # digging recovery with a full Storage online (D9, SRC FULL_FLOORS section 6)
const RARE_DEPTH_DIV := 3           # rare metals a floor dug: max(1, depth / 3) (Q11, PROPOSED "a small amount")
const QUEUE_TEXT := "Waiting for a repair bay: %d ahead of it."   # card line of a queued vehicle (D11, w6)


static func _key(cmd: Dictionary) -> String:
	return String(cmd.get("type", ""))


static func _owners(entrance: Dictionary) -> Array:
	return [int(entrance.owner)]


static func _half(cost: Dictionary) -> Dictionary:
	var out := {}
	for k in cost:
		if int(cost[k]) / 2 > 0:
			out[k] = int(cost[k]) / 2
	return out


static func _add(a: Dictionary, b: Dictionary) -> Dictionary:
	var out := a.duplicate()
	for k in b:
		out[k] = int(out.get(k, 0)) + int(b[k])
	return out


## Refunds: the ledger first, then the physical part into this bunker's Storage (overflow stays in the surface pool, D7).
static func _refund(w: SimWorld, entrance: Dictionary, amounts: Dictionary, cause: String) -> void:
	if amounts.is_empty():
		return
	w.credit(int(entrance.owner), amounts, cause)
	for key in Stock13.KEYS:
		if int(amounts.get(key, 0)) > 0:
			Stock13.put(w, entrance, key, int(amounts[key]))


# ---------------------------------------------------------------- validation (D7)
static func validate(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> String:
	var floor := U._floor(entrance, int(cmd.get("floor_id", -1)))
	match _key(cmd):
		"network13_upgrade_floor":
			return upgrade_error(w, entrance, floor)
		"network13_cancel_upgrade":
			var up: Dictionary = floor.get("room", {}).get("up13", {})
			if up.is_empty():
				return "This floor is not being upgraded."
			if String(up.phase) == "fit":
				return "The fit-out has started: it cannot be cancelled now."
			return ""
		"network13_clear_module":
			var why: String = SimWorld.Network13.Rail13.hub_busy(w, entrance, floor)   # slice 4
			if why == "" and SimWorld.Network13.Maglev13.on(w):
				why = SimWorld.Network13.Maglev13.clear_error(w, entrance, floor)   # slice 9
			if why == "":
				why = _clear_error(entrance, floor)
			return why if why != "" or not w.sys_state.has("lab13") else SimWorld.Lab13.clear_error(w, entrance, floor)   # slice 6
		"network13_fill_work":
			var why := _fill_error(w, entrance, floor, int(cmd.get("work_id", -1)))
			return why if why != "" else SimWorld.Network13.Rail13.fill_error(w, entrance, Works.find_work(floor, int(cmd.get("work_id", -1))))   # slice 4
		"network13_floor_switch":
			if typeof(cmd.get("on")) != TYPE_BOOL:
				return NOT_VALID
			var room: Dictionary = floor.get("room", {})
			if not room.has("full13"):
				return "Only a full floor can be switched off."
			var off := Stock13.floor_off(room)
			if bool(cmd.on) and not off:
				return "This floor is already on."
			if not bool(cmd.on) and off:
				return "This floor is already off."
			return ""
	return "Unknown network order."


## True when a small module of this type can become a full floor in this match (slice 4 adds Security).
static func upgradable(w: SimWorld, type: String) -> bool:
	return UPGRADABLE.has(type) or type == "security" and w.sys_state.has("rail13")


## The first reason an upgrade is refused, in D7's order, or "".
static func upgrade_error(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> String:
	var room: Dictionary = floor.get("room", {})
	if floor.is_empty() or not upgradable(w, String(room.get("type", ""))) or int(room.get("remaining_ticks", 0)) > 0:
		return "Choose a floor with a small Storage or Workshop." if not w.sys_state.has("rail13") else "Choose a floor with a small Storage, Workshop or Security module."
	if room.has("full13"):
		return "This floor is already a full floor."
	if room.has("up13"):
		return "This floor is being upgraded."
	var type := String(room.type)
	var t: Dictionary = FloorTypes13.TYPES[type]
	if int(w.factions[int(entrance.owner)].get("stage", 0)) < int(t.unlock_stage):
		return "Reach Stage %d first." % int(t.unlock_stage)
	if floor.has("raid") or floor.has("occupied_by"):
		return "Secure this sector first: it is raided or held."
	if int(floor.get("repair_ticks", 0)) > 0:
		return "Let crews repair this floor first."
	if not U.bunker_has_power(w, entrance):
		return "Restore bunker power."
	var why := _vehicle_error(entrance, floor)
	if why != "":
		return why
	why = _in_the_way(w, floor, type)
	if why != "":
		return why
	var index := Floor11.floor_index(entrance, int(floor.id))
	why = FloorTypes13.clash(FloorTypes13.TYPES, FloorTypes13.bunker_view(w, entrance), index, type)
	if why != "":
		return why
	return Stock13.can_spend_at(w, entrance, t.cost)


## Bays the floor's parked vehicles need against the free bays on the bunker's other floors (floors being fitted out and
## full Storage floors take none). A machine too big for the lift can never leave.
static func _vehicle_error(entrance: Dictionary, floor: Dictionary) -> String:
	var parked: Array = floor.get("vehicles", [])
	if parked.is_empty():
		return ""
	for unit in parked:
		if bool(Content.unit(String(unit.def)).get("understrike_no_lift", false)):
			return "%s cannot leave this floor: it is too big for the lift." % String(Content.unit(String(unit.def)).get("name", unit.def))
	var need := U.bays_used(floor)
	var free := 0
	for other in entrance.understrike_floors:
		if other != floor:
			free += _free_bays(entrance, other)
	if need > free:
		return "Parked vehicles here have nowhere to go: free %d bay(s) on another floor." % (need - free)
	return ""


static func _free_bays(entrance: Dictionary, floor: Dictionary) -> int:
	if String(floor.get("room", {}).get("up13", {}).get("phase", "")) != "" or floor.has("occupied_by"):
		return 0
	return maxi(0, Floor11.vehicle_capacity(floor) - U.bays_used(floor) - Floor11.reserved_bays(floor) - _incoming(entrance, floor))


## Vehicles of this bunker already ordered to `floor` from another floor.
static func _incoming(entrance: Dictionary, floor: Dictionary) -> int:
	var n := 0
	for other in entrance.understrike_floors:
		if other == floor:
			continue
		for unit in other.get("vehicles", []):
			if int(unit.get("uorder", {}).get("floor_id", -1)) == int(floor.id):
				n += 1
	return n


## True while a vehicle comes to `floor`: from another bunker, by the freight lift, by the main lift, or from another floor.
static func expects(entrance: Dictionary, floor: Dictionary) -> bool:
	var lift: Dictionary = entrance.get("understrike_lift", {})
	return Floor11.reserved_bays(floor) > 0 or _incoming(entrance, floor) > 0 or (not bool(lift.get("up", true)) and int(lift.get("floor_id", -1)) == int(floor.id))


## A player-dug work or the rear stairway where the new rooms go (D8), named; "" when none.
static func _in_the_way(w: SimWorld, floor: Dictionary, type: String) -> String:
	for work in blocking_works(floor, type):
		var name := work_name(work)
		if _portal_linked(w, work):
			return "The %s stands where the new rooms go and has a link: it cannot be filled in." % name
		if not fillable(work):
			return "The %s stands where the new rooms go." % name
		return "The %s stands where the new rooms go: fill it in first (half its price back)." % name
	if floor.has("rear_stair"):
		var r: Rect2i = Floor11.REAR
		var item := FloorTypes13.hall_item_at(type, [float(r.position.x), float(r.position.y), float(r.size.x), float(r.size.y)])
		if item != "":
			return "The rear stairway stands where the %s goes." % item
	return ""


## Works on this floor whose cells or doors fall inside a back room of `type`, ascending id.
static func blocking_works(floor: Dictionary, type: String) -> Array:
	var out: Array = []
	for work in floor.get("works", []):
		for c in (work.get("cells", []) as Array) + (work.get("doors", []) as Array):
			if FloorTypes13.back_room_at(type, Vector2i(c)) != "":
				out.append(work)
				break
	out.sort_custom(func(a, b): return int(a.id) < int(b.id))
	return out


static func work_name(work: Dictionary) -> String:
	match String(work.kind):
		"wing":
			return String(Works.template_def(String(work.template)).get("name", "wing"))
		"gallery":
			return "vehicle gallery"
		"stair", "foot":
			return "dug stairway"
	return "corridor"


static func fillable(work: Dictionary) -> bool:
	return String(work.kind) in ["corridor", "gallery", "wing"] and String(work.get("state", "")) == "done"


static func _portal_linked(w: SimWorld, work: Dictionary) -> bool:
	if String(work.get("template", "")) != "portal" or not w.sys_state.has("network13"):
		return false
	var net: Dictionary = w.sys_state.network13
	if int(net.get("portals", {}).get(int(work.id), {}).get("link", -1)) >= 0:
		return true
	for id in net.get("links", {}):
		var link: Dictionary = net.links[id]
		if int(link.get("a", -1)) == int(work.id) or int(link.get("b", -1)) == int(work.id):
			return true
	return false


static func _clear_error(entrance: Dictionary, floor: Dictionary) -> String:
	var room: Dictionary = floor.get("room", {})
	if room.is_empty():
		return "This floor has no module."
	if room.has("up13"):
		return "Finish or cancel the upgrade first."
	if not (floor.get("vehicles", []) as Array).is_empty():
		return "Move the vehicles off this floor first."
	if String(room.type) == "barracks" and not U.bunked_infantry(entrance).is_empty():
		return "Move the squads out of the Barracks first."
	return ""


static func _fill_error(w: SimWorld, entrance: Dictionary, floor: Dictionary, work_id: int) -> String:
	var work := Works.find_work(floor, work_id)
	if work.is_empty() or not fillable(work):
		return "Choose a dug wing or corridor on this floor."
	if _portal_linked(w, work):
		return "This portal has a link: it cannot be filled in."
	if not U.sector_operational(floor) or floor.has("raid"):
		return "Secure this sector first: it is raided or held."
	var cells: Array = work.cells
	for unit in Floor11.bunker_units(entrance):
		if int(Floor11.floor_of(entrance, unit).get("id", -1)) != int(floor.id) or not unit.has("ufp"):
			continue
		var p: Vector2 = unit.ufp
		if cells.has(Vector2i(floori(p.x), floori(p.y))):
			return "Move everyone out of it first."
	return ""


# ---------------------------------------------------------------- apply (D7, D8)
static func apply(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> void:
	if validate(w, cmd, entrance) != "":
		return
	SimWorld.Network13.Trips13.player_command(w, cmd)   # B-303 (orch round22): every bunker command passes this
	var floor := U._floor(entrance, int(cmd.floor_id))
	var ev := {"owners": _owners(entrance), "building_id": int(entrance.id), "floor_id": int(floor.id)}
	match _key(cmd):
		"network13_upgrade_floor":
			_start(w, entrance, floor, ev)
		"network13_cancel_upgrade":
			var up: Dictionary = floor.room.up13
			var dig := _dig_total(up)
			var refund := {}
			for k in up.paid:
				var back := int(up.paid[k]) * int(up.ticks) / maxi(1, dig)
				if back > 0:
					refund[k] = back
			withdraw(w, entrance, floor, refund)
		"network13_clear_module":
			var room: Dictionary = floor.room
			var price: Dictionary = U.ROOMS.get(String(room.type), {}).get("cost", {})
			if room.has("full13"):
				price = _add(price, FloorTypes13.TYPES[String(room.full13)].cost)
			price = U.room_def(String(room.type)).get("cost", price) if SimWorld.Life13.C3.FLOORS.has(String(room.type)) else price   # G13 civil13
			floor.erase("room")
			if w.sys_state.has("lab13"):
				SimWorld.Lab13.cleared(w, entrance, floor)   # slice 6
			_overflow_up(w, entrance)
			var refund := _half(price)
			_refund(w, entrance, refund, "network13_module_refund")
			U._track(w, entrance)
			w.emit("Network13ModuleCleared", ev.merged({"refund": refund}))
		"network13_fill_work":
			var work := Works.find_work(floor, int(cmd.work_id))
			var refund := Works.fill_in(w, entrance, floor, work)
			w.emit("Network13WorkFilled", ev.merged({"work_id": int(cmd.work_id), "refund": refund}))
		"network13_floor_switch":
			var room: Dictionary = floor.room
			if bool(cmd.on):
				room.erase("off13")
				room.erase("enabled")   # B-232: a full floor that G12 disabled comes back on too
			else:
				room.off13 = true
				if String(room.type) == "storage":
					room.enabled = false   # the G12 flag (D3)
			w.emit("Network13FloorSwitched", ev.merged({"on": bool(cmd.on)}))


## An upgrade that is given up, by the cancel order or for a find in the rock (Finds13): the small module stays, `refund` is paid back.
static func withdraw(w: SimWorld, entrance: Dictionary, floor: Dictionary, refund: Dictionary) -> void:
	if String(floor.room.type) == "lab":   # slice 6: there is no small lab to go back to
		floor.erase("room")
	else:
		floor.room.erase("up13")
	_refund(w, entrance, refund, "network13_upgrade_refund")
	w.emit("Network13UpgradeCancelled", {"owners": _owners(entrance), "building_id": int(entrance.id), "floor_id": int(floor.id), "refund": refund})


static func _start(w: SimWorld, entrance: Dictionary, floor: Dictionary, ev: Dictionary) -> void:
	var type := String(floor.room.type)
	var t: Dictionary = FloorTypes13.TYPES[type]
	var cost: Dictionary = (t.cost as Dictionary).duplicate()
	if not Stock13.spend_at(w, entrance, cost, "network13_upgrade"):
		return
	var total := int(t.ticks)
	var dig := total * 2 / 3   # Q13 (PROPOSED): 2/3 dig, 1/3 fit
	if SimWorld.Construction.instant(w):   # G12 editor "Instant build"
		total = 2
		dig = 1
	floor.room.up13 = {"type": type, "phase": "dig", "ticks": dig, "total": total, "paid": cost, "owner": int(entrance.owner), "reason": ""}
	w.emit("Network13UpgradeStarted", ev.merged({"floor_type": type}))   # not "type": emit() stamps that with the event name (B-142)


static func _dig_total(up: Dictionary) -> int:
	return int(up.total) * 2 / 3 if int(up.total) > 2 else 1


## Goods above the bunker's capacity after a Storage is removed go up the lift into the surface pool (ledger unchanged).
static func _overflow_up(w: SimWorld, entrance: Dictionary) -> void:
	for key in Stock13.KEYS:
		var over := Stock13.stock_of(w, entrance, key) - Stock13.capacity(w, entrance, key)
		if over > 0:
			Stock13.take(w, entrance, key, over)


# ---------------------------------------------------------------- tick (D8)
## Network13.tick, after Freight13 (only when the network is on). Bunkers by id, floors from B1 down.
static func tick(w: SimWorld) -> void:
	var net: Dictionary = w.sys_state.get("network13", {})
	var ids: Array = net.get("bunkers", {}).keys()
	ids.sort()
	for id in ids:
		var entrance: Dictionary = w.entities.get(int(id), {})
		if entrance.is_empty():
			continue
		for floor in entrance.get("understrike_floors", []):
			if floor.has("cage13"):
				Stock13.cage_tick(w, entrance, floor)
			if floor.get("room", {}).has("up13"):
				_tick_upgrade(w, entrance, floor)
			if String(floor.get("room", {}).get("full13", "")) == "workshop":
				sync_bays(floor)
				_leave_wash_bay(w, entrance, floor)
				_tick_queue(w, entrance, floor)


## B-352: a vehicle with no order that an older save left in the wash bay (closed since) drives to a bay of its own; with none free it says why and
## is tried again. One with an order drives on by itself; one on Hold stays, as everywhere.
static func _leave_wash_bay(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> void:
	var Trips13 = SimWorld.Network13.Trips13
	for unit in floor.get("vehicles", []):
		if unit.get("ufp") is Vector2 and FloorTypes13.way_out("workshop", unit.ufp) != Vector2.INF and (unit.get("uorder", {}) as Dictionary).is_empty() \
				and not unit.has(Trips13.PARK_WHY) and not Floor11.in_cabin(entrance, int(unit.id)):
			Trips13.clear_landing(w, entrance, floor, unit)


static func _tick_upgrade(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> void:
	var up: Dictionary = floor.room.up13
	var ev := {"owners": _owners(entrance), "building_id": int(entrance.id), "floor_id": int(floor.id)}
	if int(entrance.owner) != int(up.owner):
		up.reason = "Paused: this bunker is not yours."
		return
	if floor.has("raid") or not U.sector_operational(floor):
		up.reason = "Paused: secure and repair this floor."
		return
	if not U.bunker_has_power(w, entrance):
		up.reason = "Paused: restore bunker power."
		return
	if int(up.ticks) > 0:
		up.ticks = int(up.ticks) - 1
		up.reason = ""
		if int(up.ticks) > 0:
			return
	if w.sys_state.has("finds13") and String(up.phase) == "dig":   # slice 6: the new rooms may cut into a find
		up.reason = SimWorld.Finds13.struck_floor(w, entrance, floor)
		if String(up.reason) != "":
			return
	var parked: Array = floor.get("vehicles", [])
	if not parked.is_empty():   # dig end (or fit end): nothing finishes while a vehicle is parked here
		if w.tick % MOVE_EVERY == 0 or not up.has("moving"):
			up.moving = true
			var stuck := _move_off(w, entrance, floor)
			if stuck >= 0:
				up.stuck13 = stuck
			else:
				up.erase("stuck13")
		up.reason = _move_words(w, entrance, parked, int(up.get("stuck13", -1)))
		return
	up.erase("moving")
	up.erase("stuck13")
	if String(up.phase) == "dig":
		up.phase = "fit"
		up.ticks = maxi(1, int(up.total) - _dig_total(up))
		up.reason = ""
		w.emit("Network13UpgradeStage", ev.merged({"stage": "fit"}))
		return
	floor.room.full13 = String(up.type)
	floor.room.erase("up13")
	SimWorld.Network13.Command13.on_floor_done(w, entrance, floor)   # slice 4
	U._track(w, entrance)
	w.emit("Network13FloorUpgraded", ev.merged({"floor_type": String(floor.room.full13)}))   # B-142


## Sends each parked vehicle without a move order (ascending id) to the first other floor (ascending index) with a free bay,
## through the G12 bunker order the player would give, checked by its own validator.
## B-262 (orch ruling): to its own bay spot exactly (_move_spot: the bays this bunker's vehicles already ordered there, this pass's
## too, count as taken), never G12's group offset (apply_command puts a lone vehicle 1.2 tiles short, onto the lift landing);
## a floor whose free bay would stand it on the lift-landing spots is passed over.
## Returns the id of the first vehicle (not on Hold) that found no clear bay, -1 when each has one (B-326: the wait names it).
static func _move_off(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> int:
	var stuck := -1
	var parked: Array = (floor.get("vehicles", []) as Array).duplicate()
	parked.sort_custom(func(a, b): return int(a.id) < int(b.id))
	for unit in parked:
		var going := int(unit.get("uorder", {}).get("floor_id", int(floor.id)))
		if going != int(floor.id) or Floor11.waiting_for_lift(entrance, int(unit.id)):
			continue
		if SimWorld.Network13.Trips13.on_hold(unit) or unit.has("refit13"):
			continue   # s2-dbg42 (orch round24.hold): a vehicle on Hold is never moved by G13; slice 7: nor one being refitted
		var sent := false
		for dest in entrance.understrike_floors:
			if dest == floor or _free_bays(entrance, dest) <= 0:
				continue
			var spot := _move_spot(entrance, dest, unit)
			if spot == Vector2.INF or not SimWorld.Network13.Trips13._spot_clear(dest, unit, spot, w):   # s2-dbg42 (round24): hull-true, as every G13 spot
				continue
			var cmd := {"type": "understrike_order", "issuer": int(entrance.owner), "building_id": int(entrance.id),
				"floor_id": int(dest.id), "order": "move", "bunker_unit_ids": [int(unit.id)], "target_x": spot.x, "target_y": spot.y}
			if Floor11.validate_command(w, cmd) == "":
				Floor11.apply_order(w, cmd)   # dbg41: a sim order, not a player command
				unit.erase(SimWorld.Network13.Trips13.PARK_WHY)   # it is given a spot (as Trips13._park_mark); no park lock, no passenger touched
				if unit.has("uorder"):
					unit.uorder[SimWorld.Network13.Trips13.PARK_KEY] = true   # its target is the bay itself (B-262): one vehicle gets no group offset (B-311); B-304 (orch round22): checked again once it is on that floor
				sent = true
				break
		if not sent and stuck < 0:
			stuck = int(unit.id)
	return stuck


## B-262: where `unit` parks on `dest` when moved off a floor in fit-out: the centre of the first run of free bays its size needs (_held:
## parked vehicles, holds, and this bunker's vehicles already ordered to `dest`, those sent earlier in this pass too) where its hull, at any
## heading, keeps off every lift-landing spot (Trips13.on_landing: a carrier must still step off the lift), else a finished Workshop Wing's
## service bay (G12's third space) on the same terms. Vector2.INF when it has none.
static func _move_spot(entrance: Dictionary, dest: Dictionary, unit: Dictionary) -> Vector2:
	return claim_spot(entrance, dest, unit)   # B-280: read from the one table (claims), its own claim left out


## B-280 (orch ruling): where `unit` may park on `floor` now, read from the one table (claims; `skip`: its own trip's hold): the centre of
## the first free run of bays its size needs where its hull keeps off every lift-landing spot (Trips13.on_landing), else the free service
## bay on the same terms. Vector2.INF when there is none (the caller says why and waits).
static func claim_spot(entrance: Dictionary, floor: Dictionary, unit: Dictionary, skip := -1) -> Vector2:
	var size := _size(unit)
	var c := claims(floor, entrance, skip, unit)
	if c.get("own") is Vector2 and not SimWorld.Network13.Trips13.on_landing(unit, c.own, floor):
		return c.own   # it already stands in a spot of its own there
	var taken: Array = c.taken
	var points := bay_points(floor)
	if not bool(c.over):
		for b in range(0, mini(taken.size(), points.size()) - size + 1):
			if _first_run(taken.slice(b, b + size), size) != 0:
				continue
			var spot := _run_spot(points, b, size)
			if not SimWorld.Network13.Trips13.on_landing(unit, spot, floor):
				return spot
	var svc := service_spot(floor)
	if svc != Vector2.INF and not bool(c.service) and not SimWorld.Network13.Trips13.on_landing(unit, svc, floor):
		return svc
	return Vector2.INF


## A finished Workshop Wing's service bay on `floor` (G12's third space), or Vector2.INF.
static func service_spot(floor: Dictionary) -> Vector2:
	for work in floor.get("works", []):
		if String(work.kind) == "wing" and String(work.template) == "workshop" and String(work.state) == "done":
			return Vector2(Works.rect_of(work).position) + (Works.TEMPLATES.workshop.bay as Vector2)
	return Vector2.INF


const AT_SPOT := 0.75   # tiles: a parked vehicle this near the centre of a run of bays (or of the service bay) stands in it


## B-280 (orch ruling): the one table of what is taken or promised on `floor`, read by move-off, sent vehicles, home parking and arrivals:
## {taken: a bool per bay (bay_points), service: the service bay, over: a promise found no room}. Claimed in this order:
## - a vehicle parked there (any order but a drive on this floor): the run or service bay it stands in, else the bay it keeps (_assign),
##   else the first free run, else the service bay;
## - a vehicle driving there on that floor, ordered there from another floor, or riding the lift there (still on its source floor's list,
##   with that order): the run or service bay of its order target, else the first free run;
## - with no order, a vehicle in a cabin bound here (the lift sets it down here): the first free run;
## - the holds (net13_reserved, ascending trip id) but `skip`'s: the first free run each.
## `except` (a unit): its own claim is left out, but when it stands on this floor in a run of bays (or the service bay) that run is kept for it
## first (`own`, its centre); parked here off any run, the bay it keeps is its own (`own`) where it is free. Without `entrance` only this
## floor's vehicles and holds count.
static func claims(floor: Dictionary, entrance: Dictionary = {}, skip := -1, except: Dictionary = {}) -> Dictionary:
	var taken: Array = []
	taken.resize(bays(floor))
	taken.fill(false)
	var points := bay_points(floor)
	var svc := service_spot(floor)
	var out := {"taken": taken, "service": false, "over": false}
	var promised: Array = []   # [size, target] in claim order
	var kept: Dictionary = _assign(floor)[0]
	var fid := int(floor.get("id", -1))
	if not except.is_empty() and (floor.get("vehicles", []) as Array).any(func(u): return is_same(u, except)) and except.get("ufp") is Vector2:
		var mine := _run_at(points, taken, _size(except), except.ufp)
		if mine >= 0:
			_mark(taken, mine, _size(except))
			out.own = _run_spot(points, mine, _size(except))
		elif svc != Vector2.INF and (except.ufp as Vector2).distance_to(svc) <= AT_SPOT:
			out.service = true
			out.own = svc
	for unit in floor.get("vehicles", []):
		var order: Dictionary = unit.get("uorder", {})
		var driving := String(order.get("type", "")) in SimWorld.Network13.Trips13.MOVING_ORDERS and int(order.get("floor_id", fid)) == fid
		if is_same(unit, except):
			# parked here off any run (e.g. in the portal chamber): the bay it keeps is its own, as every other claim counts it, so a hold
			# or a promise never drifts onto it while it is left out
			var k := int(kept.get(int(unit.id), -1))
			var n := _size(unit)
			if not driving and not out.has("own") and k >= 0 and k + n <= taken.size() and _first_run(taken.slice(k, k + n), n) == 0:
				_mark(taken, k, n)
				out.own = _run_spot(points, k, n)
			continue
		if driving:
			promised.append([_size(unit), order.get("target")])   # driving to a spot on this floor
			continue
		var size := _size(unit)
		var at: Variant = unit.get("ufp")
		var b := _run_at(points, taken, size, at)
		if b < 0 and svc != Vector2.INF and not bool(out.service) and at is Vector2 and (at as Vector2).distance_to(svc) <= AT_SPOT:
			out.service = true
			continue
		if b < 0:
			var k := int(kept.get(int(unit.id), -1))
			if k >= 0 and k + size <= taken.size() and _first_run(taken.slice(k, k + size), size) == 0:
				b = k
		if b < 0:
			b = _first_run(taken, size)
		if b >= 0:
			_mark(taken, b, size)
		elif svc != Vector2.INF and not bool(out.service):
			out.service = true
	if not entrance.is_empty():
		var cabin: Dictionary = entrance.get("understrike_transfer", {})
		for other in entrance.understrike_floors:
			if other == floor or int(other.get("id", -2)) == fid:   # s2-dbg43: a floor looked at with one vehicle moved (Trips13._unblock) is still this floor
				continue
			for unit in other.get("vehicles", []):
				if is_same(unit, except):
					continue
				var order: Dictionary = unit.get("uorder", {})
				if int(order.get("floor_id", -1)) == fid:
					promised.append([_size(unit), order.get("target")])
				elif not unit.has("uorder") and int(cabin.get("to", -1)) == fid and (cabin.get("unit_ids", []) as Array).has(int(unit.id)):
					promised.append([_size(unit), null])
	var later: Array = []
	for p in promised:
		var size: int = p[0]
		var b := _given_run(points, taken, size, p[1])
		if b >= 0:
			_mark(taken, b, size)
		elif p[1] is Vector2 and svc != Vector2.INF and not bool(out.service) and (p[1] as Vector2).is_equal_approx(svc):
			out.service = true
		else:
			later.append(size)
	var reserved: Dictionary = floor.get("net13_reserved", {})
	var ids := reserved.keys()
	ids.sort()
	for id in ids:
		if int(id) != skip:
			later.append(int(reserved[id]))
	for n in later:
		var b := _first_run(taken, n)
		if b >= 0:
			_mark(taken, b, n)
		else:
			out.over = true
	return out


## B-280: the first bay of the free run of `size` bays whose centre is within AT_SPOT of `at` (where a parked vehicle stands), or -1.
static func _run_at(points: Array, taken: Array, size: int, at: Variant) -> int:
	if not at is Vector2:
		return -1
	for b in range(0, mini(taken.size(), points.size()) - size + 1):
		if _first_run(taken.slice(b, b + size), size) == 0 and _run_spot(points, b, size).distance_to(at) <= AT_SPOT:
			return b
	return -1


## The centre of the `size` bays from bay `b` of `points` (a 2-bay vehicle stands across both).
static func _run_spot(points: Array, b: int, size: int) -> Vector2:
	var spot := Vector2.ZERO
	for k in size:
		spot += points[b + k] as Vector2
	return spot / float(size)


## The fit-out's wait line while vehicles are still parked on its floor. B-262 (orch ruling): a carrier moved off that waits in the lift
## cabin because a parked hull covers every landing spot on its new floor says so, naming the vehicle.
## B-326 (orch round26): a vehicle on Hold is never moved off (round24): the line names it first, since only the player can end that wait; it goes on by
## itself once the vehicle is off Hold or gone. A vehicle no bay on another floor is clear for (up.stuck13, _move_off) is named too.
static func _move_words(w: SimWorld, entrance: Dictionary, parked: Array, stuck := -1) -> String:
	var hold := hold_note(parked)
	if hold != "":
		return "Waiting: %s" % hold
	if SimWorld.Retrofit13.fit_out_note(parked) != "":
		return SimWorld.Retrofit13.fit_out_note(parked)   # slice 7
	var t: Dictionary = entrance.get("understrike_transfer", {})
	if not t.is_empty() and int(t.get("ticks", 1)) == 0:
		var dest := U._floor(entrance, int(t.to))
		var Trips13 = SimWorld.Network13.Trips13
		for unit in parked:
			if not dest.is_empty() and (t.unit_ids as Array).has(int(unit.id)) and Trips13._lands_clear(w, unit) \
					and Trips13.lift_landing(dest, unit, [], w) == Vector2.INF:
				return "Waiting: the %s waits in the lift: a parked %s covers B%d's lift landing." % [
					String(Content.unit(String(unit.def)).get("name", unit.def)),
					Trips13._blocker_name([Floor11._landing(unit, "lift", dest)], Trips13._hulls(dest, unit, w), unit), Floor11.floor_index(entrance, int(dest.id)) + 1]
	for unit in parked:
		if int(unit.id) == stuck:
			return "Waiting: the %s finds no clear bay on another floor. Move a vehicle there out of the way." % _name_of(unit)
	return "Waiting: moving %d vehicle(s) off this floor." % parked.size()


## B-326: what a fit-out says about the vehicles on Hold among `parked`: the first by id, and how many more. "" with none. The Upgrade Floor card says it
## before the player pays (FreightPage13).
static func hold_note(parked: Array) -> String:
	var held: Array = parked.filter(func(v): return SimWorld.Network13.Trips13.on_hold(v))
	if held.is_empty():
		return ""
	held.sort_custom(func(a, b): return int(a.id) < int(b.id))
	if held.size() == 1:
		return "the %s is on Hold on this floor. Take it off Hold or move it." % _name_of(held[0])
	return "the %s and %d more vehicle(s) are on Hold on this floor. Take them off Hold or move them." % [_name_of(held[0]), held.size() - 1]


static func _name_of(unit: Dictionary) -> String:
	return String(Content.unit(String(unit.def)).get("name", unit.def))


# ---------------------------------------------------------------- bays, repair (D11; values from FloorTypes13)
## Arrival bays of a floor (D11): full workshop 4, full storage 0.
static func bays(floor: Dictionary) -> int:
	return bay_points(floor).size()


## Bay centres in floor tiles (D11): the FloorTypes13 row of a full floor, else G12's two bays.
static func bay_points(floor: Dictionary) -> Array:
	var full := String(floor.get("room", {}).get("full13", ""))
	if FloorTypes13.TYPES.has(full):
		return FloorTypes13.TYPES[full].bays
	return Floor11.BAYS


## B-294 (s2-dbg34): true when `unit` is parked in a repair bay of the full workshop `floor`: standing (no order driving it) with its centre
## within AT_SPOT of a run of bays it fits. Any other floor: true (G12 repairs every vehicle on a workshop floor). For Understrike's repair tick.
static func in_repair_bay(floor: Dictionary, unit: Dictionary) -> bool:
	if String(floor.get("room", {}).get("full13", "")) != "workshop":
		return true
	if not unit.has("ufp") or SimWorld.Network13.Trips13._moving(unit):
		return false
	var points := bay_points(floor)
	var size := _size(unit)
	for b in range(0, points.size() - size + 1):
		if _run_spot(points, b, size).distance_to(unit.ufp) <= AT_SPOT:
			return true
	return false


## Repair rate in percent (D11): REPAIR_FULL on a full workshop that is switched on; 100 otherwise.
static func repair_mult(floor: Dictionary) -> int:
	var room: Dictionary = floor.get("room", {})
	if String(room.get("full13", "")) == "workshop" and not Stock13.floor_off(room):
		return REPAIR_FULL
	return 100


## Bays a vehicle takes (G12 understrike_bays, default 1).
static func _size(unit: Dictionary) -> int:
	return maxi(1, int(Content.unit(String(unit.get("def", ""))).get("understrike_bays", 1)))


## The first bay of `size` adjacent free bays in `taken`, or -1 (w2: 1+2, 2+3, 3+4; never a split).
static func _first_run(taken: Array, size: int) -> int:
	for b in range(0, taken.size() - size + 1):
		var free := true
		for k in size:
			free = free and not bool(taken[b + k])
		if free:
			return b
	return -1


static func _mark(taken: Array, b: int, size: int) -> void:
	for k in size:
		taken[b + k] = true


## Which bay each parked vehicle of a full floor stands in: {unit id: first bay (0-based)}. A vehicle keeps the bay it has
## (room.bays13); a new one takes the first run of adjacent free bays its size needs, in the order the vehicles parked.
## One that finds none (the Workshop Wing's service bay, G12) has no entry. Pure: sync_bays writes it.
static func _assign(floor: Dictionary) -> Array:
	var taken: Array = []
	taken.resize(bays(floor))
	taken.fill(false)
	var stored: Dictionary = floor.get("room", {}).get("bays13", {})
	var out := {}
	var parked: Array = floor.get("vehicles", [])
	for unit in parked:
		var b := int(stored.get(int(unit.id), -1))
		var size := _size(unit)
		if b >= 0 and b + size <= taken.size() and _first_run(taken.slice(b, b + size), size) == 0:
			_mark(taken, b, size)
			out[int(unit.id)] = b
	for unit in parked:
		if out.has(int(unit.id)):
			continue
		var b := _first_run(taken, _size(unit))
		if b >= 0:
			_mark(taken, b, _size(unit))
			out[int(unit.id)] = b
	return [out, taken]


## FullFloor13.tick, each full workshop: writes room.bays13 (absent when empty).
static func sync_bays(floor: Dictionary) -> void:
	var room: Dictionary = floor.get("room", {})
	var got: Dictionary = _assign(floor)[0]
	if got.is_empty() or bays(floor) == 0:
		room.erase("bays13")
	elif room.get("bays13", {}) != got:
		room.bays13 = got


## The first bay (0-based) a parked vehicle stands in, or -1.
static func bay_of(floor: Dictionary, unit: Dictionary) -> int:
	return int(_assign(floor)[0].get(int(unit.get("id", -1)), -1))


## Where a parked vehicle stands: the centre of its bays (a 2-bay vehicle across both), else the G12 point.
static func bay_spot(floor: Dictionary, unit: Dictionary) -> Vector2:
	var b := bay_of(floor, unit)
	var points := bay_points(floor)
	if b < 0 or points.is_empty():
		return Floor11.lift_at(floor)
	var size := _size(unit)
	var sum := Vector2.ZERO
	for k in size:
		sum += points[b + k] as Vector2
	return sum / float(size)


## True when a vehicle of `size` bays can come onto this floor now (validators: a full floor's adjacent bays, w2). Bays held
## for arrivals (net13_reserved) and, with the entrance given, vehicles of this bunker already ordered here count as taken.
## A floor without room.full13: G12's count, bays_used + reserved + size <= arrival_bays (U3-39 last clause).
## `skip`: a trip whose own hold (net13_reserved) counts as free (Trips13._pick_bay gives it up first).
static func fits(floor: Dictionary, size: int, entrance: Dictionary = {}, skip := -1) -> bool:
	if not floor.get("room", {}).has("full13"):
		return U.bays_used(floor) + Floor11.reserved_bays(floor) - int(floor.get("net13_reserved", {}).get(skip, 0)) + size \
			<= Floor11.arrival_bays(floor)
	var taken: Array = _held(floor, entrance, skip)
	if taken.is_empty() and bays(floor) > 0:
		return false
	return _first_run(taken, size) >= 0


## The bays of a full floor taken or promised (claims, B-280: parked vehicles, vehicles driving or ordered here, the holds but `skip`'s).
## [] when a promise finds no run (the floor is over full).
static func _held(floor: Dictionary, entrance: Dictionary, skip: int) -> Array:
	var c := claims(floor, entrance, skip)
	return [] if bool(c.over) else c.taken


## B-269: the first bay of the free run of `size` bays whose centre is `target` (where _move_off sent a vehicle), or -1.
static func _given_run(points: Array, taken: Array, size: int, target: Variant) -> int:
	if not target is Vector2:
		return -1
	for b in range(0, mini(taken.size(), points.size()) - size + 1):
		if _first_run(taken.slice(b, b + size), size) == 0 and _run_spot(points, b, size).is_equal_approx(target):
			return b
	return -1


## The lift's unloading check (understrike11 lift arrival): G12 counts one bay a unit; a full floor fits each unit's bays in turn.
static func fits_units(floor: Dictionary, units: Array) -> bool:
	if not floor.get("room", {}).has("full13"):
		return fits(floor, units.size())
	var taken: Array = _held(floor, {}, -1)
	if taken.is_empty():
		return units.is_empty()
	for unit in units:
		var b := _first_run(taken, _size(unit))
		if b < 0:
			return false
		_mark(taken, b, _size(unit))
	return true


## The most bays a vehicle can take on this floor now (Network13.bay_refusal): G12's free count without full13, else the longest
## run of adjacent free bays after the holds, less `taken_here` bays earlier orders of the same press hold.
static func best_run(floor: Dictionary, taken_here := 0) -> int:
	if not floor.get("room", {}).has("full13"):
		return Floor11.arrival_free(floor) - taken_here
	var taken: Array = _held(floor, {}, -1)
	if taken_here > 0 and not taken.is_empty():
		var b := _first_run(taken, taken_here)
		if b < 0:
			return 0
		_mark(taken, b, taken_here)
	var best := 0
	var run := 0
	for t in taken:
		run = 0 if bool(t) else run + 1
		best = maxi(best, run)
	return best


## A damaged vehicle on its way to this bunker (D7 send, D11): the floor it should be held on, a workshop with room first.
## {} = no workshop has room (the caller's own order applies, and queue_for_repair puts it in line).
static func repair_target(entrance: Dictionary, unit: Dictionary) -> Dictionary:
	if unit.is_empty() or not SimWorld.Network13.BorerParts13.hurt(unit):   # hull, or a borer's parts
		return {}
	return repair_floor(entrance, unit)


## The D11 queue after a send: a damaged vehicle held anywhere but a workshop joins the nearest full workshop's queue.
static func queue_for_repair(w: SimWorld, entrance: Dictionary, held_floor: Dictionary, unit: Dictionary) -> void:
	if unit.is_empty() or not SimWorld.Network13.BorerParts13.hurt(unit) or held_floor.get("room", {}).get("type") == "workshop":
		return
	var shop := queue_floor(entrance)
	if not shop.is_empty():
		queue_repair(w, entrance, shop, unit)


## Where a damaged vehicle of this bunker goes for repair (D11): the first full workshop (ascending index) with free bays for
## it, else the first small workshop with room, else {} (the caller's R11 order).
static func repair_floor(entrance: Dictionary, unit: Dictionary) -> Dictionary:
	for want_full in [true, false]:
		for floor in entrance.get("understrike_floors", []):
			var room: Dictionary = floor.get("room", {})
			if room.get("type") != "workshop" or int(room.get("remaining_ticks", 0)) > 0 or room.has("up13") \
					or room.has("full13") != want_full or Stock13.floor_off(room) or not U.sector_operational(floor):
				continue
			if (floor.get("vehicles", []) as Array).has(unit):
				return floor
			if fits(floor, _size(unit), entrance):
				return floor
	return {}


## The full workshop whose queue a vehicle joins when every workshop bay is taken (nearest index), or {}.
static func queue_floor(entrance: Dictionary) -> Dictionary:
	for floor in entrance.get("understrike_floors", []):
		if String(floor.get("room", {}).get("full13", "")) == "workshop":
			return floor
	return {}


## Puts a vehicle in this full workshop's repair queue (room.queue13, w6). Returns how many are ahead of it, or -1 (not a
## full workshop, already parked here or queued). Network13RepairQueued says so once.
static func queue_repair(w: SimWorld, entrance: Dictionary, floor: Dictionary, unit: Dictionary) -> int:
	var room: Dictionary = floor.get("room", {})
	if String(room.get("full13", "")) != "workshop" or unit.is_empty() or (floor.get("vehicles", []) as Array).has(unit):
		return -1
	var q: Array = room.get("queue13", [])
	if q.has(int(unit.id)):
		return -1
	q.append(int(unit.id))
	room.queue13 = q
	var ahead := q.size() - 1
	w.emit("Network13RepairQueued", {"owners": _owners(entrance), "building_id": int(entrance.id), "unit_id": int(unit.id), "ahead": ahead})
	return ahead


## The card line of a queued vehicle (QUEUE_TEXT), or "".
static func queue_text(floor: Dictionary, unit_id: int) -> String:
	var q: Array = floor.get("room", {}).get("queue13", [])
	var i := q.find(unit_id)
	return QUEUE_TEXT % i if i >= 0 else ""


## A queued vehicle still exists: in this bunker, on the surface or in a network trip.
static func _exists(w: SimWorld, entrance: Dictionary, id: int) -> bool:
	if w.entities.has(id) or not Floor11.find_unit(entrance, id).is_empty():
		return true
	var trips: Dictionary = w.sys_state.get("network13", {}).get("trips", {})
	for tid in trips:   # unit_id from the send on (trip.unit is filled only in the link)
		if int(trips[tid].get("unit_id", trips[tid].get("unit", {}).get("id", -1))) == id:
			return true
	return false


## The repair queue of a full workshop: vehicles that are gone or already here leave it; the first queued vehicle parked
## in this bunker moves in (G12 lift order, checked by its own validator) as soon as its bays are free.
static func _tick_queue(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> void:
	var room: Dictionary = floor.room
	if not room.has("queue13"):
		return
	var q: Array = []
	for id in room.queue13:
		var unit := Floor11.find_unit(entrance, int(id))
		if _exists(w, entrance, int(id)) and not (floor.get("vehicles", []) as Array).has(unit) and not q.has(int(id)):
			q.append(int(id))
	for i in q.size():
		var unit := Floor11.find_unit(entrance, int(q[i]))
		if unit.is_empty() or Floor11.waiting_for_lift(entrance, int(unit.id)) or SimWorld.Network13.Trips13.on_hold(unit) or unit.has("refit13"):   # slice 7
			continue
		if not fits(floor, _size(unit), entrance) or not U.sector_operational(floor):
			break
		var spot := line_spot(w, entrance, floor, unit)
		if spot == Vector2.INF:
			break   # s2-dbg42 (round24): hull-true, as every G13 spot; it keeps its place in the queue and is tried again
		var cmd := {"type": "understrike_order", "issuer": int(entrance.owner), "building_id": int(entrance.id),
			"floor_id": int(floor.id), "order": "move", "bunker_unit_ids": [int(unit.id)], "target_x": spot.x, "target_y": spot.y}
		if Floor11.validate_command(w, cmd) == "":
			Floor11.apply_order(w, cmd)   # dbg41: a sim order, not a player command
			unit.erase(SimWorld.Network13.Trips13.PARK_WHY)   # it is given a spot (as Trips13._park_mark); no park lock, no passenger touched
			if unit.has("uorder"):
				unit.uorder[SimWorld.Network13.Trips13.PARK_KEY] = true   # its target is the bay itself (B-307): one vehicle gets no group offset (B-311); B-304 (orch round22): checked again once it is on that floor
			q.remove_at(i)
		break
	if q.is_empty():
		room.erase("queue13")
	elif q != room.queue13:
		room.queue13 = q


## Slice 7: the bays of this full workshop where `unit` really fits now (hull-true), or Vector2.INF. First the one _free_spot names. A parked vehicle may stand
## in other bays than the ones it keeps (bays13), so then every run that nobody stands in or is promised (claims). When hulls shut them all, a vehicle lying
## across its bays turns into them (_straighten). Before this, one such vehicle shut the repair line for ever while bays were free. The first run is looked at
## every tick, the others every LINE_LOOK ticks: a look at a run costs the search for the way there.
static func line_spot(w: SimWorld, entrance: Dictionary, floor: Dictionary, unit: Dictionary) -> Vector2:
	var size := _size(unit)
	var points := bay_points(floor)
	var c := claims(floor, entrance, -1, unit)
	var here: bool = (floor.get("vehicles", []) as Array).any(func(v): return is_same(v, unit))
	var spots: Array = [c.own] if c.has("own") else ([] if here else [_free_spot(floor, size, entrance)])
	if not spots.is_empty() and SimWorld.Network13.Trips13._spot_clear(floor, unit, spots[0], w):
		return spots[0]
	if w.tick % LINE_LOOK != 0 or bool(c.over):
		return Vector2.INF
	var runs: Array = [c.own] if c.has("own") else []   # those nobody else has
	for b in range(0, points.size() - size + 1):
		if _first_run((c.taken as Array).slice(b, b + size), size) == 0:
			runs.append(_run_spot(points, b, size))
	for spot in runs:
		if not spots.has(spot) and SimWorld.Network13.Trips13._spot_clear(floor, unit, spot, w):
			return spot
	for spot in runs:
		if _straighten(w, floor, unit, spot):
			return spot
	return Vector2.INF


## Turns the vehicles that stand still in bays of `floor`, but not straight, on the spot, where that clears `spot` for `unit`; else nothing changes. Never one on
## Hold or one being refitted, and only where the turned hull touches no other.
static func _straighten(w: SimWorld, floor: Dictionary, unit: Dictionary, spot: Vector2) -> bool:
	var Trips13 = SimWorld.Network13.Trips13
	var turned: Array = []
	for v in Trips13._hulls(floor, unit, w):
		if not (v.get("uorder", {}) as Dictionary).is_empty() or v.has("understrike_march") or v.has("refit13") or not in_repair_bay(floor, v) or not v.has("ufacing"):
			continue
		if absf(sin(float(v.ufacing))) < 0.99 and Trips13._spot_clear(floor, v, v.ufp, w, BAY_FACING):
			turned.append([v, v.ufacing])
			v.ufacing = BAY_FACING
	if not turned.is_empty() and Trips13._spot_clear(floor, unit, spot, w):
		return true
	for t in turned:
		t[0].ufacing = t[1]
	return false


const LINE_LOOK := 10   # ticks, as Retrofit13.LOOK, whose looks fall on the same ticks
const BAY_FACING := -PI * 0.5   # nose in, as a vehicle that comes from the lane stands in its bay


## The centre of the bays a vehicle of `size` would take next on this floor.
static func _free_spot(floor: Dictionary, size: int, entrance: Dictionary) -> Vector2:
	var taken: Array = _assign(floor)[1]
	var points := bay_points(floor)
	var b := _first_run(taken, size)
	if b < 0 or points.is_empty():
		return Floor11.lift_at(floor)
	var sum := Vector2.ZERO
	for k in size:
		sum += points[b + k] as Vector2
	return sum / float(size)


## Floor11's blocked-cell hook (art2.blockers): the hall type whose props stand on this floor, a full floor's type or the
## type being fitted out; "" keeps G12's BLOCKERS (no full13, G13 off, a small module, the dig phase).
static func hall_type(floor: Dictionary) -> String:
	var room: Dictionary = floor.get("room", {})
	if room.has("full13"):
		return String(room.full13)
	if String(room.get("up13", {}).get("phase", "")) == "fit":
		return String(room.up13.get("type", ""))
	return ""


## The foot-only walkway a full floor type keeps open beside the main stairs (FloorTypes13.stair_aisle; s2-int).
static func stair_aisle(type: String) -> Array:
	return FloorTypes13.stair_aisle(type)


## The blocked hall cells of a full floor type (FloorTypes13.closed_cells: the ART2 manifest's "blocked" and the wash bay).
static func hall_blocked(type: String) -> Array:
	return FloorTypes13.closed_cells(type)


# ---------------------------------------------------------------- look (D10), stages
## "emergency" (raid, held, damaged: no fire state exists in the bunker sim) | "shutdown" (switched off, or no power when
## the bunker is given) | "running". Emergency wins. Pure; the view reads it.
static func look_state(floor: Dictionary, w: SimWorld = null, entrance: Dictionary = {}) -> String:
	if floor.has("raid") or floor.has("occupied_by") or int(floor.get("repair_ticks", 0)) > 0 or SimWorld.Network13.Command13.locked_down(w, entrance, floor):
		return "emergency"
	if Stock13.floor_off(floor.get("room", {})):
		return "shutdown"
	if w != null and not entrance.is_empty() and not U.bunker_has_power(w, entrance):
		return "shutdown"
	return "running"


## Upgrade stage index for the drawing (D8/D10): -1 not upgrading, 0 dig, 1 fit.
static func stage(floor: Dictionary) -> int:
	match stage_name(floor):
		"dig":
			return 0
		"fit":
			return 1
	return -1


## "" | "dig" | "fit" (D10).
static func stage_name(floor: Dictionary) -> String:
	return String(floor.get("room", {}).get("up13", {}).get("phase", ""))


## Upgrade progress in percent of the whole order: 0 when not upgrading.
static func progress(floor: Dictionary) -> int:
	var up: Dictionary = floor.get("room", {}).get("up13", {})
	if up.is_empty():
		return 0
	var total := maxi(1, int(up.total))
	var done := _dig_total(up) - int(up.ticks)
	if String(up.phase) == "fit":
		done = total - int(up.ticks)
	return clampi(done * 100 / total, 0, 100)


## Understrike11 excavation hook (G13 on): a new floor was dug at `depth`. With a full Storage online in this bunker:
## SALVAGE_FULL_PER_DEPTH x depth salvage plus max(1, depth / RARE_DEPTH_DIV) rare metals, to the ledger and into this
## bunker's Storage as far as it fits (the rest stays in the surface pool). Otherwise G12's recovery (Stock13.floor_dug).
static func on_floor_dug(w: SimWorld, entrance: Dictionary, depth: int) -> void:
	if not Stock13.staged(w, entrance):
		Stock13.floor_dug(w, entrance, depth)
		return
	var gain := {"salvage": SALVAGE_FULL_PER_DEPTH * depth, "rare_metals": maxi(1, depth / RARE_DEPTH_DIV)}
	w.credit(int(entrance.owner), gain, "understrike_excavation_recovery")
	for key in ["salvage", "rare_metals"]:
		Stock13.put(w, entrance, key, int(gain[key]))
