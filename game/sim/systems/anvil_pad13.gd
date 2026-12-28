extends RefCounted
## G13 slice 8 ANV-04, pad services of the Anvil Drop Facility (hook: Anvil13.begin). Two parts:
##   Service Gantry  one a pad. A damaged ship on its pad: the gantry rolls over it, repairs it out of the side's salvage and rolls
##                   back. It needs the facility's power. A ship that takes off breaks the work off.
##   Pad crew        two fuel robots and four Repair Mites, real units that come with the facility and wait in front of its apron.
##                   By themselves they fuel and repair the vehicles on and beside the apron. The player can take them anywhere:
##                   a Mite repairs with the ordinary Repair order, a fuel robot with `anvil_refuel` (a vehicle, or an Anvil that landed
##                   away from its pad), `anvil_crew_home` sends both back. A lost one is built again, one at a time, for credits.
## State: sys_state.anvil13.yards[bid].gan = [[state, ticks left], the same for pad 2], .crew = [id * 6], .crew_t; e.pad13 = {home, i,
## job: unit it fuels, goal: where we sent it, own: 1 = it went by itself, tr: vain tries}; ship: e.anvil13.gan = 1 rolling, 2 at work,
## 3 waits for salvage. Integer amounts, ascending ids, no random numbers. No class_name: preload by const.

const KEY := "pad13"
const ROBOT := "a_anvil_fuel_robot"
const MITE := "a_anvil_repair_mite"
const CREW := [ROBOT, ROBOT, MITE, MITE, MITE, MITE]
const ORDERS := ["anvil_refuel", "anvil_crew_home"]
const LOOK := 20               # ticks between two looks for work
const HOME := Vector2(10.5, 11.6)   # the first place in the row before the apron, from the facility's corner
const STEP := 0.9

const R_ROBOT := "Select a fuel robot."
const R_CREW := "Select fuel robots or Repair Mites."
const R_WHAT := "Click one of your own vehicles, or an Anvil that landed away from its pad."
const R_FULL := "Its tank is full."
const R_AIR := "It must stand on the ground."
const R_PAD := "On its pad an Anvil is fuelled by the facility."
const R_NONE := "There is no fuel in stock."
const R_GONE := "Its Drop Facility is gone."
const GANTRY := {1: "Service Gantry moves in", 2: "Under repair", 3: "Repair waits: no salvage"}


static func rule() -> Dictionary:
	return SimWorld.Anvil13.rule().pad_service


# ================================================================ tick
static func begin(w: SimWorld, st: Dictionary) -> void:
	for bid in st.yards:
		var b = w.entities.get(bid)
		var row: Dictionary = st.yards[bid]
		if b == null or not SimWorld.Strike13.ours(w, int(b.owner)):
			continue
		if not row.has("gan"):
			row.gan = [["park", 0], ["park", 0]]
		for k in 2:
			_gantry(w, b, row, k)
		_crew(w, b, row)
		if (w.tick + int(bid)) % LOOK == 0:
			_look(w, b, row)
	for id in st.get("crew", []).duplicate():
		var e = w.entities.get(id)
		if e == null:
			st.crew.erase(id)
		elif e[KEY].has("job"):
			_refuel(w, e)


# ================================================================ the Service Gantry
static func _gantry(w: SimWorld, b: Dictionary, row: Dictionary, k: int) -> void:
	var g: Array = row.gan[k]
	var e = w.entities.get(int(row.ships[k]))
	var hurt: bool = e != null and e.anvil13.ph == "pad" and float(e.hp) < float(e.max_hp)
	if g[0] == "park" and not hurt:
		return
	var r := rule()
	var roll := int(r.roll_ticks)
	var runs: bool = SimWorld.Anvil13._stopped(w, b) == ""
	match String(g[0]):
		"park":
			if runs and _pay(w, int(b.owner), int(r.hp), false):
				row.gan[k] = ["out", roll]
		"out":
			if not hurt:
				row.gan[k] = ["back", roll - int(g[1])]
			elif runs:
				g[1] = int(g[1]) - 1
				if int(g[1]) <= 0:
					row.gan[k] = ["work", 0]
		"work":
			if not hurt:
				row.gan[k] = ["back", roll]
			elif runs and (w.tick + int(b.id)) % int(r.every_ticks) == 0:
				var n := mini(int(r.hp), ceili(float(e.max_hp) - float(e.hp)))
				if _pay(w, int(b.owner), n, true):
					g[1] = 0
					e.hp = minf(float(e.max_hp), float(e.hp) + float(n))
					if float(e.hp) >= float(e.max_hp):
						w.emit("AnvilRepaired", {"id": int(e.id), "owner": int(e.owner), "pos": e.pos})
				else:
					g[1] = 1
		"back":
			if runs:
				g[1] = int(g[1]) - 1
			if int(g[1]) <= 0:
				row.gan[k] = ["park", 0]
	if e == null:
		return
	g = row.gan[k]
	var show := 0
	if hurt and g[0] in ["out", "work"]:
		show = 1 if g[0] == "out" else 2 + int(g[1])
	if show > 0:
		e.anvil13.gan = show
	else:
		e.anvil13.erase("gan")


## The ordinary price of a repair for n hit points, rounded up.
static func _pay(w: SimWorld, fid: int, n: int, take: bool) -> bool:
	var bill := {"salvage": ceili(float(n * int(Content.rules().repair.salvage_per_100hp)) / 100.0)}
	return w.spend(fid, bill, "repair") if take else w.can_afford(fid, bill) == ""


# ================================================================ the pad crew
static func _crew(w: SimWorld, b: Dictionary, row: Dictionary) -> void:
	var st: Dictionary = w.sys_state[SimWorld.Anvil13.KEY]
	var fid := int(b.owner)
	if not row.has("crew") or int(row.crew_f) != fid:   # new, or taken: the robots stay with the side that had them
		var first: bool = not row.has("crew")
		row.crew = [-1, -1, -1, -1, -1, -1]
		row.crew_f = fid
		row.crew_t = 0
		if first:
			for i in CREW.size():
				_new_one(w, st, b, row, i)
	var lost := -1
	for i in CREW.size():
		var e = w.entities.get(int(row.crew[i]))
		if e == null or int(e.owner) != fid:
			row.crew[i] = -1
			if lost < 0:
				lost = i
	if lost < 0:
		row.crew_t = 0
		return
	if SimWorld.Anvil13._stopped(w, b) != "" or bool(w.cfg.get("live_mode", false)):
		return
	row.crew_t = int(row.crew_t) + 1
	if int(row.crew_t) >= int(rule().crew_ticks) and w.can_afford(fid, rule().crew_cost) == "" and w.spend(fid, rule().crew_cost, "anvil_crew"):
		row.crew_t = 0
		_new_one(w, st, b, row, lost)


static func _new_one(w: SimWorld, st: Dictionary, b: Dictionary, row: Dictionary, i: int) -> void:
	var id := w.spawn_unit(CREW[i], int(b.owner), place(w, row, i))
	w.entities[id][KEY] = {"home": int(b.id), "i": i}
	row.crew[i] = id
	if not st.has("crew"):
		st.crew = []
	st.crew.append(id)


## Where robot i waits: its place in the row, or the nearest free cell.
static func place(w: SimWorld, row: Dictionary, i: int) -> Vector2:
	var at := (Vector2(float(row.at[0]), float(row.at[1])) + HOME + Vector2(STEP * i, 0.0)).snapped(Vector2(1, 1) / 1024.0)
	var c := Vector2i(at.floor())
	var free := SimWorld.Movement.nearest_free_cell(w, c, "vehicle")
	return at if free == c else Vector2(free) + Vector2(0.5, 0.5)


static func home_row(w: SimWorld, e: Dictionary):
	var row = w.sys_state[SimWorld.Anvil13.KEY].yards.get(int(e[KEY].home))
	return row if row != null and int(row.fid) == int(e.owner) and int(row.crew[int(e[KEY].i)]) == int(e.id) else null


static func _near(row: Dictionary, at: Vector2, more: float) -> bool:
	return Rect2(float(row.at[0]), float(row.at[1]), 16.0, 11.0).grow(more).has_point(at)


## Idle robots near the facility take what needs them on and beside the apron; what went out by itself comes home again.
static func _look(w: SimWorld, b: Dictionary, row: Dictionary) -> void:
	var fid := int(b.owner)
	var free := [[], []]        # robots, Mites
	var busy := {}
	for id in row.crew:
		var e = w.entities.get(int(id))
		if e == null:
			continue
		var p: Dictionary = e[KEY]
		if p.has("own") and e.order.type == "move" and Vector2(e.order.target) != Vector2(p.goal[0], p.goal[1]):
			p.erase("own")      # the player's order
		if p.has("job"):
			busy[int(p.job)] = true
		elif e.order.type == "repair":
			busy[int(e.order.target_id)] = true
		elif e.order.type == "idle":
			if p.has("own") and Vector2(e.pos).distance_to(place(w, row, int(p.i))) < 0.8:
				p.erase("own")
			if p.has("own") or _near(row, e.pos, 3.0):
				free[0 if e.def == ROBOT else 1].append(e)
	if free[0].is_empty() and free[1].is_empty():
		return
	var fuel: bool = w.can_afford(fid, {"fuel": 1}) == ""
	var parts: bool = w.can_afford(fid, {"salvage": int(Content.rules().repair.salvage_per_100hp)}) == ""
	for u in w.units_of(fid):
		if bool(u.moving) or busy.has(int(u.id)) or u.has(KEY) or not _near(row, u.pos, 2.0) or u.has("anvil13"):
			continue
		if parts and not free[1].is_empty() and u.has("comp") and not SimWorld.Repair.job_for(u).is_empty():
			var m: Dictionary = free[1].pop_front()
			SimWorld.Repair.apply_command(w, {"type": "repair", "issuer": fid, "unit_ids": [int(m.id)], "target_id": int(u.id)})
			m[KEY].own = 1
			m[KEY].goal = [0.0, 0.0]
		if fuel and not free[0].is_empty() and float(u.get("fuel", 0.0)) < 0.9 * float(Content.unit(u.def).get("fuel_max", 0.0)) and refuel_reason(w, fid, u) == "":
			var r: Dictionary = free[0].pop_front()
			r[KEY].job = int(u.id)
			r[KEY].own = 1
			r[KEY].tr = 0
	for e in free[0] + free[1]:
		if e[KEY].has("own"):
			_go(w, e, place(w, row, int(e[KEY].i)))


static func _go(w: SimWorld, e: Dictionary, at: Vector2) -> void:
	e[KEY].goal = [at.x, at.y]
	SimWorld.Movement.order_move(w, e, at)


## The job of a fuel robot: drive up, then fill the tank out of the side's stock. Any other order ends it.
static func _refuel(w: SimWorld, e: Dictionary) -> void:
	var p: Dictionary = e[KEY]
	var t = w.entities.get(int(p.job))
	var ours: bool = e.order.type == "idle" or (e.order.type == "move" and p.has("goal") and Vector2(e.order.target) == Vector2(p.goal[0], p.goal[1]))
	var why := "" if not ours or t == null else refuel_reason(w, int(e.owner), t)
	if not ours:
		p.erase("own")
	if t == null or not ours or why != "":
		_job_done(w, e, "" if why in ["", R_FULL] else why)
		return
	if Vector2(e.pos).distance_to(t.pos) <= float(rule().reach) + float(Content.unit(t.def).get("radius", 0.4)):
		if e.order.type != "idle":
			SimWorld.Construction.make_idle(e)
		e.facing = snappedf((Vector2(t.pos) - Vector2(e.pos)).angle(), 1.0 / 1024.0)
		e.firing = 2            # the frame with the hose arm up
		if (w.tick + int(e.id)) % int(rule().every_ticks) == 0:
			var want := mini(ceili(float(Content.unit(t.def).fuel_max) - float(t.fuel)), int(rule().fuel))
			t.fuel = minf(float(Content.unit(t.def).fuel_max), float(t.fuel) + float(SimWorld.Air._draw(w, int(e.owner), "fuel", want)))
	elif (w.tick + int(e.id)) % 10 == 0 and (e.order.type == "idle" or Vector2(p.goal[0], p.goal[1]).distance_to(t.pos) > 1.5):
		p.tr = int(p.get("tr", 0)) + 1
		if int(p.tr) > int(rule().tries):
			_job_done(w, e, "The way to the vehicle is blocked.")
			return
		_go(w, e, Vector2(t.pos))


static func _job_done(w: SimWorld, e: Dictionary, why: String) -> void:
	e[KEY].erase("job")
	e[KEY].erase("tr")
	if e.order.type == "move" and e[KEY].has("goal") and Vector2(e.order.target) == Vector2(e[KEY].goal[0], e[KEY].goal[1]):
		SimWorld.Construction.make_idle(e)
	if why != "" and not e[KEY].has("own"):
		w.emit("AnvilOrderFailed", {"id": int(e.id), "owner": int(e.owner), "reason": why})


# ================================================================ orders
static func _mine(w: SimWorld, cmd: Dictionary, robots: bool) -> Array:
	var out := []
	for id in cmd.get("unit_ids", []):
		var e = w.entities.get(int(id))
		if e != null and e.has(KEY) and int(e.owner) == int(cmd.issuer) and (not robots or e.def == ROBOT):
			out.append(e)
	return out


## "" or why side fid's fuel robots cannot fill u.
static func refuel_reason(w: SimWorld, fid: int, u) -> String:
	if u == null or u.kind != "unit" or int(u.owner) != fid or not u.has("fuel") or bool(Content.unit(u.def).get("energy", false)):
		return R_WHAT
	if u.has("anvil13"):
		if u.anvil13.ph == "pad":
			return R_PAD
		if u.anvil13.ph != "down":
			return R_AIR
	elif SimWorld.Movement.is_air(String(Content.unit(u.def).get("move_class", ""))):
		return R_WHAT
	if float(u.fuel) >= float(Content.unit(u.def).fuel_max) - 0.5:
		return R_FULL
	return "" if w.can_afford(fid, {"fuel": 1}) == "" else R_NONE


static func validate_command(w: SimWorld, cmd: Dictionary) -> String:
	if not SimWorld.Anvil13.on(w):
		return SimWorld.Strike13.NOT_ON
	if not SimWorld.Strike13.ours(w, int(cmd.issuer)):
		return SimWorld.Strike13.NOT_OURS
	if cmd.type == "anvil_refuel":
		return R_ROBOT if _mine(w, cmd, true).is_empty() else refuel_reason(w, int(cmd.issuer), w.entities.get(int(cmd.get("target_id", -1))))
	var list := _mine(w, cmd, false)
	if list.is_empty():
		return R_CREW
	return "" if list.any(func(e): return home_row(w, e) != null) else R_GONE


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	for e in _mine(w, cmd, cmd.type == "anvil_refuel"):
		e[KEY].erase("own")
		e[KEY].erase("job")
		if cmd.type == "anvil_refuel":
			SimWorld.Construction.make_idle(e)
			e[KEY].job = int(cmd.target_id)
			e[KEY].tr = 0
			_go(w, e, Vector2(w.entities[int(cmd.target_id)].pos))
		elif home_row(w, e) != null:
			_go(w, e, place(w, home_row(w, e), int(e[KEY].i)))


# ================================================================ for the screen (reads only)
static func text(w: SimWorld, e: Dictionary) -> String:
	if e[KEY].has("job"):
		var t = w.entities.get(int(e[KEY].job))
		return "Refuelling" if t == null else ("Refuelling: %s" if int(e.firing) > 0 else "On its way to refuel: %s") % String(Content.unit(t.def).name)
	if e.order.type == "repair":
		return "Repairing"
	return "Driving" if e.order.type == "move" else "Ready"
