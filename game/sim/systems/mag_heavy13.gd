extends RefCounted
## G13 slice 9 LOG-05f, the heavy strip of the maglev terminal (job S5): heavy lift, heavy train, gantry, transporter (SPMT) and big launch tube. The strip is the module "heavy":
## hp, switch, power and damage are T.mods.heavy (MagModules13), its machines are here.
##   T.heavy H {why, pads {"lift" | "ship": [x, y] middle tile, [] none}, calls {unit id: {st "wait" | "go" | "there", why}} (still above, on their way), go {unit id: "up" | "spmt"} (below, with an order),
##     trough {st "idle" | "in" | "stand" | "out", t, total, load, why, who}   gantry {st "idle" | "lift", ...}   tube {st "idle" | "wait" | "up" | "top", ..., book, end}
##     spmt {st "idle" | "drive" | "hand", ..., at, to ("lift" | "gantry" | "tube"), do}   lift {at 0 below | 1 surface, t (ticks above the strip), total, load, why, who}}
##   load: the whole unit or {}. A unit is in ONE place: w.entities or one load.   who: the unit this machine is kept for while it comes, -1 nobody.
## The Juggernaut: heavy lift down, stands on its deck (or, by order, on the transporter), heavy lift up.
## The Anvil: lands on the launch pad, the heavy train brings it in by the portal, the gantry sets it on the transporter, that drives it to the big tube, the tube brings it to the same pad.
## Nobody waits in a circle: a ship comes in to land only when the train is free for it, so it always leaves the pad again; of two that would change places the second order is refused.
## Service at rest: an Anvil as on its own pad (hull, fuel, ammunition, missiles), from this bunker's stock. A Juggernaut gets fuel and shells: only its R&D Hangar repairs it (JUG-03).
## Orders maglev13_heavy {act, unit_id}: auto (down, or up again), lift (Juggernaut down or up), gantry (Anvil down), tube (Anvil up), spmt (Juggernaut from the lift to the transporter), stay (called off).
## Events (with owners): Mag13Heavy {act "taken" | "down" | "transporter" | "surface" | "called_off", unit_id, reason}. Times: C9.HEAVY, PROVISIONAL.

const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const C4 = preload("res://sim/systems/content13_s4.gd")
const C9 = preload("res://sim/systems/content13_s9.gd")
const Strike13 = preload("res://sim/systems/strike13.gd")
const HotState = preload("res://sim/hot_state.gd")
const Plan = preload("res://sim/systems/air_plan13.gd")

const NOT_VALID := "This order is not valid."
const NOT_BUILT := "Build the heavy strip first."
const ONE_BUNKER := "The Serpent Line runs inside one bunker only."
const CHOOSE := "Choose an Anvil or a Juggernaut of yours that stands in the open."
const TUBE_SHUT := "The launch tube is shut."
const NO_WING := "The air wing is not on in this match."
const COMING := "It is on its way already."
const R_PAD := {"lift": "Waiting: units are standing on the pad of the heavy lift.", "ship": "Waiting: units are standing on the launch pad."}
const NO_PAD := {"lift": "There is no open ground near the entrance for the pad of the heavy lift.", "ship": "There is no open ground near the entrance for the launch pad."}
const ACTS := ["auto", "lift", "gantry", "tube", "spmt", "stay"]
const STATIONS := ["trough", "gantry", "spmt", "lift", "tube"]
const ASK := 10          # ticks between two looks at a blocked place
const LOOK := 100        # ticks between two looks at the ground of the pads
const KEY := "hvy13"     # in the order of a Juggernaut and in the job of an Anvil that is on its way to a pad: the bunker


static func _mag() -> GDScript:
	return SimWorld.Network13.Maglev13


static func _mods() -> GDScript:
	return SimWorld.Network13.Maglev13.MagModules13


static func _tube() -> GDScript:
	return SimWorld.Network13.AirTube13


static func _sorted(d: Dictionary) -> Array:
	var ids := d.keys()
	ids.sort()
	return ids


static func _name(unit: Dictionary) -> String:
	return SimWorld.Network13.Rail13.unit_name(unit)


static func _ship(unit: Dictionary) -> bool:
	return SimWorld.Anvil13.is_ship(unit.def)


static func _emit(w: SimWorld, T: Dictionary, act: String, id: int, reason := "") -> void:
	w.emit("Mag13Heavy", {"owners": [int(T.owner)], "building_id": int(T.bunker), "floor_id": int(T.floor_id), "act": act, "unit_id": id, "reason": reason})


# ---------------------------------------------------------------- the strip is built
## MagModules13.finish.
static func built(w: SimWorld, T: Dictionary) -> void:
	var deck := _rise(w, T)
	T.heavy = {"why": "", "pads": {"lift": [], "ship": []}, "calls": {}, "go": {},
		"trough": {"st": "idle", "t": 0, "total": 0, "load": {}, "why": "", "who": -1}, "gantry": {"st": "idle", "t": 0, "total": 0, "load": {}, "why": ""},
		"spmt": {"st": "idle", "t": 0, "total": 0, "load": {}, "why": "", "at": "gantry", "to": "", "do": ""},
		"lift": {"at": 1, "t": deck, "total": deck, "load": {}, "why": "", "who": -1}, "tube": {"st": "idle", "t": 0, "total": 0, "load": {}, "why": "", "book": -1, "end": -1}}
	_look_pads(w, T, T.heavy)
	_tube().add_lane(w, int(T.bunker), _mods().BIG, "big launch tube")


static func _rise(w: SimWorld, T: Dictionary) -> int:
	return C4.LIFT_FLOOR_TICKS * (Floor11.floor_index(w.entities[int(T.bunker)], int(T.floor_id)) + 1)


## 5 x 5 tiles of open ground. Only what stays there counts: units that stand on it are asked for in every ride.
static func _ground(w: SimWorld, c: Vector2i) -> bool:
	for y in range(-2, 3):
		for x in range(-2, 3):
			var q := c + Vector2i(x, y)
			if not w.in_bounds(q) or SimWorld.Construction.building_at_cell(w, q) or not SimWorld.Movement.is_passable(w, q, "vehicle") \
					or SimWorld.Air.NO_LAND_TERRAIN.has(w.terrain_at(q)):
				return false
	return true


## The nearest open ground round the entrance, ring by ring; the two pads never overlap. A pad that is built over moves. True when one moved.
static func _look_pads(w: SimWorld, T: Dictionary, H: Dictionary) -> bool:
	var moved := false
	var entrance: Dictionary = w.entities[int(T.bunker)]
	var mid: Vector2i = entrance.cell + Vector2i.ONE * (int(entrance.size) / 2)
	for key in ["lift", "ship"]:
		var pad: Array = H.pads[key]
		if not pad.is_empty() and _ground(w, Vector2i(int(pad[0]), int(pad[1]))):
			continue
		var other: Array = H.pads["ship" if key == "lift" else "lift"]
		var found: Array = []
		for r in range(int(entrance.size) / 2 + 4, int(C9.HEAVY.pad_far) + 1):
			for y in range(-r, r + 1):
				for x in range(-r, r + 1):
					if not found.is_empty() or maxi(absi(x), absi(y)) != r:
						continue
					var c := mid + Vector2i(x, y)
					if (other.is_empty() or maxi(absi(c.x - int(other[0])), absi(c.y - int(other[1]))) >= 6) and _ground(w, c):
						found = [c.x, c.y]
			if not found.is_empty():
				break
		moved = moved or found != pad
		H.pads[key] = found
	return moved


static func pad_pos(H: Dictionary, key: String) -> Vector2:
	return Vector2(float(H.pads[key][0]) + 0.5, float(H.pads[key][1]) + 0.5)


## "" or why nothing may open under this pad now: anybody who stands there, own, allied or enemy.
static func _pad_why(w: SimWorld, H: Dictionary, key: String, skip: Array = []) -> String:
	if (H.pads[key] as Array).is_empty():
		return NO_PAD[key]
	return R_PAD[key] if SimWorld.Anvil13._crowded(w, pad_pos(H, key), 2.0, skip) else ""


# ---------------------------------------------------------------- who is where
## The machine of this strip that has unit `id`, "" = none.
static func place_of(H: Dictionary, id: int) -> String:
	for key in STATIONS:
		if not H.is_empty() and int(H[key].load.get("id", -1)) == id:
			return key
	return ""


## The bunker in whose heavy strip unit `id` is, -1 = in none. Anvil13 asks it before it writes a ship off.
static func bunker_of(w: SimWorld, id: int) -> int:
	if id >= 0:
		for b in w.sys_state.get("maglev13", {}).get("terminals", {}):
			if place_of(w.sys_state.maglev13.terminals[b].heavy, id) != "":
				return int(b)
	return -1


## World._common_validate, an order to nobody else: "" or where this big machine of side `fid` is, and how it comes up again.
static func below_words(w: SimWorld, fid: int, ids: Array) -> String:
	if not _mag().on(w):
		return ""
	for id in ids:
		var b := bunker_of(w, int(id)) if typeof(id) in [TYPE_INT, TYPE_FLOAT] else -1
		if b >= 0 and int(_mag().terminal(w, b).owner) == fid:
			var H: Dictionary = _mag().terminal(w, b).heavy
			return "The %s is below, on the heavy strip of %s: bring it up first." % [_name(H[place_of(H, int(id))].load), SimWorld.Network13.Rail13.name_of(w, b)]
	return ""


## Units on the strip: Maglev13.units_in counts them from here.
static func units_in(T: Dictionary) -> Array:
	return [] if T.heavy.is_empty() else STATIONS.map(func(k): return T.heavy[k].load).filter(func(u): return not u.is_empty())


## The module draws for the whole strip (MagModules13.power_rows): its machines ask for nothing more.
static func power_rows(_w: SimWorld, _T: Dictionary) -> Array:
	return []


static func _find(w: SimWorld, fid: int, id: int) -> Dictionary:
	var e = w.entities.get(id)
	return e if e != null and String(e.kind) == "unit" and int(e.owner) == fid and (_ship(e) or e.def == SimWorld.Jugg13.UNIT) and not e.has("garrisoned_in") else {}


# ---------------------------------------------------------------- orders
## maglev13_heavy on this terminal; everything common is checked already.
static func command_error(w: SimWorld, cmd: Dictionary, T: Dictionary) -> String:
	var act := String(cmd.act)
	if not ACTS.has(act) or cmd.has("unit_id") and not _mods()._whole(cmd.unit_id):
		return NOT_VALID
	if not SimWorld.Anvil13.on(w) or not SimWorld.Jugg13.on(w):
		return Strike13.NOT_ON
	if not _mods()._ours(w, T):
		return _mods().NOT_YOURS
	if T.heavy.is_empty():
		return NOT_BUILT
	if not cmd.has("unit_id"):
		return "Choose an Anvil or a Juggernaut."
	var H: Dictionary = T.heavy
	var id := int(cmd.unit_id)
	var at := place_of(H, id)
	var unit: Dictionary = H[at].load if at != "" else _find(w, int(cmd.issuer), id)
	if unit.is_empty():
		var other := bunker_of(w, id)
		return ONE_BUNKER if other >= 0 and int(_mag().terminal(w, other).owner) == int(cmd.issuer) else CHOOSE
	if act == "stay":
		return _stay_error(H, id, at)
	var why: String = _mods().module_error(w, T, "heavy")
	if why != "":
		return why
	why = _act_error(_ship(unit), act, at)
	if why != "":
		return why
	if act == "spmt":
		return _spmt_error(H, id)
	return _down_error(w, H, unit) if at == "" else _up_error(w, H, unit, at)


## Whether this machine is one for this craft, and for where it is.
static func _act_error(ship: bool, act: String, at: String) -> String:
	match act:
		"lift":
			return "The Anvil comes up by the launch tube: the heavy lift is for the Juggernaut." if ship else ""
		"tube":
			if not ship:
				return "The Juggernaut goes by the heavy lift: the launch tube is for the Anvil."
			return "It is above already: the heavy train brings it below." if at == "" else ""
		"gantry":
			if not ship:
				return "The Juggernaut goes by the heavy lift: the gantry is for the Anvil."
			return "" if at == "" else COMING if at in ["trough", "gantry"] else "It is off the train already."
		"spmt":
			if at == "":
				return "Take it below first."
			if at == "spmt":
				return "It stands on the transporter already."
			return COMING if ship else ""
	return ""


static func _stay_error(H: Dictionary, id: int, at: String) -> String:
	if at == "":
		return "" if H.calls.has(id) else "There is nothing to call off."
	if at == "tube":
		return "It is in the launch tube already."
	if String(H.spmt.st) == "hand" and (at == "spmt" or at == "lift" and String(H.spmt.do) == "from_lift"):
		return "It is being moved right now."
	return "" if H.go.has(id) else "There is nothing to call off."


static func _down_error(w: SimWorld, H: Dictionary, e: Dictionary) -> String:
	if H.calls.has(int(e.id)):
		return COMING
	if _ship(e):
		var a: Dictionary = e.anvil13
		if not _tube().on(w):
			return NO_WING
		if SimWorld.Env12.storm(w):
			return SimWorld.Anvil13.R_STORM
		if SimWorld.Anvil13.load_of(e) != null:
			return "Set the load down first."
		if a.ph in SimWorld.Anvil13.LOW:
			return "It is working over a vehicle: wait until it hangs free."
		return NO_PAD.ship if (H.pads.ship as Array).is_empty() else ""
	if float(e.comp.get("mobility", 100)) <= 0.0:
		return "It cannot walk: have an Anvil Dropship carry it."
	if e.get("jugg13", {}).has("cr"):
		return "An Anvil is about to lift it."
	if (H.pads.lift as Array).is_empty():
		return NO_PAD.lift
	var there: Dictionary = H.lift.load
	return "" if there.is_empty() or H.go.has(int(there.id)) else "Another Juggernaut stands on the heavy lift: send it up, or onto the transporter, first."


static func _up_error(w: SimWorld, H: Dictionary, unit: Dictionary, at: String) -> String:
	if String(H.go.get(int(unit.id), "")) == "up" or at == "tube":
		return "It is on its way up already."
	var key := "ship" if _ship(unit) else "lift"
	if (H.pads[key] as Array).is_empty():
		return NO_PAD[key]
	if key == "ship":
		if not _tube().on(w):
			return NO_WING
		var on: Dictionary = H.spmt.load
		return "The %s stands on the transporter: send it up first." % _name(on) if at == "trough" and not on.is_empty() and not H.go.has(int(on.id)) else ""
	if at == "spmt":
		var on: Dictionary = H.lift.load
		if int(H.lift.who) >= 0 or not on.is_empty() and String(H.go.get(int(on.id), "")) != "up":
			return "Another Juggernaut has the heavy lift: send it up first."
	elif String(H.spmt.st) == "hand":
		return "It is being moved right now."
	return ""


## From the lift onto the transporter. Whoever is on it, or comes to it, has it: two never wait for each other's place.
static func _spmt_error(H: Dictionary, id: int) -> String:
	if H.go.has(id):
		return COMING
	for key in ["spmt", "gantry", "trough"]:
		if not (H[key].load as Dictionary).is_empty():
			return "The %s has the transporter: send it up first." % _name(H[key].load)
	return ""


static func command(w: SimWorld, cmd: Dictionary, T: Dictionary) -> void:
	var H: Dictionary = T.heavy
	var id := int(cmd.unit_id)
	var at := place_of(H, id)
	if String(cmd.act) == "stay":
		if at == "":
			_call_off(w, T, id, "Called off.")
		else:
			H.go.erase(id)
	elif at != "":
		H.go[id] = "spmt" if String(cmd.act) == "spmt" else "up"
	else:
		var e: Dictionary = w.entities[id]
		H.calls[id] = {"st": "wait", "why": ""}
		if _ship(e):
			SimWorld.Anvil13.wait_for(w, e, int(T.bunker))
		else:
			SimWorld.Jugg13.wait_for(w, e, {"type": "hold", KEY: int(T.bunker)})


# ---------------------------------------------------------------- tick
## Maglev13.tick, each terminal, after its modules.
static func step(w: SimWorld, T: Dictionary) -> void:
	var H: Dictionary = T.heavy
	if H.is_empty():
		return
	H.why = String(T.mods.heavy.why)
	if (w.tick + int(T.bunker)) % LOOK == 0 and _look_pads(w, T, H):
		for id in H.calls:   # its pad is somewhere else now: it sets out anew
			H.calls[id].st = "wait"
	_tick_calls(w, T, H)
	if H.why != "":   # everything stands where it is; what hangs in the tube is let down again
		_let_down(w, T, H.tube)
		return
	_tick_tube(w, T, H)
	_tick_spmt(w, T, H)
	_tick_gantry(w, T, H)
	_tick_trough(w, T, H)
	_tick_lift(w, T, H)
	if w.tick % int(SimWorld.Anvil13.rule().service.every_ticks) == 0:
		if String(H.spmt.st) == "idle" and not (H.spmt.load as Dictionary).is_empty():
			_serve(w, T, H.spmt)
		if int(H.lift.t) == 0 and not (H.lift.load as Dictionary).is_empty():
			_serve(w, T, H.lift)


static func _count(S: Dictionary) -> bool:
	S.t = maxi(0, int(S.t) - 1)
	return int(S.t) == 0


static func _run(S: Dictionary, st: String, ticks: int) -> void:
	S.st = st
	S.t = ticks
	S.total = ticks
	S.why = ""


# ---------------------------------------------------------------- those who come from above
static func _tick_calls(w: SimWorld, T: Dictionary, H: Dictionary) -> void:
	for id in _sorted(H.calls):
		var c: Dictionary = H.calls[id]
		var e = w.entities.get(id)
		var why: String = "It is gone." if e == null or int(e.owner) != int(T.owner) else _mods().NOT_YOURS if not _mods()._ours(w, T) else ""
		if why == "":
			why = _ship_gone(H, T, e, c) if _ship(e) else _jugg_gone(H, T, e, c)
		if why != "":
			_call_off(w, T, int(id), why)
		elif H.why != "":
			c.why = H.why
		elif _ship(e):
			_ship_comes(w, T, H, e, c)
		else:
			_jugg_comes(w, T, H, e, c)


static func _near(H: Dictionary, key: String, e: Dictionary) -> bool:
	return not (H.pads[key] as Array).is_empty() and Vector2(e.pos).distance_to(pad_pos(H, key)) <= float(C9.HEAVY.near)


## "" while the ship still comes: any other order takes the mark off it (Anvil13).
static func _ship_gone(H: Dictionary, T: Dictionary, e: Dictionary, c: Dictionary) -> String:
	var a: Dictionary = e.anvil13
	if int(a.get("hv", -1)) != int(T.bunker):
		return "It has other orders."
	if a.has("job"):
		return "" if SimWorld.Anvil13._links(a).any(func(j): return j.has(KEY)) else "It has other orders."
	return "" if String(c.st) == "wait" or a.ph == "down" and _near(H, "ship", e) else String(a.get("msg", "It did not reach the launch pad."))


static func _jugg_gone(H: Dictionary, T: Dictionary, e: Dictionary, c: Dictionary) -> String:
	for o in [e.order, e.get("jugg13", {}).get("nx", {})]:
		if int(o.get(KEY, -1)) == int(T.bunker):
			return ""
	if String(c.st) == "go" and e.order.type == "idle":
		return "" if _near(H, "lift", e) else "It did not reach the pad of the heavy lift."
	return "It has other orders."


static func _call_off(w: SimWorld, T: Dictionary, id: int, reason: String) -> void:
	var H: Dictionary = T.heavy
	H.calls.erase(id)
	for key in ["trough", "lift"]:
		if int(H[key].who) == id:
			H[key].who = -1
	var e = w.entities.get(id)
	if e != null and _ship(e):
		SimWorld.Anvil13.let_go(w, e, int(T.bunker))
	elif e != null and int(e.order.get(KEY, -1)) == int(T.bunker):
		SimWorld.Movement.stop_path(e)
		e.order = {"type": "idle"}
		HotState.touch(w, id)
	elif e != null and int(e.get("jugg13", {}).get("nx", {}).get(KEY, -1)) == int(T.bunker):
		e.jugg13.erase("nx")
	_emit(w, T, "called_off", id, reason)


## It lands only when the train is free for it, so it is on the train at once and never keeps the pad from one that comes up.
static func _ship_comes(w: SimWorld, T: Dictionary, H: Dictionary, e: Dictionary, c: Dictionary) -> void:
	var a: Dictionary = e.anvil13
	c.why = ""
	if String(c.st) == "wait":
		if (H.pads.ship as Array).is_empty():
			c.why = NO_PAD.ship
		elif SimWorld.Env12.storm(w):
			c.why = SimWorld.Anvil13.R_STORM
		elif String(H.trough.st) != "idle" or not int(H.trough.who) in [-1, int(e.id)]:
			c.why = "Waiting: the heavy train is busy with another ship."
		elif not (H.tube.load as Dictionary).is_empty():
			c.why = "Waiting: another ship is coming up through the launch tube."
		else:
			H.trough.who = int(e.id)
			c.st = "go"
			if a.ph != "down" or not _near(H, "ship", e):
				var at := pad_pos(H, "ship")
				SimWorld.Anvil13._start(w, e, {"t": "land", "at": [at.x, at.y], KEY: int(T.bunker)})
		return
	if a.ph != "down" or a.has("job"):
		c.why = String(a.get("msg", ""))
		return
	c.why = _pad_why(w, H, "ship", [int(e.id)])
	if c.why != "":
		return
	var unit: Dictionary = SimWorld.Anvil13.take_below(w, int(e.id))
	if unit.is_empty():
		c.why = "Waiting until it stands still."
		return
	H.calls.erase(int(unit.id))
	H.trough.who = -1
	H.trough.load = unit
	_run(H.trough, "in", int(C9.HEAVY.train_in))
	_emit(w, T, "taken", int(unit.id))


## It walks only when the deck lies open on the surface and is kept for it: the lift never comes up under it.
static func _jugg_comes(w: SimWorld, T: Dictionary, H: Dictionary, e: Dictionary, c: Dictionary) -> void:
	var a: Dictionary = e.get("jugg13", {})
	var L: Dictionary = H.lift
	c.why = ""
	if a.get("po", "") != "" or a.get("w", "") != "":
		c.why = "Waiting until it stands up."
		return
	match String(c.st):
		"wait":
			var on: Dictionary = H.spmt.load
			if (H.pads.lift as Array).is_empty():
				c.why = NO_PAD.lift
			elif not (L.load as Dictionary).is_empty() or not int(L.who) in [-1, int(e.id)] or not on.is_empty() and not _ship(on) and H.go.has(int(on.id)):
				c.why = "Waiting: another Juggernaut has the heavy lift."
			elif int(L.at) == 0:
				c.why = String(L.why) if L.why != "" else "Waiting for the heavy lift to come up."
			else:
				L.who = int(e.id)
				c.st = "go"
				if not _near(H, "lift", e):
					SimWorld.Movement.order_move(w, e, pad_pos(H, "lift"))
				if e.order.type == "move":
					e.order[KEY] = int(T.bunker)
				HotState.touch(w, int(e.id))
		"go":
			if _near(H, "lift", e) and not bool(e.get("moving", false)):
				SimWorld.Movement.stop_path(e)
				e.order = {"type": "hold", KEY: int(T.bunker)}
				HotState.touch(w, int(e.id))
				c.st = "there"
		"there":
			c.why = _pad_why(w, H, "lift", [int(e.id)])
			if c.why != "":
				return
			var unit: Dictionary = SimWorld.Jugg13.take_below(w, int(e.id))
			if unit.is_empty():
				c.why = "Waiting until it stands still."
				return
			H.calls.erase(int(unit.id))
			L.who = -1
			L.load = unit
			L.at = 0
			_emit(w, T, "taken", int(unit.id))


# ---------------------------------------------------------------- the machines
static func _tick_trough(w: SimWorld, T: Dictionary, H: Dictionary) -> void:
	var S: Dictionary = H.trough
	match String(S.st):
		"in":
			if _count(S):
				_run(S, "stand", 0)
				_emit(w, T, "down", int(S.load.id))
		"stand":
			S.why = "Waiting for the transporter: the %s stands on it." % _name(H.spmt.load) if not (H.spmt.load as Dictionary).is_empty() else "Waiting for the transporter."
		"out":
			if _count(S):
				_run(S, "idle", 0)


static func _tick_gantry(w: SimWorld, T: Dictionary, H: Dictionary) -> void:
	var G: Dictionary = H.gantry
	var S: Dictionary = H.spmt
	if String(G.st) == "lift":
		if _count(G):
			S.load = G.load
			G.load = {}
			_run(G, "idle", 0)
			_emit(w, T, "transporter", int(S.load.id))
	elif String(H.trough.st) == "stand" and (S.load as Dictionary).is_empty() and String(S.st) == "idle" and String(S.at) == "gantry" and not _lift_asks(H):
		G.load = H.trough.load
		H.trough.load = {}
		_run(H.trough, "out", int(C9.HEAVY.train_out))
		_run(G, "lift", int(C9.HEAVY.gantry))


static func _lift_asks(H: Dictionary) -> bool:   # the one on the deck is to come onto the transporter
	return String(H.go.get(int(H.lift.load.get("id", -1)), "")) == "spmt"


static func _tick_spmt(w: SimWorld, T: Dictionary, H: Dictionary) -> void:
	var S: Dictionary = H.spmt
	var L: Dictionary = H.lift
	if String(S.st) == "drive":
		if _count(S):
			S.at = String(S.to)
			S.to = ""
			_run(S, "idle", 0)
		return
	if String(S.st) == "hand":
		if _count(S):
			_hand_over(w, T, H)
		return
	S.why = ""
	var want := ""
	if not (S.load as Dictionary).is_empty():
		if not H.go.has(int(S.load.id)):
			return
		want = "tube" if _ship(S.load) else "lift"
	elif not (H.gantry.load as Dictionary).is_empty():
		want = "gantry"
	elif _lift_asks(H):
		want = "lift"
	elif not (H.trough.load as Dictionary).is_empty():
		want = "gantry"
	if want == "":
		return
	if want != String(S.at):
		S.to = want
		_run(S, "drive", maxi(1, absi(int(C9.HEAVY.stops[want]) - int(C9.HEAVY.stops[S.at])) / int(C9.HEAVY.spmt)))
	elif want == "tube":
		if (H.tube.load as Dictionary).is_empty():
			S.do = "to_tube"
			_run(S, "hand", int(C9.HEAVY.hand))
		else:
			S.why = "Waiting for the big launch tube."
	elif want == "lift" and int(L.t) == 0:
		if not (S.load as Dictionary).is_empty() and (L.load as Dictionary).is_empty() or (S.load as Dictionary).is_empty():
			S.do = "to_lift" if not (S.load as Dictionary).is_empty() else "from_lift"
			_run(S, "hand", int(C9.HEAVY.hand))
		else:
			S.why = "Waiting for the heavy lift."
	elif want == "lift":
		S.why = "Waiting for the heavy lift."


static func _hand_over(w: SimWorld, T: Dictionary, H: Dictionary) -> void:
	var S: Dictionary = H.spmt
	match String(S.do):
		"to_tube":
			H.tube.load = S.load
			S.load = {}
			_run(H.tube, "wait", 0)
			H.go.erase(int(H.tube.load.id))
		"to_lift":
			H.lift.load = S.load
			S.load = {}
		"from_lift":
			S.load = H.lift.load
			H.lift.load = {}
			H.go.erase(int(S.load.id))
			_emit(w, T, "transporter", int(S.load.id))
	S.do = ""
	_run(S, "idle", 0)


## The deck is the pad: empty it rests on the surface. It starts, and opens, only when nobody stands there.
static func _tick_lift(w: SimWorld, T: Dictionary, H: Dictionary) -> void:
	var L: Dictionary = H.lift
	var S: Dictionary = H.spmt
	var top := int(L.total)
	L.why = ""
	var id := int(L.load.get("id", -1))
	if id >= 0 and String(H.go.get(id, "")) == "up":
		if int(L.t) < top:
			_lift_up(w, H, L, top)
		elif w.tick % ASK == 0:
			_out_by_lift(w, T, H)
		else:
			L.why = R_PAD.lift
	elif id >= 0:
		if int(L.t) > 0:
			L.at = 0
			L.t = int(L.t) - 1
			if int(L.t) == 0:
				_emit(w, T, "down", id)
	elif String(S.st) == "hand" and String(S.do) == "to_lift" or not (S.load as Dictionary).is_empty() and not _ship(S.load) and H.go.has(int(S.load.id)):   # the one on the transporter wants up
		if int(L.t) == top:
			L.why = _pad_why(w, H, "lift")
		if int(L.t) > 0 and L.why == "":
			L.at = 0
			L.t = int(L.t) - 1
	elif int(L.t) < top:
		_lift_up(w, H, L, top)
		L.at = 1 if int(L.t) == top else 0


static func _lift_up(w: SimWorld, H: Dictionary, L: Dictionary, top: int) -> void:
	if int(L.t) == 0 or int(L.t) == top - 1:
		L.why = _pad_why(w, H, "lift")
	if L.why == "":
		L.t = int(L.t) + 1


static func _out_by_lift(w: SimWorld, T: Dictionary, H: Dictionary) -> void:
	var L: Dictionary = H.lift
	var unit: Dictionary = L.load
	if not SimWorld.Jugg13.come_up(w, unit, pad_pos(H, "lift")):
		L.why = R_PAD.lift
		return
	L.load = {}
	L.at = 1
	H.go.erase(int(unit.id))
	for d in [Vector2(0, 5), Vector2(5, 0), Vector2(-5, 0), Vector2(0, -5)]:   # off the pad, for the next one
		var q: Vector2 = pad_pos(H, "lift") + d
		if _ground_for(w, unit, q):
			SimWorld.Movement.order_move(w, unit, q)
			break
	_emit(w, T, "surface", int(unit.id))


static func _ground_for(w: SimWorld, unit: Dictionary, at: Vector2) -> bool:
	return SimWorld.Anvil13.drop_reason(w, {"id": -1}, unit, at, true) == "" and not SimWorld.Construction.building_at_cell(w, w.cell_of(at))


## Its ride is broken off: it hangs in the cradle and is booked again.
static func _let_down(w: SimWorld, T: Dictionary, U: Dictionary) -> void:
	if String(U.st) == "up":
		_tube().cancel(w, int(T.bunker), int(U.book))
		U.book = -1
		U.end = -1
		_run(U, "wait", 0)


static func _tick_tube(w: SimWorld, T: Dictionary, H: Dictionary) -> void:
	var U: Dictionary = H.tube
	if (U.load as Dictionary).is_empty():
		return
	if String(U.st) == "up":
		var row: Dictionary = _tube().row_of(w, int(T.bunker), int(U.book))
		if int(U.end) >= 0 and w.tick >= int(U.end):
			_run(U, "top", 0)
			U.book = -1
			U.end = -1
		elif row.is_empty():
			U.end = -1
			U.book = -1
			_run(U, "wait", 0)
		elif String(row.state) == "wait":
			U.why = String(row.why) if String(row.why) != "" else "Waiting for the iris to open."
			if _pad_why(w, H, "ship") != "":   # somebody came onto the pad before it set off
				_let_down(w, T, U)
		else:
			U.why = ""
			U.end = int(Plan.cross(row)[1])
			U.t = maxi(0, int(U.end) - w.tick)
			U.total = maxi(int(U.total), int(U.t))
	if String(U.st) == "top":
		if w.tick % ASK != 0:
			return
		var unit: Dictionary = U.load
		if not SimWorld.Anvil13.come_up(w, unit, pad_pos(H, "ship")):
			U.why = R_PAD.ship
			return
		U.load = {}
		_run(U, "idle", 0)
		SimWorld.Anvil13.fly_home(w, unit)
		_emit(w, T, "surface", int(unit.id))
	elif String(U.st) == "wait" and w.tick % ASK == 0:
		U.why = _pad_why(w, H, "ship")
		if U.why == "" and int(H.trough.who) >= 0:
			U.why = "Waiting: another ship is landing on the launch pad."
		if U.why != "":
			return
		var floor := Floor11.floor_index(w.entities[int(T.bunker)], int(T.floor_id))
		var got: Dictionary = _tube().book(w, int(T.owner), int(T.bunker), "launch", Plan.launch(floor), {"who": int(U.load.id), "floor": floor, "lane": _mods().BIG})
		if int(got.id) < 0:
			U.why = "%s %s" % [TUBE_SHUT, got.error]
			return
		_run(U, "up", 0)
		U.book = int(got.id)


# ---------------------------------------------------------------- service at rest
static func _serve(w: SimWorld, T: Dictionary, S: Dictionary) -> void:
	var unit: Dictionary = S.load
	var d := Content.unit(unit.def)
	var A := SimWorld.Anvil13
	var r: Dictionary = A.rule().service
	var fuel := mini(ceili(float(d.fuel_max) - float(unit.fuel)), int(r.fuel))
	if fuel > 0 and _pay(w, T, S, {"fuel": fuel}):
		unit.fuel = minf(float(d.fuel_max), float(unit.fuel) + float(fuel))
	var ammo := mini(int(d.ammo_max) - int(unit.ammo), int(r.ammo))
	if ammo > 0 and _pay(w, T, S, {"ammo": ammo}):
		unit.ammo = int(unit.ammo) + ammo
	if not _ship(unit):
		return
	var a: Dictionary = unit.anvil13
	if int(a.m) < int(A.rule().bay.missiles) and (w.tick / int(r.every_ticks)) % int(r.missile_every) == 0 and _pay(w, T, S, {"ammo": int(r.missile_ammo)}):
		a.m = int(a.m) + 1
	var hp := mini(int(A.rule().pad_service.hp), ceili(float(unit.max_hp) - float(unit.hp)))
	if hp > 0 and _pay(w, T, S, {"salvage": ceili(float(hp * int(Content.rules().repair.salvage_per_100hp)) / 100.0)}):
		unit.hp = minf(float(unit.max_hp), float(unit.hp) + float(hp))


## Out of this bunker's stock, as every service in the terminal.
static func _pay(w: SimWorld, T: Dictionary, S: Dictionary, cost: Dictionary) -> bool:
	var Stock13: GDScript = SimWorld.Network13.Stock13
	var entrance: Dictionary = w.entities[int(T.bunker)]
	var why: String = Stock13.can_spend_at(w, entrance, cost)
	if why == "" and Stock13.spend_at(w, entrance, cost, "maglev13_service"):
		return true
	S.why = "Service waits: " + why
	return false


# ---------------------------------------------------------------- the terminal is lost
## Maglev13._lose_contents: whoever was on his way stays above, without the order.
static func forget(w: SimWorld, T: Dictionary) -> void:
	if T.heavy.is_empty():
		return
	for id in _sorted(T.heavy.calls):
		_call_off(w, T, int(id), "The heavy strip is gone.")
	_tube().drop_lane(w, int(T.bunker), _mods().BIG)


## Those who ride in a vehicle share its fate, each one by himself: Trains13.lose_units knows only whole units.
static func with_riders(units: Array) -> Array:
	var out: Array = []
	for unit in units:
		out.append(unit)
		if unit.get("cargo", []) is Array and not (unit.get("cargo", []) as Array).is_empty():
			var inside: Array = unit.cargo
			unit.cargo = []
			out.append_array(with_riders(inside))
	return out


# ---------------------------------------------------------------- read side: fresh rows
## MagModules13.rows, the row "heavy": the machines, who is on them, who comes, and what each waits for.
static func row(w: SimWorld, T: Dictionary) -> Dictionary:
	var H: Dictionary = T.heavy
	var out := {"pads": H.pads.duplicate(true), "machines": [], "coming": []}
	for key in STATIONS:
		var S: Dictionary = H[key]
		var one := {"machine": key, "st": String(S.get("st", "")), "t": int(S.t), "total": int(S.total), "why": H.why if H.why != "" else String(S.why), "unit_id": -1}
		if key == "lift":
			one.merge({"at": int(S.at), "st": "surface" if int(S.at) == 1 else "below" if int(S.t) == 0 else "moving"}, true)
		elif key == "spmt":
			one.merge({"at": String(S.at), "to": String(S.to), "do": String(S.do)})
		if not (S.load as Dictionary).is_empty():
			var u: Dictionary = S.load
			one.merge({"unit_id": int(u.id), "def": String(u.def), "name": _name(u), "hp": float(u.hp), "max_hp": float(u.max_hp), "fuel": float(u.get("fuel", 0.0)), "ammo": int(u.get("ammo", 0)),
				"riders": (u.get("cargo", []) as Array).size(), "order": String(H.go.get(int(u.id), "up" if key == "tube" else ""))}, true)
			if not _ship(u) and float(u.hp) < float(u.max_hp):
				one.note = "Only the Juggernaut R&D Hangar repairs it."
		out.machines.append(one)
	for id in _sorted(H.calls):
		var e = w.entities.get(id)
		out.coming.append({"unit_id": int(id), "name": _name(e) if e != null else "", "st": String(H.calls[id].st), "why": String(H.calls[id].why)})
	return out


# ---------------------------------------------------------------- books
static func check(w: SimWorld, T: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	var H: Dictionary = T.heavy
	var where := "Heavy strip of terminal %d: " % int(T.bunker)
	if H.is_empty() == T.mods.has("heavy"):
		errors.append(where + "its module and its machines do not agree.")
	if H.is_empty():
		return errors
	for key in STATIONS:
		var u: Dictionary = H[key].load
		if u.is_empty():
			continue
		if w.entities.has(int(u.id)):
			errors.append(where + "unit %d is on the map too." % int(u.id))
		if key != "spmt" and _ship(u) == (key == "lift"):
			errors.append(where + "the %s holds the wrong craft." % key)
		if _ship(u) and w.sys_state.anvil13.ids.has(int(u.id)):
			errors.append(where + "ship %d is still flying in its books." % int(u.id))
	for id in H.go:
		if not place_of(H, int(id)) in ["trough", "gantry", "spmt", "lift"]:
			errors.append(where + "unit %d has an order here but is not below." % int(id))
	for id in H.calls:
		if place_of(H, int(id)) != "":
			errors.append(where + "unit %d is below and still on its way down." % int(id))
	for key in ["trough", "lift"]:
		if int(H[key].who) >= 0 and not H.calls.has(int(H[key].who)):
			errors.append(where + "the %s is kept for unit %d, which does not come." % [key, int(H[key].who)])
	var L: Dictionary = H.lift
	if int(L.t) < 0 or int(L.t) > int(L.total) or int(L.at) == 1 and int(L.t) != int(L.total):
		errors.append(where + "the lift is nowhere.")
	for one in [["trough", ["in", "stand"]], ["gantry", ["lift"]], ["tube", ["wait", "up", "top"]]]:
		if (H[one[0]].load as Dictionary).is_empty() == (H[one[0]].st in one[1]):
			errors.append(where + "the %s is %s with the wrong load." % [one[0], H[one[0]].st])
	return errors
