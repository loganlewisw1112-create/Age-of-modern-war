extends RefCounted
## G13 slice 5 AIR-12: the hospital floor. The soldiers a Seraph (or a Gryphon, by an extract) brings in are treated here and go back to the bunker's reserve; medical.gd says who is wounded,
## how badly, and what a healed one gets back (Medical.heal). Two casualty lifts bring the stretchers down from the aircraft floors (owner's answer 14),
## the medical services lift, in its own shaft, crates of medical stores, made up out of the bunker's stock, from the top. None of them has to do with the weapons lifts (air_stores13.gd).
## sys_state.air_hospital13 = {ver, floors {floor id: H}}, only when cfg.airwing13. Numbers: content13/air/hospital.json.
##   H {id, bunker, owner, pats {unit id: P}, doses, want (what the stores are kept at), mass (mass-casualty mode), cars [the two casualty lifts], lift (the services lift; its `on` switches all three), why}
##   P {unit (its record: it is nowhere else), tag red | yellow | green, step, ward "hall" | theatre | icu | ward, t (ticks left there), since, why}
##   lift {hp, down, on, state idle | load | ride | unload | back, t, total, what "" | stretchers | stores, units [records], doses, from (floor id, -1 the top)}; the same for each car. A save from before the cars may have stretchers in its services lift: it delivers them.
## Way through: red theatre, intensive care, recovery; yellow recovery; green a short stay in recovery. Red goes first. Each stage takes doses; without a bed or
##   without stores a patient waits where he is, stable: nobody bleeds in here. Raided, held, damaged or switched off, all stands still; no power, half pace.
## Hook for slice 3 (residents and civilians, another branch): `admit` takes any unit record, and `tag_of` reads only left13.
## Events: AirPatientIn, AirPatientHealed (and Reinforcement, as from any hospital), AirMedLiftDown, AirMedLiftUp, AirHospitalLost.

const U = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const C5 = preload("res://sim/systems/content13_s5.gd")
const AirTube13 = preload("res://sim/systems/air_tube13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")

const Ward13 = preload("res://sim/systems/air_ward13.gd")
const KEY := "air_hospital13"
const PATH := {"red": ["theatre", "icu", "ward"], "yellow": ["ward"], "green": ["ward"]}
const RANK := {"red": 0, "yellow": 1, "green": 2}


static func _wing() -> Variant:
	return SimWorld.Network13.AirWing13


static func setup(w: SimWorld) -> void:
	w.sys_state[KEY] = {"ver": 1, "floors": {}}


static func _floors(w: SimWorld) -> Dictionary:
	return w.sys_state.get(KEY, {}).get("floors", {})


## The hospital floor of this bunker, or {}.
static func of(w: SimWorld, bunker: int) -> Dictionary:
	for H in _floors(w).values():
		if int(H.bunker) == bunker:
			return H
	return {}


static func _emit(w: SimWorld, type: String, H: Dictionary, data := {}) -> void:
	w.emit(type, {"owners": [int(H.owner)], "building_id": int(H.bunker), "floor_id": int(H.id)}.merged(data, true))


## Medical.has_medical: this side can treat its wounded: a hospital floor that works, or a Seraph that has a hangar, wherever it is.
static func serves(w: SimWorld, fid: int) -> bool:
	for H in _floors(w).values():
		if int(H.owner) == fid and gate(w, H) == "":
			return true
	for c in w.sys_state.get("air_wing13", {}).get("crafts", {}).values():
		if c.type == "seraph" and int(c.owner) == fid:
			return true
	return false


# ---------------------------------------------------------------- records and losses
static func _sync(w: SimWorld) -> void:
	var all := _floors(w)
	var there := {}
	for bunker in _wing()._ids(w.sys_state[AirTube13.KEY].tubes):
		for floor in w.entities.get(bunker, {}).get("understrike_floors", []):
			if String(floor.get("room", {}).get("full13", "")) != "air_hospital":
				continue
			there[int(floor.id)] = true
			if not all.has(int(floor.id)):
				all[int(floor.id)] = {"id": int(floor.id), "bunker": bunker, "owner": int(w.entities[bunker].owner), "pats": {}, "doses": 0, "want": int(C5.hospital("stores").want), "mass": false, "why": "",
					"lift": _new_lift(), "cars": [_new_lift(), _new_lift()]}
	for id in _wing()._ids(all):
		if not there.has(id):
			_drop(w, all[id], SimWorld.NEUTRAL)
		else:
			Ward13.fit(all[id])
			if not all[id].has("cars"):
				all[id].cars = [_new_lift(), _new_lift()]


static func _new_lift() -> Dictionary:
	return {"hp": int(C5.hospital("lift").hp), "down": false, "on": true, "state": "idle", "t": 0, "total": 0, "what": "", "units": [], "doses": 0, "from": -1}


## The casualty lifts, then the services lift.
static func lifts(H: Dictionary) -> Array:
	return (H.get("cars", []) as Array) + [H.lift]


static func _riding(H: Dictionary) -> Array:
	var out: Array = []
	for lift in lifts(H):
		out.append_array(lift.units)
	return out


## The floor is gone, and all who lay in it.
static func _drop(w: SimWorld, H: Dictionary, killer: int) -> void:
	var lost := units_of(H)
	_floors(w).erase(int(H.id))
	_emit(w, "AirHospitalLost", H, {"patients": lost.size()})
	for u in lost:
		u.pos = w.entities[int(H.bunker)].pos if w.entities.has(int(H.bunker)) else u.pos
		w.entities[int(u.id)] = u
		w.destroy(int(u.id), "bunker_lost", killer)
	SimWorld.Transport._invalidate(w)


static func on_entrance_destroyed(w: SimWorld, entrance: Dictionary, killer: int) -> void:
	var H := of(w, int(entrance.id))
	if not H.is_empty():
		_drop(w, H, killer)


static func units_of(H: Dictionary) -> Array:
	return _wing()._ids(H.pats).map(func(id): return H.pats[id].unit) + _riding(H)


## Every soldier in a hospital floor or its lifts (AirWing13.units_below: supply and the count of units).
static func units(w: SimWorld) -> Array:
	var out: Array = []
	for id in _wing()._ids(_floors(w)):
		out.append_array(units_of(_floors(w)[id]))
	return out


# ---------------------------------------------------------------- room
static func _ward(H: Dictionary, name: String) -> int:
	return int(C5.hospital("wards")[name].beds) + (int(C5.hospital("rules").mass_beds) if name == "ward" and bool(H.mass) else 0)


static func beds(H: Dictionary) -> int:
	return _ward(H, "theatre") + _ward(H, "icu") + _ward(H, "ward")


static func free_beds(H: Dictionary) -> int:
	return beds(H) - (H.pats as Dictionary).size() - _riding(H).size()


## Why this floor stands still, or "".
static func gate(w: SimWorld, H: Dictionary) -> String:
	var entrance: Dictionary = w.entities.get(int(H.bunker), {})
	if entrance.is_empty() or int(entrance.owner) != int(H.owner):
		return "Another side holds this bunker."
	return AirTube13.gate_error(entrance, Floor11.floor_index(entrance, int(H.id)))


## Why no stretcher comes down, or "": one casualty lift is enough.
static func lift_error(H: Dictionary) -> String:
	if not bool(H.lift.on):
		return "The medical lifts are stopped by your order."
	var cars: Array = H.get("cars", [])
	return "Both casualty lifts are damaged: crews are repairing them." if not cars.is_empty() and cars.all(func(car): return bool(car.down)) else ""


## Why a Seraph of this bunker cannot hand over its wounded here now, or "".
static func room_error(w: SimWorld, bunker: int) -> String:
	var H := of(w, bunker)
	if H.is_empty():
		return "This bunker has no hospital floor."
	if gate(w, H) != "":
		return "The hospital floor is raided, held, damaged or switched off."
	if lift_error(H) != "":
		return lift_error(H)
	return "" if free_beds(H) > 0 else "The hospital floor is full."


# ---------------------------------------------------------------- treatment
## How badly: by the time he had left (medical.gd: light wounds are those that bled for light_s at most).
static func tag_of(u: Dictionary) -> String:
	var left := int(u.get("left13", 0))
	if left >= SimWorld.Medical.bleed_ticks() - int(float(SimWorld.Medical.cfg().get("light_s", 30)) * 20.0):
		return "green"
	return "red" if left < int(C5.hospital("rules").red_left) else "yellow"


## A wounded unit's record, taken from wherever it was, gets a place in the hall (triage).
static func admit(w: SimWorld, H: Dictionary, u: Dictionary) -> void:
	H.pats[int(u.id)] = {"unit": u, "tag": tag_of(u), "step": 0, "ward": "hall", "t": 0, "since": w.tick, "why": ""}
	Ward13.admit(H, H.pats[int(u.id)], PATH[tag_of(u)])
	u.erase("left13")
	_emit(w, "AirPatientIn", H, {"id": int(u.id), "tag": String(H.pats[int(u.id)].tag)})


## The wards this patient goes through.
static func path_of(P: Dictionary) -> Array:
	return P.get("path", PATH[P.tag])


## Red, yellow, green; then who came first; then the id.
static func _order(H: Dictionary) -> Array:
	var ids := (H.pats as Dictionary).keys()
	var mass := bool(H.mass)
	var keys: Array = ids.map(func(id):
		var p: Dictionary = H.pats[id]
		return [int(mass and p.has("black")), RANK[p.tag], p.since, id])   # many wounded: those who can be saved come first
	keys.sort()
	return keys.map(func(k): return k[3])


static func stage_ticks(H: Dictionary, P: Dictionary, ward: String) -> int:
	var n := int(C5.hospital("wards")[ward].ticks)
	if P.tag == "green":
		n = n * int(C5.hospital("rules").green_percent) / 100
	return n * int(C5.hospital("rules").mass_percent) / 100 if bool(H.mass) else n


static func _round(w: SimWorld, H: Dictionary, entrance: Dictionary) -> void:
	var taken := {"hall": 0, "theatre": 0, "icu": 0, "ward": 0, "quarantine": 0, "fitting": 0}
	for id in Ward13.round_start(w, H, entrance):
		_emit(w, "AirPatientDied", H, {"id": id, "def": String(H.pats[id].unit.def)})
		Ward13.die(w, H, id)
	for P in H.pats.values():
		taken[P.ward] += 1
	H.why = ""
	var W := C5.hospital("wards")
	var beds_in := {}
	for ward in taken:
		beds_in[ward] = _ward(H, ward) if W.has(ward) else 0
	for id in _order(H):
		var P: Dictionary = H.pats[id]
		if int(P.t) > 0:
			continue
		if P.has("on"):
			P.erase("on")
			Ward13.leave(H, P)
		var early := Ward13.early(H, P)
		if early or int(P.step) >= path_of(P).size():
			_healed(w, H, P, entrance)
			if early:
				H.early = int(H.early) + 1
				P.unit.hp = float(P.unit.max_hp) * Ward13.rule("early_percent") / 100.0
			taken[P.ward] -= 1
			continue
		var next: String = path_of(P)[int(P.step)]
		var need := int(W[next].doses)
		P.why = "No bed is free." if taken[next] >= beds_in[next] else "Not enough medical stores." if int(H.doses) < need else Ward13.stop(H, P, next)
		if P.why != "":
			H.why = P.why
			continue
		H.doses = int(H.doses) - need
		taken[P.ward] -= 1
		taken[next] += 1
		P.ward = next
		P.step = int(P.step) + 1
		P.t = Ward13.enter(H, P, next, stage_ticks(H, P, next))
		P.on = true


## Fit again: into the bunker's reserve on this floor.
static func _healed(w: SimWorld, H: Dictionary, P: Dictionary, entrance: Dictionary) -> void:
	var u: Dictionary = P.unit
	H.pats.erase(int(u.id))
	SimWorld.Medical.heal(u)
	u.pos = entrance.pos
	u.understrike_floor_id = int(H.id)
	if not entrance.has("understrike_infantry"):
		entrance.understrike_infantry = []
	entrance.understrike_infantry.append(u)
	U._track(w, entrance)
	_emit(w, "AirPatientHealed", H, {"id": int(u.id), "def": String(u.def)})
	w.emit("Reinforcement", {"id": int(u.id), "owner": int(u.owner), "def": String(u.def), "building": int(entrance.id), "free": true})


# ---------------------------------------------------------------- tick (AirWing13.tick)
static func tick(w: SimWorld) -> void:
	var look := w.tick % 20 == 0
	if look:
		_sync(w)
	var all := _floors(w)
	for id in _wing()._ids(all):
		var H: Dictionary = all[id]
		var entrance: Dictionary = w.entities[int(H.bunker)]
		var power: bool = _wing().power(w, int(H.bunker))
		var shut: bool = not (int(entrance.owner) == int(H.owner) and AirTube13.works_now(w, int(H.bunker), int(H.id))) and gate(w, H) != ""
		if shut or w.tick % 2 == 1 and not power:
			continue
		if look:
			_mend(w, H)
		var asks: bool = _wing().turn(w.tick + int(H.id), 5, power)
		for lift in lifts(H):
			if asks or lift.state != "idle":
				_tick_lift(w, H, lift, entrance, power)
		for P in H.pats.values():
			if P.t != 0:
				P.t = maxi(0, int(P.t) - 1)
		if look:
			_round(w, H, entrance)


static func _mend(w: SimWorld, H: Dictionary) -> void:
	var L := C5.hospital("lift")
	for lift in lifts(H):
		if int(lift.hp) >= int(L.hp):
			continue
		lift.hp = mini(int(L.hp), int(lift.hp) + int(L.mend))
		if bool(lift.down) and int(lift.hp) * 2 >= int(L.hp):
			lift.down = false
			_emit(w, "AirMedLiftUp", H)


## A charge in the lift hall: the first of the three that still has something to break.
static func damage_lift(w: SimWorld, bunker: int, amount: int, by := -1) -> bool:
	var H := of(w, bunker)
	if H.is_empty() or amount <= 0:
		return false
	for lift in lifts(H):
		if int(lift.hp) <= 0:
			continue
		lift.hp = maxi(0, int(lift.hp) - amount)
		if int(lift.hp) > 0 or bool(lift.down):
			return false
		lift.down = true
		_emit(w, "AirMedLiftDown", H, {"by": by})
		return true
	return false


static func _go(lift: Dictionary, state: String, ticks: int) -> void:
	lift.state = state
	lift.t = ticks
	lift.total = ticks


static func _tick_lift(w: SimWorld, H: Dictionary, lift: Dictionary, entrance: Dictionary, power: bool) -> void:
	if bool(lift.down) or not bool(H.lift.on):
		return   # it stands where it is, with whoever is in it
	if lift.state == "idle":
		if _wing().turn(w.tick + int(H.id), 5, power):
			if is_same(lift, H.lift):
				_crate(w, H, entrance)
			else:
				_pick(w, H, lift, entrance)
		return
	lift.t = int(lift.t) - 1
	if int(lift.t) > 0:
		return
	var L := C5.hospital("lift")
	var ride := int(L.ride) * maxi(1, absi(Floor11.floor_index(entrance, int(H.id)) - Floor11.floor_index(entrance, int(lift.from))))   # the top is floor -1, one above B1
	match String(lift.state):
		"load":
			_go(lift, "ride", ride)
		"ride":
			_go(lift, "unload", int(L.unload))
		"unload":
			for u in lift.units:
				admit(w, H, u)
			H.doses = int(H.doses) + int(lift.doses)
			lift.units = []
			lift.doses = 0
			_go(lift, "back", ride)
		"back":
			lift.what = ""
			lift.from = -1
			_go(lift, "idle", 0)


## A casualty lift goes to an aircraft standing on its floor with wounded aboard, by id.
static func _pick(w: SimWorld, H: Dictionary, lift: Dictionary, entrance: Dictionary) -> void:
	var L := C5.hospital("lift")
	var crafts: Dictionary = w.sys_state[_wing().KEY].crafts
	for id in _wing()._ids(crafts):
		var c: Dictionary = crafts[id]
		if int(c.bunker) != int(H.bunker) or not c.state in ["deck", "stowed", "service", "repair"] or not c.unit.has("cargo"):
			continue
		var aboard: Array = _wing().Seraph13.patients(w, c)   # a Seraph's, or what a Gryphon brought from an extract
		var n := mini(mini(int(L.car), aboard.size()), free_beds(H))
		if n <= 0 or AirTube13.gate_error(entrance, Floor11.floor_index(entrance, int(c.floor))) != "":
			continue
		lift.units = aboard.slice(0, n)
		_wing().Seraph13.unload(c.unit, lift.units)
		if aboard.size() == n:
			c.erase("note")
		lift.what = "stretchers"
		lift.from = int(c.floor)
		_go(lift, "load", int(L.load))
		return


## The services lift fetches a crate when the shelves are below what they are kept at.
static func _crate(w: SimWorld, H: Dictionary, entrance: Dictionary) -> void:
	var lift: Dictionary = H.lift
	var S := C5.hospital("stores")
	if int(H.doses) + int(S.doses) <= int(H.want) and Stock13.spend_at(w, entrance, S.cost, "air_hospital"):
		lift.doses = int(S.doses)
		lift.what = "stores"
		lift.from = -1
		_go(lift, "load", int(C5.hospital("lift").load))


# ---------------------------------------------------------------- orders
## {type, issuer, building_id}: air_medlift (on), air_medstock (amount: what the medical stores are kept at), air_mass (on: mass-casualty mode, six more beds at a slower pace).
static func validate_command(w: SimWorld, cmd: Dictionary) -> String:
	if not _wing().on(w):
		return AirTube13.NOT_ON
	for field in ["building_id", "amount"]:
		if cmd.has(field) and not typeof(cmd[field]) in [TYPE_INT, TYPE_FLOAT]:
			return AirTube13.NOT_VALID
	var err: String = SimWorld.Network13.common_error(w, cmd)
	if err != "":
		return err
	var H := of(w, int(cmd.building_id))
	if H.is_empty():
		return "This bunker has no hospital floor."
	if int(H.owner) != int(cmd.issuer):
		return "This floor was built by another side: it does not work for you."
	if cmd.type in ["air_blood", "air_quarantine"]:
		return Ward13.order_error(H, cmd)
	if cmd.type == "air_medstock":
		var n := int(cmd.get("amount", -1))
		if n < 0 or n > int(C5.hospital("stores").most):
			return "Its shelves hold %d treatments." % int(C5.hospital("stores").most)
		return "This order already stands." if n == int(H.want) else ""
	if typeof(cmd.get("on")) != TYPE_BOOL:
		return AirTube13.NOT_VALID
	if bool(cmd.on) == bool(H.lift.on if cmd.type == "air_medlift" else H.mass):
		return "This order already stands."
	if cmd.type == "air_mass" and not bool(cmd.on) and free_beds(H) < int(C5.hospital("rules").mass_beds):
		return "The extra beds are taken: they are folded away when they are free."
	return ""


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	if validate_command(w, cmd) != "":
		return
	var H := of(w, int(cmd.building_id))
	Ward13.fit(H)
	match String(cmd.type):
		"air_blood", "air_quarantine":
			Ward13.apply(H, cmd)
		"air_medlift":
			H.lift.on = bool(cmd.on)
		"air_medstock":
			H.want = int(cmd.amount)
		"air_mass":
			H.mass = bool(cmd.on)


## The practice builder and tests: full shelves.
static func fill_now(w: SimWorld, bunker: int) -> void:
	_sync(w)
	var H := of(w, bunker)
	if not H.is_empty():
		H.doses = int(H.want)
		H.blood = int(H.blood_want)


# ---------------------------------------------------------------- read side (pure): board fact s5.medevac.api
static func page(w: SimWorld, building: int, fid: int) -> Dictionary:
	var H := of(w, building)
	if H.is_empty() or int(H.owner) != fid or not w.entities.has(building):
		return {}
	var wards := {"hall": {"taken": 0, "beds": 0}}
	for name in Ward13.ALL:
		wards[name] = {"taken": 0, "beds": _ward(H, name)}
	var list: Array = []
	for id in _order(H):
		var P: Dictionary = H.pats[id]
		wards[P.ward].taken += 1
		list.append({"id": id, "def": String(P.unit.def), "tag": String(P.tag), "ward": String(P.ward), "percent": clampi(100 - int(P.t) * 100 / maxi(1, stage_ticks(H, P, P.ward)), 0, 100) if P.ward != "hall" else 0, "why": String(P.why),
			"black": P.has("black"), "sick": P.has("sick"), "caught": P.has("caught"), "dry": P.has("dry"), "path": path_of(P).duplicate()})
	var orders := {}
	for cmd in [["mass", {"type": "air_mass", "on": not bool(H.mass)}], ["lift", {"type": "air_medlift", "on": not bool(H.lift.on)}]]:
		orders[cmd[0]] = validate_command(w, {"issuer": fid, "building_id": building}.merged(cmd[1]))
	return {"floor_id": int(H.id), "beds": beds(H), "free": free_beds(H), "wards": wards, "patients": list, "doses": int(H.doses), "want": int(H.want), "most": int(C5.hospital("stores").most), "crate": C5.hospital("stores").cost, "mass": bool(H.mass),
		"off": gate(w, H), "why": String(H.why), "orders": orders, "cars": (H.get("cars", []) as Array).map(_lift_page), "lift": _lift_page(H.lift).merged({"on": bool(H.lift.on), "why": lift_error(H)})}.merged(Ward13.page(H))


static func _lift_page(lift: Dictionary) -> Dictionary:
	return {"state": String(lift.state), "what": String(lift.what), "stretchers": (lift.units as Array).size(), "doses": int(lift.doses), "from": int(lift.from),
		"percent": 100 - int(lift.t) * 100 / maxi(1, int(lift.total)), "hp": int(lift.hp), "down": bool(lift.down)}


static func check(w: SimWorld) -> Array[String]:
	var errors: Array[String] = []
	for id in _wing()._ids(_floors(w)):
		var H: Dictionary = _floors(w)[id]
		if free_beds(H) < 0:
			errors.append("hospital %d: %d more patients than beds" % [id, -free_beds(H)])
		if int(H.doses) < 0:
			errors.append("hospital %d: %d treatments on its shelves" % [id, H.doses])
		for u in units_of(H):
			if w.entities.has(int(u.id)) or not bool(u.get("wounded", false)):
				errors.append("hospital %d: patient %d is outside too, or not wounded" % [id, int(u.id)])
	return errors
