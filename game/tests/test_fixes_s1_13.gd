extends "res://tests/test_base.gd"
## G13 slice 1, fix round fx1 (B-016 .. B-023): the play reviewer's findings, each with the test that failed first.

const Understrike = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Links13 = preload("res://sim/systems/links13.gd")
const PortalView13 = preload("res://presentation/view/portal_view13.gd")

const LEVIATHAN := "a_mb_leviathan"
const ATLAS := "a_mb_atlas"


func _scene() -> Dictionary:
	var w := make_world({"network13": true})
	for i in int(w.map.w) * int(w.map.h):
		w.map.terrain[i] = Terrain.GRASS
	w.factions[0].stage = 10
	var hq: Dictionary = w.buildings_of(0, "hq")[0]
	var a := {}
	for ring in [4, 6, 8]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			if a.is_empty() and Construction.placement_error(w, 0, Understrike.ENTRANCE, cell).is_empty():
				a = w.entities[w.spawn_building(Understrike.ENTRANCE, 0, cell, true)]
	var b := {}
	for ring in [10, 12, 14, 16]:
		for cell in Construction.ring_cells(hq.cell, int(hq.size), ring):
			var d: int = absi(cell.x - a.cell.x) + absi(cell.y - a.cell.y)
			if b.is_empty() and d >= 10 and d <= 16 and Construction.placement_error(w, 0, Understrike.ENTRANCE, cell).is_empty():
				b = w.entities[w.spawn_building(Understrike.ENTRANCE, 0, cell, true)]
	if a.is_empty() or b.is_empty():
		return {}
	w.factions[0].stock["ore"] = 5000
	var pa := Links13.build_portal_now(w, a, a.understrike_floors[0], 7)
	var pb := Links13.build_portal_now(w, b, b.understrike_floors[0], 7)
	return {"w": w, "a": a, "b": b, "pa": pa, "pb": pb}


func _park(w: SimWorld, entrance: Dictionary, def: String) -> int:
	return int(Understrike.park_practice_vehicle(w, entrance, entrance.understrike_floors[0], def).get("id", -1))


func _cmd(type: String, entrance: Dictionary, fields: Dictionary) -> Dictionary:
	var cmd := {"type": type, "issuer": 0, "building_id": int(entrance.id), "portal_id": -1, "to_portal_id": -1, "link_id": -1, "vehicle_id": -1}
	cmd.merge(fields, true)
	return cmd


func _count(evs: Array, type: String) -> int:
	return evs.filter(func(ev): return String(ev.type) == type).size()


## A Leviathan parked well away from the eye, so it has to drive; returns {w, s, lid, vid}.
func _connect_far() -> Dictionary:
	var s := _scene()
	if not check(not s.is_empty() and int(s.pa) >= 0, "scene"):
		return {}
	var w: SimWorld = s.w
	var vid := _park(w, s.a, LEVIATHAN)
	var unit := Floor11.find_unit(s.a, vid)
	unit.ufp = Links13.eye(w, int(s.pa)) + Vector2(5.0, 0.0)
	var cmd := _cmd("network13_connect", s.a, {"portal_id": s.pa, "to_portal_id": s.pb, "vehicle_id": vid})
	if not check_eq(w.preview_command(cmd), "", "connect accepted"):
		return {}
	do_cmd(w, 0, cmd)
	return {"w": w, "s": s, "lid": int(w.sys_state.network13.portals[s.pa].link), "vid": vid}


# ---------------------------------------------------------------- B-016
func test_b016_a_borer_still_driving_to_the_portal_is_not_paused() -> void:
	var j := _connect_far()
	if j.is_empty():
		return
	var w: SimWorld = j.w
	var link: Dictionary = w.sys_state.network13.links[j.lid]
	var evs: Array = []
	var saw_moving := false
	for i in 400:
		w.step()
		evs.append_array(w.events)
		var unit := Floor11.find_unit(j.s.a, j.vid)
		if (unit.ufp as Vector2).distance_to(Links13.eye(w, int(j.s.pa))) > Links13.AT_EYE:
			saw_moving = true
			if String(link.bore.pause) != "":
				check(false, "no pause while driving: got '%s'" % link.bore.pause)
				break
		else:
			break
	check(saw_moving, "the Leviathan really drove to the portal")
	check_eq(_count(evs, "Network13BorePaused"), 0, "no pause event while it drives")
	check_eq(String(link.bore.pause), "", "no pause text")
	check_eq(int(link.bore.done), 0, "no tile dug and no ore spent before it arrives")
	check_eq(int(link.bore.borer), j.vid, "the borer stays the borer")


func test_b016_the_portal_label_says_it_is_moving_into_place() -> void:
	var j := _connect_far()
	if j.is_empty():
		return
	var w: SimWorld = j.w
	w.step()
	var link: Dictionary = w.sys_state.network13.links[j.lid]
	check(Links13.arriving(w, link), "the link reports its borer is arriving")
	var floor: Dictionary = j.s.a.understrike_floors[0]
	var work := {}
	for wk in floor.works:
		if int(wk.id) == int(j.s.pa):
			work = wk
	var look: Dictionary = PortalView13.info(w, floor, work)
	var label := String(look.get("label", ""))
	check(label.contains("moving into place"), "label says moving into place: '%s'" % label)
	check(not label.contains("Paused"), "label has no Paused")
	check(look.get("color", null) != PortalView13.RED, "label is not red")


func test_b016_real_pauses_still_show() -> void:
	var j := _connect_far()
	if j.is_empty():
		return
	var w: SimWorld = j.w
	var link: Dictionary = w.sys_state.network13.links[j.lid]
	var unit := Floor11.find_unit(j.s.a, j.vid)
	unit.ufp = Links13.eye(w, int(j.s.pa)) + Vector2(5.0, 0.0)
	unit.uorder = {"type": "move", "floor_id": int(j.s.a.understrike_floors[0].id), "target": Vector2(4.0, 10.0), "path": [], "phase": "plan"}
	var evs: Array = []
	for i in 30:
		w.step()
		evs.append_array(w.events)
	check(String(link.bore.pause).begins_with("Paused: the Leviathan was lost."), "sent elsewhere still pauses: '%s'" % link.bore.pause)
	check_eq(_count(evs, "Network13BorePaused"), 1, "and alerts once")


func test_b016_lining_has_the_same_rule() -> void:
	var s := _scene()
	if not check(not s.is_empty() and int(s.pa) >= 0, "scene"):
		return
	var w: SimWorld = s.w
	var cells: Array = Links13.route(w, Vector2i(s.a.cell), Vector2i(s.b.cell)).cells
	var lid := w._new_id()
	var length := cells.size() - 1
	var link := {"id": lid, "a": mini(s.pa, s.pb), "b": maxi(s.pa, s.pb), "route": cells, "length": length,
		"state": "open", "hp": 400 + 20 * length, "max_hp": 400 + 20 * length, "lined": false}
	w.sys_state.network13.links[lid] = link
	w.sys_state.network13.portals[s.pa].link = lid
	w.sys_state.network13.portals[s.pb].link = lid
	var atlas := _park(w, s.a, ATLAS)
	Floor11.find_unit(s.a, atlas).ufp = Links13.eye(w, int(s.pa)) + Vector2(5.0, 0.0)
	var cmd := _cmd("network13_line_link", s.a, {"link_id": lid, "vehicle_id": atlas})
	check_eq(w.preview_command(cmd), "", "line accepted")
	do_cmd(w, 0, cmd)
	var evs: Array = []
	for i in 10:
		w.step()
		evs.append_array(w.events)
	check(link.has("lining"), "lining record")
	check_eq(String(link.lining.pause), "", "no pause text while the Atlas drives")
	check_eq(_count(evs, "Network13BorePaused"), 0, "no pause event while the Atlas drives")
	check(Links13.arriving(w, link), "arriving is true for a lining too")


# ---------------------------------------------------------------- B-018 .. B-022
const Page13 = preload("res://presentation/hud/network_page13.gd")
const HudScript = preload("res://presentation/hud/hud.gd")
const PauseMenu = preload("res://presentation/menu/pause_menu.gd")
const BunkerHud = preload("res://presentation/hud/bunker_hud.gd")


func test_b018_cut_alert_uses_words_not_ids_and_is_raised_once() -> void:
	var s := _scene()
	if not check(not s.is_empty() and int(s.pa) >= 0, "scene"):
		return
	var w: SimWorld = s.w
	var net: Dictionary = w.sys_state.network13
	var lid := w._new_id()
	net.links[lid] = {"id": lid, "a": int(s.pa), "b": int(s.pb), "route": [], "length": 30, "state": "blocked", "hp": 400, "max_hp": 400,
		"lined": false, "cut": {"at": 18, "cause": "cave_in", "tick": 0}}
	net.portals[s.pa].link = lid
	net.portals[s.pb].link = lid
	var ev := {"type": "Network13LinkCut", "link_id": lid, "cause": "cave_in", "state": "blocked", "at": 18}
	var a := Page13.alert(w, ev, 0)
	check(not String(a.text).contains("cave_in") and String(a.text).contains("cave-in"), "words: %s" % a.text)
	var lost := Page13.alert(w, {"type": "Network13UnitsLost", "building_id": int(s.a.id), "trip_id": 1, "count": 1, "cause": "network13_stranded"}, 0)
	check(not String(lost.text).contains("network13") and not String(lost.text).contains("_"), "no raw id in units lost: %s" % lost.text)
	var hud = HudScript.new()
	hud._push_alert(String(a.text), Color.RED, null, String(a.key))
	hud._alerts[0].born = 1.0
	hud.callv("_push_alert", [String(a.text), Color.RED, null, String(a.key), true])   # fx2: only a quiet refresh (a turn-back while the line shows) keeps its life
	check_eq(hud._alerts.size(), 1, "one line")
	check_eq(float(hud._alerts[0].born), 1.0, "a quiet refresh with the same words does not restart it")
	hud._push_alert(String(a.text), Color.RED, null, String(a.key))   # a real second cave-in has the same words and must be seen again
	check_eq(hud._alerts.size(), 1, "still one line")
	check(float(hud._alerts[0].born) > 1.0, "the same words from a new event restart the line")
	hud.free()


func test_b020_the_pending_text_goes_when_saving_is_available() -> void:
	var m = PauseMenu.new()
	m._save_btn = Button.new()
	m._load_btn = Button.new()
	m._status = Label.new()
	m.set_save_system_available(false)
	check_eq(m._status.text, PauseMenu.PENDING_TEXT, "kept when saving really is not available")
	m.set_save_system_available(true)
	check_eq(m._status.text, "", "cleared once saving is available")
	m._status.text = "Saved."
	m.set_save_system_available(true)
	check_eq(m._status.text, "Saved.", "other messages stay")
	m._save_btn.free()
	m._load_btn.free()
	m._status.free()
	m.free()


func test_b021_the_card_says_what_the_vehicle_is_doing() -> void:
	var j := _connect_far()
	if j.is_empty():
		return
	var w: SimWorld = j.w
	w.step()
	var unit := Floor11.find_unit(j.s.a, j.vid)
	check_eq(BunkerHud.activity(w, j.s.a, unit), "Moving to the portal", "driving to the portal")
	unit.ufp = Links13.eye(w, int(j.s.pa))
	unit.erase("uorder")
	var link: Dictionary = w.sys_state.network13.links[j.lid]
	link.bore.done = 9
	check_eq(BunkerHud.activity(w, j.s.a, unit), "Boring 9/%d tiles" % int(link.length), "boring")
	link.bore.pause = "Paused: not enough ore (8 a tile)."
	check_eq(BunkerHud.activity(w, j.s.a, unit), "Paused: not enough ore (8 a tile).", "paused and why")


func test_b022_a_bunker_number_stays_on_its_name() -> void:
	var t := Page13.hud_title("Connect to Bunker 2")
	check(t.contains("Bunker 2") and not t.contains("Bunker 2"), "no break between Bunker and 2")
	check_eq(Page13.hud_title("Resume Bore"), "Resume Bore", "other titles unchanged")
	check_eq(Page13.hud_title("Line Link"), "Line Link", "no number: unchanged")


# ---------------------------------------------------------------- fx2 B-029: the surface line shows lining growing
const Surface13 = preload("res://presentation/view/network_surface13.gd")
const Holo13 = preload("res://presentation/view/tunnel_holo13.gd")


func _lining_segment(done: int, from_b: bool, lined: bool) -> Dictionary:
	var s := _scene()
	if not check(not s.is_empty(), "scene"):
		return {}
	var w: SimWorld = s.w
	var net: Dictionary = w.sys_state.network13
	var cells: Array = []
	for i in 11:
		cells.append(Vector2i(i, 0))
	var lid := w._new_id()
	var link := {"id": lid, "a": mini(int(s.pa), int(s.pb)), "b": maxi(int(s.pa), int(s.pb)), "route": cells, "length": 10, "state": "open",
		"hp": 800, "max_hp": 800, "lined": lined}
	if not lined:
		link["lining"] = {"atlas": -1, "from": int(link.b) if from_b else int(link.a), "done": done, "ticks": 20, "pause": ""}
	net.links[lid] = link
	return {"w": w, "rec": Surface13.segments(w, 0)[0]}


func _lined(rec: Dictionary) -> Variant:
	return Surface13.lined_indexes(rec)


## The pieces of the tunnel map that have the strong colour of a lined tunnel.
func _lined_pieces(w: SimWorld) -> int:
	var rows: Dictionary = Holo13.read(w, 0)
	rows.bunkers = []
	var a: Array = Holo13.build(rows, {}, 1.0).surface_get_arrays(0)
	return Array(a[Mesh.ARRAY_COLOR]).filter(func(c): return absf(c.b - Holo13.C_ROAD.b) < 0.01).size()


func test_b029_surface_line_shows_lining_grow_tile_by_tile() -> void:
	var counts: Array = []
	for done in [0, 3, 7]:
		var j := _lining_segment(done, false, false)
		if j.is_empty():
			return
		check_eq(int(j.rec.get("lined_n", -1)), done, "%d tiles lined from the start end" % done)
		check_eq(_lined(j.rec), range(done), "the first %d tiles" % done)
		counts.append(_lined_pieces(j.w))
	check(counts[0] == 0 and counts[1] > counts[0] and counts[2] > counts[1], "more lined look as the lining grows: %s" % str(counts))
	var jb := _lining_segment(4, true, false)
	check_eq(_lined(jb.rec), [10, 9, 8, 7], "from the far end when the Atlas started there")
	var full := _lining_segment(0, false, true)
	check_eq((_lined(full.rec) as Array).size(), 11, "a finished lining covers every tile")
	check(_lined_pieces(full.w) > counts[2], "and looks lined all along")
	var open := _lining_segment(0, false, false)
	check_eq(_lined(open.rec), [], "an open link without lining is not drawn lined")
