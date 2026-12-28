extends "res://tests/rail13_base.gd"
## G13 slice 7 VEH-01: vehicle designs. Saving, legality, price, the copy a vehicle carries, and that every effect is felt in the running match: two equal
## worlds, one with and one without the packages, and what then happens in them is compared.

const SaveSystem = preload("res://sim/save_system.gd")
const D := preload("res://sim/systems/design13.gd")
const CS7 := preload("res://sim/systems/content13_s7.gd")
const Attack13 := preload("res://sim/systems/air_attack13.gd")
const BAD := "This order is not valid."
const TANK := {"armour": "plates", "top": "mast"}


func _design_world(extra := {}) -> SimWorld:
	return _world({"design13": true}.merged(extra, true))


func _do(w: SimWorld, cmd: Dictionary) -> String:
	return rejected_reason(do_cmd(w, int(cmd.get("issuer", 0)), cmd))


func _save(w: SimWorld, name: String, base := "mbt", packs := TANK, extra := {}) -> String:
	return _do(w, {"type": "design13_save", "name": name, "base": base, "packs": packs}.merged(extra, true))


func _fit(w: SimWorld, unit: Dictionary, packs: Dictionary) -> void:
	check_eq(D.legal(w, int(unit.owner), String(unit.def), packs), "", "%s on %s is legal" % [packs, unit.def])
	D.fit(w, unit, packs, "Test", 1, D.price(String(unit.def), packs))


## Open ground in the middle of the map.
func _mid(w: SimWorld) -> Vector2:
	return Vector2(int(w.map.w) / 2 + 0.5, int(w.map.h) / 2 + 0.5)


func _clear(w: SimWorld) -> void:
	for id in w.entities.keys():
		if w.entities[id].kind == "unit":
			w.destroy(id, "test")
	w.step()


# ---------------------------------------------------------------- the rule
func test_the_rule_needs_the_network() -> void:
	var c := SimWorld.default_config()
	check_eq(SimWorld.validate_config(c.merged({"design13": true})), "design13 needs network13.", "design13 alone")
	check_eq(SimWorld.validate_config(c.merged({"design13": 1, "network13": true})), "design13 must be true or false.", "a number")
	check_eq(SimWorld.validate_config(c.merged({"design13": true, "network13": true})), "", "with the network")
	var both := "practice13_s7 needs practice13 and design13."
	check_eq(SimWorld.validate_config(c.merged({"network13": true, "practice13_s7": true, "design13": true})), both, "practice alone")
	check_eq(SimWorld.validate_config(c.merged({"network13": true, "practice13_s7": true, "practice13": true})), both, "practice without designs")
	check_eq(SimWorld.validate_config(c.merged({"network13": true, "practice13_s7": true, "practice13": true, "design13": true})), "", "practice")


func test_off_writes_nothing() -> void:
	var w := _world()
	w.spawn_unit("mbt", 0, _mid(w))
	for type in CS7.ORDERS:
		check(_do(w, _sample(w, type)) != "", "%s is refused" % type)
	check_eq(_save(w, "Alpha"), "Designs, blueprints and templates are not on in this match.", "in words")
	w.run_ticks(200)
	for key in ["design13", "retrofit13", "blueprint13", "reorg13"]:
		check(not w.sys_state.has(key), "no state %s" % key)
	for id in w.entities:
		check(not w.entities[id].has("design13") and not w.entities[id].has("d13mv"), "no key on a unit")
	check_eq(D.legal(w, 0, "mbt", TANK), "Vehicle designs are not on in this match.", "legal() says so too")
	check_eq(D.page(w, 0), {}, "no page")


## The rule on and not used: the whole match runs as without it, but for the one empty state.
func test_on_and_unused_changes_nothing_else() -> void:
	var runs: Array = []
	for on in [false, true]:
		var c := {"network13": true, "seed": 5}
		if on:
			c.design13 = true
		var w := make_world(c, true)
		w.run_ticks(1500)
		var d := w.to_dict().duplicate(true)
		if on:
			check_eq(d.sys_state.design13, {"ver": 1, "next": 1, "n_sight": 0, "n_kit": 0, "sides": {}}, "the empty state")
			d.sys_state.erase("design13")
			d.cfg.erase("design13")
		runs.append(var_to_bytes(d).hex_encode().sha256_text())
	check_eq(runs[0], runs[1], "equal state after 1500 ticks")


# ---------------------------------------------------------------- saved designs
func test_save_change_rename_delete() -> void:
	var w := _design_world()
	check_eq(_save(w, "  Breakthrough "), "", "saved")
	check_eq(D.design(w, 0, 1), {"id": 1, "name": "Breakthrough", "base": "mbt", "packs": TANK, "v": 1}, "as ordered, blanks cut")
	check_eq(w.events.filter(func(e): return e.type == "Design13Saved").map(func(e): return [e.owners, e.changed]), [[[0], false]], "told to its own side")
	check_eq(_save(w, "breakthrough", "ifv", {"drive": "engine"}), "You already have a design with that name.", "the name is taken")
	check_eq(_save(w, "Scout", "ifv", {"drive": "engine"}), "", "a second one")
	check_eq(_save(w, "Breakthrough", "mbt", {"front": "nose"}, {"design_id": 1}), "", "changed under its own name")
	check_eq([D.design(w, 0, 1).packs, D.design(w, 0, 1).v], [{"front": "nose"}, 2], "the change")
	check_eq(_do(w, {"type": "design13_rename", "design_id": 2, "name": "Breakthrough"}), "You already have a design with that name.", "rename to a taken name")
	check_eq(_do(w, {"type": "design13_rename", "design_id": 2, "name": "Recon"}), "", "renamed")
	check_eq(D.design(w, 0, 2).name, "Recon", "the new name")
	check_eq(_do(w, {"type": "design13_delete", "design_id": 1}), "", "deleted")
	check_eq(D.design(w, 0, 1), {}, "gone")
	for cmd in [{"type": "design13_delete", "design_id": 1}, {"type": "design13_rename", "design_id": 1, "name": "X"}, {"type": "design13_save", "design_id": 1, "name": "X", "base": "mbt", "packs": TANK}]:
		check_eq(_do(w, cmd), "That design is gone.", "%s of a deleted one" % cmd.type)
	check_eq(_save(w, "Next"), "", "after a deletion")
	check_eq(D.designs(w, 0).keys(), [2, 3], "an id is never used again")
	_do(w, {"type": "design13_delete", "design_id": 2})
	_do(w, {"type": "design13_delete", "design_id": 3})
	check_eq(w.sys_state.design13.sides, {}, "nothing left behind")


func test_names_and_the_limit() -> void:
	var w := _design_world()
	for name in ["", "   ", "x".repeat(25), "a\nb", "a\tb", "ab" + char(0x202E) + "c", "a" + char(0x200B), char(127) + "a"]:
		check_eq(_save(w, name), "Give the design a name of 1 to 24 letters.", "name %s" % name.c_escape())
	for i in 24:
		check_eq(_save(w, ("Übung %d " % i) + "x".repeat(24 - ("Übung %d " % i).length())), "", "design %d with 24 letters" % i)
	check_eq(_save(w, "One more"), "You can keep 24 designs. Delete one first.", "the 25th")
	check_eq(_save(w, "One more", "mbt", TANK, {"design_id": 5}), "", "a change is no new one")


func test_a_vehicle_keeps_its_own_copy() -> void:
	var w := _design_world()
	_save(w, "Alpha")
	var a: Dictionary = w.entities[w.spawn_unit("mbt", 0, _mid(w))]
	var b: Dictionary = w.entities[w.spawn_unit("mbt", 0, _mid(w) + Vector2(3, 0))]
	var d := D.designs(w, 0)[1] as Dictionary
	for unit in [a, b]:
		D.fit(w, unit, d.packs, d.name, 1, D.price("mbt", d.packs))
	check_eq(a.design13, {"id": 1, "name": "Alpha", "packs": TANK, "paid": {"credits": 260, "salvage": 100, "ore": 50}}, "what a fitted tank carries")
	check(not is_same(a.design13.packs, b.design13.packs) and not is_same(a.design13.packs, d.packs) and not is_same(a.design13, b.design13), "each its own")
	check_eq(_save(w, "Beta", "mbt", {"drive": "engine"}, {"design_id": 1}), "", "the design changes")
	check_eq([a.design13.packs, a.design13.name], [TANK, "Alpha"], "the tank does not")
	_do(w, {"type": "design13_delete", "design_id": 1})
	check_eq(D.words(a), ["Armour Plates", "Sensor Mast"], "nor when the design is deleted")
	a.design13.packs.erase("top")
	check_eq(b.design13.packs, TANK, "a change to one tank leaves the other")


func test_a_design_keeps_nothing_of_the_order() -> void:
	var w := _design_world()
	var mine := {"top": "mast", "armour": "plates"}   # the places the other way round
	D.apply(w, {"type": "design13_save", "issuer": 0, "name": "Alpha", "base": "mbt", "packs": mine})
	check_eq((D.designs(w, 0)[1].packs as Dictionary).keys(), ["armour", "top"], "the places in their fixed order: equal designs are equal in a save")
	mine.clear()
	check_eq(D.design(w, 0, 1).packs, TANK, "whoever gave the order may change his list afterwards")


func test_back_to_standard_leaves_no_trace() -> void:
	var w := _design_world()
	var plain := _design_world()
	for def in ["mbt", "a_mb_ironclad"]:
		var id := w.spawn_unit(def, 0, _mid(w))
		plain.spawn_unit(def, 0, _mid(plain))
		var unit: Dictionary = w.entities[id]
		var packs := {"branch": "ram_prow", "drive": "engine", "systems": "field_kit"} if def != "mbt" else {"armour": "slat", "top": "mast", "front": "nose", "drive": "engine", "systems": "optics"}
		_fit(w, unit, packs)
		check(unit.has("d13mv") and w.state_hash() != plain.state_hash(), "%s is fitted" % def)
		D.fit(w, unit, {}, "", -1, {})
		check_eq(w.state_hash(), plain.state_hash(), "%s: the state of a match that never had packages" % def)


# ---------------------------------------------------------------- legality and price
func test_every_base_place_and_package() -> void:
	var w := _design_world()
	var groups := {}
	for base in CS7.HULLS:
		groups[CS7.HULLS[base]] = int(groups.get(CS7.HULLS[base], 0)) + 1
	check_eq(groups, {"armoured": 14, "truck": 14, "inside": 14 + 1 + 12 + 3, "borer": 12}, "bases by class")
	check_eq(CS7.HULLS.keys().filter(func(b): return not D.bases().has(b)).filter(func(b): return not String(b).begins_with("a_g13_")), [], "every base is in the content, but for slice 6's")
	for base in D.bases():
		var def := Content.unit(base)
		check_eq([def.faction, def.move_class], ["human_a", "vehicle"], "%s is a Modern Human ground vehicle" % base)
		var group := String(CS7.HULLS[base])
		check_eq(SimWorld.Understrike11.is_borer(base), group == "borer", "%s: borer or not" % base)
		for slot in CS7.SLOT_ORDER:
			for pid in CS7.PACKS.keys() + CS7.BRANCHES.keys():
				var want := false
				match group:   # the table of the contract, section 3, written out a second time
					"armoured":
						want = {"armour": ["plates", "slat"], "top": ["mast", "cage"], "drive": ["engine", "springs"], "systems": ["optics", "field_kit"],
							"front": ["nose"] if base in ["mbt", "ifv", "a_old_tank", "a_laser_tank", "g71_hunter_tank", "a_apc", "g7_cn_strike_apc", "g7_op_tactical_apc"] else []}.get(slot, []).has(pid)
					"truck":
						want = {"armour": ["plates"], "drive": ["engine", "springs"], "systems": ["optics", "field_kit"]}.get(slot, []).has(pid)
					"inside":
						want = {"drive": ["engine", "springs"], "systems": ["optics", "field_kit"]}.get(slot, []).has(pid)
					"borer":
						want = {"drive": ["engine", "springs", "quiet"], "systems": ["optics", "field_kit"]}.get(slot, []).has(pid)
						want = want or (slot == "branch" and String(CS7.BRANCHES.get(pid, {}).get("base", "")) == base)
				if pid == "optics" and String(def.get("weapon", "")) == "":
					want = false
				var why := D.legal(w, 0, base, {slot: pid})
				check(want == (why == ""), "%s, %s on %s: wanted %s, got '%s'" % [base, pid, slot, want, why])


func test_reasons() -> void:
	var w := _design_world()
	var rows := [
		["rifleman", {"armour": "plates"}, "This vehicle cannot take packages."], ["g7_cn_barrier", TANK, "This vehicle cannot take packages."],
		["a_paladin", TANK, "This vehicle cannot take packages."], ["a_ua01_wyvern", TANK, "This vehicle cannot take packages."], ["", TANK, "This vehicle cannot take packages."],
		["logistics_truck", {"top": "mast"}, "The %s has no roof place." % Content.unit("logistics_truck").name],
		["a_ugv", {"armour": "plates"}, "The %s has no armour place." % Content.unit("a_ugv").name],
		["a_spaag", {"front": "nose"}, "The %s has no front place." % Content.unit("a_spaag").name],
		["mbt", {"wings": "plates"}, "The %s has no wings place." % Content.unit("mbt").name],
		["mbt", {"armour": "blade"}, "Unknown package."], ["mbt", {"armour": "mast"}, "The Sensor Mast does not fit the %s." % Content.unit("mbt").name],
		["logistics_truck", {"armour": "slat"}, "The Slat Cage does not fit the %s." % Content.unit("logistics_truck").name],
		["logistics_truck", {"systems": "optics"}, "The Better Optics does not fit the %s." % Content.unit("logistics_truck").name],
		["a_mb_viper", {"branch": "deep_echo"}, "The Deep Echo does not fit the %s." % Content.unit("a_mb_viper").name],
		["mbt", {"drive": "quiet"}, "The Quiet Running does not fit the %s." % Content.unit("mbt").name], ["mbt", {}, "Choose at least one package."],
	]
	for r in rows:
		check_eq(_save(w, "X", r[0], r[1]), r[2], "%s with %s" % [r[0], r[1]])
	check_eq(D.designs(w, 0), {}, "nothing was saved")
	var no_rail := make_world({"network13": true, "design13": true})
	check(D.legal(no_rail, 0, "a_mb_viper", {"drive": "quiet"}).begins_with("Quiet Running has no use in this match"), "Quiet Running only where borers are heard")
	check(not D.offered(no_rail, 0, "a_mb_viper").drive.has("quiet") and D.offered(w, 0, "a_mb_viper").drive.has("quiet"), "and it is only offered there")


func test_price_and_time() -> void:
	check_eq(D.price("mbt", {}), {"credits": 0, "salvage": 0, "ore": 0}, "standard costs nothing")
	check_eq([D.price("mbt", TANK), D.ticks("mbt", TANK)], [{"credits": 260, "salvage": 100, "ore": 50}, 540], "plates and mast")
	check_eq([D.price("a_mb_wraith", {"branch": "deep_echo"}), D.ticks("a_mb_wraith", {"branch": "deep_echo"})], [{"credits": 140, "salvage": 0, "ore": 30}, 200], "40 % of 350 and 70, half of 20 s")
	check_eq(D.price("a_mb_badger", {"branch": "full_squad", "drive": "quiet"}), {"credits": 380, "salvage": 30, "ore": 100}, "a branch and a package")
	for pid in CS7.BRANCHES:
		var row: Dictionary = CS7.BRANCHES[pid]
		var def := Content.unit(row.base)
		check(int(D.price(row.base, {"branch": pid}).credits) > 0 and D.ticks(row.base, {"branch": pid}) > 0, "%s has a price" % pid)
		if row.how == "support":
			check_eq(int(def.understrike_support[row.field]), int(row.from), "%s: the borer's own number" % pid)
	check_eq([int(Content.unit("a_mb_viper").understrike_bore_ticks), int(Content.unit("a_mb_striker").understrike_bore_cooldown), int(Content.unit("a_mb_badger").cargo_slots)], [85, 600, 8], "and of the three values")
	check_eq(D.bases().filter(func(b): return D.recipe_of(b) == ""), ["a_g71_breacher", "a_g71_flame_tank", "g71_hunter_tank", "g7_cn_strike_apc", "g7_op_tactical_apc", "a_g71_mlrs",
		"g71_ugv_mg", "g71_purge_bot", "g71_robot_mule", "g8_cargo_carrier", "a_g71_drone_ambulance", "a_anvil_fuel_robot", "a_anvil_repair_mite"], "bases that can only be refitted")


func test_size_carrier_and_reach() -> void:
	var rows := {"a_command_vehicle": true, "a_g71_flame_tank": true, "a_mlrs": true, "a_guided_arty": true, "a_old_tank": true, "a_recon_car": true, "g71_hunter_tank": true,
		"ifv": true, "logistics_truck": true, "a_apc": false, "a_g71_breacher": false, "a_g71_mlrs": false, "a_mine_clearer": false}
	for base in rows:
		check(D.base_fits_carrier(base, {}), "%s rides the carrier" % base)
		check_eq(D.base_fits_carrier(base, {"armour": "plates"}), rows[base], "%s with plates" % base)
	check(not D.base_fits_carrier("ifv", {"armour": "slat"}) and D.base_fits_carrier("ifv", {"drive": "engine"}), "a slat cage is too wide, an engine is inside")
	check_eq(D.size_with("ifv", {"armour": "slat", "front": "nose", "top": "cage"}), Vector3(7.67, 3.88, 3.46), "length, width, height")
	var w := _design_world()
	var Sig = Network13.Signature13
	for base in Sig.REACH:
		var unit := {"def": base, "owner": 0, "design13": {"packs": {"drive": "quiet"}}}
		var r := int(Sig.REACH[base]) * 100
		check_eq(D.reach(unit, r), maxi(r - 100, mini(r, 300)), "%s is heard at %d" % [base, r])
	check_eq(D.preview(w, 0, "a_mb_striker", {"drive": "quiet"}).reach, 8.0, "in the preview")


# ---------------------------------------------------------------- who may
func test_other_sides_are_refused_and_get_the_plain_vehicle() -> void:
	for fac in Content.faction_ids().filter(func(f): return f != "human_a" and not String(f).begins_with("_")):
		var w := _design_world({"sides": [{"faction": "human_a", "ai": false}, {"faction": fac, "ai": false}]})
		for type in CS7.ORDERS:
			var cmd := _sample(w, type)
			cmd.issuer = 1
			check(_do(w, cmd) in ["Only Modern Human sides can do this.", "Not your building.", "No valid units selected."], "%s: %s refused" % [fac, type])
		check_eq(D.legal(w, 1, "mbt", TANK), "Only Modern Human sides can design vehicles.", "%s: legal()" % fac)
		check_eq([D.page(w, 1), D.preview(w, 1, "mbt", TANK)], [{}, {}], "%s: nothing to read" % fac)
		var unit: Dictionary = w.entities[w.spawn_unit("mbt", 0, _mid(w))]
		_fit(w, unit, {"armour": "plates", "top": "mast", "systems": "optics"})
		unit.owner = 1   # captured
		var foe := {"id": 9, "owner": 0, "pos": unit.pos + Vector2(4, 0), "def": "mbt", "kind": "unit"}
		check_eq([D.speed_mult(w, unit), D.sight_bonus(w, unit), D.accuracy_mult(w, unit), D.own_mult(w, foe, {}, unit)], [1.0, 0.0, 1.0, 1.0], "%s: a captured one is plain" % fac)
		check_eq(w.sys_state.design13.sides, {}, "%s: no state" % fac)


func test_enemies_know_only_what_they_see() -> void:
	var w := _design_world({"sides": [{"faction": "human_a", "ai": false, "team": 0}, {"faction": "human_a", "ai": false, "team": 1}]})
	_save(w, "Secret")
	check_eq(D.page(w, 0).designs.map(func(d): return d.name), ["Secret"], "its own side reads it")
	check_eq([D.page(w, 1).designs, D.designs(w, 1), D.design(w, 1, 1)], [[], {}, {}], "the other does not")
	check_eq(_do(w, {"type": "design13_delete", "issuer": 1, "design_id": 1}), "That design is gone.", "and cannot touch it")
	check_eq(_save(w, "Secret", "mbt", TANK, {"issuer": 1}), "", "nor learn of it by its name")
	var unit: Dictionary = w.entities[w.spawn_unit("mbt", 0, _mid(w))]
	_fit(w, unit, {"armour": "plates", "drive": "engine", "systems": "optics"})
	check_eq([D.seen(w, 0, unit).size(), D.seen(w, 1, unit)], [3, {"armour": "plates"}], "of an enemy tank one knows the plates")


func test_import_error() -> void:
	var good := {"ver": 1, "faction": "human_a", "designs": [{"name": "Alpha", "base": "mbt", "packs": TANK}]}
	Content.load_all()
	check_eq(D.import_error(good), "", "a good file")
	var bad := {"list": [], "no version": {}, "version 2": good.merged({"ver": 2}, true), "version 1.0": good.merged({"ver": 1.0}, true), "machine": good.merged({"faction": "machine"}, true),
		"no faction": {"ver": 1, "designs": []}, "more": good.merged({"credits": 500}), "designs": good.merged({"designs": {}}, true),
		"25": good.merged({"designs": range(25).map(func(i): return {"name": "N%d" % i, "base": "mbt", "packs": TANK})}, true)}
	for d in [{"name": "A", "base": "mbt", "packs": {"armour": "blade"}}, {"name": "A", "base": "m_crawler", "packs": TANK}, {"name": "A", "base": "mbt", "packs": {}}, {"name": "", "base": "mbt", "packs": TANK},
			{"name": "A", "base": "mbt", "packs": TANK, "paid": {}}, {"name": 5, "base": "mbt", "packs": TANK}, {"base": "mbt", "packs": TANK}, {"name": "A", "base": "mbt", "packs": ["plates"]}, 7]:
		bad[str(d)] = good.merged({"designs": [d]}, true)
	bad["twice"] = good.merged({"designs": [good.designs[0], good.designs[0]]}, true)
	for what in bad:
		check(D.import_error(bad[what]) != "", "%s is refused" % what)


# ---------------------------------------------------------------- orders: exact types
## A well-formed order of each kind.
func _sample(w: SimWorld, type: String) -> Dictionary:
	var out := {"type": type, "issuer": 0}
	for field in CS7.ORDERS[type]:
		if field != "to":
			out[field] = {"int": 1, "text": "mbt", "bool": true, "cell": Vector2i(20, 20), "ints": [], "packs": TANK.duplicate(), "blueprint": 1}[String(CS7.ORDERS[type][field]).trim_suffix("?")]
	if out.has("building_id"):
		out.building_id = int(w.buildings_of(0, "hq")[0].id)
	if out.has("unit_ids"):
		out.unit_ids = w.units_of(0).slice(0, 2).map(func(u): return int(u.id))
	return out


func test_every_order_is_routed_and_answers_in_words() -> void:
	var w := _design_world()
	var b: Dictionary = _bunkers(w, 1)[0]
	var kinds := ["design13_", "retrofit13_", "blueprint13_", "template13_", "reorg13_"]
	var registered := SimWorld.COMMANDS.keys().filter(func(t): return kinds.any(func(k): return String(t).begins_with(k)))
	registered.sort()
	var listed: Array = CS7.ORDERS.keys()
	listed.sort()
	check_eq(registered, listed, "the bus knows every order of the slice")
	for type in CS7.ORDERS:
		var cmd := _sample(w, type)
		if cmd.has("building_id"):
			check_eq(w.preview_command(cmd), "Select a bunker entrance you control.", "%s: at a building that is no bunker" % type)
			cmd.building_id = int(b.id)
		var why := _do(w, cmd)
		check(why != BAD and (why == "" or (why.ends_with(".") and why.length() > 12)), "%s answers: %s" % [type, why])


func test_wrong_types_are_refused_and_never_converted() -> void:
	var w := _design_world()
	var b: Dictionary = _bunkers(w, 1)[0]
	_save(w, "Alpha")
	var before := w.state_hash()
	var values := [null, 1, 1.0, "1", "", true, [], [1.0], ["1"], [null], {}, {"armour": 1}, {1: "plates"}, {"armour": ["plates"]}, Vector2(1, 1), Vector2i(1, 1), &"mbt"]
	for type in CS7.ORDERS:
		for field in CS7.ORDERS[type]:
			if field == "to":
				continue
			var kind := String(CS7.ORDERS[type][field])
			for v in values:
				var cmd := _sample(w, type)
				if cmd.has("building_id"):
					cmd.building_id = int(b.id)
				cmd[field] = v
				var ok := false
				match kind.trim_suffix("?"):
					"int": ok = v is int
					"text": ok = typeof(v) == TYPE_STRING
					"bool": ok = v is bool
					"cell": ok = v is Vector2i
					"ints": ok = v is Array and v.is_empty()
					"packs": ok = v is Dictionary and v.is_empty()
					"blueprint": ok = v is int or typeof(v) == TYPE_STRING
				check_eq(w.preview_command(cmd) == BAD, not ok, "%s.%s = %s" % [type, field, var_to_str(v)])
			var less := _sample(w, type)
			less.erase(field)
			check_eq(w.preview_command(less) == BAD, not kind.ends_with("?"), "%s without %s" % [type, field])
	for v in values:
		var q := {"type": "queue_unit", "issuer": 0, "building_id": int(b.id), "item": "a_mb_wraith", "design_id": v}
		check_eq(w.preview_command(q) == BAD, not v is int, "queue_unit with design_id %s" % var_to_str(v))
	check_eq(w.state_hash(), before, "nothing was changed by asking")


# ---------------------------------------------------------------- effects, felt in the match
## The first blow side 1's `shooter` lands on a `base` with these packages, `at` degrees off its bow. The dice are the same in every call.
func _blow(shooter: String, base: String, packs: Dictionary, at := 0.0, upgrades := [], dist := 5.0) -> float:
	var w := _design_world({"depth": true, "seed": 3})
	_clear(w)
	if not upgrades.is_empty():
		w.sys_state.depth12.up[0] = upgrades
	var t: Dictionary = w.entities[w.spawn_unit(base, 0, _mid(w))]
	if not packs.is_empty():
		_fit(w, t, packs)
	var src := w.spawn_unit(shooter, 1, Vector2(t.pos) + Vector2.from_angle(deg_to_rad(at)) * dist)
	for i in 400:
		t.facing = 0.0
		t.cd_ticks = 50   # it does not shoot back
		w.step()
		for ev in w.events:
			if ev.type == "Damage" and int(ev.target) == int(t.id) and int(ev.shooter) == src:
				return float(ev.get("amount", ev.get("damage", 0.0)))
	check(false, "%s never hit the %s" % [shooter, base])
	return 1.0


func _percent(shooter: String, packs: Dictionary, at := 0.0, upgrades := [], base := "mbt") -> int:
	return roundi(100.0 * _blow(shooter, base, packs, at, upgrades) / _blow(shooter, base, {}, at))


func test_armour_is_felt() -> void:
	check_eq(_percent("mbt", {"armour": "plates"}), 88, "plates against a tank gun")
	check_eq(_percent("mbt", {"armour": "slat"}), 100, "a slat cage does not stop a tank gun")
	check_eq(_percent("at_gunner", {"armour": "slat"}), 70, "but a rocket")
	check_eq(_percent("a_guided_arty", {"armour": "slat"}, 0.0, [], "ifv"), 70, "and a guided shell")
	check_eq(_percent("mbt", {"top": "cage"}), 100, "a roof cage does not stop a tank gun")
	check_eq(_percent("a_attack_heli", {"top": "cage"}), 70, "but a helicopter")
	check_eq(_percent("a_attack_heli", {"top": "cage", "armour": "slat"}), 49, "whose rockets meet both cages")
	check_eq([_percent("mbt", {"front": "nose"}), _percent("mbt", {"front": "nose"}, 90.0), _percent("mbt", {"front": "nose"}, 180.0)], [85, 100, 100], "nose armour: front, side, rear")
	check_eq(_percent("mbt", {"front": "nose", "armour": "plates"}), 75, "nose and plates")


func test_the_better_of_plates_and_the_sides_armour_counts() -> void:
	check_eq(_percent("mbt", {}, 0.0, ["applique"]), 85, "the side's add-on armour alone")
	check_eq(_percent("mbt", {"armour": "plates"}, 0.0, ["applique"]), 85, "with plates: 85 %, not 75 %")
	check_eq(_percent("mbt", {"armour": "plates", "front": "nose"}, 0.0, ["applique"]), 75, "plates and nose are better than it")
	check_eq(_percent("mbt", {"top": "mast"}, 0.0, ["applique"]), 85, "a mast takes nothing away")


## Bombs, strikes and slice 5's aircraft do not pass Combat's factors: they ask Design13.hit.
func test_blows_from_the_air_outside_combat() -> void:
	var lost: Array = []
	for packs in [{}, {"top": "cage"}, {"armour": "plates"}]:
		var w := _design_world({"seed": 3})
		_clear(w)
		var t: Dictionary = w.entities[w.spawn_unit("mbt", 0, _mid(w))]
		if not packs.is_empty():
			_fit(w, t, packs)
		var drone: Dictionary = w.entities[w.spawn_unit("g7_a_strike_drone", 1, Vector2(t.pos) + Vector2(1, 0))]
		var full := float(t.hp)
		SimWorld.Strikes.detonate(w, drone, t.pos, "ua_strix_warhead", 1.0, 0.0)
		var charge := full - float(t.hp)
		t.hp = full
		for i in 200:   # slice 5's aircraft: the first shot that hits
			Attack13.shoot(w, drone, "ua_wyvern_cannon", t, "")
			if float(t.hp) < full:
				break
		lost.append([charge, full - float(t.hp)])
	check(lost[0][0] > 0.0 and lost[0][1] > 0.0, "both hurt (%s)" % [lost[0]])
	for i in 2:
		check_eq([roundi(100.0 * lost[1][i] / lost[0][i]), roundi(100.0 * lost[2][i] / lost[0][i])], [70, 88], "%s: roof cage, plates" % ["a drone's charge", "an aircraft's gun"][i])


## The bombs of a G5 bomber: a third way that does not pass Combat.
func test_a_bomb_load_meets_plates_and_roof_cage() -> void:
	var lost: Array = []
	for packs in [{}, {"top": "cage"}, {"armour": "plates"}]:
		var w := _design_world({"seed": 3})
		_clear(w)
		var t: Dictionary = w.entities[w.spawn_unit("mbt", 0, _mid(w))]
		if not packs.is_empty():
			_fit(w, t, packs)
		var plane: Dictionary = w.entities[w.spawn_unit("a_attack_heli", 1, Vector2(t.pos) + Vector2(1, 0))]
		var full := float(t.hp)
		SimWorld.Air._strike(w, plane, {"phase": "out", "mission": {"pos": t.pos, "target_id": int(t.id)}}, {"payload": {"class": "artillery", "damage": 200, "splash": 2.0}})
		lost.append(full - float(t.hp))
	check(lost[0] > 0.0, "the bombs hurt (%s)" % [lost])
	check_eq([roundi(100.0 * lost[1] / lost[0]), roundi(100.0 * lost[2] / lost[0])], [70, 88], "roof cage, plates")


## Quiet Running where raiders listen: at the face of a real bore and at a floor's exit.
func test_quiet_running_is_not_heard_so_far() -> void:
	var sides: Array = SimWorld.default_config().sides.duplicate(true)
	sides[1].faction = "human_b"
	sides[1].ai = true
	var w := _design_world({"sides": sides})
	w.ai_state[1].next_think_tick = 1 << 40
	var rig = load("res://tests/test_borer13.gd").new()   # slice 4's bore
	var r: Dictionary = rig._bore(w)
	var Sig = Network13.Signature13
	var face: Vector2i = r.link.route[rig._face(r.link)]
	var plain: Array = Sig.reaches(w, r.link, [rig._face(r.link)])
	check_eq(plain, [36.0], "a Leviathan at its face: 6 tiles")
	_fit(w, r.lev, {"drive": "quiet"})
	check_eq(Sig.reaches(w, r.link, [rig._face(r.link)]), [25.0], "with Quiet Running 5")
	check(w.map.w > face.x, "on the map")
	var floor: Dictionary = r.a.understrike_floors[2]
	var site: Vector2i = SimWorld.Understrike11._breakthrough_site(w, r.a)
	var at := Vector2(site) + Vector2(0.5, 0.5)
	var titan := _park(w, r.a, "a_mb_leviathan", 2)
	floor.boring = {"cell": site, "ticks": 100000, "total": 100000, "borer": int(titan.id)}
	var u: Dictionary = w.entities[w.spawn_unit("rifleman", 1, at + Vector2(5.5, 0.0))]
	u.hp = 1.0e7
	w.run_ticks(21)
	check(w.is_visible(1, at), "it sees the place")
	var heard: Array = []
	for packs in [{}, {"drive": "quiet"}]:
		D.fit(w, titan, packs, "", -1, {})
		u.pos = at + Vector2(5.5, 0.0)
		w.sys_state.erase("signature13")
		w.tick -= w.tick % 20
		Sig.tick(w)
		heard.append(Sig.heard_exit(w, 1, int(floor.id)))
	check_eq(heard, [true, false], "an exit bored 5.5 tiles away")


func test_optics_hit_more_often() -> void:
	var hits := {}
	for key in ["plain", "optics", "thermals", "both"]:
		var w := _design_world({"depth": true, "seed": 11})
		_clear(w)
		if key in ["thermals", "both"]:
			w.sys_state.depth12.up[0] = ["thermals"]
		var e: Dictionary = w.entities[w.spawn_unit("mbt", 0, _mid(w))]
		var t: Dictionary = w.entities[w.spawn_unit("mbt", 1, _mid(w) + Vector2(6, 0))]
		if key in ["optics", "both"]:
			_fit(w, e, {"systems": "optics"})
		var s: Dictionary = SimWorld.Combat.stats(e)
		var f := D.accuracy_mult(w, e) * SimWorld.Depth12.shot_mult(w, e, s, t)
		check(absf(f - {"plain": 1.0, "optics": 1.08, "thermals": 1.1, "both": 1.1}[key]) < 1e-9, "%s: factor %s" % [key, f])
		check(absf(SimWorld.G6Hooks.accuracy_mult(w, e, s, t) / (1.08 if key == "optics" else 1.0) - 1.0) < 1e-9, "%s: through the hook" % key)
		var n := 0
		for i in 400:
			w.rng.state = i * 7919 + 1   # the same dice for all four
			e.cd_ticks = 0
			e.ammo = 40
			t.hp = t.max_hp
			w.events = []
			SimWorld.Combat._fire(w, e, s, t)
			n += _count(w.events.filter(func(ev): return bool(ev.get("hit", false))), "ShotFired")
		hits[key] = n
	check(int(hits.plain) < int(hits.optics) and int(hits.optics) < int(hits.thermals) and hits.thermals == hits.both, "hits of 400: %s" % hits)


func test_the_mast_sees_farther() -> void:
	var w := _design_world()
	_clear(w)
	var e: Dictionary = w.entities[w.spawn_unit("mbt", 0, _mid(w))]
	var far := Vector2(e.pos) + Vector2(10.5, 0)
	w.run_ticks(20)
	check(w.is_visible(0, far - Vector2(2, 0)) and not w.is_visible(0, far), "a tank sees 9 tiles")
	_fit(w, e, {"top": "mast"})
	w.run_ticks(20)
	check(w.is_visible(0, far), "with the mast 11")
	check(not w.is_visible(0, far + Vector2(2, 0)), "and no more")
	D.fit(w, e, {}, "", -1, {})
	w.run_ticks(20)
	check(not w.is_visible(0, far), "without it 9 again")
	check_eq(int(w.sys_state.design13.n_sight), 0, "no mast is counted")


func test_speed_is_felt() -> void:
	var way := {}
	var sets := {"plain": {}, "plates": {"armour": "plates"}, "engine": {"drive": "engine"}, "all": {"armour": "plates", "front": "nose"}, "springs": {"armour": "plates", "front": "nose", "drive": "springs"}}
	for key in sets:
		var w := _design_world()
		_clear(w)
		var from := _mid(w) - Vector2(20, 0)
		var e: Dictionary = w.entities[w.spawn_unit("mbt", 0, from)]
		if not (sets[key] as Dictionary).is_empty():
			_fit(w, e, sets[key])
		check_eq(_do(w, {"type": "move", "unit_ids": [int(e.id)], "target": from + Vector2(40, 0)}), "", "drive")
		w.run_ticks(25)   # Morale looks at a unit once a second
		var at := Vector2(e.pos)
		w.run_ticks(25)   # all on the same open ground, before the faster ground in the middle
		way[key] = Vector2(e.pos).distance_to(at)
	for row in [["plates", 94], ["engine", 112], ["all", 91], ["springs", 100]]:
		check_eq(roundi(100.0 * way[row[0]] / way.plain), row[1], "%s: way in percent (%s)" % [row[0], way])


func test_the_ram_prow_keeps_the_share_of_its_strength() -> void:
	var w := _design_world()
	var e: Dictionary = w.entities[w.spawn_unit("a_mb_ironclad", 0, _mid(w))]
	e.hp = 475.0
	_fit(w, e, {"branch": "ram_prow"})
	check_eq([e.max_hp, e.hp], [1140.0, 570.0], "120 %")
	_fit(w, e, {"branch": "ram_prow", "drive": "engine"})
	check_eq([e.max_hp, e.hp], [1140.0, 570.0], "not twice")
	D.fit(w, e, {}, "", -1, {})
	check_eq([e.max_hp, e.hp], [950.0, 475.0], "and back")


func test_the_field_kit() -> void:
	var w := _design_world()
	_clear(w)
	var e: Dictionary = w.entities[w.spawn_unit("mbt", 0, _mid(w))]
	var plain: Dictionary = w.entities[w.spawn_unit("mbt", 0, _mid(w) + Vector2(0, 5))]
	_fit(w, e, {"systems": "field_kit"})
	w.factions[0].stock.salvage = 1000
	e.hp = 550.0
	plain.hp = 550.0
	w.run_ticks(190)
	check_eq(e.hp, 550.0, "nothing before 200 ticks of rest")
	w.run_ticks(290)
	check(float(e.hp) > 550.0 and float(e.hp) <= 600.0, "then it mends (%s)" % e.hp)
	w.run_ticks(200)
	check_eq([e.hp, plain.hp], [600.0, 550.0], "up to 60 %, and only the one with the kit")
	check_eq(1000 - int(w.factions[0].stock.salvage), 10, "50 points at 20 salvage a hundred")
	e.hp = 500.0
	e.last_hit_tick = w.tick
	w.run_ticks(199)
	check_eq(e.hp, 500.0, "after it was full the rest begins anew")
	w.run_ticks(100)
	check(float(e.hp) > 500.0, "and it mends again")
	e.hp = 500.0
	e.repair_pool = 0
	e.last_hit_tick = w.tick   # hit while it is at work, without having moved
	w.run_ticks(190)
	check_eq(e.hp, 500.0, "a hit stops it for 200 ticks")
	_do(w, {"type": "move", "unit_ids": [int(e.id)], "target": Vector2(e.pos) + Vector2(3, 0)})
	w.run_ticks(180)
	check_eq(e.hp, 500.0, "so does driving")
	w.factions[0].stock.salvage = 0
	w.run_ticks(600)
	check(float(e.hp) < 500.1, "without salvage it waits")
	w.factions[0].stock.salvage = 1000
	w.run_ticks(80)
	check(float(e.hp) > 500.1, "and goes on when there is some")


func test_counters_follow_the_vehicles() -> void:
	var w := _design_world()
	_clear(w)
	var st: Dictionary = w.sys_state.design13
	var ids: Array = []
	for i in 3:
		ids.append(w.spawn_unit("mbt", 0, _mid(w) + Vector2(0, i * 3)))
		_fit(w, w.entities[ids[i]], {"top": "mast", "systems": "field_kit"})
	check_eq([st.n_sight, st.n_kit], [3, 3], "three")
	_fit(w, w.entities[ids[0]], {"top": "cage", "systems": "field_kit"})
	check_eq([st.n_sight, st.n_kit], [2, 3], "one mast less")
	var gun: Dictionary = w.entities[w.spawn_unit("mbt", 1, _mid(w) + Vector2(6, 3))]
	w.entities[ids[1]].hp = 1.0
	for i in 400:
		for id in ids:
			if w.entities.has(id):
				w.entities[id].cd_ticks = 50   # they do not shoot back
		w.step()
		if not w.entities.has(ids[1]):
			break
	check(not w.entities.has(ids[1]), "one is shot (by %d)" % int(gun.id))
	check_eq([st.n_sight, st.n_kit], [1, 2], "and counted off")
	check_eq(D.audit(w), [], "the books agree")


func test_branch_values() -> void:
	var unit := {"id": 1, "def": "a_mb_wraith", "owner": 0, "design13": {"packs": {"branch": "deep_echo"}}}
	check_eq([D.support(unit, "survey_ticks", 200), D.support(unit, "reveal_geology", 1), D.support({"def": "a_mb_wraith"}, "survey_ticks", 200)], [400, 1, 200], "one benefit, one borer")
	unit.design13.packs.branch = "far_reach"
	check_eq([D.value(unit, "exit_range", 14), D.value(unit, "bore_ticks", 150)], [20, 150], "one value")
	var w := _design_world()
	var b: Dictionary = _bunkers(w, 1)[0]
	var atlas := _park(w, b, "a_mb_atlas")
	check_eq(D.tile_ticks(w, int(atlas.id), 100), 100, "a plain Atlas")
	_fit(w, atlas, {"branch": "continuous_liner"})
	check_eq([D.tile_ticks(w, int(atlas.id), 100), D.tile_ticks(w, -5, 100)], [75, 100], "with its branch, below ground too")


# ---------------------------------------------------------------- saves
func test_saves_go_on_alike() -> void:
	var w := _design_world({"depth": true, "sides": [{"faction": "human_a", "ai": false}, {"faction": "machine", "ai": true}]})
	var b: Dictionary = _bunkers(w, 1)[0]
	w.factions[0].stock.salvage = 500
	_roundtrip(w, "empty", 200)
	_save(w, "Alpha")
	_save(w, "Beta", "a_mb_ironclad", {"branch": "ram_prow", "drive": "quiet"})
	_roundtrip(w, "saved", 200)
	var tank: Dictionary = w.entities[w.spawn_unit("mbt", 0, _mid(w))]
	_fit(w, tank, {"armour": "plates", "top": "mast", "front": "nose", "drive": "engine", "systems": "field_kit"})
	var twin: Dictionary = w.entities[w.spawn_unit("mbt", 0, _mid(w) + Vector2(4, 0))]
	_fit(w, twin, D.design(w, 0, 1).packs)
	_fit(w, _park(w, b, "a_mb_ironclad"), D.design(w, 0, 2).packs)
	tank.hp = 300.0
	w.submit({"type": "design13_rename", "issuer": 0, "design_id": 1, "name": "Gamma"})
	_roundtrip(w, "an order on its way", 200)
	w.run_ticks(290)
	check(tank.design13.has("rest") and float(tank.hp) > 300.0, "the kit is at work")
	_roundtrip(w, "mending", 2000)
	_do(w, {"type": "move", "unit_ids": [int(tank.id), int(twin.id)], "target": _mid(w) + Vector2(12, 3)})
	w.run_ticks(15)
	_roundtrip(w, "driving", 2000)
	_do(w, {"type": "design13_delete", "design_id": 1})
	_roundtrip(w, "deleted", 200)


func _roundtrip(w: SimWorld, label: String, ticks: int) -> void:
	var path := "user://design13-%s.sav" % label.replace(" ", "_")
	check_eq(SaveSystem.save(w, path), "", "%s: save" % label)
	var loaded: SimWorld = SaveSystem.load(path)
	DirAccess.remove_absolute(path)
	if not check(loaded != null, "%s: loads" % label):
		return
	check_eq(loaded.state_hash(), w.state_hash(), "%s: equal hash after load" % label)
	var twin := SimWorld.from_dict(w.to_dict().duplicate(true))
	loaded.run_ticks(ticks)
	twin.run_ticks(ticks)
	check_eq(loaded.state_hash(), twin.state_hash(), "%s: equal hash %d ticks on" % [label, ticks])
	check_eq(Network13.count_check(loaded), [], "%s: the books balance" % label)


func test_reading_changes_nothing() -> void:
	var w := _design_world()
	_save(w, "Alpha")
	var unit: Dictionary = w.entities[w.spawn_unit("mbt", 0, _mid(w))]
	_fit(w, unit, TANK)
	var before := w.state_hash()
	var page := D.page(w, 0)
	page.designs[0].packs.clear()
	var copy := D.design(w, 0, 1)
	copy.packs.clear()
	D.seen(w, 0, unit).clear()
	var look := D.preview(w, 0, "mbt", {"armour": "plates", "top": "mast", "drive": "springs", "systems": "optics"})
	look.price.credits = 0
	look.base_cost.clear()
	check_eq(look.lines, ["Damage taken 88 %", "Sight 11 instead of 9 tiles", "Armour does not slow it down", "Accuracy 108 %"], "the preview in words")
	D.pack_price("mbt", "plates").credits = 0
	check_eq(w.state_hash(), before, "the match is as before")
	check_eq(D.price("mbt", {"armour": "plates"}).credits, 140, "and so are the tables")
	check_eq(D.page(w, 0).designs[0].price, {"credits": 260, "salvage": 100, "ore": 50}, "the page has the price")
