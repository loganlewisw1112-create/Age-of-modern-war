extends RefCounted
## G13 slice 5 AIR-05: the Basilisk, an uncrewed air-defence interceptor. The aircraft itself is one of the core's (air_craft13.gd, type "basilisk", module "hunt"):
## 24-place store, stacker crane, readiness, service and repair are the factory's (air_wing13.gd). Here: its own ramp tube and ramp portal, the sled catapult,
## the scramble, and how it hunts. sys_state.air_basilisk13 = {ver, ramps {floor id: ramp}}, only when cfg.airwing13.
##   ramp {id, bunker, owner, portal (building id, -1 none), job {} | {site, ticks, total}, hp (the portal's last), low, tube (hp of the ramp), broken, rule (match | all),
##     near (tick a threat was last near), seen (threats now), cd, aa, aim, air (what its guns shoot at), why}
## Launch (owner): the crane sets one interceptor after another on the ready carousel, the sled fires every built one in turn, about 4 s apart. The ramp is a lane
##   of its own (AirTube13.add_lane "ramp"): it never waits for the central tube. Coming home: in by the hatch, onto the catch table, down the return track, so
##   one can come down while the next is shot out.
## Scramble: by itself when enemy aircraft, drones or missiles are near the bunker (rule "match": two for each threat; "all": every ready one); the player can
##   send any number out (air_scramble), or single ones like every aircraft. Tactics by target (owner, 8A to 8C): head-on and break off against what is fast, from
##   behind against what is slow, a dive when it starts high above and ahead. The first ramp portal comes with the floor; a lost one is built anew for a price.
## A shut ramp portal is undiscovered (DEF-04), and found on its own: who knows the launch portal does not know this one.
## Events: AirRampStarted, AirRampBuilt, AirRampLost, AirRampJammed, AirRampFreed, AirRampBroken, AirRampRepaired, AirScramble, AirPortalFound.

const U = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const C5 = preload("res://sim/systems/content13_s5.gd")
const Plan = preload("res://sim/systems/air_plan13.gd")
const AirTube13 = preload("res://sim/systems/air_tube13.gd")
const Attack13 = preload("res://sim/systems/air_attack13.gd")
const Combat = preload("res://sim/systems/combat.gd")
const SimIndex = preload("res://sim/systems/sim_index.gd")

const KEY := "air_basilisk13"
const LANE := "ramp"
## The floors' own tubes with an iris portal of their own: the Basilisk's ramp and the Seraph's cradle tube (AIR-06). They are built, found, damaged,
## mended and guarded by the same rules; `ramps` holds the first kind, `cradles` the second. Numbers: portals.json, part = the lane's name.
const WAYS := {
	"ramp": {"def": "a_g13_air_ramp", "floor": "air_basilisk", "tube": "ramp tube", "portal": "ramp portal", "home": Vector2i(6, -13), "side": "north"},
	"cradle": {"def": "a_g13_air_cradle", "floor": "air_seraph", "tube": "cradle tube", "portal": "cradle portal", "home": Vector2i(20, -9), "side": "east"},
}
const TRACK := 100   # lane segments of the return track, beside the ramp
const RULES := ["match", "all"]
const MISSILES := ["cruise", "rocket"]   # Strikes shots it can shoot down (shells are too small and too fast)
const MISSILE := "ua_basilisk_missile"
const GUN := "ua_basilisk_gun"
const FAST := 8.5     # tiles a second: head-on from here up
const ALT := {"air_low": 100, "air_mid": 300, "air_high": 600}
const LOST_TICKS := 60


static func _wing() -> Variant:
	return SimWorld.Network13.AirWing13


static func _k() -> Variant:
	return _wing().Craft13


# ---------------------------------------------------------------- the ramp (state, building, losses)
static func setup(w: SimWorld) -> void:
	w.sys_state[KEY] = {"ver": 1, "ramps": {}, "cradles": {}}


## The own tube of this floor, ramp or cradle, or {}.
static func ramp(w: SimWorld, floor_id: int) -> Dictionary:
	if not w.sys_state.has(KEY):
		return {}
	var S: Dictionary = w.sys_state[KEY]
	return S.ramps[floor_id] if S.ramps.has(floor_id) else S.cradles[floor_id] if S.cradles.has(floor_id) else {}


static func all(w: SimWorld) -> Dictionary:
	return (w.sys_state[KEY].ramps as Dictionary).merged(w.sys_state[KEY].cradles)


static func way(r: Dictionary) -> Dictionary:
	return WAYS[String(r.lane)]


static func _emit(w: SimWorld, type: String, r: Dictionary, data := {}) -> void:
	w.emit(type, {"owners": [int(r.owner)], "building_id": int(r.bunker), "floor_id": int(r.id), "lane": String(r.lane)}.merged(data, true))


## Where it leaves and enters the ground.
static func door(w: SimWorld, floor_id: int, bunker: int) -> Vector2:
	return w.entities.get(int(ramp(w, floor_id).get("portal", -1)), w.entities[bunker]).pos


static func door_error(w: SimWorld, floor_id: int) -> String:
	var r := ramp(w, floor_id)
	if r.is_empty() or not w.entities.has(int(r.portal)):
		var name: String = WAYS[String(r.get("lane", LANE))].portal
		return ("The %s is being built." if not r.get("job", {}).is_empty() else "The %s is not built.") % name
	return ""


## The sled is loaded, fires, and runs back; the ramp itself is free as soon as the shot is out.
static func launch_rel(floor: int) -> Array:
	var P: Dictionary = C5.craft("basilisk").catapult
	var out: Array = [[floor, 0, int(P.sled), 0]]
	var n := floor + 2
	for i in n:
		var a := int(P.load) + int(P.shot) * i / n
		out.append([floor - i, a, maxi(a + 1, int(P.load) + int(P.shot) * (i + 1) / n), 1])
	return out


## In by the hatch, onto the catch table under it, and down the return track in four steps.
static func return_rel(_floor: int) -> Array:
	var P: Dictionary = C5.craft("basilisk").catapult
	var s := int(P.sink)
	var step := int(P.track) / 4
	var out: Array = [[Plan.PORTAL, 0, s, 1], [0, s, 2 * s, 1]]
	for i in 4:
		out.append([TRACK + i, 2 * s + step * i, 2 * s + step * (i + 1), 0])
	return out


## The free place for its portal nearest to where the tube comes up; Vector2i.MAX: none.
static func _site(w: SimWorld, entrance: Dictionary, lane := LANE) -> Vector2i:
	var size := int(Content.building(WAYS[lane].def).size)
	var reach := int(C5.part(lane).reach)
	var home: Vector2i = Vector2i(entrance.cell) + WAYS[lane].home
	var n := 2 * reach + size
	var taken := AirTube13._taken(w, home - Vector2i(reach, reach), n)
	var best := Vector2i.MAX
	var near := 0x7fffffff
	for y in 2 * reach + 1:
		for x in 2 * reach + 1:
			var d := (x - reach) * (x - reach) + (y - reach) * (y - reach)
			if d < near and AirTube13._free(taken, Vector2i(x, y), size, n):
				near = d
				best = home + Vector2i(x - reach, y - reach)
	return best


static func _site_words(lane := LANE) -> String:
	var size := int(Content.building(WAYS[lane].def).size)
	return "Clear %d x %d tiles of level ground %s of the bunker entrance." % [size, size, WAYS[lane].side]


static func _start_ramp(w: SimWorld, r: Dictionary) -> bool:
	var at := _site(w, w.entities[int(r.bunker)], String(r.lane))
	if at == Vector2i.MAX:
		r.why = _site_words(String(r.lane))
		return false
	r.why = ""
	r.first = false   # only this one comes with the floor
	var ticks := 1 if SimWorld.Construction.instant(w) else int(C5.part(String(r.lane)).ticks)
	r.job = {"site": AirTube13._foundation(w, way(r).def, int(r.owner), at), "ticks": ticks, "total": ticks}
	_emit(w, "AirRampStarted", r)
	return true


static func _finish_ramp(w: SimWorld, r: Dictionary) -> void:
	var b: Dictionary = w.entities[int(r.job.site)]
	b.built = true
	b.progress = 1.0
	b.camo_net = int(b.id)   # Fieldworks.camo_visible -> AirTube13.seen_by
	r.portal = int(b.id)
	r.job = {}
	r.hp = int(b.hp)
	for fid in AirTube13.watchers(w, int(r.owner), int(b.id)):
		_mark_found(w, fid, r)
	r.low = false
	_set_lane(w, r)
	_emit(w, "AirRampBuilt", r, {"portal": int(r.portal)})


## Tests and the practice builder: the ramp portal stands at once. False when there is no room.
static func ramp_now(w: SimWorld, floor_id: int) -> bool:
	_sync(w)
	var r := ramp(w, floor_id)
	if r.is_empty() or int(r.portal) < 0 and (r.job as Dictionary).is_empty() and not _start_ramp(w, r):
		return false
	if not (r.job as Dictionary).is_empty():
		w.entities[int(r.job.site)].hp = w.entities[int(r.job.site)].max_hp
		_finish_ramp(w, r)
	return true


static func _set_lane(w: SimWorld, r: Dictionary) -> void:
	var broken := {}
	if int(r.portal) < 0:
		broken[Plan.PORTAL] = true
	if bool(r.broken):
		broken[0] = true
	AirTube13.set_lane_broken(w, int(r.bunker), String(r.lane), broken, bool(r.low))


static func _sync(w: SimWorld) -> void:
	var floors: Dictionary = w.sys_state[_wing().KEY].floors
	for id in _wing()._ids(floors):
		var f: Dictionary = floors[id]
		for lane in WAYS:
			var ways: Dictionary = w.sys_state[KEY][lane + "s"]
			if f.type == WAYS[lane].floor and not ways.has(id):
				ways[id] = {"id": id, "lane": lane, "bunker": int(f.bunker), "owner": int(f.owner), "portal": -1, "job": {}, "hp": 0, "low": false, "tube": int(C5.part(lane).tube_hp), "broken": false,
					"rule": "match", "near": -1, "seen": 0, "cd": 0, "aa": 0, "aim": -1, "air": -1, "why": "", "first": true}
				AirTube13.add_lane(w, int(f.bunker), lane, WAYS[lane].tube, true)
				_set_lane(w, ways[id])
	var there := all(w)
	for id in _wing()._ids(there):
		if not floors.has(id):
			_drop(w, there[id], SimWorld.NEUTRAL)


static func _drop(w: SimWorld, r: Dictionary, killer: int) -> void:
	AirTube13.drop_lane(w, int(r.bunker), String(r.lane))
	for id in [int(r.portal), int(r.job.get("site", -1))]:
		if w.entities.has(id):
			w.destroy(id, "bunker_lost", killer)
	for side in w.sys_state[AirTube13.KEY].found.values():
		side.erase(int(r.portal))
	w.sys_state[KEY][String(r.lane) + "s"].erase(int(r.id))


static func on_entrance_destroyed(w: SimWorld, entrance: Dictionary, killer: int) -> void:
	for id in _wing()._ids(all(w)):
		var r := ramp(w, id)
		if int(r.bunker) == int(entrance.id):
			_drop(w, r, killer)


static func tick_ramps(w: SimWorld) -> void:
	var look := w.tick % 20 == 0
	if look:
		_sync(w)
	var ramps := all(w)
	for id in _wing()._ids(ramps):
		var r: Dictionary = ramps[id]
		var entrance: Dictionary = w.entities[int(r.bunker)]
		if int(entrance.owner) != int(r.owner):
			continue
		if not (r.job as Dictionary).is_empty():
			_tick_job(w, r, entrance)
		elif int(r.portal) < 0 and bool(r.first) and look:
			_start_ramp(w, r)   # its first portal comes with the floor, as soon as there is room
		_tick_portal(w, r)
		if look:
			_mend(w, r, entrance)
			_look(w, r)
		_tick_guns(w, r)


static func _tick_job(w: SimWorld, r: Dictionary, entrance: Dictionary) -> void:
	if not w.entities.has(int(r.job.site)):
		r.job = {}
		_emit(w, "AirRampLost", r, {"site": true})
		return
	if not U.bunker_has_power(w, entrance) and w.tick % 2 == 1:
		return
	r.job.ticks = int(r.job.ticks) - 1
	var site: Dictionary = w.entities[int(r.job.site)]
	site.progress = 1.0 - float(r.job.ticks) / float(r.job.total)
	site.hp = minf(float(site.max_hp), float(site.hp) + float(site.max_hp) * 0.9 / float(r.job.total))
	if int(r.job.ticks) <= 0:
		_finish_ramp(w, r)


static func _tick_portal(w: SimWorld, r: Dictionary) -> void:
	if int(r.portal) < 0:
		return
	var b: Dictionary = w.entities.get(int(r.portal), {})
	if b.is_empty():
		r.portal = -1
		r.low = false
		var tube := AirTube13.tube_of(w, int(r.bunker))
		tube.lanes[String(r.lane)].iris.pos = 0
		AirTube13._lose_rows(w, tube, String(r.lane), false)   # what was in the ramp goes with it
		_set_lane(w, r)
		_emit(w, "AirRampLost", r)
		return
	if int(b.hp) == int(r.hp):
		return
	r.hp = int(b.hp)
	var P := C5.part(String(r.lane))
	var low: bool = AirTube13._percent(b) < int(P.free_percent if bool(r.low) else P.jam_percent)
	if low != bool(r.low):
		r.low = low
		_set_lane(w, r)
		_emit(w, "AirRampJammed" if low else "AirRampFreed", r)


## A blow to the ramp tube under the ground (raiders, bunker-busters). True when this one broke it: nothing leaves or enters until it is half mended.
static func damage_ramp(w: SimWorld, floor_id: int, amount: int) -> bool:
	var r := ramp(w, floor_id)
	if r.is_empty() or amount <= 0 or int(r.tube) <= 0:
		return false
	r.tube = maxi(0, int(r.tube) - amount)
	if int(r.tube) > 0:
		return false
	r.broken = true
	_set_lane(w, r)
	_emit(w, "AirRampBroken", r)
	return true


static func _mend(w: SimWorld, r: Dictionary, entrance: Dictionary) -> void:
	if not U.bunker_has_power(w, entrance) and w.tick % 40 != 0:
		return
	if AirTube13.raided(AirTube13.tube_of(w, int(r.bunker)), int(r.portal)) or AirTube13.held(entrance, Floor11.floor_index(entrance, int(r.id))):
		return
	var P := C5.part(String(r.lane))
	if int(r.tube) < int(P.tube_hp):
		r.tube = mini(int(P.tube_hp), int(r.tube) + int(P.repair))
		if bool(r.broken) and int(r.tube) * 2 >= int(P.tube_hp):
			r.broken = false
			_set_lane(w, r)
			_emit(w, "AirRampRepaired", r)
	elif w.entities.has(int(r.portal)):
		var b: Dictionary = w.entities[int(r.portal)]
		b.hp = minf(float(b.max_hp), float(b.hp) + float(P.repair))


static func is_open(w: SimWorld, r: Dictionary) -> bool:
	return int(r.portal) >= 0 and int(AirTube13.tube_of(w, int(r.bunker)).lanes[String(r.lane)].iris.pos) > 0


## Once a second: who finds the hatch, and what its two guns aim at (as the launch portal's, AirTube13._look).
static func _look(w: SimWorld, r: Dictionary) -> void:
	r.aim = -1
	r.air = -1
	var b: Dictionary = w.entities.get(int(r.portal), {})
	if b.is_empty():
		return
	var P := C5.part(String(r.lane))
	var open := is_open(w, r)
	var near := {false: INF, true: INF}
	var by_owner: Dictionary = SimIndex.units_by_owner(w)
	for fid in _wing()._ids(by_owner):
		if not w.is_enemy(int(fid), int(r.owner)):
			continue
		if open and SimWorld.Fog._entity_visible0(w, fid, b):
			_mark_found(w, fid, r)
		for unit in by_owner[fid]:
			var d: float = (unit.pos as Vector2).distance_to(b.pos)
			if d > 16.0 or not w.entities.has(int(unit.id)):
				continue
			var flies := bool(Content.unit(String(unit.def)).get("is_air", false)) and not bool(unit.get("air_landed", false))
			if not flies and SimWorld.Construction.footprint_dist(unit.pos, b.cell, int(b.size)) <= float(P.scout):
				_mark_found(w, fid, r)
			if d > float(P.aa_range if flies else P.gun_range) + 3.0 or d >= near[flies] or not SimWorld.Fog.entity_visible(w, int(r.owner), unit):
				continue
			if flies and open or not flies and (open or AirTube13.found_by(w, fid, int(b.id))):
				near[flies] = d
				r["air" if flies else "aim"] = int(unit.id)


static func _mark_found(w: SimWorld, fid: int, r: Dictionary) -> void:
	var found: Dictionary = w.sys_state[AirTube13.KEY].found
	if not found.has(fid):
		found[fid] = {}
	if not found[fid].has(int(r.portal)):
		found[fid][int(r.portal)] = w.tick
		_emit(w, "AirPortalFound", r, {"by": fid, "ramp": true})


static func _tick_guns(w: SimWorld, r: Dictionary) -> void:
	r.cd = maxi(0, int(r.cd) - 1)
	r.aa = maxi(0, int(r.aa) - 1)
	if int(r.aim) < 0 and int(r.air) < 0 or not w.entities.has(int(r.portal)) or bool(r.low):
		return
	var P := C5.part(String(r.lane))
	var tube := AirTube13.tube_of(w, int(r.bunker))
	if String(tube.guns.mode) != "auto":
		return
	if int(r.cd) == 0 and w.entities.has(int(r.aim)):
		r.cd = int(P.gun_ticks)
		AirTube13._shoot(w, tube, w.entities[int(r.portal)], w.entities[int(r.aim)], String(P.gun_weapon), int(P.gun_damage) * int(P.guns))
	if int(r.aa) == 0 and w.entities.has(int(r.air)) and is_open(w, r):
		r.aa = int(P.aa_ticks)
		AirTube13._shoot(w, tube, w.entities[int(r.portal)], w.entities[int(r.air)], String(P.aa_weapon), int(P.aa_damage))


# ---------------------------------------------------------------- threats and the scramble
## Every enemy aircraft and drone in the air that side fid sees, or its radar has, by id.
static func air_enemies(w: SimWorld, fid: int) -> Array:
	var known: Dictionary = w.cache.get("air13_sky", {})
	if int(known.get("tick", -1)) != w.tick or known.world != w.next_id:
		known = {"tick": w.tick, "world": w.next_id, "by": {}}
		w.cache["air13_sky"] = known
	if not known.by.has(fid):
		var out: Array = []
		for id in SimWorld.Airdef.sub_list(w, "air"):
			var t: Dictionary = w.entities[id]
			if int(t.owner) != fid and w.is_enemy(fid, int(t.owner)) and not bool(t.get("air_landed", false)) and (Attack13.seen(w, fid, t) or SimWorld.Airdef.radar_covers(w, fid, t.pos)):
				out.append(t)
		known.by[fid] = out
	return (known.by[fid] as Array).filter(func(t): return w.entities.has(int(t.id)))


## Enemy missiles on their way: [{n, pos, at, t}], nearest to landing first come first by number.
static func missiles(w: SimWorld, fid: int) -> Array:
	var out: Array = []
	if not w.sys_state.has("strikes"):
		return out
	for s in w.sys_state.strikes.get("shots", []):
		if MISSILES.has(String(s.kind)) and w.is_enemy(fid, int(s.owner)):
			out.append({"n": int(s.n), "pos": Vector2(s.from).lerp(s.at, 1.0 - float(s.t) / float(s.total)), "at": s.at, "t": int(s.t)})
	return out


static func threats(w: SimWorld, fid: int, at: Vector2, r: float) -> int:
	var n := air_enemies(w, fid).filter(func(t): return at.distance_to(t.pos) <= r).size()
	return n + missiles(w, fid).filter(func(m): return at.distance_to(m.pos) <= r or at.distance_to(m.at) <= r).size()


## Those that can go up now, in the order they go: standing below, fit to fly, not held back by the player (locked on "stowed").
static func ready(w: SimWorld, f: Dictionary) -> Array:
	return _wing().crafts_of(w, int(f.id)).filter(func(c): return _wing()._at_home(w, c) and not c.has("repair") and _k().can_fly(c) and not (bool(c.lock) and c.level == "stowed"))


static func _on_guard(c: Dictionary) -> bool:
	return String((c.mission as Dictionary).get("kind", "")) == "guard" or String((c.again as Dictionary).get("kind", "")) == "guard"


## AirWing13._tick_ready, once a second for this floor (half as often without power).
static func tick_floor(w: SimWorld, f: Dictionary) -> void:
	var r := ramp(w, int(f.id))
	if r.is_empty():
		return
	r.seen = threats(w, int(f.owner), w.entities[int(f.bunker)].pos, float(C5.wing_rule("scramble")))
	if int(r.seen) == 0:
		if int(r.near) >= 0 and w.tick - int(r.near) > C5.wing_rule("scramble_calm"):
			r.near = -1
			f.alarm = ""
			for c in _wing().crafts_of(w, int(f.id)):   # still waiting for the sled: no longer needed
				if _k().below(c) and bool(c.go) and bool((c.mission as Dictionary).get("auto", false)) and c.state in ["stowed", "service", "tow", "deck"]:
					c.go = false
					c.mission = {}
		return
	r.near = w.tick
	f.alarm = "alert"
	if not bool(f.auto) or door_error(w, int(f.id)) != "" or SimWorld.Env12.storm(w):
		return
	var can := ready(w, f)
	var out: int = _wing().crafts_of(w, int(f.id)).filter(_on_guard).size()
	var want := can.size() if r.rule == "all" else mini(can.size(), int(r.seen) * C5.wing_rule("per_threat") - out)
	_send(w, r, can.slice(0, maxi(0, want)), {"kind": "guard", "auto": true})


static func _send(w: SimWorld, r: Dictionary, list: Array, m: Dictionary) -> void:
	for c in list:
		_wing().send(w, c, m.duplicate())
	if not list.is_empty():
		_emit(w, "AirScramble", r, {"count": list.size(), "auto": m.has("auto"), "threats": int(r.seen)})


# ---------------------------------------------------------------- orders
## {type, issuer, building_id, floor_id}: air_ramp (build the lost ramp portal anew), air_scramble (count: 0 = every ready one; target and target_id optional),
## air_rule (rule match | all). Everything else is the aircraft core's: air_build, air_keep, air_hangar, air_auto, air_mission, air_home, air_ready, air_turn, air_rebase.
static func validate_command(w: SimWorld, cmd: Dictionary) -> String:
	if not _wing().on(w):
		return AirTube13.NOT_ON
	for field in ["building_id", "floor_id", "count", "target_id"]:
		if cmd.has(field) and not typeof(cmd[field]) in [TYPE_INT, TYPE_FLOAT]:
			return AirTube13.NOT_VALID
	var err: String = SimWorld.Network13.common_error(w, cmd)
	if err != "":
		return err
	var r := ramp(w, int(cmd.get("floor_id", -1)))
	if r.is_empty() or int(r.bunker) != int(cmd.building_id) or r.lane != LANE and cmd.type != "air_ramp":
		return "Select a finished Basilisk floor."
	if int(r.owner) != int(cmd.issuer):
		return "This floor was built by another side: it does not work for you."
	match String(cmd.type):
		"air_ramp":
			if w.entities.has(int(r.portal)):
				return "The %s stands." % way(r).portal
			if not (r.job as Dictionary).is_empty():
				return "Crews are already building it."
			return _site_words(r.lane) if _site(w, w.entities[int(r.bunker)], r.lane) == Vector2i.MAX else SimWorld.Stock13.can_spend_at(w, w.entities[int(r.bunker)], C5.part(r.lane).cost)
		"air_rule":
			return AirTube13._mode_error(cmd.get("rule"), RULES, String(r.rule))
		"air_scramble":
			var f: Dictionary = w.sys_state[_wing().KEY].floors[int(r.id)]
			if int(cmd.get("count", 0)) < 0:
				return AirTube13.NOT_VALID
			var off: String = _wing().floor_off(w, f)
			if off == "":
				off = door_error(w, int(f.id))
			if off != "":
				return off
			var can := ready(w, f)
			return "No Basilisk is ready to fly." if can.is_empty() else mission_error(w, can[0], _mission(w, r, cmd))
	return AirTube13.NOT_VALID


static func _mission(w: SimWorld, r: Dictionary, cmd: Dictionary) -> Dictionary:
	if cmd.has("target_id"):
		return {"kind": "intercept", "target_id": int(cmd.target_id)}
	return {"kind": "patrol", "target": cmd.target} if cmd.has("target") else {"kind": "patrol", "target": Vector2(w.entities[int(r.bunker)].pos)}


static func apply_command(w: SimWorld, cmd: Dictionary) -> void:
	if validate_command(w, cmd) != "":
		return
	var r := ramp(w, int(cmd.floor_id))
	match String(cmd.type):
		"air_ramp":
			if SimWorld.Stock13.spend_at(w, w.entities[int(r.bunker)], C5.part(r.lane).cost, "air_ramp"):
				_start_ramp(w, r)
		"air_rule":
			r.rule = String(cmd.rule)
		"air_scramble":
			var can := ready(w, w.sys_state[_wing().KEY].floors[int(r.id)])
			_send(w, r, can.slice(0, int(cmd.get("count", 0)) if int(cmd.get("count", 0)) > 0 else can.size()), _mission(w, r, cmd))


# ---------------------------------------------------------------- module "hunt"
static func mission_error(w: SimWorld, c: Dictionary, m: Dictionary) -> String:
	match String(m.kind):
		"guard":
			return ""
		"intercept":
			var t: Dictionary = w.entities.get(int(m.get("target_id", -1)), {})
			if t.is_empty() or t.get("kind", "") != "unit" or not w.is_enemy(int(c.owner), int(t.owner)):
				return "Target not visible."
			if SimWorld.Air.is_landed(t):
				return "The Basilisk only attacks what flies."
			return "" if air_enemies(w, int(c.owner)).any(func(o): return int(o.id) == int(t.id)) else "Target not visible."
	return Attack13.point_error(w, m)


static func attack_order(w: SimWorld, c: Dictionary, target: int) -> Dictionary:
	var m := {"kind": "intercept", "target_id": target}
	return m if mission_error(w, c, m) == "" else {}


static func unfinished(w: SimWorld, c: Dictionary) -> bool:
	match String((c.mission as Dictionary).get("kind", "")):
		"patrol":
			return true
		"guard":
			return int(ramp(w, int(c.floor)).get("near", -1)) >= 0
		"intercept":
			return w.entities.has(int(c.mission.target_id))
	return false


static func opens(_c: Dictionary) -> bool:
	return false


static func docked(_w: SimWorld, c: Dictionary) -> void:
	for key in ["aim_id", "aim_n", "at", "seen", "cd_m", "cd_g", "door", "calm", "shot"]:
		c.erase(key)


## Out of the ramp at full speed, along it (north), the wings sliding out.
static func shot_out(w: SimWorld, c: Dictionary, e: Dictionary) -> void:
	var K: Variant = _k()
	if int(c.t) >= int(K.kind(c).rise) - 1:
		e.facing = snappedf(-PI / 2.0, K.Q)
		c.v = float(K.kind(c).speed) * 0.5
	K.steer(w, c, e, K.clamp_in(w, Vector2(e.pos) + Vector2.from_angle(float(e.facing)) * 6.0), false)


static func begin(w: SimWorld, c: Dictionary, _e: Dictionary) -> void:
	c.leg = "go"
	c.aim_id = int(c.mission.get("target_id", -1))
	c.aim_n = -1
	c.seen = w.tick
	c.calm = 0


## What it hunts now: {id, n, pos, alt, facing, fast, moving, drone, e}, or {}.
static func _aim(w: SimWorld, c: Dictionary) -> Dictionary:
	if int(c.get("aim_n", -1)) >= 0:
		for m in missiles(w, int(c.owner)):
			if m.n == int(c.aim_n):
				return {"id": -1, "n": m.n, "pos": m.pos, "alt": 300, "facing": (Vector2(m.at) - Vector2(m.pos)).angle(), "fast": true, "moving": true, "drone": false}
		c.aim_n = -1
	var t: Dictionary = w.entities.get(int(c.get("aim_id", -1)), {})
	if t.is_empty() or t.get("kind", "") != "unit" or not w.is_enemy(int(c.owner), int(t.owner)) or bool(t.get("air_landed", false)):
		return {}
	if (w.tick + int(c.id)) % 5 == 0 and air_enemies(w, int(c.owner)).any(func(o): return int(o.id) == int(t.id)):
		c.seen = w.tick
	if w.tick - int(c.seen) > LOST_TICKS:
		return {}
	var d := Content.unit(String(t.def))
	return {"id": int(t.id), "n": -1, "pos": Vector2(t.pos), "alt": int(ALT.get(String(t.get("band13", d.get("move_class", ""))), 100)), "facing": float(t.get("facing", 0.0)), "fast": float(d.get("speed", 0.0)) >= FAST,
		"moving": bool(t.get("moving", false)) or t.has("wing13"), "drone": bool(d.get("launched_drone", false)) or SimWorld.Counterdrone.is_drone(w, t), "e": t}


## Where it looks for targets: {at, r}. On guard, round the bunker like the scramble itself (threats), so that whatever calls it up is also hunted: the ramp portal can
## stand 20 tiles to one side.
static func _area(w: SimWorld, c: Dictionary) -> Dictionary:
	if c.mission.has("target"):
		return {"at": Vector2(c.mission.target), "r": float(C5.wing_rule("patrol")) + 4.0}
	return {"at": Vector2(w.entities[int(c.bunker)].pos) if w.entities.has(int(c.bunker)) else Vector2(w.entities[int(c.id)].pos), "r": float(C5.wing_rule("scramble")) + 4.0}


## Nothing enemy that its side sees flies: no missile, no aircraft.
static func quiet(w: SimWorld, fid: int) -> bool:
	return missiles(w, fid).is_empty() and air_enemies(w, fid).is_empty()


## The nearest threat of its area with the fewest others after it. Missiles first: they cannot wait.
static func _pick(w: SimWorld, c: Dictionary, e: Dictionary) -> void:
	var shots := missiles(w, int(c.owner))
	var sky := air_enemies(w, int(c.owner))
	if shots.is_empty() and sky.is_empty():
		return
	var area := _area(w, c)
	var busy := {}
	for o in _k().state(w).crafts.values():
		if o != c and int(o.owner) == int(c.owner) and o.type == c.type and o.act == "mission":
			var key: Variant = -2 - int(o.aim_n) if int(o.get("aim_n", -1)) >= 0 else int(o.get("aim_id", -1))
			busy[key] = int(busy.get(key, 0)) + 1
	var best := INF
	for m in shots:
		var d := Vector2(e.pos).distance_to(m.pos) + 40.0 * int(busy.get(-2 - int(m.n), 0)) - 20.0
		if d < best and (area.at.distance_to(m.at) <= area.r or area.at.distance_to(m.pos) <= area.r):
			best = d
			c.aim_n = int(m.n)
	for t in sky:
		var d := Vector2(e.pos).distance_to(t.pos) + 40.0 * int(busy.get(int(t.id), 0))
		if d < best and area.at.distance_to(t.pos) <= area.r:
			best = d
			c.aim_n = -1
			c.aim_id = int(t.id)
	if best < INF:
		c.seen = w.tick
		c.calm = 0
		c.leg = "go"


static func tick(w: SimWorld, c: Dictionary, e: Dictionary) -> void:
	var K: Variant = _k()
	var m: Dictionary = c.mission
	if m.kind == "move":
		c.leg = "hold"
		K.climb(c, K.cruise_alt(c))
		K.hold(w, c, e, m.target)
		return
	if int(c.am.missiles) <= 0 and int(c.am.gun) <= 0:
		K.send_home(w, c, true)
		return
	var t := _aim(w, c)
	if t.is_empty() and m.kind != "intercept" and (w.tick + int(c.id)) % 5 == 0 and not quiet(w, int(c.owner)):
		_pick(w, c, e)
		t = _aim(w, c)
	if t.is_empty():
		_wait(w, c, e, K, m)
		return
	_hunt(w, c, e, t, K)


static func _wait(w: SimWorld, c: Dictionary, e: Dictionary, K: Variant, m: Dictionary) -> void:
	c.calm = int(c.get("calm", 0)) + 1
	if m.kind == "intercept" or m.kind == "guard" and int(c.calm) > C5.wing_rule("scramble_calm"):
		K.send_home(w, c)
		return
	c.leg = "hold"
	K.climb(c, K.cruise_alt(c))
	K.hold(w, c, e, Vector2(m.target) if m.has("target") else door(w, int(c.floor), int(c.bunker)) if w.entities.has(int(c.bunker)) else Vector2(e.pos))


## The tactic for this target from here (owner, 8A to 8C): "head", "tail" or "dive".
static func tactic(c: Dictionary, e: Dictionary, t: Dictionary) -> String:
	if bool(t.fast):
		return "head"
	var behind := (Vector2(e.pos) - Vector2(t.pos)).dot(Vector2.from_angle(float(t.facing))) < 0.0
	return "dive" if int(c.alt) - int(t.alt) >= 250 and (not behind or not bool(t.moving)) else "tail"


static func _hunt(w: SimWorld, c: Dictionary, e: Dictionary, t: Dictionary, K: Variant) -> void:
	var T: Dictionary = K.kind(c)
	var at: Vector2 = t.pos
	var d := Vector2(e.pos).distance_to(at)
	match String(c.leg):
		"head":
			K.climb(c, int(t.alt), 10)
			K.steer(w, c, e, at, false, float(T.dash))
			if bool(c.get("shot", false)) or d < 3.0:
				_away(w, c, e, "break", 9.0, 1.9)   # one shot from range, then off to the side
		"tail":
			K.climb(c, int(t.alt), 10)
			var goal := at - Vector2.from_angle(float(t.facing)) * (2.5 if bool(t.moving) else 3.0)
			if Vector2(e.pos).distance_to(goal) > 2.0:
				K.steer(w, c, e, goal, false, float(T.dash) if d > 8.0 else -1.0)
			else:
				K.steer(w, c, e, at, false, 3.0)
		"dive":
			K.climb(c, int(t.alt), 15)
			K.steer(w, c, e, at, false, float(T.dash))
			if d < 1.5:
				_away(w, c, e, "climb", 8.0, 0.0)
		"break", "climb":
			K.climb(c, K.cruise_alt(c), 10)
			if K.steer(w, c, e, c.at, false, float(T.dash)):
				c.leg = "go"
		_:
			c.leg = "go"
			K.climb(c, K.cruise_alt(c))
			K.steer(w, c, e, at, false, float(T.dash))
			if d < float(T.engage):
				c.leg = tactic(c, e, t)
				c.shot = false


static func _away(w: SimWorld, c: Dictionary, e: Dictionary, leg: String, far: float, turn: float) -> void:
	c.leg = leg
	c.at = _k().clamp_in(w, Vector2(e.pos) + Vector2.from_angle(float(e.facing) + (turn if int(c.id) % 2 == 0 else -turn)) * far)


static func guns(w: SimWorld, c: Dictionary, e: Dictionary) -> void:
	e.wing13.door = w.tick < int(c.get("door", 0))
	if String(c.act) != "mission" or not String(c.leg) in ["head", "tail", "dive"]:
		return
	var t := _aim(w, c)
	if t.is_empty():
		return
	var d := Vector2(e.pos).distance_to(t.pos)
	var off := absf(Attack13.off_nose(e, t.pos))
	var gun: bool = int(c.am.gun) > 0 and off < 0.3 and d <= float(Attack13.ws(GUN).range)
	if int(c.am.missiles) > 0 and off < 0.5 and d <= float(Attack13.ws(MISSILE).range) and w.tick >= int(c.get("cd_m", 0)) and not (gun and bool(t.drone)):
		c.cd_m = w.tick + int(float(Attack13.ws(MISSILE).cooldown) * 20.0)
		c.door = w.tick + 15
		c.shot = true
		e.wing13.door = true
		c.am.missiles = int(c.am.missiles) - 1
		_fire(w, e, MISSILE, t, "bay")
	elif gun and w.tick >= int(c.get("cd_g", 0)):
		c.cd_g = w.tick + int(float(Attack13.ws(GUN).cooldown) * 20.0)
		c.am.gun = maxi(0, int(c.am.gun) - int(Content.weapon(GUN).rounds))
		_fire(w, e, GUN, t, "nose")


static func _fire(w: SimWorld, e: Dictionary, weapon: String, t: Dictionary, mount: String) -> void:
	if int(t.n) < 0:
		Attack13.shoot(w, e, weapon, t.e, mount)
		return
	var hit := w.rng.randf() < float(Attack13.ws(weapon).accuracy)
	e.firing = 6
	w.emit("ShotFired", {"shooter": int(e.id), "target": -1, "weapon": weapon, "hit": hit, "from": Vector2(e.pos), "to": t.pos, "indirect": false, "vt": mount})
	if hit:
		stop_missile(w, int(t.n), t.pos)


## A Strikes shot is shot down in flight.
static func stop_missile(w: SimWorld, n: int, at: Vector2) -> void:
	var st: Dictionary = w.sys_state.strikes
	for s in st.shots:
		if int(s.n) == n:
			st.shots.erase(s)
			st.intercepted = int(st.intercepted) + 1
			w.emit("StrikeIntercepted", {"kind": String(s.kind), "owner": int(s.owner), "src": int(s.src), "pos": at, "n": n})
			return


# ---------------------------------------------------------------- read side (pure)
static func page(w: SimWorld, c: Dictionary) -> Dictionary:
	var out := {"target_id": int(c.get("aim_id", -1)), "missile_n": int(c.get("aim_n", -1)), "track": -1}
	if c.state == "sink":
		var b: Dictionary = _k()._booking(w, c)
		if not b.is_empty():
			out.track = clampi((w.tick - int(b.start)) * 100 / maxi(1, int(b.end) - int(b.start)), 0, 100)   # hatch, catch table, return track, floor
	return out


## The ramp and the scramble of a Basilisk floor for its screen and view (added to AirWing13.page by its caller); {} for another side's.
static func ramp_page(w: SimWorld, building: int, floor_id: int, fid: int) -> Dictionary:
	var r := ramp(w, floor_id)
	if r.is_empty() or int(r.bunker) != building or int(r.owner) != fid or not w.entities.has(building):
		return {}
	var f: Dictionary = w.sys_state[_wing().KEY].floors[floor_id]
	var b: Dictionary = w.entities.get(int(r.portal), {})
	var orders := {}
	for cmd in [["ramp", {"type": "air_ramp"}], ["scramble", {"type": "air_scramble"}], ["match", {"type": "air_rule", "rule": "match"}], ["all", {"type": "air_rule", "rule": "all"}]]:
		orders[cmd[0]] = validate_command(w, {"issuer": fid, "building_id": building, "floor_id": floor_id}.merged(cmd[1]))
	var iris: Dictionary = AirTube13.tube_of(w, building).lanes[LANE].iris
	return {"portal": int(r.portal), "portal_percent": AirTube13._percent(b) if not b.is_empty() else 0, "iris": int(iris.pos) * 100 / int(iris.full), "job": (r.job as Dictionary).duplicate(), "tube": int(r.tube), "broken": bool(r.broken), "low": bool(r.low),
		"rule": String(r.rule), "threats": int(r.seen), "ready": ready(w, f).size(), "ramp_cost": C5.part("ramp").cost, "why": String(r.why) if String(r.why) != "" else door_error(w, floor_id), "orders": orders}


static func check(w: SimWorld) -> Array[String]:
	var errors: Array[String] = []
	for id in _wing()._ids(all(w)):
		var r := ramp(w, id)
		if not w.sys_state[_wing().KEY].floors.has(id) and w.tick % 20 != 0:
			errors.append("ramp %d has no floor" % id)
		elif not AirTube13.tube_of(w, int(r.bunker)).get("lanes", {}).has(r.lane):
			errors.append("ramp %d has no lane" % id)
	return errors
