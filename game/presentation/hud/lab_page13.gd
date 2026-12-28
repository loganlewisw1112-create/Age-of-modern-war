extends RefCounted
## G13 slice 6 (LAB-01 to 03): the Lab page of the bunker card (Shift+G): Research (what each lab works on, its people, the projects), Packages (counter-
## nanite packages and their upgrades) and Labs (the add-on labs); the card of a clicked add-on lab and the inspector lines of the lab floor. Every
## number and every refusal comes from Lab13's read-only page functions. Panel, confirm button and place names are finds_page13.gd's.

const FindsPage13 = preload("res://presentation/hud/finds_page13.gd")
const CivilPage13 = preload("res://presentation/hud/civil_page13.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Lab13 = preload("res://sim/systems/lab13.gd")
const C6 = preload("res://sim/systems/content13_s6.gd")
const PData = preload("res://sim/systems/progression_data.gd")

const PAGE := "lab"
const TABS := [["research", "Research", "Q"], ["packages", "Packages", "W"], ["labs", "Add-on Labs", "E"]]
const SLOT_KEYS := ["A", "S", "D", "F", "G", "H"]
const MAKE_KEYS := ["A", "S", "D", "F"]
const SEND_KEYS := ["Z", "X", "C", "T"]
const PACKAGES := {   # short name, what it does (docs/G7_REFERENCE.md)
	"purge": ["Purge", "clears nanites and seeds in an area"],
	"seed_hunter": ["Seed Hunter", "kills sleeping seeds and buried cores in a wide area"],
	"barrier": ["Barrier", "a line that nanites cannot cross"],
	"core_breaker": ["Core Breaker", "destroys a nanite core; slow to arm"],
}
const LOST := "Its progress is lost, its price is paid back."


# ------------------------------------------------------------------ words (pure)
static func label(slot: Dictionary, slots: Array) -> String:
	if String(slot.slot) == Lab13.MAIN:
		return "Main Lab"
	var same: Array = slots.filter(func(s): return String(s.type) == String(slot.type))
	return "Geology Lab" + ("" if same.size() < 2 else " %d" % (same.find(slot) + 1))


## What a lab does now: [text, colour].
static func slot_words(slot: Dictionary) -> Array:
	if String(slot.slot) != Lab13.MAIN and String(slot.phase) != "done":
		return ["being built, %d %%%s" % [int(slot.percent), "" if String(slot.reason) == "" or String(slot.reason) == Lab13.NO_CREW else ": " + String(slot.reason)], "amber"]
	if bool(slot.off):
		return ["switched off", "dim"]
	var p: Dictionary = slot.project
	if p.is_empty():
		return [String(slot.reason), "red"] if String(slot.reason) != "" else ["free: choose a project", "green"]
	if String(slot.reason) != "":
		return ["%s stands still at %d %%: %s" % [p.name, int(p.percent), slot.reason], "red"]
	return ["%s, %d %%, %s left" % [p.name, int(p.percent), FindsPage13.time_words(int(p.seconds))], ""]


## What a project gives. Stage projects have no text of their own in research.json.
static func gives(p: Dictionary) -> String:
	if String(p.desc) != "":
		return String(p.desc)
	var stage := int(PData.project(String(p.id)).get("for_stage", 0)) if not String(p.id).begins_with("sample:") else 0
	return "Counts towards Stage %d." % stage if stage > 0 else ""


## The projects of a lab in a fixed order, its own first and then the samples, so no button changes its place when one is finished.
static func projects(w: SimWorld, fid: int, bid: int, slot: String) -> Array:
	var all: Array = Lab13.project_list(w, fid, slot, bid)
	return all.filter(func(p): return not String(p.id).begins_with("sample:")) + all.filter(func(p): return String(p.id).begins_with("sample:"))


## The pages of six with something left to research. Each entry is the first index of its page.
static func project_pages(list: Array) -> Array:
	var out: Array = []
	for from in range(0, list.size(), SLOT_KEYS.size()):
		if list.slice(from, from + SLOT_KEYS.size()).any(func(p): return not bool(p.done)):
			out.append(from)
	return out


# ------------------------------------------------------------------ page data (pure): blocks in the shape of CivilPage13.data
static func data(w: SimWorld, fid: int, e: Dictionary, tab: String, pick: Dictionary) -> Dictionary:
	if not FindsPage13.plays(w, fid, e):
		return {}
	var out := {"title": "", "left": [], "right": []}
	FindsPage13._danger_block(out, w, fid, e)
	var page := Lab13.page(w, fid, int(e.id))
	if String(page.state) in ["none", "dark", "dig", "fit"]:
		_building_block(out, w, fid, e, page, int(pick.floor))
		return out
	match tab:
		"packages": _packages_tab(out, w, page)
		"labs": _labs_tab(out, page)
		_: _research_tab(out, w, fid, e, page, pick)
	return out


static func _building_block(out: Dictionary, w: SimWorld, fid: int, e: Dictionary, page: Dictionary, floor_id: int) -> void:
	if String(page.state) in ["dig", "fit"]:
		var rows: Array = [["%s, %d %%" % ["Digging the floor out" if String(page.state) == "dig" else "Fitting the lab out", int(page.percent)]]]
		var colors := {}
		if String(page.reason) != "":
			colors[1] = "red"
			rows.append([String(page.reason)])
		out.left.append(CivilPage13._block("Main Lab on B%d" % FindsPage13.floor_number(e, int(page.floor_id)), rows, colors))
		return
	var row := Lab13.build_row(w, fid, int(e.id), floor_id)
	var rows: Array = [["%s." % row.function], ["Cost: %s  ·  %s" % [FindsPage13.cost_words(row.cost), FindsPage13.time_words(int(row.seconds))]]]
	var colors := {}
	if String(page.state) == "dark":
		colors[rows.size()] = "red"
		rows.append(["The add-on labs stand dark until the main lab is built again."])
	for f in e.understrike_floors:
		var why := String(page.orders.lab13_build.get(int(f.id), ""))
		colors[rows.size()] = "green" if why == "" else "dim"
		rows.append(["B%d: %s" % [FindsPage13.floor_number(e, int(f.id)), "ready for it" if why == "" else why]])
	out.left.append(CivilPage13._block("No Main Lab here yet", rows, colors))


static func _status_block(page: Dictionary, picked: String) -> Dictionary:
	var out := CivilPage13._block("Labs on this floor", [])
	for s in page.slots:
		var words := slot_words(s)
		if String(s.slot) == picked:
			out.colors[out.rows.size()] = "amber"
		out.rows.append(["%s  ·  staff %d of %d" % [label(s, page.slots), int(s.filled), int(s.posts)]])
		if String(words[1]) != "":
			out.colors[out.rows.size()] = words[1]
		out.rows.append(["   " + String(words[0])])
	return out


static func _research_tab(out: Dictionary, w: SimWorld, fid: int, e: Dictionary, page: Dictionary, pick: Dictionary) -> void:
	out.left.append(_status_block(page, String(pick.slot)))
	var block := CivilPage13._block("Projects of the %s" % pick.name, [])
	for i in SLOT_KEYS.size():
		var k: int = int(pick.from) + i
		if k >= pick.list.size():
			break
		var p: Dictionary = pick.list[k]
		var end := "done" if bool(p.done) else "at work" if bool(p.running) else "%s, %s" % [FindsPage13.cost_words(p.cost), FindsPage13.time_words(int(p.seconds))]
		if bool(p.done):
			block.colors[block.rows.size()] = "dim"
		block.rows.append(["%s  %s: %s" % [SLOT_KEYS[i], p.name, end]])
		if not bool(p.done) and gives(p) != "":
			block.colors[block.rows.size()] = "dim"
			block.rows.append(["     " + gives(p)])
	if block.rows.is_empty():
		block.rows.append(["Everything is researched." if String(pick.slot) == Lab13.MAIN else "Nothing to test: take a sample of a find first."])
	out.right.append(block)
	if String(pick.slot) == Lab13.MAIN and page.slots.size() == 1:
		out.right.append(CivilPage13._block("Samples", [["Only a Geology Lab can test samples: build it on the Add-on Labs tab."]]))


static func _packages_tab(out: Dictionary, w: SimWorld, page: Dictionary) -> void:
	var pk: Dictionary = page.packages
	var t: Dictionary = page.tier
	var rows: Array = []
	for k in pk.kinds:
		rows.append(["%s: %d in store" % [PACKAGES[k.kind][0], int(k.stock)]])
		rows.append(["     %s." % FindsPage13.caps(PACKAGES[k.kind][1])])
		rows.append(["     %s, %s" % [FindsPage13.cost_words(k.cost), FindsPage13.time_words(int(k.seconds))]])
	var dim := {}
	for i in pk.kinds.size():
		dim[3 * i + 1] = "dim"
		dim[3 * i + 2] = "dim"
	out.left.append(CivilPage13._block("Packages against nanites", rows, dim))
	rows = []
	for i in pk.queue.size():
		var q: Dictionary = pk.queue[i]
		rows.append(["%d. %s%s" % [i + 1, PACKAGES[q.kind][0], ": %d %%, %s left" % [int(q.percent), FindsPage13.time_words(int(q.seconds))] if i == 0 else ""]])
	for s in pk.sending:
		rows.append(["On its way to the facility: %s, %d s" % [PACKAGES[s.kind][0], int(s.seconds)]])
	out.right.append(CivilPage13._block("In work, in this order  (%d of %d)" % [pk.queue.size(), C6.LAB_QUEUE], rows if not rows.is_empty() else [["Nothing is being made."]]))
	rows = [["Tier %d of %d" % [int(t.now), int(t.max)]]]
	if bool(t.here):
		rows.append(["Upgrade at work: %d %%, %s left" % [int(t.percent), FindsPage13.time_words(int(t.left))]])
	elif int(t.percent) >= 0:
		rows.append(["Another of your labs works on the upgrade: %d %%" % int(t.percent)])
	elif int(t.now) < int(t.max):
		rows.append(["Next tier: %s, %s. All your packages get stronger." % [FindsPage13.cost_words(t.cost), FindsPage13.time_words(int(t.seconds))]])
	out.right.append(CivilPage13._block("Package tier", rows))


static func _labs_tab(out: Dictionary, page: Dictionary) -> void:
	out.left.append(_status_block(page, ""))
	for a in page.addons:
		var free: int = C6.ADDON_BAYS.size() - page.slots.filter(func(s): return String(s.slot) != Lab13.MAIN).size()
		out.right.append(CivilPage13._block(String(a.name), [["%s." % a.function], ["Cost: %s" % FindsPage13.cost_words(a.cost)], ["Free bays: %d of %d" % [free, C6.ADDON_BAYS.size()]]]))


# ------------------------------------------------------------------ the picks behind the buttons
static func tab_of(hud) -> String:
	return String(hud.get_meta("lab13_tab", "research"))


## {slot, name, slots, list, pages, from, floor, floors}
static func picks(hud, w: SimWorld, e: Dictionary) -> Dictionary:
	var page := Lab13.page(w, hud._pf(), int(e.id))
	var usable: Array = page.slots.filter(func(s): return String(s.slot) == Lab13.MAIN or String(s.phase) == "done")
	var ids: Array = usable.map(func(s): return String(s.slot))
	var slot := String(hud.get_meta("lab13_slot", Lab13.MAIN))
	if not ids.has(slot):
		slot = Lab13.MAIN
	var out := {"page": page, "slot": slot, "slots": ids, "name": "Main Lab", "row": {}, "list": [], "pages": [], "from": 0}
	for s in usable:
		if String(s.slot) == slot:
			out.name = label(s, page.slots)
			out.row = s
	if not usable.is_empty():
		out.list = projects(w, hud._pf(), int(e.id), slot)
		out.pages = project_pages(out.list)
		var from := int(hud.get_meta("lab13_from", 0))
		out.from = from if out.pages.has(from) else int(out.pages[0]) if not out.pages.is_empty() else 0
	out.floors = (e.understrike_floors as Array).map(func(f): return int(f.id))
	var viewed := int(e.understrike_floors[hud._us_index(e.understrike_floors)].id)
	out.floor = int(hud.get_meta("lab13_floor", viewed))
	if not out.floors.has(out.floor):
		out.floor = viewed
	return out


# ------------------------------------------------------------------ the page's card
static func build(hud, e: Dictionary) -> void:
	var w: SimWorld = hud._world()
	if not FindsPage13.plays(w, hud._pf(), e):
		hud.bunker.page = "floor"
		return
	var pick := picks(hud, w, e)
	var state := String(pick.page.state)
	hud._card_title.text = "%s  ·  LAB" % Network13.bunker_name(w, int(e.id))
	if state in ["none", "dark"]:
		_site_buttons(hud, e, pick)
	elif state in ["dig", "fit"]:
		FindsPage13._b(hud, "Go There", "R", "Show the floor.", func(): FindsPage13.go_to(hud, int(e.id), int(pick.page.floor_id)))
	else:
		var tab := tab_of(hud)
		for t in TABS:
			var id := String(t[0])
			var b := FindsPage13._b(hud, String(t[1]), String(t[2]), {"research": "What the labs work on.", "packages": "Counter-nanite packages.", "labs": "The add-on labs of this floor."}[id],
				func(): FindsPage13._put(hud, "lab13_tab", id))
			b.toggle_mode = true
			b.button_pressed = id == tab
		match tab:
			"packages": _package_buttons(hud, e, pick)
			"labs": _labs_buttons(hud, e, pick)
			_: _research_buttons(hud, e, pick)
	FindsPage13._b(hud, "Finds", "L", "What lies in the rock round this bunker.", func(): FindsPage13.open(hud, FindsPage13.PAGE, "finds"))
	FindsPage13.next_bunker(hud, w, e, PAGE)
	FindsPage13._b(hud, "Back", "SHIFT+G", "Floor controls.", func(): FindsPage13.open(hud, "floor"))


static func _site_buttons(hud, e: Dictionary, pick: Dictionary) -> void:
	var n := FindsPage13.floor_number(e, int(pick.floor))
	FindsPage13._b(hud, "Lab floor: B%d" % n, "E", "The floor for the lab. Press for the next one.", func(): FindsPage13._put(hud, "lab13_floor", FindsPage13._next(pick.floors, int(pick.floor))), {},
		"" if pick.floors.size() > 1 else "This is the only floor.")
	FindsPage13._b(hud, "Build Main Lab", "R", "It takes the whole of B%d." % n, func(): FindsPage13._again(hud), {"type": "lab13_build", "building_id": int(e.id), "floor_id": int(pick.floor)})


static func _research_buttons(hud, e: Dictionary, pick: Dictionary) -> void:
	var again := func(): FindsPage13._again(hud)
	_slot_button(hud, pick, "Go through the labs of this floor.")
	var cmd := {"building_id": int(e.id), "slot": String(pick.slot)}
	_slot_orders(hud, cmd, pick.row, "T", "Y")
	var at: int = pick.pages.find(int(pick.from))
	FindsPage13._b(hud, "More Projects %d/%d" % [at + 1, pick.pages.size()] if pick.pages.size() > 1 else "More Projects", "Z", "The next projects of this lab.",
		func(): FindsPage13._put(hud, "lab13_from", pick.pages[(at + 1) % pick.pages.size()]), {}, "" if pick.pages.size() > 1 else "That is all this lab can research now.")
	for i in SLOT_KEYS.size():
		var k: int = int(pick.from) + i
		if k >= pick.list.size():
			break
		var p: Dictionary = pick.list[k]
		FindsPage13._b(hud, String(p.name), SLOT_KEYS[i], ("%s\nCost: %s  ·  %s" % [gives(p), FindsPage13.cost_words(p.cost), FindsPage13.time_words(int(p.seconds))]).strip_edges(), again,
			cmd.merged({"type": "lab13_research", "project": String(p.id)}))


static func _slot_button(hud, pick: Dictionary, tip: String) -> void:
	FindsPage13._b(hud, "Lab: " + String(pick.name), "R", tip, func():
		hud.set_meta("lab13_from", 0)
		FindsPage13._put(hud, "lab13_slot", pick.slots[(pick.slots.find(String(pick.slot)) + 1) % pick.slots.size()]), {}, "" if pick.slots.size() > 1 else "This is the only lab here.")


## Stop the project of a lab, and switch the lab itself on or off.
static func _slot_orders(hud, cmd: Dictionary, row: Dictionary, k_stop: String, k_on: String) -> void:
	FindsPage13.confirm_btn(hud, "cancel:%d:%s" % [int(cmd.building_id), cmd.slot], "Stop Research", k_stop, "Stop the project of this lab.", cmd.merged({"type": "lab13_cancel"}), LOST)
	var off := bool(row.get("off", false))
	FindsPage13._b(hud, "Turn Lab On" if off else "Turn Lab Off", k_on, "Start it again." if off else "Shut it: its people do other work and its project waits.", func(): FindsPage13._again(hud),
		cmd.merged({"type": "lab13_switch", "on": off}))


static func _package_buttons(hud, e: Dictionary, pick: Dictionary) -> void:
	var again := func(): FindsPage13._again(hud)
	var kinds: Array = pick.page.packages.kinds
	for i in kinds.size():
		var k: Dictionary = kinds[i]
		FindsPage13._b(hud, "Make " + PACKAGES[k.kind][0], MAKE_KEYS[i], "%s.\nCost: %s  ·  %s" % [FindsPage13.caps(PACKAGES[k.kind][1]), FindsPage13.cost_words(k.cost), FindsPage13.time_words(int(k.seconds))],
			again, {"type": "lab13_package", "building_id": int(e.id), "kind": String(k.kind)})
	for i in kinds.size():
		var k: Dictionary = kinds[i]
		FindsPage13._b(hud, "Send " + PACKAGES[k.kind][0], SEND_KEYS[i], "Send one to your Counter-Nanite facility.", again, {"type": "lab13_send", "building_id": int(e.id), "kind": String(k.kind), "count": 1})
	var t: Dictionary = pick.page.tier
	FindsPage13._b(hud, "Upgrade Packages", "R", "Cost: %s  ·  %s" % [FindsPage13.cost_words(t.cost), FindsPage13.time_words(int(t.seconds))] if int(t.now) < int(t.max) else "The highest tier.", again,
		{"type": "lab13_tier", "building_id": int(e.id)})


static func _labs_buttons(hud, e: Dictionary, pick: Dictionary) -> void:
	_slot_button(hud, pick, "Which lab the orders are for.")
	_slot_orders(hud, {"building_id": int(e.id), "slot": String(pick.slot)}, pick.row, "T", "Y")
	for i in pick.page.addons.size():
		var a: Dictionary = pick.page.addons[i]
		FindsPage13._b(hud, "Add Geology Lab" if String(a.type) == "geology" else "Add " + String(a.name), SLOT_KEYS[i], "%s.\nCost: %s" % [a.function, FindsPage13.cost_words(a.cost)], func(): FindsPage13._again(hud),
			{"type": "lab13_addon", "building_id": int(e.id), "addon_type": String(a.type)})
	var strip: bool = pick.page.slots.size() > 1
	FindsPage13._b(hud, "Go There", "S", "Show the lab floor.", func(): FindsPage13.go_to(hud, int(e.id), int(pick.page.floor_id)))
	FindsPage13._b(hud, "Show Add-on Labs", "D", "Show the add-on labs behind the hall. The arrow keys move the view.", func(): show_strip(hud, int(e.id), int(pick.page.floor_id)), {},
		"" if strip else "There is no add-on lab yet.")


static func show_strip(hud, bid: int, floor_id: int) -> void:
	FindsPage13.go_to(hud, bid, floor_id)
	var fv = hud.bunker.floor_view()
	if fv != null and fv.get("view_mode") != null:
		fv.view_mode = "strip"
		fv.queue_redraw()


static func sig(hud, w: SimWorld, e: Dictionary) -> String:
	if not FindsPage13.plays(w, hud._pf(), e):
		return ""
	var p := picks(hud, w, e)
	var parts: Array = [tab_of(hud), FindsPage13.sure(hud), p.page.state, p.slot, p.slots, p.name, p.from, p.pages, p.floor, p.floors.size(), Network13.bunker_list(w, hud._pf()).size(), p.row.get("off", false),
		p.page.slots.size(), p.page.get("tier", {}).get("now", 0)]
	for i in range(int(p.from), mini(int(p.from) + SLOT_KEYS.size(), p.list.size())):
		parts.append(p.list[i].id)
	return "|".join(parts.map(func(x): return str(x)))


# ------------------------------------------------------------------ the lab floor and a clicked add-on lab
static func _lab_page_of(w: SimWorld, e: Dictionary, floor: Dictionary) -> Dictionary:
	if w == null or e.is_empty() or not FindsPage13.plays(w, int(e.get("owner", -1)), e):
		return {}
	var page := Lab13.page(w, int(e.owner), int(e.id))
	return page if int(page.floor_id) == int(floor.get("id", -2)) else {}


static func picked_slot(bunker) -> Dictionary:
	var fv = bunker.floor_view()
	if fv == null or not fv.selected_units().is_empty() or fv.get("picked_addon") == null or int(fv.get("picked_addon")) < 0:
		return {}
	var page := _lab_page_of(bunker.hud_world(), bunker.entrance(), fv.current_floor())
	for s in page.get("slots", []):
		if String(s.slot) == str(int(fv.get("picked_addon"))):
			return {"row": s, "name": label(s, page.slots)}
	return {}


static func floor_sig(bunker) -> String:
	var got := picked_slot(bunker)
	return "" if got.is_empty() else "|add%s%s%s" % [got.row.slot, got.row.off, got.row.phase]


static func build_picked(hud, e: Dictionary) -> bool:
	var got := picked_slot(hud.bunker)
	if got.is_empty():
		return false
	hud._card_title.text = "B%d  ·  %s" % [FindsPage13.floor_number(e, int(hud.bunker.floor_view().current_floor().id)), String(got.name).to_upper()]
	_slot_orders(hud, {"building_id": int(e.id), "slot": String(got.row.slot)}, got.row, "T", "Y")
	FindsPage13._b(hud, "Its Projects", "Q", "The Lab page with this lab picked.", func():
		hud.set_meta("lab13_slot", String(got.row.slot))
		FindsPage13.open(hud, PAGE, "research"))
	return true


## The inspector of the lab floor, or of the clicked add-on lab.
static func inspect(hud, w: SimWorld, e: Dictionary, floor: Dictionary) -> bool:
	var got := picked_slot(hud.bunker)
	if not got.is_empty():
		hud._insp_hp.visible = false
		hud._insp_icon.texture = FindsPage13.icon("us_geolab")
		hud._insp_name.text = String(got.name)
		hud._insp_info.text = "\n".join([FindsPage13.caps(String(slot_words(got.row)[0])), "Staff %d of %d" % [int(got.row.filled), int(got.row.posts)], String(C6.ADDONS[got.row.type].function) + "."])
		return true
	var page := _lab_page_of(w, e, floor)
	if page.is_empty():
		return false
	hud._insp_icon.texture = FindsPage13.icon("us_lab")
	hud._insp_info.text = "\n".join(floor_lines(page))
	return true


static func floor_lines(page: Dictionary) -> Array:
	if String(page.state) in ["dig", "fit"]:
		return ["Main Lab: %s, %d %%" % ["digging out" if String(page.state) == "dig" else "fitting out", int(page.percent)]] + ([String(page.reason)] if String(page.reason) != "" else [])
	var out: Array = []
	for s in page.slots:
		out.append("%s: %s" % [label(s, page.slots), slot_words(s)[0]])
	out.append("Staff %d of %d" % [int(page.filled), int(page.posts)])
	return out


# ------------------------------------------------------------------ the panel of both pages over the floor picture
const PANEL := "S6Panel"


static func panel(hud) -> Control:
	return hud.layer.root.get_node_or_null(PANEL) if hud.layer != null and hud.layer.root != null else null


static func hide(hud) -> void:
	var p := panel(hud)
	if p != null:
		p.visible = false


static func sync(hud) -> void:
	var w: SimWorld = hud._world()
	var e: Dictionary = hud.bunker.entrance()
	var page := String(hud.bunker.page)
	if not hud.bunker.active or e.is_empty() or not page in [PAGE, FindsPage13.PAGE] or not FindsPage13.plays(w, hud._pf(), e):
		hide(hud)
		return
	var p := panel(hud)
	if p == null:
		p = CivilPage13._make_panel(hud)
		p.name = PANEL
	var d := data(w, hud._pf(), e, tab_of(hud), picks(hud, w, e)) if page == PAGE else FindsPage13.data(w, hud._pf(), e, FindsPage13.tab_of(hud), FindsPage13.picks(hud, w, e))
	if int(p.get_meta("hash", 0)) != hash(d):
		p.set_meta("hash", hash(d))
		CivilPage13._fill(hud, p, d)
	CivilPage13._place(hud, p)
	p.visible = true
