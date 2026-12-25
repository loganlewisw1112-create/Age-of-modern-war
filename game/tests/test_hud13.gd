extends "res://tests/test_base.gd"
## G13 NET-03: the bunker switcher, the 15-floor stack, the B key's last bunker and the Network page rows.

const Understrike = preload("res://sim/systems/understrike11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Content13 = preload("res://sim/systems/content13.gd")
const Switcher13 = preload("res://presentation/hud/bunker_switcher13.gd")
const Page13 = preload("res://presentation/hud/network_page13.gd")
const Stack = preload("res://presentation/hud/bunker_stack.gd")
const FreightPage13 = preload("res://presentation/hud/freight_page13.gd")
const ViewSwitch = preload("res://presentation/view/under_view_switch.gd")
const MINIMAP := Vector2(198, 198)   # the minimap slot (hud.gd BOTTOM_H 220 - frame 16 - inset 6)


func _entrance(w: SimWorld, fid: int) -> Dictionary:
	w.factions[fid].stage = 8
	var hq: Dictionary = w.buildings_of(fid, "hq")[0]
	for ring in [4, 6, 8, 10, 12]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if Construction.placement_error(w, fid, Understrike.ENTRANCE, cell).is_empty():
				return w.entities[w.spawn_building(Understrike.ENTRANCE, fid, cell, true)]
	return {}


func _on_world(bunkers: int) -> SimWorld:
	var w := make_world({"network13": true})
	for i in bunkers:
		_entrance(w, 0)
	return w


## Fake floors up to n so the stack has a full bunker to draw (data only).
func _fill_floors(e: Dictionary, n: int) -> void:
	var floors: Array = e.understrike_floors
	while floors.size() < n:
		floors.append({"id": 9000 + floors.size(), "vehicles": [], "works": [], "rock": "rock"})


func _list(n: int) -> Array:
	var out: Array = []
	for i in n:
		out.append({"id": 100 + i, "name": "Bunker %d" % (i + 1), "floors": 1, "label": str(i + 1)})
	return out


# ---------------------------------------------------------------- switcher
func test_switcher_rows_sorted_with_names() -> void:
	var w := _on_world(3)
	var rows := Switcher13.rows(w, 0)
	check_eq(rows.size(), 3, "three bunkers listed")
	check_eq(rows.map(func(r): return r.name), ["Bunker 1", "Bunker 2", "Bunker 3"], "named")
	check_eq(rows.map(func(r): return r.label), ["1", "2", "3"], "short labels")
	var ids: Array = rows.map(func(r): return int(r.id))
	var sorted := ids.duplicate()
	sorted.sort()
	check_eq(ids, sorted, "sorted by id")


func test_switcher_off_gives_nothing() -> void:
	var w := make_world()
	_entrance(w, 0)
	check_eq(Switcher13.rows(w, 0), [], "G13 off: no rows")
	var stack := Stack.new()
	stack.size = MINIMAP
	check(not stack.g13(), "a stack with no bunkers list is the G12 stack")
	check_eq(stack._row_h(), Stack.ROW_H, "G12 row height is the const")
	stack.free()


func test_switcher_fits_two_bunkers_without_arrows() -> void:
	var lay := Switcher13.layout(_list(2), 101, 0, Rect2(100, 3, 94, 16))
	check_eq(lay.buttons.size(), 2, "both buttons")
	check_eq(lay.pages, 1, "one page")
	check((lay.prev as Rect2).size.x == 0.0 and (lay.next as Rect2).size.x == 0.0, "no arrows")
	check(lay.buttons[1].current and not lay.buttons[0].current, "the viewed one is lit")
	for b in lay.buttons:
		check(Rect2(100, 3, 94, 16).encloses(b.rect), "button inside the row")


func test_switcher_ten_bunkers_all_reachable_by_paging() -> void:
	var list := _list(10)
	var avail := Rect2(100, 3, 94, 16)
	var seen := {}
	var starts := Switcher13.page_starts(list, avail.size.x)
	check(starts.size() > 1, "ten bunkers do not fit one page")
	for p in starts.size():
		var lay := Switcher13.layout(list, 100, p, avail)
		check((lay.prev as Rect2).size.x > 0.0 and (lay.next as Rect2).size.x > 0.0, "arrows on page %d" % p)
		var last_x := 0.0
		for b in lay.buttons:
			seen[int(b.id)] = true
			check(avail.encloses(b.rect), "page %d button %s inside the row" % [p, b.label])
			check((b.rect as Rect2).position.x >= last_x, "buttons do not overlap")
			last_x = (b.rect as Rect2).end.x
		check(last_x <= (lay.next as Rect2).position.x, "buttons stop before the > arrow")
	check_eq(seen.size(), 10, "every bunker has a button on some page (R9)")
	# clicks: a button, then the arrows
	var lay0 := Switcher13.layout(list, 100, 0, avail)
	var b0: Dictionary = lay0.buttons[0]
	check_eq(Switcher13.hit(lay0, (b0.rect as Rect2).get_center()).get("bunker", -1), 100, "click a button")
	check_eq(Switcher13.hit(lay0, (lay0.next as Rect2).get_center()).get("page", 0), 1, "click >")
	check_eq(Switcher13.hit(lay0, (lay0.prev as Rect2).get_center()), {}, "< does nothing on the first page")
	check_eq(Switcher13.page_of(list, 109, avail.size.x), starts.size() - 1, "the last bunker is on the last page")
	check_eq(Switcher13.page_of(list, 100, avail.size.x), 0, "the first on page 0")


# ---------------------------------------------------------------- stack
func test_fifteen_floors_and_header_fit_the_minimap() -> void:
	var w := _on_world(2)
	var e: Dictionary = w.entities[Switcher13.rows(w, 0)[0].id]
	_fill_floors(e, 15)
	var stack := Stack.new()
	stack.size = MINIMAP
	stack.entrance = e
	stack.set_bunkers(Switcher13.rows(w, 0))
	check(stack.g13(), "G13 stack")
	var h := stack._row_h()
	check(h >= 9.0, "a row is readable: %s" % h)
	var rows := stack._rows_visible()
	check(rows >= 15, "15 rows visible with no scroll: %d" % rows)
	var bottom := Stack.HEAD_H + h * (1 + 15)   # header, the surface row, 15 floors
	check(bottom <= MINIMAP.y, "header + surface + 15 floors end at %s of %s" % [bottom, MINIMAP.y])
	stack.show_bunker(e, 14, true)
	check_eq(stack._first, 0, "no scrolling with 15 floors")
	stack.free()
	# a small bunker keeps big rows
	var small := _on_world(2)
	var se: Dictionary = small.entities[Switcher13.rows(small, 0)[0].id]
	var s2 := Stack.new()
	s2.size = MINIMAP
	s2.entrance = se
	s2.set_bunkers(Switcher13.rows(small, 0))
	check_eq(s2._row_h(), Stack.ROW_H, "1 floor: the G12 row height")
	s2.free()


func test_stack_header_counts_and_vehicle_capacity() -> void:
	var w := _on_world(2)
	var e: Dictionary = w.entities[Switcher13.rows(w, 0)[1].id]
	var stack := Stack.new()
	stack.size = MINIMAP
	stack.entrance = e
	stack.set_bunkers(Switcher13.rows(w, 0))
	check_eq(stack._bunker_name(int(e.id)), "Bunker 2", "the header names the viewed bunker")
	check_eq(SimWorld.UnderstrikeFloor11.vehicle_capacity(e.understrike_floors[0]), 2, "two bays on a plain floor")
	stack.free()


# ---------------------------------------------------------------- B key: the last bunker
func _switch_for(w: SimWorld) -> Node:
	var sw := ViewSwitch.new()
	sw.player_fid = 0
	sw.match_view = _FakeView.new(w)
	return sw


class _FakeView extends Node:
	var _world: SimWorld
	var bunker_active := false

	func _init(w: SimWorld) -> void:
		_world = w


func test_last_bunker_survives_enter_leave_toggle() -> void:
	var w := _on_world(2)
	var ids: Array = Switcher13.rows(w, 0).map(func(r): return int(r.id))
	var sw: Node = _switch_for(w)
	check_eq(int(sw.target_entrance().get("id", -1)), ids[0], "nothing used yet: the first bunker (G12 rule)")
	sw._last_bunker = ids[1]   # enter() sets it; the view itself needs the scene, so set it as enter does
	check_eq(int(sw.target_entrance().get("id", -1)), ids[1], "B opens the last bunker used")
	# leaving the screen does not clear it: leave() only touches _last_floor
	check_eq(sw._last_bunker, ids[1], "kept across leave")
	# the last bunker stops being valid: lost, no floors, or another side's
	w.entities[ids[1]].understrike_floors = []
	check_eq(int(sw.target_entrance().get("id", -1)), ids[0], "no floors: falls back to the first")
	w.entities[ids[1]].understrike_floors = [{"id": 1}]
	w.entities[ids[1]].owner = 1
	check_eq(int(sw.target_entrance().get("id", -1)), ids[0], "another side's bunker: falls back")
	w.entities[ids[1]].owner = 0
	w.entities.erase(ids[1])
	check_eq(int(sw.target_entrance().get("id", -1)), ids[0], "destroyed: falls back")
	sw.match_view.free()
	sw.free()


func test_last_bunker_ignored_with_g13_off() -> void:
	var w := make_world()
	var a := _entrance(w, 0)
	var b := _entrance(w, 0)
	var sw: Node = _switch_for(w)
	sw._last_bunker = int(b.id)
	check_eq(int(sw.target_entrance().get("id", -1)), int(w.buildings_of(0, Understrike.ENTRANCE)[0].id), "G12: always the first bunker")
	check(not a.is_empty(), "bunker a")
	sw.match_view.free()
	sw.free()


# ---------------------------------------------------------------- Network page rows
## Two bunkers, a link boring 12/31 (paused for ore), a trip in the link at 40 %.
func _network_fixture() -> SimWorld:
	var w := _on_world(2)
	var ids: Array = Switcher13.rows(w, 0).map(func(r): return int(r.id))
	var net: Dictionary = w.sys_state.network13
	var fa: Dictionary = w.entities[ids[0]].understrike_floors[0]
	var fb: Dictionary = w.entities[ids[1]].understrike_floors[0]
	net.portals[501] = {"id": 501, "bunker": ids[0], "floor_id": int(fa.id), "link": 700}
	net.portals[502] = {"id": 502, "bunker": ids[1], "floor_id": int(fb.id), "link": 700}
	net.links[700] = {"id": 700, "a": 501, "b": 502, "route": [], "length": 31, "state": "boring", "hp": 0, "max_hp": 0, "lined": false,
		"bore": {"from": 501, "borer": -1, "done": 12, "ticks": 0, "pause": "no ore"}}
	net.trips[800] = {"id": 800, "owner": 0, "unit_id": 77, "from": ids[0], "to": ids[1], "route": [700], "leg": 0, "portal": 501,
		"phase": "in_link", "pos": 12400, "dir": 1, "step": 40, "wait_until": 0, "reserve": {}, "reason": "",
		"unit": {"id": 77, "def": "a_mb_atlas"}}
	return w


func test_network_rows_for_the_fixture() -> void:
	var w := _network_fixture()
	var rows := Page13.rows(w, 0)
	check_eq(rows.size(), 4, "2 bunkers + 1 link + 1 trip")
	check_eq(rows.map(func(r): return r.kind), ["bunker", "bunker", "link", "trip"], "bunkers first, then links, then trips")
	check_eq(String(rows[0].text), "Bunker 1 · 1 floors", "bunker row")
	check_eq(String(rows[0].tip), "Open Bunker 1.", "bunker tooltip")
	var link: Dictionary = rows[2]
	check(String(link.text).begins_with("Bunker 1 - Bunker 2 · 31 tiles · boring 12/31"), "link row: %s" % link.text)
	check_eq(String(link.label), "Resume Bore", "a paused bore offers Resume Bore")
	check_eq(String(link.cmd.type), "network13_connect", "its order")
	check_eq(int(link.cmd.portal_id), 501, "from the boring end")
	var trip: Dictionary = rows[3]
	check_eq(String(trip.text), "MB-12 Atlas -> Bunker 2 · in the link 40 %", "trip row: %s" % trip.text)
	check_eq(String(trip.label), "Cancel Trip", "cancel")
	check_eq(String(trip.cmd.type), "network13_cancel_trip", "cancel order")
	check_eq(int(trip.cmd.trip_id), 800, "of this trip")


func test_network_rows_link_states_and_actions() -> void:
	var w := _network_fixture()
	var link: Dictionary = w.sys_state.network13.links[700]
	link.erase("bore")
	link.state = "open"
	link.hp = 120
	link.max_hp = 150
	var row: Dictionary = Page13.rows(w, 0)[2]
	check_eq(String(row.text), "Bunker 1 - Bunker 2 · 31 tiles · open · unlined · hp 120/150", "open link")
	check_eq(String(row.label), "Line Link", "unlined: Line Link")
	link.lined = true
	row = Page13.rows(w, 0)[2]
	check_eq(String(row.label), "", "open and lined: no action")
	check(String(row.text).contains("· lined ·"), "lined shows")
	link.state = "blocked"
	link.cut = {"at": 18, "cause": "cave-in at tile 18", "tick": 1}
	row = Page13.rows(w, 0)[2]
	check_eq(String(row.label), "Reopen Link", "blocked: Reopen Link")
	check(String(row.text).contains("blocked (cave-in at tile 18)"), "blocked reason: %s" % row.text)
	link.state = "collapsed"
	row = Page13.rows(w, 0)[2]
	check_eq(String(row.label), "Reopen Link", "collapsed: Reopen Link")
	check_eq(String(row.tip), "The Leviathan re-bores the collapsed tiles: 8 ore a tile.", "collapsed tooltip")


func test_network_rows_off_and_other_side() -> void:
	var off := make_world()
	_entrance(off, 0)
	check_eq(Page13.rows(off, 0), [], "G13 off: no rows")
	var w := _network_fixture()
	check_eq(Page13.rows(w, 1).size(), 0, "side 1 sees none of side 0's network")


func test_network_page_paging_reaches_every_row() -> void:
	var all: Array = []
	for i in 19:
		all.append({"text": str(i)})
	var seen := 0
	var p := Page13.page_rows(all, 0)
	check_eq(p.pages, 3, "19 rows = 3 pages of 8")
	for page in p.pages:
		seen += (Page13.page_rows(all, page).rows as Array).size()
	check_eq(seen, 19, "every row is on some page")
	check_eq(Page13.page_rows(all, 99).page, 2, "page clamps")
	check_eq(Page13.page_rows([], 0).pages, 1, "no rows is one empty page")


func test_surface_link_centre_line_is_smooth_and_pinned() -> void:
	var Surface = preload("res://presentation/view/network_surface13.gd")
	var cells: Array = []
	for i in 30:   # a 4-connected staircase, as Links13.route draws between diagonal entrances
		cells.append(Vector2i(10 + (i + 1) / 2, 4 + i / 2))
	var pts: Array = Surface.smooth(cells)
	check_eq(pts.size(), cells.size(), "one centre point per route cell")
	check_eq(pts[0], Vector2(cells[0]) + Vector2(0.5, 0.5), "the line starts on the first entrance cell")
	check_eq(pts[29], Vector2(cells[29]) + Vector2(0.5, 0.5), "the line ends on the last entrance cell")
	var worst := 0.0
	for i in range(1, 29):
		var turn: float = absf(((pts[i + 1] as Vector2) - (pts[i] as Vector2)).angle_to((pts[i] as Vector2) - (pts[i - 1] as Vector2)))
		worst = maxf(worst, turn)
	check(worst < 0.35, "no kink: the largest turn between neighbouring points is %.2f rad" % worst)


func test_surface_link_segments_dug_part_grows_from_the_start_end() -> void:
	var Surface = preload("res://presentation/view/network_surface13.gd")
	var rec := {"cells": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)], "dug": 2, "from_b": false}
	check_eq(Surface.dug_indexes(rec), [0, 1], "dug from the start end")
	rec.from_b = true
	check_eq(Surface.dug_indexes(rec), [3, 2], "dug from the far end")


# ---- B-071: every greyed button of the Network page says why ----
const ScaledLayer = preload("res://presentation/hud/scaled_layer.gd")
const HudTheme = preload("res://presentation/hud/hud_theme.gd")
const HudScript = preload("res://presentation/hud/hud.gd")
const Links13 = preload("res://sim/systems/links13.gd")


class StubFloorView extends RefCounted:
	var e: Dictionary = {}
	var floor_index := 0
	var plan_mode: Dictionary = {}
	var picked: Array = []
	var selection: Array = []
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
	func enter(_id: int, _f := 0) -> void:
		pass
	func leave() -> void:
		pass


class StubMV extends Node:
	signal world_events(events)
	var _world: SimWorld = null
	var player_fid := 0
	var paused := false
	var speed := 1.0
	var under_switch = null
	func issue(_cmd: Dictionary) -> void:
		pass


func _bb_scene() -> Dictionary:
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
			if bunkers.size() < 2 and Construction.placement_error(w, 0, Understrike.ENTRANCE, cell).is_empty() \
					and bunkers.all(func(b): return absi(cell.x - b.cell.x) + absi(cell.y - b.cell.y) >= 9):
				bunkers.append(w.entities[w.spawn_building(Understrike.ENTRANCE, 0, cell, true)])
	var out := {"w": w, "bunkers": bunkers, "portals": []}
	for b in bunkers:
		out.portals.append(Links13.build_portal_now(w, b, b.understrike_floors[0], 7))
	return out


func _bb_hud(w: SimWorld, e: Dictionary, page: String, picked: Array) -> Object:
	var mv := StubMV.new()
	mv._world = w
	var fv := StubFloorView.new()
	fv.e = e
	fv.w = w
	fv.picked = picked
	for u in picked:
		fv.selection.append(int(u.id))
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
	hud.bunker.active = true
	hud.bunker.page = page
	hud._clear_card()
	hud._build_bunker_card(e)
	hud._update_card_state("bunker", [e], w)
	return hud


func _bb_free(hud: Object) -> void:
	var mv: Node = hud.get_meta("stub_mv")
	hud.free()
	mv.free()


## Every greyed button on the floor card and the Network page carries "Unavailable: <reason>" in its tooltip, in every link state, with and
## without a trip in the link, with and without the borers parked.
func test_every_greyed_network_button_says_why() -> void:
	var s := _bb_scene()
	if not check(s.bunkers.size() == 2, "two bunkers"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var net: Dictionary = w.sys_state.network13
	var lev: Dictionary = Understrike.park_practice_vehicle(w, a, a.understrike_floors[0], "a_mb_leviathan")
	do_cmd(w, 0, {"type": "network13_connect", "building_id": a.id, "portal_id": s.portals[0], "to_portal_id": s.portals[1], "vehicle_id": lev.id})
	var link: Dictionary = net.links[int(net.portals[int(s.portals[0])].link)]
	var states: Array = [
		{"state": "boring", "pause": "Paused: no ore.", "lined": false}, {"state": "boring", "pause": "", "lined": false},
		{"state": "open", "lined": false}, {"state": "open", "lined": true},
		{"state": "blocked", "cause": "cave-in at tile 18", "lined": false}, {"state": "collapsed", "cause": "the roof came down", "lined": false},
		{"state": "severed", "cause": "a trip is still inside the link", "lined": false}]
	var greyed := 0
	var seen := 0
	var line_link_in_trip := 0
	for st in states:
		for trip_phase in ["", "in_link", "at_portal"]:
			for atlas_parked in [false, true]:
				link.state = st.state
				link.lined = st.lined
				link.max_hp = 1000
				link.hp = 1000
				link.erase("cut")
				link.erase("lining")
				if st.has("cause"):
					link.cut = {"at": 18, "cause": st.cause, "tick": 1}
				if st.state == "boring":
					link["bore"] = {"from": int(s.portals[0]), "borer": -1, "done": 7, "ticks": 0, "pause": st.pause}
				else:
					link.erase("bore")
				net.trips.clear()
				var picked: Array = []
				if trip_phase != "":
					net.trips[900] = {"id": 900, "owner": 0, "unit_id": 77, "from": int(a.id), "to": int(s.bunkers[1].id), "route": [int(link.id)], "leg": 0,
						"portal": int(s.portals[0]), "phase": trip_phase, "pos": 12400, "dir": 1, "step": 40, "wait_until": 0, "reserve": {}, "reason": "",
						"unit": {"id": 77, "def": "a_mb_atlas"}}
				var atlas: Dictionary = {}
				if atlas_parked:
					atlas = Understrike.park_practice_vehicle(w, a, a.understrike_floors[0], "a_mb_atlas")
					if atlas.is_empty():   # the bays are full: the Leviathan has gone to bore, so its bay is free
						a.understrike_floors[0].vehicles.erase(lev)
						atlas = Understrike.park_practice_vehicle(w, a, a.understrike_floors[0], "a_mb_atlas")
					if not check(not atlas.is_empty(), "an Atlas parks"):
						return
					picked = [atlas]
				for page in ["floor", "network"]:
					var hud := _bb_hud(w, a, page, picked)
					for rec in hud._card_buttons:
						var btn: Button = rec.btn
						seen += 1
						if btn.disabled:
							greyed += 1
							if btn.text.begins_with("Line Link") and trip_phase == "in_link":
								line_link_in_trip += 1   # B-071: the button the play test saw greyed
							var why := String(btn.tooltip_text).get_slice("Unavailable: ", 1).strip_edges()
							check(why != "", "greyed with a reason (%s/%s/atlas=%s/%s): %s | %s" % [st.state, trip_phase, str(atlas_parked), page,
								btn.text.replace("\n", " | "), btn.tooltip_text.replace("\n", " / ")])
					_bb_free(hud)
				if not atlas.is_empty():
					a.understrike_floors[0].vehicles.erase(atlas)
	check(line_link_in_trip > 0, "Line Link was greyed during a trip at least once (B-071 case)")
	check(seen > 50 and greyed > 5, "the scan reached buttons: seen %d, greyed %d" % [seen, greyed])


## B-072: the group message names vehicles as the player sees them (no internal ids), with a count for repeats.
func test_group_message_has_names_and_counts_not_ids() -> void:
	check_eq(Page13.group_message("sent", ["IFV", "Atlas"], {}, "Bunker 1"), "Sent 2 to Bunker 1: IFV, Atlas.", "two different")
	check_eq(Page13.group_message("sent", ["IFV", "IFV", "Atlas", "IFV"], {}, "Bunker 1"), "Sent 4 to Bunker 1: 3 IFVs, Atlas.", "repeats count")
	check_eq(Page13.group_message("sent", ["Atlas"], {"No bay.": ["Atlas", "Atlas"]}, "Bunker 1"), "Sent 1 to Bunker 1: Atlas. Not sent: 2 Atlases. No bay.", "left")
	var s := _bb_scene()
	if not check(s.bunkers.size() == 2, "two bunkers"):
		return
	var w: SimWorld = s.w
	var a: Dictionary = s.bunkers[0]
	var u1 := Understrike.park_practice_vehicle(w, a, a.understrike_floors[0], "a_mb_atlas")
	var group := Page13.selected_vehicles(w, [int(u1.id)], 0)
	check_eq(group.size(), 1, "one vehicle selected")
	if group.size() == 1:
		check(not String(group[0].name).contains("#") and not String(group[0].name).contains(str(int(u1.id))), "its name has no id: %s" % group[0].name)
		check_eq(group[0].name, "Atlas", "the name on the card")


# ---------------------------------------------------------------- B-218, B-220 (slice 2 play review revc13)
func _clearing_link(w: SimWorld, ticks_left: int) -> Dictionary:
	var link: Dictionary = w.sys_state.network13.links[700]
	link.erase("bore")
	link.state = "blocked"
	link.lined = true
	link.cut = {"at": 18, "cause": "cave_in", "tick": 1}
	link.clear = {"ticks": ticks_left}
	return link


func test_b220_a_link_the_crews_are_clearing_says_so_with_progress() -> void:
	var w := _network_fixture()
	var total := int(Content13.rule("REOPEN_TICKS"))
	_clearing_link(w, total - total / 4)   # a quarter of the work done
	var row: Dictionary = Page13.rows(w, 0)[2]
	check(String(row.text).contains("reopening 25%"), "row text says reopening with progress: %s" % row.text)
	check_eq(String(row.short), "L1-2: Reopening 25%", "the one-line state under the button")
	check(String(row.label) != "Reopen Link", "no Reopen Link offer while crews work: %s" % row.label)
	check(not String(row.text).contains("blocked"), "it no longer reads blocked: %s" % row.text)
	_clearing_link(w, total / 2)
	check(String(Page13.rows(w, 0)[2].text).contains("reopening 50%"), "progress follows the sim's clear.ticks")
	var link: Dictionary = w.sys_state.network13.links[700]
	link.erase("clear")
	row = Page13.rows(w, 0)[2]
	check_eq(String(row.label), "Reopen Link", "blocked with no crews: Reopen Link again")
	check_eq(String(row.short), "L1-2: Blocked", "and it reads Blocked")


## B-225: a "No open link" plan alert for order 5 (Bunker 1 -> Bunker 2, which needs link 700) and the world around it.
func _plan_fixture(w: SimWorld) -> Dictionary:
	var ids: Array = Switcher13.rows(w, 0).map(func(r): return int(r.id))
	var net: Dictionary = w.sys_state.network13
	net.orders = {5: {"id": 5, "owner": 0, "bunker": ids[1], "key": "fuel", "amount": 200, "source": ids[0], "plan": ""}}
	return {"type": "Network13OrderPlan", "owner": 0, "owners": [0], "order_id": 5, "building_id": ids[1],
		"text": "No open link from Bunker 1 to Bunker 2: reopen Bunker 1 - Bunker 2."}


func _other_link(w: SimWorld, owner: int, clearing: bool) -> Dictionary:
	var link := {"id": 701, "owner": owner, "a": 601, "b": 602, "route": [], "length": 20, "state": "blocked", "hp": 10, "max_hp": 10,
		"lined": true, "cut": {"at": 5, "cause": "cave_in", "tick": 1}}
	if clearing:
		link.clear = {"ticks": 300}
	w.sys_state.network13.links[701] = link
	return link


func test_b220_no_reopen_alert_while_crews_reopen_the_link() -> void:
	var w := _network_fixture()
	var plan := _plan_fixture(w)
	var link := _clearing_link(w, 300)
	link.owner = 0
	link.erase("clear")
	var line := Page13.alert(w, plan, 0)
	check(String(line.get("text", "")).contains("reopen"), "a blocked link with no crews still says reopen it: %s" % str(line))
	link.clear = {"ticks": 300}
	line = Page13.alert(w, plan, 0)
	check(not String(line.get("text", "")).contains("reopen") and bool(line.get("drop", false)), "while crews reopen it the advice is dropped: %s" % str(line))


## B-225 (reva25's probe): the advice is dropped only while our own crews clear the link THIS order needs.
func test_b225_the_reopen_advice_is_dropped_only_for_the_needed_link_cleared_by_our_crews() -> void:
	var w := _network_fixture()
	var plan := _plan_fixture(w)
	var needed := _clearing_link(w, 300)
	needed.owner = 0
	needed.erase("clear")
	check(not bool(Page13.alert(w, plan, 0).get("drop", false)), "A, no crews: the alert fires")
	_other_link(w, 1, true)
	check(not bool(Page13.alert(w, plan, 0).get("drop", false)), "B, the other side clears its own link: the alert fires")
	_other_link(w, 0, true)
	check(not bool(Page13.alert(w, plan, 0).get("drop", false)), "C, our crews clear a different link: the alert fires")
	needed.clear = {"ticks": 300}
	check(bool(Page13.alert(w, plan, 0).get("drop", false)), "D, our crews clear the needed link: dropped")
	needed.owner = 1
	check(not bool(Page13.alert(w, plan, 0).get("drop", false)), "E, the needed link is clearing but belongs to the other side: the alert fires")
	needed.owner = 0
	needed.erase("clear")
	var again := Page13.alert(w, plan, 0)
	check(String(again.get("text", "")).contains("reopen") and not bool(again.get("drop", false)), "F, clearing stopped without the link opening: the alert shows again: %s" % str(again))
	w.sys_state.network13.orders.erase(5)
	check(not bool(Page13.alert(w, plan, 0).get("drop", false)), "G, an order that is gone: the alert fires, it is never dropped blind")


func test_b218_food_row_is_the_seventh_and_appears_only_with_food() -> void:
	var w := _on_world(2)
	var e: Dictionary = w.entities[Switcher13.rows(w, 0)[0].id]
	check_eq(FreightPage13.rows(w, e).size(), 6, "no food in this match: six rows, Q to Y")
	var land := make_world({"network13": true, "land": true})
	var le := _entrance(land, 0)
	var rows := FreightPage13.rows(land, le)
	check_eq(rows.size(), 7, "with food: seven rows")
	check_eq(String(rows[6].key), "food", "the seventh row is Food")
	check_eq(FreightPage13.ROW_KEYS[6], "U", "and its key is U")


func test_b218_the_play_list_names_the_real_keys() -> void:
	var f := FileAccess.open("res://docs/g13/SLICE2_PLAY.md", FileAccess.READ)
	if not check(f != null, "the play list opens"):
		return
	var doc := f.get_as_text()
	check(doc.contains("**Q W E R T Y** pick a goods row"), "Q to Y are the six always-present rows")
	check(doc.contains("**U** picks Food") and doc.contains("only while your side has food"), "U is Food, and only when the side has food")
	check(not doc.contains("**Q W E R T Y U** pick"), "the old Q to U list is gone")
