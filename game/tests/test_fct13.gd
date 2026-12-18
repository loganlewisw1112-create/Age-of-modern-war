extends "res://tests/test_base.gd"
## G13 FCT-S1: the faction rule for every slice 1 order. Only Modern Human (human_a) sides and bunkers use the bunker network:
## every network13_* order and an understrike_plan with a G13 template is refused for any other faction, a captured
## bunker's links are unusable, an old save with cfg.network13 added by hand never registers a machine entrance, and the
## editor's instant build, unlimited stock and the AI difficulty change none of it. Faction ids come from content, so a new
## faction is covered by itself. A later slice that adds an order (a floor type, a shaft) is found by _g13_orders() and
## held to the same refusals when this file reruns.

const SaveSystem = preload("res://sim/save_system.gd")
const Understrike = preload("res://sim/systems/understrike11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Links13 = preload("res://sim/systems/links13.gd")

const HUMAN_A := "human_a"
const MODERN_ONLY := "Only Modern Human bunkers can do this."
const COMMON := ["UNDERSTRIKE III is not on in this match.", "Your side has been defeated.", MODERN_ONLY, "Select a bunker entrance you control."]
const KNOWN := ["network13_cancel_trip", "network13_connect", "network13_line_link", "network13_reopen_link", "network13_send_vehicle",
	"network13_keep", "network13_ship", "network13_load_vehicle", "network13_unload_vehicle", "network13_set_home",   # slice 2 (A39)
	"network13_upgrade_floor", "network13_cancel_upgrade", "network13_clear_module", "network13_fill_work", "network13_floor_switch"]
const FIXTURE := "res://tests/fixtures/g12_save13.sav"


## Every faction id in content except Human A (machine, human_b, shadow_coalition, ... whatever content holds).
func _others() -> Array:
	Content.load_all()
	var out: Array = []
	for id in Content.faction_ids():
		if String(id) != HUMAN_A and not String(id).begins_with("_"):
			out.append(String(id))
	out.sort()
	return out


## Every order that belongs to the bunker network: the five slice 1 orders and any later network13_* / floor-type / shaft order.
func _g13_orders() -> Array:
	var out: Array = []
	for t in SimWorld.COMMANDS.keys():
		var name := String(t)
		if name.begins_with("network13_") or name.contains("floor_type") or name.contains("shaft13"):
			out.append(name)
	out.sort()
	return out


func _world(extra := {}) -> SimWorld:
	var c := {"network13": true}
	c.merge(extra, true)
	return make_world(c)


## A built entrance with its first floor for side fid next to its HQ, with stock to build a portal; {} if there is no site.
func _entrance(w: SimWorld, fid: int) -> Dictionary:
	w.factions[fid].stage = 8
	w.credit(fid, {"credits": 4000, "ore": 1000, "timber": 500}, "test")
	var hq: Dictionary = w.buildings_of(fid, "hq")[0]
	for ring in [4, 6, 8, 10]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if Construction.placement_error(w, fid, Understrike.ENTRANCE, cell).is_empty():
				return w.entities[w.spawn_building(Understrike.ENTRANCE, fid, cell, true)]
	return {}

## An entrance of side 1 opened AFTER the side became faction `id` (the site is chosen and placed while the side is still
## Human A, which is the only faction the placement rules allow), as a captured or converted side would hold it. {} if no site.
func _other_faction_entrance(w: SimWorld, id: String) -> Dictionary:
	w.factions[1].stage = 8
	var hq: Dictionary = w.buildings_of(1, "hq")[0]
	var cell := Vector2i(-1, -1)
	for ring in [4, 6, 8, 10]:
		for c in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if cell.x < 0 and Construction.placement_error(w, 1, Understrike.ENTRANCE, c).is_empty():
				cell = c
	if cell.x < 0:
		return {}
	var m := w.spawn_building(Understrike.ENTRANCE, 1, cell, false)
	if m < 0:
		return {}
	w.factions[1].faction_def = id
	Understrike.open_first_floor(w, w.entities[m])
	return w.entities[m]


func _cmd(type: String, issuer: int, building_id: int) -> Dictionary:
	return {"type": type, "issuer": issuer, "building_id": building_id, "portal_id": -1, "to_portal_id": -1, "link_id": -1,
		"vehicle_id": -1, "to_bunker": -1, "trip_id": -1}


func _plan(issuer: int, bunker: Dictionary, x := 7) -> Dictionary:
	return {"type": "understrike_plan", "issuer": issuer, "building_id": int(bunker.id), "floor_id": int(bunker.understrike_floors[0].id),
		"kind": "wing", "template": "portal", "x": x, "y": -6}


## Every G13 order as issuer fid on this bunker, asserting the refusal text (through preview_command: the real command path).
func _expect_refused(w: SimWorld, fid: int, bunker: Dictionary, text: String, label: String) -> void:
	for type in _g13_orders():
		check_eq(w.preview_command(_cmd(type, fid, int(bunker.id))), text, "%s: %s" % [label, type])
	check_eq(w.preview_command(_plan(fid, bunker)), text, "%s: understrike_plan portal" % label)
	var works_before := (bunker.understrike_floors[0].get("works", []) as Array).size()
	var r := w.submit(_plan(fid, bunker))
	check(r.ok, "%s: the order is queued (it is judged when it is applied)" % label)
	w.step()
	check_eq(rejected_reason(w.events), text, "%s: applying it is refused with the same words" % label)
	check_eq((bunker.understrike_floors[0].get("works", []) as Array).size(), works_before, "%s: and no work was planned" % label)


func _net13_keys(v, path: String, out: Array) -> void:
	if v is Dictionary:
		for k in v:
			if str(k).begins_with("net13") or str(k) == "network13":
				out.append("%s.%s" % [path, k])
			_net13_keys(v[k], "%s.%s" % [path, k], out)
	elif v is Array:
		for item in v:
			_net13_keys(item, path + "[]", out)


# ---------------------------------------------------------------- content and inventory
func test_the_faction_list_comes_from_content() -> void:
	var others := _others()
	check(others.size() >= 3, "content holds at least three other factions (machine, human_b, shadow_coalition): %s" % str(others))
	check(others.has("machine"), "machine is among them")
	check(not others.has(HUMAN_A), "human_a is not")
	var orders := _g13_orders()
	for t in KNOWN:
		check(orders.has(t), "%s is a registered order" % t)
	check_eq(orders.filter(func(t): return not KNOWN.has(t)), [], "no other network order yet: a later slice that adds one is covered below by name")


# ---------------------------------------------------------------- issuer from another faction
func test_every_other_faction_is_refused() -> void:
	for id in _others():
		var w := _world()
		var bunker := _entrance(w, 0)
		if not check(not bunker.is_empty(), "a bunker site for %s" % id):
			continue
		w.factions[0].faction_def = id
		_expect_refused(w, 0, bunker, MODERN_ONLY, "issuer %s" % id)
		check_eq(Network13.validate_command(w, _cmd("network13_connect", 0, int(bunker.id))), MODERN_ONLY, "%s: Network13's own validator agrees" % id)
		check_eq(w.sys_state.network13.trips.size() + w.sys_state.network13.links.size() + w.sys_state.network13.portals.size(), 0, "%s: nothing was created" % id)


func test_human_a_passes_the_common_checks() -> void:
	var off := make_world()
	var off_bunker := _entrance(off, 0)
	var w := _world()
	var mine := _entrance(w, 0)
	var theirs := _entrance(w, 1)
	if not check(not off_bunker.is_empty() and not mine.is_empty() and not theirs.is_empty(), "bunker sites"):
		return
	for type in _g13_orders():
		check_eq(off.preview_command(_cmd(type, 0, int(off_bunker.id))), COMMON[0], "%s: off" % type)
		var reason := w.preview_command(_cmd(type, 0, int(mine.id)))
		check(not COMMON.has(reason), "%s: Human A is past the common checks, and is told its own reason: %s" % [type, reason])
		check_eq(Network13.validate_command(w, _cmd(type, 0, int(theirs.id))), COMMON[3], "%s: a foreign entrance" % type)
	check_eq(w.preview_command(_plan(0, mine)), "", "a Human A portal plan is accepted")
	var credits := int(w.factions[0].credits)
	var evs := do_cmd(w, 0, _plan(0, mine))
	check_eq(rejected_reason(evs), "", "and applied")
	check_eq((mine.understrike_floors[0].works as Array).size(), 1, "the portal work exists")
	check(int(w.factions[0].credits) < credits, "and was paid for")
	# the other direction: a Human A bunker owned by a faction that is not Human A is not this side's to command
	w.factions[0].alive = false
	check_eq(Network13.validate_command(w, _cmd("network13_connect", 0, int(mine.id))), COMMON[1], "defeated")


# ---------------------------------------------------------------- captured entrances
func test_a_captured_bunker_gets_the_same_refusals_and_its_links_stop_working() -> void:
	for id in _others():
		var w := _world()
		var a := _entrance(w, 0)
		var b := _entrance(w, 0)
		if not check(not a.is_empty() and not b.is_empty(), "two bunker sites for %s" % id):
			continue
		var pa := Links13.build_portal_now(w, a, a.understrike_floors[0], 3)
		var pb := Links13.build_portal_now(w, b, b.understrike_floors[0], 3)
		var net: Dictionary = w.sys_state.network13
		var lid := w._new_id()
		var link := {"id": lid, "a": mini(pa, pb), "b": maxi(pa, pb), "route": [], "length": 20, "state": "open", "hp": 800, "max_hp": 800, "lined": false}
		net.links[lid] = link
		net.portals[pa].link = lid
		net.portals[pb].link = lid
		check(Links13.usable(w, link), "%s: the link works while both ends are Human A's" % id)
		# side 1 (a faction of another kind) takes Bunker 2
		w.factions[1].faction_def = id
		b.owner = 1
		check(not Links13.usable(w, link), "%s: ends held by two sides: unusable" % id)
		_expect_refused(w, 1, b, MODERN_ONLY, "%s holding a captured entrance" % id)
		check_eq(Network13.bunker_list(w, 1), [], "%s: a captured Human A bunker is not on its Network page" % id)
		# the owner of Bunker 1 cannot send through the captured end either
		var send := _cmd("network13_send_vehicle", 0, int(a.id))
		send.vehicle_id = int(a.understrike_floors[0].vehicles[0].id) if not (a.understrike_floors[0].get("vehicles", []) as Array).is_empty() else -1
		send.to_bunker = int(b.id)
		check(w.preview_command(send) != "", "%s: Bunker 1 cannot send to a captured Bunker 2" % id)
		w.run_ticks(100)
		check(not Links13.usable(w, link), "%s: still unusable 100 ticks on" % id)
		check_eq(net.trips.size(), 0, "%s: no trip began" % id)
		check_eq(Network13.count_check(w), [], "%s: the books still balance" % id)
		# a Human A side that holds it is no better: links need both ends in the same side's hands
		w.factions[1].faction_def = HUMAN_A
		check(not Links13.usable(w, link), "%s: two Human A sides: still unusable" % id)
		b.owner = 0
		check(Links13.usable(w, link), "%s: and usable again when one side holds both" % id)


# ---------------------------------------------------------------- the registry
func test_a_machine_entrance_is_never_registered() -> void:
	for id in _others():
		var w := _world()
		var mine := _entrance(w, 0)
		if not check(not mine.is_empty(), "a Human A bunker"):
			continue
		var net: Dictionary = w.sys_state.network13
		var named := int(net.named)
		var m_entrance := _other_faction_entrance(w, id)
		if not check(not m_entrance.is_empty(), "%s: an entrance site" % id):
			continue
		var m := int(m_entrance.id)
		w.run_ticks(60)
		check(not net.bunkers.has(m), "%s: its entrance is not a bunker" % id)
		check_eq(int(net.named), named, "%s: and takes no name" % id)
		check_eq(Network13.bunker_list(w, 1), [], "%s: its Network page lists nothing" % id)
		check_eq((Network13.page_data(w, 1).bunkers as Array).size(), 0, "%s: page_data holds no bunkers for it" % id)


func test_an_old_save_with_the_flag_added_by_hand_registers_nothing() -> void:
	for id in _others():
		var w: SimWorld = SaveSystem.load(FIXTURE)
		if not check(w != null, "the G12 fixture loads"):
			return
		check(not w.sys_state.has("network13"), "%s: the G12 save has no network state" % id)
		w.cfg["network13"] = true   # added by hand to a save made before G13
		var m_entrance := _other_faction_entrance(w, id)
		var m := int(m_entrance.get("id", -1))
		check(m >= 0, "%s: a machine-side entrance in the old match" % id)
		w.run_ticks(300)
		check(not Network13.on(w), "%s: the match never turns G13 on by itself" % id)
		check(not w.sys_state.has("network13"), "%s: no network13 key appears" % id)
		var keys: Array = []
		_net13_keys(w.sys_state, "sys_state", keys)
		_net13_keys(w.entities, "entities", keys)
		check_eq(keys, [], "%s: no G13 key anywhere in the match" % id)
		var old_bunker: Dictionary = w.entities.get(int(w.buildings_of(0, Understrike.ENTRANCE)[0].id), {}) if not w.buildings_of(0, Understrike.ENTRANCE).is_empty() else {}
		for type in _g13_orders():
			var reason := w.preview_command(_cmd(type, 1, m))
			check(reason == COMMON[0] or reason == MODERN_ONLY, "%s: %s from the machine side is refused (%s)" % [id, type, reason])
			if not old_bunker.is_empty():
				check_eq(w.preview_command(_cmd(type, 0, int(old_bunker.id))), COMMON[0], "%s: %s on the old Human A bunker: not on" % [id, type])


# ---------------------------------------------------------------- editor options and difficulty change nothing
func test_instant_build_unlimited_and_difficulty_change_nothing() -> void:
	Content.load_all()
	var difficulties: Array = Content.rules().ai_difficulties.keys()
	difficulties.sort()
	check(difficulties.size() >= 2, "content has AI difficulties: %s" % str(difficulties))
	for difficulty in difficulties:
		for instant in [false, true]:
			var cfg := SimWorld.default_config()
			cfg.sides[1].ai = false
			cfg.sides[0].unlimited = true   # the editor's Unlimited player
			for id in _others() + [HUMAN_A]:
				var extra := {"network13": true, "instant_build": instant, "ai_difficulty": difficulty, "sides": cfg.sides.duplicate(true)}
				var w := make_world(extra)
				var label := "%s, instant %s, %s" % [id, str(instant), difficulty]
				var bunker := _entrance(w, 0)
				if not check(not bunker.is_empty(), "%s: a bunker" % label):
					continue
				w.factions[0].faction_def = id
				if id != HUMAN_A:
					_expect_refused(w, 0, bunker, MODERN_ONLY, label)
					w.run_ticks(60)
					check_eq(w.sys_state.network13.portals.size(), 0, "%s: no portal appears by itself" % label)
				else:
					check_eq(w.preview_command(_plan(0, bunker)), "", "%s: Human A may plan a portal" % label)
					var evs := do_cmd(w, 0, _plan(0, bunker))
					check_eq(rejected_reason(evs), "", "%s: and the order is applied" % label)
					check_eq((bunker.understrike_floors[0].works as Array).size(), 1, "%s: the portal work exists" % label)
					w.factions[0].faction_def = "machine"
					check_eq(w.preview_command(_cmd("network13_connect", 0, int(bunker.id))), MODERN_ONLY, "%s: and the same side as machine is refused" % label)


# ---------------------------------------------------------------- floor types
func test_no_floor_type_order_exists_yet_and_a_later_one_is_held_to_the_rule() -> void:
	# FloorTypes13 is a pure table (FLR-01); the order that builds a floor type arrives in slice 2. Until then there is none.
	# When it does, _g13_orders() finds it by name and test_every_other_faction_is_refused refuses it for every other faction.
	var floor_orders := _g13_orders().filter(func(t): return String(t).contains("floor_type") or String(t).contains("shaft13"))
	check_eq(floor_orders, [], "no floor-type order is registered in slice 1 (NOT COVERED beyond this: nothing to refuse yet)")
	var w := _world()
	var bunker := _entrance(w, 0)
	var rec: Dictionary = w.sys_state.network13.bunkers.get(int(bunker.id), {})
	check(not rec.is_empty(), "a Human A bunker has the record floor types read")
	check_eq(rec.floor_types, {}, "with no floor types in it")
	var theirs := _other_faction_entrance(w, "machine")
	w.run_ticks(40)
	check(not w.sys_state.network13.bunkers.has(int(theirs.id)), "a machine entrance has no record for floor types to be built into")
