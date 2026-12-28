extends RefCounted
## G13 slice 6 (DISC-01 to 03, IND-01, IND-R1): the Finds page of the bunker card (Shift+D), its Rock Works tab (machines, refinery, spoil), the cards of
## a clicked find and a clicked refinery, the orders of a selected machine, and the alert lines of slice 6. Every number and every refusal comes from the
## sim's read-only page functions; what a find is stands here only once Finds13.page says it. Orders go as commands through FreightPage13._btn; what
## cannot be undone goes through confirm_btn (two presses). lab_page13.gd shares the panel and the helpers.

const Network13 = preload("res://sim/systems/network13.gd")
const Finds13 = preload("res://sim/systems/finds13.gd")
const Lab13 = preload("res://sim/systems/lab13.gd")
const Refine13 = preload("res://sim/systems/refine13.gd")
const Spoil13 = preload("res://sim/systems/spoil13.gd")
const Cave13 = preload("res://sim/systems/cave13.gd")
const Raids13S6 = preload("res://sim/systems/raids13_s6.gd")
const C6 = preload("res://sim/systems/content13_s6.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const FreightPage13 = preload("res://presentation/hud/freight_page13.gd")
const CivilPage13 = preload("res://presentation/hud/civil_page13.gd")

const PAGE := "finds"
const LAB_PAGE := "lab"
const ICON_GROUP := "g13_s6_icons"     # ART DIRECTOR PASS PENDING - OWNER REVIEW PENDING (tools/art/g13_s6_icons.gd)
const TABS := [["finds", "Finds", "Q"], ["works", "Rock Works", "W"]]
const CONFIRM_MS := 400                # a double click on the first press does not confirm
const SHORT := {"a_g13_splitter": "Splitter", "a_g13_cask": "Cask Carrier", "a_g13_ejector": "Ejector Truck"}
const STATE_WORDS := {"closed": "not opened", "digging": "being opened", "open": "open", "worked_out": "worked out", "filled": "filled in", "lost": "lost"}
const USE_WORDS := FreightPage13.USE_WORDS
const NO_LINK_FILL := "This find lies on a link: there is no chamber to fill in."
const NOT_OPEN := "There is no open chamber to fill in."
const NO_FINDS := "Nothing is found here yet: survey a floor or a link."


static func on(w: SimWorld, fid: int) -> bool:
	return w != null and Finds13.on(w) and Network13.plays(w, fid)


static func plays(w: SimWorld, fid: int, e: Dictionary) -> bool:
	return on(w, fid) and int(e.get("owner", -1)) == fid and not (e.get("understrike_floors", []) as Array).is_empty()


## The icons of slice 6 join the catalogue only in a match with finds.
static func open_icons(w: SimWorld) -> void:
	if w != null and Finds13.on(w):
		load("res://presentation/art/art_catalog.gd").merge_group(ICON_GROUP)


static func icon(id: String) -> Texture2D:
	return load("res://presentation/art/art_catalog.gd").icon(id)


# ------------------------------------------------------------------ words (pure)
static func caps(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)


static func floor_number(e: Dictionary, floor_id: int) -> int:
	return CivilPage13._floor_number(e, floor_id)


static func floor_by_id(e: Dictionary, floor_id: int) -> Dictionary:
	for f in e.get("understrike_floors", []):
		if int(f.id) == floor_id:
			return f
	return {}


## The bunker at the other end of a link of `bid`, -1 when it is gone.
static func far_bunker(w: SimWorld, bid: int, link_id: int) -> int:
	var net: Dictionary = w.sys_state[Network13.KEY]
	var link: Dictionary = net.links.get(link_id, {})
	for end in ["a", "b"]:
		var b := int(net.portals.get(int(link.get(end, -1)), {}).get("bunker", -1))
		if b >= 0 and b != bid:
			return b
	return -1


## "B2", or "link to Bunker 3".
static func place_words(w: SimWorld, e: Dictionary, floor_id: int, link_id: int) -> String:
	if link_id < 0:
		return "B%d" % floor_number(e, floor_id)
	var far := far_bunker(w, int(e.id), link_id)
	return "link to %s" % (Network13.bunker_name(w, far) if far >= 0 else "a lost bunker")


## "on B2", or "in the link to Bunker 3".
static func at_words(w: SimWorld, e: Dictionary, row: Dictionary) -> String:
	return ("on " if int(row.link_id) < 0 else "in the ") + place_words(w, e, int(row.floor_id), int(row.link_id))


static func cost_words(cost: Dictionary) -> String:
	var parts: Array = []
	for k in ["credits", "salvage", "ore", "timber", "rare_metals", "quartz", "exotics"]:
		if int(cost.get(k, 0)) > 0:
			parts.append("%d %s" % [int(cost[k]), C6.MATERIAL_WORDS.get(k, k)])
	return ", ".join(parts) if not parts.is_empty() else "free"


## The number and its unit are held together by a no-break space, so no line begins with a lone "s".
static func time_words(seconds: int) -> String:
	return "%d\u00a0s" % seconds if seconds < 120 else "%d\u00a0min" % ceili(seconds / 60.0)


## The name a find goes by: what the eye sees, or what research has proved.
static func find_name(row: Dictionary) -> String:
	return String(row.kind_name) if String(row.kind_name) != "" else caps(String(row.kind_look))


static func identity_words(row: Dictionary) -> String:
	match int(row.identity):
		0: return "Not known yet"
		1: return "First test done: not certain yet"
	return String(row.finding)


## A supported find's own line of C6.KINDS, {} before that.
static func _kind(row: Dictionary) -> Dictionary:
	for k in C6.KINDS:
		if String(row.kind_name) != "" and String(C6.KINDS[k].name) == String(row.kind_name):
			return C6.KINDS[k]
	return {}


## How much lies there: nothing is said before research has proved the kind.
static func amount_words(row: Dictionary) -> String:
	var kind := _kind(row)
	if kind.is_empty():
		return "not known until it is researched"
	if int(row.percent_left) < 0:
		return "nothing to mine"
	return "about %d of %d %s left" % [int(kind.amount) * int(row.percent_left) / 100, int(kind.amount), row.material]


## The chamber work of a find: {} while it was never opened.
static func chamber_work(e: Dictionary, row: Dictionary) -> Dictionary:
	for work in floor_by_id(e, int(row.floor_id)).get("works", []):
		if String(work.get("template", "")) in C6.FIND_WINGS:
			return work
	return {}


static func state_words(e: Dictionary, row: Dictionary) -> String:
	if bool(row.asks):
		return "waits for you"
	if String(row.state) == "digging":
		var work := chamber_work(e, row)
		if String(work.get("state", "")) == "digging":
			return "being opened, %d %%" % (100 * int(work.done) / maxi(1, (work.cells as Array).size()))
	if String(row.state) == "open" and not (row.job as Dictionary).is_empty():
		return "being worked"
	return String(STATE_WORDS.get(String(row.state), row.state))


## Who works there and for how long: "" when nobody does.
static func work_words(e: Dictionary, row: Dictionary) -> String:
	if String(row.sample) == "taking":
		return "A worker takes a sample: %d s left" % ceili(int(row.sample_left) * SimWorld.DT)
	if String(row.state) == "digging":
		return "The digging crew opens it"
	var job: Dictionary = row.job
	if job.is_empty():
		return ""
	if String(job.pause) != "":
		return "%s: %s" % [job.name, job.pause]
	if String(job.phase) != "work":
		return "%s: on its way" % job.name
	return "%s: next load in %d s, empty in about %s" % [job.name, int(job.seconds), time_words(seconds_to_empty(row))]


static func seconds_to_empty(row: Dictionary) -> int:
	var kind := _kind(row)
	var cycle: Array = C6.CYCLES.get(String(kind.get("material", "")), [1, 0])
	var loads := ceili(int(kind.get("amount", 0)) * int(row.percent_left) / 100.0 / int(cycle[0]))
	return maxi(0, loads - 1) * int(cycle[1]) / SimWorld.TICK_RATE + maxi(0, int(row.job.seconds))


## What the player can do next with this find, in one sentence.
static func next_words(row: Dictionary, sample: Dictionary) -> String:
	if bool(row.asks):
		return "Your crews have hit it and wait. Dig Through: what they cut is lost. Leave It: they stop here."
	match String(row.state):
		"filled", "lost":
			return "Nothing is left here."
		"worked_out":
			return "It is empty. Fill it in, or leave it open."
	if int(row.identity) < 2:
		if String(row.sample) == "":
			return "Take a sample."
		if String(row.sample) == "taking":
			return "Wait for the sample."
		if bool(sample.get("running", false)):
			return "The lab is testing the sample."
		return String(sample.missing) if String(sample.get("missing", "")) != "" else "Start its test on the Lab page (%s)." % cost_words(sample.get("cost", {}))
	if String(row.state) == "closed":
		return "Open it." if String(row.material) != "" or String(row.kind_name) != "Void" else "Nothing to gain here."
	if String(row.state) == "digging" or String(row.material) == "" or not (row.job as Dictionary).is_empty():
		return ""
	return "Build a %s on a Vehicle Workshop floor (Borers)." % row.machine if (row.machines as Array).is_empty() else "Send a %s to work it." % row.machine


static func _block(head: String, rows: Array, colors: Dictionary = {}) -> Dictionary:
	return CivilPage13._block(head, rows, colors)


# ------------------------------------------------------------------ page data (pure): blocks in the shape of CivilPage13.data
static func data(w: SimWorld, fid: int, e: Dictionary, tab: String, pick: Dictionary) -> Dictionary:
	var out := {"title": "", "left": [], "right": []}
	if not plays(w, fid, e):
		return {}
	_danger_block(out, w, fid, e)
	if tab == "works":
		_works_tab(out, w, fid, e, pick)
	else:
		_finds_tab(out, w, fid, e, pick)
	return out


## Raids on the floors of the finds, the labs and the refineries, first on the page.
static func _danger_block(out: Dictionary, w: SimWorld, fid: int, e: Dictionary) -> void:
	var rows: Array = []
	var held := {}
	for r in Raids13S6.page(w, fid, int(e.id)):
		held[int(r.floor_id)] = true
		rows.append([String(r.text)])
	for row in Finds13.page(w, fid, int(e.id)):
		var floor := floor_by_id(e, int(row.floor_id))
		if (floor.has("raid") or floor.has("occupied_by")) and not held.has(int(row.floor_id)):
			held[int(row.floor_id)] = true
			rows.append(["Raiders are on B%d: all work at the find there stands still." % floor_number(e, int(row.floor_id))])
	if not rows.is_empty():
		var red := {}
		for i in rows.size():
			red[i] = "red"
		out.left.append(_block("Danger", rows, red))


static func _finds_tab(out: Dictionary, w: SimWorld, fid: int, e: Dictionary, pick: Dictionary) -> void:
	var list: Array = Finds13.page(w, fid, int(e.id))
	var rows: Array = []
	var colors := {}
	for row in list:
		if int(row.id) == int(pick.find):
			colors[rows.size()] = "amber"
		rows.append([caps(place_words(w, e, int(row.floor_id), int(row.link_id))), find_name(row), state_words(e, row)])
	if rows.is_empty():
		rows.append([NO_FINDS])
	out.left.append(_block("Finds of %s" % Network13.bunker_name(w, int(e.id)), rows, colors))
	for row in list:
		if int(row.id) == int(pick.find):
			out.left.append(find_block(w, fid, e, row))
	out.right.append(_survey_block(w, fid, e))
	rows = []
	colors = {}
	for h in Cave13.map_rows(w, fid):   # a cavern's life stands with its find; farms are in the rows of the map only
		if String(h.kind) == "hydroponics" and int(h.bunker) == int(e.id):
			if int(h.look) > 0:
				colors[rows.size()] = "red"
			rows.append(["B%d: %s" % [floor_number(e, int(h.floor_id)), h.text]])
	if not rows.is_empty():
		out.right.append(_block("Life on your farms", rows, colors))


static func find_block(w: SimWorld, fid: int, e: Dictionary, row: Dictionary) -> Dictionary:
	var out := _block("%s: %s" % [caps(place_words(w, e, int(row.floor_id), int(row.link_id))), find_name(row)], [])
	for line in find_lines(w, fid, e, row):
		if String(line[1]) != "":
			out.colors[out.rows.size()] = line[1]
		out.rows.append([line[0]])
	return out


## The lines of one find: [[text, colour]], for the page and for the card of a clicked find.
static func find_lines(w: SimWorld, fid: int, e: Dictionary, row: Dictionary) -> Array:
	var out: Array = [["What it is: %s" % identity_words(row), ""]]
	if int(row.identity) == 2 and String(row.name) != "" and (row.signs as Dictionary).size() > 0:
		out.append(["Your people call it %s." % row.name, ""])
	out.append(["Amount: %s" % amount_words(row), ""])
	if not (row.signs as Dictionary).is_empty():
		out.append(["There are signs on the walls. Nobody can read them.", "dim"])
	for h in Cave13.page(w, fid).get("habitats", []):
		if int(h.find_id) == int(row.id):
			out.append(["Life: %s" % h.text, "" if int(h.look) == 0 else "red"])
	var who := work_words(e, row)
	if who != "":
		out.append([who, "red" if String((row.job as Dictionary).get("pause", "")) != "" else "green"])
	var next := next_words(row, Lab13.sample_row(w, fid, int(row.id)))
	if next != "":
		out.append(["Next: " + next, "amber"])
	return out


static func _survey_block(w: SimWorld, fid: int, e: Dictionary) -> Dictionary:
	var out := _block("Survey  (%s, %d s a place)" % [cost_words(C6.SURVEY_COST), 0], [])
	var open: Array = []
	var done := 0
	for s in Finds13.survey_rows(w, fid, int(e.id)):
		out.head = "Survey  (%s, %d s a place)" % [cost_words(C6.SURVEY_COST), int(s.total) / SimWorld.TICK_RATE]
		var place := place_words(w, e, int(s.floor_id), int(s.link_id))
		if String(s.state) == "running":
			if String(s.why) != "":
				out.colors[out.rows.size()] = "red"
			out.rows.append(["%s: %s" % [caps(place), String(s.why) if String(s.why) != "" else "%d s left" % ceili(int(s.left) * SimWorld.DT)]])
		elif String(s.state) == "none":
			open.append(place)
		else:
			done += 1
	out.rows.append(["Not surveyed: %s" % ", ".join(open) if not open.is_empty() else "Every place here is surveyed."])
	if done > 0 and not open.is_empty():
		out.colors[out.rows.size()] = "dim"
		out.rows.append(["Surveyed: %d" % done])
	return out


# ------------------------------------------------------------------ Rock Works: machines, refinery, spoil
## Every slice 6 machine of the bunker: [{id, def, name, floor_id, find_id, text, bad}].
static func machine_rows(w: SimWorld, fid: int, e: Dictionary) -> Array:
	var out: Array = []
	var finds := {}
	for row in Finds13.page(w, fid, int(e.id)):
		finds[int(row.id)] = row
	var trucks := {}
	for t in Spoil13.page(w, fid, int(e.id)).get("trucks", []):
		trucks[int(t.id)] = t
	for m in Refine13.page(w, fid, int(e.id)).get("machines", []):
		var text := "Free: waits for your order."
		var bad := false
		if trucks.has(int(m.id)):
			text = String(trucks[int(m.id)].text)
		elif finds.has(int(m.find_id)):
			var row: Dictionary = finds[int(m.find_id)]
			bad = String(row.job.get("pause", "")) != ""
			text = String(row.job.pause) if bad else "On its way to the find %s." % at_words(w, e, row) if String(row.job.get("phase", "")) != "work" \
				else "Loads %s %s: %d %%, %d s left." % [row.material, at_words(w, e, row), int(row.job.percent), int(row.job.seconds)]
		out.append(m.merged({"text": text, "bad": bad}))
	return out


static func machine_title(e: Dictionary, m: Dictionary) -> String:
	return "%s B%d" % [SHORT.get(String(m.def), m.name), floor_number(e, int(m.floor_id))]


static func plant_words(p: Dictionary) -> String:
	if String(p.pause) != "":
		return String(p.pause)
	return "%d %%, %d s left" % [int(p.percent), int(p.seconds)] if int(p.batch) > 0 else "waits for raw goods"


static func _works_tab(out: Dictionary, w: SimWorld, fid: int, e: Dictionary, pick: Dictionary) -> void:
	var bid := int(e.id)
	var page := Refine13.page(w, fid, bid)
	var rows: Array = []
	var colors := {}
	for m in machine_rows(w, fid, e):
		if int(m.id) == int(pick.machine):
			colors[rows.size()] = "amber"
		elif bool(m.bad):
			colors[rows.size()] = "red"
		rows.append(["%s: %s" % [machine_title(e, m), m.text]])
	if rows.is_empty():
		rows.append(["None yet. Build them on a Vehicle Workshop floor (Borers)."])
	out.left.append(_block("Machines", rows, colors))
	rows = []
	colors = {}
	for p in page.plants:
		if int(p.work_id) == int(pick.plant):
			colors[rows.size()] = "amber"
		rows.append(["B%d, %s: %s  ·  workers %d of %d" % [floor_number(e, int(p.floor_id)), p.line_name, plant_words(p), int(p.filled), int(p.posts)]])
	if rows.is_empty():
		rows.append(["None yet. Dig one with Dig Plans on any floor."])
	out.left.append(_block("Refineries", rows, colors))
	var goods := _block("Goods  (in Storage, and raw goods waiting)", [])
	for key in Refine13.KEYS:
		goods.bars[goods.rows.size()] = [int(page.stock[key]), int(page.room[key]), 0]
		goods.icons[goods.rows.size()] = "s6_" + key
		goods.rows.append([FreightPage13.short_name(key), "%d / %d  ·  raw %d" % [int(page.stock[key]), int(page.room[key]), int(page.raw[key])]])
	for key in Refine13.KEYS:
		goods.colors[goods.rows.size()] = "dim"
		goods.rows.append([USE_WORDS[key]])
	out.right.append(goods)
	var s := Spoil13.page(w, fid, bid)
	var heaps: Array = (s.heaps as Array).map(func(h): return "B%d: %d" % [floor_number(e, int(h.floor_id)), int(h.n)])
	var spoil: Array = [["In the Storage floor: %d of %d" % [int(s.stored), int(s.capacity)]]] if bool(s.yard) else []
	spoil.append(["Waiting: %s" % (", ".join(heaps) if not heaps.is_empty() else "none")])
	spoil.append([String(s.note)])
	out.right.append(_block("Spoil  (rock from digging)", spoil, {spoil.size() - 1: "dim"}))


# ------------------------------------------------------------------ the picks behind the buttons
static func _keep(hud, meta: String, ids: Array) -> int:
	var id := int(hud.get_meta(meta, -1))
	return id if ids.has(id) else (int(ids[0]) if not ids.is_empty() else -1)


static func _next(ids: Array, id: int) -> int:
	return int(ids[(ids.find(id) + 1) % ids.size()]) if not ids.is_empty() else -1


static func tab_of(hud) -> String:
	return String(hud.get_meta("s6_tab", "finds"))


## {find, finds, machine, machines (of the picked find), fleet, plant, plants, place, places}: ids, places as "f:<floor>" and "l:<link>".
static func picks(hud, w: SimWorld, e: Dictionary) -> Dictionary:
	var fid: int = hud._pf()
	var bid := int(e.id)
	var list: Array = Finds13.page(w, fid, bid)
	var out := {"finds": list.map(func(r): return int(r.id))}
	out.find = _keep(hud, "s6_find", out.finds)
	out.row = {}
	for r in list:
		if int(r.id) == int(out.find):
			out.row = r
	out.machines = (out.row.get("machines", []) as Array).map(func(m): return int(m.id))
	out.use = _keep(hud, "s6_use", out.machines)
	out.fleet = Finds13.machines(w, e).map(func(m): return int(m.id))
	out.machine = _keep(hud, "s6_machine", out.fleet)
	out.plants = (Refine13.page(w, fid, bid).plants as Array).map(func(p): return int(p.work_id))
	out.plant = _keep(hud, "s6_plant", out.plants)
	out.places = Finds13.survey_rows(w, fid, bid).filter(func(s): return String(s.state) == "none").map(func(s):
		return "l:%d" % int(s.link_id) if int(s.link_id) >= 0 else "f:%d" % int(s.floor_id))
	var place := String(hud.get_meta("s6_place", ""))
	if not out.places.has(place):   # the viewed floor first
		place = "f:%d" % int(e.understrike_floors[hud._us_index(e.understrike_floors)].id)
		if not out.places.has(place) and not out.places.is_empty():
			place = String(out.places[0])
	out.place = place
	return out


static func place_ids(place: String) -> Dictionary:
	var id := int(place.get_slice(":", 1))
	return {"link_id": id} if place.begins_with("l:") else {"floor_id": id}


# ------------------------------------------------------------------ buttons
static func _put(hud, meta: String, value) -> void:
	hud.set_meta(meta, value)
	hud.set_meta("s6_sure", "")
	FreightPage13._refresh(hud)


static func _again(hud) -> void:
	hud.set_meta("s6_sure", "")
	FreightPage13._refresh(hud)


static func sure(hud) -> String:
	return String(hud.get_meta("s6_sure", ""))


## An order that cannot be undone: the first press turns the button into "Confirm" and says what is at stake, the second one gives the order. The button
## keeps its place, its key and the sim's own reason. Any other choice on the page puts it back.
static func confirm_btn(hud, id: String, title: String, key: String, tip: String, cmd: Dictionary, stake: String) -> Button:
	cmd["issuer"] = hud._pf()
	var waiting := sure(hud) == id
	var btn: Button = hud._card_button("Confirm: " + title if waiting else title, "", key.replace("SHIFT+", "Sh+"), "")
	var rec := {"btn": btn, "kind": "ui6a", "tip": tip + "\n" + stake, "hk": key.replace("SHIFT+", "Sh+"), "s2": true, "cmd": cmd, "confirm": id}
	if waiting:
		rec["note"] = stake
		hud._card_title.text = stake + "  Press again to confirm."
		btn.modulate = Color(1.0, 0.86, 0.5)
	btn.pressed.connect(func():
		var w: SimWorld = hud._world()
		if w == null:
			return
		var why := w.preview_command(cmd)
		if why != "":
			hud._hint.text = why
			hud._hint.show()
			return
		if sure(hud) != id:
			hud.set_meta("s6_sure", id)
			hud.set_meta("s6_sure_at", Time.get_ticks_msec())
			FreightPage13._refresh(hud)
			return
		if Time.get_ticks_msec() - int(hud.get_meta("s6_sure_at", 0)) < CONFIRM_MS:
			return
		hud._issue(cmd)
		_again(hud))
	hud._register_hotkey(key, btn)
	hud._card_buttons.append(rec)
	return btn


static func _b(hud, title: String, key: String, tip: String, action: Callable, cmd := {}, why := "") -> Button:
	return FreightPage13._btn(hud, title, key.replace("SHIFT+", "Sh+"), key, tip, action, cmd, why)


static func open(hud, page: String, tab := "") -> void:
	if tab != "":
		hud.set_meta("s6_tab" if page == PAGE else "lab13_tab", tab)
	hud.set_meta("s6_sure", "")
	hud.bunker.set_page(hud, page)


## The floor card's ways in, and the orders of a selected slice 6 machine (hud.gd _build_bunker_card).
static func add_floor_buttons(hud, e: Dictionary) -> void:
	var w: SimWorld = hud._world()
	if not plays(w, hud._pf(), e):
		return
	_b(hud, "Finds", "SHIFT+D", "What lies in the rock round this bunker: survey, samples, digging it out, machines and refineries.", func(): open(hud, PAGE, "finds"))
	_b(hud, "Lab", "SHIFT+G", "The main lab, its add-on labs, their projects and packages.", func(): open(hud, LAB_PAGE))
	if hud.bunker.active and hud.bunker.selected_vehicle() >= 0:
		for m in Finds13.machines(w, e):
			if int(m.id) == hud.bunker.selected_vehicle():
				machine_buttons(hud, w, e, m, ["SHIFT+Y", "SHIFT+U", "SHIFT+J", "SHIFT+K", "SHIFT+E"])


## The orders of one machine: work / stop / show its find, or for the truck haul / stop / from this floor / fill a chamber.
static func machine_buttons(hud, w: SimWorld, e: Dictionary, m: Dictionary, keys: Array) -> void:
	var fid: int = hud._pf()
	var again := func(): _again(hud)
	var base := {"building_id": int(e.id), "vehicle_id": int(m.id)}
	var home := func(): _b(hud, "Make B%d Its Home" % floor_number(e, int(m.floor_id)), keys[4], "When its work is over it drives to a free bay on this floor. Without a home it stays where it stopped.", again,
		{"type": "network13_set_home", "building_id": int(e.id), "carrier_id": int(m.id)})
	if String(m.def) == C6.SPOIL_TRUCK:
		var haul := base.merged({"type": "haul13_order", "on": true})
		_b(hud, "Haul Spoil", keys[0], "It fetches the waiting rock and brings it to the Storage floor until you stop it.", again, haul)
		_b(hud, "Stop Hauling", keys[1], "Tip out what is loaded and rest until you order it again.", again, base.merged({"type": "haul13_order", "on": false}))
		_b(hud, "Haul This Floor", keys[2], "Fetch only the rock that waits on the floor it stands on.", again, haul.merged({"floor_id": int(m.floor_id)}))
		var fills: Array = Spoil13.page(w, fid, int(e.id)).get("fills", [])
		if fills.is_empty():
			_b(hud, "Fill Chamber", keys[3], "Fill an open chamber with spoil.", again, {}, "There is no open chamber here.")
		else:
			var f: Dictionary = fills[0]
			for other in fills:   # the chamber on the truck's own floor first
				f = other if int(other.floor_id) == int(m.floor_id) else f
			confirm_btn(hud, "fill:%d:%d" % [int(f.find_id), int(m.id)], "Fill Chamber B%d" % floor_number(e, int(f.floor_id)), keys[3],
				"Fill the open chamber on B%d with spoil: %d of %d brought." % [floor_number(e, int(f.floor_id)), int(f.done), int(f.need)], haul.merged({"find_id": int(f.find_id)}), String(f.confirm))
		home.call()
		return
	var row := work_target(w, fid, e, m)
	if row.is_empty():
		_b(hud, "Start Work", keys[0], "Work an open find.", again, {}, "There is no open find here that it can work.")
	else:
		_work_button(hud, e, row, int(m.id), keys[0])
	var stop: Dictionary = {"type": "find13_stop", "building_id": int(e.id), "find_id": int(m.find_id)} if int(m.find_id) >= 0 else {}
	_b(hud, "Stop Work", keys[1], "It stops and drives to its home floor; without a home it stays where it stands. The load in work is lost.", again, stop, "" if int(m.find_id) >= 0 else "It works nowhere now.")
	_b(hud, "Show Find", keys[2], "Its find on the Finds page.", func():
		hud.set_meta("s6_find", int(row.id))
		open(hud, PAGE, "finds"), {}, "" if not row.is_empty() else "There is no find here for it.")
	home.call()


## The find a machine works, else the first open one it could, else any proved one of its kind of goods. {} when there is none.
static func work_target(w: SimWorld, fid: int, e: Dictionary, m: Dictionary) -> Dictionary:
	var best := {}
	var rank := 0
	for row in Finds13.page(w, fid, int(e.id)):
		var mine: Array = (row.machines as Array).filter(func(x): return int(x.id) == int(m.id))
		var r := 4 if int(row.id) == int(m.find_id) else 0 if mine.is_empty() else 3 if String(mine[0].order) == "" else 2 if String(row.state) == "open" else 1
		if r > rank:
			rank = r
			best = row
	return best


static func _work_button(hud, e: Dictionary, row: Dictionary, unit_id: int, key: String) -> void:
	var cmd := {"type": "find13_work", "building_id": int(e.id), "find_id": int(row.id), "vehicle_id": unit_id}
	var tip := "Work the %s: it loads until the find is empty or you stop it." % find_name(row).to_lower()
	if String(row.confirm) == "":
		_b(hud, "Start Work", key, tip, func(): _again(hud), cmd)
	else:
		confirm_btn(hud, "work:%d" % int(row.id), "Start Work", key, tip, cmd.merged({"yes": true}), "Cutting into it cannot be undone.")


# ------------------------------------------------------------------ the page's card
static func build(hud, e: Dictionary) -> void:
	var w: SimWorld = hud._world()
	if not plays(w, hud._pf(), e):
		hud.bunker.page = "floor"
		return
	var tab := tab_of(hud)
	var pick := picks(hud, w, e)
	hud._card_title.text = "%s  ·  %s" % [Network13.bunker_name(w, int(e.id)), "FINDS IN THE ROCK" if tab == "finds" else "ROCK WORKS"]
	for t in TABS:
		var id := String(t[0])
		var b := _b(hud, String(t[1]), String(t[2]), "Finds, surveys and samples." if id == "finds" else "Machines, refineries and spoil.", func(): _put(hud, "s6_tab", id))
		b.toggle_mode = true
		b.button_pressed = id == tab
	_b(hud, "Lab", "L", "The main lab and its projects.", func(): open(hud, LAB_PAGE))
	next_bunker(hud, w, e, PAGE)
	_b(hud, "Back", "SHIFT+D", "Floor controls.", func(): open(hud, "floor"))
	if tab == "works":
		_works_buttons(hud, w, e, pick)
		return
	_survey_buttons(hud, w, e, pick)
	var n: int = pick.finds.size()
	if n > 0:   # what comes and goes stands last, so nothing else moves under the mouse
		_b(hud, "Next Find (%d of %d)" % [pick.finds.find(int(pick.find)) + 1, n], "E", "Press for the next find.",
			func(): _put(hud, "s6_find", _next(pick.finds, int(pick.find))), {}, "" if n > 1 else "There is no other find.")
		_find_buttons(hud, w, e, pick.row, int(pick.use), pick.machines)
		_decide_buttons(hud, e, pick.row)


static func next_bunker(hud, w: SimWorld, e: Dictionary, page: String) -> void:
	var ids: Array = Network13.bunker_list(w, hud._pf()).map(func(b): return int(b.id))
	_b(hud, "Next Bunker", "N", "This page for your next bunker.", func():
		var sw = hud._bunker_switch()
		if sw != null:
			sw.enter(_next(ids, int(e.id)))
			open(hud, page), {}, "" if ids.size() > 1 else "You have no other bunker.")


## The orders of one find. `row` {} : greyed with the reason.
static func _find_buttons(hud, w: SimWorld, e: Dictionary, row: Dictionary, use: int, machines: Array) -> void:
	var none := NO_FINDS if row.is_empty() else ""
	var again := func(): _again(hud)
	var at := {"building_id": int(e.id), "find_id": int(row.get("id", -1))}
	var on_floor := int(row.get("floor_id", -1)) >= 0
	_b(hud, "Go There", "R", "Show the floor where it lies.", func(): go_to(hud, int(e.id), int(row.floor_id)), {},
		none if none != "" else "" if on_floor else "It lies on a link: there is no floor to show.")
	_b(hud, "Take Sample", "A", "A free worker takes a sample for the Geology + materials lab.", again, at.merged({"type": "find13_sample"}) if none == "" else {}, none)
	var def: Dictionary = C6.WINGS["find_cavern" if String(row.get("kind_look", "")) == C6.KINDS.cavern.look else "find_chamber"]
	var tip := "Cut a chamber open round it: %s. A Lab or Workshop floor no longer fits here then." % cost_words(def.cost)
	var dig := at.merged({"type": "find13_open", "yes": true})
	if none == "" and String(row.confirm) != "":
		confirm_btn(hud, "open:%d" % int(row.id), "Open Find", "S", tip, dig, "Cutting into it cannot be undone.")
	else:
		_b(hud, "Open Find", "S", tip, again, dig if none == "" else {}, none)
	var list: Array = row.get("machines", [])
	var used: Array = list.filter(func(m): return int(m.id) == use)
	var no_machine := none if none != "" else "" if not used.is_empty() else "Research shows which machine it needs." if String(row.machine) == "" and int(row.identity) < 2 \
		else "There is nothing to mine here." if String(row.machine) == "" else "Build a %s first." % row.machine
	_b(hud, "Machine: " + machine_title(e, used[0]) if not used.is_empty() else "No Machine", "D", "Which machine works it. Press for the next one.", func(): _put(hud, "s6_use", _next(machines, use)), {},
		no_machine if no_machine != "" else "" if machines.size() > 1 else "This is the only one here.")
	if used.is_empty():
		_b(hud, "Start Work", "F", "The machine loads until the find is empty or you stop it.", again, at.merged({"type": "find13_work"}) if none == "" else {}, no_machine)
	else:
		_work_button(hud, e, row, use, "F")
	_b(hud, "Stop Work", "G", "The machine stops and drives to its home floor; without a home it stays where it stands. The load in work is lost.", again, at.merged({"type": "find13_stop"}) if none == "" else {}, none)
	var work := chamber_work(e, row) if none == "" and on_floor else {}
	if work.is_empty():
		_b(hud, "Fill In Find", "H", "Fill the chamber in.", again, {}, none if none != "" else NOT_OPEN if on_floor else NO_LINK_FILL)
	else:
		confirm_btn(hud, "seal:%d" % int(row.id), "Fill In Find", "H", "Fill the chamber in and get half its price back.",
			{"type": "network13_fill_work", "building_id": int(e.id), "floor_id": int(row.floor_id), "work_id": int(work.id)}, "What is left in the rock is lost, and whatever lives there dies.")
	_b(hud, "Secure Floor", "C", "Infantry on that floor drive the raiders out.", again,
		{"type": "understrike_secure_sector", "building_id": int(e.id), "floor_id": int(row.floor_id)} if on_floor else {}, none if none != "" else "" if on_floor else "It lies on a link.")


static func _survey_buttons(hud, w: SimWorld, e: Dictionary, pick: Dictionary) -> void:
	var ids := place_ids(String(pick.place))
	var name := place_words(w, e, int(ids.get("floor_id", -1)), int(ids.get("link_id", -1)))
	var n: int = pick.places.size()
	_b(hud, "Survey %s: %s" % (["link", name.trim_prefix("link to ")] if ids.has("link_id") else ["floor", name]), "T", "Which floor or link to survey: %s. Press for the next one." % name,
		func(): _put(hud, "s6_place", pick.places[(pick.places.find(String(pick.place)) + 1) % n]), {}, "" if n > 1 else "There is no other place to survey.")
	_b(hud, "Start Survey", "Y", "Search the rock %s for %s." % [at_words(w, e, {"floor_id": ids.get("floor_id", -1), "link_id": ids.get("link_id", -1)}), cost_words(C6.SURVEY_COST)], func(): _again(hud),
		{"type": "find13_survey", "building_id": int(e.id)}.merged(ids))


static func _decide_buttons(hud, e: Dictionary, row: Dictionary) -> void:
	if not bool(row.get("asks", false)):
		return
	var cmd := {"type": "find13_decide", "building_id": int(e.id), "find_id": int(row.id)}
	confirm_btn(hud, "dig:%d" % int(row.id), "Dig Through", "Z", "The crews go on.", cmd.merged({"dig": true}), "What the crews cut through is lost for good.")
	_b(hud, "Leave It", "X", "The crews stop here. The work is cancelled and what is not dug is paid back.", func(): _again(hud), cmd.merged({"dig": false}))


static func _works_buttons(hud, w: SimWorld, e: Dictionary, pick: Dictionary) -> void:
	var m := {}
	for x in Finds13.machines(w, e):
		if int(x.id) == int(pick.machine):
			m = x
	var none := "Build one on a Vehicle Workshop floor (Borers)." if m.is_empty() else ""
	_b(hud, "Machine: " + machine_title(e, m) if none == "" else "No Machine", "E", "The machine these orders are for. Press for the next one.", func(): _put(hud, "s6_machine", _next(pick.fleet, int(pick.machine))), {},
		none if none != "" else "" if pick.fleet.size() > 1 else "This is the only one here.")
	_b(hud, "Go There", "R", "Show the floor it stands on.", func(): go_to(hud, int(e.id), int(m.floor_id)), {}, none)
	if none == "":
		machine_buttons(hud, w, e, m, ["A", "S", "D", "F", "Z"])
	var shop := workshop_floor(e)
	_b(hud, "Build Machine", "G", "The Borers page of your Vehicle Workshop: splitter, cask carrier and ejector truck.", func():
		go_to(hud, int(e.id), shop)
		hud.bunker.set_page(hud, "borers"), {}, "" if shop >= 0 else "Build a Vehicle Workshop first.")
	var p := plant_row(w, hud._pf(), e, int(pick.plant))
	_b(hud, "Refinery: B%d" % floor_number(e, int(p.floor_id)) if not p.is_empty() else "No Refinery", "T", "The refinery these orders are for. Press for the next one.",
		func(): _put(hud, "s6_plant", _next(pick.plants, int(pick.plant))), {}, "Dig one with Dig Plans on any floor." if p.is_empty() else "" if pick.plants.size() > 1 else "This is the only one here.")
	if not p.is_empty():
		plant_buttons(hud, e, p, "Y", "U")
	var auto := bool(Spoil13.page(w, hud._pf(), int(e.id)).get("auto", true))
	_b(hud, "Turn Auto Haul Off" if auto else "Turn Auto Haul On", "H", "Free trucks fetch spoil by themselves: now %s." % ("on" if auto else "off"), func(): _again(hud),
		{"type": "spoil13_auto", "building_id": int(e.id), "on": not auto})


static func workshop_floor(e: Dictionary) -> int:
	for f in e.get("understrike_floors", []):
		if String(f.get("room", {}).get("type", "")) == "workshop" and int(f.room.get("remaining_ticks", 0)) == 0:
			return int(f.id)
	return -1


static func plant_row(w: SimWorld, fid: int, e: Dictionary, work_id: int) -> Dictionary:
	for p in Refine13.page(w, fid, int(e.id)).get("plants", []):
		if int(p.work_id) == work_id:
			return p
	return {}


static func plant_buttons(hud, e: Dictionary, p: Dictionary, k_line: String, k_on: String) -> void:
	var cmd := {"type": "refine13_set", "building_id": int(e.id), "work_id": int(p.work_id)}
	var cell := String(p.line) == "quartz"
	_b(hud, "Switch To Sealed Cell" if cell else "Switch To Quartz Line", k_line, "Now: %s. %s" % [p.line_name, "The sealed cell opens casks of unclassified material." if cell else "The quartz line turns raw quartz into refined quartz."],
		func(): _again(hud), cmd.merged({"line": "cell" if cell else "quartz"}))
	_b(hud, "Turn Refinery Off" if bool(p.on) else "Turn Refinery On", k_on, "Shut it: no power drawn, its workers do other work." if bool(p.on) else "Start it again.", func(): _again(hud), cmd.merged({"on": not bool(p.on)}))


static func go_to(hud, bid: int, floor_id: int) -> void:
	hud.set_meta("s6_sure", "")
	var sw = hud._bunker_switch()
	if sw != null and floor_id >= 0:
		sw.jump_to(bid, floor_id)
		hud.bunker.set_page(hud, "floor")


## Everything on the card that is not previewed each refresh: titles and which buttons there are. No running number is in here, so no button is rebuilt
## under the mouse while a machine works.
static func sig(hud, w: SimWorld, e: Dictionary) -> String:
	if not plays(w, hud._pf(), e):
		return ""
	var p := picks(hud, w, e)
	var row: Dictionary = p.row
	var parts: Array = [tab_of(hud), sure(hud), p.find, p.finds, p.use, p.machines, p.machine, p.plant, p.plants, p.place, p.places.size(), row.get("identity", 0), row.get("asks", false),
		chamber_work(e, row).get("id", -1) if not row.is_empty() else -1, workshop_floor(e), Network13.bunker_list(w, hud._pf()).size()]
	if tab_of(hud) == "works":
		var plant := plant_row(w, hud._pf(), e, int(p.plant))
		parts.append_array([plant.get("line", ""), plant.get("on", true), Spoil13.page(w, hud._pf(), int(e.id)).get("auto", true)])
	parts.append(machines_sig(w, e, p.fleet))
	return "|".join(parts.map(func(x): return str(x)))


## Where each machine stands and works, and the chambers a truck may fill: the titles of the machine buttons.
static func machines_sig(w: SimWorld, e: Dictionary, ids: Array) -> String:
	var parts: Array = []
	for m in Finds13.machines(w, e):
		if ids.has(int(m.id)):
			parts.append([int(m.id), int(m.floor_id), int(m.find_id), int(work_target(w, int(e.owner), e, m).get("id", -1)) if String(m.def) != C6.SPOIL_TRUCK else -1])
	if not parts.is_empty():
		parts.append(Spoil13.page(w, int(e.owner), int(e.id)).get("fills", []).map(func(f): return int(f.find_id)))
	return str(parts)


# ------------------------------------------------------------------ a clicked find or refinery, a selected machine
## What the player clicked on the floor screen: {find: row} or {plant: row}, {} without one (or while units are selected).
static func picked(bunker) -> Dictionary:
	var fv = bunker.floor_view()
	var e: Dictionary = bunker.entrance()
	var w: SimWorld = bunker.hud_world()
	if fv == null or e.is_empty() or w == null or not plays(w, int(e.get("owner", -1)), e) or not fv.selected_units().is_empty():
		return {}
	var find = fv.get("picked_find")
	if find != null and int(find) >= 0:
		for row in Finds13.page(w, int(e.owner), int(e.id)):
			if int(row.id) == int(find):
				return {"find": row}
	var plant = fv.get("picked_plant")
	if plant != null and int(plant) >= 0:
		var p := plant_row(w, int(e.owner), e, int(plant))
		return {"plant": p} if not p.is_empty() else {}
	return {}


static func floor_sig(hud, bunker) -> String:
	var w: SimWorld = bunker.hud_world()
	var e: Dictionary = bunker.entrance()
	if w == null or not Finds13.on(w) or e.is_empty() or not plays(w, int(e.get("owner", -1)), e):
		return ""
	var got := picked(bunker)
	var out := "|s6"
	if got.has("find"):
		var row: Dictionary = got.find
		out += str([row.id, row.identity, row.asks, row.machines.map(func(m): return [int(m.id), int(m.floor_id)]), chamber_work(e, row).get("id", -1)])
	elif got.has("plant"):
		out += str([got.plant.work_id, got.plant.line, got.plant.on])
	elif bunker.selected_vehicle() >= 0:
		out += machines_sig(w, e, [bunker.selected_vehicle()])
	return out + (sure(hud) + str(hud.get_meta("s6_use", -1)) if hud != null else "")


static func build_picked(hud, e: Dictionary) -> bool:
	var w: SimWorld = hud._world()
	if not plays(w, hud._pf(), e):
		return false
	var got := picked(hud.bunker)
	if got.is_empty():
		return false
	if got.has("plant"):
		var p: Dictionary = got.plant
		hud._card_title.text = "B%d  ·  REFINERY" % floor_number(e, int(p.floor_id))
		plant_buttons(hud, e, p, "Y", "U")
		confirm_btn(hud, "clear:%d" % int(p.work_id), "Clear Refinery", "X", "Fill the refinery in for half its price back.",
			{"type": "network13_fill_work", "building_id": int(e.id), "floor_id": int(p.floor_id), "work_id": int(p.work_id)}, "The refinery and the batch in it are gone.")
		_b(hud, "Rock Works", "W", "Machines, refineries, raw goods and spoil.", func():
			hud.set_meta("s6_plant", int(p.work_id))
			open(hud, PAGE, "works"))
		return true
	var row: Dictionary = got.find
	hud._card_title.text = "%s  ·  %s" % [place_words(w, e, int(row.floor_id), int(row.link_id)).to_upper(), find_name(row).to_upper()]
	var ids: Array = (row.machines as Array).map(func(m): return int(m.id))
	_find_buttons(hud, w, e, row, _keep(hud, "s6_use", ids), ids)
	_b(hud, "All Finds", "SHIFT+D", "The Finds page of this bunker.", func():
		hud.set_meta("s6_find", int(row.id))
		open(hud, PAGE, "finds"))
	_decide_buttons(hud, e, row)
	return true


static func inspect_picked(hud, w: SimWorld, e: Dictionary) -> bool:
	var got := picked(hud.bunker)
	if got.is_empty():
		return false
	hud._insp_hp.visible = false
	if got.has("plant"):
		var p: Dictionary = got.plant
		var page := Refine13.page(w, hud._pf(), int(e.id))
		var raw := String(C6.LINES[p.line].raw)
		hud._insp_icon.texture = icon("us_refinery")
		hud._insp_name.text = "B%d  ·  Refinery" % floor_number(e, int(p.floor_id))
		hud._insp_info.text = "\n".join(["%s: %s" % [p.line_name, plant_words(p)], "Workers %d of %d" % [int(p.filled), int(p.posts)],
			"Raw %s waiting: %d" % [page.words[raw], int(page.raw[raw])], "%s in Storage: %d of %d" % [caps(String(page.words[raw])), int(page.stock[raw]), int(page.room[raw])], USE_WORDS[raw]])
	else:
		var row: Dictionary = got.find
		hud._insp_icon.texture = icon("us_find")
		hud._insp_name.text = "%s  ·  %s" % [caps(place_words(w, e, int(row.floor_id), int(row.link_id))), find_name(row)]
		hud._insp_info.text = "\n".join([caps(state_words(e, row))] + find_lines(w, hud._pf(), e, row).map(func(l): return l[0]))
	hud.bunker.fit_info(hud)
	return true


## The inspector's line for a selected machine: what it does and carries, "" for any other unit.
static func unit_line(w: SimWorld, e: Dictionary, unit: Dictionary) -> String:
	if not C6.units().has(String(unit.def)) or not plays(w, int(e.get("owner", -1)), e):
		return ""
	for m in machine_rows(w, int(e.owner), e):
		if int(m.id) == int(unit.id):
			var trip: Dictionary = Spoil13.page(w, int(e.owner), int(e.id)).get("trips", {}).get(int(unit.id), {})
			var home := floor_number(e, Finds13.home_floor(e, unit)) if Finds13.home_floor(e, unit) >= 0 else 0
			return String(m.text) + ("\nHome: B%d" % home if home > 0 else "") + ("\nLoad: %d of %d spoil" % [int(trip.load), int(trip.full)] if not trip.is_empty() else "")
	return ""


# ------------------------------------------------------------------ alerts
const EVENTS := ["Find13", "Lab13", "Refine13", "Cave13", "Raid13Lab", "Spoil13"]


static func mine(ev: Dictionary) -> bool:
	return EVENTS.any(func(p): return String(ev.get("type", "")).begins_with(p))


## One alert line: {key, text, color, page ("" = the floor), drop}; {} = nothing to say (also for the other side). One line a find, lab or truck, replaced in place.
static func alert(w: SimWorld, ev: Dictionary, fid: int) -> Dictionary:
	if not (ev.get("owners", []) as Array).has(fid) or not on(w, fid):
		return {}
	var bid := int(ev.get("building_id", -1))
	var e: Dictionary = w.entities.get(bid, {})
	if e.is_empty():
		return {}
	var type := String(ev.type)
	var at := place_words(w, e, int(ev.get("floor_id", -1)), int(ev.get("link_id", -1))) if int(ev.get("floor_id", -1)) >= 0 or int(ev.get("link_id", -1)) >= 0 else ""
	var where := "%s%s" % [Network13.bunker_name(w, bid), " · " + at if at != "" else ""]
	var find := "s6:find:%d" % int(ev.get("find_id", -1))
	var lab := "s6:lab:%d:%s" % [bid, ev.get("slot", "")]
	match type:
		"Find13Surveyed":
			if int(ev.find_id) < 0:
				return _line("s6:survey:%d:%s" % [bid, at], "Survey done, nothing found: %s" % where, "yellow", PAGE)
			return _line(find, "Survey found something in the rock: %s" % where, "green", PAGE)
		"Find13Struck":
			return _line(find, "Your crews hit something in the rock: %s" % where, "green", PAGE)
		"Find13Asks":
			return _line(find, "Work waits for your decision: something lies in the way at %s" % where, "red", PAGE)
		"Find13Sampled":
			return _line(find, "Sample taken: %s" % where, "green", PAGE)
		"Find13Identity":
			for row in Finds13.page(w, fid, bid):
				if int(row.id) == int(ev.find_id):
					return _line(find, "%s: %s" % [where, "first test done, not certain yet" if int(ev.level) < 2 else "%s. %s" % [row.kind_name, row.finding]], "green", PAGE)
		"Find13Opened":
			return _line(find, "Chamber open: %s" % where, "green", "")
		"Find13WorkedOut":
			return _line(find, "Find worked out: %s" % where, "yellow", PAGE)
		"Find13Paused":
			return _line(find, "%s: %s" % [where, ev.reason], "red", PAGE)
		"Lab13Built":
			return _line(lab, "Main Lab finished: %s" % where, "green", LAB_PAGE)
		"Lab13AddonDone":
			return _line(lab, "%s finished: %s" % [C6.LABELS.get(String(ev.addon_type), "Add-on lab"), where], "green", LAB_PAGE)
		"Lab13Paused":
			return _line(lab, "Research stands still in %s: %s" % [where, ev.reason], "red", LAB_PAGE)
		"Lab13ProjectDone":
			if not C6.projects().has(String(ev.project)):
				return {}   # a sample test says it with Find13Identity, any other project with the game's own "Research complete"
			return _line(lab, "Project finished: %s" % ev.name, "green", LAB_PAGE)
		"Lab13Lost":
			return _line(lab, "Work lost in the lab of %s" % where, "red", LAB_PAGE)
		"Lab13PackageReady":
			return _line("s6:pkg:%d" % bid, "Package ready: %s, %s" % [String(ev.kind).replace("_", " ").capitalize(), where], "green", LAB_PAGE)
		"Lab13Tier":
			return _line("s6:pkg:%d" % bid, "Packages upgraded to tier %d" % int(ev.tier), "green", LAB_PAGE)
		"Lab13Arrived":
			return _line("s6:pkg:%d" % bid, "Packages arrived at the Counter-Nanite facility", "green", LAB_PAGE)
		"Lab13Returned":
			return _line("s6:pkg:%d" % bid, "The facility is gone: the packages came back to %s" % where, "red", LAB_PAGE)
		"Cave13Harmed":
			return _line("s6:cave:%d" % int(ev.get("find_id", -1)), "%s: %s" % ["The cavern's life is dead" if int(ev.look) == 2 else "The cavern's life suffers", where], "red", PAGE) if int(ev.get("find_id", -1)) >= 0 \
				else _line("s6:farm:%d:%d" % [bid, int(ev.get("floor_id", -1))], "%s: %s" % ["The life on the hydroponics floor is dead" if int(ev.look) == 2 else "The life on the hydroponics floor suffers", where], "red", "")
		"Raid13LabHeld":
			return _line("s6:raid:%d:%s" % [bid, ev.slot], "Raiders hold the %s: %s. Its work is lost." % ["Main Lab" if String(ev.slot) == Lab13.MAIN else "add-on lab", where], "red", "")
		"Raid13LabFreed":
			return _line("s6:raid:%d:%s" % [bid, ev.slot], "Add-on lab free again: %s" % where, "green", "")
		"Raid13LabWrecked":
			return _line("s6:raid:%d:%s" % [bid, ev.part], "Raiders destroyed %s: %s" % [ev.name if String(ev.name).begins_with("the ") else "the " + String(ev.name), where], "red", "")
		"Spoil13HeapFull":
			return _line("s6:heap:%d:%d" % [bid, int(ev.floor_id)], "Spoil heap full: %s. Send an Ejector Truck." % where, "yellow", PAGE, "works")
		"Spoil13Paused":
			return _line("s6:truck:%d" % int(ev.unit_id), "Ejector Truck in %s: %s" % [where, ev.reason], "yellow", PAGE, "works")
		"Spoil13Done":
			return _line("s6:truck:%d" % int(ev.unit_id), "Chamber filled in: %s" % where, "green", PAGE, "finds") if int(ev.get("find_id", -1)) >= 0 else {}
	return {}


static func _line(key: String, text: String, color: String, page: String, tab := "") -> Dictionary:
	return {"key": key, "text": text, "color": color, "page": page, "tab": tab if tab != "" else "finds" if page == PAGE else ""}


## hud._on_events: true when the event is one of slice 6 (said or not).
static func on_event(hud, w: SimWorld, ev: Dictionary) -> bool:
	if not mine(ev):
		return false
	var a := alert(w, ev, hud._pf())
	if a.is_empty():
		return true
	var jumps: Dictionary = hud.get_meta("s6_jumps", {})
	jumps[a.key] = {"building_id": int(ev.building_id), "floor_id": int(ev.get("floor_id", -1)), "page": a.page, "tab": a.tab, "find_id": int(ev.get("find_id", -1))}
	hud.set_meta("s6_jumps", jumps)
	hud._push_alert("%s  (click: view)" % a.text, {"red": hud.HT.RED, "green": hud.HT.GREEN}.get(String(a.color), hud.HT.YELLOW), null, String(a.key))
	if int(ev.get("floor_id", -1)) >= 0:
		hud._bunker_jump = {"building_id": int(ev.building_id), "floor_id": int(ev.floor_id), "at": Time.get_ticks_msec()}
	return true


## hud._update_alerts: a slice 6 line can be clicked. After CivilPage13.wire_alert, which gives every other line back to the mouse.
static func wire_alert(hud, label: Label, a: Dictionary) -> void:
	var key := String(a.get("key", ""))
	var ours := key.begins_with("s6:")
	label.set_meta("s6_key", key if ours else "")
	if ours:
		label.mouse_filter = Control.MOUSE_FILTER_STOP
		label.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	elif label.has_meta("s6_wired") and String(label.get_meta("civ13_key", "")) == "":
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ours and not label.has_meta("s6_wired"):
		label.set_meta("s6_wired", true)
		label.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				follow(hud, String(label.get_meta("s6_key", ""))))


static func follow(hud, key: String) -> void:
	var j: Dictionary = hud.get_meta("s6_jumps", {}).get(key, {})
	var w: SimWorld = hud._world()
	var sw = hud._bunker_switch()
	if j.is_empty() or w == null or sw == null or not plays(w, hud._pf(), w.entities.get(int(j.building_id), {})):
		return
	if int(j.floor_id) >= 0 and not floor_by_id(w.entities[int(j.building_id)], int(j.floor_id)).is_empty():
		sw.jump_to(int(j.building_id), int(j.floor_id))
	else:
		sw.enter(int(j.building_id))
	if int(j.find_id) >= 0:
		hud.set_meta("s6_find", int(j.find_id))
	open(hud, String(j.page) if String(j.page) != "" else "floor", String(j.tab))


## The raid line of a lab floor names the lab: "Raid detected on the Main Lab, %s".
static func raid_text(w: SimWorld, ev: Dictionary, text: String) -> String:
	if w == null or not Finds13.on(w):
		return text
	var floor := floor_by_id(w.entities.get(int(ev.get("building_id", -1)), {}), int(ev.get("floor_id", -1)))
	return text.replace("%s", "the Main Lab, %s") if String(floor.get("room", {}).get("type", "")) == Lab13.TYPE else text
