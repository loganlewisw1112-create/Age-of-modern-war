extends RefCounted
## G13 slice 6 cave life (XG-03): every opened cavern is a real habitat, and a hydroponics floor a closed region of its own. CONTRACTS_S6 sections 2, 8.
## The animals live in sys_state.cave13.world, a small world of their own on the G12 ecology (sim/xeno12.gd: step, ledger, audit), each habitat stepped every
## C6.CAVE_STEP_TICKS whether the match option ecology is on or off. It never touches eco12m: that world's regions belong to the surface grid.
##   cave13 {world {} | Xeno world (made with the first habitat, {} again when the last one goes: Xeno has no world without a region),
##    habitats {region id: H}, next (tick of the next season of any habitat), audit_bad (steps whose books did not balance: always 0)}
##   H {kind "sealed" | "mouth" | "hydroponics" (caves.json habitats), find_id (-1), floor_id, bunker, look 0 whole | 1 harmed | 2 dead,
##    harm (since the last step), dug (tiles dug on its floor so far),
##    next (tick of its next season)}
## Region ids: "c<find id>" a cavern, "h<floor id>" a hydroponics floor. Bats live only where the cavern has an open mouth to the surface (its own stream decides).
## HARM: digging on the floor, raiders on the floor; a cavern filled in or wrecked is dead at once. Left in peace, what is still alive grows back.
## Species, food and numbers: content13/finds/caves.json. World numbers are floats (snapped, as in G12); everything else is whole.

const U = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Xeno = preload("res://sim/xeno12.gd")
const C6 = preload("res://sim/systems/content13_s6.gd")

const KEY := "cave13"
const WHOLE := 0
const HARMED := 1
const DEAD := 2
const LOOK_WORDS := ["whole", "harmed", "dead"]


static func setup(w: SimWorld) -> void:
	if w.sys_state.has("finds13"):
		w.sys_state[KEY] = {"world": {}, "habitats": {}, "next": 0, "audit_bad": 0}


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


static func _sorted(d: Dictionary) -> Array:
	var ids := d.keys()
	ids.sort()
	return ids


static func _kind(H: Dictionary) -> Dictionary:
	return C6.caves().habitats[H.kind]


# ---------------------------------------------------------------- habitats come and go
## A new region in the cave world with its start population; the world itself with the first one.
static func _add(w: SimWorld, rid: String, H: Dictionary) -> void:
	var st: Dictionary = w.sys_state[KEY]
	var def: Dictionary = C6.caves().habitats[H.kind]
	var region: Dictionary = (def.region as Dictionary).duplicate()
	region.merge({"id": rid, "name": rid, "neighbours": []})
	if (st.world as Dictionary).is_empty():
		st.world = Xeno.new_world({"species": C6.caves().species, "regions": {rid: region}, "start": {rid: def.start}})
	else:
		st.world.regions[rid] = region
		st.world.pop[rid] = {}
		for sid in Xeno._sorted(st.world.species):
			st.world.pop[rid][sid] = float(def.start.get(sid, 0.0))
	H.next = w.tick + C6.CAVE_STEP_TICKS
	while st.habitats.size() < C6.CAVE_STEP_TICKS and (st.habitats as Dictionary).values().any(func(other): return (int(other.next) - int(H.next)) % C6.CAVE_STEP_TICKS == 0):
		H.next = int(H.next) + 1   # every habitat has a tick of its own
	st.habitats[rid] = H
	st.next = int(H.next) if st.habitats.size() == 1 else mini(int(st.next), int(H.next))


static func _remove(w: SimWorld, rid: String) -> void:
	var st: Dictionary = w.sys_state[KEY]
	st.habitats.erase(rid)
	if (st.habitats as Dictionary).is_empty():
		st.world = {}
		return
	st.world.regions.erase(rid)
	st.world.pop.erase(rid)


static func _dug(floor: Dictionary) -> int:
	var n := 0
	for work in floor.get("works", []):
		n += int(work.get("done", 0))
	return n


## True when the roof of this cavern is open to the surface: decided by the match seed and the place, as the find itself.
static func has_mouth(w: SimWorld, find: Dictionary) -> bool:
	return SimWorld.Finds13.stream(w, "cave:" + SimWorld.Finds13.Script13.place_key(w, find)).randi_range(0, 99) < C6.CAVE_MOUTH_PCT


## A cavern's chamber stands open to the hall (kind cavern only). Tiles other works cut out of it before have harmed it already.
static func on_open(w: SimWorld, find: Dictionary) -> void:
	var rid := "c%d" % int(find.id)
	if w.sys_state[KEY].habitats.has(rid):
		return
	var floor: Dictionary = SimWorld.Finds13.floor_of(w.entities.get(int(find.bunker), {}), find)
	_add(w, rid, {"kind": "mouth" if has_mouth(w, find) else "sealed", "find_id": int(find.id), "floor_id": int(find.floor_id), "bunker": int(find.bunker),
		"look": WHOLE, "harm": int(find.cut) * C6.CAVE_HARM.dig, "dug": _dug(floor)})


## Something hurt the cavern of this find: cause "dig" (n tiles cut away) or "fill" (filled in or wrecked: everything there dies now).
## A cavern nobody has opened has no record yet: find.cut remembers its tiles until then.
static func harm(w: SimWorld, find: Dictionary, cause: String, n: int) -> void:
	var rid := "c%d" % int(find.id)
	var H: Dictionary = w.sys_state[KEY].habitats.get(rid, {})
	if H.is_empty():
		return
	if cause != "fill":
		H.harm = int(H.harm) + n * int(C6.CAVE_HARM[cause])
		return
	var pop: Dictionary = w.sys_state[KEY].world.pop[rid]
	for sid in pop:
		pop[sid] = 0.0
	H.harm = 0
	_look(w, rid, H)


## Network13.on_entrance_destroyed: every habitat of the bunker goes with it.
static func on_entrance_destroyed(w: SimWorld, entrance: Dictionary) -> void:
	for rid in _sorted(w.sys_state[KEY].habitats):
		if int(w.sys_state[KEY].habitats[rid].bunker) == int(entrance.id):
			_remove(w, rid)


## Every finished hydroponics floor of the network is a region; one that was taken out is none.
static func _sync_farms(w: SimWorld) -> void:
	var st: Dictionary = w.sys_state[KEY]
	var farms := {}
	for id in _sorted(w.sys_state.network13.bunkers):
		for floor in w.entities.get(id, {}).get("understrike_floors", []):
			if SimWorld.Life13.floor_type(floor) == "hydroponics" and int(floor.room.get("remaining_ticks", 0)) == 0:
				var rid := "h%d" % int(floor.id)
				farms[rid] = true
				if not st.habitats.has(rid):
					_add(w, rid, {"kind": "hydroponics", "find_id": -1, "floor_id": int(floor.id), "bunker": int(id), "look": WHOLE, "harm": 0, "dug": 0})
	for rid in _sorted(st.habitats):
		if String(st.habitats[rid].kind) == "hydroponics" and not farms.has(rid):
			_remove(w, rid)


# ---------------------------------------------------------------- tick
## Network13.tick, last of slice 6 (only with finds13 on).
static func tick(w: SimWorld) -> void:
	var st: Dictionary = w.sys_state[KEY]
	if w.tick % C6.CAVE_FARM_TICKS == 0:
		_sync_farms(w)
	if (st.habitats as Dictionary).is_empty():
		return
	if w.tick % C6.SCAN_TICKS == 0:
		for rid in _sorted(st.habitats):
			_disturb(w, st.habitats[rid])
	if w.tick >= int(st.next):
		st.next = w.tick + C6.CAVE_STEP_TICKS
		for rid in _sorted(st.habitats):
			var H: Dictionary = st.habitats[rid]
			if w.tick >= int(H.next):
				H.next = int(H.next) + C6.CAVE_STEP_TICKS
				_season(w, rid)
			st.next = mini(int(st.next), int(H.next))


## Every SCAN_TICKS: what was dug on the floor since, and raiders on it.
static func _disturb(w: SimWorld, H: Dictionary) -> void:
	var floor := U._floor(w.entities.get(int(H.bunker), {}), int(H.floor_id))
	if int(H.look) == DEAD or floor.is_empty():
		return
	if String(H.kind) != "hydroponics":   # a hall of racks behind closed doors does not mind the drills
		var dug := _dug(floor)
		H.harm = int(H.harm) + maxi(0, dug - int(H.dug)) * int(C6.CAVE_HARM.dig)
		H.dug = dug
	if floor.has("raid") or floor.has("occupied_by"):
		H.harm = int(H.harm) + int(C6.CAVE_HARM.raid)


## One season of every habitat.
static func step(w: SimWorld) -> void:
	for rid in _sorted(w.sys_state[KEY].habitats):
		_season(w, rid)


## One season of one habitat: Xeno.step, then the harm done since the last one (deaths by the formula of eco_match12.step), then the audit of its books.
## No habitat has a neighbour, so each can be stepped alone, on its own tick: thirty of them never fall on one tick together.
static func _season(w: SimWorld, rid: String) -> void:
	var st: Dictionary = w.sys_state[KEY]
	var world: Dictionary = st.world
	var H: Dictionary = st.habitats[rid]
	var one := {"schema": world.schema, "tick": world.tick, "species": world.species, "regions": {rid: world.regions[rid]}, "pop": {rid: world.pop[rid]}, "ledger": {}, "events": []}
	var before := {"pop": {rid: (world.pop[rid] as Dictionary).duplicate()}}
	Xeno.step(one)
	if int(H.harm) > 0:
		_kill(one, rid, float(H.harm))
		H.harm = 0
	if not Xeno.audit(before, one).is_empty():
		st.audit_bad = int(st.audit_bad) + 1
	world.pop[rid] = one.pop[rid]
	world.tick = one.tick   # seasons stepped so far, of all habitats
	_look(w, rid, H)


static func _kill(world: Dictionary, rid: String, h: float) -> void:
	var R: Dictionary = C6.caves().harm
	var plants := h / (h + float(R.plant_half)) * float(R.plant_max)
	var animals := h / (h + float(R.animal_half)) * float(R.animal_max)
	for sid in Xeno._sorted(world.species):
		var p := float(world.pop[rid][sid])
		if p <= 0.0:
			continue
		var animal := String(world.species[sid].kind) != "producer"
		var loss := snappedf(p * (animals if animal else plants), 0.0001)
		var left := snappedf(p - loss, 0.0001)
		if animal and left < Xeno.EXTINCT_BELOW:
			loss = p   # the last of them are gone
			left = 0.0
		world.pop[rid][sid] = left
		world.ledger[rid][sid].died = snappedf(float(world.ledger[rid][sid].died) + loss, 0.0001)


## Whole, harmed (a shown species fell under C6.CAVE_HARMED_PCT of its start) or dead (none of them left). It says so only when it gets worse.
static func _look(w: SimWorld, rid: String, H: Dictionary) -> void:
	var def := _kind(H)
	var pop: Dictionary = w.sys_state[KEY].world.pop[rid]
	var alive: bool = (def.shown as Array).any(func(sid): return float(pop[sid]) > 0.0)
	var low: bool = (def.shown as Array).any(func(sid): return float(pop[sid]) * 100.0 < float(def.start[sid]) * C6.CAVE_HARMED_PCT)
	var now := DEAD if not alive else HARMED if low else WHOLE
	var was := int(H.look)
	H.look = now
	if now > was:
		var owner := int(w.entities.get(int(H.bunker), {}).get("owner", -1))
		w.emit("Cave13Harmed", {"owners": [owner], "building_id": int(H.bunker), "floor_id": int(H.floor_id), "find_id": int(H.find_id), "region": rid, "look": now})


# ---------------------------------------------------------------- read functions (contract section 10): pure, nothing for a side that may not see
## The regions side fid may see: in its own bunkers, a cavern only once it knows the find.
static func _seen(w: SimWorld, fid: int) -> Array:
	if not on(w) or not SimWorld.Network13.plays(w, fid):
		return []
	var habitats: Dictionary = w.sys_state[KEY].habitats
	var finds: Dictionary = w.sys_state.finds13.finds
	return _sorted(habitats).filter(func(rid): return int(w.entities.get(int(habitats[rid].bunker), {}).get("owner", -1)) == fid \
		and (int(habitats[rid].find_id) < 0 or finds.get(int(habitats[rid].find_id), {}).get("known", {}).has(fid)))


static func _animals(w: SimWorld, rid: String) -> Dictionary:
	var out := {}
	for sid in _kind(w.sys_state[KEY].habitats[rid]).shown:
		out[sid] = roundi(float(w.sys_state[KEY].world.pop[rid][sid]))
	return out


## {habitats [{find_id, floor_id, look 0 whole | 1 harmed | 2 dead, look_word, mouth (the roof is open), animals {cave_salamander, horseshoe_bat: number}, text}]}: opened caverns.
static func page(w: SimWorld, fid: int) -> Dictionary:
	var rows: Array = []
	for rid in _seen(w, fid):
		var H: Dictionary = w.sys_state[KEY].habitats[rid]
		if int(H.find_id) >= 0:
			var animals := _animals(w, rid)
			animals.merge({"cave_salamander": 0, "horseshoe_bat": 0})
			rows.append({"find_id": int(H.find_id), "floor_id": int(H.floor_id), "look": int(H.look), "look_word": LOOK_WORDS[int(H.look)],
				"mouth": String(H.kind) == "mouth", "animals": animals, "text": _text(w, rid)})
	return {"habitats": rows} if on(w) and SimWorld.Network13.plays(w, fid) else {}


## What lives there, in a sentence of its own.
static func _text(w: SimWorld, rid: String) -> String:
	var H: Dictionary = w.sys_state[KEY].habitats[rid]
	var farm := String(H.kind) == "hydroponics"
	if int(H.look) == DEAD:
		return "The crops are dead." if farm else "Nothing lives here any more."
	var animals := _animals(w, rid)
	var parts: Array = []
	for sid in _kind(H).shown:
		if int(animals[sid]) > 0:
			var def: Dictionary = C6.caves().species[sid]
			parts.append("%d %s" % [int(animals[sid]), String(def.plural) if int(animals[sid]) != 1 else String(def.name).to_lower()])
	var life := " and ".join(parts)
	if int(H.look) == WHOLE:
		return "A closed garden: %s." % life if farm else "Undisturbed: %s." % life
	return "Raiders trampled the racks: %s left." % life if farm else "Disturbed: %s left. Stop digging and fighting on this floor, and they come back." % life


## The rows of the ecology map (F8): [{region, kind, find_id, floor_id, bunker, cell (of the entrance), name, look, look_word, animals, text}].
static func map_rows(w: SimWorld, fid: int) -> Array:
	var out: Array = []
	for rid in _seen(w, fid):
		var H: Dictionary = w.sys_state[KEY].habitats[rid]
		var entrance: Dictionary = w.entities[int(H.bunker)]
		var farm := String(H.kind) == "hydroponics"
		out.append({"region": rid, "kind": "hydroponics" if farm else "cavern", "find_id": int(H.find_id), "floor_id": int(H.floor_id), "bunker": int(H.bunker),
			"cell": Vector2i(entrance.cell), "name": "%s B%d of %s" % ["Hydroponics on" if farm else "Wet cavern behind", Floor11.floor_index(entrance, int(H.floor_id)) + 1,
				SimWorld.Network13.bunker_name(w, int(H.bunker))], "look": int(H.look), "look_word": LOOK_WORDS[int(H.look)], "animals": _animals(w, rid), "text": _text(w, rid)})
	return out
