extends RefCounted
## G12 slice 9: scenario definitions and the objective engine (docs/g12/SCENARIOS_AND_REPLAY.md).
## Off unless the match config has `scenario: {definition}`; a match without it creates no state and hashes as before.
##
## One definition format for authored scenarios, generated challenges (COMMANDERS CRUCIBLE, BLACK OPERATIONS) and
## Academy lessons. A definition is plain data:
##   {schema: 1, id, name, family, brief, map, seed, sides: [...]  (same shape as the match config sides),
##    services: {ops, depth, careers, land, tactical_ai, languages, ecology, env},   match options the scenario needs
##    map_file: a Map Editor map (optional); map_rules: true = its own units, buildings, triggers and win rules too
##    assets: [{side, unit | building, n, at, tag}],  extra forces placed at the start
##    objectives: [{id, text, type, ...params, needs: [ids], optional, hint}],
##    fail: [{id, text, type, ...params}],            conditions that lose the scenario
##    time_limit: seconds (0 = none), score: {objective, optional, par_secs, time_bonus, survivor}}
## `at` places an asset relative to the map, so one definition works on any map:
##   {a: "own" | "foe" | "mid" | "line", f: 0..1 (line: how far from own start to the enemy start), d: [dx, dy]}
##
## Objective and fail condition types. Every one reads real match state; none can add or remove anything.
##   destroy   {tag}                 every asset with this tag is destroyed
##   lose      {tag}                 (fail) any asset with this tag is destroyed
##   survive   {secs}                the match has run this long
##   reach     {at, r, n, tag}       n own units stand within r cells of the point (tag: only assets with this tag)
##   hold      {at, r, secs, tag}    own units and no enemy within r of the point, for secs in total
##   kills     {n}                   the side has destroyed n enemy units or structures since the start
##   mission   {kind, n}             n special operations missions of this kind finished (needs services.ops)
##   stock     {res, n}              the side holds at least n of a resource
##   strength  {n, tag}              (fail) the side has fewer than n units left (tag: fewer than n of those assets)
## An objective with `needs` stays locked until those are done. All required objectives done = the scenario is won
## (Victory.force_win); a fail condition met, or the time limit passed, = it is lost. Optional objectives only score.
##
## State (w.sys_state.scn12): {obj: {id: {s: locked|active|done|failed, p: progress}}, fail: id | "", tags: {tag: [ids]},
##   k0: kills at the start, result: "" | won | lost, score, end_tick}. fail is "map_rule" when the map's own win rule
##   (cfg.map_win12, worldfix12) ended it.

const Victory = preload("res://sim/systems/victory.gd")
const Movement = preload("res://sim/systems/movement.gd")   # scen12b: a map building taken away frees its ground
const Ops12 = preload("res://sim/systems/ops12.gd")
const Soldiers12 = preload("res://sim/systems/soldiers12.gd")
const MapIO = preload("res://sim/map_io.gd")   # world12z: a Map Editor map's own units, triggers and win rules

const KEY := "scn12"
const SCHEMA := 1
const OBJ_TYPES := ["destroy", "survive", "reach", "hold", "kills", "mission", "stock"]
const FAIL_TYPES := ["lose", "strength", "survive"]
const ANCHORS := ["own", "foe", "mid", "line"]
const DEFAULT_SCORE := {"objective": 100, "optional": 50, "par_secs": 600, "time_bonus": 100, "survivor": 2}


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


static func definition(w: SimWorld) -> Dictionary:
	return w.cfg.get("scenario", {})


# ================================================================ validation
## Every problem with a definition, as plain sentences. Empty = valid.
static func validate(d) -> Array:
	var out: Array = []
	if not (d is Dictionary):
		return ["A scenario must be a dictionary."]
	if int(d.get("schema", 0)) != SCHEMA:
		out.append("Scenario schema must be %d." % SCHEMA)
	for k in ["id", "name"]:
		if String(d.get(k, "")) == "":
			out.append("The scenario has no %s." % k)
	var objs = d.get("objectives", [])
	if not (objs is Array) or (objs as Array).is_empty():
		out.append("The scenario has no objectives.")
		return out
	var ids := {}
	var required := 0
	var tags := {}
	for a in d.get("assets", []):
		if not (a is Dictionary):
			out.append("An asset is not a dictionary.")
			continue
		var what := String(a.get("unit", a.get("building", "")))
		if a.has("unit") and Content.unit(what).is_empty():
			out.append("Unknown unit '%s' in assets." % what)
		elif a.has("building") and Content.building(what).is_empty():
			out.append("Unknown building '%s' in assets." % what)
		elif not a.has("unit") and not a.has("building"):
			out.append("An asset names neither a unit nor a building.")
		if int(a.get("n", 1)) < 1 or int(a.get("n", 1)) > 60:
			out.append("An asset count must be 1 to 60.")
		var why := _at_issue(a.get("at", {}))
		if why != "":
			out.append("Asset '%s': %s" % [what, why])
		if String(a.get("tag", "")) != "":
			tags[String(a.tag)] = true
	var mtags := map_tags(d)
	for t in mtags:   # worldfix12: one tag on both would merge two groups into one objective list without a word
		if tags.has(t):
			out.append("The tag '%s' is on the map's own units or buildings and on your forces too. Give your forces another tag." % String(t))
	tags.merge(mtags)   # world12z: objectives may name the tags on the map's own units and buildings
	for o in objs:
		if not (o is Dictionary) or String(o.get("id", "")) == "":
			out.append("An objective has no id.")
			continue
		var id := String(o.id)
		if ids.has(id):
			out.append("Objective id '%s' is used twice." % id)
		ids[id] = o
		if not OBJ_TYPES.has(String(o.get("type", ""))):
			out.append("Objective '%s' has unknown type '%s'." % [id, String(o.get("type", ""))])
			continue
		if String(o.get("text", "")) == "":
			out.append("Objective '%s' has no text." % id)
		var why := _cond_issue(o, tags, d)
		if why != "":
			out.append("Objective '%s': %s" % [id, why])
		if not bool(o.get("optional", false)):
			required += 1
	if required == 0:
		out.append("At least one objective must be required (not optional).")
	for o in objs:
		if o is Dictionary:
			for n in o.get("needs", []):
				if not ids.has(String(n)):
					out.append("Objective '%s' needs unknown objective '%s'." % [String(o.get("id", "")), String(n)])
	if out.is_empty() and _has_cycle(ids):
		out.append("The objectives depend on each other in a circle.")
	for f in d.get("fail", []):
		if not (f is Dictionary) or not FAIL_TYPES.has(String(f.get("type", ""))):
			out.append("A fail condition has an unknown type.")
			continue
		var why := _cond_issue(f, tags, d)
		if why != "":
			out.append("Fail condition '%s': %s" % [String(f.get("id", "")), why])
	if int(d.get("time_limit", 0)) < 0:
		out.append("The time limit cannot be negative.")
	if d.has("ends_by") and not ENDS.has(String(d.ends_by)):   # scen12b
		out.append("Who decides the end must be 'scenario' or 'map'.")
	var sv = d.get("services", {})
	if not (sv is Dictionary):
		out.append("services must be a dictionary.")
	return out


static func _at_issue(at) -> String:
	if not (at is Dictionary):
		return "the place must be a dictionary."
	if not ANCHORS.has(String(at.get("a", "own"))):
		return "unknown anchor '%s'." % String(at.get("a", ""))
	var f := float(at.get("f", 0.5))
	if f < 0.0 or f > 1.0:
		return "f must be 0 to 1."
	var d = at.get("d", [0, 0])
	if not (d is Array) or (d as Array).size() != 2:
		return "d must be [dx, dy]."
	return ""


static func _cond_issue(o: Dictionary, tags: Dictionary, d: Dictionary) -> String:
	match String(o.type):
		"destroy", "lose":
			if not tags.has(String(o.get("tag", ""))):
				return "no asset carries the tag '%s'." % String(o.get("tag", ""))
		"survive":
			if int(o.get("secs", 0)) <= 0:
				return "secs must be above 0."
		"reach":
			if int(o.get("n", 1)) < 1 or float(o.get("r", 0.0)) <= 0.0:
				return "n must be at least 1 and r above 0."
			if String(o.get("tag", "")) != "" and not tags.has(String(o.tag)):
				return "no asset carries the tag '%s'." % String(o.tag)
			return _at_issue(o.get("at", {}))
		"hold":
			if int(o.get("secs", 0)) <= 0 or float(o.get("r", 0.0)) <= 0.0:
				return "secs and r must be above 0."
			return _at_issue(o.get("at", {}))
		"kills", "strength":
			if int(o.get("n", 0)) <= 0:
				return "n must be above 0."
			if String(o.get("tag", "")) != "" and not tags.has(String(o.tag)):
				return "no asset carries the tag '%s'." % String(o.tag)
		"mission":
			if not Ops12.KINDS.has(String(o.get("kind", ""))):
				return "unknown mission kind."
			if not bool((d.get("services", {}) as Dictionary).get("ops", false)):
				return "the scenario must switch special operations on (services.ops)."
		"stock":
			if String(o.get("res", "")) == "" or int(o.get("n", 0)) <= 0:
				return "res and n are needed."
	return ""


static func _has_cycle(ids: Dictionary) -> bool:
	var state := {}   # id -> 1 visiting, 2 done
	for id in ids:
		if _visit(String(id), ids, state):
			return true
	return false


static func _visit(id: String, ids: Dictionary, state: Dictionary) -> bool:
	if int(state.get(id, 0)) == 1:
		return true
	if int(state.get(id, 0)) == 2:
		return false
	state[id] = 1
	for n in (ids[id] as Dictionary).get("needs", []):
		if ids.has(String(n)) and _visit(String(n), ids, state):
			return true
	state[id] = 2
	return false


## Stable hash of a definition (the same definition always gives the same hash; key order does not matter).
static func hash_of(d: Dictionary) -> String:
	return JSON.stringify(d, "", true).sha256_text()


## The match config that runs a definition. "" errors are left to SimWorld.validate_config.
static func config(d: Dictionary) -> Dictionary:
	var c := SimWorld.default_config()
	if d.has("map"):
		c.map = String(d.map)
	if d.has("seed"):
		c.seed = int(d.seed)
	if d.has("sides"):
		c.sides = (d.sides as Array).duplicate(true)
	var sv: Dictionary = d.get("services", {})
	for k in ["ops", "depth", "careers", "land", "tactical_ai", "languages", "ecology"]:   # G12 close-out: + languages, ecology
		if bool(sv.get(k, false)):
			c[k] = true
	if sv.has("env"):
		c.env = (sv.env as Dictionary).duplicate(true)
	if String(sv.get("supply", "standard")) != "standard":   # G12 close-out: the writer's supply cap choice
		c.supply = String(sv.supply)
	if d.has("doctrine"):
		c.doctrine = (d.doctrine as Dictionary).duplicate(true)
	if String(d.get("map_file", "")) != "":   # G12 close-out: a Map Editor map
		c.map_file = String(d.map_file)
		if bool(d.get("map_rules", false)):
			_map_rules(c, String(d.map_file))   # world12z: the map's own units, buildings, triggers and win rules too
		else:
			c.scenario_rules = false   # only its land, resources and player starts
	c.scenario = d.duplicate(true)
	return c


## world12z: a Map Editor map with its own rules. Side i takes the map's i-th player start (slot order), that
## player's units, buildings and stock; the map's triggers run. The scenario's own forces and objectives are added on
## top (setup runs after the map's entities).
## worldfix12: the map's win rule (when this build knows it) is kept apart in c.map_win12 and the match keeps the
## scenario's normal win rule, so the scenario's own objectives decide the result. The scenario checks the map's rule
## itself once a second (on_tick): if it is met before the objectives are all done, the scenario ends there, won or
## lost by whoever met it, with the reason "map_rule" in its result.
static func _map_rules(c: Dictionary, path: String) -> void:
	c.scenario_rules = true
	var r := MapIO.read(path)
	if r.has("error"):
		return   # SimWorld.validate_config reports the file
	var players: Array = r.scenario.get("players", [])
	for i in (c.sides as Array).size():
		if i >= players.size():
			break
		var s: Dictionary = c.sides[i]
		s["slot"] = int(players[i].slot)
		var stk = players[i].get("stock")
		if not s.has("stock") and stk is Dictionary and not (stk as Dictionary).is_empty():
			s["stock"] = (stk as Dictionary).duplicate()
	var vc := MapIO.victory_cfg(r.scenario)
	if vc.has("victory") and (Content.rules().get("victory_types", []) as Array).has(String(vc.victory)):
		c["map_win12"] = vc.duplicate(true)


## worldfix12: the map's win rule as {op, terms} (Victory's own form), or {} when the scenario has none.
static func map_rule(w: SimWorld) -> Dictionary:
	var vc = w.cfg.get("map_win12", {})
	if not (vc is Dictionary) or (vc as Dictionary).is_empty():
		return {}
	var r := Victory.rules_of(vc)
	return r if not (r.terms as Array).is_empty() else {}


## worldfix12: the team that meets the map's win rule now, as Victory would pick it (most terms met, lowest team
## first), or -1.
static func _map_rule_team(w: SimWorld, rules: Dictionary) -> int:
	var best := -1
	var best_n := -1
	for team in Victory.alive_teams(w):
		var n := 0
		var ok := String(rules.op) == "and"
		for t in rules.terms:
			var yes := Victory.term_satisfied(w, int(team), t)
			if yes:
				n += 1
			ok = (ok and yes) if String(rules.op) == "and" else (ok or yes)
		if ok and n > best_n:
			best = int(team)
			best_n = n
	return best


## worldfix12: the map's win rule in plain words ("" when there is none), for the board, the report and the writer.
static func map_rule_text(vc: Dictionary) -> String:
	if vc.is_empty():
		return ""
	var r := Victory.rules_of(vc)
	var parts: Array = []
	for t in r.terms:
		var s := String(t.type).replace("_", " ")
		match String(t.type):
			"survive": s = "survive %d s" % int(t.seconds)
			"hold_point": s = "hold %s for %d s" % [String(t.region), int(t.seconds)]
			"hold_bridge": s = "hold the bridge for %d s" % int(t.seconds)
			"destroy_target": s = "destroy everything tagged %s" % String(t.tag)
			"reach_stage": s = "reach stage %d" % int(t.stage)
			"territory": s = "hold %d%% of the ground" % int(t.percent)
			"repel_waves": s = "beat %d waves" % int(t.count)
			"hq_elimination": s = "destroy every enemy HQ"
		if t.has("slot"):
			s += " (player start %d only)" % (int(t.slot) + 1)
		parts.append(s)
	return (" and " if String(r.op) == "and" else " or ").join(parts)


## world12z: the tags on a Map Editor map's own units and buildings (only when the scenario uses the map's rules).
static func map_tags(d: Dictionary) -> Dictionary:
	var out := {}
	if String(d.get("map_file", "")) == "" or not bool(d.get("map_rules", false)):
		return out
	var r := MapIO.read(String(d.map_file))
	if r.has("error"):
		return out
	var slots := {}   # only the player starts the scenario's sides take; units of the others are not placed
	var players: Array = r.scenario.get("players", [])
	for i in mini(players.size(), (d.get("sides", []) as Array).size()):
		slots[int(players[i].slot)] = true
	for e in r.scenario.get("entities", []):
		if slots.has(int(e.get("owner_slot", 0))) and String(e.get("tag", "")) != "" and String(e.get("kind", "unit")) != "minefield":
			out[String(e.tag)] = true
	return out


# ================================================================ setup
static func setup(w: SimWorld) -> void:
	if not w.cfg.has("scenario") or w.sys_state.has(KEY):
		return
	var d: Dictionary = w.cfg.scenario
	var st := {"obj": {}, "fail": "", "tags": {}, "k0": {}, "result": "", "score": 0, "end_tick": -1}
	w.sys_state[KEY] = st
	if bool(d.get("map_rules", false)) and w.cfg.has("map_file") and bool(w.cfg.get("scenario_rules", true)):
		# world12z: the map's tagged units and buildings (placed by MapIO.place_entities) count for objectives too
		for id in w.entities:
			var e: Dictionary = w.entities[id]
			var t := String(e.get("tag", ""))
			if t != "":
				e["tag12"] = t
				if not st.tags.has(t):
					st.tags[t] = []
				st.tags[t].append(int(id))
		_scale_map_forces(w, st, d)   # scen12b: Easy and Hard scale the map's own computer forces too
	if ends_by(d) == "scenario":
		_scenario_alone(w, st)   # scen12b: no map trigger and no headquarters rule ends the match
	for a in d.get("assets", []):
		_place(w, st, a)
	for o in d.objectives:
		st.obj[String(o.id)] = {"s": "locked" if not (o.get("needs", []) as Array).is_empty() else "active", "p": 0.0}
	for fid in w.factions:
		st.k0[int(fid)] = int((w.factions[fid].get("stats", {}) as Dictionary).get("killed", 0))


## scen12b: who decides the end of a scenario. "scenario": only the scenario (its objectives, ways to lose, time limit,
## and the map's win rule when the map's rules are used, which the scenario checks and records itself); no map
## trigger and no headquarters rule ends the match. "map": the map's triggers and the headquarters rule can end the
## match first, as before. A definition without the key (the templates, files written before) keeps "map".
const ENDS := ["scenario", "map"]


static func ends_by(d: Dictionary) -> String:
	var v := String(d.get("ends_by", "map"))
	return v if ENDS.has(v) else "map"


## scen12b: who decides the end, in plain words (the report and the writer). map_rule: the map's win rule is in use.
static func ends_text(d: Dictionary, map_rule := false) -> String:
	if ends_by(d) == "scenario":
		return "Who decides the end: the scenario alone (its objectives, ways to lose and time limit%s). No map trigger and no headquarters rule ends the match; your side loses if it has no units and no buildings left." % (", and the map's win rule" if map_rule else "")
	return "Who decides the end: the scenario and the map's rules. A map trigger or the headquarters rule can end the match before the scenario decides; then the scenario has no result."


## scen12b: "scenario alone". The match runs with no win rule of its own (endless), so the headquarters rule cannot
## end it, and the map's triggers lose their win and lose actions (their other actions still run). The scenario ends
## the match itself (_end, Victory.force_win). st.cut = how many trigger actions were taken out.
static func _scenario_alone(w: SimWorld, st: Dictionary) -> void:
	w.cfg["victory"] = "endless"
	w.cfg.erase("victory_params")
	w.cfg.erase("victory_rules")
	# scen12br: the headquarters rule also marks a side out (Victory._eliminate) even when nothing ends the match: the
	# player then could give no orders and a computer side stopped thinking. Here every side is out only when it has no
	# unit and no building left (the hqless rule MapIO uses for sides placed without a headquarters).
	var every: Array = []
	for fid in w.factions:
		every.append(int(fid))
	every.sort()
	Victory._vstate(w)["hqless"] = every
	var cut := 0
	var defs = w.map.get("triggers", [])
	if defs is Array and not (defs as Array).is_empty():
		var keep: Array = []
		for t in defs:
			if not (t is Dictionary):
				keep.append(t)
				continue
			var t2: Dictionary = (t as Dictionary).duplicate(true)
			var acts = t2.get("then", [])
			if acts is Dictionary:
				acts = [acts]
			if acts is Array:
				var left: Array = []
				for a in acts:
					if a is Dictionary and ["win", "lose"].has(String((a as Dictionary).get("type", ""))):
						cut += 1
					else:
						left.append(a)
				t2["then"] = left
			keep.append(t2)
		w.map["triggers"] = keep
	st["cut"] = cut


## scen12b: with the map's rules on, Easy and Hard scale the map's own forces by the same rule and the same number as
## the scenario's own (ScenarioGen12._handicap): every side but the first is the opposition, and a group of n of one
## unit or building type becomes max(1, round(n x military)). Left as they are: anything with a tag (an objective, a
## way to lose or a map trigger may count it), units in a company or carrying cargo, buildings that are a
## headquarters or hold a garrison or an air field. Fewer: the last placed of the group are taken away before the
## match starts. More: copies stand on the nearest free ground next to the group. st.map_scaled = {mil, before, after}.
static func _scale_map_forces(w: SimWorld, st: Dictionary, d: Dictionary) -> void:
	var mil := float((d.get("difficulty", {}) as Dictionary).get("military", 1.0))
	if is_equal_approx(mil, 1.0):
		return
	var r := MapIO.read(String(w.cfg.map_file))
	if r.has("error"):
		return
	var sm := MapIO.slot_map(w.cfg)
	var free := {}   # "kind|fid|def|where" -> placed ids not yet matched
	for id in w.entities:
		var e: Dictionary = w.entities[id]
		var k := String(e.kind)
		if k == "unit" or k == "building":
			var key := "%s|%d|%s|%s" % [k, int(e.owner), String(e.def), str(e.cell) if k == "building" else str(e.pos)]
			if not free.has(key):
				free[key] = []
			free[key].append(int(id))
	var groups := {}
	var order: Array = []
	var unmatched := 0
	for me in r.scenario.get("entities", []):
		var slot := int(me.get("owner_slot", 0))
		if not sm.has(slot) or int(sm[slot]) == 0:
			continue
		var fid := int(sm[slot])
		var k := String(me.get("kind", "unit"))
		var def := String(me.get("def", ""))
		if not (k == "unit" or k == "building") or String(me.get("tag", "")) != "" or String(me.get("company_block", "")) != "":
			continue
		if k == "unit" and not (me.get("cargo", []) is Array and (me.get("cargo", []) as Array).is_empty()):
			continue
		if k == "building" and (bool(Content.building(def).get("is_hq", false)) or me.has("garrison") or me.has("hangars") or me.has("parked") or me.has("extra_strips")):
			continue
		var where := ""
		if k == "building":
			where = str(MapIO._v2i(me.get("cell", me.get("pos", [-1, -1]))))
		else:
			where = str(MapIO._v2(me.pos) if me.has("pos") else Vector2(MapIO._v2i(me.get("cell"))) + Vector2(0.5, 0.5))
		var ids: Array = free.get("%s|%d|%s|%s" % [k, fid, def, where], [])
		if ids.is_empty():
			unmatched += 1   # scen12br: not on the map at its point (MapIO could not place it); said in the report
			continue
		var id := int(ids.pop_front())
		if not w.entities.has(id) or String(w.entities[id].get("tag", "")) != "":
			continue
		var gk := "%s|%d|%s" % [k, fid, def]
		if not groups.has(gk):
			groups[gk] = []
			order.append(gk)
		groups[gk].append(id)
	var before := 0
	var after := 0
	for gk in order:
		var ids: Array = groups[gk]
		var n := ids.size()
		var want := maxi(1, int(round(float(n) * mil)))
		before += n
		after += n
		if want < n:
			after -= n - want
			for i in range(n - 1, want - 1, -1):
				_take_away(w, int(ids[i]))
		elif want > n:
			var taken := {}
			for i in want - n:
				var src: Dictionary = w.entities[int(ids[i % n])]
				if String(src.kind) == "unit":
					var mc := String(Content.unit(String(src.def)).get("move_class", "foot"))
					var c := _free_cell(w, w.cell_of(src.pos), mc, taken)
					if c.x < 0:
						continue
					taken[c] = true
					var nid := w.spawn_unit(String(src.def), int(src.owner), Vector2(c) + Vector2(0.5, 0.5))
					w.entities[nid].facing = float(src.get("facing", 0.0))
					after += 1
				else:
					var o := _free_lot(w, src.cell, int(src.size))
					if o.x < 0:
						continue
					var nid := w.spawn_building(String(src.def), int(src.owner), o, bool(src.get("built", true)))
					if nid >= 0:
						after += 1
						if src.has("facing_i"):
							w.entities[nid].facing_i = int(src.facing_i)
	if before > 0 or unmatched > 0:
		st["map_scaled"] = {"mil": mil, "before": before, "after": after, "unmatched": unmatched}


## A unit or building of the map taken away before the match starts (Easy): no wreck, no loss counted.
static func _take_away(w: SimWorld, id: int) -> void:
	var e: Dictionary = w.entities[id]
	w.entities.erase(id)
	if String(e.kind) == "building":
		Movement.on_footprint_changed(w, e.cell, int(e.size), false)


## The map point an `at` names, for one side.
static func point(w: SimWorld, at: Dictionary, side: int) -> Vector2:
	var own := Vector2(int(w.map.w) / 2, int(w.map.h) / 2)
	var foe := own
	if w.factions.has(side):
		own = Vector2(w.factions[side].spawn)
	var other := 1 if side == 0 else 0
	if w.factions.has(other):
		foe = Vector2(w.factions[other].spawn)
	var p := own
	match String(at.get("a", "own")):
		"foe": p = foe
		"mid": p = Vector2(int(w.map.w) / 2, int(w.map.h) / 2)
		"line": p = own.lerp(foe, float(at.get("f", 0.5)))
	var dd: Array = at.get("d", [0, 0])
	p += Vector2(float(dd[0]), float(dd[1]))
	return Vector2(clampf(p.x, 2.0, float(w.map.w) - 3.0), clampf(p.y, 2.0, float(w.map.h) - 3.0))


static func _place(w: SimWorld, st: Dictionary, a: Dictionary) -> void:
	var side := int(a.get("side", 0))
	if not w.factions.has(side):
		return
	var p := point(w, a.get("at", {}), side)
	var tag := String(a.get("tag", ""))
	var taken := {}
	if not SimWorld.Strike13.may_own(w, side, String(a.get("unit", a.get("building", "")))):
		return   # G13 slice 8
	for i in int(a.get("n", 1)):
		var id := -1
		if a.has("unit"):
			var mc := String(Content.unit(String(a.unit)).get("move_class", "foot"))
			var c := _free_cell(w, Vector2i(p), mc, taken)
			if c.x < 0:
				continue
			taken[c] = true
			id = w.spawn_unit(String(a.unit), side, Vector2(c) + Vector2(0.5, 0.5))
		else:
			var size := int(Content.building(String(a.building)).get("size", 2))
			var o := _free_lot(w, Vector2i(p), size)
			if o.x < 0:
				continue
			id = w.spawn_building(String(a.building), side, o, true)
		if id >= 0 and tag != "":
			w.entities[id]["tag12"] = tag
			if not st.tags.has(tag):
				st.tags[tag] = []
			st.tags[tag].append(id)


## Nearest cell to c a unit of this move class can stand on and no placed asset has taken. (-1, -1) when none.
static func _free_cell(w: SimWorld, c: Vector2i, mc: String, taken: Dictionary) -> Vector2i:
	for r in range(0, 12):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var q := c + Vector2i(dx, dy)
				if w.in_bounds(q) and not taken.has(q) and Terrain.passable(w.terrain_at(q), mc) and not _in_building(w, q):
					return q
	return Vector2i(-1, -1)


static func _in_building(w: SimWorld, q: Vector2i) -> bool:
	for id in w.entities:
		var e: Dictionary = w.entities[id]
		if String(e.kind) == "building":
			var o: Vector2i = e.cell
			var s := int(e.get("size", 1))
			if q.x >= o.x - 1 and q.y >= o.y - 1 and q.x <= o.x + s and q.y <= o.y + s:
				return true
	return false


## Nearest origin to c where a size x size building fits on buildable, empty ground. (-1, -1) when none.
static func _free_lot(w: SimWorld, c: Vector2i, size: int) -> Vector2i:
	for r in range(0, 14):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var o := c + Vector2i(dx, dy)
				var ok := true
				for y in range(o.y, o.y + size):
					for x in range(o.x, o.x + size):
						var q := Vector2i(x, y)
						if not w.in_bounds(q) or not Terrain.buildable(w.terrain_at(q)) or _in_building(w, q):
							ok = false
							break
					if not ok:
						break
				if ok:
					return o
	return Vector2i(-1, -1)


# ================================================================ run
## Called once a second (Morale's realism pass, tick % 20 == 17).
static func on_tick(w: SimWorld) -> void:
	if w.tick % SimWorld.TICK_RATE != 17:
		return
	var st: Dictionary = w.sys_state[KEY]
	if String(st.result) != "" or bool(w.match_state.get("ended", false)):
		return
	var d: Dictionary = w.cfg.scenario
	var side := int(d.get("player", 0))
	var open := 0
	for o in d.objectives:
		var rec: Dictionary = st.obj[String(o.id)]
		if String(rec.s) == "locked":
			var ready := true
			for n in o.get("needs", []):
				if String(st.obj[String(n)].s) != "done":
					ready = false
			if ready:
				rec.s = "active"
				w.emit("ObjectiveOpened", {"id": String(o.id), "text": String(o.text), "owner": side})
		if String(rec.s) == "active" and _met(w, st, o, rec, side):
			rec.s = "done"
			rec["tick"] = w.tick
			w.emit("ObjectiveDone", {"id": String(o.id), "text": String(o.text), "owner": side})
		if String(rec.s) != "done" and not bool(o.get("optional", false)):
			open += 1
	var lost := ""
	for f in d.get("fail", []):
		if _failed(w, st, f, side):
			lost = String(f.get("id", f.type))
			break
	if lost == "" and int(d.get("time_limit", 0)) > 0 and open > 0 and w.tick >= int(d.time_limit) * SimWorld.TICK_RATE:
		lost = "time"
	if lost == "" and open > 0 and ends_by(d) == "scenario" and _wiped_out(w, side):
		lost = "wiped_out"   # scen12b: no headquarters rule here, so a side with nothing left loses by the scenario
	if lost == "" and open > 0 and ends_by(d) == "scenario" and w.factions.has(side) and not bool(w.factions[side].get("alive", true)):
		lost = "side_out"   # scen12br: the player's side was put out some other way; the scenario records the loss
	if open == 0:
		_end(w, st, d, side, true, "")
		return
	var mr := map_rule(w)   # worldfix12: the map's own win rule, met before the objectives are done
	if not mr.is_empty():
		var team := _map_rule_team(w, mr)
		if team >= 0:
			_end(w, st, d, side, team == Victory.team_of(w, side), "map_rule")
			return
	if lost != "":
		_end(w, st, d, side, false, lost)


static func _met(w: SimWorld, st: Dictionary, o: Dictionary, rec: Dictionary, side: int) -> bool:
	match String(o.type):
		"destroy":
			var left := 0
			for id in st.tags.get(String(o.tag), []):
				if w.entities.has(int(id)):
					left += 1
			var total := (st.tags.get(String(o.tag), []) as Array).size()
			rec.p = snappedf(1.0 - float(left) / float(maxi(1, total)), 0.01)
			return left == 0
		"survive":
			rec.p = snappedf(minf(1.0, float(w.tick) / float(int(o.secs) * SimWorld.TICK_RATE)), 0.01)
			return w.tick >= int(o.secs) * SimWorld.TICK_RATE
		"reach":
			var n := _count_near(w, point(w, o.at, side), float(o.r), side, true, String(o.get("tag", "")))
			rec.p = snappedf(minf(1.0, float(n) / float(int(o.get("n", 1)))), 0.01)
			return n >= int(o.get("n", 1))
		"hold":
			var p := point(w, o.at, side)
			if _count_near(w, p, float(o.r), side, true, String(o.get("tag", ""))) > 0 and _count_near(w, p, float(o.r), side, false) == 0:
				rec["t"] = int(rec.get("t", 0)) + 1
			rec.p = snappedf(minf(1.0, float(int(rec.get("t", 0))) / float(int(o.secs))), 0.01)
			return int(rec.get("t", 0)) >= int(o.secs)
		"kills":
			var k := int((w.factions[side].get("stats", {}) as Dictionary).get("killed", 0)) - int(st.k0.get(side, 0))
			rec.p = snappedf(minf(1.0, float(k) / float(int(o.n))), 0.01)
			return k >= int(o.n)
		"mission":
			var done := 0
			for m in Ops12.record(w, side):
				if String(m.kind) == String(o.kind) and String(m.phase) == "done":
					done += 1
			rec.p = snappedf(minf(1.0, float(done) / float(int(o.get("n", 1)))), 0.01)
			return done >= int(o.get("n", 1))
		"stock":
			var have := int(w.factions[side].get(String(o.res), 0))
			rec.p = snappedf(minf(1.0, float(have) / float(int(o.n))), 0.01)
			return have >= int(o.n)
	return false


## scen12b: the side has no unit and no building left.
static func _wiped_out(w: SimWorld, side: int) -> bool:
	for id in w.entities:
		var e: Dictionary = w.entities[id]
		if int(e.owner) == side and (String(e.kind) == "unit" or String(e.kind) == "building"):
			return false
	return true


static func _failed(w: SimWorld, st: Dictionary, f: Dictionary, side: int) -> bool:
	match String(f.type):
		"lose":
			for id in st.tags.get(String(f.tag), []):
				if not w.entities.has(int(id)):
					return true
		"strength":
			if String(f.get("tag", "")) != "":
				var alive := 0
				for id in st.tags.get(String(f.tag), []):
					if w.entities.has(int(id)):
						alive += 1
				return alive < int(f.n)
			return w.units_of(side).size() < int(f.n)
		"survive":
			return false
	return false


## Own units (own = true) or enemy units and structures (own = false) within r of p.
static func _count_near(w: SimWorld, p: Vector2, r: float, side: int, own: bool, tag := "") -> int:
	var n := 0
	for id in w.entities:
		var e: Dictionary = w.entities[id]
		if String(e.kind) == "resource" or (e.pos as Vector2).distance_to(p) > r:
			continue
		if own:
			if int(e.owner) == side and String(e.kind) == "unit" and (tag == "" or String(e.get("tag12", "")) == tag):
				n += 1
		elif w.is_enemy(side, int(e.owner)) and String(e.kind) == "unit":
			n += 1
	return n


static func _end(w: SimWorld, st: Dictionary, d: Dictionary, side: int, won: bool, why: String) -> void:
	st.result = "won" if won else "lost"
	st.fail = why
	st.end_tick = w.tick
	st.score = score(w, side).total
	w.emit("ScenarioEnded", {"id": String(d.id), "owner": side, "won": won, "why": why, "score": int(st.score)})
	if won:
		Victory.force_win(w, side)
	else:
		for fid in w.factions:
			if w.is_enemy(side, int(fid)):
				Victory.force_win(w, int(fid))
				return


# ================================================================ read side
## Objective list for the HUD and the report: [{id, text, state, progress, optional, hint}], in definition order.
static func board(w: SimWorld) -> Array:
	var out: Array = []
	if not on(w):
		return out
	var st: Dictionary = w.sys_state[KEY]
	for o in w.cfg.scenario.objectives:
		var rec: Dictionary = st.obj[String(o.id)]
		out.append({"id": String(o.id), "text": String(o.text), "state": String(rec.s), "progress": float(rec.p),
			"optional": bool(o.get("optional", false)), "hint": String(o.get("hint", ""))})
	var mt := map_rule_text(w.cfg.get("map_win12", {}))
	if mt != "":   # worldfix12: the map's own win rule, last; met first, it ends the scenario
		var ended := String(st.fail) == "map_rule"
		out.append({"id": "map_rule", "text": "The map's win rule: %s. Met first, it ends the scenario" % mt,
			"state": ("done" if String(st.result) == "won" else "failed") if ended else "active", "progress": 0.0,
			"optional": false, "hint": "Whoever meets it first wins: you if it is you, the enemy if it is the enemy."})
	return out


## Score with every part named, so the player can see where it came from. Weights come from the definition
## (score: {...}); the defaults are DEFAULT_SCORE.
static func score(w: SimWorld, side: int) -> Dictionary:
	if not on(w):
		return {"total": 0, "parts": []}
	var st: Dictionary = w.sys_state[KEY]
	var d: Dictionary = w.cfg.scenario
	var W: Dictionary = DEFAULT_SCORE.duplicate()
	for k in (d.get("score", {}) as Dictionary):
		W[k] = d.score[k]
	var req := 0
	var opt := 0
	for o in d.objectives:
		if String(st.obj[String(o.id)].s) == "done":
			if bool(o.get("optional", false)):
				opt += 1
			else:
				req += 1
	var parts := [
		{"what": "Objectives done", "n": req, "points": req * int(W.objective)},
		{"what": "Optional objectives done", "n": opt, "points": opt * int(W.optional)},
	]
	var end := int(st.end_tick) if int(st.end_tick) >= 0 else w.tick
	var secs := int(end / SimWorld.TICK_RATE)
	var tb := 0
	if String(st.result) == "won" and int(W.par_secs) > 0:
		tb = int(round(float(W.time_bonus) * clampf(1.0 - float(secs) / float(int(W.par_secs)), 0.0, 1.0)))
	parts.append({"what": "Time bonus (won inside %d s)" % int(W.par_secs), "n": secs, "points": tb})
	var alive := w.units_of(side).size()
	parts.append({"what": "Units still alive", "n": alive, "points": alive * int(W.survivor)})
	var total := 0
	for p in parts:
		total += int(p.points)
	return {"total": total, "parts": parts}


## Lines for the after-action report.
static func report_lines(w: SimWorld, side: int) -> Array:
	var out: Array = []
	if not on(w):
		return out
	var st: Dictionary = w.sys_state[KEY]
	var d: Dictionary = w.cfg.scenario
	var res := String(st.result)
	out.append("%s: %s" % [String(d.name), "won" if res == "won" else ("lost" if res == "lost" else "not finished")])
	if String(st.fail) == "map_rule":   # worldfix12: say what ended it
		out.append("Ended by the map's win rule (%s): %s" % [map_rule_text(w.cfg.get("map_win12", {})), "you met it first" if res == "won" else "the enemy met it first"])
	elif String(st.fail) == "wiped_out":   # scen12b
		out.append("Lost: your side had no units and no buildings left")
	elif String(st.fail) == "side_out":   # scen12br
		out.append("Lost: your side was put out of the match")
	elif res == "" and bool(w.match_state.get("ended", false)):
		out.append("The match ended (%s) before the scenario's objectives decided it" % String(w.match_state.get("reason", "")))
	out.append(ends_text(d, w.cfg.has("map_win12")))   # scen12b: who decides the end
	var ms: Dictionary = st.get("map_scaled", {})
	if not ms.is_empty():   # scen12b: the difficulty scaled the map's own forces too
		out.append("Difficulty: the map's own computer forces x%s, %d before, %d now (tagged ones are never scaled)" % [str(snappedf(float(ms.mil), 0.01)), int(ms.before), int(ms.after)])
		if int(ms.get("unmatched", 0)) > 0:   # scen12br: never skipped without a word
			out.append("Difficulty: %d of the map's computer units or buildings could not be placed where the map puts them, so they were not scaled" % int(ms.unmatched))
	for b in board(w):
		out.append("%s %s%s" % ["[done]" if String(b.state) == "done" else "[open]", String(b.text), " (optional)" if bool(b.optional) else ""])
	var sc := score(w, side)
	for p in sc.parts:
		out.append("%s: %d, %d points" % [String(p.what), int(p.n), int(p.points)])
	out.append("Score: %d" % int(sc.total))
	return out


# ================================================================ files (G12 close-out: the scenario writer)
## Scenarios the player writes (presentation/menu/scenario_writer12.gd) are kept as plain JSON files of a definition,
## one per scenario, in USER_DIR. The Scenarios screen lists them under My scenarios.
const USER_DIR := "user://scenarios"


## Whole-number floats become integers (JSON reads every number back as a float), so a definition hashes the same
## before it is saved and after it is loaded.
static func normalize(v):
	if typeof(v) == TYPE_FLOAT and is_finite(v) and v == floorf(v) and absf(v) < 1.0e15:
		return int(v)
	if v is Dictionary:
		var d := {}
		for k in v:
			d[k] = normalize(v[k])
		return d
	if v is Array:
		var a: Array = []
		for x in v:
			a.append(normalize(x))
		return a
	return v


## A name made safe for an id and a file name: lower-case letters, digits and _, at most 40 characters.
static func slug(text: String) -> String:
	var out := ""
	for ch in text.to_lower():
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9"):
			out += ch
		elif out != "" and not out.ends_with("_"):
			out += "_"
	out = out.trim_suffix("_").substr(0, 40)
	return out if out != "" else "scenario"


## The file a scenario id is kept in.
static func path_for(id: String, dir := USER_DIR) -> String:
	return dir.path_join(slug(id) + ".json")


## An id for a new scenario that no file in the folder uses yet: my_<name>, then my_<name>_2, _3 ...
static func free_id(scenario_name: String, dir := USER_DIR) -> String:
	var base := "my_" + slug(scenario_name)
	var id := base
	var k := 2
	while FileAccess.file_exists(path_for(id, dir)):
		id = "%s_%d" % [base, k]
		k += 1
	return id


## Writes a definition to a file, making the folder if needed. "" or the reason it failed, in plain words.
static func save_file(d: Dictionary, path: String) -> String:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if not DirAccess.dir_exists_absolute(path.get_base_dir()):
		return "Could not make the folder %s." % ProjectSettings.globalize_path(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return "Could not write %s." % ProjectSettings.globalize_path(path)
	f.store_string(JSON.stringify(normalize(d), "  ", true))
	f.close()
	return ""


## The definition in a file, or {error: the reason in plain words}.
static func load_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"error": "There is no scenario file %s." % path.get_file()}
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(path)) != OK:
		return {"error": "%s cannot be read: line %d is not valid JSON." % [path.get_file(), j.get_error_line()]}
	if not (j.data is Dictionary):
		return {"error": "%s is not a scenario file." % path.get_file()}
	return normalize(j.data)


## Removes a scenario file of the folder (My scenarios: Delete, after the player said yes). "" or the reason it was
## not removed, in plain words. Only a .json file directly in dir is removed.
static func delete_file(path: String, dir := USER_DIR) -> String:
	if not path.ends_with(".json") or path.get_base_dir().simplify_path() != dir.simplify_path():
		return "%s is not a file of the scenarios folder." % path.get_file()
	if not FileAccess.file_exists(path):
		return "There is no scenario file %s." % path.get_file()
	if DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) != OK:
		return "Could not remove %s." % ProjectSettings.globalize_path(path)
	return ""


## A copy of a definition for My scenarios (a template made by ScenarioGen12.make, or a written one): the new name,
## a free id from it, family "mine", and the difficulty as a preset only (its scaling is applied when it starts).
static func copy_of(d: Dictionary, new_name: String, dir := USER_DIR) -> Dictionary:
	var c: Dictionary = d.duplicate(true)
	c["name"] = new_name
	c["id"] = free_id(new_name, dir)
	c["family"] = "mine"
	c["difficulty"] = {"preset": String((d.get("difficulty", {}) as Dictionary).get("preset", "normal"))}
	c.erase("generator")
	if not c.has("ends_by"):
		c["ends_by"] = "scenario"   # scen12b: a new written scenario always reaches its own end (a copy keeps its own choice)
	return normalize(c)


## Every scenario file in a folder, by name: [{path, id, name, brief, problems}], or {path, id: "", name, error} for a
## file that cannot be read. A missing folder gives [].
static func list_files(dir := USER_DIR) -> Array:
	var out: Array = []
	if not DirAccess.dir_exists_absolute(dir):
		return out
	for fn in DirAccess.get_files_at(dir):
		if not String(fn).ends_with(".json"):
			continue
		var p := dir.path_join(String(fn))
		var d := load_file(p)
		if d.has("error"):
			out.append({"path": p, "id": "", "name": String(fn).get_basename(), "error": String(d.error)})
		else:
			out.append({"path": p, "id": String(d.get("id", "")), "name": String(d.get("name", String(fn).get_basename())),
				"brief": String(d.get("brief", "")), "problems": problems(d)})
	out.sort_custom(func(a, b): return String(a.name).naturalnocasecmp_to(String(b.name)) < 0)
	return out


## Every problem with a definition and with the match it sets up, as plain sentences: validate() plus forces on a
## side that does not exist, a first side left to the computer, and the first match setup problem SimWorld finds
## (map, sides, factions, stages, teams, match options). Empty = it can be played.
static func problems(d) -> Array:
	var out := validate(d)
	if not (d is Dictionary):
		return out
	var sides = d.get("sides", [])
	if not (sides is Array):
		out.append("sides must be a list.")
		return out
	for a in d.get("assets", []):
		if a is Dictionary and (int(a.get("side", 0)) < 0 or int(a.get("side", 0)) >= (sides as Array).size()):
			out.append("Asset '%s' belongs to side %d, but the scenario has %d sides." % [String(a.get("unit", a.get("building", ""))),
				int(a.get("side", 0)) + 1, (sides as Array).size()])
	if not (sides as Array).is_empty() and sides[0] is Dictionary and bool(sides[0].get("ai", false)):
		out.append("The first side is yours; it cannot be played by the computer.")
	var sv = d.get("services", {})
	if not (sv is Dictionary) or not (sv.get("env", {}) is Dictionary) or not (d.get("doctrine", {}) is Dictionary):
		return out
	var why := SimWorld.validate_config(config(d))
	if why != "" and not why.begins_with("scenario:"):
		out.append(why)
	return out
