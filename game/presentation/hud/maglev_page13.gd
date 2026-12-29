extends RefCounted
## G13 slice 9, the Maglev tab and the terminal's cards (job V3, scope rule 11): terminal, tracks, trains and their cars, loads, bays, transfer tables, terminal lift,
## modules, heavy strip, standing orders, evacuation; the overview map; the alerts. hud.gd, bunker_hud.gd and network_page13.gd call the functions at the end.
## card() is pure: {title, lines, buttons, hp, back, own}; a button is {title, sub, tip, icon} and one of cmd (an order, checked by the simulation's own preview), go (another
## card), show ([bunker, place of maglev_floor13]), rail (a card of the Rail tab), grid (a card of the Grid tab) or why (the reason it cannot be used). `sure` with cmd: it is
## pressed twice. A refused order says why on the button itself. At most twelve buttons a card, with Back: more do not fit at 1280 x 720 with a UI scale of 125 percent.
## Numbers that only tick (seconds left) stand in the lines, never on a button: a button that changes is built anew under the mouse.
## The world is read only between two steps (readable), once a tick. grid_page13.gd uses the same machinery (state_of, now, fill).

const HT = preload("res://presentation/hud/hud_theme.gd")
const ArtCatalog = preload("res://presentation/art/art_catalog.gd")
const FreightPage13 = preload("res://presentation/hud/freight_page13.gd")
const RailPage13 = preload("res://presentation/hud/rail_page13.gd")
const MaglevFloor13 = preload("res://presentation/view/maglev_floor13.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const U = preload("res://sim/systems/understrike11.gd")
const Mag = preload("res://sim/systems/maglev13.gd")
const C9 = preload("res://sim/systems/content13_s9.gd")
const Xeno = preload("res://sim/xeno12.gd")
const GRID_PAGE := "res://presentation/hud/grid_page13.gd"   # loaded, not preloaded: it reads this file
const FLOOR_CARD := "res://presentation/hud/floor_card13.gd"   # loaded when needed: preloaded here it would read the view files in an order in which they do not parse

const PAGE := "maglev"
const META := "mag13_card"          # the card open: {page, view, id, at (the floor it was opened on), ...}
const META_PLAIN := "mag13_plain"   # the terminal floor whose general floor controls are shown instead of its own card
const META_HIT := "mag13_hit"       # [key, card]: the card of this tick
const META_BY := "mag13_by"         # true: the Send buttons send by maglev
const META_SAID := "mag13_said"     # {tick, since {key: tick}, told {key: tick}}: what waits, and when it was last said
const MAP_H := 60.0
const META_MAP := "mag13_map"       # the overview map in the inspector
const KEYS := ["Q", "W", "E", "R", "T", "Y", "U", "I", "O", "G", "N", "M"]   # A S H V B are the floor view's, P pauses
const PER_PAGE := 8
const FIT := "Cars take vehicles up to 3.7 m wide and 3.6 m high. A main battle tank goes by road."
const NO_POWER := "NO POWER"
const POWER_FIX := "Build a Power room, restore surface power, or join the shared grid."
const STATES := {"idle": "waiting for work", "wait": "waiting to leave", "run": "running", "held": "set down in the link", "loading": "loading", "unloading": "unloading"}
const CAR_ORDER := ["mag_supply", "mag_fuel", "mag_bulk", "mag_vehicle", "mag_troop"]
const AIR_CARS := ["mag_wyvern", "mag_basilisk", "mag_furies", "mag_air_ammo"]
const CAR_HOLDS := {"mag_supply": "650 of any packed goods", "mag_fuel": "600 fuel or water", "mag_bulk": "600 ore, salvage or metals", "mag_vehicle": "2 vehicles, or 1 long one", "mag_troop": "48 soldiers or 72 residents",
	"mag_wyvern": "1 Wyvern", "mag_basilisk": "2 Basilisks", "mag_furies": "48 Furies canisters", "mag_air_ammo": "650 ammunition for aircraft"}
const WHAT := {"goods": "goods", "vehicle": "vehicles", "squad": "soldiers", "people": "residents", "craft": "aircraft"}
const MODULE_DOES := {"weapons": "The shared weapons lift stops here: air ammunition comes down for the trains.", "storage": "35 cells for vehicles, and pallet racks that add to this bunker's Storage.",
	"air": "Takes the wings off aircraft and on again, so that they travel by train, and shoots them up the small launch tube.", "service": "Repairs and refuels vehicles in the hall.",
	"heavy": "Anvils and Juggernauts go below here and come up again."}
const PLACES := {"crossing": "Aircraft cross track A1 here on their cart. It opens by itself when no train is due.", "booth": "Crews run the hall from here."}
const RAMP := "Vehicles go under the tracks here, one way at a time. Nobody drives over a track."
const FAULTS := ["cut", "wrecked", "tripped", "aiders", "enemy hands", "destroyed"]   # words of a cause that has an alert of its own


# ---------------------------------------------------------------- words
static func on(w) -> bool:
	return w != null and Mag.on(w)


static func plays(w, fid: int) -> bool:
	return on(w) and SimWorld.Network13.plays(w, fid)


static func secs(ticks: int) -> String:
	return "%d s" % ceili(float(maxi(0, ticks)) / SimWorld.TICK_RATE)


static func cap(s: String) -> String:
	return s.substr(0, 1).to_upper() + s.substr(1)


static func short(s: String, n := 34) -> String:
	if s.length() <= n:
		return s.trim_suffix(".")
	var cut := s.substr(0, n).rfind(" ")
	return s.substr(0, cut if cut > 12 else n).trim_suffix(",").trim_suffix(":").trim_suffix(".") + "..."


static func bk(name: String) -> String:
	return name.replace("Bunker ", "Bk ")


static func plural(n: int, one: String) -> String:
	return "%d %s%s" % [n, one, "" if n == 1 else "s"]


static func car_name(type: String) -> String:
	return String(C9.CARS.get(type, {}).get("name", type))


static func cars_words(cars: Array) -> String:
	var out: Array = []
	var seen: Array = []
	for c in cars:
		if not seen.has(c):
			seen.append(c)
			out.append(plural(cars.count(c), car_name(String(c)).to_lower()))
	return ", ".join(out)


static func goods_words(goods: Dictionary) -> String:
	var keys := goods.keys()
	keys.sort()
	return ", ".join(keys.map(func(k): return "%d %s" % [int(goods[k]), FreightPage13.key_words(String(k))]))


static func aboard_words(t: Dictionary) -> String:
	var out: Array = []
	if not (t.goods as Dictionary).is_empty():
		out.append(goods_words(t.goods))
	var people := 0
	var soldiers := 0
	var crafts := 0
	for c in t.load:
		soldiers += int(c.soldiers)
		crafts += (c.crafts as Array).size()
	people = int(t.get("residents", 0))
	var rides: Array = t.vehicles
	if soldiers > 0:   # the row's vehicles hold every unit aboard
		rides = []
		for c in t.load:
			rides.append_array(c.vehicles)
		out.append(plural(soldiers, "soldier"))
	if not rides.is_empty():
		out.append(", ".join(rides))
	if people > 0:
		out.append(plural(people, "resident"))
	if crafts > 0:
		out.append("%d aircraft" % crafts)
	return ", ".join(out)


## Where a train is and what it does.
static func train_words(t: Dictionary) -> String:
	var doing := "on Hold" if bool(t.hold) else String(STATES.get(String(t.state), t.state))
	var where := "in %s" % t.at_name if int(t.at) >= 0 else "in the link"
	var to := ", then to %s" % t.to_name if String(t.to_name) != "" and t.to_name != t.at_name and int(t.at) >= 0 else " to %s" % t.to_name if int(t.at) < 0 and String(t.to_name) != "" else ""
	return "%s %s%s" % [doing, where, to]


static func row_words(t: Dictionary) -> String:
	var doing := "on Hold" if bool(t.hold) else "no work" if String(t.state) == "idle" else String(STATES.get(String(t.state), t.state))
	return "%s, %s" % [doing, bk(t.at_name)] if int(t.at) >= 0 else "%s to %s" % [doing, bk(t.to_name)] if String(t.to_name) != "" else doing


## Who goes first where two trains want one track (MagPlan13.RANKS): the simulation's own order, for this load.
static func rank_words(t: Dictionary) -> String:
	if int(t.get("residents", 0)) > 0:
		return "Goes before every other train: evacuation"
	if (t.goods as Dictionary).keys().any(func(k): return Mag.MagTrains13.LIFE_GOODS.has(String(k))):
		return "Goes before troops and freight: food, water or medicine"
	return "Goes before freight: troops and vehicles" if not (t.vehicles as Array).is_empty() else "Lets evacuation, life goods and troops go first" if not (t.goods as Dictionary).is_empty() else ""


static func link_words(t: Dictionary) -> String:
	return "%s - %s" % [t.a_name, t.b_name]


static func track_words(t: Dictionary) -> String:
	if String(t.kind) == "":
		return "no track"
	var line := "maglev" if String(t.kind) == "maglev" else "rail"
	if bool(t.laying):
		return "%s being laid" % line
	if int(t.cut) > 0:
		return "%s cut at %s" % [line, plural(int(t.cut), "tile")]
	if int(t.done) < int(t.length):
		return "%s not finished" % line
	return "power line cut" if int(t.line_cut) > 0 else "%s whole" % line


static func unit_name(u: Dictionary) -> String:
	return Mag._rail().unit_name(u)


# ---------------------------------------------------------------- buttons
static func _b(title: String, sub: String, tip: String, extra := {}) -> Dictionary:
	return {"title": title, "sub": sub, "tip": tip, "icon": ""}.merged(extra, true)


static func _go(view: String, id: int, extra := {}) -> Dictionary:
	return {"go": {"view": view, "id": id}.merged(extra)}


## The same card with something changed.
static func _with(st: Dictionary, extra: Dictionary) -> Dictionary:
	return {"go": st.merged({"sure": ""}, true).merged(extra, true)}


## An order that cannot be taken back: the first press asks, the second gives it.
static func _sure(st: Dictionary, key: String, title: String, sub: String, tip: String, cmd: Dictionary) -> Dictionary:
	if String(st.get("sure", "")) == key:
		return _b("Sure? %s" % title, "press again", tip, {"cmd": cmd, "then": st.merged({"sure": ""}, true)})
	return _b(title, sub, tip + "\nPress it twice.", {"cmd": cmd, "go": st.merged({"sure": key}, true), "sure": true})


static func _find(rows: Array, key: String, id: int) -> Dictionary:
	for r in rows:
		if int(r[key]) == id:
			return r
	return {}


static func paged(all: Array, st: Dictionary, per := PER_PAGE) -> Array:
	var pages := maxi(1, ceili(float(all.size()) / per))
	var page := clampi(int(st.get("page", 0)), 0, pages - 1)
	var out: Array = all.slice(page * per, (page + 1) * per)
	if pages > 1:
		for step in [-1, 1]:
			var b := _b("<" if step < 0 else ">", "page %d of %d" % [page + 1, pages], "The rows before these." if step < 0 else "The rows after these.", {"key": "," if step < 0 else "."})
			b.merge(_with(st, {"page": page + step}) if page + step >= 0 and page + step < pages else {"why": "There are no more rows."})
			out.append(b)
	return out


# ---------------------------------------------------------------- the cards
## One card. st: {view, id, sub, page, ...}; sel: ids of the units selected in the bunker.
static func card(w: SimWorld, fid: int, st: Dictionary, sel: Array = []) -> Dictionary:
	if not plays(w, fid):
		return {"title": "MAGLEV", "lines": [Mag.NOT_ON], "buttons": []}
	var p: Dictionary = Mag.page(w, fid)
	var id := int(st.get("id", -1))
	var T := _find(p.terminals, "bunker", id)
	var t := _find(p.trains, "id", id)
	var sub := String(st.get("sub", ""))
	var out := {}
	match String(st.get("view", "list")):
		"terminal":
			out = _terminal_card(w, p, T) if not T.is_empty() else _site_card(p, id)
		"track":
			var k := _find(p.tracks, "link_id", id)
			out = _track_card(w, fid, p, k, st) if not k.is_empty() else {}
		"tracks":
			out = _tracks_card(p, id, st)
		"train", "home", "cars", "car":
			if not t.is_empty():
				out = _train_card(w, p, t, st) if st.view == "train" else _home_card(p, t) if st.view == "home" else _cars_card(t) if st.view == "cars" else _car_card(t, int(sub))
		"enemy":
			out = _enemy_card(w, fid, id)
		_:
			if not T.is_empty():
				match String(st.view):
					"trains": out = _trains_card(w, p, T, st)
					"make": out = _make_card(w, T, st)
					"aircar": out = _aircar_card(T, st)
					"layouts": out = _layouts_card(p, T, st)
					"load": out = _load_card(w, fid, p, T, st)
					"to": out = _to_card(w, p, T, st)
					"goods": out = _goods_card(w, fid, T, st)
					"amount": out = _amount_card(w, T, st)
					"vehicles", "squads", "crafts": out = _riders_card(w, fid, T, st, sel)
					"hall": out = _hall_card(w, T, st)
					"bay": out = _bay_card(w, p, T, sub)
					"table": out = _table_card(w, p, T, st)
					"lift": out = _lift_card(w, T)
					"who": out = _who_card(w, T, st)
					"throat": out = _throat_card(w, p, T)
					"place": out = _place_card(T, sub)
					"places": out = _places_card(T)
					"modules": out = _modules_card(T)
					"module": out = _module_card(w, fid, T, st, sel)
					"pick": out = _pick_card(w, T, st, sel)
					"ship": out = _ship_card(w, fid, T, st)
					"evac": out = _evac_card(w, fid, p, T, st)
					"keep": out = _keep_card(w, fid, T, st)
					"keep1": out = _keep_one(w, fid, p, T, st)
	if out.is_empty():   # the list, also when what the card was about is gone
		out = _list_card(w, fid, p, st)
	return _said_why(w, fid, out)


## A button that would be refused says why instead of its second line. A reason that counts seconds stays in the tooltip alone.
static func _said_why(w: SimWorld, fid: int, c: Dictionary) -> Dictionary:
	for b in c.buttons:
		var why := String(b.get("why", ""))
		if why == "" and b.has("cmd"):
			why = w.preview_command((b.cmd as Dictionary).merged({"issuer": fid}))
		b.refused = why
		if why != "" and not why.contains(" s.") and not why.contains(" s to go") and not why.contains("seconds"):
			b.sub = short(why, 40)
	return c


## Rows of the Maglev tab: trains first, then tracks, terminals, and what is known of an enemy's.
static func rows(w: SimWorld, fid: int, p: Dictionary) -> Array:
	var out: Array = []
	for t in p.trains:
		out.append(_train_row(t))
	for k in p.tracks:
		out.append(_track_row(k))
	for T in p.terminals:
		var why := state_of_terminal(T)
		out.append(_b("Terminal %s" % bk(T.name), NO_POWER if why.begins_with(NO_POWER) else short(why if why != "" else "open"), "Maglev terminal of %s: %s" % [T.name, why if why != "" else "open."], _go("terminal", int(T.bunker)).merged({"icon": "us_" + C9.TERMINAL})))
	for s in p.building:
		out.append(_b("Terminal %s" % bk(s.name), "being built", "Maglev terminal of %s: %d%% built." % [s.name, _pct(s)], _go("terminal", int(s.bunker)).merged({"icon": "us_" + C9.TERMINAL})))
	for b in found(w, fid):
		out.append(_b("Enemy Terminal", bk(Mag._rail().name_of(w, int(b))), "What your side has found of it.", _go("enemy", int(b))))
	return out


static func _pct(s: Dictionary) -> int:
	return clampi(100 - int(s.left) * 100 / maxi(1, int(s.total)), 0, 100)


## "" or why a terminal does nothing now: its gate first, then its power.
static func state_of_terminal(T: Dictionary) -> String:
	if String(T.reason) != "":
		return String(T.reason)
	return "%s: %s" % [NO_POWER, T.power] if String(T.power) != "" else ""


static func _train_row(t: Dictionary) -> Dictionary:
	var why := String(t.reason)
	return _b(String(t.name), short(why if why != "" else row_words(t)), "%s: %s.%s" % [t.name, train_words(t), "\n" + why if why != "" else ""], _go("train", int(t.id)).merged({"icon": "us_" + C9.TERMINAL}))


static func _track_row(k: Dictionary) -> Dictionary:
	var why := String(k.fault) if String(k.fault) != "" else String(k.reason)
	return _b("Track %s" % link_words(k).replace("Bunker ", ""), short(why if why != "" else track_words(k)), "The link %s: %s.%s" % [link_words(k), track_words(k), "\n" + why if why != "" else ""], _go("track", int(k.link_id)).merged({"icon": track_icon(k)}))


static func track_icon(k: Dictionary) -> String:
	if String(k.kind) != "maglev":
		return "us_hub" if String(k.kind) == "rail" else ""
	return "grid:line_cut" if int(k.cut) > 0 or int(k.line_cut) > 0 else "grid:line_repair" if bool(k.laying) or int(k.done) < int(k.length) else "grid:line_tripped" if String(k.fault) != "" else "grid:line_whole"


static func _list_card(w: SimWorld, fid: int, p: Dictionary, st: Dictionary) -> Dictionary:
	var all := rows(w, fid, p)
	var tracks: int = p.tracks.filter(func(k): return String(k.kind) == "maglev").size()
	var lines: Array = []
	for t in p.trains:
		if String(t.reason) != "":
			lines.append("%s: %s" % [t.name, t.reason])
	for T in p.terminals:
		if state_of_terminal(T) != "":
			lines.append("Terminal %s: %s" % [bk(T.name), state_of_terminal(T)])
	for k in p.tracks:
		if String(k.fault) != "" and String(k.kind) == "maglev":
			lines.append("Track %s: %s" % [link_words(k).replace("Bunker ", ""), k.fault])
	if p.terminals.is_empty() and p.building.is_empty():
		lines.append("No terminal yet: fit out the deepest floor of a bunker as a maglev terminal, at both ends of a lined link.")
	elif lines.is_empty():
		lines.append("Nothing waits.")
	var out := paged(all, {"view": "list", "id": -1, "page": int(st.get("page", 0))})
	out.append(_b("Power Grid", "who shares power", "The shared grid: bunkers, reserves and power lines.", {"grid": {"view": "list", "id": -1}, "key": "K", "icon": "grid:bunker_shares"}))
	return {"title": "MAGLEV  ·  %s  ·  %s  ·  %s" % [plural(p.trains.size(), "train"), plural(tracks, "track"), plural(p.terminals.size(), "terminal")], "lines": lines.slice(0, 5), "buttons": out, "top": true}


static func _site_card(p: Dictionary, id: int) -> Dictionary:
	var s := _find(p.building, "bunker", id)
	if s.is_empty():
		return {}
	return {"title": "MAGLEV TERMINAL  ·  %s" % s.name, "lines": ["Being built: %d%%, %s to go while the bunker has power." % [_pct(s), secs(int(s.left))], "Next: a terminal at the other end of a lined link, then lay maglev track.", FIT], "buttons": [_tracks_button(id)]}


static func _tracks_button(id: int) -> Dictionary:
	return _b("Tracks", "lay, take up", "The links of this bunker: lay maglev track, take rail or maglev up, power lines.", _go("tracks", id).merged({"icon": "grid:line_whole"}))


static func _terminal_card(w: SimWorld, p: Dictionary, T: Dictionary) -> Dictionary:
	var id := int(T.bunker)
	var M := _yard(w, id)
	var lines := terminal_lines(w, p, T, M)
	var open: int = M.bays.filter(func(b): return bool(b.open)).size()
	var here: int = p.trains.filter(func(t): return int(t.at) == id).size()
	var built: int = T.modules.filter(func(m): return bool(m.built)).size()
	var shut_t: int = 12 - open
	return {"title": "MAGLEV TERMINAL  ·  %s%s" % [T.name, "  ·  " + NO_POWER if String(T.power) != "" else ""], "lines": lines, "own": true, "icon": "us_" + C9.TERMINAL, "buttons": [
		_b("Send a Train", "goods, troops", "Choose where to and what: goods, vehicles, soldiers or aircraft.", _go("load", id)),
		_b("Trains", "%d here" % here, "The trains of this terminal, and new ones.", _go("trains", id).merged({"icon": "us_" + C9.TERMINAL})),
		_tracks_button(id),
		_b("Hall and Bays", "12 bays open" if shut_t == 0 else "%d of 12 shut" % shut_t, "Open or shut each bay, work the transfer tables, see who drives in the hall.", _go("hall", id, {"sub": "A1"})),
		_b("Terminal Lift", _lift_word(M), "The lift that brings vehicles from the hall straight up to the surface.", _go("lift", id)),
		_b("Modules", "%d of 5 built" % built, "Weapons lift room, storage, air transfer hangar, vehicle service point, heavy strip.", _go("modules", id)),
		_b("Power", "substation, grid", "The substation, and what this bunker shares with others.", {"grid": {"view": "bunker", "id": id}, "icon": "grid:" + load(GRID_PAGE).bunker_icon(w, id)}),
		_b("Keep Supplied", "standing orders", "Standing orders: trains keep this bunker's goods at the amount you set.", _go("keep", id)),
		_b("Evacuate", "residents by train", "Bring this bunker's residents to another one.", _go("evac", id))]}


static func _lift_word(M: Dictionary) -> String:
	return "switched off" if not bool(M.lift.on) else "stands still" if String(M.lift.get("why", "")) != "" else "going up" if int(M.lift.load) >= 0 else "free"


static func terminal_lines(w: SimWorld, p: Dictionary, T: Dictionary, M: Dictionary) -> Array:
	var id := int(T.bunker)
	var out: Array = []
	if String(T.power) != "":
		out.append("%s: trains and machines stand still. %s" % [NO_POWER, POWER_FIX])
	if String(T.reason) != "" or String(T.power) == "":
		out.append(String(T.reason) if String(T.reason) != "" else "Open")
	if int(T.hp) < int(T.max_hp):
		out.append("Damaged: %d%% left" % (int(T.hp) * 100 / int(T.max_hp)))
	for side in ["W", "E"]:
		if String(T.throats[side].reason) != "":
			out.append(String(T.throats[side].reason))
	var on_track: Array = []
	for b in ["A1", "A2"]:
		var t := _find(p.trains, "id", int(T.berths[b]))
		on_track.append("%s: %s" % [b, "free" if int(T.berths[b]) < 0 else t.name if not t.is_empty() else "taken"])
	out.append("  ·  ".join(on_track))
	for m in T.modules:
		if int(m.left) > 0:
			out.append("%s: %d%% built, %s to go%s" % [m.name, 100 - int(m.left) * 100 / maxi(1, int(m.ticks)), secs(int(m.left)), ". " + String(m.pause) if String(m.pause) != "" else ""])
	if String(M.note) != "":
		out.append(String(M.note))
	if not p.tracks.any(func(k): return String(k.kind) == "maglev" and id in [int(k.a), int(k.b)]):
		out.append("Next: lay maglev track in a lined link (Tracks).")
	elif p.trains.is_empty():
		out.append("Next: make up a train (Trains).")
	return out


# ---------------------------------------------------------------- tracks
static func _tracks_card(p: Dictionary, id: int, st: Dictionary) -> Dictionary:
	var mine: Array = p.tracks.filter(func(k): return id in [int(k.a), int(k.b)])
	return {"title": "TRACKS  ·  %d link%s of this bunker" % [mine.size(), "" if mine.size() == 1 else "s"], "lines": ["A lined link takes rail or maglev track beside its road. Vehicles keep the road lane."] if not mine.is_empty() else ["This bunker has no link yet: bore one to another bunker, then line it."],
		"buttons": paged(mine.map(_track_row), st), "back": {"view": "terminal", "id": id}}


static func _track_card(w: SimWorld, fid: int, p: Dictionary, k: Dictionary, st: Dictionary) -> Dictionary:
	var link := int(k.link_id)
	var mag := String(k.kind) == "maglev"
	var left: int = int(k.length) - int(k.done) + int(k.cut) if mag else int(k.length)
	var lines: Array = [cap(track_words(k)) + ("  ·  %d of %d tiles" % [int(k.done) - int(k.cut), int(k.length)] if String(k.kind) != "" else "  ·  %d tiles long" % int(k.length))]
	if bool(k.laying):
		lines.append("Crews are laying it: about %s to go" % secs(left * int(C9.KINDS.maglev.ticks)))
	for why in [k.reason, k.fault]:
		if String(why) != "" and not lines.has(cap(String(why))):
			lines.append(cap(String(why)))
	if int(k.crew_in) >= 0:
		lines.append("Crews go in to mend it in %d s" % int(k.crew_in))
	if String(k.kind) == "rail":
		lines.append("To change it to maglev: take the rail up, then lay maglev.")
	var out: Array = []
	if left > 0 or not mag:
		for end in [[k.a, k.a_name], [k.b, k.b_name]]:
			if int(end[0]) < 0 or Mag._rail().holder(w, int(end[0])) != fid:
				continue
			out.append(_b("%s  ·  %s" % ["Relay Maglev" if mag and int(k.cut) > 0 else "Go On Laying" if mag else "Lay Maglev", bk(end[1])], "%d ore a tile" % int(C9.KINDS.maglev.ore),
				"Crews of %s lay the trough and its power line, tile by tile: %d ore and %s for %s. Each tile is paid from this bunker as it is laid. The road lane stays open." % [end[1], left * int(C9.KINDS.maglev.ore), secs(left * int(C9.KINDS.maglev.ticks)), plural(left, "tile")],
				{"cmd": {"type": "rail13_lay", "link_id": link, "bunker_id": int(end[0]), "kind": "maglev"}}))
	if String(k.kind) != "":
		out.append(_sure(st, "up", "Take Up %s" % ("Maglev" if mag else "Rail"), "gives back %d ore" % int(k.take_up_ore), "Crews take the track out at once. Half the ore of every tile comes back.", {"type": "maglev13_take_up", "link_id": link}))
	var row: Dictionary = load(GRID_PAGE).line_of(w, fid, link) if mag else {}
	if not row.is_empty():
		lines.append("Power line: %s" % load(GRID_PAGE).line_words(row))
		out.append(load(GRID_PAGE).line_switch(row))
		out.append(_b("Power Line", String(row.state), "What this line carries, and why it does not.", {"grid": {"view": "line", "id": link}, "icon": "grid:" + load(GRID_PAGE).line_icon(row)}))
	if w.sys_state.network13.get("link_raids", {}).has(link):
		out.append(_b("Attack: What to Do", "raiders in the link", "Raiders are in this link: send guards, or shut its ends.", {"rail": ["raid_link", link]}))
	for t in p.trains:
		if int((t.pose as Dictionary).get("link_id", -1)) == link or int(k.train) == int(t.id):
			lines.append("%s: %s" % [t.name, train_words(t)])
			out.append(_train_row(t))
	for end in [[k.a, k.a_name], [k.b, k.b_name]]:
		if not _find(p.terminals, "bunker", int(end[0])).is_empty():
			out.append(_b("Terminal %s" % bk(end[1]), "", "The terminal at this end.", _go("terminal", int(end[0])).merged({"icon": "us_" + C9.TERMINAL})))
	return {"title": "TRACK  ·  %s" % link_words(k), "lines": lines, "buttons": out.slice(0, 11), "back": {"view": "list", "id": -1}}


# ---------------------------------------------------------------- trains and cars
static func _trains_card(_w: SimWorld, p: Dictionary, T: Dictionary, st: Dictionary) -> Dictionary:
	var id := int(T.bunker)
	var mine: Array = p.trains.filter(func(t): return id in [int(t.at), int(t.home), int(t.to)])
	var out := paged(mine.map(_train_row), st, 6)
	out.append(_b("New Train", "choose its cars", "Choose up to six cars behind a nose. A terminal is the home of two trains.", _go("make", id, {"cars": ["mag_supply"]}).merged({"key": "N", "icon": "us_" + C9.TERMINAL})))
	out.append(_b("Layouts", "%d saved" % p.layouts.size(), "Trains you saved to build them again.", _go("layouts", id, {"cars": []}).merged({"key": "O"})))
	var lines: Array = [] if not mine.is_empty() else ["No train calls this terminal its home."]
	if not (T.pool as Dictionary).is_empty():
		var parked: Array = []
		for type in Mag.sorted(T.pool):
			if int(T.pool[type]) > 0:
				parked.append(plural(int(T.pool[type]), car_name(String(type)).to_lower()))
		if not parked.is_empty():
			lines.append("Spare cars, free for the next train: " + ", ".join(parked))
	for t in mine:
		lines.append("%s: %s" % [t.name, t.reason if String(t.reason) != "" else train_words(t)])
	for j in T.jobs:
		if String(j.get("what", "")) == "train":
			lines.append("Being built: %d%%, %s to go%s" % [100 - int(j.left) * 100 / maxi(1, int(j.total)), secs(int(j.left)), ". " + String(j.pause) if String(j.get("pause", "")) != "" else ""])
	return {"title": "TRAINS  ·  %s" % T.name, "lines": lines, "buttons": out, "back": {"view": "terminal", "id": id}}


static func _train_card(w: SimWorld, _p: Dictionary, t: Dictionary, st: Dictionary) -> Dictionary:
	var id := int(t.id)
	var lines: Array = [cap(train_words(t))]
	if String(t.reason) != "":
		lines.append(String(t.reason))
	var load := aboard_words(t)
	lines.append("Aboard: " + load if load != "" else "Empty")
	lines.append("%s  ·  home %s" % [cap(cars_words(t.cars)), t.home_name if String(t.home_name) != "" else "none"])
	if rank_words(t) != "":
		lines.append(rank_words(t))
	var o := func(act: String) -> Dictionary: return {"cmd": {"type": "maglev13_order", "train_id": id, "act": act}}
	var at := int(t.at)
	var back := Mag.MagTrains13._price(["mag_nose"] + (t.cars as Array))
	for key in back:
		back[key] = int(back[key]) / 2
	var out: Array = [
		_b("Load and Send", "where to, what", "Choose where to and what it takes. The nearest free train with the right cars goes: this one stands here.", _go("load", at)) if at >= 0 and not Mag.terminal(w, at).is_empty() else _b("Load and Send", "", "", {"why": "It is on its way: load it when it stands in a terminal."}),
		_b("Hold", "it stays there", "It stays in its terminal; under way it stops in the link.", o.call("hold")), _b("Go", "work goes on", "Ends the Hold.", o.call("go")),
		_b("Call Back", "job is dropped", "It drops its job and goes home. What was loaded is put down again.", o.call("recall")),
		_b("Change Home", "pick a terminal", "The terminal it comes back to when it has no work.", _go("home", id)),
		_b("Cars", plural(t.cars.size(), "car"), "Each car, what it holds, and the transfer table.", _go("cars", id)),
		_b("Keep Supplied", "standing orders", "Standing orders: trains keep a bunker's goods at the amount you set.", _go("keep", at if at >= 0 else int(t.home))),
		_sure(st, "scrap", "Scrap", "gives back %s" % HT.cost_text(back), "Breaks the train up in its terminal for half its price.", {"type": "maglev13_order", "train_id": id, "act": "scrap"})]
	if at >= 0 and String((t.pose as Dictionary).get("mag_berth", "")) != "":
		out.append(_b("Show", "track %s" % t.pose.mag_berth, "Moves the view to it.", {"show": [at, String(t.pose.mag_berth)]}))
	return {"title": "%s  ·  HP %d / %d" % [String(t.name).to_upper(), int(t.hp), int(t.max_hp)], "lines": lines, "hp": [int(t.hp), int(t.max_hp)], "icon": "us_" + C9.TERMINAL, "buttons": out,
		"back": {"view": "terminal", "id": at} if at >= 0 else {"view": "list", "id": -1}}


static func _home_card(p: Dictionary, t: Dictionary) -> Dictionary:
	var out: Array = []
	for T in p.terminals:
		if int(T.bunker) != int(t.home):
			out.append(_b("Home: %s" % T.name, "free, at once", "%s goes there now and waits there from now on." % t.name, {"cmd": {"type": "maglev13_order", "train_id": int(t.id), "act": "home", "to": int(T.bunker)}, "then": {"view": "train", "id": int(t.id)}}))
	return {"title": "%s  ·  NEW HOME" % String(t.name).to_upper(), "lines": ["Pick its new home."] if not out.is_empty() else ["You have no other maglev terminal."], "buttons": paged(out, {"view": "home", "id": int(t.id)}), "back": {"view": "train", "id": int(t.id)}}


static func _car_words(c: Dictionary) -> String:
	var out: Array = []
	if not (c.goods as Dictionary).is_empty():
		out.append(goods_words(c.goods))
	if not (c.vehicles as Array).is_empty():
		out.append(", ".join(c.vehicles))
	for q in [["soldiers", "soldier"], ["residents", "resident"]]:
		if int(c[q[0]]) > 0:
			out.append(plural(int(c[q[0]]), q[1]))
	if not (c.crafts as Array).is_empty():
		out.append("%d aircraft" % c.crafts.size())
	return ", ".join(out) if not out.is_empty() else "empty"


static func _cars_card(t: Dictionary) -> Dictionary:
	var out: Array = []
	for i in t.load.size():
		out.append(_b("Car %d  ·  %s" % [i + 1, car_name(t.load[i].type)], short(_car_words(t.load[i])), "Holds %s." % CAR_HOLDS.get(String(t.load[i].type), "nothing"), _go("car", int(t.id), {"sub": str(i)})))
	return {"title": "%s  ·  CARS" % String(t.name).to_upper(), "lines": ["Nose, then %s" % cars_words(t.cars)], "buttons": out, "back": {"view": "train", "id": int(t.id)}}


static func _car_card(t: Dictionary, i: int) -> Dictionary:
	if i < 0 or i >= t.load.size():
		return {}
	var c: Dictionary = t.load[i]
	var berth := String((t.pose as Dictionary).get("mag_berth", ""))
	var table: String = {"A1": "T1", "A2": "T2"}.get(berth, "") if int(t.at) >= 0 else ""
	var off := _b("To the Siding", "table %s" % table, "The transfer table takes this car off the train and puts it on the siding.", {"cmd": {"type": "maglev13_table", "building_id": int(t.at), "table": table, "car": i, "to": "siding"}, "then": {"view": "table", "id": int(t.at), "sub": table}}) \
		if table != "" else _b("To the Siding", "", "", {"why": "The train must stand on track A1 or A2 first."})
	return {"title": "%s  ·  CAR %d" % [String(t.name).to_upper(), i + 1], "lines": [car_name(c.type), "Holds %s" % CAR_HOLDS.get(String(c.type), "nothing"), "Aboard: " + _car_words(c), cap(train_words(t))], "buttons": [off,
		_b(String(t.name), short(train_words(t)), "The train's orders.", _go("train", int(t.id)))], "back": {"view": "cars", "id": int(t.id)}}


static func _make_card(w: SimWorld, T: Dictionary, st: Dictionary) -> Dictionary:
	var cars: Array = st.get("cars", [])
	var out: Array = []
	for type in CAR_ORDER:
		var c: Dictionary = C9.CARS[type]
		out.append(_b("Add %s" % c.name, HT.cost_text(c.cost), "%s: holds %s. %s." % [c.name, CAR_HOLDS[type], secs(int(c.ticks))], _with(st, {"cars": cars + [type]}) if cars.size() < C9.CARS_MAX else {"why": "A nose pulls at most six cars."}))
	var air: Array = cars.filter(func(c): return AIR_CARS.has(c))
	out.append(_b("Aircraft Car", car_name(air[0]) if not air.is_empty() else "one a train", "Cars for a Wyvern, two Basilisks, Furies or air ammunition.", _with(st, {"view": "aircar"}) if air.is_empty() and cars.size() < C9.CARS_MAX else {"why": "A nose pulls at most six cars." if air.is_empty() else "A train takes one aircraft car: only one bay has the crane."}))
	out.append(_b("Take Off Last", car_name(cars[-1]) if not cars.is_empty() else "", "Leaves the last car off.", _with(st, {"cars": cars.slice(0, -1)}) if not cars.is_empty() else {"why": "Only the nose is left."}))
	var mt := Mag.MagTrains13
	var price: Dictionary = mt._price(["mag_nose"] + mt._missing(T.pool.duplicate(), cars))
	var ticks: int = (["mag_nose"] + cars).reduce(func(n, c): return n + int(C9.CARS[c].ticks), 0)
	out.append(_b("Build Train", HT.cost_text(price), "Builds it in this terminal: %s. Spare cars that stand here are used first." % secs(ticks), {"cmd": {"type": "maglev13_train", "building_id": int(T.bunker), "cars": cars.duplicate()}, "then": {"view": "trains", "id": int(T.bunker)}, "icon": "us_" + C9.TERMINAL}))
	out.append(_b("Layouts", "save or load", "Keeps this make-up for another time, or takes a saved one.", _go("layouts", int(T.bunker), {"cars": cars.duplicate()})))
	return {"title": "NEW TRAIN  ·  nose + %s" % plural(cars.size(), "car"), "lines": [cap(cars_words(cars)) if not cars.is_empty() else "Add one to six cars.", "%s, %s" % [HT.cost_text_long(price), secs(ticks)]] + cars_hold(cars), "buttons": out, "back": {"view": "trains", "id": int(T.bunker)}}


static func cars_hold(cars: Array) -> Array:
	var seen: Array = []
	for c in cars:
		if not seen.has(c):
			seen.append(c)
	return seen.map(func(c): return "%s: %s" % [car_name(c), CAR_HOLDS[c]])


static func _aircar_card(T: Dictionary, st: Dictionary) -> Dictionary:
	var out: Array = AIR_CARS.map(func(type): return _b("Add %s" % car_name(type), HT.cost_text(C9.CARS[type].cost), "Holds %s." % CAR_HOLDS[type], _with(st, {"view": "make", "cars": st.get("cars", []) + [type]})))
	return {"title": "AIRCRAFT CAR  ·  %s" % T.name, "lines": ["One aircraft car a train: only bay 6 of track A1 has the crane."], "buttons": out, "back": st.merged({"view": "make"}, true)}


## A name for a make-up, made from its cars: "2 supply, 1 troop".
static func layout_name(cars: Array) -> String:
	var out: Array = []
	for type in CAR_ORDER + AIR_CARS:
		if cars.has(type):
			out.append("%d%s" % [cars.count(type), String(type).trim_prefix("mag_").replace("_", " ").replace("supply", "sup").replace("vehicle", "veh").replace("troop", "trp").replace("basilisk", "bas").replace("wyvern", "wyv").replace("furies", "fur").replace("air ammo", "ammo")])
	return " ".join(out).substr(0, 24)


static func _layouts_card(p: Dictionary, T: Dictionary, st: Dictionary) -> Dictionary:
	var cars: Array = st.get("cars", [])
	var drop := bool(st.get("drop", false))
	var id := int(T.bunker)
	var out: Array = []
	for l in p.layouts:
		if drop:
			out.append(_b("Delete %s" % l.name, cars_words(l.cars), "Forgets this layout.", {"cmd": {"type": "maglev13_layout", "building_id": id, "name": String(l.name), "drop": true}}))
		else:
			out.append(_b(String(l.name), short(cars_words(l.cars), 40), "Takes these cars for the new train.", _go("make", id, {"cars": (l.cars as Array).duplicate()})))
	out.append(_b("Save These Cars", layout_name(cars), "Keeps this make-up: %s." % cars_words(cars), {"key": "O"}.merged({"cmd": {"type": "maglev13_layout", "building_id": id, "name": layout_name(cars), "cars": cars.duplicate()}} if not cars.is_empty() else {"why": "Choose the cars of a new train first."})))
	out.append(_b("Stop Deleting" if drop else "Delete One", "", "Then press the layout.", {"key": "N"}.merged(_with(st, {"drop": not drop}) if not p.layouts.is_empty() else {"why": "You have saved no layout."})))
	return {"title": "LAYOUTS  ·  %d of %d" % [p.layouts.size(), C9.LAYOUTS_MAX], "lines": ["Press the one you want to delete."] if drop else ["Saved make-ups, for every terminal of yours."], "buttons": out, "back": {"view": "make", "id": id, "cars": cars} if not cars.is_empty() else {"view": "trains", "id": id}}


# ---------------------------------------------------------------- sending
## The load as the order takes it: only what was chosen.
static func load_of(st: Dictionary) -> Dictionary:
	var out := {}
	for part in ["goods", "vehicles", "squads", "crafts"]:
		if st.has(part) and not st[part].is_empty():
			out[part] = st[part].duplicate()
	return out


static func _to_of(p: Dictionary, st: Dictionary) -> int:
	var others: Array = p.terminals.filter(func(q): return int(q.bunker) != int(st.id))
	var to := int(st.get("to", -1))
	if others.any(func(q): return int(q.bunker) == to):
		return to
	return int(others[0].bunker) if others.size() == 1 else -1


static func _load_card(w: SimWorld, fid: int, p: Dictionary, T: Dictionary, st: Dictionary) -> Dictionary:
	var id := int(T.bunker)
	var to := _to_of(p, st)
	var load := load_of(st)
	var name: String = Mag._rail().name_of(w, to) if to >= 0 else "nobody yet"
	var n := func(key: String) -> int: return (st.get(key, []) as Array).size()
	var lines: Array = ["From %s to %s" % [T.name, name], "Load: " + _load_words(w, fid, id, st)]
	var send := _b("Send", "", "", {"why": "Choose where it goes first."})
	var buy: Array = []
	if to >= 0:
		var cmd := {"type": "maglev13_send", "building_id": id, "to": to, "load": load}
		send = _b("Send", "to %s" % name, "The nearest free train with the right cars takes it.", {"cmd": cmd, "then": {"view": "trains", "id": id}, "icon": "us_" + C9.TERMINAL})
		var plan: Dictionary = Mag.MagTrains13.plan(w, fid, id, to, load) if not load.is_empty() else {"error": "Choose something to send."}
		if String(plan.error) == "":
			lines.append("%s takes it, about %s on the way" % [w.sys_state.rail13.trains[int(plan.train)].name, secs(int(plan.ticks))])
			if not (plan.buy as Array).is_empty():
				lines.append("New cars: %s, %s" % [cars_words(plan.buy), HT.cost_text_long(Mag.MagTrains13._price(plan.buy))])
		else:
			lines.append(String(plan.error))
			var more: Dictionary = Mag.MagTrains13.plan(w, fid, id, to, load, {"cars": plan.want}) if not (plan.get("want", []) as Array).is_empty() else {}
			if not more.is_empty():
				var cost: String = HT.cost_text_long(Mag.MagTrains13._price(more.buy)) if String(more.error) == "" else ""
				if cost != "":
					lines.append("New cars: %s, %s" % [cars_words(more.buy), cost])
				buy.append(_b("Buy Cars and Send", "to %s" % name, "A free train that stands here gets these cars: %s. The cars it has now stay here as spare cars.\n%s" % [cars_words(plan.want), cost],
					{"cmd": cmd.merged({"cars": plan.want}), "then": {"view": "trains", "id": id}, "key": "B", "icon": "us_" + C9.TERMINAL} if cost != "" else {"why": String(more.error)}))
	else:
		lines.append("You have no other maglev terminal." if p.terminals.size() < 2 else "Choose where it goes first.")
	return {"title": "SEND A TRAIN  ·  from %s" % T.name, "lines": lines, "buttons": [
		_b("To: %s" % (name if to >= 0 else "?"), "choose", "The terminal the load goes to.", _with(st, {"view": "to"})),
		_b("Goods", goods_words(st.get("goods", {})) if not st.get("goods", {}).is_empty() else "none", "Packed goods, fuel, water, ore.", _with(st, {"view": "goods", "page": 0})),
		_b("Vehicles", "%d chosen" % n.call("vehicles"), "Vehicles that stand in this bunker. " + FIT, _with(st, {"view": "vehicles", "page": 0})),
		_b("Soldiers", "%d chosen" % n.call("squads"), "Soldiers who rest in this bunker.", _with(st, {"view": "squads", "page": 0})),
		_b("Aircraft", "%d chosen" % n.call("crafts"), "Wyverns and Basilisks. Both terminals need the air transfer hangar.", _with(st, {"view": "crafts", "page": 0})),
		_b("Empty the List", "choose anew", "Takes everything off the list.", _with(st, {"goods": {}, "vehicles": [], "squads": [], "crafts": []}) if not load.is_empty() else {"why": "Nothing is on the list."}),
		send] + buy, "back": {"view": "terminal", "id": id}}


static func _load_words(w: SimWorld, fid: int, id: int, st: Dictionary) -> String:
	var out: Array = []
	if not st.get("goods", {}).is_empty():
		out.append(goods_words(st.goods))
	var names: Array = _vehicles(w, id).filter(func(u): return (st.get("vehicles", []) as Array).has(int(u.id))).map(unit_name)
	if not names.is_empty():
		out.append(", ".join(names))
	if not (st.get("squads", []) as Array).is_empty():
		out.append(plural(st.squads.size(), "soldier"))
	var flies: Array = _crafts(w, fid, id).filter(func(c): return (st.get("crafts", []) as Array).has(int(c.id))).map(func(c): return "%s %d" % [c.name, int(c.place) + 1])
	if not flies.is_empty():
		out.append(", ".join(flies))
	return ", ".join(out) if not out.is_empty() else "nothing yet"


static func _to_card(w: SimWorld, p: Dictionary, T: Dictionary, st: Dictionary) -> Dictionary:
	var out: Array = []
	for q in p.terminals:
		if int(q.bunker) != int(T.bunker):
			var why := String(q.reason) if String(q.reason) != "" else String(Mag.MagTrains13.way_error(w, int(T.bunker), int(q.bunker)))
			out.append(_b(String(q.name), "way open", "Send it there.%s" % ("\n" + why if why != "" else ""), _with(st, {"view": "load", "to": int(q.bunker)}).merged({"sub": short(why, 40)} if why != "" else {}, true)))
	return {"title": "WHERE TO  ·  from %s" % T.name, "lines": ["Choose the terminal."] if not out.is_empty() else ["You have no other maglev terminal: build one at the other end of a lined link."], "buttons": paged(out, st), "back": st.merged({"view": "load"}, true)}


static func _goods_card(w: SimWorld, fid: int, T: Dictionary, st: Dictionary) -> Dictionary:
	var e: Dictionary = w.entities[int(T.bunker)]
	var S := SimWorld.Network13.Stock13
	var out: Array = []
	for key in S.keys_of(w, fid):
		var have: int = S.stock_of(w, e, key)
		var n := int(st.get("goods", {}).get(key, 0))
		out.append(_b(cap(FreightPage13.key_words(key)), "%d on the list" % n if n > 0 else "in store" if have > 0 else "none in store", "In store here: %d. It rides in a %s." % [have, car_name(Mag.MagTrains13._car_for(key)[0]).to_lower()],
			_with(st, {"view": "amount", "key": key}) if have > 0 or n > 0 else {"why": "None is stored here."}))
	return {"title": "GOODS  ·  %s" % T.name, "lines": ["In store: " + goods_words(_stored(w, fid, e))], "buttons": paged(out, st), "back": st.merged({"view": "load"}, true)}


static func _stored(w: SimWorld, fid: int, e: Dictionary) -> Dictionary:
	var out := {}
	for key in SimWorld.Network13.Stock13.keys_of(w, fid):
		var n: int = SimWorld.Network13.Stock13.stock_of(w, e, key)
		if n > 0:
			out[key] = n
	return out


static func _amount_card(w: SimWorld, T: Dictionary, st: Dictionary) -> Dictionary:
	var key := String(st.get("key", "ore"))
	var have: int = SimWorld.Network13.Stock13.stock_of(w, w.entities[int(T.bunker)], key)
	var goods: Dictionary = st.get("goods", {})
	var n := int(goods.get(key, 0))
	var words := FreightPage13.key_words(key)
	var full: int = mini(have, C9.CARS_MAX * int(C9.CARS[Mag.MagTrains13._car_for(key)[0]].goods))
	var put := func(m: int) -> Dictionary:
		var g := goods.duplicate()
		g.erase(key)
		if m > 0:
			g[key] = m
		return _with(st, {"goods": g})
	var out: Array = []
	for step in [-100, -25, 25, 100]:
		var m := clampi(n + step, 0, full)
		out.append(_b("%s%d" % ["+" if step > 0 else "-", absi(step)], "", "%d %s." % [m, words], put.call(m) if m != n else {"why": "Nothing is on the list." if step < 0 else "That is all: what is stored here, or six full cars."}))
	out.append(_b("As Much as Fits", "", "Everything stored here, at most six full cars.", put.call(full) if n != full else {"why": "That is all: what is stored here, or six full cars."}))
	out.append(_b("None", "", "Takes it off the list.", put.call(0) if n > 0 else {"why": "Nothing is on the list."}))
	return {"title": "%s  ·  %d on the list" % [words.to_upper(), n], "lines": ["In store here: %d" % have, "On the list: %d" % n], "buttons": out, "back": st.merged({"view": "goods"}, true)}


static func _vehicles(w: SimWorld, id: int) -> Array:
	var e: Dictionary = w.entities.get(id, {})
	return Floor11.bunker_units(e).filter(func(u): return Floor11.is_vehicle(e, u) and not Floor11.floor_of(e, u).is_empty()) if not e.is_empty() else []


static func _crafts(w: SimWorld, fid: int, id: int) -> Array:
	return SimWorld.Network13.AirWing13.list(w, fid).filter(func(c): return int(c.building_id) == id and not bool(c.outside)) if SimWorld.Network13.AirWing13.on(w) else []


## What rides: a press puts one on the list or takes it off.
static func _riders_card(w: SimWorld, fid: int, T: Dictionary, st: Dictionary, sel: Array) -> Dictionary:
	var id := int(T.bunker)
	var e: Dictionary = w.entities[id]
	var part := String(st.view)
	var picked: Array = st.get(part, [])
	var out: Array = []
	var lines: Array = []
	var turn := func(ids: Array) -> Dictionary:   # all of them on, or off when all are on
		var next := picked.filter(func(i): return not ids.has(i))
		if next.size() + ids.size() != picked.size():
			next.append_array(ids)
		return _with(st, {part: next})
	if part == "vehicles":
		var all := _vehicles(w, id)
		var marked: Array = all.filter(func(u): return sel.has(int(u.id))).map(func(u): return int(u.id))
		if not marked.is_empty():
			out.append(_b("The Selected Ones", plural(marked.size(), "vehicle"), "The vehicles you selected on the floors.", turn.call(marked)))
		for u in all:
			var why := String(Mag.MagTrains13.vehicle_error(w, e, u))
			var name := unit_name(u)
			out.append(_b(name, "on the list" if picked.has(int(u.id)) else "B%d" % (Floor11.floor_index(e, int(Floor11.floor_of(e, u).id)) + 1), "Puts it on the list, or takes it off." if why == "" else why, turn.call([int(u.id)]) if why == "" or picked.has(int(u.id)) else {"why": why}))
		lines = [FIT] if not all.is_empty() else ["No vehicle stands in this bunker."]
	elif part == "squads":
		var by := {}
		for u in U.bunked_infantry(e):
			if not u.has("force13"):
				var f := int(U.infantry_floor(e, u))
				if not by.has(f):
					by[f] = []
				by[f].append(int(u.id))
		var marked: Array = []
		var everyone: Array = []
		for f in by:
			marked.append_array(by[f].filter(func(i): return sel.has(i)))
			everyone.append_array(by[f])
		if not marked.is_empty():
			out.append(_b("The Selected Ones", plural(marked.size(), "soldier"), "The soldiers you selected on the floors.", turn.call(marked)))
		if not everyone.is_empty():
			out.append(_b("Everyone", plural(everyone.size(), "soldier"), "All soldiers who rest in this bunker.", turn.call(everyone)))
		for f in Mag.sorted(by):
			var on_list: int = by[f].filter(func(i): return picked.has(i)).size()
			out.append(_b("From B%d" % (Floor11.floor_index(e, int(f)) + 1), "%d of %d" % [on_list, by[f].size()], "The soldiers of this floor: on the list, or off it.", turn.call(by[f])))
		lines = ["A troop car takes 48 soldiers.", "On the list: %d" % picked.size()] if not everyone.is_empty() else ["No soldiers rest in this bunker."]
	else:
		for c in _crafts(w, fid, id):
			var why := String(Mag.MagModules13.load_error(w, fid, id, int(st.get("to", id)), [int(c.id)], [])) if int(st.get("to", -1)) >= 0 else ""
			out.append(_b("%s %d" % [c.name, int(c.place) + 1], "on the list" if picked.has(int(c.id)) else String(c.state), "Puts it on the list, or takes it off.", {"icon": String(c.unit)}.merged(turn.call([int(c.id)]) if why == "" or picked.has(int(c.id)) else {"why": why})))
		lines = ["One car takes one Wyvern or two Basilisks. One aircraft car a train."] if not out.is_empty() else ["No aircraft stands in this bunker."]
	return {"title": "%s  ·  %d on the list" % [{"vehicles": "VEHICLES", "squads": "SOLDIERS", "crafts": "AIRCRAFT"}[part], picked.size()], "lines": lines, "buttons": paged(out, st), "back": st.merged({"view": "load"}, true)}


# ---------------------------------------------------------------- the hall
static func _live(w: SimWorld, id: int) -> Dictionary:
	return Mag.terminal(w, id)


static func _yard(w: SimWorld, id: int) -> Dictionary:
	return Mag.Yard13.machines(w, _live(w, id))


static func bay_name(id: String) -> String:
	return "Bay %d" % (int(id.get_slice(":", 1)) + 1)


static func bay_words(b: Dictionary) -> String:
	if int(b.train) >= 0 and String(b.what) != "":
		return "%s %s" % ["loading" if String(b.dir) == "in" else "unloading", WHAT.get(String(b.what), b.what)]
	return "open" if bool(b.open) else "shut"


static func _bay_button(id: int, b: Dictionary, title := "") -> Dictionary:
	var shut := bool(b.open)
	return _b(title if title != "" else "%s  ·  %s" % [bay_name(b.id), MaglevFloor13.name_of(b.id).get_slice("  ·  ", 1)], bay_words(b), "%s it. %s%s" % ["Shut" if shut else "Open", "No car is served at a shut bay.", "\n" + String(b.note) if String(b.note) != "" else ""],
		{"cmd": {"type": "maglev13_bay", "building_id": id, "bay": String(b.id), "open": not shut}})


static func _hall_card(w: SimWorld, T: Dictionary, st: Dictionary) -> Dictionary:
	var id := int(T.bunker)
	var track := String(st.get("sub", "A1")) if String(st.get("sub", "A1")) in ["A1", "A2"] else "A1"
	var other := "A2" if track == "A1" else "A1"
	var table := "T1" if track == "A1" else "T2"
	var M := _yard(w, id)
	var out: Array = M.bays.filter(func(b): return String(b.id).begins_with(track)).map(func(b): return _bay_button(id, b))
	out.append(_b("Track %s" % other, "its six bays", "The bays of the other track.", _with(st, {"sub": other})))
	out.append(_b("Table %s" % table, "at rest" if String(_find_s(M.tables, table).get("st", "idle")) == "idle" else "working", "Takes cars off this track's train to siding %s, and back." % ("H1" if table == "T1" else "H2"), _go("table", id, {"sub": table})))
	out.append(_b("In the Hall", "%d moving" % _live(w, id).actors.size(), "Every vehicle and squad in the hall, and what it waits for.", _go("who", id)))
	out.append(_b("Terminal Lift", _lift_word(M), "The lift from the hall straight up to the surface.", _go("lift", id)))
	out.append(_b("Look Around", "places", "Moves the view to a place of the terminal.", _go("places", id).merged({"key": "N"})))
	var lines: Array = ["Press a bay to open or shut it: at a shut bay no car is served."]
	for b in M.bays:
		if String(b.reason) != "":
			lines.append("Track %s, %s: %s" % [String(b.id).get_slice(":", 0), bay_name(b.id).to_lower(), b.reason])
	if String(M.note) != "":
		lines.append(String(M.note))
	return {"title": "TRACK %s  ·  %s" % [track, T.name], "lines": lines.slice(0, 6), "buttons": out, "back": {"view": "terminal", "id": id}}


static func _find_s(all: Array, id: String) -> Dictionary:
	for r in all:
		if String(r.id) == id:
			return r
	return {}


static func _bay_card(w: SimWorld, p: Dictionary, T: Dictionary, bay: String) -> Dictionary:
	var id := int(T.bunker)
	var b := _find_s(_yard(w, id).bays, bay)
	if b.is_empty():
		return {}
	var track := bay.get_slice(":", 0)
	var lines: Array = [cap(MaglevFloor13.name_of(bay).get_slice("  ·  ", 1)) + ("" if bool(b.open) else ": shut, no car is served")]
	var t := _find(p.trains, "id", int(b.train))
	if String(b.what) != "":
		lines.append("%s%s: %d of %d" % [cap(bay_words(b)), " of " + t.name if not t.is_empty() else "", int(b.done), int(b.n)])
	else:
		lines.append("No car stands here to be served.")
	for why in [b.reason, b.note]:
		if String(why) != "":
			lines.append(String(why))
	var out: Array = [_bay_button(id, b, "Shut the Bay" if bool(b.open) else "Open the Bay")]
	var here := _find(p.trains, "id", int(T.berths[track]))
	if not here.is_empty():
		out.append(_train_row(here))
		var i := int(bay.get_slice(":", 1))
		if int(here.at) == id and i < here.load.size():
			out.append(_b("Car %d" % (i + 1), short(_car_words(here.load[i])), "The car at this bay.", _go("car", int(here.id), {"sub": str(i)})))
	out.append(_b("Track %s" % track, "all six bays", "The six bays of this track.", _go("hall", id, {"sub": track})))
	return {"title": "%s  ·  TRACK %s" % [bay_name(bay).to_upper(), track], "lines": lines, "buttons": out, "back": {"view": "hall", "id": id, "sub": track}}


static func _table_card(w: SimWorld, p: Dictionary, T: Dictionary, st: Dictionary) -> Dictionary:
	var id := int(T.bunker)
	var table := "T2" if String(st.get("sub", "T1")) == "T2" else "T1"
	var track := "A1" if table == "T1" else "A2"
	var side := "H1" if table == "T1" else "H2"
	var m := _find_s(_yard(w, id).tables, table)
	var parked: Array = _live(w, id).siding[side].map(func(c): return String(c.type))
	var t := _find(p.trains, "id", int(T.berths[track]))
	var lines: Array = [{"idle": "At rest", "to_siding": "Moves a car to the siding", "fetch": "Goes to the siding for a car", "to_track": "Moves a car to the track", "back": "Goes back to its place"}.get(String(m.st), "Working")]
	lines.append("Track %s: %s" % [track, "free" if int(T.berths[track]) < 0 else t.get("name", "taken")])
	lines.append("Siding %s: %s" % [side, "empty" if parked.is_empty() else cars_words(parked)])
	var out: Array = []
	var cmd := {"type": "maglev13_table", "building_id": id, "table": table}
	for i in (t.load.size() if not t.is_empty() and int(t.at) == id else 0):
		out.append(_b("Car %d to Siding" % (i + 1), car_name(t.load[i].type), "Takes this car off %s." % t.name, {"cmd": cmd.merged({"car": i, "to": "siding"})}))
	for i in parked.size():
		out.append(_b("Siding %d to Track" % (i + 1), car_name(parked[i]), "Puts this car on the end of the train, or on the empty track, where it joins the spare cars.", {"cmd": cmd.merged({"car": i, "to": "track"})}))
	if out.is_empty():
		out.append(_b("Move a Car", "", "", {"why": "No car stands on this track or its siding."}))
	out.append(_b("Show", "table %s" % table, "Moves the view to it.", {"show": [id, table], "key": "N"}))
	return {"title": "TRANSFER TABLE %s  ·  %s" % [table, T.name], "lines": lines, "buttons": out, "back": {"view": "hall", "id": id, "sub": track}}


static func _switch(id: int, part: String, on_now: bool, what: String) -> Dictionary:
	return _b("Switch %s" % ("Off" if on_now else "On"), "is on" if on_now else "is off", what, {"cmd": {"type": "maglev13_on", "building_id": id, "part": part, "on": not on_now}})


static func _lift_card(w: SimWorld, T: Dictionary) -> Dictionary:
	var id := int(T.bunker)
	var L: Dictionary = _yard(w, id).lift
	var lines: Array = [cap(_lift_word({"lift": L}))]
	if String(L.why) != "":
		lines.append(String(L.why))
	for x in Mag.Yard13.rows(w, _live(w, id)):
		if int(x.id) == int(L.load) or Mag.Yard13.LIFT in [String(x.place), String(x.goal)]:
			lines.append("%s: %s" % [_actor_name(x), String(x.wait) if String(x.wait) != "" else "going up" if int(x.id) == int(L.load) else "on its way to it"])
	lines.append("A vehicle that gets off a train and finds no free bay rides up here to the surface.")
	return {"title": "TERMINAL LIFT  ·  %s" % T.name, "lines": lines, "buttons": [_switch(id, "lift", bool(L.on), "Switched off, vehicles without a bay wait in the hall."), _b("Show", "in the hall", "Moves the view to it.", {"show": [id, "terminal_lift"]}),
		_b("In the Hall", "%d moving" % _live(w, id).actors.size(), "Every vehicle and squad in the hall.", _go("who", id))], "back": {"view": "terminal", "id": id}}


static func _actor_name(x: Dictionary) -> String:
	var def := String(x.def) if String(x.def) != "" else String(x.get("ride_def", ""))
	return plural(int(x.count), "soldier") if String(x.kind) == "squad" else String(Content.unit(def).get("name", "Cart")) if def != "" else "Cart"


static func _who_card(w: SimWorld, T: Dictionary, st: Dictionary) -> Dictionary:
	var id := int(T.bunker)
	var all: Array = Mag.Yard13.rows(w, _live(w, id))
	var out: Array = all.map(func(x): return _b(_actor_name(x), short(String(x.wait)) if String(x.wait) != "" else "on its way", "Moves the view to it.%s" % ("\n" + x.wait if String(x.wait) != "" else ""), {"show": [id, [float(x.at[0]) * 0.004, float(x.at[1]) * 0.004]]}))
	var lines: Array = all.filter(func(x): return String(x.wait) != "").map(func(x): return "%s: %s" % [_actor_name(x), x.wait])
	return {"title": "IN THE HALL  ·  %d" % all.size(), "lines": lines.slice(0, 6) if not all.is_empty() else ["Nobody drives or walks in the hall now."], "buttons": paged(out, st), "back": {"view": "terminal", "id": id}}


static func _throat_card(w: SimWorld, p: Dictionary, T: Dictionary) -> Dictionary:
	var id := int(T.bunker)
	var lines: Array = []
	for side in ["W", "E"]:
		var h: Dictionary = T.throats[side]
		lines.append("%s throat: %s" % ["West" if side == "W" else "East", String(h.reason) if String(h.reason) != "" else "whole" if int(h.hp) >= int(h.max_hp) else "damaged, %d%%" % (int(h.hp) * 100 / int(h.max_hp))])
	lines.append("Two switches in each throat lead a train to A1, A2 or the bypass. Crews mend it by themselves.")
	var out: Array = []
	for k in p.tracks:
		if String(k.kind) == "maglev" and id in [int(k.a), int(k.b)]:
			out.append(_track_row(k))
			lines.append("%s: by the %s throat" % [link_words(k), "west" if Mag.throat(w.sys_state.rail13.tracks[int(k.link_id)], id) == "W" else "east"])
	return {"title": "THROATS  ·  %s" % T.name, "lines": lines, "buttons": paged(out, {"view": "throat", "id": id}) if not out.is_empty() else [_tracks_button(id)], "back": {"view": "terminal", "id": id}}


static func _places_card(T: Dictionary) -> Dictionary:
	var id := int(T.bunker)
	var strip: bool = T.modules.any(func(m): return String(m.module) == "heavy" and bool(m.built))
	return {"title": "LOOK AROUND  ·  %s" % T.name, "lines": ["Or click the small map, or use the arrow keys."], "buttons": MaglevFloor13.JUMPS.map(func(j): return _b(String(j[1]), "", "Moves the view there.", {"show": [id, [j[3].x, j[3].y, j[2]]]} if strip or j[2] != "heavy" else {"why": "The heavy strip is not built yet."})), "back": {"view": "hall", "id": id, "sub": "A1"}}


static func _place_card(T: Dictionary, sub: String) -> Dictionary:
	var id := int(T.bunker)
	var words: String = "Trains that do not stop here run through on this track." if sub == "BY" else PLACES.get(sub, RAMP)
	return {"title": "%s  ·  %s" % [MaglevFloor13.name_of(sub).to_upper(), T.name], "lines": [words], "buttons": [_b("In the Hall", "who is moving", "Every vehicle and squad in the hall.", _go("who", id)), _b("Hall and Bays", "", "The bays of both tracks.", _go("hall", id, {"sub": "A1"}))], "back": {"view": "terminal", "id": id}}


# ---------------------------------------------------------------- modules
static func module_words(m: Dictionary) -> String:
	if int(m.left) > 0:
		return String(m.pause) if String(m.pause) != "" else "being built, %d%%" % (100 - int(m.left) * 100 / maxi(1, int(m.ticks)))
	if not bool(m.built):
		return "not built"
	for why in [m.error, m.why]:
		if String(why) != "":
			return String(why)
	return "working"


static func _modules_card(T: Dictionary) -> Dictionary:
	var id := int(T.bunker)
	var out: Array = T.modules.map(func(m): return _b(String(m.name), short("being built" if int(m.left) > 0 and String(m.pause) == "" else module_words(m)), "%s\n%s" % [MODULE_DOES[m.module], cap(module_words(m))], _go("module", id, {"sub": String(m.module)})))
	return {"title": "MODULES  ·  %s" % T.name, "lines": T.modules.map(func(m): return "%s: %s" % [m.name, module_words(m)]) if not out.is_empty() else [Mag.MagModules13.NOT_YOURS], "buttons": out, "back": {"view": "terminal", "id": id}}


static func _module_card(w: SimWorld, fid: int, T: Dictionary, st: Dictionary, sel: Array) -> Dictionary:
	var id := int(T.bunker)
	var key := String(st.get("sub", ""))
	var m := {}
	for r in T.modules:
		if String(r.module) == key:
			m = r
	if m.is_empty():
		return {}
	var lines: Array = [cap(module_words(m))]
	var out: Array = []
	var cmd := {"type": "maglev13_module", "building_id": id, "module": key}
	var card_ := {"title": "%s  ·  %s" % [String(m.name).to_upper(), T.name], "lines": lines, "buttons": out, "back": {"view": "modules", "id": id}}
	if int(m.left) > 0:
		lines.append("%s to go" % secs(int(m.left)))
		out.append(_sure(st, "cancel", "Stop Building", "part comes back", "Stops the work. The part of the price that is not used yet comes back.", cmd.merged({"cancel": true})))
	elif not bool(m.built):
		lines.append("%s, %s, %d power" % [HT.cost_text_long(m.cost), secs(int(m.ticks)), int(m.power)])
		out.append(_b("Build %s" % m.name, HT.cost_text(m.cost), "%s %s, %d power a second." % [MODULE_DOES[key], secs(int(m.ticks)), int(m.power)], {"cmd": cmd}))
	lines.append(MODULE_DOES[key])
	if bool(m.built):
		card_.hp = [int(m.hp), int(m.max_hp)]
		out.append(_switch(id, key, bool(m.on), "Switched off it draws no power and does nothing. Repairs still go on."))
		match key:
			"storage": _storage_part(w, id, m, lines, out, st)
			"weapons":
				lines.append(String(m.note) if String(m.note) != "" else "Rounds in its rack: %d" % int(m.rounds))
			"air": _air_part(id, m, lines, out)
			"service":
				for b in m.bays:
					lines.append("%s bay: %s" % [cap(b.does), "free" if int(b.unit_id) < 0 else "at work"])
				out.append(_b("Service a Vehicle", "choose it", "It drives to the service point, is repaired and refuelled, and goes back to a bay.", _go("pick", id, {"sub": "service"})))
			"heavy": _heavy_part(w, fid, id, m, lines, out, st, sel)
	out.append(_b("Show", "in the terminal", "Moves the view to it.", {"show": [id, "heavy_lift" if key == "heavy" else key], "key": "N"} if key != "heavy" or bool(m.built) else {"key": "N", "why": "The heavy strip is not built yet."}))
	return card_


static func _storage_part(w: SimWorld, id: int, m: Dictionary, lines: Array, out: Array, st: Dictionary) -> void:
	lines.insert(1, "Cells: %d of %d free  ·  pallet racks hold %d more goods" % [int(m.free), int(m.cells), int(m.high_bay)])
	if String(m.crane.st) != "idle" and String(m.crane.def) != "":
		lines.insert(2, "The stacker is moving a %s" % Content.unit(String(m.crane.def)).get("name", m.crane.def))
	out.append(_b("Store a Vehicle", "choose it", "It drives to the module and the stacker puts it into a cell.", _go("pick", id, {"sub": "storage"})))
	var stored: Array = m.stored.map(func(s): return _b("Bring Out %s" % s.name, "on its way" if (m.want as Array).has(int(s.unit_id)) else "cell %d" % (int(s.cell) + 1), "The stacker brings it down and it drives to a free bay.", {"cmd": {"type": "maglev13_module", "building_id": id, "module": "storage", "act": "out", "unit_id": int(s.unit_id)}}))
	out.append_array(paged(stored, st, 5))


static func _air_part(id: int, m: Dictionary, lines: Array, out: Array) -> void:
	const PH := {"hangar": "in its hangar", "down": "coming down the small tube", "wings_off": "its wings come off", "cart": "on the cart", "crane": "on the crane", "car": "in the car", "wings_on": "its wings go on", "stall": "ready in a stall", "up": "going up the small tube"}
	lines.insert(1, "Aircraft here: %d" % m.crafts.size())
	for c in m.crafts.slice(0, 6):
		var words: String = String(c.why) if String(c.why) != "" else PH.get(String(c.phase), c.phase)
		lines.append("%s: %s" % [c.name, words])
		out.append(_b("Launch %s" % c.name, short(words), "Shoots it up the small launch tube.", {"cmd": {"type": "maglev13_module", "building_id": id, "module": "air", "act": "launch", "unit_id": int(c.id)}}))
	out.append(_b("Send Aircraft", "by train", "Puts aircraft of this bunker on a train.", _go("load", id)))


## The machines of the heavy strip, what is below, what is called, and the choice of an Anvil or a Juggernaut above.
static func _heavy_part(w: SimWorld, fid: int, id: int, m: Dictionary, lines: Array, out: Array, st: Dictionary, sel: Array) -> void:
	const NAMES := {"trough": "Heavy track", "gantry": "Gantry", "spmt": "Transporter", "lift": "Heavy lift", "tube": "Big launch tube"}
	const DOES := {"idle": "at rest", "": "at rest", "below": "below", "surface": "at the surface", "moving": "moving"}
	var rest: Array = []
	for x in m.machines:
		if int(x.unit_id) < 0 and (String(x.why) == "" and String(x.st) in ["", "idle"] or String(x.why) != "" and String(x.why) == String(m.error)):
			rest.append(String(NAMES[x.machine]).to_lower())   # one line for all that stand still for the reason above, or have nothing to do
			continue
		var words: String = String(x.why) if String(x.why) != "" else "%s%s" % [x.name + ", " if int(x.unit_id) >= 0 else "", DOES.get(String(x.st), String(x.st).replace("_", " "))]
		lines.append("%s: %s%s" % [NAMES[x.machine], words, ", " + secs(int(x.total) - int(x.t)) if int(x.t) > 0 and int(x.total) > int(x.t) else ""])
		if int(x.unit_id) >= 0:
			out.append(_b(String(x.name), "below: %s" % NAMES[x.machine].to_lower(), "Its orders on the heavy strip.", _go("ship", id, {"unit": int(x.unit_id)})))
	if not rest.is_empty():
		lines.append("At rest: " + ", ".join(rest))
	for c in m.coming:
		lines.append("%s is called: %s" % [c.name, String(c.why) if String(c.why) != "" else "on its way"])
	var above := heavies(w, fid)
	above.sort_custom(func(a, b): return int(sel.has(int(a.id))) > int(sel.has(int(b.id))) or (sel.has(int(a.id)) == sel.has(int(b.id)) and int(a.id) < int(b.id)))
	var list: Array = above.map(func(u): return _b(unit_name(u), "above ground", "Call it below, or see what stops it.", _go("ship", id, {"unit": int(u.id)})))
	out.append_array(paged(list, st, 4))
	if list.is_empty() and out.size() < 2:
		out.append(_b("Go Below", "", "", {"why": "You have no Anvil and no Juggernaut that stands in the open."}))


static func heavies(w: SimWorld, fid: int) -> Array:
	return w.units_of(fid).filter(func(u): return u.has("anvil13") or u.has("jugg13"))


static func _ship_card(w: SimWorld, fid: int, T: Dictionary, st: Dictionary) -> Dictionary:
	var id := int(T.bunker)
	var unit := int(st.get("unit", -1))
	var name := ""
	var lines: Array = []
	var below := false
	for m in T.modules:
		for x in m.get("machines", []):
			if int(x.unit_id) == unit:
				below = true
				name = String(x.name)
				lines = ["Below, on the %s" % {"spmt": "transporter", "tube": "way into the big launch tube", "lift": "heavy lift", "gantry": "gantry", "trough": "heavy track"}[x.machine], "HP %d / %d%s" % [int(x.hp), int(x.max_hp), "  ·  %d aboard" % int(x.riders) if int(x.riders) > 0 else ""]]
				for why in [x.why, x.get("note", "")]:
					if String(why) != "":
						lines.append(String(why))
		for c in m.get("coming", []):
			if int(c.unit_id) == unit:
				lines.append("Called below: %s" % (String(c.why) if String(c.why) != "" else "on its way"))
	if name == "":
		var u: Dictionary = w.entities.get(unit, {})
		if u.is_empty() or int(u.owner) != fid:
			return {}
		name = unit_name(u)
		if lines.is_empty():
			lines.append("Above ground")
	var o := func(act: String) -> Dictionary: return {"cmd": {"type": "maglev13_heavy", "building_id": id, "act": act, "unit_id": unit}}
	return {"title": "%s  ·  HEAVY STRIP" % name.to_upper(), "lines": lines, "buttons": [
		_b("Come Up" if below else "Go Below", "Juggernaut: lift; Anvil: tube" if below else "to the heavy strip", "The Juggernaut uses the heavy lift. The Anvil lands on the launch pad, comes in on the heavy track and leaves by the big tube.", o.call("auto")),
		_b("Onto Transporter", "clears the lift", "Moves a Juggernaut from the lift deck onto the transporter, so that a second one can use the lift.", o.call("spmt")),
		_b("Call It Off", "it stays", "Ends the order that it has here.", o.call("stay"))], "back": {"view": "module", "id": id, "sub": "heavy"}}


## Which vehicle goes into storage or to the service point.
static func _pick_card(w: SimWorld, T: Dictionary, st: Dictionary, sel: Array) -> Dictionary:
	var id := int(T.bunker)
	var store := String(st.get("sub", "")) == "storage"
	var all := _vehicles(w, id)
	all.sort_custom(func(a, b): return int(sel.has(int(a.id))) > int(sel.has(int(b.id))) or (sel.has(int(a.id)) == sel.has(int(b.id)) and int(a.id) < int(b.id)))
	var e: Dictionary = w.entities[id]
	var out: Array = all.map(func(u):
		var cmd := {"type": "maglev13_module", "building_id": id, "module": "storage", "act": "in", "unit_id": int(u.id)} if store else {"type": "maglev13_service", "building_id": id, "unit_id": int(u.id)}
		return _b(unit_name(u), "B%d, %s" % [Floor11.floor_index(e, int(Floor11.floor_of(e, u).id)) + 1, "damaged" if float(u.hp) < float(u.max_hp) else "whole"], "Sends it to the %s." % ("storage module" if store else "service point"), {"cmd": cmd}))
	return {"title": "%s  ·  %s" % ["STORE A VEHICLE" if store else "SERVICE A VEHICLE", T.name], "lines": ["Choose the vehicle."] if not all.is_empty() else ["No vehicle stands in this bunker."], "buttons": paged(out, st), "back": {"view": "module", "id": id, "sub": "storage" if store else "service"}}


# ---------------------------------------------------------------- people and standing orders
static func _evac_card(w: SimWorld, fid: int, p: Dictionary, T: Dictionary, st: Dictionary) -> Dictionary:
	var id := int(T.bunker)
	var out := {"title": "EVACUATE  ·  %s" % T.name, "lines": [], "buttons": [], "back": {"view": "terminal", "id": id}}
	var P := SimWorld.People13
	if not SimWorld.Life13.on(w) or P.record(w, id).is_empty():
		out.lines = ["Nobody lives in this bunker."]
		out.buttons = [_b("Start", "", "", {"why": "Nobody lives in this bunker."})]
		return out
	var job: Dictionary = SimWorld.Evac13.page(w, fid, id)
	if not job.is_empty():
		out.lines = ["To %s: %s to go, %s there" % [job.to_name, plural(int(job.left), "resident"), int(job.moved)]]
		if int(job.get("aboard", 0)) > 0:
			out.lines.append("In trains now: %d" % int(job.aboard))
		for why in [job.reason, job.effect]:
			if String(why) != "":
				out.lines.append(String(why))
		out.buttons = [_b("Stop", "who left goes on", "Ends the evacuation. Whoever sits in a train still arrives.", {"cmd": {"type": "evac13_stop", "from": id}})]
		return out
	var others: Array = p.terminals.filter(func(q): return int(q.bunker) != id)
	var to := _to_of(p, st)
	if to < 0 and not others.is_empty():
		to = int(others[0].bunker)
	var total: int = Xeno.place_total(P.record(w, id))
	var n := int(st.get("n", 0))
	out.lines = ["Residents here: %d" % total, "The train goes before all others. No free train: they walk meanwhile."]
	if to < 0:
		out.buttons = [_b("Start", "", "", {"why": "You have no other maglev terminal."})]
		return out
	var next := int(others[(others.map(func(q): return int(q.bunker)).find(to) + 1) % others.size()].bunker)
	out.buttons = [_b("To: %s" % Mag._rail().name_of(w, to), "press to change", "Where they go.", _with(st, {"to": next}) if others.size() > 1 else {"why": "It is the only other terminal."}),
		_b("How Many: %s" % ("all" if n <= 0 else str(n)), "press to change", "All, or a part of them.", _with(st, {"n": {0: 72, 72: 144}.get(n, 0)})),
		_b("Start", "by train", "They walk to the platform and board the troop cars.", {"cmd": {"type": "evac13_start", "from": id, "to": to, "count": "all" if n <= 0 else n, "by": "maglev"}})]
	return out


static func _orders(w: SimWorld, id: int, key: String) -> Dictionary:
	return SimWorld.Network13.Freight13.order_at(w, id, key)


static func _keep_card(w: SimWorld, fid: int, T: Dictionary, st: Dictionary) -> Dictionary:
	var id := int(T.bunker)
	var e: Dictionary = w.entities[id]
	var out: Array = []
	var lines: Array = []
	for key in SimWorld.Network13.Stock13.keys_of(w, fid):
		var o := _orders(w, id, key)
		var sub := "no order"
		if not o.is_empty():
			sub = "keep %d%s" % [int(o.amount), " by train" if String(o.get("by", "")) == "maglev" else ""]
			lines.append("%s: %d of %d. %s" % [cap(FreightPage13.key_words(key)), SimWorld.Network13.Stock13.stock_of(w, e, key), int(o.amount), o.get("plan", "")])
		out.append(_b(cap(FreightPage13.key_words(key)), sub, "The amount this bunker keeps, and who brings it.", _go("keep1", id, {"key": key, "n": int(o.get("amount", 0)), "source": int(o.source) if not o.is_empty() and typeof(o.source) != TYPE_STRING else -1})))
	return {"title": "KEEP SUPPLIED  ·  %s" % T.name, "lines": lines.slice(0, 6) if not lines.is_empty() else ["Choose a good: trains bring more whenever this bunker has less than the amount you set."], "buttons": paged(out, st), "back": {"view": "terminal", "id": id}}


static func _keep_one(w: SimWorld, _fid: int, p: Dictionary, T: Dictionary, st: Dictionary) -> Dictionary:
	var id := int(T.bunker)
	var key := String(st.get("key", "ore"))
	var words := FreightPage13.key_words(key)
	var o := _orders(w, id, key)
	var n := int(st.get("n", 0))
	var others: Array = p.terminals.filter(func(q): return int(q.bunker) != id).map(func(q): return int(q.bunker))
	var source := int(st.get("source", -1))
	if not others.has(source):
		source = others[0] if not others.is_empty() else -1
	var top: int = SimWorld.Network13.Stock13.capacity(w, w.entities[id], key)
	var out: Array = []
	for step in [-100, -25, 25, 100]:
		var m := clampi(n + step, 0, maxi(0, top))
		out.append(_b("%s%d" % ["+" if step > 0 else "-", absi(step)], "", "Keep %d %s." % [m, words], _with(st, {"n": m}) if m != n else {"why": "It cannot be less than nothing." if step < 0 else "This bunker's Storage holds no more."}))
	out.append(_b("From: %s" % (Mag._rail().name_of(w, source) if source >= 0 else "?"), "press to change", "The bunker the trains fetch it from.", _with(st, {"source": others[(others.find(source) + 1) % others.size()]}) if others.size() > 1 else {"why": "You have no other maglev terminal." if others.is_empty() else "It is the only other terminal."}))
	out.append(_b("Set the Order", "keep %d" % n, "Trains keep %d %s here." % [n, words], {"cmd": {"type": "network13_keep", "building_id": id, "key": key, "amount": n, "source": source, "by": "maglev"}, "then": {"view": "keep", "id": id}} if n > 0 and source >= 0 else {"why": "Choose an amount first." if source >= 0 else "You have no other maglev terminal."}))
	out.append(_b("End the Order", "nothing is kept", "What is on its way still arrives.", {"cmd": {"type": "network13_keep", "building_id": id, "key": key, "amount": 0, "source": null}, "then": {"view": "keep", "id": id}} if not o.is_empty() else {"why": "There is no order for this."}))
	var lines: Array = ["In store: %d of %d" % [SimWorld.Network13.Stock13.stock_of(w, w.entities[id], key), top], "Order now: keep %d%s" % [int(o.amount), ". " + String(o.get("plan", "")) if String(o.get("plan", "")) != "" else ""] if not o.is_empty() else "No order now", "New amount: %d" % n]
	return {"title": "KEEP %s  ·  %s" % [words.to_upper(), T.name], "lines": lines, "buttons": out, "back": {"view": "keep", "id": id}}


# ---------------------------------------------------------------- an enemy's terminal
## Bunkers of other sides of whose maglev this side has found something. Only what the simulation lets this side aim at.
static func found(w: SimWorld, fid: int) -> Array:
	var out: Array = []
	for f in Mag.sorted(w.factions):
		if int(f) != fid:
			for a in _known(w, fid, int(f)):
				if a.has("bunker") and not out.has(int(a.bunker)):
					out.append(int(a.bunker))
	return out


static func _known(w: SimWorld, fid: int, victim: int) -> Array:
	return SimWorld.Network13.Attacks13.targets(w, fid, victim).filter(func(a): return Mag.MagAttacks13.KINDS.has(String(a.what)))


static func _enemy_card(w: SimWorld, fid: int, id: int) -> Dictionary:
	if not found(w, fid).has(id):
		return {}
	var parts: Array = []
	for a in _known(w, fid, int(w.entities[id].owner)):
		if int(a.get("bunker", -1)) == id:
			parts.append("%s throat" % ("west" if String(a.get("side", "")) == "W" else "east") if String(a.what) == "throat" else String(a.what))
	return {"title": "ENEMY TERMINAL  ·  %s" % Mag._rail().name_of(w, id), "lines": ["Found: " + ", ".join(parts), "Raiders who hold its floor for 30 seconds wreck the substation and the throats, after two minutes the terminal."], "buttons": [_b("Show", "on the surface", "Moves the view to its entrance.", {"map": id})], "back": {"view": "list", "id": -1}}


# ---------------------------------------------------------------- the card on screen (grid_page13 hands in its own page name, state name and card)
static func _reader(page: String) -> Callable:
	return Callable(load(GRID_PAGE), "card") if page != PAGE else card


static func readable(hud) -> bool:
	return hud.mv == null or not hud.mv.has_method("world_readable") or hud.mv.world_readable()


static func _here(hud) -> Dictionary:
	return hud.bunker.current_floor()


static func _ours(floor: Dictionary) -> bool:
	return String(floor.get("room", {}).get("type", "")) == C9.TERMINAL


## The card open now, {} when none is. A terminal floor shows its own card until the player asks for the floor's general controls, or selects units.
static func state_of(hud, page := PAGE) -> Dictionary:
	if not hud.bunker.active:
		return {}
	var floor := _here(hud)
	var here := int(floor.get("id", -1))
	if String(hud.bunker.page) == page:
		var st: Dictionary = hud.get_meta(META + page, {"view": "list", "id": -1, "page": 0, "at": here})
		if int(st.get("at", here)) == here:
			return st
		hud.bunker.page = "floor"   # another floor is looked at: its own controls
	if page == PAGE and String(hud.bunker.page) == "floor" and _ours(floor) and int(hud.get_meta(META_PLAIN, -1)) != here and hud.bunker.selected_ids().is_empty():
		return {"view": "terminal", "id": int(hud.bunker.entrance().get("id", -1)), "page": 0, "at": here}
	return {}


static func open(hud, st: Dictionary, page := PAGE) -> void:
	hud.set_meta(META + page, {"page": 0}.merged(st, true).merged({"at": int(_here(hud).get("id", -1))}, true))
	if String(hud.bunker.page) == page:
		_redraw(hud)
	else:
		hud.bunker.set_page(hud, page)


static func _redraw(hud) -> void:
	hud._card_sig = "?"
	hud._refresh()


## The card's contents, made once a tick and only while the rules rest.
static func now(hud, w: SimWorld, st: Dictionary, page := PAGE) -> Dictionary:
	var sel: Array = hud.bunker.selected_ids()
	var key := "%d|%d|%s|%s" % [w.get_instance_id(), w.tick, st, sel]
	var hit: Array = hud.get_meta(META_HIT + page, ["", {}])
	if hit[0] == key or not readable(hud):
		return hit[1]
	var c: Dictionary = _reader(page).call(w, hud._pf(), st, sel)
	hud.set_meta(META_HIT + page, [key, c])
	return c


static func icon_of(id: String) -> Texture2D:
	if not id.begins_with("grid:"):
		return ArtCatalog.icon(id)
	var path := "res://assets/art/g13_grid/icons/%s.png" % id.trim_prefix("grid:")
	if not _icons.has(path):   # the strips hold several pictures of 24 px: the first
		var img := ArtCatalog.ArtFile13.image(path)
		_icons[path] = null if img == null else ImageTexture.create_from_image(img.get_region(Rect2i(0, 0, mini(24, img.get_width()), img.get_height())))
	return _icons[path]
static var _icons := {}


## The key of each button: its own, or the next free one of KEYS.
static func keys_of(c: Dictionary) -> Array:
	var free: Array = KEYS.filter(func(k): return not c.buttons.any(func(b): return String(b.get("key", "")) == k))
	return c.buttons.map(func(b): return String(b.key) if b.has("key") else String(free.pop_front()) if not free.is_empty() else "")


static func _act(hud, b: Dictionary, page: String) -> void:
	var next: Dictionary = b.get("then", {}) if b.has("cmd") and not b.has("sure") else b.get("go", {})
	if b.has("show"):
		_show(hud, b.show)
	elif b.has("grid"):
		open(hud, b.grid, load(GRID_PAGE).PAGE)
	elif b.has("mag"):
		open(hud, b.mag)
	elif b.has("rail"):
		RailPage13.open(hud, String(b.rail[0]), int(b.rail[1]))
	elif b.has("map"):
		var pos: Variant = hud._world().entities.get(int(b.map), {}).get("pos")
		hud._bunker_switch().leave()
		if pos is Vector2:
			hud.mv.center_camera_on(pos)
	elif not next.is_empty():
		open(hud, next, page)
	else:
		_redraw(hud)


## Goes to a place of the terminal's floor: an id of maglev_floor13.PLACES, a bay, or [metres along, metres across].
static func _show(hud, at: Array) -> void:
	var w: SimWorld = hud._world()
	var T := _live(w, int(at[0]))
	if T.is_empty():
		return
	hud._bunker_switch().jump_to(int(at[0]), int(T.floor_id))
	var view = hud.bunker.floor_view()
	if view == null or not view.has_method("content_rect_of") and view.get("maglev_pan") == null:
		return
	MaglevFloor13.read(w, hud.bunker.entrance(), hud.bunker.floor_index(), hud._pf())
	if at[1] is Array:
		MaglevFloor13.show_at(view, float(at[1][0]), float(at[1][1]), String(at[1][2]) if at[1].size() > 2 else "hall")
		return
	var r := MaglevFloor13.rect_of(String(at[1]))
	if not r.is_empty() and MaglevFloor13.parts().has(r[0]):
		var mid: Vector2 = (r[1] as Rect2).get_center()
		MaglevFloor13.show_at(view, mid.x, mid.y, r[0])


static func fill(hud, w: SimWorld, st: Dictionary, page := PAGE) -> Dictionary:
	var c := now(hud, w, st, page)
	hud._card_title.text = String(c.get("title", ""))
	var keys := keys_of(c) if c.has("buttons") else []
	for i in keys.size():
		var b: Dictionary = c.buttons[i]
		var cmd: Dictionary = {} if b.has("sure") and String(b.get("refused", "")) == "" else (b.get("cmd", {}) as Dictionary).duplicate(true)   # the first of two presses gives no order, but a refusal shows at once
		var btn: Button = FreightPage13._btn(hud, String(b.title), keys[i], keys[i], String(b.tip), _act.bind(hud, b, page), cmd, String(b.get("why", "")), "", String(b.sub))
		hud._card_buttons[-1]["mag"] = i
		if String(b.get("icon", "")) != "":
			btn.icon = icon_of(String(b.icon))
			btn.expand_icon = true
			btn.add_theme_constant_override("icon_max_width", 26)
	return c


static func build(hud, _e: Dictionary) -> bool:
	var w: SimWorld = hud._world()
	if not plays(w, hud._pf()):
		return false
	var st := state_of(hud)
	if st.is_empty():
		return false
	var c := fill(hud, w, st)
	var here := int(_here(hud).get("id", -1))
	if _ours(_here(hud)) and int(st.id) == int(hud.bunker.entrance().get("id", -1)) and String(st.view) == "terminal":
		load(FLOOR_CARD).build(hud, hud.bunker.entrance(), _here(hud))   # Back Rooms / Hall
		FreightPage13._btn(hud, "All of the Maglev", "J", "J", "Every train, track and terminal of your side.", func(): open(hud, {"view": "list", "id": -1}), {}, "", "", "trains, tracks")
		FreightPage13._btn(hud, "Floor Controls", "L", "L", "Main lift, troops, digging and defence of this floor.", func():
			hud.set_meta(META_PLAIN, here)
			hud.bunker.set_page(hud, "floor"), {}, "", "", "lift, troops")
	else:
		back_button(hud, c, PAGE)
	return true


static func back_button(hud, c: Dictionary, page: String) -> void:
	var back: Dictionary = c.get("back", {})
	var top := bool(c.get("top", false))
	FreightPage13._btn(hud, "Back", "L", "L", "The Network page." if top else "One card back.", func():
		if c.has("back_mag"):
			open(hud, c.back_mag)
		elif top or back.is_empty():
			hud.bunker.set_page(hud, "network")
		else:
			open(hud, back, page))


## What the card shows, without the numbers that only tick.
static func sig(hud, w: SimWorld, page := PAGE) -> String:
	if not plays(w, hud._pf()):
		return ""
	var st := state_of(hud, page)
	if st.is_empty():
		return ""
	var c := now(hud, w, st, page)
	var all: Array = c.get("buttons", [])
	for rec in hud._card_buttons:
		if rec.has("mag") and int(rec.mag) < all.size():
			rec.tip = String(all[int(rec.mag)].tip)
	return "|" + page + String(st.view) + str(st.get("id", -1)) + str(c.get("title", "")).get_slice("  ·  HP", 0) + str(all.map(func(b): return [b.title, b.sub, b.get("why", "") != "", b.get("refused", "") != "", b.get("cmd", {}), b.get("go", {})]))


## "IN THE HALL" as a name beside the picture: "In the Hall"; "TRACK A2" keeps its A2.
static func heading(t: String) -> String:
	if t == "ORE":
		return "Ore"
	if t.length() < 4 or t != t.to_upper():
		return t
	var out: Array = []
	for word in t.split(" ", false):
		var small: bool = word in ["THE", "TO", "OF", "A", "IN", "AND", "BY"] and not out.is_empty()
		out.append(word.to_lower() if small else word if word.length() < 3 or word.to_lower() == word else word.left(1) + word.substr(1).to_lower())
	if not out.is_empty() and out[0] in ["IN", "TO"]:
		out[0] = String(out[0]).left(1) + String(out[0]).substr(1).to_lower()
	return " ".join(out)


static func inspect(hud, w: SimWorld, page := PAGE) -> bool:
	if not plays(w, hud._pf()):
		return false
	var st := state_of(hud, page)
	if st.is_empty():
		return false
	var c := now(hud, w, st, page)
	var parts: PackedStringArray = String(c.get("title", "")).split("  ·  ")
	hud._insp_name.text = heading(parts[0])
	hud._insp_info.text = "\n".join(c.get("lines", []))
	hud._insp_icon.texture = icon_of(String(c.get("icon", "us_" + C9.TERMINAL)))
	hud._insp_hp.visible = c.has("hp")
	if c.has("hp"):
		hud._insp_hp.max_value = maxf(1.0, float(c.hp[1]))
		hud._insp_hp.value = float(c.hp[0])
	hud.bunker.fit_info(hud)
	return true


static func tab_button(hud) -> void:
	if plays(hud._world(), hud._pf()):
		FreightPage13._btn(hud, "Maglev", "M", "M", "Maglev trains, tracks and terminals.", func(): open(hud, {"view": "list", "id": -1}), {}, "", "", "trains, tracks")


static func add_floor_buttons(hud, e: Dictionary, floor: Dictionary) -> void:
	var w: SimWorld = hud._world()
	if not plays(w, hud._pf()) or floor.is_empty():
		return
	var id := int(e.id)
	if _ours(floor):
		FreightPage13._btn(hud, "Maglev", "Sh+V", "SHIFT+V", "This floor's own orders: trains, bays, modules.", func():
			hud.set_meta(META_PLAIN, -1)
			open(hud, {"view": "terminal", "id": id}), {}, "", "", "its own orders")
		return
	if not Mag.terminal_floor(e).is_empty():
		FreightPage13._btn(hud, "Maglev", "Sh+V", "SHIFT+V", "Trains, bays and modules of this bunker's terminal.", func(): open(hud, {"view": "terminal", "id": id}), {}, "", "", "trains, bays")
	elif (floor.get("room", {}) as Dictionary).is_empty():
		var F: Dictionary = C9.TERMINAL_FLOOR
		var btn: Button = FreightPage13._btn(hud, "Terminal", "Sh+V", "SHIFT+V", "A maglev terminal takes the whole deepest floor: %s, %s, %d power a second. Then lay maglev track in a lined link to another terminal.\n%s" % [HT.cost_text_long(F.cost), secs(int(F.ticks)), int(F.power), FIT],
			func(): _redraw(hud), {"type": "maglev13_build", "building_id": id, "floor_id": int(floor.id)}, "", "", HT.cost_text(F.cost))
		btn.icon = icon_of("us_" + C9.TERMINAL)
		btn.expand_icon = true
		btn.add_theme_constant_override("icon_max_width", 26)


## A place of the terminal clicked on the bunker screen (maglev_floor13.PLACES or a bay); {} gives it up.
static func picked(hud, what: Dictionary) -> void:
	var w: SimWorld = hud._world()
	if not plays(w, hud._pf()):
		return
	hud.set_meta(META_PLAIN, -1)
	if what.is_empty():
		if String(hud.bunker.page) in [PAGE, load(GRID_PAGE).PAGE]:
			hud.bunker.set_page(hud, "floor")
		return
	var st := place_state(w, hud._pf(), int(what.building_id), String(what.id))
	open(hud, st.grid if st.has("grid") else st, load(GRID_PAGE).PAGE if st.has("grid") else PAGE)


static func place_state(w: SimWorld, fid: int, id: int, place: String) -> Dictionary:
	if place.contains(":"):
		return {"view": "bay", "id": id, "sub": place}
	match place:
		"substation":
			return {"grid": {"view": "bunker", "id": id}}
		"terminal_lift":
			return {"view": "lift", "id": id}
		"T1", "H1":
			return {"view": "table", "id": id, "sub": "T1"}
		"T2", "H2":
			return {"view": "table", "id": id, "sub": "T2"}
		"weapons", "storage", "air", "service":
			return {"view": "module", "id": id, "sub": place}
		"heavy_lift", "big_tube", "gantry", "troughs", "spmt":
			return {"view": "module", "id": id, "sub": "heavy"}
		"throat":
			return {"view": "throat", "id": id}
		"A1", "A2", "BY":
			var T := _find(Mag.page(w, fid).get("terminals", []), "bunker", id)
			if not T.is_empty() and int(T.berths[place]) >= 0:
				return {"view": "train", "id": int(T.berths[place])}
			if place != "BY":
				return {"view": "hall", "id": id, "sub": place}
	return {"view": "place", "id": id, "sub": place}


# ---------------------------------------------------------------- Send of the Network page
static func by(hud) -> Dictionary:
	return {"by": "maglev"} if bool(hud.get_meta(META_BY, false)) and plays(hud._world(), hud._pf()) else {}


static func _served(w: SimWorld, fid: int, id: int) -> bool:
	return plays(w, fid) and not _live(w, id).is_empty()


static func way_button(hud, w: SimWorld, e: Dictionary) -> void:
	if not _served(w, hud._pf(), int(e.id)):
		return
	var yes := bool(hud.get_meta(META_BY, false))
	FreightPage13._btn(hud, "By Maglev", "Sh+Z", "SHIFT+Z", "Send moves the vehicle %s. Press to change it. %s" % ["by maglev" if yes else "by road or rail, not by maglev", FIT], func():
		hud.set_meta(META_BY, not yes)
		_redraw(hud), {}, "", "", "yes" if yes else "no")


static func send_words(w: SimWorld, fid: int, from: int, to: int, unit: Dictionary) -> String:
	if not _served(w, fid, from) or _live(w, to).is_empty() or unit.is_empty():
		return ""
	var why: String = Mag.MagTrains13.vehicle_error(w, w.entities[from], unit)
	if why == "":
		why = Mag.MagTrains13.way_error(w, from, to)
	if why != "":
		return "\nMaglev: " + why
	var plan: Dictionary = Mag.MagTrains13.plan(w, fid, from, to, {"vehicles": [int(unit.id)]})
	return "\nMaglev: %s" % (plan.error if String(plan.error) != "" else "about %s on the way." % secs(int(plan.ticks)))


# ---------------------------------------------------------------- the overview map in the bottom card
## The plan of the terminal floor, in place of the inspector's picture: the hall, the rooms, the throat and the heavy strip, and the piece on screen. A click or a drag goes there.
class OverMap extends Control:
	const Floor = preload("res://presentation/view/maglev_floor13.gd")
	const NAMES := {"hall": "Hall", "rooms": "Rooms", "throat": "Throat", "heavy": "Heavy strip"}
	var view = null
	var _was := Rect2()

	func _init() -> void:
		custom_minimum_size = Vector2(132, 60)
		clip_contents = true
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tooltip_text = "The whole terminal. Click to look there. Arrow keys and the screen's edge move too; Shift+R goes to the rooms and back."

	func _process(_dt: float) -> void:
		if visible and view != null and is_instance_valid(view) and Floor.window(view) != _was:
			queue_redraw()

	func to_plan(at: Vector2) -> Vector2:
		var o := Floor.overview(view)
		var k := scale_of(o.bounds)
		return (o.bounds as Rect2).get_center() + (at - size * 0.5) / k

	func scale_of(b: Rect2) -> float:
		return minf((size.x - 4.0) / maxf(1.0, b.size.x), (size.y - 4.0) / maxf(1.0, b.size.y))

	func _gui_input(ev: InputEvent) -> void:
		var press: bool = ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed
		if view != null and (press or ev is InputEventMouseMotion and ev.button_mask & MOUSE_BUTTON_MASK_LEFT != 0):
			Floor.look_at(view, to_plan(ev.position))
			accept_event()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("0b0f12"))
		if view == null or not is_instance_valid(view):
			return
		var o := Floor.overview(view)
		var k := scale_of(o.bounds)
		var mid: Vector2 = (o.bounds as Rect2).get_center()
		for p in o.parts:
			var pts := PackedVector2Array()
			for q in p.outline:
				pts.append((q - mid) * k + size * 0.5)
			draw_colored_polygon(pts, Color("2c3a42") if p.id != "hall" else Color("3d5059"))
			pts.append(pts[0])
			draw_polyline(pts, Color("7b8d93"), 1.0)
		_was = o.window
		draw_rect(Rect2((_was.position - mid) * k + size * 0.5, _was.size * k), Color("e3a83a"), false, 1.5)


static func map_of(hud) -> Control:
	var m = hud.get_meta(META_MAP, null) if hud.has_meta(META_MAP) else null
	return m if m != null and is_instance_valid(m) else null


## What it takes from the lines under it.
static func map_room(hud) -> float:
	var m := map_of(hud)
	return maxf(0.0, m.custom_minimum_size.y - 40.0) if m != null and m.visible else 0.0


## The map stands in the inspector's first row while the terminal is on screen, whatever card is open.
static func _map(hud, w: SimWorld) -> void:
	var view = hud.bunker.floor_view() if hud.bunker.active else null
	var yes: bool = view != null and view.get("maglev_pan") != null and plays(w, hud._pf()) and MaglevFloor13.uses(_here(hud)) and not MaglevFloor13.seen.is_empty()
	var m := map_of(hud)
	if m == null:
		if not yes:
			return
		m = OverMap.new()
		hud._insp_icon.get_parent().add_child(m)
		hud._insp_icon.get_parent().move_child(m, 0)
		hud.set_meta(META_MAP, m)
	if yes:
		m.view = view
	if m.visible != yes or hud._insp_icon.visible == yes:
		m.visible = yes
		hud._insp_icon.visible = not yes
		hud._insp_name.add_theme_font_size_override("font_size", 13 if yes else 18)
	if yes:   # beside other cards, whose lines are longer, it takes no more room than the picture it stands for
		m.custom_minimum_size.y = MAP_H if not state_of(hud).is_empty() or not state_of(hud, load(GRID_PAGE).PAGE).is_empty() else 40.0


# ---------------------------------------------------------------- alerts
const TOLD_FOR := 200        # ticks in which the same cause is told once: its events come within a second of each other
const PATIENCE := 100        # ticks something must last before it is told


static func _said(hud) -> Dictionary:
	if not hud.has_meta(META_SAID):
		hud.set_meta(META_SAID, {"tick": -1000, "since": {}, "told": {}, "rang": {}})
	return hud.get_meta(META_SAID)


## Each refresh: the map, and once a second what stands still without an event of its own. A cause is told once; when it was gone and comes back it is told again.
static func watch(hud, w: SimWorld) -> void:
	_map(hud, w)
	if not plays(w, hud._pf()) or not readable(hud):
		return
	var S := _said(hud)
	if w.tick >= int(S.tick) and w.tick < int(S.tick) + SimWorld.TICK_RATE:
		return
	S.tick = w.tick
	var stuck := waits(w, hud._pf())
	for key in S.since.keys():
		if not stuck.has(key):
			S.since.erase(key)
			S.told.erase(key)
	for key in stuck:
		if not S.since.has(key):
			S.since[key] = w.tick
		elif w.tick - int(S.since[key]) >= PATIENCE and not S.told.has(key):
			S.told[key] = w.tick
			ring(hud, w, {"key": key, "text": stuck[key][0], "color": "yellow", "building_id": stuck[key][1], "floor_id": int(_live(w, stuck[key][1]).get("floor_id", -1))})


static func waits(w: SimWorld, fid: int) -> Dictionary:
	var out := {}
	for id in Mag.sorted(Mag.state(w).terminals):
		var T: Dictionary = Mag.state(w).terminals[id]
		if int(T.owner) == fid and Mag._rail().holder(w, int(id)) == fid and Mag.power_error(w, T) != "":
			out["mag13:power:%d" % int(id)] = ["%s: the terminal of %s stands still  (Space: view)" % [NO_POWER, Mag._rail().name_of(w, int(id))], int(id)]
	return out


static func ring(hud, w: SimWorld, a: Dictionary) -> void:
	var S := _said(hud)
	var again: bool = S.rang.has(a.key) and w.tick - int(S.rang[a.key]) < TOLD_FOR
	S.rang[a.key] = w.tick
	hud._push_alert(String(a.text), {"red": HT.RED, "green": HT.GREEN}.get(String(a.color), HT.YELLOW), null, String(a.key), again)
	if not again and int(a.building_id) >= 0 and int(a.floor_id) >= 0:
		hud._bunker_jump = {"building_id": int(a.building_id), "floor_id": int(a.floor_id), "at": Time.get_ticks_msec()}


static func event(hud, w: SimWorld, ev: Dictionary) -> bool:
	var type := String(ev.get("type", ""))
	var cut := type == "Rail13TrackCut" and String(ev.get("kind", "")) == "maglev"   # the rail's alerts would tell it a second time
	if not type.begins_with("Mag13") and not cut:
		return false
	var a := alert(w, ev, hud._pf())
	if not a.is_empty():
		ring(hud, w, a)
	return true


## {} or {text, color, key, building_id, floor_id}: what one event says to side `fid`.
static func alert(w: SimWorld, ev: Dictionary, fid: int) -> Dictionary:
	if not plays(w, fid) or not (ev.get("owners", []) as Array).has(fid) or bool(ev.get("quiet", false)):
		return {}
	var b := int(ev.get("building_id", -1))
	var why := String(ev.get("reason", ""))
	var name: String = Mag._rail().name_of(w, b) if w.entities.has(b) else ""
	var train := String(w.sys_state.rail13.trains.get(int(ev.get("train_id", -1)), {}).get("name", "A maglev train"))
	var link := int(ev.get("link_id", -1))
	var text := ""
	var color := "yellow"
	var key := ""
	match String(ev.type):
		"Mag13Built":
			text = "The maglev terminal of %s is ready" % name
			color = "green"
			key = "built:%d" % b
		"Mag13ModuleBuilt":
			text = "%s: %s is ready" % [name, C9.MODULES[ev.module].name]
			color = "green"
			key = "module:%d:%s" % [b, ev.module]
		"Mag13ModuleHit":
			text = "%s: %s is %s" % [name, C9.MODULES[ev.module].name, "wrecked" if bool(ev.down) else "damaged"]
			color = "red" if bool(ev.down) else "yellow"
			key = "module:%d:%s" % [b, ev.module]
		"Mag13TrackDone":
			if not w.sys_state.network13.links.has(link):
				return {}
			text = "The maglev track %s is laid" % RailPage13.link_words(w, link)
			color = "green"
			key = "track:%d" % link
		"Mag13TrainMade":
			text = "%s is ready in %s" % [train, name]
			color = "green"
			key = "train:%d" % int(ev.train_id)
		"Mag13CraftReady":
			text = "%s: an aircraft stands ready in the air transfer hangar" % name
			color = "green"
			key = "craft:%d" % int(ev.id)
		"Mag13Held":
			if why == "" or why.begins_with("Waiting for") or FAULTS.any(func(f): return why.contains(f)):   # loading and traffic are daily work; a fault has an alert of its own
				return {}
			text = "%s waits: %s" % [train, why]
			key = "held:%d" % int(ev.train_id)
		"Rail13TrackCut":
			if not w.sys_state.network13.links.has(link):
				return {}
			text = "The maglev track %s is cut. Crews go in a minute after the last charge." % RailPage13.link_words(w, link)
			b = int(w.sys_state.rail13.tracks.get(link, {}).get("a", -1))
			color = "red"
			key = "cut:%d" % link
		"Mag13Lost":
			text = why
			color = "red"
			key = "cut:%d" % link if String(ev.what) == "line" else "lost:%d:%s" % [b, ev.what]
		"Mag13Trip":
			text = why
			key = "trip:%d" % b
		"Mag13Mended":
			text = why
			color = "green"
			key = "cut:%d" % link if String(ev.what) == "line" else "lost:%d:%s" % [b, ev.what]
		"Mag13PeopleLost", "Mag13RidersDied":
			text = "%s: %s lost" % [ev.name, plural(int(ev.people), "resident" if ev.type == "Mag13PeopleLost" else "soldier")]
			color = "red"
			key = "people:%d" % int(ev.train_id)
		"Mag13Heavy":
			text = why
			key = "heavy:%d" % int(ev.get("unit_id", -1))
	if text == "":
		return {}
	var floor_id := int(ev.get("floor_id", _live(w, b).get("floor_id", -1)))
	return {"text": text.trim_suffix(".") + ("  (Space: view)" if floor_id >= 0 else ""), "color": color, "key": "mag13:" + key, "building_id": b, "floor_id": floor_id}
