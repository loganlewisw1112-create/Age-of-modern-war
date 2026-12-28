extends "res://tests/air13d_base.gd"
## G13 slice 5: the air wing on the card (presentation/hud/air_page13.gd) and its few places in the Hud. Real states of the simulation in, the right button out;
## every order is sent to a real world, which must take it. The Hud is the real one over stub match and floor views, as in test_orders13s2.

const Page = preload("res://presentation/hud/air_page13.gd")
const Orders = preload("res://tests/test_orders13s2.gd")
const ArtCatalog = preload("res://presentation/art/art_catalog.gd")
const HudScript = preload("res://presentation/hud/hud.gd")
const HudTheme = preload("res://presentation/hud/hud_theme.gd")
const ScaledLayer = preload("res://presentation/hud/scaled_layer.gd")
## Orders the simulation does not have: they must not appear.
const UNKNOWN := ["escort"]


class StubG2 extends RefCounted:
	var ctx := {}
	func status_text() -> String:
		return ""
	func arm(_mode: String, c: Dictionary = {}) -> bool:
		ctx = c
		return true


class StubSwitch extends RefCounted:
	var floor_view = null
	var left := 0
	var jumped: Array = []
	func enter(_id: int, _f := 0) -> void:
		pass
	func leave() -> void:
		left += 1
	func has_bunker() -> bool:
		return true
	func jump_to(b: int, f: int) -> void:
		jumped = [b, f]


class StubMV extends Node:
	signal world_events(events)
	var _world: SimWorld = null
	var player_fid := 0
	var paused := false
	var speed := 1.0
	var under_switch = null
	var selection: Array = []
	var issued: Array = []
	var g2 := StubG2.new()
	var at = null
	var free := true
	func issue(cmd: Dictionary) -> void:
		issued.append(cmd)
	func entity_at(_p: Vector2, _any := false):
		return at
	func world_readable() -> bool:
		return free


# ---------------------------------------------------------------- helpers
func _btn(c: Dictionary, title: String) -> Dictionary:
	for b in c.buttons:
		if String(b.title) == title:
			return b
	return {}


func _titles(c: Dictionary) -> Array:
	return (c.buttons as Array).map(func(b): return String(b.title))


## The practice match: all seven floors, the tube, the pad and a full wing.
func _practice() -> Dictionary:
	var w := make_world({"network13": true, "airwing13": true, "practice13": true, "practice13_s5": true, "seed": 1})
	w.run_ticks(3)
	for key in ["ore", "timber", "fuel", "ammo", "salvage"]:
		w.factions[0].stock[key] = 90000
	w.factions[0].credits = 90000
	w.factions[0].pop_cap = 500
	w.factions[0].pop_cap_floor = 500
	var e: Dictionary = w.entities[int(w.sys_state.air_tube13.tubes.keys()[0])]
	var floors := {}
	for f in e.understrike_floors:
		if String(f.get("room", {}).get("full13", "")) != "":
			floors[String(f.room.full13)] = int(f.id)
	return {"w": w, "e": e, "id": int(e.id), "floors": floors}


func _of_type(w: SimWorld, type: String) -> Array:
	return AirWing13.list(w, 0).filter(func(p): return String(p.type) == type)


func _st(view: String, id := -1, extra := {}) -> Dictionary:
	return {"view": view, "id": id, "page": 0}.merged(extra)


func _craft_st(p: Dictionary, view := "craft") -> Dictionary:
	return _st(view, int(p.id), {"ids": [int(p.id)]})


## Every card of a match with a full wing.
func _states(s: Dictionary) -> Array:
	var w: SimWorld = s.w
	var out: Array = [_craft_st(_of_type(w, "gryphon")[0], "cabin"), _st("wing"), _st("tube", s.id), _st("pad", s.id), _st("times", s.id)]
	for type in s.floors:
		out.append(_st("floor", int(s.floors[type])))
	for d in ["strix", "harpy", "halo"]:
		out.append(_st("drone", int(s.floors.air_furies), {"drone": d}))
	for type in ["wyvern", "gryphon", "basilisk", "seraph"]:
		var ps := _of_type(w, type)
		out.append(_craft_st(ps[0]))
		out.append(_craft_st(ps[0], "hangar"))
		out.append(_st("craft", int(ps[0].id), {"ids": ps.map(func(p): return int(p.id))}))
	return out


## Sends an order to the real world; what it refused, or "".
func _send(w: SimWorld, cmd: Dictionary) -> String:
	var r := w.submit(cmd.merged({"issuer": 0}))
	if not bool(r.ok):
		return String(r.reason)
	for ev in _run(w, 2):
		if String(ev.type) == "CommandRejected":
			return String(ev.reason)
	return ""


func _hud(w: SimWorld, e: Dictionary, floor := 0, inside := true) -> Object:
	var mv := StubMV.new()
	mv._world = w
	var fv := Orders.StubFloorView.new()
	fv.e = e
	fv.w = w
	fv.floor_index = floor
	var sw := StubSwitch.new()
	sw.floor_view = fv
	mv.under_switch = sw
	var hud = HudScript.new()
	hud.set_meta("stub_mv", mv)
	hud.mv = mv
	hud.layer = ScaledLayer.new()
	hud.add_child(hud.layer)
	hud.layer.root.theme = HudTheme.make_theme()
	hud._build_ui()
	mv.world_events.connect(hud._on_events)
	hud.bunker.switch = sw
	hud.bunker.active = inside
	hud.bunker.page = "floor"
	_draw(hud)
	return hud


func _draw(hud: Object) -> void:
	hud._refresh_selection(hud._world())


func _free_hud(hud: Object) -> void:
	var mv: Node = hud.get_meta("stub_mv")
	hud.free()
	mv.free()


func _shown(hud: Object) -> Array:
	return hud._card_buttons.map(func(r): return String(r.btn.text).split("\n")[0].replace("\u00a0", " "))


func _find(hud: Object, title: String) -> Dictionary:
	var i := _shown(hud).find(title)
	return hud._card_buttons[i] if i >= 0 else {}


func _click(hud: Object, title: String) -> void:
	var rec := _find(hud, title)
	if check(not rec.is_empty(), "the button %s is on the card: %s" % [title, _shown(hud)]):
		rec.btn.pressed.emit()
		_draw(hud)


func _alerts(hud: Object) -> Array:
	return hud._alerts.map(func(a): return String(a.text))


# ---------------------------------------------------------------- the pages
func test_every_page_shows_the_real_state_in_plain_short_words() -> void:
	var s := _practice()
	var w: SimWorld = s.w
	check_eq(s.floors.size(), 7, "all seven floors")
	for st in _states(s):
		var c := Page.card(w, 0, st)
		var name := "%s %s" % [st.view, c.title]
		check(st.view == "wing" or not bool(c.get("top", false)), "%s is its own page" % name)
		check(not (c.buttons as Array).is_empty() or st.view == "times" and str(c.lines).contains("Nobody waits"), "%s has buttons" % name)
		var keyed: int = (c.buttons as Array).filter(func(b): return not b.has("key")).size()
		check(keyed <= Page.KEYS.size(), "%s: %d buttons, a key for each" % [name, keyed])   # all of these are read in the bunker
		check((c.lines as Array).size() <= 9, "%s: %d lines" % [name, c.lines.size()])
		var words: Array = [c.title] + c.lines
		for b in c.buttons:
			words.append_array([b.title, b.sub, b.tip, b.get("why", "")])
			var ways := 0
			for k in ["cmd", "pick", "go", "jump", "why"]:
				ways += int(b.has(k) and not (k == "why" and b.has("pick")))
			check_eq(ways, 1, "%s / %s does one thing" % [name, b.title])
			check(String(b.title).length() <= 26, "%s / %s is short" % [name, b.title])
			check(String(b.sub).length() <= 40, "%s / %s: '%s' is short" % [name, b.title, b.sub])
		for t in words:
			for bad in ["AIR-", "s5", "13", "null", "<", "_", "%d", "%s", "{"]:
				if bad == "13" and String(t).contains("%"):
					continue
				if bad == "<" and String(t) == "<" or bad == "13" and RegEx.create_from_string("(^|[^a-z])13|\\d13|13\\d").search(String(t)) != null:
					continue
				check(not String(t).contains(bad), "%s: no '%s' in '%s'" % [name, bad, t])


func test_the_wing_lists_every_aircraft_and_pages() -> void:
	var s := _practice()
	var w: SimWorld = s.w
	var all := Page.rows(w, 0)
	check_eq(all.size(), 13, "6 Basilisk, 3 Wyvern, 2 Gryphon, 2 Seraph")
	var c := Page.card(w, 0, _st("wing"))
	check(String(c.title).contains("13 aircraft") and String(c.title).contains("0 outside"), c.title)
	check_eq(c.buttons.size(), Page.PER_PAGE + 2, "eight rows and two arrows")
	check(_btn(c, "<").has("why"), "nothing before the first page")
	var c2 := Page.card(w, 0, _btn(c, ">").go)
	check_eq(c2.buttons.size(), 5 + 2, "the other five")
	check(_btn(c2, ">").has("why") and _btn(c2, "<").has("go"), "the way back only")
	var names: Array = all.map(func(b): return b.title)
	for n in names:
		check_eq(names.count(n), 1, "%s stands once" % n)
	var p: Dictionary = _of_type(w, "wyvern")[0]
	Craft13.craft(w, int(p.id)).fuel = int(p.fuel_max) * 500
	var row: Dictionary = Page.rows(w, 0).filter(func(b): return int(b.go.id) == int(p.id))[0]
	check(String(row.tip).contains("Fuel 50%"), "its tooltip says the fuel: %s" % row.tip)
	check(String(row.tip).contains("Crew: 1 pilot") and String(row.tip).contains("Readiness:") and String(row.tip).contains("no damage"), "crew, readiness, damage: %s" % row.tip)
	Craft13.craft(w, int(p.id)).why = "The launch tube is broken."
	row = Page.rows(w, 0).filter(func(b): return int(b.go.id) == int(p.id))[0]
	check(String(row.sub).begins_with("The launch tube is broken"), "what it waits for comes first: %s" % row.sub)
	var u: Dictionary = Craft13.unit_of(w, Craft13.craft(w, int(p.id)))
	u.hp = float(u.max_hp) * 0.4
	check(str(Page.craft_lines(w, AirWing13.craft_page(w, int(p.id), 0))).contains("damage 60%"), "damage is said")


## Presses every button of every page once: the world takes each order that is offered, and each that is not offered says why.
func test_the_world_takes_every_order_that_is_offered() -> void:
	var s := _practice()
	var w: SimWorld = s.w
	var sent := {}
	for st in _states(s):
		for title in _titles(Page.card(w, 0, st)):
			var b := _btn(Page.card(w, 0, st), title)   # drawn anew: an order before it may have changed the page
			if not b.has("cmd"):
				continue
			var why := w.preview_command((b.cmd as Dictionary).merged({"issuer": 0}))
			if why != "":
				check(why.length() > 8 and not why.contains("Unknown") and why != AirTube13.NOT_VALID, "%s / %s: '%s' says why" % [st.view, title, why])
				continue
			check_eq(_send(w, b.cmd), "", "%s / %s is taken" % [st.view, title])
			sent[String(b.cmd.type)] = true
	for type in ["air_portal", "air_guns", "air_repair", "air_mission", "air_home", "air_ready", "air_turn", "air_setup", "air_load", "air_build", "air_keep", "air_auto", "air_hangar",
			"air_scramble", "air_rule", "air_drone_build", "air_drone_keep", "air_drone_auto", "air_drone_nose", "air_mass", "air_medlift", "air_medstock", "air_lift", "air_first", "air_shelf"]:
		check(sent.has(type), "%s was sent and taken" % type)


func test_each_button_sends_exactly_its_order() -> void:
	var s := _practice()
	var w: SimWorld = s.w
	var fl: Dictionary = s.floors
	var is_cmd := func(st: Dictionary, title: String, want: Dictionary) -> void:
		var b := _btn(Page.card(w, 0, st), title)
		check_eq(b.get("cmd", {}), want, "%s / %s" % [st.view, title])
	var at := func(type: String) -> Dictionary: return {"building_id": s.id, "floor_id": int(fl[type])}
	is_cmd.call(_st("tube", s.id), "Hold Open", {"type": "air_portal", "building_id": s.id, "mode": "open"})
	is_cmd.call(_st("tube", s.id), "Hold Shut", {"type": "air_portal", "building_id": s.id, "mode": "shut"})
	is_cmd.call(_st("tube", s.id), "Guns: Free", {"type": "air_guns", "building_id": s.id, "mode": "hold"})
	is_cmd.call(_st("tube", s.id), "Repairs", {"type": "air_repair", "building_id": s.id, "part": "tube"})
	is_cmd.call(_st("pad", s.id), "Repair Lift First", {"type": "air_repair", "building_id": s.id, "part": "lift"})
	is_cmd.call(_st("floor", fl.air_wyvern), "Build Wyvern", {"type": "air_build", "count": 1}.merged(at.call("air_wyvern")))
	is_cmd.call(_st("floor", fl.air_wyvern), "Bigger Hangar", {"type": "air_hangar"}.merged(at.call("air_wyvern")))
	is_cmd.call(_st("floor", fl.air_seraph), "Buy Module", {"type": "air_hangar"}.merged(at.call("air_seraph")))
	is_cmd.call(_st("floor", fl.air_basilisk), "Scramble", {"type": "air_scramble", "count": 0}.merged(at.call("air_basilisk")))
	is_cmd.call(_st("floor", fl.air_basilisk), "Send: One Each", {"type": "air_rule", "rule": "all"}.merged(at.call("air_basilisk")))
	is_cmd.call(_st("floor", fl.air_furies), "Call All Home", {"type": "air_drone_home"}.merged(at.call("air_furies")))
	is_cmd.call(_st("floor", fl.air_furies), "Cancel Salvos", {"type": "air_drone_cancel", "order_id": -1}.merged(at.call("air_furies")))
	is_cmd.call(_st("drone", fl.air_furies, {"drone": "strix"}), "Nose: Warhead", {"type": "air_drone_nose", "drone": "strix", "nose": "bomblet"}.merged(at.call("air_furies")))
	is_cmd.call(_st("drone", fl.air_furies, {"drone": "harpy"}), "Build Six", {"type": "air_drone_build", "drone": "harpy", "count": 1}.merged(at.call("air_furies")))
	is_cmd.call(_st("floor", fl.air_hospital), "Extra Beds: Off", {"type": "air_mass", "on": true}.merged(at.call("air_hospital")))
	is_cmd.call(_st("floor", fl.air_hospital), "Medical Lifts: On", {"type": "air_medlift", "on": false}.merged(at.call("air_hospital")))
	var p: Dictionary = _of_type(w, "wyvern")[1]
	var id := int(p.id)
	is_cmd.call(_craft_st(p), "Call Off", {"type": "air_home", "craft_ids": [id], "way": ""})
	is_cmd.call(_craft_st(p, "hangar"), "On Alert", {"type": "air_ready", "craft_ids": [id], "level": "alert", "lock": true})
	is_cmd.call(_craft_st(p, "hangar"), "Refuel and Rearm", {"type": "air_turn", "craft_ids": [id], "turn": "pit"})
	is_cmd.call(_craft_st(_of_type(w, "basilisk")[0]), "Guard Bunker", {"type": "air_mission", "craft_ids": [int(_of_type(w, "basilisk")[0].id)], "kind": "guard"})
	is_cmd.call(_craft_st(_of_type(w, "seraph")[0]), "Fetch Wounded", {"type": "air_mission", "craft_ids": [int(_of_type(w, "seraph")[0].id)], "kind": "medevac"})
	is_cmd.call(_craft_st(_of_type(w, "gryphon")[0], "cabin"), "Fit for a Vehicle", {"type": "air_setup", "craft_ids": [int(_of_type(w, "gryphon")[0].id)], "setup": "vehicle"})
	var pair: Array = _of_type(w, "wyvern").map(func(q): return int(q.id))
	var c := Page.card(w, 0, _st("craft", pair[0], {"ids": pair}))
	check_eq(_btn(c, "Patrol").pick.cmd.craft_ids, pair, "one order for all that are selected")
	check(pair.size() > 1, "more than one of them")
	check_eq(_btn(c, "Call Off").cmd.craft_ids, pair, "called off together")
	c = Page.card(w, 0, _st("hangar", pair[0], {"ids": pair}))
	check_eq(_btn(c, "On Alert").cmd.craft_ids, pair, "and one hangar order for all")
	is_cmd.call(_st("floor", fl.air_basilisk), "Defence: Auto", {"type": "air_auto", "on": false}.merged(at.call("air_basilisk")))
	is_cmd.call(_st("floor", fl.air_seraph), "Rescue: Auto", {"type": "air_auto", "on": false}.merged(at.call("air_seraph")))
	is_cmd.call(_st("floor", fl.air_wyvern), "Ready: Auto", {"type": "air_auto", "on": false}.merged(at.call("air_wyvern")))


func test_each_kind_offers_its_own_orders_and_none_the_world_does_not_know() -> void:
	var s := _practice()
	var w: SimWorld = s.w
	var want := {"wyvern": ["Strike", "Strafe", "Hover Strike", "Patrol"], "gryphon": ["Drop Troops", "Land and Drop", "Pick Up", "Land", "To the Pad", "Cabin"], "basilisk": ["Guard Bunker", "Intercept", "Patrol"],
		"seraph": ["Fetch Wounded", "Fetch There", "Land"]}
	for type in want:
		var p: Dictionary = _of_type(w, type)[0]
		var c := Page.card(w, 0, _craft_st(p))
		var titles := _titles(c)
		for t in want[type]:
			check(titles.has(t), "%s has %s: %s" % [type, t, titles])
		for other in want:
			for t in want[other]:
				check(want[type].has(t) or not titles.has(t) or t in ["Land", "To the Pad"], "%s has no %s" % [type, t])
		for b in c.buttons:
			for cmd in [b.get("cmd", {}), b.get("pick", {}).get("cmd", {})]:
				if not cmd.is_empty():
					check(SimWorld.COMMANDS.has(cmd.type), "%s is an order of the simulation" % cmd.type)
					if cmd.type == "air_mission":
						check((p.missions as Array).has(cmd.kind), "%s flies %s" % [type, cmd.kind])
		for t in titles:
			check(not UNKNOWN.has(String(t).to_lower()), "no %s" % t)


func test_the_click_gives_the_order_its_target() -> void:
	var w := _air_world()
	var e := _full(w, ["air_basilisk", "air_furies"])
	var c := _craft(w, e, W)
	var spot := _spot(w, e, 24.0)
	var foe := _target(w, spot)
	var pick: Dictionary = _btn(Page.card(w, 0, _craft_st(AirWing13.craft_page(w, int(c.id), 0))), "Strike").pick
	var cmd := Page.order_at(w, 0, pick, spot, foe)
	check_eq(int(cmd.get("target_id", -1)), int(foe.id), "an enemy under the click is the target")
	check(not cmd.has("target"), "and not the place as well")
	check_eq(_send(w, cmd), "", "the strike is taken")
	check_eq(String(c.mission.kind), "strike", "and flown")
	check_eq(int(c.mission.target_id), int(foe.id), "at that enemy")
	cmd = Page.order_at(w, 0, pick, spot, e)
	check(not cmd.has("target_id") and cmd.target == spot, "an own building is no target: the place is")
	var fly: Dictionary = _btn(Page.card(w, 0, _craft_st(AirWing13.craft_page(w, int(c.id), 0))), "Fly To").pick
	check(not Page.order_at(w, 0, fly, spot, foe).has("target_id"), "Fly To goes to the place, whoever stands there")
	var bas := _craft(w, e, B)
	var chase: Dictionary = _btn(Page.card(w, 0, _craft_st(AirWing13.craft_page(w, int(bas.id), 0))), "Intercept").pick
	check(Page.order_at(w, 0, chase, spot, null).has("why"), "Intercept needs an aircraft under the click")
	check_eq(String(w.preview_command(Page.order_at(w, 0, chase, spot, foe))) == "", false, "a building is refused by the world")
	var bird: Dictionary = w.entities[w.spawn_unit("a_attack_heli", 1, spot)]
	w.run_ticks(2)
	check_eq(_send(w, Page.order_at(w, 0, chase, spot, bird)), "", "an enemy aircraft is chased")
	check_eq(String(bas.mission.kind), "intercept", "it intercepts")
	var f := _fury(w, e)
	f.stock.strix = 12
	var go: Dictionary = _btn(Page.card(w, 0, _st("drone", _floor_id(e, F), {"drone": "strix"})), "Launch Six").pick
	check_eq(_send(w, Page.order_at(w, 0, go, spot, foe)), "", "a salvo at an enemy")
	check_eq(int(go.cmd.count), 6, "six of them")
	check_eq(String(f.orders[0].type), "strix", "of the kind on the card")


func test_a_pick_up_takes_the_soldiers_by_the_click() -> void:
	var w := _air_world()
	var e := _base(w)
	var c := _craft(w, e, G)
	var spot := _spot(w, e, 22.0)
	var near: Array = []
	for i in 5:
		near.append(w.spawn_unit("rifleman", 0, spot + Vector2(1 + i % 3, i / 3)))
	var far := w.spawn_unit("rifleman", 0, spot + Vector2(12, 0))
	var other := w.spawn_unit("rifleman", 1, spot + Vector2(-2, 0))
	w.run_ticks(1)
	var pick: Dictionary = _btn(Page.card(w, 0, _craft_st(AirWing13.craft_page(w, int(c.id), 0))), "Pick Up").pick
	var cmd := Page.order_at(w, 0, pick, spot, null)
	var got: Array = cmd.unit_ids.duplicate()
	got.sort()
	check_eq(got, near, "the five near the click")
	check(not got.has(far) and not got.has(other), "not the far one, not the enemy's")
	check_eq(_send(w, cmd), "", "the world takes it")
	for i in 30:
		w.spawn_unit("rifleman", 0, spot + Vector2(0.1 * i, 2))
	check_eq((Page.order_at(w, 0, pick, spot, null).unit_ids as Array).size(), 16, "never more than it has seats")
	var empty := _spot(w, e, 34.0)
	check(not Page.order_at(w, 0, pick, empty, null).has("unit_ids"), "nobody on his feet there: the key stays out, for wounded alone")


func test_wounded_alone_are_picked_up() -> void:
	var w := _air_world()
	var e := _medics(w)
	var c := _craft(w, e, G)
	var spot := _spot(w, e, 24.0)
	var ids := _hurt(w, spot, 3, 9000)
	var pick: Dictionary = _btn(Page.card(w, 0, _craft_st(AirWing13.craft_page(w, int(c.id), 0))), "Pick Up").pick
	var cmd := Page.order_at(w, 0, pick, spot, null)
	check(not cmd.has("unit_ids"), "wounded are not ordered aboard")
	check_eq(_send(w, cmd), "", "the world takes the order")
	check_eq(String(c.mission.kind), "extract", "it goes for the %d wounded" % ids.size())


func test_a_button_that_cannot_be_used_says_why() -> void:
	var s := _practice()
	var w: SimWorld = s.w
	var fl: Dictionary = s.floors
	var refused := func(st: Dictionary, title: String, words: String) -> void:
		var b := _btn(Page.card(w, 0, st), title)
		if not check(not b.is_empty(), "%s / %s is there: %s" % [st.view, title, _titles(Page.card(w, 0, st))]):
			return
		var why: String = String(b.get("why", "")) if b.has("why") else w.preview_command((b.cmd as Dictionary).merged({"issuer": 0}))
		check(why.contains(words), "%s / %s: '%s' has '%s'" % [st.view, title, why, words])
	refused.call(_st("tube", s.id), "Portal: Auto", "already")
	refused.call(_st("floor", fl.air_seraph), "Build Seraph", "module")
	refused.call(_craft_st(_of_type(w, "gryphon")[0], "cabin"), "Everybody Off", "nobody aboard")
	refused.call(_craft_st(_of_type(w, "wyvern")[0], "hangar"), "Floor Decides", "already")
	var fury := Furies13.floor_of(w, int(fl.air_furies))
	fury.stock.strix = 0
	refused.call(_st("drone", fl.air_furies, {"drone": "strix"}), "Launch Six", "No Strix is ready")
	fury.keep.strix = 0
	refused.call(_st("drone", fl.air_furies, {"drone": "strix"}), "Keep Fewer", "none")
	for k in ["ore", "fuel", "ammo", "salvage", "timber"]:
		w.factions[0].stock[k] = 0
	w.factions[0].credits = 0
	check(w.preview_command((_btn(Page.card(w, 0, _st("floor", fl.air_wyvern)), "Build Wyvern").cmd as Dictionary).merged({"issuer": 0})) != "", "nothing in the till: refused")
	AirTube13.tube_of(w, s.id).mode = "shut"
	var p: Dictionary = _of_type(w, "wyvern")[0]
	var strike := _btn(Page.card(w, 0, _craft_st(p)), "Strike")
	check_eq(String(strike.get("why", "")), w.preview_command((strike.pick.cmd as Dictionary).merged({"issuer": 0, "target": Vector2(w.map.w, w.map.h) / 2.0})), "a click order says before the click what the world would say")


func test_the_pages_say_what_waits() -> void:
	var s := _practice()
	var w: SimWorld = s.w
	var p: Dictionary = _of_type(w, "wyvern")[0]
	check_eq(_send(w, {"type": "air_mission", "craft_ids": [int(p.id)], "kind": "patrol", "target": _spot(w, s.e, 20.0)}), "", "sent off")
	var seen := false
	for i in 300:
		w.run_ticks(5)
		var c := Page.card(w, 0, _st("times", s.id))
		if (c.buttons as Array).any(func(b): return String(b.title).begins_with("Wyvern")):
			seen = true
			break
	check(seen, "launch control lists the launch")
	check(String(Page.card(w, 0, _st("times", s.id)).title).contains("booked"), "and counts it")
	var t := AirTube13.tube_of(w, s.id)
	var c := Page.card(w, 0, _st("tube", s.id))
	check(str(c.lines).contains("Portal 100%") and str(c.lines).contains("iris"), "the tube page shows portal and iris: %s" % [c.lines])
	t.mode = "shut"
	check(str(Page.card(w, 0, _st("tube", s.id)).lines).to_lower().contains("shut"), "shut by order is said: %s" % [Page.card(w, 0, _st("tube", s.id)).lines])


func test_the_seraph_door_the_line_and_the_wards() -> void:
	var s := _practice()
	var w: SimWorld = s.w
	var fl: Dictionary = s.floors
	var c := Page.card(w, 0, _st("floor", fl.air_seraph))
	check(_titles(c)[0] == "Buy Module", "the locked door comes first: %s" % [_titles(c)])
	check(not _titles(c).has("Keep More"), "nothing to keep while it is locked")
	check_eq(_send(w, _btn(c, "Buy Module").cmd), "", "bought")
	c = Page.card(w, 0, _st("floor", fl.air_seraph))
	check(String(_btn(c, "Build Module").get("why", "")).contains("left"), "being built, with the time left: %s" % [_titles(c)])
	check_eq(_send(w, _btn(Page.card(w, 0, _st("floor", fl.air_wyvern)), "Build Wyvern").cmd), "", "a Wyvern ordered")
	w.run_ticks(40)
	c = Page.card(w, 0, _st("floor", fl.air_wyvern))
	check(str(c.lines).contains("Building 1, next in "), "the line works: %s" % [c.lines])
	check(str(c.lines).contains("Hangar 3 of 23"), "and the hangar is counted: %s" % [c.lines])
	check((c.lines as Array).has("8 bays, one kept clear as the exit, 16 below"), "with the reason for the 23: %s" % [c.lines])
	c = Page.card(w, 0, _st("floor", fl.air_hospital))
	check(str(c.lines).contains("Theatres 0/") and str(c.lines).contains("intensive care 0/"), "the wards: %s" % [c.lines])
	c = Page.card(w, 0, _st("floor", fl.air_stores))
	check((c.lines as Array).any(func(l): return String(l).begins_with("Wyvern rack")), "each rack by its floor: %s" % [c.lines])


func test_the_lines_time() -> void:
	check_eq(Page.line_left({"line": [-1, -1], "cell_ticks": 100}), -1, "nothing on it")
	check_eq(Page.line_left({"line": [40, -1, -1], "cell_ticks": 100}), 240, "two cells to go")
	check_eq(Page.line_left({"line": [40, -1, 7], "cell_ticks": 100}), 7, "the one that is furthest")


func test_board_and_drop() -> void:
	var w := _air_world()
	var e := _base(w)
	var c := _craft(w, e, G)
	var ids := _squad(w, e, 20)
	var st := _craft_st(AirWing13.craft_page(w, int(c.id), 0), "cabin")
	var b := _btn(Page.card(w, 0, st), "Board Troops")
	check_eq((b.cmd.troop_ids as Array).size(), 16, "as many as there are seats: %s" % b.sub)
	b = _btn(Page.card(w, 0, st, [ids[3], ids[7]]), "Board Troops")
	check_eq(b.cmd.troop_ids, [ids[3], ids[7]], "the ones picked on the floor")
	check(String(b.sub).contains("selected"), "and it says so: %s" % b.sub)
	check_eq(_send(w, b.cmd), "", "they board")
	_go(w, 900, func(): return (Craft13.unit_of(w, c).get("cargo", []) as Array).size() == 2)
	var p := AirWing13.craft_page(w, int(c.id), 0)
	check_eq((p.cargo as Array).size(), 2, "two aboard")
	check(str(Page.craft_lines(w, p)).contains("Aboard: 2 x "), "named on the card: %s" % [Page.craft_lines(w, p)])
	check_eq(_btn(Page.card(w, 0, _craft_st(p)), "Cabin").sub, "2 aboard", "and counted")
	var down: Dictionary = _btn(Page.card(w, 0, _craft_st(p)), "Land and Drop").get("pick", {})
	check_eq(down.get("cmd", {}), {"type": "air_mission", "craft_ids": [int(c.id)], "kind": "drop", "mode": "land"}, "soldiers alone may ask for a full landing")
	check_eq(w.preview_command(Page.order_at(w, 0, down, _spot(w, e, 16.0), null)), "", "and the world would fly it")
	check_eq(_send(w, _btn(Page.card(w, 0, st), "Everybody Off").cmd), "", "they are told to get off")
	_go(w, 900, func(): return (Craft13.unit_of(w, c).get("cargo", []) as Array).is_empty())
	check((AirWing13.craft_page(w, int(c.id), 0).cargo as Array).is_empty(), "and do")


func test_building_the_works_from_the_card() -> void:
	var w := _air_world()
	var e: Dictionary = _bunkers(w, 1)[0]
	_dig(w, e, 5)
	var id := int(e.id)
	var c := Page.card(w, 0, _st("tube", id, {"at": _floor_id(e, 3)}))
	check(_titles(c).has("Build Tube to B4") and _titles(c).has("Build Tube to B5"), "down to this floor or to the deepest: %s" % [_titles(c)])
	var b := _btn(c, "Build Tube to B5")
	check_eq(b.cmd, {"type": "air_tube", "building_id": id, "floor_id": _floor_id(e, 4)}, "its order")
	var site: Dictionary = _btn(c, "Pick Portal Site").pick
	var free := AirTube13._site(w, e, C5.PORTAL, null)
	var size := int(Content.building(C5.PORTAL).size)
	var cmd := Page.order_at(w, 0, site, Vector2(free) + Vector2(size, size) / 2.0, null)
	check_eq(cmd.get("cell"), free, "the click is its middle")
	check_eq(w.preview_command(cmd), "", "and the world would build it there")
	check_eq(_send(w, b.cmd), "", "the tube is begun")
	w.run_ticks(30)
	c = Page.card(w, 0, _st("tube", id))
	check(String(c.lines[0]).contains("%") or String(c.lines[0]).contains(":"), "the building is shown: %s" % [c.lines])
	check_eq(_send(w, _btn(c, "Stop Building").cmd), "", "and stopped")
	check(AirTube13.build_now(w, e, 4, false), "a tube without a pad")
	c = Page.card(w, 0, _st("pad", id))
	check(_btn(c, "Build Pad").has("cmd") and _titles(c).has("Pick Pad Site"), "no pad yet: %s" % [_titles(c)])
	check_eq(_send(w, _btn(c, "Build Pad").cmd), "", "the pad is begun")
	_send(w, {"type": "air_cancel", "building_id": id})
	c = Page.card(w, 0, _st("fit", _floor_id(e, 4)))
	check_eq(c.buttons.size(), 7, "the seven floors")
	var taken := 0
	for f in c.buttons:
		var why := w.preview_command((f.cmd as Dictionary).merged({"issuer": 0}))
		check(why == "" or why.length() > 10, "%s: '%s'" % [f.title, why])
		taken += int(why == "")
	check(taken > 0, "at least one can be built there")
	check_eq(_send(w, _btn(c, "Wyvern Factory" if _titles(c).has("Wyvern Factory") else _titles(c).filter(func(t): return String(t).contains("Wyvern"))[0]).cmd), "", "a Wyvern floor is begun")
	c = Page.card(w, 0, _st("fit", _floor_id(e, 4)))
	check(bool(c.get("top", false)), "a floor that is taken has no fit page")


# ---------------------------------------------------------------- what the enemy hides
func test_a_portal_that_was_not_found_is_nowhere() -> void:
	var w := _air_world()
	var e := _full(w, ["air_basilisk"])
	_craft(w, e, W)
	var c := Page.card(w, 1, _st("wing"))
	check_eq((c.buttons as Array).size(), 0, "side 1 has no list of side 0's aircraft: %s" % [_titles(c)])
	for st in [_st("tube", int(e.id)), _st("pad", int(e.id)), _st("times", int(e.id)), _st("floor", _floor_id(e, W)), _st("fit", _floor_id(e, 0)), _craft_st(AirWing13.list(w, 0)[0])]:
		var other := Page.card(w, 1, st)
		check(not str(other).contains(bunker_word(w, e)) and (other.buttons as Array).is_empty(), "side 1 opens nothing of side 0's by its number: %s" % st.view)
	var portal := int(_tube(w, e).portal)
	check(not AirTube13.seen_by(w, 1, w.entities[portal]), "the portal is hidden")
	_dig(w, e, e.understrike_floors.size() + 1)   # an empty floor: its owner may fit it out
	var fit := _st("fit", int(e.understrike_floors[-1].id))
	check_eq(Page.card(w, 0, fit).buttons.size(), 7, "side 0 sees what can be built there")
	check(Page.card(w, 1, fit).buttons.is_empty() and String(Page.card(w, 1, fit).title).begins_with("AIR WING"), "side 1 does not: %s" % Page.card(w, 1, fit).title)
	for type in ["AirLaunched", "AirPortalJammed", "AirPortalLost", "AirCraftLost", "AirTubeBuilt", "AirRampBuilt", "AirPadBuilt"]:
		check(Page.alert(w, {"type": type, "owners": [0], "building_id": int(e.id), "floor_id": _floor_id(e, W), "id": 1, "craft": "wyvern"}, 1).is_empty(), "%s of the other side is not told" % type)
	check(Page.alert(w, {"type": "AirPortalFound", "owners": [0], "building_id": int(e.id), "by": 1}, 1).text.contains("Enemy launch portal found"), "found: now it is told")
	check(Page.alert(w, {"type": "AirPortalFound", "owners": [0], "building_id": int(e.id), "by": 1}, 0).text.contains("enemy has found your launch portal"), "and to its owner")


func bunker_word(w: SimWorld, e: Dictionary) -> String:
	return Page.bunker_name(w, int(e.id))


# ---------------------------------------------------------------- alerts
func test_what_happens_is_said_once_and_short() -> void:
	var s := _practice()
	var w: SimWorld = s.w
	var f := int(s.floors.air_wyvern)
	var names := {}
	Page.stuck(w, 0, names)
	var p: Dictionary = _of_type(w, "wyvern")[1]
	check_eq(String(names[int(p.id)]), Page.craft_name(p), "the alerts use the names of the lists")
	var base := {"owners": [0], "building_id": s.id, "floor_id": f, "id": int(p.id), "craft": "wyvern"}
	var want := {
		"AirLowFuel": "low on fuel", "AirCraftBuilt": "a new Wyvern", "AirTubeBuilt": "launch tube is finished", "AirPadBuilt": "pad is finished", "AirRampBuilt": "portal is finished", "AirPortalLost": "destroyed",
		"AirPortalJammed": "jammed", "AirRampLost": "destroyed", "AirPadLost": "destroyed", "AirPadShut": "too damaged", "AirLiftLost": "lift is out", "AirSectionLost": "broken", "AirWeaponsLiftDown": "weapons lift",
		"AirMedLiftDown": "medical lift", "AirSiteRaided": "raiders", "AirFloorHeld": "enemy holds", "AirFloorWrecked": "wrecked"}
	for type in want:
		var a := Page.alert(w, {"type": type}.merged(base), 0, names)
		if check(not a.is_empty(), "%s is told" % type):
			check(String(a.text).contains(want[type]), "%s: %s" % [type, a.text])
			check(String(a.text).length() <= 90, "%s is short: %s" % [type, a.text])
	for quiet in ["AirLaunched", "AirDocked", "AirLanded", "AirDronesBuilt", "AirSalvoBooked"]:
		check(Page.alert(w, {"type": quiet, "count": 1}.merged(base), 0, names).is_empty(), "%s is not worth a line" % quiet)
	var lost := {}
	var a := Page.alert(w, {"type": "AirCraftLost", "cause": "crashed"}.merged(base), 0, names, lost)
	check(String(a.text).begins_with(Page.craft_name(p)) and String(a.text).contains("ran out of fuel"), a.text)
	var b := Page.alert(w, {"type": "AirCraftLost", "cause": "bunker_lost"}.merged(base), 0, names, lost)
	check_eq(b.key, a.key, "several at once are one line")
	check(String(b.text).begins_with("2 Wyverns were lost"), b.text)
	a = Page.alert(w, {"type": "AirHospitalFull", "why": "Every bed is taken.", "aboard": 3}.merged(base), 0, names)
	check(String(a.text).contains("Every bed is taken."), "why the hospital takes nobody: %s" % a.text)
	check(Page.alert(w, {"type": "AirScramble", "count": 2, "auto": true, "threats": 3}.merged(base), 0).text.contains("2 Basilisks up against 3 threats"), "a scramble by itself is told")
	check(Page.alert(w, {"type": "AirScramble", "count": 2, "auto": false, "threats": 3}.merged(base), 0).is_empty(), "his own is not")


func test_who_cannot_leave_or_come_home_is_told_once() -> void:
	var s := _practice()
	var w: SimWorld = s.w
	var hud: Object = _hud(w, s.e, 0, false)
	var ps := _of_type(w, "wyvern")
	for p in ps.slice(0, 2):
		var c := Craft13.craft(w, int(p.id))
		c.go = true
		c.state = "deck"
		c.asked = w.tick - 11 * SimWorld.TICK_RATE
		c.why = "The launch tube is broken."
	check_eq(Page.stuck(w, 0).size(), 1, "one reason, one line")
	check_eq(String(Page.stuck(w, 0)[0].text), "2 aircraft cannot leave: The launch tube is broken.", "who, what, why")
	Page.watch(hud, w)
	check_eq(_alerts(hud).filter(func(t): return t.contains("cannot leave")).size(), 1, "told: %s" % [_alerts(hud)])
	hud._alerts.clear()
	w.tick += 2 * SimWorld.TICK_RATE
	Page.watch(hud, w)
	check(_alerts(hud).is_empty(), "not again two seconds later: %s" % [_alerts(hud)])
	w.tick += 61 * SimWorld.TICK_RATE
	Page.watch(hud, w)
	check(not _alerts(hud).is_empty(), "again after a minute")
	var c := Craft13.craft(w, int(ps[0].id))
	c.asked = w.tick - 2
	check(String(Page.stuck(w, 0)[0].text).begins_with(Page.craft_name(ps[1])), "one that has only just asked does not count")
	c.state = "out"
	c.act = "home"
	c.aim = {"way": ""}
	c.why = "No way into the bunker is open."
	check(Page.stuck(w, 0).any(func(a): return bool(a.bad) and String(a.text).contains("cannot come home: No way")), "no way home is told: %s" % [Page.stuck(w, 0)])
	_free_hud(hud)


# ---------------------------------------------------------------- in the Hud
func test_the_floor_shows_its_own_card() -> void:
	var s := _practice()
	var w: SimWorld = s.w
	for type in s.floors:
		var i := Page.Floor11.floor_index(s.e, int(s.floors[type]))
		var hud: Object = _hud(w, s.e, i)
		check(hud._card_title.text.begins_with("B%d" % (i + 1)), "%s: %s" % [type, hud._card_title.text])
		for t in ["Launch Tube", "Air Wing", "Floor Controls"]:
			check(_shown(hud).has(t), "%s has %s: %s" % [type, t, _shown(hud)])
		check(hud.hotkey_clashes.is_empty(), "%s: no key twice: %s" % [type, hud.hotkey_clashes])
		check(hud._insp_info.text.length() > 10, "%s: the lines stand beside it" % type)
		check(hud._insp_icon.texture != null, "with its picture")
		_click(hud, "Floor Controls")
		check(_shown(hud).has("Air Floor") and _shown(hud).any(func(t): return String(t).begins_with("Auto Defense")), "%s: the general card is one click away: %s" % [type, _shown(hud)])
		_click(hud, "Air Floor")
		check(_shown(hud).has("Floor Controls"), "%s: and back" % type)
		_free_hud(hud)


func test_the_cards_lead_into_each_other() -> void:
	var s := _practice()
	var w: SimWorld = s.w
	var i := Page.Floor11.floor_index(s.e, int(s.floors.air_wyvern))
	var hud: Object = _hud(w, s.e, i)
	_click(hud, "Air Wing")
	check_eq(String(hud.bunker.page), "air", "the wing is open")
	check(hud._card_title.text.begins_with("AIR WING"), hud._card_title.text)
	_click(hud, Page.craft_name(AirWing13.list(w, 0)[0]))
	check(_shown(hud).has("Hangar Orders"), "the aircraft: %s" % [_shown(hud)])
	check(hud._insp_hp.visible, "with its health bar")
	_click(hud, "Hangar Orders")
	check(_shown(hud).has("On Alert"), "its hangar orders")
	_click(hud, "Back")
	check(_shown(hud).has("Hangar Orders"), "back to the aircraft")
	_click(hud, "Back")
	check_eq(String(hud.bunker.page), "floor", "back to the floor")
	_click(hud, "Launch Tube")
	check(_shown(hud).has("Hold Open"), "the tube")
	_click(hud, "Launch Control")
	check(hud._card_title.text.begins_with("LAUNCH CONTROL"), hud._card_title.text)
	hud.bunker.switch.floor_view.floor_index = 0
	_draw(hud)
	check_eq(String(hud.bunker.page), "floor", "another floor is looked at: its own card")
	check(not hud._card_title.text.begins_with("LAUNCH CONTROL"), hud._card_title.text)
	_free_hud(hud)


func test_a_press_sends_the_order_and_a_refused_one_says_why() -> void:
	var s := _practice()
	var w: SimWorld = s.w
	var hud: Object = _hud(w, s.e, Page.Floor11.floor_index(s.e, int(s.floors.air_wyvern)))
	_click(hud, "Build Wyvern")
	check_eq(hud.mv.issued.size(), 1, "one order")
	check_eq(hud.mv.issued[0], {"type": "air_build", "building_id": s.id, "floor_id": int(s.floors.air_wyvern), "count": 1, "issuer": 0}, "the right one")
	w.factions[0].credits = 0
	w.factions[0].stock.ore = 0
	_draw(hud)
	var rec := _find(hud, "Build Wyvern")
	check(rec.btn.disabled, "it cannot be paid: grey")
	check(String(rec.btn.tooltip_text).contains("Unavailable:"), "and says why: %s" % rec.btn.tooltip_text)
	hud.mv.issued.clear()
	rec.btn.pressed.emit()
	check(hud.mv.issued.is_empty() and hud._hint.text != "", "a press on it only tells the reason: %s" % hud._hint.text)
	w.submit({"type": "air_build", "issuer": 0, "building_id": s.id, "floor_id": int(s.floors.air_wyvern), "count": 1})
	w.run_ticks(1)
	var said: Array = w.events.filter(func(ev): return ev.type == "CommandRejected")
	if check_eq(said.size(), 1, "refused in the step after"):
		hud.mv.world_events.emit(w.events.duplicate())
		check(_alerts(hud).any(func(t): return t.contains(String(said[0].reason))), "and the player reads the reason: %s" % [_alerts(hud)])
	_free_hud(hud)


func test_a_click_order_leaves_the_bunker_and_waits_for_the_click() -> void:
	var s := _practice()
	var w: SimWorld = s.w
	var hud: Object = _hud(w, s.e, 0)
	var p: Dictionary = _of_type(w, "wyvern")[0]
	Page.open(hud, _craft_st(p))
	_draw(hud)
	_click(hud, "Patrol")
	check_eq(int(hud.bunker.switch.left), 1, "the map is shown")
	var ctx: Dictionary = hud.mv.g2.ctx
	check(String(ctx.get("status", "")).begins_with("PATROL"), "the player is told to click: %s" % ctx.get("status", ""))
	check(hud.mv.issued.is_empty(), "nothing is sent before the click")
	var spot := _spot(w, s.e, 18.0)
	check(not bool(ctx.on_cell.call(Vector2(-50, -50))), "outside the map: the mode stays")
	check(_alerts(hud).any(func(t): return t.contains("outside the map")), "with the reason: %s" % [_alerts(hud)])
	check(bool(ctx.on_cell.call(spot)), "a good place ends it")
	check_eq(hud.mv.issued, [{"type": "air_mission", "craft_ids": [int(p.id)], "kind": "patrol", "issuer": 0, "target": spot}], "and sends the order")
	_free_hud(hud)


func test_aircraft_and_portals_on_the_map() -> void:
	var s := _practice()
	var w: SimWorld = s.w
	var p: Dictionary = _of_type(w, "gryphon")[0]
	check_eq(_send(w, {"type": "air_mission", "craft_ids": [int(p.id)], "kind": "patrol" if (p.missions as Array).has("patrol") else "move", "target": _spot(w, s.e, 18.0)}), "", "sent")
	_go(w, 4000, func(): return bool(AirWing13.craft_page(w, int(p.id), 0).outside))
	if not check(w.entities.has(int(p.id)), "it is in the air"):
		return
	var hud: Object = _hud(w, s.e, 0, false)
	hud.mv.selection = [int(p.id)]
	_draw(hud)
	check(_shown(hud).has("Stop") and _shown(hud).has("Go Home") and _shown(hud).has("Fire Missile"), "in the air: %s" % [_shown(hud)])
	check(not _shown(hud).has("Call Off"), "it has left")
	check(String(_find(hud, "Hangar Orders").btn.text).contains("after landing"), "in the air its readiness is no news: %s" % _find(hud, "Hangar Orders").btn.text)
	check(hud._insp_info.text.contains("Charge") and hud._insp_info.text.contains("Crew: 2 crew"), hud._insp_info.text)
	check(hud._insp_info.text.contains("No damage") and not hud._insp_info.text.contains("Readiness"), "outside: damage, no readiness: %s" % hud._insp_info.text)
	check(hud.hotkey_clashes.is_empty(), "no key twice: %s" % [hud.hotkey_clashes])
	for k in ["W", "A", "S", "D", "H", "P", "B"]:
		check(not hud._hotkeys.has(k), "%s has its own meaning on the map" % k)
	for t in _shown(hud):
		check(String(_find(hud, t).get("hk", "")) != "", "%s has a key" % t)
	_click(hud, "Cabin")
	check(_shown(hud).has("Everybody Off") and hud.hotkey_clashes.is_empty(), "its cabin on the map: %s" % [_shown(hud)])
	_click(hud, "Back")
	check_eq(_send(w, _find(hud, "Stop").cmd), "", "Stop is taken")
	check_eq(_send(w, _find(hud, "Go Home").cmd), "", "Go Home is taken")
	_go(w, 200, func(): return AirWing13.craft_page(w, int(p.id), 0).act == "home")
	check_eq(String(AirWing13.craft_page(w, int(p.id), 0).act), "home", "and it flies home")
	_click(hud, "Hangar Orders")
	check(_shown(hud).has("On Alert"), "its hangar orders on the map too")
	_click(hud, "Back")
	check(_shown(hud).has("Go Home"), "and back")
	var man := w.spawn_unit("rifleman", 0, w.entities[int(p.id)].pos)
	hud.mv.selection = [int(p.id), man]
	_draw(hud)
	check(not _shown(hud).has("Go Home") and _shown(hud).has("Hold"), "with a soldier among them: the orders of units: %s" % [_shown(hud)])
	var t := AirTube13.tube_of(w, s.id)
	for id in [int(t.portal), int(t.pad)]:
		hud.mv.selection = [id]
		_draw(hud)
		check(_shown(hud).has("Hold Open" if id == int(t.portal) else "Repair Pad First"), "%s has its card: %s" % [w.entities[id].def, _shown(hud)])
	for r in w.sys_state.air_basilisk13.ramps.values() + w.sys_state.air_basilisk13.cradles.values():
		hud.mv.selection = [int(r.portal)]
		_draw(hud)
		check(_shown(hud).has("Show Floor"), "%s leads to its floor: %s" % [w.entities[int(r.portal)].def, _shown(hud)])
	_free_hud(hud)


func test_drones_on_the_map() -> void:
	var w := _air_world()
	var e := _full(w, ["air_furies"])
	var f := _fury(w, e)
	f.stock.harpy = 12
	check_eq(_send(w, _fl(e, F, "air_drone_launch", {"drone": "harpy", "nose": "grenade", "count": 6, "target": _spot(w, e, 14.0)})), "", "six up")
	_go(w, 1500, func(): return Furies13.state(w).flights.size() >= 3)
	var ids: Array = Furies13.state(w).flights.keys()
	var c := Page.card(w, 0, _st("swarm", ids[0], {"ids": ids}))
	check(String(c.title).begins_with("DRONES"), c.title)
	check(str(c.lines).contains("%d x Harpy" % ids.size()), "%s" % [c.lines])
	check_eq(_send(w, _btn(c, "Call Harpy Home").cmd), "", "called home")
	check(Page.card(w, 1, _st("swarm", ids[0], {"ids": ids})).buttons.is_empty(), "not by the other side")


func test_the_open_card_is_worked_out_once_a_tick_and_never_during_a_step() -> void:
	var s := _practice()
	var w: SimWorld = s.w
	var hud: Object = _hud(w, s.e, Page.Floor11.floor_index(s.e, int(s.floors.air_wyvern)))
	var st := Page.state_of(hud)
	var a := Page.now(hud, w, st)
	check(is_same(a, Page.now(hud, w, st)), "asked twice in a tick: the same card")
	w.tick += 1
	check(not is_same(a, Page.now(hud, w, st)), "a new tick: a new one")
	a = Page.now(hud, w, st)
	hud.mv.free = false
	w.tick += 1
	check(is_same(a, Page.now(hud, w, st)), "while the rules run nothing is asked")
	hud.mv.free = true
	var before := Page.sig(hud, w)
	w.sys_state.air_wing13.floors[int(s.floors.air_wyvern)].auto = not bool(w.sys_state.air_wing13.floors[int(s.floors.air_wyvern)].auto)
	w.tick += 1
	check(Page.sig(hud, w) != before, "a changed button makes the card new")
	_free_hud(hud)


func test_every_picture_is_there() -> void:
	var s := _practice()
	var w: SimWorld = s.w
	var ids := {}
	for st in _states(s) + [_st("fit", int(s.e.understrike_floors[0].id))]:
		var c := Page.card(w, 0, st)
		for b in c.buttons:
			ids[String(b.icon)] = true
		ids[String(c.get("icon", ""))] = true
	for type in C5.ORDER:
		ids["us_" + type] = true
	for p in ["portal", "pad", "ramp", "cradle"]:
		ids["a_g13_air_" + p] = true
	for k in ["strike", "strafe", "patrol", "guard", "air", "drop", "extract", "medevac", "land", "pad", "open", "shut", "site", "stop", "home", "module", "beds", "lift", "nose", "salvo", "scramble", "rule"]:
		ids["air_o_" + k] = true
	ids.erase("")
	var pictures := {}
	for id in ids:
		var t = ArtCatalog.icon(id)
		if not check(t != null, "%s has a picture" % id):
			continue
		var im: Image = t.get_image()
		check_eq(im.get_size(), Vector2i(32, 32), "%s is 32 x 32" % id)
		var pink := 0
		for y in 32:
			for x in 32:
				var px := im.get_pixel(x, y)
				pink += int(px.a > 0.5 and px.r > 0.8 and px.b > 0.8 and px.g < 0.3)
		check(pink < 40, "%s is not the magenta square" % id)
		if id.begins_with("us_air_") or id.begins_with("air_o_"):
			var h := hash(im.get_data())
			check(not pictures.has(h), "%s has a picture of its own, not %s's" % [id, pictures.get(h, "")])
			pictures[h] = id


func test_without_the_rule_the_hud_is_as_before() -> void:
	var w := _world({"network13": true, "airwing13": false})
	var e: Dictionary = _bunkers(w, 1)[0]
	check(not Page.on(w) and not Page.plays(w, 0), "off")
	var hud: Object = _hud(w, e, 0)
	check_eq(Page.sig(hud, w), "", "nothing in the card's signature")
	for t in _shown(hud):
		check(not String(t) in ["Air Floors", "Air Floor", "Air Wing", "Launch Tube"], "no %s" % t)
	hud.bunker.page = "air"
	check(not Page.build(hud, e) and not Page.inspect(hud, w), "nothing is drawn for the page")
	hud.bunker.page = "floor"
	check(not Page.event(hud, w, {"type": "AirPadLost", "owners": [0]}) and not Page.event(hud, w, {"type": "AirPadBusy"}), "the older aircraft's events stay theirs")
	hud.bunker.active = false
	var man := w.spawn_unit("rifleman", 0, e.pos)
	check(not Page.unit_card(hud, [man]), "no aircraft card")
	Page.watch(hud, w)
	check(not hud.has_meta(Page.META_SAID), "nothing is watched")
	check_eq(Page.card(w, 0, _st("wing")).buttons.size(), 0, "no page")
	check_eq(Page.card(w, 0, _st("wing")).lines, [AirTube13.NOT_ON], "only that the rule is off")
	check(not w.cache.has("air13_site"), "and no notes are made")
	_free_hud(hud)
	var on := _air_world()
	check(not Page.event(null, on, {"type": "AirPadBusy"}), "with the rule on too: an event without owners is the older aircraft's")


## The three places in the Hud that carry news: the event list, the watch on those that wait, the card that changes by itself.
func test_events_reach_the_player() -> void:
	var s := _practice()
	var w: SimWorld = s.w
	var hud: Object = _hud(w, s.e, Page.Floor11.floor_index(s.e, int(s.floors.air_wyvern)))
	hud.mv.world_events.emit([{"type": "AirPortalFound", "owners": [0], "by": 1, "building_id": s.id}, {"type": "AirLaunched", "owners": [0], "building_id": s.id, "id": 1, "craft": "wyvern"}])
	check_eq(_alerts(hud).filter(func(t): return t.contains("found your launch portal")).size(), 1, "the found portal is told: %s" % [_alerts(hud)])
	hud.mv.world_events.emit([{"type": "AirCraftBuilt", "owners": [0], "building_id": s.id, "floor_id": int(s.floors.air_wyvern), "craft": "wyvern"}])
	check_eq(int(hud._bunker_jump.get("floor_id", -1)), int(s.floors.air_wyvern), "Space leads to the floor")
	check(not Page.event(hud, w, {"type": "AirPadBusy", "building_id": s.id}), "an event without owners stays the older aircraft's, also with the wing on")
	var c := Craft13.craft(w, int(_of_type(w, "wyvern")[0].id))
	c.go = true
	c.state = "deck"
	c.asked = w.tick - 11 * SimWorld.TICK_RATE
	c.why = "The launch tube is broken."
	hud._refresh()
	check(_alerts(hud).any(func(t): return t.contains("cannot leave")), "who waits is told by the ordinary refresh: %s" % [_alerts(hud)])
	w.sys_state.air_wing13.floors[int(s.floors.air_wyvern)].auto = false
	w.tick += 1
	hud._refresh()
	check(_shown(hud).has("Ready: By Hand"), "the card follows the floor without a click: %s" % [_shown(hud)])
	_free_hud(hud)


func test_the_rarer_orders_are_taken_too() -> void:
	var w := _air_world()
	w.factions[0].credits = 90000
	var e := _full(w, ["air_basilisk"])
	var floor := _st("floor", _floor_id(e, W))
	for i in 3:
		check_eq(_send(w, _btn(Page.card(w, 0, floor), "Build Wyvern").cmd), "", "Wyvern %d ordered" % (i + 1))
	var f := _fac(w, e, W)
	var n := int(f.queue)
	check(n > 0, "some wait for the line")
	check_eq(_send(w, _btn(Page.card(w, 0, floor), "Take One Back").cmd), "", "one taken back")
	check_eq(int(f.queue), n - 1, "one fewer waits")
	var c := _craft(w, e, G)
	var spot := _spot(w, e, 16.0)
	check_eq(_send(w, _fly(c, "move", {"target": spot})), "", "sent off")
	_go(w, 4000, func(): return bool(AirWing13.craft_page(w, int(c.id), 0).outside) and AirWing13.craft_page(w, int(c.id), 0).act != "rise")
	var foe := _target(w, spot)
	_go(w, 1500, func(): return w.entities.has(int(c.id)) and (w.entities[int(c.id)].pos as Vector2).distance_to(spot) < 4.0)
	var card := Page.card(w, 0, _craft_st(AirWing13.craft_page(w, int(c.id), 0)))
	var fire := Page.order_at(w, 0, _btn(card, "Fire Missile").pick, foe.pos, foe)
	check_eq(fire, {"type": "air_fire", "craft_ids": [int(c.id)], "missile": "at", "issuer": 0, "target_id": int(foe.id)}, "four missiles at that enemy")
	check_eq(_send(w, fire), "", "fired")
	check(Page.order_at(w, 0, _btn(card, "Fire Frag").pick, spot, null).has("why"), "at nobody: it says so")
	var b: Dictionary = _bunkers(w, 2)[1]
	_dig(w, b, 5)
	check(AirTube13.build_now(w, b, 4, true), "a second tube")
	AirTube13.build_floor_now(w, b, b.understrike_floors[4], "air_gryphon")
	AirWing13._sync(w)
	card = Page.card(w, 0, _craft_st(AirWing13.craft_page(w, int(c.id), 0), "hangar"))
	var move := _titles(card).filter(func(t): return String(t).begins_with("Move to "))
	if check_eq(move.size(), 1, "the other hangar is offered: %s" % [_titles(card)]):
		check_eq(_send(w, _btn(card, move[0]).cmd), "", "it moves there")
		check_eq(int(c.floor), int(b.understrike_floors[4].id), "and belongs there now")
	var r: Dictionary = w.sys_state.air_basilisk13.ramps.values()[0]
	w.remove_entity(int(r.portal)) if w.has_method("remove_entity") else w.entities.erase(int(r.portal))
	w.run_ticks(2)
	var again := _btn(Page.card(w, 0, _st("floor", _floor_id(e, B))), "Rebuild Portal")
	if check(not again.is_empty(), "a lost ramp portal can be built again: %s" % [_titles(Page.card(w, 0, _st("floor", _floor_id(e, B))))]):
		check_eq(again.cmd, {"type": "air_ramp", "building_id": int(e.id), "floor_id": _floor_id(e, B)}, "its order")
		check_eq(_send(w, again.cmd), "", "and is taken")


## AIR-10: the three projects of each aircraft on the card of a research building, with their names, costs and reasons.
func test_the_research_card_knows_the_air_projects() -> void:
	const Data = preload("res://presentation/hud/g3b_data.gd")
	var w := _air_world({}, false)
	var ids := AirWing13.projects(w, 0)
	check_eq(ids.size(), 15, "three for each of the five")
	for id in ids:
		var p: Dictionary = Data.research_projects().get(id, {})
		check_eq(Data.project_name(id), String(Content.research(id).name), "%s by its name" % id)
		check(not (p.get("cost", {}) as Dictionary).is_empty() and int(p.get("time", 0)) > 0 and int(p.get("for_stage", 0)) == 10, "%s: cost, time and stage: %s" % [id, p])
	check_eq(Data.research_projects().keys().filter(func(id): return not ids.has(id)).size(), Content.table("research").keys().filter(func(id): return not String(id).begins_with("_")).size(), "the older ones as before")
	var lab := w.spawn_building("research_station", 0, w.cell_of(_spot(w, _bunkers(w, 1)[0], 20.0)), true)
	var hud: Object = _hud(w, _bunkers(w, 1)[0], 0, false)
	hud.mv.selection = [lab]
	_draw(hud)
	var rec: Array = hud._card_buttons.filter(func(r): return String(r.get("project", "")) == "ua_wyvern_airframe")
	if check_eq(rec.size(), 1, "the first Wyvern project is on the card: %s" % [_shown(hud)]):
		check(String(rec[0].btn.tooltip_text).contains("VTOL Strike Airframe") and String(rec[0].btn.tooltip_text).contains("1300"), "its tooltip: %s" % rec[0].btn.tooltip_text)
		check(rec[0].btn.disabled and String(rec[0].btn.tooltip_text).contains("Build a launch tube"), "and why not yet")
	_free_hud(hud)


## Owner: a power cut slows a floor, it never stops it. The floor's card says so.
func test_a_floor_without_power_says_so() -> void:
	var w := _air_world()
	var e := _full(w, ["air_basilisk"])
	var floors: Array = [_st("floor", _floor_id(e, W)), _st("floor", _floor_id(e, B))]
	for st in floors:
		check(not (Page.card(w, 0, st).lines as Array).has(Page.DARK), "with power nothing is said")
	e.understrike_floors[1].room.enabled = false
	for b in w.entities.values():
		if int(b.owner) == 0 and b.get("kind", "") == "building" and float(Content.building(String(b.def)).get("power", 0)) > 0:
			b.built = false
	w.run_ticks(2)
	check(not Understrike.bunker_has_power(w, e), "the power is out")
	for st in floors:
		check_eq((Page.card(w, 0, st).lines as Array).slice(0, 2), [Page.DARK, Page.POWER_FIX], "it comes first, and what to build")
		check(not (Page.card(w, 0, st).buttons as Array).is_empty(), "the orders stay")
	e.understrike_floors[1].room.enabled = true
	check(Page.power_words(w, e) == "" and Page.stuck(w, 0).is_empty(), "power again: nothing is said")
	e.understrike_floors[W].room.cut13 = true   # the bunker's own grid (slice 3) serves the lights and has cut off an air floor
	check_eq(Page.card(w, 0, floors[1]).lines[0], Page.DARK, "a cut by the bunker's own grid is told too")
	var told := Page.stuck(w, 0)
	check_eq(told.size(), 1, "one line for the bunker")
	check(String(told[0].text).contains("half speed") and String(told[0].text).contains("Build a Power room") and String(told[0].text).length() <= 90, "what is wrong and what to build: %s" % told[0].text)
	_dig(w, e, 8)
	AirTube13.build_floor_now(w, e, e.understrike_floors[S], "air_stores")
	AirWing13.Stores13._sync(w)
	AirWing13.Stores13.of(w, int(e.id)).bank.carry = true
	check_eq(Page.card(w, 0, floors[1]).lines[0], Page.CARRIED, "with the energy bank it runs on, and that is said")
	check(String(Page.stuck(w, 0)[0].text).contains("energy bank"), "also in the alert: %s" % Page.stuck(w, 0)[0].text)
