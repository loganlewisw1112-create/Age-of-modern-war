extends RefCounted
## G13 slice 8 (UGV-02 to UGV-05): what the player sees and presses for the UGV Works, the UGV Bay and the drones.
##   Build card     hud.gd adds Strike13.buildable(w, fid) to its list (extra_builds): only a Modern Human side in a match with the rule.
##   UGV Works      three pages. Production: the nine drones (cost, how many you have, the target), Pause, Cancel, Level up. Fleet targets: one
##                  button a drone, 0 to 20, a step button (+1, +5, -1, -5); a right click goes the other way. Upgrades: the tiers of one role a page.
##   UGV Bay        sortie of all or one role, tunnel deploy to each exit in reach, automatic return, taking in new drones, Level up.
##   Drones         return home, hold without a link, brace, into the Bay, Silent Drive, cable, loitering munitions (click the target).
##   Orders         right click with drones on an own Bay = drive in (smart); an attack order to drones without a link says why they stay (attack_note).
## Every button asks the sim for its reason (preview_command). A button record has `live`: func(w) -> {text, tip, cmd | why}, read at every
## refresh, so numbers stay current without a rebuild. Kind "ugv13" goes on the card's More pages, "ui6a" always shows.
## Static functions only; the open page is a meta of the hud.

const G3 = preload("res://presentation/hud/g3_faction.gd")
const HT = preload("res://presentation/hud/hud_theme.gd")
const Strike13 = preload("res://sim/systems/strike13.gd")
const Ugv13 = preload("res://sim/systems/ugv13.gd")
const Bay13 = preload("res://sim/systems/ugv_bay13.gd")
const Tech13 = preload("res://sim/systems/ugv_tech13.gd")

const PAGE := "ugv13_page"      # hud meta: {bid, page, role, step}
const STEPS := [1, 5, -1, -5]
const TABS := ["picket", "skyward", "breaker", ""]   # "" = the three techs for all drones
const ROLE_NAMES := {"picket": "Picket", "skyward": "Skyward", "breaker": "Breaker", "": "All drones"}
const KEYS := ["Q", "W", "E", "R", "T", "Y", "U", "I", "O"]   # the nine drones, and the upgrades of one role
const C_DRONE := Color("7fb8d8")


static func _state(hud, bid: int) -> Dictionary:
	var p = hud.get_meta(PAGE) if hud.has_meta(PAGE) else null
	if p == null or int(p.bid) != bid:
		p = {"bid": bid, "page": "main", "role": 0, "step": 0}
		hud.set_meta(PAGE, p)
	return p


static func _row(w, bid: int) -> Dictionary:
	var st: Dictionary = w.sys_state.get("ugv13", {})
	return st.get("works", {}).get(bid, st.get("bays", {}).get(bid, {}))


static func _is_ours(hud, w, b) -> bool:
	return w != null and Strike13.on(w) and b is Dictionary and String(b.get("kind", "")) == "building" and int(b.owner) == int(hud._pf()) \
		and [Ugv13.WORKS, Bay13.BAY].has(String(b.def)) and bool(b.get("built", false))


## Card signature part: the open page and the exits listed.
static func sig(hud, mode: String, ents: Array, w) -> String:
	if mode != "building" or ents.is_empty() or not _is_ours(hud, w, ents[0]):
		return ""
	var b: Dictionary = ents[0]
	var p := _state(hud, int(b.id))
	var s := ":%s%d" % [p.page, int(p.role)]
	return s + (str(Bay13.exits(w, b).map(func(x): return int(x.id))) if b.def == Bay13.BAY else "")


static func extra_builds(w, pf: int) -> Array:
	return Strike13.buildable(w, pf) if w != null else []


## The build card's tabs with these buildings counted in (ui5/panels/build_pages.gd).
static func with_extra(pages: Array, w, pf: int) -> Array:
	for id in extra_builds(w, pf):
		for p in pages:
			if String(p.cat) == G3.build_category(id):
				p.defs.append(id)
	return pages


# ================================================================ buttons
## key = its hotkey; left out when another button of this card has it already (mixed selections).
static func _btn(hud, w, kind: String, name: String, live: Callable, press = null, icon := "", key := "") -> Button:
	var r: Dictionary = live.call(w)
	if hud._hotkeys.has(key):
		key = ""
	var btn: Button = hud._card_button(String(r.text), "", key, icon)
	hud._register_hotkey(key, btn)
	btn.name = name
	var rec := {"btn": btn, "kind": kind, "live": live, "tip": String(r.get("tip", "")), "hk": key}
	hud._card_buttons.append(rec)
	btn.pressed.connect(press if press != null else func():
		if rec.has("cmd"):
			hud._issue(rec.cmd))
	return btn


static func _turn(hud, bid: int, key: String, value) -> Callable:
	return func():
		_state(hud, bid)[key] = value
		hud._refresh()


static func _cmd(hud, type: String, extra := {}) -> Dictionary:
	return {"type": type, "issuer": int(hud._pf())}.merged(extra)


static func _short(item: String) -> String:
	return "%s %s" % [String(ROLE_NAMES[Ugv13.ugv(item).role]), String(Ugv13.ugv(item).hull).to_upper()]


# ================================================================ Works and Bay
## hud.gd _rebuild_card, mode "building".
static func add_card(hud, b: Dictionary) -> void:
	var w = hud._world()
	if not _is_ours(hud, w, b):
		return
	if b.def == Bay13.BAY:
		_bay_card(hud, w, int(b.id))
		return
	match String(_state(hud, int(b.id)).page):
		"fleet":
			_fleet_card(hud, w, int(b.id))
		"tech":
			_tech_card(hud, w, int(b.id))
		_:
			_works_card(hud, w, int(b.id))


static func _works_card(hud, w, bid: int) -> void:
	for item in Ugv13.items():
		_btn(hud, w, "ugv13", "Ugv_" + String(item), func(v): return _item_live(hud, v, bid, item), null, "", KEYS[Ugv13.items().find(item)])   # no icon: the whole price has to fit at 1280 x 720
	_btn(hud, w, "ui6a", "UgvFleet", func(_v): return {"text": "Fleet targets\nkeep up to 20", "tip": "Set how many of each drone the Works keeps in the field. Losses are rebuilt by themselves."}, _turn(hud, bid, "page", "fleet"), "", "F")
	_btn(hud, w, "ui6a", "UgvTech", func(_v): return {"text": "Upgrades\nresearch here", "tip": "Weapon, armour and mobility tiers of each role, and three techs for all drones."}, _turn(hud, bid, "page", "tech"), "", "G")
	_btn(hud, w, "ui6a", "UgvCancel", func(v): return _cancel_live(hud, v, bid), null, "", "C")
	_btn(hud, w, "ui6a", "UgvPause", func(v):
		var off := _row(v, bid).has("off")
		return {"text": "Resume\nproduction" if off else "Pause\nproduction", "tip": "Stops or restarts both lines. Nothing in work is lost.", "cmd": _cmd(hud, "ugv_pause", {"building_id": bid, "on": not off})}, null, "", "X")
	_level_button(hud, w, bid, Ugv13.WORKS)


static var _fleet := [0, -1, -1, {}]   # match, tick, Works, its drones by kind: nine buttons ask at once


static func _count(v, bid: int, item: String) -> int:
	var row := _row(v, bid)
	if row.is_empty() or not v.entities.has(bid):
		return 0
	var key := [v.get_instance_id(), int(v.tick), bid]
	if _fleet.slice(0, 3) != key:
		_fleet = key + [Ugv13.fleet(v, v.entities[bid], row)]
	return int(_fleet[3].get(item, 0))


static func _item_live(hud, v, bid: int, item: String) -> Dictionary:
	var p: Dictionary = Content.production(item)
	var u: Dictionary = Content.unit(item)
	var tgt := int(_row(v, bid).get("tgt", {}).get(item, 0))
	var lvl := int(_row(v, bid).get("lvl", 1))
	return {"text": "%s: %d%s\n%s" % [_short(item), _count(v, bid, item), "/%d" % tgt if tgt > 0 else "", HT.cost_text(p.cost)],
		"tip": "%s: queue one. The number is how many you have%s.\nCost: %s\nBuild time: %d s   Population: %d   Health: %d" % [String(p.name), " / the fleet target" if tgt > 0 else "", HT.cost_text_long(p.cost),
			roundi(float(Ugv13.build_ticks(item, lvl)) / SimWorld.TICK_RATE), int(u.get("pop", 1)), int(u.get("hp", 0))],
		"cmd": _cmd(hud, "ugv_queue", {"building_id": bid, "item": item})}


## The last order first: the queue's end, then a line.
static func _cancel_live(hud, v, bid: int) -> Dictionary:
	var row := _row(v, bid)
	var q: Array = row.get("q", [])
	var ln: Array = row.get("ln", [])
	var r := {"text": "Cancel last\nfull refund", "tip": "Takes back the last drone of the queue, then the one on a line."}
	if not q.is_empty():
		r.cmd = _cmd(hud, "ugv_cancel", {"building_id": bid, "index": q.size() - 1})
		r.text = "Cancel %s\nqueue: %d" % [_short(String(q.back().item)), q.size()]
		return r
	r.why = "Nothing is being built."
	for i in range(ln.size() - 1, -1, -1):
		if not ln[i].is_empty():
			var cmd := _cmd(hud, "ugv_cancel", {"building_id": bid, "line": i})
			var ok := String(v.preview_command(cmd)) == ""   # a line that replaces a loss cannot be cancelled: look at the other one
			if ok or not r.has("cmd"):
				r.cmd = cmd
				r.why = ""
				r.text = "Cancel %s\nline %d" % [_short(String(ln[i].item)), i + 1]
			if ok:
				break
	return r


static func _level_button(hud, w, bid: int, def: String) -> void:
	_btn(hud, w, "ui6a", "UgvLevel", func(v):
		var row := _row(v, bid)
		var to := int(row.get("lvl", 1)) + 1
		var levels: Dictionary = Content.building(def).levels
		if row.has("up"):
			return {"text": "Cancel level %d\n%d%% built" % [int(row.up.to), int(100.0 - 100.0 * float(row.up.left) / float(row.up.total))], "tip": "Stops the upgrade; its price comes back.",
				"cmd": _cmd(hud, "ugv_cancel_level", {"building_id": bid})}
		var cmd := _cmd(hud, "ugv_level", {"building_id": bid})
		if not levels.has(str(to)):
			return {"text": "Highest level", "tip": "Nothing more to add.", "cmd": cmd}
		var cost: Dictionary = Ugv13.level_cost(v, int(hud._pf()), to, def)
		return {"text": "Level %d\n%s" % [to, HT.cost_text(cost)], "tip": "%s\nCost: %s\nTime: %d s" % [_level_text(def, to), HT.cost_text_long(cost), int(levels[str(to)].time)], "cmd": cmd}, null, "", "L")


static func _level_text(def: String, to: int) -> String:
	if def == Bay13.BAY:
		return "Adds the upper deck: %d bays for L hulls and the turntable lift; the launch ramp and tunnel deploy." % Bay13.deck_bays({"lvl": 2})
	return "Adds a second line and the heavier hulls." if to == 2 else "Faster lines, the H hulls and the techs for all drones."


static func _fleet_card(hud, w, bid: int) -> void:
	_back(hud, w, bid)
	_btn(hud, w, "ui6a", "UgvStep", func(_v): return {"text": "Step: %+d\nclick to change" % int(STEPS[int(_state(hud, bid).step)]), "tip": "What a left click on a drone does. A right click does the opposite."},
		func():
			var p := _state(hud, bid)
			p.step = (int(p.step) + 1) % STEPS.size()
			hud._refresh(), "", "X")
	for item in Ugv13.items():
		var btn := _btn(hud, w, "ugv13", "UgvTarget_" + String(item), func(v): return _target_live(hud, v, bid, item, 1), null, String(item), KEYS[Ugv13.items().find(item)])
		btn.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
				var r := _target_live(hud, hud._world(), bid, item, -1)
				if r.has("cmd") and not btn.disabled:
					hud._issue(r.cmd))


static func _target_live(hud, v, bid: int, item: String, way: int) -> Dictionary:
	var top := int(Ugv13.works_def().max_target)
	var now := int(_row(v, bid).get("tgt", {}).get(item, 0))
	var want := clampi(now + way * int(STEPS[int(_state(hud, bid).step)]), 0, top)
	var r := {"text": "%s\ntarget %d\nhave %d" % [_short(item), now, _count(v, bid, item)],
		"tip": "The Works builds %s until it has the target, 0 to %d. Drones in work and in the UGV Bay count." % [String(Content.production(item).name), top]}
	r.cmd = _cmd(hud, "ugv_target", {"building_id": bid, "item": item, "count": want})
	return r


static func _back(hud, w, bid: int) -> void:
	_btn(hud, w, "ui6a", "UgvBack", func(_v): return {"text": "Back", "tip": "To the production page."}, _turn(hud, bid, "page", "main"), "", "V")


static func tech_ids(role: String) -> Array:
	var rows := Strike13.table("research")
	var out := rows.keys().filter(func(k): return String(rows[k].facility) == Ugv13.WORKS and String(rows[k].get("role", "")) == role)
	out.sort_custom(func(a, b): return [Tech13.TRACKS.find(rows[a].track), int(rows[a].tier), String(a)] < [Tech13.TRACKS.find(rows[b].track), int(rows[b].tier), String(b)])
	return out


static func _tech_card(hud, w, bid: int) -> void:
	var tab := int(_state(hud, bid).role)
	_back(hud, w, bid)
	var next := (tab + 1) % TABS.size()
	_btn(hud, w, "ui6a", "UgvTab", func(_v): return {"text": "%s\nnext: %s" % [ROLE_NAMES[TABS[tab]], ROLE_NAMES[TABS[next]]], "tip": "Shows the upgrades of the next role."}, _turn(hud, bid, "role", next), "", "F")
	var list := tech_ids(TABS[tab])
	for i in list.size():
		var id := String(list[i])
		_btn(hud, w, "ugv13", "Research_" + id, func(v): return _tech_live(hud, v, bid, id), null, "", KEYS[i] if i < KEYS.size() else "")
	_btn(hud, w, "ui6a", "UgvTechCancel", func(v):
		var r := {"text": "Cancel research\nfull refund", "tip": "Stops the running project."}
		if Tech13.active_row(v, int(hud._pf())).is_empty():
			r.why = "No upgrade is being researched."
		else:
			r.cmd = _cmd(hud, "research", {"project": "", "cancel": true, "building_id": bid})
		return r, null, "", "C")


static func progress(v, pf: int) -> int:
	var p: Dictionary = Tech13.active_row(v, pf)
	return clampi(int(100.0 * float(v.factions[pf].research.progress)), 0, 99) if not p.is_empty() else 0


static func _tech_live(hud, v, bid: int, id: String) -> Dictionary:
	var pf := int(hud._pf())
	var p: Dictionary = Strike13.def("research", id)
	var res: Dictionary = v.factions[pf].research
	var line := "%s  %ds" % [HT.cost_text(p.cost), int(p.time)]
	if (res.done as Array).has(id):
		line = "[done]"
	elif String(res.active) == id:
		line = "%d%%" % progress(v, pf)
	return {"text": "%s\n%s" % [String(p.get("short", p.name)), line], "tip": "%s\n%s\nCost: %s   Time: %d s" % [String(p.name), String(p.desc), HT.cost_text_long(p.cost), int(p.time)],
		"cmd": _cmd(hud, "research", {"project": id, "building_id": bid})}


static func _bay_card(hud, w, bid: int) -> void:
	for r in [""] + Ugv13.ROLES:
		_btn(hud, w, "ui6a", "UgvSortie_" + String(r), func(v):
			var n := Bay13.inside(_row(v, bid)).filter(func(e): return r == "" or Tech13.role(e) == r).size() if not _row(v, bid).is_empty() else 0
			var cmd := _cmd(hud, "ugv_sortie", {"building_id": bid})
			if r != "":
				cmd.role = r
			return {"text": "Sortie: %s\n%d stored" % ["all" if r == "" else String(ROLE_NAMES[r]), n], "cmd": cmd,
				"tip": "Sends them out to the rally point: the ground floor first, then the upper deck by the lift, two a trip."}, null, "", {"": "Q", "picket": "W", "skyward": "E", "breaker": "R"}[r])
	_btn(hud, w, "ui6a", "UgvAuto", func(v):
		var on := not _row(v, bid).has("noauto")
		return {"text": "Auto return\n%s" % ("on" if on else "off"), "tip": "Drones of this Bay that are badly hit or out of ammunition drive in for repair and rounds.", "cmd": _cmd(hud, "ugv_bay_auto", {"building_id": bid, "on": not on})}, null, "", "T")
	_btn(hud, w, "ui6a", "UgvIntake", func(v):
		var on := not _row(v, bid).has("noin")
		return {"text": "New drones\n%s" % ("come in here" if on else "stay outside"), "tip": "Where drones go when they roll off the Works' lines.", "cmd": _cmd(hud, "ugv_bay_intake", {"building_id": bid, "on": not on})}, null, "", "Y")
	_level_button(hud, w, bid, Bay13.BAY)
	var exits: Array = Bay13.exits(w, w.entities[bid])
	for x in exits:
		var xid := int(x.id)
		_btn(hud, w, "ugv13", "UgvDeploy_%d" % xid, func(v): return _exit_live(hud, v, bid, xid), null, "", "U")
	if exits.is_empty():
		_btn(hud, w, "ui6a", "UgvDeploy_none", func(_v): return {"text": "Tunnel deploy", "tip": "Sends the stored drones underground.",
			"why": "Needs one of your UNDERSTRIKE entrances or FOBs within %d tiles." % int(Bay13.bdef().abilities.tunnel_deploy.max_range_tiles)})


static func _exit_live(hud, v, bid: int, xid: int) -> Dictionary:
	var x = v.entities.get(xid)
	if x == null or not v.entities.has(bid):
		return {"text": "Tunnel deploy", "why": "That exit is gone."}
	var s := roundi(float(Bay13.transit_ticks(v.entities[bid], x)) / SimWorld.TICK_RATE)
	var where := String(SimWorld.Network13.bunker_name(v, xid))   # "" without the bunker network
	if where == "":
		where = "FOB" if String(x.def).contains("fob") else "bunker"
	return {"text": "Tunnel: %s\n%d tiles, %d s" % [where, roundi(Vector2(x.pos).distance_to(v.entities[bid].pos)), s], "tip": "All stored drones drive to this exit underground and come up %d s later with a relay node beside them." % s,
		"cmd": _cmd(hud, "ugv_deploy", {"building_id": bid, "exit_id": xid})}


# ================================================================ drones
static func drones(w, ids: Array, pf: int) -> Array:
	return ids.map(func(i): return w.entities.get(int(i))).filter(func(e): return e != null and e.kind == "unit" and int(e.owner) == pf and Ugv13.is_drone(e.def))


## hud.gd _add_unit_buttons (cards of units, with or without builders among them).
static func add_units(hud, ids: Array) -> void:
	var w = hud._world()
	if w == null or not Strike13.on(w):
		return
	var pf := int(hud._pf())
	var list := drones(w, ids, pf)
	if list.is_empty():
		return
	var mine := {"unit_ids": list.map(func(e): return int(e.id))}
	var has := func(v, key: String) -> bool: return drones(v, mine.unit_ids, pf).all(func(e): return e.get("ugv13", {}).has(key))
	_btn(hud, w, "ui6a", "UgvHome", func(_v): return {"text": "Return\nto the Works", "tip": "Drives home, with or without a link.", "cmd": _cmd(hud, "ugv_home", mine)}, null, "", "R")
	_btn(hud, w, "ui6a", "UgvStore", func(_v): return {"text": "Into the Bay\nrepair, rearm", "tip": "Drives into the UGV Bay: safe there, repaired and rearmed. A right click on a Bay does the same.", "cmd": _cmd(hud, "ugv_store", mine)}, null, "", "V")
	_btn(hud, w, "ui6a", "UgvHold", func(v):
		var on: bool = has.call(v, "hold")
		return {"text": "No link:\n%s" % ("stay put" if on else "drive home"), "tip": "What a drone does after it lost its link for a while.", "cmd": _cmd(hud, "ugv_hold", mine.merged({"on": not on}))}, null, "", "N")
	var roles := {}
	for e in list:
		roles[Tech13.role(e)] = true
	if roles.has("breaker"):
		_btn(hud, w, "ui6a", "UgvBrace", func(v):
			var up: bool = drones(v, mine.unit_ids, pf).filter(func(e): return Tech13.role(e) == "breaker").all(func(e): return bool(e.get("deployed", false)) or int(e.get("setup_left", 0)) > 0)
			return {"text": "Stow legs\nto drive" if up else "Brace\nto fire", "tip": "A Breaker fires its missiles only with its legs down.", "cmd": _cmd(hud, "ugv_brace", mine.merged({"on": not up}))}, null, "", "E")   # the deploy key, unless mortars in the selection hold it
		_btn(hud, w, "ui6a", "UgvLoiter", func(v): return _loiter_live(hud, v, mine), func(): hud.mv.g4b.arm("ugv_loiter", mine), "", "T")
	_btn(hud, w, "ui6a", "UgvSilent", func(_v): return {"text": "Silent Drive\n15 s", "tip": "Harder to see and a little faster for 15 s; firing gives it away.", "cmd": _cmd(hud, "ugv_silent", mine)}, null, "", "U")
	_btn(hud, w, "ui6a", "UgvFiber", func(v):
		var on: bool = has.call(v, "fb")
		return {"text": "Cable: %s\n12 tiles" % ("laid" if on else "off"), "tip": "Cannot be jammed, but reaches only 12 tiles from the Works and may break on rough ground.", "cmd": _cmd(hud, "ugv_fiber", mine.merged({"on": not on}))}, null, "", "C")


## The button only arms the click; its reason is the sim's for the place the first ready Breaker stands on (research, reload).
static func _loiter_live(hud, v, mine: Dictionary) -> Dictionary:
	var r := {"text": "Loitering\nmunitions", "tip": "Click, then click the target: two munitions fly there and dive on the ground target they find."}
	var list := drones(v, mine.unit_ids, int(hud._pf())).filter(func(e): return Tech13.role(e) == "breaker")
	if not list.is_empty():
		var why := ""
		for e in list:
			why = String(v.preview_command(_cmd(hud, "ugv_loiter", mine.merged({"target": Vector2(e.pos)}))))
			if why == "" or not why.begins_with("Out of range"):
				break
		r.why = why
	return r


## "" or the words for the link of these drones, e.g. "Drones: 5 linked, 2 without a link (jammed)".
static func link_text(w, list: Array) -> String:
	if list.is_empty():
		return ""
	var lost := list.filter(func(e): return e.get("ugv13", {}).has("lt"))
	if lost.is_empty():
		return "Link: good" if list.size() == 1 else "Drones: %d linked" % list.size()
	var why := link_why(w, lost)
	return "No link: %s" % why if list.size() == 1 else "Drones: %d linked, %d without a link (%s)" % [list.size() - lost.size(), lost.size(), why]


static func link_why(w, lost: Array) -> String:
	var jam := lost.filter(func(e): return Ugv13.jammed(w, e)).size()
	return "jammed" if jam == lost.size() else "too far from a relay" if jam == 0 else "jammed or too far from a relay"


## On an officer's card: which of the members are off the map, "   1 in UGV Bay", "" when none is.
static func indoors_text(w, members: Array) -> String:
	var home: Dictionary = Strike13.indoors(w)
	var s := ""
	for d in [[Bay13.BAY, "UGV Bay"], [SimWorld.Jugg13.HANGAR, "Hangar"]]:
		var n := members.filter(func(i): return home.get(int(i), "") == d[0]).size()
		if n > 0:
			s += "   %d in %s" % [n, d[1]]
	return s


# ================================================================ refresh
## hud.gd _update_card_state, before the reasons are asked.
static func refresh(hud, mode: String, ents: Array, w) -> void:
	if w == null or ents.is_empty() or not Strike13.on(w):
		return
	for rec in hud._card_buttons:
		if not rec.has("live"):
			continue
		var r: Dictionary = rec.live.call(w)
		if rec.btn.text != String(r.text):
			rec.btn.text = String(r.text)
		rec.tip = String(r.get("tip", ""))
		rec.why = String(r.get("why", ""))
		rec.erase("cmd")
		if r.has("cmd"):
			rec.cmd = r.cmd
	var t := ""
	if mode == "building" and _is_ours(hud, w, ents[0]):
		t = title(hud, w, ents[0])
	elif mode == "units" or mode == "engineer":
		var l := link_text(w, drones(w, ents.map(func(e): return int(e.id)), int(hud._pf())))
		if l != "" and mode == "units":
			t = "ORDERS   " + l
	if t != "" and hud._card_title.text != t:
		hud._card_title.text = t


static func title(hud, w, b: Dictionary) -> String:
	var row := _row(w, int(b.id))
	if row.is_empty():
		return String(Content.building(b.def).name).to_upper()
	var lvl := int(row.lvl)
	if b.def == Bay13.BAY:
		var s := "UGV BAY  LEVEL %d   Ground floor %d/%d" % [lvl, Bay13.used(row.g), int(Bay13.bdef().slots_ground)]
		if Bay13.deck_bays(row) > 0:
			s += "   Upper deck %d/%d" % [row.d.size(), Bay13.deck_bays(row)]
		var ride: int = row.lift.e.size() + row.o.size()   # the buttons count them too
		if ride > 0:
			s += "   On the lift %d" % ride
		var fix: int = row.g.filter(func(e): return e.ugv13.has("sv")).size()
		return s + ("   In service %d" % fix if fix > 0 else "")
	var p := _state(hud, int(b.id))
	if p.page == "tech":
		var a := Tech13.active_row(w, int(hud._pf()))
		return "UPGRADES: %s" % String(ROLE_NAMES[TABS[int(p.role)]]).to_upper() + ("   Researching %s %d%%" % [String(a.name), progress(w, int(hud._pf()))] if not a.is_empty() else "")
	var lines := []
	for i in row.ln.size():
		var l: Dictionary = row.ln[i]
		lines.append("Line %d: %s" % [i + 1, "idle" if l.is_empty() else "%s %d%%" % [_short(String(l.item)), int(100.0 - 100.0 * float(l.left) / float(l.total))]])
	var head := "FLEET TARGETS" if p.page == "fleet" else "UGV WORKS  LEVEL %d" % lvl
	var why := "Paused by order." if row.has("off") else String(b.get("status", ""))
	return head + "   " + "   ".join(lines) + ("   " + why if why != "" else "")


# ================================================================ orders on the map
## Right click with drones on an own finished UGV Bay (match_view.gd _command_smart): they drive in, the others move there.
static func smart(mv, w, pf: int, t, units: Array) -> bool:
	if w == null or t == null or not Strike13.on(w) or String(t.get("kind", "")) != "building" or String(t.def) != Bay13.BAY or int(t.owner) != pf or not bool(t.built):
		return false
	var ids := drones(w, units, pf).map(func(e): return int(e.id))
	if ids.is_empty():
		return false
	var cmd := {"type": "ugv_store", "issuer": pf, "unit_ids": ids, "building_id": int(t.id)}
	var why := String(w.preview_command(cmd))
	if why != "":
		mv.g2.flash(why)
		return true
	mv.issue(cmd)
	var rest := units.filter(func(i): return not ids.has(int(i)))
	if not rest.is_empty():
		mv.issue({"type": "move", "unit_ids": rest, "target": Vector2(t.pos)})
	mv.fx_layer.add_marker(Vector2(t.pos), C_DRONE)
	return true


## After an attack order: which of these drones will not follow it, and why ("" = all do).
static func attack_text(w, pf: int, units: Array) -> String:
	if w == null or not Strike13.on(w):
		return ""
	var lost := drones(w, units, pf).filter(func(e): return e.get("ugv13", {}).has("lt"))
	if lost.is_empty():
		return ""
	return "%s no link (%s) and does not attack: it only returns fire." % ["This drone has" if lost.size() == 1 else "Each of %d drones has" % lost.size(), link_why(w, lost)]


static func attack_note(mv, w, pf: int, units: Array) -> void:
	var s := attack_text(w, pf, units)
	if s != "":
		mv.g2.flash(s, 4.0)


# ================================================================ alerts
## True when the event is one of ours (hud.gd _on_events).
static func on_event(hud, w, pf: int, ev: Dictionary) -> bool:
	var type := String(ev.get("type", ""))
	if not type.begins_with("Ugv"):
		return false
	if int(ev.get("owner", -1)) != pf:
		return true
	var e = w.entities.get(int(ev.get("id", ev.get("building_id", -1))))
	var at = Vector2(e.pos) if e != null else null
	match type:
		"UgvLinkLost":
			if not hud._throttled("ugv_link", 20 * 8, w):
				hud._push_alert("A drone lost its link (%s)." % ("jammed" if String(ev.why) == "jam" else "too far from a relay"), HT.YELLOW, at)
		"UgvCableCut":
			hud._push_alert("A drone's cable broke: it is back on radio.", HT.YELLOW, at)
		"UgvWorksLevel":
			hud._push_alert("%s: level %d." % [String(Content.building(String(e.def)).name) if e != null else "UGV building", int(ev.level)], HT.GREEN, at)
		"UgvBayLost":
			hud._push_alert("UGV Bay lost: %d drones got out at half health." % int(ev.count), HT.RED)
		"UgvTunnelOut":
			if not hud._throttled("ugv_tunnel", 20 * 8, w):
				hud._push_alert("Drones are out of the tunnel.", HT.GREEN, at)
	return true
