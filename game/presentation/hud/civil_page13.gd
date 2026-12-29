extends RefCounted
## G13 slice 3 (LIFE-01b and the screens of slice 3): the civilian bunker's page (key I), its orders, the civil floor cards,
## the clinic tool, the resident card (POP-02) and the shortage alerts. Every number comes from the sim's read-only page functions; nothing here writes
## sim state. Orders go as commands through FreightPage13._btn (preview, plain reason, grey). hud.gd and bunker_hud.gd only
## call in here.

const Network13 = preload("res://sim/systems/network13.gd")
const Life13 = preload("res://sim/systems/life13.gd")
const People13 = preload("res://sim/systems/people13.gd")
const Power13 = preload("res://sim/systems/power13.gd")
const Gov13 = preload("res://sim/systems/gov13.gd")
const Evac13 = preload("res://sim/systems/evac13.gd")
const Supply13 = preload("res://sim/systems/supply13.gd")
const Day13 = preload("res://sim/systems/day13.gd")
const C3 = preload("res://sim/systems/content13_s3.gd")
const FreightPage13 = preload("res://presentation/hud/freight_page13.gd")

const PANEL := "CivilPanel13"
const PAGE := "civil"
const SPACE_W := 4.0          # px of one leading space of a panel line
const TABS := [["residents", "Residents", "Q"], ["supplies", "Supplies", "W"], ["jobs", "Jobs", "E"], ["policies", "Policies", "R"],
	["evac", "Evacuation", "T"], ["build", "Build", "Y"]]
const ORDER_KEYS := ["A", "S", "D", "F", "G", "H", "J"]
const CIVILIAN_BLOCKED := "civilian bunker: no military training here"
const SUPPLY_NAMES := {"air": "Air", "heat": "Heat", "water": "Water", "food": "Food", "medicine": "Medicine"}
const CAUSE_SHORT := {"damaged": "floor damaged", "no_power": "no power", "no_crew": "too few workers", "no_input": "no water or feedstock",
	"store_full": "store full", "no_floor": "no floor for it", "off": "floor switched off"}
const STATE_WORDS := {"run": "working", "fit": "being built", "damaged": "damaged", "no_power": "no power", "no_crew": "no workers",
	"no_input": "lacks water or feedstock", "store_full": "store full", "off": "switched off"}
const PART_WORDS := {"food": "Meals", "housing": "Homes", "recreation": "Canteen, leisure", "clinic": "Clinic care",
	"power": "Power", "policy": "Rules, crowding"}
const ICONS := {"life_support": "civ_life_support", "water_plant": "civ_water_plant", "medicine_lab": "civ_medicine_lab",
	"hydroponics": "civ_hydroponics", "residential": "civ_residential", "commons": "civ_commons", "clinic": "civ_clinic"}
const GOOD_ICONS := {"water": "civ_water", "medicine": "civ_medicine"}
const PANEL_W := 440.0        # virtual canvas px; the floor stays in view to the left of the page
const TEXT_SIZE := 14         # the HUD's own body size
const FOOD_NOTE := "Food: one store for the whole side."
const DOING := {"sleep": "asleep", "meal": "at a meal", "way": "on the way to work", "work": "working", "free": "free time",
	"evacuate": "being evacuated"}
const COUNTS := [0, 20, 50, 100]   # evacuation sizes the button steps through; 0 = everybody


static func plays(w: SimWorld, fid: int, e: Dictionary) -> bool:
	return w != null and Life13.may_build(w, fid) and int(e.get("owner", -1)) == fid and Power13.runs(w, e)


static func icon_id(type: String) -> String:
	return String(ICONS.get(type, "us_dig"))


static func job_words(job: String) -> String:
	return "No job" if job in ["idle", "none", ""] else job.replace("_", " ").capitalize().replace("Qc ", "QC ")


static func tab_of(hud) -> String:
	return String(hud.get_meta("civ13_tab", "residents"))


static func _days(tenths: int) -> String:
	return "-" if tenths < 0 else "%d.%d" % [tenths / 10, tenths % 10]


static func _floor_name(type: String) -> String:
	return String(C3.NAMES.get(type, type.capitalize()))


static func state_words(m: Dictionary) -> String:
	if String(m.state) == "run" and int(m.filled) < int(m.crew):
		return "short of workers"
	return String(STATE_WORDS.get(String(m.state), String(m.state)))


static func _missing(m: Dictionary) -> String:
	var names: Array = []
	for p in m.posts:
		if int(p.filled) < int(p.crew):
			var n := int(p.crew) - int(p.filled)
			names.append(job_words(String(p.job)) + (" x%d" % n if n > 1 else ""))
	return ", ".join(names)


# ------------------------------------------------------------------ page data (pure)
## The page's text: {title, left: [block], right: [block]} - left is what matters most and is drawn on top, right the
## details under it. A block is {head, rows: [[cell, ...]], colors: {row: "red"}, bars: {row: [value, max, mark]},
## icons: {row: id}, half: beside the next half block}.
static func data(w: SimWorld, fid: int, e: Dictionary, tab: String, pick: Dictionary = {}) -> Dictionary:
	var bid := int(e.id)
	var p := Life13.page(w, fid, bid)
	var out := {"title": "%s  ·  CIVILIAN BUNKER PAGE" % Network13.bunker_name(w, bid).to_upper(), "left": [], "right": []}
	if p.is_empty():
		out.left.append(_block("Residents", [["Nobody has moved in yet. They arrive within 10 seconds."]]))
		return out
	if not bool(p.civilian):
		out.title = "%s  ·  RESIDENTS" % Network13.bunker_name(w, bid).to_upper()
	match tab:
		"supplies":
			_supplies(out, w, fid, bid, p)
		"jobs":
			_jobs(out, w, fid, bid, p, pick)
		"policies":
			_policies(out, w, fid, bid)
		"evac":
			_evac(out, w, fid, bid, pick)
		"build":
			_build_tab(out, w, fid, e, pick)
		_:
			_residents(out, w, fid, bid, p)
	return out


static func _block(head: String, rows: Array, colors: Dictionary = {}) -> Dictionary:
	return {"head": head, "rows": rows, "colors": colors, "bars": {}, "icons": {}, "half": false}


## What is short, why and what to do; the first thing on the page.
static func _short_block(w: SimWorld, fid: int, bid: int) -> Dictionary:
	var rows: Array = []
	var colors := {}
	for a in Supply13.page(w, fid, bid):
		colors[rows.size()] = "red"
		rows.append(["%s: %s" % [a.what, a.why]])
		colors[rows.size()] = "amber"
		rows.append(["Next: %s" % a.next_step])
	if rows.is_empty():
		return _block("What is short", [["Nothing is short."]], {0: "green"})
	return _block("What is short", rows, colors)


static func days_words(tenths: int) -> String:
	return "" if tenths < 0 else ("99+ days" if tenths >= 1000 else "%s days" % _days(tenths))


## One bar a store; food has no bunker store of its own, so it shows the side's one.
static func _stores_block(p: Dictionary) -> Dictionary:
	var out := _block("Stores  (days left at today's use)", [])
	for s in p.supplies:
		var days := days_words(int(s.days_tenths))
		if s.supply == "food":
			out.bars[out.rows.size()] = [0, 0, -1]
			out.rows.append(["Food", "%d%s  ·  whole side" % [int(s.reserve), "  ·  " + days if days != "" else ""] if bool(s.tracked)
				else "no food store in this match"])
		else:
			out.bars[out.rows.size()] = [int(s.reserve), maxi(1, int(s.capacity)), -1]
			if GOOD_ICONS.has(s.supply):
				out.icons[out.rows.size()] = GOOD_ICONS[s.supply]
			out.rows.append([SUPPLY_NAMES[s.supply], "%d / %d%s" % [int(s.reserve), int(s.capacity), "  ·  " + days if days != "" else ""]])
		if String(s.cause) != "":
			out.colors[out.rows.size() - 1] = "red"
	return out


## Where morale is heading: the sum of its causes (life13 _morale), -1 before the first count.
static func morale_target(parts: Dictionary) -> int:
	if parts.is_empty():
		return -1
	var sum := 0
	for k in parts:
		sum += int(parts[k])
	return clampi(sum, 0, 100)


static func morale_words(morale: int, target: int) -> String:
	if target < 0:
		return "Its causes are counted with the next step."
	var every := int(C3.PEOPLE_TICKS * SimWorld.DT)
	if target == morale:
		return "Morale is steady at the sum of its causes."
	return "%s to %d, the sum of its causes (%d per %d s)." % ["Rising" if target > morale else "Falling", target, C3.MORALE_STEP, every]


static func _residents(out: Dictionary, w: SimWorld, fid: int, bid: int, p: Dictionary) -> void:
	var pop := People13.page(w, fid, bid)
	var s := Life13.services(w, fid, bid)
	var target := morale_target(s.parts)
	out.left.append(_short_block(w, fid, bid))
	out.left.append(_stores_block(p))
	var mood := _block("Health and morale", [["Health", "%d of 100" % int(pop.health)], ["Morale", "%d of 100" % int(s.morale)],
		[morale_words(int(s.morale), target)],
		["Births at", "%d %%" % int(s.births_percent), "Work at", "%d %%" % int(s.output_percent)]], {2: "dim"})
	mood.bars = {0: [int(pop.health), 100, -1], 1: [int(s.morale), 100, target]}
	out.left.append(mood)
	var rows: Array = []
	for k in PART_WORDS:
		if (s.parts as Dictionary).has(k):
			rows.append([PART_WORDS[k], "%+d" % int(s.parts[k]) if k == "policy" else "%d of 20" % int(s.parts[k])])
	var causes := _block("Morale causes", rows)
	causes.half = true
	out.right.append(causes)
	var folk := _block("People", [
		["Living here", "%d  (%d beds)" % [int(pop.total), int(pop.capacity)]],
		["Child/adult/elder", "%d / %d / %d" % [int(pop.bands.child), int(pop.bands.adult), int(pop.bands.elder)]],
		["No job", str(int(pop.idle))],
		["Sick / treated", "%d / %d" % [int(p.sick), int(p.treated)]],
		["Born / died", "%d / %d" % [int(pop.born), int(pop.died)]],
		["Moved in / out", "%d / %d" % [int(pop.moved_in), int(pop.moved_out)]]])
	folk.half = true
	out.right.append(folk)
	out.right.append(_block("Services", [
		["Homes in Residential Quarters", str(int(s.residential_beds))],
		["Canteen, recreation, classroom", "serves %d" % int(s.canteen_serves)],
		["Clinic", "serves %d" % int(s.clinic_serves)]]))


static func _supplies(out: Dictionary, w: SimWorld, fid: int, bid: int, p: Dictionary) -> void:
	out.left.append(_short_block(w, fid, bid))
	var rows: Array = [["", "Made", "Used", "Needed", "Stored / room", "Days"]]
	var colors := {0: "dim"}
	var notes: Array = []
	for s in p.supplies:
		var stored := "%d / %d" % [int(s.reserve), int(s.capacity)]
		if int(s.capacity) < 0:
			stored = str(int(s.reserve)) if bool(s.tracked) else "no store"
		if String(s.cause) != "":
			colors[rows.size()] = "red"
			notes.append(["%s: %s" % [SUPPLY_NAMES[s.supply], String(CAUSE_SHORT.get(String(s.cause), s.cause))]])
		rows.append([SUPPLY_NAMES[s.supply], str(int(s.made)), str(int(s.used)), str(int(s.demand)) if s.supply != "food" else "-", stored,
			"-" if int(s.capacity) < 0 and not bool(s.tracked) else _days(int(s.days_tenths))])
		if not (s.missing as Array).is_empty():
			notes.append(["%s: nobody on %s" % [SUPPLY_NAMES[s.supply], ", ".join((s.missing as Array).map(func(j): return job_words(String(j))))]])
	out.left.append(_block("Supplies: made, used, needed in the last 10 s", rows, colors))
	var red := {}
	for i in notes.size():
		red[i] = "red"
	notes.append([FOOD_NOTE])
	red[notes.size() - 1] = "dim"
	out.left.append(_block("Why short" if notes.size() > 1 else "Note", notes, red))
	var pow := Power13.page(w, fid, bid)
	if not pow.is_empty():
		var prow: Array = [["Surface feed + generators", "%d + %d" % [int(pow.gen), int(pow.backup)]],
			["Load", str(int(pow.load))], ["Battery", "%d / %d" % [int(pow.store), int(pow.store_max)]]]
		var pcol := {}
		var names := {"life": "1st: life support", "defense": "2nd: defense", "production": "3rd: production"}
		for cls in C3.CLASSES:
			if int(pow.served[cls]) < int(pow.want[cls]):
				pcol[prow.size()] = "red"
			prow.append([names[cls], "%d of %d served" % [int(pow.served[cls]), int(pow.want[cls])]])
		if String(pow.fix) != "":
			pcol[prow.size()] = "red"
			prow.append([String(pow.fix)])
		out.right.append(_block("Power: who is served first", prow, pcol))
	var totals: Array = [["", "Made in all", "Used in all"]]
	for s in p.supplies:
		totals.append([SUPPLY_NAMES[s.supply], str(int(s.made_total)), str(int(s.used_total))])
	out.right.append(_block("Since the start  (air, heat: residents served)", totals, {0: "dim"}))


static func adults(w: SimWorld, fid: int, bid: int) -> Array:
	var out: Array = []
	for f in People13.page(w, fid, bid).get("floors", []):
		for id in f.ids:
			if String(People13.resident(w, fid, bid, int(id)).get("band", "")) == "adult":
				out.append(int(id))
	out.sort()
	return out


static func job_choices(w: SimWorld, fid: int, bid: int) -> Array:
	var out: Array = People13.page(w, fid, bid).get("jobs", []).map(func(j): return String(j.job))
	out.append("idle")
	return out


static func _jobs(out: Dictionary, w: SimWorld, fid: int, bid: int, p: Dictionary, pick: Dictionary) -> void:
	var pop := People13.page(w, fid, bid)
	var rows: Array = []   # two jobs a line
	var colors := {}
	var jobs: Array = pop.jobs
	for i in range(0, jobs.size(), 2):
		var cells: Array = []
		for j in jobs.slice(i, i + 2):
			var short := int(j.filled) < int(j.wanted)
			if short:
				colors[rows.size()] = "red"
			cells.append("%s %d/%d" % [job_words(String(j.job)), int(j.filled), int(j.wanted)])   # red row: short
		while cells.size() < 2:
			cells.append("")
		rows.append(cells)
	out.left.append(_block("Jobs: workers / wanted (the bunker fills them by itself)", rows, colors))
	var floors: Array = [["Floor", "What", "State", "Crew", "Live here"]]
	var fcol := {0: "dim"}
	for f in pop.floors:
		var mods: Array = (p.modules as Array).filter(func(m): return int(m.floor_id) == int(f.floor_id))
		if mods.is_empty():
			floors.append(["B%d" % int(f.floor), "-", "-", "-", str(int(f.residents))])
		for i in mods.size():
			var m: Dictionary = mods[i]
			if String(m.state) != "run":
				fcol[floors.size()] = "red"
			floors.append(["B%d" % int(f.floor), _floor_name(String(m.type)), clinic_words(w, w.entities.get(bid, {}), m) if m.type == "clinic" else state_words(m), "%d / %d" % [int(m.filled), int(m.crew)] if int(m.crew) > 0 else "-",
				str(int(f.residents)) if i == 0 else ""])
	out.right.append(_block("Floors", floors, fcol))
	var who := People13.resident(w, fid, bid, int(pick.get("resident", -1)))
	var lines: Array = [["You never have to do this. To change one resident: pick them, pick a job, give it."]]
	if not who.is_empty():
		var by_hand := (Life13.services(w, fid, bid).manual as Dictionary).has(int(who.id))
		lines.append(["%s, lives on B%d, works as: %s%s" % [who.name, int(who.floor), job_words(String(who.job)), "  (set by you)" if by_hand else ""]])
	out.right.append(_block("Override (optional)", lines))


static func _policies(out: Dictionary, w: SimWorld, fid: int, bid: int) -> void:
	var g := Gov13.page(w, fid, bid)
	var i := 0
	for row in g.policies:
		var from: String = {"bunker": "set here", "network": "set for all bunkers", "default": "standard"}[row.from]
		var rows: Array = []
		var colors := {}
		for o in row.options:
			var now: bool = o.value == row.value
			if now:
				colors[rows.size()] = "amber"
			rows.append(["%s%s. Gives: %s Costs: %s" % ["Now - " if now else "", o.name, o.gives, o.costs]])
		out.left.append(_block("%s  (%s)" % [row.name, from], rows, colors))
		i += 1
	out.right.append(_block("Civilian bunker: %s" % ("yes" if bool(g.civilian) else "no"),
		[["Gives: " + String(g.civilian_gives)], ["Costs: " + String(g.civilian_costs)]]))


static func evac_targets(w: SimWorld, fid: int, bid: int) -> Array:
	var out: Array = []
	for b in Network13.bunker_list(w, fid):
		if int(b.id) != bid:
			out.append(int(b.id))
	return out


static func _evac(out: Dictionary, w: SimWorld, fid: int, bid: int, pick: Dictionary) -> void:
	var v := Evac13.page(w, fid, bid)
	var rows: Array = [["No evacuation is running."]]
	var colors := {}
	if not v.is_empty():
		rows = [["Going to", String(v.to_name)], ["Moved so far", str(int(v.moved))], ["Still to move", str(int(v.left))]]
		for text in [String(v.reason), String(v.effect)]:
			if text != "":
				colors[rows.size()] = "red"
				rows.append([text])
	out.left.append(_block("Now", rows, colors))
	var to := int(pick.get("to", -1))
	var n := int(pick.get("count", 0))
	var next: Array = [["One order moves them over the link, a group at a time. You never pick people."]]
	var here := int(People13.page(w, fid, bid).total)
	next.append(["Living here", str(here)])
	next.append(["Would go", "everybody (%d)" % here if n == 0 else str(mini(n, here))])
	if to >= 0:
		var t := People13.page(w, fid, to)
		next.append(["To", "%s  (%d living, %d beds)" % [Network13.bunker_name(w, to), int(t.get("total", 0)), int(t.get("capacity", 0))]])
	else:
		next.append(["To", "no other bunker"])
	out.right.append(_block("Next order", next))


## One build row per civil floor and the clinic: {type, name, gives, cost, seconds, power, crew, why}.
static func build_rows(w: SimWorld, fid: int, e: Dictionary, floor_id: int) -> Array:
	var out: Array = []
	for r in Life13.floors_page(w, fid, int(e.id), floor_id):
		var crew := 0
		for j in C3.room_jobs(String(r.type)):
			crew += int(j[1])
		out.append({"type": r.type, "name": r.name, "gives": r.function, "cost": r.cost, "seconds": ceili(int(r.ticks) * SimWorld.DT),
			"power": int(C3.ROOM_LOADS[r.type][1]), "crew": crew, "why": w.preview_command({"type": "understrike_build_room", "issuer": fid,
				"building_id": int(e.id), "floor_id": floor_id, "room": r.type})})   # the button's own words
	var def: Dictionary = C3.WINGS.clinic
	out.append({"type": "clinic", "name": def.name, "gives": "%s. Serves %d." % [def.function, C3.CLINIC_SERVES], "cost": def.cost,
		"seconds": -1, "power": int(C3.WING_LOADS.clinic[1]), "crew": int(C3.WING_JOBS.clinic[1]), "why": ""})
	return out


static func cost_words(cost: Dictionary) -> String:
	var parts: Array = []
	for k in ["credits", "ore", "timber"]:
		if int(cost.get(k, 0)) > 0:
			parts.append("%d %s" % [int(cost[k]), k])
	return ", ".join(parts)


static func _build_tab(out: Dictionary, w: SimWorld, fid: int, e: Dictionary, pick: Dictionary) -> void:
	var floor_id := int(pick.get("floor_id", -1))
	var list := build_rows(w, fid, e, floor_id)
	var whys := {}
	for r in list:
		if String(r.why) != "":
			whys[String(r.why)] = int(whys.get(String(r.why), 0)) + 1
	var rows: Array = []
	var colors := {}
	for why in whys:
		if int(whys[why]) > 1:
			colors[rows.size()] = "red"
			rows.append(["Not here: " + String(why)])
	for r in list:
		rows.append(["%s: %s" % [r.name, r.gives]])
		colors[rows.size()] = "dim"
		rows.append(["%s%s  ·  power %d  ·  %s" % [cost_words(r.cost), "  ·  %d s" % int(r.seconds) if int(r.seconds) >= 0 else "  ·  4 x 3 wing",
			int(r.power), "%d workers" % int(r.crew) if int(r.crew) > 0 else "no workers"]])
		if String(r.why) != "" and int(whys[String(r.why)]) == 1:
			colors[rows.size()] = "red"
			rows.append(["Not here: " + String(r.why)])
	out.left.append(_block("Civil floors and the clinic", rows, colors))
	out.title += "  ·  building on B%d" % int(pick.get("floor", 1))
	out.left[0].head += "  (building on B%d)" % int(pick.get("floor", 1))


# ------------------------------------------------------------------ the picks behind the buttons
static func picks(hud, w: SimWorld, e: Dictionary) -> Dictionary:
	var bid := int(e.id)
	var fid: int = hud._pf()
	var floors: Array = e.get("understrike_floors", [])
	var index: int = hud._us_index(floors)
	var out := {"floor": index + 1, "floor_id": int(floors[index].id) if index >= 0 else -1}
	var targets := evac_targets(w, fid, bid)
	var to := int(hud.get_meta("civ13_to", -1))
	out.to = to if targets.has(to) else (int(targets[0]) if not targets.is_empty() else -1)
	out.count = int(hud.get_meta("civ13_count", 0))
	var people := adults(w, fid, bid)
	var res := int(hud.get_meta("civ13_resident", -1))
	out.resident = res if people.has(res) else (int(people[0]) if not people.is_empty() else -1)
	var jobs := job_choices(w, fid, bid)
	var job := String(hud.get_meta("civ13_job", ""))
	out.job = job if jobs.has(job) else String(jobs[0])
	out.scope = String(hud.get_meta("civ13_scope", "bunker"))
	return out


# ------------------------------------------------------------------ the card
static func open(hud, tab: String) -> void:
	hud.set_meta("civ13_tab", tab)
	hud.bunker.set_page(hud, PAGE)


static func _pick(hud, meta: String, value) -> void:
	hud.set_meta(meta, value)
	FreightPage13._refresh(hud)


## The floor card's two ways in (hud.gd _build_bunker_card): the page, and the civil floors on an unfitted floor.
static func add_floor_buttons(hud, e: Dictionary) -> void:
	var w: SimWorld = hud._world()
	if not plays(w, hud._pf(), e):
		return
	FreightPage13._btn(hud, "Residents", "I", "I", "The civilian bunker's page: residents, supplies, jobs, policies, evacuation.",
		func(): open(hud, "residents"))
	var floors: Array = e.get("understrike_floors", [])
	if not floors.is_empty() and not (floors[hud._us_index(floors)] as Dictionary).has("room"):
		FreightPage13._btn(hud, "Civil Floors", "O", "O", "Life support, water, medicine, hydroponics, homes, commons and the clinic.",
			func(): open(hud, "build"))


static func build(hud, e: Dictionary) -> void:
	var w: SimWorld = hud._world()
	if not plays(w, hud._pf(), e):
		hud.bunker.page = "floor"
		return
	var tab := tab_of(hud)
	var bid := int(e.id)
	var fid: int = hud._pf()
	var pick := picks(hud, w, e)
	hud._card_title.text = "%s  ·  %s" % [Network13.bunker_name(w, bid), "CIVILIAN BUNKER" if Gov13.civilian(w, e) else "BUNKER RESIDENTS"]
	for t in TABS:
		var id := String(t[0])
		var b := FreightPage13._btn(hud, String(t[1]), String(t[2]), String(t[2]), "Show the %s page." % String(t[1]).to_lower(),
			func(): _pick(hud, "civ13_tab", id))
		b.toggle_mode = true
		b.button_pressed = id == tab
	if Life13.record(w, bid).is_empty():
		pass
	elif tab == "residents":
		var civ := Gov13.civilian(w, e)
		FreightPage13._btn(hud, "Set Military" if civ else "Set Civilian", "A", "A",
			("Train soldiers here again." if civ else "%s %s" % [C3.CIVILIAN_GIVES, C3.CIVILIAN_COSTS]), func(): pass,
			{"type": "civil13_set", "bunker_id": bid, "on": not civ})
	elif tab == "jobs":
		_job_buttons(hud, w, e, pick)
	elif tab == "policies":
		_policy_buttons(hud, w, e, pick)
	elif tab == "evac":
		_evac_buttons(hud, w, e, pick)
	elif tab == "build":
		_build_buttons(hud, w, e, pick)
	var ids: Array = Network13.bunker_list(w, fid).map(func(b): return int(b.id))
	var why := "" if ids.size() > 1 else "You have no other bunker."
	FreightPage13._btn(hud, "Next Bunker", "N", "N", "This page for your next bunker.", func():
		var sw = hud._bunker_switch()
		if sw != null:
			sw.enter(ids[(ids.find(bid) + 1) % ids.size()])
			open(hud, tab), {}, why)
	FreightPage13._btn(hud, "Back", "I", "I", "Floor controls.", func(): hud.bunker.set_page(hud, "floor"))


static func _job_buttons(hud, w: SimWorld, e: Dictionary, pick: Dictionary) -> void:
	var bid := int(e.id)
	var fid: int = hud._pf()
	var people := adults(w, fid, bid)
	var res := int(pick.resident)
	var none := "" if res >= 0 else "No adult lives here."
	var who := People13.resident(w, fid, bid, res)
	FreightPage13._btn(hud, String(who.get("name", "Resident")), "A", "A", "Which resident you are changing. Press for the next one.",
		func(): _pick(hud, "civ13_resident", people[(people.find(res) + 1) % people.size()]), {}, none)
	var jobs := job_choices(w, fid, bid)
	var job := String(pick.job)
	FreightPage13._btn(hud, "Job: " + job_words(job), "S", "S", "The job to give. Press for the next one.",
		func(): _pick(hud, "civ13_job", jobs[(jobs.find(job) + 1) % jobs.size()]), {}, none)
	var base := {"type": "civil13_job", "bunker_id": bid, "resident_id": res}
	FreightPage13._btn(hud, "Give Job", "D", "D", "%s works as %s until you give them back." % [who.get("name", "The resident"), job_words(job)],
		func(): FreightPage13._refresh(hud), base.merged({"job": job}), none)
	var by_hand: bool = (Life13.services(w, fid, bid).get("manual", {}) as Dictionary).has(res)
	FreightPage13._btn(hud, "Auto Again", "F", "F", "Let the bunker choose this resident's job again.",
		func(): FreightPage13._refresh(hud), base.merged({"job": ""}), "" if by_hand else "The bunker already chooses this resident's job.")


static func _policy_buttons(hud, w: SimWorld, e: Dictionary, pick: Dictionary) -> void:
	var bid := int(e.id)
	var scope := String(pick.scope)
	var network := scope == "network"
	FreightPage13._btn(hud, "For: All Bunkers" if network else "For: This Bunker", "Z", "Z",
		"Whether the next policy order is for this bunker only or for all your bunkers. A bunker's own setting wins.",
		func(): _pick(hud, "civ13_scope", "bunker" if network else "network"))
	var g := Gov13.page(w, hud._pf(), bid)
	var k := 0
	var own: Array = []
	for row in g.policies:
		if row.from == "bunker":
			own.append(String(row.policy))
		var now := String(row.network_value) if network else String(row.value)
		for o in row.options:
			if o.value == now or k >= ORDER_KEYS.size():
				continue
			var tip := "%s: %s.\nGives: %s\nCosts: %s\nFor: %s." % [row.name, o.name, o.gives, o.costs,
				"all your bunkers" if network else "this bunker"]
			FreightPage13._btn(hud, POLICY_TITLES.get("%s:%s" % [row.policy, o.value], "%s: %s" % [row.name, o.name]), ORDER_KEYS[k], ORDER_KEYS[k], tip,
				func(): FreightPage13._refresh(hud), {"type": "gov13_set", "scope": scope, "bunker_id": bid, "policy": row.policy, "value": o.value})
			k += 1
	var first := String(own[0]) if not own.is_empty() else "rations"
	FreightPage13._btn(hud, "Follow All", "X", "X", "Drop this bunker's own %s setting and follow the setting for all bunkers. One setting a press." % first,
		func(): FreightPage13._refresh(hud), {"type": "gov13_set", "scope": "bunker", "bunker_id": bid, "policy": first, "value": ""},
		"" if not own.is_empty() else "This bunker has no setting of its own.")


const POLICY_TITLES := {"rations:normal": "Normal Rations", "rations:short": "Short Rations", "rations:generous": "Big Rations",
	"shifts:normal": "Normal Shifts", "shifts:long": "Long Shifts", "supply:share": "Share Stores", "supply:hold": "Hold Stores",
	"refuge:open": "Take Refugees", "refuge:closed": "No Refugees"}


static func _evac_buttons(hud, w: SimWorld, e: Dictionary, pick: Dictionary) -> void:
	var bid := int(e.id)
	var targets := evac_targets(w, hud._pf(), bid)
	var to := int(pick.to)
	var none := "" if to >= 0 else "You have no other bunker."
	FreightPage13._btn(hud, "To: " + (Network13.bunker_name(w, to) if to >= 0 else "none"), "A", "A", "Where the residents go. Press to change.",
		func(): _pick(hud, "civ13_to", targets[(targets.find(to) + 1) % targets.size()]), {}, none)
	var n := int(pick.count)
	FreightPage13._btn(hud, "Send: All" if n == 0 else "Send: %d" % n, "S", "S", "How many residents to move. Press to change.",
		func(): _pick(hud, "civ13_count", COUNTS[(COUNTS.find(n) + 1) % COUNTS.size()]))
	FreightPage13._btn(hud, "Evacuate", "D", "D", "Move them over the link, a group at a time.", func(): FreightPage13._refresh(hud),
		{"type": "evac13_start", "from": bid, "to": to, "count": "all" if n == 0 else n}, none)
	FreightPage13._btn(hud, "Stop Moving", "F", "F", "Stop the evacuation. Those who left stay where they went.",
		func(): FreightPage13._refresh(hud), {"type": "evac13_stop", "from": bid})


static func _build_buttons(hud, w: SimWorld, e: Dictionary, pick: Dictionary) -> void:
	var bid := int(e.id)
	var k := 0
	for r in build_rows(w, hud._pf(), e, int(pick.floor_id)):
		var type := String(r.type)
		var tip := "%s\n%s\nCost: %s\nPower: %d   Workers: %d" % [r.name, r.gives, cost_words(r.cost), int(r.power), int(r.crew)]
		if type == "clinic":
			FreightPage13._btn(hud, "Clinic Wing", ORDER_KEYS[k], ORDER_KEYS[k], tip + "\nThen drag it behind a back wall of this floor.", func():
				hud.bunker.set_page(hud, "dig")
				hud.bunker.begin_plan(hud, "wing", "clinic"))
		else:
			var short: String = {"life_support": "Life Support", "residential": "Homes", "medicine_lab": "Medicine Lab"}.get(type, String(r.name))
			FreightPage13._btn(hud, short, ORDER_KEYS[k], ORDER_KEYS[k], tip, func(): hud.bunker.set_page(hud, "floor"),
				{"type": "understrike_build_room", "building_id": bid, "floor_id": int(pick.floor_id), "room": type})
		k += 1


## The card signature of this page: rebuild when a tab, a pick or a button's words change.
static func sig(hud, w: SimWorld, e: Dictionary) -> String:
	if not plays(w, hud._pf(), e):
		return ""
	var pick := picks(hud, w, e)
	var bid := int(e.id)
	var rec := Life13.record(w, bid)
	var parts: Array = [tab_of(hud), str(pick), str(bid), str(rec.is_empty()), str(rec.get("civilian", false)), str(rec.get("manual", {})),
		str(w.sys_state.get(Gov13.KEY, {})), str(hud.get_meta("civ13_inspect", [])), str(Evac13.running(w, bid).is_empty()), str(Network13.bunker_list(w, hud._pf()).size())]
	return "|".join(parts)


# ------------------------------------------------------------------ the page panel
## A store, health or morale bar; `mark` >= 0 draws where the value is heading.
class Bar extends Control:
	var value := 0
	var most := 100
	var mark := -1
	var fill := Color.WHITE

	func _draw() -> void:
		var r := Rect2(0.0, floorf((size.y - 9.0) / 2.0), size.x, 9.0)
		draw_rect(r, Color(0.14, 0.16, 0.15))
		draw_rect(Rect2(r.position, Vector2(floorf(r.size.x * clampf(float(value) / maxi(1, most), 0.0, 1.0)), r.size.y)), fill)
		draw_rect(r, Color(0.45, 0.38, 0.2), false, 1.0)
		if mark >= 0:
			var x := floorf(r.size.x * clampf(float(mark) / maxi(1, most), 0.0, 1.0))
			draw_rect(Rect2(clampf(x - 1.0, 0.0, r.size.x - 3.0), r.position.y - 3.0, 3.0, r.size.y + 6.0), Color(0.95, 0.95, 0.9))


static func panel(hud) -> Control:
	return hud.layer.root.get_node_or_null(PANEL) as Control


static func hide(hud) -> void:
	var p := panel(hud)
	if p != null:
		p.visible = false


## Called from bunker_hud.enforce each refresh: show, place and fill the page, or hide it.
static func sync(hud) -> void:
	var w: SimWorld = hud._world()
	var e: Dictionary = hud.bunker.entrance()
	if not hud.bunker.active or e.is_empty() or not plays(w, hud._pf(), e):
		hide(hud)
		return
	_listen(hud)
	if hud.bunker.page != PAGE:
		hide(hud)
		return
	var p := panel(hud)
	if p == null:
		p = _make_panel(hud)
	var d := data(w, hud._pf(), e, tab_of(hud), picks(hud, w, e))
	if int(p.get_meta("hash", 0)) != hash(d):
		p.set_meta("hash", hash(d))
		_fill(hud, p, d)
	_place(hud, p)
	p.visible = true


## At the right edge under the view hints, only as tall as its text; a short screen starts it higher and scrolls.
static func _place(hud, p: Control) -> void:
	var cs: Vector2 = hud.layer.canvas_size()
	var min_size := (p.get_node("Scroll/Body") as Control).get_combined_minimum_size()
	var need := min_size.y + 18.0
	var width := maxf(PANEL_W, min_size.x + 18.0)   # never cut a line at the right edge
	var bottom: float = cs.y - hud.BOTTOM_H - 6.0
	var top: float = hud.TOP_H + 52.0   # under the view hints
	if need > bottom - top:
		top = hud.TOP_H + 4.0
	p.size = Vector2(width, minf(need, bottom - top))
	p.position = Vector2(cs.x - p.size.x - 8.0, top)


static func _make_panel(hud) -> Control:
	var p := PanelContainer.new()
	p.name = PANEL
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.055, 0.065, 0.06)
	box.border_color = Color(0.45, 0.38, 0.2)
	box.set_border_width_all(1)
	box.set_content_margin_all(8.0)
	p.add_theme_stylebox_override("panel", box)
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(scroll)
	var body := VBoxContainer.new()
	body.name = "Body"
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 4)
	scroll.add_child(body)
	hud.layer.root.add_child(p)
	return p


static func _colors(hud) -> Dictionary:
	return {"red": hud.HT.RED, "amber": hud.HT.YELLOW, "green": hud.HT.GREEN, "dim": Color(0.6, 0.62, 0.58)}


static func _fill(hud, p: Control, d: Dictionary) -> void:
	var body: Control = p.get_node("Scroll/Body")
	for c in body.get_children():
		body.remove_child(c)
		c.queue_free()
	var cols := VBoxContainer.new()
	cols.name = "Columns"
	body.add_child(cols)
	for side in ["left", "right"]:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 3)
		cols.add_child(col)
		var row: HBoxContainer = null
		for block in d[side]:
			if not bool(block.half):
				row = null
				col.add_child(_draw_block(hud, block, PANEL_W - 30.0))
				continue
			if row == null or row.get_child_count() >= 2:
				row = HBoxContainer.new()
				row.add_theme_constant_override("separation", 12)
				col.add_child(row)
			row.add_child(_draw_block(hud, block, (PANEL_W - 42.0) / 2.0))


static func _draw_block(hud, block: Dictionary, width: float) -> Control:
	var out := VBoxContainer.new()
	out.add_theme_constant_override("separation", 0)
	out.custom_minimum_size.x = width
	out.add_child(hud.HT.make_label(String(block.head), hud.HT.YELLOW, TEXT_SIZE))
	var colors := _colors(hud)
	var grid: GridContainer = null
	for i in (block.rows as Array).size():
		var row: Array = block.rows[i]
		var color: Color = colors.get(String((block.colors as Dictionary).get(i, "")), hud.HT.TEXT)
		if (block.bars as Dictionary).has(i):
			grid = null
			out.add_child(_bar_row(hud, row, color, block.bars[i], String((block.icons as Dictionary).get(i, ""))))
			continue
		if row.size() == 1:   # a sentence: its own line, wrapped to the block
			grid = null
			var words := String(row[0]).lstrip(" ")
			var l: Label = hud.HT.make_label(words, color, TEXT_SIZE)
			if words.length() < String(row[0]).length():   # an indented line keeps its indent where it wraps (review R3-3)
				var deep := StyleBoxEmpty.new()
				deep.content_margin_left = SPACE_W * (String(row[0]).length() - words.length())
				l.add_theme_stylebox_override("normal", deep)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = width
			out.add_child(l)
			continue
		if grid == null or grid.columns != row.size():
			grid = GridContainer.new()
			grid.columns = row.size()
			grid.add_theme_constant_override("h_separation", 10)
			grid.add_theme_constant_override("v_separation", -3)
			out.add_child(grid)
		for cell in row:
			grid.add_child(hud.HT.make_label(String(cell), color, TEXT_SIZE))
	return out


static func _bar_row(hud, row: Array, color: Color, b: Array, icon: String) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	var mark := TextureRect.new()
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mark.custom_minimum_size = Vector2(16, 16)
	if icon != "":
		mark.texture = load("res://presentation/art/art_catalog.gd").icon(icon)
	h.add_child(mark)
	var name: Label = hud.HT.make_label(String(row[0]), color, TEXT_SIZE)
	name.custom_minimum_size.x = 62.0
	h.add_child(name)
	var bar: Control = Bar.new() if int(b[1]) > 0 else Control.new()
	if bar is Bar:
		bar.value = int(b[0])
		bar.most = int(b[1])
		bar.mark = int(b[2])
		bar.fill = hud.HT.RED if color == hud.HT.RED else (hud.HT.YELLOW if int(b[0]) * 4 < int(b[1]) else hud.HT.GREEN)
	bar.custom_minimum_size = Vector2(100, 16)
	h.add_child(bar)
	h.add_child(hud.HT.make_label(String(row[1]), color, TEXT_SIZE))
	return h


# ------------------------------------------------------------------ the resident card (POP-02)
## The view's side of the shape (CONTRACTS_S3.md): floor_view.residents_drawn() -> [{id, rect}], rect in viewport px like a
## mouse event, listed back to front. -1 when nobody is under the point.
static func pick_resident(drawn: Array, at: Vector2) -> int:
	for i in range(drawn.size() - 1, -1, -1):
		if (drawn[i].rect as Rect2).has_point(at):
			return int(drawn[i].id)
	return -1


## Sits under the floor view, so it hears a click before the view does.
class Click extends Node:
	var on_click: Callable

	func _unhandled_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and on_click.call(event.position):
			get_viewport().set_input_as_handled()


static func _listen(hud) -> void:
	var fv = hud.bunker.floor_view()
	if fv is Node and fv.has_method("residents_drawn") and not fv.has_node("Click13"):
		var n := Click.new()
		n.name = "Click13"
		n.on_click = func(at: Vector2): return click(hud, at)
		fv.add_child(n)


## A left click on the floor: true when it opened a resident's card. A unit under the mouse, a plan or an armed order win;
## a click elsewhere closes the card.
static func click(hud, at: Vector2) -> bool:
	var w: SimWorld = hud._world()
	var e: Dictionary = hud.bunker.entrance()
	var fv = hud.bunker.floor_view()
	if w == null or e.is_empty() or fv == null or not hud.bunker.active or not plays(w, hud._pf(), e) or not fv.has_method("residents_drawn"):
		return false
	if fv is CanvasItem and not fv.visible:
		return false
	if not (fv.plan_mode as Dictionary).is_empty() or fv.get("attack_armed") == true or int(fv.get("hover_id") if fv.get("hover_id") != null else -1) >= 0:
		return false
	var id := pick_resident(fv.residents_drawn(), at)
	var was: Array = hud.get_meta("civ13_inspect", [])
	if id < 0 and was.is_empty():
		return false
	hud.set_meta("civ13_inspect", [] if id < 0 else [int(e.id), int(hud.bunker.current_floor().get("id", -1)), id])
	FreightPage13._refresh(hud)
	return id >= 0


static func _floor_number(e: Dictionary, floor_id: int) -> int:
	var floors: Array = e.get("understrike_floors", [])
	for i in floors.size():
		if int(floors[i].id) == floor_id:
			return i + 1
	return -1


## {name, lines} of one resident seen on a floor, read only; {} for another side or a number nobody has.
static func resident_card(w: SimWorld, fid: int, e: Dictionary, floor_id: int, id: int) -> Dictionary:
	if not plays(w, fid, e):
		return {}
	var bid := int(e.id)
	var seen: Dictionary = {}
	for row in Day13.floor_view(w, fid, bid, floor_id).get("residents", []):
		if int(row.id) == id:
			seen = row
	var r := seen if not seen.is_empty() else People13.resident(w, fid, bid, id)
	if r.is_empty():
		return {}
	var doing := "Now: not on this floor any more"
	if not seen.is_empty():
		doing = "Now: %s" % DOING.get(String(seen.activity), seen.activity)
	var home := _floor_number(e, int(r.get("home", r.get("floor_id", -1))))
	if home < 0:
		home = int(People13.resident(w, fid, bid, id).get("floor", -1))
	return {"name": String(r.name), "lines": ["%s  ·  %s" % [String(r.band).capitalize(), job_words(String(r.job))],
		"Home: %s" % ("B%d" % home if home > 0 else "another bunker"),
		"Health: %d of 100 (the bunker's average)" % int(People13.page(w, fid, bid).health), doing]}


## The open card, while its resident's floor is on screen: written over the floor's own card.
static func inspect_resident(hud, w: SimWorld, e: Dictionary, floor: Dictionary) -> bool:
	var open_card: Array = hud.get_meta("civ13_inspect", [])
	if open_card.is_empty() or int(open_card[0]) != int(e.id) or int(open_card[1]) != int(floor.id):
		return false
	var card := resident_card(w, hud._pf(), e, int(floor.id), int(open_card[2]))
	if card.is_empty():
		return false
	hud._insp_icon.texture = load("res://presentation/art/art_catalog.gd").icon(icon_id("residential"))
	hud._insp_name.text = String(card.name)
	hud._insp_info.text = "\n".join(card.lines)
	return true


# ------------------------------------------------------------------ the floor card
static func _wing_mods(w: SimWorld, fid: int, e: Dictionary, floor: Dictionary) -> Array:
	return (Life13.page(w, fid, int(e.id)).get("modules", []) as Array).filter(func(m): return int(m.floor_id) == int(floor.id))


## The clinic on a floor of any kind: one line, [] without one.
static func wing_lines(w: SimWorld, e: Dictionary, floor: Dictionary) -> Array:
	var out: Array = []
	var fid := int(e.get("owner", -1))
	if not plays(w, fid, e):
		return out
	for m in _wing_mods(w, fid, e, floor):
		if m.type == "clinic":
			out.append("Clinic: %s  ·  %s" % [clinic_words(w, e, m), medic_words(w, e, m)])   # B-355
	return out


# ------------------------------------------------------------------ the clinic's own card (B-355, B-356)
const IDLE := ["fit", "damaged", "off", "no_power"]   # a module that stands still counts no posts as filled


## The clinic's state as the card says it: an empty medicine store is said too (the picture shows its sign).
static func clinic_words(w: SimWorld, e: Dictionary, m: Dictionary) -> String:
	var s := String(m.state)
	if s == "no_crew":
		return "no medics"
	if s != "run":
		return state_words(m)
	var out := "short of medics" if int(m.filled) < int(m.crew) else "working"
	return out + (", no medicine" if Life13.level(w, e, "medicine") <= 0 else "")


## The medics of one clinic: at work, standing by while it stands still, or missing. A clinic that stands still takes none from another, so
## the ones "here" are those no working clinic has.
static func medic_words(w: SimWorld, e: Dictionary, m: Dictionary) -> String:
	for f in e.get("understrike_floors", []):
		if int(f.id) == int(m.floor_id) and not Life13.U.sector_operational(f):
			return "medics stood down"   # the sim gives them other work until the floor is restored
	var there := int(m.filled)
	var idle: bool = String(m.state) in IDLE
	if idle:
		var fid := int(e.get("owner", -1))
		var taken := 0
		for row in Life13.page(w, fid, int(e.id)).get("modules", []):
			for p in row.posts:
				if String(p.job) == "medic":
					taken += int(p.filled)
		var all: int = (People13.record(w, int(e.id)).get("cohorts", {}).get(Life13.Xeno.cohort("adult", "medic"), []) as Array).size()
		there = clampi(all - taken, 0, int(m.crew))
	var n := int(m.crew) - there
	var out := "medics %d of %d%s" % [there, int(m.crew), " standing by" if idle and there > 0 else ""]
	return out + ("  ·  missing Medic" + (" x%d" % n if n > 1 else "") if n > 0 else "")


## The module row of one finished clinic wing (rows of a floor are in the order of its works); {} while it is dug or fitted out.
static func clinic_row(w: SimWorld, e: Dictionary, floor: Dictionary, work: Dictionary) -> Dictionary:
	var done: Array = (floor.get("works", []) as Array).filter(func(k): return String(k.get("template", "")) == "clinic" and String(k.get("state", "")) == "done")
	var rows: Array = _wing_mods(w, int(e.get("owner", -1)), e, floor).filter(func(m): return m.type == "clinic")
	for i in mini(done.size(), rows.size()):
		if int(done[i].id) == int(work.id):
			return rows[i]
	return {}


## The clinic wing picked on the floor screen, {} without one (no click on it, or units are selected).
static func picked_clinic(bunker) -> Dictionary:
	var fv = bunker.floor_view()
	if fv == null or not fv.selected_units().is_empty():
		return {}
	var id = fv.get("picked_work")
	if id == null or int(id) < 0:
		return {}
	for work in bunker.current_floor().get("works", []):
		if int(work.id) == int(id) and String(work.get("template", "")) == "clinic":
			return work
	return {}


static func clinic_sig(bunker) -> String:
	var work := picked_clinic(bunker)
	if work.is_empty():
		return ""
	var floor: Dictionary = bunker.current_floor()
	return "|clinic%d|%s|%s|%s|%s|%s" % [int(work.id), String(work.state), str(work.get("enabled", true)), str(floor.has("raid")),
		str(floor.has("occupied_by")), str(int(floor.get("repair_ticks", 0)) > 0)]


## The inspector's lines for a picked clinic.
static func clinic_lines(w: SimWorld, e: Dictionary, floor: Dictionary, work: Dictionary) -> Array:
	var rec := Life13.record(w, int(e.id))
	var room: int = Life13.Stock13.capacity(w, e, "medicine")   # 0 while the only clinic is still being built
	var store := "Medicine in store %d%s" % [Life13.level(w, e, "medicine"), " of %d" % room if room > 0 else ""]
	var ill := "Sick in this bunker %d  ·  in treatment %d" % [int(rec.get("sick", 0)), int(rec.get("treated", 0))]
	var m := clinic_row(w, e, floor, work)
	if m.is_empty():
		var how := "being fitted out" if String(work.state) == "fitting" else ("stopped at a fault" if String(work.state) == "fault" else
			"being dug %d%%" % int(100.0 * float(work.done) / maxi(1, (work.cells as Array).size())))
		return ["Clinic: " + how, ill, store, "It treats no one until it is finished."]
	var out: Array = ["Clinic: %s  ·  %s" % [clinic_words(w, e, m), medic_words(w, e, m)], ill, store]
	if not Life13._working(m):
		out.append("This clinic is not helping anyone now.")
	elif Life13.level(w, e, "medicine") <= 0:
		out.append("No new patient can be treated until medicine comes in.")
	else:
		out.append("Patients in treatment recover twice as fast.")
	return out


static func inspect_clinic(hud, w: SimWorld, e: Dictionary, floor: Dictionary) -> bool:
	var work := picked_clinic(hud.bunker)
	if work.is_empty() or not plays(w, int(e.get("owner", -1)), e):
		return false
	hud._insp_icon.texture = ArtCatalog.icon(icon_id("clinic"))
	hud._insp_name.text = "B%d  ·  Clinic" % (hud.bunker.floor_index() + 1)
	hud._insp_hp.visible = false
	hud._insp_info.text = "\n".join(clinic_lines(w, e, floor, work))
	return true


## The picked clinic's orders: switch off and on, clear, repair, and the residents' page. False when no clinic is picked.
static func build_clinic(hud, e: Dictionary) -> bool:
	var w: SimWorld = hud._world()
	var work := picked_clinic(hud.bunker)
	if work.is_empty() or not plays(w, hud._pf(), e):
		return false
	var floor: Dictionary = hud.bunker.current_floor()
	var base := {"building_id": int(e.id), "floor_id": int(floor.id)}
	var at := base.merged({"work_id": int(work.id)})
	var done := String(work.state) == "done"
	var again := func(): FreightPage13._refresh(hud)
	hud._card_title.text = "B%d  ·  CLINIC" % (hud.bunker.floor_index() + 1)
	var on := bool(work.get("enabled", true))
	FreightPage13._btn(hud, "Switch Off" if on else "Switch On", "O", "O", "Shut the clinic: no power drawn, the medics stand down." if on
		else "Open the clinic again.", again, at.merged({"type": "understrike_toggle_utility"}))
	FreightPage13._btn(hud, "Clear Clinic", "X", "X", "Fill the clinic in for half its price back." if done else "Stop the work and take the plan back.",
		again, at.merged({"type": "network13_fill_work"} if done else {"type": "understrike_work_decision", "choice": "cancel"}))
	var repair := {}
	var why := ""
	if floor.has("raid") or floor.has("occupied_by"):
		repair = base.merged({"type": "understrike_secure_sector"})
	elif int(floor.get("repair_ticks", 0)) > 0:
		why = "Crews are already restoring this floor: %d s left." % ceili(int(floor.repair_ticks) * SimWorld.DT)
	else:
		why = "The clinic is not damaged."
	FreightPage13._btn(hud, "Repair", "F", "F", "Infantry retake the floor, then crews restore the clinic.", again, repair, why)
	FreightPage13._btn(hud, "Residents", "I", "I", "The sick, the medics and the medicine of this bunker.", func(): open(hud, "residents"))
	return true


## The lines of a civil floor's card: state, crew, what is missing, store. [] for any other floor.
static func floor_lines(w: SimWorld, e: Dictionary, floor: Dictionary) -> Array:
	var out: Array = []
	var fid := int(e.get("owner", -1))
	var type := Life13.floor_type(floor)
	if type == "" or not plays(w, fid, e):
		return out
	var bid := int(e.id)
	var p := Life13.page(w, fid, bid)
	if p.is_empty():
		return ["State: waiting for the first residents"]
	var m: Dictionary = {}
	for row in _wing_mods(w, fid, e, floor):
		if row.type == type:
			m = row
	var state := state_words(m) if not m.is_empty() else "-"
	if not bool(floor.room.get("enabled", true)):
		state = "switched off"
	elif int(floor.room.get("remaining_ticks", 0)) > 0:
		state = "being built (%s)" % Life13.stage(floor.room).replace("dig", "digging").replace("fit", "fitting out")
	out.append("State: " + state)
	if not m.is_empty() and int(m.crew) > 0:
		out.append("Workers %d of %d" % [int(m.filled), int(m.crew)])
		var missing := _missing(m)
		if missing != "" and not String(m.state) in ["fit", "damaged", "no_power", "off"]:
			out.append("Missing: " + missing)
	var by := {}
	for s in p.supplies:
		by[s.supply] = s
	match type:
		"life_support":
			out.append("Air %d / %d  ·  Heat %d / %d" % [int(by.air.reserve), int(by.air.capacity), int(by.heat.reserve), int(by.heat.capacity)])
		"water_plant":
			out.append("Water stored %d / %d" % [int(by.water.reserve), int(by.water.capacity)])
		"medicine_lab":
			out.append("Medicine stored %d / %d  ·  water %d" % [int(by.medicine.reserve), int(by.medicine.capacity), int(by.water.reserve)])
		"hydroponics":
			out.append("Food stored %d (whole side)  ·  water %d" % [int(by.food.reserve), int(by.water.reserve)])
		"residential":
			for f in People13.page(w, fid, bid).floors:
				if int(f.floor_id) == int(floor.id):
					out.append("%d residents live here  ·  %d bunks" % [int(f.residents), C3.BEDS_RESIDENTIAL])
		"commons":
			out.append("Serves %d residents now" % int(Life13.services(w, fid, bid).canteen_serves))
	out.append_array(wing_lines(w, e, floor))
	return out


## bunker_hud.inspect: a civil floor's own card. False for every other floor.
static func inspect_floor(hud, w: SimWorld, e: Dictionary, floor: Dictionary) -> bool:
	if inspect_resident(hud, w, e, floor):
		return true
	var lines := floor_lines(w, e, floor)
	if lines.is_empty():
		return false
	hud._insp_icon.texture = load("res://presentation/art/art_catalog.gd").icon(icon_id(Life13.floor_type(floor)))
	hud._insp_info.text = "\n".join(lines)
	return true


## The Switch Off button of a civil floor (hud.gd module action): its words; a refusal keeps the sim's own reason.
static func switch_words(btn: Button, room: Dictionary, reason: String) -> String:
	btn.text = "Switch Off" if bool(room.get("enabled", true)) else "Switch On"
	return reason


# ------------------------------------------------------------------ alerts
static func alert_key(ev: Dictionary) -> String:
	return "supply13:%d:%s" % [int(ev.bunker_id), String(ev.cause)]


static func alert_text(ev: Dictionary) -> String:
	return "%s: %s. %s Next: %s (click to view)" % [ev.name, ev.what, ev.why, ev.next_step]


## hud._on_events: the sim's supply13 (one line per bunker and cause, gone when it clears) and the end of an evacuation.
static func on_event(hud, w: SimWorld, ev: Dictionary) -> void:
	if int(ev.get("owner", -1)) != hud._pf():
		return
	if String(ev.type) == "Evac13":
		var words: String = {"done": "Evacuation done: %d residents moved to %s.", "lost": "Evacuation ended: a bunker was lost. %d residents had moved to %s."}.get(
			String(ev.state), "")
		if words != "":
			hud._push_alert(words % [int(ev.moved), Network13.bunker_name(w, int(ev.to_bunker))], hud.HT.GREEN if ev.state == "done" else hud.HT.RED,
				null, "evac13:%d" % int(ev.building_id))
		return
	var key := alert_key(ev)
	if bool(ev.cleared):
		hud._alerts = hud._alerts.filter(func(a): return String(a.get("key", "")) != key)
		return
	hud._push_alert(alert_text(ev), hud.HT.RED, null, key)


## hud._update_alerts: a shortage line can be clicked; every other line lets the mouse through as before.
static func wire_alert(hud, label: Label, a: Dictionary) -> void:
	var key := String(a.get("key", ""))
	var mine := key.begins_with("supply13:")
	label.set_meta("civ13_key", key if mine else "")
	if mine:
		label.mouse_filter = Control.MOUSE_FILTER_STOP
		label.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	elif label.has_meta("civ13_wired"):
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if mine and not label.has_meta("civ13_wired"):
		label.set_meta("civ13_wired", true)
		label.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				follow(hud, String(label.get_meta("civ13_key", ""))))


## Where a shortage line leads: {bunker, floor_id (>= 0: that floor) , tab}. The floor that makes the good that is short
## comes first; then a floor in that trouble; then the page that can put it right.
static func target(w: SimWorld, fid: int, key: String) -> Dictionary:
	if not key.begins_with("supply13:"):
		return {}
	var bid := int(key.get_slice(":", 1))
	var cause := key.get_slice(":", 2)
	var e: Dictionary = w.entities.get(bid, {})
	if not plays(w, fid, e):
		return {}
	if not cause in ["evac_cut", "crowded", "no_floor"]:
		var mods: Array = Life13.page(w, fid, bid).get("modules", [])
		var sick := func(m): return String(m.state) == cause or (cause == "no_crew" and int(m.filled) < int(m.crew) and String(m.state) == "run")
		for a in Supply13.page(w, fid, bid):
			if String(a.cause) != cause:
				continue
			for s in a.supplies:
				var makers := mods.filter(func(m): return String(m.type) == String(Life13.MAKER.get(String(s), "")))
				var bad := makers.filter(sick)
				if not makers.is_empty():
					return {"bunker": bid, "floor_id": int((bad if not bad.is_empty() else makers)[0].floor_id), "tab": ""}
		if cause in ["damaged", "no_power", "no_crew", "off"]:
			for m in mods:
				if sick.call(m):
					return {"bunker": bid, "floor_id": int(m.floor_id), "tab": ""}
	var tab: String = {"no_floor": "build", "crowded": "build", "evac_cut": "evac", "no_crew": "jobs"}.get(cause, "supplies")
	return {"bunker": bid, "floor_id": -1, "tab": tab}


static func follow(hud, key: String) -> void:
	var w: SimWorld = hud._world()
	var sw = hud._bunker_switch()
	if w == null or sw == null:
		return
	var t := target(w, hud._pf(), key)
	if t.is_empty():
		return
	if int(t.floor_id) >= 0:
		sw.jump_to(int(t.bunker), int(t.floor_id))
		hud.bunker.set_page(hud, "floor")
		return
	sw.enter(int(t.bunker))
	if String(t.tab) == "build":   # the first floor with nothing on it
		var floors: Array = w.entities[int(t.bunker)].understrike_floors
		for f in floors:
			if not f.has("room"):
				sw.jump_to(int(t.bunker), int(f.id))
				break
	open(hud, String(t.tab))
