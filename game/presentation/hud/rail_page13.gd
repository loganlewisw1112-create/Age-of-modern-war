extends RefCounted
## G13 slice 4 (LOG-03, LOG-04-R): the railway's controls on the bunker card. The Rail tab of the Network page (every track, train, station, hub and
## lift with its reason) and a card for each of them. card() is pure: {title, lines, buttons}; a button is {title, sub, key, tip, and one of cmd (an
## order, checked by the simulation's own preview), go (another card) or why (a refusal said here)}. build() turns it into the card's buttons.

const HT = preload("res://presentation/hud/hud_theme.gd")
const FreightPage13 = preload("res://presentation/hud/freight_page13.gd")
const Rail13 = preload("res://sim/systems/rail13.gd")
const Trains13 = preload("res://sim/systems/trains13.gd")
const Lift13 = preload("res://sim/systems/lift13.gd")
const C4 = preload("res://sim/systems/content13_s4.gd")
const Works = preload("res://sim/systems/understrike_works11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const ATTACKS := "res://presentation/hud/attack_page13.gd"   # loaded, not preloaded: it reads this file
const PAGE := "rail"
const META := "rail13_card"      # {view, id, page, cars}: the card shown
const BY_META := "rail13_by"     # "" the sooner, "rail", "road": how the Send buttons send a vehicle
const KEYS := ["Q", "W", "E", "R", "T", "Y", "U", "I"]
const PER_PAGE := 8
const CAR_NAMES := {"engine": "Engine", "armour": "Armoured car", "freight": "Freight car", "vehicle": "Vehicle car"}
const CAR_SHORT := {"engine": "Eng", "armour": "Arm", "freight": "Fre", "vehicle": "Veh"}
const STATES := {"idle": "waiting for work", "wait": "waiting to leave", "boarding": "vehicles driving aboard", "loading": "loading", "unloading": "unloading",
	"run": "running", "held": "stopped in the link"}
const LIFT_STATES := {"idle": "free", "boarding": "vehicles driving on", "moving": "moving", "leaving": "at the door"}


static func on(w) -> bool:
	return w != null and Rail13.on(w)


static func secs(ticks: int) -> String:
	return "%d s" % ceili(float(ticks) / SimWorld.TICK_RATE)


static func first_line(s: String, n := 34) -> String:
	if s.length() <= n:
		return s
	var cut := s.substr(0, n).rfind(" ")
	return s.substr(0, cut if cut > 12 else n).trim_suffix(",").trim_suffix(":") + "..."


static func _b(title: String, sub: String, tip: String, extra: Dictionary) -> Dictionary:
	return {"title": title, "sub": sub, "tip": tip}.merged(extra)


static func _go(view: String, id: int, extra := {}) -> Dictionary:
	return {"go": {"view": view, "id": id, "page": 0}.merged(extra)}


static func _mine(w: SimWorld, fid: int, link: Dictionary) -> bool:
	if int(link.get("owner", -1)) == fid:
		return true
	return Rail13._ends(w, link).any(func(b): return Rail13.holder(w, int(b)) == fid)


## The side's links a railway can lie in, by id.
static func links(w: SimWorld, fid: int) -> Array:
	var all: Dictionary = w.sys_state.network13.links
	return Rail13.sorted(all).filter(func(i): return _mine(w, fid, all[i]) and (String(all[i].state) != "boring" or w.sys_state.rail13.tracks.has(i)))


## {length, done, cut, laying, reason, left, words} of the track in a link; without one: nothing laid.
static func track_info(w: SimWorld, link_id: int) -> Dictionary:
	var link: Dictionary = w.sys_state.network13.links[link_id]
	var tk: Dictionary = w.sys_state.rail13.tracks.get(link_id, {})
	var out := {"length": int(link.length), "done": int(tk.get("done", 0)), "cut": (tk.get("cut", []) as Array).size(), "laying": bool(tk.get("laying", false)), "reason": String(tk.get("pause", "")),
		"left": int(link.length) if tk.is_empty() else Rail13._missing(tk), "kind": String(tk.get("kind", "rail"))}
	out.words = "no track" if tk.is_empty() else "whole, %d tiles" % out.length if int(out.left) == 0 else "cut at %d tile%s" % [out.cut, "" if out.cut == 1 else "s"] \
		if int(out.cut) > 0 and not out.laying else "%s, %d tiles left" % ["being laid" if out.laying else "not finished", out.left]
	return out


static func link_words(w: SimWorld, link_id: int) -> String:
	var ends := Rail13._ends(w, w.sys_state.network13.links[link_id])
	return "%s - %s" % [Rail13.name_of(w, int(ends[0])), Rail13.name_of(w, int(ends[1]))]


static func short(name: String) -> String:
	return name.replace("Bunker ", "")   # "B1" is a floor everywhere else


static func cars_words(cars: Array) -> String:
	var out: Array = []
	var seen: Array = []
	for c in cars:
		if seen.has(c):
			continue
		seen.append(c)
		out.append(("%d " % cars.count(c) if cars.count(c) > 1 else "") + String(CAR_NAMES[c]).to_lower() + ("s" if cars.count(c) > 1 else ""))
	return ", ".join(out)


static func train_words(w: SimWorld, t: Dictionary) -> String:
	var where := "in %s" % Rail13.name_of(w, int(t.at)) if int(t.lk) < 0 else "to %s" % Rail13.name_of(w, Trains13._target(t))
	return "%s, %s" % ["on Hold" if bool(t.hold) else String(STATES.get(String(t.state), t.state)), where]


static func _sum(cars: Array) -> int:
	return cars.reduce(func(n, c): return n + int(C4.car(String(c)).ticks), 0)


# ---------------------------------------------------------------- the cards
## One card. st: {view, id, page, cars}. picked: ids of the vehicles selected on the bunker screen.
static func card(w: SimWorld, fid: int, st: Dictionary, picked: Array = []) -> Dictionary:
	if not on(w):
		return {"title": "RAIL", "lines": [Rail13.NOT_ON], "buttons": []}
	var id := int(st.get("id", -1))
	var rail: Dictionary = w.sys_state.rail13
	var out := {}
	match String(st.get("view", "list")):
		"track":
			out = _track_card(w, fid, id) if w.sys_state.network13.links.has(id) else {}
		"train":
			out = _train_card(w, fid, id) if rail.trains.has(id) and int(rail.trains[id].owner) == fid else {}
		"home":
			out = _home_card(w, fid, id) if rail.trains.has(id) and int(rail.trains[id].owner) == fid else {}
		"station":
			out = _station_card(w, fid, id) if rail.stations.has(id) and int(rail.stations[id].owner) == fid else {}
		"make":
			out = _make_card(w, id, st.get("cars", ["engine", "freight"])) if rail.stations.has(id) and int(rail.stations[id].owner) == fid else {}
		"hub":
			out = _hub_card(w, id) if rail.hubs.has(id) and int(rail.hubs[id].owner) == fid else {}
		"lift":
			out = _lift_card(w, fid, id, picked) if rail.lifts.has(id) and int(rail.lifts[id].owner) == fid else {}
		"raid_link", "raid_station", "raid_hub":
			out = load(ATTACKS).card(w, fid, String(st.view), id)
	if out.is_empty():   # the list, also when what the card was about is gone
		out = _list(w, fid, int(st.get("page", 0)))
	for i in (out.buttons as Array).size():
		if not out.buttons[i].has("key"):
			out.buttons[i]["key"] = KEYS[i] if i < KEYS.size() else ""
	return out


## The Rail tab's rows, eight to a page.
static func rows(w: SimWorld, fid: int) -> Array:   # what an order often waits for comes first: attacks, trains, tracks; the rest may stand on a second page
	var out: Array = load(ATTACKS).rows(w, fid)
	var page := Rail13.page(w, fid)
	for t in page.trains:
		var rec: Dictionary = w.sys_state.rail13.trains[int(t.id)]
		var reason := String(t.reason)
		out.append(_b(String(t.name), first_line(reason if reason != "" else train_words(w, rec)), "%s: %s. %s" % [t.name, cars_words(t.cars), _cap(train_words(w, rec))] + ("\n" + reason if reason != "" else ""), _go("train", int(t.id))))
	for id in links(w, fid):
		var i := track_info(w, int(id))
		var why := String(i.reason)
		out.append(_b("Track %s" % short(link_words(w, int(id))), first_line(why if why != "" else String(i.words)), "Track %s: %s." % [link_words(w, int(id)), i.words] + ("\n" + why if why != "" else ""), _go("track", int(id))))
	for s in page.stations:
		var why := String(s.reason)
		var shed: Dictionary = s.get("build", {})
		var sub := why if why != "" else "building a train %d%%" % _build_pct(shed) if not shed.is_empty() else "open"
		out.append(_b("Station %s" % short(s.name), first_line(sub), "Rail station of %s: %s." % [s.name, sub.trim_suffix(".")], _go("station", int(s.bunker))))
	for h in page.hubs:
		var sub := "open, %d train%s in it" % [int(h.standing), "" if int(h.standing) == 1 else "s"] if h.open else "shut"
		out.append(_b("Hub %s" % short(h.name), sub, "Transport hub of %s: %s." % [h.name, sub], _go("hub", int(h.bunker))))
	for l in page.lifts:
		var why := String(l.reason)
		var sub := why if why != "" else String(LIFT_STATES.get(String(l.state), l.state))
		out.append(_b("Lift %s" % short(l.name), first_line(sub), "Freight lift of %s: %s." % [l.name, sub.trim_suffix(".")], _go("lift", int(l.bunker))))
	return out


static func _cap(s: String) -> String:
	return s.substr(0, 1).to_upper() + s.substr(1)


static func _build_pct(shed: Dictionary) -> int:
	return clampi(int(100.0 * (1.0 - float(shed.get("ticks", 0)) / maxf(1.0, float(shed.get("total", 1))))), 0, 100)


static func _list(w: SimWorld, fid: int, page: int) -> Dictionary:
	var all := rows(w, fid)
	var pages := maxi(1, ceili(float(all.size()) / PER_PAGE))
	page = clampi(page, 0, pages - 1)
	var out: Array = all.slice(page * PER_PAGE, (page + 1) * PER_PAGE)
	if pages > 1:
		out.append(_b("<", "more rows", "The rows before these.", {"key": ",", "go": {"view": "list", "id": -1, "page": maxi(0, page - 1)}}))
		out.append(_b(">", "more rows", "The rows after these.", {"key": ".", "go": {"view": "list", "id": -1, "page": mini(pages - 1, page + 1)}}))
	var r: Dictionary = w.sys_state.rail13
	var n := func(d: Dictionary) -> int: return d.values().filter(func(x): return int(x.owner) == fid).size()
	var title := "RAIL  ·  %d train%s  ·  %d station%s  ·  %d hub%s" % [n.call(r.trains), "" if n.call(r.trains) == 1 else "s", n.call(r.stations), "" if n.call(r.stations) == 1 else "s", n.call(r.hubs), "" if n.call(r.hubs) == 1 else "s"]
	return {"title": title, "lines": [] if not all.is_empty() else ["No links yet: a track lies in a bored link between two bunkers."], "buttons": out}


static func _track_card(w: SimWorld, fid: int, link_id: int) -> Dictionary:
	var i := track_info(w, link_id)
	var lines: Array = ["%d of %d tiles laid%s" % [int(i.done) - int(i.cut), int(i.length), ", %d cut" % int(i.cut) if int(i.cut) > 0 else ""]]
	if i.laying:
		lines.append("Laying: about %s left" % secs(int(i.left) * int(C4.KINDS.rail.ticks)))
	if String(i.reason) != "":
		lines.append(String(i.reason))
	lines.append(load(ATTACKS).note(w, "track", link_id))
	var out: Array = load(ATTACKS).button(w, "track", link_id)
	var verb := "Relay" if int(i.cut) > 0 and int(i.done) >= int(i.length) else "Go On Laying" if int(i.done) > 0 else "Lay Track"
	var cost := {"ore": int(C4.KINDS.rail.ore) * int(i.left)}
	for b in Rail13._ends(w, w.sys_state.network13.links[link_id]):
		if Rail13.holder(w, int(b)) != fid:
			continue
		var sub := "nothing to lay" if int(i.left) == 0 else "%s · %s" % [HT.cost_text(cost), secs(int(i.left) * int(C4.KINDS.rail.ticks))]
		out.append(_b("%s · %s" % [verb, Rail13.name_of(w, int(b))], sub, "Crews of %s lay %d tiles of rail, tile by tile; each tile is paid as it is laid." % [Rail13.name_of(w, int(b)), int(i.left)],
			{"cmd": {"type": "rail13_lay", "link_id": link_id, "bunker_id": int(b)}}))
	for id in Rail13.sorted(w.sys_state.rail13.trains):
		var t: Dictionary = w.sys_state.rail13.trains[id]
		if int(t.lk) == link_id and int(t.owner) == fid and String(t.get("kind", "")) != "maglev":
			out.append(_b(String(t.name), first_line(train_words(w, t)), "The train in this link.", _go("train", int(id))))
	return {"title": "TRACK  ·  %s" % link_words(w, link_id), "lines": lines, "buttons": out.slice(0, PER_PAGE)}


static func _train_card(w: SimWorld, fid: int, id: int) -> Dictionary:
	var t: Dictionary = w.sys_state.rail13.trains[id]
	var types: Array = t.cars.map(func(c): return String(c.type))
	var lines: Array = [_cap(train_words(w, t)), "%s  ·  home %s" % [_cap(cars_words(types)), Rail13.name_of(w, int(t.home)) if int(t.home) >= 0 else "none"]]
	var load: Array = []
	var goods := Trains13.goods_of(t)
	for key in goods:
		load.append("%d %s" % [int(goods[key]), FreightPage13.key_words(String(key))])
	for u in Trains13.vehicles_of(t):
		load.append(Rail13.unit_name(u))
	if not load.is_empty():
		lines.append("Aboard: " + ", ".join(load))
	if String(t.reason) != "":
		lines.append(String(t.reason))
	var back := Trains13._cost(types)
	for key in back:
		back[key] = int(back[key]) / 2
	var o := func(order: String) -> Dictionary: return {"cmd": {"type": "rail13_order", "train_id": id, "order": order}}
	return {"title": "%s  ·  HP %d / %d" % [String(t.name).to_upper(), int(t.hp), int(t.max_hp)], "lines": lines, "hp": [int(t.hp), int(t.max_hp)], "buttons": [
		_b("Hold", "free · at once", "It stops where it is, or stays at the platform.", o.call("hold")),
		_b("Go", "free · at once", "It goes on with its work.", o.call("go")),
		_b("Recall", "free · it turns back", "It comes home; goods aboard go back to where they came from.", o.call("recall")),
		_b("Change Home", "free · pick a station", "The station it waits at and comes back to.", _go("home", id)),
		_b("Scrap", "gives back %s" % HT.cost_text(back), "Breaks the train up at its platform for half its price.", o.call("scrap"))]}


static func _home_card(w: SimWorld, fid: int, id: int) -> Dictionary:
	var t: Dictionary = w.sys_state.rail13.trains[id]
	var out: Array = []
	var no: Array = []   # those it cannot take, greyed with the reason, after the others
	for b in Rail13.sorted(w.sys_state.rail13.stations):
		if int(w.sys_state.rail13.stations[b].owner) == fid and int(b) != int(t.home):
			var cmd := {"type": "rail13_order", "train_id": id, "order": "home", "bunker_id": int(b)}
			var why := Trains13.order_error(w, cmd.merged({"issuer": fid}))
			(out if why == "" else no).append(_b("Home: %s" % Rail13.name_of(w, int(b)), "free · at once" if why == "" else first_line(why), "%s waits at %s from now on." % [t.name, Rail13.name_of(w, int(b))],
				{"cmd": cmd, "then": {"view": "train", "id": id, "page": 0}}.merged({"why": why} if why != "" else {})))
	out.append_array(no)
	return {"title": "%s  ·  NEW HOME" % String(t.name).to_upper(), "lines": ["Pick its new home station."] if not out.is_empty() else ["You have no other station."], "buttons": out.slice(0, PER_PAGE), "back": {"view": "train", "id": id, "page": 0}}


static func _station_card(w: SimWorld, fid: int, b: int) -> Dictionary:
	var st: Dictionary = w.sys_state.rail13.stations[b]
	var why := Rail13.station_shut(w, st)
	var lines: Array = [_cap(why) if why != "" else "Open  ·  %s" % Rail13.floor_name(w, b, int(st.floor_id))]
	var shed: Dictionary = st.get("build", {})
	if not shed.is_empty():
		lines.append("Building %s: %d%%" % [cars_words(shed.cars), _build_pct(shed)])
		if String(shed.get("pause", "")) != "":
			lines.append(String(shed.pause))
	var out: Array = load(ATTACKS).button(w, "station", b)
	out.append(_b("Make Up a Train", "pick its cars", "Choose the cars behind an engine; the price is paid here.", _go("make", b, {"cars": ["engine", "freight"]})))
	for key in ["home", "visitor"]:
		var id := int(st[key])
		if w.sys_state.rail13.trains.has(id):
			var t: Dictionary = w.sys_state.rail13.trains[id]
			var mine := int(t.owner) == fid
			lines.append("%s track: %s" % [_cap(key), t.name if mine else "taken"])
			if mine:
				out.append(_b(String(t.name), first_line(train_words(w, t)), "Orders for %s." % t.name, _go("train", id)))
		else:
			lines.append("%s track: free" % _cap(key))
	if w.sys_state.rail13.lifts.has(b):
		out.append(_b("Freight Lift", String(LIFT_STATES.get(String(w.sys_state.rail13.lifts[b].state), "")), "Send vehicles up to the surface or down to the platform.", _go("lift", b)))
	lines.append(load(ATTACKS).note(w, "station", b))
	return {"title": "RAIL STATION  ·  %s" % Rail13.name_of(w, b), "lines": lines, "buttons": out}


static func _make_card(w: SimWorld, b: int, cars: Array) -> Dictionary:
	var out: Array = []
	for type in ["freight", "vehicle", "armour"]:
		var c: Dictionary = C4.car(type)
		var more := cars + [type]
		var holds := "%d goods" % int(c.goods) if int(c.get("goods", 0)) > 0 else "1 vehicle" if int(c.get("vehicles", 0)) > 0 else "guns against raiders"
		var rec := _b("Add %s" % CAR_NAMES[type], "%s · %s" % [HT.cost_text(c.cost), secs(int(c.ticks))], "%s: carries %s." % [CAR_NAMES[type], holds] if type != "armour" else "Armoured car: %s." % holds, _go("make", b, {"cars": more}))
		if cars.size() - 1 >= C4.CARS_MAX:
			rec.erase("go")
			rec["why"] = "An engine pulls at most %d cars." % C4.CARS_MAX
		out.append(rec)
	var less := _b("Take Off Last", String(CAR_NAMES[cars[-1]]) if cars.size() > 1 else "", "Leave the last car off.", _go("make", b, {"cars": cars.slice(0, -1)}))
	if cars.size() < 2:
		less.erase("go")
		less["why"] = "Only the engine is left."
	out.append(less)
	out.append(_b("Build Train", "%s · %s" % [HT.cost_text(Trains13._cost(cars)), secs(_sum(cars))], "Builds %s at this station." % cars_words(cars), {"cmd": {"type": "rail13_train", "bunker_id": b, "train": cars.duplicate()}, "then": {"view": "station", "id": b, "page": 0}}))
	return {"title": "NEW TRAIN  ·  %s" % " + ".join(cars.map(func(c): return CAR_SHORT[c])), "lines": ["%s: %s" % [Rail13.name_of(w, b), cars_words(cars)], "%s, %s" % [HT.cost_text_long(Trains13._cost(cars)), secs(_sum(cars))]], "buttons": out,
		"back": {"view": "station", "id": b, "page": 0}}


static func _hub_card(w: SimWorld, b: int) -> Dictionary:
	var hub: Dictionary = w.sys_state.rail13.hubs[b]
	var lines: Array = ["Open: trains run through %s" % Rail13.name_of(w, b) if Rail13.hub_open(w, b) else "Shut: no train passes until its floor works again"]
	var out: Array = load(ATTACKS).button(w, "hub", b)
	var fid := int(hub.owner)
	var joined := 0
	for id in links(w, fid):
		if Rail13._ends(w, w.sys_state.network13.links[id]).any(func(x): return int(x) == b):
			var i := track_info(w, int(id))
			out.append(_b("Track %s" % short(link_words(w, int(id))), first_line(String(i.words)), "The track in this link.", _go("track", int(id))))
			joined += 1
	lines.append("Joins %d link%s" % [joined, "" if joined == 1 else "s"])
	lines.append(load(ATTACKS).note(w, "hub", b))
	for id in Rail13.sorted(w.sys_state.rail13.trains):
		var t: Dictionary = w.sys_state.rail13.trains[id]
		if int(t.at) == b and String(t.berth) == "hub" and int(t.owner) == fid:
			out.append(_b(String(t.name), first_line(String(t.reason) if String(t.reason) != "" else train_words(w, t)), "It stands in this hub.", _go("train", int(id))))
	return {"title": "TRANSPORT HUB  ·  %s" % Rail13.name_of(w, b), "lines": lines, "buttons": out.slice(0, PER_PAGE)}


## The side's vehicles on the surface near enough to be called to the lift, nearest first, three at most.
static func near_vehicles(w: SimWorld, fid: int, b: int) -> Array:
	var e: Dictionary = w.entities.get(b, {})
	if e.is_empty():
		return []
	var out: Array = []
	for u in w.units_of(fid):
		if Content.unit(String(u.def)).get("move_class") == "vehicle" and not u.has("garrisoned_in") and (u.pos as Vector2).distance_to(e.pos) <= C4.LIFT_REACH:
			out.append(u)
	out.sort_custom(func(p, q):
		var a: float = (p.pos as Vector2).distance_squared_to(e.pos)
		var c: float = (q.pos as Vector2).distance_squared_to(e.pos)
		return a < c or (a == c and int(p.id) < int(q.id)))
	return out.slice(0, C4.DECK.size())


static func _lift_card(w: SimWorld, fid: int, b: int, picked: Array) -> Dictionary:
	var lift: Dictionary = w.sys_state.rail13.lifts[b]
	var st: Dictionary = w.sys_state.rail13.stations.get(b, {})
	var e: Dictionary = w.entities[b]
	var row := Lift13.row(w, lift)
	var lines: Array = [_cap(String(LIFT_STATES.get(String(lift.state), lift.state))) + ("" if String(lift.state) == "idle" else ", going %s" % ("up" if lift.up else "down"))]
	if not (row.aboard as Array).is_empty():
		lines.append("On the deck: " + ", ".join(row.aboard))
	if int(row.coming) > 0:
		lines.append("%d more driving to it" % int(row.coming))
	if String(row.reason) != "":
		lines.append(String(row.reason))
	var deep := maxi(1, Floor11.floor_index(e, int(st.get("floor_id", -1))) + 1)
	var time := "free · %s" % secs(deep * 60)
	var up: Array = picked.filter(func(i): return Floor11.is_vehicle(e, Floor11.find_unit(e, int(i))) if not Floor11.find_unit(e, int(i)).is_empty() else false)
	var down := near_vehicles(w, fid, b)
	var names := func(list: Array) -> String: return ", ".join(list.map(func(u): return Rail13.unit_name(u)))
	var out: Array = []
	var u1 := _b("Selected Up", time, "The vehicles you selected drive onto the deck and ride to the surface.", {"cmd": {"type": "rail13_lift", "bunker_id": b, "vehicle_ids": up, "to": "surface"}})
	if up.is_empty():
		u1.erase("cmd")
		u1["why"] = "Select up to %d vehicles on the station's floor first." % C4.DECK.size()
	else:
		u1.tip += "\n" + names.call(up.map(func(i): return Floor11.find_unit(e, int(i))))
	out.append(u1)
	var d1 := _b("Nearby Down", time, "The nearest vehicles on the surface drive to the hatch and ride down to the platform.", {"cmd": {"type": "rail13_lift", "bunker_id": b, "vehicle_ids": down.map(func(u): return int(u.id)), "to": int(st.get("floor_id", -1))}})
	if down.is_empty():
		d1.erase("cmd")
		d1["why"] = "No vehicle of yours stands within %d tiles of the entrance." % int(C4.LIFT_REACH)
	else:
		d1.tip += "\n" + names.call(down)
	out.append(d1)
	if not st.is_empty():
		out.append(_b("Station", "", "The station under the lift.", _go("station", b)))
	return {"title": "FREIGHT LIFT  ·  %s" % Rail13.name_of(w, b), "lines": lines, "buttons": out}


# ---------------------------------------------------------------- the card on screen
static func state_of(hud) -> Dictionary:
	return hud.get_meta(META, {"view": "list", "id": -1, "page": 0})


static func open(hud, view := "list", id := -1, extra := {}) -> void:
	hud.set_meta(META, {"view": view, "id": id, "page": 0}.merged(extra))
	hud.bunker.set_page(hud, PAGE)


static func shown(hud) -> bool:
	return hud.bunker.active and String(hud.bunker.page) == PAGE and on(hud._world())


## Rebuild the card when what it shows changes. The numbers that only tick (seconds left) are in the lines, not here.
static func sig(hud_meta: Dictionary, w: SimWorld, fid: int, picked: Array) -> String:
	if not on(w):
		return ""
	return card_sig(card(w, fid, hud_meta, picked))


static func card_sig(c: Dictionary) -> String:
	return str((c.buttons as Array).map(func(b): return [b.title, b.sub])) + String(c.title)


static func build(hud, _e: Dictionary) -> void:
	var w: SimWorld = hud._world()
	var st := state_of(hud)
	var c := card(w, hud._pf(), st, hud.bunker.selected_ids())
	hud._card_title.text = String(c.title)
	for b in c.buttons:
		var then: Dictionary = b.get("then", {})
		var go: Dictionary = b.get("go", {})
		var next := then if b.has("cmd") else go   # after an order that was taken the card stays, or moves on to `then`
		FreightPage13._btn(hud, String(b.title), String(b.key), String(b.key), String(b.tip), func():
			if load(ATTACKS).act(hud, b):
				return
			if not next.is_empty():
				hud.set_meta(META, next)
			hud._card_sig = "?"
			hud._refresh(), b.get("cmd", {}), String(b.get("why", "")), "", String(b.sub))
	var back: Dictionary = c.get("back", {})
	var top := String(st.get("view", "list")) == "list" or (c.title as String).begins_with("RAIL  ·")
	FreightPage13._btn(hud, "Back", "L", "L", "The Network page." if top else "The Rail tab." if back.is_empty() else "One card back.", func():
		if top:
			hud.bunker.set_page(hud, "network")
		else:
			hud.set_meta(META, back if not back.is_empty() else {"view": "list", "id": -1, "page": 0})
			hud._card_sig = "?"
			hud._refresh())


## The inspector while a rail card is open. True when it was filled.
static func inspect(hud, w: SimWorld) -> bool:
	if not shown(hud) or String(state_of(hud).get("view", "list")) == "list":
		return false
	var c := card(w, hud._pf(), state_of(hud), hud.bunker.selected_ids())
	var parts: PackedStringArray = String(c.title).split("  ·  ")
	hud._insp_name.text = String(parts[0]).capitalize() + ("  (%s)" % parts[1] if parts.size() > 1 and not c.has("hp") else "")
	hud._insp_info.text = "\n".join(c.lines)
	hud._insp_hp.visible = c.has("hp")
	if c.has("hp"):
		hud._insp_hp.max_value = maxf(1.0, float(c.hp[1]))
		hud._insp_hp.value = float(c.hp[0])
	return true


## A click on the bunker screen (under_floor_view.rail_picked).
static func picked(hud, what: Dictionary) -> void:
	var w: SimWorld = hud._world()
	if on(w):
		open(hud, String(what.kind), int(what.id))


# ---------------------------------------------------------------- buttons on the other cards
## Network page: the Rail tab.
static func tab_button(hud) -> void:
	if on(hud._world()):
		FreightPage13._btn(hud, "Rail", "L", "L", "Tracks, trains, stations, hubs and freight lifts.", func(): open(hud), {}, "", "", "tracks, trains")


## Floor card: what this floor has of the railway, or the hub it could become.
static func add_floor_buttons(hud, e: Dictionary, floor: Dictionary) -> void:
	var w: SimWorld = hud._world()
	if not on(w) or floor.is_empty():
		return
	for b in floor_buttons(w, e, floor):
		var go: Dictionary = b.get("go", {})
		var k := "S" if String(go.get("view", "")) == "station" else "H"   # a floor offers its hub or the building of one, never both
		FreightPage13._btn(hud, String(b.title), "Sh+" + k, "SHIFT+" + k, String(b.tip), func():
			if go.is_empty():   # Build Hub is an order, not a card: the floor's own card stays and shows the work
				FreightPage13._refresh(hud)
			else:
				open(hud, String(go.view), int(go.id)), b.get("cmd", {}), "", "", String(b.get("short", b.sub)))


static func floor_buttons(w: SimWorld, e: Dictionary, floor: Dictionary) -> Array:
	var out: Array = []
	var b := int(e.id)
	var rail: Dictionary = w.sys_state.rail13
	if int(rail.stations.get(b, {}).get("floor_id", -1)) == int(floor.id):
		out.append(_b("Rail Station", "trains, lift", "Make up trains and work the freight lift.", _go("station", b)))
	if int(rail.hubs.get(b, {}).get("floor_id", -1)) == int(floor.id):
		out.append(_b("Transport Hub", "tracks, trains", "What this hub joins and what stands in it.", _go("hub", b)))
	elif (floor.get("room", {}) as Dictionary).is_empty():
		out.append(_b("Build Hub", "%s · %s" % [HT.cost_text(C4.HUB_FLOOR.cost), secs(int(C4.HUB_FLOOR.ticks))], "The whole floor becomes a railway yard that joins every link of this bunker: trains run through it to the next one. Takes %s." % secs(int(C4.HUB_FLOOR.ticks)),
			{"short": HT.cost_text(C4.HUB_FLOOR.cost),   # the button: the price only, as on the modules beside it. A third line made its row higher and pushed the last row of four off the card
			"cmd": {"type": "rail13_hub", "bunker_id": b, "floor_id": int(floor.id)}}))
	return out


## Dig page: the station is a wing tool; [] without rail.
static func dig_tool(w: SimWorld) -> Array:
	if not on(w):
		return []
	var def: Dictionary = Works.template_def("station")
	return ["wing", "station", "Rail Station", HT.cost_text(def.cost), "us_dig"]


## How the Send buttons send: added to their order. {} = the simulation takes the sooner way.
static func by(hud) -> Dictionary:
	var way := String(hud.get_meta(BY_META, ""))
	return {"by": way} if way != "" and on(hud._world()) else {}


## Beside the Send buttons: the choice between rail and road.
static func way_button(hud, w: SimWorld, e: Dictionary) -> void:
	if not on(w) or (w.sys_state.rail13.stations as Dictionary).is_empty():
		return
	var way := String(hud.get_meta(BY_META, ""))
	var next := "rail" if way == "" else "road" if way == "rail" else ""
	var words: String = {"": "the sooner one", "rail": "by rail only", "road": "by road only"}[way]
	FreightPage13._btn(hud, "Way", "Sh+W", "SHIFT+W", "How Send moves the vehicle: %s. Press to change it: the sooner one, by rail only, by road only." % words, func():
		hud.set_meta(BY_META, next)
		hud._card_sig = "?"
		hud._refresh(), {}, "", "", words)


## Time words for one Send button: "rail about 40 s", or why no train takes it.
static func send_words(w: SimWorld, fid: int, from: int, to: int, unit: Dictionary) -> String:
	if not on(w) or unit.is_empty() or not w.sys_state.rail13.stations.has(from) or not w.sys_state.rail13.stations.has(to):
		return ""
	var err := Trains13.vehicle_error(w, fid, from, to, unit)
	if err != "":
		return "\nBy rail: " + err
	var best := Trains13.pick(w, fid, from, to, func(t): return Trains13._free_cars(t) > 0 and Trains13.goods_of(t).is_empty())
	return "\nBy rail: about %s." % secs(int(best.ticks)) if not best.is_empty() else "\nBy rail: it waits for a free train with a vehicle car."


# ---------------------------------------------------------------- alerts
## A line for the alert feed, in NetworkPage13.alert's shape; {} for an event that needs none.
static func alert(w: SimWorld, ev: Dictionary, fid: int) -> Dictionary:
	if not (ev.get("owners", []) as Array).has(fid):
		return {}
	var b := int(ev.get("building_id", -1))
	var at := Rail13.name_of(w, b) if b >= 0 else ""
	var link := int(ev.get("link_id", -1))
	var line := link_words(w, link) if link >= 0 and w.sys_state.network13.links.has(link) else ""
	var train := String(ev.get("name", w.sys_state.rail13.trains.get(int(ev.get("train_id", -1)), {}).get("name", "A train")))
	var text := ""
	var color := "yellow"
	match String(ev.type):
		"Rail13TrackLaid":
			text = "Track laid: %s." % line
			color = "green"
		"Rail13TrackPaused":
			text = "Track laying stopped (%s): %s" % [line, String(ev.reason)]
		"Rail13TrackCut":
			text = "Track cut: %s. Relay it on the %s tab." % [line, "Maglev" if String(w.sys_state.rail13.tracks.get(link, {}).get("kind", "")) == "maglev" else "Rail"]
			color = "red"
		"Rail13StationBuilt":
			text = "%s: the rail station is open." % at
			color = "green"
		"Rail13HubBuilt":
			text = "%s: the transport hub is open." % at
			color = "green"
		"Rail13TrainBuilt":
			text = "%s: %s is ready." % [at, train]
			color = "green"
		"Rail13TrainHeld":
			text = "%s: %s" % [train, String(ev.reason)]
		"Rail13VehiclesArrived":
			text = "%s: %d vehicle%s arrived by rail." % [at, int(ev.count), "" if int(ev.count) == 1 else "s"]
			color = "green"
		"Rail13VehiclesLeft":
			text = "%s: %s" % [train, String(ev.reason)]
			if int(ev.count) > 0:
				text += " %d vehicle%s in %s." % [int(ev.count), " stays" if int(ev.count) == 1 else "s stay", at]
		"Rail13LiftStopped":
			text = "%s, freight lift: %s" % [at, String(ev.reason)]
		"Rail13TrainLost":
			text = "%s was lost: %s" % [train, String(ev.reason)]
			color = "red"
		"Rail13TrainLooted":
			text = "Raiders took the goods of %s." % train
			color = "red"
		"Rail13LiftLost":
			text = "%s: the freight lift was lost with %d vehicle%s." % [at, int(ev.count), "" if int(ev.count) == 1 else "s"]
			color = "red"
		"Rail13NodeHeld":
			text = "%s: the enemy holds the %s." % [at, "transport hub" if ev.get("hub", false) else "rail station"]
			color = "red"
		"Rail13NodeWrecked":
			text = "%s: the %s was wrecked." % [at, "transport hub" if ev.get("hub", false) else "rail station"]
			color = "red"
	if text == "":
		return {}
	var floor_id := int(ev.get("floor_id", w.sys_state.rail13.stations.get(b, {}).get("floor_id", -1)))
	return {"key": "%s|%d|%d" % [ev.type, int(ev.get("train_id", link)), b], "text": text, "color": color, "building_id": b, "floor_id": floor_id}
