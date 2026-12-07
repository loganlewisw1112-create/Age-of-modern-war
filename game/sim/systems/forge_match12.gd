extends RefCounted
## G12 close-out: Forge languages in a match (docs/g12/FORGE_AND_XENOGENESIS.md, "In matches (G12 close-out)").
## Off unless the match config has `languages: true`; a match without it creates no state, draws no random number
## and hashes exactly as before.
##
## Who speaks what (rules g12_forge.match.speak): Shadow Coalition sides speak the Scavenger cant (profile
##   scav_cant), Machine sides the Machine protocol (machine_proto); human sides speak English and have no package.
##   A package is generated from its profile when first needed and kept in a static cache, not in the match state:
##   the same profile always gives the same package (sim/forge12.gd).
## Barks: a unit of a speaking side that is given an order, is hit, or sees an enemy unit its side had not seen yet
##   says a short line (ForgeBark event: native text and English subtitle, from forge12.say). A side barks at most
##   once every bark_gap_s seconds (order acknowledgements: order_gap_s), and one unit at most once every
##   unit_gap_s seconds, so the screen is not flooded.
## Intercepts: once a second, for each side with a unit within intercept_range cells of a unit of an enemy speaking
##   side, at most one intercept per pair of sides every intercept_gap_s seconds (ForgeIntercept event): the line as
##   heard and what the listening side makes out of it (forge12.interpret with the words that side knows).
## Learning: a side starts knowing no word of an enemy language. Each intercept heard teaches it the first word in
##   that line it did not know yet. Each unit of the speaking side it destroys teaches it one more word, taken from a
##   fixed list (teach_first: the words the messages use, then the rest of the lexicon in order).
## Names: unit_name() gives a unit of a speaking side a name in its language (shown with its barks); person_name()
##   and op_name() are for the files that show soldier and mission names.
## State (w.sys_state.forge12m): {speak: {fid: profile id}, known: {listener: {speaker: [concepts]}},
##   heard: {listener: {speaker: n}}, seen: {fid: {enemy unit id: true}}, bark_t: {fid: tick}, unit_t: {uid: tick},
##   icpt_t: {"listener:speaker": tick}, barks: n, icpts: n, log: [last intercepts]}.

const Forge = preload("res://sim/forge12.gd")
const Fog = preload("res://sim/systems/fog.gd")

const KEY := "forge12m"
const ORDER_INTENT := {"move": "moving", "patrol": "moving", "attack_move": "attack_target", "attack": "attack_target",
	"stop": "hold_position", "hold": "hold_position", "guard": "hold_position"}

static var _pkgs := {}          # profile id -> package (pure function of the profile; not match state)
static var _order: Array = []   # the fixed teaching list


static func rules() -> Dictionary:
	return (Content.rules().get("g12_forge", {}) as Dictionary).get("match", {})


static func enabled(w: SimWorld) -> bool:
	return bool(w.cfg.get("languages", false))


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


## The profile a faction speaks ("" = English: no package).
static func profile_for_faction(fdef: String) -> String:
	return String((rules().get("speak", {}) as Dictionary).get(fdef, ""))


static func package(profile_id: String) -> Dictionary:
	if profile_id == "":
		return {}
	if not _pkgs.has(profile_id):
		var p: Dictionary = ((Content.rules().get("g12_forge", {}) as Dictionary).get("profiles", {}) as Dictionary).get(profile_id, {})
		var pkg: Dictionary = Forge.generate(p) if not p.is_empty() else {}
		_pkgs[profile_id] = {} if pkg.has("errors") else pkg
	return _pkgs[profile_id]


## The profile id side fid speaks in this match ("" when it speaks English or the option is off).
static func lang_of(w: SimWorld, fid: int) -> String:
	if not on(w):
		return ""
	return String((w.sys_state[KEY].speak as Dictionary).get(fid, ""))


static func lang_name(profile_id: String) -> String:
	var pkg := package(profile_id)
	return String(pkg.get("name", profile_id))


static func setup(w: SimWorld) -> void:
	if not enabled(w) or w.sys_state.has(KEY):
		return
	var speak := {}
	var fids: Array = w.factions.keys()
	fids.sort()
	for fid in fids:
		var lid := profile_for_faction(String(w.factions[fid].get("faction_def", "")))
		if lid != "" and not package(lid).is_empty():
			speak[int(fid)] = lid
	w.sys_state[KEY] = {"speak": speak, "known": {}, "heard": {}, "seen": {}, "bark_t": {}, "unit_t": {}, "icpt_t": {},
		"barks": 0, "icpts": 0, "log": []}


static func _ticks(key: String, dflt: float) -> int:
	return int(float(rules().get(key, dflt)) * SimWorld.TICK_RATE)


static func _side_ready(w: SimWorld, st: Dictionary, fid: int, gap_key: String) -> bool:
	return not (st.bark_t as Dictionary).has(fid) or w.tick - int(st.bark_t[fid]) >= _ticks(gap_key, 5.0)


static func _unit_ready(w: SimWorld, st: Dictionary, uid: int) -> bool:
	return not (st.unit_t as Dictionary).has(uid) or w.tick - int(st.unit_t[uid]) >= _ticks("unit_gap_s", 15.0)


## Unit e says a line (the caller has checked the side's gap). False when the unit spoke too recently.
static func _bark(w: SimWorld, st: Dictionary, e: Dictionary, intent: String, slots := {}) -> bool:
	var fid := int(e.owner)
	var uid := int(e.id)
	var lid := String((st.speak as Dictionary).get(fid, ""))
	if lid == "" or not _unit_ready(w, st, uid):
		return false
	var m := Forge.say(package(lid), intent, slots)
	st.bark_t[fid] = w.tick
	st.unit_t[uid] = w.tick
	st.barks = int(st.barks) + 1
	w.emit("ForgeBark", {"owner": fid, "id": uid, "pos": e.pos, "lang": lid, "name": unit_name(w, fid, uid),
		"native": String(m.native), "subtitle": String(m.subtitle), "intent": intent})
	return true


## An order to units of a speaking side: the first of them that may speak acknowledges it.
static func on_applied(w: SimWorld, c: Dictionary) -> void:
	if not on(w):
		return
	var intent := String(ORDER_INTENT.get(String(c.get("type", "")), ""))
	var st: Dictionary = w.sys_state[KEY]
	var fid := int(c.get("issuer", -1))
	if intent == "" or not c.has("unit_ids") or not (st.speak as Dictionary).has(fid) or not _side_ready(w, st, fid, "order_gap_s"):
		return
	var ids: Array = (c.unit_ids as Array).duplicate()
	ids.sort()
	for id in ids:
		var e = w.entities.get(int(id))
		if e != null and String(e.kind) == "unit" and _bark(w, st, e, intent):
			return


## Once a tick, at the end of the step: hits and losses from this tick's events; once a second, spotting and intercepts.
static func tick(w: SimWorld) -> void:
	var st: Dictionary = w.sys_state[KEY]
	if (st.speak as Dictionary).is_empty():
		return
	var n: int = w.events.size()   # barks append to w.events: only this tick's earlier events are read
	for i in n:
		var ev: Dictionary = w.events[i]
		match String(ev.get("type", "")):
			"Damage":
				var t = w.entities.get(int(ev.get("target", -1)))
				if t != null and String(t.kind) == "unit" and (st.speak as Dictionary).has(int(t.owner)) and _side_ready(w, st, int(t.owner), "bark_gap_s"):
					var low := float(t.get("hp", 1.0)) < 0.35 * float(t.get("max_hp", 1.0))
					_bark(w, st, t, "request_support" if low else "under_fire")
			"EntityDestroyed":
				var so := int(ev.get("owner", -1))
				var by := int(ev.get("killer_owner", -1))
				if String(ev.get("kind", "")) == "unit" and (st.speak as Dictionary).has(so) and by != so and w.factions.has(by) and w.is_enemy(by, so):
					_teach(st, by, so, [])
	if w.tick % SimWorld.TICK_RATE != 11:
		return
	_spot(w, st)
	_intercepts(w, st)
	_prune(w, st)


static func _alive(w: SimWorld, fid: int) -> bool:
	return w.factions.has(fid) and bool(w.factions[fid].get("alive", true))


static func _dir(from: Vector2, to: Vector2) -> String:
	var d := to - from
	if absf(d.x) >= absf(d.y):
		return "east" if d.x >= 0.0 else "west"
	return "south" if d.y > 0.0 else "north"


## A speaking side sees an enemy unit it had not seen before: its unit nearest to it calls it out.
static func _spot(w: SimWorld, st: Dictionary) -> void:
	var fids: Array = (st.speak as Dictionary).keys()
	fids.sort()
	for fid in fids:
		if not _alive(w, int(fid)):
			continue
		if not (st.seen as Dictionary).has(fid):
			st.seen[fid] = {}
		var seen: Dictionary = st.seen[fid]
		var fresh = null
		for e in Fog.visible_enemies_ro(w, int(fid)):
			if String(e.kind) != "unit" or seen.has(int(e.id)):
				continue
			seen[int(e.id)] = true
			if fresh == null:
				fresh = e
		if fresh == null or not _side_ready(w, st, int(fid), "bark_gap_s"):
			continue
		var best = null
		var bd := INF
		for u in w.units_of(int(fid)):
			var d := (u.pos as Vector2).distance_squared_to(fresh.pos)
			if d < bd and _unit_ready(w, st, int(u.id)):
				bd = d
				best = u
		if best != null:
			_bark(w, st, best, "enemy_sighted", {"dir": _dir(best.pos, fresh.pos)})


static func _known(st: Dictionary, l: int, s: int) -> Array:
	if not (st.known as Dictionary).has(l):
		st.known[l] = {}
	if not (st.known[l] as Dictionary).has(s):
		st.known[l][s] = []
	return st.known[l][s]


static func teach_order() -> Array:
	if _order.is_empty():
		for c in rules().get("teach_first", []):
			if Forge.CONCEPTS.has(String(c)) and not _order.has(String(c)):
				_order.append(String(c))
		for c in Forge.CONCEPTS:
			if not _order.has(c):
				_order.append(c)
	return _order


## Side l learns one word of side s's language: the first word of the line it did not know (an intercept), or the
## next word on the fixed list (an enemy unit destroyed: line = []). Returns the concept learned, "" when none.
static func _teach(st: Dictionary, l: int, s: int, line: Array) -> String:
	var k := _known(st, l, s)
	var pick := ""
	for c in (line if not line.is_empty() else teach_order()):
		if String(c) != "unknown" and not k.has(String(c)):
			pick = String(c)
			break
	if pick != "":
		k.append(pick)
	return pick


## Words side l knows of side s's language.
static func known_words(w: SimWorld, l: int, s: int) -> int:
	if not on(w):
		return 0
	return ((w.sys_state[KEY].known as Dictionary).get(l, {}) as Dictionary).get(s, []).size()


static func _intercepts(w: SimWorld, st: Dictionary) -> void:
	var r2 := pow(float(rules().get("intercept_range", 12.0)), 2.0)
	var gap := _ticks("intercept_gap_s", 25.0)
	var speakers: Array = (st.speak as Dictionary).keys()
	speakers.sort()
	var fids: Array = w.factions.keys()
	fids.sort()
	for s in speakers:
		if not _alive(w, int(s)):
			continue
		var su: Array = w.units_of(int(s))
		if su.is_empty():
			continue
		for l in fids:
			if int(l) == int(s) or not _alive(w, int(l)) or not w.is_enemy(int(l), int(s)):
				continue
			var key := "%d:%d" % [int(l), int(s)]
			if (st.icpt_t as Dictionary).has(key) and w.tick - int(st.icpt_t[key]) < gap:
				continue
			var pair := _close_pair(w.units_of(int(l)), su, r2)
			if pair.is_empty():
				continue
			st.icpt_t[key] = w.tick
			_intercept(w, st, int(l), int(s), pair[0], pair[1])


## The first (lowest id) speaker unit with a listener unit within range, and that listener unit.
static func _close_pair(lu: Array, su: Array, r2: float) -> Array:
	for b in su:
		for a in lu:
			if (a.pos as Vector2).distance_squared_to(b.pos) <= r2:
				return [a, b]
	return []


static func _intercept(w: SimWorld, st: Dictionary, l: int, s: int, near: Dictionary, talker: Dictionary) -> void:
	var lid := String(st.speak[s])
	var pkg := package(lid)
	# what the talking unit is doing picks the kind of line; the count of lines heard turns through them
	var ot := String((talker.get("order", {}) as Dictionary).get("type", "idle"))
	var lines: Array = ["hold_position", "enemy_sighted", "warning"]
	if float(talker.get("hp", 1.0)) < 0.35 * float(talker.get("max_hp", 1.0)):
		lines = ["request_support", "wounded", "retreat"]
	elif ot == "attack" or ot == "attack_move":
		lines = ["attack_target", "enemy_sighted", "request_support"]
	elif ot == "move" or ot == "patrol":
		lines = ["moving", "enemy_sighted", "warning"]
	var intent := String(lines[int(((st.heard as Dictionary).get(l, {}) as Dictionary).get(s, 0)) % lines.size()])
	var slots := {}
	if intent == "enemy_sighted":
		slots = {"dir": _dir(talker.pos, near.pos)}
	elif intent == "warning":
		slots = {"where": "near"}
	var m := Forge.say(pkg, intent, slots)
	var known := _known(st, l, s)
	var r := Forge.interpret(pkg, String(m.native), known)   # what was made out when it was heard
	var learned := _teach(st, l, s, m.concepts)
	if not (st.heard as Dictionary).has(l):
		st.heard[l] = {}
	st.heard[l][s] = int((st.heard[l] as Dictionary).get(s, 0)) + 1
	st.icpts = int(st.icpts) + 1
	var entry := {"tick": w.tick, "listener": l, "speaker": s, "lang": lid, "lang_name": lang_name(lid),
		"name": unit_name(w, s, int(talker.id)), "native": String(m.native), "gloss": String(r.gloss),
		"known": int(r.known), "total": int(r.total), "subtitle": String(m.subtitle) if int(r.known) == int(r.total) else "",
		"learned": learned, "words": known.size(), "pos": talker.pos}
	st.log.append(entry)
	while (st.log as Array).size() > int(rules().get("log_max", 24)):
		(st.log as Array).pop_front()
	w.emit("ForgeIntercept", entry.duplicate())


static func _prune(w: SimWorld, st: Dictionary) -> void:
	var gap := _ticks("unit_gap_s", 15.0)
	var ids: Array = (st.unit_t as Dictionary).keys()
	ids.sort()
	for id in ids:
		if w.tick - int(st.unit_t[id]) >= gap:
			st.unit_t.erase(id)
	if w.tick % (SimWorld.TICK_RATE * 10) != 11:
		return
	var cap := int(rules().get("seen_max", 400))
	var fids: Array = (st.seen as Dictionary).keys()
	fids.sort()
	for fid in fids:
		var seen: Dictionary = st.seen[fid]
		var keys: Array = seen.keys()
		keys.sort()
		for id in keys:
			if not w.entities.has(int(id)):
				seen.erase(id)
		keys = seen.keys()
		keys.sort()
		while keys.size() > cap:
			seen.erase(keys.pop_front())


# ---------------------------------------------------------------- names
## A unit's name in its side's language ("" when the side speaks English or the option is off).
static func unit_name(w: SimWorld, fid: int, uid: int) -> String:
	var lid := lang_of(w, fid)
	if lid == "":
		return ""
	var n := Forge.names(package(lid), "unit", 1, "u%d" % uid)
	return String(n[0]) if not n.is_empty() else ""


## A soldier's name in his side's language ("" when English or off): for the soldier-name files.
static func person_name(w: SimWorld, fid: int, uid: int) -> String:
	var lid := lang_of(w, fid)
	if lid == "":
		return ""
	var n := Forge.names(package(lid), "person", 1, "p%d" % uid)
	return String(n[0]) if not n.is_empty() else ""


## A special operations mission's name in its side's language ("" when English or off).
static func op_name(w: SimWorld, fid: int, mission_id: int) -> String:
	var lid := lang_of(w, fid)
	if lid == "":
		return ""
	var n := Forge.names(package(lid), "operation", 1, "op%d" % mission_id)
	return String(n[0]) if not n.is_empty() else ""


# ---------------------------------------------------------------- report
## After-action lines for side fid: what it intercepted and learned of each enemy language, and what its own side
## said. [] when the option is off or nothing was spoken.
static func report_lines(w: SimWorld, fid: int) -> Array:
	if not on(w):
		return []
	var st: Dictionary = w.sys_state[KEY]
	var out: Array = []
	var total := Forge.CONCEPTS.size()
	var speakers: Array = (st.speak as Dictionary).keys()
	speakers.sort()
	for s in speakers:
		if int(s) == fid or not w.is_enemy(fid, int(s)):
			continue
		var heard := int(((st.heard as Dictionary).get(fid, {}) as Dictionary).get(s, 0))
		out.append("%s (%s): %d line%s intercepted, %d of its %d words understood." % [lang_name(String(st.speak[s])),
			String(w.factions[s].get("name", "side %d" % int(s))), heard, "" if heard == 1 else "s", known_words(w, fid, int(s)), total])
	if (st.speak as Dictionary).has(fid):
		out.append("Your side speaks %s." % lang_name(String(st.speak[fid])))
	return out
