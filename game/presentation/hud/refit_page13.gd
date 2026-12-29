extends RefCounted
## G13 slice 7 VEH-02: a vehicle's packages on its card, on the map and on a bunker floor; the Refit page (Shift+I) with the designs that fit it, Back to
## Standard and Cancel; the same page without a vehicle as the job list of the Workshop; and the alert lines of all events of the slice. Numbers and refusals
## come from Retrofit13's and Design13's pure functions. Every call comes from s7_hud13.gd, but for the inspector words (hud.gd, bunker_hud.gd).

const HT = preload("res://presentation/hud/hud_theme.gd")
const FreightPage13 = preload("res://presentation/hud/freight_page13.gd")
const FindsPage13 = preload("res://presentation/hud/finds_page13.gd")
const DesignPage13 = preload("res://presentation/hud/design_page13.gd")
const PackageLook13 = preload("res://presentation/view/package_look13.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const CS7 = preload("res://sim/systems/content13_s7.gd")
const PAGE := "refit"
const KEY := "SHIFT+I"
const META := "s7_refit"        # {uid, from}: the vehicle whose page is open on the map (-1 none), the first design shown
const DESIGN_KEYS := ["Q", "W", "E", "R", "T", "Y"]
const JOB_KEYS := ["Q", "W", "E", "R", "T", "Y", "U", "I"]
const ON_MAP := "Drive it to a bunker with a Vehicle Workshop and send it down first."
const NO_SHOP := "You need a bunker with a Vehicle Workshop first."
const NONE_FIT := "No saved design is for this vehicle: make one on the Designs page."
const STEP := 5                 # progress is written in steps of so many percent


static func _uid(hud) -> int:
	return int(hud.get_meta(META, {}).get("uid", -1))


static func _name(unit: Dictionary) -> String:
	return String(Content.unit(String(unit.def)).get("name", unit.def))


static func takes(unit: Dictionary) -> bool:
	return CS7.HULLS.has(String(unit.get("def", "")))


## The one selected vehicle of the bunker screen that stands in the bunker on view and takes packages, or {}.
static func picked(hud, e: Dictionary) -> Dictionary:
	var sel: Array = hud.bunker.selected_units()
	if sel.size() != 1 or not takes(sel[0]) or not Floor11.is_vehicle(e, sel[0]):
		return {}
	return sel[0]


static func stepped(percent: int) -> int:
	return percent / STEP * STEP


## The saved designs of one base: [design], by id.
static func fitting(w: SimWorld, fid: int, base: String) -> Array:
	var mine: Dictionary = SimWorld.Design13.designs(w, fid)
	var out: Array = mine.values().filter(func(d): return String(d.base) == base)
	out.sort_custom(func(a, b): return int(a.id) < int(b.id))
	return out


# ---------------------------------------------------------------- words (pure)
## What the job puts on: the design's name, or the packages, or the plain vehicle.
static func goal(job: Dictionary) -> String:
	if String(job.name) != "":
		return String(job.name)
	return DesignPage13.pack_list(job.packs)


static func place_words(place: int) -> String:
	return "next in line" if place == 0 else "%d before it" % place


static func job_line(job: Dictionary) -> String:
	if String(job.phase) == "wait":
		return "Refit to %s: %s%s" % [goal(job), place_words(int(job.place)), ". " + String(job.why) if String(job.why) != "" else ""]
	if String(job.why) != "":
		return "Refit to %s stands still at %d %%: %s" % [goal(job), stepped(int(job.percent)), job.why]
	return "Refit to %s: %d %%, %s left" % [goal(job), stepped(int(job.percent)), FindsPage13.time_words(int(job.seconds))]


static func refund_words(job: Dictionary) -> String:
	var back: Dictionary = job.refund
	return "Cancel gives back %s." % HT.cost_text_long(back) if back.values().any(func(n): return int(n) > 0) else "Nothing is paid yet."


## The lines of a vehicle's card; [] for one that takes no packages. fid: the side that looks. Another side's vehicle shows only what is seen on its hull.
static func unit_lines(w: SimWorld, unit: Dictionary, fid: int) -> Array:
	if w == null or not SimWorld.Design13.on(w) or not takes(unit):
		return []
	var packs: Dictionary = SimWorld.Design13.seen(w, fid, unit)
	if int(unit.owner) != fid:
		return [] if packs.is_empty() else ["Fitted: " + DesignPage13.pack_list(packs)]
	if not SimWorld.Design13.plays(w, fid):
		return []
	var name := String(unit.get("design13", {}).get("name", ""))
	var out: Array = ["Packages: " + (DesignPage13.pack_list(packs) if packs.is_empty() or name == "" else "%s (%s)" % [DesignPage13.pack_list(packs), name])]
	var job: Dictionary = SimWorld.Retrofit13.job_of(w, int(unit.id))
	if not job.is_empty():
		out.append(job_line(job))
	return out


static func insp_words(w: SimWorld, unit: Dictionary, fid: int) -> String:
	var out := unit_lines(w, unit, fid)
	return "\n" + "\n".join(out) if not out.is_empty() else ""


## The line under the mouse on the map: an enemy vehicle and the packages one sees on it.
static func hover_words(w: SimWorld, unit: Variant, fid: int) -> String:
	if w == null or not unit is Dictionary or String(unit.get("kind", "")) != "unit" or int(unit.get("owner", fid)) == fid:
		return ""
	var out := unit_lines(w, unit, fid)
	return "%s  ·  %s" % [_name(unit), out[0]] if not out.is_empty() else ""


## True while the Workshop works on it: its one state line is the job's.
static func at_work(w: SimWorld, unit: Dictionary) -> bool:
	return w != null and unit.has("refit13") and not SimWorld.Retrofit13.job_of(w, int(unit.id)).is_empty()


# ---------------------------------------------------------------- the Workshop
static func shop_floor(w: SimWorld, e: Dictionary, viewed: Dictionary, fid: int) -> Dictionary:
	var floors: Array = [viewed] + (e.get("understrike_floors", []) as Array)
	for f in floors:
		if not f.is_empty() and not SimWorld.Retrofit13.page(w, int(e.id), int(f.id), fid).is_empty():
			return f
	return {}


## "1 of 1 at work, 2 waiting" / "3 of 4 bays, 1 waiting".
static func shop_words(p: Dictionary) -> String:
	var waiting: int = (p.jobs as Array).filter(func(j): return String(j.phase) == "wait").size()
	return "%d of %d %s" % [int(p.working), int(p.places), "bays" if p.full else "at work"] + (", %d waiting" % waiting if waiting > 0 else "")


## The line on the Workshop floor's card (floor_card13.gd); "" while there is no refit.
static func floor_line(w: SimWorld, e: Dictionary, floor: Dictionary) -> String:
	if w == null or not SimWorld.Design13.on(w):
		return ""
	var p: Dictionary = SimWorld.Retrofit13.page(w, int(e.get("id", -1)), int(floor.get("id", -1)))
	return "" if p.is_empty() or (p.jobs as Array).is_empty() else "Refits: " + shop_words(p)


static func job_words(row: Dictionary) -> String:
	var line := job_line(row)
	return "%s: %s%s" % [row.vehicle, line.left(1).to_lower(), line.substr(1)]


# ---------------------------------------------------------------- the page in the bunker
static func _view(hud, e: Dictionary) -> Dictionary:
	return hud.bunker.current_floor() if not hud.bunker.current_floor().is_empty() else (e.get("understrike_floors", [{}]) as Array)[0]


static func sig(hud, w: SimWorld, e: Dictionary) -> String:
	var unit := picked(hud, e)
	if not unit.is_empty():
		return "|rv" + _unit_sig(hud, w, unit)
	var floor := shop_floor(w, e, _view(hud, e), hud._pf())
	var p: Dictionary = SimWorld.Retrofit13.page(w, int(e.id), int(floor.get("id", -1)), hud._pf())
	return "|rw%d" % int(floor.get("id", -1)) + str((p.get("jobs", []) as Array).map(func(j): return [j.id, j.phase, j.place, goal(j)])) + str([p.get("working", 0), hud.get_meta(META, {}).get("from", 0)])


static func _unit_sig(hud, w: SimWorld, unit: Dictionary) -> String:
	var job: Dictionary = SimWorld.Retrofit13.job_of(w, int(unit.id))
	return str([int(unit.id), unit.get("design13", {}).get("name", ""), SimWorld.Design13.packs_of(unit), job.get("phase", ""), goal(job) if not job.is_empty() else "",
		hud.get_meta(META, {}).get("from", 0), fitting(w, hud._pf(), String(unit.def)).map(func(d): return [d.id, d.v])])


static func build(hud, e: Dictionary) -> void:
	var w: SimWorld = hud._world()
	var unit := picked(hud, e)
	if unit.is_empty():
		_build_shop(hud, w, e)
	else:
		_build_unit(hud, w, unit, int(e.id))
	_btn(hud, "Back", "L", "The floor's own card.", func(): hud.bunker.set_page(hud, "floor"))


static func _btn(hud, title: String, key: String, tip: String, action: Callable, cmd := {}, why := "", sub := "") -> Button:
	return FreightPage13._btn(hud, title, key.replace("SHIFT+", "Sh+"), key, tip, action, cmd, why, "", sub)


static func _turn(hud, from: int) -> void:
	hud.set_meta(META, {"uid": _uid(hud), "from": from})
	FreightPage13._refresh(hud)


## bunker: -1 on the map, where the designs are shown with their price and the reason why the refit has to wait.
static func _build_unit(hud, w: SimWorld, unit: Dictionary, bunker: int) -> void:
	var fid: int = hud._pf()
	var uid := int(unit.id)
	hud._card_title.text = "REFIT  ·  %s" % _name(unit)
	var again := func(): FreightPage13._refresh(hud)
	var why := "" if bunker >= 0 else (ON_MAP if not shop_bunker(w, fid).is_empty() else NO_SHOP)
	var list := fitting(w, fid, String(unit.def))
	var from := clampi(int(hud.get_meta(META, {}).get("from", 0)), 0, maxi(0, list.size() - 1)) / DESIGN_KEYS.size() * DESIGN_KEYS.size()
	for i in mini(DESIGN_KEYS.size(), list.size() - from):
		var d: Dictionary = list[from + i]
		_offer(hud, w, unit, bunker, String(d.name), DESIGN_KEYS[i], d.packs, {"design_id": int(d.id)}, why)
	if list.size() > DESIGN_KEYS.size():
		var pages := ceili(list.size() / float(DESIGN_KEYS.size()))
		_btn(hud, "More %d/%d" % [from / DESIGN_KEYS.size() + 1, pages], "U", "The next designs for this vehicle.", func(): _turn(hud, (from + DESIGN_KEYS.size()) % (pages * DESIGN_KEYS.size())))
	if list.is_empty():
		_btn(hud, "No Design", "", "A design is a saved choice of packages.", again, {}, NONE_FIT)
	_offer(hud, w, unit, bunker, "Back to Standard", "S", {}, {"packs": {}}, why)
	if bunker >= 0:
		var cancel := _btn(hud, "Cancel Refit", "X", "Stop the refit. What is not used up of the price comes back.", again, {"type": "retrofit13_cancel", "building_id": bunker, "vehicle_id": uid})
		cancel.name = "CancelRefit"
		_btn(hud, "Designs", "D", "Choose packages for this vehicle and save them as a design.", func(): DesignPage13.open_with(hud, String(unit.def), SimWorld.Design13.packs_of(unit)))


## One refit as a button: its name, what it costs this vehicle and how long it takes, the sim's own reason when it is refused.
static func _offer(hud, w: SimWorld, unit: Dictionary, bunker: int, title: String, key: String, packs: Dictionary, choice: Dictionary, why: String) -> void:
	var cost: Dictionary = SimWorld.Retrofit13.cost_of(unit, packs)
	var secs := ceili(SimWorld.Retrofit13.ticks_of(unit, packs) / float(SimWorld.TICK_RATE))
	if bunker >= 0:
		var offer: Dictionary = SimWorld.Retrofit13.offer(w, hud._pf(), bunker, int(unit.id), packs)
		secs = int(offer.get("seconds", secs)) if int(offer.get("seconds", 0)) > 0 else secs
	var cmd := {"type": "retrofit13_order", "building_id": bunker, "vehicle_id": int(unit.id)}.merged(choice.duplicate(true)) if bunker >= 0 else {}
	var lines: Array = SimWorld.Design13.effect_lines(String(unit.def), packs)
	_btn(hud, title, key, "%s\nCost: %s  ·  %s of work. The price is paid when the work starts.%s" % [CS7_list(packs), HT.cost_text_long(cost), FindsPage13.time_words(secs), "\n" + "\n".join(lines) if not lines.is_empty() else ""],
		func(): FreightPage13._refresh(hud), cmd, why, "on it now" if packs == SimWorld.Design13.packs_of(unit) else "%s\n%s" % [HT.cost_text(cost), FindsPage13.time_words(secs)])


static func CS7_list(packs: Dictionary) -> String:
	return "Takes every package off." if packs.is_empty() else DesignPage13.pack_list(packs)


static func _build_shop(hud, w: SimWorld, e: Dictionary) -> void:
	var fid: int = hud._pf()
	var floor := shop_floor(w, e, _view(hud, e), fid)
	var p: Dictionary = SimWorld.Retrofit13.page(w, int(e.id), int(floor.get("id", -1)), fid)
	if p.is_empty():
		hud._card_title.text = "REFITS"
		return
	hud._card_title.text = "REFITS  ·  B%d  ·  %s" % [Floor11.floor_index(e, int(floor.id)) + 1, shop_words(p)]
	var jobs: Array = p.jobs
	var from := clampi(int(hud.get_meta(META, {}).get("from", 0)), 0, maxi(0, jobs.size() - 1)) / JOB_KEYS.size() * JOB_KEYS.size()
	for i in mini(JOB_KEYS.size(), jobs.size() - from):
		var j: Dictionary = jobs[from + i]
		_btn(hud, "Cancel " + String(j.vehicle), JOB_KEYS[i], "%s to %s. What is not used up of the price comes back." % [j.vehicle, goal(j)], func(): FreightPage13._refresh(hud),
			{"type": "retrofit13_cancel", "building_id": int(e.id), "vehicle_id": int(j.id)}, "", "at work" if String(j.phase) == "work" else place_words(int(j.place)))
	if jobs.size() > JOB_KEYS.size():
		_btn(hud, "More %d/%d" % [from / JOB_KEYS.size() + 1, ceili(jobs.size() / float(JOB_KEYS.size()))], "O", "The next jobs of this Workshop.", func():
			_turn(hud, from + JOB_KEYS.size() if from + JOB_KEYS.size() < jobs.size() else 0))
	_btn(hud, "Designs", "D", "Vehicle designs: choose packages for a vehicle and save them under a name.", func(): DesignPage13.open(hud))


static func inspect(hud, w: SimWorld) -> bool:
	var e: Dictionary = hud.bunker.entrance()
	if e.is_empty():
		return false
	var unit := picked(hud, e)
	hud._insp_hp.visible = false
	var out: Array = []
	if not unit.is_empty():
		hud._insp_icon.texture = PackageLook13.icon(String(unit.def), unit)
		hud._insp_name.text = _name(unit)
		out = unit_lines(w, unit, hud._pf())
		var job: Dictionary = SimWorld.Retrofit13.job_of(w, int(unit.id))
		if not job.is_empty():
			out.append(refund_words(job))
		else:
			out.append("Choose a design. The old packages stay on until the work is done.")
	else:
		var floor := shop_floor(w, e, _view(hud, e), hud._pf())
		var p: Dictionary = SimWorld.Retrofit13.page(w, int(e.id), int(floor.get("id", -1)), hud._pf())
		hud._insp_icon.texture = load("res://presentation/art/art_catalog.gd").icon("us_workshop")
		hud._insp_name.text = "Refits"
		if p.is_empty():
			out = ["This bunker has no Vehicle Workshop."]
		else:
			out.append(shop_words(p))
			for i in (p.jobs as Array).size():
				out.append("%d. %s" % [i + 1, job_words(p.jobs[i])])
			if (p.jobs as Array).is_empty():
				out.append("No vehicle is being refitted. Select one vehicle on a floor, then press Refit.")
	hud._insp_info.text = "\n".join(out)
	hud.bunker.fit_info(hud)
	return true


# ---------------------------------------------------------------- the ways in
static func floor_sig(hud, w: SimWorld, e: Dictionary) -> String:
	var unit := picked(hud, e)
	if not unit.is_empty():
		return "|rf" + _unit_sig(hud, w, unit)
	var p: Dictionary = SimWorld.Retrofit13.page(w, int(e.id), int(_view(hud, e).get("id", -1)), hud._pf())
	return "" if p.is_empty() else "|rf" + shop_words(p)


## With one vehicle selected: its refit. On a Workshop floor: the list of jobs.
static func add_floor_button(hud, e: Dictionary) -> void:
	var w: SimWorld = hud._world()
	var unit := picked(hud, e)
	var go := func():
		hud.set_meta(META, {"uid": -1, "from": 0})
		hud.bunker.set_page(hud, PAGE)
	if not unit.is_empty():
		var job: Dictionary = SimWorld.Retrofit13.job_of(w, int(unit.id))
		_btn(hud, "Refit", KEY, "Give this vehicle the packages of a design, or take them off.", go, {}, "", "standard" if SimWorld.Design13.packs_of(unit).is_empty() and job.is_empty() else "at work" if String(job.get("phase", "")) == "work" else "waiting" if not job.is_empty() else _count(SimWorld.Design13.packs_of(unit).size(), "package"))
		return
	var p: Dictionary = SimWorld.Retrofit13.page(w, int(e.id), int(_view(hud, e).get("id", -1)), hud._pf())
	if not p.is_empty():
		_btn(hud, "Refits", KEY, "The vehicles this Workshop refits, and those that wait.", go, {}, "", shop_words(p))


## The nearest own bunker with a Vehicle Workshop (`from`: a place on the map), {} when there is none.
static func shop_bunker(w: SimWorld, fid: int, from := Vector2.INF) -> Dictionary:
	var best := {}
	for b in w.buildings_of(fid, SimWorld.Understrike11.ENTRANCE):
		if shop_floor(w, b, {}, fid).is_empty():
			continue
		if best.is_empty() or (from != Vector2.INF and from.distance_squared_to(b.pos) < from.distance_squared_to(best.pos)):
			best = b
	return best


static func _own_one(hud, w: SimWorld, ids: Array) -> Dictionary:
	if ids.size() != 1:
		return {}
	var unit: Dictionary = w.entities.get(int(ids[0]), {})
	return unit if int(unit.get("owner", -1)) == hud._pf() and takes(unit) else {}


static func unit_sig(hud, w: SimWorld, ents: Array) -> String:
	var unit := _own_one(hud, w, ents.map(func(e): return int(e.id)))
	return "" if unit.is_empty() else "|ru%s" % (_uid(hud) == int(unit.id)) + _unit_sig(hud, w, unit)


static func add_unit_buttons(hud, ids: Array) -> void:
	var unit := _own_one(hud, hud._world(), ids)
	if not unit.is_empty():
		_btn(hud, "Refit", KEY, "The designs that fit this vehicle, and what they cost. The work is done in a bunker's Vehicle Workshop.", func():
			hud.set_meta(META, {"uid": int(unit.id), "from": 0})
			FreightPage13._refresh(hud))


static func build_units(hud, ids: Array) -> bool:
	var w: SimWorld = hud._world()
	var unit := _own_one(hud, w, ids)
	if unit.is_empty() or _uid(hud) != int(unit.id):
		if _uid(hud) >= 0:
			hud.set_meta(META, {"uid": -1, "from": 0})
		return false
	_build_unit(hud, w, unit, -1)
	var near := shop_bunker(w, hud._pf(), unit.pos)
	_btn(hud, "Show Bunker", "B", "Open the nearest bunker with a Vehicle Workshop.", func():
		var sw = hud._bunker_switch()
		if sw != null:
			sw.enter(int(near.id)), {}, "" if not near.is_empty() else NO_SHOP)
	_btn(hud, "Back", "L", "The vehicle's orders.", func(): _close(hud))
	return true


static func _close(hud) -> void:
	hud.set_meta(META, {"uid": -1, "from": 0})
	FreightPage13._refresh(hud)


## Escape: the Refit page closes, the vehicle stays selected.
static func input(hud, event: InputEvent) -> bool:
	if not (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE):
		return false
	if hud.bunker.active and String(hud.bunker.page) == PAGE:
		hud.bunker.set_page(hud, "floor")
		return true
	var sel = hud.mv.get("selection")
	if not hud.bunker.active and _uid(hud) >= 0 and sel is Array and sel.size() == 1 and int(sel[0]) == _uid(hud):
		_close(hud)
		return true
	return false


# ---------------------------------------------------------------- alerts of the slice
static func _at(w: SimWorld, ev: Dictionary) -> String:
	return SimWorld.Network13.bunker_name(w, int(ev.building_id)) if int(ev.get("building_id", -1)) >= 0 else ""


static func _vehicle_words(w: SimWorld, uid: int) -> String:
	var unit: Dictionary = SimWorld.Design13.find_unit(w, uid)
	return "the " + _name(unit) if not unit.is_empty() else "a vehicle"


static func _count(n: int, one: String, many := "") -> String:
	return "%d %s" % [n, one if n == 1 else (many if many != "" else one + "s")]


## {key, text, color (red | yellow | green), floor_id, pos}: the line of one event, {} for none. The newest line of the same matter takes the place of the last.
static func alert(w: SimWorld, ev: Dictionary) -> Dictionary:
	var at := _at(w, ev)
	var text := ""
	var color := "yellow"
	var key := ""
	var name := String(ev.get("name", ""))
	var why := String(ev.get("why", ""))
	var to := name if name != "" else "new packages"
	var what := _vehicle_words(w, int(ev.vehicle_id)) if ev.has("vehicle_id") else ""
	match String(ev.type):
		"Design13Saved":
			text = "Design %s: %s." % ["changed" if ev.changed else "saved", name]
			color = "green"
		"Design13Deleted": text = "Design deleted: %s." % name
		"Retrofit13Queued": text = "%s: %s waits for the Workshop: %s." % [at, what, to]
		"Retrofit13Started": text = "%s: the Workshop refits %s: %s." % [at, what, to]
		"Retrofit13Paused": text = "%s: the refit of %s stands still. %s" % [at, what, why]
		"Retrofit13Done":
			text = "%s: %s is refitted: %s." % [at, what, name if name != "" else "standard" if SimWorld.Design13.packs_of(SimWorld.Design13.find_unit(w, int(ev.vehicle_id))).is_empty() else "new packages"]
			color = "green"
		"Retrofit13Cancelled":
			var back := HT.cost_text_long(ev.refund)
			text = "%s: the refit of %s is cancelled%s.%s" % [at, what, ", %s back" % back if back != "free" else "", " " + why if why != "" else ""]
		"Retrofit13Lost":
			var paid := HT.cost_text_long(ev.paid)
			text = "%s: a vehicle was lost in the Workshop%s." % [at if at != "" else "Bunker", ", and with it %s for its refit" % paid if paid != "free" else ""]
			color = "red"
		"Blueprint13Copied":
			text = "%s is copied as the blueprint %s." % [at, name]
			color = "green"
		"Blueprint13Deleted": text = "Blueprint deleted: %s." % name
		"Blueprint13Started": text = "%s follows the blueprint %s." % [at, name] if String(ev.mode) == "now" else "%s keeps the plan %s. Nothing is built yet." % [at, name]
		"Blueprint13PartDone":
			text = "%s: %s is done." % [at, ev.words]
			color = "green"
		"Blueprint13Waits": text = "%s: the plan waits. %s" % [at, why]
		"Blueprint13Done":
			text = "%s: the blueprint %s is finished, %s built%s." % [at, name, _count(int(ev.built), "part"), ", %d left out" % int(ev.skipped) if int(ev.skipped) > 0 else ""]
			color = "green"
		"Blueprint13Stopped":
			text = "%s: the plan %s has ended%s." % [at if at != "" else "A bunker", name, {"lost": ": the bunker is lost", "destroyed": ": the bunker is destroyed"}.get(why, "")]
			color = "yellow" if why == "cancelled" else "red"
		"Template13Placed": text = "%s: %s, the crews are on their way." % [name, _count(int(ev.parts), "building")]
		"Template13Waits": text = "%s waits. %s" % [name, why]
		"Template13Skipped": text = "%s: the %s is left out. %s" % [name, ev.words, why]
		"Template13Done":
			var lost := ", %d lost" % int(ev.lost) if int(ev.lost) > 0 else ""
			var out: int = (ev.skipped as Array).size()
			text = "%s is %s: %s built%s%s." % [name, "cancelled" if ev.cancelled else "finished", _count(int(ev.built), "building"), lost, ", %d left out" % out if out > 0 else ""]
			color = "yellow" if ev.cancelled or lost != "" else "green"
		"Reorg13Done":
			var into := name if name != "" else "Company %d" % int(ev.to)
			text = {"split": "A new company: %s, %s." % [into, _count(int(ev.n), "element")], "merge": "%s takes in Company %d: %s." % [into, int(ev.from), _count(int(ev.n), "element")],
				"transfer": "A platoon moves to %s: %s." % [into, _count(int(ev.n), "element")]}.get(String(ev.what), "")
			color = "green"
		"Reorg13RefitDone":
			text = "%s: Company %d is refitted, %s%s%s." % [at, int(ev.company_id), _count(int(ev.refitted), "vehicle"), ", %d lost" % int(ev.lost) if int(ev.lost) > 0 else "",
				", %d as they were" % int(ev.skipped) if int(ev.skipped) > 0 else ""]
			color = "green" if int(ev.lost) == 0 else "yellow"
	if text == "":
		return {}
	var type := String(ev.type)
	if type.begins_with("Retrofit13"):
		key = "refit:%d" % int(ev.vehicle_id)
	elif type.begins_with("Blueprint13"):
		key = "plan:%d" % int(ev.get("building_id", -1))
	elif type.begins_with("Template13"):
		key = "tpl:%d" % int(ev.job_id)
	elif type.begins_with("Design13"):
		key = "design:%d" % int(ev.design_id)
	else:
		key = "reorg:%s" % ("%d:%d" % [int(ev.from), int(ev.to)] if type == "Reorg13Done" else "j%d" % int(ev.job_id))
	return {"key": key, "text": text.left(1).to_upper() + text.substr(1), "color": color, "floor_id": _floor_of(w, ev), "pos": _pos_of(w, ev)}


## The floor to jump to: the vehicle's, the finished part's, else the first floor. -1 without a bunker.
static func _floor_of(w: SimWorld, ev: Dictionary) -> int:
	var e: Dictionary = w.entities.get(int(ev.get("building_id", -1)), {})
	var floors: Array = e.get("understrike_floors", [])
	if floors.is_empty():
		return -1
	if ev.has("vehicle_id"):
		var unit := Floor11.find_unit(e, int(ev.vehicle_id))
		var home: Dictionary = Floor11.floor_of(e, unit) if not unit.is_empty() else {}
		if home.is_empty():
			home = shop_floor(w, e, {}, int(e.owner))
		if not home.is_empty():
			return int(home.id)
	var n := String(ev.get("words", "")).get_slice(":", 0).trim_prefix("B").to_int()
	return int(floors[clampi(n - 1, 0, floors.size() - 1)].id)


## The place on the map to jump to (Vector2), null when the event is about none.
static func _pos_of(w: SimWorld, ev: Dictionary) -> Variant:
	match String(ev.type):
		"Template13Placed": return Vector2(ev.origin) + Vector2(SimWorld.Template13.plan(String(ev.template), int(ev.rot)).size) * 0.5
		"Template13Waits", "Template13Skipped", "Template13Done":
			for job in SimWorld.Template13.jobs(w, int(ev.owners[0])):
				if int(job.job_id) == int(ev.job_id):
					return Vector2(job.origin) + Vector2(SimWorld.Template13.plan(String(job.template), int(job.rot)).size) * 0.5
		"Reorg13Done":
			var c: Dictionary = w.sys_state.get("companies", {}).get("companies", {}).get(int(ev.to), {})
			for uid in SimWorld.Companies.units_of(w, c) if not c.is_empty() else []:
				if w.entities.has(int(uid)):
					return w.entities[int(uid)].pos
	return null


## Writes the line. Space jumps to the last one: into the bunker, or to its place on the map.
static func tell(hud, w: SimWorld, ev: Dictionary) -> void:
	DesignPage13.event(hud, w, ev)
	var a := alert(w, ev)
	if a.is_empty():
		return
	if a.pos == null and String(ev.type).begins_with("Template13"):
		a.pos = hud.get_meta("s7_tpl_at", {}).get(int(ev.job_id))   # a finished template has left the list
	hud._push_alert(String(a.text), {"red": HT.RED, "green": HT.GREEN}.get(String(a.color), HT.YELLOW), a.pos, String(a.key))
	if int(a.floor_id) >= 0:
		hud._bunker_jump = {"building_id": int(ev.building_id), "floor_id": int(a.floor_id), "at": Time.get_ticks_msec()}
	elif a.pos is Vector2:
		hud._bunker_jump = {}
		hud.last_alert_pos = a.pos   # a line that takes the place of an older one keeps no place in _push_alert
		hud.has_alert_pos = true
		var places: Dictionary = hud.get_meta("s7_tpl_at", {})
		if ev.has("job_id"):
			places[int(ev.job_id)] = a.pos
			hud.set_meta("s7_tpl_at", places)
