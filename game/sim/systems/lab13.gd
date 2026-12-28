extends RefCounted
## G13 slice 6 main lab floor, add-on labs, projects, sample research, packages and sending (RES-01 to 03, DISC-02). CONTRACTS_S6 sections 2, 4, 8, 9.
## sys_state.lab13 exists only with finds13; with it absent every hook is one `has` check, or asks for a room type no other match has.
##   {ver, labs {bunker_id: L}, tiers {fid: package tier of the side}, tier_job {fid: {bunker, to, left, total, paid}}, sends {id: S},
##    done {fid: [finished slice 6 projects]}}
##   L {bunker, floor_id, owner, ready (the floor is finished), slot J | {}, pkg [{kind, left, total, paid}] (the first one is being made),
##    stock {kind: n}, samples [find_id] (in the cold store), addons [A]}
##   A {id, type, bay 0..3, phase "dig" | "fit" | "done", left, total, paid, slot J | {}, door "open" | "shut", held_by, held_since, damage 0..100, off}
##   J {project, branch, left, total, paid, pause (the reason it stands still, or ""), find_id (-1: no sample)}
##   S {id, owner, from, facility, kind, n, left}
## left / total: ticks for building and sending; work points for projects, packages and tiers (C6.LAB_POINTS a tick at full crew).
## A lab steps every C6.LAB_STEP ticks, each on its own tick (tick cost); orders and pages read the state of the floor itself, never the last step.
## A project id is a G12 research id, a slice 6 id (C6.projects) or "sample:<find_id>:<1 | 2>".
## The floor itself is an ordinary full floor (FullFloor13: dig, fit-out, room.full13 = "lab"); until then the lab does not exist (counts).
## floor.room.addons13 {type: {} | {cut13}} is what staff and power see of the add-ons that run (job_rows, load_rows); this file keeps it (_mirror).
## SECRECY: a sample's project shows what the eye sees of the find (C6.KINDS look), never kind, name or origin.

const U = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Works = preload("res://sim/systems/understrike_works11.gd")
const FloorTypes13 = preload("res://sim/systems/floor_types13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const Xeno = preload("res://sim/xeno12.gd")
const PData = preload("res://sim/systems/progression_data.gd")
const C6 = preload("res://sim/systems/content13_s6.gd")

const KEY := "lab13"
const COMMANDS := ["lab13_build", "lab13_addon", "lab13_research", "lab13_cancel", "lab13_package", "lab13_tier", "lab13_send", "lab13_switch"]
const TYPE := "lab"
const MAIN := "main"
const NOT_VALID := "This order is not valid."
const NO_LAB := "Build the main lab first."
const NO_SLOT := "Select a lab."
const BUILDING := "This lab is still being built."
const SECURE := "Secure this sector first."
const NO_CREW := "Nobody is at the posts yet."
const NO_SAMPLE := "Take a sample first."


static func setup(w: SimWorld) -> void:
	if w.sys_state.has("finds13"):
		w.sys_state[KEY] = {"ver": 1, "labs": {}, "tiers": {}, "tier_job": {}, "sends": {}, "done": {}}


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


static func _sorted(d: Dictionary) -> Array:
	var ids := d.keys()
	ids.sort()
	return ids


# ---------------------------------------------------------------- what the other slice 3 files ask (no match, no state: the floor alone)
## False for a lab floor that is being dug or fitted out, or is switched off: it asks for nobody and draws nothing. True for every other room.
static func counts(room: Dictionary) -> bool:
	return String(room.get("type", "")) != TYPE or (String(room.get("full13", "")) == TYPE and not bool(room.get("off13", false)))


static func _addon_types(floor: Dictionary) -> Array:
	var room: Dictionary = floor.get("room", {})
	return (room.addons13 as Dictionary).keys() if room.has("addons13") and counts(room) else []


static func _s6_wings(floor: Dictionary, table: Dictionary) -> Array:
	return (floor.get("works", []) as Array).filter(func(k): return String(k.get("kind", "")) == "wing" and table.has(String(k.template)) \
		and String(k.get("state", "")) == "done" and bool(k.get("enabled", true)))


## People13.jobs_for, Day13: the posts of the add-on labs and slice 6 wings of a floor in working order: [[job, workers]].
static func job_rows(floor: Dictionary) -> Array:
	var out: Array = []
	for type in _addon_types(floor):
		out.append_array(C6.POSTS[type])
	for work in _s6_wings(floor, C6.POSTS):
		out.append_array(C6.POSTS[String(work.template)])
	return out


## Power13.consumers: what they draw: [[class, units, name, the record that gets cut13]].
static func load_rows(floor: Dictionary) -> Array:
	var out: Array = []
	if not U.sector_operational(floor):
		return out
	for type in _addon_types(floor):
		out.append([C6.LOADS[type][0], C6.LOADS[type][1], type, floor.room.addons13[type]])
	for work in _s6_wings(floor, C6.LOADS):
		out.append([C6.LOADS[String(work.template)][0], C6.LOADS[String(work.template)][1], String(work.template) + " wing", work])
	return out


# ---------------------------------------------------------------- effects of slice 6 projects
## Percent a side has gained from its finished slice 6 projects: "survey_faster", "heat_more", "refine_faster" (Refine13), "labs_faster".
static func effect(w: SimWorld, fid: int, what: String) -> int:
	var n := 0
	for id in w.sys_state[KEY].done.get(fid, []) if on(w) else []:
		if String(C6.projects()[id].effect) == what:
			n += int(C6.projects()[id].value)
	return n


static func survey_ticks(w: SimWorld, fid: int) -> int:
	return C6.SURVEY_TICKS * (100 - effect(w, fid, "survey_faster")) / 100


## Power13.sources: grid units from opened hot ground.
static func heat(w: SimWorld, entrance: Dictionary) -> int:
	return SimWorld.Finds13.heat(w, entrance) * (100 + effect(w, int(entrance.owner), "heat_more")) / 100 if on(w) else 0


# ---------------------------------------------------------------- the lab of a bunker
## The lab record a side can give orders about in its bunker, or {}. A lab that is being built or lost counts as none.
static func _lab(w: SimWorld, entrance: Dictionary) -> Dictionary:
	var L: Dictionary = w.sys_state[KEY].labs.get(int(entrance.id), {}) if on(w) else {}
	return L if not L.is_empty() and bool(L.ready) and int(L.owner) == int(entrance.owner) and _room(entrance, L).get("full13", "") == TYPE else {}


static func _floor(entrance: Dictionary, L: Dictionary) -> Dictionary:
	return U._floor(entrance, int(L.floor_id))


static func _room(entrance: Dictionary, L: Dictionary) -> Dictionary:
	return _floor(entrance, L).get("room", {})


static func _addon(L: Dictionary, slot: String) -> Dictionary:
	for A in L.addons:
		if str(int(A.id)) == slot:
			return A
	return {}


## The research slot of a lab: the main lab's or an add-on's, {} when it is empty or there is none.
static func _slot(L: Dictionary, slot: String) -> Dictionary:
	return L.slot if slot == MAIN else _addon(L, slot).get("slot", {})


static func _set_slot(L: Dictionary, slot: String, job: Dictionary) -> void:
	if slot == MAIN:
		L.slot = job
	else:
		_addon(L, slot).slot = job


static func _slots(L: Dictionary) -> Array:
	return [MAIN] + (L.addons as Array).map(func(A): return str(int(A.id)))


static func _secure(floor: Dictionary) -> bool:
	return not floor.is_empty() and U.sector_operational(floor) and not floor.has("raid")


## "" or why the whole lab floor stands still: people alone (_crew) do not count here, an add-on has its own.
static func _down(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> String:
	var room: Dictionary = floor.get("room", {})
	if String(room.get("full13", "")) != TYPE:
		return "The main lab is not finished."
	if floor.has("raid") or floor.has("occupied_by"):
		return "Raiders are on this floor."
	if not U.sector_operational(floor):
		return "Crews are repairing this floor."
	if bool(room.get("off13", false)):
		return "The main lab is off."
	if not U.bunker_has_power(w, entrance) or room.has("cut13"):
		return "No power for the main lab."
	return ""


## "" or why this add-on stands still.
static func _addon_down(floor: Dictionary, A: Dictionary, down: String) -> String:
	if String(A.phase) != "done":
		return BUILDING
	if int(A.held_by) >= 0:
		return "Raiders hold this lab."
	if down != "":
		return down
	if bool(A.off):
		return "This lab is off."
	return "No power for this lab." if (floor.room.get("addons13", {}).get(String(A.type), {}) as Dictionary).has("cut13") else ""


## {filled, crew} of the posts of the main lab or an add-on type. Each has a job of its own, and a bunker one lab of a type.
static func _crew(w: SimWorld, bunker: int, type: String) -> Dictionary:
	var row: Array = C6.POSTS[type][0]
	var crew := int(row[1]) * (SimWorld.People13.C3.FULL_JOB_MULT if type == TYPE else 1)
	var people: Dictionary = w.sys_state.get("people13", {}).get(bunker, {})
	return {"filled": mini(crew, (people.get("cohorts", {}).get(Xeno.cohort("adult", String(row[0])), []) as Array).size()), "crew": crew}


## Work points a step: the share of the posts that is filled, and a quarter more after the long tests.
static func _points(w: SimWorld, fid: int, crew: Dictionary) -> int:
	return C6.LAB_POINTS * C6.LAB_STEP * int(crew.filled) * (100 + effect(w, fid, "labs_faster")) / int(crew.crew) / 100


# ---------------------------------------------------------------- projects
static func _whole_id(text: String) -> int:
	return int(text) if text.is_valid_int() and str(int(text)) == text else -1


## What a project is, for side fid: {id, name, desc, branch, cost, ticks, find_id, level}; {} when there is no such thing for this side.
static func _project(w: SimWorld, fid: int, id: String) -> Dictionary:
	if id.begins_with("sample:"):
		var parts := id.split(":")
		var find: Dictionary = w.sys_state.finds13.finds.get(_whole_id(parts[1]), {}) if parts.size() == 3 else {}
		if find.is_empty() or not find.known.has(fid) or not parts[2] in ["1", "2"]:
			return {}
		var level := int(parts[2])
		var known: bool = level == 2 and not C6.rare(String(find.kind)) and SimWorld.Finds13._supports(w, fid, String(find.kind))
		var test: Dictionary = C6.SAMPLE_TESTS["first" if level == 1 else "known" if known else "full"]
		return {"id": id, "name": "%s: %s" % ["First test" if level == 1 else "Full study", String(C6.KINDS[find.kind].look)],
			"desc": "Says what this may be." if level == 1 else "Says for certain what this is.", "branch": "geology", "cost": test.cost,
			"ticks": int(test.ticks), "find_id": int(find.id), "level": level}
	if C6.projects().has(id):
		var row: Dictionary = C6.projects()[id]
		return {"id": id, "name": String(row.name), "desc": String(row.desc), "branch": String(row.branch), "cost": C6.whole(row.cost),
			"ticks": roundi(float(row.time) * SimWorld.TICK_RATE), "find_id": -1, "level": 0}
	var p := PData.project(id) if not id.begins_with("_") else {}
	if p.is_empty():
		return {}
	return {"id": id, "name": PData.project_name(id, String(w.factions[fid].faction_def)), "desc": String(p.get("desc", "")), "branch": MAIN,
		"cost": C6.whole(p.get("cost", {})), "ticks": roundi(float(p.get("time", 1)) * SimWorld.TICK_RATE), "find_id": -1, "level": 0}


static func _is_done(w: SimWorld, fid: int, p: Dictionary) -> bool:
	if int(p.find_id) >= 0:
		return int(w.sys_state.finds13.finds[int(p.find_id)].identity.get(fid, 0)) >= int(p.level)
	return (w.factions[fid].research.done as Array).has(p.id) or (w.sys_state[KEY].done.get(fid, []) as Array).has(p.id)


## True while this side researches `project` in any lab floor or add-on.
static func running(w: SimWorld, fid: int, project: String) -> bool:
	if not on(w):
		return false
	var labs: Dictionary = w.sys_state[KEY].labs
	for id in labs:   # yes or no: the order does not matter
		if int(labs[id].owner) == fid and _slots(labs[id]).any(func(s): return String(_slot(labs[id], s).get("project", "")) == project):
			return true
	return false


## The bunker a side's stored sample lies in: the lab whose cold store has it, else the bunker that took it.
static func _sample_at(w: SimWorld, fid: int, find: Dictionary) -> int:
	var labs: Dictionary = w.sys_state[KEY].labs
	for id in _sorted(labs):
		if int(labs[id].owner) == fid and (labs[id].samples as Array).has(int(find.id)):
			return int(id)
	return int(find.bunker)


## "" or why the sample of this test cannot be worked on in this bunker.
static func _sample_error(w: SimWorld, fid: int, entrance: Dictionary, p: Dictionary) -> String:
	var find: Dictionary = w.sys_state.finds13.finds[int(p.find_id)]
	if String(find.sample.get(fid, "")) != "stored":
		return NO_SAMPLE
	if int(p.level) == 2 and int(find.identity.get(fid, 0)) < 1:
		return "Run the first test on this sample first."
	var at := _sample_at(w, fid, find)
	if SimWorld.Network13.Freight13.route_cost(w, at, int(entrance.id)) < 0:
		return "The sample lies in %s: no open link leads here." % SimWorld.Network13.bunker_name(w, at)
	return ""


static func _pay_error(w: SimWorld, entrance: Dictionary, cost: Dictionary) -> String:
	var why := Stock13.can_spend_at(w, entrance, cost)
	return why if why != "" else SimWorld.Refine13.can_pay(w, entrance, cost)


# ---------------------------------------------------------------- orders (contract section 4)
## Network13.validate_command has made the common checks (side, bunker) and the type checks of every field.
static func validate(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> String:
	if String(cmd.type) == "lab13_build":
		return _build_error(w, entrance, U._floor(entrance, int(cmd.get("floor_id", -1))))
	var L := _lab(w, entrance)
	if L.is_empty():
		return NO_LAB
	var floor := _floor(entrance, L)
	match String(cmd.type):
		"lab13_addon":
			return _addon_error(w, entrance, L, floor, String(cmd.get("addon_type", "")))
		"lab13_research":
			return _research_error(w, entrance, L, String(cmd.get("slot", "")), String(cmd.get("project", "")))
		"lab13_cancel":
			return "" if not _slot(L, String(cmd.get("slot", ""))).is_empty() else "Nothing is being researched here."
		"lab13_package":
			return _package_error(w, entrance, L, floor, String(cmd.get("kind", "")))
		"lab13_tier":
			return _tier_error(w, entrance, floor)
		"lab13_send":
			return _send_error(w, entrance, L, floor, cmd)
		"lab13_switch":
			return _switch_error(L, floor, cmd)
	return NOT_VALID


static func _build_error(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> String:
	if floor.is_empty():
		return "Select an excavated floor."
	if int(w.factions[int(entrance.owner)].get("stage", 0)) < C6.LAB_STAGE:
		return "Reach Stage %d first." % C6.LAB_STAGE
	if floor.has("room"):
		return "The main lab needs a whole floor: this one already has a room."
	if (entrance.understrike_floors as Array).any(func(f): return String(f.get("room", {}).get("type", "")) == TYPE):
		return "This bunker already has a main lab."
	var old: Dictionary = w.sys_state[KEY].labs.get(int(entrance.id), {})
	if not (old.get("addons", []) as Array).is_empty() and int(old.floor_id) != int(floor.id):
		return "The add-on labs stand on B%d: build the main lab there." % (Floor11.floor_index(entrance, int(old.floor_id)) + 1)
	if not _secure(floor):
		return "Secure this sector first: it is raided, held or damaged."
	if not U.bunker_has_power(w, entrance):
		return "Restore bunker power."
	if not (floor.get("vehicles", []) as Array).is_empty() or Floor11.reserved_bays(floor) > 0 or SimWorld.FullFloor13._incoming(entrance, floor) > 0:
		return "Move the vehicles off this floor first: a lab floor has no parking."
	if not Works.unfinished(floor).is_empty():
		return "Let crews finish digging on this floor first."
	var why := FloorTypes13.clash(FloorTypes13.TYPES, FloorTypes13.bunker_view(w, entrance), Floor11.floor_index(entrance, int(floor.id)), TYPE)
	if why != "":
		return why
	why = SimWorld.FullFloor13._in_the_way(w, floor, TYPE)
	return why if why != "" else Stock13.can_spend_at(w, entrance, FloorTypes13.TYPES[TYPE].cost)


static func _addon_price(L: Dictionary, type: String) -> Dictionary:
	return C6.ADDONS[type]["first" if (L.addons as Array).is_empty() else "next"]


static func _addon_error(w: SimWorld, entrance: Dictionary, L: Dictionary, floor: Dictionary, type: String) -> String:
	if not C6.ADDONS.has(type):
		return "Unknown lab."
	var why := _down(w, entrance, floor)
	if why != "":
		return "The main lab is not working: %s" % why
	if (L.addons as Array).size() >= C6.ADDON_BAYS.size():
		return "All four bays are taken."
	if (L.addons as Array).any(func(A): return String(A.type) == type):
		return "This lab is already here."
	return Stock13.can_spend_at(w, entrance, _addon_price(L, type))


static func _research_error(w: SimWorld, entrance: Dictionary, L: Dictionary, slot: String, project: String) -> String:
	var fid := int(entrance.owner)
	var A := _addon(L, slot)
	if slot != MAIN:
		if A.is_empty():
			return NO_SLOT
		if String(A.phase) != "done":
			return BUILDING
		if int(A.held_by) >= 0:
			return "Secure this lab first."
	if not _secure(_floor(entrance, L)):
		return SECURE
	var p := _project(w, fid, project)
	if p.is_empty():
		return "Nothing is known there." if project.begins_with("sample:") else "Unknown research project '%s'." % project
	if String(p.branch) != (MAIN if slot == MAIN else String(A.type)):
		return "%s is not in this lab's branch." % p.name
	if _is_done(w, fid, p):
		return "%s is already researched." % p.name
	if running(w, fid, project) or String(w.factions[fid].research.active) == project:
		return "%s is already being researched." % p.name
	var why := ""
	if int(p.find_id) >= 0:
		why = _sample_error(w, fid, entrance, p)
	elif String(p.branch) == MAIN:
		var row := PData.project(project)
		var only: Array = row.get("factions", [])
		if not only.is_empty() and not only.has(String(w.factions[fid].faction_def)):
			return "%s is not available to your faction." % p.name
		why = PData.unavailable_reason(w, fid, row)
	if why != "":
		return why
	var busy := _slot(L, slot)
	if not busy.is_empty():
		return "This lab is busy with %s." % _project(w, fid, String(busy.project)).get("name", "another project")
	return _pay_error(w, entrance, p.cost)


static func _package_error(w: SimWorld, entrance: Dictionary, L: Dictionary, floor: Dictionary, kind: String) -> String:
	if not PData.has_research(w, int(entrance.owner), C6.LAB_RESEARCH):
		return "Research Counter-Nanite first."
	if not C6.packages().has(kind):
		return "Unknown package."
	if not _secure(floor):
		return SECURE
	if (L.pkg as Array).size() >= C6.LAB_QUEUE:
		return "This queue is full."
	return Stock13.can_spend_at(w, entrance, C6.packages()[kind].cost)


## The package tier of a side: the best of what it bought in a bunker and what its own facilities have.
static func tier_of(w: SimWorld, fid: int) -> int:
	return maxi(int(w.sys_state[KEY].tiers.get(fid, 0)), SimWorld.CnFacility.package_tier(w, fid))


static func _surface_upgrades(w: SimWorld, fid: int) -> bool:
	return SimWorld.CnFacility.facilities(w, fid).any(func(id): return float(SimWorld.CnFacility.fac(w, id).lab.up) >= 0.0)


static func _tier_error(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> String:
	var fid := int(entrance.owner)
	if not PData.has_research(w, fid, C6.LAB_RESEARCH):
		return "Research Counter-Nanite first."
	if not _secure(floor):
		return SECURE
	if tier_of(w, fid) >= C6.lab_tiers().size():
		return "No lab upgrade available."
	if w.sys_state[KEY].tier_job.has(fid) or _surface_upgrades(w, fid):
		return "A lab upgrade is already running."
	return Stock13.can_spend_at(w, entrance, C6.lab_tiers()[tier_of(w, fid)].cost)


## CnFacility.validate_command, cn_lab_upgrade: "" or why facility F may not buy a tier now. The surface adds one tier to what F has, so F
## must first have what its side bought underground (_sync_tiers, once a second).
static func tier_block(w: SimWorld, F: Dictionary) -> String:
	var fid := int(F.owner)
	if w.sys_state[KEY].tier_job.has(fid):
		return "A lab upgrade is already running."
	if int(w.sys_state[KEY].tiers.get(fid, 0)) > int(F.lab.tier):
		return "This lab is taking over the tier of your bunker lab."
	return ""


static func _send_error(w: SimWorld, entrance: Dictionary, L: Dictionary, floor: Dictionary, cmd: Dictionary) -> String:
	var n := float(cmd.get("count", 1))
	if not is_finite(n) or n != floorf(n) or n < 1.0:
		return NOT_VALID
	var have := int(L.stock.get(String(cmd.get("kind", "")), 0))
	if have == 0:
		return "No package of that kind here."
	if n > float(have):
		return "Only %d of that kind here." % have
	if not _secure(floor):
		return SECURE
	if SimWorld.CnFacility.facilities(w, int(entrance.owner)).is_empty():
		return "Build a Counter-Nanite facility on the surface first."
	return "" if Stock13.entrance_open(w, entrance) else "The entrance is shut."


static func _switch_error(L: Dictionary, floor: Dictionary, cmd: Dictionary) -> String:
	if typeof(cmd.get("on")) != TYPE_BOOL:
		return NOT_VALID
	var slot := String(cmd.get("slot", ""))
	var A := _addon(L, slot)
	if slot != MAIN and A.is_empty():
		return NO_SLOT
	if slot != MAIN and String(A.phase) != "done":
		return BUILDING
	var off := bool(floor.room.get("off13", false)) if slot == MAIN else bool(A.off)
	if off != bool(cmd.on):
		return "This lab is already %s." % ("on" if bool(cmd.on) else "off")
	return ""


## FullFloor13 (network13_clear_module): "" or why this lab floor cannot be taken out now.
static func clear_error(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> String:
	var L: Dictionary = w.sys_state[KEY].labs.get(int(entrance.id), {})
	if L.is_empty() or int(L.floor_id) != int(floor.id):
		return ""
	if not (L.addons as Array).is_empty():
		return "An add-on lab hangs on this floor: the main lab stays."
	if not (L.slot as Dictionary).is_empty():
		return "Stop the research here first."
	var sends: Dictionary = w.sys_state[KEY].sends
	if not (L.pkg as Array).is_empty() or not (L.stock as Dictionary).is_empty() or sends.values().any(func(S): return int(S.from) == int(L.bunker)):
		return "Send the counter-nanite packages up first."
	if int(w.sys_state[KEY].tier_job.get(int(L.owner), {}).get("bunker", -1)) == int(L.bunker):
		return "A lab upgrade is running here."
	return ""


## FullFloor13, the floor was taken out by its player: samples stay in the bunker.
static func cleared(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> void:
	if int(w.sys_state[KEY].labs.get(int(entrance.id), {}).get("floor_id", -1)) == int(floor.id):
		w.sys_state[KEY].labs.erase(int(entrance.id))


static func _owners(fid: int, L: Dictionary) -> Dictionary:
	return {"owners": [fid], "building_id": int(L.bunker), "floor_id": int(L.floor_id)}


static func apply(w: SimWorld, cmd: Dictionary, entrance: Dictionary) -> void:
	if validate(w, cmd, entrance) != "":
		return
	if String(cmd.type) == "lab13_build":
		_build(w, entrance, U._floor(entrance, int(cmd.floor_id)))
		return
	var fid := int(entrance.owner)
	var L := _lab(w, entrance)
	var slot := String(cmd.get("slot", ""))
	match String(cmd.type):
		"lab13_addon":
			_start_addon(w, entrance, L, String(cmd.addon_type))
		"lab13_research":
			_start_project(w, entrance, L, slot, _project(w, fid, String(cmd.project)))
		"lab13_cancel":
			_give_back(w, entrance, _slot(L, slot))
			_set_slot(L, slot, {})
		"lab13_package":
			var row: Dictionary = C6.packages()[String(cmd.kind)]
			if Stock13.spend_at(w, entrance, row.cost, "lab13_package"):
				var points := int(row.ticks) * C6.LAB_POINTS
				L.pkg.append({"kind": String(cmd.kind), "left": points, "total": points, "paid": (row.cost as Dictionary).duplicate()})
		"lab13_tier":
			var to := tier_of(w, fid) + 1
			var row: Dictionary = C6.lab_tiers()[to - 1]
			if Stock13.spend_at(w, entrance, row.cost, "lab13_tier"):
				var points := int(row.ticks) * C6.LAB_POINTS
				w.sys_state[KEY].tier_job[fid] = {"bunker": int(L.bunker), "to": to, "left": points, "total": points, "paid": (row.cost as Dictionary).duplicate()}
		"lab13_send":
			_send(w, fid, L, String(cmd.kind), int(cmd.get("count", 1)))
		"lab13_switch":
			if slot == MAIN:
				SimWorld.FullFloor13.apply(w, {"type": "network13_floor_switch", "issuer": fid, "building_id": int(entrance.id), "floor_id": int(L.floor_id),
					"on": bool(cmd.on)}, entrance)
			else:
				_addon(L, slot).off = not bool(cmd.on)


## The price is paid before the floor gets its room: a refused payment leaves the floor as it was.
static func _build(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> void:
	var t: Dictionary = FloorTypes13.TYPES[TYPE]
	if not Stock13.spend_at(w, entrance, t.cost, "lab13_build"):
		return
	var total := 2 if SimWorld.Construction.instant(w) else int(t.ticks)
	var up := {"type": TYPE, "phase": "dig", "ticks": 0, "total": total, "paid": (t.cost as Dictionary).duplicate(), "owner": int(entrance.owner), "reason": ""}
	up.ticks = SimWorld.FullFloor13._dig_total(up)
	floor.room = {"id": w._new_id(), "type": TYPE, "remaining_ticks": 0, "up13": up}
	var labs: Dictionary = w.sys_state[KEY].labs
	if labs.has(int(entrance.id)):   # the old lab was wrecked since the last step
		_gone(w, labs[int(entrance.id)])
	if not labs.has(int(entrance.id)):
		labs[int(entrance.id)] = {"bunker": int(entrance.id), "floor_id": int(floor.id), "owner": int(entrance.owner), "ready": false, "slot": {}, "pkg": [],
			"stock": {}, "samples": [], "addons": []}
	U._track(w, entrance)
	w.emit("Network13UpgradeStarted", _owners(int(entrance.owner), labs[int(entrance.id)]).merged({"floor_type": TYPE}))   # not "type" (B-142)


static func _start_addon(w: SimWorld, entrance: Dictionary, L: Dictionary, type: String) -> void:
	var first := (L.addons as Array).is_empty()
	var cost := _addon_price(L, type)
	if not Stock13.spend_at(w, entrance, cost, "lab13_addon"):
		return
	var bay := 0
	while (L.addons as Array).any(func(A): return int(A.bay) == bay):
		bay += 1
	var ticks := 2 if SimWorld.Construction.instant(w) else int(C6.ADDONS[type]["first_ticks" if first else "next_ticks"])
	L.addons.append({"id": w._new_id(), "type": type, "bay": bay, "phase": "dig", "left": ticks, "total": ticks, "paid": cost.duplicate(), "slot": {},
		"door": "open", "held_by": -1, "held_since": -1, "damage": 0, "off": false})


static func _start_project(w: SimWorld, entrance: Dictionary, L: Dictionary, slot: String, p: Dictionary) -> void:
	if not Stock13.spend_at(w, entrance, p.cost, "lab13:" + String(p.id)):
		return
	SimWorld.Refine13.pay(w, entrance, p.cost)
	var points := int(p.ticks) * C6.LAB_POINTS
	_set_slot(L, slot, {"project": String(p.id), "branch": String(p.branch), "left": points, "total": points, "paid": (p.cost as Dictionary).duplicate(),
		"pause": "", "find_id": int(p.find_id)})
	if int(p.find_id) >= 0 and not (L.samples as Array).has(int(p.find_id)):   # carried here through the links
		for id in _sorted(w.sys_state[KEY].labs):
			if int(w.sys_state[KEY].labs[id].owner) == int(L.owner):
				w.sys_state[KEY].labs[id].samples.erase(int(p.find_id))
		L.samples.append(int(p.find_id))


static func _give_back(w: SimWorld, entrance: Dictionary, job: Dictionary) -> void:
	SimWorld.FullFloor13._refund(w, entrance, job.paid, "lab13_refund:" + String(job.project))
	SimWorld.Refine13.refund(w, entrance, job.paid)


static func _send(w: SimWorld, fid: int, L: Dictionary, kind: String, n: int) -> void:
	_take_stock(L, kind, n)
	var id := w._new_id()
	w.sys_state[KEY].sends[id] = {"id": id, "owner": fid, "from": int(L.bunker), "facility": int(SimWorld.CnFacility.facilities(w, fid)[0]), "kind": kind,
		"n": n, "left": C6.LAB_SEND_TICKS}
	w.emit("Lab13Sent", _owners(fid, L).merged({"kind": kind, "count": n}))


## Adds n packages of a kind (n < 0 takes them); a kind with none left is absent.
static func _take_stock(L: Dictionary, kind: String, n: int) -> void:
	L.stock[kind] = int(L.stock.get(kind, 0)) - n
	if int(L.stock[kind]) == 0:
		L.stock.erase(kind)


# ---------------------------------------------------------------- samples
## Finds13: side fid's sample of this find is ready (find.sample[fid] = "stored"); it lies in bunker `entrance`.
static func on_sample(w: SimWorld, entrance: Dictionary, fid: int, find: Dictionary) -> void:
	var L := _lab(w, entrance)
	if not L.is_empty() and int(L.owner) == fid and not (L.samples as Array).has(int(find.id)):
		L.samples.append(int(find.id))


## The cold store is lost: each sample in it can be taken again.
static func _lose_samples(w: SimWorld, L: Dictionary) -> void:
	var finds: Dictionary = w.sys_state.finds13.finds
	for id in L.samples:
		if finds.has(id) and String(finds[id].sample.get(int(L.owner), "")) == "stored":
			finds[id].sample[int(L.owner)] = ""
	L.samples = []


# ---------------------------------------------------------------- losing a lab (also for Raids13S6)
## The work in progress of the main lab (its project, package queue and tier upgrade) or of one add-on is lost, nothing comes back.
static func lose_work(w: SimWorld, L: Dictionary, slot: String) -> void:
	var job := _slot(L, slot)
	if not job.is_empty():
		_set_slot(L, slot, {})
		w.emit("Lab13Lost", _owners(int(L.owner), L).merged({"slot": slot, "project": String(job.project)}))
	if slot != MAIN:
		return
	L.pkg = []
	if int(w.sys_state[KEY].tier_job.get(int(L.owner), {}).get("bunker", -1)) == int(L.bunker):
		w.sys_state[KEY].tier_job.erase(int(L.owner))


static func _lose_all_work(w: SimWorld, L: Dictionary) -> void:
	for slot in _slots(L):
		lose_work(w, L, slot)


## The lab floor is gone (its room was erased: given up, or wrecked by raiders): work, packages and samples go with it. Add-ons stay, dark, until a main
## lab stands there again.
static func _gone(w: SimWorld, L: Dictionary) -> void:
	_lose_all_work(w, L)
	_lose_samples(w, L)
	L.stock = {}
	L.ready = false
	if (L.addons as Array).is_empty():
		w.sys_state[KEY].labs.erase(int(L.bunker))


static func _captured(w: SimWorld, L: Dictionary, owner: int) -> void:
	_lose_all_work(w, L)
	_lose_samples(w, L)
	L.owner = owner


## Network13.on_entrance_destroyed, after Finds13. Packages on their way up have left.
static func on_entrance_destroyed(w: SimWorld, entrance: Dictionary) -> void:
	var L: Dictionary = w.sys_state[KEY].labs.get(int(entrance.id), {})
	if not L.is_empty():
		_lose_all_work(w, L)
		_lose_samples(w, L)
		w.sys_state[KEY].labs.erase(int(entrance.id))


# ---------------------------------------------------------------- tick
## Network13.tick, after Finds13, only with finds13 on.
static func tick(w: SimWorld) -> void:
	var st: Dictionary = w.sys_state[KEY]
	for id in _sorted(st.labs):
		var entrance: Dictionary = w.entities.get(id, {})
		if int(st.labs[id].owner) != int(entrance.get("owner", -1)):
			_captured(w, st.labs[id], int(entrance.get("owner", -1)))
		if (w.tick + int(id)) % C6.LAB_STEP == 0:
			_step_lab(w, st.labs[id], entrance)
	for id in _sorted(st.sends):
		_tick_send(w, st.sends[id])
	if w.tick % C6.LAB_SYNC_TICKS == 0:
		for fid in _sorted(st.tiers):
			_sync_tier(w, fid)


static func _step_lab(w: SimWorld, L: Dictionary, entrance: Dictionary) -> void:
	var fid := int(L.owner)
	var floor := _floor(entrance, L)
	if String(floor.get("room", {}).get("type", "")) != TYPE:
		_gone(w, L)
		return
	if not SimWorld.Network13.plays(w, fid):
		return
	if not bool(L.ready) and String(floor.room.get("full13", "")) == TYPE:
		_finished(w, L)
	var down := _down(w, entrance, floor)
	for A in L.addons:
		A.door = "open" if _secure(floor) else "shut"
		if String(A.phase) != "done" and bool(L.ready) and _secure(floor) and U.bunker_has_power(w, entrance):
			_tick_building(w, L, A)
	if not bool(L.ready):
		return
	_mirror(L, floor)
	_restaff(w, entrance, floor)
	var crew := _crew(w, int(L.bunker), TYPE)
	var why := down if down != "" else NO_CREW if int(crew.filled) == 0 else ""
	var points := _points(w, fid, crew) if why == "" else 0
	_run(w, entrance, L, MAIN, why, points)
	if points > 0:
		_tick_packages(w, L, points)
		_tick_tier(w, entrance, L, points)
	for A in L.addons:
		if (A.slot as Dictionary).is_empty():
			continue
		crew = _crew(w, int(L.bunker), String(A.type))
		why = _addon_down(floor, A, down)
		why = why if why != "" else NO_CREW if int(crew.filled) == 0 else ""
		_run(w, entrance, L, str(int(A.id)), why, _points(w, fid, crew) if why == "" else 0)


static func _finished(w: SimWorld, L: Dictionary) -> void:
	L.ready = true
	var fid := int(L.owner)
	var finds: Dictionary = w.sys_state.finds13.finds
	for id in _sorted(finds):
		if String(finds[id].sample.get(fid, "")) == "stored" and _sample_at(w, fid, finds[id]) == int(L.bunker) and not (L.samples as Array).has(id):
			L.samples.append(id)
	if not w.sys_state[KEY].tiers.has(fid):
		w.sys_state[KEY].tiers[fid] = 0
	w.emit("Lab13Built", _owners(fid, L))


## Two thirds of the time are digging, one third fitting out, as for every full floor.
static func _tick_building(w: SimWorld, L: Dictionary, A: Dictionary) -> void:
	A.left = maxi(0, int(A.left) - C6.LAB_STEP)
	if int(A.left) == 0:
		A.phase = "done"
		w.emit("Lab13AddonDone", _owners(int(L.owner), L).merged({"addon_id": int(A.id), "addon_type": String(A.type)}))
	elif int(A.left) <= int(A.total) - int(A.total) * 2 / 3:
		A.phase = "fit"


## What staff and power see of the add-ons: the finished ones that are on and not held by raiders.
static func _mirror(L: Dictionary, floor: Dictionary) -> void:
	var want: Array = (L.addons as Array).filter(func(A): return String(A.phase) == "done" and not bool(A.off) and int(A.held_by) < 0) \
		.map(func(A): return String(A.type))
	var now: Dictionary = floor.room.get("addons13", {})
	if now.keys() == want:
		return
	var next := {}
	for type in want:
		next[type] = now.get(type, {})
	if next.is_empty():
		floor.room.erase("addons13")
	else:
		floor.room.addons13 = next


## A lab was finished, switched, damaged or restored: its posts go or come back now, not at the next population step.
static func _restaff(w: SimWorld, entrance: Dictionary, floor: Dictionary) -> void:
	var people: Dictionary = w.sys_state.get("people13", {}).get(int(entrance.id), {})
	if people.is_empty():
		return
	var ok := U.sector_operational(floor)
	var types := _addon_types(floor) if ok else []
	var same: bool = people.jobs.has(C6.POSTS[TYPE][0][0]) == (ok and counts(floor.room))
	for type in C6.ADDONS:
		same = same and people.jobs.has(C6.POSTS[type][0][0]) == types.has(type)
	if not same:
		people.jobs = SimWorld.People13.jobs_for(entrance)
		SimWorld.People13.assign(w, entrance, people)


## One step of a slot: it says once why it stands still, or does its points.
static func _run(w: SimWorld, entrance: Dictionary, L: Dictionary, slot: String, why: String, points: int) -> void:
	var job := _slot(L, slot)
	if job.is_empty():
		return
	if int(job.find_id) >= 0 and not w.sys_state.finds13.finds.has(int(job.find_id)):   # its bunker or link is gone
		_give_back(w, entrance, job)
		_set_slot(L, slot, {})
		return
	if why != "" and String(job.pause) == "":
		w.emit("Lab13Paused", _owners(int(L.owner), L).merged({"slot": slot, "reason": why}))
	job.pause = why
	job.left = maxi(0, int(job.left) - points)
	if int(job.left) == 0:
		_set_slot(L, slot, {})
		_done(w, L, slot, _project(w, int(L.owner), String(job.project)))


static func _done(w: SimWorld, L: Dictionary, slot: String, p: Dictionary) -> void:
	var fid := int(L.owner)
	if int(p.find_id) >= 0:
		SimWorld.Finds13.set_identity(w, fid, int(p.find_id), int(p.level))
		if int(p.level) == 2:
			w.sys_state.finds13.finds[int(p.find_id)].sample[fid] = "spent"
			L.samples.erase(int(p.find_id))
	elif String(p.branch) == MAIN:
		var done: Array = w.factions[fid].research.done
		if not done.has(p.id):
			done.append(p.id)
			w.emit("ResearchCompleted", {"fid": fid, "project": p.id})
	else:
		if not w.sys_state[KEY].done.has(fid):
			w.sys_state[KEY].done[fid] = []
		w.sys_state[KEY].done[fid].append(p.id)
	w.emit("Lab13ProjectDone", _owners(fid, L).merged({"slot": slot, "project": String(p.id), "name": String(p.name)}))


static func _tick_packages(w: SimWorld, L: Dictionary, points: int) -> void:
	if (L.pkg as Array).is_empty():
		return
	var job: Dictionary = L.pkg[0]
	job.left = maxi(0, int(job.left) - points)
	if int(job.left) == 0:
		L.pkg.pop_front()
		_take_stock(L, String(job.kind), -1)
		w.emit("Lab13PackageReady", _owners(int(L.owner), L).merged({"kind": String(job.kind)}))


static func _tick_tier(w: SimWorld, entrance: Dictionary, L: Dictionary, points: int) -> void:
	var fid := int(L.owner)
	var job: Dictionary = w.sys_state[KEY].tier_job.get(fid, {})
	if int(job.get("bunker", -1)) != int(L.bunker):
		return
	job.left = maxi(0, int(job.left) - points)
	if int(job.left) > 0:
		return
	w.sys_state[KEY].tier_job.erase(fid)
	if tier_of(w, fid) >= int(job.to):   # a facility with this tier was captured meanwhile
		SimWorld.FullFloor13._refund(w, entrance, job.paid, "lab13_tier_refund")
		return
	w.sys_state[KEY].tiers[fid] = int(job.to)
	_sync_tier(w, fid)
	w.emit("Lab13Tier", _owners(fid, L).merged({"tier": int(job.to)}))


## One tier for a side: its bunker labs and its facilities take the best of them all. Never while a facility's own upgrade runs: that ends with
## one more than the facility has, so a tier given now would make two of one payment.
static func _sync_tier(w: SimWorld, fid: int) -> void:
	var best := tier_of(w, fid)
	w.sys_state[KEY].tiers[fid] = best
	for id in SimWorld.CnFacility.facilities(w, fid):
		var lab: Dictionary = SimWorld.CnFacility.fac(w, id).lab
		if float(lab.up) < 0.0 and int(lab.tier) < best:
			lab.tier = best


static func _tick_send(w: SimWorld, S: Dictionary) -> void:
	S.left = int(S.left) - 1
	if int(S.left) > 0:
		return
	var st: Dictionary = w.sys_state[KEY]
	st.sends.erase(int(S.id))
	var ev := {"owners": [int(S.owner)], "building_id": int(S.from), "kind": String(S.kind), "count": int(S.n)}
	var F := SimWorld.CnFacility.fac(w, int(S.facility))
	if not F.is_empty() and int(F.owner) == int(S.owner):
		F.stock[String(S.kind)] = int(F.stock.get(String(S.kind), 0)) + int(S.n)
		w.emit("Lab13Arrived", ev.merged({"facility": int(S.facility)}))
		return
	var L := _lab(w, w.entities.get(int(S.from), {"id": -1}))
	if not L.is_empty() and int(L.owner) == int(S.owner):
		_take_stock(L, String(S.kind), -int(S.n))
		w.emit("Lab13Returned", ev)
	else:
		w.emit("Lab13Lost", ev.merged({"slot": "", "project": ""}))


# ---------------------------------------------------------------- read functions (contract section 10): pure, nothing for a side that may not see
static func _percent(job: Dictionary) -> int:
	return (int(job.total) - int(job.left)) * 100 / maxi(1, int(job.total))


static func _view(w: SimWorld, fid: int, bunker_id: int) -> Dictionary:
	var entrance: Dictionary = w.entities.get(bunker_id, {})
	return entrance if on(w) and SimWorld.Network13.plays(w, fid) and int(entrance.get("owner", -1)) == fid \
		and not (entrance.get("understrike_floors", []) as Array).is_empty() else {}


static func _seconds(points: int, each: int) -> int:
	return -1 if each <= 0 else ceili(float(points * C6.LAB_STEP) / float(each * SimWorld.TICK_RATE))


## One research slot of a page. seconds: at the present speed, -1 while it stands still.
static func _slot_row(w: SimWorld, fid: int, L: Dictionary, slot: String, type: String, crew: Dictionary, why: String) -> Dictionary:
	var job := _slot(L, slot)
	why = why if why != "" else NO_CREW if int(crew.filled) == 0 else ""
	var out := {"slot": slot, "type": type, "name": String(C6.LABELS[type]), "reason": why, "posts": int(crew.crew), "filled": int(crew.filled), "project": {}}
	if not job.is_empty():
		out.project = {"id": String(job.project), "name": String(_project(w, fid, String(job.project)).get("name", "")), "percent": _percent(job),
			"seconds": _seconds(int(job.left), _points(w, fid, crew) if why == "" else 0), "find_id": int(job.find_id)}
	return out


## The lab of one bunker for its side, {} for any other. state "none" (orders.lab13_build says per floor what stands in the way) | "dig" | "fit" | "run" |
## "stop" (reason) | "dark" (add-ons without a main lab). posts / filled: the main lab's people. slots [_slot_row], the add-ons' with bay, phase, percent,
## off, held, orders. samples: what lies in this side's bunkers and what comes next for it.
static func page(w: SimWorld, fid: int, bunker_id: int) -> Dictionary:
	var entrance := _view(w, fid, bunker_id)
	if entrance.is_empty():
		return {}
	var out := {"bunker": bunker_id, "state": "none", "reason": "", "floor_id": -1, "percent": 0, "posts": 0, "filled": 0, "slots": [], "packages": {},
		"tier": {}, "addons": [], "samples": sample_rows(w, fid, bunker_id), "orders": {}}
	var L: Dictionary = w.sys_state[KEY].labs.get(bunker_id, {})
	var room: Dictionary = _room(entrance, L) if not L.is_empty() else {}
	if String(room.get("type", "")) != TYPE or int(L.owner) != fid:
		out.state = "dark" if not (L.get("addons", []) as Array).is_empty() else "none"
		out.orders.lab13_build = {}
		for floor in entrance.understrike_floors:
			out.orders.lab13_build[int(floor.id)] = _build_error(w, entrance, floor)
		return out
	var floor := _floor(entrance, L)
	out.floor_id = int(floor.id)
	if room.has("up13") or not bool(L.ready):
		out.state = String(room.get("up13", {}).get("phase", "fit"))
		out.reason = String(room.get("up13", {}).get("reason", ""))
		out.percent = SimWorld.FullFloor13.progress(floor)
		return out
	var down := _down(w, entrance, floor)
	var crew := _crew(w, bunker_id, TYPE)
	var points := _points(w, fid, crew) if down == "" else 0
	out.merge({"state": "run" if down == "" else "stop", "reason": down if down != "" else NO_CREW if int(crew.filled) == 0 else "", "percent": 100,
		"posts": int(crew.crew), "filled": int(crew.filled)}, true)
	var ask := {"issuer": fid, "building_id": bunker_id}
	out.slots = [_slot_row(w, fid, L, MAIN, TYPE, crew, down)]
	out.slots[0].merge({"off": bool(room.get("off13", false)), "orders": _slot_orders(w, entrance, ask, MAIN, bool(room.get("off13", false)))})
	for A in L.addons:
		var row := _slot_row(w, fid, L, str(int(A.id)), String(A.type), _crew(w, bunker_id, String(A.type)), _addon_down(floor, A, down))
		row.merge({"bay": int(A.bay), "phase": String(A.phase), "percent": _percent(A), "off": bool(A.off), "held": int(A.held_by) >= 0, "damage": int(A.damage),
			"orders": _slot_orders(w, entrance, ask, str(int(A.id)), bool(A.off))})
		out.slots.append(row)
	out.packages = _package_page(w, fid, entrance, L, floor, points)
	out.tier = _tier_page(w, fid, entrance, floor, points)
	for type in C6.ADDONS:
		out.addons.append({"type": type, "name": String(C6.ADDONS[type].name), "function": String(C6.ADDONS[type].function),
			"cost": (_addon_price(L, type) as Dictionary).duplicate(), "order": _addon_error(w, entrance, L, floor, type)})
	return out


static func _slot_orders(w: SimWorld, entrance: Dictionary, ask: Dictionary, slot: String, off: bool) -> Dictionary:
	return {"lab13_cancel": validate(w, ask.merged({"type": "lab13_cancel", "slot": slot}), entrance),
		"lab13_switch": validate(w, ask.merged({"type": "lab13_switch", "slot": slot, "on": off}), entrance)}


## {kinds [{kind, cost, seconds (full crew), order, stock, send (refusal)}], queue [{kind, percent, seconds}], sending [{kind, count, seconds}]}
static func _package_page(w: SimWorld, fid: int, entrance: Dictionary, L: Dictionary, floor: Dictionary, points: int) -> Dictionary:
	var out := {"kinds": [], "queue": [], "sending": []}
	for kind in C6.packages():
		var row: Dictionary = C6.packages()[kind]
		out.kinds.append({"kind": kind, "cost": (row.cost as Dictionary).duplicate(), "seconds": int(row.ticks) / SimWorld.TICK_RATE,
			"order": _package_error(w, entrance, L, floor, kind), "stock": int(L.stock.get(kind, 0)),
			"send": _send_error(w, entrance, L, floor, {"kind": kind, "count": 1})})
	for job in L.pkg:
		out.queue.append({"kind": String(job.kind), "percent": _percent(job), "seconds": _seconds(int(job.left), points)})
	var sends: Dictionary = w.sys_state[KEY].sends
	for id in _sorted(sends):
		if int(sends[id].from) == int(L.bunker) and int(sends[id].owner) == fid:
			out.sending.append({"kind": String(sends[id].kind), "count": int(sends[id].n), "seconds": ceili(float(sends[id].left) / SimWorld.TICK_RATE)})
	return out


static func _tier_page(w: SimWorld, fid: int, entrance: Dictionary, floor: Dictionary, points: int) -> Dictionary:
	var now := tier_of(w, fid)
	var job: Dictionary = w.sys_state[KEY].tier_job.get(fid, {})
	var next: Dictionary = C6.lab_tiers()[now] if now < C6.lab_tiers().size() else {}
	return {"now": now, "max": C6.lab_tiers().size(), "cost": (next.get("cost", {}) as Dictionary).duplicate(), "seconds": int(next.get("ticks", 0)) / SimWorld.TICK_RATE,
		"here": int(job.get("bunker", -1)) == int(entrance.id), "percent": _percent(job) if not job.is_empty() else -1,
		"left": _seconds(int(job.left), points) if int(job.get("bunker", -1)) == int(entrance.id) else -1, "order": _tier_error(w, entrance, floor)}


## The next test of each find this side knows at this bunker, or whose sample lies in its lab: [sample_row].
static func sample_rows(w: SimWorld, fid: int, bunker_id: int) -> Array:
	var out: Array = []
	var entrance := _view(w, fid, bunker_id)
	if entrance.is_empty():
		return out
	var finds: Dictionary = w.sys_state.finds13.finds
	var cold: Array = _lab(w, entrance).get("samples", [])
	for id in _sorted(finds):
		if cold.has(id) or not SimWorld.Finds13.here(w, fid, entrance, id).is_empty():
			out.append(sample_row(w, fid, id))
	return out


## {find_id, look, identity, sample, bunker (where the sample lies, -1), project (the next test, "" when nothing is left to learn), name, cost, seconds,
## lab (the bunker whose geology lab would run it, -1), slot, running, missing (what the side must do or build next, "" when the test can be ordered)}.
static func sample_row(w: SimWorld, fid: int, find_id: int) -> Dictionary:
	var find: Dictionary = w.sys_state.finds13.finds.get(find_id, {}) if on(w) else {}
	if find.is_empty() or not find.known.has(fid) or not SimWorld.Network13.plays(w, fid):
		return {}
	var level := int(find.identity[fid])
	var stored := String(find.sample[fid]) == "stored"
	var p := _project(w, fid, "sample:%d:%d" % [find_id, level + 1]) if level < 2 else {}
	var out := {"find_id": find_id, "look": String(C6.KINDS[find.kind].look), "identity": level, "sample": String(find.sample[fid]),
		"bunker": _sample_at(w, fid, find) if stored else -1, "project": String(p.get("id", "")), "name": String(p.get("name", "")),
		"cost": (p.get("cost", {}) as Dictionary).duplicate(), "seconds": int(p.get("ticks", 0)) / SimWorld.TICK_RATE, "lab": -1, "slot": "",
		"running": not p.is_empty() and running(w, fid, String(p.id)), "missing": ""}
	if p.is_empty() or bool(out.running):
		return out
	out.missing = "Build a main lab, then add a Geology + materials lab to it."
	var labs: Dictionary = w.sys_state[KEY].labs
	for id in _sorted(labs):
		var entrance: Dictionary = w.entities.get(id, {"id": -1})
		var L := _lab(w, entrance)
		if L.is_empty() or int(L.owner) != fid:
			continue
		var geo: Array = (L.addons as Array).filter(func(A): return String(A.type) == String(p.branch))
		var why: String = "Add a Geology + materials lab to the main lab." if geo.is_empty() else \
			_research_error(w, entrance, L, str(int(geo[0].id)), String(p.id))
		if int(out.lab) >= 0 and why != "":
			continue
		out.missing = why
		if not geo.is_empty():
			out.lab = int(id)
			out.slot = str(int(geo[0].id))
			if why == "":
				break
	if not stored:
		out.missing = NO_SAMPLE if String(find.sample[fid]) == "" else "The sample is still being taken." if String(find.sample[fid]) == "taking" else out.missing
	return out


## What one slot may research: [{id, name, desc, cost, seconds (full crew), done, running, order (refusal or "")}]. `bunker_id` picks the lab for
## "main" (without it: the side's first); an add-on is found by its id.
static func project_list(w: SimWorld, fid: int, slot: String, bunker_id := -1) -> Array:
	var out: Array = []
	if not on(w) or not SimWorld.Network13.plays(w, fid):
		return out
	var labs: Dictionary = w.sys_state[KEY].labs
	for id in _sorted(labs):
		var entrance := _view(w, fid, int(id))
		var L := _lab(w, entrance) if not entrance.is_empty() and (bunker_id < 0 or bunker_id == int(id)) else {}
		if L.is_empty() or (slot != MAIN and _addon(L, slot).is_empty()):
			continue
		var ids: Array = []
		if slot == MAIN:
			ids = PData.project_ids().filter(func(p): return (PData.project(p).get("factions", []) as Array).is_empty() \
				or (PData.project(p).factions as Array).has(String(w.factions[fid].faction_def)))
		else:
			var branch := String(_addon(L, slot).type)
			if branch == "geology":
				var finds: Dictionary = w.sys_state.finds13.finds
				for find_id in _sorted(finds):
					if finds[find_id].known.has(fid) and int(finds[find_id].identity[fid]) < 2:
						ids.append("sample:%d:%d" % [find_id, int(finds[find_id].identity[fid]) + 1])
			ids.append_array(C6.projects().keys().filter(func(p): return String(C6.projects()[p].branch) == branch))
		for p_id in ids:
			var p := _project(w, fid, p_id)
			out.append({"id": p_id, "name": p.name, "desc": p.desc, "cost": (p.cost as Dictionary).duplicate(), "seconds": int(p.ticks) / SimWorld.TICK_RATE,
				"done": _is_done(w, fid, p), "running": running(w, fid, p_id) or String(w.factions[fid].research.active) == p_id,
				"order": _research_error(w, entrance, L, slot, p_id)})
		return out
	return out


## Building the lab on this floor, for the card of an empty floor: {name, function, cost, seconds, order}, {} for a side that may not.
static func build_row(w: SimWorld, fid: int, bunker_id: int, floor_id: int) -> Dictionary:
	var entrance := _view(w, fid, bunker_id)
	if entrance.is_empty():
		return {}
	var t: Dictionary = FloorTypes13.TYPES[TYPE]
	return {"name": String(C6.FLOORS[TYPE].name), "function": String(C6.FLOORS[TYPE].function), "cost": (t.cost as Dictionary).duplicate(),
		"seconds": int(t.ticks) / SimWorld.TICK_RATE, "order": _build_error(w, entrance, U._floor(entrance, floor_id))}


## The strip east of the lab hall, {} where no finished or dark lab floor of this side lies: {bunker, floor_id, door "open" | "shut" (the tunnel's), dug (bays the corridor
## reaches: 0..4), bays [{bay, id, type, rect [x, y, w, h], look "rock" | "dug" | "fit1" | "fit2" | "running" | "idle" | "shutdown" | "damaged" | "destroyed", percent, crew}]}.
static func strip(w: SimWorld, fid: int, floor_id: int) -> Dictionary:
	var labs: Dictionary = w.sys_state[KEY].labs if on(w) else {}
	for id in _sorted(labs):
		var L: Dictionary = labs[id]
		var entrance := _view(w, fid, int(id))
		if int(L.floor_id) != floor_id or entrance.is_empty() or int(L.owner) != fid or (not bool(L.ready) and (L.addons as Array).is_empty()):
			continue
		var floor := _floor(entrance, L)
		var down := _down(w, entrance, floor)
		var out := {"bunker": int(id), "floor_id": floor_id, "door": "open" if _secure(floor) else "shut", "dug": 0, "bays": []}
		for bay in C6.ADDON_BAYS.size():
			var row := {"bay": bay, "id": -1, "type": "", "rect": (C6.ADDON_BAYS[bay] as Array).duplicate(), "look": "rock", "percent": 0, "crew": 0}
			for A in L.addons:
				if int(A.bay) == bay:
					var why := _addon_down(floor, A, down)
					row.merge({"id": int(A.id), "type": String(A.type), "look": _look(A, why), "percent": _percent(A),
						"crew": int(_crew(w, int(id), String(A.type)).filled) if why == "" else 0}, true)
					out.dug = bay + 1
			out.bays.append(row)
		return out
	return {}


static func _look(A: Dictionary, why: String) -> String:
	if String(A.phase) == "dig":
		return "dug"
	if String(A.phase) == "fit":
		return "fit1" if int(A.left) * 6 > int(A.total) else "fit2"
	if int(A.damage) > 0:
		return "destroyed" if int(A.damage) >= 100 else "damaged"
	if why != "":
		return "shutdown"
	return "running" if not (A.slot as Dictionary).is_empty() and String(A.slot.pause) == "" else "idle"
