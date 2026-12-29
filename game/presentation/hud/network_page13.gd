extends RefCounted
## G13 NET-03: the Network page of the bunker card (hotkey J). `rows(w, fid)` is pure: bunkers, links and trips of the
## side, each with the words the card shows, a tooltip, and the one order that fits (a command dictionary the card
## previews, so a refused order shows its plain reason). `build(hud, e)` turns the rows into card buttons, 8 to a page.

const Network13 = preload("res://sim/systems/network13.gd")
const Switcher13 = preload("res://presentation/hud/bunker_switcher13.gd")
const Content13 = preload("res://sim/systems/content13.gd")
const Trips13 = preload("res://sim/systems/trips13.gd")
const RailPage13 = preload("res://presentation/hud/rail_page13.gd")
const MaglevPage13 = preload("res://presentation/hud/maglev_page13.gd")   # G13 slice 9
const GridPage13 = preload("res://presentation/hud/grid_page13.gd")   # G13 slice 9
const FreightPage13 = preload("res://presentation/hud/freight_page13.gd")
const Freight13 = preload("res://sim/systems/freight13.gd")
const Stock13 = preload("res://sim/systems/stock13.gd")
const FloorTypes13 = preload("res://sim/systems/floor_types13.gd")
const SHIP_WORDS := FreightPage13.SHIP_WORDS   # B-281: one table with the Stock page (FreightPage13)

const SHIP_SHORT := FreightPage13.SHIP_SHORT

const PLAYER_ENDS := ["New orders given.", "Sent to the surface.", "Trip cancelled."]   # the player's own orders: no alert (B-116)
const PER_PAGE := 8
const SHORT_UNIT_MAX := 22
const KEYS := ["Q", "W", "E", "R", "T", "Y", "U", "I"]
const PHASES := {"to_portal": "driving to the portal", "in_link": "in the link", "held": "stopped in the link",
	"returning": "turning back", "at_portal": "waiting at the portal", "to_bay": "driving to a bay"}


## Rows for side fid: [{kind: bunker | link | trip, id, text, title, sub, tip, label, cmd}]. [] when G13 is off.
## kind bunker: id = entrance id, no cmd (the button opens it). link / trip: label = the action ("" = none), cmd = its order.
static func rows(w: SimWorld, fid: int) -> Array:
	var out: Array = []
	if w == null or not Network13.plays(w, fid):
		return out
	var data := Network13.page_data(w, fid)
	var net: Dictionary = w.sys_state[Network13.KEY]
	for b in data.bunkers:
		out.append({"kind": "bunker", "id": int(b.id), "text": "%s · %d floors" % [b.name, int(b.floors)], "title": String(b.name),
			"sub": "%d floors" % int(b.floors), "tip": "Open %s." % b.name, "label": "Open", "cmd": {}})
	for l in data.links:
		out.append(_link_row(w, net, fid, l))
	for o in data.get("orders", []):
		out.append(_order_row(w, o))
	for sh in data.get("shipments", []):
		out.append(_ship_row(w, sh, data.trips))
	for t in data.trips:
		out.append(_trip_row(w, net, t))
	return out


## Slice 2 (D14): "Keep 200 fuel at Bunker 2 · from Bunker 1 · <plan>". The row opens that bunker's Stock page.
static func _order_row(w: SimWorld, o: Dictionary) -> Dictionary:
	var text := "Keep %d %s at %s · from %s" % [int(o.amount), FreightPage13.key_words(String(o.key)), Network13.bunker_name(w, int(o.bunker)),
		FreightPage13.source_name(w, o.source)]
	var plan := String(o.get("plan", ""))
	if plan != "":
		text += " · " + plan
	var at := Switcher13.label_of(Network13.bunker_name(w, int(o.bunker)))
	return {"kind": "order", "id": int(o.id), "bunker": int(o.bunker), "key": String(o.key), "text": text,   # B-126: the button is one line, the tooltip the whole row
		"title": "Keep %d %s B%s" % [int(o.amount), short_name(String(o.key)), at], "sub": "",
		"tip": text + "\n" + (plan if plan != "" else "Keep level met or goods are on the way."), "label": "", "cmd": {}}


## A good's name at button width ("Rare metals" is "Rare" there).
static func short_name(key: String) -> String:
	return FreightPage13.short_name(key)


## B-250 / B-264 / B-265 (orch ruling): a reason at button width is at most two short lines that name the blocker (if any) and what is blocked:
## "Waiting: a parked MB-10 Leviathan blocks the way to the lift." -> "MB-10 Leviathan (lift)". The lead words (Waiting, Stopped, Turned back) are dropped: the phase words
## on the row already say it. Every reason the sim makes is in _BLOCK_MARKS, _EXACT or _FRAMES; an unknown one is cut at a word boundary that still reads as a phrase. The whole sentence is in the tooltip.
const REASON_MAX := 32
const _LEADS := ["Making way: ", "Waiting at the portal: ", "Waiting: ", "Stopped: ", "Turned back again: ", "Turned back: "]
## [tail, what it blocks, the same in one word for a long vehicle name]
const _BLOCK_MARKS := [[" blocks the way to its bay.", "its bay", "bay"], [" blocks the way to the portal.", "portal", "portal"], [" blocks the way to the lift.", "lift", "lift"],
	[" covers the lift landing.", "lift landing", "landing"], [" stands in the portal's lane.", "portal lane", "lane"], [" blocks its way.", "its way", "way"]]
const NAME_LONG := 16   # a vehicle name longer than this takes the one-word form of what it blocks, to stay in two lines
## B-325 / B-326: [words behind "the <vehicle>", what to say in brackets, the same in one word for a long name]
const _NAMED := [[" goes first across the hall.", "goes first, hall", "hall"], [" is driving across the hall.", "crossing the hall", "hall"], [" needs to pass.", "to pass first", "passes"],
	[" and this vehicle block each other", "no room to pass", "no room"], [" is on Hold", "on Hold", "Hold"],
	[" finds no clear bay on another floor.", "no clear bay", "no bay"], [" is turning in front of it.", "turning, portal", "turning"], [" is standing in front of it.", "at the portal", "portal"],
	[" is working at the mouth.", "working, mouth", "mouth"], [" is in the mouth.", "in the mouth", "mouth"], [" is coming out of the portal.", "leaving portal", "portal"],
	[" is standing at the portal eye.", "at portal eye", "eye"], [" is driving clear of the portal eye.", "clearing the eye", "eye"],
	[" is driving by the portal eye.", "passing the eye", "eye"]]
const _EXACT := {
	"the way to the portal is blocked.": "Way to the portal blocked",
	"another vehicle is driving across the hall.": "Another vehicle crossing the hall",
	"another vehicle goes first across the hall.": "Another vehicle goes first (hall)",
	"a vehicle is turning in front of it.": "A vehicle turns in front of it",
	"a borer is working at the mouth.": "Borer working at the mouth",
	"another vehicle is in the mouth.": "Another vehicle in the mouth",
	"a vehicle is coming out of the portal.": "Vehicle coming out of portal",
	"a vehicle is standing at the portal eye.": "Vehicle at the portal eye",
	"a vehicle is driving clear of the portal eye.": "Vehicle clearing the portal eye",
	"a vehicle is driving by the portal eye.": "Vehicle passing the portal eye",
	"the link is blocked.": "Link blocked",
	"the way ahead is held by the enemy.": "Way ahead held by the enemy",
	"no open way to go on.": "No open way forward",
	"both ends of the tunnel are in enemy hands.": "Both tunnel ends in enemy hands",
	"one end of the tunnel was destroyed and the other is in enemy hands.": "One end gone, other held",
	"the link is full: waiting at the portal.": "Link full, waiting at the portal",
	"going on through the link.": "Going on through the link",
	"the portal floor is busy: wait for the vehicle ahead.": "Portal floor busy: vehicle ahead",
}
const _FRAMES := [["the link is blocked ahead (", "). Waiting.", "Link blocked ahead (%s)"], ["no power for the lift in ", ".", "No lift power in %s"],
	["no free bay on ", ".", "No free bay on %s"], ["there is no open link to ", ".", "No open link to %s"], ["moving ", " off this floor.", "Moving %s away"],
	["", " is held by the enemy.", "%s held by enemy"], ["", " is in enemy hands.", "%s in enemy hands"], ["", " is being restored.", "%s being restored"]]
const _DANGLING := ["a", "an", "the", "of", "in", "at", "to", "on", "by", "for", "is", "are", "was", "and", "or", "no", "with", "from", "into", "than"]
const _FIT_WAIT := " waits in the lift: a parked "   # the full-floor fit-out line (fullfloor13.gd): "the <carrier> waits in the lift: a parked <name> covers B3's lift landing."


static func _upfirst(s: String) -> String:
	return s.substr(0, 1).to_upper() + s.substr(1)


static func clip_reason(reason: String) -> String:
	var body := reason
	for lead in _LEADS:
		if body.begins_with(String(lead)):
			body = body.trim_prefix(String(lead))
			break
	var low := body.substr(0, 1).to_lower() + body.substr(1)
	if low.begins_with("a parked "):
		for m in _BLOCK_MARKS:
			if low.ends_with(String(m[0])):
				var name := _upfirst(low.trim_prefix("a parked ").trim_suffix(String(m[0])))
				return "%s (%s)" % [name, m[2] if name.length() > NAME_LONG else m[1]]
	for art in ["a ", "an "]:   # B-273: "a IFV" was wrong: "an IFV is passing."
		if low.begins_with(art) and low.ends_with(" is passing."):
			return "%s passing" % _upfirst(low.trim_prefix(art).trim_suffix(" is passing."))
	for m in _NAMED:   # B-325 / B-326: "the <vehicle> ..."
		for art in ["the ", "a parked "]:
			var at := low.find(String(m[0]))
			if low.begins_with(art) and at > art.length():
				var who := _upfirst(low.substr(art.length(), at - art.length()))
				return "%s (%s)" % [who, m[2] if who.length() > NAME_LONG else m[1]]
	if _EXACT.has(low):
		return String(_EXACT[low])
	if low.begins_with("the ") and low.contains(_FIT_WAIT) and low.ends_with(" lift landing."):
		return "%s (lift landing)" % _upfirst(low.get_slice(_FIT_WAIT, 1).get_slice(" covers B", 0))
	for f in _FRAMES:
		if low.begins_with(String(f[0])) and low.ends_with(String(f[1])) and low.length() > String(f[0]).length() + String(f[1]).length():
			return String(f[2]) % body.substr(String(f[0]).length(), body.length() - String(f[0]).length() - String(f[1]).length())
	return _phrase_cut(_upfirst(body.trim_suffix(".")))


## The reason line of a trip button: clip_reason when that says it whole, "" for a sentence it had to cut. Half a sentence tells nothing and makes the button
## higher than the row, so that one is read in the tooltip (the whole row text), like a paused bore's on its link button.
static func face_reason(reason: String) -> String:
	var short := clip_reason(reason)
	return "" if short.ends_with("…") else short


## An unknown reason: whole when short, else cut at a word boundary with the dangling little words dropped, so it still reads as a phrase.
static func _phrase_cut(s: String) -> String:
	if s.length() <= REASON_MAX:
		return s
	var words := s.substr(0, REASON_MAX).split(" ")
	words.remove_at(words.size() - 1)   # the last word may be cut in two
	while words.size() > 1 and (String(words[words.size() - 1]).to_lower() in _DANGLING or String(words[words.size() - 1]).ends_with(":")):
		words.remove_at(words.size() - 1)
	return " ".join(words).strip_edges().trim_suffix(",") + "…"


## Slice 2 (D14): "Bunker 1 -> Bunker 2 · 6 pallets fuel · moving 40 % · reason". Cancel Order while it waits for a carrier.
static func _ship_row(w: SimWorld, sh: Dictionary, trips: Array) -> Dictionary:
	var goods: Dictionary = sh.get("goods", {})
	if goods.is_empty():
		goods = sh.get("want", {})
	var parts: Array = ["%s -> %s" % [Network13.bunker_name(w, int(sh.from)), Network13.bunker_name(w, int(sh.to))]]
	var key := String(goods.keys()[0]) if not goods.is_empty() else ""
	var pallets := ceili(float(int(goods[key])) / float(Freight13.pallet_size())) if key != "" else 0
	if key != "":
		parts.append("%d pallet%s %s" % [pallets, "" if pallets == 1 else "s", FreightPage13.key_words(key)])
	var state := FreightPage13.ship_state(w, sh)   # B-339: "hold" while its carrier is on Hold
	var words := String(SHIP_WORDS.get(state, state))
	if state == "moving":
		for t in trips:
			if int(t.id) == int(sh.get("trip", -1)):
				words += " %d %%" % int(t.percent)
	parts.append(words)
	if String(sh.get("reason", "")) != "":
		parts.append(String(sh.reason))
	var text := " · ".join(parts)
	var order: Dictionary = (w.sys_state[Network13.KEY].get("orders", {}) as Dictionary).get(int(sh.get("order", -1)), {})
	var cancel := not order.is_empty()   # B-259: the standing order can be cancelled in any shipment state; goods already on their way still arrive (Freight13 _apply_keep)
	var legs := "B%s>B%s" % [Switcher13.label_of(Network13.bunker_name(w, int(sh.from))), Switcher13.label_of(Network13.bunker_name(w, int(sh.to)))]
	var what := "%s %s" % [short_name(key), legs] if key != "" else legs
	if pallets > 0:
		what += " x%d" % pallets   # B-267: two shipments under one order differ in size and state, both on the face
	return {"kind": "shipment", "id": int(sh.id), "text": text, "title": what, "sub": ("Cancel Order\n%s" % String(SHIP_SHORT.get(state, state))) if cancel else "",
		"tip": ("Cancel the standing order behind this shipment. Goods already on their way still arrive.\n" if cancel else "Shipment.\n") + text, "label": "", "cancel": cancel,
		"cmd": {"type": "network13_keep", "building_id": int(order.get("bunker", -1)), "key": String(order.get("key", "")), "amount": 0, "source": null} if cancel else {}}


static func _link_row(w: SimWorld, net: Dictionary, fid: int, l: Dictionary) -> Dictionary:
	var state := String(l.state)
	var words: String = state
	if state == "boring":
		words = "boring %d/%d" % [int(l.done), int(l.length)]
		if String(l.pause) != "":
			words += " (%s)" % String(l.pause)
	elif state in ["blocked", "collapsed"] and String(l.reason) != "":
		words += " (%s)" % String(l.reason)
	var clearing: bool = state == "blocked" and (net.links.get(int(l.id), {}) as Dictionary).has("clear")
	if clearing:
		words = "reopening %d%%" % clear_percent(net.links[int(l.id)])
	var parts: Array = ["%s - %s" % [l.a_name, l.b_name], "%d tiles" % int(l.length), words]
	if state != "boring" and state != "severed":
		parts.append("lined" if bool(l.lined) else "unlined")
	if int(l.max_hp) > 0:
		parts.append("hp %d/%d" % [int(l.hp), int(l.max_hp)])
	var row := {"kind": "link", "id": int(l.id), "text": " · ".join(parts), "title": "Link %s - %s" % [Switcher13.label_of(String(l.a_name)), Switcher13.label_of(String(l.b_name))],
		"sub": " · ".join(parts.slice(1)), "tip": "", "label": "", "cmd": {},
		"short": "%s: %s" % [link_tag(l), short_state(l)], "state": state}
	var link: Dictionary = net.links.get(int(l.id), {})
	var job: Dictionary = link.get("bore", {})
	if clearing:   # B-220: crews are on it; the order is refused ("already clearing") so the button shows the reason, not a second Reopen offer
		row.short = "%s: Reopening %d%%" % [link_tag(l), clear_percent(link)]
		row.label = "Reopening"
		row.tip = "Crews are clearing the cave-in: %d%% done. Nothing more to do." % clear_percent(link)
		row.cmd = _end_cmd(w, net, fid, link, "network13_reopen_link", "")
		return row
	if state == "boring" and String(l.pause) != "":
		row.label = "Resume Bore"
		row.tip = "The Leviathan on this floor bores a link to the other bunker: %d tiles, %d ore a tile." % [int(l.length), bore_ore()]
		row.cmd = _cmd(w, net, fid, "network13_connect", int(job.get("from", link.get("a", -1))), {"portal_id": int(job.get("from", -1)),
			"to_portal_id": -1, "link_id": int(l.id)}, "gallery")
	elif state == "open" and not bool(l.lined):
		row.label = "Line Link"
		row.tip = line_tip()
		row.cmd = _end_cmd(w, net, fid, link, "network13_line_link", "lining")
	elif state == "blocked" or state == "collapsed":
		row.label = "Reopen Link"
		row.tip = clear_tip() if state == "blocked" else rebore_tip()
		row.cmd = _end_cmd(w, net, fid, link, "network13_reopen_link", "gallery" if state == "collapsed" else "")
	return row


## The words a link button carries so it keeps the normal button height; the whole row text goes to the tooltip.
## What a link row with no order says, by state (B-013).
static func idle_words(state: String) -> String:
	match state:
		"boring":
			return "This link is still being bored: nothing to do until it opens."
		"severed":
			return "This link is severed: it closes when the last vehicle inside has left it."
	return "This link is open and lined: nothing to do."


static func link_tag(l: Dictionary) -> String:
	return "L%s-%s" % [Switcher13.label_of(String(l.a_name)), Switcher13.label_of(String(l.b_name))]


static func short_state(l: Dictionary) -> String:
	var state := String(l.state)
	if state == "boring":
		return "Boring %d/%d%s" % [int(l.done), int(l.length), ", paused" if String(l.pause) != "" else ""]
	if state == "severed":
		return "Severed"
	if state == "open":
		return "Open, lined" if bool(l.lined) else "Open"
	return state.capitalize()


## "MB-10 Leviathan" -> "Leviathan"; a longer name keeps all its words and is ellipsized, never cut to its first word (B-147).
static func short_unit(name: String) -> String:
	var words := name.split(" ", false)
	if words.size() > 1 and words[0].begins_with("MB-"):
		words.remove_at(0)
	var out: String = " ".join(words)
	if out.length() > SHORT_UNIT_MAX:
		out = out.left(SHORT_UNIT_MAX - 1).strip_edges() + "…"
	return out


static func short_phase(t: Dictionary) -> String:
	var phase := String(t.phase)
	if phase == "in_link":
		return "in link %d%%" % int(t.percent)
	return {"to_portal": "to portal", "held": "held", "returning": "returning", "at_portal": "at portal", "to_bay": "to bay"}.get(phase, phase)


## s2-dbg46 (dbg44 warn network_page.cancel_via): the bunker a Cancel Trip of `trip` is issued from: the one the vehicle is in now, read as the sim
## reads it (_trip_bunker), when its side holds that bunker; else Network13.cancel_via.
## An arrival waiting at its destination portal can only be stopped from that bunker (Trips13._cancel_error), so the page must not issue it from
## the bunker the trip came from. -1 for no trip.
static func cancel_bunker(w: SimWorld, trip: Dictionary) -> int:
	if trip.is_empty():
		return -1
	var at := _trip_bunker(w.sys_state[Network13.KEY], trip)
	if int(w.entities.get(at, {}).get("owner", -1)) == int(trip.owner):
		return at
	return Network13.cancel_via(w, trip)


static func _trip_row(w: SimWorld, net: Dictionary, t: Dictionary) -> Dictionary:
	var phase := String(t.phase)
	var words: String = String(PHASES.get(phase, phase))
	if phase == "in_link":
		words += " %d %%" % int(t.percent)
	var parts: Array = ["%s -> %s" % [t.unit_name, t.to_name], words]
	if String(t.reason) != "":
		parts.append(String(t.reason))
	var trip: Dictionary = net.trips.get(int(t.id), {})
	return {"kind": "trip", "id": int(t.id), "reason": String(t.reason), "text": " · ".join(parts), "title": "%s -> %s" % [t.unit_name, t.to_name],
		"sub": " · ".join(parts.slice(1)), "tip": "Stop the trip.", "label": "Cancel Trip",
		"short": "%s > %s, %s" % [short_unit(String(t.unit_name)), Switcher13.label_of(String(t.to_name)), short_phase(t)],
		"cmd": {"type": "network13_cancel_trip", "building_id": cancel_bunker(w, trip), "trip_id": int(t.id)}}


## The order for a link action issued from the own, live end of `link` whose portal floor has the needed borer; else the first
## own live end, so the validator names what to park. Never an end the player does not own.
static func _end_cmd(w: SimWorld, net: Dictionary, fid: int, link: Dictionary, type: String, need: String) -> Dictionary:
	var fallback := {}
	for pid in [int(link.get("a", -1)), int(link.get("b", -1))]:
		var bunker := int(net.portals.get(pid, {}).get("bunker", -1))
		if int(net.bunkers.get(bunker, {}).get("owner", -1)) != fid or not w.entities.has(bunker):
			continue
		var cmd := _cmd(w, net, fid, type, pid, {"link_id": int(link.id)}, need)
		if need == "" or int(cmd.vehicle_id) >= 0:
			return cmd
		if fallback.is_empty():
			fallback = cmd
	return fallback


## An order for a link row: the portal `portal_id`'s bunker issues it, with a borer of `need` parked on that portal's floor
## (-1 when none is: the validator then says which one to park). need: "gallery" = Leviathan-class, "lining" = Atlas-class.
static func _cmd(w: SimWorld, net: Dictionary, fid: int, type: String, portal_id: int, extra: Dictionary, need: String) -> Dictionary:
	var portal: Dictionary = net.portals.get(portal_id, {})
	var cmd := {"type": type, "building_id": int(portal.get("bunker", -1)), "vehicle_id": -1}
	cmd.merge(extra)
	var e: Dictionary = w.entities.get(int(portal.get("bunker", -1)), {})
	if need != "" and not e.is_empty():
		for floor in e.get("understrike_floors", []):
			if int(floor.id) != int(portal.get("floor_id", -2)):
				continue
			for u in floor.get("vehicles", []):
				if _is_borer(String(u.def), need):
					cmd.vehicle_id = int(u.id)
					break
	return cmd


static func _is_borer(def_id: String, need: String) -> bool:
	var d: Dictionary = Content.unit(def_id)
	if need == "gallery":
		return int(d.get("understrike_support", {}).get("vehicle_gallery", 0)) > 0
	return int(d.get("understrike_lining_ore", 0)) > 0


## The rows one card page shows, and how many pages there are.
static func page_rows(all: Array, page: int) -> Dictionary:
	var pages := maxi(1, ceili(float(all.size()) / PER_PAGE))
	page = clampi(page, 0, pages - 1)
	return {"rows": all.slice(page * PER_PAGE, (page + 1) * PER_PAGE), "page": page, "pages": pages}


## A card signature part: changes when a row's words change, so the card rebuilds (bunker_hud.sig can add it).
static func sig(w: SimWorld, fid: int) -> String:
	var parts: Array = []
	for r in rows(w, fid):
		parts.append(String(r.text))
	return "|".join(parts)


## Add the Network page buttons to the card (hud.gd _build_bunker_card, page "network"): a button per row, "<" ">" when
## more than 8, Back. Page number kept as hud meta "net13_page".
static func build(hud, e: Dictionary) -> void:
	var w: SimWorld = hud._world()
	if w == null:
		return
	var all := rows(w, hud._pf())
	var paged := page_rows(all, int(hud.get_meta("net13_page", 0)))
	var counts := {"bunker": 0, "link": 0, "trip": 0, "order": 0, "shipment": 0}
	for r in all:
		counts[String(r.kind)] += 1
	hud._card_title.text = "NETWORK  ·  %d bunker%s  ·  %d link%s  ·  %d trip%s" % [counts.bunker, "" if counts.bunker == 1 else "s",
		counts.link, "" if counts.link == 1 else "s", counts.trip, "" if counts.trip == 1 else "s"]
	if counts.order + counts.shipment > 0:
		hud._card_title.text += "  ·  %d order%s  ·  %d shipment%s" % [counts.order, "" if counts.order == 1 else "s", counts.shipment, "" if counts.shipment == 1 else "s"]
	var rows_now: Array = paged.rows
	for i in rows_now.size():
		_row_button(hud, e, rows_now[i], KEYS[i])
	if int(paged.pages) > 1:
		_page_button(hud, "<", ",", int(paged.page) - 1)
		_page_button(hud, ">", ".", int(paged.page) + 1)
	RailPage13.tab_button(hud)   # G13 slice 4: the Rail tab
	MaglevPage13.tab_button(hud)   # G13 slice 9: the Maglev tab
	GridPage13.tab_button(hud)   # G13 slice 9: the Grid tab
	var back = hud._card_button("Back", "floor controls", "J", "")
	back.pressed.connect(hud.bunker.set_page.bind(hud, "floor"))
	hud._register_hotkey("J", back)
	hud._card_buttons.append({"btn": back, "kind": "ui6a", "tip": "Floor controls."})


static func _row_button(hud, e: Dictionary, r: Dictionary, key: String) -> void:
	var title := String(r.title)
	var sub := String(r.sub)
	var tip := String(r.tip)
	if r.kind != "bunker" and r.kind != "order" and r.kind != "shipment":
		title = String(r.label) if String(r.label) != "" else String(r.title)
		sub = String(r.short)
		var why := face_reason(String(r.get("reason", ""))) if r.kind == "trip" else ""
		if why != "":   # B-244: a held carrier's reason sits under the row, not only in an alert
			sub += "\n" + why   # B-250: one short line; the whole reason is in the tooltip (r.text) and on the carrier card
		if String(r.label) == "" and r.kind == "link":
			sub = sub.get_slice(": ", 1)
		tip = (tip + "\n" if tip != "" else "") + String(r.text)
	var btn = hud._card_button(title, sub, key, "us_stairs" if r.kind == "bunker" else "")
	var rec := {"btn": btn, "kind": "ui6a", "tip": tip, "hk": key}
	if r.kind == "order" or r.kind == "shipment" or r.kind == "trip":   # fx100 polish: ship, order and Cancel Trip rows share the card's small font
		rec["s2"] = true   # B-250: a held trip row carries a reason line: the card's slice 2 fit gives it the small font (11), which keeps the blocker name in two lines (B-126 for the others: one text line)
	var cmd: Dictionary = r.cmd
	if r.kind == "order":   # the row opens that bunker's Stock page with the good picked
		var oid := int(r.bunker)
		var okey := String(r.key)
		btn.pressed.connect(func():
			var sw = hud._bunker_switch()
			if sw != null:
				sw.enter(oid)
			hud.set_meta(FreightPage13.META_KEY, okey)
			hud.bunker.set_page(hud, "stock")
		)
	elif r.kind == "shipment" and cmd.is_empty():
		btn.pressed.connect(func():
			hud._hint.text = "A carrier is moving these goods: nothing to do."
			hud._hint.show()
		)
	elif r.kind == "bunker":
		var id := int(r.id)
		btn.pressed.connect(func():
			var sw = hud._bunker_switch()
			if sw != null:
				sw.enter(id)
				hud.bunker.set_page(hud, "floor")
		)
	elif not cmd.is_empty():
		cmd["issuer"] = hud._pf()
		rec["cmd"] = cmd
		btn.pressed.connect(func():
			var w: SimWorld = hud._world()
			if w == null:
				return
			var reason := w.preview_command(cmd)
			if reason == "":
				hud._issue(cmd)
			else:
				hud._hint.text = reason
				hud._hint.show()
		)
	else:
		var idle := idle_words(String(r.get("state", "")))
		rec["tip"] = idle + "\n" + String(r.text)
		btn.pressed.connect(func():
			hud._hint.text = idle
			hud._hint.show()
		)
	hud._register_hotkey(key, btn)
	hud._card_buttons.append(rec)


static func _page_button(hud, title: String, key: String, to_page: int) -> void:
	var btn = hud._card_button(title, "more rows", key, "")
	btn.pressed.connect(func():
		hud.set_meta("net13_page", clampi(to_page, 0, maxi(0, ceili(float(rows(hud._world(), hud._pf()).size()) / PER_PAGE) - 1)))
		hud._card_sig = "?"
		hud._refresh()
	)
	hud._register_hotkey(key, btn)
	hud._card_buttons.append({"btn": btn, "kind": "ui6a", "tip": "More rows.", "hk": key})


# ------------------------------------------------------------------ the floor card (C14, R9)
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Links13 = preload("res://sim/systems/links13.gd")
const ArtFile13 = preload("res://presentation/art/art_file13.gd")
const CONNECT_PER_PAGE := 3
const SEND_PER_PAGE := 4
const SEND_KEYS := ["U", "I", "O", "Z"]   # P is the pause key (hud.gd), so the fourth Send is Z
const ICON_FILES := {"us_connect_bunkers": "connect_bunkers", "us_line_link": "line_link", "us_send_vehicle": "send_vehicle", "us_portal": "portal"}
static var _icons: Dictionary = {}


## Numbers in tooltips come from Content13 so they cannot go out of date (B-014).
static func bore_ore() -> int:
	return int(Content13.rule("BORE_ORE"))


static func line_ore() -> int:
	return int(Content13.rule("LINE_ORE"))


static func line_tip() -> String:
	return "The Atlas on this floor lines the link: %d ore a tile. A lined link cannot collapse." % line_ore()


## How far crews have cleared a blocked link, 0 to 99, from the sim's own link.clear.ticks (links13 counts it down from REOPEN_TICKS).
static func clear_percent(link: Dictionary) -> int:
	var total := maxi(1, int(Content13.rule("REOPEN_TICKS")))
	return clampi((total - int(link.get("clear", {}).get("ticks", total))) * 100 / total, 0, 99)


## True while the side's crews clear the very link this order's "No open link" plan names: the "reopen it" advice would tell the player to do what they
## just did (B-220). Another link clearing, or another side's crews, is not it: the advice still holds (B-225).
static func _reopening(w: SimWorld, net: Dictionary, ev: Dictionary, fid: int) -> bool:
	var order: Dictionary = net.get("orders", {}).get(int(ev.get("order_id", -1)), {})
	if order.is_empty() or typeof(order.source) == TYPE_STRING:
		return false
	var link: Dictionary = net.links.get(Freight13.broken_link_id(w, int(order.source), int(order.bunker)), {})
	return link.has("clear") and (not link.has("owner") or int(link.owner) == fid)


static func clear_tip() -> String:
	return "Crews clear the cave-in: %d ore, about %d s." % [int(Content13.rule("REOPEN_COST").ore), ceili(int(Content13.rule("REOPEN_TICKS")) * SimWorld.DT)]


static func rebore_tip() -> String:
	return "The Leviathan re-bores the collapsed tiles: %d ore a tile." % bore_ore()


static func portal_tip() -> String:
	var d := Content13.template("portal")
	var cost: Dictionary = d.cost
	return "Link portal: where a bored link meets this floor. %d-tile door, north wall. %d credits, %d ore, %d timber." % [int(d.door), int(cost.credits), int(cost.ore), int(cost.timber)]


## The four G13 command icons (assets/art/g13_portal/icons), loaded from the manifest's own files.
static func icon(id: String) -> Texture2D:
	if not ICON_FILES.has(id):
		return null
	if not _icons.has(id):
		var img := ArtFile13.image("res://assets/art/g13_portal/icons/%s.png" % ICON_FILES[id])
		_icons[id] = ImageTexture.create_from_image(img) if img != null else null
	return _icons[id]


static func floor_has_portal_work(floor: Dictionary) -> bool:
	for work in floor.get("works", []):
		if String(work.get("template", "")) == "portal":
			return true
	return false


## Own bunkers other than `e` with a finished, unlinked portal: [{entrance, portal}] nearest first (ties by id).
static func connect_targets(w: SimWorld, e: Dictionary, fid: int) -> Array:
	var net: Dictionary = w.sys_state[Network13.KEY]
	var out: Array = []
	var seen: Dictionary = {}
	var pids: Array = net.portals.keys()
	pids.sort()
	for pid in pids:
		var portal: Dictionary = net.portals[pid]
		var bunker: Dictionary = w.entities.get(int(portal.bunker), {})
		if bunker.is_empty() or int(bunker.id) == int(e.id) or int(bunker.owner) != fid or int(portal.link) >= 0 or seen.has(int(bunker.id)):
			continue
		seen[int(bunker.id)] = true
		out.append({"entrance": bunker, "portal": portal})
	out.sort_custom(func(a, b):
		var da: float = Vector2(a.entrance.cell).distance_to(Vector2(e.cell))
		var db: float = Vector2(b.entrance.cell).distance_to(Vector2(e.cell))
		return da < db if da != db else int(a.entrance.id) < int(b.entrance.id))
	return out


## Other own bunkers a vehicle can be sent to, by bunker id.
static func send_targets(w: SimWorld, e: Dictionary, fid: int) -> Array:
	var out: Array = []
	for b in Network13.bunker_list(w, fid):
		if int(b.id) != int(e.id):
			out.append(b)
	return out


## A borer of class `need` ("gallery" = Leviathan, "lining" = Atlas) parked on `floor`: the selected one first, else the first idle one, else -1.
static func borer_on(w: SimWorld, floor: Dictionary, need: String, picked: int) -> int:
	var found := -1
	for u in floor.get("vehicles", []):
		if _is_borer(String(u.def), need):
			if int(u.id) == picked:
				return picked
			if found < 0 and not Network13.busy(w, int(u.id)):
				found = int(u.id)
	return found


## The card signature part for the floor: changes when what the G13 buttons say changes (not per bored tile).
static func floor_sig(w: SimWorld, e: Dictionary, floor: Dictionary) -> String:
	if w == null or not Network13.plays(w, int(e.get("owner", -1))):
		return ""
	var net: Dictionary = w.sys_state[Network13.KEY]
	var parts: Array = [str(net.bunkers.size()), str(net.trips.size())]
	var portal := Network13.portal_on(w, e, int(floor.get("id", -1)))
	if not portal.is_empty():
		var link: Dictionary = net.links.get(int(portal.link), {})
		parts.append("%s%s%s%s" % [String(link.get("state", "-")), str(bool(link.get("lined", false))), String(link.get("bore", {}).get("pause", "")),
			str(int(link.get("bore", {}).get("borer", -2)))])
	var ids: Array = []
	for u in floor.get("vehicles", []):
		ids.append("%d%s" % [int(u.id), "b" if Network13.busy(w, int(u.id)) else ""])
	for id in net.trips:
		parts.append("%d%s" % [int(id), String(net.trips[id].phase)])
	parts.append(",".join(ids))
	for t in connect_targets(w, e, int(e.owner)):
		parts.append(str(int(t.entrance.id)))
	return "|".join(parts)


## A card button with a command: the card previews it every refresh (kind ui6a), a refused order greys it with the plain reason.
static func _cmd_button(hud, title: String, sub: String, key: String, icon_id: String, cmd: Dictionary, tip: String) -> Button:
	cmd["issuer"] = hud._pf()
	var btn: Button = hud._card_button(hud_title(title), sub, key, "")
	if title.length() > 14:
		keep_clear_of_badge(btn)
	var tex := icon(icon_id)
	if tex != null:
		btn.icon = tex
		btn.expand_icon = true
		btn.add_theme_constant_override("icon_max_width", 30)
	btn.pressed.connect(func():
		var w: SimWorld = hud._world()
		if w == null:
			return
		var reason := w.preview_command(cmd)
		if reason == "":
			hud._issue(cmd)
		else:
			hud._hint.text = reason
			hud._hint.show()
	)
	hud._register_hotkey(key, btn)
	hud._card_buttons.append({"btn": btn, "kind": "ui6a", "cmd": cmd, "tip": tip, "hk": key})
	return btn


## B-022: "Connect to Bunker 2": the number never wraps onto a line of its own (a no-break space joins it to the name).
static func hud_title(title: String) -> String:
	var i := title.rfind(" ")
	if i > 0 and title.substr(i + 1).is_valid_int():
		return title.left(i) + "\u00A0" + title.substr(i + 1)
	return title


## B-021: what a bunker vehicle is doing for a link job (boring, lining), or "".
static func job_line(w: SimWorld, u: Dictionary) -> String:
	if w == null or not Network13.plays(w, int(u.get("owner", -1))):
		return ""
	var net: Dictionary = w.sys_state[Network13.KEY]
	for lid in net.links.keys():
		var link: Dictionary = net.links[lid]
		for kind in ["bore", "lining"]:
			var job: Dictionary = link.get(kind, {})
			if job.is_empty() or int(job.get("borer" if kind == "bore" else "atlas", -1)) != int(u.id):
				continue
			if String(job.get("pause", "")) != "":
				return String(job.pause)
			if Links13.arriving(w, link):
				return "Moving to the portal"
			return "%s %d/%d tiles" % ["Boring" if kind == "bore" else "Lining", int(job.done), int(link.length)]
	return ""


## A long title wraps before the hotkey badge in the top right corner instead of running under it.
static func keep_clear_of_badge(btn: Button) -> void:
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var box := btn.get_theme_stylebox(state)
		if box is StyleBoxFlat:
			var own: StyleBoxFlat = (box as StyleBoxFlat).duplicate()
			own.content_margin_right = maxf(own.content_margin_right, 24.0)
			btn.add_theme_stylebox_override(state, own)


static func _plain_button(hud, title: String, sub: String, key: String, tip: String, action: Callable) -> Button:
	var btn: Button = hud._card_button(title, sub, key, "")
	btn.pressed.connect(action)
	hud._register_hotkey(key, btn)
	hud._card_buttons.append({"btn": btn, "kind": "ui6a", "tip": tip, "hk": key})
	return btn


static func _more(hud, meta: String, key: String, pages: int) -> void:
	_plain_button(hud, "More", "page %d of %d" % [int(hud.get_meta(meta, 0)) + 1, pages], key, "Show the next bunkers.", func():
		hud.set_meta(meta, (int(hud.get_meta(meta, 0)) + 1) % pages)
		hud._card_sig = "?"
		hud._refresh())


## The G13 buttons of the floor card (hud.gd _build_bunker_card). Rules of C14 and R9: every order has a button.
static func add_floor_buttons(hud, e: Dictionary) -> void:
	var w: SimWorld = hud._world()
	var floors: Array = e.get("understrike_floors", [])
	if w == null or not Network13.plays(w, hud._pf()) or floors.is_empty():
		return
	var fid: int = hud._pf()
	var bid := int(e.id)
	var floor: Dictionary = floors[hud._us_index(floors)]
	var net: Dictionary = w.sys_state[Network13.KEY]
	var picked: int = hud.bunker.selected_vehicle() if hud.bunker.active else -1
	_plain_button(hud, "Network", "links and trips", "J", "Bunkers, links and trips.", func():
		hud.set_meta("net13_page", 0)
		hud.bunker.set_page(hud, "network"))
	var portal := Network13.portal_on(w, e, int(floor.id))
	var link: Dictionary = net.links.get(int(portal.get("link", -1)), {})
	if not portal.is_empty():
		_portal_buttons(hud, w, e, floor, portal, link, picked)
	var group: Array = selected_vehicles(w, hud.bunker.selected_ids() if hud.bunker.active else [], fid)
	if group.size() >= 2:   # B-025: several selected: one button sends or cancels them all, and says what it left behind
		_send_group_buttons(hud, w, e, fid, group)
		_cancel_group_button(hud, w, e, group)
	else:
		_send_buttons(hud, w, e, fid, picked)
		_cancel_buttons(hud, w, e, floor, portal, picked)


static func _portal_buttons(hud, w: SimWorld, e: Dictionary, floor: Dictionary, portal: Dictionary, link: Dictionary, picked: int) -> void:
	var bid := int(e.id)
	var state := String(link.get("state", ""))
	var pid := int(portal.id)
	if link.is_empty():
		var targets := connect_targets(w, e, int(e.owner))
		var pages := maxi(1, ceili(float(targets.size()) / CONNECT_PER_PAGE))
		var page := clampi(int(hud.get_meta("net13_conn_page", 0)), 0, pages - 1)
		var veh := borer_on(w, floor, "gallery", picked)
		for t in targets.slice(page * CONNECT_PER_PAGE, (page + 1) * CONNECT_PER_PAGE):
			var far: Dictionary = t.entrance
			var name := Network13.bunker_name(w, int(far.id))
			var route := Links13.route(w, Vector2i(e.cell), Vector2i(far.cell))
			var tiles: int = maxi(0, route.cells.size() - 1)
			var pace: int = SimWorld.Design13.tile_percent(SimWorld.Design13.find_unit(w, veh), "gallery_tile")   # slice 7: Second Shift
			var secs := ceili(tiles * int(Network13.Content13.rule("BORE_TICKS")) * pace / 100 * SimWorld.DT)
			var tip := "The Leviathan on this floor bores a link to %s: %d tiles, %d ore a tile, about %d s." % [name, tiles, bore_ore(), secs]
			var cmd := {"type": "network13_connect", "building_id": bid, "portal_id": pid, "to_portal_id": int(t.portal.id), "vehicle_id": veh}
			var key := "C" if t == targets[page * CONNECT_PER_PAGE] else ""
			_cmd_button(hud, "Connect to %s" % name, "%d tiles" % tiles if tiles > 0 else "", key, "us_connect_bunkers", cmd, tip)
		if pages > 1:
			_more(hud, "net13_conn_page", "F", pages)
	elif state == "boring":
		var job: Dictionary = link.bore
		if int(job.from) == pid and (String(job.pause) != "" or int(job.borer) < 0):
			var cmd2 := {"type": "network13_connect", "building_id": bid, "portal_id": pid, "to_portal_id": -1, "vehicle_id": borer_on(w, floor, "gallery", picked)}
			_cmd_button(hud, "Resume Bore", "%d/%d tiles" % [int(job.done), int(link.length)], "C", "us_connect_bunkers", cmd2, String(job.pause) if String(job.pause) != "" else "Resume the bore.")
	elif state == "open" and not bool(link.get("lined", false)):
		var cmd3 := {"type": "network13_line_link", "building_id": bid, "link_id": int(link.id), "vehicle_id": borer_on(w, floor, "lining", picked)}
		_cmd_button(hud, "Line Link", "%d ore a tile" % line_ore(), "", "us_line_link", cmd3, line_tip())
	elif state == "blocked" or state == "collapsed":
		var collapsed := state == "collapsed"
		var cmd4 := {"type": "network13_reopen_link", "building_id": bid, "link_id": int(link.id), "vehicle_id": borer_on(w, floor, "gallery", picked) if collapsed else -1}
		_cmd_button(hud, "Reopen Link", "", "", "us_connect_bunkers", cmd4,
			rebore_tip() if collapsed else clear_tip())


static func _send_buttons(hud, w: SimWorld, e: Dictionary, fid: int, picked: int) -> void:
	if picked < 0:
		return
	var targets := send_targets(w, e, fid)
	var pages := maxi(1, ceili(float(targets.size()) / SEND_PER_PAGE))
	var page := clampi(int(hud.get_meta("net13_send_page", 0)), 0, pages - 1)
	var net: Dictionary = w.sys_state[Network13.KEY]
	for i in targets.slice(page * SEND_PER_PAGE, (page + 1) * SEND_PER_PAGE).size():
		var b: Dictionary = targets[page * SEND_PER_PAGE + i]
		var far_floor := 0
		var far_entrance: Dictionary = w.entities.get(int(b.id), {})
		for pid in net.portals:
			if int(net.portals[pid].bunker) == int(b.id):
				far_floor = _floor_number(far_entrance, int(net.portals[pid].floor_id))
				break
		var tip := "Drives to the portal, through the link, and parks in a free bay at %s (B%d)." % [b.name, maxi(1, far_floor)]
		var sent := Floor11.find_unit(e, picked)
		if Trips13.is_carrier(sent):
			tip += " The carrier takes its load with it."   # slice 2: a carrier sent by the player keeps its cargo
		var cmd := {"type": "network13_send_vehicle", "building_id": int(e.id), "vehicle_id": picked, "to_bunker": int(b.id)}.merged(RailPage13.by(hud)).merged(MaglevPage13.by(hud), true)   # slice 4: by rail or road; slice 9: by maglev
		tip += RailPage13.send_words(w, fid, int(e.id), int(b.id), sent) + MaglevPage13.send_words(w, fid, int(e.id), int(b.id), sent)
		_cmd_button(hud, "Send to %s" % b.name, "", SEND_KEYS[i], "us_send_vehicle", cmd, tip)
	if pages > 1:
		_more(hud, "net13_send_page", "M", pages)
	RailPage13.way_button(hud, w, e)   # slice 4
	MaglevPage13.way_button(hud, w, e)   # slice 9


## The parked vehicles among the selected unit ids, in any bunker of side `fid`, by id: [{id, bunker, name, unit}] (B-025).
static func selected_vehicles(w: SimWorld, ids: Array, fid: int) -> Array:
	var out: Array = []
	var sorted: Array = ids.duplicate()
	sorted.sort()
	for id in sorted:
		for b in Network13.bunker_list(w, fid):
			var ent: Dictionary = w.entities.get(int(b.id), {})
			var unit: Dictionary = SimWorld.UnderstrikeFloor11.find_unit(ent, int(id))
			if not unit.is_empty() and SimWorld.UnderstrikeFloor11.is_vehicle(ent, unit):
				var nm := short_unit(String(Content.unit(String(unit.def)).get("name", unit.def)))
				out.append({"id": int(id), "bunker": int(b.id), "name": nm, "unit": unit})   # B-072: the name the player sees, never the internal id
				break
	return out


## Plans one Send for every vehicle of `group` to bunker `to`: {orders: [cmd], names: [str], left: {reason: [names]}}.
## Each order is checked as it will be applied, with the bays and lift lanes the earlier orders of the same press already take.
static func plan_send_group(w: SimWorld, group: Array, to: int, issuer: int) -> Dictionary:
	var plan := {"orders": [], "names": [], "left": {}}
	var taken: Dictionary = {}   # floor id -> bays the orders above hold at the destination
	var lanes: Dictionary = {}   # "bunker:floor" -> riders the orders above add to a portal floor's lift lane
	var net: Dictionary = w.sys_state[Network13.KEY]
	for g in group:
		var cmd := {"type": "network13_send_vehicle", "building_id": int(g.bunker), "vehicle_id": int(g.id), "to_bunker": to, "issuer": issuer}
		var reason := "Already in %s." % Network13.bunker_name(w, to) if int(g.bunker) == to else w.preview_command(cmd)
		var rides_key := ""
		var held_floor := -1
		var held_bays := 0
		if reason == "":
			var ent: Dictionary = w.entities[int(g.bunker)]
			var unit: Dictionary = g.unit
			var route: Array = Trips13.find_route(w, int(g.bunker), to)
			var portal_floor := int(net.portals[Trips13._end_at(w, net.links[int(route[0])], int(g.bunker))].floor_id)
			if int(SimWorld.UnderstrikeFloor11.floor_of(ent, unit).id) != portal_floor:
				rides_key = "%d:%d" % [int(g.bunker), portal_floor]
				if Trips13._lane_count(w, ent, portal_floor) + int(lanes.get(rides_key, 0)) >= int(Content13.rule("LANE_LIMIT")):
					reason = "The portal floor is busy: wait for the vehicle ahead."
			if reason == "":
				held_bays = Trips13._bays(unit)
				held_floor = _free_bay_floor(w.entities[to], int(net.portals[Trips13._last_portal(w, int(g.bunker), route)].floor_id), held_bays, Trips13._lift_ok(unit), taken)
				if held_floor < 0:
					reason = Network13.bay_refusal(w, to, int(net.portals[Trips13._last_portal(w, int(g.bunker), route)].floor_id), unit, taken)
		if reason == "":
			plan.orders.append(cmd)
			plan.names.append(String(g.name))
			taken[held_floor] = int(taken.get(held_floor, 0)) + held_bays
			if rides_key != "":
				lanes[rides_key] = int(lanes.get(rides_key, 0)) + 1
		else:
			if not plan.left.has(reason):
				plan.left[reason] = []
			plan.left[reason].append(String(g.name))
	return plan


## The floor Trips13._pick_bay would choose for `bays`, counting bays `taken` by earlier orders; -1 when none is free.
static func _free_bay_floor(dest: Dictionary, portal_floor_id: int, bays: int, lift_ok: bool, taken: Dictionary) -> int:
	var order: Array = []
	var first := SimWorld.Understrike11._floor(dest, portal_floor_id)
	if not first.is_empty():
		order.append(first)
	if lift_ok:
		for f in dest.get("understrike_floors", []):
			if int(f.id) != portal_floor_id:
				order.append(f)
	for f in order:
		if not SimWorld.Understrike11.sector_operational(f) or f.has("raid"):
			continue
		if SimWorld.UnderstrikeFloor11.arrival_free(f) - int(taken.get(int(f.id), 0)) >= bays:
			return int(f.id)
	return -1


## B-072: "IFV, IFV, Atlas" -> "2 IFVs, Atlas": each name once, in first-seen order, with a count when it repeats.
static func count_names(names: Array) -> String:
	var order: Array = []
	var counts: Dictionary = {}
	for n in names:
		if not counts.has(n):
			order.append(n)
		counts[n] = int(counts.get(n, 0)) + 1
	var out: Array = []
	for n in order:
		var c := int(counts[n])
		var plural := String(n) + ("es" if String(n).ends_with("s") or String(n).ends_with("x") else "s")
		out.append(String(n) if c == 1 else "%d %s" % [c, plural])
	return ", ".join(out)


## One line for a group press: what was sent, then each reason once with the vehicles it stopped.
static func group_message(verb: String, done: Array, left: Dictionary, to_name := "") -> String:
	var parts: Array = []
	if done.is_empty():
		parts.append("Nothing %s." % verb)
	else:
		parts.append("%s %d%s: %s." % [verb.capitalize(), done.size(), " to " + to_name if to_name != "" else "", count_names(done)])
	for reason in left:
		parts.append("Not %s: %s. %s" % [verb, count_names(left[reason]), String(reason) if String(reason).ends_with(".") else String(reason) + "."])
	return " ".join(parts)


## The answer to a group press. The card line under the buttons is rewritten on the next refresh (a frame later), so the
## answer also goes to the alert feed, where it stays for the usual few seconds (B-025 on screen).
static func _say_group(hud, text: String, all_done: bool) -> void:
	hud._hint.text = text
	hud._hint.show()
	hud._push_alert(text, hud.HT.GREEN if all_done else hud.HT.YELLOW, null, "net13_group")


static func _send_group_buttons(hud, w: SimWorld, e: Dictionary, fid: int, group: Array) -> void:
	var targets: Array = []
	for b in Network13.bunker_list(w, fid):
		if not group.all(func(g): return int(g.bunker) == int(b.id)):   # a bunker they are all in is no destination
			targets.append(b)
	var pages := maxi(1, ceili(float(targets.size()) / SEND_PER_PAGE))
	var page := clampi(int(hud.get_meta("net13_send_page", 0)), 0, pages - 1)
	for i in targets.slice(page * SEND_PER_PAGE, (page + 1) * SEND_PER_PAGE).size():
		var b: Dictionary = targets[page * SEND_PER_PAGE + i]
		var plan := plan_send_group(w, group, int(b.id), fid)
		var tip := "Sends all %d selected vehicles to %s, one order each, lowest id first; each leaves from its own bunker. Any that cannot go are named with the reason." % [group.size(), b.name]
		tip += "\n" + group_message("sent", plan.names, plan.left, String(b.name))
		var btn: Button = hud._card_button(hud_title("Send %d to %s" % [group.size(), b.name]), "", SEND_KEYS[i], "")
		keep_clear_of_badge(btn)
		var tex := icon("us_send_vehicle")
		if tex != null:
			btn.icon = tex
			btn.expand_icon = true
			btn.add_theme_constant_override("icon_max_width", 30)
		var to := int(b.id)
		btn.pressed.connect(func():
			var now: SimWorld = hud._world()
			if now == null:
				return
			var go := plan_send_group(now, group, to, fid)
			for cmd in go.orders:
				hud._issue(cmd)
			_say_group(hud, group_message("sent", go.names, go.left, String(b.name)), go.left.is_empty()))
		hud._register_hotkey(SEND_KEYS[i], btn)
		hud._card_buttons.append({"btn": btn, "kind": "ui6a", "tip": tip, "hk": SEND_KEYS[i]})
	if pages > 1:
		_more(hud, "net13_send_page", "M", pages)


## Cancel Trips (X) for a selection of several vehicles, when some of them are on a trip.
static func _cancel_group_button(hud, w: SimWorld, e: Dictionary, group: Array) -> void:
	var trips: Array = []
	for g in group:
		var t := Network13.trip_of(w, int(g.id))
		if not t.is_empty():
			trips.append({"trip": t, "name": String(g.name)})
	if trips.is_empty():
		return
	var btn: Button = hud._card_button(hud_title("Cancel %d Trips" % trips.size()), "", "X", "")
	var tex := icon("us_send_vehicle")
	if tex != null:
		btn.icon = tex
		btn.expand_icon = true
		btn.add_theme_constant_override("icon_max_width", 30)
	btn.pressed.connect(func():
		var now: SimWorld = hud._world()
		if now == null:
			return
		var done: Array = []
		var left: Dictionary = {}
		for t in trips:
			var cmd := {"type": "network13_cancel_trip", "building_id": cancel_bunker(now, t.trip), "trip_id": int(t.trip.id), "issuer": hud._pf()}
			var reason := now.preview_command(cmd)
			if reason == "":
				hud._issue(cmd)
				done.append(String(t.name))
			else:
				if not left.has(reason):
					left[reason] = []
				left[reason].append(String(t.name))
		_say_group(hud, group_message("cancelled", done, left), left.is_empty()))
	hud._register_hotkey("X", btn)
	hud._card_buttons.append({"btn": btn, "kind": "ui6a", "tip": "Stops the trip of every selected vehicle that can still be stopped; the others are named with the reason.", "hk": "X"})


static func _floor_number(e: Dictionary, floor_id: int) -> int:
	var floors: Array = e.get("understrike_floors", [])
	for i in floors.size():
		if int(floors[i].id) == floor_id:
			return i + 1
	return 0


## Cancel Trip (X): for the selected vehicle that is driving to a portal, or the vehicle waiting at this floor's portal.
static func _cancel_buttons(hud, w: SimWorld, e: Dictionary, floor: Dictionary, portal: Dictionary, picked: int) -> void:
	var trip := Network13.trip_of(w, picked) if picked >= 0 else {}
	if trip.is_empty() and not portal.is_empty():
		var trips: Dictionary = w.sys_state[Network13.KEY].trips
		var ids: Array = trips.keys()
		ids.sort()
		for id in ids:   # s2-dbg46: the trip waiting at this portal, one that set off here or an arrival waiting to come out (saved ids in order)
			var t: Dictionary = trips[id]
			if int(t.owner) == int(e.owner) and String(t.phase) == "at_portal" and int(t.portal) == int(portal.id):
				trip = t
				break
	if trip.is_empty() or String(trip.phase) == "to_bay" or cancel_bunker(w, trip) != int(e.id):   # s2-dbg46: from the bunker the vehicle is in (the sim takes it only there)
		return
	var cmd := {"type": "network13_cancel_trip", "building_id": int(e.id), "trip_id": int(trip.id)}
	_cmd_button(hud, "Cancel Trip", "", "X", "us_send_vehicle", cmd, "Stop the trip; the vehicle stays in this bunker.")


## Inspector words for a vehicle on a trip ("" when it is on none, or G13 is off).
static func trip_line(w: SimWorld, u: Dictionary) -> String:
	if w == null or not Network13.plays(w, int(u.get("owner", -1))):
		return ""
	var trip := Network13.trip_of(w, int(u.id))
	if trip.is_empty():
		return ""
	var line := "On its way to %s" % Network13.bunker_name(w, int(trip.to))
	if String(trip.get("reason", "")) != "":
		line += " · " + String(trip.reason)
	elif String(trip.phase) == "to_portal":
		line += " · driving to the portal"
	return line


## Inspector line for the link portal on a floor: what the gate is doing and the state of its link.
static func portal_line(w: SimWorld, e: Dictionary, floor: Dictionary) -> String:
	if w == null or not Network13.plays(w, int(e.get("owner", -1))):
		return ""
	var portal := Network13.portal_on(w, e, int(floor.get("id", -1)))
	if portal.is_empty():
		return ""
	var link: Dictionary = w.sys_state[Network13.KEY].links.get(int(portal.link), {})
	if link.is_empty():
		var linked: Array = e.understrike_floors.filter(func(f): return int(Network13.portal_on(w, e, int(f.id)).get("link", -1)) >= 0).map(func(f): return Network13.Floor11.floor_index(e, int(f.id)) + 1)
		return "Link portal: no link yet. Connect it to another bunker." if linked.is_empty() else "Link portal: no link from here yet; this bunker's link is on B%s." % ", B".join(linked.map(func(n): return str(n)))
	var words := String(link.state)
	if words == "boring":
		var job: Dictionary = link.bore
		words = "boring %d/%d tiles" % [int(job.done), int(link.length)]
		if String(job.pause) != "":
			words += " (%s)" % String(job.pause)
	return "Link portal: %s · %d tiles%s" % [words, int(link.length), " · lined" if bool(link.get("lined", false)) else ""]


# ------------------------------------------------------------------ alerts (C14): one line per key, replaced in place
## The alert for a G13 event, or {} for none: {key, text, color: "red" | "green" | "yellow", building_id, floor_id}.
## Only the side `fid`'s links and trips speak. TripWaiting / TripReturning on a cut link only refresh that link's line.
## LinkLost and BoreFailed name their `owners` (the link is already gone): they speak only to those sides (B-015).
static func alert(w: SimWorld, ev: Dictionary, fid: int, showing: Array = []) -> Dictionary:
	if w == null or not Network13.plays(w, fid):
		return {}
	var net: Dictionary = w.sys_state[Network13.KEY]
	match String(ev.get("type", "")):
		"Network13LinkCut":
			return _cut_alert(w, net, int(ev.link_id), fid, ev)
		"Network13TripWaiting", "Network13TripReturning":
			var trip: Dictionary = net.trips.get(int(ev.trip_id), {})
			if trip.is_empty() or int(trip.owner) != fid:
				return {}
			var lid := _trip_link(trip)
			var link: Dictionary = net.links.get(lid, {})
			if lid >= 0 and String(link.get("state", "")) in ["blocked", "collapsed", "severed"]:
				var cut_line := _cut_alert(w, net, lid, fid, {})
				if cut_line.is_empty():
					return {}
				if showing.has(String(cut_line.key)):
					cut_line["quiet"] = true   # B-018: the cut line is still up: only its count is refreshed, in place
					return cut_line
				return _vehicle_cut_alert(w, net, link, trip, fid, String(ev.type) == "Network13TripReturning")
			var name := _trip_unit_name(w, fid, int(trip.id))
			var reason := String(ev.get("reason", ""))
			_sync_names(w)
			_trip_names[int(trip.id)] = name
			return _out("trip:%d" % int(trip.id), "%s · %s: %s%s" % [_trip_place(w, net, trip), name, reason, _next_step(reason)],
				"yellow", _trip_bunker(net, trip), -1)
		"Network13BorePaused":
			var l: Dictionary = net.links.get(int(ev.link_id), {})
			if not _mine(w, net, l, fid):
				return {}
			var pause := String(ev.get("reason", ""))
			return _out("bore:%d" % int(ev.link_id), "%s %s%s" % [_link_name(w, net, l), _pause_words(pause), _next_step(pause, "bore" if l.has("bore") else "lining")], "yellow", int(ev.get("building_id", -1)), -1)
		"Network13LinkOpened", "Network13LinkLined", "Network13LinkReopened":
			var l2: Dictionary = net.links.get(int(ev.link_id), {})
			if not _mine(w, net, l2, fid):
				return {}
			var what: String = {"Network13LinkOpened": "is open.", "Network13LinkLined": "is lined: it cannot collapse.", "Network13LinkReopened": "is open again."}[String(ev.type)]
			return _out("link:%d:%s" % [int(ev.link_id), String(ev.type)], "%s %s" % [_link_name(w, net, l2), what], "green", -1, -1)
		"Network13BoreFailed":
			var owner_ok := _owned_gone(ev, fid)
			return _out("fail:%d" % int(ev.link_id), "Bore failed: %s" % String(ev.get("reason", "")), "red", int(ev.get("building_id", -1)), -1) if owner_ok else {}
		"Network13LinkLost":
			if not _owned_gone(ev, fid):
				return {}
			return _out("lost:%d" % int(ev.link_id), "A link was lost: a bunker at its end was destroyed.", "red", -1, -1)
		"Network13UnitsLost":
			var n := int(ev.get("count", 1))
			var b: Dictionary = w.entities.get(int(ev.get("building_id", -1)), {})
			if not b.is_empty() and int(b.owner) != fid:
				return {}
			return _out("units:%d" % int(ev.trip_id), "%s: %d vehicle%s lost (%s)." % [Network13.bunker_name(w, int(ev.get("building_id", -1))), n, "" if n == 1 else "s", cause_words(String(ev.get("cause", "")))], "red", int(ev.get("building_id", -1)), -1)
		"Network13TripEnded":
			return _ended_alert(w, ev, fid)
		"Network13TripArrived":
			_sync_names(w)
			_trip_names.erase(int(ev.get("trip_id", -1)))   # B-120: an arrived trip is never cancelled: drop its name
			var bid := int(ev.get("building_id", -1))
			var e: Dictionary = w.entities.get(bid, {})
			if e.is_empty() or int(e.owner) != fid:
				return {}
			var floor: Dictionary = _floor_by_id(e, int(ev.floor_id))
			var who := "A vehicle"
			if not floor.get("vehicles", []).is_empty():
				who = String(Content.unit(String(floor.vehicles.back().def)).get("name", "A vehicle"))
			return _out("arr:%d" % bid, "%s · B%d: %s arrived." % [Network13.bunker_name(w, bid), maxi(1, _floor_number(e, int(ev.floor_id))), who], "green", bid, int(ev.floor_id))
	return _freight_alert(w, net, ev, fid)


## B-115: where a waiting trip is, in words that are true: the bunker whose portal or bay it is at, or "Bunker 1 → Bunker 2" in the link.
static func _trip_place(w: SimWorld, net: Dictionary, trip: Dictionary) -> String:
	if String(trip.get("phase", "")) in ["to_portal", "at_portal", "to_bay"]:
		return Network13.bunker_name(w, _trip_bunker(net, trip))
	return "%s → %s" % [Network13.bunker_name(w, int(trip.from)), Network13.bunker_name(w, int(trip.to))]


## The bunker a trip's vehicle is at (the sim's own `_where`): its bay when driving to it, else its portal's bunker.
static func _trip_bunker(net: Dictionary, trip: Dictionary) -> int:
	if String(trip.get("phase", "")) == "to_bay":
		return int(trip.to)
	var portal: Dictionary = net.portals.get(int(trip.get("portal", -1)), {})
	return int(portal.bunker) if not portal.is_empty() else int(trip.from)


## B-116: the vehicle names of the live trips, kept because the sim erases a trip before it says it ended.
## B-120: the memory belongs to one world. Trip ids repeat in a new match or an earlier save, so it is dropped when the world
## changes or its tick goes backwards (a load); a live trip overwrites its id; an arrived or ended trip is erased.
static var _trip_names := {}
static var _names_world: WeakRef = null
static var _names_tick := 0


static func _sync_names(w: SimWorld) -> void:
	if _names_world == null or _names_world.get_ref() != w or int(w.tick) < _names_tick:
		_trip_names = {}
		_names_world = weakref(w)
	_names_tick = int(w.tick)


static func remember_trip_names(w: SimWorld) -> void:
	if w == null:
		return
	_sync_names(w)
	if not w.sys_state.has(Network13.KEY):
		return
	var trips: Dictionary = w.sys_state[Network13.KEY].trips
	for id in trips:
		var name := String(Network13._unit_name(w, trips[id]))
		if name != "":
			_trip_names[int(id)] = name


static var _unloads := {}      # carrier id -> {bunker, goods, stock, pool, ledger, up}: what it held at the last look
static var _unloads_world: WeakRef = null
static var _unloads_tick := 0


## B-338, B-344: goods a carrier puts down in a bunker without room for them (Storage full, off, being fitted out or gone) go up to the surface stock (Stock13.put). The sim says nothing about it, so the HUD
## watches every own carrier with goods aboard in a bunker: what leaves its deck, does not come into that bunker's stock and shows up in the surface pool
## went up. One line per carrier once its deck is empty: [{key, text}]. Reads only.
static func overflow_alerts(w: SimWorld, fid: int) -> Array:
	var out: Array = []
	if not Network13.plays(w, fid):
		return out
	if _unloads_world == null or _unloads_world.get_ref() != w or int(w.tick) < _unloads_tick:   # another match or a load (B-120)
		_unloads_world = weakref(w)
		_unloads.clear()
	_unloads_tick = int(w.tick)
	for id in _unloads.keys():
		var was: Dictionary = _unloads[id]
		var e: Dictionary = w.entities.get(int(was.bunker), {})
		var unit := {} if e.is_empty() else Floor11.find_unit(e, int(id))
		var now := {} if unit.is_empty() else Trips13.goods_of(unit)
		if not unit.is_empty():
			for key in was.goods:
				var fell := int(was.goods[key]) - int(now.get(key, 0))
				var kept := maxi(0, Stock13.stock_of(w, e, String(key)) - int(was.stock.get(key, 0)))
				var rose := maxi(0, Stock13.surface_pool(w, fid, String(key)) - int(was.pool.get(key, 0)))
				var spent := maxi(0, int(was.ledger.get(key, 0)) - Stock13.ledger(w, fid, String(key)))   # paid out in the same moment: the pool rose by that much less
				var up := mini(fell - kept, rose + spent)
				if up > 0 and FreightPage13.no_room_why(w, e, String(key)) != "":   # with room left the load went into Storage and something else moved the numbers
					was.up[key] = int(was.up.get(key, 0)) + up
		if now.is_empty():
			_unloads.erase(id)
			for key in was.up:
				out.append({"key": "up:%d:%s" % [int(was.bunker), key], "text": "%s: %d %s went up to the surface stock, %s." % [Network13.bunker_name(w, int(was.bunker)),
					int(was.up[key]), FreightPage13.key_words(String(key)), _full_words(w, e, String(key))]})
	var net: Dictionary = w.sys_state[Network13.KEY]
	var ids: Array = net.trips.keys()
	ids.sort()
	for id in ids:
		var trip: Dictionary = net.trips[id]
		if int(trip.owner) != fid or String(trip.get("kind", "")) != "carrier" or not (trip.get("unit", {}) as Dictionary).is_empty():
			continue
		var home: Dictionary = w.entities.get(int((net.portals.get(int(trip.portal), {}) as Dictionary).get("bunker", -1)), {})
		var carrier := Floor11.find_unit(home, int(trip.unit_id)) if not home.is_empty() else {}
		var goods := {} if carrier.is_empty() else Trips13.goods_of(carrier)
		if goods.is_empty():
			continue
		var rec := {"bunker": int(home.id), "goods": goods.duplicate(), "stock": {}, "pool": {}, "ledger": {}, "up": (_unloads.get(int(trip.unit_id), {}) as Dictionary).get("up", {})}
		for key in goods:
			rec.stock[key] = Stock13.stock_of(w, home, String(key))
			rec.pool[key] = Stock13.surface_pool(w, fid, String(key))
			rec.ledger[key] = Stock13.ledger(w, fid, String(key))
		_unloads[int(trip.unit_id)] = rec
	return out


static func _full_words(w: SimWorld, e: Dictionary, key: String) -> String:
	var why := FreightPage13.no_room_why(w, e, key) if not e.is_empty() else ""
	return why if why != "" else "its Storage had no room"


## B-116: a trip the sim ended: one line for a system cancel or a loss nobody else reports; the player's own orders say nothing.
## Own key `end:<id>`: the trip is gone, so `ended_trip_keys` would drop a `trip:` line at once. "returned" and arrival have their own lines.
static func _ended_alert(w: SimWorld, ev: Dictionary, fid: int) -> Dictionary:
	_sync_names(w)
	var name := String(_trip_names.get(int(ev.trip_id), "A vehicle"))
	_trip_names.erase(int(ev.trip_id))
	var reason := String(ev.get("reason", ""))
	var result := String(ev.get("result", ""))
	if not ((result == "cancelled" and not reason in PLAYER_ENDS) or (result == "lost" and reason == "The vehicle was lost.")):
		return {}
	var bid := int(ev.get("building_id", -1))
	var e: Dictionary = w.entities.get(bid, {})
	if e.is_empty() or int(e.owner) != fid:
		return {}
	var what := "trip cancelled" if result == "cancelled" else "lost"
	return _out("end:%d" % int(ev.trip_id), "%s · %s: %s. %s" % [Network13.bunker_name(w, bid), name, what, reason], "red" if result == "lost" else "yellow", bid, -1)


## B-114: the keys among `keys` ("trip:<id>") whose wait is over, so the line must go: the sim says a wait once, when it starts, and nothing
## when it ends (trips13 _say), so the live trip is read. Over = the trip is gone (arrived, cancelled, lost) or its reason is empty again.
## Other keys are never named. A turned-back or cut-link reason stays a reason, so its line stays.
static func ended_trip_keys(w: SimWorld, fid: int, keys: Array) -> Array:
	var out: Array = []
	if w == null or not w.sys_state.has(Network13.KEY):
		return out
	var trips: Dictionary = w.sys_state[Network13.KEY].trips
	for key in keys:
		var k := String(key)
		if not k.begins_with("trip:") or not k.substr(5).is_valid_int():
			continue
		var trip: Dictionary = trips.get(k.substr(5).to_int(), {})
		if trip.is_empty() or int(trip.owner) != fid or String(trip.get("reason", "")) == "":
			out.append(k)
	return out


## A cut cause or loss cause in a player's words (B-018): never the raw id.
static func cause_words(cause: String) -> String:
	var words := {"cave_in": "cave-in", "damage": "collapse", "network13_stranded": "stranded in a cut link",
		"network13_raided": "destroyed by a raid in the link"}
	return String(words.get(cause, cause.replace("_", " ")))


static func _owned_gone(ev: Dictionary, fid: int) -> bool:
	return (ev.get("owners", []) as Array).has(fid)


static func _out(key: String, text: String, color: String, building_id: int, floor_id: int) -> Dictionary:
	return {"key": key, "text": text, "color": color, "building_id": building_id, "floor_id": floor_id}


static func _floor_by_id(e: Dictionary, floor_id: int) -> Dictionary:
	for f in e.get("understrike_floors", []):
		if int(f.id) == floor_id:
			return f
	return {}


static func _mine(w: SimWorld, net: Dictionary, link: Dictionary, fid: int) -> bool:
	for pid in [int(link.get("a", -1)), int(link.get("b", -1))]:
		if int(net.bunkers.get(int(net.portals.get(pid, {}).get("bunker", -1)), {}).get("owner", -1)) == fid:
			return true
	return false


static func _link_name(w: SimWorld, net: Dictionary, link: Dictionary) -> String:
	return "Link %s - %s" % [Network13.bunker_name(w, int(net.portals.get(int(link.get("a", -1)), {}).get("bunker", -1))),
		Network13.bunker_name(w, int(net.portals.get(int(link.get("b", -1)), {}).get("bunker", -1)))]


static func _trip_link(trip: Dictionary) -> int:
	var route: Array = trip.get("route", [])
	var leg := int(trip.get("leg", 0))
	return int(route[leg]) if leg >= 0 and leg < route.size() and String(trip.get("phase", "")) in ["in_link", "held", "returning"] else -1


static func _trip_unit_name(w: SimWorld, fid: int, trip_id: int) -> String:
	for t in Network13.page_data(w, fid).trips:
		if int(t.id) == trip_id:
			return String(t.unit_name)
	return "A vehicle"


## The one line for a cut link: how it was cut, how many vehicles are stopped in it, and the next step.
static func _cut_alert(w: SimWorld, net: Dictionary, link_id: int, fid: int, ev: Dictionary) -> Dictionary:
	var link: Dictionary = net.links.get(link_id, {})
	if link.is_empty() or not _mine(w, net, link, fid):
		return {}
	var cut: Dictionary = link.get("cut", {})
	var stopped := 0
	for id in net.trips:
		var t: Dictionary = net.trips[id]
		if int(t.owner) == fid and _trip_link(t) == link_id:
			stopped += 1
	var state := String(ev.get("state", link.state))
	var text := "%s %s at tile %d." % [_link_name(w, net, link), _cut_words(link, ev), int(ev.get("at", cut.get("at", 0)))]
	if stopped > 0:
		text += " %d vehicle%s stopped." % [stopped, "" if stopped == 1 else "s"]
	if state in ["blocked", "collapsed"]:
		text += " Next: Reopen Link (J)."
	return _out("cut:%d" % link_id, text, "red", -1, -1)


## How a cut link is: "blocked by a cave-in", "collapsed" or "severed" (one word for a severed link everywhere, B-027).
static func _cut_words(link: Dictionary, ev: Dictionary) -> String:
	var state := String(ev.get("state", link.get("state", "")))
	if state == "collapsed" or state == "severed":
		return state
	return "blocked by a %s" % cause_words(String(ev.get("cause", link.get("cut", {}).get("cause", "cave_in"))))


## B-018: a trip stopped or turned back by a cut link, said after the cut line has faded: which vehicle, what it does, where.
static func _vehicle_cut_alert(w: SimWorld, net: Dictionary, link: Dictionary, trip: Dictionary, fid: int, turning: bool) -> Dictionary:
	var state := String(link.state)
	var at := int(link.get("cut", {}).get("at", 0))
	var text := "%s · %s %s: %s %s at tile %d." % [Network13.bunker_name(w, int(trip.from)), _trip_unit_name(w, fid, int(trip.id)),
		"is turning back" if turning else "is waiting", _link_name(w, net, link), _cut_words(link, {}), at]
	if state in ["blocked", "collapsed"]:
		text += " Next: Reopen Link (J)."
	return _out("trip:%d" % int(trip.id), text, "yellow", int(trip.from), -1)


## A pause reason in the words of the alert: the sim's own "Park another ... order X again." advice is replaced by the next step.
static func _pause_words(reason: String) -> String:
	return reason.get_slice(". ", 0).trim_suffix(".") + "." if reason.contains("was lost.") and reason.contains(". ") else reason


## "Next: ..." for the reasons a player can act on ("" otherwise). `job` ("bore", "lining" or "") names what is paused (B-024).
static func _next_step(reason: String, job := "") -> String:
	if reason.contains("no free bay on B"):
		return " Next: free a bay on B%s." % reason.get_slice("no free bay on B", 1).get_slice(".", 0)
	if reason.contains("not enough ore") or reason.contains("Not enough ore"):
		return " Next: gather ore."
	if reason.contains("no power"):
		return " Next: restore power."
	if reason.contains("was lost") or reason.contains("not at the portal"):
		var machine := "Atlas" if job == "lining" else "Leviathan"
		var floor := "" if not reason.contains(" on B") else " on B%s" % reason.get_slice(" on B", 1).get_slice(" ", 0).trim_suffix(".")
		return " Next: park another %s%s, then %s." % [machine, floor, "press Line Link" if job == "lining" else "press Resume Bore (C)"]
	if reason.begins_with("Paused: the link is "):
		return " Next: Reopen Link (J)." if reason.contains("blocked") or reason.contains("collapsed") else ""
	if reason.contains("held by the enemy") or reason.contains("enemy hands"):
		return " Next: retake the floor."
	return ""


# ------------------------------------------------------------------ slice 2 alerts (D13, D14): every event carries `owners`; only they hear it
const PLAN_STEPS := {"No carrier in": " Next: build a carrier on the Borers page (N).", "All carriers are busy": " Next: wait, or build another carrier.",
	"No open link": " Next: reopen the link (J).", "above its own keep level": " Next: lower its keep level, or wait for goods.",
	"has no": " Next: gather more.", "entrance is shut": " Next: open the bunker's entrance.", "Storage is full": " Next: lower the keep level."}
const FORCE_NAMES := {"machine": "Machine forces", "human_b": "Human B forces", "human_a": "Human A forces"}


static func _heard(ev: Dictionary, fid: int) -> bool:
	return (ev.get("owners", []) as Array).has(fid)


static func _plan_next(text: String) -> String:
	for part in PLAN_STEPS:
		if text.contains(part):
			if part == "No open link" and text.contains("reopen"):
				return " (key J)"   # B-147: the reason already says to reopen it: only the key is new
			return String(PLAN_STEPS[part])
	return ""


static func _force(w: SimWorld, fid: int) -> String:
	var def := String(w.factions.get(fid, {}).get("faction_def", ""))
	return String(FORCE_NAMES.get(def, "Enemy forces"))


static func _pallets_words(goods: Dictionary) -> String:
	var parts: Array = []
	for key in goods.keys():
		var n := int(goods[key])
		var pallets := ceili(float(n) / float(Freight13.pallet_size()))
		parts.append("%d pallet%s of %s" % [pallets, "" if pallets == 1 else "s", FreightPage13.key_words(String(key))])
	return ", ".join(parts)


static func _money_words(refund: Dictionary) -> String:
	var parts: Array = []
	for key in refund.keys():
		parts.append("%d %s" % [int(refund[key]), FreightPage13.key_words(String(key))])
	return ", ".join(parts)


## Where a floor event happened: "Bunker 1 · B3".
## The floor type's own name from FloorTypes13.TYPES ("Storage"), read from the event's floor_type (B-142).
static func _floor_type_name(ev: Dictionary) -> String:
	var key := String(ev.get("floor_type", ""))
	return String(FloorTypes13.TYPES.get(key, {}).get("name", key if key != "" else "full"))


static func _floor_place(w: SimWorld, ev: Dictionary) -> String:
	var bid := int(ev.get("building_id", -1))
	var n := _floor_number(w.entities.get(bid, {}), int(ev.get("floor_id", -1)))
	return "%s · B%d" % [Network13.bunker_name(w, bid), maxi(1, n)]


## Carriers on the side's trips that are in `link_id` (moving, held or turned back): the raid and loot lines name how many.
static func _carriers_in(net: Dictionary, link_id: int, fid: int) -> int:
	var n := 0
	for id in net.trips:
		var t: Dictionary = net.trips[id]
		if int(t.owner) == fid and String(t.get("kind", "")) == "carrier" and _trip_link(t) == link_id:
			n += 1
	return n


static func _freight_alert(w: SimWorld, net: Dictionary, ev: Dictionary, fid: int) -> Dictionary:
	var type := String(ev.get("type", ""))
	if not _heard(ev, fid):
		return {}
	var bid := int(ev.get("building_id", -1))
	var floor_id := int(ev.get("floor_id", -1))
	match type:
		"Network13OrderPlan":
			var text := String(ev.get("text", ""))
			if text == "" or (text.contains("No open link") and _reopening(w, net, ev, fid)):
				return {"key": "plan:%d" % int(ev.order_id), "drop": true, "building_id": -1, "floor_id": -1}
			return _out("plan:%d" % int(ev.order_id), "%s · %s%s" % [Network13.bunker_name(w, bid), text, _plan_next(text)], "yellow", bid, -1)
		"Network13ShipmentHeld", "Network13ShipmentFailed":
			var ship: Dictionary = net.get("shipments", {}).get(int(ev.ship_id), {})
			var place := "" if ship.is_empty() else "%s -> %s · " % [Network13.bunker_name(w, int(ship.from)), Network13.bunker_name(w, int(ship.to))]
			if type == "Network13ShipmentHeld":
				var reason := String(ev.get("reason", ""))
				return _out("ship:%d" % int(ev.ship_id), "%s%s: %s%s" % [place, "Shipment held" if place == "" else "shipment held", reason, _next_step(reason)], "yellow", -1, -1)
			var lost := ev.get("goods_lost", {}) as Dictionary
			return _out("ship:%d" % int(ev.ship_id), "%s%s: %s%s" % [place, "Shipment failed" if place == "" else "shipment failed", String(ev.get("reason", "")),
				" %s lost." % _pallets_words(lost) if not lost.is_empty() else ""], "red", -1, -1)
		"Network13CargoLooted":   # raids13: {owners, trip_id, looter, goods, link_id}: one line per link, naming the carriers still in it
			var trip: Dictionary = net.trips.get(int(ev.get("trip_id", -1)), {})
			var lid := int(ev.get("link_id", _trip_link(trip)))
			var link: Dictionary = net.links.get(lid, {})
			var where := "a link" if link.is_empty() else _link_name(w, net, link).trim_prefix("Link ")
			var who := _force(w, int(ev.get("looter", -1))).trim_suffix(" forces")
			var held := _carriers_in(net, lid, fid)
			var text := "%s looted %s from a carrier in %s." % [who, _pallets_words(ev.get("goods", {})), where]
			if held > 0:
				text += " %d carrier%s in the link." % [held, "" if held == 1 else "s"]
			return _out("loot:%d" % lid, text, "red", -1, -1)
		"Network13LinkRaided":
			var link: Dictionary = net.links.get(int(ev.link_id), {})
			if link.is_empty():
				return {}
			var at := int(ev.get("cell", -1))   # raids13: the tile along the link (an index into its route), not a map cell
			var held := _carriers_in(net, int(ev.link_id), fid)
			var line := "%s are sabotaging %s%s." % [_force(w, int(ev.get("attacker", -1))), _link_name(w, net, link).trim_prefix("Link "),
				" at tile %d" % at if at >= 0 else ""]
			if held > 0:
				line += " %d carrier%s in the link." % [held, "" if held == 1 else "s"]
			return _out("raid:%d" % int(ev.link_id), line + " Next: send troops there, or line the link.", "red", -1, -1)
		"Network13UpgradeStarted":
			if String(ev.get("floor_type", "")) == SimWorld.Lab13.TYPE:   # the lab is dug on an empty floor: no module goes on
				return _out("up:%d" % floor_id, "%s: digging the main lab." % _floor_place(w, ev), "yellow", bid, floor_id)
			return _out("up:%d" % floor_id, "%s: upgrading to a full %s floor, digging. The module still works." % [_floor_place(w, ev), _floor_type_name(ev).trim_suffix(" floor")], "yellow", bid, floor_id)
		"Network13UpgradeStage":
			return _out("up:%d" % floor_id, "%s: fitting out. The module stops until it is done." % _floor_place(w, ev), "yellow", bid, floor_id)
		"Network13FloorUpgraded":
			return _out("up:%d" % floor_id, "%s: the full %s floor is ready." % [_floor_place(w, ev), _floor_type_name(ev).trim_suffix(" floor")], "green", bid, floor_id)
		"Network13UpgradeCancelled":
			return _out("up:%d" % floor_id, "%s: upgrade cancelled, %s back." % [_floor_place(w, ev), _money_words(ev.get("refund", {})) if not (ev.get("refund", {}) as Dictionary).is_empty() else "nothing"], "yellow", bid, floor_id)
		"Network13ModuleCleared":
			return _out("clear:%d" % floor_id, "%s: module cleared, %s back." % [_floor_place(w, ev), _money_words(ev.get("refund", {}))], "yellow", bid, floor_id)
		"Network13WorkFilled":
			return _out("fill:%d:%d" % [floor_id, int(ev.get("work_id", -1))], "%s: filled in, %s back." % [_floor_place(w, ev), _money_words(ev.get("refund", {}))], "yellow", bid, floor_id)
		"Network13FloorSwitched":
			return _out("sw:%d" % floor_id, "%s: floor switched %s." % [_floor_place(w, ev), "on" if bool(ev.get("on", true)) else "off"], "yellow", bid, floor_id)
		"Network13StockDrawn":
			return _out("drawn:%d" % bid, "%s: its Storage paid %d %s." % [Network13.bunker_name(w, bid), int(ev.amount), FreightPage13.key_words(String(ev.key))], "yellow", bid, -1)
		"Network13StockLost":
			return _out("lost_stock:%d:%s" % [bid, String(ev.get("cause", ""))], "%s: %d %s lost (%s)." % [Network13.bunker_name(w, bid), int(ev.amount), FreightPage13.key_words(String(ev.key)),
				cause_words(String(ev.get("cause", "")))], "red", bid, -1)
	return {}
