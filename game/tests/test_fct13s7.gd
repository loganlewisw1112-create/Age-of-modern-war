extends "res://tests/test_base.gd"
## G13 slice 7: only Modern Human does any of it, by every way there is: another faction, a captured bunker, the editor, options and difficulty, an old save, a file
## from outside. Every refusal is words and leaves the match equal, to the last bit. Nothing of an enemy's designs, blueprints, templates and companies can be read.
## One match holds all: the practice of the slice, with a refit, a plan, a template and a company refit at work.

const P = preload("res://tests/test_play13s7.gd")
const S = preload("res://tests/test_finds13.gd")
const SaveSystem = preload("res://sim/save_system.gd")
const CS7 = preload("res://sim/systems/content13_s7.gd")
const D := preload("res://sim/systems/design13.gd")
const R := preload("res://sim/systems/retrofit13.gd")
const B := preload("res://sim/systems/blueprint13.gd")
const T := preload("res://sim/systems/template13.gd")
const G := preload("res://sim/systems/reorg13.gd")
const U = preload("res://sim/systems/understrike11.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const Production = preload("res://sim/systems/production.gd")
const HUMAN_A := "human_a"
const MODERN_ONLY := ["Only Modern Human sides can do this.", "Only Modern Human bunkers can do this."]
const PREFIXES := ["design13_", "retrofit13_", "blueprint13_", "template13_", "reorg13_"]
const EVENTS := ["Design13", "Retrofit13", "Blueprint13", "Template13", "Reorg13"]
const STATE := ["design13", "retrofit13", "blueprint13", "reorg13"]
const TANK := {"armour": "plates", "top": "mast", "front": "nose", "drive": "engine"}
const FIXTURES := ["g12_save13.sav", "s1_save13.sav", "s2_save13.sav"]

static var _full: PackedByteArray = PackedByteArray()   # the match with everything at work, made once


# ---------------------------------------------------------------- the match
static func _give(w: SimWorld, cmd: Dictionary) -> String:
	cmd.issuer = int(cmd.get("issuer", 0))
	var why := w.preview_command(cmd)
	w.submit(cmd)
	w.step()
	return why


## The practice match with a design of each kind, a refit at work, a plan, a template, two companies and a company refit.
static func full_match() -> SimWorld:
	if _full.is_empty():
		var w := P.match_of()
		w.run_ticks(21)
		var a := P.bunker(w, "a")
		var b := P.bunker(w, "b")
		var c := P.bunker(w, "c")
		var co := P.company(w)
		var crew: Array = P.units(w, "engineer").filter(func(e): return e.pos.distance_to(b.pos) < 9.0).map(func(e): return int(e.id))
		var site: Dictionary = T.sites(w, 0, "works_yard", b.cell + Vector2i.ONE)[0]
		var all := [{"type": "design13_save", "name": "Grendel", "base": "mbt", "packs": TANK}, {"type": "design13_save", "name": "Ogre", "base": "ifv", "packs": {"armour": "plates"}},
			{"type": "retrofit13_order", "building_id": int(b.id), "vehicle_id": int(b.understrike_floors[0].vehicles[0].id), "design_id": 1},
			{"type": "blueprint13_copy", "building_id": int(a.id), "name": "Hearthhold"},
			{"type": "blueprint13_go", "building_id": int(c.id), "blueprint_id": 1, "skip": [], "now": true},
			{"type": "template13_place", "template": "works_yard", "origin": site.origin, "rot": int(site.rot), "unit_ids": crew, "skip": []},
			{"type": "reorg13_split", "company_id": int(co.id), "platoons": [int(co.platoons[1])], "name": "Tailguard"},
			{"type": "reorg13_refit", "company_id": int(co.id), "building_id": int(b.id), "design_id": 1, "back": true}]
		for cmd in all:
			var why := _give(w, cmd)
			if why != "":
				push_error("SCRIPT ERROR: the match cannot be made: %s: %s" % [cmd.type, why])
		w.run_ticks(60)
		_full = var_to_bytes(w.to_dict())
	return SimWorld.from_dict(bytes_to_var(_full))


## Every order of the slice, each one that Modern Human may give in that match.
static func orders(w: SimWorld) -> Array:
	var a := int(P.bunker(w, "a").id)
	var b: Dictionary = P.bunker(w, "b")
	var c := int(P.bunker(w, "c").id)
	var ids: Array = w.sys_state.companies.companies.keys()
	ids.sort()
	var second: Dictionary = w.sys_state.companies.companies[ids[1]]
	var first: Dictionary = w.sys_state.companies.companies[ids[0]]
	var tanks: Array = b.understrike_floors[0].vehicles
	var crew: Array = P.units(w, "engineer").map(func(e): return int(e.id))
	var site: Dictionary = T.sites(w, 0, "works_yard", P.bunker(w, "c").cell + Vector2i.ONE)[0]
	var out := [
		{"type": "design13_save", "name": "Third", "base": "mbt", "packs": {"armour": "slat"}, "design_id": 1},
		{"type": "design13_rename", "design_id": 1, "name": "Other"},
		{"type": "design13_delete", "design_id": 1},
		{"type": "queue_unit", "building_id": int(w.buildings_of(0, "motor_pool")[0].id), "item": "ifv", "design_id": 2},
		{"type": "retrofit13_order", "building_id": int(b.id), "vehicle_id": int(tanks[1].id), "design_id": 1},
		{"type": "retrofit13_order", "building_id": int(b.id), "vehicle_id": int(tanks[1].id), "packs": {"armour": "slat"}},
		{"type": "retrofit13_cancel", "building_id": int(b.id), "vehicle_id": int(tanks[0].id)},
		{"type": "blueprint13_copy", "building_id": a, "name": "More"},
		{"type": "blueprint13_delete", "blueprint_id": 1},
		{"type": "blueprint13_go", "building_id": a, "blueprint_id": "works", "skip": [], "now": true},
		{"type": "blueprint13_change", "building_id": c, "skip": [6], "now": true},
		{"type": "blueprint13_cancel", "building_id": c},
		{"type": "template13_place", "template": "works_yard", "origin": site.origin, "rot": int(site.rot), "unit_ids": crew, "skip": []},
		{"type": "template13_cancel", "job_id": int(T.jobs(w, 0)[0].job_id), "undo": true},
		{"type": "reorg13_split", "company_id": int(second.id), "platoons": [int(second.platoons[0])], "name": "X"},
		{"type": "reorg13_merge", "company_id": int(first.id), "to_company": int(second.id)},
		{"type": "reorg13_transfer", "platoon_id": int(first.platoons[0]), "to_company": int(second.id)},
		{"type": "reorg13_refit", "company_id": int(second.id), "building_id": int(b.id), "design_id": 1, "back": true},
		{"type": "reorg13_cancel", "job_id": int(G.refit_of(w, int(first.id)).id)},
	]
	for cmd in out:
		cmd.issuer = 0
	return out


## Orders whose refusal in that match is one of its state and not of the player: a company of one platoon cannot be split, one at its refit not merged.
const NOT_NOW := {"reorg13_split": "platoon", "reorg13_transfer": "platoon", "reorg13_merge": "cancel that refit first."}


func _others() -> Array:
	Content.load_all()
	var out: Array = Content.faction_ids().filter(func(id): return String(id) != HUMAN_A and not String(id).begins_with("_"))
	out.sort()
	return out


## Submits these orders to `w` and one empty step to an equal match: the same state after it, and every order answered with a reason.
func _nothing_happens(w: SimWorld, cmds: Array, what: String) -> void:
	var twin := S.reloaded(w)
	for cmd in cmds:
		check(w.preview_command(cmd) != "", "%s: %s is refused" % [what, str(cmd).left(200)])
		w.submit(cmd)
	w.step()
	twin.next_cmd_id = w.next_cmd_id   # orders are numbered, refused ones too
	twin.step()
	check_eq(w.state_hash(), twin.state_hash(), "%s: the match is equal" % what)
	var said: Array = S.of_type(w.events, "CommandRejected")
	check_eq(said.size(), cmds.size(), "%s: each is answered" % what)
	check(said.all(func(ev): return String(ev.get("reason", "")).length() > 8 and String(ev.reason).ends_with(".")), "%s: in words: %s" % [what, str(said.map(func(ev): return ev.get("reason"))).left(400)])


# ---------------------------------------------------------------- the faction rule
func test_every_order_is_judged_here_and_valid_for_modern_human() -> void:
	var w := full_match()
	var cmds := orders(w)
	for cmd in cmds:
		var why := w.preview_command(cmd)
		if NOT_NOW.has(cmd.type):
			check(why.contains(NOT_NOW[cmd.type]), "%s: only its own rule stops it: %s" % [cmd.type, why])
		else:
			check_eq(why, "", "%s: valid for Modern Human" % cmd.type)
	var registered: Array = SimWorld.COMMANDS.keys().filter(func(t): return PREFIXES.any(func(p): return String(t).begins_with(p)))
	var listed := {}
	for cmd in cmds:
		listed[cmd.type] = true
	registered.sort()
	var names: Array = listed.keys().filter(func(t): return t != "queue_unit")
	names.sort()
	check_eq(names, registered, "every slice 7 order is judged here")
	check_eq(names.size(), CS7.ORDERS.size(), "and has its row in the table of orders")


func test_rule1_other_factions_are_refused() -> void:
	for id in _others():
		var w := full_match()
		var cmds := orders(w)
		w.factions[0].faction_def = id
		for cmd in cmds:
			if cmd.type == "queue_unit":
				check(w.preview_command(cmd) != "", "%s builds no design" % id)
			else:
				check(MODERN_ONLY.has(w.preview_command(cmd)), "%s: %s: %s" % [id, cmd.type, w.preview_command(cmd)])
		_nothing_happens(w, cmds, id)


func test_rule2_a_captured_bunker_works_for_nobody_else() -> void:
	for id in _others() + [HUMAN_A]:
		var w := full_match()
		var cmds: Array = orders(w).filter(func(c): return c.has("building_id"))
		w.factions[1].faction_def = id
		for which in ["a", "b", "c"]:
			P.bunker(w, which).owner = 1
		w.buildings_of(0, "motor_pool")[0].owner = 1
		w.cache.clear()
		for cmd in cmds:
			check(w.preview_command(cmd) != "", "%s: its former owner orders nothing there" % cmd.type)
			var theirs: Dictionary = cmd.merged({"issuer": 1}, true)
			var why := w.preview_command(theirs)
			if id != HUMAN_A and cmd.type != "queue_unit":
				check(MODERN_ONLY.has(why), "%s holds the bunker: %s: %s" % [id, cmd.type, why])
			elif cmd.has("design_id") or cmd.has("company_id") or cmd.get("blueprint_id") is int:
				check(why != "", "%s: %s uses nothing of the former owner: %s" % [id, cmd.type, why])
		w.run_ticks(60)
		check_eq(Network13.count_check(w) + Stock13.check(w), [], "%s: the books balance" % id)
		check_eq([D.page(w, 1).get("designs", []), B.list(w, 1).filter(func(p): return not p.built_in), T.jobs(w, 1)], [[], [], []], "%s: no design, blueprint or template came with it" % id)


func test_rule3_no_other_side_has_a_page() -> void:
	for id in _others():
		var w := full_match()
		w.factions[0].faction_def = id
		w.sys_state.design13.sides.clear()   # such a side never has a list
		check_eq(_pages(w, 0).filter(func(p): return not _empty(p)), [], "%s: no page" % id)


## A bunker the editor put down for another side, with a Workshop and a vehicle in it.
func test_rule4_a_bunker_from_the_editor_gives_no_right() -> void:
	for id in _others():
		var w := full_match()
		w.factions[1].faction_def = id
		var hq: Dictionary = w.buildings_of(1, Content.role("machine", "hq"))[0]
		w.factions[1].faction_def = HUMAN_A   # the world itself puts one down for Modern Human only: a side that held it before
		w.factions[1].stage = 10
		var made := w.spawn_building(U.ENTRANCE, 1, hq.cell + Vector2i(-6, 6), true)
		w.factions[1].faction_def = id
		check(made >= 0, "%s: the bunker stands" % id)
		check_eq(w.spawn_building(U.ENTRANCE, 1, hq.cell + Vector2i(6, 6), true), -1, "%s: another one cannot be put down for it" % id)
		var e: Dictionary = w.entities[made]
		U.setup_practice(w, e)
		var tank := U.park_practice_vehicle(w, e, e.understrike_floors[2], "mbt")
		w.step()
		for cmd in orders(w).filter(func(c): return c.has("building_id") and c.type != "queue_unit"):
			var theirs: Dictionary = cmd.merged({"issuer": 1, "building_id": int(e.id)}, true)
			if theirs.has("vehicle_id"):
				theirs.vehicle_id = int(tank.get("id", -1))
			check(MODERN_ONLY.has(w.preview_command(theirs)), "%s: %s: %s" % [id, cmd.type, w.preview_command(theirs)])
		check(D.legal(w, 1, "mbt", TANK) != "", "%s: a setup may give it no package either" % id)


func test_rule5_options_and_difficulty_change_nothing() -> void:
	var w := full_match()
	var cmds := orders(w)
	for difficulty in Content.rules().ai_difficulties.keys():
		for instant in [false, true]:
			w.cfg.instant_build = instant
			w.cfg.ai_difficulty = difficulty
			for id in _others():
				w.factions[0].faction_def = id
				for cmd in cmds:
					check(w.preview_command(cmd) != "", "%s, instant %s, %s: %s" % [id, instant, difficulty, cmd.type])


func test_rule6_an_old_save_does_none_of_it() -> void:
	var cmds := orders(full_match()).filter(func(c): return c.type != "queue_unit")
	for file in FIXTURES:
		var w: SimWorld = SaveSystem.load("res://tests/fixtures/" + file)
		if not check(w != null, "%s loads" % file):
			continue
		_nothing_happens(w, cmds, file)
		for flag in ["network13", "design13"]:   # the rule written into it afterwards
			w.cfg[flag] = true
		_nothing_happens(w, cmds, file + " with the flag")
		w.run_ticks(100)
		for key in STATE:
			check(not w.sys_state.has(key), "%s: %s does not appear" % [file, key])


func test_rule7_the_ai_never_issues_them() -> void:
	for dir in ["res://sim/ai", "res://sim/systems"]:
		for path in DirAccess.get_files_at(dir):
			if path.ends_with(".gd") and (dir.ends_with("ai") or path.begins_with("ai_")):
				var text := FileAccess.get_file_as_string(dir.path_join(path))
				check(PREFIXES.all(func(p): return not text.contains("\"" + p)), "%s names no slice 7 order" % path)


# ---------------------------------------------------------------- wrong types
const JUNK := ["x", "", [], [1], ["a"], [1.0], {}, {"a": 1}, {"armour": 5}, {1: "plates"}, null, true, 1, 0, 1.5, 1.0, Vector2i(1, 2), Vector2(1, 2), NAN, INF, -1, 1 << 40, &"works"]


## Whatever stands in a field: a wrong type is refused in one sentence, a wrong value with its own, and the match stays equal.
func test_wrong_types_in_every_field_change_nothing() -> void:
	var w := full_match()
	for cmd in orders(w):
		var bad: Array = []
		var fields: Dictionary = {"design_id": "int"} if cmd.type == "queue_unit" else CS7.ORDERS[cmd.type]
		for field in fields:
			if field == "to":
				continue
			for value in JUNK:
				var one: Dictionary = cmd.duplicate(true)
				one[field] = value
				var why := w.preview_command(one)
				if not CS7._is_kind(value, String(fields[field]).trim_suffix("?")):
					check_eq(why, CS7.BAD_SHAPE, "%s, %s = %s" % [cmd.type, field, str(value)])
				if why != "":
					bad.append(one)
			if not String(fields[field]).ends_with("?") and cmd.has(field) and cmd.type != "queue_unit":
				var less: Dictionary = cmd.duplicate(true)
				less.erase(field)
				check_eq(w.preview_command(less), CS7.BAD_SHAPE, "%s without %s" % [cmd.type, field])
				bad.append(less)
		_nothing_happens(S.reloaded(w), bad, cmd.type)


## The three the contract names, and an issuer who is nobody.
func test_a_number_is_no_name_and_a_one_is_no_yes() -> void:
	var w := full_match()
	var by := {}
	for cmd in orders(w):
		by[cmd.type] = cmd
	for pair in [["design13_save", {"name": 7}], ["design13_save", {"packs": ["plates"]}], ["blueprint13_change", {"now": 1}], ["template13_cancel", {"undo": 1}], ["reorg13_refit", {"back": 1}],
			["blueprint13_change", {"skip": [1, "2"]}], ["template13_place", {"origin": Vector2(3, 3)}], ["retrofit13_order", {"vehicle_id": 1.0}]]:
		check_eq(w.preview_command(by[pair[0]].merged(pair[1], true)), CS7.BAD_SHAPE, str(pair))
	for cmd in by.values():
		check(w.preview_command(cmd.merged({"issuer": 9}, true)) != "", "%s by side 9" % cmd.type)


func test_a_file_from_outside() -> void:
	var w := full_match()
	var designs := {"ver": 1, "faction": HUMAN_A, "designs": [{"name": "A", "base": "mbt", "packs": TANK}]}
	var prints := {"ver": 1, "faction": HUMAN_A, "blueprints": [{"name": "A", "parts": B.blueprint(w, 0, 1).parts}]}
	check_eq([D.import_error(designs), B.import_error(prints)], ["", ""], "two good files")
	for file in [[D, designs, "designs"], [B, prints, "blueprints"]]:
		var bad: Array = JUNK.duplicate()
		for id in _others():
			bad.append(file[1].merged({"faction": id}, true))
		for field in file[1]:
			for value in JUNK:
				if not (field == "ver" and value is int and value == 1 or field == file[2] and value is Array and value.is_empty()):   # an empty list is harmless
					bad.append(file[1].merged({field: value}, true))
		for field in file[1][file[2]][0]:
			for value in JUNK:
				var row: Dictionary = file[1][file[2]][0].duplicate(true)
				row[field] = value
				if not (field == "name" and value is String and value == "x"):
					bad.append(file[1].merged({file[2]: [row]}, true))
		var free: Dictionary = file[1][file[2]][0].duplicate(true)
		free["cost"] = {}
		bad.append(file[1].merged({file[2]: [free]}, true))
		for one in bad:
			var why: String = file[0].import_error(one)
			check(why.length() > 8 and why.ends_with("."), "%s: refused in words: %s: '%s'" % [file[2], str(one).left(160), why])


# ---------------------------------------------------------------- hidden information
func _empty(page: Variant) -> bool:
	if page is Dictionary or page is Array:
		return page.is_empty()
	return page == null or page is String and page == ""


## Everything a screen of side `fid` can ask about this match.
func _pages(w: SimWorld, fid: int) -> Array:
	var out: Array = [D.page(w, fid), D.designs(w, fid), D.preview(w, fid, "mbt", TANK), T.jobs(w, fid), T.sites(w, fid, "works_yard", P.bunker(w, "c").cell), D.design(w, fid, 1), B.blueprint(w, fid, 1)]
	for which in ["a", "b", "c"]:
		var id := int(P.bunker(w, which).id)
		out.append(B.page(w, id, fid))
		for floor in P.bunker(w, which).understrike_floors:
			out.append(R.page(w, id, int(floor.id), fid))
	for cid in w.sys_state.companies.companies:
		out.append(G.page(w, int(cid), fid))
	return out


## Another side, Modern Human too, with its own rights: it reads nothing of ours, and a refusal tells it no more than one for a number that is nobody's.
func test_an_enemy_reads_nothing() -> void:
	for id in [HUMAN_A] + _others():
		var w := full_match()
		w.factions[1].faction_def = id
		var words := ["Grendel", "Ogre", "Hearthhold", "Tailguard", "First Company"]
		var text := str(_pages(w, 1)) + str(B.list(w, 1)) + str(T.list(w, 1))
		check_eq(words.filter(func(x): return text.contains("\"" + x)), [], "%s reads no name of ours" % id)
		check_eq(_pages(w, 1).slice(3).filter(func(p): return not _empty(p) and not (p is Array and p.all(func(s): return s.has("origin")))), [], "%s: no page of ours" % id)
		for cmd in orders(w):
			var theirs: Dictionary = cmd.merged({"issuer": 1}, true)
			var nobody := theirs.duplicate(true)
			for field in ["design_id", "blueprint_id", "job_id", "company_id", "to_company", "platoon_id", "vehicle_id"]:
				if nobody.get(field) is int:
					nobody[field] = 999999
			check(w.preview_command(theirs) != "" or cmd.type == "design13_save" and not cmd.has("design_id"), "%s: %s is refused" % [id, cmd.type])
			check_eq(w.preview_command(theirs), w.preview_command(nobody), "%s: %s: the refusal tells nothing" % [id, cmd.type])
		var tank: Dictionary = P.bunker(w, "b").understrike_floors[0].vehicles[0]
		D.fit(w, tank, TANK.merged({"systems": "optics"}), "Grendel", 1, {})
		var seen := str(D.seen(w, 1, tank))
		check(not seen.contains("engine") and not seen.contains("optics") and not seen.contains("Grendel"), "%s sees no inside package and no name: %s" % [id, seen])


func test_every_event_is_for_its_owner_alone() -> void:
	var w := full_match()
	for cmd in orders(w).filter(func(c): return c.type in ["design13_save", "retrofit13_order", "retrofit13_cancel", "blueprint13_copy", "blueprint13_go", "template13_place", "reorg13_merge"]):
		w.submit(cmd)
	var met := {}
	for i in 1500:
		w.step()
		for ev in w.events:
			if EVENTS.any(func(p): return String(ev.type).begins_with(p)):
				met[ev.type] = true
				check_eq(ev.get("owners", []), [0], "%s is told to its owner" % ev.type)
	check(met.size() >= 8, "events were met: %s" % str(met.keys()))
