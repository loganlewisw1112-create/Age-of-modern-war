extends RefCounted
## G13 slice 4 DEF-06: how far a borer at work is heard, simulation only (docs/G13_SCOPE.md DEF-06; Specs/04 class table, Specs/05 "Quiet mode costs
## speed; high-output boring increases detectability"). One discovery rule with DEF-01: a raider finds a link when it stands within the signature's reach
## of the working face and its side sees that ground (Raids13); reach used to be 6 tiles for every machine and stays 6 for a Leviathan or Atlas at normal
## power. The player sets the mode of each borer:
##   silent  a quarter speed, a quarter of the reach (Wraith and Phantom only)      quiet  half speed, half the reach
##   normal  as before                                                              fast   half as fast again and as far again; it wears the cutter head
## Fast stops by itself when the cutter head is worn (BorerParts13). No workshop repairs a borer at work, or full power would cost nothing on its floor. A bore to the surface is heard too: a side that heard it is ready when the exit opens, so
## its raid through it starts sooner. Nobody tells the owner that he was heard (Raids13 D13).
## Only with the slice 4 rule on (sys_state.rail13); without it every reach is 6 and every step 1. State: mode13 on the unit (absent = normal), and
## sys_state.signature13 {heard: {side: {floor id: {bunker, cell, tick}}}}, there only while such an exit stands. Integers, ascending ids, no random source.
## Every number is PROVISIONAL.

const U = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const BorerParts13 = preload("res://sim/systems/borer_parts13.gd")

const KEY := "signature13"
const MODE := "mode13"
const SCAN := 20                # Raids13.RAID_SCAN_TICKS
const LINK_REACH := 6           # tiles: Raids13.RANGE_SQ 36
## Tiles a borer is heard at normal power, set against LINK_REACH in the order of the class table (Specs/04): Phantom, Needle and Wraith quiet; Striker
## and Titan loud.
const REACH := {"a_mb_wraith": 3, "a_mb_needle": 2, "a_mb_viper": 5, "a_mb_delver": 6, "a_mb_badger": 8, "a_mb_striker": 9, "a_mb_watchdog": 5,
	"a_mb_ironclad": 8, "a_mb_titan": 9, "a_mb_leviathan": 6, "a_mb_phantom": 2, "a_mb_atlas": 6}
const ORDER := ["silent", "quiet", "normal", "fast"]
const MODES := {   # percent of the normal speed and reach
	"silent": {"name": "Silent", "speed": 25, "reach": 25},
	"quiet": {"name": "Quiet", "speed": 50, "reach": 50},
	"normal": {"name": "Normal", "speed": 100, "reach": 100},
	"fast": {"name": "Full power", "speed": 150, "reach": 150},
}
const SILENT := ["a_mb_wraith", "a_mb_phantom"]
const FAST_WEAR := 25           # thousandths of a percent off the cutter head for each step of work: a tile of link (40 steps) costs 1 %
const HOLD := "Repairs start when its boring is done"   # as Understrike11's other reasons
const ALERTED := 20             # ticks sooner, of Understrike11.ASSAULT_DIG_TICKS 40


static func on(w: SimWorld) -> bool:
	return w.sys_state.has("rail13")


## True for a borer that bores: an exit, a link or its lining. Needle and Watchdog do not.
static func bores(def_id: String) -> bool:
	var def := Content.unit(def_id)
	return U.is_borer(def_id) and (def.has("understrike_bore_ticks") or int(def.get("understrike_lining_ore", 0)) > 0
		or int(def.get("understrike_support", {}).get("vehicle_gallery", 0)) > 0)


static func mode_of(unit: Dictionary) -> String:
	return String(unit.get(MODE, "normal"))


## Hundredths of a tile a borer is heard at when it works in `mode`.
static func reach(def_id: String, mode: String) -> int:
	return int(REACH.get(def_id, LINK_REACH)) * int(MODES[mode].reach)


# ---------------------------------------------------------------- work
static func _worker(entrance: Dictionary, job: Dictionary) -> Dictionary:
	var id := int(job.get("borer", job.get("atlas", -1)))
	return Floor11.find_unit(entrance, id) if id >= 0 else {}


## Steps of work this tick for a job {borer or atlas} (Links13._work_tile, Understrike11's exits): 1 at normal power. Full power wears the cutter head,
## and goes back to normal once that is worn.
static func work(w: SimWorld, entrance: Dictionary, job: Dictionary) -> int:
	if not on(w) or int(job.ticks) <= 0:   # an exit that only waits for clear ground
		return 1
	var unit := _worker(entrance, job)
	if unit.is_empty():
		return 1
	var speed := int(MODES[mode_of(unit)].speed) * BorerParts13.rate(unit) / 100
	var steps := (w.tick + 1) * speed / 100 - w.tick * speed / 100
	if mode_of(unit) == "fast":
		BorerParts13.wear(w, unit, "cutter", FAST_WEAR * steps)
		if BorerParts13.rate(unit) < 100:
			unit.erase(MODE)
			w.emit("Borer13Eased", {"owners": [int(unit.owner)], "building_id": int(entrance.id), "unit_id": int(unit.id), "name": BorerParts13.name_of(unit),
				"reason": "Its cutter head is worn: back to normal power."})
	return steps


# ---------------------------------------------------------------- who hears it
## Raids13._hears: the squared reach of each signature cell. The working face of a bore or lining takes its borer's; trips, trains, crews and the track gang
## keep 6 tiles.
static func reaches(w: SimWorld, link: Dictionary, cells: Array) -> Array:
	var base := float(LINK_REACH * LINK_REACH)
	var job: Dictionary = link.get("bore", link.get("lining", {}))
	if not on(w) or job.is_empty():
		return cells.map(func(_i): return base)
	var portal: Dictionary = w.sys_state.network13.portals.get(int(job.from), {})
	var unit := _worker(w.entities.get(int(portal.get("bunker", -1)), {}), job)
	if unit.is_empty():
		return cells.map(func(_i): return base)
	var rest := link.duplicate()
	rest.erase("bore")
	rest.erase("lining")
	var others: Array = SimWorld.Network13.Raids13._signature_cells(w, rest)
	var r := SimWorld.Design13.reach(unit, reach(String(unit.def), mode_of(unit)))   # slice 7: Quiet Running
	return cells.map(func(i): return maxf(float(r * r) / 10000.0, base if others.has(i) else 0.0))


## Network13.tick, after Attacks13: raiders near a bore to the surface.
static func tick(w: SimWorld) -> void:
	if w.tick % SCAN != 0:
		return
	var heard: Dictionary = w.sys_state.get(KEY, {}).get("heard", {})
	var stands := {}    # floor id: the exit is being bored or is open
	var sides := {}
	for id in _sorted(w.sys_state.network13.bunkers):
		var entrance: Dictionary = w.entities.get(id, {})
		for floor in entrance.get("understrike_floors", []):
			if floor.has("boring") or floor.has("surface_exit"):
				stands[int(floor.id)] = true
			if not floor.has("boring") or floor.has("raid") or not U.sector_operational(floor) or not U.bunker_has_power(w, entrance):
				continue
			if sides.is_empty():
				sides = SimWorld.Network13.Raids13._candidates(w)
				if sides.is_empty():
					break
			_listen(w, entrance, floor, sides)
	for fid in _sorted(heard):
		for floor_id in _sorted(heard[fid]):
			if not stands.has(floor_id):
				heard[fid].erase(floor_id)
		if heard[fid].is_empty():
			heard.erase(fid)
	if heard.is_empty() and w.sys_state.has(KEY) and w.sys_state[KEY].heard.is_empty():
		w.sys_state.erase(KEY)


static func _listen(w: SimWorld, entrance: Dictionary, floor: Dictionary, sides: Dictionary) -> void:
	var job: Dictionary = floor.boring
	var unit := _worker(entrance, job)
	var r := LINK_REACH * 100 if unit.is_empty() else SimWorld.Design13.reach(unit, reach(String(unit.def), mode_of(unit)))   # plain drilling crews: as a trip in a link
	var at := Vector2(job.cell) + Vector2(0.5, 0.5)
	for fid in _sorted(sides):
		if int(fid) == int(entrance.owner) or w.is_ally(int(fid), int(entrance.owner)) or not w.is_visible(int(fid), at):
			continue
		if not sides[fid].any(func(u): return Vector2(u.pos).distance_squared_to(at) <= float(r * r) / 10000.0):
			continue
		if not w.sys_state.has(KEY):
			w.sys_state[KEY] = {"heard": {}}
		var heard: Dictionary = w.sys_state[KEY].heard
		if not heard.has(fid):
			heard[fid] = {}
		heard[fid][int(floor.id)] = {"bunker": int(entrance.id), "cell": Vector2i(job.cell), "tick": w.tick}


static func _sorted(d: Dictionary) -> Array:
	var ids := d.keys()
	ids.sort()
	return ids


## Side fid heard this floor's exit being bored.
static func heard_exit(w: SimWorld, fid: int, floor_id: int) -> bool:
	return (w.sys_state.get(KEY, {}).get("heard", {}).get(fid, {}) as Dictionary).has(floor_id)


## Understrike11._detect_raids: ticks its raid on this floor opens sooner. Floor 1 is entered by the entrance, not by an exit.
static func alerted(w: SimWorld, fid: int, entrance: Dictionary, floor: Dictionary) -> int:
	return ALERTED if int(floor.id) != int(entrance.understrike_floors[0].id) and heard_exit(w, fid, int(floor.id)) else 0


# ---------------------------------------------------------------- the order: how it bores
static func mode_error(unit: Dictionary, mode: String) -> String:
	var name := BorerParts13.name_of(unit)
	if not MODES.has(mode):
		return BorerParts13.NOT_VALID
	if not bores(String(unit.def)):
		return "%s does not bore." % name
	if mode_of(unit) == mode:
		return "It already bores that way."
	if mode == "silent" and not String(unit.def) in SILENT:
		return "Only the Wraith and the Phantom can bore silently."
	if mode == "fast" and BorerParts13.rate(unit) < 100:
		return "Its cutter head or power pack is worn: repair it in a Vehicle Workshop first."
	return ""


## borer13_mode {vehicle_id, mode}
static func validate_command(w: SimWorld, cmd: Dictionary) -> String:
	var err := BorerParts13.common_error(w, cmd)
	if err != "":
		return err
	if typeof(cmd.get("mode")) != TYPE_STRING:
		return BorerParts13.NOT_VALID
	return mode_error(BorerParts13.find(w, int(cmd.issuer), int(cmd.vehicle_id)).unit, String(cmd.mode))


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	if validate_command(w, cmd) != "":
		return
	var unit: Dictionary = BorerParts13.find(w, int(cmd.issuer), int(cmd.vehicle_id)).unit
	if String(cmd.mode) == "normal":
		unit.erase(MODE)
	else:
		unit[MODE] = String(cmd.mode)
	w.emit("Borer13Mode", {"owners": [int(unit.owner)], "unit_id": int(unit.id), "mode": String(cmd.mode)})


# ---------------------------------------------------------------- for the screen (read only)
## {mode, working, repair: why a workshop does not repair it now ("" = nothing in its way), modes: [{mode, name, speed, reach, on, error}]}: speed in percent of the borer's normal speed with its parts as they are, reach in tiles
## (a decimal). {} for a unit that does not bore, or with the rule off. It never says whether anybody heard it.
static func card(w: SimWorld, unit: Dictionary) -> Dictionary:
	if not on(w) or not bores(String(unit.get("def", ""))):
		return {}
	var def_id := String(unit.def)
	return {"mode": mode_of(unit), "working": working(w, unit), "repair": repair_hold(w, unit), "modes": ORDER.map(func(mode): return {"mode": mode, "name": MODES[mode].name,
		"speed": int(MODES[mode].speed) * BorerParts13.rate(unit) / 100, "reach": SimWorld.Design13.reach(unit, reach(def_id, mode)) / 100.0, "on": mode_of(unit) == mode, "error": mode_error(unit, mode)})}


## It bores a link, lines one or bores an exit now.
static func working(w: SimWorld, unit: Dictionary) -> bool:
	var id := int(unit.id)
	for link in w.sys_state.network13.links.values():
		if int(link.get("bore", {}).get("borer", -1)) == id or int(link.get("lining", {}).get("atlas", -1)) == id:
			return true
	for bunker in w.sys_state.network13.bunkers:
		for floor in w.entities.get(bunker, {}).get("understrike_floors", []):
			if int(floor.get("boring", {}).get("borer", -1)) == id:
				return true
	return false


## Why a workshop leaves a damaged borer alone now: it bores or carries out a boring job. "" once it is done, or when the job itself waits for the repair.
static func repair_hold(w: SimWorld, unit: Dictionary) -> String:
	return HOLD if on(w) and BorerParts13.hurt(unit) and bores(String(unit.def)) and not BorerParts13.waits(unit) and working(w, unit) else ""
