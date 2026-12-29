extends RefCounted
## G13 slice 6 raids on the main lab, its add-on labs, a refinery and an opened find (DEF-03, decision 16). CONTRACTS_S6 sections 1, 9; the shape is Attacks13's.
## A raid on the floor only stops the work (Lab13, Refine13, Finds13 look at the floor themselves). Raiders who HOLD the floor:
##   C6.RAID_HOLD_TICKS: the main lab's work in progress is lost, and the shut door of the first add-on lab gives way; each further one takes as long again.
##     An add-on lab behind its door is safe until then, and a taken one is that lab alone: whoever takes the floor back has the main lab at once.
##   C6.RAID_WRECK_TICKS: what stands there is gone: the lab floor with its samples and packages and the add-ons they hold, a refinery, an opened find.
## Finished research stays. Sealed blast doors (lockdown) keep them out, and the hold starts anew. Nothing changes hands, nobody but the owner uses a lab.
## Taken back: C6.RAID_FREE_TICKS after the floor is in order again a held add-on lab is clear.
## State, only while it lasts: floor.lab_held13 {by, since, main (the main lab's work is lost)}, add-on held_by, held_since, damage, freed (tick).

const U = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const C6 = preload("res://sim/systems/content13_s6.gd")

const HELD := "lab_held13"
const LAB := "lab"
const REFINERY := "refinery"


static func _lab_on(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> Dictionary:
	var L: Dictionary = w.sys_state.lab13.labs.get(int(entrance.id), {})
	return L if int(L.get("floor_id", -1)) == int(floor.id) else {}


static func _refineries(floor: Dictionary) -> Array:
	return (floor.get("works", []) as Array).filter(func(k): return String(k.get("template", "")) == REFINERY and String(k.state) == "done")


## The opened find behind this floor that can still be ruined, or {}.
static func _open_find(w: SimWorld, floor: Dictionary) -> Dictionary:
	var find: Dictionary = SimWorld.Finds13.at_place(w, "f:%d" % int(floor.id))
	return find if String(find.get("state", "")) == "open" else {}


static func _target(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> bool:
	return String(floor.get("room", {}).get("type", "")) == LAB or not _lab_on(w, entrance, floor).get("addons", []).is_empty() \
		or not _refineries(floor).is_empty() or not _open_find(w, floor).is_empty()


## Understrike11._resolve_sector: raiders have just taken this floor.
static func on_occupied(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> void:
	if w.sys_state.network13.bunkers.has(int(entrance.id)):
		_hold(w, entrance, floor)


## Network13.tick, after Spoil13 (only with finds13 on): each bunker every C6.SCAN_TICKS, on its own tick.
static func tick(w: SimWorld) -> void:
	var bunkers: Dictionary = w.sys_state.network13.bunkers
	var ids := bunkers.keys()
	ids.sort()
	for id in ids:
		if (w.tick + int(id)) % C6.SCAN_TICKS != 0:
			continue
		var entrance: Dictionary = w.entities.get(id, {})
		for floor in entrance.get("understrike_floors", []):
			if floor.has("occupied_by") or floor.has(HELD):
				_hold(w, entrance, floor)
		var L: Dictionary = w.sys_state.lab13.labs.get(id, {})
		if not (L.get("addons", []) as Array).is_empty():
			_free(w, entrance, L)


static func _hold(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> void:
	var by := int(floor.get("occupied_by", -1))
	if by < 0 or bool(floor.get("lockdown", false)) or not _target(w, entrance, floor):
		floor.erase(HELD)
		return
	if int(floor.get(HELD, {}).get("by", -1)) != by:
		floor[HELD] = {"by": by, "since": w.tick, "main": false}
	var held: Dictionary = floor[HELD]
	var age := w.tick - int(held.since)
	if age < C6.RAID_HOLD_TICKS:
		return
	var L := _lab_on(w, entrance, floor)
	if not L.is_empty():
		if not bool(held.main):
			held.main = true
			SimWorld.Lab13.lose_work(w, L, SimWorld.Lab13.MAIN)
			w.emit("Raid13LabHeld", _row(L).merged({"slot": SimWorld.Lab13.MAIN, "by": by}))
		var doors := age / C6.RAID_HOLD_TICKS   # that many have given way, bay 1 first
		for i in mini(doors, (L.addons as Array).size()):
			if int(L.addons[i].held_by) != by:
				_take(w, L, L.addons[i], by)
	if age >= C6.RAID_WRECK_TICKS:
		floor.erase(HELD)
		_wreck(w, entrance, floor, L, by)


static func _row(L: Dictionary) -> Dictionary:
	return {"owners": [int(L.owner)], "building_id": int(L.bunker), "floor_id": int(L.floor_id)}


static func _take(w: SimWorld, L: Dictionary, A: Dictionary, by: int) -> void:
	A.held_by = by
	A.held_since = w.tick
	A.damage = C6.RAID_ADDON_DAMAGE
	A.erase("freed")
	SimWorld.Lab13.lose_work(w, L, str(int(A.id)))
	w.emit("Raid13LabHeld", _row(L).merged({"slot": str(int(A.id)), "by": by}))


## The floor is the player's again: crews clear each held add-on lab. The main lab does not wait for them.
static func _free(w: SimWorld, entrance: Dictionary, L: Dictionary) -> void:
	var floor := U._floor(entrance, int(L.floor_id))
	var ours := not floor.is_empty() and U.sector_operational(floor) and not floor.has("raid")
	for A in L.addons:
		if int(A.held_by) < 0:
			continue
		if not ours:
			A.erase("freed")
		elif not A.has("freed"):
			A.freed = w.tick
		elif w.tick - int(A.freed) >= C6.RAID_FREE_TICKS:
			A.erase("freed")
			A.held_by = -1
			A.held_since = -1
			A.damage = 0
			w.emit("Raid13LabFreed", _row(L).merged({"slot": str(int(A.id))}))


## Two minutes in their hands: all of it is gone, nothing comes back.
static func _wreck(w: SimWorld, entrance: Dictionary, floor: Dictionary, L: Dictionary, by: int) -> void:
	var ev := {"owners": [int(entrance.owner)], "building_id": int(entrance.id), "floor_id": int(floor.id), "by": by}
	if not L.is_empty():
		L.addons = (L.addons as Array).filter(func(A): return int(A.held_by) < 0)   # one that still holds out stays, dark, for a new main lab
	if String(floor.get("room", {}).get("type", "")) == LAB:
		floor.erase("room")
		if not L.is_empty():
			SimWorld.Lab13._gone(w, L)
		w.emit("Raid13LabWrecked", ev.merged({"part": LAB, "name": String(C6.FLOORS[LAB].name)}))
	for work in _refineries(floor):
		floor.works.erase(work)   # Refine13 forgets its plant at its next step
		w.emit("Raid13LabWrecked", ev.merged({"part": REFINERY, "name": String(C6.WINGS[REFINERY].name)}))
	var find := _open_find(w, floor)
	if not find.is_empty():
		find.state = "lost"
		find.left = 0
		SimWorld.Finds13._halt(w, find)
		if String(find.kind) == "cavern":
			SimWorld.Cave13.harm(w, find, "fill", 0)
		w.emit("Raid13LabWrecked", ev.merged({"part": "find", "name": "the opened chamber", "find_id": int(find.id)}))
	U._track(w, entrance)


static func on_entrance_destroyed(_w: SimWorld, _entrance: Dictionary) -> void:
	pass   # floor.lab_held13 goes with its floor, the add-ons with their lab (Lab13)


## What raiders do to this side's labs, refineries and opened finds in one bunker: [{floor_id, by, loss (seconds until the work is lost, 0: it is), wreck (seconds
## until all of it is gone), text}]. [] for any other side.
static func page(w: SimWorld, fid: int, bunker_id: int) -> Array:
	var out: Array = []
	var entrance: Dictionary = w.entities.get(bunker_id, {})
	if not w.sys_state.has("lab13") or not SimWorld.Network13.plays(w, fid) or int(entrance.get("owner", -1)) != fid:
		return out
	for floor in entrance.get("understrike_floors", []):
		if not floor.has(HELD):
			continue
		var age := w.tick - int(floor[HELD].since)
		var loss := ceili(maxi(0, C6.RAID_HOLD_TICKS - age) / float(SimWorld.TICK_RATE))
		var wreck := ceili(maxi(0, C6.RAID_WRECK_TICKS - age) / float(SimWorld.TICK_RATE))
		var where := "Raiders hold B%d." % (Floor11.floor_index(entrance, int(floor.id)) + 1)
		out.append({"floor_id": int(floor.id), "by": int(floor[HELD].by), "loss": loss, "wreck": wreck,
			"text": "%s Its unfinished work is lost in %d seconds, everything there in %d." % [where, loss, wreck] if loss > 0 \
				else "%s The work there is lost; in %d seconds everything there is gone." % [where, wreck]})
	return out
