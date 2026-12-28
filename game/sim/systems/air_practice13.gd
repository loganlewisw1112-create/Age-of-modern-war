extends RefCounted
## G13 slice 5, practice13_s5: Bunker 1 dug down with all air floors, tube, portal and pad, six Basilisks with their ramp
## portal, three Wyverns, two Gryphons and two Seraphs with their cradle portal in their hangars, a hospital floor with full shelves, Furies in the store, full
## weapons racks, a squad in reserve, a radar station (so that the Basilisks scramble by themselves) and four wounded in the field for the Seraphs to fetch.
## A picket stands by the pad, and one Wyvern is sent on patrol, so that the launch tube works in the first minute (docs/g13/SLICE5_PLAY.md).
## The Machine (opponent, state: network13.practice.s5): a launch rail with bays, an assembler, a few aircraft. Its AI holds its base (AiController.think); from
## here it sends one flight after another at the player's start place, which the map shows everybody. All it does is normal orders (SimWorld.submit), checked like
## a player's and paid for from what it got at the start, and it aims only at what its side sees. It buys back what it lost while the buildings stand: strike its
## rail and assembler and the raids end. Every number is PROVISIONAL.

const U = preload("res://sim/systems/understrike11.gd")
const P = preload("res://sim/systems/practice13.gd")
const Practice12 = preload("res://sim/systems/practice12.gd")
const Airfield = preload("res://sim/systems/airfield.gd")
const AIUtil = preload("res://sim/ai/ai_util.gd")
const C5 = preload("res://sim/systems/content13_s5.gd")
const AirTube13 = preload("res://sim/systems/air_tube13.gd")
const AirWing13 = preload("res://sim/systems/air_wing13.gd")

const START := {"credits": 20000, "ore": 4000, "fuel": 3000, "ammo": 1500, "timber": 1500}
const CRAFTS := {"air_basilisk": 6, "air_wyvern": 3, "air_gryphon": 2, "air_seraph": 2}
const DRONES := {"strix": 24, "harpy": 60, "halo": 36}
const SUPPLY := 500   # what stands here already takes 84, and a side starts with 20: room to build and to replace
const TROOPS := 8
const WOUNDED := 4
const FIELD := 16.0   # tiles from the bunker toward the middle of the map
const PICKET := 6     # soldiers in the open by the pad: somebody for the raiders to hit and for the Seraphs to fetch
const FIRST_PATROL := {"tick": 60, "far": 12.0}   # the first Wyvern: when, and how many tiles from the portal toward the enemy

const KEY := "s5"
const AIR_PARTS := [C5.PORTAL, C5.PAD, C5.RAMP, C5.CRADLE]
const RAIL := "m_launch_rail"
const CELL := "m_assembler"
const BAY := "m_drone_bay"
const BAYS := 4       # the rail's own places (slots_base)
const FOE_START := {"credits": 16000, "salvage": 7000, "ore": 4000}   # about ten flights
const FOE_SUPPLY := 80
const GUARDS := {"m_sentry": 2}
const FLIGHTS := [{"m_stinger": 4}, {"m_hornet": 2, "m_stinger": 2}, {"m_harrier": 2, "m_stinger": 4}, {"m_interceptor_swarm": 2, "m_hornet": 2}, {"m_harrier": 2, "m_hornet": 2, "m_stinger": 4}]
const AGAIN := 2      # after the last flight they start over from this one
const READY := 2      # flights whose aircraft stand at the Machine's base from the start
const FIRST := 900    # ticks: the first flight sets out after 45 s and is there about 20 s later
const GAP := 2600     # ticks from one flight to the next (practice13_s4 RESEND 600 for a lost party of four scouts)
const STAY := 1200    # ticks a flight stays out
const LOOK := 20      # ticks between two looks at what they do
const NEAR := 4.0     # tiles at which a place counts as reached
const SEARCH := [Vector2(0, 0), Vector2(0, 14), Vector2(14, 0), Vector2(0, 26), Vector2(26, 0), Vector2(14, 14)]   # round the start place, toward the map's middle


static func setup(w: SimWorld, fid: int, a: Dictionary) -> void:
	w.factions[fid].stage = maxi(int(w.factions[fid].stage), C5.STAGE)
	w.credit(fid, START, "network13_practice")
	for key in ["pop_cap", "pop_cap_floor"]:   # the floor: Economy counts the supply buildings again every tick
		w.factions[fid][key] = maxi(int(w.factions[fid].get(key, 0)), SUPPLY)
	for id in AirWing13.projects(w, fid):
		if not (w.factions[fid].research.done as Array).has(id):
			w.factions[fid].research.done.append(id)
	var floors: Array = a.understrike_floors
	var first := floors.size()
	while floors.size() < first + C5.ORDER.size():
		var depth := floors.size() + 1
		floors.append(U._new_floor(w, a, depth, U.rock_at(w, a.cell, depth)))
	if not AirTube13.build_now(w, a, floors.size() - 1, true):
		return
	for i in C5.ORDER.size():
		AirTube13.build_floor_now(w, a, floors[first + i], C5.ORDER[i])
	if bool(w.cfg.get("civil13", false)):   # the bunker runs its own grid: seven air floors, the Workshop and the Barracks want one Power room (156 of 167 units)
		var deep := floors.size() + 1
		floors.append(U._new_floor(w, a, deep, U.rock_at(w, a.cell, deep)))
		floors.back().room = {"id": w._new_id(), "type": "power", "remaining_ticks": 0}
	AirWing13._sync(w)
	for type in C5.ORDER:
		for f in w.sys_state[AirWing13.KEY].floors.values():
			if String(f.type) == type:
				for i in int(CRAFTS.get(type, 0)):
					AirWing13.Craft13.add(w, f, String(C5.factory(type).craft), AirWing13.free_place(w, f))
	for f in w.sys_state[AirWing13.KEY].floors.values():
		if String(f.type) in ["air_basilisk", "air_seraph"]:
			AirWing13.Basilisk13.ramp_now(w, int(f.id))
		if f.has("owed"):
			f.owed = 0   # they stand here already
	AirWing13.Stores13.fill_now(w, int(a.id))
	AirWing13.Hospital13.fill_now(w, int(a.id))
	for type in DRONES:
		AirWing13.Furies13.stock_now(w, int(floors[first + C5.ORDER.find("air_furies")].id), type, int(DRONES[type]))
	var ids: Array = []
	for i in TROOPS:
		ids.append(w.spawn_unit("rifleman", fid, a.pos))
	U.quarter_squad(w, a, ids)
	_radar(w, fid, a)
	_wounded(w, fid, a)
	_picket(w, fid, a)
	_first_patrol(w, fid, a)
	opponent(w, fid, a)


static func _radar(w: SimWorld, fid: int, a: Dictionary) -> void:
	var size := int(Content.building("a_radar_station").size)
	var home := Vector2i(a.cell) + Vector2i(-6, 4)
	var n := 2 * 10 + size
	var taken := AirTube13._taken(w, home - Vector2i(10, 10), n)
	for d in 11:
		for y in range(-d, d + 1):
			for x in range(-d, d + 1):
				if maxi(absi(x), absi(y)) == d and AirTube13._free(taken, Vector2i(x + 10, y + 10), size, n):
					w.spawn_building("a_radar_station", fid, home + Vector2i(x, y), true)
					return


static func _wounded(w: SimWorld, fid: int, a: Dictionary) -> void:
	var at := Vector2(a.pos) + (Vector2(w.map.w, w.map.h) / 2.0 - Vector2(a.pos)).normalized() * FIELD
	for i in WOUNDED:
		var cell := SimWorld.Movement.nearest_free_cell(w, w.cell_of(at + Vector2(i % 2, i / 2) * 1.5), "foot")
		var u: Dictionary = w.entities[w.spawn_unit("rifleman", fid, Vector2(cell) + Vector2(0.5, 0.5))]
		u.hp = 0.0
		SimWorld.Medical.on_zero_hp(w, u)


static func _picket(w: SimWorld, fid: int, a: Dictionary) -> void:
	var tube := AirTube13.tube_of(w, int(a.id))
	var pad: Dictionary = w.entities.get(int(tube.pad), {})
	if pad.is_empty():
		return
	for i in PICKET:
		var at := Vector2(pad.pos) + Vector2(float(pad.size) / 2.0 + 1.5 + i / 3, 1.5 * (i % 3) - 1.5)
		w.spawn_unit("rifleman", fid, Vector2(SimWorld.Movement.nearest_free_cell(w, w.cell_of(at), "foot")) + Vector2(0.5, 0.5))


## An order like one of the player's, given at the start: the first Wyvern goes up the tube and circles between the base and the enemy until its fuel is low.
static func _first_patrol(w: SimWorld, fid: int, a: Dictionary) -> void:
	var from := AirWing13.Craft13.portal_pos(w, int(a.id))
	var at := from + (Vector2(w.map.w, w.map.h) / 2.0 - from).normalized() * float(FIRST_PATROL.far)
	for c in AirWing13.list(w, fid):
		if String(c.type) == "wyvern":
			w.submit({"type": "air_mission", "issuer": fid, "craft_ids": [int(c.id)], "kind": "patrol", "target": at, "tick": int(FIRST_PATROL.tick)})
			return


# ---------------------------------------------------------------- the Machine
static func opponent(w: SimWorld, fid: int, _a: Dictionary) -> void:
	var foe := P._machine(w)
	if foe < 0 or not w.is_enemy(fid, foe):
		return
	var hqs := w.buildings_of(foe, Content.role("machine", "hq"))
	if hqs.is_empty():
		return
	var core: Dictionary = hqs[0]
	w.credit(foe, FOE_START, "network13_practice")
	for key in ["pop_cap", "pop_cap_floor"]:
		w.factions[foe][key] = maxi(int(w.factions[foe].get(key, 0)), FOE_SUPPLY)
	_put(w, foe, core, Content.role("machine", "power"))
	var rail := _put(w, foe, core, RAIL)
	var cell := _put(w, foe, core, CELL)
	Airfield.scan_new(w)
	if rail >= 0:
		for i in BAYS:
			var at := Airfield._hangar_cell(w, w.entities[rail], int(Content.building(BAY).size))
			if at.x >= 0:
				w.spawn_building(BAY, foe, at, true)
				Airfield.scan_new(w)
	for def in GUARDS:
		for i in int(GUARDS[def]):
			_put(w, foe, core, def)
	var from: Vector2 = w.entities[rail if rail >= 0 else int(core.id)].pos
	var most := {}
	for flight in FLIGHTS.slice(0, READY):
		for def in flight:
			most[def] = maxi(int(most.get(def, 0)), int(flight[def]))
	for def in most:
		for i in int(most[def]):
			w.spawn_unit(def, foe, from + Vector2(1.5 * (i % 2), 1.5 * (i / 2)) + Vector2(3.5, 3.5))
	var practice: Dictionary = w.sys_state.network13.practice
	practice.cave_in = "done"   # slice 1's surprise is not wanted here
	practice[KEY] = {"foe": foe, "side": fid, "rail": rail, "cell": cell, "sent": 0, "next": FIRST, "out": {}}


## The nearest place to the core, on the side away from the enemy first, where def may stand with an open lane round it. -1: none.
static func _put(w: SimWorld, foe: int, core: Dictionary, def: String) -> int:
	var size := int(Content.building(def).get("size", 2))
	var taken := Practice12._taken(w)
	for c in Practice12._cells_by_distance(w, core.cell):
		if Practice12._area_free(w, taken, c, size, Practice12.BUILDING_GAP) and Airfield.site_ok(w, def, c, 0) == "" and SimWorld.Construction.placement_error(w, foe, def, c) == "":
			return w.spawn_building(def, foe, c, true)
	return -1


## practice13.tick. s = {foe, side, rail, cell, sent: flights so far, next: tick of the next one, out {unit id: {at: tick it left, leg: place of SEARCH it goes to, each flight begins at another, home}}}.
static func tick(w: SimWorld, s: Dictionary) -> void:
	if w.tick % LOOK != 0:
		return
	var mine := _aircraft(w, int(s.foe))
	for id in AirWing13._ids(s.out):
		if not mine.any(func(u): return int(u.id) == id):
			s.out.erase(id)
	if w.tick >= int(s.next):
		_send(w, s, mine)
	else:
		_buy(w, s, mine)
	for u in mine:
		if s.out.has(int(u.id)):
			_steer(w, s, u, s.out[int(u.id)])


static func _flight(s: Dictionary) -> Dictionary:
	var n := int(s.sent)
	return FLIGHTS[n if n < FLIGHTS.size() else AGAIN + (n - AGAIN) % (FLIGHTS.size() - AGAIN)]


## The Machine's aircraft the flights are made of, by id.
static func _aircraft(w: SimWorld, foe: int) -> Array:
	var kinds := {}
	for flight in FLIGHTS:
		kinds.merge(flight)
	var out: Array = SimWorld.SimIndex.units_by_owner(w).get(foe, []).filter(func(u): return kinds.has(String(u.def)) and w.entities.has(int(u.id)))
	out.sort_custom(func(x, y): return int(x.id) < int(y.id))
	return out


static func _order(w: SimWorld, s: Dictionary, cmd: Dictionary) -> bool:
	cmd.issuer = int(s.foe)
	return w.preview_command(cmd) == "" and bool(w.submit(cmd).ok)


## What the next flight lacks is ordered where the Machine builds it, one item a look.
static func _buy(w: SimWorld, s: Dictionary, mine: Array) -> void:
	var flight := _flight(s)
	for def in flight:
		var b: Dictionary = w.entities.get(int(s.cell if String(Content.production(def).facility) == CELL else s.rail), {})
		if b.is_empty():
			continue
		var each := (Content.production(def).spawns as Array).size()
		var have: int = mine.filter(func(u): return String(u.def) == def).size() + each * (b.queue as Array).filter(func(q): return String(q.item) == def).size()
		if have < int(flight[def]) and _order(w, s, {"type": "queue_unit", "building_id": int(b.id), "item": def}):
			return


static func _send(w: SimWorld, s: Dictionary, mine: Array) -> void:
	s.next = w.tick + GAP
	var flight := _flight(s)
	s.sent = int(s.sent) + 1
	for def in flight:
		var left := int(flight[def])
		for u in mine:
			if left > 0 and String(u.def) == def and (not s.out.has(int(u.id)) or bool(s.out[int(u.id)].home)):
				s.out[int(u.id)] = {"at": w.tick, "leg": int(s.sent) % SEARCH.size(), "home": false}
				left -= 1


static func _place(w: SimWorld, s: Dictionary, leg: int) -> Vector2:
	var start := AIUtil.enemy_spawn(w, int(s.foe))
	var to := (Vector2(w.map.w, w.map.h) / 2.0 - start).sign()
	return Airfield.clamp_in(w, start + (SEARCH[leg] as Vector2) * to)


## One aircraft that is out: home when its time is up; at what it sees; else on to the next place.
static func _steer(w: SimWorld, s: Dictionary, u: Dictionary, o: Dictionary) -> void:
	if bool(o.home):
		return
	var doing := String(u.order.get("type", "idle"))
	if w.tick - int(o.at) > STAY:
		o.home = true
		var b: Dictionary = w.entities.get(int(s.rail), w.entities.get(int(s.cell), {}))
		_order(w, s, {"type": "move", "unit_ids": [int(u.id)], "target": Vector2(b.get("pos", AIUtil.base_pos(w, int(s.foe))))})
		return
	if doing == "attack" and w.entities.has(int(u.order.get("target_id", -1))):
		return
	var prey := _prey(w, s, u)
	if prey >= 0 and _order(w, s, {"type": "attack", "unit_ids": [int(u.id)], "target_id": prey}):
		return
	var to := _place(w, s, int(o.leg))
	if (u.pos as Vector2).distance_to(to) <= NEAR:
		o.leg = (int(o.leg) + 1) % SEARCH.size()
		to = _place(w, s, int(o.leg))
	elif doing == "move":
		return
	_order(w, s, {"type": "move", "unit_ids": [int(u.id)], "target": to})


## The nearest thing its side sees that its weapon reaches, within its sight, portals and pad first; -1 none. It lets the bunker's entrance be: with that all is lost,
## and a new player would lose it before he has seen the rest.
static func _prey(w: SimWorld, s: Dictionary, u: Dictionary) -> int:
	var weapon := Content.weapon(String(Content.unit(String(u.def)).get("weapon", "")))
	var best := -1
	var near := INF
	for t in w.visible_enemies(int(s.foe)):
		var d := (u.pos as Vector2).distance_to(t.pos)
		if d > float(Content.unit(String(u.def)).sight) + 2.0 or not SimWorld.Air.can_target(weapon, t) or bool(t.get("wounded", false)):
			continue
		if String(t.def) == U.ENTRANCE:
			continue
		if AIR_PARTS.has(String(t.def)):
			d -= 100.0
		if d < near:
			near = d
			best = int(t.id)
	return best
