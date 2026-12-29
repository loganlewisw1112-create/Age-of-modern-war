extends RefCounted
## G13 slice 7 VEH-01: vehicle designs (rule cfg.design13). A design is a base vehicle and at most one package for each of its places. The definition of the
## unit never changes: a fitted vehicle carries its own copy of its packages (unit.design13), and only that copy counts. Changing or deleting the saved design
## changes no vehicle. Numbers: content13_s7.gd (CS7). Contract: CONTRACTS_S7.
##   sys_state.design13 {ver, next, n_sight, n_kit, sides {fid {did {id, name, base, packs {slot: pid}, v}}}}   only when cfg.design13
##     n_sight, n_kit: vehicles with a mast / a repair kit. Never too low (a loss below ground is not counted off): they only say when to look.
##   unit.design13 {id, name, packs {slot: pid}, paid {credits, salvage, ore}, (kit: rest {t, at})}   no key = a standard vehicle
##   unit.d13mv    speed factor, beside b13mv (Morale); absent = 1
## Effects reach the simulation through G6Hooks (damage, accuracy, sight), Morale (speed), Signature13 (noise) and, for blows that do not pass Combat (bombs,
## slice 5's aircraft, strikes), through hit(). A side that is not Modern Human gets the plain vehicle.
## Hidden: designs are shown to their own side only; of an enemy vehicle one knows what one sees (seen()).

const CS7 = preload("res://sim/systems/content13_s7.gd")
const Content13 = preload("res://sim/systems/content13.gd")
const Damage = preload("res://sim/systems/damage.gd")
const HotState = preload("res://sim/hot_state.gd")

const KEY := "design13"
const UNIT := "design13"
const SPEED := "d13mv"
const HUMAN_A := "human_a"
const Q := 1.0 / 1024.0
const PRICE_KEYS := ["credits", "salvage", "ore"]
const NAME_WORDS := "Give the design a name of 1 to 24 letters."
const GONE := "That design is gone."
const IMPORT_VER := 1


# ================================================================ state
## Network13.setup, once at the start of a match.
static func setup(w: SimWorld) -> void:
	if bool(w.cfg.get("design13", false)) and w.sys_state.has("network13"):
		w.sys_state[KEY] = {"ver": 1, "next": 1, "n_sight": 0, "n_kit": 0, "sides": {}}


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


static func plays(w: SimWorld, fid: int) -> bool:
	return on(w) and String(w.factions.get(fid, {}).get("faction_def", "")) == HUMAN_A


static func _sorted(d: Dictionary) -> Array:
	var ids := d.keys()
	ids.sort()
	return ids


## Side fid's saved designs {did: design}; {} when it has none. Read only.
static func designs(w: SimWorld, fid: int) -> Dictionary:
	return w.sys_state[KEY].sides.get(fid, {}) if on(w) else {}


## A copy of one saved design of side fid, or {}.
static func design(w: SimWorld, fid: int, did: int) -> Dictionary:
	return (designs(w, fid).get(did, {}) as Dictionary).duplicate(true)


# ================================================================ what may be fitted
## Every base there is in this game's content, in table order.
static func bases() -> Array:
	return CS7.HULLS.keys().filter(func(b): return not Content.unit(b).is_empty())


static func _name(base: String) -> String:
	return String(Content.unit(base).get("name", base))


## "" when side fid may put these packages on this base now, else the reason. {} (standard) is always legal. Every way in asks this: save, build, refit,
## import, editor, practice.
static func legal(w: SimWorld, fid: int, base: String, packs: Dictionary) -> String:
	if not on(w):
		return "Vehicle designs are not on in this match."
	if not plays(w, fid):
		return "Only Modern Human sides can design vehicles."
	var err := table_error(base, packs)
	if err != "":
		return err
	for slot in packs:
		var rule := String(CS7.pack(String(packs[slot])).get("rule", ""))
		if rule != "" and not w.sys_state.has(rule):
			return "%s has no use in this match: nobody listens for borers." % CS7.pack(String(packs[slot])).name
	return ""


## The part of legal() that needs no match: hull, places and packages by the tables.
static func table_error(base: String, packs: Dictionary) -> String:
	if not CS7.HULLS.has(base) or Content.unit(base).is_empty():
		return "This vehicle cannot take packages."
	var slots := CS7.slots_of(base)
	var keys := packs.keys()
	keys.sort()   # the same reason whatever the order of the dictionary
	for slot in keys:
		if not slots.has(slot):
			return "The %s has no %s place." % [_name(base), CS7.SLOT_NAMES.get(slot, slot)]
	for slot in keys:
		if CS7.pack(String(packs[slot])).is_empty():
			return "Unknown package."
	for slot in keys:
		if not fits(base, slot, String(packs[slot])):
			return "The %s does not fit the %s." % [CS7.pack(String(packs[slot])).name, _name(base)]
	return ""


static func fits(base: String, slot: String, pid: String) -> bool:
	if CS7.slot_of(pid) != slot or not CS7.slots_of(base).has(slot):
		return false
	if CS7.BRANCHES.has(pid):
		return String(CS7.BRANCHES[pid].base) == base
	var row: Dictionary = CS7.PACKS[pid]
	if row.has("only") and not (row.only as Array).has(CS7.HULLS[base]):
		return false
	return not bool(row.get("armed", false)) or String(Content.unit(base).get("weapon", "")) != ""


## The packages a base can take in this match: {slot: [pid]}, in table order.
static func offered(w: SimWorld, fid: int, base: String) -> Dictionary:
	var out := {}
	for slot in CS7.slots_of(base):
		out[slot] = (CS7.PACKS.keys() + CS7.BRANCHES.keys()).filter(func(pid): return legal(w, fid, base, {slot: pid}) == "")
	return out


## Own copy in the fixed order of places, so equal packages are equal in the save too.
static func tidy(packs: Dictionary) -> Dictionary:
	var out := {}
	for slot in CS7.SLOT_ORDER:
		if packs.has(slot):
			out[slot] = String(packs[slot])
	return out


## "" or why this is no name for a design of side fid (`but`: the design that is being changed).
static func name_error(w: SimWorld, fid: int, name: String, but := -1) -> String:
	if not plain_name(name):
		return NAME_WORDS
	var mine := designs(w, fid)
	for did in mine:
		if int(did) != but and String(mine[did].name).to_lower() == name.strip_edges().to_lower():
			return "You already have a design with that name."
	return ""


## 1 to 24 characters one can see, without the blanks around it. Blueprints and companies use the same rule.
static func plain_name(name: String) -> bool:
	var s := name.strip_edges()
	if s.is_empty() or s.length() > CS7.NAME_MAX:
		return false
	for i in s.length():
		var c := s.unicode_at(i)
		if c < 32 or (c >= 127 and c < 160) or c == 0xAD or (c >= 0x200B and c <= 0x200F) or (c >= 0x2028 and c <= 0x202E) or (c >= 0x2060 and c <= 0x206F) or c == 0xFEFF:
			return false   # control characters, and those that hide or turn the text around
	return true


# ================================================================ price and time
## The recipe that builds this base ("" when it cannot be built: it can still be refitted).
static func recipe_of(base: String) -> String:
	var p := Content.production(base)
	return base if (p.get("spawns", []) as Array) == [base] else ""


## {credits, salvage, ore} of one package on this base.
static func pack_price(base: String, pid: String) -> Dictionary:
	if CS7.BRANCHES.has(pid):
		var cost: Dictionary = Content.production(base).get("cost", {})
		return {"credits": _tens(int(cost.get("credits", 0)) * CS7.BRANCH_PRICE), "salvage": 0, "ore": _tens(int(cost.get("ore", 0)) * CS7.BRANCH_PRICE)}
	return (CS7.PACKS.get(pid, {}).get("price", {"credits": 0, "salvage": 0, "ore": 0}) as Dictionary).duplicate()


static func _tens(percents: int) -> int:
	return (percents + 500) / 1000 * 10


static func pack_ticks(base: String, pid: String) -> int:
	if CS7.BRANCHES.has(pid):
		return int(Content.production(base).get("train_time", 0)) * SimWorld.TICK_RATE * CS7.BRANCH_TICKS / 100
	return int(CS7.PACKS.get(pid, {}).get("ticks", 0))


## What these packages cost on this base, without the vehicle: {credits, salvage, ore}.
static func price(base: String, packs: Dictionary) -> Dictionary:
	var out := {"credits": 0, "salvage": 0, "ore": 0}
	for slot in packs:
		var row := pack_price(base, String(packs[slot]))
		for k in PRICE_KEYS:
			out[k] = int(out[k]) + int(row[k])
	return out


## Ticks of work to fit them in a Workshop.
static func ticks(base: String, packs: Dictionary) -> int:
	var n := 0
	for slot in packs:
		n += pack_ticks(base, String(packs[slot]))
	return n


# ================================================================ fitting
## Puts `packs` on a vehicle ({} = back to standard: every key goes). The unit gets its own copies. `paid`: what they cost, for refunds and the card.
static func fit(w: SimWorld, unit: Dictionary, packs: Dictionary, name: String, did: int, paid: Dictionary) -> void:
	var old := packs_of(unit)
	var new := tidy(packs)
	_count(w, old, -1)
	_count(w, new, 1)
	if new.is_empty():
		unit.erase(UNIT)
	else:
		var sum := {}
		for k in PRICE_KEYS:
			sum[k] = int(paid.get(k, 0))
		unit[UNIT] = {"id": did, "name": name, "packs": new, "paid": sum}
	var from := hp_percent(old)
	var to := hp_percent(new)
	if from != to:   # from what it has now, so what else has raised its strength stays
		unit.max_hp = snappedf(float(unit.max_hp) * to / from, Q)
		unit.hp = snappedf(float(unit.hp) * to / from, Q)
	var speed := speed_percents(new)
	if speed == 10000:
		unit.erase(SPEED)
	else:
		unit[SPEED] = speed / 10000.0
	w.cache.erase("g6_hooks_mask")   # the SIGHT bit follows n_sight at once
	HotState.touch(w, int(unit.id))


static func _count(w: SimWorld, packs: Dictionary, by: int) -> void:
	var st: Dictionary = w.sys_state[KEY]
	if packs.get("top", "") == "mast":
		st.n_sight = maxi(int(st.n_sight) + by, 0)
	if packs.get("systems", "") == "field_kit":
		st.n_kit = maxi(int(st.n_kit) + by, 0)


## G6Hooks.on_destroyed: a vehicle lost on the map.
static func on_destroyed(w: SimWorld, unit: Dictionary) -> void:
	if on(w):
		_count(w, packs_of(unit), -1)


## The packages a vehicle carries {slot: pid}; {} for a standard one. Read only.
static func packs_of(unit: Dictionary) -> Dictionary:
	return unit[UNIT].packs if unit.has(UNIT) else {}


## True when this vehicle's packages work: the rule is on and its side is Modern Human.
static func active(w: SimWorld, unit: Dictionary) -> bool:
	return unit.has(UNIT) and plays(w, int(unit.get("owner", -1)))


# ================================================================ effects
## Speed of these packages in hundredths of a percent, 10000 = as before.
static func speed_percents(packs: Dictionary) -> int:
	var springs: bool = packs.get("drive", "") == "springs"
	var n := 100
	var d := 1
	for slot in packs:
		var p := int(CS7.pack(String(packs[slot])).get("speed", 100))
		if springs and p < 100:
			continue
		n *= p
		d *= 100
	return (n * 200 + d) / (2 * d)   # rounded once, at the end


## Morale, for a unit with d13mv.
static func speed_mult(w: SimWorld, unit: Dictionary) -> float:
	return float(unit[SPEED]) if active(w, unit) else 1.0


static func hp_percent(packs: Dictionary) -> int:
	var row: Dictionary = CS7.BRANCHES.get(packs.get("branch", ""), {})
	return int(row.to) if row.get("how", "") == "hp" else 100


## True when a mast can be on the map (Fog, G6Hooks.active).
static func sees(w: SimWorld) -> bool:
	return w.sys_state.has(KEY) and int(w.sys_state[KEY].n_sight) > 0


static func sight_bonus(w: SimWorld, unit: Dictionary) -> float:
	if not active(w, unit):
		return 0.0
	return float(CS7.pack(String(packs_of(unit).get("top", ""))).get("sight", 0))


## A weapon a slat cage stops: guided, or a rocket.
static func is_rocket(s: Dictionary) -> bool:
	return bool(s.get("guided", false)) or CS7.ROCKETS.has(String(s.get("weapon", "")))


static func _flies(src: Dictionary) -> bool:
	var d := Content.unit(String(src.get("def", "")))
	return bool(d.get("is_air", false)) or String(d.get("move_class", "")).begins_with("air")


## What is left of a blow from src with weapon s on this vehicle, by its own packages alone.
static func own_mult(w: SimWorld, src: Dictionary, s: Dictionary, t: Dictionary) -> float:
	if not active(w, t):
		return 1.0
	var n := 1
	var d := 1
	var packs := packs_of(t)
	for slot in packs:
		var row := CS7.pack(String(packs[slot]))
		for effect in ["taken", "guided", "air", "front"]:
			if not row.has(effect) or (effect == "guided" and not is_rocket(s)) or (effect == "air" and not _flies(src)) \
					or (effect == "front" and Damage.hit_side(src.pos, t) != "front"):
				continue
			n *= int(row[effect])
			d *= 100
	return float(n) / float(d)


## The factor of a side-wide vehicle upgrade of G12 (depth12) on this vehicle, 1 without it. Combat multiplies it in itself.
static func _side(w: SimWorld, unit: Dictionary, upgrade: String, field: String) -> float:
	var Depth12 = SimWorld.Depth12
	if not Depth12.on(w) or not Depth12.upgrades_of(w, int(unit.owner)).has(upgrade) or not Depth12.is_vehicle(unit):
		return 1.0
	return float(Depth12.upgrade_def(upgrade).get(field, 1.0))


## G6Hooks.damage_mult, for a target with design13. The better of the packages and the side's add-on armour counts, never both: Combat applies the side's.
static func damage_mult(w: SimWorld, src: Dictionary, s: Dictionary, t: Dictionary) -> float:
	if not active(w, t):
		return hp_percent(packs_of(t)) / 100.0   # in other hands a Ram Prow is only as strong as the plain borer
	var side := _side(w, t, "applique", "damage")
	return minf(own_mult(w, src, s, t), side) / side


## G6Hooks.accuracy_mult, for a shooter with design13. The better of its optics and the side's thermal sights counts.
static func accuracy_mult(w: SimWorld, src: Dictionary) -> float:
	if not active(w, src):
		return 1.0
	var own := int(CS7.pack(String(packs_of(src).get("systems", ""))).get("acc", 100)) / 100.0
	var side := _side(w, src, "thermals", "acc")
	return maxf(own, side) / side


## The weapon stats of a blow that does not pass Combat's factors (bombs, strikes, slice 5's aircraft), as this target feels it. The side's add-on armour does
## not count there in G12, so the packages stand alone.
static func hit(w: SimWorld, src: Dictionary, s: Dictionary, t: Dictionary) -> Dictionary:
	if not t.has(UNIT):
		return s
	return s.merged({"damage": float(s.damage) * own_mult(w, src, s, t)}, true)


## Signature13: hundredths of a tile this borer is heard at, `base` without Quiet Running.
static func reach(unit: Dictionary, base: int) -> int:
	var less := int(CS7.pack(String(packs_of(unit).get("drive", ""))).get("quiet", 0))
	return mini(base, maxi(base - less, CS7.QUIET_LEAST))


# ---------------------------------------------------------------- borer branches (VEH-03)
## What each branch raises: the parts it needs (borer_parts13; one of them broken takes the branch away until it is mended) and the words of its card.
## secs: a number of ticks, shown in seconds.
const BRANCH_FIELDS := {
	"survey_ticks": {"parts": ["sensors", "power"], "words": "a contact report lasts %s s longer instead of %s s", "secs": true},
	"raid_warning": {"parts": ["sensors", "power"], "words": "raids need %s s more to open instead of %s s", "secs": true},
	"bore_ticks": {"parts": ["cutter", "power"], "words": "bores an exit in %s s instead of %s s", "secs": true},
	"hard_rock_work": {"parts": ["cutter", "power"], "words": "%s extra steps of work on a floor in hard rock instead of %s"},
	"seats": {"parts": ["bay"], "words": "%s seats instead of %s"},
	"cooldown": {"parts": ["cutter", "power"], "words": "cools down for %s s after a bore instead of %s s", "secs": true},
	"raid_guns": {"parts": ["weapon", "power"], "words": "fights a raid like %s soldiers instead of %s"},
	"full_strength": {"parts": ["armour"], "words": "%s %% of its full strength instead of %s %%"},
	"shoring_discount": {"parts": ["cutter", "power"], "words": "shoring a fault costs %s %% less instead of %s %%"},
	"gallery_tile": {"parts": ["cutter", "power"], "words": "a tile of a vehicle gallery or link takes %s %% of the time instead of %s %%"},
	"exit_range": {"parts": ["sensors", "cutter", "power"], "words": "opens its exit up to %s tiles away instead of %s"},
	"lining_tile": {"parts": ["cutter", "power"], "words": "lining a tile of a link takes %s %% of the time instead of %s %%"},
}


## The branch this borer carries, whole or not: its row of CS7.BRANCHES, or {}.
static func branch_of(unit: Dictionary) -> Dictionary:
	return CS7.BRANCHES.get(packs_of(unit).get("branch", ""), {})


## The broken part that takes this borer's branch away now, or "".
static func branch_broken(unit: Dictionary) -> String:
	var row := branch_of(unit)
	if row.is_empty() or not unit.has("parts13"):
		return ""
	for part in BRANCH_FIELDS[row.field].parts:
		if SimWorld.Network13.BorerParts13.broken(unit, part):
			return part
	return ""


static func _branch(unit: Dictionary, how: String, field: String) -> Dictionary:
	var row := branch_of(unit)
	return row if row.get("how", "") == how and row.get("field", "") == field and branch_broken(unit) == "" else {}


## The benefit a borer gives its floor (understrike_support), `base` without the branch that raises it.
static func support(unit: Dictionary, benefit: String, base: int) -> int:
	return int(_branch(unit, "support", benefit).get("to", base))


## bore_ticks, cooldown, seats, exit_range of this borer.
static func value(unit: Dictionary, field: String, base: int) -> int:
	return int(_branch(unit, "value", field).get("to", base))


## Percent of the plain time this borer needs for a tile: field gallery_tile (vehicle galleries and links) or lining_tile.
static func tile_percent(unit: Dictionary, field: String) -> int:
	return int(_branch(unit, "tile", field).get("to", 100))


## Ticks of tile `n` (from 0) at `percent` of `base`: what is lost by rounding comes back with a later tile, so n tiles take base * n * percent / 100.
static func share(base: int, percent: int, n: int) -> int:
	return base * percent * (n + 1) / 100 - base * percent * n / 100


## Ticks of tile `n` of a link, gallery or lining that this borer works on (Second Shift, Continuous Liner).
static func tile_ticks(w: SimWorld, unit_id: int, base: int, n := 0) -> int:
	var unit := find_unit(w, unit_id)
	return maxi(share(base, int(branch_of(unit).to), n), 1) if branch_of(unit).get("how", "") == "tile" and branch_broken(unit) == "" else base


## What a blow on a borer with broken armour is multiplied by besides (BorerParts13.armour): the strength of a Ram Prow counts for nothing until it is mended.
static func bare(unit: Dictionary) -> float:
	return hp_percent(packs_of(unit)) / 100.0 if branch_broken(unit) == "armour" else 1.0


static func _shown(field: String, n: int) -> String:
	if not BRANCH_FIELDS[field].get("secs", false):
		return str(n)
	return str(n / SimWorld.TICK_RATE) if n % SimWorld.TICK_RATE == 0 else String.num(n * SimWorld.DT, 2)


## "Deep Echo: a contact report lasts 20 s longer instead of 10 s."
static func branch_words(pid: String) -> String:
	var row: Dictionary = CS7.BRANCHES.get(pid, {})
	return "" if row.is_empty() else "%s: %s" % [row.name, String(BRANCH_FIELDS[row.field].words) % [_shown(row.field, int(row.to)), _shown(row.field, int(row.from))]]


## " Its Deep Echo does not work until this is mended." when this part, broken, takes the branch away; else "". For BorerParts13's words.
static func broken_words(unit: Dictionary, part: String) -> String:
	var row := branch_of(unit)
	return "" if row.is_empty() or not (BRANCH_FIELDS[row.field].parts as Array).has(part) else " Its %s does not work until this is mended." % row.name


## The branch on an own borer's card: {id, name, words, field, from, to, now, why} or {}. `now` is the number in force, `why` what takes the branch away ("" = it works).
static func branch_card(w: SimWorld, unit: Dictionary) -> Dictionary:
	var row := branch_of(unit)
	if row.is_empty():
		return {}
	var pid := String(packs_of(unit).branch)
	var part := branch_broken(unit)
	var why := ""
	if not active(w, unit):
		why = "Only Modern Human sides can use it."
	elif part != "":
		var P = SimWorld.Network13.BorerParts13
		why = "%s: its %s %s broken. The %s does not work until a Vehicle Workshop has mended this." % [P.name_of(unit), P.NAMES[part], "are" if part == "sensors" else "is", row.name]
	return {"id": pid, "name": String(row.name), "words": branch_words(pid), "field": String(row.field), "from": int(row.from), "to": int(row.to),
		"now": int(row.to) if why == "" else int(row.from), "why": why}


## A vehicle on the map or on a bunker floor by its id, {} when it is neither.
static func find_unit(w: SimWorld, uid: int) -> Dictionary:
	if w.entities.has(uid):
		return w.entities[uid]
	for id in _sorted(w.sys_state.get("network13", {}).get("bunkers", {})):
		var unit: Dictionary = SimWorld.UnderstrikeFloor11.find_unit(w.entities.get(id, {}), uid)
		if not unit.is_empty():
			return unit
	return {}


# ---------------------------------------------------------------- size
## Metres (length, width, height) with its packages; Vector3.ZERO when the base was never measured (Content13.CARRY_MEASURED).
static func size_with(base: String, packs: Dictionary) -> Vector3:
	if not Content13.CARRY_MEASURED.has(base):
		return Vector3.ZERO
	var cm := Vector3i((Content13.CARRY_MEASURED[base] as Vector3) * 100.0 + Vector3(0.5, 0.5, 0.5))
	for slot in packs:
		var more: Array = CS7.pack(String(packs[slot])).get("size", [0, 0, 0])   # width, length, height
		cm += Vector3i(int(more[1]), int(more[0]), int(more[2]))
	return Vector3(cm) / 100.0


## True when a vehicle rides the freight carrier as it is now. Content13.fits_carrier knows only the definition.
static func fits_carrier(unit: Dictionary) -> bool:
	return base_fits_carrier(String(unit.def), packs_of(unit))


static func base_fits_carrier(base: String, packs: Dictionary) -> bool:
	if not Content13.fits_carrier(base):
		return false
	if packs.is_empty():
		return true
	var s := size_with(base, packs)
	var most := Content13.CARRY_LIMITS
	return s.y <= most.x and s.x <= most.y and s.z <= most.z


# ================================================================ the field repair kit
## Network13.tick, first of the slice.
static func tick(w: SimWorld) -> void:
	if int(w.sys_state[KEY].n_kit) == 0 or w.tick % int(CS7.KIT.every) != 0:
		return
	for unit in SimWorld.SimIndex.of(w, "unit"):   # ascending id
		if unit.has(UNIT) and packs_of(unit).get("systems", "") == "field_kit" and SimWorld.SimIndex.alive(w, unit) and active(w, unit):
			_mend(w, unit)


## Pays salvage as the repair order does (Repair._work_unit: a pool of bought thousandths, unit.repair_pool).
static func _mend(w: SimWorld, unit: Dictionary) -> void:
	var d: Dictionary = unit[UNIT]
	var at := Vector2i((Vector2(unit.pos) * 16.0).round())
	var upto := float(unit.max_hp) * int(CS7.KIT.upto) / 100.0
	if float(unit.hp) >= upto:
		d.erase("rest")
		return
	if bool(unit.get("moving", false)) or not d.has("rest") or d.rest.at != at:
		d.rest = {"t": w.tick, "at": at}
		return
	if w.tick - maxi(int(d.rest.t), int(unit.get("last_hit_tick", -100000))) < int(CS7.KIT.rest):
		return
	var rem := ceili((upto - float(unit.hp)) * 1000.0)
	var want := mini(roundi(float(unit.max_hp) * int(CS7.KIT.percent) * 10.0), rem)
	var pool := int(unit.get("repair_pool", 0))
	if pool < want:
		var most: int = SimWorld.Repair.CHUNK_M
		var chunk := mini(most, rem - pool)
		var cost := (int(Content.rules().get("repair", {}).get("salvage_per_100hp", 0)) * chunk + most - 1) / most
		if cost > 0 and not w.spend(int(unit.owner), {"salvage": cost}, "repair"):
			return   # nothing to pay with: it waits
		pool += chunk
	unit.repair_pool = pool - want
	unit.hp = snappedf(minf(upto, float(unit.hp) + want / 1000.0), Q)
	HotState.touch(w, int(unit.id))


# ================================================================ orders (Network13 has checked side and shape)
static func validate(w: SimWorld, cmd: Dictionary) -> String:
	var fid := int(cmd.issuer)
	var did := int(cmd.get("design_id", -1))
	if cmd.has("design_id") and not designs(w, fid).has(did):
		return GONE
	match String(cmd.type):
		"design13_save":
			if not plain_name(cmd.name):
				return NAME_WORDS
			var err := legal(w, fid, cmd.base, cmd.packs)
			if err != "":
				return err
			if (cmd.packs as Dictionary).is_empty():
				return "Choose at least one package."
			err = name_error(w, fid, cmd.name, did)
			if err != "":
				return err
			if did < 0 and designs(w, fid).size() >= CS7.DESIGNS_MAX:
				return "You can keep %d designs. Delete one first." % CS7.DESIGNS_MAX
			return ""
		"design13_rename":
			return name_error(w, fid, cmd.name, did)
		"design13_delete":
			return ""
	return "Unknown design order."


static func apply(w: SimWorld, cmd: Dictionary) -> void:
	var fid := int(cmd.issuer)
	var st: Dictionary = w.sys_state[KEY]
	var did := int(cmd.get("design_id", -1))
	match String(cmd.type):
		"design13_save":
			if did < 0:
				did = int(st.next)
				st.next = did + 1
			if not st.sides.has(fid):
				st.sides[fid] = {}
			var v := int(st.sides[fid].get(did, {}).get("v", 0)) + 1
			st.sides[fid][did] = {"id": did, "name": String(cmd.name).strip_edges(), "base": String(cmd.base), "packs": tidy(cmd.packs), "v": v}
			w.emit("Design13Saved", {"owners": [fid], "design_id": did, "name": st.sides[fid][did].name, "changed": v > 1})
		"design13_rename":
			var d: Dictionary = st.sides[fid][did]
			d.name = String(cmd.name).strip_edges()
			d.v = int(d.v) + 1
			w.emit("Design13Saved", {"owners": [fid], "design_id": did, "name": d.name, "changed": true})
		"design13_delete":
			var gone := String(st.sides[fid][did].name)
			st.sides[fid].erase(did)
			if st.sides[fid].is_empty():
				st.sides.erase(fid)
			w.emit("Design13Deleted", {"owners": [fid], "design_id": did, "name": gone})


## "" or why this data (a shared file of a later slice) cannot become designs: {ver 1, faction "human_a", designs [{name, base, packs}]}. A price, an id or
## anything else in it is refused: nothing comes in free. No screen calls it yet (G18).
static func import_error(data: Variant) -> String:
	if not data is Dictionary:
		return "This is not a design file."
	if typeof(data.get("ver")) != TYPE_INT or int(data.ver) != IMPORT_VER:
		return "This design file is of an unknown version."
	if not data.get("faction") is String or data.faction != HUMAN_A:
		return "Only Modern Human designs can be imported."
	var err := only_keys(data, ["ver", "faction", "designs"])
	if err != "":
		return err
	if not data.get("designs") is Array:
		return "This is not a design file."
	if data.designs.size() > CS7.DESIGNS_MAX:
		return "You can keep %d designs. Delete one first." % CS7.DESIGNS_MAX
	var names := {}
	for d in data.designs:
		if not d is Dictionary or not CS7.shape_error({"type": "design13_save", "name": d.get("name"), "base": d.get("base"), "packs": d.get("packs")}).is_empty():
			return "This is not a design file."
		err = only_keys(d, ["name", "base", "packs"])
		if err == "" and not plain_name(d.name):
			err = NAME_WORDS
		if err == "":
			err = table_error(d.base, d.packs)
		if err == "" and d.packs.is_empty():
			err = "Choose at least one package."
		if err == "" and names.has(d.name.strip_edges().to_lower()):
			err = "You already have a design with that name."
		if err != "":
			return err
		names[d.name.strip_edges().to_lower()] = true
	return ""


static func only_keys(d: Dictionary, known: Array) -> String:
	for k in d:
		if not known.has(k):
			return "This file has a part this game does not know: %s." % str(k).left(24)
	return ""


# ================================================================ reads for the screens (pure; {} or [] for a side that may not see)
## The Designs page: {designs: [{id, name, base, base_name, packs, words, price, ticks, error}], bases: [{base, name, group, slots, offered, recipe}], most}.
static func page(w: SimWorld, fid: int) -> Dictionary:
	if not plays(w, fid):
		return {}
	var out := {"designs": [], "bases": [], "most": CS7.DESIGNS_MAX}
	var mine := designs(w, fid)
	for did in _sorted(mine):
		var d: Dictionary = mine[did]
		out.designs.append({"id": int(did), "name": String(d.name), "base": String(d.base), "base_name": _name(d.base), "packs": d.packs.duplicate(),
			"words": pack_words(d.packs), "price": price(d.base, d.packs), "ticks": ticks(d.base, d.packs), "error": legal(w, fid, d.base, d.packs)})
	for base in bases():
		out.bases.append({"base": base, "name": _name(base), "group": String(CS7.HULLS[base]), "slots": CS7.slots_of(base), "offered": offered(w, fid, base),
			"recipe": recipe_of(base)})
	return out


## What a choice on the page would be: {price, ticks (of the packages), base_cost ({} = cannot be built, only refitted), lines, fits_carrier, reach (tiles a
## borer is heard at, -1 for others), error}.
static func preview(w: SimWorld, fid: int, base: String, packs: Dictionary) -> Dictionary:
	if not plays(w, fid):
		return {}
	var out := {"price": {}, "ticks": 0, "base_cost": {}, "lines": [], "fits_carrier": false, "reach": -1.0, "error": legal(w, fid, base, packs)}
	if out.error != "":
		return out
	out.price = price(base, packs)
	out.ticks = ticks(base, packs)
	if recipe_of(base) != "":
		out.base_cost = (Content.production(base).get("cost", {}) as Dictionary).duplicate()
	out.lines = effect_lines(base, packs)
	out.fits_carrier = base_fits_carrier(base, packs)
	var Signature13 = SimWorld.Network13.Signature13
	if CS7.HULLS[base] == "borer" and Signature13.on(w):
		out.reach = reach({UNIT: {"packs": packs}}, Signature13.reach(base, "normal")) / 100.0
	return out


## The effects in plain words, only what differs from the standard vehicle.
static func effect_lines(base: String, packs: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var def := Content.unit(base)
	var speed := speed_percents(packs)
	if speed != 10000:
		out.append("Speed %d %%" % roundi(speed / 100.0))
	for slot in CS7.SLOT_ORDER:
		var pid := String(packs.get(slot, ""))
		var row := CS7.pack(pid)
		if CS7.BRANCHES.has(pid):
			out.append(branch_words(pid))
			continue
		if row.has("taken"):
			out.append("Damage taken %d %%" % int(row.taken))
		if row.has("guided"):
			out.append("Damage from guided weapons and rockets %d %%" % int(row.guided))
		if row.has("air"):
			out.append("Damage from the air %d %%" % int(row.air))
		if row.has("front"):
			out.append("Damage from the front %d %%" % int(row.front))
		if row.has("sight"):
			out.append("Sight %d instead of %d tiles" % [int(def.get("sight", 0)) + int(row.sight), int(def.get("sight", 0))])
		if row.has("acc"):
			out.append("Accuracy %d %%" % int(row.acc))
		if row.has("springs"):
			out.append("Armour does not slow it down")
		if row.has("kit"):
			out.append("Repairs itself up to %d %% when it stands still for %d seconds; costs salvage" % [int(CS7.KIT.upto), int(CS7.KIT.rest) / SimWorld.TICK_RATE])
		if row.has("quiet"):
			out.append("Heard one tile less far")
	return out


static func pack_words(packs: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for slot in CS7.SLOT_ORDER:
		if packs.has(slot):
			out.append(String(CS7.pack(String(packs[slot])).name))
	return out


## The packages of an own vehicle by name, for its card. For a vehicle that may be somebody else's: seen().
static func words(unit: Dictionary) -> Array[String]:
	return pack_words(packs_of(unit))


## The packages side fid can know of on this vehicle: all on its own and its allies', only what is drawn on the hull on an enemy's.
static func seen(w: SimWorld, fid: int, unit: Dictionary) -> Dictionary:
	var out := {}
	var own: bool = int(unit.owner) == fid or w.is_ally(fid, int(unit.owner))
	var packs := packs_of(unit)
	for slot in packs:
		if own or CS7.is_seen(String(packs[slot])):
			out[slot] = String(packs[slot])
	return out


# ================================================================ checker (tests: callable every tick)
static func audit(w: SimWorld) -> Array[String]:
	var errors: Array[String] = []
	if not on(w):
		return errors
	var masts := 0
	var kits := 0
	for id in _sorted(w.entities):
		var e: Dictionary = w.entities[id]
		if not e.has(UNIT):
			if e.has(SPEED):
				errors.append("Unit %d has a design speed and no design." % int(id))
			continue
		var packs := packs_of(e)
		if packs.is_empty() or table_error(String(e.def), packs) != "":
			errors.append("Unit %d carries packages that do not fit: %s" % [int(id), table_error(String(e.def), packs)])
		if float(e.get(SPEED, 1.0)) != speed_percents(packs) / 10000.0:
			errors.append("Unit %d has the design speed %s." % [int(id), str(e.get(SPEED, 1.0))])
		masts += int(packs.get("top", "") == "mast")
		kits += int(packs.get("systems", "") == "field_kit")
	if int(w.sys_state[KEY].n_sight) < masts or int(w.sys_state[KEY].n_kit) < kits:
		errors.append("%d masts and %d kits on the map, counted %d and %d." % [masts, kits, int(w.sys_state[KEY].n_sight), int(w.sys_state[KEY].n_kit)])
	return errors
