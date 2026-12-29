extends RefCounted
## G13 slice 4 DEF-05: per-component borer damage, simulation only (docs/G13_SCOPE.md DEF-05; Specs/04 rule 4: cutter, propulsion, sensors, armour, power,
## passenger module). G13.1 puts it on screen. A hit on a borer (MB-01 to MB-12, understrike_borer) also wears the part it lands on: the side it comes from
## names the parts, and each further hit goes to the next of them, so no random source is used.
##   cutter   worn: bores at half speed. broken: no boring, no help with digging
##   power    worn: bores at half speed. broken: no boring, no help with digging, sensors and weapon dead
##   drive    worn: 60 % speed on the surface. broken: it crawls at 25 %. Inside a bunker the floor crew tows it at full speed
##   sensors  broken: no raid warning, longer contact report, fault reading or Watchdog ear; a Phantom cannot pick its exit
##   armour   worn: hits do a quarter more. broken: half more
##   bay      broken: nobody boards it (carriers only)
##   weapon   broken: it does not fire (armed borers only)
## A Vehicle Workshop makes the parts whole beside the hull, one after another: the part the player named first, else the broken ones first. Not while the
## borer bores or carries out a boring job (Signature13.repair_hold).
## Only with the slice 4 rule on (sys_state.rail13). State, on the unit and only while something is damaged:
##   parts13 {n: hits taken, lost: {part: thousandths of a percent}, first: the part the player named, now: the one in work,
##   wait: its boring job waits for the repair}, b13mv: its surface speed factor (Morale multiplies it into mvm).
## Integers, no random source. Every number is PROVISIONAL.

const U = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")

const KEY := "parts13"
const SPEED_KEY := "b13mv"
const NAMES := {"power": "power pack", "cutter": "cutter head", "drive": "drive", "sensors": "sensors", "armour": "armour", "bay": "troop bay", "weapon": "weapon"}
const ORDER := ["power", "cutter", "drive", "sensors", "armour", "bay", "weapon"]   # how a workshop goes about it, and the card's rows
const SIDES := {   # what a hit from there meets, in turn
	"front": ["cutter", "armour", "sensors", "cutter", "weapon"],
	"side": ["drive", "armour", "bay", "sensors"],
	"rear": ["power", "armour", "drive"],
}
const WHOLE := 100000          # a whole part, in thousandths of a percent
const WORN := 50000            # PROVISIONAL: worn once more than half is lost
const SHARE := 3               # PROVISIONAL: a hit that takes 10 % of the hull takes 30 % off its part (G2 vehicles: about 0.2 points of 100 per hit point)
const WORN_RATE := 50          # percent boring speed
const DRIVE := {"worn": 0.6, "broken": 0.25}       # PROVISIONAL: G7 burrower and mud factors lie between 0.5 and 0.8
const ARMOUR := {"worn": 1.25, "broken": 1.5}      # PROVISIONAL: G2 armor_facing rear 1.5
const DIGS := ["hard_rock_work", "deep_rock_work", "excavation_work", "dig_work", "vehicle_gallery", "pre_shored", "exit_clearance"]
const HEARS := ["raid_warning", "survey_ticks", "reveal_geology", "raid_defence"]
const EFFECTS := {   # part: [worn, broken]
	"power": ["Bores at half speed.", "Cannot bore or help with digging. Sensors and weapon are dead."],
	"cutter": ["Bores at half speed.", "Cannot bore or help with digging."],
	"drive": ["Slower on the surface.", "Crawls on the surface."],
	"sensors": ["", "Reads and hears nothing."],
	"armour": ["Takes a quarter more damage.", "Takes half more damage."],
	"bay": ["", "Nobody can board it."],
	"weapon": ["", "Cannot fire."],
}
const NOT_ON := "Borer parts are not on in this match."
const NOT_VALID := "This order is not valid."
const MODERN_ONLY := "Only Modern Human bunkers can do this."   # Network13.common_error
const NO_BORER := "Select a borer of yours that stands in a bunker or on the surface."


static func on(w: SimWorld) -> bool:
	return w.sys_state.has("rail13")


static func name_of(unit: Dictionary) -> String:
	return String(Content.unit(String(unit.def)).get("name", unit.def))


## The parts this borer has, in ORDER.
static func parts_of(def_id: String) -> Array:
	var def := Content.unit(def_id)
	return ORDER.filter(func(part): return (part != "bay" or bool(def.get("understrike_carry", false))) and (part != "weapon" or String(def.get("weapon", "")) != ""))


static func _lost(unit: Dictionary, part: String) -> int:
	return int((unit.get(KEY, {}) as Dictionary).get("lost", {}).get(part, 0))


## What is left of a part, 0 to 100 (0 only when it is broken).
static func percent(unit: Dictionary, part: String) -> int:
	var left := WHOLE - _lost(unit, part)
	return 0 if left <= 0 else maxi(1, left / 1000)


## "whole", "scratched", "worn" or "broken".
static func condition(unit: Dictionary, part: String) -> String:
	var lost := _lost(unit, part)
	if lost <= 0:
		return "whole"
	if lost >= WHOLE:
		return "broken"
	return "worn" if lost > WORN else "scratched"


static func broken(unit: Dictionary, part: String) -> bool:
	return unit.has(KEY) and _lost(unit, part) >= WHOLE


# ---------------------------------------------------------------- damage
## Damage and Command13: `dmg` hull points came from `side` ("" = splash, or a fight on a bunker floor: any side in turn).
static func hit(w: SimWorld, unit: Dictionary, dmg: float, side := "") -> void:
	if not on(w) or dmg <= 0.0 or float(unit.hp) <= 0.0 or not U.is_borer(String(unit.def)):
		return
	var n := int((unit.get(KEY, {}) as Dictionary).get("n", 0))
	var from := side if SIDES.has(side) else String(["front", "side", "rear"][(int(unit.id) + n) % 3])
	var row: Array = SIDES[from]
	var part := String(row[(int(unit.id) + n) % row.size()])
	if not parts_of(String(unit.def)).has(part):
		part = "armour"
	if not unit.has(KEY):
		unit[KEY] = {"n": 0, "lost": {}}
	unit[KEY].n = n + 1
	wear(w, unit, part, int(round(dmg * WHOLE * SHARE / maxf(1.0, float(unit.max_hp)))))


## Takes `amount` (thousandths of a percent) off a part; the owner is told once when it breaks.
static func wear(w: SimWorld, unit: Dictionary, part: String, amount: int) -> void:
	if amount <= 0:
		return
	if not unit.has(KEY):
		unit[KEY] = {"n": 0, "lost": {}}
	var was := _lost(unit, part)
	unit[KEY].lost[part] = mini(WHOLE, was + amount)
	_set_speed(unit)
	if was < WHOLE and was + amount >= WHOLE:
		w.emit("Borer13PartBroken", {"owners": [int(unit.owner)], "unit_id": int(unit.id), "name": name_of(unit), "part": part, "part_name": NAMES[part], "effect": EFFECTS[part][1] + SimWorld.Design13.broken_words(unit, part)})


static func _set_speed(unit: Dictionary) -> void:
	var state := condition(unit, "drive")
	if DRIVE.has(state):
		unit[SPEED_KEY] = DRIVE[state]
	else:
		unit.erase(SPEED_KEY)


## Damage: what a hit is multiplied by.
static func armour(unit: Dictionary) -> float:
	return float(ARMOUR.get(condition(unit, "armour"), 1.0)) * (SimWorld.Design13.bare(unit) if unit.has("design13") else 1.0)   # slice 7: Ram Prow


# ---------------------------------------------------------------- what still works
## Understrike11._borer_support and _parked_support: this parked borer no longer gives that benefit.
static func lost(unit: Dictionary, benefit: String) -> bool:
	if not unit.has(KEY):
		return false
	if benefit in DIGS:
		return broken(unit, "cutter") or broken(unit, "power")
	if benefit in HEARS:
		return broken(unit, "sensors") or broken(unit, "power")
	return benefit == "raid_guns" and gun_dead(unit)


## Understrike11 works: why the floor lacks a benefit: the machine that gives it is out of order, else `none`.
static func support_error(floor: Dictionary, benefit: String, none: String) -> String:
	for unit in floor.get("vehicles", []):
		if int(Content.unit(String(unit.def)).get("understrike_support", {}).get(benefit, 0)) > 0 and lost(unit, benefit):
			return bore_error(unit, benefit in HEARS)
	return none


## Status.can_fire.
static func gun_dead(unit: Dictionary) -> bool:
	return broken(unit, "weapon") or broken(unit, "power")


## Transport.can_carry: "" while soldiers can board it.
static func bay_error(unit: Dictionary) -> String:
	return "%s: its troop bay is broken. Repair it in a Vehicle Workshop first." % name_of(unit) if broken(unit, "bay") else ""


## "" while this borer can bore, else what is broken. `site`: it must also read the ground above (a Phantom's chosen exit).
static func bore_error(unit: Dictionary, site := false) -> String:
	for part in ["cutter", "power"] + (["sensors"] if site else []):
		if broken(unit, part):
			return "%s: its %s %s broken. Repair it in a Vehicle Workshop first." % [name_of(unit), NAMES[part], "are" if part == "sensors" else "is"]
	return ""


## Links13: the same for the borer an order names.
static func job_error(entrance: Dictionary, vehicle_id: int) -> String:
	var unit := Floor11.find_unit(entrance, vehicle_id)
	return "" if unit.is_empty() else bore_error(unit)


## Understrike11 "understrike_bore_exit": the borer named, or, for a chosen spot, every borer that could pick one, is out of order.
static func exit_error(floor: Dictionary, cmd: Dictionary) -> String:
	var why := ""
	for unit in floor.get("vehicles", []):
		var named := int(cmd.get("vehicle_id", -1))
		if named >= 0 and int(unit.id) != named or named < 0 and not (cmd.has("cell") and bool(Content.unit(String(unit.def)).get("understrike_bore_site", false))):
			continue
		var err := bore_error(unit, cmd.has("cell"))
		if err == "":
			return ""
		why = why if why != "" else err
	return why


## Links13._job_check: "" while the borer at the face can work, else why its job waits. A part that broke at the face stops the job until a workshop on this
## floor has the cutter head and the power pack at full speed again; where none works on it, it goes on as soon as it can bore at all.
static func stop(w: SimWorld, entrance: Dictionary, floor: Dictionary, unit: Dictionary) -> String:
	if not unit.has(KEY):
		return ""
	var why := bore_error(unit)
	if why != "":
		unit[KEY].wait = true
	elif waits(unit):
		if rate(unit) < 100 and U.repair_why(w, entrance, floor, unit) == "":
			return "%s is being repaired in the Vehicle Workshop." % name_of(unit)
		unit[KEY].erase("wait")
	return why


static func waits(unit: Dictionary) -> bool:
	return unit.has(KEY) and unit[KEY].has("wait")


## Percent of its boring speed.
static func rate(unit: Dictionary) -> int:
	return WORN_RATE if unit.has(KEY) and ["cutter", "power"].any(func(part): return _lost(unit, part) > WORN) else 100


# ---------------------------------------------------------------- repair
## FullFloor13 and the workshops: hull or parts want repair.
static func hurt(unit: Dictionary) -> bool:
	return float(unit.get("hp", 0.0)) < float(unit.get("max_hp", 0.0)) or unit.has(KEY)


## The part a workshop works on now ("" when all are whole).
static func next_part(unit: Dictionary) -> String:
	if not unit.has(KEY):
		return ""
	var first := String(unit[KEY].get("first", ""))
	if first != "" and _lost(unit, first) > 0:
		return first
	if unit[KEY].has("now"):   # what is begun is finished
		return String(unit[KEY].now)
	for part in ORDER:
		if broken(unit, part):
			return part
	for part in ORDER:
		if _lost(unit, part) > 0:
			return part
	return ""


## A workshop gave the hull `heal` points: the same work goes into one part, at the rate damage came off it.
static func repair(unit: Dictionary, heal: float) -> void:
	if not unit.has(KEY):
		return
	var part := next_part(unit)
	var rec: Dictionary = unit[KEY]
	if part != "":
		rec.lost[part] = _lost(unit, part) - maxi(1, int(round(heal * WHOLE * SHARE / maxf(1.0, float(unit.max_hp)))))
		rec.now = part
		if int(rec.lost[part]) <= 0:
			rec.erase("now")
			rec.lost.erase(part)
			if String(rec.get("first", "")) == part:
				rec.erase("first")
	if rec.lost.is_empty():
		unit.erase(KEY)
	_set_speed(unit)


# ---------------------------------------------------------------- the order: which part first
## {unit, entrance}: a borer of side fid on the surface (entrance {}) or parked in one of its bunkers; {} for anything else.
static func find(w: SimWorld, fid: int, vehicle_id: int) -> Dictionary:
	var unit: Dictionary = w.entities.get(vehicle_id, {})
	if not unit.is_empty():
		return {"unit": unit, "entrance": {}} if String(unit.get("kind", "")) == "unit" and int(unit.owner) == fid and U.is_borer(String(unit.def)) else {}
	for row in SimWorld.Network13.bunker_list(w, fid):
		var entrance: Dictionary = w.entities[int(row.id)]
		for floor in entrance.understrike_floors:
			for parked in floor.get("vehicles", []):
				if int(parked.id) == vehicle_id:
					return {"unit": parked, "entrance": entrance} if U.is_borer(String(parked.def)) and int(parked.owner) == fid else {}
	return {}


## What every borer order is refused for, before its own reasons.
static func common_error(w: SimWorld, cmd: Dictionary) -> String:
	if not on(w):
		return NOT_ON
	for field in ["issuer", "vehicle_id"]:
		if not typeof(cmd.get(field)) in [TYPE_INT, TYPE_FLOAT]:
			return NOT_VALID
	var fid := int(cmd.issuer)
	if not w.factions.has(fid) or not bool(w.factions[fid].alive):
		return "Your side has been defeated."
	if String(w.factions[fid].faction_def) != "human_a":
		return MODERN_ONLY
	return "" if not find(w, fid, int(cmd.vehicle_id)).is_empty() else NO_BORER


static func first_error(unit: Dictionary, parked: bool, part: String) -> String:
	if not unit.has(KEY):
		return "%s has no damaged part." % name_of(unit)
	if not parts_of(String(unit.def)).has(part):
		return "%s has no %s." % [name_of(unit), NAMES.get(part, "such part")]
	if _lost(unit, part) <= 0:
		return "Its %s %s whole." % [NAMES[part], "are" if part == "sensors" else "is"]
	if not parked:
		return "It is on the surface: bring it to a Vehicle Workshop first."
	if String(unit[KEY].get("first", "")) == part:
		return "The workshop already does this part first."
	return ""


## borer13_repair {vehicle_id, part}
static func validate_command(w: SimWorld, cmd: Dictionary) -> String:
	var err := common_error(w, cmd)
	if err != "":
		return err
	if typeof(cmd.get("part")) != TYPE_STRING:
		return NOT_VALID
	var at := find(w, int(cmd.issuer), int(cmd.vehicle_id))
	return first_error(at.unit, not at.entrance.is_empty(), String(cmd.part))


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	if validate_command(w, cmd) != "":
		return
	var unit: Dictionary = find(w, int(cmd.issuer), int(cmd.vehicle_id)).unit
	unit[KEY].first = String(cmd.part)
	w.emit("Borer13RepairFirst", {"owners": [int(unit.owner)], "unit_id": int(unit.id), "part": String(cmd.part)})


# ---------------------------------------------------------------- for the screen (read only)
## A borer's card: [{part, name, percent, state, effect, next, error}] in ORDER, [] for any other unit or with the rule off. `effect`: what the damage does
## ("" while whole or scratched). `next`: a workshop does this one now, or as soon as `hold` ("" = nothing) is over. `error`: why "repair this first" is refused ("" = the order can be given).
static func card(w: SimWorld, unit: Dictionary) -> Array:
	if not on(w) or not U.is_borer(String(unit.get("def", ""))):
		return []
	var parked := not w.entities.has(int(unit.id))
	var now := next_part(unit)
	var hold: String = SimWorld.Network13.Signature13.repair_hold(w, unit)
	return parts_of(String(unit.def)).map(func(part):
		var state := condition(unit, part)
		return {"part": part, "name": String(NAMES[part]).capitalize(), "percent": percent(unit, part), "state": state,
			"effect": EFFECTS[part][0 if state == "worn" else 1] + (SimWorld.Design13.broken_words(unit, part) if state == "broken" else "") if state in ["worn", "broken"] else "", "next": part == now, "hold": hold if part == now else "", "error": first_error(unit, parked, part)})
