extends RefCounted
## G13 slice 8, ANV-01 to ANV-03: the Anvil Drop Facility, its two dropships, and the carrying of vehicles.
## Data: content13/strike/anvil13.json (all numbers PROVISIONAL). Rule: sys_state.anvil13, made by Strike13.setup only when the
## match has strike13; without it nothing here runs. Modern Human only (Strike13.may_own, Strike13.ours).
## State
##   sys_state.anvil13 = {ver, ids: [every ship, ascending], yards: {building id: yard}}
##   yard = {fid, at: [x, y] top-left tile, ships: [id or -1, id or -1], ord: [order or {}, order or {}], apron: [vehicle id or -1] * 5,
##     gate: team the apron is open for or -1}; an order = {left, total, paid}. The two first ships come with the finished
##     building, once: a yard row is only made once and stays when the building changes hands. A lost ship is ordered again
##     (anvil_order) at the price and time of its production row; one is built at a time and waits without power or room.
##   ship e.anvil13 = {home, k: pad 0 / 1, ph, t: ticks left, n: ticks of this phase, m: roof missiles, sm: smoke charges} and, only
##     while they hold: job, nx (an order given during a phase, done after it), o (height of its spine above the load's ground line, metres),
##     yaw / to (what it turns and drifts to), sr (smoke reload), sk (smoke until tick), li (floodlights by hand), off (roof bay
##     held), hv (bunker whose heavy strip it is called to, slice 9), g {gun: cooldown}, bay {ph, t, n, tg}, rl (roof reload), low (went home for fuel), msg (why it waits), hp (last seen)
##   job = {t: home | land | pick | drop, u: vehicle, at: [x, y], bay: apron bay, yard: building id, then: job, tries}
## Orders in the middle of a phase: a new one breaks it off, also while the clamps or chains close: the vehicle stays where it stands and
##     stop leaves the ship hovering over it. Once the load is on the hook it stays there until it is set down. While the ship sets a load
##     down (SETTING), a carry, home or land order waits as `then` until the jaws are open; stop and every other order take that back.
## Phases: pad, lift, air, land, down (on open ground); picking up: over, clamp, up; setting down: lower, open, up.
## Movement flies it (air_low, straight lines); Combat fires the forward pods; the turrets, the nose ball and the roof bay fire here.
## The load rides in e.cargo like in every other transport: it left w.entities, Economy counts it there once, saves keep it, and when the
## ship is shot down Transport.sweep applies the rule of the other air transports (rules.transport.on_destroyed.air).
## begin() runs before the systems (orders, phases, yards), tick() right after Ugv13 (weapons, smoke, pad service).
## No class_name: preload by const.

const Strike13 = preload("res://sim/systems/strike13.gd")
const SimIndex = preload("res://sim/systems/sim_index.gd")
const HotState = preload("res://sim/hot_state.gd")
const Senses7 = preload("res://sim/systems/senses7.gd")

const KEY := "anvil13"
const YARD := "a_anvil_drop_facility"
const SHIPS := ["a_anvil_dropship", "a_anvil_dropship_2"]
const GROUND := ["pad", "down"]
const LOW := ["over", "clamp", "lower", "open"]
const SETTING := ["lower", "open"]
const BESIDE := 0.75          # tiles: on the apron the next vehicle stands one tile away, closer is in the way
const ASIDE := 6.0             # tiles it flies back after it has set a load down
const Q := 1.0 / 1024.0
const NEAR := 0.3            # tiles from its goal at which the ship starts to descend; it drifts the rest
const SCAN := 4              # ticks between two looks of a gun for a target
const RETRY := 10            # ticks between two looks at a blocked place
const ORDERS := ["anvil_carry", "anvil_drop", "anvil_home", "anvil_land", "anvil_smoke", "anvil_lights", "anvil_bay"]

const R_SHIP := "Select an Anvil Dropship."
const R_YARD := "Select an Anvil Drop Facility."
const R_LIVE := "Not available in Live mode."
const R_STORM := "Grounded by the storm."
const R_BLOCKED := "The ground there is blocked."
const R_UNITS := "Units are standing there."
const R_LAND := "The ship does not fit there: it needs 5 x 5 tiles of open ground."
const R_FULL := "The apron is full: it holds five vehicles, a mech takes two bays."
const W_POP := "Paused: population cap reached."
const W_POWER := "Paused: low power."


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


static func setup(w: SimWorld) -> void:
	w.sys_state[KEY] = {"ver": 1, "ids": [], "yards": {}}


static func rule() -> Dictionary:
	return Strike13.table("rules").anvil


static func is_ship(def_id) -> bool:
	return SHIPS.has(def_id)


# ================================================================ places
static func pad_pos(row: Dictionary, k: int) -> Vector2:
	var p: Array = rule().pads[k]
	return Vector2(float(row.at[0]) + float(p[0]), float(row.at[1]) + float(p[1])).snapped(Vector2(Q, Q))


## The middle of `need` bays from bay i on.
static func bay_pos(row: Dictionary, i: int, need: int) -> Vector2:
	var a: Array = rule().bays[i]
	var z: Array = rule().bays[i + need - 1]
	return Vector2(float(row.at[0]), float(row.at[1])) + (Vector2(float(a[0]), float(a[1])) + Vector2(float(z[0]), float(z[1]))) * 0.5


static func free_bay(row: Dictionary, need: int) -> int:
	for i in row.apron.size() - need + 1:
		if row.apron.slice(i, i + need).all(func(x): return int(x) < 0):
			return i
	return -1


static func _bay_of(row: Dictionary, uid: int) -> int:
	return row.apron.find(uid)


static func _bay_clear(row: Dictionary, uid: int) -> void:
	for i in row.apron.size():
		if int(row.apron[i]) == uid:
			row.apron[i] = -1


static func _bay_take(row: Dictionary, uid: int, need: int) -> int:
	_bay_clear(row, uid)
	var i := free_bay(row, need)
	if i >= 0:
		for j in need:
			row.apron[i + j] = uid
	return i


static func _apron_cells(at: Array) -> Array:
	var r: Array = rule().apron
	var out := []
	for y in int(r[3]):
		for x in int(r[2]):
			out.append(Vector2i(int(at[0]) + int(r[0]) + x, int(at[1]) + int(r[1]) + y))
	return out


# ================================================================ what it may lift
## {} or how the ship carries this kind of unit: {kind, offset_m, clear, bays, crouch}.
static func carry_of(def_id: String) -> Dictionary:
	var c: Dictionary = rule().carry
	var d := Content.unit(def_id)
	if d.is_empty() or c.never.has(def_id):
		return {}
	var own: Dictionary = c.units.get(def_id, {})
	if own.is_empty():
		if String(d.get("move_class", "")) != "vehicle" or float(d.get("speed", 0)) <= 0.0 or c.never_roles.has(String(d.get("role", ""))):
			return {}
		own = {"kind": "tank"}
	var out: Dictionary = c.kinds[own.kind].duplicate()
	out.merge(own, true)
	return out


## Lifted with the recovery chains: a vehicle that cannot drive.
static func disabled(u: Dictionary) -> bool:
	return (u.has("comp") and float(u.comp.get("mobility", 100)) <= 0.0) or (u.has("fuel") and float(u.fuel) <= 0.0)


## "" or why side fid's Anvil cannot lift u.
static func lift_reason(w: SimWorld, fid: int, u, ship_id := -1) -> String:
	if u == null or u.kind != "unit" or int(u.owner) != fid:
		return "Select one of your own tanks or mechs to lift."
	if carry_of(u.def).is_empty():
		return "The Anvil cannot lift this: it carries tanks, mechs and other ground vehicles."
	if not (u.get("cargo", []) as Array).is_empty():
		return "Unload it first: the Anvil does not lift a loaded transport."
	if u.has("garrisoned_in") or u.has("submerged") or u.has("bay_seq"):
		return "It is not standing in the open."
	for id in w.sys_state[KEY].ids:
		var o = w.entities.get(id)
		if o != null and int(id) != ship_id and _links(o[KEY]).any(func(j): return int(j.get("u", -1)) == int(u.id)):
			return "Another Anvil is already on its way to it."
	return ""


static func load_of(e: Dictionary):
	var c: Array = e.get("cargo", [])
	return null if c.is_empty() else c[0]


## Has a load that is not being set down: it cannot take the next job.
static func laden(e: Dictionary) -> bool:
	return load_of(e) != null and not SETTING.has(e[KEY].ph)


## The job of a ship and what comes after it, first to last.
static func _links(a: Dictionary) -> Array:
	var out := []
	var j: Dictionary = a.get("job", {})
	while not j.is_empty():
		out.append(j)
		j = j.get("then", {})
	return out


# ================================================================ free ground
static func _crowded(w: SimWorld, at: Vector2, r: float, skip: Array, apron := false) -> bool:
	for o in SimIndex.of(w, "unit"):
		if SimIndex.alive(w, o) and not skip.has(int(o.id)) and not o.has("garrisoned_in") \
				and Vector2(o.pos).distance_to(at) < (BESIDE if apron else r + float(Content.unit(o.def).get("radius", 0.3))) \
				and (not SimWorld.Movement.is_air(SimWorld.Movement.move_class(o)) or bool(o.get("air_landed", false))):
			return true
	return false


## "" or why u cannot be set down with its middle at `at`. On an apron bay only the vehicle's own tile and other units count.
static func drop_reason(w: SimWorld, e: Dictionary, u: Dictionary, at: Vector2, on_bay := false, apron := false) -> String:
	var c := w.cell_of(at)
	var r := 0 if on_bay else int(carry_of(u.def).get("clear", 0))
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			var q := c + Vector2i(x, y)
			if not w.in_bounds(q):
				return "That is outside the map."
			if not SimWorld.Movement.is_passable_e(w, u, q) or (not on_bay and SimWorld.Construction.building_at_cell(w, q)):
				return R_BLOCKED
	return R_UNITS if _crowded(w, at, float(Content.unit(u.def).get("radius", 0.6)), [int(e.id), int(u.id)], apron) else ""


## "" or why the ship cannot land on open ground at `at`.
static func land_reason(w: SimWorld, e: Dictionary, at: Vector2) -> String:
	if not w.in_bounds(w.cell_of(at)):
		return "That is outside the map."
	if not SimWorld.Air.landing_ok(w, w.cell_of(at), Content.unit(e.def), int(e.id)):
		return R_LAND
	for id in w.sys_state[KEY].ids:
		var o = w.entities.get(id)
		if o != null and int(id) != int(e.id) and GROUND.has(o[KEY].ph) and Vector2(o.pos).distance_to(at) < 5.0:
			return R_LAND
	return R_UNITS if _crowded(w, at, 2.0, [int(e.id)]) else ""


static func _open_ground(w: SimWorld, e: Dictionary):
	var c := w.cell_of(e.pos)
	for r in range(0, 13):
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				if maxi(absi(x), absi(y)) == r:
					var p := Vector2(c + Vector2i(x, y)) + Vector2(0.5, 0.5)
					if land_reason(w, e, p) == "":
						return p
	return null


# ================================================================ height of the ship's spine above the ground (metres)
static func cruise_m(e: Dictionary) -> float:
	var u = load_of(e)
	return float(rule().cruise_m) if u == null else maxf(float(rule().cruise_m), float(rule().swing_m) - float(carry_of(u.def).offset_m))


static func height_m(e: Dictionary) -> float:
	var a: Dictionary = e[KEY]
	var k := 1.0 - float(a.t) / maxf(1.0, float(a.n))
	k = k * k * (3.0 - 2.0 * k)
	var top := cruise_m(e)
	var ground := float(rule().ground_m)
	var low := float(a.get("o", 0.0))
	match String(a.ph):
		"pad", "down":
			return ground
		"lift":
			return lerpf(ground, top, k)
		"land":
			return lerpf(top, ground, k)
		"over", "lower":
			return lerpf(top, low, k)
		"clamp", "open":
			return low
		"up":
			return lerpf(low, top, k)
	return top


# ================================================================ before the systems
static func begin(w: SimWorld) -> void:
	var st: Dictionary = w.sys_state[KEY]
	for fid in w.factions:
		for b in w.buildings_of(int(fid), YARD):
			if b.built:
				_yard_step(w, st, b)
	var gone := []
	for bid in st.yards:
		if not w.entities.has(bid):
			gone.append(bid)
	for bid in gone:
		_gate(w, st.yards[bid], -1)
		st.yards.erase(bid)
	for id in st.ids.duplicate():
		var e = w.entities.get(id)
		if e == null:
			st.ids.erase(id)
		else:
			_ship_step(w, st, e)
	SimWorld.AnvilPad13.begin(w, st)   # ANV-04: gantries, fuel robots, Repair Mites


static func _gate(w: SimWorld, row: Dictionary, team: int) -> void:
	if int(row.gate) == team:
		return
	var cells := _apron_cells(row.at)
	SimWorld.Movement.set_gate(w, cells, -1, false)
	if team >= 0:
		SimWorld.Movement.set_gate(w, cells, team, false, true)
	row.gate = team


## Entry points (slice 9, LOG-05f). A landed, empty Anvil leaves the map for the maglev's heavy strip as one whole unit, and its yard keeps its place (_below); {} when it cannot.
static func take_below(w: SimWorld, id: int) -> Dictionary:
	var e = w.entities.get(id)
	if e == null or not is_ship(e.def) or not e.has(KEY) or e[KEY].ph != "down" or e[KEY].has("job") or e[KEY].has("nx") or load_of(e) != null:
		return {}
	SimWorld.Movement.stop_path(e)
	e.order = _hold()
	e.target = -1
	for k in ["patrol", "guard", "unload_order", "pickup"]:
		e.erase(k)
	for k in ["msg", "hv", "g", "bay", "o", "to", "yaw", "hp", "low"]:
		e[KEY].erase(k)
	w.entities.erase(id)
	w.sys_state[KEY].ids.erase(id)
	SimWorld.Transport._cache(w).carriers.erase(id)
	SimWorld.Transport._invalidate(w)
	return e


## The unit take_below gave is on the map again at `at`, landed, under its old id. False when there is no room.
static func come_up(w: SimWorld, unit: Dictionary, at: Vector2) -> bool:
	if land_reason(w, unit, at) != "":
		return false
	unit.pos = at.snapped(Vector2(Q, Q))
	unit.facing = 0.0
	unit.air_landed = true
	_phase(unit[KEY], "down", 0)
	SimWorld.Transport._reinsert(w, [unit])
	w.cache.erase("transport")
	HotState.touch(w, int(unit.id))
	var ids: Array = w.sys_state[KEY].ids
	ids.append(int(unit.id))
	ids.sort()
	return true


## A ship called to the heavy strip of `bunker` breaks off what it does and waits where it is; every other order takes `hv` off it again.
static func wait_for(w: SimWorld, e: Dictionary, bunker: int) -> void:
	var a: Dictionary = e[KEY]
	a.erase("nx")
	if a.has("job"):
		_end_job(w, e, a)
	if not GROUND.has(a.ph):
		_break_off(w, e, a)
	_halt(w, e)
	a.hv = bunker


static func let_go(w: SimWorld, e: Dictionary, bunker: int) -> void:
	var a: Dictionary = e[KEY]
	if int(a.get("hv", -1)) != bunker:
		return
	a.erase("hv")
	if a.has("job") and _links(a).any(func(j): return j.has("hvy13")):
		_end_job(w, e, a)
		if a.ph == "land":
			_break_off(w, e, a)
		_halt(w, e)


## Just come up: it clears the pad and flies home. Without a pad of its own, or in a storm, it stays landed.
static func fly_home(w: SimWorld, e: Dictionary) -> void:
	if home_row(w, e) == null:
		_find_home(w, w.sys_state[KEY], e, e[KEY])
	if home_row(w, e) != null and not SimWorld.Env12.storm(w):
		_start(w, e, {"t": "home"})


## "" or where a ship is that is not on the map and not lost either.
static func _below(w: SimWorld, id: int) -> String:
	if id < 0 or not w.sys_state.has("maglev13"):
		return ""
	var bunker: int = SimWorld.Network13.Maglev13.MagHeavy13.bunker_of(w, id)
	return "" if bunker < 0 else "Below, in the heavy strip of %s" % SimWorld.Network13.Rail13.name_of(w, bunker)


static func _yard_step(w: SimWorld, st: Dictionary, b: Dictionary) -> void:
	var fid := int(b.owner)
	var ours := Strike13.ours(w, fid)
	var row = st.yards.get(int(b.id))
	if row == null:
		if not ours:
			return
		row = {"fid": fid, "at": [int(b.cell.x), int(b.cell.y)], "ships": [-1, -1], "ord": [{}, {}], "apron": [-1, -1, -1, -1, -1], "gate": -1}
		st.yards[int(b.id)] = row
		for k in 2:
			_new_ship(w, st, b, row, k)
	if int(row.fid) != fid:   # taken: the ships and the money stay with the old side
		row.fid = fid
		row.ships = [-1, -1]
		row.ord = [{}, {}]
		row.apron = [-1, -1, -1, -1, -1]
	_gate(w, row, SimWorld.Movement.team_of(w, b) if ours else -1)
	for k in 2:
		if int(row.ships[k]) >= 0 and not w.entities.has(int(row.ships[k])) and _below(w, int(row.ships[k])) == "":
			row.ships[k] = -1
	if not ours:
		return
	if (w.tick + int(b.id)) % RETRY == 0:
		_apron_step(w, st, b, row)
	for k in 2:
		if not row.ord[k].is_empty():
			_order_step(w, st, b, row, k)
			return


## A bay is free again when its vehicle is dead or went somewhere else.
static func _apron_step(w: SimWorld, st: Dictionary, b: Dictionary, row: Dictionary) -> void:
	for i in row.apron.size():
		var uid := int(row.apron[i])
		if uid < 0 or _bay_of(row, uid) != i:
			continue
		var u = w.entities.get(uid)
		var keep := false
		for id in st.ids:   # on its way on a hook, or about to be
			var e = w.entities.get(id)
			if e != null and _links(e[KEY]).any(func(j): return int(j.get("u", -1)) == uid and int(j.get("yard", -1)) == int(b.id)):
				keep = true
		if u != null and not keep:
			var at := bay_pos(row, i, int(carry_of(u.def).get("bays", 1)))
			keep = Vector2(u.pos).distance_to(at) < 1.0 or (u.order.type == "move" and Vector2(u.order.target).distance_to(at) < 1.0)
		if not keep:
			_bay_clear(row, uid)


static func _new_ship(w: SimWorld, st: Dictionary, b: Dictionary, row: Dictionary, k: int) -> void:
	var fid := int(b.owner)
	var id := w.spawn_unit(SHIPS[k], fid, pad_pos(row, k))
	var e: Dictionary = w.entities[id]
	e.facing = 0.0
	e.air_landed = true
	e.order = _hold()
	e[KEY] = {"home": int(b.id), "k": k, "ph": "pad", "t": 0, "n": 0, "m": int(rule().bay.missiles), "sm": int(rule().smoke.charges)}
	row.ships[k] = id
	st.ids.append(id)
	var f: Dictionary = w.factions[fid]
	f.pop = int(f.pop) + int(Content.unit(SHIPS[k]).pop)
	w.emit("AnvilDelivered", {"id": id, "building_id": int(b.id), "owner": fid})


## Why the facility's work stands still, "" when it runs.
static func _stopped(w: SimWorld, b: Dictionary) -> String:
	if b.has("sab12") and SimWorld.Ops12.sabotaged(w, b):
		return "Sabotaged: repairs under way"
	if SimWorld.CoalitionDark10.blackout_power_cut(w, int(b.id)):
		return "Paused: blackout."
	var f: Dictionary = w.factions[int(b.owner)]
	return W_POWER if int(f.power_use) > int(f.power_prod) else ""


static func _order_step(w: SimWorld, st: Dictionary, b: Dictionary, row: Dictionary, k: int) -> void:
	var o: Dictionary = row.ord[k]
	if _stopped(w, b) != "":
		return
	o.left = maxi(0, int(o.left) - 1)
	var f: Dictionary = w.factions[int(b.owner)]
	if int(o.left) > 0 or int(f.pop) + int(Content.unit(SHIPS[k]).pop) > int(f.pop_cap):
		return
	row.ord[k] = {}
	_new_ship(w, st, b, row, k)
	f.stats.trained += 1
	w.emit("ProductionCompleted", {"building_id": int(b.id), "item": SHIPS[k], "unit_ids": [int(row.ships[k])], "owner": int(b.owner)})


# ================================================================ one ship
static func _hold() -> Dictionary:
	return {"type": "anvil", "anvil": 1}


static func _phase(a: Dictionary, ph: String, n: int) -> void:
	a.ph = ph
	a.t = n
	a.n = n


static func _halt(w: SimWorld, e: Dictionary) -> void:
	SimWorld.Movement.stop_path(e)
	e.order = _hold()
	HotState.touch(w, int(e.id))


static func home_row(w: SimWorld, e: Dictionary):
	var row = w.sys_state[KEY].yards.get(int(e[KEY].home))
	return row if row != null and int(row.ships[int(e[KEY].k)]) == int(e.id) else null


static func _ship_step(w: SimWorld, st: Dictionary, e: Dictionary) -> void:
	var a: Dictionary = e[KEY]
	if home_row(w, e) == null and (w.tick + int(e.id)) % 20 == 0:
		_find_home(w, st, e, a)
	var air := String(a.ph) == "air"
	if not e.order.has("anvil"):
		if air:
			_own_order(w, e, a)
		else:
			_defer(w, e, a)
	if not _fuel(w, e, a):
		return
	if a.ph == "air":
		if a.has("job"):
			_fly(w, e, a)
		return
	if GROUND.has(a.ph):
		e.cd_ticks = maxi(int(e.get("cd_ticks", 0)), 2)   # holds its fire on the ground
		if a.ph == "pad" and home_row(w, e) == null:
			a.erase("job")
			_take_off(w, e, a)   # the yard is gone from under it
		return
	_ease(w, e, a)
	a.t = maxi(0, int(a.t) - 1)
	if int(a.t) == 0:
		_phase_done(w, e, a)


## A yard of this side with an empty pad of this ship's number.
static func _find_home(w: SimWorld, st: Dictionary, e: Dictionary, a: Dictionary) -> void:
	for bid in st.yards:
		var row: Dictionary = st.yards[bid]
		if int(row.fid) == int(e.owner) and int(row.ships[int(a.k)]) < 0 and row.ord[int(a.k)].is_empty() and Strike13.ours(w, int(e.owner)):
			row.ships[int(a.k)] = int(e.id)
			a.home = int(bid)
			return


## In the air with an order that is not ours: an arrival (idle at the goal) goes on, anything else ends the job.
static func _own_order(w: SimWorld, e: Dictionary, a: Dictionary) -> void:
	if not a.has("job"):
		a.erase("hv")
		return
	var goal = _goal(w, e, a.job)
	if e.order.type == "idle" and goal != null and Vector2(e.pos).distance_to(goal) < NEAR:
		_halt(w, e)
		return
	a.erase("hv")
	_end_job(w, e, a)


## An order in the middle of a phase: finish or break off the phase, then do it.
static func _defer(w: SimWorld, e: Dictionary, a: Dictionary) -> void:
	var o: Dictionary = e.order.duplicate(true)
	var stop: bool = o.type in ["idle", "stop", "hold"]
	_halt(w, e)
	a.erase("nx")
	a.erase("hv")
	if stop and (GROUND.has(a.ph) or a.ph in ["lift", "land"]):
		return   # goes on landing or taking off
	if not stop:
		a.nx = o
	if a.ph == "open":
		_unplan(w, a)   # the load is as good as on the ground: finishes, then the new order
		return
	_end_job(w, e, a)
	_break_off(w, e, a)


static func _end_job(w: SimWorld, e: Dictionary, a: Dictionary) -> void:
	_bays_back(w, _links(a))
	a.erase("job")
	a.erase("msg")
	HotState.mark(w, int(e.id))


## Takes back what the ship would do after its job.
static func _unplan(w: SimWorld, a: Dictionary) -> void:
	_bays_back(w, _links(a).slice(1))
	a.get("job", {}).erase("then")


## The apron bays kept for these jobs are free again.
static func _bays_back(w: SimWorld, links: Array) -> void:
	for j in links:
		var row = w.sys_state[KEY].yards.get(int(j.get("yard", -1)))
		if row != null:
			_bay_clear(row, int(j.u))


## From a phase near the ground back to flying height.
static func _break_off(w: SimWorld, e: Dictionary, a: Dictionary) -> void:
	match String(a.ph):
		"pad", "down":
			_take_off(w, e, a)
		"land":
			var done := 1.0 - float(a.t) / maxf(1.0, float(a.n))
			_phase(a, "lift", int(rule().lift_ticks))
			a.t = maxi(1, int(float(a.n) * done))
		"over", "lower":
			var k := 1.0 - float(a.t) / maxf(1.0, float(a.n))
			_phase(a, "up", int(rule().up_ticks))
			a.t = maxi(1, int(float(a.n) * k))
		"clamp":
			_phase(a, "up", int(rule().up_ticks))


static func _take_off(w: SimWorld, e: Dictionary, a: Dictionary) -> void:
	e.erase("air_landed")
	a.erase("to")
	_phase(a, "lift", int(rule().lift_ticks))
	HotState.touch(w, int(e.id))
	w.emit("AnvilTakeOff", {"id": int(e.id), "owner": int(e.owner), "pos": e.pos})


## Burns fuel in the air. False when the ship is gone.
static func _fuel(w: SimWorld, e: Dictionary, a: Dictionary) -> bool:
	if GROUND.has(a.ph):
		return true
	var r: Dictionary = rule().fuel
	var use := float(r.per_second) * (float(r.loaded_mult) if load_of(e) != null else 1.0) * SimWorld.DT
	e.fuel = maxf(0.0, snappedf(float(e.fuel) - use, Q))
	var full := float(Content.unit(e.def).fuel_max)
	if float(e.fuel) <= 0.0 and a.ph != "land":
		w.emit("AircraftCrashed", {"id": int(e.id), "owner": int(e.owner), "pos": e.pos})
		w.destroy(int(e.id), "crashed")
		return false
	if a.ph != "air":
		return true
	var reserve := full * float(r.reserve_frac)
	var again := full * float(r.again_frac)
	if float(e.fuel) > full * float(r.home_frac) or (float(e.fuel) > reserve and String(a.get("low", "")) == "out"):
		a.erase("low")   # refuelled, by whatever it was: the next empty tank is a first one again
	if float(e.fuel) <= reserve:   # down on the nearest open ground, the load first
		if (w.tick + int(e.id)) % RETRY == 0 and not _coming_down(w, e, a):
			var at = _open_ground(w, e)
			if at != null:
				a.low = "out"
				_end_job(w, e, a)
				var j := {"t": "land", "at": [at.x, at.y], "em": 1}
				var u = load_of(e)
				var home := u != null and home_row(w, e) != null and _in_reach(w, e)
				a.job = j if u == null else {"t": "drop", "u": int(u.id), "at": [at.x, at.y], "em": 1, "then": {"t": "home"} if home else {"t": "land", "at": [at.x, at.y + 3.0]}}
				_go(w, e, a)
				w.emit("AnvilLowFuel", {"id": int(e.id), "owner": int(e.owner), "to": "home" if home else "ground", "load": u != null})
	elif float(e.fuel) <= full * float(r.home_frac) and not a.has("job") and load_of(e) == null and home_row(w, e) != null \
			and (not a.has("low") or (a.low == "home" and float(e.fuel) <= again)):   # called off by the player: once more at half of that
		a.low = "home" if float(e.fuel) > again else "again"
		a.job = {"t": "home"}
		_go(w, e, a)
		w.emit("AnvilLowFuel", {"id": int(e.id), "owner": int(e.owner), "to": "home", "load": false})
	return true


## With its last fuel: already on the way down, or (once it has landed empty) on an order that ends within reach. Anything else
## would end in a crash.
static func _coming_down(w: SimWorld, e: Dictionary, a: Dictionary) -> bool:
	if a.has("job"):
		if a.job.has("em"):
			return true
		var goal = _goal(w, e, a.job)
		return a.job.t in ["home", "land"] and goal != null and _reaches(e, goal)
	return a.get("low", "") == "out" and e.order.type == "move" and _reaches(e, e.order.target)


static func _in_reach(w: SimWorld, e: Dictionary) -> bool:
	return _reaches(e, pad_pos(home_row(w, e), int(e[KEY].k)))


static func _reaches(e: Dictionary, goal: Vector2) -> bool:
	return Vector2(e.pos).distance_to(goal) / float(Content.unit(e.def).speed) * float(rule().fuel.per_second) * 1.3 + 8.0 < float(e.fuel)


# ---------------------------------------------------------------- the job in the air
static func _goal(w: SimWorld, e: Dictionary, j: Dictionary):
	match String(j.t):
		"home":
			var row = home_row(w, e)
			return null if row == null else pad_pos(row, int(e[KEY].k))
		"pick":
			var u = w.entities.get(int(j.u))
			return null if u == null else Vector2(u.pos)
	return Vector2(float(j.at[0]), float(j.at[1]))


static func _go(w: SimWorld, e: Dictionary, a: Dictionary) -> void:
	var goal = _goal(w, e, a.job)
	if goal == null:
		_end_job(w, e, a)
		_halt(w, e)
		return
	HotState.set_target(w, int(e.id), -1)
	e.order = {"type": "move", "target": goal, "anvil": 1}
	SimWorld.Movement.order_path(w, e, goal)


static func _fail(w: SimWorld, e: Dictionary, a: Dictionary, why: String) -> void:
	_end_job(w, e, a)
	a.msg = why
	_halt(w, e)
	w.emit("AnvilOrderFailed", {"id": int(e.id), "owner": int(e.owner), "reason": why})


static func _fly(w: SimWorld, e: Dictionary, a: Dictionary) -> void:
	var j: Dictionary = a.job
	var goal = _goal(w, e, j)
	if goal == null:
		_fail(w, e, a, "The vehicle is gone." if j.t == "pick" else "Its landing pad is gone.")
		return
	if j.t == "pick":
		var why := lift_reason(w, int(e.owner), w.entities[int(j.u)], int(e.id))
		if why != "":
			_fail(w, e, a, why)
			return
	if Vector2(e.pos).distance_to(goal) >= NEAR:
		if e.order.type != "move" or (Vector2(e.order.target).distance_to(goal) > 0.4 and (w.tick + int(e.id)) % RETRY == 0):
			_go(w, e, a)
		return
	if e.order.type == "move":
		_halt(w, e)
	if j.has("tries") and (w.tick + int(e.id)) % RETRY != 0:
		return
	match String(j.t):
		"home":
			a.yaw = 0.0
			a.to = [goal.x, goal.y]
			_phase(a, "land", int(rule().land_ticks))
		"land":
			var why := land_reason(w, e, goal)
			if why != "":
				_wait(w, e, a, why)
				return
			a.erase("yaw")
			a.to = [goal.x, goal.y]
			_phase(a, "land", int(rule().land_ticks))
		"pick":
			var u: Dictionary = w.entities[int(j.u)]
			SimWorld.Movement.stop_path(u)
			u.order = {"type": "idle"}
			HotState.touch(w, int(u.id))
			if u.has("jugg13"):
				SimWorld.Jugg13.crouch_for(w, u, int(e.id))
			a.o = -float(carry_of(u.def).offset_m)
			a.yaw = float(u.facing)
			a.to = [goal.x, goal.y]
			_phase(a, "over", int(rule().over_ticks))
		"drop":
			var u = load_of(e)
			if u == null:
				_fail(w, e, a, "There is nothing on the hook.")
				return
			var why := drop_reason(w, e, u, goal, j.has("bay"), j.has("yard"))
			if why != "":
				_wait(w, e, a, why)
				return
			a.o = -float(carry_of(u.def).offset_m)
			a.erase("yaw")
			if j.has("bay"):
				a.yaw = -PI / 2.0
			a.to = [goal.x, goal.y]
			_phase(a, "lower", int(rule().over_ticks))
	j.erase("tries")
	a.erase("msg")


## The place is taken: hover and look again, give up after a while. A load stays on the hook.
static func _wait(w: SimWorld, e: Dictionary, a: Dictionary, why: String) -> void:
	var j: Dictionary = a.job
	j.tries = int(j.get("tries", 0)) + 1
	a.msg = "Waiting: " + why.to_lower().left(1) + why.substr(1)
	if int(j.tries) >= int(rule().give_up_tries):
		_fail(w, e, a, why)


# ---------------------------------------------------------------- phases
static func _ease(w: SimWorld, e: Dictionary, a: Dictionary) -> void:
	var p: Vector2 = e.pos
	var f := float(e.facing)
	if a.has("to"):
		p = p.move_toward(Vector2(float(a.to[0]), float(a.to[1])), 0.02).snapped(Vector2(Q, Q))
		if int(a.t) <= 1:
			p = Vector2(float(a.to[0]), float(a.to[1])).snapped(Vector2(Q, Q))
	if a.has("yaw"):
		f = snappedf(rotate_toward(f, float(a.yaw), 0.08), Q)
	if p != e.pos or f != float(e.facing):
		e.pos = p
		e.facing = f
		HotState.touch(w, int(e.id))


static func _phase_done(w: SimWorld, e: Dictionary, a: Dictionary) -> void:
	var j: Dictionary = a.get("job", {})
	match String(a.ph):
		"lift", "up":
			_phase(a, "air", 0)
			for k in ["to", "yaw"]:
				a.erase(k)
			if load_of(e) == null:
				a.erase("o")
			if a.has("nx"):
				_resume(w, e, a)
			elif a.has("job"):
				_go(w, e, a)
		"land":
			e.air_landed = true
			_phase(a, "pad" if j.get("t", "") == "home" else "down", 0)
			for k in ["to", "yaw", "job", "msg"]:
				a.erase(k)
			HotState.touch(w, int(e.id))
			w.emit("AnvilLanded", {"id": int(e.id), "owner": int(e.owner), "pos": e.pos})
		"over":
			var why := _hook_reason(w, e, j)
			if why != "":
				_fail(w, e, a, why)
				_phase(a, "up", int(rule().up_ticks))
				return
			if w.entities[int(j.u)].has("jugg13") and not SimWorld.Jugg13.crouch_for(w, w.entities[int(j.u)], int(e.id)):
				a.t = 1   # hangs over it until it is down
				return
			_phase(a, "clamp", int(rule().recover_ticks if disabled(w.entities[int(j.u)]) else rule().clamp_ticks))
		"clamp":
			var why := _hook_reason(w, e, j)
			if why != "":
				_fail(w, e, a, why)
			else:
				var u: Dictionary = w.entities[int(j.u)]
				SimWorld.Transport._load(w, SimWorld.Transport._cache(w), e, u)
				w.emit("AnvilLifted", {"id": int(e.id), "unit": int(u.id), "owner": int(e.owner), "pos": e.pos})
				a.erase("job")
				if j.has("then"):
					a.job = j.then
			_phase(a, "up", int(rule().up_ticks))
		"lower":
			var u = load_of(e)
			var why := drop_reason(w, e, u, e.pos, j.has("bay"), j.has("yard"))
			if why != "":
				_wait(w, e, a, why)
				if a.has("job"):
					_phase(a, "lower", RETRY)
					a.t = RETRY
					a.n = RETRY * 1000   # stays low while it looks again
				else:
					_phase(a, "up", int(rule().up_ticks))
				return
			a.erase("msg")
			_phase(a, "open", int(rule().open_ticks))
		"open":
			_put_down(w, e, load_of(e))
			a.erase("job")
			if j.has("then"):
				a.job = j.then
			elif not a.has("nx"):   # makes room: a click on the unloaded vehicle must not hit the ship over it
				var aside := Vector2(e.pos) - Vector2.from_angle(float(e.facing)) * ASIDE
				a.nx = {"type": "move", "target": aside.clamp(Vector2(2, 2), Vector2(w.map.w - 2, w.map.h - 2)).snapped(Vector2(Q, Q))}
			_phase(a, "up", int(rule().up_ticks))


static func _hook_reason(w: SimWorld, e: Dictionary, j: Dictionary) -> String:
	var u = w.entities.get(int(j.get("u", -1)))
	if u == null:
		return "The vehicle is gone."
	return "The vehicle drove away." if Vector2(u.pos).distance_to(e.pos) > 0.6 else lift_reason(w, int(e.owner), u, int(e.id))


static func _resume(w: SimWorld, e: Dictionary, a: Dictionary) -> void:
	var o: Dictionary = a.nx
	a.erase("nx")
	e.order = o
	if o.get("target") is Vector2:
		if not SimWorld.Movement.order_path(w, e, o.target):
			e.order = {"type": "idle"}


## The load comes off the hook exactly where it hangs, under its old id.
static func _put_down(w: SimWorld, e: Dictionary, u: Dictionary) -> void:
	var T := SimWorld.Transport
	(e.cargo as Array).erase(u)
	SimWorld.Movement.stop_path(u)
	u.pos = e.pos
	u.facing = e.facing
	u.order = {"type": "idle"}
	u.target = -1
	T._cache(w).cargo_of.erase(int(u.id))
	T._reinsert(w, [u])
	HotState.touch(w, int(u.id))
	w.emit("UnitUnloaded", {"id": int(u.id), "carrier": int(e.id), "owner": int(u.owner), "pos": u.pos, "cause": "anvil"})


# ================================================================ after Combat: guns, roof bay, smoke, service
static func tick(w: SimWorld) -> void:
	if not on(w):
		return
	for id in w.sys_state[KEY].ids:
		var e = w.entities.get(id)
		if e == null:
			continue
		var a: Dictionary = e[KEY]
		_smoke_step(w, e, a)
		if a.ph == "pad":
			_service(w, e, a)
		elif not a.ph in ["down", "lift", "land"]:
			step_guns(w, e, a, rule().guns)
		bay_step(w, e, a, rule().bay, "anvil_bay", not a.has("off") and not a.ph in ["pad", "down", "lift", "land"])


## Stats of a gun by weapon, kept with the match (B-328: no static table that fills while the view may read it).
static func gun_stats(w: SimWorld, e: Dictionary, wid: String) -> Dictionary:
	var known: Dictionary = w.cache.get_or_add("anvil_guns", {})
	if not known.has(wid):
		var wd := Content.weapon(wid)
		var s: Dictionary = SimWorld.Combat.stats(e).duplicate()
		for k in ["range", "cooldown", "accuracy", "damage"]:
			s[k] = float(wd[k])
		var low := bool(wd.get("anti_air_low", false))
		s.merge({"weapon": wid, "cls": String(wd["class"]), "setup": 0, "salvo": 1, "splash": float(wd.get("splash", 0)), "guided": bool(wd.get("guided", false)),
			"indirect": bool(wd.get("indirect", false)), "min_range": 0.0, "air_only": bool(wd.get("air_only", false)), "aa": low, "aa_low": low, "aa_high": false}, true)
		known[wid] = s
	return known[wid]


static func _find_target(w: SimWorld, e: Dictionary, s: Dictionary):
	var C := SimWorld.Combat
	var fid := int(e.owner)
	var r: float = float(s.range) * C._rm(w, e, s)
	if int(e.target) >= 0:
		var m = C._valid_target(w, fid, int(e.target), s)
		if m != null and C.dist_to(e.pos, m) <= r:
			return m
	if (w.tick + int(e.id)) % SCAN != 0:
		return null
	var best = null
	var best_d := INF
	for c in SimWorld.G4bMech.near_units(w, e.pos, r):
		if not w.is_enemy(fid, int(c.owner)):
			continue
		var d := Vector2(c.pos).distance_squared_to(e.pos)
		if (d < best_d or (d == best_d and int(c.id) < int(best.id))) and C._valid_target(w, fid, int(c.id), s) != null:
			best = c
			best_d = d
	return best


## One shot of an extra weapon through Combat._fire, which works on one cooldown: lend it ours, then give it back. The ticks
## until the next shot, 0 when it did not fire.
static func _shoot(w: SimWorld, e: Dictionary, s: Dictionary, t: Dictionary) -> int:
	var kept := {}
	for k in ["cd_ticks", "cooldown", "ammo", "salvo_left"]:
		if e.has(k):
			kept[k] = e[k]
	e.cd_ticks = 0
	var n := w.events.size()
	SimWorld.Combat._fire(w, e, s, t)
	var cd := int(e.cd_ticks)
	for k in ["cd_ticks", "cooldown", "ammo", "salvo_left"]:
		e.erase(k)
	e.merge(kept, true)
	for i in range(n, w.events.size()):
		if w.events[i].type == "ShotFired" and int(w.events[i].shooter) == int(e.id):
			return maxi(1, cd)
	return 0


## The guns of a hull that aim for themselves, `guns` = [[name, weapon id], ...], cooldowns in a.g. The name of one that fired, or "".
static func step_guns(w: SimWorld, e: Dictionary, a: Dictionary, guns: Array) -> String:
	var fired := ""
	var g: Dictionary = a.get("g", {})
	for row in guns:
		var left := int(g.get(row[0], 0)) - 1
		if left > 0:
			g[row[0]] = left
			continue
		g.erase(row[0])
		var s := gun_stats(w, e, String(row[1]))
		var t = _find_target(w, e, s)
		if t != null:
			var cd := _shoot(w, e, s, t)
			if cd > 0:
				g[row[0]] = cd
				fired = String(row[0])
	if g.is_empty():
		a.erase("g")
	else:
		a.g = g
	return fired


## The roof bay (and the Juggernaut's flank pods): rises, fires a salvo of weapon `wid`, goes back in and reloads, numbers in `r`.
## may = it is allowed out now.
static func bay_step(w: SimWorld, e: Dictionary, a: Dictionary, r: Dictionary, wid: String, may: bool) -> void:
	if not a.has("bay"):
		if int(a.get("rl", 0)) > 0:
			a.rl = int(a.rl) - 1
			if int(a.rl) == 0:
				a.erase("rl")
			return
		if not may or int(a.m) <= 0:
			return
		var t = _find_target(w, e, gun_stats(w, e, wid))
		if t != null:
			a.bay = {"ph": "rise", "t": int(r.move_ticks), "n": 0, "tg": int(t.id)}
		return
	var b: Dictionary = a.bay
	b.t = maxi(0, int(b.t) - 1)
	if int(b.t) > 0:
		return
	match String(b.ph):
		"rise":
			b.ph = "fire"
		"fire":
			var s := gun_stats(w, e, wid)
			var t = SimWorld.Combat._valid_target(w, int(e.owner), int(b.tg), s)
			if t == null or SimWorld.Combat.dist_to(e.pos, t) > float(s.range):
				t = _find_target(w, e, s)
			if t != null and int(b.n) < int(r.salvo) and int(a.m) > 0 and may and int(b.get("w", 0)) < 20:
				b.tg = int(t.id)
				if _shoot(w, e, s, t) > 0:
					b.n = int(b.n) + 1
					a.m = int(a.m) - 1
					b.t = int(r.gap_ticks)
				else:
					b.w = int(b.get("w", 0)) + 1   # no free line: a second, then back in
			else:
				b.ph = "in"
				b.t = int(r.move_ticks)
		"in":
			a.erase("bay")
			if int(b.n) > 0:
				a.rl = int(r.reload_ticks)


static func fire_smoke(w: SimWorld, e: Dictionary) -> void:
	var a: Dictionary = e[KEY]
	var r: Dictionary = rule().smoke
	a.sm = int(a.sm) - 1
	a.sk = w.tick + int(r.secs) * SimWorld.TICK_RATE
	if not a.has("sr"):
		a.sr = int(r.reload_ticks)
	Senses7.add_smoke(w, e.pos, float(r.radius), float(r.secs))
	w.emit("AnvilSmoke", {"id": int(e.id), "owner": int(e.owner), "pos": e.pos})


## Smoke charges come back on a timer; a ship hit while it hangs low over a load fires one by itself.
static func _smoke_step(w: SimWorld, e: Dictionary, a: Dictionary) -> void:
	if a.has("sk") and w.tick >= int(a.sk):
		a.erase("sk")
	if a.has("sr"):
		a.sr = int(a.sr) - 1
		if int(a.sr) <= 0:
			a.erase("sr")
			a.sm = int(a.sm) + 1
			if int(a.sm) < int(rule().smoke.charges):
				a.sr = int(rule().smoke.reload_ticks)
	if LOW.has(a.ph):
		if float(e.hp) < float(a.get("hp", e.hp)) and int(a.sm) > 0 and not a.has("sk"):
			fire_smoke(w, e)
		a.hp = float(e.hp)
	else:
		a.erase("hp")


## The twin fuel station and the loaders serve a ship on its own pad, out of the side's stock, while the facility has power.
static func _service(w: SimWorld, e: Dictionary, a: Dictionary) -> void:
	var r: Dictionary = rule().service
	if (w.tick + int(e.id)) % int(r.every_ticks) != 0:
		return
	var b = w.entities.get(int(a.home))
	if b == null or _stopped(w, b) != "":
		return
	var d := Content.unit(e.def)
	var fid := int(e.owner)
	var want := mini(int(ceil(float(d.fuel_max) - float(e.fuel))), int(r.fuel))
	e.fuel = minf(float(d.fuel_max), float(e.fuel) + float(SimWorld.Air._draw(w, fid, "fuel", want)))
	e.ammo = int(e.ammo) + int(SimWorld.Air._draw(w, fid, "ammo", mini(int(d.ammo_max) - int(e.ammo), int(r.ammo))))
	if int(a.m) < int(rule().bay.missiles) and (w.tick / int(r.every_ticks)) % int(r.missile_every) == 0 \
			and w.can_afford(fid, {"ammo": int(r.missile_ammo)}) == "" and w.spend(fid, {"ammo": int(r.missile_ammo)}, "air_service"):
		a.m = int(a.m) + 1
	if float(e.fuel) >= float(d.fuel_max) * 0.5:
		a.erase("low")


# ================================================================ orders
static func _ships(w: SimWorld, cmd: Dictionary) -> Array:
	var out := []
	for id in cmd.get("unit_ids", []):
		var e = w.entities.get(int(id))
		if e != null and is_ship(e.def) and e.has(KEY) and int(e.owner) == int(cmd.issuer):
			out.append(e)
	return out


static func _pt(v):
	if v is Vector2:
		return v
	return Vector2(float(v[0]), float(v[1])) if v is Array and v.size() >= 2 else null


static func _yard_of(w: SimWorld, cmd: Dictionary):
	var b = w.entities.get(int(cmd.get("building_id", -1)))
	return b if b != null and b.kind == "building" and b.def == YARD and int(b.owner) == int(cmd.issuer) else null


static func validate_command(w: SimWorld, cmd: Dictionary) -> String:
	if not on(w):
		return Strike13.NOT_ON
	if not Strike13.ours(w, int(cmd.issuer)):
		return Strike13.NOT_OURS
	return _ship_reason(w, cmd) if ORDERS.has(String(cmd.type)) else _yard_reason(w, cmd)


static func _yard_reason(w: SimWorld, cmd: Dictionary) -> String:
	var b = _yard_of(w, cmd)
	if b == null:
		return R_YARD
	var row = w.sys_state[KEY].yards.get(int(b.id))
	if not b.built or row == null:
		return "The building is still under construction."
	if cmd.type == "anvil_park":
		var need := 99
		for u in _parkers(w, cmd):
			need = mini(need, int(carry_of(u.def).bays))
		if need == 99:
			return "Select tanks, mechs or other ground vehicles to park."
		return "" if free_bay(row, need) >= 0 else R_FULL
	if bool(w.cfg.get("live_mode", false)):
		return R_LIVE
	var k := int(cmd.get("ship", 0)) - 1
	if k < 0 or k > 1:
		return "Choose Anvil 1 or Anvil 2."
	var name := "Anvil Dropship %d" % (k + 1)
	if cmd.type == "anvil_cancel":
		return "" if not row.ord[k].is_empty() else "%s is not on order." % name
	if int(row.ships[k]) >= 0:
		return "%s is still flying: only a lost ship is replaced." % name if w.entities.has(int(row.ships[k])) else "%s is below in a heavy strip: only a lost ship is replaced." % name
	if not row.ord[k].is_empty():
		return "%s is already on order." % name
	return w.can_afford(int(cmd.issuer), Content.production(SHIPS[k]).cost)


static func _parkers(w: SimWorld, cmd: Dictionary) -> Array:
	var out := []
	for id in cmd.get("unit_ids", []):
		var u = w.entities.get(int(id))
		if u != null and int(u.owner) == int(cmd.issuer) and not carry_of(u.def).is_empty() and not disabled(u):
			out.append(u)
	return out


static func _ship_reason(w: SimWorld, cmd: Dictionary) -> String:
	var list := _ships(w, cmd)
	if list.is_empty():
		return R_SHIP
	if cmd.type in ["anvil_carry", "anvil_drop", "anvil_home", "anvil_land"] and SimWorld.Env12.storm(w):
		return R_STORM
	match String(cmd.type):
		"anvil_carry":
			var tid := int(cmd.get("target_id", -1))
			var held = _holder(list, tid)
			if held != null and (cmd.has("target") or cmd.has("building_id")):
				return _place_reason(w, cmd, held, load_of(held))   # hooked up since the click: the place still counts
			if held != null:
				return "The Anvil is setting it down right now." if SETTING.has(held[KEY].ph) else "It already hangs on the hook: say where to set it down."
			var u = w.entities.get(tid)
			if u == null and _holder(w.sys_state[KEY].ids.map(func(i): return w.entities.get(i)).filter(func(x): return x != null and int(x.owner) == int(cmd.issuer)), tid) != null:
				return "Another Anvil already has it on the hook."
			var e = _carrier_for(list, u)
			var why := lift_reason(w, int(cmd.issuer), u, int(list[0].id if e == null else e.id))
			if why != "":
				return why
			if e == null:
				return "This Anvil already has a load: set it down first."
			return "" if not cmd.has("target") and not cmd.has("building_id") else _place_reason(w, cmd, e, u)
		"anvil_drop":
			for e in list:
				var u = load_of(e)
				if u != null:
					return "Say where to set it down." if not cmd.has("target") and not cmd.has("building_id") else _place_reason(w, cmd, e, u)
			return "There is nothing on the hook."
		"anvil_home":
			for e in list:
				if home_row(w, e) != null:
					return "" if not laden(e) else "Set the load down first."
			return "This ship has no landing pad left: build an Anvil Drop Facility."
		"anvil_land":
			var at = _pt(cmd.get("target"))
			if at == null:
				return "Say where to land."
			return "Set the load down first." if laden(list[0]) else land_reason(w, list[0], at)
		"anvil_smoke":
			for e in list:
				if int(e[KEY].sm) > 0 and not e[KEY].has("sk"):
					return ""
			return "The smoke dischargers are empty or already firing."
		"anvil_lights", "anvil_bay":
			return ""
	return "Unknown Anvil order."


## The ship that is already on its way to the vehicle, else the nearest one that is empty or just sets its load down.
static func _carrier_for(list: Array, u):
	var best = null
	for e in list:
		if u != null and _picks(e, int(u.id)):
			return e
	for e in list:
		if not laden(e) and u != null and (best == null or Vector2(e.pos).distance_squared_to(u.pos) < Vector2(best.pos).distance_squared_to(u.pos)):
			best = e
	return best


static func _picks(e: Dictionary, uid: int) -> bool:
	return _links(e[KEY]).any(func(j): return j.t == "pick" and int(j.u) == uid)


## The ship that has unit uid on its hook, or null.
static func _holder(list: Array, uid: int):
	for e in list:
		var u = load_of(e)
		if u != null and int(u.id) == uid:
			return e
	return null


static func _place_reason(w: SimWorld, cmd: Dictionary, e: Dictionary, u: Dictionary) -> String:
	if cmd.has("building_id"):
		if SimWorld.Jugg13.is_pad(w, w.entities.get(int(cmd.building_id))):
			return SimWorld.Jugg13.pad_reason(w, w.entities[int(cmd.building_id)], e, u)
		var b = _yard_of(w, cmd)
		if b == null or not w.sys_state[KEY].yards.has(int(b.id)):
			return R_YARD
		return "" if free_bay(w.sys_state[KEY].yards[int(b.id)], int(carry_of(u.def).bays)) >= 0 or _bay_of(w.sys_state[KEY].yards[int(b.id)], int(u.id)) >= 0 else R_FULL
	var at = _pt(cmd.target)
	return "Say where to set it down." if at == null else drop_reason(w, e, u, at)


static func _drop_job(w: SimWorld, cmd: Dictionary, e: Dictionary, u: Dictionary) -> Dictionary:
	if SETTING.has(e[KEY].ph):
		_unplan(w, e[KEY])   # before a new bay is taken
	if cmd.has("building_id"):
		var hangar = SimWorld.Jugg13.row_of(w, w.entities[int(cmd.building_id)])
		if hangar != null:   # the pad of the R&D Hangar: ground vehicles stand on it as on an apron bay
			var q: Vector2 = SimWorld.Jugg13.pad(hangar)
			return {"t": "drop", "u": int(u.id), "at": [q.x, q.y], "bay": 0}
		var row: Dictionary = w.sys_state[KEY].yards[int(cmd.building_id)]
		var need := int(carry_of(u.def).bays)
		var i := _bay_take(row, int(u.id), need)
		var p := bay_pos(row, i, need)
		return {"t": "drop", "u": int(u.id), "at": [p.x, p.y], "bay": i, "yard": int(cmd.building_id)}
	var at: Vector2 = _pt(cmd.target).snapped(Vector2(Q, Q))
	return {"t": "drop", "u": int(u.id), "at": [at.x, at.y]}


## Gives the ship a job, from whatever it is doing.
static func _start(w: SimWorld, e: Dictionary, job: Dictionary) -> void:
	var a: Dictionary = e[KEY]
	a.erase("nx")
	if not job.has("hvy13"):
		a.erase("hv")
	if a.ph == "open" or (a.ph == "lower" and int(a.job.u) != int(job.get("u", -1))):   # sets the load down first, then the new job
		_unplan(w, a)
		a.job.then = job if job.t != "drop" else {"t": "pick", "u": int(job.u), "then": job}   # the same vehicle again: it has let go of it
		return
	if a.ph == "clamp":   # for something else: the vehicle is not on the hook yet, it stays
		_end_job(w, e, a)
	if a.has("job") and int(a.job.get("u", -1)) != int(job.get("u", -2)):
		_end_job(w, e, a)
	a.erase("msg")
	a.job = job
	if a.ph == "air":
		_go(w, e, a)
	else:
		_break_off(w, e, a)
		_halt(w, e)


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	if not ORDERS.has(String(cmd.type)):
		_apply_yard(w, cmd)
		return
	var list := _ships(w, cmd)
	match String(cmd.type):
		"anvil_carry":
			var held = _holder(list, int(cmd.target_id))
			if held != null:
				_start(w, held, _drop_job(w, cmd, held, load_of(held)))
				return
			var u: Dictionary = w.entities[int(cmd.target_id)]
			var j := {"t": "pick", "u": int(u.id)}
			var e: Dictionary = _carrier_for(list, u)
			var a: Dictionary = e[KEY]
			var there: bool = a.ph in ["over", "clamp"] and _picks(e, int(u.id))
			if a.has("job") and not SETTING.has(a.ph):
				_end_job(w, e, a)
			if cmd.has("target") or cmd.has("building_id"):
				j.then = _drop_job(w, cmd, e, u)
			if there:   # over it or chaining it up: it goes on, only the place is new
				a.job = j
			else:
				_start(w, e, j)
		"anvil_drop":
			for e in list:
				if load_of(e) != null:
					_start(w, e, _drop_job(w, cmd, e, load_of(e)))
					return
		"anvil_home":
			for e in list:
				if home_row(w, e) != null and not laden(e) and e[KEY].ph != "pad":
					_start(w, e, {"t": "home"})
		"anvil_land":
			var at: Vector2 = Vector2(_pt(cmd.target)).snapped(Vector2(Q, Q))
			_start(w, list[0], {"t": "land", "at": [at.x, at.y]})
		"anvil_smoke":
			for e in list:
				if int(e[KEY].sm) > 0 and not e[KEY].has("sk"):
					fire_smoke(w, e)
		"anvil_lights":
			for e in list:
				e[KEY].li = 1 if bool(cmd.get("on", true)) else 0
		"anvil_bay":
			for e in list:
				e[KEY].erase("off")
				if not bool(cmd.get("on", true)):
					e[KEY].off = 1


static func _apply_yard(w: SimWorld, cmd: Dictionary) -> void:
	var b: Dictionary = _yard_of(w, cmd)
	var row: Dictionary = w.sys_state[KEY].yards[int(b.id)]
	var fid := int(cmd.issuer)
	if cmd.type == "anvil_park":
		for u in _parkers(w, cmd):
			var need := int(carry_of(u.def).bays)
			var i := _bay_take(row, int(u.id), need)
			if i >= 0:
				SimWorld.Movement.order_move(w, u, bay_pos(row, i, need))
		return
	var k := int(cmd.ship) - 1
	if cmd.type == "anvil_cancel":
		w.credit(fid, row.ord[k].paid, "cancel_unit")
		row.ord[k] = {}
		w.emit("ProductionCancelled", {"building_id": int(b.id), "item": SHIPS[k], "owner": fid})
		return
	var p := Content.production(SHIPS[k])
	if w.spend(fid, p.cost, "queue:" + SHIPS[k]):
		var n := int(p.train_time) * SimWorld.TICK_RATE
		var paid := {}
		for r in p.cost:
			if int(p.cost[r]) > 0:
				paid[r] = int(p.cost[r])
		row.ord[k] = {"left": n, "total": n, "paid": paid}
		w.emit("ProductionQueued", {"building_id": int(b.id), "item": SHIPS[k], "owner": fid})


# ================================================================ for the screen (reads only)
const TEXT := {"pad": "On its pad", "lift": "Taking off", "air": "Hovering", "land": "Landing", "down": "Landed", "over": "Lowering over the vehicle",
	"clamp": "Clamping on", "up": "Climbing", "lower": "Lowering the load", "open": "Setting it down"}


static func ship_text(e: Dictionary) -> String:
	var a: Dictionary = e[KEY]
	if a.has("msg"):
		return String(a.msg)
	if a.has("gan") and a.ph == "pad":
		return SimWorld.AnvilPad13.GANTRY[int(a.gan)]
	if a.ph == "air" and a.has("job"):
		return {"home": "Flying home", "land": "Flying to a landing place", "pick": "Flying to pick up a vehicle", "drop": "Carrying a load"}[a.job.t]
	if a.ph == "air" and bool(e.get("moving", false)):
		return "Flying"
	return TEXT[a.ph]


static func yard_info(w: SimWorld, b: Dictionary) -> Dictionary:
	var row = w.sys_state[KEY].yards.get(int(b.id))
	if row == null:
		return {}
	var why := _stopped(w, b)
	var ships := []
	for k in 2:
		var o: Dictionary = row.ord[k]
		var s := {"id": int(row.ships[k]), "def": SHIPS[k], "text": "Lost: order a new one."}
		if int(row.ships[k]) >= 0 and w.entities.has(int(row.ships[k])):
			s.text = ship_text(w.entities[int(row.ships[k])])
		elif _below(w, int(row.ships[k])) != "":
			s.text = _below(w, int(row.ships[k]))
		elif not o.is_empty():
			s.progress = 1.0 - float(o.left) / maxf(1.0, float(o.total))
			s.text = why if why != "" else (W_POP if int(o.left) == 0 else "Being built")
		ships.append(s)
	return {"ships": ships, "apron": row.apron.duplicate(), "status": why, "crew": row.get("crew", []).duplicate()}


static func _night(w: SimWorld) -> bool:
	return String(w.sys_state.get("tod71", {}).get("phase", "day")) in ["dusk", "night"]


## Drawing state for strike13_snap: b[id].pads (bit 1 = Anvil 1 home, bit 2 = Anvil 2 home), u[id] = the ship as below.
static func art_rows(w: SimWorld, bo: Dictionary, uo: Dictionary) -> void:
	var st = w.sys_state.get(KEY)
	if st == null:
		return
	for bid in st.yards:
		var row: Dictionary = st.yards[bid]
		var bits := 0
		for k in 2:
			var e = w.entities.get(int(row.ships[k]))
			if e != null and e[KEY].ph == "pad":
				bits |= 1 << k
		bo[bid] = {"pads": bits}
		if w.entities.has(bid):
			bo[bid].info = yard_info(w, w.entities[bid])
	var night := _night(w)
	for id in st.ids:
		var e = w.entities.get(id)
		if e == null:
			continue
		var a: Dictionary = e[KEY]
		var x := {"anvil": int(a.k) + 1, "ph": String(a.ph), "p": 1.0 - float(a.t) / maxf(1.0, float(a.n)), "h": height_m(e),
			"m": int(a.m), "sm": int(a.sm), "smoke": a.has("sk"), "bay_on": not a.has("off"), "rl": int(a.get("rl", 0)), "text": ship_text(e),
			"lights": int(a.get("li", 1 if night and (LOW.has(a.ph) or a.ph in ["lift", "land"]) else 0)) == 1, "over": false}
		for bid in st.yards:   # above a yard its shadow falls on the building's picture
			var q: Array = st.yards[bid].at
			if Rect2(float(q[0]), float(q[1]), 16.0, 11.0).has_point(e.pos):
				x.over = true
		if a.has("bay"):
			x.bay = [String(a.bay.ph), 1.0 - float(a.bay.t) / maxf(1.0, float(rule().bay.move_ticks))]
		var u = load_of(e)
		if u != null:
			var c := carry_of(u.def)
			x.load = {"id": int(u.id), "def": String(u.def), "kind": String(c.kind), "off": float(c.offset_m), "crouch": bool(c.get("crouch", false)), "rec": disabled(u), "hp": float(u.hp) / float(u.max_hp)}
		elif a.has("o"):
			x.kind = "mech" if float(a.o) > 4.0 else "tank"
			var t = w.entities.get(int(a.get("job", {}).get("u", -1)))
			x.rec = t != null and disabled(t)
		uo[id] = x
