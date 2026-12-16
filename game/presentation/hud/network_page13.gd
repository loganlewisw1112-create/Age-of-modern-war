extends RefCounted
## G13 NET-03: the Network page of the bunker card (hotkey J). `rows(w, fid)` is pure: bunkers, links and trips of the
## side, each with the words the card shows, a tooltip, and the one order that fits (a command dictionary the card
## previews, so a refused order shows its plain reason). `build(hud, e)` turns the rows into card buttons, 8 to a page.

const Network13 = preload("res://sim/systems/network13.gd")
const Switcher13 = preload("res://presentation/hud/bunker_switcher13.gd")

const PER_PAGE := 8
const KEYS := ["Q", "W", "E", "R", "T", "Y", "U", "I"]
const PHASES := {"to_portal": "driving to the portal", "in_link": "in the link", "held": "held at the far end",
	"returning": "turning back", "at_portal": "waiting at the portal", "to_bay": "driving to a bay"}


## Rows for side fid: [{kind: bunker | link | trip, id, text, title, sub, tip, label, cmd}]. [] when G13 is off.
## kind bunker: id = entrance id, no cmd (the button opens it). link / trip: label = the action ("" = none), cmd = its order.
static func rows(w: SimWorld, fid: int) -> Array:
	var out: Array = []
	if w == null or not Network13.on(w):
		return out
	var data := Network13.page_data(w, fid)
	var net: Dictionary = w.sys_state[Network13.KEY]
	for b in data.bunkers:
		out.append({"kind": "bunker", "id": int(b.id), "text": "%s · %d floors" % [b.name, int(b.floors)], "title": String(b.name),
			"sub": "%d floors" % int(b.floors), "tip": "Open %s." % b.name, "label": "Open", "cmd": {}})
	for l in data.links:
		out.append(_link_row(w, net, fid, l))
	for t in data.trips:
		out.append(_trip_row(net, t))
	return out


static func _link_row(w: SimWorld, net: Dictionary, fid: int, l: Dictionary) -> Dictionary:
	var state := String(l.state)
	var words: String = state
	if state == "boring":
		words = "boring %d/%d" % [int(l.done), int(l.length)]
		if String(l.pause) != "":
			words += " (%s)" % String(l.pause)
	elif state in ["blocked", "collapsed"] and String(l.reason) != "":
		words += " (%s)" % String(l.reason)
	var parts: Array = ["%s - %s" % [l.a_name, l.b_name], "%d tiles" % int(l.length), words]
	if state != "boring" and state != "severed":
		parts.append("lined" if bool(l.lined) else "unlined")
	if int(l.max_hp) > 0:
		parts.append("hp %d/%d" % [int(l.hp), int(l.max_hp)])
	var row := {"kind": "link", "id": int(l.id), "text": " · ".join(parts), "title": "Link %s - %s" % [Switcher13.label_of(String(l.a_name)), Switcher13.label_of(String(l.b_name))],
		"sub": " · ".join(parts.slice(1)), "tip": "", "label": "", "cmd": {}}
	var link: Dictionary = net.links.get(int(l.id), {})
	var job: Dictionary = link.get("bore", {})
	if state == "boring" and String(l.pause) != "":
		row.label = "Resume Bore"
		row.tip = "The Leviathan on this floor bores a link to the other bunker: %d tiles, 8 ore a tile." % int(l.length)
		row.cmd = _cmd(w, net, fid, "network13_connect", int(job.get("from", link.get("a", -1))), {"portal_id": int(job.get("from", -1)),
			"to_portal_id": -1, "link_id": int(l.id)}, "gallery")
	elif state == "open" and not bool(l.lined):
		row.label = "Line Link"
		row.tip = "The Atlas on this floor lines the link: 6 ore a tile. A lined link cannot collapse."
		row.cmd = _cmd(w, net, fid, "network13_line_link", int(link.get("a", -1)), {"link_id": int(l.id)}, "lining")
	elif state == "blocked" or state == "collapsed":
		row.label = "Reopen Link"
		row.tip = "Crews clear the cave-in: 70 ore, about 20 s." if state == "blocked" else "The Leviathan re-bores the collapsed tiles: 8 ore a tile."
		row.cmd = _cmd(w, net, fid, "network13_reopen_link", int(link.get("a", -1)), {"link_id": int(l.id)}, "gallery" if state == "collapsed" else "")
	return row


static func _trip_row(net: Dictionary, t: Dictionary) -> Dictionary:
	var phase := String(t.phase)
	var words: String = String(PHASES.get(phase, phase))
	if phase == "in_link":
		words += " %d %%" % int(t.percent)
	var parts: Array = ["%s -> %s" % [t.unit_name, t.to_name], words]
	if String(t.reason) != "":
		parts.append(String(t.reason))
	var trip: Dictionary = net.trips.get(int(t.id), {})
	return {"kind": "trip", "id": int(t.id), "text": " · ".join(parts), "title": "%s -> %s" % [t.unit_name, t.to_name],
		"sub": " · ".join(parts.slice(1)), "tip": "Stop the trip.", "label": "Cancel Trip",
		"cmd": {"type": "network13_cancel_trip", "building_id": int(trip.get("from", -1)), "trip_id": int(t.id)}}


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
	var counts := {"bunker": 0, "link": 0, "trip": 0}
	for r in all:
		counts[String(r.kind)] += 1
	hud._card_title.text = "NETWORK  ·  %d bunker%s  ·  %d link%s  ·  %d trip%s" % [counts.bunker, "" if counts.bunker == 1 else "s",
		counts.link, "" if counts.link == 1 else "s", counts.trip, "" if counts.trip == 1 else "s"]
	var rows_now: Array = paged.rows
	for i in rows_now.size():
		_row_button(hud, e, rows_now[i], KEYS[i])
	if int(paged.pages) > 1:
		_page_button(hud, "<", ",", int(paged.page) - 1)
		_page_button(hud, ">", ".", int(paged.page) + 1)
	var back = hud._card_button("Back", "floor controls", "J", "")
	back.pressed.connect(hud.bunker.set_page.bind(hud, "floor"))
	hud._register_hotkey("J", back)
	hud._card_buttons.append({"btn": back, "kind": "ui6a", "tip": "Floor controls."})


static func _row_button(hud, e: Dictionary, r: Dictionary, key: String) -> void:
	var title := String(r.title)
	var sub := String(r.sub)
	if r.kind != "bunker" and String(r.label) != "":
		title = String(r.label)
		sub = String(r.title) + "\n" + sub
	var btn = hud._card_button(title, sub, key, "us_stairs" if r.kind == "bunker" else "")
	var rec := {"btn": btn, "kind": "ui6a", "tip": String(r.tip), "hk": key}
	var cmd: Dictionary = r.cmd
	if r.kind == "bunker":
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
		rec["tip"] = "Nothing to do here: the link is open and lined."
		btn.pressed.connect(func():
			hud._hint.text = "This link is open and lined: nothing to do."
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
