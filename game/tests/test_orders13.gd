extends "res://tests/test_base.gd"
## G13 WP3b: every slice 1 order has a button, hotkey, tooltip and disabled reason on the bunker card (C14, R9); grouped alerts.
## The card is the real Hud built over a stub match view and a stub floor view (no scene, no frames).

const Understrike = preload("res://sim/systems/understrike11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Links13 = preload("res://sim/systems/links13.gd")
const Page13 = preload("res://presentation/hud/network_page13.gd")
const ScaledLayer = preload("res://presentation/hud/scaled_layer.gd")
const HudTheme = preload("res://presentation/hud/hud_theme.gd")
const HudScript = preload("res://presentation/hud/hud.gd")
const LEVIATHAN := "a_mb_leviathan"
const ATLAS := "a_mb_atlas"
const IFV := "a_mb_delver"   # a one-bay vehicle


class StubFloorView extends RefCounted:
	var e: Dictionary = {}
	var floor_index := 0
	var plan_mode: Dictionary = {}
	var picked: Array = []
	var selection: Array = []   # ids, kept across bunkers like the real floor view
	var w: SimWorld = null
	func world() -> SimWorld:
		return w
	func hover_text() -> String:
		return ""
	func entrance() -> Dictionary:
		return e
	func current_floor() -> Dictionary:
		return e.understrike_floors[floor_index]
	func selected_units() -> Array:
		return picked
	func cancel_plan() -> void:
		plan_mode = {}
	func begin_plan(kind: String, template: String) -> void:
		plan_mode = {"kind": kind, "template": template}


class StubSwitch extends RefCounted:
	var floor_view = null
	var entered: Array = []
	func enter(id: int, _f := 0) -> void:
		entered.append(id)
	func leave() -> void:
		pass


class StubMV extends Node:
	signal world_events(events)
	var _world: SimWorld = null
	var player_fid := 0
	var paused := false
	var speed := 1.0
	var under_switch = null
	var issued: Array = []
	func issue(cmd: Dictionary) -> void:
		issued.append(cmd)


## Two bunkers of side 0 with a portal on B1 each (the test_links13 scene).
func _scene(extra := 0) -> Dictionary:
	var w := make_world({"network13": true})
	for i in int(w.map.w) * int(w.map.h):
		w.map.terrain[i] = Terrain.GRASS
	w.factions[0].stage = 10
	w.factions[0].stock["ore"] = 5000
	w.factions[0].stock["credits"] = 99999
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	var bunkers: Array = []
	for ring in [4, 6, 8, 10, 12, 14, 16, 18]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if bunkers.size() < 2 + extra and Construction.placement_error(w, 0, Understrike.ENTRANCE, cell).is_empty() \
					and bunkers.all(func(b): return absi(cell.x - b.cell.x) + absi(cell.y - b.cell.y) >= 9):
				bunkers.append(w.entities[w.spawn_building(Understrike.ENTRANCE, 0, cell, true)])
	var out := {"w": w, "bunkers": bunkers, "portals": []}
	for b in bunkers:
		out.portals.append(Links13.build_portal_now(w, b, b.understrike_floors[0], 7))
	return out


func _park(w: SimWorld, entrance: Dictionary, def: String, floor := 0) -> Dictionary:
	return Understrike.park_practice_vehicle(w, entrance, entrance.understrike_floors[floor], def)


## The real Hud, its bunker mode on `e`'s floor `floor`, card built.
func _hud(w: SimWorld, e: Dictionary, page := "floor", picked: Array = []) -> Object:
	var mv := StubMV.new()
	mv._world = w
	var fv := StubFloorView.new()
	fv.e = e
	fv.w = w
	fv.picked = picked
	for u in picked:
		fv.selection.append(int(u.id) if u is Dictionary else int(u))
	var sw := StubSwitch.new()
	sw.floor_view = fv
	mv.under_switch = sw
	var hud = HudScript.new()
	hud.set_meta("stub_mv", mv)
	hud.mv = mv   # Hud.setup minus the drone camera, which needs a live viewport
	hud.layer = ScaledLayer.new()
	hud.add_child(hud.layer)
	hud.layer.root.theme = HudTheme.make_theme()
	hud._build_ui()
	mv.world_events.connect(hud._on_events)
	hud.bunker.switch = sw
	hud.bunker.active = true
	hud.bunker.page = page
	hud._clear_card()
	hud._build_bunker_card(e)
	hud._update_card_state("bunker", [e], w)
	return hud


func _free(hud: Object) -> void:
	var mv: Node = hud.get_meta("stub_mv")
	hud.free()
	mv.free()


## The card buttons whose first line starts with `title`.
func _find(hud: Object, title: String) -> Dictionary:
	for rec in hud._card_buttons:
		var btn: Button = rec.btn
		if is_instance_valid(btn) and btn.text.split("\n")[0].replace("\u00A0", " ") == title:
			return rec
	return {}


func _titles(hud: Object) -> Array:
	var out: Array = []
	for rec in hud._card_buttons:
		out.append(String(rec.btn.text.split("\n")[0]).replace("\u00A0", " "))
	return out


func test_card_builds_with_the_real_hud() -> void:
	var s := _scene()
	if not check(not s.bunkers.is_empty() and s.bunkers.size() == 2, "scene has two bunkers"):
		return
	var hud := _hud(s.w, s.bunkers[0])
	var t := _titles(hud)
	check(t.has("Network"), "Network button: %s" % str(t))
	_free(hud)


## The keys of every card button that has a hotkey badge.
func _keys(hud: Object) -> Dictionary:
	var out := {}
	for rec in hud._card_buttons:
		var hk := String(rec.get("hk", ""))
		if hk == "":
			var badge: Node = rec.btn.get_node_or_null("HotkeyBadge")
			hk = String(badge.text) if badge != null else ""
		if hk != "":
			out[hk] = rec
	return out


## Prove one button: shown with its text, hotkey badge and tooltip; its disabled state equals the validator's reason.
func _prove(hud: Object, w: SimWorld, title: String, key: String, tip_part: String) -> Dictionary:
	var rec := _find(hud, title)
	if not check(not rec.is_empty(), "button '%s' shown (have %s)" % [title, str(_titles(hud))]):
		return {}
	var btn: Button = rec.btn
	if key != "":
		check_eq(hud._hotkeys.get(key, null), btn, "'%s' answers hotkey %s" % [title, key])
	check(tip_part == "" or btn.tooltip_text.contains(tip_part), "'%s' tooltip has '%s': %s" % [title, tip_part, btn.tooltip_text])
	if rec.has("cmd"):
		var why := w.preview_command(rec.cmd)
		check_eq(btn.disabled, why != "", "'%s' disabled iff the validator refuses" % title)
		if why != "":
			check(btn.tooltip_text.contains(why), "'%s' tooltip carries the validator text '%s'" % [title, why])
			check_eq(String(rec.get("reason", "")), why, "'%s' reason = preview_command" % title)
	return rec


func test_g13_off_shows_no_g13_button_and_g12_keys_stay() -> void:
	var w := make_world()
	w.factions[0].stage = 8
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	var e := {}
	for cell in Construction.ring_cells(hq.cell, int(hq.size), 4):
		if e.is_empty() and Construction.placement_error(w, 0, Understrike.ENTRANCE, cell).is_empty():
			e = w.entities[w.spawn_building(Understrike.ENTRANCE, 0, cell, true)]
	if not check(not e.is_empty(), "G12 bunker"):
		return
	var hud := _hud(w, e)
	var titles := _titles(hud)
	for t in titles:
		check(not (String(t) in ["Network", "Resume Bore", "Line Link", "Reopen Link", "Cancel Trip"]) and not String(t).begins_with("Connect to") and not String(t).begins_with("Send to"), "no G13 button with G13 off: %s" % t)
	_free(hud)
	var dig := _hud(w, e, "dig")
	check(not _titles(dig).has("Link Portal"), "no Link Portal tool with G13 off")
	_free(dig)


func test_floor_card_network_and_keys_do_not_collide() -> void:
	var s := _scene()
	if not check(s.bunkers.size() == 2, "two bunkers"):
		return
	var w: SimWorld = s.w
	var hud := _hud(w, s.bunkers[0])
	_prove(hud, w, "Network", "J", "Bunkers, links and trips.")
	var g13 := ["J", "C", "U", "I", "O", "Z", "X", "M", "F"]
	var g12 := make_world()
	var Hotkeys = preload("res://presentation/ui5/panels/hotkeys.gd")
	for k in g13:
		check(not Hotkeys.GLOBAL.has(k), "%s is not a global key" % k)
	check(Hotkeys.GLOBAL.has("P") and not (g13.has("P")), "P stays the pause key and no G13 button uses it")
	for rec in hud._card_buttons:   # every G12 card key this card already uses is untouched by a G13 button
		var hk := String(rec.get("hk", ""))
		if hk in g13 and not String(rec.btn.text).begins_with("Network") and not String(rec.btn.text).begins_with("Connect") and not String(rec.btn.text).begins_with("Send") and not String(rec.btn.text).begins_with("More") and not String(rec.btn.text).begins_with("Cancel Trip"):
			check(false, "G13 key %s also used by %s" % [hk, rec.btn.text])
	hud._hotkeys.get("J").pressed.emit()
	check_eq(hud.bunker.page, "network", "J opens the Network page")
	_free(hud)


func test_dig_page_link_portal_tool() -> void:
	var s := _scene()
	if not check(s.bunkers.size() == 2, "two bunkers"):
		return
	var w: SimWorld = s.w
	var e: Dictionary = s.bunkers[0]
	var hud := _hud(w, e, "dig")
	var rec := _find(hud, "Link Portal")
	if not check(not rec.is_empty(), "Link Portal tool: %s" % str(_titles(hud))):
		return
	var keys := _keys(hud)
	var key := ""
	for k in keys:
		if keys[k] == rec:
			key = k
	check(key in ["Q", "W", "E", "R", "T", "Y", "U", "I", "O", "P"], "its key is one of Q..P: %s" % key)
	check_eq(rec.btn.tooltip_text.split("\n")[0].split("   [")[0], Page13.portal_tip(), "tooltip text")
	check_eq(hud._hotkeys.get(key), rec.btn, "hotkey answers")
	# this floor already has a portal (built by the fixture): the tool is greyed with the validator's words
	check(rec.btn.disabled and rec.btn.tooltip_text.contains("This floor already has a portal."), "second portal refused: %s" % rec.btn.tooltip_text)
	rec.btn.disabled = false
	hud._hotkeys[key].pressed.emit()
	check_eq(String(hud.bunker.floor_view().plan_mode.get("template", "")), "portal", "pressing arms the portal plan")
	_free(hud)
	# a floor with no portal: enabled
	var floor2: Dictionary = e.understrike_floors[0]
	check(Page13.floor_has_portal_work(floor2), "fixture floor has a portal work")


func test_connect_resume_line_reopen_buttons() -> void:
	var s := _scene()
	if not check(s.bunkers.size() == 2, "two bunkers"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var hud := _hud(w, a)
	var rec := _prove(hud, w, "Connect to Bunker 2", "C", "bores a link to Bunker 2")
	check(rec.is_empty() or rec.btn.disabled, "no Leviathan: Connect is greyed")
	check(rec.is_empty() or rec.btn.tooltip_text.contains("Park a Leviathan-class borer on B1"), "the reason names what to park: %s" % (rec.btn.tooltip_text if not rec.is_empty() else ""))
	_free(hud)
	var lev := _park(w, a, LEVIATHAN)
	hud = _hud(w, a)
	rec = _prove(hud, w, "Connect to Bunker 2", "C", "8 ore a tile, about")
	check(not rec.is_empty() and not rec.btn.disabled, "Leviathan parked: Connect enabled")
	check_eq(int(rec.cmd.vehicle_id), int(lev.id), "Connect carries the Leviathan's id")
	hud._hotkeys["C"].pressed.emit()
	var mv: Node = hud.get_meta("stub_mv")
	check(mv.issued.size() == 1 and String(mv.issued[0].type) == "network13_connect" and int(mv.issued[0].to_portal_id) == int(s.portals[1]), "pressing C issues network13_connect to the far portal")
	_free(hud)
	# issue it for real, then pause the bore: Resume Bore on the starting floor
	do_cmd(w, 0, {"type": "network13_connect", "building_id": a.id, "portal_id": s.portals[0], "to_portal_id": s.portals[1], "vehicle_id": lev.id})
	var net: Dictionary = w.sys_state.network13
	var link: Dictionary = net.links[int(net.portals[int(s.portals[0])].link)]
	link.bore.pause = "Paused: the Leviathan is not at the portal."
	link.bore.borer = -1
	hud = _hud(w, a)
	rec = _prove(hud, w, "Resume Bore", "C", "Paused: the Leviathan is not at the portal.")
	check(not _titles(hud).has("Connect to Bunker 2"), "a linked portal offers no new Connect")
	_free(hud)
	# open, unlined: Line Link (no key); Atlas needed
	link.state = "open"
	link.bore = {}
	link.erase("bore")
	hud = _hud(w, a)
	rec = _prove(hud, w, "Line Link", "", "6 ore a tile. A lined link cannot collapse.")
	check(rec.is_empty() or rec.btn.disabled, "no Atlas: Line Link greyed")
	_free(hud)
	a.understrike_floors[0].vehicles.clear()   # the Leviathan has left; room for the Atlas
	_park(w, a, ATLAS)
	hud = _hud(w, a)
	rec = _prove(hud, w, "Line Link", "", "")
	check(not rec.is_empty() and not rec.btn.disabled, "Atlas parked: Line Link enabled")
	_free(hud)
	# blocked, then collapsed: Reopen Link with each tooltip
	link.state = "blocked"
	link.cut = {"at": 5, "cause": "cave-in", "tick": w.tick}
	hud = _hud(w, a)
	rec = _prove(hud, w, "Reopen Link", "", "Crews clear the cave-in: 70 ore, about 20 s.")
	check(not rec.is_empty() and not rec.btn.disabled, "blocked: Reopen Link enabled without a borer")
	_free(hud)
	link.state = "collapsed"
	hud = _hud(w, a)
	rec = _prove(hud, w, "Reopen Link", "", "The Leviathan re-bores the collapsed tiles: 8 ore a tile.")
	_free(hud)


func test_send_buttons_cancel_trip_and_more() -> void:
	var s := _scene(4)
	if not check(s.bunkers.size() >= 6, "six bunkers fit (%d)" % s.bunkers.size()):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var unit := _park(w, a, IFV)
	var hud := _hud(w, a, "floor", [unit])
	var names: Array = []
	for t in _titles(hud):
		if String(t).begins_with("Send to"):
			names.append(String(t))
	check_eq(names.size(), 4, "four Send buttons on the first card page: %s" % str(names))
	var rec := _prove(hud, w, "Send to Bunker 2", "U", "parks in a free bay at Bunker 2")
	check(not rec.is_empty() and rec.btn.disabled and rec.btn.tooltip_text.contains("This bunker has no finished portal.") or rec.is_empty() or rec.btn.tooltip_text.contains("Unavailable"), "refused while no link: reason shown")
	_prove(hud, w, "Send to Bunker 3", "I", "")
	_prove(hud, w, "Send to Bunker 4", "O", "")
	_prove(hud, w, "Send to Bunker 5", "Z", "")
	var more_send: Button = hud._hotkeys.get("M")
	check(more_send != null and more_send.text.begins_with("More"), "More button on M reaches the fifth bunker (R9)")
	var more_connect: Button = hud._hotkeys.get("F")   # five other portals: Connect pages too (3 a page)
	check(more_connect != null and more_connect.text.begins_with("More"), "More button on F reaches the fourth Connect target")
	more_connect.pressed.emit()
	check_eq(int(hud.get_meta("net13_conn_page", 0)), 1, "More (Connect) moves to its page 2")
	more_send.pressed.emit()
	check_eq(int(hud.get_meta("net13_send_page", 0)), 1, "More moves to page 2")
	hud._clear_card()
	hud._build_bunker_card(a)
	check(_titles(hud).has("Send to Bunker 6") or s.bunkers.size() < 6, "page 2 shows Bunker 6")
	_free(hud)
	# no vehicle selected: no Send button
	hud = _hud(w, a, "floor", [])
	check(not _titles(hud).any(func(t): return String(t).begins_with("Send to")), "no vehicle selected: no Send")
	_free(hud)


func test_cancel_trip_button_for_a_vehicle_on_its_way() -> void:
	var s := _scene()
	if not check(s.bunkers.size() == 2, "two bunkers"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var net: Dictionary = w.sys_state.network13
	var unit := _park(w, a, IFV)
	net.trips[900] = {"id": 900, "owner": 0, "unit_id": int(unit.id), "from": int(a.id), "to": int(s.bunkers[1].id), "route": [], "leg": 0,
		"portal": int(s.portals[0]), "phase": "to_portal", "pos": 0, "dir": 1, "step": 20, "wait_until": 0, "reserve": {}, "reason": "", "unit": {}}
	var hud := _hud(w, a, "floor", [unit])
	var rec := _prove(hud, w, "Cancel Trip", "X", "Stop the trip; the vehicle stays in this bunker.")
	check(not rec.is_empty() and int(rec.cmd.trip_id) == 900, "cancel names the trip")
	check(not Page13.trip_line(w, unit).is_empty() and Page13.trip_line(w, unit).begins_with("On its way to Bunker 2"), "inspector line: %s" % Page13.trip_line(w, unit))
	_free(hud)


func test_network_page_buttons_open_act_and_page() -> void:
	var s := _scene()
	if not check(s.bunkers.size() == 2, "two bunkers"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var net: Dictionary = w.sys_state.network13
	var lev := _park(w, a, LEVIATHAN)
	do_cmd(w, 0, {"type": "network13_connect", "building_id": a.id, "portal_id": s.portals[0], "to_portal_id": s.portals[1], "vehicle_id": lev.id})
	var link: Dictionary = net.links[int(net.portals[int(s.portals[0])].link)]
	link.state = "open"
	link.erase("bore")
	var atlas := _park(w, s.bunkers[1], ATLAS)   # the Atlas waits at the FAR end: Line Link must use that end
	var hud := _hud(w, a, "network")
	var rows := Page13.rows(w, 0)
	var line_row := {}
	for r in rows:
		if r.kind == "link":
			line_row = r
	check_eq(String(line_row.get("label", "")), "Line Link", "link row offers Line Link")
	check_eq(int(line_row.cmd.building_id), int(s.bunkers[1].id), "Line Link is issued from the end that has the Atlas")
	check_eq(int(line_row.cmd.vehicle_id), int(atlas.id), "with that Atlas")
	var asked: Dictionary = line_row.cmd.duplicate()
	asked.issuer = 0
	check_eq(w.preview_command(asked), "", "and the validator accepts it")
	var back := _find(hud, "Back")
	check(not back.is_empty() and hud._hotkeys.get("J") == back.btn, "Back on J")
	var act := _find(hud, "Line Link")
	check(not act.is_empty(), "link action button")
	var mv: Node = hud.get_meta("stub_mv")
	act.btn.pressed.emit()
	check(mv.issued.size() == 1 and String(mv.issued[0].type) == "network13_line_link", "link action issues network13_line_link")
	_free(hud)
	hud = _hud(w, a, "network")
	var entered: Array = hud.bunker.switch.entered
	var open2 := _find(hud, "Bunker 2")
	check(not open2.is_empty(), "bunker row button: %s" % str(_titles(hud)))
	if not open2.is_empty():
		open2.btn.pressed.emit()
		check_eq(entered, [int(s.bunkers[1].id)], "the bunker button enters Bunker 2")
	_free(hud)
	# a held vehicle reads as stopped in the link
	check_eq(String(Page13.PHASES.held), "stopped in the link", "held words")
	# more than 8 rows: < and >
	for i in 10:
		net.trips[1000 + i] = {"id": 1000 + i, "owner": 0, "unit_id": 5000 + i, "from": int(a.id), "to": int(s.bunkers[1].id), "route": [], "leg": 0,
			"portal": int(s.portals[0]), "phase": "at_portal", "pos": 0, "dir": 1, "step": 20, "wait_until": 0, "reserve": {}, "reason": "", "unit": {}}
	hud = _hud(w, a, "network")
	var next := _find(hud, ">")
	check(not next.is_empty() and hud._hotkeys.get(".") == next.btn, "'>' on '.'")
	next.btn.pressed.emit()
	check_eq(int(hud.get_meta("net13_page", 0)), 1, "'>' goes to page 2")
	var prev := _find(hud, "<")
	check(not prev.is_empty() and hud._hotkeys.get(",") == prev.btn, "'<' on ','")
	_free(hud)


## Every link and trip button keeps the normal button height: a short label and state, the long reason in the tooltip.
func test_network_link_and_trip_buttons_keep_the_normal_height() -> void:
	var s := _scene()
	if not check(s.bunkers.size() == 2, "two bunkers"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var net: Dictionary = w.sys_state.network13
	var lev := _park(w, a, LEVIATHAN)
	do_cmd(w, 0, {"type": "network13_connect", "building_id": a.id, "portal_id": s.portals[0], "to_portal_id": s.portals[1], "vehicle_id": lev.id})
	var link: Dictionary = net.links[int(net.portals[int(s.portals[0])].link)]
	var long_reason := "Paused: the Leviathan is not at the portal, and the crew cannot reach the far wall of the cave-in."
	var states: Array = [
		{"state": "boring", "pause": long_reason, "lined": false},
		{"state": "boring", "pause": "", "lined": false},
		{"state": "blocked", "cause": "cave-in at tile 18, rock fall across the whole gallery", "lined": false},
		{"state": "collapsed", "cause": "the roof came down at tile 18 under the weight of the road", "lined": false},
		{"state": "open", "lined": true},
		{"state": "open", "lined": false},
		{"state": "severed", "cause": "a trip is still inside the link", "lined": false}]
	var phases: Array = ["held", "returning", "in_link", "at_portal", "to_portal", "to_bay"]
	for st in states:
		for phase in phases:
			link.state = st.state
			link.lined = st.lined
			link.max_hp = 1000
			link.hp = 1000
			link.erase("cut")
			if st.has("cause"):
				link.cut = {"at": 18, "cause": st.cause, "tick": 1}
			if st.state == "boring":
				link["bore"] = {"from": int(s.portals[0]), "borer": -1, "done": 7, "ticks": 0, "pause": st.pause}
			else:
				link.erase("bore")
			net.trips[900] = {"id": 900, "owner": 0, "unit_id": 77, "from": int(a.id), "to": int(s.bunkers[1].id), "route": [int(link.id)], "leg": 0,
				"portal": int(s.portals[0]), "phase": phase, "pos": 12400, "dir": 1, "step": 40, "wait_until": 0, "reserve": {},
				"reason": long_reason, "unit": {"id": 77, "def": LEVIATHAN}}
			var hud := _hud(w, a, "network")
			var seen := 0
			for rec in hud._card_buttons:
				var btn: Button = rec.btn
				var first := String(btn.text.split("\n")[0])
				if first.begins_with("Bunker ") or first in ["Back", "<", ">"]:
					continue
				seen += 1
				var lines := btn.text.split("\n")
				var label := "%s/%s: %s" % [st.state, phase, btn.text.replace("\n", " | ")]
				check(lines.size() <= 3 and btn.text.length() <= 44, "short button text (%s)" % label)
				check(String(rec.tip).length() > 30, "tooltip carries the full row (%s)" % label)
				var need := btn.get_combined_minimum_size().y
				check(need <= 74.0, "button height %s fits the card (%s)" % [str(need), label])
			check(seen >= 2, "a link button and a trip button (%s/%s: %d)" % [st.state, phase, seen])
			if st.state == "boring" and st.pause != "" and phase == "held":
				var found := false
				for rec in hud._card_buttons:
					if String(rec.btn.text).begins_with("Resume Bore"):
						found = String(rec.tip).contains("Leviathan") and String(rec.tip).contains("hp 1000/1000")
				check(found, "the Resume Bore tooltip keeps the full row (length, hp)")
			if st.state == "blocked" and phase == "held":
				var tip_ok := false
				for rec in hud._card_buttons:
					if String(rec.btn.text).begins_with("Reopen Link"):
						tip_ok = String(rec.tip).contains("rock fall across the whole gallery")
				check(tip_ok, "the cut reason is in the Reopen Link tooltip")
			_free(hud)


## B-012 (A14): the surface Lift picks a floor with a free ARRIVAL bay, so a bay held for a trip does not count as free; G13 off is G12.
func test_surface_lift_skips_a_floor_whose_bays_are_held_for_a_trip() -> void:
	var s := _scene()
	if not check(s.bunkers.size() == 2, "two bunkers"):
		return
	var w: SimWorld = s.w
	var e: Dictionary = s.bunkers[1]
	while e.understrike_floors.size() < 2:
		e.understrike_floors.append(Understrike._new_floor(w, e, e.understrike_floors.size() + 1, Understrike.rock_at(w, e.cell, 2)))
	var hud := _hud(w, e)
	hud.bunker.active = false   # on the surface
	var floors: Array = e.understrike_floors
	check_eq(hud._us_index(floors, "understrike_lift"), 0, "no reservation: the first floor")
	floors[0]["net13_reserved"] = {5: SimWorld.UnderstrikeFloor11.arrival_bays(floors[0])}
	check_eq(hud._us_index(floors, "understrike_lift"), 1, "B1 held for a trip: the lift picks the next floor with room")
	var g12 := w.sys_state.duplicate()
	w.sys_state.erase("network13")
	check_eq(hud._us_index(floors, "understrike_lift"), 0, "G13 off: the G12 rule (vehicle count) ignores the hold")
	w.sys_state = g12
	_free(hud)


## B-013: a link row with nothing to do says the right thing for its state.
func test_idle_link_rows_use_the_words_of_their_state() -> void:
	check(Page13.idle_words("boring").contains("bored"), "boring: %s" % Page13.idle_words("boring"))
	check(Page13.idle_words("severed").contains("severed"), "severed: %s" % Page13.idle_words("severed"))   # B-027: one word
	check(Page13.idle_words("open").contains("open and lined"), "open and lined: %s" % Page13.idle_words("open"))
	for st in ["boring", "severed"]:
		check(not Page13.idle_words(st).contains("lined"), "%s is not called lined" % st)
	var s := _scene()
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var net: Dictionary = w.sys_state.network13
	var lev := _park(w, a, LEVIATHAN)
	do_cmd(w, 0, {"type": "network13_connect", "building_id": a.id, "portal_id": s.portals[0], "to_portal_id": s.portals[1], "vehicle_id": lev.id})
	var link: Dictionary = net.links[int(net.portals[int(s.portals[0])].link)]
	link["bore"]["pause"] = ""
	for st in ["boring", "severed"]:
		link.state = st
		var hud := _hud(w, a, "network")
		var tip := ""
		for rec in hud._card_buttons:
			if String(rec.btn.text).begins_with("Link "):
				tip = String(rec.tip)
				rec.btn.pressed.emit()
		check(tip.begins_with(Page13.idle_words(st)), "%s row tooltip: %s" % [st, tip])
		check_eq(hud._hint.text, Page13.idle_words(st), "%s row hint" % st)
		_free(hud)


## B-014: tooltip numbers come from Content13.
func test_tooltip_numbers_come_from_content13() -> void:
	var C13 = preload("res://sim/systems/content13.gd")
	check(Page13.rebore_tip().contains("%d ore a tile" % int(C13.rule("BORE_ORE"))), Page13.rebore_tip())
	check(Page13.line_tip().contains("%d ore a tile" % int(C13.rule("LINE_ORE"))), Page13.line_tip())
	check(Page13.clear_tip().contains("%d ore" % int(C13.rule("REOPEN_COST").ore)), Page13.clear_tip())
	check(Page13.portal_tip().contains("%d credits" % int(C13.template("portal").cost.credits)), Page13.portal_tip())
	var src := FileAccess.get_file_as_string("res://presentation/hud/network_page13.gd")
	var digits := RegEx.create_from_string("\"[^\"\n]*\\b\\d+ (ore|credits|timber)\\b[^\"\n]*\"")
	var hit := digits.search(src)
	check(hit == null, "no number-and-cost hard-coded in a string: %s" % (hit.get_string() if hit != null else ""))


## B-015: another Human A side must not see this side's LinkLost or BoreFailed lines.
func test_link_lost_and_bore_failed_alerts_name_only_the_owner() -> void:
	var s := _scene()
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var net: Dictionary = w.sys_state.network13
	w.factions[1].faction_def = "human_a"
	var lev := _park(w, a, LEVIATHAN)
	do_cmd(w, 0, {"type": "network13_connect", "building_id": a.id, "portal_id": s.portals[0], "to_portal_id": s.portals[1], "vehicle_id": lev.id})
	var link_id := int(net.portals[int(s.portals[0])].link)
	net.links.erase(link_id)   # the sim erases the link before the event reaches the card
	var lost := {"type": "Network13LinkLost", "link_id": link_id, "owners": [0]}
	var failed := {"type": "Network13BoreFailed", "building_id": -1, "link_id": link_id, "reason": "x", "owners": [0]}
	var lost_text := String(Page13.alert(w, lost, 0).get("text", ""))
	check(lost_text == "A link was lost: a bunker at its end was destroyed.", "the owner sees LinkLost: %s" % lost_text)
	check_eq(Page13.alert(w, lost, 1).size(), 0, "another Human A side does not see LinkLost")
	check(not Page13.alert(w, failed, 0).is_empty(), "the owner sees BoreFailed with the entrance gone")
	check_eq(Page13.alert(w, failed, 1).size(), 0, "another side does not see BoreFailed when the entrance is gone")


# ---------------------------------------------------------------- alerts
func _trip(net: Dictionary, id: int, unit_id: int, from: Dictionary, to: Dictionary, portal: int, link: int, phase: String) -> void:
	net.trips[id] = {"id": id, "owner": 0, "unit_id": unit_id, "from": int(from.id), "to": int(to.id), "route": [link], "leg": 0, "portal": portal,
		"phase": phase, "pos": 5000, "dir": 1, "step": 20, "wait_until": 0, "reserve": {}, "reason": "",
		"unit": {"id": unit_id, "def": ATLAS, "owner": 0, "hp": 100, "max_hp": 100}}


func _open_link(s: Dictionary) -> int:
	var net: Dictionary = s.w.sys_state.network13
	var lid := 700
	net.links[lid] = {"id": lid, "a": int(s.portals[0]), "b": int(s.portals[1]), "route": [], "length": 31, "state": "open", "hp": 400, "max_hp": 400, "lined": false}
	net.portals[int(s.portals[0])].link = lid
	net.portals[int(s.portals[1])].link = lid
	return lid


func test_alert_same_waiting_reason_is_one_line() -> void:
	var s := _scene()
	if not check(s.bunkers.size() == 2, "two bunkers"):
		return
	var w: SimWorld = s.w
	var net: Dictionary = w.sys_state.network13
	var lid := _open_link(s)
	_trip(net, 50, 7001, s.bunkers[0], s.bunkers[1], int(s.portals[0]), lid, "to_portal")
	var hud := _hud(w, s.bunkers[0])
	var ev := {"type": "Network13TripWaiting", "building_id": int(s.bunkers[0].id), "trip_id": 50, "reason": "Waiting at the portal: no free bay on B3."}
	hud._on_events([ev])
	hud._on_events([ev])
	hud._on_events([ev.duplicate()])
	check_eq(hud._alerts.size(), 1, "one line for the same trip and reason")
	check(String(hud._alerts[0].text).begins_with("Bunker 1 · ") and String(hud._alerts[0].text).contains("Waiting at the portal: no free bay on B3. Next: free a bay on B3."), "text: %s" % hud._alerts[0].text)
	check_eq(String(hud._alerts[0].key), "trip:50", "key trip:<id>")
	ev.reason = "Waiting: no power for the lift in Bunker 1."
	hud._on_events([ev])
	check_eq(hud._alerts.size(), 1, "a new reason replaces the line in place")
	check(String(hud._alerts[0].text).contains("Next: restore power."), "next step: %s" % hud._alerts[0].text)
	hud._on_events([{"type": "Network13BorePaused", "building_id": int(s.bunkers[0].id), "link_id": lid, "reason": "Paused: not enough ore (8 a tile)."}])
	check(String(hud._alerts[1].text).contains("Next: gather ore.") and String(hud._alerts[1].key) == "bore:%d" % lid, "bore paused: %s" % hud._alerts[1].text)
	hud._on_events([{"type": "Network13LinkOpened", "link_id": lid, "a": 1, "b": 2}, {"type": "Network13LinkLined", "link_id": lid}])
	check_eq(hud._alerts.size(), 4, "opened and lined: one line each")
	_free(hud)


func test_alert_link_cut_names_the_held_vehicles_once() -> void:
	var s := _scene()
	if not check(s.bunkers.size() == 2, "two bunkers"):
		return
	var w: SimWorld = s.w
	var net: Dictionary = w.sys_state.network13
	var lid := _open_link(s)
	_trip(net, 61, 7101, s.bunkers[0], s.bunkers[1], int(s.portals[0]), lid, "in_link")
	_trip(net, 62, 7102, s.bunkers[0], s.bunkers[1], int(s.portals[0]), lid, "held")
	net.links[lid].state = "blocked"
	net.links[lid].cut = {"at": 18, "cause": "cave-in", "tick": w.tick}
	var hud := _hud(w, s.bunkers[0])
	hud._on_events([{"type": "Network13LinkCut", "link_id": lid, "cause": "cave-in", "state": "blocked", "at": 18}])
	check_eq(hud._alerts.size(), 1, "one line for the cut")
	var text := String(hud._alerts[0].text)
	check(text.contains("Link Bunker 1 - Bunker 2 blocked by a cave-in at tile 18.") and text.contains("2 vehicles stopped.") and text.contains("Next: Reopen Link (J)."), "cut text: %s" % text)
	hud._on_events([{"type": "Network13TripWaiting", "building_id": int(s.bunkers[0].id), "trip_id": 62, "reason": "Stopped: the link is blocked ahead (cave-in). Waiting."},
		{"type": "Network13TripReturning", "building_id": int(s.bunkers[0].id), "trip_id": 61, "reason": "Turned back: the link is blocked."}])
	check_eq(hud._alerts.size(), 1, "trips on a cut link only refresh its line")
	check_eq(String(hud._alerts[0].key), "cut:%d" % lid, "key cut:<link>")
	net.trips.erase(62)
	hud._on_events([{"type": "Network13TripReturning", "building_id": int(s.bunkers[0].id), "trip_id": 61, "reason": "Turned back: the link is blocked."}])
	check(String(hud._alerts[0].text).contains("1 vehicle stopped."), "count follows the trips: %s" % hud._alerts[0].text)
	_free(hud)


func test_alert_arrival_and_units_lost_and_g12_text() -> void:
	var s := _scene()
	if not check(s.bunkers.size() == 2, "two bunkers"):
		return
	var w: SimWorld = s.w
	var b: Dictionary = s.bunkers[1]
	var unit := _park(w, b, ATLAS)
	var hud := _hud(w, s.bunkers[0])
	hud._on_events([{"type": "Network13TripArrived", "building_id": int(b.id), "trip_id": 1, "floor_id": int(b.understrike_floors[0].id)}])
	check(String(hud._alerts[0].text) == "Bunker 2 · B1: MB-12 Atlas arrived." and String(hud._alerts[0].key) == "arr:%d" % int(b.id), "arrival: %s" % hud._alerts[0].text)
	hud._on_events([{"type": "Network13UnitsLost", "building_id": int(b.id), "trip_id": 2, "count": 2, "cause": "network13_stranded"}])
	check(String(hud._alerts[1].text).contains("2 vehicles lost"), "units lost: %s" % hud._alerts[1].text)
	hud._on_events([{"type": "UnderstrikeRaidDetected", "building_id": int(b.id), "floor_id": int(b.understrike_floors[0].id)}])
	check_eq(String(hud._alerts[2].text), "Raid detected on Bunker 2 · B1  (Space: view)", "bunker alerts name their bunker with G13 on")
	_free(hud)
	# G13 off: G12's text, no key
	var w12 := make_world()
	w12.factions[0].stage = 8
	var e := {}
	for cell in Construction.ring_cells(w12.buildings_of(0, "hq")[0].cell, int(w12.buildings_of(0, "hq")[0].size), 4):
		if e.is_empty() and Construction.placement_error(w12, 0, Understrike.ENTRANCE, cell).is_empty():
			e = w12.entities[w12.spawn_building(Understrike.ENTRANCE, 0, cell, true)]
	var hud12 := _hud(w12, e)
	hud12._on_events([{"type": "UnderstrikeRaidDetected", "building_id": int(e.id), "floor_id": int(e.understrike_floors[0].id)},
		{"type": "Network13TripWaiting", "building_id": int(e.id), "trip_id": 1, "reason": "x"}])
	check_eq(hud12._alerts.size(), 1, "no G13 alert with G13 off")
	check_eq(String(hud12._alerts[0].text), "Raid detected on B1  (Space: view)", "G12 alert text unchanged")
	check_eq(String(hud12._alerts[0].key), "", "G12 alerts carry no key")
	_free(hud12)


## B-008: a side that is not Human A (it captured a bunker) gets no G13 buttons, page or alert lines; the portal is still drawn.
func test_captured_bunker_shows_a_g12_card_to_a_side_without_the_network() -> void:
	var s := _scene()
	var w: SimWorld = s.w
	var e: Dictionary = s.bunkers[0]
	e.owner = 1
	w.factions[1].faction_def = "human_b"
	check(not SimWorld.Network13.plays(w, 1), "side 1 does not play the network")
	var hud := _hud(w, e)
	var mv: Node = hud.get_meta("stub_mv")
	mv.player_fid = 1
	hud._clear_card()
	hud._build_bunker_card(e)
	for t in _titles(hud):
		check(not (String(t) in ["Network", "Resume Bore", "Line Link", "Reopen Link", "Cancel Trip"]) and not String(t).begins_with("Connect to") and not String(t).begins_with("Send to"), "no G13 button for the capturing side: %s" % t)
	_free(hud)
	var dig := _hud(w, e, "dig")
	(dig.get_meta("stub_mv") as Node).player_fid = 1
	dig._clear_card()
	dig._build_bunker_card(e)
	check(not _titles(dig).has("Link Portal"), "no Link Portal tool for the capturing side")
	_free(dig)
	check_eq(preload("res://presentation/hud/network_page13.gd").rows(w, 1).size(), 0, "no Network page rows for it")
	check_eq(preload("res://presentation/hud/network_page13.gd").alert(w, {"type": "Network13TripWaiting", "building_id": int(e.id), "trip_id": 1, "reason": "x"}, 1).size(), 0, "no G13 alert for it")
	var floor: Dictionary = e.understrike_floors[0]
	var drawn: Array = preload("res://presentation/view/portal_view13.gd").scan(w, floor)
	check_eq(drawn.size(), 1, "the portal on the captured floor is still drawn")


# ---------------------------------------------------------------- fx2: B-018, B-024, B-025, B-027
func _cut_scene() -> Dictionary:
	var s := _scene()
	if not check(s.bunkers.size() == 2, "two bunkers"):
		return {}
	var w: SimWorld = s.w
	var net: Dictionary = w.sys_state.network13
	s["lid"] = _open_link(s)
	_trip(net, 61, 7101, s.bunkers[0], s.bunkers[1], int(s.portals[0]), s.lid, "in_link")
	net.links[s.lid].state = "blocked"
	net.links[s.lid].cut = {"at": 18, "cause": "cave_in", "tick": w.tick}
	s["hud"] = _hud(w, s.bunkers[0])
	s["cut"] = {"type": "Network13LinkCut", "link_id": s.lid, "cause": "cave_in", "state": "blocked", "at": 18}
	s["back"] = {"type": "Network13TripReturning", "building_id": int(s.bunkers[0].id), "trip_id": 61, "reason": "Turned back: the link is blocked."}
	return s


func test_b018_while_the_cut_line_shows_the_turn_back_only_refreshes_it() -> void:
	var s := _cut_scene()
	if s.is_empty():
		return
	var hud: Object = s.hud
	hud._on_events([s.cut])
	check_eq(hud._alerts.size(), 1, "one cut line")
	var text := String(hud._alerts[0].text)
	check(text.contains("cave-in") and not text.contains("cave_in"), "plain words: %s" % text)
	hud._alerts[0].born = 5.0   # a marker: a refresh must not restart the life
	hud._on_events([s.back])
	check_eq(hud._alerts.size(), 1, "turn-back while the cut line shows: still one line")
	check_eq(String(hud._alerts[0].key), "cut:%d" % s.lid, "same line")
	check_eq(float(hud._alerts[0].born), 5.0, "its life is not restarted by the turn-back")
	_free(hud)


func test_b018_after_the_cut_line_faded_the_turn_back_says_what_is_new() -> void:
	var s := _cut_scene()
	if s.is_empty():
		return
	var hud: Object = s.hud
	hud._on_events([s.cut])
	var first := String(hud._alerts[0].text)
	hud._alerts.clear()   # the first alert has faded
	hud._on_events([s.back])
	check_eq(hud._alerts.size(), 1, "one new line")
	var text := String(hud._alerts[0].text)
	check(text != first, "not the same words again: %s" % text)
	check(text.contains("Atlas") and text.contains("turning back") and text.contains("tile 18") and text.contains("Bunker 1"), "vehicle, what it does, where: %s" % text)
	check(text.contains("Link Bunker 1 - Bunker 2 blocked by a cave-in") and text.contains("Reopen Link"), "which link and the next step: %s" % text)
	hud._alerts.clear()
	hud._on_events([{"type": "Network13TripWaiting", "building_id": int(s.bunkers[0].id), "trip_id": 61, "reason": "Stopped: the link is blocked ahead (cave-in). Waiting."}])
	check(String(hud._alerts[0].text).contains("is waiting"), "a wait says waiting: %s" % hud._alerts[0].text)
	_free(hud)


func test_b018_a_real_second_cave_in_with_the_same_words_alerts_again() -> void:
	var s := _cut_scene()
	if s.is_empty():
		return
	var hud: Object = s.hud
	hud._on_events([{"type": "Network13BunkerAdded", "building_id": 1, "name": "x"}])
	hud._on_events([s.cut])
	hud._alerts[0].born = 5.0
	hud._on_events([s.cut.duplicate()])   # the link was reopened and caved in again: same link, same words
	check_eq(hud._alerts.size(), 1, "still one line for the link")
	check(float(hud._alerts[0].born) > 5.0, "but its life restarted: the player sees it again")
	_free(hud)


## B-024: every pause reason, for both jobs, names the next step of that job.
func test_b024_next_step_matches_the_job() -> void:
	var s := _scene()
	if not check(s.bunkers.size() == 2, "two bunkers"):
		return
	var w: SimWorld = s.w
	var lid := _open_link(s)
	var link: Dictionary = w.sys_state.network13.links[lid]
	var reasons := {
		"lost_floor": "Paused: the %s was lost. Park another on B2 and order %s again.",
		"lost": "Paused: the %s was lost.",
		"power": "Paused: no power in Bunker 1.",
		"ore": "Paused: not enough ore (8 a tile).",
		"blocked": "Paused: the link is blocked.",
		"collapsed": "Paused: the link is collapsed.",
		"severed": "Paused: the link is severed."}
	for job in ["bore", "lining"]:
		link.erase("bore")
		link.erase("lining")
		link[job] = {"from": int(s.portals[0]), "pause": ""}
		var machine := "Leviathan" if job == "bore" else "Atlas"
		var order := "Connect" if job == "bore" else "Line Link"
		for kind in reasons:
			var reason := String(reasons[kind])
			if reason.contains("%s"):
				reason = reason % [machine, order] if kind == "lost_floor" else reason % machine
			var hud := _hud(w, s.bunkers[0])
			hud._on_events([{"type": "Network13BorePaused", "building_id": int(s.bunkers[0].id), "link_id": lid, "reason": reason}])
			var text := String(hud._alerts[0].text)
			var tag := "%s / %s: %s" % [job, kind, text]
			check(text.contains(reason.get_slice(". ", 0).trim_suffix(".")), "keeps the reason (%s)" % tag)
			if kind.begins_with("lost"):
				check(text.contains("Next: park another %s" % machine), "names the lost machine (%s)" % tag)
				check(text.contains("press Resume Bore (C)") == (job == "bore") and text.contains("press Line Link") == (job == "lining"), "names this job's button (%s)" % tag)
				check(not text.contains("order Connect again") and not text.contains("order Line Link again"), "no doubled advice (%s)" % tag)
				check(kind != "lost_floor" or text.contains(" on B2,"), "keeps the floor (%s)" % tag)
			else:
				check(not text.contains("Resume Bore") or kind == "never", "no Resume Bore advice for '%s' (%s)" % [kind, tag])
			if kind == "power":
				check(text.contains("Next: restore power."), tag)
			if kind == "ore":
				check(text.contains("Next: gather ore."), tag)
			if kind == "blocked" or kind == "collapsed":
				check(text.contains("Next: Reopen Link (J)."), tag)
			if kind == "severed":
				check(not text.contains("Next:"), "severed: nothing to press (%s)" % tag)
			_free(hud)


## B-027: one word for a severed link.
func test_b027_severed_is_one_word_in_the_network_page() -> void:
	check_eq(Page13.short_state({"state": "severed", "lined": false}), "Severed", "link button word")
	var s := _scene()
	var w: SimWorld = s.w
	var lid := _open_link(s)
	var link: Dictionary = w.sys_state.network13.links[lid]
	link.state = "severed"
	var text := String(Page13._cut_alert(w, w.sys_state.network13, lid, 0, {"state": "severed", "at": 12}).get("text", ""))
	check(text.contains("severed at tile 12") and not text.contains("cut off"), "alert: %s" % text)
	var hud := _hud(w, s.bunkers[0], "network")
	for t in _titles(hud):
		check(not String(t).begins_with("Cut"), "no button says Cut: %s" % t)
	var seen := false
	for rec in hud._card_buttons:
		var all: String = rec.btn.text + " " + String(rec.tip)
		check(not all.contains("cut off"), "no 'cut off' on %s" % rec.btn.text.get_slice("\n", 0))
		seen = seen or all.contains("evered")
	check(seen, "the severed word is on the page")
	_free(hud)


## B-025: several vehicles selected: Send sends them all, one order each in id order, and names who stayed.
func _link_scene() -> Dictionary:
	var s := _scene()
	if not check(s.bunkers.size() == 2, "two bunkers"):
		return {}
	var w: SimWorld = s.w
	var net: Dictionary = w.sys_state.network13
	for b in s.bunkers:   # a second floor each: room for a borer (two bays) beside the IFVs
		b.understrike_floors.append(Understrike._new_floor(w, b, 2, "reinforced"))
	var cells: Array = []
	for i in 21:
		cells.append(Vector2i(i, 0))
	var lid := w._new_id()
	net.links[lid] = {"id": lid, "a": mini(int(s.portals[0]), int(s.portals[1])), "b": maxi(int(s.portals[0]), int(s.portals[1])), "route": cells,
		"length": 20, "state": "open", "hp": 800, "max_hp": 800, "lined": false}
	net.portals[int(s.portals[0])].link = lid
	net.portals[int(s.portals[1])].link = lid
	s["lid"] = lid
	return s


func test_b025_two_selected_vehicles_are_both_sent_in_id_order() -> void:
	var s := _link_scene()
	if s.is_empty():
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var b: Dictionary = s.bunkers[1]
	var u1 := _park(w, a, IFV)
	var u2 := _park(w, a, IFV)
	var hud := _hud(w, a, "floor", [u2, u1])   # picked out of order on purpose
	var rec := _find(hud, "Send 2 to Bunker 2")
	check(not rec.is_empty(), "a Send button for the group (have %s)" % str(_titles(hud)))
	if rec.is_empty():
		_free(hud)
		return
	check_eq(hud._hotkeys.get("U"), rec.btn, "on the Send key")
	check(String(rec.btn.tooltip_text) != "", "tooltip")
	var mv: Node = hud.get_meta("stub_mv")
	rec.btn.pressed.emit()
	check_eq(mv.issued.size(), 2, "one normal order each")
	check_eq([int(mv.issued[0].vehicle_id), int(mv.issued[1].vehicle_id)], [int(u1.id), int(u2.id)], "in id order")
	check(String(mv.issued[0].type) == "network13_send_vehicle" and int(mv.issued[0].to_bunker) == int(b.id) and int(mv.issued[0].building_id) == int(a.id), "normal send orders")
	check(hud._hint.visible and hud._hint.text.begins_with("Sent 2 to Bunker 2"), "message: %s" % hud._hint.text)
	for cmd in mv.issued:
		do_cmd(w, 0, cmd)
	check_eq(w.sys_state.network13.trips.size(), 2, "the sim takes both: two trips")
	_free(hud)


## fx4: the card line is rewritten by the next refresh, so the answer to a group press must also stay in the alert feed.
func test_b025_group_answer_stays_in_the_alert_feed() -> void:
	var s := _link_scene()
	if s.is_empty():
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var u1 := _park(w, a, IFV)
	var u2 := _park(w, a, IFV)
	var hud := _hud(w, a, "floor", [u1, u2])
	var rec := _find(hud, "Send 2 to Bunker 2")
	if not check(not rec.is_empty(), "group button"):
		_free(hud)
		return
	for l in hud._alert_box.get_children():
		check_eq(int((l as Label).autowrap_mode), int(TextServer.AUTOWRAP_WORD_SMART), "an alert line wraps instead of ending in ...")
		break
	rec.btn.pressed.emit()
	var feed: Array = hud._alerts.filter(func(x): return String(x.get("key", "")) == "net13_group")
	check_eq(feed.size(), 1, "one alert line for the answer")
	check(feed.size() == 1 and String(feed[0].text).begins_with("Sent 2 to Bunker 2"), "the alert carries the message: %s" % str(feed))
	rec.btn.pressed.emit()
	check_eq(hud._alerts.filter(func(x): return String(x.get("key", "")) == "net13_group").size(), 1, "a second press replaces that line")
	_free(hud)


func test_b025_the_ones_that_cannot_go_are_named_in_one_message() -> void:
	var s := _link_scene()
	if s.is_empty():
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var b: Dictionary = s.bunkers[1]
	_park(w, b, IFV)   # B: three of its four bays taken, one is free
	_park(w, b, IFV, 1)
	_park(w, b, IFV, 1)
	var u1 := _park(w, a, IFV)
	var u2 := _park(w, a, IFV)
	var lev := _park(w, a, LEVIATHAN, 1)
	_trip(w.sys_state.network13, 90, int(lev.id), a, b, int(s.portals[0]), int(s.lid), "to_portal")   # already on a trip
	var hud := _hud(w, a, "floor", [u1, u2, lev])
	var mv: Node = hud.get_meta("stub_mv")
	# the preview of the second order alone is fine: only the tally of this press knows the bay is taken
	check_eq(w.preview_command({"type": "network13_send_vehicle", "issuer": 0, "building_id": a.id, "vehicle_id": u2.id, "to_bunker": b.id}), "", "alone, the second would pass")
	var rec := _find(hud, "Send 3 to Bunker 2")
	if not check(not rec.is_empty(), "group button (have %s)" % str(_titles(hud))):
		_free(hud)
		return
	rec.btn.pressed.emit()
	check_eq(mv.issued.size(), 1, "only the first fits: %d orders" % mv.issued.size())
	var m: String = hud._hint.text
	var nm := {}   # B-072: the names the player sees on the cards, never internal ids
	for g in Page13.selected_vehicles(w, [int(u1.id), int(lev.id)], 0):
		nm[int(g.id)] = String(g.name)
	check(nm.size() == 2 and nm[int(u1.id)] != nm[int(lev.id)], "two different names: %s" % str(nm))
	check(m.begins_with("Sent 1 to Bunker 2: %s." % nm.get(int(u1.id), "?")), "what went, by name and count: %s" % m)
	check(not m.contains("#"), "no internal id in the message: %s" % m)
	check(m.contains("Bunker 2 has no free vehicle bay.") or m.contains("no free"), "why the second stayed: %s" % m)
	check(m.contains("Not sent: %s. " % nm.get(int(u1.id), "?")) and m.contains("Not sent: %s. " % nm.get(int(lev.id), "?")), "both named, one each: %s" % m)
	check(m.contains("already on its way"), "the vehicle on a trip says why: %s" % m)
	check_eq(m.count("Not sent"), 2, "one 'Not sent' per reason: %s" % m)
	_free(hud)


func test_b039_a_bay_refusal_says_how_many_bays_are_free_and_how_many_the_vehicle_needs() -> void:
	var s := _link_scene()
	if s.is_empty():
		return
	var w: SimWorld = s.w
	var b: Dictionary = s.bunkers[1]
	var floor: Dictionary = b.understrike_floors[0]
	while SimWorld.UnderstrikeFloor11.arrival_free(floor) > 1:
		_park(w, b, IFV)   # B1 of Bunker 2: one bay left
	check_eq(SimWorld.UnderstrikeFloor11.arrival_free(floor), 1, "one bay is free on B1")
	var lev := {"def": LEVIATHAN}
	var ifv := {"def": IFV}
	var to := int(b.id)
	var pf := int(floor.id)
	check_eq(Network13.bay_refusal(w, to, pf, lev), "Bunker 2 has 1 free vehicle bay on B1, its portal floor. The MB-10 Leviathan needs 2.",
		"a two-bay machine with one bay free says so, and that it cannot use the other floors")
	check_eq(Network13.bay_refusal(w, to, pf, ifv), "", "an IFV fits")
	check_eq(Network13.bay_refusal(w, to, pf, lev, {pf: 1}), "Bunker 2 has no free vehicle bay on B1, its portal floor.", "the bay an earlier order of the press holds is not free")
	# the Leviathan is judged on the portal floor only; a lift rider may use any floor of the bunker
	var second: Dictionary = b.understrike_floors[1] if b.understrike_floors.size() > 1 else {}
	if not second.is_empty():
		var free2 := SimWorld.UnderstrikeFloor11.arrival_free(second)
		var big := {"def": "a_mb_leviathan"}
		var text := Network13.bay_refusal(w, to, pf, big)
		check(text.contains("on B1, its portal floor") and text.contains("needs 2"), "never counts B2's %d free bays for a no-lift machine: %s" % [free2, text])
	check(not Network13.bay_refusal(w, to, pf, lev).contains("no free"), "and never says none is free while one is")


func test_b025_selection_over_two_bunkers_each_sends_from_its_own_bunker() -> void:
	var s := _link_scene()
	if s.is_empty():
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var b: Dictionary = s.bunkers[1]
	var ua := _park(w, a, IFV)
	var ub := _park(w, b, IFV)
	var hud := _hud(w, a, "floor", [ua])
	hud.bunker.floor_view().selection = [int(ua.id), int(ub.id)]   # shift-clicked in Bunker 2, then back to Bunker 1
	hud._clear_card()
	hud._build_bunker_card(a)
	var mv: Node = hud.get_meta("stub_mv")
	var to_b := _find(hud, "Send 2 to Bunker 2")
	var to_a := _find(hud, "Send 2 to Bunker 1")
	check(not to_b.is_empty() and not to_a.is_empty(), "a Send for each bunker (have %s)" % str(_titles(hud)))
	if to_b.is_empty():
		_free(hud)
		return
	to_b.btn.pressed.emit()
	check_eq(mv.issued.size(), 1, "the vehicle in Bunker 1 goes")
	check_eq(int(mv.issued[0].building_id), int(a.id), "from its own bunker")
	check(hud._hint.text.contains("Not sent") and hud._hint.text.contains("Already in Bunker 2."), "the one already there is named: %s" % hud._hint.text)
	_free(hud)


## Every G13 card button with several vehicles selected is an action or a reason, never nothing.
func test_b025_other_buttons_with_several_selected_act_or_say_why() -> void:
	var s := _link_scene()
	if s.is_empty():
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var net: Dictionary = w.sys_state.network13
	var v1 := _park(w, a, IFV)
	var v2 := _park(w, a, LEVIATHAN, 1)
	var lid := int(s.lid)
	var link: Dictionary = net.links[lid]
	var wanted := ["Send 2 to Bunker 2", "Cancel 2 Trips", "Reopen Link", "Line Link", "Resume Bore", "Connect to Bunker 2"]
	var found: Dictionary = {}
	for st in ["none", "open", "blocked", "boring", "trips"]:
		net.trips.clear()
		for k in ["bore", "lining", "cut"]:
			link.erase(k)
		link.state = "open"
		link.lined = false
		if st == "none":
			net.portals[int(s.portals[0])].link = -1
			net.portals[int(s.portals[1])].link = -1
		else:
			net.portals[int(s.portals[0])].link = lid
			net.portals[int(s.portals[1])].link = lid
		if st == "blocked":
			link.state = "blocked"
			link.cut = {"at": 5, "cause": "cave_in", "tick": 0}
		if st == "boring":
			link.state = "boring"
			link.bore = {"from": int(s.portals[0]), "borer": -1, "done": 3, "ticks": 20, "pause": "Paused: the Leviathan was lost."}
		if st == "trips":
			_trip(net, 80, int(v1.id), a, s.bunkers[1], int(s.portals[0]), lid, "to_portal")
			_trip(net, 81, int(v2.id), a, s.bunkers[1], int(s.portals[0]), lid, "to_portal")
		var hud := _hud(w, a, "floor", [v1, v2])
		for rec in hud._card_buttons:
			var title := String(rec.btn.text.split("\n")[0]).replace("\u00A0", " ")
			if not wanted.has(title):
				continue
			found[title] = true
			if rec.has("cmd"):
				var why := w.preview_command(rec.cmd)
				check(not rec.btn.disabled or (why != "" and rec.btn.tooltip_text.contains(why)), "%s / %s: enabled or greyed with its reason" % [st, title])
			else:
				check(String(rec.btn.tooltip_text) != "" and not rec.btn.disabled, "%s / %s: group action with words" % [st, title])
		if st == "trips":
			check(_find(hud, "Cancel 2 Trips").size() > 0, "two selected on trips: Cancel 2 Trips (have %s)" % str(_titles(hud)))
			var mv: Node = hud.get_meta("stub_mv")
			_find(hud, "Cancel 2 Trips").btn.pressed.emit()
			check(hud._hint.text.begins_with("Cancelled 2:") or hud._hint.text.contains("Not cancelled"), "cancel answers: %s" % hud._hint.text)
			check_eq(mv.issued.size(), 2, "one cancel order each")
		_free(hud)
	for t in ["Send 2 to Bunker 2", "Cancel 2 Trips", "Reopen Link", "Line Link", "Resume Bore", "Connect to Bunker 2"]:
		check(found.has(t), "'%s' was seen in some state" % t)
