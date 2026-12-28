extends RefCounted
## G13: a unit that comes back to the map. Several systems keep a list of the units that have their mechanic (legs to set down,
## crushing, mine detection, radar, jammer, auras, ...). They look at every new unit number once, on the next tick, and only among
## the units on the map; Airdef also drops an id as soon as the unit is away. A drone made straight into the UGV Bay, a vehicle built
## or saved in a bunker, a Juggernaut saved in its hangar were therefore never listed again. Transport._reinsert, the one way back
## to the map, calls this. The lists are caches (never saved): a match saved before this came is right again after loading.
## Only in matches with a G13 rule; G12 matches keep their old behaviour.

const G4bMech = preload("res://sim/systems/g4b_mech.gd")
const G5Mech = preload("res://sim/systems/g5_mech.gd")
const MachineG6 = preload("res://sim/systems/machine_g6.gd")
const Airdef = preload("res://sim/systems/airdef.gd")
const Auras = preload("res://sim/systems/auras.gd")
const Bearer = preload("res://sim/systems/ammo_bearer.gd")


static func on(w: SimWorld) -> bool:
	return w.sys_state.has("network13") or w.sys_state.has("strike13")


static func back(w: SimWorld, units: Array) -> void:
	if not on(w):
		return
	for u in units:
		_g4b(w, u)
		_g5(w, u)
		_machine(w, u)
		_airdef(w, u)
		_aura(w, u)
		_bearer(w, u)


## The cache `key`, or null when it is not built yet or has still to look at this unit number itself.
static func _seen(w: SimWorld, key: String, next: String, u: Dictionary):
	var st = w.cache.get(key)
	return st if st != null and int(u.id) < int(st[next]) else null


## Into an ascending list, once.
static func _put(ids: Array, id: int) -> void:
	var i := ids.bsearch(id)
	if i >= ids.size() or int(ids[i]) != id:
		ids.insert(i, id)


static func _g4b(w: SimWorld, u: Dictionary) -> void:
	var st = _seen(w, "g4b_sub", "next_id", u)
	if st != null and G4bMech._mask(st, String(u.def)) != 0:
		_put(st.ids, int(u.id))


static func _g5(w: SimWorld, u: Dictionary) -> void:
	var st = _seen(w, "g5_sub", "next_id", u)
	if st == null:
		return
	var m := G5Mech._mask(st, String(u.def))
	if m != 0:
		G5Mech.init_unit(u)
	if m & G5Mech.M_SQUAD:
		_put(st.sqb[int(u.id) % G5Mech.SQUAD_EVERY], int(u.id))
	if m & G5Mech.M_DTEAM:
		_put(st.dt, int(u.id))
		if G5Mech._tact_active(u):
			st.act[int(u.id)] = true
	if m & G5Mech.M_AURA:
		_put(st.au, int(u.id))


static func _machine(w: SimWorld, u: Dictionary) -> void:
	var st = _seen(w, "mg6_sub", "next_id", u)
	if st == null:
		return
	var m := MachineG6._mask_of(st, u)
	if m != 0:
		st.any = true
	for bit in MachineG6.MECHS:
		if m & int(bit):
			_put(st.ids[int(bit)], int(u.id))


static func _airdef(w: SimWorld, u: Dictionary) -> void:
	var st = _seen(w, "airdef_sub", "next_id", u)
	if st == null:
		return
	var m := Airdef._mask_of(st, u)
	for k in Airdef.LISTS:
		if m & int(Airdef.LISTS[k]):
			_put(st[k], int(u.id))


static func _aura(w: SimWorld, u: Dictionary) -> void:
	var st = _seen(w, "auras_scan", "next", u)
	if st != null and not Auras.aura_of(String(u.def)).is_empty():
		_put(st.ids, int(u.id))


static func _bearer(w: SimWorld, u: Dictionary) -> void:
	var st = _seen(w, "bearer61", "nid", u)
	if st != null and Bearer.is_bearer(u):
		_put(st.ids, int(u.id))
