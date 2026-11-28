extends RefCounted
## Authoritative bunker topology and excavation. The entrance is a normal building.

const ENTRANCE := "a_understrike_entrance"
const MAX_FLOORS := 15
const JOBS := "understrike11_excavations"


static func open_first_floor(w: SimWorld, entrance: Dictionary) -> void:
	entrance.understrike_floors = [_new_floor(w, entrance, 1, "reinforced")]


static func _new_floor(w: SimWorld, entrance: Dictionary, depth: int, rock: String) -> Dictionary:
	var origin: Vector2i = entrance.cell
	return {
		"id": w._new_id(),
		"sector_id": w._new_id(),
		"origin": Vector3i(origin.x, -depth, origin.y),
		"size": int(entrance.size),
		"rock": rock,
	}


## The starter geology model derives a stable stratum from the map seed and shaft position.
static func rock_at(w: SimWorld, origin: Vector2i, depth: int) -> String:
	var layer := posmod(w.seed_value + origin.x * 17 + origin.y * 31 + depth * 13, 11)
	if layer == 0:
		return "fault"
	return "hard rock" if layer < 4 else "soft rock"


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
		return excavation_status(w, id)
	var depth := floors.size() + 1
	var rock := rock_at(w, entrance.cell, depth)
	if rock == "fault":
		return "A fault crosses this shaft at the next floor. Use another bunker site."
	if not _has_power(w, fid):
		return "Restore surface power before excavating."
	return w.can_afford(fid, excavation_cost(depth, rock))


static func excavation_cost(depth: int, rock: String) -> Dictionary:
	var hardness := 2 if rock == "hard rock" else 1
	return {"credits": 75 * depth * hardness, "ore": 20 * depth * hardness}


static func _has_power(w: SimWorld, fid: int) -> bool:
	var faction: Dictionary = w.factions[fid]
	return int(faction.power_prod) > 0 and int(faction.power_prod) >= int(faction.power_use)


static func excavation_status(w: SimWorld, id: int) -> String:
	var job: Dictionary = w.sys_state.get(JOBS, {}).get(id, {})
	if not _has_power(w, int(job.owner)):
		return "Excavation paused. Restore surface power."
	return "Excavation in progress (%ds remaining)." % ceili(_remaining_ticks(w, job) * SimWorld.DT)


static func _remaining_ticks(w: SimWorld, job: Dictionary) -> int:
	return int(job.get("remaining_ticks", maxi(1, int(job.get("ready_tick", w.tick)) - w.tick + 1)))


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	var id := int(cmd.building_id)
	var entrance: Dictionary = w.entities[id]
	var depth: int = entrance.understrike_floors.size() + 1
	var rock := rock_at(w, entrance.cell, depth)
	if not w.spend(int(cmd.issuer), excavation_cost(depth, rock), "understrike_excavation"):
		return
	if not w.sys_state.has(JOBS):
		w.sys_state[JOBS] = {}
	var jobs: Dictionary = w.sys_state[JOBS]
	jobs[id] = {
		"depth": depth,
		"owner": int(cmd.issuer),
		"rock": rock,
		"remaining_ticks": 60 * depth if rock == "hard rock" else 40 * depth,
	}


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
		var remaining := _remaining_ticks(w, job)
		job.remaining_ticks = remaining
		if not _has_power(w, int(job.owner)):
			continue
		job.remaining_ticks = remaining - 1
		if int(job.remaining_ticks) > 0:
			continue
		var floor := _new_floor(w, entrance, int(job.depth), String(job.get("rock", "soft rock")))
		entrance.understrike_floors.append(floor)
		jobs.erase(id)
		w.emit("UnderstrikeFloorExcavated", {"building_id": id, "floor_id": floor.id})
	if jobs.is_empty():
		w.sys_state.erase(JOBS)
