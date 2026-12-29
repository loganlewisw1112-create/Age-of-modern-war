extends RefCounted
## G13 slice 9, the Grid tab (job V3): who shares power with whom and how much, each bunker's reserve and substation, each power line, and their alerts.
## card() is pure, as in maglev_page13.gd, whose machinery puts it on screen. What it shows: Grid13.page(w, fid).

const HT = preload("res://presentation/hud/hud_theme.gd")
const M = preload("res://presentation/hud/maglev_page13.gd")
const FreightPage13 = preload("res://presentation/hud/freight_page13.gd")
const Grid = preload("res://sim/systems/grid13.gd")
const C9 = preload("res://sim/systems/content13_s9.gd")

const PAGE := "grid"
const CLASS_NAMES := {"life": "life support", "defense": "defence", "production": "production"}
const ORDER := "Order of supply: life support, defence, production. A bunker's own floors come first."
const STATES := {"live": "live", "cooling": "cooling down", "down": "down", "off": "switched off"}
const STEP := 10


static func plays(w, fid: int) -> bool:
	return M.plays(w, fid) and Grid.on(w)


# ---------------------------------------------------------------- words
static func bunker_icon(w: SimWorld, id: int) -> String:
	if not Grid.on(w):
		return "bunker_off"
	var r := M._find(Grid.page(w, int(w.entities.get(id, {}).get("owner", -1))).get("bunkers", []), "bunker", id)
	return _icon(r) if not r.is_empty() else "bunker_off"


static func _icon(r: Dictionary) -> String:
	return "bunker_short" if int(r.short) > 0 else "bunker_takes" if int(r["in"]) > 0 else "bunker_shares" if bool(r.share) else "bunker_off"


static func line_icon(l: Dictionary) -> String:
	return {"live": "line_carry" if int(l.flow) > 0 else "line_whole", "cooling": "line_cooling", "down": "line_tripped" if String(l.cause) == "substation" else "line_repair" if String(l.cause) == "laying" else "line_cut"}.get(String(l.state), "line_tripped")


static func line_of(w: SimWorld, fid: int, link: int) -> Dictionary:
	return M._find(Grid.page(w, fid).get("lines", []), "link_id", link) if plays(w, fid) else {}


static func line_words(l: Dictionary) -> String:
	if String(l.state) == "live":
		return "live, carries %d of %d a second to %s" % [int(l.flow), int(l.limit), l.b_name if int(l.to) == int(l.b) else l.a_name] if int(l.flow) > 0 else "live, carries nothing now"
	return M.cap(String(l.reason)) if String(l.state) != "off" else "switched off"


static func bunker_words(r: Dictionary, from := "") -> String:
	if int(r["in"]) > 0:
		return "takes %d%s%s" % [int(r["in"]), from, ", %d short" % int(r.short) if int(r.short) > 0 else ""]
	if int(r.out) > 0:
		return "gives %d" % int(r.out)
	return "%d short" % int(r.short) if int(r.short) > 0 else "gives when asked" if bool(r.share) else "shares nothing"


## The same in a word, for a button: the amounts change every second and stand in the lines.
static func _word(r: Dictionary) -> String:
	return "short of power" if int(r.short) > 0 else "takes power" if int(r["in"]) > 0 else "gives power" if int(r.out) > 0 else "gives when asked" if bool(r.share) else "shares nothing"


# ---------------------------------------------------------------- the cards
static func card(w: SimWorld, fid: int, st: Dictionary, _sel: Array = []) -> Dictionary:
	if not M.plays(w, fid):
		return {"title": "POWER GRID", "lines": [M.Mag.NOT_ON], "buttons": []}
	if not Grid.on(w):
		var T := M._find(M.Mag.page(w, fid).terminals, "bunker", int(st.get("id", -1)))
		if String(st.get("view", "")) == "bunker" and not T.is_empty():   # the substation is there without the grid too
			return M._said_why(w, fid, _sub_only(w, T))
		return {"title": "POWER GRID", "lines": [Grid.NOT_ON], "buttons": [], "top": true}
	var p: Dictionary = Grid.page(w, fid)
	var out := {}
	match String(st.get("view", "list")):
		"bunker":
			var r := M._find(p.bunkers, "bunker", int(st.id))
			out = _bunker_card(w, p, r) if not r.is_empty() else {}
		"line":
			var l := M._find(p.lines, "link_id", int(st.id))
			out = _line_card(w, l) if not l.is_empty() else {}
	if out.is_empty():
		out = _list_card(p, st)
	return M._said_why(w, fid, out)


static func _go(view: String, id: int) -> Dictionary:
	return {"go": {"view": view, "id": id}}


static func _bunker_button(r: Dictionary) -> Dictionary:
	return M._b(String(r.name), _word(r), "%s %s." % [r.name, bunker_words(r)], _go("bunker", int(r.bunker)).merged({"icon": "grid:" + _icon(r)}))


static func _line_button(l: Dictionary) -> Dictionary:
	return M._b("Line %s" % M.link_words(l).replace("Bunker ", ""), "carries power" if int(l.flow) > 0 else String(STATES[l.state]), "Power line %s: %s" % [M.link_words(l), line_words(l)], _go("line", int(l.link_id)).merged({"icon": "grid:" + line_icon(l)}))


static func _list_card(p: Dictionary, st: Dictionary) -> Dictionary:
	var gives := 0
	var lines: Array = []
	for r in p.bunkers:
		gives += int(r.out)
		if int(r.out) > 0 or int(r["in"]) > 0 or int(r.short) > 0:
			var from := " from " + ", ".join((r.from as Dictionary).keys().map(func(id): return M._find(p.bunkers, "bunker", int(id)).get("name", "?"))) if int(r["in"]) > 0 else ""
			lines.append("%s %s" % [r.name, bunker_words(r, from)])
	for l in p.lines:
		if not String(l.state) in ["live", "off"]:
			lines.append("Line %s: %s" % [M.link_words(l).replace("Bunker ", ""), line_words(l)])
	if p.lines.is_empty():
		lines.append("No power line yet: a maglev track brings one with it.")
	elif lines.is_empty():
		lines.append("Every bunker has enough of its own.")
	lines.append(ORDER)
	return {"title": "POWER GRID  ·  %s shared now  ·  %s" % [gives, M.plural(p.lines.size(), "line")], "lines": lines.slice(0, 7), "top": true, "icon": "grid:bunker_shares",
		"buttons": M.paged(p.bunkers.map(_bunker_button) + p.lines.map(_line_button), st)}


static func _bunker_card(w: SimWorld, p: Dictionary, r: Dictionary) -> Dictionary:
	var id := int(r.bunker)
	var givers: Array = (r.from as Dictionary).keys()
	var from := " from " + ", ".join(givers.map(func(b): return M._find(p.bunkers, "bunker", int(b)).get("name", "?") + (" (%d)" % int(r.from[b]) if givers.size() > 1 else ""))) if int(r["in"]) > 0 else ""
	var lines: Array = [M.cap(bunker_words(r, from))]
	if String(r.words) != "" and int(r["in"]) == 0 and int(r.out) == 0:
		lines.append(String(r.words))
	var has: Array = []
	for c in CLASS_NAMES:
		var k: Dictionary = r.classes[c]
		if int(k.want) > 0:
			has.append("%s %d of %d%s" % [CLASS_NAMES[c], int(k.has), int(k.want), " (%d from the grid)" % int(k.import) if int(k.import) > 0 else ""])
	if not has.is_empty():
		lines.append(M.cap(", ".join(has)))
	lines.append("Battery %d of %d. It keeps %d for itself." % [int(r.store), int(r.store_max), int(r.keep)] if int(r.store_max) > 0 else "It has no battery.")
	var out: Array = [M._b("Sharing: %s" % ("on" if r.share else "off"), "press to change", "On: it gives other bunkers what its own floors do not need. Off: it gives nothing, but still takes.", {"cmd": {"type": "grid13_set", "building_id": id, "share": not bool(r.share)}, "icon": "grid:bunker_shares" if r.share else "grid:bunker_off"})]
	for step in [-STEP, STEP]:
		var n := clampi(int(r.reserve) + step, 0, 100)
		out.append(M._b("Reserve %s%d %%" % ["+" if step > 0 else "-", STEP], "now %d %%" % int(r.reserve), "The part of its battery that it never gives away.", {"cmd": {"type": "grid13_set", "building_id": id, "reserve": n}} if n != int(r.reserve) else {"why": "The reserve is %d percent already." % n}))
	if bool(r.terminal):
		_sub(w, id, r, lines, out)
	else:
		lines.append("No maglev terminal: it cannot join the grid.")
	for l in p.lines:
		if id in [int(l.a), int(l.b)] and out.size() < 10:
			out.append(_line_button(l))
	return {"title": "POWER  ·  %s" % r.name, "lines": lines, "buttons": out, "icon": "grid:" + _icon(r), "back": {"view": "list", "id": -1}}


## The substation: its state with the time until it is back, its switch, its repair.
static func _sub(w: SimWorld, id: int, r: Dictionary, lines: Array, out: Array) -> void:
	var sub: Dictionary = M._live(w, id).sub
	lines.insert(1, sub_words(w, id, r))
	out.append(M._switch(id, "sub", bool(sub.get("on", true)), "The substation joins this bunker to its power lines. Switched off, its lines go cold and no train runs to it."))
	out[-1].title = "Substation: %s" % ("on" if bool(sub.get("on", true)) else "off")
	out[-1].sub = "press to change"
	out.append(M._b("Repair Substation", "all crews to it", "All crews of the terminal work on it: three times as fast.", {"cmd": {"type": "grid13_repair", "building_id": id}, "icon": "grid:line_repair"}))
	out.append(M._b("Terminal", "trains, bays", "The maglev terminal of this bunker.", {"mag": {"view": "terminal", "id": id}, "icon": "us_" + C9.TERMINAL}))


static func sub_words(w: SimWorld, id: int, r: Dictionary) -> String:
	var sub: Dictionary = M._live(w, id).sub
	var hp := int(r.sub_hp)
	if sub.has("wreck"):
		if (M.Mag.floor_of(w, M._live(w, id)) as Dictionary).has("occupied_by") or (M.Mag.floor_of(w, M._live(w, id)) as Dictionary).has("raid"):
			return "Substation wrecked, %d %%. Crews mend it once the raiders are gone." % (hp * 100 / int(r.sub_max))
		return "Substation wrecked, %d %%. Whole in %d s, then its lines cool for %d s." % [hp * 100 / int(r.sub_max), ceili(float(int(r.sub_max) - hp) / (Grid.MEND_ORDERED if sub.has("crew") else Grid.MEND)), int(C9.GRID.cool_down) / SimWorld.TICK_RATE]
	if int(sub.get("trip_until", 0)) > w.tick:
		return "Substation tripped. Back in %s, then its lines cool for %d s." % [M.secs(int(sub.trip_until) - w.tick), int(C9.GRID.cool_down) / SimWorld.TICK_RATE]
	return "Substation %s" % ("works" if String(r.sub_reason) == "" else "is switched off") + ("" if hp >= int(r.sub_max) else ", damaged: %d %%" % (hp * 100 / int(r.sub_max)))


static func _sub_only(w: SimWorld, T: Dictionary) -> Dictionary:
	var lines: Array = [Grid.NOT_ON]
	var out: Array = []
	_sub(w, int(T.bunker), T, lines, out)
	return {"title": "POWER  ·  %s" % T.name, "lines": lines, "buttons": out, "back_mag": {"view": "terminal", "id": int(T.bunker)}}


static func line_switch(l: Dictionary) -> Dictionary:
	return M._b("Power Line: %s" % ("on" if l.on else "off"), "press to change", "Switched off, the line goes cold: it carries no power, and no train runs on this track. It cools for %d s when it is switched on again." % (int(C9.GRID.cool_down) / SimWorld.TICK_RATE),
		{"cmd": {"type": "grid13_line", "link_id": int(l.link_id), "on": not bool(l.on)}, "icon": "grid:" + line_icon(l)})


static func _line_card(w: SimWorld, l: Dictionary) -> Dictionary:
	var lines: Array = [M.cap(line_words(l))]
	if int(l.flow) > 0:
		lines.append("From %s to %s" % [l.a_name if int(l.from) == int(l.a) else l.b_name, l.b_name if int(l.to) == int(l.b) else l.a_name])
	if String(l.state) == "down":
		lines.append("Once it is whole again it cools for %d s and comes back by itself." % (int(C9.GRID.cool_down) / SimWorld.TICK_RATE))
	lines.append("It carries at most %d a second. Both ends pay for its cooling." % int(l.limit))
	lines.append("Carried in all: %d" % int(l.moved))
	return {"title": "POWER LINE  ·  %s" % M.link_words(l), "lines": lines, "icon": "grid:" + line_icon(l), "back": {"view": "list", "id": -1}, "buttons": [line_switch(l),
		M._b("Track", "same tunnel", "The maglev track this line runs beside.", {"mag": {"view": "track", "id": int(l.link_id)}})] + [[l.a, l.a_name], [l.b, l.b_name]].filter(func(e): return w.entities.has(int(e[0]))).map(func(e): return M._b(String(e[1]), "this end", "Its power.", _go("bunker", int(e[0]))))}


# ---------------------------------------------------------------- the card on screen
static func build(hud, _e: Dictionary) -> bool:
	var w: SimWorld = hud._world()
	if not M.plays(w, hud._pf()):
		return false
	var st := M.state_of(hud, PAGE)
	if st.is_empty():
		return false
	M.back_button(hud, M.fill(hud, w, st, PAGE), PAGE)
	return true


static func sig(hud, w: SimWorld) -> String:
	return M.sig(hud, w, PAGE)


static func inspect(hud, w: SimWorld) -> bool:
	return M.inspect(hud, w, PAGE)


static func tab_button(hud) -> void:
	if plays(hud._world(), hud._pf()):
		FreightPage13._btn(hud, "Power Grid", "G", "G", "Which bunkers share power, how much, and why a line is down.", func(): M.open(hud, {"view": "list", "id": -1}, PAGE), {}, "", "", "who shares")


# ---------------------------------------------------------------- alerts
static func event(hud, w: SimWorld, ev: Dictionary) -> bool:
	if not String(ev.get("type", "")).begins_with("Grid13"):
		return false
	var a := alert(w, ev, hud._pf())
	if not a.is_empty():
		M.ring(hud, w, a)
	return true


## Export and import are the grid's daily work: they stand on the cards and ring nothing. A bunker that is short, and a line that goes or comes back, do.
static func alert(w: SimWorld, ev: Dictionary, fid: int) -> Dictionary:
	if not plays(w, fid) or not (ev.get("owners", []) as Array).has(fid) or bool(ev.get("quiet", false)):
		return {}
	var type := String(ev.type)
	var b := int(ev.get("building_id", -1))
	if not type in ["Grid13LineDown", "Grid13LineUp", "Grid13Short"]:
		return {}
	var links: Array = ev.get("links", [])
	var key := "short:%d" % b if type == "Grid13Short" else "line:%s" % ",".join(links.map(func(l): return str(l)))
	var floor_id := int(M._live(w, b).get("floor_id", -1))
	return {"text": String(ev.reason).trim_suffix(".") + ("  (Space: view)" if floor_id >= 0 else ""), "color": "green" if type == "Grid13LineUp" else "yellow" if String(ev.get("cause", "")) in ["substation", "cooling"] or type == "Grid13Short" else "red", "key": "grid13:" + key, "building_id": b, "floor_id": floor_id}
