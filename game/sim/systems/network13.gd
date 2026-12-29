extends RefCounted
## G13 UNDERSTRIKE III bunker network core (NET-01, NET-02; CONTRACTS C1-C5, C8, C9).
## sys_state.network13 exists only when cfg.network13 is set (setup); with it absent every hook is one `has` check and
## the match hashes and plays exactly as G12. State (C3), all ids from w._new_id(), every loop over sorted ids:
##   bunkers {entrance_id: {id, name, owner, shafts, floor_types}}, portals, links, trips (links13.gd, trips13.gd).
## G12 files reach this file only through SimWorld.Network13 (world.gd const), never by preload.

const U = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Content13 = preload("res://sim/systems/content13.gd")
const Links13 = preload("res://sim/systems/links13.gd")
const Trips13 = preload("res://sim/systems/trips13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const Freight13 = preload("res://sim/systems/freight13.gd")
const FullFloor13 = preload("res://sim/systems/fullfloor13.gd")
const Raids13 = preload("res://sim/systems/raids13.gd")
const Jam13 = preload("res://sim/systems/jam13.gd")
const Rail13 = preload("res://sim/systems/rail13.gd")   # slice 4: rail, stations, hubs, freight lifts
const Attacks13 = preload("res://sim/systems/attacks13.gd")   # slice 4: raiders on rail
const Command13 = preload("res://sim/systems/command13.gd")   # slice 4: the Security + command floor
const BorerParts13 = preload("res://sim/systems/borer_parts13.gd")   # slice 4 DEF-05: a borer's parts
const Signature13 = preload("res://sim/systems/signature13.gd")   # slice 4 DEF-06: how far a borer is heard
const Finds13 = preload("res://sim/systems/finds13.gd")   # slice 6, all six only with sys_state.finds13
const Lab13 = preload("res://sim/systems/lab13.gd")
const Refine13 = preload("res://sim/systems/refine13.gd")
const Spoil13 = preload("res://sim/systems/spoil13.gd")
const Raids13S6 = preload("res://sim/systems/raids13_s6.gd")
const Cave13 = preload("res://sim/systems/cave13.gd")

const AirTube13 = preload("res://sim/systems/air_tube13.gd")   # slice 5: launch tube, portal, pad, launch control
const AirWing13 = preload("res://sim/systems/air_wing13.gd")   # slice 5: factories, hangars, aircraft

const Maglev13 = preload("res://sim/systems/maglev13.gd")   # slice 9: maglev terminals, tracks, trains
const Grid13 = preload("res://sim/systems/grid13.gd")   # slice 9: the shared grid
const Far13 = preload("res://sim/systems/far13.gd")   # slice 9: distant bunkers sleep
const CS7 = preload("res://sim/systems/content13_s7.gd")   # slice 7: designs, refits, blueprints, templates, companies (their scripts: SimWorld.Design13 ...)

const KEY := "network13"
const HUMAN_A := "human_a"
const OWNER_SYNC_TICKS := 20   # bunker owner scan (capture), over bunker records only
const LINK_COMMANDS := ["network13_connect", "network13_line_link", "network13_reopen_link"]
const TRIP_COMMANDS := ["network13_send_vehicle", "network13_cancel_trip"]
const FREIGHT_COMMANDS := ["network13_keep", "network13_ship"]   # slice 2 (D7): Freight13
const CARRIER_COMMANDS := ["network13_load_vehicle", "network13_unload_vehicle", "network13_set_home"]   # slice 2: Trips13 (WP8a)
const FLOOR_COMMANDS := ["network13_upgrade_floor", "network13_cancel_upgrade", "network13_clear_module", "network13_fill_work",
	"network13_floor_switch"]   # slice 2 (D7): FullFloor13
const DESIGN_COMMANDS := CS7.ORDERS   # slice 7: {order: {to: its file, field: type}}
const S6 := [Finds13, Lab13, Refine13, Spoil13, Raids13S6, Cave13]   # slice 6 (CONTRACTS_S6): tick order
const S6_ORDERS := [Finds13, Lab13, Refine13, Spoil13]   # each with COMMANDS, validate, apply
const NOT_BUILT := "Not built yet."


## new_match, right after MatchWorld12.setup: state only, and only when cfg.network13.
static func setup(w: SimWorld) -> void:
	if not bool(w.cfg.get("network13", false)):
		return
	w.sys_state[KEY] = {"ver": 1, "named": 0, "bunkers": {}, "portals": {}, "links": {}, "trips": {}}
	Rail13.setup(w)   # slice 4: state only when cfg.rail13
	AirTube13.setup(w)   # slice 5: state only when cfg.airwing13
	AirWing13.setup(w)   # slice 5
	SimWorld.Design13.setup(w)   # slice 7: state only when cfg.design13


## D1 (U3-35): an old G12 save joins the network, only by the explicit `--load-options=network13` (main.gd), once, right
## after load: the network switched on and every live Modern Human bunker with floors registered in ascending entrance id.
## Nothing else changes: no located stock (every good stays in the surface pool). A second call registers nothing new.
static func adopt(w: SimWorld) -> void:
	if not on(w):
		w.cfg.network13 = true
		setup(w)
	for id in _sorted(w.entities):
		var entrance: Dictionary = w.entities[id]
		if String(entrance.get("def", "")) == U.ENTRANCE and not (entrance.get("understrike_floors", []) as Array).is_empty():
			register_bunker(w, entrance)


## NET-04 practice builder (cfg.practice13): see practice13.gd.
static func setup_practice(w: SimWorld) -> void:
	preload("res://sim/systems/practice13.gd").setup(w)


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


static func _sorted(d: Dictionary) -> Array:
	var ids := d.keys()
	ids.sort()
	return ids


# ---------------------------------------------------------------- bunkers
## Hook in Understrike11.open_first_floor: every Modern Human bunker gets a record and a name ("Bunker n", never reused).
static func register_bunker(w: SimWorld, entrance: Dictionary) -> void:
	if not on(w):
		return
	var fid := int(entrance.owner)
	if not w.factions.has(fid) or String(w.factions[fid].faction_def) != HUMAN_A:
		return
	var net: Dictionary = w.sys_state[KEY]
	var id := int(entrance.id)
	if net.bunkers.has(id):
		return
	net.named = int(net.named) + 1
	net.bunkers[id] = {"id": id, "name": "Bunker %d" % int(net.named), "owner": fid, "shafts": [], "floor_types": {}}
	w.emit("Network13BunkerAdded", {"building_id": id, "name": net.bunkers[id].name})


static func bunker_name(w: SimWorld, entrance_id: int) -> String:
	if not on(w):
		return ""
	return String(w.sys_state[KEY].bunkers.get(entrance_id, {}).get("name", ""))


## Only a Modern Human side has the network: one that captured such a bunker sees none of its pages or buttons (B-008).
static func plays(w: SimWorld, fid: int) -> bool:
	return on(w) and String(w.factions.get(fid, {}).get("faction_def", "")) == HUMAN_A


## Side fid's bunkers, by id: [{id, name, floors}]; none for a side that does not play the network.
static func bunker_list(w: SimWorld, fid: int) -> Array:
	var out: Array = []
	if not plays(w, fid):
		return out
	var bunkers: Dictionary = w.sys_state[KEY].bunkers
	for id in _sorted(bunkers):
		var entrance: Dictionary = w.entities.get(id, {})
		if entrance.is_empty() or int(entrance.owner) != fid:
			continue
		out.append({"id": int(id), "name": String(bunkers[id].name), "floors": (entrance.get("understrike_floors", []) as Array).size()})
	return out


## The bunker a trip's Cancel order is issued from: where it set off while its side still holds it, else the side's first bunker, so a
## trip trapped in a link (A23) is refused with its own reason and not with "Not your building.".
static func cancel_via(w: SimWorld, trip: Dictionary) -> int:
	var from := int(trip.get("from", -1))
	if int(w.entities.get(from, {}).get("owner", -1)) == int(trip.owner):
		return from
	var own := bunker_list(w, int(trip.owner))
	return int(own[0].id) if not own.is_empty() else from


## The Network page (C13): bunkers, links and trips of side fid.
static func page_data(w: SimWorld, fid: int) -> Dictionary:
	var out := {"bunkers": bunker_list(w, fid), "links": [], "trips": []}
	if not plays(w, fid):
		return out
	var net: Dictionary = w.sys_state[KEY]
	out.orders = []
	out.shipments = []
	for row in out.bunkers:   # slice 2 (D3): located stock per bunker
		var rec: Dictionary = net.bunkers.get(int(row.id), {})
		row.stock = (rec.get("stock", {}) as Dictionary).duplicate()
		row.held = (rec.get("held", {}) as Dictionary).duplicate() if int(rec.get("held_by", -1)) == fid else {}
	for part in ["orders", "shipments"]:
		var records: Dictionary = net.get(part, {})
		for id in _sorted(records):
			if int(records[id].get("owner", -1)) == fid:
				out[part].append((records[id] as Dictionary).duplicate(true))
	for id in _sorted(net.links):
		var link: Dictionary = net.links[id]
		var a_bunker := int(net.portals.get(int(link.a), {}).get("bunker", -1))
		var b_bunker := int(net.portals.get(int(link.b), {}).get("bunker", -1))
		if int(net.bunkers.get(a_bunker, {}).get("owner", -1)) != fid and int(net.bunkers.get(b_bunker, {}).get("owner", -1)) != fid:
			continue
		var job: Dictionary = link.get("bore", link.get("lining", {}))
		out.links.append({"id": int(id), "a_name": bunker_name(w, a_bunker), "b_name": bunker_name(w, b_bunker),
			"state": String(link.state), "lined": bool(link.get("lined", false)), "hp": int(link.get("hp", 0)),
			"max_hp": int(link.get("max_hp", 0)), "length": int(link.get("length", 0)), "done": int(job.get("done", 0)),
			"pause": String(job.get("pause", "")), "reason": String(link.get("cut", {}).get("cause", ""))})
	for id in _sorted(net.trips):
		var trip: Dictionary = net.trips[id]
		if int(trip.owner) != fid:
			continue
		out.trips.append({"id": int(id), "unit_name": _unit_name(w, trip), "from_name": bunker_name(w, int(trip.from)),
			"to_name": bunker_name(w, int(trip.to)), "phase": String(trip.phase), "percent": _trip_percent(w, trip),
			"reason": String(trip.get("reason", ""))})
	return out


static func _unit_name(w: SimWorld, trip: Dictionary) -> String:
	var unit: Dictionary = trip.get("unit", {})
	if unit.is_empty():
		for entrance_id in [int(trip.from), int(trip.to)]:
			var entrance: Dictionary = w.entities.get(entrance_id, {})
			if not entrance.is_empty():
				unit = Floor11.find_unit(entrance, int(trip.unit_id))
				if not unit.is_empty():
					break
	if unit.is_empty():
		return ""
	return String(Content.unit(String(unit.def)).get("name", unit.def))


## How far along its current link a trip is, 0-100 (0 before the link, 100 after it).
static func _trip_percent(w: SimWorld, trip: Dictionary) -> int:
	var phase := String(trip.phase)
	if phase == "to_portal":
		return 0
	if phase == "to_bay":
		return 100
	var route: Array = trip.get("route", [])
	var leg := int(trip.get("leg", 0))
	if leg < 0 or leg >= route.size():
		return 0
	var link: Dictionary = w.sys_state[KEY].links.get(int(route[leg]), {})
	var span := int(link.get("length", 0)) * 1000
	if span <= 0:
		return 0
	var from_a := int(trip.get("pos", 0))
	var done := from_a if int(trip.get("dir", 1)) > 0 else span - from_a
	return clampi(done * 100 / span, 0, 100)


## The portal record on this floor of this bunker, or {}.
static func portal_on(w: SimWorld, entrance: Dictionary, floor_id: int) -> Dictionary:
	if not on(w):
		return {}
	var portals: Dictionary = w.sys_state[KEY].portals
	for id in _sorted(portals):
		if int(portals[id].bunker) == int(entrance.id) and int(portals[id].floor_id) == floor_id:
			return portals[id]
	return {}


## The trip a unit is on, or {}.
static func trip_of(w: SimWorld, unit_id: int) -> Dictionary:
	if not on(w):
		return {}
	var trips: Dictionary = w.sys_state[KEY].trips
	for id in _sorted(trips):
		if int(trips[id].unit_id) == unit_id:
			return trips[id]
	return {}


## A borer is busy (A3) while it bores a link, lines one, or rides a trip. Read from state, never from uorder.
static func busy(w: SimWorld, unit_id: int) -> bool:
	if not on(w):
		return false
	var net: Dictionary = w.sys_state[KEY]
	for id in _sorted(net.links):
		var link: Dictionary = net.links[id]
		if link.has("bore") and int(link.bore.get("borer", -1)) == unit_id:
			return true
		if link.has("lining") and int(link.lining.get("atlas", -1)) == unit_id:
			return true
	return not trip_of(w, unit_id).is_empty() or Finds13.works(w, unit_id) or Spoil13.hauls(w, unit_id) or SimWorld.Retrofit13.busy(w, unit_id)   # slices 6 and 7: a machine that works a find, a vehicle being refitted


## Lift lane rule (C7, A15): the vehicle is on a trip that passes through `dest` (its portal floor on the way out, or
## its reserved floor on the way in), so the lift does not hold it back for the floor's free spaces.
static func passing_to(w: SimWorld, unit: Dictionary, dest: Dictionary) -> bool:
	if not on(w):
		return false
	var order: Dictionary = unit.get("uorder", {})
	if (order.has("find13") or order.has("haul13")) and int(order.get("floor_id", -1)) == int(dest.id):
		return true   # slice 6: a machine on its way to a find, a truck to the Storage floor: neither parks there
	if not order.has("net13_trip"):
		return false
	var net: Dictionary = w.sys_state[KEY]
	var trip: Dictionary = net.trips.get(int(order.net13_trip), {})
	if trip.is_empty():
		return false
	match String(trip.phase):
		"to_portal":
			return int(net.portals.get(int(trip.portal), {}).get("floor_id", -1)) == int(dest.id)
		"to_bay":
			return int(trip.get("reserve", {}).get("floor_id", -1)) == int(dest.id)
	return false


# ---------------------------------------------------------------- commands
## Common refusals (C5, A4), in order. G12's _common_validate speaks first through preview_command and submit.
static func common_error(w: SimWorld, cmd: Dictionary) -> String:
	if not on(w):
		return "UNDERSTRIKE III is not on in this match."
	var fid := int(cmd.get("issuer", -1))
	if not w.factions.has(fid) or not bool(w.factions[fid].alive):
		return "Your side has been defeated."
	var entrance: Dictionary = w.entities.get(int(cmd.get("building_id", -1)), {})
	if String(w.factions[fid].faction_def) != HUMAN_A:
		return "Only Modern Human bunkers can do this."
	if not entrance.is_empty() and w.factions.has(int(entrance.owner)) \
			and String(w.factions[int(entrance.owner)].faction_def) != HUMAN_A:
		return "Only Modern Human bunkers can do this."
	if entrance.is_empty() or String(entrance.get("def", "")) != U.ENTRANCE or int(entrance.owner) != fid \
			or (entrance.get("understrike_floors", []) as Array).is_empty():
		return "Select a bunker entrance you control."
	return ""


const ID_FIELDS := ["issuer", "building_id", "portal_id", "to_portal_id", "link_id", "vehicle_id", "to_bunker", "trip_id",
	"carrier_id", "floor_id", "work_id", "order_id",   # slice 2 (D7) id fields
	"design_id", "job_id", "company_id", "to_company", "platoon_id",   # slice 7 (CS7.ORDERS checks them more strictly)
	"find_id"]   # slice 6
## Slice 6 orders only: what each other field must be. Checked before any int() or bool(): {field: allowed types}.
const S6_FIELDS := {"yes": [TYPE_BOOL], "dig": [TYPE_BOOL], "on": [TYPE_BOOL], "slot": [TYPE_STRING], "kind": [TYPE_STRING], "project": [TYPE_STRING],
	"addon_type": [TYPE_STRING], "line": [TYPE_STRING], "count": [TYPE_INT, TYPE_FLOAT]}


## The slice 6 file that takes this order, or null.
static func s6_of(type: String) -> Variant:
	for sys in S6_ORDERS:
		if sys.COMMANDS.has(type):
			return sys
	return null


static func _s6_error(w: SimWorld, cmd: Dictionary) -> String:
	for field in S6_FIELDS:
		if cmd.has(field) and not (S6_FIELDS[field] as Array).has(typeof(cmd[field])):
			return "This order is not valid."
	return "" if w.sys_state.has("finds13") else "Finds in the rock are not on in this match."


static func validate_command(w: SimWorld, cmd: Dictionary) -> String:
	if DESIGN_COMMANDS.has(cmd.type):
		return _design_validate(w, cmd)   # slice 7
	for field in ID_FIELDS:   # int() on anything but a number aborts the check, and the order would then be half applied
		if cmd.has(field) and not typeof(cmd[field]) in [TYPE_INT, TYPE_FLOAT]:
			return "This order is not valid."
	var err := common_error(w, cmd)
	if err != "":
		return err
	var entrance: Dictionary = w.entities[int(cmd.building_id)]
	err = Command13.held_error(w, entrance, cmd)   # slice 4: a vehicle of the reaction force stays in its bunker
	if err != "":
		return err
	if LINK_COMMANDS.has(String(cmd.type)):
		return Links13.validate(w, cmd, entrance)
	if TRIP_COMMANDS.has(String(cmd.type)):
		return Rail13.send_error(w, cmd, entrance, Trips13.validate(w, cmd, entrance))   # slice 4: a train may take what the road refuses
	if FREIGHT_COMMANDS.has(String(cmd.type)):
		return Freight13.validate(w, cmd, entrance)
	if FLOOR_COMMANDS.has(String(cmd.type)):
		return FullFloor13.validate(w, cmd, entrance)
	if CARRIER_COMMANDS.has(String(cmd.type)):
		return Trips13.validate(w, cmd, entrance)   # WP8a: load / unload a vehicle, set home
	var s6 = s6_of(String(cmd.type))
	if s6 != null:
		err = _s6_error(w, cmd)
		return err if err != "" else s6.validate(w, cmd, entrance)
	return "Unknown network order."


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	if DESIGN_COMMANDS.has(cmd.type):
		_design_apply(w, cmd)   # slice 7
		return
	var entrance: Dictionary = w.entities[int(cmd.building_id)]
	if LINK_COMMANDS.has(String(cmd.type)):
		Links13.apply(w, cmd, entrance)
	elif TRIP_COMMANDS.has(String(cmd.type)):
		if not Rail13.send(w, cmd, entrance):   # slice 4: by train when that is sooner
			Trips13.apply(w, cmd, entrance)
	elif FREIGHT_COMMANDS.has(String(cmd.type)):
		Freight13.apply(w, cmd, entrance)
	elif FLOOR_COMMANDS.has(String(cmd.type)):
		FullFloor13.apply(w, cmd, entrance)
	elif CARRIER_COMMANDS.has(String(cmd.type)):
		Trips13.apply(w, cmd, entrance)   # WP8a
	elif s6_of(String(cmd.type)) != null:
		Trips13.player_command(w, cmd)   # B-303, here for every slice 6 order
		s6_of(String(cmd.type)).apply(w, cmd, entrance)   # slice 6


# ---------------------------------------------------------------- slice 7 orders
## Side, field types and, where the order names one, the own bunker; then the file of the order speaks.
static func _design_validate(w: SimWorld, cmd: Dictionary) -> String:
	if CS7.shape_error(cmd) != "":
		return CS7.BAD_SHAPE
	if not SimWorld.Design13.on(w):
		return "Designs, blueprints and templates are not on in this match."
	var fid := int(cmd.get("issuer", -1))
	if not w.factions.has(fid) or not bool(w.factions[fid].alive):
		return "Your side has been defeated."
	if String(w.factions[fid].faction_def) != HUMAN_A:
		return "Only Modern Human sides can do this."
	var entrance := {}
	if cmd.has("building_id"):
		var err := common_error(w, cmd)
		if err != "":
			return err
		entrance = w.entities[int(cmd.building_id)]
	match String(DESIGN_COMMANDS[cmd.type].to):
		"design":
			return SimWorld.Design13.validate(w, cmd)
		"retrofit":
			return SimWorld.Retrofit13.validate(w, cmd, entrance)
		"blueprint":
			return SimWorld.Blueprint13.validate(w, cmd, entrance)
		"template":
			return SimWorld.Template13.validate(w, cmd)
	return SimWorld.Reorg13.validate(w, cmd)


static func _design_apply(w: SimWorld, cmd: Dictionary) -> void:
	var entrance: Dictionary = w.entities.get(int(cmd.get("building_id", -1)), {})
	match String(DESIGN_COMMANDS[cmd.type].to):
		"design":
			SimWorld.Design13.apply(w, cmd)
		"retrofit":
			SimWorld.Retrofit13.apply(w, cmd, entrance)
		"blueprint":
			SimWorld.Blueprint13.apply(w, cmd, entrance)
		"template":
			SimWorld.Template13.apply(w, cmd)
		_:
			SimWorld.Reorg13.apply(w, cmd)


# ---------------------------------------------------------------- tick and hooks
## world.gd step, after UnderstrikeFloor11.tick, only when on (C9).
static func tick(w: SimWorld) -> void:
	var net: Dictionary = w.sys_state[KEY]
	Stock13.reconcile(w)   # slice 2 step 0: the ledger fell below the located sum -> goods go up the lift (D5)
	if net.has("orders"):
		Stock13.intake(w)   # surface intake for standing orders (Q5)
	if w.tick % OWNER_SYNC_TICKS == 0:
		for id in _sorted(net.bunkers):
			var entrance: Dictionary = w.entities.get(id, {})
			if not entrance.is_empty() and int(entrance.owner) != int(net.bunkers[id].owner):
				Stock13.on_capture(w, entrance, int(net.bunkers[id].owner), int(entrance.owner))   # stock frozen / returned (Q16)
				if w.sys_state.has(SimWorld.Design13.KEY):   # slice 7
					SimWorld.Retrofit13.on_capture(w, entrance, int(net.bunkers[id].owner), int(entrance.owner))
					SimWorld.Blueprint13.on_capture(w, entrance, int(net.bunkers[id].owner), int(entrance.owner))
				net.bunkers[id].owner = int(entrance.owner)   # a capture: links check live owners (Links13.usable)
	if not net.links.is_empty():
		Links13.tick(w)
	if not net.trips.is_empty() or net.has("loads"):   # WP8a: a carrier load / unload waits with no trip
		Trips13.tick(w)
	Jam13.tick(w)   # s2-dbg52: nobody on a floor waits for ever
	if net.has("practice"):
		preload("res://sim/systems/practice13.gd").tick(w)   # NET-04: the scripted cave-in on the second trip
	Freight13.tick(w)   # slice 2: orders and shipments
	FullFloor13.tick(w)   # slice 2: upgrades and repair queues
	Raids13.tick(w)   # slice 2: link discovery and raids
	if w.sys_state.has(Rail13.KEY):
		Rail13.tick(w)   # slice 4: tracks, trains, freight lifts
		Attacks13.tick(w)   # slice 4: raiders on rail
		Command13.tick(w)   # slice 4: the command posts
		Signature13.tick(w)   # slice 4: who hears a bore to the surface
	if w.sys_state.has(AirTube13.KEY):
		AirTube13.tick(w)   # slice 5: tubes, portals, launch control
		AirWing13.tick(w)   # slice 5: aircraft, after the tube has moved on
	if w.sys_state.has(SimWorld.Design13.KEY):   # slice 7
		SimWorld.Design13.tick(w)
		SimWorld.Retrofit13.tick(w)
		SimWorld.Blueprint13.tick(w)
		SimWorld.Reorg13.tick(w)
	if w.sys_state.has("finds13"):
		for sys in S6:   # slice 6
			sys.tick(w)
	if w.sys_state.has(Maglev13.KEY):
		Maglev13.tick(w)   # slice 9: terminals, halls; its trains moved with Rail13's
	if w.sys_state.has(Far13.KEY):
		Far13.tick(w)   # slice 9
	if net.has("practice") and bool(w.cfg.get("practice13_s9", false)):
		preload("res://sim/systems/practice13_s9.gd").tick(w)   # PLAY-09


## First line of Understrike11.on_entrance_destroyed, before G12 destroys what is on the floors (C7).
static func on_entrance_destroyed(w: SimWorld, entrance: Dictionary, killer: int) -> void:
	var net: Dictionary = w.sys_state[KEY]
	var id := int(entrance.id)
	if w.sys_state.has("finds13"):
		for sys in S6:   # slice 6, while its portals still stand
			sys.on_entrance_destroyed(w, entrance)
	Stock13.on_destroyed(w, entrance)   # slice 2: its stock and held stock leave the ledger (D5)
	Maglev13.on_entrance_destroyed(w, entrance, killer)   # slice 9: the hall; Rail13's line takes the trains in it
	Rail13.on_entrance_destroyed(w, entrance, killer)   # slice 4: before its portals and floors go
	AirWing13.on_entrance_destroyed(w, entrance, killer)   # slice 5: aircraft below go with it, those outside look for a home
	AirTube13.on_entrance_destroyed(w, entrance, killer)   # slice 5
	if w.sys_state.has(SimWorld.Design13.KEY):   # slice 7: refits and plans end with the bunker
		SimWorld.Retrofit13.on_entrance_destroyed(w, entrance, killer)
		SimWorld.Blueprint13.on_entrance_destroyed(w, entrance, killer)
	for pid in _sorted(net.portals):
		if int(net.portals[pid].bunker) == id:
			net.portals.erase(pid)
	for floor in entrance.get("understrike_floors", []):
		floor.erase("net13_reserved")
	Trips13.on_entrance_destroyed(w, entrance, killer)
	Links13.on_entrance_destroyed(w, entrance, killer)
	net.bunkers.erase(id)   # last: trips and links still name the dead bunker in their reasons


## economy.gd, next to Understrike11.add_parked_population: units inside a link count once, for their owner.
static func add_transit_population(w: SimWorld, pop: Dictionary) -> void:
	var trips: Dictionary = w.sys_state[KEY].trips
	for id in _sorted(trips):
		var unit: Dictionary = trips[id].get("unit", {})
		if not unit.is_empty():
			U._count_vehicle_population([unit], pop)
	U._count_vehicle_population(Rail13.rider_units(w), pop)   # slice 4: in trains and freight lifts
	U._count_vehicle_population(AirWing13.units_below(w), pop)   # slice 5: aircraft in their hangars


## B-039: why `unit` cannot be parked at bunker `to`, in words that are true. Nothing free anywhere: "Bunker 2 has no free
## vehicle bay."; some free but fewer than the vehicle needs: "Bunker 2 has 1 free vehicle bay. The Leviathan needs 2.".
## A machine that cannot ride the lift is judged on the portal floor alone, and the text says so. `taken` (floor id -> bays)
## is what earlier orders of the same press already hold. "" when a bay fits (the same test as Trips13._pick_bay).
static func bay_refusal(w: SimWorld, to: int, portal_floor_id: int, unit: Dictionary, taken := {}) -> String:
	var dest: Dictionary = w.entities.get(to, {})
	var bays := Trips13._bays(unit)
	var lift_ok := Trips13._lift_ok(unit)
	var best := 0
	var closed: Array[String] = []   # B-055: floors it could use that are raided or being restored are named, not counted as full
	for floor in dest.get("understrike_floors", []):
		if int(floor.id) != portal_floor_id and not lift_ok:
			continue
		if Trips13._floor_closed(floor):
			closed.append(Trips13.floor_closed_words(w, dest, floor))
			continue
		best = maxi(best, FullFloor13.best_run(floor, int(taken.get(int(floor.id), 0))))   # G13: adjacent bays on a full floor
	if best >= bays:
		return ""
	var free := ("no usable vehicle bay" if not closed.is_empty() else "no free vehicle bay") if best <= 0 \
		else "%d free vehicle bay%s" % [best, "" if best == 1 else "s"]
	var where := "" if lift_ok else " on %s, its portal floor" % Trips13._b(dest, portal_floor_id)
	var need := "" if best <= 0 else " The %s needs %d." % [Content.unit(String(unit.def)).get("name", unit.def), bays]
	var why := ""
	for words in closed:
		why += " %s." % words
	return "%s has %s%s.%s%s" % [bunker_name(w, to), free, where, need, why]


# ---------------------------------------------------------------- count-once checker (C4, A6, A8, A18)
## Every broken invariant in plain words; [] when the network is consistent. For tests: callable every tick.
static func count_check(w: SimWorld) -> Array[String]:
	var errors: Array[String] = []
	var seen := {}          # unit id -> times found
	var where := {}         # unit id -> "surface" | "floor:<floor id>" | "lift:<entrance id>" | "infantry" | "trip:<id>"
	var held_pop := {}      # fid -> population of units held in bunkers or links, counted from the containers
	for fid in w.factions:
		held_pop[fid] = 0
	var entrance_ids: Array = []
	for id in _sorted(w.entities):
		var e: Dictionary = w.entities[id]
		if String(e.get("kind", "")) == "unit":
			_count_unit(e, "surface", seen, where)
		if String(e.get("def", "")) == U.ENTRANCE:
			entrance_ids.append(id)
	for id in entrance_ids:
		var entrance: Dictionary = w.entities[id]
		for floor in entrance.get("understrike_floors", []):
			for unit in floor.get("vehicles", []):
				_count_unit(unit, "floor:%d" % int(floor.id), seen, where)
			U._count_vehicle_population(floor.get("vehicles", []), held_pop)
		var lift_units: Array = entrance.get("understrike_lift", {}).get("units", [])
		for unit in lift_units:
			_count_unit(unit, "lift:%d" % int(id), seen, where)
		U._count_vehicle_population(lift_units, held_pop)
		for unit in U.bunked_infantry(entrance):
			_count_unit(unit, "infantry", seen, where)
		U._count_vehicle_population(U.bunked_infantry(entrance), held_pop)
	var net: Dictionary = w.sys_state.get(KEY, {})
	var trips: Dictionary = net.get("trips", {})
	for tid in _sorted(trips):
		var unit: Dictionary = trips[tid].get("unit", {})
		if not unit.is_empty():
			_count_unit(unit, "trip:%d" % int(tid), seen, where)
			U._count_vehicle_population([unit], held_pop)
	for r in Rail13.riders(w):   # slice 4
		_count_unit(r.unit, r.at, seen, where)
		U._count_vehicle_population([r.unit], held_pop)
	for unit in AirWing13.units_below(w):   # slice 5: aircraft below, with their loads
		_count_unit(unit, "hangar", seen, where)
		U._count_vehicle_population([unit], held_pop)
	# 1. every unit exactly once
	for uid in _sorted(seen):
		if int(seen[uid]) > 1:
			errors.append("Unit %d is held %d times." % [int(uid), int(seen[uid])])
	if net.is_empty():
		return errors
	# 2 and 4a. each trip's unit sits where its phase says, and nowhere else
	for tid in _sorted(trips):
		var trip: Dictionary = trips[tid]
		var phase := String(trip.phase)
		var uid := int(trip.unit_id)
		var at := String(where.get(uid, ""))
		var unit: Dictionary = trip.get("unit", {})
		if phase in ["to_portal", "to_bay"]:
			if not unit.is_empty():
				errors.append("Trip %d is in phase %s but still holds unit %d." % [int(tid), phase, uid])
			var bunker := int(trip.get("reserve", {}).get("entrance", -1)) if phase == "to_bay" \
				else int(net.portals.get(int(trip.get("portal", -1)), {}).get("bunker", -1))
			if bunker >= 0 and not _in_bunker(w, bunker, at):
				errors.append("Trip %d (%s): unit %d is at '%s', not in bunker %d." % [int(tid), phase, uid, at, bunker])
		elif unit.is_empty() or int(unit.id) != uid or at != "trip:%d" % int(tid):
			errors.append("Trip %d (%s): unit %d is at '%s', not in the trip." % [int(tid), phase, uid, at])
	# 3. reservations: each floor's sum matches the trips that name it
	var by_floor := {}
	for tid in _sorted(trips):
		var reserve: Dictionary = trips[tid].get("reserve", {})
		if not reserve.is_empty():
			by_floor[int(reserve.floor_id)] = int(by_floor.get(int(reserve.floor_id), 0)) + int(reserve.bays)
	Rail13.add_holds(w, by_floor)   # slice 4: bays held for trains and freight lifts
	errors.append_array(Rail13.check(w))
	errors.append_array(AirTube13.check(w))   # slice 5
	errors.append_array(AirWing13.check(w))   # slice 5
	errors.append_array(Maglev13.check(w))   # slice 9
	errors.append_array(Grid13.check(w))
	errors.append_array(Far13.check(w))
	for part in [SimWorld.Design13, SimWorld.Retrofit13, SimWorld.Blueprint13, SimWorld.Reorg13]:   # slice 7
		errors.append_array(part.audit(w))
	for id in entrance_ids:
		for floor in w.entities[id].get("understrike_floors", []):
			var held := Floor11.reserved_bays(floor)
			if held != int(by_floor.get(int(floor.id), 0)):
				errors.append("Floor %d holds %d reserved bays; its trips reserve %d." % [int(floor.id), held, int(by_floor.get(int(floor.id), 0))])
			if held > Floor11.arrival_bays(floor):
				errors.append("Floor %d has %d bays reserved, more than its %d." % [int(floor.id), held, Floor11.arrival_bays(floor)])
			by_floor.erase(int(floor.id))
	# 3b. A29 (B-067): no floor with holds keeps more than its arrival bays (a vehicle on a trip, or driving off to another floor, is passing through)
	var on_trip := {}
	for tid in _sorted(trips):
		on_trip[int(trips[tid].unit_id)] = true
	for id in entrance_ids:
		for floor in w.entities[id].get("understrike_floors", []):
			var held := Floor11.reserved_bays(floor)
			var staying := 0
			for unit in floor.get("vehicles", []):
				if not on_trip.has(int(unit.id)) and int(unit.get("uorder", {}).get("floor_id", floor.id)) == int(floor.id):
					staying += int(Content.unit(String(unit.def)).get("understrike_bays", 1))
			if held > 0 and staying + held > Floor11.arrival_bays(floor):
				errors.append("Floor %d holds %d bays of parked vehicles and %d reserved, more than its %d." % [int(floor.id), staying, held, Floor11.arrival_bays(floor)])
	for fid_floor in _sorted(by_floor):
		errors.append("Trips reserve %d bays on floor %d, which is gone." % [int(by_floor[fid_floor]), int(fid_floor)])
	# 4b. portals and links agree both ways (A8)
	for lid in _sorted(net.links):
		var link: Dictionary = net.links[lid]
		var live := 0
		for end in [int(link.a), int(link.b)]:
			if net.portals.has(end):
				live += 1
				if int(net.portals[end].link) != int(lid):
					errors.append("Link %d ends at portal %d, which names link %d." % [int(lid), end, int(net.portals[end].link)])
		if String(link.state) == "severed" and live != 1:
			errors.append("Severed link %d has %d live ends." % [int(lid), live])
	for pid in _sorted(net.portals):
		var lid := int(net.portals[pid].link)
		if lid >= 0 and (not net.links.has(lid) or (int(net.links[lid].a) != int(pid) and int(net.links[lid].b) != int(pid))):
			errors.append("Portal %d names link %d, which does not end there." % [int(pid), lid])
	# 4d. slice 2 (D3): a link's kept trip count matches a recount (absent = not kept yet)
	for lid in _sorted(net.links):
		if net.links[lid].has("load"):
			var n := Trips13._link_load(w, int(lid))
			if int(net.links[lid].load) != n:
				errors.append("Link %d keeps load %d; %d trips are in it." % [int(lid), int(net.links[lid].load), n])
	# 5. slice 2 invariant L: located stock is a part of the ledger (D5)
	errors.append_array(Stock13.check(w))
	# 4c. population: what the economy counts for units off the surface equals what the containers hold
	var counted := {}
	for fid in w.factions:
		counted[fid] = 0
	U.add_parked_population(w, counted)
	add_transit_population(w, counted)
	for fid in _sorted(counted):
		if int(counted[fid]) != int(held_pop[fid]):
			errors.append("Side %d: the economy counts %d population off the surface, the bunkers and links hold %d." \
				% [int(fid), int(counted[fid]), int(held_pop[fid])])
	return errors


static func _count_unit(unit: Dictionary, at: String, seen: Dictionary, where: Dictionary) -> void:
	var uid := int(unit.id)
	seen[uid] = int(seen.get(uid, 0)) + 1
	if not where.has(uid):
		where[uid] = at
	var cargo = unit.get("cargo", [])
	if cargo is Dictionary:   # slice 2 carrier (D3): {goods, vehicle}
		if not (cargo.get("vehicle", {}) as Dictionary).is_empty():
			_count_unit(cargo.vehicle, at, seen, where)
		return
	for inner in cargo:
		if inner is Dictionary:
			_count_unit(inner, at, seen, where)


## True when `at` (a _count_unit place) is a floor or the lift of bunker `entrance_id`.
static func _in_bunker(w: SimWorld, entrance_id: int, at: String) -> bool:
	if at == "lift:%d" % entrance_id:
		return true
	var entrance: Dictionary = w.entities.get(entrance_id, {})
	for floor in entrance.get("understrike_floors", []):
		if at == "floor:%d" % int(floor.id):
			return true
	return false
