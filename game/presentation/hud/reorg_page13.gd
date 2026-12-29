extends RefCounted
## G13 slice 7 TPL-03: the Reorganize page of a company: Split by ticked platoons, Merge With, Move Platoon, Refit Company, the one line of a running refit and
## the record of what came and went. It opens from the card of a selected company and from its card in the Forces panel. What stands there comes from
## Reorg13.page, offer and refit_of; it changes the match only by the reorg13 orders. The panel at the right edge is blueprint_page13.gd's side_panel.
## Every call comes from s7_hud13.gd.

const HT = preload("res://presentation/hud/hud_theme.gd")
const FreightPage13 = preload("res://presentation/hud/freight_page13.gd")
const FindsPage13 = preload("res://presentation/hud/finds_page13.gd")
const Edge13 = preload("res://presentation/hud/blueprint_page13.gd")
const CompanyCard = preload("res://presentation/ui6/a/company_card.gd")
const U6 = preload("res://presentation/ui6/a/ui6a_util.gd")
const CS7 = preload("res://sim/systems/content13_s7.gd")
const KEY := "SHIFT+Q"   # the card of a selected company; a work crew belongs to none, so Templates never stands beside it
const META := "s7_reorg" # {cid (-1 closed), view main | merge | move | refit, ticks [platoon ids], name, from, did, bunker, back, page, at, offer, key, ms}
const PANEL := "S7Reorg"
const KEYS := ["Q", "W", "E", "R", "T", "Y", "U", "I"]
const DESIGNS := 5       # design buttons before More
const PAGE_AGAIN := 5    # ticks the data of the page are good for
const OFFER_AGAIN := 40
const ONE_TICK := "Tick one platoon in the list first."
const ONLY_ONE := "You have only this one company."
const NO_DESIGN := "No saved design is for a vehicle of this company: make one on the Designs page."
const NO_SHOP := "You need a bunker with a Workshop first."
const NOT_HERE := "None of its units is on the map now."
const RECORD := 5        # lines of the record shown
const PHASES := {"up": ["later", "coming up"], "go": ["later", "on its way"], "in": ["later", "going down"], "shop": ["now", "in the Workshop"], "out": ["there", "coming back"],
	"done": ["there", "refitted"], "lost": ["no", "lost"], "skip": ["skip", "as it was"]}


# ---------------------------------------------------------------- state
static func st_of(hud) -> Dictionary:
	return hud.get_meta(META, {"cid": -1})


static func _put(hud, values: Dictionary) -> void:
	var st: Dictionary = st_of(hud).duplicate()
	st.merge(values, true)
	hud.set_meta(META, st)
	hud.set_meta("s6_sure", "")
	FreightPage13._refresh(hud)


static func company(hud, w: SimWorld, ids: Array) -> Dictionary:
	var here := ids.filter(func(i): return w.entities.has(int(i)))   # one that just went down the lift is still in the map's selection
	if here.is_empty() or not w.sys_state.has("companies"):
		return {}
	var c := CompanyCard.selection_company(w, here)
	return c if not c.is_empty() and int(c.owner) == hud._pf() else {}


static func open(hud, cid: int) -> void:
	_put(hud, {"cid": cid, "view": "main", "ticks": [], "name": "", "from": 0, "did": -1, "bunker": -1, "back": true, "page": {}, "at": -1, "offer": {}, "key": ""})


static func close(hud) -> void:
	hud.set_meta(META, {"cid": -1})
	hud.set_meta("s6_sure", "")
	Edge13.hide_side(hud, PANEL)


## The page is what the player sees: its company is the one selected on the map.
static func shown(hud) -> bool:
	var st := st_of(hud)
	if int(st.cid) < 0 or hud.bunker.active:
		return false
	var sel = hud.mv.get("selection")
	if sel is Array:
		_follow(hud, hud._world(), sel)
	return sel is Array and int(company(hud, hud._world(), sel).get("id", -1)) == int(st.cid)


## A company that went into another one is gone before its event comes: the page goes on with the company its people belong to now.
static func _follow(hud, w: SimWorld, ids: Array) -> void:
	var st := st_of(hud)
	if int(st.cid) < 0 or w.sys_state.companies.companies.has(int(st.cid)):
		return
	var c := company(hud, w, ids)
	if not c.is_empty():
		st.merge({"cid": int(c.id), "view": "main", "ticks": [], "name": "", "from": 0, "at": -1}, true)


## Reorg13.page, a few ticks old at most.
static func page(hud, w: SimWorld) -> Dictionary:
	var st := st_of(hud)
	var job := int(SimWorld.Reorg13.refit_of(w, int(st.cid)).get("id", -1))   # a refit begun or over shows at once
	if int(st.at) < 0 or w.tick < int(st.at) or w.tick - int(st.at) >= PAGE_AGAIN or int(st.page.get("id", -1)) != int(st.cid) or int(st.page.refit.get("id", -1)) != job:
		st.page = SimWorld.Reorg13.page(w, int(st.cid), hud._pf())
		st.at = w.tick
		var all: Array = st.page.get("platoons", []).map(func(p): return int(p.id))
		st.ticks = (st.ticks as Array).filter(func(g): return all.has(g))
	return st.page


# ---------------------------------------------------------------- the refit's choice
static func shops(w: SimWorld, fid: int) -> Array:
	return w.buildings_of(fid, SimWorld.Understrike11.ENTRANCE).filter(func(b): return not SimWorld.Reorg13._workshops(b).is_empty())


## The saved designs for vehicles this company has.
static func designs(w: SimWorld, fid: int, cid: int) -> Array:
	var c: Dictionary = w.sys_state.companies.companies.get(cid, {})
	var defs := {}
	for unit in SimWorld.Reorg13.people(w, c).values():
		defs[String(unit.def)] = true
	var out: Array = SimWorld.Design13.designs(w, fid).values().filter(func(d): return defs.has(String(d.base)))
	out.sort_custom(func(a, b): return int(a.id) < int(b.id))
	return out


## Reorg13.offer for the design and the bunker chosen, asked again only when the choice or the company changed, else every OFFER_AGAIN ticks.
static func offer(hud, w: SimWorld) -> Dictionary:
	var st := st_of(hud)
	var fid: int = hud._pf()
	var list := designs(w, fid, int(st.cid))
	if not list.any(func(d): return int(d.id) == int(st.did)):
		st.did = int(list[0].id) if not list.is_empty() else -1
	var places := shops(w, fid)
	if not places.any(func(b): return int(b.id) == int(st.bunker)):
		st.bunker = int(places[0].id) if not places.is_empty() else -1
	if int(st.did) < 0 or int(st.bunker) < 0:
		return {"error": NO_DESIGN if int(st.did) < 0 else NO_SHOP, "members": [], "go": 0, "cost": {}, "seconds": 0, "base": "", "design": ""}
	var key := str([st.cid, st.did, st.bunker, SimWorld.Design13.design(w, fid, int(st.did)).v, page(hud, w).refit.is_empty(), page(hud, w).elements])
	if key != String(st.key) or w.tick < int(st.ms) or w.tick - int(st.ms) >= OFFER_AGAIN:
		st.offer = SimWorld.Reorg13.offer(w, fid, int(st.cid), int(st.bunker), int(st.did))
		st.key = key
		st.ms = w.tick
		hud.set_meta("s7_offer_asks", int(hud.get_meta("s7_offer_asks", 0)) + 1)   # a test counts them
	return st.offer


# ---------------------------------------------------------------- words (pure)
static func name_of(c: Dictionary) -> String:
	return "%s (Company %d)" % [c.name, int(c.id)] if String(c.get("name", "")) != "" else "Company %d" % int(c.id)


static func _n(n: int, one: String) -> String:
	return "%d %s%s" % [n, one, "" if n == 1 else "s"]


static func ago(ticks: int) -> String:
	var s := ticks / SimWorld.TICK_RATE
	return "just now" if s < 10 else "%d s ago" % s if s < 120 else "%d min ago" % (s / 60)


## The record, newest first: "12 elements went to Bravo (Company 4), 3 min ago".
static func record(w: SimWorld, line: Array) -> Array:
	var out: Array = []
	for i in range(line.size() - 1, -1, -1):
		var l: Dictionary = line[i]
		var who := name_of({"name": l.name, "id": l.other})
		out.append("%s %s %s, %s" % [_n(absi(int(l.n)), "element"), {"split": "split off to" if int(l.n) < 0 else "split off from", "merge": "came with", "transfer": "moved to" if int(l.n) < 0 else "moved here from"}[l.what],
			who, ago(w.tick - int(l.tick))])
	return out


static func platoon_words(p: Dictionary) -> String:
	var out := _n(int(p.elements), "element")
	if int(p.ordered) > 0:
		out += ", %d on order" % int(p.ordered)
	return out


# ---------------------------------------------------------------- the card
static func unit_sig(hud, w: SimWorld, ents: Array) -> String:
	var c := company(hud, w, ents.map(func(e): return int(e.id)))
	if c.is_empty():
		return ""
	_follow(hud, w, ents.map(func(e): return int(e.id)))
	var st := st_of(hud)
	var refit: Dictionary = SimWorld.Reorg13.refit_of(w, int(c.id))
	if int(st.cid) != int(c.id):
		return "|ro%d%s" % [int(c.id), refit.get("done", "")]
	var p := page(hud, w)
	var out: Array = [st.cid, st.view, st.ticks, st.from, FindsPage13.sure(hud), hud.layer.canvas_size() if hud.layer != null else 0, refit.get("id", -1),
		(p.others as Array).map(func(o): return [o.id, o.name, o.elements])]
	if String(st.view) == "refit" and refit.is_empty():
		var o := offer(hud, w)
		out.append_array([st.did, st.bunker, st.back, o.error, o.go, o.cost, designs(w, hud._pf(), int(st.cid)).map(func(d): return [d.id, d.v]), shops(w, hud._pf()).size()])
	return "|rp" + str(hash(out))


static func _btn(hud, title: String, key: String, tip: String, action: Callable, cmd := {}, why := "", sub := "") -> Button:
	return FreightPage13._btn(hud, title, key.replace("SHIFT+", "Sh+"), key, tip, action, cmd, why, "", sub)


static func add_unit_buttons(hud, ids: Array) -> void:
	var w: SimWorld = hud._world()
	var c := company(hud, w, ids)
	if c.is_empty():
		return
	var refit: Dictionary = SimWorld.Reorg13.refit_of(w, int(c.id))
	_btn(hud, "Reorganize", KEY, "Split this company, merge it with another, move a platoon, refit its vehicles.", func(): open(hud, int(c.id)), {}, "",
		"refit %d of %d" % [int(refit.done), int(refit.n)] if not refit.is_empty() else "")


static func build_units(hud, ids: Array) -> bool:
	var st := st_of(hud)
	if int(st.cid) < 0:
		return false
	var w: SimWorld = hud._world()
	if hud.bunker.active or int(company(hud, w, ids).get("id", -1)) != int(st.cid) or page(hud, w).is_empty():
		close(hud)
		return false
	var p := page(hud, w)
	match String(st.view):
		"merge", "move": _build_targets(hud, st, p)
		"refit": _build_refit(hud, w, st, p)
		_: _build_main(hud, st, p)
	_btn(hud, "Back", "L", "The company's orders." if String(st.view) == "main" else "The company.", func(): _back(hud))
	return true


static func _back(hud) -> void:
	if int(st_of(hud).cid) < 0:   # pressed in the moment the page closed itself
		return
	if String(st_of(hud).view) == "main":
		close(hud)
		FreightPage13._refresh(hud)
	else:
		_put(hud, {"view": "main", "from": 0})


static func _build_main(hud, st: Dictionary, p: Dictionary) -> void:
	hud._card_title.text = "REORGANIZE  ·  %s" % name_of(p)
	var ticks: Array = st.ticks
	var split := {"type": "reorg13_split", "company_id": int(st.cid), "platoons": ticks.duplicate(), "name": String(st.name)}
	_btn(hud, "Split", "S", "The ticked platoons become a company of their own, with their soldiers, vehicles and the replacements on order. One of their officers leads it.",
		func(): FreightPage13._refresh(hud), split, "", "%s ticked" % _n(ticks.size(), "platoon"))
	hud.set_meta("s7_split_cmd", split)
	var none := ONLY_ONE if (p.others as Array).is_empty() else ""
	_btn(hud, "Merge With", "M", "Everybody goes over to another company.", func(): _put(hud, {"view": "merge", "from": 0}), {}, none)
	_btn(hud, "Move Platoon", "V", "The ticked platoon goes over to another company.", func(): _put(hud, {"view": "move", "from": 0}), {}, none if none != "" else "" if ticks.size() == 1 else ONE_TICK)
	var refit: Dictionary = p.refit
	_btn(hud, "Refit Company", "F", "Send its vehicles of one kind to a Workshop for the packages of a design.", func(): _put(hud, {"view": "refit", "from": 0}), {}, "",
		"%d of %d" % [int(refit.done), int(refit.n)] if not refit.is_empty() else "")


static func _target_cmd(st: Dictionary, to: int) -> Dictionary:
	if String(st.view) == "merge":
		return {"type": "reorg13_merge", "company_id": int(st.cid), "to_company": to}
	return {"type": "reorg13_transfer", "platoon_id": int(st.ticks[0]) if not (st.ticks as Array).is_empty() else -1, "to_company": to}


static func _build_targets(hud, st: Dictionary, p: Dictionary) -> void:
	hud._card_title.text = "%s  ·  choose the other company" % ("MERGE %s WITH" % name_of(p) if String(st.view) == "merge" else "MOVE PLATOON %d TO" % (int(st.ticks[0]) if not (st.ticks as Array).is_empty() else 0))
	var at := Edge13.page_of(int(st.from), p.others.size())
	var i := 0
	for o in p.others.slice(int(at[0]), int(at[0]) + KEYS.size()):
		_btn(hud, name_of(o), KEYS[i], "%s goes over to %s." % ["The whole company" if String(st.view) == "merge" else "The platoon", name_of(o)], func(): FreightPage13._refresh(hud), _target_cmd(st, int(o.id)), "",
			"%d of %d elements" % [int(o.elements), int(p.cap)])
		i += 1
	if int(at[1]) > 1:
		_btn(hud, "More %d/%d" % [int(at[2]) + 1, int(at[1])], "O", "The next companies.", func(): _put(hud, {"from": int(at[0]) + KEYS.size() if int(at[2]) + 1 < int(at[1]) else 0}))


static func _build_refit(hud, w: SimWorld, st: Dictionary, p: Dictionary) -> void:
	hud._card_title.text = "REFIT COMPANY  ·  %s" % name_of(p)
	if not (p.refit as Dictionary).is_empty():
		FindsPage13.confirm_btn(hud, "reorg:%d" % int(p.refit.id), "Cancel Refit", "X", "Nobody else is refitted. Vehicles that are done keep their packages.", {"type": "reorg13_cancel", "job_id": int(p.refit.id)},
			"Vehicles in the Workshop stop there: what is not used up of their price comes back.")
		return
	var o := offer(hud, w)
	var list := designs(w, hud._pf(), int(st.cid))
	var first := 0
	for i in list.size():
		if int(list[i].id) == int(st.did):
			first = i / DESIGNS * DESIGNS
	order_go(hud, st, o)
	for i in mini(DESIGNS, list.size() - first):
		var d: Dictionary = list[first + i]
		var b := _btn(hud, String(d.name), KEYS[i], "%s for each %s." % [", ".join(SimWorld.Design13.pack_words(d.packs)), String(Content.unit(String(d.base)).get("name", d.base))],
			func(): _put(hud, {"did": int(d.id), "from": 0}), {}, "", String(Content.unit(String(d.base)).get("name", d.base)))
		b.toggle_mode = true
		b.button_pressed = int(d.id) == int(st.did)
	if list.size() > DESIGNS:
		var next := first + DESIGNS if first + DESIGNS < list.size() else 0
		_btn(hud, "More Designs %d/%d" % [first / DESIGNS + 1, ceili(list.size() / float(DESIGNS))], "O", "The next designs for this company.", func(): _put(hud, {"did": int(list[next].id), "from": 0}))
	var places := shops(w, hud._pf())
	var at := 0
	for i in places.size():
		if int(places[i].id) == int(st.bunker):
			at = i
	_btn(hud, "Bunker", "B", "Which bunker's Workshop does the work. Press for the next one.", func(): _put(hud, {"bunker": int(places[(at + 1) % places.size()].id)}), {},
		NO_SHOP if places.is_empty() else "You have no other bunker with a Workshop." if places.size() < 2 else "", SimWorld.Network13.bunker_name(w, int(places[at].id)) if not places.is_empty() else "none")
	_btn(hud, "Come Back" if bool(st.back) else "Stay Below", "C", "After the refit: come up again and rejoin the company, or stay in the bunker. Press to change it.", func(): _put(hud, {"back": not bool(st.back)}))


static func order_go(hud, st: Dictionary, o: Dictionary) -> void:
	Edge13.order_btn(hud, "Refit %s" % _n(int(o.go), "Vehicle") if int(o.go) > 0 else "Refit", "S", "They drive to the bunker, wait outside for a place in the Workshop, and each one is paid for when its work begins.",
		{"type": "reorg13_refit", "company_id": int(st.cid), "building_id": int(st.bunker), "design_id": int(st.did), "back": bool(st.back)}, String(o.error), HT.cost_text(o.cost) if int(o.go) > 0 else "",
		func(): st_of(hud).at = -1)


# ---------------------------------------------------------------- the panel
static func sync(hud) -> void:
	var st := st_of(hud)
	if int(st.cid) < 0:
		return
	var w: SimWorld = hud._world()
	if not shown(hud) or page(hud, w).is_empty():
		close(hud)
		return
	var p := page(hud, w)
	var d := {"head": name_of(p), "lines": [["%d of %d elements%s, %d lost so far." % [int(p.elements), int(p.cap), ", %d on order" % int(p.ordered) if int(p.ordered) > 0 else "", int(p.losses)], ""]]}
	if not (p.refit as Dictionary).is_empty():
		d.lines.append([p.refit.text, "amber"])
	match String(st.view):
		"merge", "move": _targets_data(hud, st, p, d)
		"refit": _refit_data(hud, w, p, d)
		_: _main_data(hud, w, st, p, d)
	d.from = int(st.from)
	d.turn = func(n): _put(hud, {"from": n})
	Edge13.side_panel(hud, PANEL, d)


static func _main_data(hud, w: SimWorld, st: Dictionary, p: Dictionary, d: Dictionary) -> void:
	d.list_head = "Click to tick platoons"
	d.rows = (p.platoons as Array).map(func(g):
		var id := int(g.id)
		var on: bool = st.ticks.has(id)
		return {"name": "Platoon_%d" % id, "mark": "box_on" if on else "box_off", "on": on, "words": String(g.name), "right": platoon_words(g), "why": g.split,
			"tip": "%s\n%s" % [g.split if g.split != "" else "It can be split off.", "Click to take the tick away." if on else "Click to tick it."], "act": func(): tick(hud, id)})
	d.edit = {"label": "New name", "text": String(st.name), "empty": "chosen by itself", "key": "split", "tip": "The name of the company a split makes. Left empty it gets one by itself. Enter ends the typing.",
		"changed": func(now: String):
			st_of(hud).name = now
			hud.get_meta("s7_split_cmd", {})["name"] = now}
	var past := record(w, p.line)
	d.foot = [["What came and went", "yellow"]] if not past.is_empty() else [["Nothing came or went yet.", "dim"]]
	for l in past.slice(0, RECORD):
		d.foot.append([l, ""])


static func tick(hud, id: int) -> void:
	if int(st_of(hud).cid) < 0:
		return
	var ticks: Array = (st_of(hud).ticks as Array).duplicate()
	if ticks.has(id):
		ticks.erase(id)
	else:
		ticks.append(id)
		ticks.sort()
	_put(hud, {"ticks": ticks})


static func _targets_data(hud, st: Dictionary, p: Dictionary, d: Dictionary) -> void:
	var gid := int(st.ticks[0]) if String(st.view) == "move" and not (st.ticks as Array).is_empty() else -1
	var row: Array = (p.platoons as Array).filter(func(g): return int(g.id) == gid)
	d.lines.append(["The whole company goes over; its captain takes a platoon there." if String(st.view) == "merge" else "Platoon %d goes over with %s." % [gid, platoon_words(row[0]) if not row.is_empty() else "nobody"], ""])
	d.list_head = "Click a company"
	d.rows = (p.others as Array).map(func(o):
		var why := String(o.merge) if String(st.view) == "merge" else String(row[0].transfer.get(int(o.id), "")) if not row.is_empty() else ONE_TICK
		return {"name": "Company_%d" % int(o.id), "mark": "ready" if why == "" else "no", "words": name_of(o), "right": _n(int(o.elements), "element"), "why": why, "tip": why if why != "" else "Click to give the order.",
			"act": func(): give(hud, _target_cmd(st, int(o.id)))})


static func give(hud, cmd: Dictionary) -> void:
	var order := cmd.merged({"issuer": hud._pf()})
	var why: String = hud._world().preview_command(order)
	if why != "":
		hud._hint.text = why
		hud._hint.show()
		return
	hud._issue(order)
	FreightPage13._refresh(hud)


static func _refit_data(hud, w: SimWorld, p: Dictionary, d: Dictionary) -> void:
	if not (p.refit as Dictionary).is_empty():
		d.list_head = "Its vehicles"
		var ids: Array = p.refit.members.keys()
		ids.sort()
		d.rows = ids.map(func(uid):
			var unit: Dictionary = SimWorld.Reorg13.unit_of(w, int(uid))
			var phase: Array = PHASES[p.refit.members[uid]]
			return {"name": "Member_%d" % int(uid), "mark": phase[0], "words": String(Content.unit(String(unit.get("def", ""))).get("name", "Vehicle")), "right": phase[1],
				"why": String(p.refit.info[uid].get("why", "")), "tip": String(p.refit.info[uid].get("why", "")), "act": func(): pass})
		return
	var o := offer(hud, w)
	if String(o.error) != "":
		d.lines.append([o.error, "red"])
	if int(o.go) > 0:
		d.lines.append(["%s of %d get %s: %s." % [_n(int(o.go), "vehicle"), o.members.size(), o.design, HT.cost_text_long(o.cost)], ""])
		var short := Edge13.missing_words(w, hud._pf(), o.cost)
		if short != "":
			d.lines.append(["You are short of %s: the Workshop waits for it." % short, "yellow"])
		d.lines.append(["About %s of work in one place." % FindsPage13.time_words(int(o.seconds)), ""])
	d.list_head = "Its vehicles of this kind"
	d.rows = (o.members as Array).map(func(m): return {"name": "Member_%d" % int(m.id), "mark": "ready" if m.why == "" else "no", "words": m.name,
		"right": "%s  %s" % [HT.cost_text(m.cost), FindsPage13.time_words(int(m.seconds))] if m.why == "" else "stays as it is", "why": m.why, "tip": m.why if m.why != "" else "It goes.", "act": func(): pass})


# ---------------------------------------------------------------- the Forces panel, keys, events
static func add_company_button(hud, card: Dictionary, model: Dictionary) -> void:
	var ids: Array = (model.units as Array).map(func(u): return int(u.id))
	var b := U6.small_button(card.buttons, "Reorganize", "Split, merge, move a platoon, refit its vehicles" if not ids.is_empty() else "Unavailable: " + NOT_HERE, 110)
	b.name = "Reorganize"
	b.disabled = ids.is_empty()
	b.pressed.connect(func():
		_select(hud, ids)
		if hud.get("ui6a") != null and hud.ui6a.is_open():
			hud.ui6a.close()
		open(hud, int(model.id)))


static func _select(hud, ids: Array) -> void:
	if hud.mv.has_method("select_ids"):
		hud.mv.select_ids(ids)
	else:
		hud.mv.set("selection", ids.duplicate())


## Escape: one step back; the company stays selected.
static func input(hud, event: InputEvent) -> bool:
	if not (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE) or not shown(hud) or Edge13.covered(hud):
		return false
	_back(hud)
	return true


## After a split or a move the company on the page stays selected, after a merge the one that took it in: the record shows what happened.
static func event(hud, w: SimWorld, ev: Dictionary) -> void:
	var st := st_of(hud)
	if int(st.cid) < 0:
		return
	if String(ev.type) == "Reorg13RefitDone" and int(ev.company_id) == int(st.cid):
		st.at = -1
	if String(ev.type) != "Reorg13Done" or not int(st.cid) in [int(ev.from), int(ev.to)]:
		return
	var cid := int(ev.to) if String(ev.what) == "merge" else int(st.cid)   # after _follow it is that company already
	var c: Dictionary = w.sys_state.companies.companies.get(cid, {})
	if c.is_empty():
		return
	_select(hud, SimWorld.Companies.units_of(w, c))
	st.merge({"cid": cid, "view": "main", "ticks": [], "name": "", "from": 0, "at": -1}, true)
	hud._card_sig = "?"
