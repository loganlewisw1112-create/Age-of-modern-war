extends "res://tests/hud13s4_base.gd"
## G13 slice 4: the Rail tab and the station, train, hub, track and lift cards (presentation/hud/rail_page13.gd). State in, right button out.

const Page = preload("res://presentation/hud/rail_page13.gd")
const FloorCard13 = preload("res://presentation/hud/floor_card13.gd")


func _titles(c: Dictionary) -> Array:
	return (c.buttons as Array).map(func(b): return String(b.title))


## Three bunkers in a line, a station at both ends, a hub between, a train at the first.
func _line() -> Dictionary:
	var w := _world()
	var es := _bunkers(w, 3)
	var l1 := _link(w, es[0], es[1])
	var l2 := _link(w, es[1], es[2])
	_station(w, es[0])
	_station(w, es[2])
	_hub(w, es[1])
	return {"w": w, "es": es, "l1": l1, "l2": l2, "train": _train(w, es[0], ["engine", "freight", "vehicle"])}


func test_the_tab_lists_everything_with_its_reason() -> void:
	var s := _line()
	var w: SimWorld = s.w
	var c := Page.card(w, 0, {"view": "list", "id": -1, "page": 0})
	var kinds: Array = (Page.rows(w, 0)).map(func(r): return String(r.go.view))
	for k in ["train", "station", "hub", "lift", "track"]:
		check(kinds.has(k), "a row for the %s" % k)
	check(kinds.find("train") < kinds.find("track") and kinds.rfind("track") < kinds.find("station"), "tracks come right after the trains, a cut one is on the first page (%s)" % str(kinds))
	check_eq(kinds.count("station"), 2, "both stations")
	check_eq(kinds.count("track"), 2, "both tracks")
	check(c.buttons.size() <= Page.PER_PAGE + 2, "a page holds eight rows and two arrows")
	for r in Page.rows(w, 0):
		check(String(r.sub) != "" and String(r.tip) != "", "%s says its state" % r.title)
	var e: Dictionary = s.es[0]
	e.understrike_floors[1].room.enabled = false   # no power: the station is still open, its card says what the sim says
	s.train.reason = "Waiting for the link to clear."
	var row: Dictionary = Page.rows(w, 0).filter(func(r): return String(r.go.view) == "train")[0]
	check(String(row.tip).contains("Waiting for the link to clear."), "the train row carries its reason")
	s.train.reason = ""


## A second, free portal of a linked bunker does not say that the bunker has no link: it names the floor that has it.
func test_a_free_portal_names_the_floor_that_has_the_link() -> void:
	var w := _world()
	var es := _bunkers(w, 2)
	var e: Dictionary = es[0]
	var free: Dictionary = {}
	_link(w, es[0], es[1])
	var linked := -1
	for i in e.understrike_floors.size():
		if not SimWorld.Network13.portal_on(w, e, int(e.understrike_floors[i].id)).is_empty():
			linked = i
		elif free.is_empty():
			free = e.understrike_floors[i]
	check(linked >= 0 and not free.is_empty(), "one floor has the link, one is free")
	check(SimWorld.Network13.Links13.build_portal_now(w, e, free, 8) >= 0, "a second portal")
	var Net = load("res://presentation/hud/network_page13.gd")
	check(String(Net.portal_line(w, e, free)).contains("this bunker's link is on B%d" % (linked + 1)), Net.portal_line(w, e, free))
	check(String(Net.portal_line(w, e, e.understrike_floors[linked])).begins_with("Link portal: open"), Net.portal_line(w, e, e.understrike_floors[linked]))


func test_track_card_lays_and_relays_with_cost_and_time() -> void:
	var w := _world()
	var es := _bunkers(w, 2)
	var lid := _link(w, es[0], es[1], 20, false)
	var c := Page.card(w, 0, {"view": "track", "id": lid})
	check_eq(c.buttons.size(), 2, "it can be laid from both ends")
	var b: Dictionary = c.buttons[0]
	check(String(b.title).begins_with("Lay Track"), "nothing laid: Lay Track")
	check(String(b.sub).contains("100") and String(b.sub).contains("24 s"), "20 tiles cost 100 ore and take 24 s (%s)" % b.sub)
	b.cmd["issuer"] = 0
	if _ok(w, b.cmd, "lay from the card"):
		_run(w, 60)
		check(bool(Page.track_info(w, lid).laying), "crews are laying")
		check(String(Page.track_info(w, lid).words).contains("being laid"), "the row says so")
	var t := _track(w, lid)
	check_eq(int(Page.track_info(w, lid).left), 0, "whole")
	check_eq(String(Page.card(w, 0, {"view": "track", "id": lid}).buttons[0].sub), "nothing to lay", "a whole track costs nothing")
	check(Rail13.cut_track(w, lid, [7], "test"), "cut")
	c = Page.card(w, 0, {"view": "track", "id": lid})
	check(String(c.buttons[0].title).begins_with("Relay"), "a cut track is relaid (%s)" % c.buttons[0].title)
	check(String(c.buttons[0].sub).contains("5") and String(c.buttons[0].sub).contains("2 s"), "one tile's price and time (%s)" % c.buttons[0].sub)
	check(not t.is_empty(), "track kept")


func test_make_up_a_train() -> void:
	var s := _line()
	var w: SimWorld = s.w
	var b := int(s.es[2].id)
	var c := Page.card(w, 0, {"view": "station", "id": b})
	check(_titles(c).has("Make Up a Train") and _titles(c).has("Freight Lift"), "station card: %s" % str(_titles(c)))
	var st: Dictionary = _btn(c, "Make Up a Train").go
	c = Page.card(w, 0, st)
	st = _btn(c, "Add Vehicle car").go
	check_eq(st.cars, ["engine", "freight", "vehicle"], "a car joins at the end")
	c = Page.card(w, 0, st)
	var build := _btn(c, "Build Train")
	check(String(build.sub).contains("920") and String(build.sub).contains("36 s"), "price and time of all three (%s)" % build.sub)
	check_eq(_btn(c, "Take Off Last").go.cars, ["engine", "freight"], "and leaves again")
	build.cmd["issuer"] = 0
	_ok(w, build.cmd, "the card's order builds it")
	check(Page.card(w, 0, {"view": "station", "id": b}).lines.any(func(l): return String(l).begins_with("Building")), "the station card shows the building")
	var full := Page.card(w, 0, {"view": "make", "id": b, "cars": ["engine", "freight", "freight", "freight", "freight", "freight"]})
	check(_btn(full, "Add Freight car").has("why"), "five cars at most, said on the button")
	check(_btn(Page.card(w, 0, {"view": "make", "id": b, "cars": ["engine"]}), "Take Off Last").has("why"), "the engine stays")


func test_train_card_orders() -> void:
	var s := _line()
	var w: SimWorld = s.w
	var id := int(s.train.id)
	var c := Page.card(w, 0, {"view": "train", "id": id})
	check_eq(_titles(c), ["Hold", "Go", "Recall", "Change Home", "Scrap"], "the train's orders")
	for b in c.buttons:
		check(String(b.sub) != "", "%s shows what it costs" % b.title)
		if b.has("cmd"):
			b.cmd["issuer"] = 0
	check(w.preview_command(_btn(c, "Go").cmd) != "", "Go is refused with a reason while it is not on Hold")
	check(_ok(w, _btn(c, "Hold").cmd, "hold"), "held")
	check(String(Page.card(w, 0, {"view": "train", "id": id}).lines[0]).begins_with("On Hold"), "the card says On Hold")
	_ok(w, _btn(c, "Go").cmd, "go")
	var h := Page.card(w, 0, _btn(c, "Change Home").go)
	check_eq(h.buttons.size(), 1, "one other station to go to")
	h.buttons[0].cmd["issuer"] = 0
	_ok(w, h.buttons[0].cmd, "a new home")
	check_eq(int(s.train.home), int(s.es[2].id), "home changed")
	check(Page.card(w, 1, {"view": "train", "id": id}).title.begins_with("RAIL"), "another side sees no card of it")


func test_hub_floor_card() -> void:
	var s := _line()
	var w: SimWorld = s.w
	var e: Dictionary = s.es[1]
	var hub: Dictionary = e.understrike_floors[-1]
	check(not FloorCard13.has_rooms_button(hub), "a hub has no back rooms: no such button")
	check(FloorCard13.has_rooms_button({"room": {"type": "storage", "full13": "storage"}}), "a full Storage keeps it")
	check_eq(String(Page.floor_buttons(w, e, hub)[0].title), "Transport Hub", "the hub floor opens the hub card")
	var c := Page.card(w, 0, {"view": "hub", "id": int(e.id)})
	check_eq((c.buttons as Array).filter(func(b): return String(b.go.view) == "track").size(), 2, "it lists both links")
	var a: Dictionary = s.es[0]
	a.understrike_floors.append(Understrike._new_floor(w, a, 4, Understrike.rock_at(w, a.cell, 4)))
	var b: Dictionary = Page.floor_buttons(w, a, a.understrike_floors[-1])[0]
	check_eq(String(b.title), "Build Hub", "an empty floor can become one")
	check(String(b.sub).contains("900") and String(b.sub).contains("70 s"), "with price and time (%s)" % b.sub)


## Build Hub gives an order and opens no card. Its button read the card it does not have: a script error at every press.
func test_build_hub_is_pressed_on_the_real_card() -> void:
	var w := _world()
	var e: Dictionary = _bunkers(w, 1)[0]
	e.understrike_floors[1].erase("room")
	var hud = _hud(w, e, "floor")
	hud.mv.under_switch.floor_view.floor_index = 1
	_redo(hud, e)
	hud._card_sig = "before"
	_real(hud, "Build Hub").pressed.emit()
	check_eq(hud.mv.issued.map(func(c): return c.type), ["rail13_hub"], "one order")
	check_eq(String(hud.bunker.page), "floor", "the floor's own card stays")
	check(hud._card_sig != "before", "and is made anew at once")
	_run(w, 1)
	check(not w.sys_state.rail13.hubs.is_empty() or not (e.understrike_floors[1].get("room", {}) as Dictionary).is_empty(), "the work has begun")
	_free(hud)


func test_lift_card() -> void:
	var s := _line()
	var w: SimWorld = s.w
	var e: Dictionary = s.es[0]
	var u := _park(w, e, "a_old_tank")
	var c := Page.card(w, 0, {"view": "lift", "id": int(e.id)}, [])
	check(_btn(c, "Selected Up").has("why"), "nothing selected: it says so")
	check(_btn(c, "Nearby Down").has("why"), "no vehicle near: it says so")
	c = Page.card(w, 0, {"view": "lift", "id": int(e.id)}, [int(u.id)])
	var up := _btn(c, "Selected Up")
	check(String(up.sub).contains("3 s"), "one floor takes 3 s (%s)" % up.sub)
	up.cmd["issuer"] = 0
	_ok(w, up.cmd, "ride up")
	check(String(Page.card(w, 0, {"view": "lift", "id": int(e.id)}).lines[0]).contains("going up"), "the card follows it")


func test_alerts_and_rail_off() -> void:
	var s := _line()
	var w: SimWorld = s.w
	var a := Page.alert(w, {"type": "Rail13TrackCut", "owners": [0], "link_id": s.l1, "tile": 3}, 0)
	check(String(a.text).contains("cut") and String(a.color) == "red", "a cut is a red line")
	check_eq(Page.alert(w, {"type": "Rail13TrackCut", "owners": [0], "link_id": s.l1}, 1), {}, "not for the other side")
	var off := make_world({"network13": true, "seed": 1})
	check_eq(Page.dig_tool(off), [], "no station tool without rail")
	check_eq(Page.floor_buttons(off, {"id": 1}, {"id": 1}) if Page.on(off) else [], [], "no rail buttons without rail")
	check_eq(Page.sig({}, off, 0, []), "", "and no page")
