extends RefCounted
## G12 slice 8: weather, seasons and day and night in every mode (docs/g12/MAPS_AND_MODES.md).
## Runs only when the match config has an `env` entry: {clock: bool, season: "summer" | "winter" | "mud" | "storm"}.
## A match without it keeps no state and gives no entity a new field, so its state and hash are as before.
## Numbers: content/g12/rules_g12_env.json.
##
##   clock    the Last Protocol day and night clock (Tod71, Night71) runs in this match too, starting at day.
##            At night soldiers without night vision who are not lit shoot worse; the view darkens.
##   winter   rivers are frozen: every river cell is a crossing for foot and vehicles (as slow as a ford).
##            Deep water and the sea stay open. Boats that need a river have none.
##   mud      vehicles off a road, bridge or rail are slowed (entity field mud12, read by Morale's speed pass).
##   storm    storms come and go. In a storm aircraft take no new orders (they are grounded) and everyone sees less.
##
## State (w.sys_state.env12, saved): {clock, season, ice, storm_until, next_storm}.
## Hooks: SimWorld.new_match -> setup; Morale.tick -> on_tick; Status.sight_mult -> sight_mult;
## SimWorld._common_validate -> ground_filter; Tod71 / Night71 active() -> clock_on.

const KEY := "env12"
const SEASONS := ["summer", "winter", "mud", "storm"]
const PHASE_NAMES := {"day": "Day", "dusk": "Dusk", "night": "Night", "dawn": "Dawn"}


static func rules() -> Dictionary:
	return Content.rules().get("g12_env", {})


static func validate(env) -> String:
	if not (env is Dictionary):
		return "env must be a table."
	if env.has("clock") and typeof(env.clock) != TYPE_BOOL:
		return "env.clock must be true or false."
	if env.has("season") and not SEASONS.has(String(env.season)):
		return "Unknown season '%s'." % String(env.season)
	return ""


static func on(w: SimWorld) -> bool:
	return w.sys_state.has(KEY)


static func clock_on(w: SimWorld) -> bool:
	var s = w.sys_state.get(KEY)
	return s != null and bool(s.clock)


static func season(w: SimWorld) -> String:
	var s = w.sys_state.get(KEY)
	return String(s.season) if s != null else "summer"


static func storm(w: SimWorld) -> bool:
	var s = w.sys_state.get(KEY)
	return s != null and int(s.storm_until) > w.tick


## Called from SimWorld.new_match after the map exists and before the navigation grid is built.
static func setup(w: SimWorld) -> void:
	var env = w.cfg.get("env")
	if not (env is Dictionary) or w.sys_state.has(KEY):
		return
	var R := rules()
	var s := {"clock": bool(env.get("clock", false)), "season": String(env.get("season", "summer")), "ice": 0,
		"storm_until": 0, "next_storm": 0}
	w.sys_state[KEY] = s
	if String(s.season) == "winter":
		var t: PackedByteArray = w.map.terrain
		var n := 0
		for i in t.size():
			if t[i] == Terrain.WATER:
				t[i] = Terrain.FORD
				n += 1
		w.map.terrain = t
		s.ice = n
	if String(s.season) == "storm":
		s.next_storm = int(float(R.get("storm", {}).get("first_secs", 60)) * SimWorld.TICK_RATE)
	if bool(s.clock) and not w.sys_state.has("tod71"):
		var c: Dictionary = R.get("clock", {})
		w.sys_state["tod71"] = {"ver": 1, "phase": "day", "t_in_phase": 0.0, "day_s": float(c.get("day_s", 240)),
			"night_s": float(c.get("night_s", 160)), "dusk_s": float(c.get("dusk_s", 40)), "dawn_s": float(c.get("dawn_s", 40)), "cycle_n": 0}


static func on_tick(w: SimWorld) -> void:
	var s = w.sys_state.get(KEY)
	if s == null or w.tick % SimWorld.TICK_RATE != 11:
		return
	match String(s.season):
		"storm":
			var st: Dictionary = rules().get("storm", {})
			if int(s.storm_until) > 0 and w.tick >= int(s.storm_until):
				s.storm_until = 0
				s.next_storm = w.tick + int(float(st.get("gap_secs", 120)) * SimWorld.TICK_RATE)
				w.emit("Storm", {"on": false})
			elif int(s.storm_until) == 0 and w.tick >= int(s.next_storm):
				s.storm_until = w.tick + int(float(st.get("secs", 60)) * SimWorld.TICK_RATE)
				w.emit("Storm", {"on": true, "secs": float(st.get("secs", 60))})
		"mud":
			var slow := float(rules().get("mud", {}).get("vehicle_speed", 0.65))
			var ids: Array = w.entities.keys()
			ids.sort()
			for id in ids:
				var e: Dictionary = w.entities[id]
				if String(e.kind) != "unit":
					continue
				if String(Content.unit(String(e.def)).get("move_class", "")) != "vehicle":
					continue
				var code := w.terrain_at(w.cell_of(e.pos))
				if code == Terrain.ROAD or code == Terrain.BRIDGE or code == Terrain.RAIL:
					if e.has("mud12"):
						e.erase("mud12")
				else:
					e["mud12"] = slow


## Sight factor for everyone in a storm.
static func sight_mult(w: SimWorld) -> float:
	return float(rules().get("storm", {}).get("sight", 0.75)) if storm(w) else 1.0


## In a storm aircraft take no new orders. Drops them from the order; returns a reason when nothing is left.
static func ground_filter(w: SimWorld, c: Dictionary) -> String:
	if not storm(w) or not c.has("unit_ids") or not (rules().get("storm", {}).get("grounded_orders", []) as Array).has(String(c.get("type", ""))):
		return ""
	var keep: Array = []
	for id in c.unit_ids:
		var e = w.entities.get(int(id))
		if e != null and not bool(Content.unit(String(e.def)).get("is_air", false)):
			keep.append(int(id))
	if keep.is_empty():
		return "Grounded by the storm."
	c.unit_ids = keep
	return ""


## For the HUD: {season, season_name, phase, phase_name, storm, storm_secs_left, ice}. Empty when off.
static func board(w: SimWorld) -> Dictionary:
	var s = w.sys_state.get(KEY)
	if s == null:
		return {}
	var ph := String((w.sys_state.get("tod71", {}) as Dictionary).get("phase", "day")) if bool(s.clock) else "day"
	return {"season": String(s.season), "season_name": String(rules().get("season_names", {}).get(String(s.season), String(s.season).capitalize())),
		"clock": bool(s.clock), "phase": ph, "phase_name": String(PHASE_NAMES.get(ph, ph)), "storm": storm(w),
		"storm_secs_left": maxi(0, (int(s.storm_until) - w.tick) / SimWorld.TICK_RATE), "ice": int(s.ice)}


## One line for the HUD, "" when off: "Winter - rivers frozen - Night".
static func line(w: SimWorld) -> String:
	var b := board(w)
	if b.is_empty():
		return ""
	var parts: Array = [String(b.season_name)]
	match String(b.season):
		"winter": parts.append("rivers frozen")
		"mud": parts.append("vehicles slow off road")
		"storm": parts.append("STORM, aircraft grounded, %d s" % int(b.storm_secs_left) if bool(b.storm) else "clear for now")
	if bool(b.clock):
		parts.append(String(b.phase_name))
	return " - ".join(parts)
