extends RefCounted
## G13 slice 7 TPL-02: Templates on the work crew card. The list (both templates, the running ones), the preview on the map (template_view13.gd: it follows the
## mouse, turns with R, is put down by a click, a click on a building leaves it out), Confirm, and a running template with Cancel and Cancel and Undo.
## Until Confirm nothing is in the match. Template13.check costs 5 to 19 ms and is asked only when the template, its place, its turning or the parts left out
## changed, at most every LOOK_MS while the mouse moves, and every STILL_MS while it lies still (somebody may build there). Escape and the right mouse button
## step back; no key or click of the preview reaches the map or the pause menu. Every call comes from s7_hud13.gd.

const HT = preload("res://presentation/hud/hud_theme.gd")
const FreightPage13 = preload("res://presentation/hud/freight_page13.gd")
const FindsPage13 = preload("res://presentation/hud/finds_page13.gd")
const Edge13 = preload("res://presentation/hud/blueprint_page13.gd")
const TemplateView13 = preload("res://presentation/view/template_view13.gd")
const Foot13 = preload("res://sim/systems/foot13.gd")
const CS7 = preload("res://sim/systems/content13_s7.gd")
const KEY := "SHIFT+Q"   # the work crew card's button
const META := "s7_tpl"   # {view "" (closed) | list | place | job, tpl, rot, skip, mid, held, sites, site, seen, key, ms, job, from}
const PANEL := "S7Template"
const LOOK_MS := 90
const STILL_MS := 2000
const SNAP := 9.0        # tiles around an entrance in which a template that belongs around one sticks to it
const TPL_KEYS := ["Q", "W"]
const JOB_KEYS := ["E", "R", "T", "Y", "U", "I"]
const NO_DOOR := "You have no bunker entrance: this template stands around one."
const NO_SITE := "No free place was found near your bunker or crew. Move it with the mouse."
const ORDER := {"no": 0, "later": 1, "skip": 2, "now": 3, "ready": 4, "there": 5}
const JOB_STATE := {"done": "there", "work": "now", "gone": "no", "wait": "later", "no": "no"}
const LAND_KEYS := [KEY_P, KEY_M, KEY_Q, KEY_E, KEY_W, KEY_D]   # letters the map and the pause keep while a preview is open


# ---------------------------------------------------------------- state
static func st_of(hud) -> Dictionary:
	return hud.get_meta(META, {"view": ""})


static func view_of(hud) -> String:
	return String(st_of(hud).view)


static func _put(hud, values: Dictionary) -> void:
	var st: Dictionary = st_of(hud).duplicate()
	st.merge(values, true)
	hud.set_meta(META, st)
	hud.set_meta("s6_sure", "")
	FreightPage13._refresh(hud)


## The work crews among these units that can take the order.
static func crews(w: SimWorld, fid: int, ids: Array) -> Array:
	return ids.map(func(i): return int(i)).filter(func(i):
		var e = w.entities.get(i)
		return e != null and e.kind == "unit" and int(e.owner) == fid and not e.has("garrisoned_in") and bool(Content.unit(String(e.def)).get("can_build", false)))


static func _picked(hud) -> Array:
	var sel = hud.mv.get("selection")
	return crews(hud._world(), hud._pf(), sel) if sel is Array else []


static func job(hud, w: SimWorld, id: int) -> Dictionary:
	for j in SimWorld.Template13.jobs(w, hud._pf()):
		if int(j.job_id) == id:
			return j
	return {}


static func doors(w: SimWorld, fid: int) -> Array:
	return w.buildings_of(fid, SimWorld.Understrike11.ENTRANCE).filter(func(b): return bool(b.built))


## The place the search starts from: the nearest own bunker entrance, else the crew.
static func _around(hud, w: SimWorld) -> Vector2i:
	var mine := _picked(hud)
	var at: Vector2 = w.entities[mine[0]].pos if not mine.is_empty() else Vector2.ZERO
	var best := Vector2i(at.floor())
	var far := INF
	for b in doors(w, hud._pf()):
		if at.distance_to(b.pos) < far:
			far = at.distance_to(b.pos)
			best = Foot13.rect(b).get_center()
	return best


static func choose(hud, tpl: String) -> void:
	var w: SimWorld = hud._world()
	for f in ["cancel_placement", "cancel_point_pick"]:
		if hud.mv.has_method(f):
			hud.mv.call(f)
	var around := _around(hud, w)
	var sites: Array = SimWorld.Template13.sites(w, hud._pf(), tpl, around)
	var st := {"view": "place", "tpl": tpl, "rot": 0, "skip": [], "mid": around, "held": true, "hand": _hand(hud), "sites": sites, "site": -1, "from": 0, "key": "", "seen": {}}
	if not sites.is_empty():
		st.merge({"rot": int(sites[0].rot), "mid": sites[0].origin + grip(tpl, int(sites[0].rot)), "site": 0}, true)
		_look_at(hud, st.mid)
	_put(hud, st)


static func _look_at(hud, tile: Vector2i) -> void:
	if hud.mv.has_method("center_camera_on"):
		hud.mv.center_camera_on(Vector2(tile))


static func next_site(hud) -> void:
	if view_of(hud) == "":   # pressed in the moment the page closed itself
		return
	var st := st_of(hud)
	var sites: Array = st.sites
	var i := int(st.site) + 1
	if i >= sites.size():   # once round: the ground may have changed
		sites = SimWorld.Template13.sites(hud._world(), hud._pf(), String(st.tpl), _around(hud, hud._world()))
		i = 0
	if sites.is_empty():
		_put(hud, {"sites": []})
		return
	var mid: Vector2i = sites[i].origin + grip(String(st.tpl), int(sites[i].rot))
	_look_at(hud, mid)
	_put(hud, {"sites": sites, "site": i, "rot": int(sites[i].rot), "mid": mid, "held": false, "skip": []})


static func toggle(hud, ns: Array) -> void:
	if view_of(hud) == "":
		return
	var skip: Array = (st_of(hud).skip as Array).duplicate()
	var out: bool = ns.any(func(n): return not skip.has(n))
	for n in ns:
		skip.erase(n)
		if out:
			skip.append(n)
	skip.sort()
	_put(hud, {"skip": skip})


static func close(hud) -> void:
	hud.set_meta(META, {"view": ""})
	hud.set_meta("s6_sure", "")
	Edge13.hide_side(hud, PANEL)
	var v := TemplateView13.of(hud.mv)
	if v != null:
		v.clear()


static func _back(hud) -> void:
	if view_of(hud) == "list":
		close(hud)
		FreightPage13._refresh(hud)
	else:
		_put(hud, {"view": "list", "from": 0})


# ---------------------------------------------------------------- the look at the ground
## Where the mouse holds a template, tiles from its corner: the entrance's place when it stands around one, else its centre (its own "middle" may lie outside).
static func grip(tpl: String, rot: int) -> Vector2i:
	var pl: Dictionary = SimWorld.Template13.plan(tpl, rot)
	return pl.middle if bool(CS7.TEMPLATES[tpl].entrance) else pl.size / 2


static func origin_of(st: Dictionary) -> Vector2i:
	return st.mid - grip(String(st.tpl), int(st.rot))


## Template13.check of the place shown, from memory while nothing changed.
static func look(hud) -> Dictionary:
	var st := st_of(hud)
	var key := str([st.tpl, st.rot, st.mid, st.skip])
	var now := Time.get_ticks_msec()
	if key == String(st.key) and now - int(st.ms) < STILL_MS:
		return st.seen
	st.seen = SimWorld.Template13.check(hud._world(), hud._pf(), String(st.tpl), origin_of(st), int(st.rot), st.skip)
	st.key = key
	st.ms = now
	hud.set_meta("s7_tpl_checks", int(hud.get_meta("s7_tpl_checks", 0)) + 1)   # a test counts them
	return st.seen


## The tile the middle goes to for a place on the map; a template around an entrance sticks to the nearest one.
static func mid_for(w: SimWorld, fid: int, tpl: String, at: Vector2) -> Vector2i:
	var out := Vector2i(at.floor())
	if not bool(CS7.TEMPLATES[tpl].entrance):
		return out
	var far := SNAP
	for b in doors(w, fid):
		var c: Vector2i = Foot13.rect(b).get_center()
		if at.distance_to(Vector2(c) + Vector2(0.5, 0.5)) < far:
			far = at.distance_to(Vector2(c) + Vector2(0.5, 0.5))
			out = c
	return out


## The mouse is on the map, not on a panel or a button.
static func _on_map(hud) -> bool:
	return not hud.is_inside_tree() or hud.get_viewport().gui_get_hovered_control() == null


## Where the mouse is, in the window; a preview stays on the suggested place until it moves.
static func _hand(hud) -> Vector2:
	return hud.get_viewport().get_mouse_position() if hud.is_inside_tree() else hud.mv.mouse_world()


static func _open(hud) -> bool:
	return view_of(hud) != "" and not hud.bunker.active and not _picked(hud).is_empty()


## Every frame: the ghosts follow the mouse.
static func frame(hud) -> void:
	var st := st_of(hud)
	if String(st.view) == "":
		return
	if not _open(hud):
		close(hud)
		return
	if String(st.view) == "place":
		if st.has("hand") and st.hand.distance_to(_hand(hud)) > 4.0:
			st.erase("hand")
		if bool(st.held) and not st.has("hand") and _on_map(hud) and Time.get_ticks_msec() - int(st.get("ms", 0)) >= LOOK_MS:
			st.mid = mid_for(hud._world(), hud._pf(), String(st.tpl), hud.mv.mouse_world())
		look(hud)
	_draw(hud)


static func _draw(hud) -> void:
	var st := st_of(hud)
	var v := TemplateView13.attach(hud.mv)
	var rows: Array = []
	if String(st.view) == "place":
		var seen: Dictionary = st.seen
		var pl: Dictionary = SimWorld.Template13.plan(String(st.tpl), int(st.rot))
		var at := origin_of(st)
		var over: int = v.part_at(Vector2i(hud.mv.mouse_world().floor())) if not bool(st.held) and _on_map(hud) else -1
		var line := String(seen.why)
		if line == "":
			line = "Click: put it down here.  R: turn." if bool(st.held) else "Click a building to leave it out, or the ground to move there."
		v.show_plan(Rect2i(at, pl.size), pl.lanes.map(func(l): return Rect2i(at + l.position, l.size)), seen.parts, line, String(seen.why) != "", over)
	elif String(st.view) == "job":
		var j := job(hud, hud._world(), int(st.job))
		if j.is_empty():
			v.clear()
			return
		var pl: Dictionary = SimWorld.Template13.plan(String(j.template), int(j.rot))
		for p in j.parts:
			if not String(p.state) in ["done"]:
				rows.append((p as Dictionary).merged({"state": JOB_STATE[p.state]}, true))
		v.show_plan(Rect2i(j.origin, pl.size), pl.lanes.map(func(l): return Rect2i(j.origin + l.position, l.size)), rows, String(j.name), false, v.part_at(Vector2i(hud.mv.mouse_world().floor())))
	else:
		v.clear()


# ---------------------------------------------------------------- words (pure)
static func title_of(tpl: String) -> String:
	return String(CS7.TEMPLATES.get(tpl, {}).get("name", tpl))


## The parts as rows: the same building with the same state and the same reason is one row. Those that cannot stand come first.
static func groups(parts: Array) -> Array:
	var by := {}
	var out: Array = []
	for p in parts:
		var key := "%s|%s|%s" % [p.state, p.def, p.why]
		if not by.has(key):
			by[key] = {"state": String(p.state), "words": String(p.words), "why": String(p.why), "ns": [], "at": out.size()}
			out.append(by[key])
		by[key].ns.append(int(p.n))
	out.sort_custom(func(a, b): return [ORDER[a.state], a.at] < [ORDER[b.state], b.at])
	return out


static func job_words(j: Dictionary) -> String:
	if String(j.why) != "":
		return String(j.why)
	return "The crews finish what they began, then it ends." if bool(j.stopped) else "The crews are at work."


static func short_job(j: Dictionary) -> String:
	return "%d/%d%s" % [int(j.built), j.parts.size(), {"money": " · short of goods", "unit": " · unit in the way", "need": " · waits", "crew": " · no crew"}.get(String(j.kind), "") if String(j.why) != "" else ""]


## What Cancel and Undo pays back now: the game's own rule for a foundation (Construction, cancel_building).
static func undo_money(w: SimWorld, fid: int, j: Dictionary) -> Dictionary:
	var out := {}
	for p in j.parts:
		if String(p.state) != "work":
			continue
		for b in w.buildings_of(fid, String(p.def)):
			if b.cell == p.cell and not bool(b.built):
				var paid: Dictionary = b.get("paid", Content.building(b.def).cost)
				for k in SimWorld.LEDGER_KEYS:
					var n := int(paid.get(k, 0))
					n = n if float(b.progress) < SimWorld.Construction.REFUND_FULL_BELOW else n / 2
					if n > 0:
						out[k] = int(out.get(k, 0)) + n
	return out


# ---------------------------------------------------------------- the card
static func unit_sig(hud, w: SimWorld, ents: Array) -> String:
	var mine := crews(w, hud._pf(), ents.map(func(e): return int(e.id)))
	if mine.is_empty():
		return ""
	var st := st_of(hud)
	var jobs: Array = SimWorld.Template13.jobs(w, hud._pf())
	if String(st.view) == "":
		return "|tp%d" % jobs.size()
	var out: Array = [st.view, FindsPage13.sure(hud), hud.layer.canvas_size() if hud.layer != null else 0]
	match String(st.view):
		"list":
			out.append(jobs.map(func(j): return [j.job_id, short_job(j)]))
			out.append(doors(w, hud._pf()).is_empty())
		"place":
			var seen: Dictionary = st.seen
			out.append_array([st.tpl, st.rot, st.skip, st.held, st.has("hand"), st.site, st.sites.size(), seen.get("why", ""), seen.get("cost", {})])
		"job":
			var j := job(hud, w, int(st.job))
			out.append_array([st.job, j.get("built", 0), j.get("why", ""), j.get("stopped", false), j.get("crews", 0), undo_money(w, hud._pf(), j) if not j.is_empty() else {},
				mine.filter(func(i): return int(w.entities[i].get("fort_line", -1)) != int(st.job))])
	return "|tp" + str(hash(out))


static func _btn(hud, title: String, key: String, tip: String, action: Callable, cmd := {}, why := "", sub := "") -> Button:
	return FreightPage13._btn(hud, title, key.replace("SHIFT+", "Sh+"), key, tip, action, cmd, why, "", sub)


## The button that opens it (only when a work crew is among the units).
static func add_unit_buttons(hud, ids: Array) -> void:
	var w: SimWorld = hud._world()
	if crews(w, hud._pf(), ids).is_empty():
		return
	var jobs: Array = SimWorld.Template13.jobs(w, hud._pf())
	_btn(hud, "Templates", KEY, "Whole bases in one order: choose one, look at it on the map, turn it, leave buildings out, then confirm.", func():
		_put(hud, {"view": "list", "from": 0}), {}, "", "%d running" % jobs.size() if not jobs.is_empty() else "")


## While the page is open it takes the whole card of the selected units.
static func build_units(hud, ids: Array) -> bool:
	var w: SimWorld = hud._world()
	var mine := crews(w, hud._pf(), ids)
	var view := view_of(hud)
	if view == "":
		return false
	if mine.is_empty() or hud.bunker.active:
		close(hud)
		return false
	if view == "job" and job(hud, w, int(st_of(hud).job)).is_empty():
		st_of(hud).view = "list"
		view = "list"
	match view:
		"list": _build_list(hud, w)
		"place": _build_place(hud, mine)
		"job": _build_job(hud, w, mine)
	_btn(hud, "Back", "L", "The crew's own card." if view == "list" else "The list of templates.", func(): _back(hud))
	return true


static func _build_list(hud, w: SimWorld) -> void:
	hud._card_title.text = "TEMPLATES  ·  choose one, then move it over the map"
	var list: Array = SimWorld.Template13.list(w, hud._pf())
	for i in list.size():
		var t: Dictionary = list[i]
		_btn(hud, String(t.name), TPL_KEYS[i], "%s\n%d buildings, %d x %d tiles\n%s\nOne crew needs about %s." % [t.desc, int(t.parts), int(t.size[0]), int(t.size[1]), HT.cost_text_long(t.cost),
			FindsPage13.time_words(int(t.seconds))], func(): choose(hud, String(t.id)), {}, NO_DOOR if bool(t.entrance) and doors(w, hud._pf()).is_empty() else "", HT.cost_text(t.cost))
	var jobs: Array = SimWorld.Template13.jobs(w, hud._pf())
	var from := clampi(int(st_of(hud).get("from", 0)), 0, maxi(0, jobs.size() - 1)) / JOB_KEYS.size() * JOB_KEYS.size()
	for i in mini(JOB_KEYS.size(), jobs.size() - from):
		var j: Dictionary = jobs[from + i]
		_btn(hud, "Running: " + String(j.name), JOB_KEYS[i], "%s\nShow it, send a crew, cancel it." % job_words(j), func(): _put(hud, {"view": "job", "job": int(j.job_id), "from": 0}), {}, "", short_job(j))
	if jobs.size() > JOB_KEYS.size():
		_btn(hud, "More %d/%d" % [from / JOB_KEYS.size() + 1, ceili(jobs.size() / float(JOB_KEYS.size()))], "O", "The next running templates.",
			func(): _put(hud, {"from": from + JOB_KEYS.size() if from + JOB_KEYS.size() < jobs.size() else 0}))


static func _build_place(hud, mine: Array) -> void:
	var seen := look(hud)
	var st := st_of(hud)
	hud._card_title.text = "%s  ·  %s" % [title_of(String(st.tpl)).to_upper(), "follows the mouse: click to put it down" if bool(st.held) else "click a building to leave it out"]
	var cmd := {"type": "template13_place", "template": String(st.tpl), "origin": origin_of(st), "rot": int(st.rot), "unit_ids": mine, "skip": (st.skip as Array).duplicate()}
	Edge13.order_btn(hud, "Confirm", "C", "The crews build it, one building after the other. Each is paid for when it is begun.", cmd, String(seen.why), HT.cost_text(seen.cost))
	_btn(hud, "Turn", "R", "A quarter to the right.", func(): _put(hud, {"rot": (int(st_of(hud).get("rot", 0)) + 1) % 4}), {}, "", "side %d of 4" % (int(st.rot) + 1))
	if bool(st.held):
		_btn(hud, "Put Down", "F", "It stays here. A click on the map does the same.", func(): _put(hud, {"held": false}))
	else:
		_btn(hud, "Move", "F", "It follows the mouse again. The right mouse button does the same.", func(): _put(hud, {"held": true}))
	var n: int = st.sites.size()
	_btn(hud, "Suggested Place", "G", "The best free places near your bunker, one after the other.", func(): next_site(hud), {}, NO_SITE if n == 0 else "",
		("%d of %d" % [int(st.site) + 1, n] if (not bool(st.held) or st.has("hand")) and int(st.site) >= 0 else "%d found" % n) if n > 0 else "")
	_btn(hud, "All Buildings", "X", "Put every building back that you left out.", func(): _put(hud, {"skip": []}), {}, "" if not (st.skip as Array).is_empty() else "No building is left out.")


static func _build_job(hud, w: SimWorld, mine: Array) -> void:
	var j := job(hud, w, int(st_of(hud).job))
	var id := int(j.job_id)
	hud._card_title.text = "%s  ·  %d of %d stand" % [String(j.name).to_upper(), int(j.built), j.parts.size()]
	var fresh := mine.filter(func(i): return int(w.entities[i].get("fort_line", -1)) != id)
	_btn(hud, "Send Crew", "C", "The selected crews join the work.", func(): FreightPage13._refresh(hud),
		{"type": "template13_place", "template": j.template, "origin": j.origin, "rot": int(j.rot), "unit_ids": fresh, "skip": j.skip} if not fresh.is_empty() and not bool(j.stopped) else {},
		"It is cancelled already." if bool(j.stopped) else "" if not fresh.is_empty() else "The selected crews work on it already.", "%d at work" % int(j.crews))
	_btn(hud, "Show", "F", "Move the view there.", func(): _look_at(hud, j.origin + SimWorld.Template13.plan(String(j.template), int(j.rot)).size / 2))
	FindsPage13.confirm_btn(hud, "tpl:%d" % id, "Cancel", "X", "No further building is begun.", {"type": "template13_cancel", "job_id": id, "undo": false},
		"The crews finish what they have begun. Nothing is paid back.")
	var back := undo_money(w, hud._pf(), j)
	FindsPage13.confirm_btn(hud, "undo:%d" % id, "Cancel and Undo", "Z", "No further building is begun, and the unfinished ones are taken away. Finished ones stay.",
		{"type": "template13_cancel", "job_id": id, "undo": true}, "%s back for the unfinished buildings." % HT.cost_text_long(back) if not back.is_empty() else "Nothing unfinished stands: nothing is paid back.")


# ---------------------------------------------------------------- the panel
static func sync(hud) -> void:
	if view_of(hud) == "":
		return
	if not _open(hud):
		close(hud)
		return
	var w: SimWorld = hud._world()
	var d := {}
	match view_of(hud):
		"list": d = _list_data(hud, w)
		"place": d = _place_data(hud, w)
		"job": d = _job_data(hud, w)
	if d.is_empty():
		Edge13.hide_side(hud, PANEL)
		return
	d.from = int(st_of(hud).get("from", 0))
	d.turn = func(n): _put(hud, {"from": n})
	Edge13.side_panel(hud, PANEL, d)


static func _list_data(hud, w: SimWorld) -> Dictionary:
	var lines: Array = []
	for t in SimWorld.Template13.list(w, hud._pf()):
		lines.append(["%s: %s" % [t.name, t.desc], ""])
		var short := Edge13.missing_words(w, hud._pf(), t.cost)
		lines.append(["%s. Power %+d." % [HT.cost_text_long(t.cost), int(t.power)] + (" You are short of %s." % short if short != "" else ""), "yellow" if short != "" else "dim"])
	for j in SimWorld.Template13.jobs(w, hud._pf()):
		lines.append(["Running: %s, %d of %d. %s" % [j.name, int(j.built), j.parts.size(), job_words(j)], "amber"])
	return {"head": "Templates", "lines": lines.slice(0, 12)}


static func _rows(hud, parts: Array, act: Callable) -> Array:
	var out: Array = []
	for g in groups(parts):
		var ns: Array = g.ns
		out.append({"name": "Parts_%d" % int(ns[0]), "mark": g.state, "words": ("%d x " % ns.size() if ns.size() > 1 else "") + String(g.words), "right": String(Edge13.STATE_WORDS[g.state]),
			"why": g.why, "tip": "%s\n%s" % [g.why if g.why != "" else String(g.words), "Click to put back." if g.state == "skip" else "Click to leave out."] if view_of(hud) == "place" else String(g.why),
			"act": func(): act.call(ns)})
	return out


static func _place_data(hud, w: SimWorld) -> Dictionary:
	var st := st_of(hud)
	var seen := look(hud)
	var lines: Array = []
	if String(seen.why) != "":
		lines.append([seen.why, "red"])
	var short := Edge13.missing_words(w, hud._pf(), seen.cost)
	lines.append(["Price: %s." % HT.cost_text_long(seen.cost), ""])
	if short != "":
		lines.append(["You are short of %s. The crews build what they can and wait for the rest." % short, "yellow"])
	var hands := maxi(1, _picked(hud).size())
	lines.append(["Power %+d. About %s of work for one crew%s." % [int(seen.power), FindsPage13.time_words(int(seen.seconds)), ", %d are selected" % hands if hands > 1 else ""], ""])
	lines.append(["Its roads are open." if seen.lanes_ok else "Its roads are not open.", "green" if seen.lanes_ok else "red"])
	var out: int = seen.parts.size() - int(seen.ready)
	return {"head": "%s, %s" % [title_of(String(st.tpl)), "%d of %d buildings" % [int(seen.ready), seen.parts.size()] if out > 0 else "%d buildings" % seen.parts.size()], "lines": lines,
		"list_head": "Click a row to leave it out", "rows": _rows(hud, seen.parts, func(ns): toggle(hud, ns))}


static func _job_data(hud, w: SimWorld) -> Dictionary:
	var j := job(hud, w, int(st_of(hud).job))
	if j.is_empty():
		return {}
	var lines: Array = [[job_words(j), "yellow" if String(j.why) != "" else "green"], ["%d of %d buildings stand, %d crew%s at work." % [int(j.built), j.parts.size(), int(j.crews), "" if int(j.crews) == 1 else "s"], ""]]
	var back := undo_money(w, hud._pf(), j)
	lines.append(["Cancel and Undo gives back %s now." % HT.cost_text_long(back) if not back.is_empty() else "Nothing unfinished stands: Cancel and Undo gives nothing back.", "dim"])
	var parts: Array = j.parts.map(func(p): return (p as Dictionary).merged({"state": JOB_STATE[p.state], "why": p.why if p.state != "gone" else "It was begun and is gone."}, true))
	return {"head": String(j.name), "lines": lines, "list_head": "Its buildings", "rows": _rows(hud, parts, func(_ns): pass)}


# ---------------------------------------------------------------- mouse and keys
## Every event the buttons and panels did not take, before the map, the card's keys and the pause menu see it; true = used up.
static func input(hud, event: InputEvent) -> bool:
	if not _open(hud) or Edge13.covered(hud):
		return false
	var placing := view_of(hud) == "place"
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			_back(hud)
			return true
		if not placing or event.ctrl_pressed or event.alt_pressed or event.meta_pressed or event.shift_pressed:
			return false
		var letter: bool = event.keycode >= KEY_A and event.keycode <= KEY_Z
		return letter and not hud._hotkeys.has(OS.get_keycode_string(event.keycode)) and not LAND_KEYS.has(event.keycode)   # Stop, Hold, Attack-move: not now
	if not placing or not event is InputEventMouseButton or not event.pressed:
		return false
	var st := st_of(hud)
	match event.button_index:
		MOUSE_BUTTON_LEFT:
			var at: Vector2 = hud.mv.mouse_world()
			var tile := Vector2i(at.floor())
			if bool(st.held):
				_put(hud, {"held": false} if st.has("hand") else {"held": false, "mid": mid_for(hud._world(), hud._pf(), String(st.tpl), at), "site": -1})
				return true
			var n := part_at(hud, tile)
			if n > 0:
				toggle(hud, [n])
			elif not Rect2i(origin_of(st), SimWorld.Template13.plan(String(st.tpl), int(st.rot)).size).has_point(tile):
				_put(hud, {"mid": mid_for(hud._world(), hud._pf(), String(st.tpl), at), "site": -1})
			return true
		MOUSE_BUTTON_RIGHT:
			if bool(st.held):
				_back(hud)
			else:
				_put(hud, {"held": true})
			return true
	return false


static func part_at(hud, tile: Vector2i) -> int:
	for p in look(hud).parts:
		if Rect2i(p.cell, p.size).has_point(tile):
			return int(p.n)
	return -1


## A confirmed template opens its own view; one that is over leaves it.
static func event(hud, _w: SimWorld, ev: Dictionary) -> void:
	var st := st_of(hud)
	if String(ev.type) == "Template13Placed" and String(st.view) == "place" and String(st.tpl) == String(ev.template):
		hud.set_meta(META, {"view": "job", "job": int(ev.job_id), "from": 0})
		hud._card_sig = "?"
	elif String(ev.type) == "Template13Done" and String(st.view) == "job" and int(st.job) == int(ev.job_id):
		hud.set_meta(META, {"view": "list", "from": 0})
		hud._card_sig = "?"
