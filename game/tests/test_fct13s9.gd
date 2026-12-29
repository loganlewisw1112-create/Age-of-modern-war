extends "res://tests/test_base.gd"
## G13 slice 9 SAFE: only Modern Human does any of it; wrong types in every field of every order change nothing; nothing of an enemy's trains, loads, lines or power can be
## read. The match is the slice's own practice match (practice13_s9), where every order of the slice has a bunker that can carry it out.

const SaveSystem = preload("res://sim/save_system.gd")
const Practice = preload("res://sim/systems/practice13_s9.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const C9 = preload("res://sim/systems/content13_s9.gd")
const AirWing13 = preload("res://sim/systems/air_wing13.gd")
const P13 = preload("res://sim/systems/practice13.gd")
const S8 = preload("res://sim/systems/practice13_s8.gd")
const HUMAN_A := "human_a"
const MODERN_ONLY := "Only Modern Human bunkers can do this."
const INVALID := "This order is not valid."
const FIXTURE := "res://tests/fixtures/g12_save13.sav"
const FLAGS := ["network13", "practice13", "civil13", "rail13", "airwing13", "strike13", "practice13_s8", "maglev13", "grid13", "practice13_s9"]
const MAP := "proc_desert_m"

const EVENTS := ["Mag13", "Grid13"]
const ORDERS := 22


static func practice(more := {}) -> SimWorld:
	var c := SimWorld.default_config()
	for i in 2:
		c.sides[i].faction = [HUMAN_A, "machine"][i]
		c.sides[i].stage = 10
	c.map = MAP
	c.victory = "endless"
	for flag in FLAGS:
		c[flag] = true
	return SimWorld.new_match(c.merged(more, true))


## The match as its save file gives it back.
static func copy(w: SimWorld) -> SimWorld:
	return SimWorld.from_dict(SaveSystem.decode_bytes(SaveSystem.encode_dict(w.to_dict())).dict)


static func b(w: SimWorld, which: String) -> Dictionary:
	return Practice.bunker(w, which)


static func link(w: SimWorld, one: String, two: String) -> int:
	for id in w.sys_state.network13.links:
		var ends: Array = Network13.Rail13._ends(w, w.sys_state.network13.links[id])
		if ends.has(int(b(w, one).id)) and ends.has(int(b(w, two).id)):
			return int(id)
	return -1


static func order(type: String, e: Dictionary, more := {}) -> Dictionary:
	return {"type": type, "issuer": 0, "building_id": int(e.id)}.merged(more, true)


static func parked(e: Dictionary, def: String) -> int:
	for floor in e.understrike_floors:
		for unit in floor.get("vehicles", []):
			if String(unit.def) == def:
				return int(unit.id)
	return -1


## The practice match with two things more: the link of Bunkers 5 and 8 lies bare, and the substation of Bunker 7 is hurt.
static func scene(more := {}) -> SimWorld:
	var w := practice(more)
	w.run_ticks(45)   # the first power has come over the lines; Bunker 2's train is not loaded yet
	var bare := link(w, "e", "h")
	w.sys_state.rail13.tracks.erase(bare)
	w.sys_state.grid13.lines.erase(bare)
	Network13.Maglev13.MagAttacks13.hit_sub(w, Network13.Maglev13.terminal(w, int(b(w, "g").id)), 200)
	w.run_ticks(5)
	return w


## Every order of the slice, each one valid here.
static func orders(w: SimWorld) -> Array:
	var a := b(w, "a")
	var two := b(w, "b")
	var e := b(w, "e")
	var j := b(w, "j")
	var ifv := parked(a, "ifv")
	var jugg: int = w.entities.values().filter(func(u): return String(u.def) == "a_juggernaut" and int(u.owner) == 0).map(func(u): return int(u.id)).min()
	var train: int = Network13.Maglev13.MagTrains13.rows(w, 0).filter(func(t): return int(t.home) == int(a.id)).map(func(t): return int(t.id))[0]
	var wyvern: int = AirWing13.list(w, 0).filter(func(c): return int(c.building_id) == int(e.id)).map(func(c): return int(c.id))[0]
	return [
		order("maglev13_build", j, {"floor_id": int(j.understrike_floors[-1].id)}),
		{"type": "maglev13_take_up", "issuer": 0, "link_id": link(w, "a", "j")},
		{"type": "rail13_lay", "issuer": 0, "link_id": link(w, "e", "h"), "kind": "maglev"},
		order("maglev13_train", b(w, "d"), {"cars": ["mag_supply", "mag_troop"]}),
		order("maglev13_layout", a, {"name": "Mixed", "cars": ["mag_supply", "mag_fuel"]}),
		order("maglev13_send", two, {"to": int(a.id), "load": {"goods": {"ore": 100}, "vehicles": [parked(two, "ifv")], "squads": [int(two.understrike_infantry[0].id)]}}),
		order("maglev13_send", e, {"to": int(a.id), "load": {"crafts": [wyvern]}}),
		{"type": "maglev13_order", "issuer": 0, "train_id": train, "act": "hold"},
		order("maglev13_bay", a, {"bay": "A1:0", "open": false}),
		order("maglev13_table", a, {"table": "T2", "car": 0, "to": "siding"}),
		order("maglev13_module", b(w, "d"), {"module": "storage"}),
		order("maglev13_module", a, {"module": "storage", "act": "in", "unit_id": ifv}),
		order("maglev13_service", a, {"unit_id": ifv}),
		order("maglev13_on", a, {"part": "heavy", "on": false}),
		order("maglev13_heavy", a, {"act": "lift", "unit_id": jugg}),
		order("network13_send_vehicle", a, {"vehicle_id": ifv, "to_bunker": int(e.id), "by": "maglev"}),
		order("network13_ship", two, {"to_bunker": int(a.id), "key": "ore", "pallets": 1, "by": "maglev"}),
		order("network13_keep", b(w, "d"), {"key": "ore", "amount": 400, "source": int(two.id), "by": "maglev"}),
		{"type": "evac13_start", "issuer": 0, "from": int(b(w, "c").id), "to": int(e.id), "count": "all", "by": "maglev"},
		order("grid13_set", a, {"share": false, "reserve": 80}),
		{"type": "grid13_line", "issuer": 0, "link_id": link(w, "a", "c"), "on": false},
		order("grid13_repair", b(w, "g")),
	]


static func others() -> Array:
	Content.load_all()
	var out: Array = Content.faction_ids().filter(func(id): return String(id) != HUMAN_A and not String(id).begins_with("_"))
	out.sort()
	return out


static func of(events: Array, type: String) -> Array:
	return events.filter(func(ev): return String(ev.type) == type)


## The list for a test: all of it. An error in orders() gives an empty list, and with that every loop over it would pass.
func _orders(w: SimWorld) -> Array:
	var out: Variant = orders(w)
	check(out is Array and (out as Array).size() == ORDERS, "%d orders are judged" % ORDERS)
	return out if out is Array else []


func _name(cmd: Dictionary) -> String:
	return "%s %s" % [cmd.type, cmd.get("act", cmd.get("module", cmd.get("by", "")))]


## All these orders at once: every one refused in words, and the match one step on is the match in which nobody asked.
func _all_refused(w: SimWorld, cmds: Array, what: String) -> void:
	var twin := copy(w)
	var asked := copy(w)
	check_eq(asked.state_hash(), twin.state_hash(), "%s: two equal copies" % what)
	for cmd in cmds:
		asked.submit(cmd.duplicate(true))
	twin.next_cmd_id = asked.next_cmd_id   # the count of orders given is all that may differ
	asked.step()
	twin.step()
	if cmds.any(func(cmd): return cmd.issuer is int and int(cmd.issuer) == 1):
		asked.ai_state = twin.ai_state.duplicate(true)   # the computer player's own notes of what was refused to it
	check_eq(asked.state_hash(), twin.state_hash(), "%s: the state is the same" % what)
	var said := of(asked.events, "CommandRejected")
	check_eq(said.size(), cmds.size(), "%s: every order was answered" % what)
	check(said.all(func(ev): return String(ev.get("reason", "")).length() > 8), "%s: in words" % what)


# ---------------------------------------------------------------- the faction rule
func test_every_order_is_judged_here_and_valid_for_modern_human() -> void:
	var w := scene()
	check_eq(w.sys_state.network13.practice.s9.missing, [], "the practice match is complete")
	var listed := {}
	for cmd in _orders(w):
		listed[String(cmd.type)] = true
		check_eq(w.preview_command(cmd), "", "%s: valid for Modern Human" % _name(cmd))
		var one := copy(w)
		one.submit(cmd)
		one.step()
		check_eq(of(one.events, "CommandRejected"), [], "%s: carried out" % _name(cmd))
	var registered: Array = SimWorld.COMMANDS.keys().filter(func(t): return String(t).begins_with("maglev13_") or String(t).begins_with("grid13_"))
	check(registered.size() >= 15, "fifteen orders of the slice's own")
	for type in registered:
		check(listed.has(type), "%s is judged here" % type)


func test_rule1_every_other_faction_is_refused() -> void:
	var w := scene()
	var cmds := _orders(w)
	for id in others():
		w.factions[0].faction_def = id
		for cmd in cmds:
			var why := w.preview_command(cmd)
			check(why != "", "%s: %s is refused" % [id, _name(cmd)])
			if not cmd.has("by"):
				check_eq(why, MODERN_ONLY, "%s: %s" % [id, _name(cmd)])
		_all_refused(w, cmds, id)
		check_eq([Network13.Maglev13.page(w, 0), Network13.Grid13.page(w, 0)], [{}, {}], "%s has no page of it" % id)
	check(others().has("machine") and others().has("shadow_coalition"), "the Machine and the Coalition are among them: %s" % str(others()))


func test_rule2_a_captured_bunker_works_for_nobody_else() -> void:
	for id in others() + [HUMAN_A]:
		var w := scene()
		var cmds := _orders(w).filter(func(cmd): return not String(cmd.type) in ["maglev13_order", "grid13_line"])   # a train and a line stay their owner's: see below
		w.factions[1].faction_def = id
		for which in ["a", "b", "c", "d", "e", "g", "j"]:
			b(w, which).owner = 1
		for cmd in cmds:
			check(w.preview_command(cmd) != "", "%s holds them: the former owner's %s is refused" % [id, _name(cmd)])
		_all_refused(w, cmds, "%s holds them, former owner" % id)
		var theirs: Array = cmds.map(func(cmd): return cmd.merged({"issuer": 1}, true))
		if id != HUMAN_A:
			_all_refused(w, theirs, "%s holds them" % id)
			for cmd in theirs:
				if not cmd.has("by"):
					check_eq(w.preview_command(cmd), MODERN_ONLY, "%s holds them: %s" % [id, _name(cmd)])
		else:
			for cmd in theirs.filter(func(c): return String(c.type).begins_with("maglev13_") and not c.type in ["maglev13_build", "maglev13_layout"] or String(c.type) == "grid13_set"):
				check(w.preview_command(cmd) != "", "a terminal another side built does nothing for a Modern Human captor: %s" % _name(cmd))
		w.run_ticks(60)
		check_eq(Network13.count_check(w) + Stock13.check(w) + Network13.Maglev13.check(w) + Network13.Grid13.check(w), [], "%s: the books balance" % id)


## Enemy soldiers take the terminal floor of Bunker 2 by the game's own raid, through an exit bored from it. What needs that terminal is refused to everybody, in words; the
## trains and lines stay their owner's: he may hold the train and switch the line. (A raid never changes the owner of a bunker: rule 2 above does that by hand.)
func test_rule2_a_terminal_taken_by_enemy_soldiers() -> void:
	for id in ["human_b", "machine"]:   # the sides whose soldiers raid bunkers (Raids13)
		var w := scene()
		w.factions[1].faction_def = id
		w.factions[1].stage = 10
		var e := b(w, "b")
		var a := b(w, "a")
		var floor: Dictionary = Network13.Maglev13.floor_of(w, Network13.Maglev13.terminal(w, int(e.id)))
		var exit := _exit_cell(w, e)
		if not check(exit != Vector2i.MAX, "a place for the exit"):
			continue
		floor.surface_exit = exit
		w.run_ticks(maxi(0, 600 - w.tick))
		check_eq(Network13.Maglev13.shut(w, Network13.Maglev13.terminal(w, int(e.id))), "", "before: the terminal works")
		for i in 8:
			var man := w.spawn_unit("rifleman" if id == "human_b" else Content.role(id, "infantry"), 1, Vector2(exit) + Vector2(0.5 + 0.7 * (i % 4), 1.5 + 0.7 * (i / 4)))
			w.entities[man].order = {"type": P13.RAID_STANCE}   # they stay by the exit
		for i in 3000:
			if floor.has("occupied_by"):
				break
			w.step()
		if not check(int(floor.get("occupied_by", -1)) == 1, "%s soldiers hold the terminal floor (tick %d)" % [id, w.tick]):
			continue
		var train: int = Network13.Maglev13.MagTrains13.rows(w, 0).filter(func(t): return int(t.home) == int(e.id)).map(func(t): return int(t.id))[1]
		var ifv := parked(e, "a_apc")   # the two IFVs belong to the first train
		var need := [
			order("maglev13_send", e, {"to": int(a.id), "load": {"goods": {"ore": 100}}}), order("maglev13_send", a, {"to": int(e.id), "load": {"goods": {"ore": 100}}}),
			order("maglev13_bay", e, {"bay": "A1:0", "open": false}), order("maglev13_table", e, {"table": "T2", "car": 0, "to": "siding"}),
			order("maglev13_train", e, {"cars": ["mag_supply"]}), order("maglev13_module", e, {"module": "weapons"}), order("maglev13_module", e, {"module": "storage", "act": "in", "unit_id": ifv}),
			order("maglev13_service", e, {"unit_id": ifv}), order("maglev13_on", e, {"part": "storage", "on": false}), order("grid13_set", e, {"share": false}), order("grid13_set", e, {"reserve": 80}),
			order("network13_ship", e, {"to_bunker": int(a.id), "key": "ore", "pallets": 1, "by": "maglev"}), order("network13_send_vehicle", e, {"vehicle_id": ifv, "to_bunker": int(a.id), "by": "maglev"}),
		]
		for cmd in need:
			var why := w.preview_command(cmd)
			check(why.contains("Raiders are on"), "%s, the owner: %s says why: \"%s\"" % [id, _name(cmd), why])
		_all_refused(w, need, "%s hold it, the owner" % id)
		var his := [{"type": "maglev13_order", "issuer": 0, "train_id": train, "act": "hold"}, {"type": "grid13_line", "issuer": 0, "link_id": link(w, "a", "b"), "on": false}]
		_all_refused(w, (need + his).map(func(cmd): return cmd.merged({"issuer": 1}, true)), "%s hold it, the captor" % id)
		for cmd in his:
			check_eq(w.preview_command(cmd), "", "%s: the owner may still give %s" % [id, _name(cmd)])
			w.submit(cmd)
		w.step()
		check_eq(of(w.events, "CommandRejected"), [], "%s: hold and switch are carried out" % id)
		check(bool(w.sys_state.rail13.trains[train].hold), "the train is on Hold")
		w.run_ticks(60)
		var out: Dictionary = w.sys_state.grid13.bunkers.get(int(e.id), {})
		check_eq([int(out.get("in", 0)), int(out.get("out", 0))], [0, 0], "%s: nothing is shared through it" % id)
		check_eq(Network13.count_check(w) + Stock13.check(w) + Network13.Maglev13.check(w) + Network13.Grid13.check(w), [], "%s: the books balance" % id)


## The nearest open ground at least 7.5 tiles from every entrance.
static func _exit_cell(w: SimWorld, e: Dictionary) -> Vector2i:
	for d in range(8, 16):
		for c in P13._ring(e.cell, d):
			if S8._open(w, Rect2i(c, Vector2i(4, 4))) and w.entities.values().all(func(x): return String(x.kind) != "building" or not S8.Foot13.rect(x).grow(2).intersects(Rect2i(c, Vector2i(4, 4)))) \
					and w.entities.values().all(func(x): return String(x.get("def", "")) != "a_understrike_entrance" or (x.pos as Vector2).distance_to(Vector2(c)) >= 7.5):
				return c
	return Vector2i.MAX


func test_rule3_an_editor_building_carries_no_terminal() -> void:
	var w := scene()
	var cmds := _orders(w)
	for def in ["power_plant", "barracks", "a_anvil_drop_facility"]:
		var id := -1
		for e in w.entities.values():
			if String(e.kind) == "building" and int(e.owner) == 0 and (String(e.def) == def or def == "barracks" and String(e.def) != "a_understrike_entrance" and id < 0):
				id = int(e.id)
		if id < 0:
			continue
		for cmd in cmds:
			if cmd.has("building_id"):
				check(w.preview_command(cmd.merged({"building_id": id}, true)) != "", "%s on a surface building is refused" % _name(cmd))
	# an entrance set down by the map editor: one floor or none, no terminal
	var spot: Vector2i = b(w, "a").cell
	var e: Dictionary = w.entities[w.spawn_building("a_understrike_entrance", 0, spot + Vector2i(4, 4), true)]
	for cmd in cmds:
		if cmd.has("building_id") and String(cmd.type) != "maglev13_layout":
			check(w.preview_command(cmd.merged({"building_id": int(e.id)}, true)) != "", "%s on an editor's bunker is refused" % _name(cmd))
	_all_refused(w, cmds.filter(func(c): return c.has("building_id") and String(c.type) != "maglev13_layout").map(func(c): return c.merged({"building_id": int(e.id)}, true)), "an editor's bunker")


func test_rule5_instant_build_and_difficulty_open_nothing() -> void:
	var w := scene()
	var cmds := _orders(w)
	for difficulty in Content.rules().ai_difficulties.keys():
		for instant in [false, true]:
			w.cfg.instant_build = instant
			w.cfg.ai_difficulty = difficulty
			for id in others():
				w.factions[0].faction_def = id
				check(cmds.all(func(cmd): return w.preview_command(cmd) != ""), "%s, instant %s, %s: all refused" % [id, instant, difficulty])
	w.factions[0].faction_def = HUMAN_A
	w.factions[0].stage = 9
	for cmd in cmds:
		if String(cmd.type).begins_with("maglev13_") or String(cmd.type).begins_with("grid13_"):
			check(w.preview_command(cmd).contains("Stage 10"), "%s at Stage 9: %s" % [_name(cmd), w.preview_command(cmd)])


func test_rule6_an_old_save_gains_nothing() -> void:
	var w: SimWorld = SaveSystem.load(FIXTURE)
	if not check(w != null, "the G12 fixture loads"):
		return
	var cmds := _orders(scene())
	for flags in [[], FLAGS]:
		for flag in flags:
			w.cfg[flag] = true
		for cmd in cmds:
			check(w.preview_command(cmd) != "", "an old save, flags %s: %s is refused" % [not flags.is_empty(), _name(cmd)])
		_all_refused(w, cmds, "an old save")
		w.run_ticks(100)
		for key in ["maglev13", "grid13", "far13"]:
			check(not w.sys_state.has(key), "%s does not appear" % key)
		check_eq([Network13.Maglev13.page(w, 0), Network13.Grid13.page(w, 0)], [{}, {}], "no page")


func test_rule7_the_computer_player_never_gives_them() -> void:
	for dir in ["res://sim/ai", "res://sim/systems"]:
		for path in DirAccess.get_files_at(dir):
			if path.ends_with(".gd") and (dir.ends_with("ai") or path.begins_with("ai_") or path.contains("_ai")):
				var text := FileAccess.get_file_as_string(dir.path_join(path))
				check(["maglev13_", "grid13_"].all(func(p): return not text.contains("\"" + p)), "%s names no order of slice 9" % path)


# ---------------------------------------------------------------- wrong types
const NUMBER := [TYPE_INT, TYPE_FLOAT]
## Written out here, not read from the sim. Every other field is an id or a count: a number.
const TYPES := {"cars": [TYPE_ARRAY], "load": [TYPE_DICTIONARY], "name": [TYPE_STRING], "act": [TYPE_STRING], "bay": [TYPE_STRING], "table": [TYPE_STRING], "to:maglev13_table": [TYPE_STRING],
	"module": [TYPE_STRING], "part": [TYPE_STRING], "open": [TYPE_BOOL], "on": [TYPE_BOOL], "share": [TYPE_BOOL], "cancel": [TYPE_BOOL], "drop": [TYPE_BOOL], "key": [TYPE_STRING], "by": [TYPE_STRING],
	"kind": [TYPE_STRING], "count": [TYPE_INT, TYPE_FLOAT, TYPE_STRING], "source": [TYPE_INT, TYPE_FLOAT, TYPE_NIL]}
const JUNK := ["x", "", [], [1], ["mag_supply", 5], {}, {"a": 1}, {"goods": 5}, {"goods": {"ore": "x"}}, {"vehicles": ["x"]}, {"squads": [null]}, {"crafts": {}}, null, true, 1, 1.5, Vector2i(1, 2), NAN, INF, -INF, -1, 1000000000000]
const MAYBE := {"maglev13_module": ["on", "cancel", "act", "unit_id"], "maglev13_layout": ["drop", "cars"], "maglev13_send": ["cars"], "maglev13_order": ["to"], "maglev13_heavy": ["unit_id"], "grid13_set": ["share", "reserve"]}

func test_wrong_types_in_every_field_change_nothing() -> void:
	var w := scene()
	var bad: Array = []
	for cmd in _orders(w):
		for field in cmd.keys() + MAYBE.get(cmd.type, []):
			if field in ["type", "issuer"]:   # who gives it is stamped by the game; the slice's own two judges are asked below
				continue
			var types: Array = TYPES.get("%s:%s" % [field, cmd.type], TYPES.get(field, NUMBER))
			for value in JUNK:
				var asked: Dictionary = cmd.duplicate(true)
				asked[field] = value
				var why := w.preview_command(asked)
				if not types.has(typeof(value)):
					check(why != "", "%s, %s = %s is refused" % [_name(cmd), field, str(value)])
				if why != "":
					bad.append(asked)
		for judge in ["maglev13_", "grid13_"].filter(func(p): return String(cmd.type).begins_with(p)):
			for value in JUNK.filter(func(v): return not typeof(v) in NUMBER):
				var from: Dictionary = cmd.merged({"issuer": value}, true)
				check_eq((Network13.Maglev13 if judge == "maglev13_" else Network13.Grid13).validate_command(w, from), INVALID, "%s from %s" % [_name(cmd), str(value)])
	check(bad.size() > 1000, "%d wrong orders" % bad.size())
	_all_refused(w, bad, "wrong types")


func test_missing_fields_and_odd_numbers() -> void:
	var w := scene()
	var bad: Array = []
	for cmd in _orders(w):
		for field in cmd.keys():
			if field in ["type", "issuer", "by", "kind", "count"] or cmd.type == "grid13_set" and field != "building_id" or cmd.type == "maglev13_layout" and field == "building_id" \
					or cmd.type == "network13_keep" and field == "source" or cmd.has("module") and field in ["act", "unit_id"]:
				continue
			var less: Dictionary = cmd.duplicate(true)
			less.erase(field)
			check(w.preview_command(less) != "", "%s without %s is refused" % [_name(cmd), field])
			bad.append(less)
		for field in cmd.keys().filter(func(f): return String(f).ends_with("_id") or f in ["to", "from", "to_bunker", "car"]):
			for n in [-1, 999999, 1.5, NAN, INF, -INF, 1000000000000, 9223372036854775807]:
				if cmd.type == "maglev13_layout" or cmd.type == "maglev13_table" and field == "to":
					continue
				var odd: Dictionary = cmd.merged({field: n}, true)
				check(w.preview_command(odd) != "", "%s, %s = %s is refused" % [_name(cmd), field, str(n)])
				bad.append(odd)
	for n in [-1, 101, NAN, INF, -INF]:
		bad.append(order("grid13_set", b(w, "a"), {"reserve": n}))
		check(w.preview_command(bad[-1]) != "", "a reserve of %s" % str(n))
	for goods in [{"ore": 0}, {"ore": -5}, {"ore": 1.5}, {"ore": NAN}, {"gold": 5}, {5: 5}, {"ore": INF}]:
		bad.append(order("maglev13_send", b(w, "b"), {"to": int(b(w, "a").id), "load": {"goods": goods}}))
		check(w.preview_command(bad[-1]) != "", "a load of %s" % str(goods))
	for cars in [[], ["mag_nose"], ["mag_supply", "mag_supply", "mag_supply", "mag_supply", "mag_supply", "mag_supply", "mag_supply"], ["mag_wyvern", "mag_wyvern"], ["rail_box"]]:
		bad.append(order("maglev13_train", b(w, "d"), {"cars": cars}))
		check(w.preview_command(bad[-1]) != "", "a train of %s" % str(cars))
	_all_refused(w, bad, "missing fields and odd numbers")


# ---------------------------------------------------------------- hidden information
## Every page of the slice side `fid` can ask for, and what the older pages carry of it.
func _pages(w: SimWorld, fid: int) -> Array:
	var Mag: GDScript = Network13.Maglev13
	return [Mag.page(w, fid), Network13.Grid13.page(w, fid), Mag.MagTrains13.rows(w, fid)]


## With a foreign bunker of its own in the match, so that its pages are not empty for want of one.
func test_the_other_side_reads_nothing() -> void:
	for id in [HUMAN_A, "machine"]:
		var w := scene()
		w.run_ticks(200)
		w.factions[1].faction_def = id
		w.factions[1].stage = 10
		var mine := b(w, "a")
		var names: Array = w.sys_state.network13.bunkers.values().map(func(r): return String(r.name))
		var ids: Array = w.sys_state.network13.bunkers.keys() + w.sys_state.rail13.trains.keys() + w.sys_state.rail13.tracks.keys()
		for page in _pages(w, 1):
			var text := str(page)
			check(names.all(func(n): return not text.contains(n)), "%s: no bunker's name: %s" % [id, text.left(200)])
			check(ids.all(func(n): return not RegEx.create_from_string("\\b%d\\b" % int(n)).search(text)), "%s: no bunker, train or track: %s" % [id, text.left(200)])
		# an order about something that is there says what it says about a number that is nobody's
		for cmd in _orders(w):
			var theirs: Dictionary = cmd.merged({"issuer": 1}, true)
			for field in ["building_id", "link_id", "train_id", "to", "from", "to_bunker", "source", "unit_id", "vehicle_id", "floor_id"]:
				if theirs.has(field) and typeof(theirs[field]) == TYPE_INT:
					var none: Dictionary = theirs.merged({field: 999999}, true)
					if field in ["building_id", "link_id", "train_id", "from"]:
						check_eq(w.preview_command(theirs), w.preview_command(none), "%s, %s: %s tells nothing" % [id, _name(cmd), field])
		check(not mine.is_empty(), "the bunkers stand")


## A Modern Human enemy with a terminal of its own names our trains, bunkers and links in its orders: the same words as for a number that is nobody's.
func test_an_enemy_with_a_terminal_of_its_own_learns_nothing_from_refusals() -> void:
	var w := scene()
	w.factions[1].faction_def = HUMAN_A
	w.factions[1].stage = 10
	for which in ["f", "i"]:   # two of the bunkers with their link are the enemy's
		var e := b(w, which)
		e.owner = 1
		Network13.Maglev13.terminal(w, int(e.id)).owner = 1
	for other in [link(w, "b", "f"), link(w, "b", "i")]:
		w.sys_state.rail13.tracks.erase(other)
		w.sys_state.grid13.lines.erase(other)
	var lid := link(w, "f", "i")
	w.sys_state.network13.links[lid].owner = 1
	w.sys_state.rail13.tracks[lid].owner = 1
	Network13.Maglev13.MagTrains13.add(w, int(b(w, "f").id), ["mag_supply"])
	w.run_ticks(40)
	var home := int(b(w, "f").id)
	var a := int(b(w, "a").id)
	var train: int = w.sys_state.rail13.trains.keys().min()
	for pair in [
			[{"type": "maglev13_send", "building_id": home, "load": {"goods": {"ore": 5}}}, "to", a],
			[{"type": "maglev13_order", "act": "hold"}, "train_id", train], [{"type": "maglev13_order", "act": "home", "to": home}, "train_id", train],
			[{"type": "maglev13_take_up"}, "link_id", link(w, "a", "d")], [{"type": "grid13_line", "on": false}, "link_id", link(w, "a", "d")],
			[{"type": "rail13_lay", "kind": "maglev"}, "link_id", link(w, "a", "d")],
			[{"type": "maglev13_service", "building_id": home}, "unit_id", parked(b(w, "a"), "ifv")], [{"type": "maglev13_heavy", "building_id": home, "act": "lift"}, "unit_id", parked(b(w, "a"), "ifv")],
			[{"type": "grid13_set", "share": true}, "building_id", a], [{"type": "grid13_repair"}, "building_id", int(b(w, "g").id)],
			[{"type": "network13_ship", "building_id": home, "key": "ore", "pallets": 1, "by": "maglev"}, "to_bunker", a],
			[{"type": "network13_keep", "building_id": home, "key": "ore", "amount": 50, "by": "maglev"}, "source", a],
			[{"type": "evac13_start", "from": home, "count": "all", "by": "maglev"}, "to", a]]:
		var real := w.preview_command(pair[0].merged({"issuer": 1, pair[1]: pair[2]}, true))
		check(real != "", "%s about ours is refused" % pair[0].type)
		check_eq(real, w.preview_command(pair[0].merged({"issuer": 1, pair[1]: 999999}, true)), "%s, %s: nothing is told" % [pair[0].type, pair[1]])
	var ours: Array = ["a", "b", "c", "d", "e", "g", "h", "j"].map(func(k): return String(w.sys_state.network13.bunkers[int(b(w, k).id)].name))
	for page in _pages(w, 1):
		check(not page.is_empty(), "the enemy has its own page")
		for n in ours:
			check(not RegEx.create_from_string(n + "\\b").search(str(page)), "its pages do not name %s" % n)
	check(str(_pages(w, 1)[0]).contains(String(w.sys_state.network13.bunkers[home].name)), "but its own bunker")


func test_events_go_to_their_owner_only() -> void:
	var w := scene()
	for cmd in _orders(w):
		w.submit(cmd)
	var seen := {}
	for i in 2200:
		w.step()
		for ev in w.events:
			if EVENTS.any(func(p): return String(ev.type).begins_with(p)):
				seen[String(ev.type)] = true
				check_eq(ev.get("owners"), [0], "%s is for its owner" % ev.type)
	check(seen.size() >= 8, "seen: %s" % str(seen.keys()))
