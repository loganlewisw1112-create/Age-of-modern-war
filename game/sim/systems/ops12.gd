extends RefCounted
## G12 slice 8: special operations missions in every mode (docs/g12/MAPS_AND_MODES.md).
## Off unless the match config has `ops: true`; a match without it creates no state and hashes as before.
##
## A mission is a small party of foot soldiers (2 to 6) sent to do one job and come back:
##   raid      walk to an enemy building, set charges, pull back; the charges go off after the fuse
##   sabotage  walk to an enemy production building and wreck its machinery: it builds nothing for a while
##   recon     walk to a point, watch: every enemy near it is marked (seen through fog) for a while
## Phases: travel -> work -> return -> done. A mission fails when the whole party is dead; it is called off when the
## player gives the party any other order (on_applied), or with ops12_cancel.
##
## Commands (world.gd COMMANDS):
##   ops12_start  {issuer, unit_ids:[...], kind: raid|sabotage|recon, target_id (raid, sabotage), target:[x,y] (recon)}
##   ops12_cancel {issuer, mission}
## State (w.sys_state.ops12): {next, m: [mission], log: [finished mission]}.
##   mission: {id, fid, kind, units:[ids], phase, target_id, pos, home, until, lost, result}
## Numbers are provisional (content/g12/rules_g12_ops.json).

const Movement = preload("res://sim/systems/movement.gd")
const Soldiers12 = preload("res://sim/systems/soldiers12.gd")

const KEY := "ops12"
const KINDS := ["raid", "sabotage", "recon"]
const KIND_NAME := {"raid": "Raid", "sabotage": "Sabotage", "recon": "Reconnaissance"}
const PHASE_NAME := {"travel": "moving to the target", "work": "at work", "return": "coming back", "done": "done",
	"failed": "lost", "cancelled": "called off"}
const ENDS := ["done", "failed", "cancelled"]
## Player orders that end a mission for the party they are given to.
const TAKEOVER := ["move", "attack_move", "attack", "stop", "patrol", "guard", "hold", "load", "garrison"]


static func rules() -> Dictionary:
	return Content.rules().get("g12_ops", {})


static func enabled(w: SimWorld) -> bool:
	return bool(w.cfg.get("ops", false))


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


static func setup(w: SimWorld) -> void:
	if enabled(w) and not w.sys_state.has(KEY):
		w.sys_state[KEY] = {"next": 1, "m": [], "log": []}


static func _st(w: SimWorld) -> Dictionary:
	return w.sys_state[KEY]


## Running missions of one side (copies are not made: read-only for callers).
static func missions(w: SimWorld, fid: int) -> Array:
	var out: Array = []
	if on(w):
		for m in _st(w).m:
			if int(m.fid) == fid:
				out.append(m)
	return out


## Finished missions of one side, oldest first.
static func record(w: SimWorld, fid: int) -> Array:
	var out: Array = []
	if on(w):
		for m in _st(w).log:
			if int(m.fid) == fid:
				out.append(m)
	return out


## The running mission a unit is on ({} when none).
static func mission_of(w: SimWorld, uid: int) -> Dictionary:
	if on(w):
		for m in _st(w).m:
			if (m.units as Array).has(uid):
				return m
	return {}


## One line for a unit's info card ("" when it is on no mission).
static func line(w: SimWorld, uid: int) -> String:
	var m := mission_of(w, uid)
	if m.is_empty():
		return ""
	return "%s: %s" % [KIND_NAME[String(m.kind)], PHASE_NAME[String(m.phase)]]


static func _party(w: SimWorld, cmd: Dictionary) -> Array:
	var out: Array = []
	var seen := {}
	for id in cmd.get("unit_ids", []):
		var e = w.entities.get(int(id))
		if e == null or seen.has(int(id)) or int(e.owner) != int(cmd.issuer) or not Soldiers12.is_soldier(e):
			continue
		if not mission_of(w, int(id)).is_empty():
			continue
		seen[int(id)] = true
		out.append(e)
	return out


static func _cost(kind: String) -> Dictionary:
	return {"credits": int(rules().get(kind, {}).get("cost", 0))}


static func validate_command(w: SimWorld, cmd: Dictionary) -> String:
	if not on(w):
		return "Special operations are off in this match."
	var fid := int(cmd.issuer)
	match String(cmd.type):
		"ops12_start":
			var kind := String(cmd.get("kind", ""))
			if not KINDS.has(kind):
				return "Unknown mission."
			var R := rules()
			var n := _party(w, cmd).size()
			if n < int(R.get("party_min", 2)):
				return "A mission needs at least %d foot soldiers who are not already on one." % int(R.get("party_min", 2))
			if n > int(R.get("party_max", 6)):
				return "A mission party is at most %d soldiers." % int(R.get("party_max", 6))
			if missions(w, fid).size() >= int(R.get("max_running", 3)):
				return "Too many missions are already running."
			if kind == "recon":
				var t = cmd.get("target")
				if not (t is Array) or (t as Array).size() != 2:
					return "Pick a point to watch."
				var c := Vector2i(int(t[0]), int(t[1]))
				if c.x < 0 or c.y < 0 or c.x >= int(w.map.w) or c.y >= int(w.map.h):
					return "That point is off the map."
			else:
				var b = w.entities.get(int(cmd.get("target_id", -1)))
				if b == null or String(b.kind) != "building" or not w.is_enemy(fid, int(b.owner)):
					return "Pick an enemy building."
				if kind == "sabotage" and not Content.building(b.def).has("produces"):
					return "Sabotage needs a building that produces something."
			return w.can_afford(fid, _cost(kind))
		"ops12_cancel":
			for m in missions(w, fid):
				if int(m.id) == int(cmd.get("mission", -1)):
					return ""
			return "No such mission."
	return "Unknown order."


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	var st := _st(w)
	var fid := int(cmd.issuer)
	match String(cmd.type):
		"ops12_start":
			var kind := String(cmd.kind)
			if not w.spend(fid, _cost(kind), "ops12"):
				return
			var party := _party(w, cmd)
			var ids: Array = []
			var home := Vector2.ZERO
			for e in party:
				ids.append(int(e.id))
				home += e.pos as Vector2
			home /= float(party.size())
			var pos: Vector2
			var tid := -1
			if kind == "recon":
				pos = Vector2(float(cmd.target[0]) + 0.5, float(cmd.target[1]) + 0.5)
			else:
				tid = int(cmd.target_id)
				pos = w.entities[tid].pos
			var m := {"id": int(st.next), "fid": fid, "kind": kind, "units": ids, "phase": "travel", "target_id": tid,
				"pos": pos, "home": home, "until": 0, "lost": 0, "result": "", "start": w.tick, "size": ids.size()}
			st.next = int(st.next) + 1
			st.m.append(m)
			_send(w, m, pos)
			w.emit("OpsStarted", {"mission": int(m.id), "owner": fid, "kind": kind, "units": ids.duplicate(), "pos": pos})
		"ops12_cancel":
			for m in st.m:
				if int(m.fid) == fid and int(m.id) == int(cmd.mission):
					_finish(w, m, "cancelled", "Called off.")
					return


## Any other order to a soldier on a mission takes that soldier off it; a party left empty is called off.
static func on_applied(w: SimWorld, cmd: Dictionary) -> void:
	if not on(w) or not TAKEOVER.has(String(cmd.type)):
		return
	var st := _st(w)
	for id in cmd.get("unit_ids", []):
		for m in st.m:
			if (m.units as Array).has(int(id)):
				(m.units as Array).erase(int(id))
	for m in (st.m as Array).duplicate():
		if (m.units as Array).is_empty() and not ENDS.has(String(m.phase)):
			_finish(w, m, "cancelled", "The party was given other orders.")


static func _alive(w: SimWorld, m: Dictionary) -> Array:
	var out: Array = []
	for id in m.units:
		var e = w.entities.get(int(id))
		if e != null and float(e.get("hp", 0.0)) > 0.0:
			out.append(e)
	return out


static func _send(w: SimWorld, m: Dictionary, goal: Vector2) -> void:
	for e in _alive(w, m):
		Movement.order_move(w, e, goal)


static func _finish(w: SimWorld, m: Dictionary, phase: String, result: String) -> void:
	var st := _st(w)
	m.phase = phase
	m.result = result
	m["end"] = w.tick
	m["back"] = _alive(w, m).size()
	(st.m as Array).erase(m)
	st.log.append(m)
	if (st.log as Array).size() > int(rules().get("log_max", 40)):
		st.log.pop_front()
	w.emit("OpsEnded", {"mission": int(m.id), "owner": int(m.fid), "kind": String(m.kind), "phase": phase, "result": result})


## Called once a second (Morale's realism pass, tick % 20 == 13).
static func on_tick(w: SimWorld) -> void:
	if w.tick % SimWorld.TICK_RATE != 13:
		return
	var st := _st(w)
	_fuses(w, st)
	if (st.m as Array).is_empty():
		return
	var R := rules()
	for m in (st.m as Array).duplicate():
		var party := _alive(w, m)
		var gone := (m.units as Array).size() - party.size()
		if gone > 0:
			m.lost = int(m.lost) + gone
			var keep: Array = []
			for e in party:
				keep.append(int(e.id))
			m.units = keep
		if party.is_empty():
			_finish(w, m, "failed", "The whole party was lost.")
			continue
		var K: Dictionary = R.get(String(m.kind), {})
		match String(m.phase):
			"travel":
				var tgt = w.entities.get(int(m.target_id)) if int(m.target_id) >= 0 else null
				if String(m.kind) != "recon" and tgt == null:
					m.phase = "return"
					m.result = "The target was already gone."
					_send(w, m, m.home)
					continue
				var reach := float(K.get("reach", 3.0)) + (float(tgt.get("size", 1)) * 0.5 if tgt != null else 0.0)
				if _near(party, m.pos, reach):
					m.phase = "work"
					m.until = w.tick + int(float(K.get("work_secs", 6)) * SimWorld.TICK_RATE)
					w.emit("OpsPhase", {"mission": int(m.id), "owner": int(m.fid), "phase": "work"})
				else:
					_nudge(w, party, m.pos)
			"work":
				if w.tick < int(m.until):
					continue
				_work(w, m, party, K)
				m.phase = "return"
				_send(w, m, m.home)
				w.emit("OpsPhase", {"mission": int(m.id), "owner": int(m.fid), "phase": "return"})
			"return":
				if _near(party, m.home, float(R.get("home_reach", 3.5))):
					for e in party:
						e.order = {"type": "idle"}
					_finish(w, m, "done", String(m.result) if String(m.result) != "" else "Done.")
				else:
					_nudge(w, party, m.home)


static func _near(party: Array, pos: Vector2, reach: float) -> bool:
	for e in party:
		if (e.pos as Vector2).distance_to(pos) <= reach:
			return true
	return false


## A soldier who stopped short (blocked, pushed, finished an old path) is sent on again.
static func _nudge(w: SimWorld, party: Array, goal: Vector2) -> void:
	for e in party:
		if String((e.get("order", {}) as Dictionary).get("type", "idle")) == "idle":
			Movement.order_move(w, e, goal)


static func _work(w: SimWorld, m: Dictionary, party: Array, K: Dictionary) -> void:
	var st := _st(w)
	var fid := int(m.fid)
	match String(m.kind):
		"raid":
			if not st.has("fuse"):
				st["fuse"] = []
			st.fuse.append({"t": w.tick + int(float(K.get("fuse_secs", 5)) * SimWorld.TICK_RATE), "target": int(m.target_id),
				"fid": fid, "dmg": float(K.get("damage", 900)), "by": int(party[0].id), "mission": int(m.id)})
			m.result = "Charges set."
		"sabotage":
			var b = w.entities.get(int(m.target_id))
			if b != null:
				b["sab12"] = w.tick + int(float(K.get("down_secs", 90)) * SimWorld.TICK_RATE)
				w.emit("Sabotaged", {"id": int(b.id), "owner": int(b.owner), "by": fid, "until": int(b.sab12)})
				m.result = "Production stopped for %d seconds." % int(K.get("down_secs", 90))
			else:
				m.result = "The target was already gone."
		"recon":
			var rad := float(K.get("radius", 10.0))
			var until := w.tick + int(float(K.get("mark_secs", 60)) * SimWorld.TICK_RATE)
			var team := int(w.factions[fid].get("team", fid))
			var n := 0
			var ids: Array = w.entities.keys()
			ids.sort()
			for id in ids:
				var e: Dictionary = w.entities[id]
				if w.is_enemy(fid, int(e.owner)) and (e.pos as Vector2).distance_to(m.pos) <= rad:
					e["marked_until"] = until
					e["marked_team"] = team
					n += 1
			w.emit("ReconReport", {"mission": int(m.id), "owner": fid, "pos": m.pos, "marked": n})
			m.result = "%d enemy positions marked." % n


static func _fuses(w: SimWorld, st: Dictionary) -> void:
	if not st.has("fuse"):
		return
	var rest: Array = []
	for f in st.fuse:
		if w.tick < int(f.t):
			rest.append(f)
			continue
		var t = w.entities.get(int(f.target))
		if t == null:
			continue
		var dmg := float(f.dmg)
		t.hp = snappedf(float(t.hp) - dmg, 0.01)
		t["last_hit_tick"] = w.tick
		w.emit("Damage", {"shooter": int(f.by), "target": int(t.id), "amount": dmg, "weapon": "ops12_charge"})
		w.emit("RaidCharge", {"mission": int(f.mission), "owner": int(f.fid), "target": int(t.id), "pos": t.pos})
		var killed := float(t.hp) <= 0.0
		if killed:
			w.destroy(int(t.id), "raid", int(f.fid))
		for m in (st.m as Array) + (st.log as Array):
			if int(m.id) == int(f.mission):
				m.result = "Target destroyed." if killed else "Target damaged."
	if rest.is_empty():
		st.erase("fuse")
	else:
		st.fuse = rest


## True while a sabotaged building's machinery is down (Production.tick). Clears the flag when it ends.
static func sabotaged(w: SimWorld, b: Dictionary) -> bool:
	if not b.has("sab12"):
		return false
	if w.tick < int(b.sab12):
		return true
	b.erase("sab12")
	return false
