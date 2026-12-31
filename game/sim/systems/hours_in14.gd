extends RefCounted
## "Hours In" (cfg.hours_in14, map great_basin_l): a match that opens in the middle. Side 0 is Modern Human at Stage 10 with everything built, the Machine
## holds the other end of the desert. A big battle is just over. The player's base comes from content13/hours_in/base.json.

const Basin := preload("res://sim/maps/great_basin14.gd")
const Mines = preload("res://sim/systems/mines.gd")
const Under = preload("res://sim/systems/hours_in14_under.gd")
const Army = preload("res://sim/systems/hours_in14_army.gd")
const AirWing13 = preload("res://sim/systems/air_wing13.gd")
const PData = preload("res://sim/systems/progression_data.gd")
const STAGE := 10
const KEY := "hours_in14"
const CREDITS := 10000000        # kept full: money is no limit in this match
const STORES := {"ore": 60000, "fuel": 60000, "ammo": 60000, "salvage": 40000, "timber": 30000, "rare_metals": 3000}   # full at the start, then used up like in any match
const FOOD := 90000   # about 1,435 people eat 860 a minute: an hour and three quarters, with the farms adding a little
const LAB_PROJECT := ""
const FOE_STORES := {"credits": 60000, "salvage": 40000, "ore": 30000}
const FOE_INDUSTRY := {"credits": 200, "salvage": 60, "ore": 60}   # a second, from PEACE on, up to FOE_STORES: the works behind its lines, which pay for the next army
const FOE_CAP := 1400            # supply of the Machine: its army takes about 1100
const READY := 12                # ticks until every building has its row (practice13_s8)
const PEACE := 15 * 60 * 20      # ticks: the Machine attacks nobody before this
const ASSAULT := 25 * 60 * 20    # ticks: its first full assault; from then on its Hard AI plays as in any match
const PROBE_EVERY := 1500        # ticks between two probes in the ten minutes from PEACE to ASSAULT
const PROBE_AT := [[150, 176], [104, 128], [73, 92], [128, 214], [118, 142], [160, 184], [60, 98]]   # walls, forts and the edge of the killing ground, in turn
const PROBE := {"m_walker": 3, "m_lancer": 3, "m_jackal": 2, "m_scout_crawler": 3, "m_tracked": 2}   # two more of the first kind with every probe
const WAVES := [[120, 128], [150, 176], [76, 96]]   # where the three columns of the first assault go: the centre, the south fort, the north city
const WAVE_SIZE := 55
const GUARD_R := 26.0            # tiles from a Machine building at which an intruder is met during the peace
const LEAVE := [0, 160, 0, 400, 300, 900]   # ticks after ORDERS_AT at which each group of Army.RETURN sets off
const ORDERS_AT := 2             # tick at which the standing orders are given

static func on(w: SimWorld) -> bool:
	return bool(w.cfg.get("hours_in14", false))


static func setup(w: SimWorld) -> void:
	var fid := 0
	var foe := 1
	var f: Dictionary = w.factions[fid]
	f.stage = STAGE
	f.pop_cap_floor = 1000000
	w.credit(fid, STORES.merged({"credits": CREDITS}), KEY)
	_research(w, fid)
	var missing := []
	var plan := Basin.base()
	for r in plan.buildings:
		if String(r[0]) == "hq":
			continue   # the start package has put it on its cell
		if w.spawn_building(String(r[0]), fid, Vector2i(int(r[1]), int(r[2])), true) < 0:
			missing.append(r)
	var holes := {}
	for k in plan.bunkers:
		var c: Array = plan.bunkers[k]
		var id := w.spawn_building("a_understrike_entrance", fid, Vector2i(int(c[0]), int(c[1])), true)
		if id < 0:
			missing.append(["bunker", k])
		else:
			holes[k] = w.entities[id]
	for r in plan.get("mines", []):
		if Mines.place_field(w, fid, Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3])), "mixed") < 0:
			missing.append(["mines", r])
	var st := {"missing": missing, "bunkers": {}}
	w.sys_state[KEY] = st
	for k in holes:
		st.bunkers[k] = int(holes[k].id)
	if w.sys_state.has("maglev13"):
		var larder = SimWorld.Life13.Food12._side(w, fid)
		if larder != null:
			larder.food = FOOD
		missing.append_array(Under.setup(w, fid, holes, LAB_PROJECT))
	missing.append_array(Army.player(w, fid, st))
	Army.field(w, fid, foe)
	_machine(w, foe, missing)
	st.foe = foe


static func _machine(w: SimWorld, foe: int, missing: Array) -> void:
	w.cfg["ai_difficulty"] = "hard"
	w.factions[foe].stage = STAGE
	w.factions[foe].pop_cap_floor = FOE_CAP
	w.credit(foe, FOE_STORES, KEY)
	missing.append_array(Army.machine(w, foe))


static func _research(w: SimWorld, fid: int) -> void:
	var done: Array = w.factions[fid].research.done
	var ids: Array = AirWing13.projects(w, fid)
	ids.append_array(Under.C6.projects().keys())
	for id in _surface(w, fid):
		ids.append(id)
	for id in ids:
		if not done.has(id) and not Under.LAB_WORK.any(func(p): return p[1] == id):
			done.append(id)
	if w.sys_state.has("lab13"):
		w.sys_state.lab13.tiers[fid] = maxi(1, Under.C6.lab_tiers().size() - 1)   # one step is left


## Every project of the research building that this side may have.
static func _surface(w: SimWorld, fid: int) -> Array:
	return PData.project_ids().filter(func(p): return (PData.project(p).get("factions", []) as Array).is_empty() or (PData.project(p).factions as Array).has(String(w.factions[fid].faction_def)))


## world.gd, every tick.
static func tick(w: SimWorld) -> void:
	var st: Dictionary = w.sys_state.get(KEY, {})
	if st.is_empty():
		return
	var f: Dictionary = w.factions[0]
	if w.tick == 1 and w.fog.has(0):   # hours of play: the whole land has been seen; what the Machine has on it has not
		var all := PackedByteArray()
		all.resize(int(w.map.w) * int(w.map.h))
		all.fill(1)
		w.fog[0].explored = all
	if w.tick % 20 == 0 and int(f.credits) < CREDITS:
		f.credits = CREDITS
	if w.tick >= PEACE and w.tick % 20 == 0:
		var foe: Dictionary = w.factions[int(st.foe)]
		var more := {}
		for k in FOE_INDUSTRY:
			var has: int = int(foe.credits) if k == "credits" else int(foe.stock.get(k, 0))
			if has < int(FOE_STORES[k]):
				more[k] = int(FOE_INDUSTRY[k])
		w.credit(int(st.foe), more, KEY)
	if w.tick == ORDERS_AT and w.sys_state.has("maglev13"):
		st.bad = Under.orders(w, 0, st.bunkers)
		_gather(w, st.get("gather", []))
	if w.tick % Under.ROUND_EVERY == 0 and w.sys_state.has("maglev13"):
		Under.rounds(w, 0, st.bunkers, w.tick / Under.ROUND_EVERY - 1)
	for i in st.back.size():   # the army drives home, one group after the other: the rear guard holds until the rest is away
		if w.tick == ORDERS_AT + int(LEAVE[mini(i, LEAVE.size() - 1)]):
			var row: Array = st.back[i]
			w.submit({"type": "move", "issuer": 0, "unit_ids": (row[0] as Array).filter(func(id): return w.entities.has(int(id))), "target": Vector2(row[1][0], row[1][1])})
	if w.tick == READY:
		Army.fleet(w, 0)
	if w.tick < ASSAULT:
		if w.tick % 40 == 0:
			_guard(w, st)
		if w.tick >= PEACE and (w.tick - PEACE) % PROBE_EVERY == 0:
			_probe(w, st, (w.tick - PEACE) / PROBE_EVERY)
	elif w.tick == ASSAULT:
		_assault(w, st)



## The engineers of the works city go on fetching ore and salvage from the heaps beside it.
static func _gather(w: SimWorld, ids: Array) -> void:
	var heaps := []
	for e in w.entities.values():
		if e.kind == "resource" and Vector2(e.pos).distance_to(Vector2(54, 243)) < 14.0:
			heaps.append(int(e.id))
	for i in ids.size():
		if not heaps.is_empty():
			w.submit({"type": "gather", "issuer": 0, "unit_ids": [ids[i]], "target_id": heaps[i % heaps.size()]})



# ================================================================ peace, probes, the first assault
## AiController: true while the Machine builds, gathers and guards but starts no operation of its own.
static func held(w: SimWorld) -> bool:
	return w.tick < ASSAULT


## Its ground units that fight and have nothing to do, nearest to `p` first (then by id).
static func _ready(w: SimWorld, fid: int, p: Vector2, far: float) -> Array:
	var rows := []
	for e in w.entities.values():
		if e.kind == "unit" and int(e.owner) == fid and not bool(Content.unit(String(e.def)).get("is_air", false)) and String(e.order.get("type", "")) == "idle" \
				and Content.unit(String(e.def)).has("weapon") and float(e.hp) > float(e.max_hp) * 0.5 and Vector2(e.pos).distance_to(p) <= far:
			rows.append([snappedf(Vector2(e.pos).distance_to(p), 0.01), int(e.id), String(e.def)])
	rows.sort()
	return rows


## Who comes near the Machine's buildings is met by what stands nearest, also during the peace. It does not follow them home.
static func _guard(w: SimWorld, st: Dictionary) -> void:
	var foe := int(st.get("foe", -1))
	if foe < 0:
		return
	var homes := w.buildings_of(foe)
	for e in w.entities.values():
		if e.kind != "unit" or int(e.owner) != 0 or Vector2(e.pos).x < 130.0 or Vector2(e.pos).y > 125.0:
			continue
		var p: Vector2 = e.pos
		if homes.any(func(b): return Vector2(b.pos).distance_to(p) <= GUARD_R):
			var ids := _ready(w, foe, p, 45.0).slice(0, 14).map(func(r): return r[1])
			if not ids.is_empty():
				w.submit({"type": "attack_move", "issuer": foe, "unit_ids": ids, "target": p})
			return


static func _probe(w: SimWorld, st: Dictionary, n: int) -> void:
	var foe := int(st.foe)
	var at: Array = PROBE_AT[n % PROBE_AT.size()]
	var goal := Vector2(at[0], at[1])
	var left := PROBE.duplicate()
	left["m_walker"] = int(left["m_walker"]) + 2 * n
	var ids := []
	for r in _ready(w, foe, goal, 400.0):
		if int(left.get(r[2], 0)) > 0:
			left[r[2]] = int(left[r[2]]) - 1
			ids.append(r[1])
	if not ids.is_empty():
		w.submit({"type": "attack_move", "issuer": foe, "unit_ids": ids, "target": goal})
	st.probes = n + 1


static func _assault(w: SimWorld, st: Dictionary) -> void:
	var foe := int(st.foe)
	var sent := {}
	for at in WAVES:
		var goal := Vector2(at[0], at[1])
		var ids := _ready(w, foe, goal, 400.0).filter(func(r): return not sent.has(r[1])).slice(0, WAVE_SIZE).map(func(r): return r[1])
		for id in ids:
			sent[id] = true
		if not ids.is_empty():
			w.submit({"type": "attack_move", "issuer": foe, "unit_ids": ids, "target": goal})
	st.assault = sent.size()
