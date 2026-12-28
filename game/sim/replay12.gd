extends RefCounted
## G12 slice 9: replay recording (docs/g12/SCENARIOS_AND_REPLAY.md).
## A replay is the match config plus every order that came from outside the simulation (players), each with the tick
## it was applied on, plus a state hash every so often. Playing it back runs the same match again from the start and
## feeds the same orders in at the same ticks; the hashes prove the rerun is the same match.
##
## It is not part of the match state: recording never changes a match or its hash, and a replay is not a save.
##   rec = {header: {schema, cfg, seed, content_hash, scenario_hash, started},
##          cmds: [{tick, cmd}],                 orders in the order they were given
##          marks: [{tick, hash}],               state hash checkpoints
##          trailer: {tick, hash, ended, winner_team, reason}}
## Seeking is by rerun: play(rec, tick) runs from the start to that tick. There are no rewind snapshots yet.

const Scenario12 = preload("res://sim/systems/scenario12.gd")

const SCHEMA := 1
const MARK_EVERY := 600        # ticks between hash checkpoints (30 s)
const MAGIC := "AOMW-REPLAY-12"
const CONTENT13 := "res://sim/systems/content13.gd"   # loaded guarded: slice 1 lands it beside this file
const MARK_MAX_ENTITIES := 3000   # above this a full state hash is too slow to take mid-match; the trailer hash still is


## Starts recording a match. Call right after SimWorld.new_match, before the first step.
static func start(w: SimWorld, mark_every := MARK_EVERY) -> Dictionary:
	var rec := {
		"header": {"schema": SCHEMA, "cfg": w.cfg.duplicate(true), "seed": int(w.seed_value), "content_hash": content_hash(),
			"units_hash": units_hash(), "scenario_hash": Scenario12.hash_of(w.cfg.scenario) if w.cfg.has("scenario") else "", "started": int(w.tick),
			"mark_every": maxi(1, mark_every)},
		"cmds": [], "marks": [], "trailer": {},
	}
	if bool(w.cfg.get("strike13", false)):
		rec.header["strike_hash"] = SimWorld.Strike13.data_hash()   # G13 slice 8
	w.rec12 = rec
	return rec


static func recording(w: SimWorld) -> bool:
	return w.rec12 != null


## World hook: an order submitted from outside a step (a player, not the sim's own AI).
static func on_submit(w: SimWorld, c: Dictionary) -> void:
	var cc := c.duplicate(true)
	cc.erase("id")
	(w.rec12.cmds as Array).append({"tick": int(c.tick), "cmd": cc})


## World hook: end of every step while recording.
static func on_step(w: SimWorld) -> void:
	var rec: Dictionary = w.rec12
	if w.tick % int(rec.header.mark_every) == 0 and w.entities.size() <= MARK_MAX_ENTITIES:
		(rec.marks as Array).append({"tick": int(w.tick), "hash": w.state_hash()})
	if bool(w.match_state.get("ended", false)) and (rec.trailer as Dictionary).is_empty():
		finish(w)


## Closes the recording (match end, or the player leaving). Safe to call twice.
static func finish(w: SimWorld) -> Dictionary:
	if w.rec12 == null:
		return {}
	var rec: Dictionary = w.rec12
	rec.trailer = {"tick": int(w.tick), "hash": w.state_hash(), "ended": bool(w.match_state.get("ended", false)),
		"winner_team": int(w.match_state.get("winner_team", -1)), "reason": String(w.match_state.get("reason", ""))}
	return rec


## A hash of the game rules and unit data a replay was made with. A replay only reruns on the same content.
static func content_hash() -> String:
	Content.load_all()
	return JSON.stringify(Content.rules(), "", true).sha256_text()


## G13 (C10): a hash of every unit definition (G12 table plus the G13 part), each def's "name" left out so a rename
## does not break old replays. Recorded in the header; check() compares it only when the header has the key.
static func units_hash() -> String:
	Content.load_all()
	var part := {}
	if ResourceLoader.exists(CONTENT13):
		var c13 = load(CONTENT13)
		if c13 != null and c13.has_method("units_hash_part"):
			part = c13.units_hash_part()
	return units_hash_of(Content.table("units"), part)


## Pure: the hash of a unit table and a G13 part (both are copied, never changed).
static func units_hash_of(units: Dictionary, part := {}) -> String:
	return JSON.stringify({"units": _without_names(units), "g13": _without_names(part)}, "", true).sha256_text()


static func _without_names(table: Dictionary) -> Dictionary:
	var out := {}
	for k in table:
		var d = table[k]
		if d is Dictionary:
			d = (d as Dictionary).duplicate(true)
			d.erase("name")
		out[k] = d
	return out


## Why a replay cannot be played ("" = it can).
static func check(rec) -> String:
	if not (rec is Dictionary) or not rec.has("header") or not rec.has("cmds"):
		return "Not a replay."
	if int(rec.header.get("schema", 0)) != SCHEMA:
		return "This replay was made by another version of the recorder."
	if String(rec.header.get("content_hash", "")) != content_hash():
		return "This replay was made with different game data and cannot be rerun."
	if rec.header.has("units_hash") and String(rec.header.units_hash) != units_hash():
		return "This replay was made with different unit data and cannot be rerun."
	if rec.header.has("strike_hash") and String(rec.header.strike_hash) != SimWorld.Strike13.data_hash():
		return "This replay was made with different unit data and cannot be rerun."
	var why := SimWorld.validate_config(rec.header.cfg)
	if why != "":
		return "The replay's match setup is not valid here: %s" % why
	return ""


## Reruns a replay. upto = the tick to stop at (-1 = the replay's last tick).
## Returns {ok, why, world, tick, checked (hash checkpoints compared), bad_tick (-1 or the first mismatch)}.
static func play(rec: Dictionary, upto := -1) -> Dictionary:
	var why := check(rec)
	if why != "":
		return {"ok": false, "why": why, "world": null, "tick": 0, "checked": 0, "bad_tick": -1}
	var w := SimWorld.new_match((rec.header.cfg as Dictionary).duplicate(true))
	var last := int((rec.trailer as Dictionary).get("tick", 0))
	if last <= 0:
		for c in rec.cmds:
			last = maxi(last, int(c.tick))
		for m in rec.marks:
			last = maxi(last, int(m.tick))
	var stop := last if upto < 0 else mini(upto, last)
	var p := player(rec)
	var checked := 0
	var bad := -1
	var marks := {}
	for m in rec.marks:
		marks[int(m.tick)] = String(m.hash)
	while w.tick < stop:
		feed(w, p)
		w.step()
		if marks.has(w.tick):
			checked += 1
			if bad < 0 and w.state_hash() != String(marks[w.tick]):
				bad = w.tick
		if bool(w.match_state.get("ended", false)):
			break
	var tr: Dictionary = rec.trailer
	if bad < 0 and upto < 0 and not tr.is_empty() and w.tick == int(tr.tick):
		checked += 1
		if w.state_hash() != String(tr.hash):
			bad = w.tick
	return {"ok": bad < 0, "why": "" if bad < 0 else "The rerun stopped matching the recording at tick %d." % bad,
		"world": w, "tick": w.tick, "checked": checked, "bad_tick": bad}


## A cursor over a replay's orders, for feeding them into a live rerun one step at a time (the viewer does this).
static func player(rec: Dictionary) -> Dictionary:
	return {"rec": rec, "i": 0}


## Submits every recorded order due on the next tick. Call before each step of the rerun.
static func feed(w: SimWorld, p: Dictionary) -> int:
	var cmds: Array = p.rec.cmds
	var n := 0
	while int(p.i) < cmds.size() and int(cmds[int(p.i)].tick) <= w.tick + 1:
		var c: Dictionary = (cmds[int(p.i)].cmd as Dictionary).duplicate(true)
		c.tick = int(cmds[int(p.i)].tick)
		w.submit(c)
		p.i = int(p.i) + 1
		n += 1
	return n


static func save(rec: Dictionary, path: String) -> String:
	var dir := path.get_base_dir()
	if dir != "" and not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return "Cannot write %s." % path
	f.store_var({"magic": MAGIC, "rec": rec})
	f.close()
	return ""


## The replay in a file, or {} when it is missing or not a replay.
static func load_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var v = f.get_var()
	f.close()
	if not (v is Dictionary) or String(v.get("magic", "")) != MAGIC or not (v.get("rec") is Dictionary):
		return {}
	return v.rec


## One line about a replay for a list: map, length, how it ended.
static func summary(rec: Dictionary) -> String:
	var tr: Dictionary = rec.get("trailer", {})
	var t := int(tr.get("tick", 0))
	var s := int(t / SimWorld.TICK_RATE)
	var how := "not finished"
	if bool(tr.get("ended", false)):
		how = "team %d won (%s)" % [int(tr.get("winner_team", -1)) + 1, String(tr.get("reason", ""))]
	var name := String((rec.header.cfg as Dictionary).get("map", ""))
	if (rec.header.cfg as Dictionary).has("scenario"):
		name = String(rec.header.cfg.scenario.get("name", name))
	return "%s, %d:%02d, %d orders, %s" % [name, int(s / 60), s % 60, (rec.cmds as Array).size(), how]
