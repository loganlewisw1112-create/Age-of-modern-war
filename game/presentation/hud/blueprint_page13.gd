extends RefCounted
## G13 slice 7 TPL-01: Copy Blueprint and Use Blueprint on the bunker's cards, and the plan page: the blueprints on the left, the parts of the chosen one in the
## middle (state by mark and word, the reason, the price; a click leaves a part out or puts it back), what it all costs on the right, and the orders in the bottom
## card: Build Now, Plan Only, Change, Cancel Plan. What stands there comes from Blueprint13's pure functions; check() is asked only when the choice, the parts
## left out or the bunker itself changed (_key), else every CHECK_AGAIN ticks. Also here: the list panel at the right edge that template_page13.gd and
## reorg_page13.gd share (side_panel). Every call comes from s7_hud13.gd.

const HT = preload("res://presentation/hud/hud_theme.gd")
const FreightPage13 = preload("res://presentation/hud/freight_page13.gd")
const FindsPage13 = preload("res://presentation/hud/finds_page13.gd")
const TemplateView13 = preload("res://presentation/view/template_view13.gd")
const CS7 = preload("res://sim/systems/content13_s7.gd")
const PAGE := "blueprint"
const KEY := "SHIFT+B"       # the bunker card's button; free on every page of slices 2 to 8
const COPY_KEY := "SHIFT+V"
const META := "s7_plan"      # {bunker, bid (null = the running plan), skip [n], from, list, name, typed, seen, key, tick}
const PANEL := "S7Blueprint"
const SHOWN := 8             # rows of a list before More
const CHECK_AGAIN := 100     # ticks after which an unchanged bunker is looked at once more
const SAY_MS := 5000
const FS := 13
const LEFT_W := 206.0
const RIGHT_W := 262.0
const STATE_WORDS := {"ready": "ready", "later": "later", "there": "standing", "no": "not here", "skip": "left out", "now": "being built"}
const STATE_TIPS := {"ready": "can be built now", "later": "waits for something first", "there": "stands already", "no": "cannot be built here", "skip": "left out by you",
	"now": "crews are at it"}
const NOT_SAVED := "Choose one of your own blueprints first."
const NO_CHANGE := "Click a part of the plan first, to leave it out or to put it back."
const AT_WORK := "The crews follow this plan already."
const NOT_AT_WORK := "Nothing is being ordered: the plan is only kept."
const NO_PLAN := "This bunker follows no plan."
const OTHER := "This bunker already follows a plan. Cancel it first."
const STAKE := "The plan has paid for nothing ahead, so no money comes back. Work that has begun goes on."
const WITHDRAWN := {"cut": "You cancelled this work. Build Now orders it again.", "gone": "It was built and then removed. Build Now orders it again."}
const EDGE_W := 392.0        # the side panel


# ---------------------------------------------------------------- the choice
static func state(hud, w: SimWorld, e: Dictionary) -> Dictionary:
	var st: Dictionary = hud.get_meta(META, {})
	var job: Dictionary = SimWorld.Blueprint13.job_of(w, int(e.id))
	if st.is_empty() or int(st.bunker) != int(e.id):
		st = {"bunker": int(e.id), "bid": null if not job.is_empty() else CS7.BUILT_IN.keys()[0], "skip": [], "from": 0, "list": 0, "name": "", "typed": false, "seen": {}, "key": "",
			"tick": 0, "job": ""}
		hud.set_meta(META, st)
	if st.bid == null and job.is_empty():
		st.merge({"bid": st.get("last", CS7.BUILT_IN.keys()[0]), "skip": [], "from": 0, "job": ""}, true)
	if st.bid != null and SimWorld.Blueprint13.blueprint(w, hud._pf(), st.bid).is_empty():
		st.merge({"bid": CS7.BUILT_IN.keys()[0], "skip": [], "from": 0}, true)
	if st.bid == null:
		var left := str(_job_skip(job))
		if String(st.job) != left:   # a new plan, or its parts were changed: the page shows what the plan leaves out
			st.job = left
			st.skip = _job_skip(job)
			st.last = job.bid
	if not bool(st.typed):
		st.name = free_name(w, hud._pf(), e)
	return st


static func _job_skip(job: Dictionary) -> Array:
	return range(1, job.state.size() + 1).filter(func(n): return job.state[n - 1] == "skip")


## "Bunker 1", then "Bunker 1 (2)": the first name no blueprint has yet.
static func free_name(w: SimWorld, fid: int, e: Dictionary) -> String:
	var stem := String(SimWorld.Network13.bunker_name(w, int(e.id))).left(CS7.NAME_MAX - 5).strip_edges()
	var taken: Array = SimWorld.Blueprint13.list(w, fid).map(func(b): return String(b.name).to_lower())
	var out := stem
	for i in range(2, CS7.BLUEPRINTS_MAX + 3):
		if not taken.has(out.to_lower()):
			break
		out = "%s (%d)" % [stem, i]
	return out


static func _put(hud, values: Dictionary) -> void:
	var st: Dictionary = hud.get_meta(META, {})
	st.merge(values, true)
	hud.set_meta(META, st)
	hud.set_meta("s6_sure", "")
	FreightPage13._refresh(hud)


static func pick(hud, bid: Variant) -> void:
	_put(hud, {"bid": bid, "skip": [], "from": 0, "job": ""})


static func toggle(hud, n: int) -> void:
	var skip: Array = (hud.get_meta(META, {}).get("skip", []) as Array).duplicate()
	if skip.has(n):
		skip.erase(n)
	else:
		skip.append(n)
		skip.sort()
	_put(hud, {"skip": skip})


# ---------------------------------------------------------------- the look at the bunker
## What the answer of check() depends on, without asking it: the choice, the bunker's floors and works, what the purse can pay of the parts seen last.
static func _key(w: SimWorld, e: Dictionary, st: Dictionary, job: Dictionary) -> String:
	var out: Array = [int(e.id), st.bid, st.skip, job.get("state", []), job.get("at", 0), job.get("why", ""), w.sys_state.get(SimWorld.Understrike11.JOBS, {}).has(int(e.id)),
		SimWorld.Understrike11.bunker_has_power(w, e)]
	for f in e.get("understrike_floors", []):
		var room: Dictionary = f.get("room", {})
		out.append([room.get("type", ""), int(room.get("remaining_ticks", 0)) > 0, room.get("full13", ""), room.get("up13", {}).get("phase", ""), f.has("raid"), f.has("occupied_by"),
			f.get("next_stratum", ""), f.has("rear_stair"), (f.get("works", []) as Array).map(func(x): return String(x.state))])
	for row in st.seen.get("parts", []):
		if not (row.cost as Dictionary).is_empty():
			out.append(w.can_afford(int(e.owner), row.cost) == "")
	return str(out)


## The page's data: {job, name, rows [check's rows + mark], cost, most, seconds, counts {mark: n}, why (why nothing of it can be ordered)}.
static func look(hud, w: SimWorld, e: Dictionary) -> Dictionary:
	var st := state(hud, w, e)
	var job: Dictionary = SimWorld.Blueprint13.job_of(w, int(e.id))
	var key := _key(w, e, st, job)
	if key == String(st.key) and w.tick - int(st.tick) < CHECK_AGAIN and w.tick >= int(st.tick):
		return st.seen
	var bp: Dictionary = {"name": job.name, "parts": job.parts} if st.bid == null else SimWorld.Blueprint13.blueprint(w, hud._pf(), st.bid)
	var seen: Dictionary = SimWorld.Blueprint13.check(w, e, bp, st.skip)
	hud.set_meta("s7_plan_checks", int(hud.get_meta("s7_plan_checks", 0)) + 1)   # a test counts them
	seen.name = String(bp.name)
	seen.counts = {}
	seen.seconds = 0
	for row in seen.parts:
		var word := String(job.state[int(row.n) - 1]) if st.bid == null else ""
		row.mark = "skip" if row.has("skip") else "now" if row.has("now") else String(row.state)
		if WITHDRAWN.has(word) and row.state in ["ready", "later"] and not row.has("now"):
			row.why = WITHDRAWN[word]
		seen.counts[row.mark] = int(seen.counts.get(row.mark, 0)) + 1
		if row.state in ["ready", "later"]:
			seen.seconds += int(row.seconds)
	seen.why = "" if seen.parts.any(func(r): return r.state in ["ready", "later"]) else SimWorld.Blueprint13.NOTHING
	st.seen = seen
	st.key = _key(w, e, st, job)   # with the prices just seen
	st.tick = w.tick
	return seen


# ---------------------------------------------------------------- words (pure)
static func price(cost: Dictionary, most: Dictionary) -> String:
	if cost.is_empty() and most.is_empty():
		return ""
	return HT.cost_text(cost) + (" to " + HT.cost_text(most) if not most.is_empty() and most != cost else "")


static func count_words(counts: Dictionary) -> String:
	var out: Array = []
	for k in STATE_WORDS:
		if int(counts.get(k, 0)) > 0:
			out.append("%d %s" % [int(counts[k]), STATE_WORDS[k]])
	return ", ".join(out)


static func missing_words(w: SimWorld, fid: int, cost: Dictionary) -> String:
	if w.factions[fid].has("unlimited"):
		return ""
	var out := {}
	for k in cost:
		var short: int = int(cost[k]) - int(w._balance(w.factions[fid], k))
		if short > 0:
			out[k] = short
	return SimWorld.Blueprint13.price_words(out) if not out.is_empty() else ""


## The running plan in one or two lines: what it does and what it waits for.
static func job_lines(job: Dictionary) -> Array:
	if job.is_empty():
		return []
	var done: int = job.state.count("done") + job.state.count("had")
	var todo: int = job.state.size() - job.state.count("skip") - job.state.count("no")
	var out: Array = ["Running plan: %s, %d of %d parts stand." % [job.name, done, todo]]
	if String(job.mode) == "plan":
		out.append("It is only kept: nothing is ordered until you press Build Now.")
	elif String(job.why) != "":
		out.append("It waits at part %d: %s" % [int(job.at), job.why] if int(job.at) > 0 else "It waits: " + String(job.why))
	else:
		out.append("The crews are at part %d." % int(job.at) if int(job.at) > 0 else "The crews are at work.")
	return out


static func short_job(job: Dictionary) -> String:
	if job.is_empty():
		return ""
	return ("kept, " if String(job.mode) == "plan" else "waits, " if String(job.why) != "" else "") + "%d of %d" % [job.state.count("done") + job.state.count("had"),
		job.state.size() - job.state.count("skip") - job.state.count("no")]


# ---------------------------------------------------------------- the card
static func sig(hud, w: SimWorld, e: Dictionary) -> String:
	var seen := look(hud, w, e)
	var st: Dictionary = hud.get_meta(META)
	var job: Dictionary = SimWorld.Blueprint13.job_of(w, int(e.id))
	return "|bp" + str(hash([st.bid, st.skip, st.from, st.list, FindsPage13.sure(hud), hud.layer.canvas_size() if hud.layer != null else 0, SimWorld.Blueprint13.list(w, hud._pf()),
		(seen.parts as Array).map(func(r): return [r.mark, r.why, r.cost]), seen.cost, missing_words(w, hud._pf(), seen.cost) != "", job.get("mode", ""), job.get("why", ""),
		job.get("at", 0), job.get("state", [])]))


static func _btn(hud, title: String, key: String, tip: String, action: Callable, cmd := {}, why := "", sub := "") -> Button:
	return FreightPage13._btn(hud, title, key.replace("SHIFT+", "Sh+"), key, tip, action, cmd, why, "", sub)


## An order whose check is dear: the button knows its reason from the last look; the game is asked when it is pressed.
static func order_btn(hud, title: String, key: String, tip: String, cmd: Dictionary, why: String, sub := "", then := Callable()) -> Button:
	return _btn(hud, title, key, tip, func():
		var reason: String = hud._world().preview_command(cmd.merged({"issuer": hud._pf()}))
		if reason != "":
			_say(hud, reason)
			hud._hint.text = reason
			hud._hint.show()
			return
		hud._issue(cmd.merged({"issuer": hud._pf()}))
		if then.is_valid():
			then.call()
		FreightPage13._refresh(hud), {}, why, sub)


static func build(hud, e: Dictionary) -> void:
	var w: SimWorld = hud._world()
	var id := int(e.id)
	var seen := look(hud, w, e)
	var st: Dictionary = hud.get_meta(META)
	var job: Dictionary = SimWorld.Blueprint13.job_of(w, id)
	var mine: bool = st.bid == null
	hud._card_title.text = "%s  ·  %s  ·  %s" % ["RUNNING PLAN" if mine else "BLUEPRINT", seen.name, SimWorld.Network13.bunker_name(w, id)]
	_build_panel(hud, w, e, st, seen, job)
	var skip: Array = (st.skip as Array).duplicate()
	var changed: bool = mine and skip != _job_skip(job)
	var busy := OTHER if not mine and not job.is_empty() else ""
	var go := {"type": "blueprint13_go", "building_id": id, "blueprint_id": st.bid, "skip": skip, "now": true}
	var change := {"type": "blueprint13_change", "building_id": id, "skip": skip, "now": true}
	var first := func(why: String) -> String: return busy if busy != "" else why if why != "" else String(seen.why)
	order_btn(hud, "Build Now", "S", "The crews build the parts one after the other. Each part is paid for when its work begins. A part you had cancelled is ordered again, at today's price.",
		change if mine else go, first.call(AT_WORK if mine and String(job.mode) == "now" and String(job.why) == "" and not changed else ""), price(seen.cost, seen.most))
	order_btn(hud, "Plan Only", "D", "Keep this plan for the bunker and order nothing yet. A plan at work stops ordering; work that has begun goes on.",
		change.merged({"now": false}, true) if mine else go.merged({"now": false}, true), first.call(NOT_AT_WORK if mine and String(job.mode) == "plan" and not changed else ""), "free")
	order_btn(hud, "Change", "C", "The running plan takes over the parts you left out or put back.", change.merged({"now": String(job.get("mode", "")) == "now"}, true),
		busy if busy != "" else NO_PLAN if not mine else NO_CHANGE if not changed else String(seen.why))
	if mine:
		FindsPage13.confirm_btn(hud, "plan:%d" % id, "Cancel Plan", "X", "This bunker stops following the plan.", {"type": "blueprint13_cancel", "building_id": id}, STAKE)
	else:
		_btn(hud, "Cancel Plan", "X", "This bunker stops following its plan.", func(): pass, {}, NO_PLAN if job.is_empty() else "Choose the running plan in the list first.")
	_btn(hud, "All Parts", "A", "Put every part back that you left out.", func(): _put(hud, {"skip": []}), {}, "" if not skip.is_empty() else "No part is left out.")
	var copy := {"type": "blueprint13_copy", "building_id": id, "name": String(st.name)}
	var cb := _btn(hud, "Copy Bunker", "V", "Save the finished layout of this bunker as a blueprint, under the name in the field. Links, goods, vehicles and people are not copied.",
		func(): _put(hud, {"typed": false}), copy)
	hud.set_meta("s7_plan_copy", [cb, copy])
	if st.bid is int:
		FindsPage13.confirm_btn(hud, "print:%d" % int(st.bid), "Delete", "K", "Take this blueprint off your list.", {"type": "blueprint13_delete", "blueprint_id": st.bid},
			"The blueprint is lost. Bunkers and running plans keep what they have.")
	else:
		_btn(hud, "Delete", "K", "Take one of your blueprints off the list.", func(): pass, {}, "A built-in blueprint cannot be deleted." if st.bid is String else NOT_SAVED)
	_btn(hud, "Back", "L", "The floor's own card.", func(): hud.bunker.set_page(hud, "floor"))


# ---------------------------------------------------------------- the panel
static func panel(hud) -> Control:
	return hud.layer.root.get_node_or_null(PANEL) if hud.layer != null and hud.layer.root != null else null


static func plate(name: String, margin := 7.0) -> PanelContainer:
	var p := PanelContainer.new()
	p.name = name
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.055, 0.065, 0.06)
	box.border_color = Color(0.45, 0.38, 0.2)
	box.set_border_width_all(1)
	box.set_content_margin_all(margin)
	p.add_theme_stylebox_override("panel", box)
	return p


static func text(words: String, color: Color = HT.TEXT, fs := FS, wrap := 0.0) -> Label:
	var l := HT.make_label(words, color, fs)
	if wrap > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = wrap
	else:
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return l


## A flat button without a focus of its own: the next key is the card's.
static func press(words: String, tip: String, on: bool, action: Callable) -> Button:
	var b := Button.new()
	b.text = words
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.toggle_mode = true
	b.button_pressed = on
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.add_theme_font_size_override("font_size", FS)
	b.custom_minimum_size.y = 25.0
	b.pressed.connect(action)
	return b


## One row of a list: mark, words, state and price at the right, the reason beneath. row: {name, mark, words, right, why, tip, on, act}.
## `high`: its height with a reason.
static func list_row(row: Dictionary, high := 29.0) -> Button:
	var b := press("", String(row.get("tip", "")), bool(row.get("on", false)), row.act)
	b.name = String(row.name)
	var why := String(row.get("why", ""))
	b.custom_minimum_size = Vector2(0, high if why != "" else minf(high, 26.0))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 6.0
	h.offset_right = -6.0
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 7)
	b.add_child(h)
	h.add_child(TemplateView13.Mark.new(String(row.mark)))
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", -5 if high < 34.0 else -3)
	h.add_child(v)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(top)
	var col: Color = TemplateView13.COLORS.get(String(row.mark), HT.TEXT)
	var name := text(String(row.words), HT.DIM if String(row.mark) == "skip" else HT.TEXT, FS)
	name.name = "Words"
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name)
	if String(row.get("right", "")) != "":
		var r: Label = HT.make_label(String(row.right), col, FS - 1)
		r.name = "Right"
		top.add_child(r)
	if why != "":
		var l := text(why, col, FS - (2 if high < 34.0 else 1))
		l.name = "Why"
		v.add_child(l)
	return b


## Which rows of a long list are shown: [first, pages, page].
static func page_of(from: int, n: int) -> Array:
	var pages := maxi(1, ceili(n / float(SHOWN)))
	var page := clampi(from / SHOWN, 0, pages - 1)
	return [page * SHOWN, pages, page]


static func _head(line: String, from: int, n: int, turn: Callable, name: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	var l := text(line, HT.YELLOW)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	var at := page_of(from, n)
	if int(at[1]) > 1:
		var b := press("More %d/%d" % [int(at[2]) + 1, int(at[1])], "The next rows.", false, func(): turn.call((int(at[0]) + SHOWN) if int(at[2]) + 1 < int(at[1]) else 0))
		b.name = name
		b.clip_text = false
		b.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING   # else it shrinks to nothing
		b.custom_minimum_size.y = 20.0
		h.add_child(b)
	return h


static func _build_panel(hud, w: SimWorld, e: Dictionary, st: Dictionary, seen: Dictionary, job: Dictionary) -> void:
	var old := panel(hud)
	if old != null:
		hud.layer.root.remove_child(old)
		old.queue_free()
	var short: bool = hud.layer.canvas_size().y < 620.0   # the smallest window at the largest scale
	var p := plate(PANEL, 3.0 if short else 7.0)
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 0 if short else 3)
	p.add_child(all)
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 10)
	all.add_child(cols)
	var note := text("", HT.YELLOW)   # the latest alert: the feed lies behind this panel
	note.name = "Note"
	all.add_child(note)
	cols.add_child(_left(hud, w, st, job))
	cols.add_child(_middle(hud, st, seen, job))
	cols.add_child(_right(hud, w, e, st, seen, job))
	hud.layer.root.add_child(p)
	_place(hud, p)


static func _left(hud, w: SimWorld, st: Dictionary, job: Dictionary) -> Control:
	var v := VBoxContainer.new()
	v.name = "Left"
	v.custom_minimum_size.x = LEFT_W
	v.add_theme_constant_override("separation", 2 if hud.layer.canvas_size().y > 620.0 else 0)
	var list: Array = SimWorld.Blueprint13.list(w, hud._pf())
	var rows: Array = [] if job.is_empty() else [[null, "Running: %s" % job.name, "The plan this bunker follows."]]
	for b in list:
		rows.append([b.id, String(b.name), "%s, %d parts, down to B%d" % ["Built in" if b.built_in else "Your blueprint", int(b.parts), int(b.floors)]])
	var at := page_of(int(st.list), rows.size())
	v.add_child(_head("Blueprints  %d/%d" % [list.filter(func(b): return not b.built_in).size(), CS7.BLUEPRINTS_MAX], int(st.list), rows.size(), func(n): _put(hud, {"list": n}), "MoreList"))
	for row in rows.slice(int(at[0]), int(at[0]) + SHOWN):
		var bid = row[0]
		var b := press(String(row[1]), "%s\n%s" % [row[1], row[2]], typeof(bid) == typeof(st.bid) and bid == st.bid, func(): pick(hud, bid))
		b.name = "Print_%s" % ("run" if bid == null else str(bid))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = 24.0
		v.add_child(b)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(gap)
	var h := HBoxContainer.new()
	h.add_child(HT.make_label("Name", HT.TEXT, FS))
	var edit := LineEdit.new()
	edit.name = "NameEdit"
	edit.text = String(st.name)
	edit.max_length = CS7.NAME_MAX
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.custom_minimum_size.y = 24.0
	edit.add_theme_font_size_override("font_size", FS)
	edit.tooltip_text = "The name Copy Bunker gives to this bunker's layout, 1 to %d letters. Enter ends the typing." % CS7.NAME_MAX
	edit.text_changed.connect(func(now: String):
		hud.get_meta(META).merge({"name": now, "typed": true}, true)
		var copy: Array = hud.get_meta("s7_plan_copy", [])
		if not copy.is_empty():
			copy[1]["name"] = now)
	edit.text_submitted.connect(func(_t): edit.release_focus())
	h.add_child(edit)
	v.add_child(h)
	return v


static func _middle(hud, st: Dictionary, seen: Dictionary, _job: Dictionary) -> Control:
	var v := VBoxContainer.new()
	v.name = "Parts"
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 1)
	var rows: Array = seen.parts
	var at := page_of(int(st.from), rows.size())
	v.add_child(_head("%d parts: %s" % [rows.size(), count_words(seen.counts)], int(st.from), rows.size(), func(n): _put(hud, {"from": n}), "MoreParts"))
	var high := clampf((hud.layer.canvas_size().y - hud.BOTTOM_H - hud.TOP_H - 96.0) / SHOWN, 29.0, 38.0)
	for row in rows.slice(int(at[0]), int(at[0]) + SHOWN):
		var n := int(row.n)
		var fixed := String(row.mark) in ["there", "now"]
		var cost := price(row.cost, row.get("most", {}))
		var do := (func(): _say(hud, "Part %d %s: it cannot be left out." % [n, "stands already" if row.mark == "there" else "is being built"])) if fixed else (func(): toggle(hud, n))
		v.add_child(list_row({"name": "Part_%d" % n, "mark": row.mark, "words": "%d   %s" % [n, row.words], "right": (cost + "   " if cost != "" else "") + String(STATE_WORDS[row.mark]),
			"why": "" if String(row.mark) in ["there", "skip"] else row.why, "act": do,
			"tip": "Part %d, %s: %s.%s\n%s" % [n, row.words, STATE_TIPS[row.mark], "\n" + String(row.why) if String(row.why) != "" else "",
				"It cannot be left out." if fixed else "Click to put it back." if row.has("skip") else "Click to leave it out."]}, high))
	return v


## An answer to a click, SAY_MS long in the panel's last line; the card's own hint line lives only until the next refresh.
static func _say(hud, words: String) -> void:
	hud.set_meta("s7_say", [words, Time.get_ticks_msec()])
	FreightPage13._refresh(hud)


static func _right(hud, w: SimWorld, e: Dictionary, _st: Dictionary, seen: Dictionary, job: Dictionary) -> Control:
	var scroll := ScrollContainer.new()
	scroll.name = "Sum"
	scroll.custom_minimum_size.x = RIGHT_W
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 1)
	scroll.add_child(v)
	var width := RIGHT_W - 12.0
	var cut := Section.new()
	cut.name = "Section"
	cut.rows = seen.parts
	cut.floors = (e.understrike_floors as Array).size()
	cut.custom_minimum_size = Vector2(width, cut.high())
	v.add_child(cut)
	for line in job_lines(job):
		v.add_child(text(line, HT.AMBER, FS, width))
	if String(seen.why) != "":
		var all_stand: bool = (seen.counts as Dictionary).keys() == ["there"]
		v.add_child(text("Every part of it stands already." if all_stand else String(seen.why), HT.GREEN if all_stand else HT.RED, FS, width))
	else:
		v.add_child(text("Price of what is missing: " + HT.cost_text_long(seen.cost) + ".", HT.TEXT, FS, width))
		if seen.most != seen.cost:
			v.add_child(text("Bad rock can raise it to %s." % HT.cost_text_long(seen.most), HT.YELLOW, FS, width))
		var short := missing_words(w, hud._pf(), seen.cost)
		if short != "":
			var l := text("You are short of %s. The plan waits for it at that part." % short, HT.YELLOW, FS, width)
			l.name = "Short"
			v.add_child(l)
		v.add_child(text("Time, one part after the other: about %s." % FindsPage13.time_words(int(seen.seconds)), HT.TEXT, FS, width))
	return scroll


## The bunker from the side: one strip for each floor, one box with its mark for each part of the plan.
class Section extends Control:
	const ROW := 17.0
	var rows: Array = []
	var floors := 0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func deep() -> int:
		return rows.reduce(func(m, r): return maxi(m, int(r.floor)), floors)

	func high() -> float:
		return deep() * ROW + 4.0

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var used := {}
		for i in deep():
			var r := Rect2(24.0, 2.0 + i * ROW, size.x - 26.0, ROW - 3.0)
			draw_rect(r, Color(0.17, 0.18, 0.16) if i < floors else Color(0.10, 0.09, 0.07))
			draw_rect(r, Color(0.5, 0.45, 0.3, 0.9 if i < floors else 0.35), false, 1.0)
			draw_string(font, Vector2(2.0, r.position.y + 11.0), "B%d" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, HT.TEXT if i < floors else HT.DIM)
		for row in rows:
			var i := int(row.floor) - 1
			var k := int(used.get(i, 0))
			used[i] = k + 1
			var c := Vector2(36.0 + k * 18.0, 2.0 + i * ROW + (ROW - 3.0) * 0.5)
			if c.x < size.x - 10.0:
				TemplateView13.draw_mark(self, c, 5.0, String(row.mark))


static func _place(hud, p: Control) -> void:
	var cs: Vector2 = hud.layer.canvas_size()
	p.position = Vector2(6.0, hud.TOP_H + 5.0)
	p.size = Vector2(cs.x - 12.0, cs.y - hud.BOTTOM_H - 6.0 - p.position.y)


static func covered(hud) -> bool:
	return hud.get("ui6a") != null and hud.ui6a.is_open()


static func sync(hud) -> void:
	var p := panel(hud)
	if p == null:
		return
	p.visible = hud.bunker.active and String(hud.bunker.page) == PAGE and not covered(hud)
	if p.visible:
		_place(hud, p)
		var said: Array = hud.get_meta("s7_say", ["", -SAY_MS])
		(p.find_child("Note", true, false) as Label).text = String(said[0]) if Time.get_ticks_msec() - int(said[1]) < SAY_MS else String(hud._alerts.back().text) if not hud._alerts.is_empty() else ""


static func inspect(hud, w: SimWorld) -> bool:
	var e: Dictionary = hud.bunker.entrance()
	if e.is_empty():
		return false
	hud._insp_icon.texture = load("res://presentation/art/art_catalog.gd").icon("us_workshop")
	hud._insp_name.text = "Blueprints"
	hud._insp_hp.visible = false
	var out := job_lines(SimWorld.Blueprint13.job_of(w, int(e.id)))
	out.append("A blueprint is the layout of a bunker: floors, rooms, passages, stairways. Click a part to leave it out. Each part is paid for when its work begins.")
	hud._insp_info.text = "\n".join(out)
	hud.bunker.fit_info(hud)
	return true


## Escape closes the page and nothing else.
static func input(hud, event: InputEvent) -> bool:
	if not (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE) or not hud.bunker.active or String(hud.bunker.page) != PAGE or covered(hud):
		return false
	hud.set_meta("s6_sure", "")
	hud.bunker.set_page(hud, "floor")
	return true


## A new plan is the one on the page; a new copy is chosen in the list.
static func event(hud, _w: SimWorld, ev: Dictionary) -> void:
	var st: Dictionary = hud.get_meta(META, {})
	if st.is_empty() or int(ev.get("building_id", -1)) != int(st.bunker):
		return
	match String(ev.type):
		"Blueprint13Started":
			st.merge({"bid": null, "job": "", "key": ""}, true)
		"Blueprint13Copied":
			st.merge({"bid": int(ev.blueprint_id), "skip": [], "from": 0, "list": 0, "typed": false}, true)
		_:
			return
	hud._card_sig = "?"


# ---------------------------------------------------------------- the ways in
static func floor_sig(hud, w: SimWorld, e: Dictionary) -> String:
	return "|bf" + short_job(SimWorld.Blueprint13.job_of(w, int(e.id))) + free_name(w, hud._pf(), e)


static func surface_sig(hud, w: SimWorld, b: Dictionary) -> String:
	return floor_sig(hud, w, b) if _opens(b, hud._pf()) else ""


static func _opens(b: Dictionary, fid: int) -> bool:
	return int(b.owner) == fid and String(b.def) == SimWorld.Understrike11.ENTRANCE and bool(b.built) and not (b.get("understrike_floors", []) as Array).is_empty()


static func add_floor_buttons(hud, e: Dictionary) -> void:
	var w: SimWorld = hud._world()
	var id := int(e.id)
	_btn(hud, "Use Blueprint", KEY, "Build this bunker after a blueprint: see each part, its price and what it waits for, before you order anything.", func():
		hud.set_meta("s6_sure", "")
		if not hud.bunker.active:
			var sw = hud._bunker_switch()
			if sw == null:
				return
			sw.enter(id)
		hud.bunker.set_page(hud, PAGE), {}, "", short_job(SimWorld.Blueprint13.job_of(w, id)))
	var name := free_name(w, hud._pf(), e)
	_btn(hud, "Copy Blueprint", COPY_KEY, "Save the finished layout of this bunker as the blueprint \"%s\". The page Use Blueprint lets you type a name of your own." % name, func(): FreightPage13._refresh(hud),
		{"type": "blueprint13_copy", "building_id": id, "name": name})


static func add_surface_buttons(hud, b: Dictionary) -> void:
	if _opens(b, hud._pf()):
		add_floor_buttons(hud, b)


# ---------------------------------------------------------------- the list panel at the right edge (templates, companies)
## d: {head, lines [[text, colour word]], rows [list_row's], list_head, from, turn (Callable), foot [[text, colour word]], edit {label, text, tip, changed}}. Built anew only when
## what it shows changed; a row keeps its name, so a press in between is not lost.
static func side_panel(hud, name: String, d: Dictionary) -> Control:
	var root: Control = hud.layer.root
	var p: Control = root.get_node_or_null(name)
	var seen := hash([d.head, d.lines, d.get("foot", []), d.get("list_head", ""), d.get("from", 0), (d.get("rows", []) as Array).map(func(r): return [r.name, r.mark, r.words, r.get("right", ""),
		r.get("why", ""), r.get("on", false)]), d.get("edit", {}).get("key", ""), hud.layer.canvas_size()])
	if p == null or int(p.get_meta("seen", 0)) != seen:
		if p != null:
			root.remove_child(p)
			p.queue_free()
		p = plate(name)
		p.set_meta("seen", seen)
		_fill_side(hud, p, d)
		root.add_child(p)
	p.visible = not covered(hud)
	_place_side(hud, p)
	return p


static func _fill_side(hud, p: Control, d: Dictionary) -> void:
	var colors := {"red": HT.RED, "yellow": HT.YELLOW, "green": HT.GREEN, "dim": HT.DIM, "amber": HT.AMBER}
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(scroll)
	var v := VBoxContainer.new()
	v.name = "Body"
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 1)
	scroll.add_child(v)
	var width := EDGE_W - 24.0
	v.add_child(text(String(d.head), HT.AMBER, FS + 1))
	for l in d.lines:
		v.add_child(text(String(l[0]), colors.get(String(l[1]), HT.TEXT), FS, width))
	var rows: Array = d.get("rows", [])
	if not rows.is_empty():
		var at := page_of(int(d.get("from", 0)), rows.size())
		v.add_child(_head(String(d.get("list_head", "")), int(d.get("from", 0)), rows.size(), d.get("turn", Callable()), "More"))
		for r in rows.slice(int(at[0]), int(at[0]) + SHOWN):
			v.add_child(list_row(r, 35.0 if hud.layer.canvas_size().y > 700.0 else 29.0))
	for l in d.get("foot", []):
		v.add_child(text(String(l[0]), colors.get(String(l[1]), HT.TEXT), FS, width))
	var edit: Dictionary = d.get("edit", {})
	if not edit.is_empty():
		var h := HBoxContainer.new()
		h.add_child(HT.make_label(String(edit.label), HT.TEXT, FS))
		var field := LineEdit.new()
		field.name = "NameEdit"
		field.text = String(edit.text)
		field.placeholder_text = String(edit.get("empty", ""))
		field.max_length = CS7.NAME_MAX
		field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		field.add_theme_font_size_override("font_size", FS)
		field.tooltip_text = String(edit.tip)
		field.text_changed.connect(edit.changed)
		field.text_submitted.connect(func(_t): field.release_focus())
		h.add_child(field)
		v.add_child(h)


## Over the objectives, as tall as its text; on a short screen it scrolls. Never over the bottom panel with the overview map.
static func _place_side(hud, p: Control) -> void:
	var cs: Vector2 = hud.layer.canvas_size()
	var need := (p.get_node("Scroll/Body") as Control).get_combined_minimum_size().y + 18.0
	var bottom: float = cs.y - hud.BOTTOM_H - 6.0
	var top: float = hud.TOP_H + 4.0
	p.size = Vector2(EDGE_W, minf(need, bottom - top))
	p.position = Vector2(cs.x - EDGE_W - 8.0, top)


static func hide_side(hud, name: String) -> void:
	var p: Control = hud.layer.root.get_node_or_null(name) if hud.layer != null and hud.layer.root != null else null
	if p != null:
		p.visible = false
