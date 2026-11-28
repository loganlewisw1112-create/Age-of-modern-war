extends RefCounted
## Authoritative bunker topology and excavation. The entrance is a normal building.

const ENTRANCE := "a_understrike_entrance"
const MAX_FLOORS := 15
const JOBS := "understrike11_excavations"


static func open_first_floor(w: SimWorld, entrance: Dictionary) -> void:
	entrance.understrike_floors = [_new_floor(w, entrance.cell, 1)]


static func _new_floor(w: SimWorld, origin: Vector2i, depth: int) -> Dictionary:
	return {
		"id": w._new_id(),
		"sector_id": w._new_id(),
		"origin": Vector3i(origin.x, -depth, origin.y),
	}


static func validate_command(w: SimWorld, cmd: Dictionary) -> String:
	if bool(w.cfg.get("live_mode", false)):
		return "Excavation is unavailable in Live mode."
	var fid := int(cmd.issuer)
	if String(w.factions[fid].faction_def) != "human_a" or int(w.factions[fid].stage) < 8:
		return "Excavation requires Stage 8 Modern Human engineering."
	var id := int(cmd.get("building_id", -1))
	var entrance: Dictionary = w.entities.get(id, {})
	if entrance.get("def") != ENTRANCE or int(entrance.get("owner", -1)) != fid:
		return "Select a bunker entrance you control."
	var floors: Array = entrance.get("understrike_floors", [])
	if floors.is_empty():
		return "Finish the bunker entrance before excavating."
	if floors.size() >= MAX_FLOORS:
		return "This bunker has reached its floor limit."
	if w.sys_state.get(JOBS, {}).has(id):
		return "This bunker already has an excavation in progress."
	return w.can_afford(fid, excavation_cost(floors.size() + 1))


static func excavation_cost(depth: int) -> Dictionary:
	return {"credits": 75 * depth, "ore": 20 * depth}


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	var id := int(cmd.building_id)
	var depth: int = w.entities[id].understrike_floors.size() + 1
	if not w.spend(int(cmd.issuer), excavation_cost(depth), "understrike_excavation"):
		return
	if not w.sys_state.has(JOBS):
		w.sys_state[JOBS] = {}
	var jobs: Dictionary = w.sys_state[JOBS]
	jobs[id] = {"depth": depth, "owner": int(cmd.issuer), "ready_tick": w.tick + 20 * depth}


static func tick(w: SimWorld) -> void:
	if not w.sys_state.has(JOBS):
		return
	var jobs: Dictionary = w.sys_state[JOBS]
	var ids := jobs.keys()
	ids.sort()
	for id in ids:
		var entrance: Dictionary = w.entities.get(id, {})
		var job: Dictionary = jobs[id]
		if entrance.is_empty() or entrance.owner != job.owner:
			jobs.erase(id)
			continue
		if w.tick < int(job.ready_tick):
			continue
		var floor := _new_floor(w, entrance.cell, int(job.depth))
		entrance.understrike_floors.append(floor)
		jobs.erase(id)
		w.emit("UnderstrikeFloorExcavated", {"building_id": id, "floor_id": floor.id})
	if jobs.is_empty():
		w.sys_state.erase(JOBS)
