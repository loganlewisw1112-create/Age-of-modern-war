extends RefCounted
## Authoritative bunker topology and excavation. The entrance is a normal building.

const WalkIn13 = preload("res://sim/systems/walkin13.gd")
const ENTRANCE := "a_understrike_entrance"
const MAX_FLOORS := 15
const JOBS := "understrike11_excavations"
const OPERATIONS := "understrike11_operations"
const RAIDER_BLOCK := 8.0
const SECTORS := "understrike11_sectors"
const HATCH_TICKS := 23
const TRANSFER_TICKS := 23
const TRAVEL_TICKS := 48
const ROOM_BUILD_TICKS := 100
const INFANTRY_STAIR_TICKS := 16
const EXIT_CLEARING_TICKS := 12
const SECTOR_REPAIR_TICKS := 100
const ASSAULT_DIG_TICKS := 40
const BARRACKS_BERTHS := 8
const SERVICE_TEMPLATE := {"credits": 330, "ore": 65}
const CHOSEN_EXIT_RANGE := 14   # G12: how far from the entrance a Phantom-class borer may open its exit
const RESERVE_DELAY := 40   # G11.1: ticks a travelling cabin waits without power before its emergency reserve engages
const ROOMS := {
	"workshop": {"name": "Vehicle Workshop", "cost": {"credits": 180, "ore": 35}, "function": "Repairs parked vehicles"},
	"storage": {"name": "Storage", "cost": {"credits": 100, "ore": 15}, "function": "Salvages usable material from new excavation"},
	"security": {"name": "Security", "cost": {"credits": 130, "ore": 25}, "function": "Opens four infantry guard positions at the entrance"},
	"barracks": {"name": "Barracks", "cost": {"credits": 140, "ore": 20}, "function": "Trains and quarters rifle squads, breach teams, and officers"},
	"power": {"name": "Power", "cost": {"credits": 150, "ore": 30}, "function": "Keeps this bunker running during grid outages"},
	"air": {"name": "Air", "cost": {"credits": 100, "ore": 20}, "function": "Ventilation speeds excavation and room construction"},
}
const Movement = preload("res://sim/systems/movement.gd")
const Transport = preload("res://sim/systems/transport.gd")


static func open_first_floor(w: SimWorld, entrance: Dictionary) -> void:
	entrance.understrike_floors = [_new_floor(w, entrance, 1, "reinforced")]
	if not w.sys_state.has(SECTORS):
		w.sys_state[SECTORS] = {}
	w.sys_state[SECTORS][int(entrance.id)] = true
	if w.sys_state.has("network13"):
		SimWorld.Network13.register_bunker(w, entrance)   # G13: every Modern Human bunker gets a name and a record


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
	var held: String = SimWorld.Network13.Command13.held_error(w, entrance, cmd)   # G13 slice 4
	if held != "":
		return held
	if cmd.type == "understrike_emerge_vehicle":
		var floor := _floor(entrance, int(cmd.get("floor_id", -1)))
		if not floor.has("surface_exit") or not sector_operational(floor) or floor.has("raid"):
			return "This floor needs a secure surface exit."
		if w.tick < int(floor.get("exit_ready_at", 0)):
			return "Crews are still clearing the new surface exit."
		var vehicles := _return_load(floor, int(cmd.get("vehicle_id", -1)))
		if vehicles.is_empty():
			return "Park a vehicle on this floor first."
		if int(floor.get("exit_clearance", 1)) < 1:
			return "This exit is infantry-only. Use the lift instead."
		if vehicles.any(func(unit): return _exit_clearance_required(unit) > int(floor.get("exit_clearance", 1))):
			return "This vehicle needs an Atlas-width surface exit. Use the lift instead."
		if _infantry_exits(w, entrance, int(floor.id), "vehicle").size() < vehicles.size():
			return "Clear the surface exit before deploying vehicles."
		return ""
	if cmd.type == "understrike_bore_exit":
		var floor := _floor(entrance, int(cmd.get("floor_id", -1)))
		if floor.is_empty() or not sector_operational(floor) or floor.has("raid"):
			return "Select a secure excavated floor."
		if floor.has("surface_exit") or floor.has("boring"):
			return "This floor already has a breakthrough or a boring job."
		if not bunker_has_power(w, entrance):
			return "Restore bunker power."
		if SimWorld.Network13.BorerParts13.exit_error(floor, cmd) != "":
			return SimWorld.Network13.BorerParts13.exit_error(floor, cmd)   # G13 slice 4 DEF-05
		if cmd.has("vehicle_id") and _exit_borer(w, floor, int(cmd.vehicle_id)).is_empty():
			return "That borer cannot open a surface exit now."
		if cmd.has("cell"):
			var chosen := _chosen_site_error(w, entrance, floor, Vector2i(cmd.cell), int(cmd.get("vehicle_id", -1)))
			if chosen != "":
				return chosen
		elif _breakthrough_site(w, entrance) == Vector2i(-1, -1):
			return "No suitable explored ground for an exit."
		return w.can_afford(fid, {"credits": 300, "ore": 100})
	if cmd.type == "understrike_survey_sector":
		var floor := _floor(entrance, int(cmd.get("floor_id", -1)))
		if floor.is_empty():
			return "Select an excavated sector."
		if not bunker_has_power(w, entrance):
			return "Restore power to the sector sensors."
		var hostile := floor.has("raid") or floor.has("occupied_by")
		if not hostile:
			if int(floor.origin.y) != -floors.size() or floors.size() >= MAX_FLOORS:
				return "Select the deepest floor to survey the next stratum."
			if SimWorld.Network13.Maglev13.dig_error(entrance) != "":   # G13 slice 9
				return SimWorld.Network13.Maglev13.dig_error(entrance)
			if floor.has("next_stratum"):
				return "The next stratum has already been surveyed."
		elif int(floor.get("survey_until", 0)) > w.tick:
			return "A current contact report is available."
		return ""
	if cmd.type == "understrike_sector_defense":
		if _floor(entrance, int(cmd.get("floor_id", -1))).is_empty():
			return "Select an excavated floor."
		return ""
	if cmd.type == "understrike_secure_sector":
		var floor := _floor(entrance, int(cmd.get("floor_id", -1)))
		if floor.is_empty() or (not floor.has("raid") and not floor.has("occupied_by")):
			return "This sector is secure."
		if not bunked_infantry(entrance).any(func(unit): return infantry_floor(entrance, unit) == int(floor.id)):
			if not WalkIn13.squad(w, entrance, floor).is_empty():
				return ""   # end of G13: soldiers at the entrance go in
			var closed := WalkIn13.advice(w, entrance, floor)
			if closed == "":
				closed = SimWorld.UnderstrikeFloor11.nobody_comes(w, entrance, floor)   # G13 slice 6 (review F-2)
			return closed if closed != "" else "Station infantry on this floor first."
		if bool(floor.get("secure_order", false)):
			return "Infantry are already securing this sector."
		return ""
	if cmd.type == "understrike_move_infantry":
		var target := int(cmd.get("floor_id", -1))
		if _floor(entrance, target).is_empty():
			return "Select an excavated floor."
		if not bunked_infantry(entrance).any(func(unit): return infantry_floor(entrance, unit) != target):
			return "No infantry are stationed on another floor."
		if _squad_for_march(entrance, target).is_empty():
			var closed := SimWorld.UnderstrikeFloor11.nobody_comes(w, entrance, _floor(entrance, target))
			if closed != "":
				return closed   # G13 slice 6 (review F-2)
			if floors.any(func(level): return level.has("blockage")):
				return "The main stairs have collapsed. Reopen them, or order the squad from the floor map."
			return "Secure the intervening floors before moving the reserve."
		return ""
	if cmd.type == "understrike_deploy_infantry":
		if infantry_on_floor(entrance, int(cmd.get("floor_id", -1))).is_empty():
			return "No infantry are stationed on this floor."
		var floor := _floor(entrance, int(cmd.get("floor_id", -1)))
		if not _has_usable_alternate(floor) and not _stairs_to_entrance_open(entrance, floor) and not SimWorld.Network13.Command13.shaft(entrance, floor):
			return "Secure the occupied stairwell before deploying infantry."
		if _has_usable_alternate(floor) and w.tick < int(floor.get("exit_ready_at", 0)):
			return "Crews are still clearing the new surface exit."
		if _infantry_exits(w, entrance, int(cmd.get("floor_id", -1))).is_empty():
			return "Clear the entrance before deploying infantry."
		return ""
	if cmd.type == "understrike_assign_guards":
		if not room_online(entrance, "security"):
			return "Build a Security module first."
		var free := SimWorld.Garrison.free_slots(w, entrance)
		if free <= 0:
			return "All %s guard positions are staffed." % ("eight" if SimWorld.Garrison.cap_of(entrance) > 4 else "four")
		if _available_reserve_guards(entrance).is_empty() and _nearby_guards(w, entrance).is_empty():
			return "Move idle infantry near the entrance or clear the stairs to the reserve."
		return ""
	if cmd.type == "understrike_toggle_utility" and cmd.has("work_id"):   # G13 B-356: a clinic wing
		return SimWorld.Life13.wing_switch_error(w, fid, entrance, cmd)
	if cmd.type == "understrike_toggle_utility":
		var room: Dictionary = _floor(entrance, int(cmd.get("floor_id", -1))).get("room", {})
		var civil: bool = SimWorld.Life13.C3.FLOORS.has(room.get("type", ""))   # G13 civil13: a civil floor switches too
		if (room.get("type") not in ["storage", "power", "air"] and not (civil and SimWorld.Life13.may_build(w, fid))) \
				or int(room.get("remaining_ticks", 1)) > 0:
			return "Select a completed utility module."
		return ""
	if cmd.type == "understrike_service_template":
		if available_module_floors(entrance).size() < 2:
			return "Excavate two unfitted floors for the workshop and backup power."
		return w.can_afford(fid, SERVICE_TEMPLATE)
	if cmd.type == "understrike_build_room":
		var room := String(cmd.get("room", ""))
		var floor := _floor(entrance, int(cmd.get("floor_id", -1)))
		if SimWorld.Life13.C3.FLOORS.has(room):   # G13 civil13: a whole civil floor
			return SimWorld.Life13.build_error(w, fid, entrance, floor, room)
		if floor.is_empty() or not ROOMS.has(room):
			return "Select an excavated floor and a room."
		if not sector_operational(floor):
			return "Secure this sector and let crews restore it before fitting a module."
		if floor.has("room"):
			return "This floor already has a room."
		if room == "barracks" and floors.any(func(level): return level.get("room", {}).get("type") == "barracks"):
			return "This bunker already has a Barracks."
		return w.can_afford(fid, ROOMS[room].cost)
	if cmd.type == "understrike_lift":
		return _lift_error(w, entrance, cmd)
	if cmd.type == "understrike_service":
		var floor := _floor(entrance, int(cmd.get("floor_id", -1)))
		var room: Dictionary = floor.get("room", {})
		if room.get("type") != "workshop" or int(room.get("remaining_ticks", 0)) > 0:
			return "Build a Vehicle Workshop on this floor first."
		if not sector_operational(floor):
			return "Secure this sector and let crews restore it before servicing vehicles."
		if not bunker_has_power(w, entrance):
			return "Restore surface power to service vehicles."
		var units := _return_load(floor, int(cmd.get("vehicle_id", -1)))
		if units.size() != 1 or int(cmd.get("vehicle_id", -1)) < 0:
			return "Choose a parked vehicle."
		if float(units[0].hp) >= float(units[0].max_hp):
			return "This vehicle is already fully repaired."
		if int(room.get("priority_vehicle", -1)) == int(units[0].id):
			return "This vehicle is already receiving priority repairs."
		return ""
	if floors.size() >= MAX_FLOORS:
		return "This bunker has reached its floor limit."
	if SimWorld.Network13.Maglev13.dig_error(entrance) != "":   # G13 slice 9
		return SimWorld.Network13.Maglev13.dig_error(entrance)
	if w.sys_state.get(JOBS, {}).has(id):
		return excavation_status(w, id)
	var depth := floors.size() + 1
	var rock := rock_at(w, entrance.cell, depth)
	if rock == "fault" and floors.back().get("next_stratum") != "fault":
		return "Survey the deepest floor to plan fault stabilization."
	if not _shaft_operational(entrance):
		return "Restore the damaged shaft before excavating."
	if not bunker_has_power(w, entrance):
		return "Restore surface power before excavating."
	return w.can_afford(fid, excavation_cost(depth, rock))


static func excavation_cost(depth: int, rock: String) -> Dictionary:
	var hardness := 1
	match rock:
		"hard rock": hardness = 2
		"fault": hardness = 3
	return {"credits": 75 * depth * hardness, "ore": 20 * depth * hardness}


static func _has_power(w: SimWorld, fid: int) -> bool:
	var faction: Dictionary = w.factions[fid]
	return int(faction.power_prod) > 0 and int(faction.power_prod) >= int(faction.power_use)


## G13 (B-132, A54): a switched-off room or a floor in fit-out repairs nothing, counts no build time and is not the borer's workshop.
## Both keys exist only when G13 is on, so G13 off is unchanged.
const REPAIR_NO_WORKSHOP := "Damaged: park it on a Workshop floor for repairs"
const REPAIR_NOT_IN_BAY := "Repairs start once it parks in a repair bay"
const REPAIR_REFIT := "No repairs: this vehicle is being refitted"


## B-305 (orch round22): why the sim gives `unit` on `floor` no repair this tick, "" when it does: the one gate of the repair loop
## (_tick_operations) and of the unit card (bunker_hud), one short line. Read-only. `powered`: the bunker's power when the caller has it.
## `building`: the repair loop's flag, read before this tick's build countdown drops (B-308); the card leaves it out and reads the room.
static func repair_why(w: SimWorld, entrance: Dictionary, floor: Dictionary, unit: Dictionary, powered: Variant = null, building: Variant = null) -> String:
	return REPAIR_REFIT if unit.has("refit13") else shop_why(w, entrance, floor, unit, powered, building)   # G13 slice 7: never repaired and refitted at once


## The part of repair_why that a refit (Retrofit13) asks too.
static func shop_why(w: SimWorld, entrance: Dictionary, floor: Dictionary, unit: Dictionary, powered: Variant = null, building: Variant = null) -> String:
	var room: Dictionary = floor.get("room", {})
	if room.get("type") != "workshop":
		return REPAIR_NO_WORKSHOP
	if (bool(building) if building != null else int(room.get("remaining_ticks", 0)) > 0):   # B-308 (orch round23): the loop passes the flag it read before this tick's countdown (G12 timing)
		return "No repairs: the Workshop is being built"
	if not (bool(powered) if powered != null else bunker_has_power(w, entrance)):
		return "No repairs: the bunker has no power"
	if String(room.get("up13", {}).get("phase", "")) == "fit":
		return "No repairs: the Workshop is being fitted out"
	if room.has("cut13"):   # G13 civil13: the bunker grid cut it
		return "No repairs: power is cut to the Workshop"
	if _shut13(room):
		return "No repairs: the Workshop is switched off"
	if not sector_operational(floor):
		return "No repairs: this floor is not secure"
	if w.sys_state.has("network13") and not SimWorld.FullFloor13.in_repair_bay(floor, unit):
		return REPAIR_NOT_IN_BAY
	return SimWorld.Network13.Signature13.repair_hold(w, unit)   # G13 slice 4: not while it bores


static func _shut13(room: Dictionary) -> bool:
	return room.has("cut13") or bool(room.get("off13", false)) or SimWorld.Stock13.floor_off(room) or String(room.get("up13", {}).get("phase", "")) == "fit"   # B-232: enabled=false is off on a full floor


## A room type's name, cost and function: G12's rooms, then slice 3's civil floors, then slice 4's hub.
static func room_def(type: String) -> Dictionary:
	return ROOMS.get(type, SimWorld.Life13.C3.FLOORS.get(type, SimWorld.Network13.Rail13.C4.FLOORS.get(type, SimWorld.Network13.AirTube13.C5.FLOORS.get(type, SimWorld.Lab13.C6.FLOORS.get(type, SimWorld.Network13.Maglev13.C9.FLOORS.get(type, {}))))))


static func room_online(entrance: Dictionary, type: String) -> bool:
	for floor in entrance.get("understrike_floors", []):
		var room: Dictionary = floor.get("room", {})
		if sector_operational(floor) and room.get("type") == type and int(room.get("remaining_ticks", 0)) == 0 and bool(room.get("enabled", true)) \
				and not bool(room.get("off13", false)) and not room.has("cut13") and String(room.get("up13", {}).get("phase", "")) != "fit":   # G13 full floors (D3), civil13 cut
			return true
	return false


static func sector_operational(floor: Dictionary) -> bool:
	return not floor.has("occupied_by") and int(floor.get("repair_ticks", 0)) == 0


## G11.1: a finished wing of this type on this floor (understrike_works11.gd), with the sector in working order.
static func wing_online(floor: Dictionary, template: String) -> bool:
	if not sector_operational(floor):
		return false
	for work in floor.get("works", []):
		if String(work.kind) == "wing" and String(work.template) == template and String(work.state) == "done" and not work.has("cut13"):
			return true
	return false


## G11.1: infantry can walk between floor `index` and the one below it: the main flight has not collapsed, or a
## rear or dug stairway links the two floors.
static func flight_passable(entrance: Dictionary, index: int) -> bool:
	var floors: Array = entrance.get("understrike_floors", [])
	if index < 0 or index >= floors.size():
		return false
	var top: Dictionary = floors[index]
	if not top.has("blockage"):
		return true
	if top.has("rear_stair") and int(top.rear_stair.get("remaining_ticks", 1)) == 0:
		return true
	return (top.get("works", []) as Array).any(func(work): return bool(work.get("linked", false)))


## G11.1: raiders who take a sector blow the main stair flight below it. One collapse per bunker at a time; the
## player reopens it or digs a bypass (understrike_works11.gd).
static func _collapse_stairs(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> void:
	var floors: Array = entrance.understrike_floors
	if floor == floors.back() or floors.any(func(level): return level.has("blockage")):
		return
	floor.blockage = {"since": w.tick}
	w.emit("UnderstrikeStairsCollapsed", {"building_id": entrance.id, "floor_id": floor.id})


static func borer_workshop(entrance: Dictionary, bays: int = 1) -> Dictionary:
	var lift: Dictionary = entrance.get("understrike_lift", {})
	for floor in entrance.understrike_floors:
		var room: Dictionary = floor.get("room", {})
		if not bool(lift.get("up", true)) and int(lift.floor_id) == int(floor.id):
			continue
		if room.get("type") == "workshop" and int(room.get("remaining_ticks", 1)) == 0 and not _shut13(room) \
				and sector_operational(floor) and SimWorld.FullFloor13.fits(floor, bays):   # G13: a full floor's adjacent bays (G12 count otherwise)
			return floor
	return {}


## G12: vehicle bays the parked vehicles of a floor take up (a definition's understrike_bays, default 1).
static func bays_used(floor: Dictionary) -> int:
	var used := 0
	for unit in floor.get("vehicles", []):
		used += int(Content.unit(String(unit.def)).get("understrike_bays", 1))
	return used


## G12: borers are known by their definition, never by name.
static func is_borer(def_id: String) -> bool:
	return bool(Content.unit(def_id).get("understrike_borer", false))


## G12: a production item that builds a borer (it is assembled in a workshop bay instead of the barracks).
static func is_borer_recipe(item: String) -> bool:
	for def_id in Content.production(item).get("spawns", []):
		if is_borer(String(def_id)):
			return true
	return false


## G12: bays the borer of a production item needs.
static func recipe_bays(item: String) -> int:
	var bays := 1
	for def_id in Content.production(item).get("spawns", []):
		bays = maxi(bays, int(Content.unit(String(def_id)).get("understrike_bays", 1)))
	return bays


## G12: the parked borer that would cut this floor's surface exit: the one asked for, else the fastest that can bore
## now (definition field understrike_bore_ticks; a borer still cooling after its last bore is passed over).
static func _exit_borer(w: SimWorld, floor: Dictionary, vehicle_id: int = -1) -> Dictionary:
	var best := {}
	var best_ticks := 1 << 30
	for unit in floor.get("vehicles", []):
		var def := Content.unit(String(unit.def))
		if unit.has("refit13"):   # G13 slice 7
			continue
		if not def.has("understrike_bore_ticks") or w.tick < int(unit.get("bore_ready_at", 0)) or SimWorld.Network13.BorerParts13.bore_error(unit) != "":
			continue
		if vehicle_id >= 0 and int(unit.id) != vehicle_id:
			continue
		var ticks: int = SimWorld.Design13.value(unit, "bore_ticks", int(def.understrike_bore_ticks))   # G13 slice 7: Quick Fang
		if ticks < best_ticks:
			best = unit
			best_ticks = ticks
	return best


## G12: the parked borer that may open an exit at a spot the player picks (understrike_bore_site), or {}. G13 slice 7: the first that reaches `far` tiles,
## else the one that reaches farthest.
static func _site_borer(w: SimWorld, floor: Dictionary, vehicle_id: int = -1, far := 0.0) -> Dictionary:
	var best := {}
	for unit in floor.get("vehicles", []):
		var def := Content.unit(String(unit.def))
		if vehicle_id >= 0 and int(unit.id) != vehicle_id:
			continue
		if not unit.has("refit13") and bool(def.get("understrike_bore_site", false)) and def.has("understrike_bore_ticks") and w.tick >= int(unit.get("bore_ready_at", 0)) \
				and SimWorld.Network13.BorerParts13.bore_error(unit, true) == "":
			if far <= exit_range(unit):
				return unit
			if best.is_empty() or exit_range(unit) > exit_range(best):
				best = unit
	return best


## How many tiles from the bunker this borer may open an exit at a chosen spot (G13 slice 7: Far Reach).
static func exit_range(unit: Dictionary) -> int:
	return SimWorld.Design13.value(unit, "exit_range", CHOSEN_EXIT_RANGE)


## G12: "" when `cell` is a legal exit site picked by the player.
static func _chosen_site_error(w: SimWorld, entrance: Dictionary, floor: Dictionary, cell: Vector2i, vehicle_id: int) -> String:
	var far := Vector2(cell).distance_to(Vector2(entrance.cell))
	var borer := _site_borer(w, floor, vehicle_id, far)
	if borer.is_empty():
		return "Only a Phantom-class borer parked on this floor can open an exit at a chosen spot."
	if not w.in_bounds(cell) or not Terrain.buildable(w.terrain_at(cell)) or SimWorld.Construction.building_at_cell(w, cell):
		return "The exit needs clear, buildable ground."
	if not w.is_visible(int(entrance.owner), Vector2(cell) + Vector2(0.5, 0.5)):
		return "The exit site must be in view."
	if far > exit_range(borer):
		return "That is too far from the bunker (%d tiles at most)." % exit_range(borer)
	for id in w.sys_state.get(SECTORS, {}):
		for level in w.entities.get(id, {}).get("understrike_floors", []):
			if level.get("surface_exit", Vector2i(-9, -9)) == cell or level.get("boring", {}).get("cell", Vector2i(-9, -9)) == cell:
				return "Another exit already opens there."
	return ""


static func park_borer(w: SimWorld, entrance: Dictionary, id: int) -> void:
	var floor := borer_workshop(entrance, int(Content.unit(String(w.entities[id].def)).get("understrike_bays", 1)))
	if not floor.has("vehicles"):
		floor.vehicles = []
	floor.vehicles.append(w.entities[id])
	w.entities.erase(id)
	Transport._invalidate(w)
	_track(w, entrance)


static func bunker_has_power(w: SimWorld, entrance: Dictionary) -> bool:
	if w.sys_state.has("power13") and w.sys_state.power13.has(int(entrance.id)):
		return bool(w.sys_state.power13[int(entrance.id)].on)   # G13 civil13: this bunker's own grid (power13.gd)
	return _has_power(w, int(entrance.owner)) or room_online(entrance, "power")


static func available_module_floors(entrance: Dictionary) -> Array:
	return entrance.understrike_floors.filter(func(floor): return not floor.has("room") and sector_operational(floor))


static func _install_room(w: SimWorld, floor: Dictionary, type: String) -> void:
	var ticks := 0 if SimWorld.Construction.instant(w) else ROOM_BUILD_TICKS   # G12 editor "Instant build": the room is ready at once
	floor.room = {"id": w._new_id(), "type": type, "remaining_ticks": ticks}


static func excavation_status(w: SimWorld, id: int) -> String:
	var job: Dictionary = w.sys_state.get(JOBS, {}).get(id, {})
	if not _shaft_operational(w.entities[id]):
		return "Excavation paused. Restore the damaged shaft."
	if not bunker_has_power(w, w.entities[id]):
		return "Excavation paused. Restore surface power."
	return "Excavation in progress (%ds remaining)." % ceili(_remaining_ticks(w, job) * SimWorld.DT)


static func _remaining_ticks(w: SimWorld, job: Dictionary) -> int:
	return int(job.get("remaining_ticks", maxi(1, int(job.get("ready_tick", w.tick)) - w.tick + 1)))


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	var id := int(cmd.building_id)
	var entrance: Dictionary = w.entities[id]
	SimWorld.Network13.Trips13.player_command(w, cmd)   # B-303 (orch round22): first, for every bunker command (G13 only)
	if cmd.type == "understrike_emerge_vehicle":
		var floor := _floor(entrance, int(cmd.floor_id))
		var vehicles := _return_load(floor, int(cmd.get("vehicle_id", -1)))
		_return_vehicles(w, vehicles, _infantry_exits(w, entrance, int(floor.id), "vehicle"))
		var room: Dictionary = floor.get("room", {})
		for unit in vehicles:
			floor.vehicles.erase(unit)
			if int(room.get("priority_vehicle", -1)) == int(unit.id):
				room.erase("priority_vehicle")
		for unit in vehicles:
			_board_carrier(w, entrance, floor, unit)
		w.emit("UnderstrikeVehiclesEmerged", {"building_id": id, "floor_id": floor.id, "count": vehicles.size()})
		return
	if cmd.type == "understrike_bore_exit":
		var floor := _floor(entrance, int(cmd.floor_id))
		if w.spend(int(cmd.issuer), {"credits": 300, "ore": 100}, "understrike_bore_exit"):
			var duration := 200
			var site := Vector2i(cmd.cell) if cmd.has("cell") else _breakthrough_site(w, entrance)
			var borer := _exit_borer(w, floor, int(cmd.get("vehicle_id", -1)))
			if cmd.has("cell"):
				borer = _site_borer(w, floor, int(cmd.get("vehicle_id", -1)), Vector2(site).distance_to(Vector2(entrance.cell)))
			floor.boring = {"cell": site, "ticks": duration}
			if not borer.is_empty():
				var bdef := Content.unit(String(borer.def))
				duration = SimWorld.Design13.value(borer, "bore_ticks", int(bdef.understrike_bore_ticks))
				floor.boring = {"cell": site, "ticks": duration, "total": duration, "borer": int(borer.id)}
				if bdef.has("understrike_bore_cooldown"):
					borer.bore_ready_at = w.tick + duration + SimWorld.Design13.value(borer, "cooldown", int(bdef.understrike_bore_cooldown))   # G13 slice 7: Hot Swap
			if SimWorld.Construction.instant(w):   # G12 editor "Instant build": the exit opens on the next pass
				floor.boring.ticks = 1
				if not borer.is_empty() and Content.unit(String(borer.def)).has("understrike_bore_cooldown"):
					borer.bore_ready_at = w.tick + 1 + SimWorld.Design13.value(borer, "cooldown", int(Content.unit(String(borer.def)).understrike_bore_cooldown))   # only its cooldown
			_track(w, entrance)
			w.emit("UnderstrikeBreakthroughStarted", {"building_id": id, "floor_id": floor.id,
				"cell": floor.boring.cell})
		return
	if cmd.type == "understrike_survey_sector":
		var floor := _floor(entrance, int(cmd.floor_id))
		if floor.has("raid") or floor.has("occupied_by"):
			floor.survey_until = w.tick + 200 + _borer_support(floor, "survey_ticks")
			floor.survey_strength = int(floor.get("raid", {}).get("strength", floor.get("occupation_strength", 2)))
		else:
			floor.next_stratum = rock_at(w, entrance.cell, 1 - int(floor.origin.y))
			w.emit("UnderstrikeStratumSurveyed", {"building_id": id, "floor_id": floor.id,
				"rock": floor.next_stratum})
		return
	if cmd.type == "understrike_sector_defense":
		var floor := _floor(entrance, int(cmd.floor_id))
		if bool(floor.get("auto_defense", false)):
			floor.erase("auto_defense")
		else:
			floor.auto_defense = true
		return
	if cmd.type == "understrike_secure_sector":
		var floor := _floor(entrance, int(cmd.floor_id))
		WalkIn13.enter(w, entrance, floor)   # end of G13
		floor.secure_order = true
		return
	if cmd.type == "understrike_move_infantry":
		var target := int(cmd.floor_id)
		for unit in _squad_for_march(entrance, target):
			unit.understrike_march = {"floor_id": target, "step_at": w.tick + INFANTRY_STAIR_TICKS}
		_track(w, entrance)
		return
	if cmd.type == "understrike_deploy_infantry":
		var reserve := bunked_infantry(entrance)
		var selected := infantry_on_floor(entrance, int(cmd.get("floor_id", -1))).filter(func(u): return not u.has("force13"))
		var exits := _infantry_exits(w, entrance, int(cmd.get("floor_id", -1)))
		var deploying := selected.slice(0, exits.size())
		for unit in deploying:
			reserve.erase(unit)
		_return_vehicles(w, deploying, exits)
		return
	if cmd.type == "understrike_assign_guards":
		var reserve := bunked_infantry(entrance)
		var free := SimWorld.Garrison.free_slots(w, entrance)
		var available := _available_reserve_guards(entrance).slice(0, free)
		for unit in available:
			reserve.erase(unit)
			_return_vehicles(w, [unit], [entrance.pos])
			SimWorld.Garrison.place_inside(w, id, int(unit.id))
		var nearby := _nearby_guards(w, entrance).slice(0, free - available.size())
		if not nearby.is_empty():
			SimWorld.Garrison.apply_command(w, {"type": "garrison", "issuer": cmd.issuer,
				"building_id": id, "unit_ids": nearby})
		return
	if cmd.type == "understrike_toggle_utility" and cmd.has("work_id"):   # G13 B-356
		SimWorld.Life13.wing_switch(w, entrance, cmd)
		return
	if cmd.type == "understrike_toggle_utility":
		var room: Dictionary = _floor(entrance, int(cmd.floor_id)).room
		room.enabled = not bool(room.get("enabled", true))
		SimWorld.Life13.switched(w, entrance, room)
		w.emit("UnderstrikeUtilityChanged", {"building_id": id, "floor_id": int(cmd.floor_id),
			"module": room.type, "enabled": room.enabled})
		return
	if cmd.type == "understrike_service_template":
		if w.spend(int(cmd.issuer), SERVICE_TEMPLATE, "understrike_service_template"):
			var vacant := available_module_floors(entrance)
			_install_room(w, vacant[0], "power")
			_install_room(w, vacant[1], "workshop")
			_track(w, entrance)
		return
	if cmd.type == "understrike_service":
		var room: Dictionary = _floor(entrance, int(cmd.floor_id)).room
		room.priority_vehicle = int(cmd.vehicle_id)
		_track(w, entrance)
		return
	if cmd.type == "understrike_build_room":
		var room := String(cmd.room)
		if SimWorld.Life13.C3.FLOORS.has(room):   # G13 civil13
			SimWorld.Life13.apply_build(w, entrance, _floor(entrance, int(cmd.floor_id)), room)
			return
		if w.spend(int(cmd.issuer), ROOMS[room].cost, "understrike_room"):
			var floor := _floor(entrance, int(cmd.floor_id))
			_install_room(w, floor, room)
			_track(w, entrance)
		return
	if cmd.type == "understrike_lift":
		_start_lift(w, entrance, cmd)
		return
	var depth: int = entrance.understrike_floors.size() + 1
	var rock := rock_at(w, entrance.cell, depth)
	if not w.spend(int(cmd.issuer), excavation_cost(depth, rock), "understrike_excavation"):
		return
	if not w.sys_state.has(JOBS):
		w.sys_state[JOBS] = {}
	var jobs: Dictionary = w.sys_state[JOBS]
	var ticks_per_level := 40
	match rock:
		"hard rock": ticks_per_level = 60
		"fault": ticks_per_level = 90
	jobs[id] = {
		"depth": depth,
		"owner": int(cmd.issuer),
		"rock": rock,
		"remaining_ticks": 0 if SimWorld.Construction.instant(w) else ticks_per_level * depth,   # G12 editor "Instant build": dug on the next pass
		"total_ticks": ticks_per_level * depth,   # G12: so the floor map can show how far the new floor is dug
	}


static func tick(w: SimWorld) -> void:
	if w.tick % 20 == 0 and w.sys_state.has(SECTORS):
		_tick_sectors(w)
	_tick_operations(w)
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
		if not bunker_has_power(w, entrance) or not _shaft_operational(entrance):
			continue
		var deepest: Dictionary = entrance.understrike_floors.back()
		var rate := _work_rate(w, entrance)
		if job.get("rock") in ["hard rock", "fault"] and not deepest.has("raid"):
			rate += _borer_support(deepest, "hard_rock_work") + _borer_support(deepest, "deep_rock_work")
		if not deepest.has("raid"):
			rate += _borer_support(deepest, "excavation_work")   # G12: a Titan-class borer deepens in any rock
		job.remaining_ticks = maxi(0, remaining - rate)
		if int(job.remaining_ticks) > 0:
			continue
		var floor := _new_floor(w, entrance, int(job.depth), String(job.get("rock", "soft rock")))
		entrance.understrike_floors.append(floor)
		if w.sys_state.has("network13"):
			SimWorld.FullFloor13.on_floor_dug(w, entrance, int(job.depth))   # G13: the recovery goes into this bunker's Storage
		elif room_online(entrance, "storage"):
			w.credit(int(entrance.owner), {"salvage": 12 * int(job.depth)}, "understrike_excavation_recovery")
		if w.sys_state.has("spoil13"):
			SimWorld.Network13.Spoil13.made(w, entrance, int(floor.id), SimWorld.Network13.Spoil13.C6.SPOIL_FLOOR)   # G13 slice 6
		jobs.erase(id)
		w.emit("UnderstrikeFloorExcavated", {"building_id": id, "floor_id": floor.id})
	if jobs.is_empty():
		w.sys_state.erase(JOBS)


## G12: the bunker's deepening job as the floor map needs it, or {}: {depth, done (0..1), borer (id of the parked
## machine with excavation_work on the deepest floor that is speeding it up, or -1)}.
static func deepening(w: SimWorld, entrance: Dictionary) -> Dictionary:
	var job: Dictionary = w.sys_state.get(JOBS, {}).get(int(entrance.id), {})
	if job.is_empty() or entrance.get("understrike_floors", []).is_empty():
		return {}
	var total := float(job.get("total_ticks", maxi(int(job.remaining_ticks), 40 * int(job.depth))))
	var deepest: Dictionary = entrance.understrike_floors.back()
	var borer := -1
	var best := 0
	if not deepest.has("raid") and not deepest.has("occupied_by"):
		for unit in deepest.get("vehicles", []):
			var work := int(Content.unit(String(unit.def)).get("understrike_support", {}).get("excavation_work", 0))
			if work > best:
				best = work
				borer = int(unit.id)
	return {"depth": int(job.depth), "done": clampf(1.0 - float(job.remaining_ticks) / maxf(1.0, total), 0.0, 1.0),
		"borer": borer, "floor_id": int(deepest.id)}


static func _work_rate(w: SimWorld, entrance: Dictionary) -> int:
	return 2 if w.tick % 2 == 0 and room_online(entrance, "air") else 1


## G13 slice 7: `plain`: the bunker's side is not Modern Human (plain_side), its borers' branches do not count.
static func _borer_support(floor: Dictionary, benefit: String, plain := false) -> int:
	if floor.has("occupied_by"):
		return 0
	var best := 0
	for unit in floor.get("vehicles", []):
		if unit.has("parts13") and SimWorld.Network13.BorerParts13.lost(unit, benefit):
			continue
		var base := int(Content.unit(unit.def).get("understrike_support", {}).get(benefit, 0))
		best = maxi(best, base if plain or not unit.has("design13") else SimWorld.Design13.support(unit, benefit, base))
	return best


## A captured bunker: the parked borers serve their new side, their branches do not.
static func plain_side(w: SimWorld, entrance: Dictionary) -> bool:
	return not SimWorld.Design13.plays(w, int(entrance.get("owner", -1)))


## G12: like _borer_support, but for a floor under raid: the machine is still there and still working.
static func _parked_support(floor: Dictionary, benefit: String, plain := false) -> int:
	if floor.has("occupied_by"):
		return 0
	var best := 0
	for unit in floor.get("vehicles", []):
		if unit.has("parts13") and SimWorld.Network13.BorerParts13.lost(unit, benefit):
			continue
		var base := int(Content.unit(unit.def).get("understrike_support", {}).get(benefit, 0))
		best = maxi(best, base if plain or not unit.has("design13") else SimWorld.Design13.support(unit, benefit, base))
	return best


## G12: extra ticks before a raid on this floor opens, from an early-warning borer parked here or on the floor above.
static func _raid_warning(entrance: Dictionary, floor: Dictionary, plain := false) -> int:
	var floors: Array = entrance.understrike_floors
	var index := floors.find(floor)
	var best := _borer_support(floor, "raid_warning", plain)
	if index > 0:
		best = maxi(best, _borer_support(floors[index - 1], "raid_warning", plain))
	return best


## G12: how wide the exit a finished bore leaves is. 0 = infantry only, 1 = vehicles, 2 = wide (Atlas-width).
## A job cut by a named borer takes that machine's width; an older job takes the floor's best support, as in G11.1.
static func _bored_clearance(floor: Dictionary, job: Dictionary) -> int:
	if not job.has("borer"):
		return 1 + _borer_support(floor, "exit_clearance")
	for unit in floor.get("vehicles", []):
		if int(unit.id) == int(job.borer):
			var def := Content.unit(String(unit.def))
			if bool(def.get("understrike_bore_infantry_only", false)):
				return 0
			if bool(def.get("understrike_bore_wide", false)) or int(def.get("understrike_support", {}).get("exit_clearance", 0)) > 0:
				return 2
	return 1


## G12: a carrier borer (understrike_carry) leaving by an exit takes the floor's infantry, and for a vehicle carrier
## one other parked vehicle, aboard as ordinary transport cargo, as far as its hold allows.
static func _board_carrier(w: SimWorld, entrance: Dictionary, floor: Dictionary, carrier: Dictionary) -> void:
	if not bool(Content.unit(String(carrier.def)).get("understrike_carry", false)) or not w.entities.has(int(carrier.id)):
		return
	var reserve := bunked_infantry(entrance)
	var riders: Array = infantry_on_floor(entrance, int(floor.id))
	riders.append_array((floor.get("vehicles", []) as Array).duplicate())
	for unit in riders:
		if unit.has("refit13") or Transport.can_carry(carrier, unit) != "" or not Transport.fits(carrier, unit, w):   # G13 slice 7: nor one that is being refitted
			continue
		reserve.erase(unit)
		(floor.get("vehicles", []) as Array).erase(unit)
		_return_vehicles(w, [unit], [carrier.pos])
		Transport.load_now(w, carrier, unit)
	if not (carrier.get("cargo", []) as Array).is_empty():
		w.emit("UnderstrikeCarrierLoaded", {"building_id": entrance.id, "floor_id": floor.id, "unit_id": carrier.id,
			"count": (carrier.cargo as Array).size()})


static func _shaft_operational(entrance: Dictionary) -> bool:
	return entrance.understrike_floors.all(sector_operational)


static func _floor(entrance: Dictionary, floor_id: int) -> Dictionary:
	for floor in entrance.get("understrike_floors", []):
		if int(floor.id) == floor_id:
			return floor
	return {}


static func _tick_sectors(w: SimWorld) -> void:
	var ids: Array = w.sys_state[SECTORS].keys()
	ids.sort()
	for id in ids:
		var entrance: Dictionary = w.entities.get(id, {})
		if entrance.is_empty():
			continue
		var floors: Array = entrance.understrike_floors
		if floors.is_empty():
			continue
		for floor in floors:
			_resolve_sector(w, entrance, floor)
		var approaches := []
		for floor in floors:
			var route := Vector2(entrance.pos)
			if floor != floors[0]:
				if not floor.has("surface_exit") or w.tick < int(floor.get("exit_ready_at", 0)):
					continue
				var cell: Vector2i = floor.surface_exit
				if not Movement.is_passable(w, cell, "foot") or SimWorld.Construction.building_at_cell(w, cell):
					continue
				route = Vector2(cell) + Vector2(0.5, 0.5)
			approaches.append({"floor": floor, "pos": route, "attackers": {}})
		_detect_raids(w, entrance, approaches)


static func _detect_raids(w: SimWorld, entrance: Dictionary, approaches: Array) -> void:
	# Encounter pacing uses the existing surface visibility rules and faction AI.
	if not approaches.any(func(site): return _raid_can_start(w, site.floor)):
		return
	var sides := _raiders(w)
	for fid in sides:
		if w.is_ally(fid, int(entrance.owner)):
			continue
		var blocks := {}   # those of RAIDER_BLOCK tiles that lie within 6 tiles of an approach this side sees
		var seen: Array = approaches.filter(func(site): return w.is_visible(fid, site.pos))
		for site in seen:
			for y in range(floori((site.pos.y - 6.0) / RAIDER_BLOCK), floori((site.pos.y + 6.0) / RAIDER_BLOCK) + 1):
				for x in range(floori((site.pos.x - 6.0) / RAIDER_BLOCK), floori((site.pos.x + 6.0) / RAIDER_BLOCK) + 1):
					blocks[Vector2i(x, y)] = true
		for block in blocks:
			for at in sides[fid].get(block, []):
				var closest: Dictionary = {}
				var distance := 36.0
				for site in seen:
					var range_squared := Vector2(at).distance_squared_to(site.pos)
					if range_squared <= distance:
						closest = site
						distance = range_squared
				if not closest.is_empty():
					var attackers: Dictionary = closest.attackers
					attackers[fid] = int(attackers.get(fid, 0)) + 1
	for site in approaches:
		var floor: Dictionary = site.floor
		if not _raid_can_start(w, floor):
			continue
		var attackers: Dictionary = site.attackers
		var factions := attackers.keys()
		factions.sort()
		for fid in factions:
			if int(attackers[fid]) < 3:
				continue
			floor.raid = {"owner": fid, "strength": mini(8, int(attackers[fid])), "pressure": 0,
				"approach": w.cell_of(site.pos), "opens_at": w.tick + ASSAULT_DIG_TICKS + _raid_warning(entrance, floor, plain_side(w, entrance))
				- SimWorld.Network13.Signature13.alerted(w, fid, entrance, floor)}
			w.emit("UnderstrikeRaidDetected", {"building_id": entrance.id, "floor_id": floor.id,
				"attacker": fid, "approach": floor.raid.approach})
			break


## Where the units that may raid stand: {side: {block of RAIDER_BLOCK tiles: [positions]}}, sides that no human leads, of Human B or the Machine, on the ground and in no building.
## One list for every bunker of this tick (G13 slice 9 NET-06: each used to go through all units of the match).
static func _raiders(w: SimWorld) -> Dictionary:
	var key := [w.tick, int(w.next_id), w.entities.size()]
	var known: Dictionary = w.cache.get("u11_raiders", {})
	if known.get("key", []) == key:
		return known.sides
	var sides := {}
	var by_owner: Dictionary = SimWorld.SimIndex.units_by_owner(w)
	for fid in by_owner:
		if not w.ai_state.has(fid) or w.factions[fid].faction_def not in ["human_b", "machine"]:
			continue
		var blocks := {}
		for unit in by_owner[fid]:
			if Content.unit(unit.def).get("move_class") == "air" or unit.has("garrisoned_in"):
				continue
			var at := Vector2(unit.pos)
			var block := Vector2i(floori(at.x / RAIDER_BLOCK), floori(at.y / RAIDER_BLOCK))
			if not blocks.has(block):
				blocks[block] = PackedVector2Array()
			blocks[block].append(at)
		sides[int(fid)] = blocks
	w.cache["u11_raiders"] = {"key": key, "sides": sides}
	return sides


static func _raid_can_start(w: SimWorld, floor: Dictionary) -> bool:
	return not floor.has("raid") and not floor.has("occupied_by") and w.tick >= int(floor.get("raid_after", 600))


static func _resolve_sector(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> void:
	if not floor.has("raid") and not floor.has("occupied_by"):
		return
	var stationed := infantry_on_floor(entrance, int(floor.id))
	var defenders := stationed.size()
	if floor == entrance.understrike_floors[0]:
		defenders += SimWorld.Garrison.occupants(w, int(entrance.id)).size()
	var force: Array = SimWorld.Network13.Command13.fighters(w, entrance, floor)   # G13 slice 4: the reaction force's vehicles
	defenders += force.size() * SimWorld.Network13.Command13.FORCE_GUNS
	var raid: Dictionary = floor.get("raid", {})
	if w.tick < int(raid.get("opens_at", 0)):
		return
	var resistance := int(raid.get("strength", floor.get("occupation_strength", 2)))
	if room_online(entrance, "security"):
		resistance = maxi(1, resistance - (2 if SimWorld.Network13.Command13.strong(entrance) else 1))   # G13 slice 4: the stronger entrance
	if wing_online(floor, "security"):
		resistance = maxi(1, resistance - 1)   # G11.1: a Security Junction guards its own floor
	resistance = maxi(1, resistance - _parked_support(floor, "raid_defence"))   # G12: a Watchdog-class borer hears them coming
	defenders += _parked_support(floor, "raid_guns", plain_side(w, entrance))   # and its weapon station fights
	var commanded: bool = bool(floor.get("secure_order", false)) or SimWorld.Network13.Command13.defends(w, entrance, floor)
	var officer := stationed.any(func(unit): return unit.def == "officer")
	var counterattack := (commanded or officer or bool(floor.get("auto_defense", false))) and not (stationed.is_empty() and force.is_empty())
	var assault_strength := defenders
	if counterattack:
		for unit in stationed:
			if unit.def == "at_gunner":
				assault_strength += 1
	var attackers := int(raid.get("strength", floor.get("occupation_strength", 2)))
	# Each exchange removes at most the current force. An outmatched squad can
	# wear down a sector across several exchanges if it survives the return fire.
	var repelled := counterattack and (assault_strength >= resistance or attackers <= 1)
	if repelled:
		floor.erase("raid")
		floor.erase("occupied_by")
		floor.erase("occupation_strength")
		floor.erase("assault_approach")
		floor.erase("survey_until")
		floor.erase("survey_strength")
		floor.erase("secure_order")
		floor.raid_after = w.tick + 600
		w.emit("UnderstrikeSectorSecured", {"building_id": entrance.id, "floor_id": floor.id})
	elif counterattack:
		var remaining := maxi(1, attackers - maxi(1, int(assault_strength / 2.0)))
		if not raid.is_empty():
			raid.strength = remaining
		else:
			floor.occupation_strength = remaining
	elif not raid.is_empty():
		var gain := resistance - defenders
		if gain > 0 and bool(floor.get("lockdown", false)):
			gain = int((gain + 1) / 2.0)   # G11.1: sealed blast doors slow the raid
		gain = SimWorld.Network13.Command13.at_lock(w, entrance, floor, raid, gain)
		raid.pressure = maxi(0, int(raid.pressure) + gain)
		if int(raid.pressure) >= 16:
			floor.occupied_by = raid.owner
			floor.occupation_strength = raid.strength
			if raid.has("approach"):
				floor.assault_approach = raid.approach
			floor.repair_ticks = SECTOR_REPAIR_TICKS
			_track(w, entrance)
			floor.erase("raid")
			_collapse_stairs(w, entrance, floor)
			if w.sys_state.has("network13"):
				SimWorld.UnderstrikeFloor11.on_floor_lost(w, entrance)   # slice 6 (review F-2)
				SimWorld.Stock13.loot(w, entrance, floor)   # G13: located stock; the Machine destroys, never loots (Q15)
				if w.sys_state.has("finds13"):
					SimWorld.Network13.Raids13S6.on_occupied(w, entrance, floor)   # G13 slice 6: a lab, a refinery or a find is held from now
			elif floor.get("room", {}).get("type") == "storage" and w.factions.has(int(floor.occupied_by)) \
					and not bool(floor.get("lockdown", false)):   # G11.1: a sealed store is not looted
				var owner := int(entrance.owner)
				var salvage := mini(40, int(w.factions[owner].stock.get("salvage", 0)))
				if salvage > 0 and w.spend(owner, {"salvage": salvage}, "understrike_raid_loot"):
					w.credit(int(floor.occupied_by), {"salvage": salvage}, "understrike_raid_loot")
			w.emit("UnderstrikeSectorOccupied", {"building_id": entrance.id, "floor_id": floor.id,
				"attacker": floor.occupied_by})
	if not repelled and not (stationed.is_empty() and force.is_empty()) and (floor.has("raid") or counterattack):
		var attacker := int(raid.get("owner", floor.get("occupied_by", -1)))
		var damage := maxf(1.0, float(resistance) * 3.0 / float(maxi(1, defenders)))
		SimWorld.Network13.Command13.hurt(w, entrance, floor, attacker, damage)
		for unit in stationed:
			unit.hp = maxf(0.0, float(unit.hp) - damage)
			if float(unit.hp) <= 0.0:
				bunked_infantry(entrance).erase(unit)
				w.factions[int(unit.owner)].stats.lost += 1
				if w.factions.has(attacker):
					w.factions[attacker].stats.killed += 1
				w.emit("UnderstrikeInfantryLost", {"building_id": entrance.id,
					"floor_id": floor.id, "unit_id": unit.id, "owner": unit.owner})
		if infantry_on_floor(entrance, int(floor.id)).is_empty():
			floor.erase("secure_order")


static func _track(w: SimWorld, entrance: Dictionary) -> void:
	if not w.sys_state.has(OPERATIONS):
		w.sys_state[OPERATIONS] = {}
	w.sys_state[OPERATIONS][int(entrance.id)] = true


static func restore_parked_tracking(w: SimWorld) -> void:
	for entrance in w.entities.values():
		if entrance.get("def") != ENTRANCE:
			continue
		if entrance.get("built", false) and not w.sys_state.get(SECTORS, {}).has(int(entrance.id)):
			if not w.sys_state.has(SECTORS):
				w.sys_state[SECTORS] = {}
			w.sys_state[SECTORS][int(entrance.id)] = true
		if not bunked_infantry(entrance).is_empty():
			_track(w, entrance)
		for floor in entrance.get("understrike_floors", []):
			if not floor.get("vehicles", []).is_empty():
				_track(w, entrance)
				break


static func add_parked_population(w: SimWorld, pop: Dictionary) -> void:
	for id in w.sys_state.get(OPERATIONS, {}):
		var entrance: Dictionary = w.entities.get(id, {})
		for floor in entrance.get("understrike_floors", []):
			_count_vehicle_population(floor.get("vehicles", []), pop)
		_count_vehicle_population(entrance.get("understrike_lift", {}).get("units", []), pop)
		_count_vehicle_population(bunked_infantry(entrance), pop)


static func bunked_infantry(entrance: Dictionary) -> Array:
	return entrance.get("understrike_infantry", [])


static func infantry_floor(entrance: Dictionary, unit: Dictionary) -> int:
	if unit.has("understrike_floor_id"):
		return int(unit.understrike_floor_id)
	for floor in entrance.get("understrike_floors", []):
		if floor.get("room", {}).get("type") == "barracks":
			return int(floor.id)
	var floors: Array = entrance.get("understrike_floors", [])
	return -1 if floors.is_empty() else int(floors[0].id)


static func _infantry_next_floor(entrance: Dictionary, unit: Dictionary, target: int) -> int:
	var current := _floor(entrance, infantry_floor(entrance, unit))
	var destination := _floor(entrance, target)
	if current.is_empty() or destination.is_empty() or int(current.id) == target:
		return -1
	var depth := -int(current.origin.y)
	var target_depth := -int(destination.origin.y)
	var next: Dictionary = entrance.understrike_floors[depth - 1 + signi(target_depth - depth)]
	if int(next.id) != target and (next.has("occupied_by") or next.has("raid")):
		return -1
	if (entrance.understrike_floors[mini(depth, -int(next.origin.y)) - 1] as Dictionary).has("blockage"):
		return -1   # G11.1: the main flight between the two floors has collapsed
	return int(next.id)


static func _squad_for_march(entrance: Dictionary, target: int) -> Array:
	var candidates := bunked_infantry(entrance).filter(func(unit):
		return not unit.has("force13") and _infantry_next_floor(entrance, unit, target) != -1)
	if candidates.is_empty():
		return []
	# Keep stationed squads in place when there is an unassigned reserve.
	var lead: Dictionary = candidates[0]
	for unit in candidates:
		if unit.has("understrike_march"):
			continue
		if lead.has("understrike_march") or not unit.has("understrike_floor_id"):
			lead = unit
		if not unit.has("understrike_floor_id"):
			break
	var source := infantry_floor(entrance, lead)
	var squad := int(lead.get("squad", -1))
	return candidates.filter(func(unit):
		return infantry_floor(entrance, unit) == source and int(unit.get("squad", -1)) == squad)


static func _tick_infantry_marches(w: SimWorld, entrance: Dictionary) -> void:
	for unit in bunked_infantry(entrance):
		var march: Dictionary = unit.get("understrike_march", {})
		if march.is_empty() or w.tick < int(march.step_at):
			continue
		var next := _infantry_next_floor(entrance, unit, int(march.floor_id))
		if next == -1:
			continue
		unit.understrike_floor_id = next
		if next == int(march.floor_id):
			unit.erase("understrike_march")
			come_to_fight(w, _floor(entrance, next))
			w.emit("UnderstrikeInfantryMoved", {"building_id": entrance.id, "floor_id": next,
				"unit_id": unit.id, "count": 1})
		else:
			march.step_at = w.tick + INFANTRY_STAIR_TICKS


## G13 slice 6 (review F-2): infantry sent to a floor that raiders hold retakes it when it gets there, without a second order.
static func come_to_fight(w: SimWorld, floor: Dictionary) -> void:
	if w.sys_state.has("network13") and floor.has("occupied_by"):
		floor.secure_order = true


static func infantry_on_floor(entrance: Dictionary, floor_id: int) -> Array:
	var reserve := bunked_infantry(entrance)
	if floor_id < 0:
		return reserve.duplicate()
	return reserve.filter(func(unit): return infantry_floor(entrance, unit) == floor_id)


static func _stairs_to_entrance_open(entrance: Dictionary, floor: Dictionary) -> bool:
	var depth := -int(floor.get("origin", Vector3i.ZERO).y)
	for index in depth:
		var level: Dictionary = entrance.understrike_floors[index]
		if level.has("raid") or level.has("occupied_by"):
			return false
		if index < depth - 1 and not flight_passable(entrance, index):
			return false   # G11.1: a collapsed flight with no other stairway cuts the floors below off
	return true


static func _available_reserve_guards(entrance: Dictionary) -> Array:
	return bunked_infantry(entrance).filter(func(unit):
		return not unit.has("force13") and _stairs_to_entrance_open(entrance, _floor(entrance, infantry_floor(entrance, unit))))


static func quarter_squad(w: SimWorld, entrance: Dictionary, ids: Array) -> void:
	if not entrance.has("understrike_infantry"):
		entrance.understrike_infantry = []
	for id in ids:
		w.entities[id].pos = entrance.pos
		entrance.understrike_infantry.append(w.entities[id])
		w.entities.erase(id)
	Transport._invalidate(w)
	_track(w, entrance)


static func _breakthrough_site(w: SimWorld, entrance: Dictionary) -> Vector2i:
	var claimed := {}
	for id in w.sys_state.get(SECTORS, {}):
		var bunker: Dictionary = w.entities.get(id, {})
		for floor in bunker.get("understrike_floors", []):
			if floor.has("surface_exit"):
				claimed[floor.surface_exit] = true
			if floor.has("boring"):
				claimed[floor.boring.cell] = true
	for cell in SimWorld.Construction.ring_cells(entrance.cell, int(entrance.size), 5):
		if claimed.has(cell) or not w.in_bounds(cell) or not Terrain.buildable(w.terrain_at(cell)):
			continue
		if SimWorld.Construction.building_at_cell(w, cell) or not w.is_visible(int(entrance.owner), Vector2(cell) + Vector2(0.5, 0.5)):
			continue
		return cell
	return Vector2i(-1, -1)


static func _exit_clearance_required(unit: Dictionary) -> int:
	return int(Content.unit(unit.def).get("understrike_exit_width", 1))


static func _infantry_exits(w: SimWorld, entrance: Dictionary, floor_id: int = -1, move_class: String = "foot") -> Array:
	var points := []
	var occupied := {}
	for e in SimWorld.SimIndex.of(w, "unit"):
		occupied[w.cell_of(e.pos)] = true
	var floor := _floor(entrance, floor_id)
	var alternate := _has_usable_alternate(floor)
	var origin: Vector2i = floor.surface_exit if alternate else entrance.cell
	if alternate and (w.tick < int(floor.get("exit_ready_at", 0)) or not Movement.is_passable(w, origin, move_class) \
			or SimWorld.Construction.building_at_cell(w, origin)):
		return points
	var cells := SimWorld.Construction.ring_cells(origin, 1 if alternate else int(entrance.size), 1)
	if alternate and int(floor.get("exit_clearance", 1)) > 1:
		for cell in SimWorld.Construction.ring_cells(origin, 1, 2):
			var approach := Vector2i(signi(cell.x - origin.x), signi(cell.y - origin.y)) + origin
			if w.in_bounds(approach) and Movement.is_passable(w, approach, move_class) \
					and not SimWorld.Construction.building_at_cell(w, approach):
				cells.append(cell)
	for cell in cells:
		if not occupied.has(cell) and w.in_bounds(cell) and Movement.is_passable(w, cell, move_class) \
				and not SimWorld.Construction.building_at_cell(w, cell):
			points.append(Vector2(cell) + Vector2(0.5, 0.5))
	return points


static func _has_usable_alternate(floor: Dictionary) -> bool:
	return floor.has("surface_exit") and sector_operational(floor) and not floor.has("raid")


static func _nearby_guards(w: SimWorld, entrance: Dictionary) -> Array:
	var ids := []
	for unit in w.units_of(int(entrance.owner)):
		if unit.get("order", {}).get("type") != "idle" or unit.get("moving", false) or unit.has("garrisoned_in"):
			continue
		if SimWorld.Garrison.can_enter(unit.def) and Vector2(unit.pos).distance_to(Vector2(entrance.pos)) <= 9.0:
			ids.append(int(unit.id))
	ids.sort()
	return ids


static func _count_vehicle_population(units: Array, pop: Dictionary) -> void:
	for unit in units:
		var fid := int(unit.owner)
		if pop.has(fid):
			pop[fid] += int(Content.unit(unit.def).get("pop", 1))
		var cargo = unit.get("cargo", [])
		if cargo is Dictionary:   # G13 carrier (D6): {"goods": {...}, "vehicle": <unit> or {}}
			var v = cargo.get("vehicle", {})
			cargo = [v] if v is Dictionary and not v.is_empty() else []
		_count_vehicle_population(cargo, pop)


static func _lift_positions(w: SimWorld, entrance: Dictionary, for_exit: bool = false) -> Array:
	var points := []
	var occupied := {}
	if for_exit:
		for unit in SimWorld.SimIndex.of(w, "unit"):
			occupied[w.cell_of(unit.pos)] = true
	for cell in SimWorld.Construction.ring_cells(entrance.cell, int(entrance.size), 1):
		if w.in_bounds(cell) and not SimWorld.Construction.building_at_cell(w, cell) \
				and not occupied.has(cell) and Movement.is_passable(w, cell, "vehicle"):
			points.append(Vector2(cell) + Vector2(0.5, 0.5))
	return points


static func _nearby_vehicles(w: SimWorld, entrance: Dictionary, points: Array) -> Array:
	var ids := []
	for unit in w.units_of(int(entrance.owner)):
		if Content.unit(unit.def).get("move_class") != "vehicle" or unit.has("garrisoned_in"):
			continue
		if unit.get("order", {}).get("type") != "idle" or bool(unit.get("moving", false)):
			continue
		if Vector2(unit.pos).distance_to(Vector2(entrance.pos)) <= 9.0:
			ids.append(int(unit.id))
	ids.sort()
	return ids.slice(0, mini(2, points.size()))


static func _lift_error(w: SimWorld, entrance: Dictionary, cmd: Dictionary) -> String:
	if entrance.has("understrike_transfer") or not entrance.get("understrike_transfer_queue", []).is_empty():
		return "The lift is moving vehicles between floors."   # G11.1
	if entrance.has("understrike_lift"):
		return "The lift is already in use."
	if not bunker_has_power(w, entrance):
		return "Restore surface power to operate the lift."
	var floor := _floor(entrance, int(cmd.get("floor_id", -1)))
	if floor.is_empty():
		return "Select an excavated floor."
	if not sector_operational(floor):
		return "Secure this sector and let crews restore it before using the lift."
	var points := _lift_positions(w, entrance, bool(cmd.get("up", false)))
	if bool(cmd.get("up", false)):
		var load := _return_load(floor, int(cmd.get("vehicle_id", -1)))
		if load.is_empty():
			return "No matching vehicles are parked on this floor."
		if load.any(func(unit): return bool(Content.unit(unit.def).get("understrike_no_lift", false))):
			return "This machine is too big for the lift. It was assembled on its floor."
		var alone := _rides_alone(load)
		if alone != "":
			return "The %s fills the lift. Select it on the floor map and send it up by itself." % alone
		if points.size() < load.size():
			return "Clear the lift exit."
	elif not floor.get("vehicles", []).is_empty():
		return "Return the vehicles on this floor first."
	elif SimWorld.UnderstrikeFloor11.reserved_bays(floor) > 0:
		return "A vehicle from another bunker is coming to this floor: use another floor."
	elif _nearby_vehicles(w, entrance, points).is_empty():
		return "Move an idle friendly ground vehicle near the entrance."
	else:
		var riders: Array = []
		for uid in _nearby_vehicles(w, entrance, points):
			riders.append(w.entities[uid])
		var alone := _rides_alone(riders)
		if alone != "":
			return "The %s fills the lift. Move the other vehicle away from the entrance first." % alone
	return ""


## G12 lift weight classes (definition field understrike_lift_class). No class or "light": two vehicles share the
## lift, as before. "medium": rides alone. "heavy": rides alone and the lift moves at half speed.
static func lift_class(def_id: String) -> String:
	return String(Content.unit(def_id).get("understrike_lift_class", "light"))


## The name of a vehicle in `load` that must ride alone but has company, or "".
static func _rides_alone(load: Array) -> String:
	if load.size() < 2:
		return ""
	for unit in load:
		if lift_class(String(unit.def)) != "light":
			return String(Content.unit(String(unit.def)).get("name", unit.def))
	return ""


## Ticks the cabin takes between the surface and the floor with this load: doubled by a heavy machine.
static func lift_travel_ticks(load: Array) -> int:
	for unit in load:
		if lift_class(String(unit.def)) == "heavy":
			return TRAVEL_TICKS * 2
	return TRAVEL_TICKS


static func _return_load(floor: Dictionary, vehicle_id: int) -> Array:
	var vehicles: Array = floor.get("vehicles", [])
	if vehicle_id < 0:
		return vehicles.filter(func(unit): return not unit.has("force13") and not unit.has("refit13"))   # G13 slice 4: the reaction force stays; slice 7: and one being refitted
	return vehicles.filter(func(unit): return int(unit.id) == vehicle_id)


static func _start_lift(w: SimWorld, entrance: Dictionary, cmd: Dictionary) -> void:
	var floor := _floor(entrance, int(cmd.floor_id))
	var up := bool(cmd.get("up", false))
	var points := _lift_positions(w, entrance)
	var lift := {"floor_id": int(floor.id), "phase": "opening", "ticks": HATCH_TICKS, "up": up,
		"owner": int(entrance.owner), "units": [], "ids": [], "points": points}
	if up:
		lift.units = _return_load(floor, int(cmd.get("vehicle_id", -1)))
		var room: Dictionary = floor.get("room", {})
		for unit in lift.units:
			SimWorld.Network13.Rail13.Trains13.let_go(w, unit)   # G13 slice 4: Raise All names no vehicle, its train waits no longer
			floor.vehicles.erase(unit)
			if int(room.get("priority_vehicle", -1)) == int(unit.id):
				room.erase("priority_vehicle")
	else:
		lift.ids = _nearby_vehicles(w, entrance, points)
	entrance.understrike_lift = lift
	_track(w, entrance)


static func _tick_operations(w: SimWorld) -> void:
	if not w.sys_state.has(OPERATIONS):
		return
	var active: Dictionary = w.sys_state[OPERATIONS]
	var ids := active.keys()
	if w.sys_state.has("network13"):
		ids.sort()   # G13: bunkers in ascending id order; G12's order stays when G13 is off
	for id in ids:
		var entrance: Dictionary = w.entities.get(id, {})
		if entrance.is_empty():
			active.erase(id)
			continue
		var powered := bunker_has_power(w, entrance)
		var work_rate := _work_rate(w, entrance)
		_tick_infantry_marches(w, entrance)
		var keep := not bunked_infantry(entrance).is_empty()
		for floor in entrance.understrike_floors:
			var repair_ticks := int(floor.get("repair_ticks", 0))
			if repair_ticks > 0:
				keep = true
				if not floor.has("occupied_by") and not floor.has("raid"):
					floor.repair_ticks = maxi(0, repair_ticks - work_rate)
					if int(floor.repair_ticks) == 0:
						floor.erase("repair_ticks")
						w.emit("UnderstrikeSectorRestored", {"building_id": id, "floor_id": floor.id})
			if floor.has("boring"):
				keep = true
				if powered and sector_operational(floor) and not floor.has("raid"):
					var job: Dictionary = floor.boring
					job.ticks = maxi(0, int(job.ticks) - SimWorld.Network13.Signature13.work(w, entrance, job))   # 1 without G13 slice 4
					if int(job.ticks) == 0 and Terrain.buildable(w.terrain_at(job.cell)) and not SimWorld.Construction.building_at_cell(w, job.cell):
						floor.surface_exit = job.cell
						floor.exit_clearance = _bored_clearance(floor, job)
						floor.exit_ready_at = w.tick + EXIT_CLEARING_TICKS
						floor.erase("boring")
						w.emit("UnderstrikeBreakthroughOpened", {"building_id": id, "floor_id": floor.id, "cell": floor.surface_exit})
			var room: Dictionary = floor.get("room", {})
			var building := int(room.get("remaining_ticks", 0)) > 0
			var repairing := false
			var shut := _shut13(room)   # G13: a switched-off room, or one in fit-out (A54), does no work
			if powered and not shut and building and sector_operational(floor):
				room.remaining_ticks = maxi(0, int(room.remaining_ticks) - work_rate)
			if room.get("type") == "workshop":
				for unit in floor.get("vehicles", []):
					var why := repair_why(w, entrance, floor, unit, powered, building)   # B-305 (orch round22): the one repair gate; the unit card asks it too
					if why == REPAIR_NOT_IN_BAY:
						repairing = repairing or float(unit.hp) < float(unit.max_hp)   # B-294 (orch B-294.repair_gate): a full Workshop repairs a vehicle only once it is parked in a repair bay
					if why != "":
						continue
					var priority := int(room.get("priority_vehicle", -1)) == int(unit.id)
					var heal := repair_per_tick(unit, priority)
					if w.sys_state.has("network13"):
						var mult := SimWorld.FullFloor13.repair_mult(floor)   # G13 full workshop (D11)
						if mult != 100:
							heal = heal * mult / 100.0
					unit.hp = minf(float(unit.max_hp), float(unit.hp) + heal)
					SimWorld.Network13.BorerParts13.repair(unit, heal)   # G13 slice 4 DEF-05: a borer's parts
					if priority and float(unit.hp) >= float(unit.max_hp) and not unit.has("parts13"):
						room.erase("priority_vehicle")
					repairing = repairing or float(unit.hp) < float(unit.max_hp)
			keep = keep or building or repairing or not floor.get("vehicles", []).is_empty()
		if entrance.has("understrike_lift"):
			if powered:
				entrance.understrike_lift.erase("outage")
				_tick_lift(w, entrance)
			elif _lift_reserve(w, entrance):
				_tick_lift(w, entrance)
			keep = true
		if not keep:
			active.erase(id)
	if active.is_empty():
		w.sys_state.erase(OPERATIONS)


## G11.1: the cabin's emergency reserve. When bunker power fails while the cabin is travelling it stops, as in G11;
## if power is still out after RESERVE_DELAY the reserve carries it to the nearest landing it can unload at (a
## working floor with free bays, or the surface) and finishes that trip. A cabin standing at a landing waits for
## power, as before. Returns true while the reserve is driving the lift.
static func _lift_reserve(w: SimWorld, entrance: Dictionary) -> bool:
	var lift: Dictionary = entrance.understrike_lift
	if bool(lift.get("reserve", false)):
		return true
	if String(lift.phase) != "travelling":
		return false
	lift.outage = int(lift.get("outage", 0)) + 1
	if int(lift.outage) < RESERVE_DELAY:
		return false
	var floors: Array = entrance.understrike_floors
	var bound := 0   # the floor this trip serves (1-based depth)
	for i in floors.size():
		if int(floors[i].id) == int(lift.floor_id):
			bound = i + 1
	if bound == 0:
		return false
	var travel := float(lift.get("travel", TRAVEL_TICKS))   # G12: a heavy load takes twice as long
	var progress := clampf(float(lift.ticks) / travel, 0.0, 1.0)
	var depth := progress * bound if bool(lift.up) else (1.0 - progress) * bound   # 0 = surface
	var load: int = (lift.units as Array).size()
	var best := -1
	var best_gap := INF
	if _lift_positions(w, entrance, true).size() >= load:
		best = 0
		best_gap = depth
	for i in bound:
		var level: Dictionary = floors[i]
		if not sector_operational(level) or not SimWorld.FullFloor13.fits_units(level, lift.units):   # G13: a full floor's adjacent bays (G12 count otherwise)
			continue
		if absf(float(i + 1) - depth) < best_gap:
			best = i + 1
			best_gap = absf(float(i + 1) - depth)
	if best < 0:
		return false   # nowhere to unload: hold in the shaft until power returns
	lift.reserve = true
	if best == 0:
		lift.up = true
		lift.ticks = maxi(1, roundi(depth / float(bound) * travel))
	else:
		lift.up = false
		lift.floor_id = int(floors[best - 1].id)
		lift.ticks = maxi(1, roundi(clampf(1.0 - depth / float(best), 0.0, 1.0) * travel))
	w.emit("UnderstrikeLiftEmergency", {"building_id": entrance.id, "floor_id": -1 if best == 0 else int(floors[best - 1].id),
		"count": load, "stranded": 0})
	return true


static func repair_per_tick(unit: Dictionary, priority: bool) -> float:
	var def := Content.unit(String(unit.def))
	var armor := String(def.get("armor", "light"))
	var rate := 0.45
	if armor in ["heavy", "superheavy"] or float(unit.max_hp) >= 700.0:
		rate = 0.30
	elif armor != "light" or float(unit.max_hp) >= 500.0:
		rate = 0.38
	return rate * (3.0 if priority else 1.0)


static func _tick_lift(w: SimWorld, entrance: Dictionary) -> void:
	var lift: Dictionary = entrance.understrike_lift
	var floor := _floor(entrance, int(lift.floor_id))
	match String(lift.phase):
		"opening":
			lift.ticks -= 1
			if int(lift.ticks) > 0:
				return
			lift.phase = "travelling" if lift.up else "boarding"
			lift.ticks = lift_travel_ticks(lift.units) if lift.up else 240
			if lift.up:
				lift.travel = int(lift.ticks)
			if not lift.up:
				for i in lift.ids.size():
					var unit: Dictionary = w.entities.get(lift.ids[i], {})
					if not unit.is_empty() and unit.owner == lift.owner:
						Movement.order_path(w, unit, lift.points[i])
						unit.understrike_boarding = int(entrance.id)
		"boarding":
			lift.ticks -= 1
			for i in lift.ids.size():
				var unit: Dictionary = w.entities.get(lift.ids[i], {})
				if unit.get("understrike_boarding", -1) != int(entrance.id):
					continue
				if Vector2(unit.pos).distance_to(lift.points[i]) < 0.8:
					unit.erase("understrike_boarding")
					Movement.stop_path(unit)
					unit.order = {"type": "idle"}
					unit.target = -1
					unit.erase("patrol")
					unit.erase("guard")
					w.entities.erase(int(unit.id))
					lift.units.append(unit)
					Transport._invalidate(w)
					w.cache.erase("transport")
				elif int(lift.ticks) <= 0:
					unit.erase("understrike_boarding")
			if lift.units.size() == lift.ids.size() or int(lift.ticks) <= 0:
				lift.phase = "roll_in"
				lift.ticks = TRANSFER_TICKS
		"roll_in":
			lift.ticks -= 1
			if int(lift.ticks) <= 0:
				lift.phase = "travelling"
				lift.ticks = lift_travel_ticks(lift.units)
				lift.travel = int(lift.ticks)
		"travelling":
			lift.ticks -= 1
			if int(lift.ticks) > 0:
				return
			if lift.up:
				var points := _lift_positions(w, entrance, true)
				if points.size() < lift.units.size():
					lift.ticks = 0
					return
				lift.points = points
				lift.phase = "roll_out"
				lift.ticks = TRANSFER_TICKS
				return
			else:
				if not sector_operational(floor):
					lift.ticks = 0
					return
				if not floor.has("vehicles"):
					floor.vehicles = []
				floor.vehicles.append_array(lift.units)
			lift.units = []
			lift.phase = "closing"
			lift.ticks = HATCH_TICKS
		"roll_out":
			lift.ticks -= 1
			if int(lift.ticks) > 0:
				return
			var points := _lift_positions(w, entrance, true)
			if points.size() < lift.units.size():
				lift.ticks = 0
				return
			_return_vehicles(w, lift.units, points)
			for i in lift.units.size():
				var unit: Dictionary = lift.units[i]
				var outward := (Vector2(points[i]) - Vector2(entrance.pos)).normalized()
				var goal := Vector2(points[i]) + outward * 2.0
				if w.in_bounds(w.cell_of(goal)) and Movement.is_passable_e(w, unit, w.cell_of(goal)):
					Movement.order_path(w, unit, goal)
			lift.units = []
			lift.phase = "closing"
			lift.ticks = HATCH_TICKS
		"closing":
			lift.ticks -= 1
			if int(lift.ticks) <= 0:
				entrance.erase("understrike_lift")


static func _return_vehicles(w: SimWorld, units: Array, points: Array) -> void:
	if units.is_empty():
		return
	for i in units.size():
		units[i].pos = points[i]
		units[i].erase("understrike_floor_id")
		units[i].erase("understrike_march")
	Transport._reinsert(w, units)
	w.cache.erase("transport")
	for unit in units:
		SimWorld.HotState.touch(w, int(unit.id))


static func on_entrance_destroyed(w: SimWorld, entrance: Dictionary, killer: int) -> void:
	if w.sys_state.has("network13"):
		SimWorld.Network13.on_entrance_destroyed(w, entrance, killer)   # G13: before the floors and their units go
	if w.sys_state.has(SECTORS):
		w.sys_state[SECTORS].erase(int(entrance.id))
	var units: Array = entrance.get("understrike_lift", {}).get("units", []).duplicate()
	units.append_array(bunked_infantry(entrance))
	for floor in entrance.get("understrike_floors", []):
		units.append_array(floor.get("vehicles", []))
	for unit in units:
		unit.pos = entrance.pos
		w.entities[int(unit.id)] = unit
		w.destroy(int(unit.id), "bunker_entrance_destroyed", killer)
	if not units.is_empty():
		Transport._invalidate(w)


## G11.1 practice skirmish (PLAY_G11_1.bat passes --understrike-practice): a compact three-floor bunker ready to play.
## B1 Vehicle Workshop with a damaged IFV parked, B2 Barracks with a rifle squad stationed, B3 excavated and unfitted.
## G12 (PLAY-01): parks a new vehicle of `def` in a bay on `floor`, as if the workshop had just built it. Practice
## setups only. Returns the parked unit, or {} when the floor has no free bay.
static func park_practice_vehicle(w: SimWorld, entrance: Dictionary, floor: Dictionary, def: String) -> Dictionary:
	if not SimWorld.FullFloor13.fits(floor, int(Content.unit(def).get("understrike_bays", 1))):   # G13: a full floor's adjacent bays
		return {}
	var id := w.spawn_unit(def, int(entrance.owner), entrance.pos)
	var unit: Dictionary = w.entities[id]
	if not floor.has("vehicles"):
		floor.vehicles = []
	floor.vehicles.append(unit)
	w.entities.erase(id)
	w.cache.erase("sim_index")
	Transport._invalidate(w)
	_track(w, entrance)
	return unit


static func setup_practice(w: SimWorld, entrance: Dictionary) -> void:
	if entrance.get("understrike_floors", []).is_empty():
		open_first_floor(w, entrance)
	var floors: Array = entrance.understrike_floors
	while floors.size() < 3:
		var depth := floors.size() + 1
		floors.append(_new_floor(w, entrance, depth, rock_at(w, entrance.cell, depth)))
	floors[0].room = {"id": w._new_id(), "type": "workshop", "remaining_ticks": 0}
	floors[1].room = {"id": w._new_id(), "type": "barracks", "remaining_ticks": 0}
	var owner := int(entrance.owner)
	var vid := w.spawn_unit("ifv", owner, entrance.pos)
	var ifv: Dictionary = w.entities[vid]
	ifv.hp = float(ifv.max_hp) * 0.55
	floors[0].vehicles = [ifv]
	w.entities.erase(vid)
	Transport._invalidate(w)
	var squad: Array = []
	for i in 4:
		squad.append(w.spawn_unit("rifleman", owner, entrance.pos))
	quarter_squad(w, entrance, squad)
	for unit in entrance.understrike_infantry:
		unit.understrike_floor_id = int(floors[1].id)
	_track(w, entrance)
