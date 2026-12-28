extends Node2D
## G13 slice 5 (AIR-01, AIR-03..07): the air wing on the surface map. The iris portals with their collar, guns and what moves in the tube under them, the pad
## with its lift, the aircraft in every phase, their hits, crashes and wrecks. It reads the world between two steps only and never writes to it. The entity layer
## asks it to push its pictures into the one sorted list (push_static, push_craft), so aircraft, guns, buildings and units are drawn in the right order.
## An enemy portal nobody has found is hidden here for every view at once: hides(e).

const AirTube13 = preload("res://sim/systems/air_tube13.gd")
const Craft13 = preload("res://sim/systems/air_craft13.gd")
const AirArt13 = preload("res://presentation/art/air_art13.gd")
const ArtCatalog = preload("res://presentation/art/art_catalog.gd")
const ViewUtil = preload("res://presentation/view/view_util.gd")
const AirFloor13 = preload("res://presentation/view/air_floor13.gd")
const Terrain = preload("res://sim/terrain.gd")
const AirLight13 = preload("res://presentation/view/air_light13.gd")
const AirLitter13 = preload("res://presentation/view/air_litter13.gd")
const PAGE := 1 << 28            # the entity layer's page numbers from here up are items of this node; far above cut13.gd PAGE (1 << 16, 1024 a set)
const Y_OFF_FLAT := -1.0e4       # sorts under everything that stands (clamped by the entity layer's own offset)
const PORTAL := "a_g13_air_portal"
const PAD := "a_g13_air_pad"
const RAMP := "a_g13_air_ramp"
const CRADLE := "a_g13_air_cradle"
const IRIS := {PORTAL: 13, RAMP: 6, CRADLE: 8}   # the portals and how many tiles they take
const UNITS := {"a_ua01_wyvern": "wyvern", "a_ua02_gryphon": "gryphon", "a_ua03_basilisk": "basilisk", "a_ua04_seraph": "seraph"}
const TPS := 20.0
const M := 9.8                   # pixels a metre of height
const PITCH := 24.0              # metres from one floor to the next
const SEEN_DEEP := 24.0          # deeper than this nothing shows in the opening
const RISE := {"wyvern": 3.0, "gryphon": 4.0, "basilisk": 1.2, "seraph": 3.5}
const LAND := 3.0
const DOWN := 3.0                # seconds of a landing on open ground from 2 m up: wheels, then the ramp (aircraft.json `down`)
const UP := 1.5                  # and of the way up from there
const ALONE := {"wyvern": 600, "basilisk": 600, "gryphon": 300, "seraph": 300, "furies": 120}   # decimetres an aircraft without a hangar flies at (Craft13.cruise_alt)
const LOW := {"seraph": 0.5}     # seconds into its landing clip where it is that low
const HOVER := 2.2               # tiles a second: slower than this a craft stands on its lift
const TURN := 0.75               # seconds from lift to wings
const FOLD := 30.0               # ticks in which the wings go in over the opening, before it goes down
const DROP := 25.0               # ticks from there to the rim: it comes to it as fast as the tube then takes it down (24 m in 20 ticks)
const RAMP_IN := 30.0            # ticks from the rim of the Basilisk's ramp to where nothing shows any more
const TOUCH := 55.0              # ticks of a landing on the pad's lift, the last half after the lift is its own
const CRASH := 1.0
const NOSE_AT := {"wyvern": 1.7, "gryphon": 2.0, "basilisk": 1.5}   # tiles ahead of its middle
const HIT := {"ua_wyvern_missile": ["wyvern", "missile"], "ua_wyvern_cluster": ["wyvern", "missile"], "ua_wyvern_cannon": ["wyvern", "cannon"], "ua_gryphon_missile": ["gryphon", "impact"], "ua_gryphon_frag": ["gryphon", "impact"],
	"ua_gryphon_minigun": ["gryphon", "hits"], "ua_gryphon_doorgun": ["gryphon", "hits"], "ua_basilisk_missile": ["basilisk", "aam"], "ua_basilisk_gun": ["basilisk", "guns"],
	"ua_strix_warhead": ["furies", "warhead"], "ua_strix_bomblet": ["furies", "grenade"], "ua_harpy_grenade": ["furies", "grenade"], "ua_harpy_dive": ["furies", "dive"], "ua_halo_charge": ["furies", "prox"]}
const NOSE := {"warhead": "w", "bomblet": "b", "grenade": "g", "dive": "d", "charge": "h", "jammer": "j"}
const FURY := {"out": "launch", "go": "move", "work": "move", "wait": "idle", "dive": "dive", "home": "move"}
const RUIN_S := 120.0           # a destroyed portal or pad is seen this long; the ground under it is free at once
const IDLE_S := 30.0             # portal pictures are let go when no portal of their kind was on the map for so long
const LAND_BYTES := 2 * 1024 * 1024   # portal pictures made into textures in one frame (at least one)

var mv
var hud
var art = AirArt13.shared()
var t := 0.0
var works: Dictionary = {}       # building id -> what was read of a portal or a pad
var wing: Dictionary = {}        # unit id -> what was read of an aircraft
var lift: Dictionary = {}        # unit id -> pixels it is drawn above its ground point (bars, tracers and missiles ask for it)
var items: Array = []            # this frame's pictures: a Callable each
var shine: Array = []            # where on the canvas one of them has a light in it (Rect2)
var light = null                 # air_light13.gd: at night the lights are drawn over the tint
var litter = AirLitter13.new(self)   # the people round a Seraph or a Gryphon on the ground
var crashes: Array = []
var fxs: Array = []
var ruins: Array = []
var counts := {"portals": 0, "pads": 0, "craft": 0, "tube": 0, "wrecks": 0}
var _shown: Dictionary = {}      # portals of others this side has found
var _known: Dictionary = {}      # every portal found so far, also one that is gone
var _winched: Dictionary = {}    # wounded a Seraph is winching up: its picture has him, the unit on the ground is not drawn beside it
var _alone: Dictionary = {}      # aircraft of no hangar (editor, scenario) that the entity layer has asked for
var _asked := false              # one of them since the last look
var _of = null                   # the world that was read last
var _tick := -1
var _read := 0.0
var _parts: Dictionary = {}      # json file -> its dictionary
var _tex: Dictionary = {}        # file -> [texture, last drawn]
var _wait: Dictionary = {}       # file -> [worker task, what it decoded]: a picture on its way
var late := 0                    # pictures a frame had to wait for (measuring, tests)
var _ground: Dictionary = {}     # building id -> the ground's colour there
var _map: Array = []             # the map's [width, height, terrain bytes] as last read between two steps: a picture is drawn while the next step may change w.map
var _spots: Dictionary = {}      # unit id -> [centre on the canvas, reach]
var _tall: Dictionary = {}       # building id -> [depth on the canvas, its picture's Rect2, metres it stands]: what can hide a low aircraft


static func attach(match_view, the_hud) -> Node:
	if match_view == null or not AirTube13.on(match_view.get("_world")):
		return null
	var n: Node2D = (load("res://presentation/view/air_surface13.gd") as GDScript).new()
	n.name = "AirSurface13"
	n.mv = match_view
	n.hud = the_hud
	match_view.air13 = n
	match_view.add_child(n)
	n.light = AirLight13.new()
	n.light.setup(n)
	n.add_child(n.light)
	for id in AirArt13.SETS:   # their lists are read while the match loads, not when the first one flies
		n.art.open(id)
	n.art.floor_views("")
	n._look()
	return n


func _ready() -> void:
	if mv is Object and mv.has_signal("world_events"):
		mv.world_events.connect(_on_events)


func _exit_tree() -> void:
	art.clear()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for f in _wait:
			_wait_for(int(_wait[f][0]))


func _process(delta: float) -> void:
	art.tick(ViewUtil.view_facing)   # also while the bunker view is open: its floors come from the same reader
	if mv == null:
		return
	t += delta
	_look()
	_pictures()
	if light != null:
		light.refresh()


# ---------------------------------------------------------------- reading the world (between steps only)
func _on_events(evs: Array) -> void:
	_look()
	for ev in evs:
		on_event(ev)


func _look() -> void:
	var w = mv.get("_world") if mv != null else null
	if w != null and (not mv.has_method("world_readable") or mv.world_readable()) and int(w.tick) != _tick:
		_tick = int(w.tick)
		_read = t
		read(w, int(mv.player_fid))
	elif _asked and w != null and (not mv.has_method("world_readable") or mv.world_readable()):
		_lone(w, {})


func read(w, fid: int) -> void:
	AirFloor13.read(w)
	_map = [] if w.map.is_empty() else [int(w.map.w), int(w.map.h), w.map.terrain]
	if w != _of:
		_of = w
		_fallen(w, fid)
	var old := works
	works = {}
	_shown = {}
	for id in w.sys_state.get(AirTube13.KEY, {}).get("tubes", {}):
		var tube: Dictionary = AirTube13.tube_of(w, id)
		if w.entities.has(int(tube.portal)):
			var e: Dictionary = w.entities[int(tube.portal)]
			if _mine(w, fid, int(e.owner)) or AirTube13.found_by(w, fid, id):
				_shown[int(e.id)] = true
				var r := _portal(w, tube, e, "central")
				r.up = float(tube.guns.up) / maxf(1.0, float(AirTube13.C5.ticks("gun_rise")))
				r.left = AirTube13._guns_left(e, int(e.hp))
				var aim: int = int(tube.guns.target) if int(tube.guns.target) >= 0 else int(tube.guns.air)
				if w.entities.has(aim):
					r.aim = w.entities[aim].pos
				_keep(r, old)
		if w.entities.has(int(tube.pad)):
			var e: Dictionary = w.entities[int(tube.pad)]
			var r := {"id": int(e.id), "bunker": int(id), "lift": 0.0, "busy": false, "down": bool(tube.lift_down), "crafts": [], "hp": _hp(e)}
			_keep(r, old)
			works[int(e.id)].bunker = int(id)
	var own: Dictionary = w.sys_state.get("air_basilisk13", {})
	var ramps: Dictionary = own.get("ramps", {}).merged(own.get("cradles", {}))   # the floors with a tube of their own: Basilisk and Seraph
	for id in ramps:
		var ramp: Dictionary = ramps[id]
		if w.entities.has(int(ramp.portal)):
			var e: Dictionary = w.entities[int(ramp.portal)]
			if _mine(w, fid, int(e.owner)) or AirTube13.seen_by(w, fid, e):
				_shown[int(e.id)] = true
				var r := _portal(w, AirTube13.tube_of(w, int(ramp.bunker)), e, String(ramp.lane))
				r.up = minf(1.0, float(r.k) * 4.0)
				r.left = 2
				if w.entities.has(int(ramp.get("aim", -1))):
					r.aim = w.entities[int(ramp.aim)].pos
				_keep(r, old)
	_known.merge(_shown)
	for id in works:
		if _tick % 100 == 0 or not old.has(id):
			_prepare(w.entities[id])
	if _tick % 200 == 0:
		for id in _tall.keys():
			if not w.entities.has(id):
				_tall.erase(id)
	var was := wing
	wing = {}
	_winched.clear()
	for id in Craft13.state(w).crafts:
		var c: Dictionary = Craft13.state(w).crafts[id]
		if Craft13.below(c):
			_in_tube(w, c, was.get(id, {}))
			continue
		var e: Dictionary = w.entities.get(int(id), {})
		if e.is_empty() or not e.has("wing13"):
			continue
		var s: Dictionary = e.wing13
		if String(s.act) == "" and String(c.act) == "rise":   # it has left its tube in this tick: the unit itself says so only in the next
			s = s.merged({"act": "rise"}, true)
		_craft(e, String(c.type), s, was.get(id, {}))
		_arrive(w, c, wing[int(id)], was.get(id, {}))
		if AirLitter13.needed(c):
			wing[int(id)].teams = AirLitter13.teams(w, c)
			for f in ["litter/litter.png", "litter/litter@2x.png"]:   # wanted as soon as it lands
				_fetch(f)
			if String(c.get("leg", "")) == "hoist":
				var all := float(Craft13.kind(c).hoist)
				wing[int(id)].merge({"hoist": clampf(1.0 - float(c.t) / all, 0.0, 1.0), "step": 1.0 / all, "out": String(c.goal) == "bring"})
				if c.has("pick"):
					_winched[int(c.pick)] = true
	for id in w.sys_state.get("air_furies13", {}).get("flights", {}):
		var e: Dictionary = w.entities.get(int(id), {})
		if not e.is_empty() and e.has("fury13"):
			_craft(e, "furies", {"act": String(e.fury13.leg), "alt": _fury_alt(w, e, was.get(id, {})), "name": "%s_%s" % [e.fury13.type, NOSE.get(String(e.fury13.nose), "j")]}, was.get(id, {}))
	_lone(w, was)


## A match that is seen for the first time, also a loaded one: what fell in the last two minutes still lies there. The world keeps a wreck of every building, with its
## tick (world._spawn_wreck); from then on the events tell.
func _fallen(w, fid: int) -> void:
	ruins.clear()
	for e in w.entities.values():
		if e.kind == "wreck" and is_flat(String(e.def)) and float(int(w.tick) - int(e.tick)) < RUIN_S * TPS:
			_falls(String(e.def), e.pos, int(e.from_owner) == fid, float(int(w.tick) - int(e.tick)) / TPS)


func _falls(d: String, pos: Vector2, seen: bool, ago := 0.0) -> void:
	ruins.append({"def": d, "size": int(IRIS.get(d, 8)), "pos": pos, "t": t - ago, "seen": seen})


## An aircraft without a hangar (put down in the editor or by a scenario) is in nobody's books: it flies where it is sent, with the pictures of its kind.
func _lone(w, was: Dictionary) -> void:
	_asked = false
	for id in _alone.keys():
		var e: Dictionary = w.entities.get(id, {})
		if e.is_empty():
			_alone.erase(id)
		elif not wing.has(id) and not e.has("fury13") and String(e.get("wing13", {}).get("type", "")) == "":
			var type := String(UNITS.get(String(e.def), "furies"))
			var own := String(e.def).split("_")   # a_ua05a_strix, a_ua05a_strix_j
			_craft(e, type, {"alt": ALONE[type], "name": "" if type != "furies" else "%s_%s" % [own[2], "j" if own.size() > 3 else {"strix": "w", "harpy": "g", "halo": "h"}[own[2]]]}, was.get(id, {}))


## Drones fly at 12 m: up to it out of the portal, down to it over the last tiles home. In decimetres.
func _fury_alt(w, e: Dictionary, o: Dictionary) -> int:
	var to := 120.0
	if String(e.fury13.leg) in ["home", "wait"]:
		var near := INF
		for id in works:
			if works[id].has("k") and w.entities.has(id) and int(w.entities[id].owner) == int(e.owner):
				near = minf(near, (w.entities[id].pos as Vector2).distance_to(e.pos))
		to = 120.0 * clampf(near / 5.0, 0.0, 1.0)
	return int(move_toward(float(o.get("alt", 0.0 if String(e.fury13.leg) == "out" else to)), to, 10.0))


static func _mine(w, fid: int, owner: int) -> bool:
	return owner == fid or w.is_ally(fid, owner)


static func _hp(e: Dictionary) -> float:
	return float(e.hp) / maxf(1.0, float(e.max_hp))


func _portal(_w, tube: Dictionary, e: Dictionary, lane: String) -> Dictionary:
	var iris: Dictionary = tube.get("lanes", {}).get(lane, {}).get("iris", {})
	return {"id": int(e.id), "bunker": int(tube.get("bunker", -1)), "lane": lane, "k": float(iris.get("pos", 0)) / maxf(1.0, float(iris.get("full", 1))), "up": 0.0, "left": 0, "aim": null,
		"hp": _hp(e), "crafts": [], "shot": -9.0, "flash": -9.0}


## The record of this tick beside the one before it: what moves is drawn between the two.
func _keep(r: Dictionary, old: Dictionary) -> void:
	var o: Dictionary = old.get(int(r.id), {})
	for k in ["k", "up", "lift"]:
		if r.has(k):
			r[k + "0"] = float(o.get(k, r[k]))
	for k in ["shot", "flash"]:
		if o.has(k):
			r[k] = o[k]
	r.old = o.get("crafts", [])
	works[int(r.id)] = r


## An aircraft in the last metres of its tube, or on the pad's lift.
func _in_tube(w, c: Dictionary, o := {}) -> void:
	if not String(c.state) in ["launch", "sink", "lift_up", "lift_down"]:
		return
	var deep := _ramp_deep(w, c) if String(c.type) == "basilisk" and not String(c.state).begins_with("lift") else (Craft13.depth(w, c) + 1.0) * PITCH
	for id in works:
		var r: Dictionary = works[id]
		var pad: bool = r.has("lift")
		if int(r.bunker) != int(c.bunker) or pad != String(c.state).begins_with("lift") or not pad and String(r.lane) != String(Craft13.kind(c).lane):
			continue
		var x := {"id": int(c.id), "type": String(c.type), "deep": deep, "deep0": deep, "yaw": float(c.unit.get("facing", 0.0)), "owner": int(c.owner), "up": String(c.state) in ["launch", "lift_up"]}
		if not o.is_empty() and not bool(x.up):   # it was over the opening a tick ago: from that height
			var own := _own(x.type, tube_pose(x.type, false, pad))   # its picture hangs that high over the ground already
			x.deep0 = (own - maxf(height(alt_of(o, 1.0)), own)) / M
		for b in r.old:
			if int(b.id) == int(c.id):
				x.deep0 = b.deep
		r.crafts.append(x)
		if pad:
			r.lift0 = maxf(0.0, x.deep0)
			r.lift = deep
			r.busy = true


## Pixels between the ground and an aircraft in this picture.
func _own(type: String, q: Array) -> float:
	var f: Dictionary = art.frame_at(type, String(q[0]), float(q[1]))
	return art.alt_of(type, f.sheet, f.frame) * 10.0


## Metres down the Basilisk's ramp. Out: the sled's shot, faster and faster, at the rim in the last tick before the booking has it leave. In: from the rim down at an even pace.
func _ramp_deep(w, c: Dictionary) -> float:
	var b: Dictionary = AirTube13.booking(w, int(c.bunker), int(c.book))
	if b.is_empty() or int(b.start) < 0:
		return (Craft13.depth(w, c) + 1.0) * PITCH
	if String(c.state) == "sink":
		return PITCH * float(int(w.tick) - int(b.cross[0])) / RAMP_IN
	var from := float(int(b.start) + int(Craft13.kind(c).catapult.load))
	return (float(b.floor) + 1.0) * PITCH * (1.0 - pow(clampf((float(w.tick) - from) / maxf(1.0, float(b.cross[1]) - 1.0 - from), 0.0, 1.0), 2.0))


func _craft(e: Dictionary, type: String, s: Dictionary, o: Dictionary) -> void:
	var pos: Vector2 = e.pos
	var v: float = pos.distance_to(o.pos) * TPS / maxf(1.0, float(_tick - int(o.get("tick", _tick - 1)))) if o.has("pos") else 0.0
	var act := String(s.get("act", ""))
	var same: bool = o.get("act", "?") == act
	var fly := v > HOVER if type != "basilisk" else v > HOVER * 0.5
	wing[int(e.id)] = {"id": int(e.id), "type": type, "name": String(s.get("name", "")), "act": act, "since": o.since if same else _read, "alt": float(s.get("alt", 0)), "alt0": float(o.get("alt", s.get("alt", 0))),
		"bank": int(s.get("bank", 0)), "sweep": int(s.get("sweep", 0)), "yaw": float(e.get("facing", 0.0)), "yaw0": float(o.get("yaw", e.get("facing", 0.0))), "hp": _hp(e), "pos": pos, "tick": _tick,
		"fly": fly, "turned": o.turned if o.get("fly", fly) == fly and o.has("turned") else (_read if o.has("fly") else -9.0), "shot": o.get("shot", ""), "shot_at": o.get("shot_at", -9.0), "last": o.get("last", {}), "owner": int(e.owner)}


## Coming home on a booking: `q` runs 0 to 1 until it is at the rim of the tube, or down on the pad's lift. The simulation holds it at 15 m until the tick its
## time comes; the picture has the wings in and the aircraft at the rim by then. A booking that moves away again lets it go up again, never in one step.
func _arrive(w, c: Dictionary, r: Dictionary, o: Dictionary) -> void:
	r.q0 = 0.0 if String(c.act) == "rise" else float(o.get("q", 0.0))
	r.q = move_toward(r.q0, 0.0, 2.0 / FOLD)
	r.pad = bool(o.get("pad", false))
	r.open = String(c.act) == "rise" and (bool(o.get("open", false)) or not o.is_empty() and String(o.act) != "rise")   # off the pad or the field: its wings are out
	if String(c.act) != "home" or int(c.book) < 0:
		return
	var b: Dictionary = AirTube13.booking(w, int(c.bunker), int(c.book))
	if b.is_empty() or int(b.start) < 0 or String(b.error) != "":
		return
	r.pad = String(b.lane) == AirTube13.PAD_LANE
	var span := TOUCH if r.pad else FOLD + DROP
	var left := float((int(b.start) + AirTube13.C5.ticks("pad_touch") / 2 if r.pad else int(b.cross[0])) - int(w.tick))
	var at: Vector2 = Craft13.pad_pos(w, int(c.bunker)) if r.pad else Craft13.door_pos(w, c)
	if left <= span and (r.pos as Vector2).distance_to(at) < 1.0:
		r.q = 1.0 if left <= 0.0 else r.q0 + (1.0 - r.q0) / (left + 1.0)


## The height an aircraft is drawn at, decimetres, `u` of the way through this tick. On its way in it falls faster and faster into the tube, or comes down softly on the pad.
static func alt_of(c: Dictionary, u: float) -> float:
	var alt := lerpf(float(c.alt0), float(c.alt), u)
	var q := lerpf(float(c.get("q0", 0.0)), float(c.get("q", 0.0)), u)
	if q <= 0.0:
		return alt
	return alt * (1.0 - smoothstep(0.0, 1.0, q)) if bool(c.pad) else alt * (1.0 - pow(maxf(0.0, (q * (FOLD + DROP) - FOLD) / DROP), 2.0))


# ---------------------------------------------------------------- what other views ask
## An enemy portal this side has not found: not drawn, not listed, not selectable, not on the minimap.
func hides(e: Dictionary) -> bool:
	return IRIS.has(String(e.get("def", ""))) and int(e.owner) != int(mv.player_fid) and not mv._ally_fids.has(int(e.owner)) and bool(e.get("built", true)) and not _shown.has(int(e.id))


## The same for a side's memory of buildings (w.memory): what it never found it does not remember either.
func hides_memory(id: int, m: Dictionary) -> bool:
	return IRIS.has(String(m.get("def", ""))) and int(m.owner) != int(mv.player_fid) and not mv._ally_fids.has(int(m.owner)) and not _known.has(id)


## Portals and the pad lie flat: they have no roof to point at and no walls to outline.
static func is_flat(def: String) -> bool:
	return def == PAD or IRIS.has(def)


static func is_craft(def: String) -> bool:
	return UNITS.has(def) or def.begins_with("a_ua05")


## The aircraft whose picture is under a canvas point (they are drawn far above their ground point), or null.
func at(p: Vector2):
	var best = null
	var d := 1.0
	for id in _spots:
		var q: Vector2 = (p - _spots[id][0]) / float(_spots[id][1])
		if Vector2(q.x, q.y * 1.7).length() < d and mv.world.entities.has(id):
			d = Vector2(q.x, q.y * 1.7).length()
			best = mv.world.entities[id]
	return best


## Where an aircraft's shots leave it on the canvas: its nose, at the height it is drawn. The picture of its gun has the flash.
func nose(id: int) -> Vector2:
	var c: Dictionary = wing[id]
	return mv.world_to_screen(c.pos + Vector2.from_angle(float(c.yaw)) * float(NOSE_AT.get(String(c.type), 0.3))) - Vector2(0, float(lift.get(id, 34.0)))


func on_event(ev: Dictionary) -> void:
	match String(ev.type):
		"ShotFired":
			var c: Dictionary = wing.get(int(ev.get("shooter", -1)), {})
			var wid := String(ev.get("weapon", ""))
			if not c.is_empty() and HIT.has(wid):
				c.shot = "missile" if wid.ends_with("missile") or wid.ends_with("frag") else "gun"
				if c.shot == "gun" or t - float(c.shot_at) > 0.8:
					c.shot_at = t
			if HIT.has(wid) and _sees(ev.to):
				var far := ViewUtil.iso(ev.from).distance_to(ViewUtil.iso(ev.to)) / 480.0 if wid.ends_with("missile") else 0.0
				fxs.append({"set": HIT[wid][0], "fx": HIT[wid][1], "pos": ev.to, "t": t + clampf(far, 0.0, 0.9), "lift": float(lift.get(int(ev.get("target", -1)), 0.0))})
		"AirDefence":
			if wing.has(int(ev.id)):
				wing[int(ev.id)].merge({"shot": "chaff", "shot_at": t}, true)
		"AirGunsFired":
			for id in works:
				if int(works[id].bunker) == int(ev.building_id) and works[id].has("k"):
					works[id].shot = t
					var e = mv.world.entities.get(int(ev.target)) if mv.get("_world") != null else null
					if e != null and mv.get("fx_layer") != null and _sees(e.pos) and works[id].left > 0:
						_tracers(id, e)
		"AirLaunched":
			for id in works:
				if int(works[id].bunker) == int(ev.building_id) and works[id].has("k") and String(works[id].lane) == String(AirTube13.C5.craft(String(ev.craft)).get("lane", "")):
					works[id].flash = t
		"EntityDestroyed":
			var d := String(ev.get("def", ""))
			if String(ev.get("cause", "")) in ["cancelled", "abandoned"]:
				pass   # it never stood there
			elif d == PAD or IRIS.has(d) and (_shown.has(int(ev.id)) or int(ev.get("owner", -1)) == int(mv.player_fid)):
				_falls(d, ev.pos, int(ev.get("owner", -1)) == int(mv.player_fid) or _sees(ev.pos))
			if is_craft(d) and (lift.has(int(ev.id)) or _sees(ev.pos)):   # drawn a moment ago: seen to fall, also when it was the only eye there
				var c: Dictionary = wing.get(int(ev.id), {})
				var type := String(UNITS.get(d, "furies"))
				crashes.append({"id": int(ev.id), "set": type, "seq": "crash" if type != "furies" else String(c.get("name", "strix_w")) + "_crash", "pos": ev.pos, "yaw": float(c.get("yaw", 0.0)), "t": t,
					"lift": float(lift.get(int(ev.id), 0.0)), "owner": int(ev.get("owner", -1)), "last": {}, "hit": false})
				if type == "wyvern":
					fxs.append({"set": type, "fx": "eject", "pos": (ev.pos as Vector2) + Vector2(1.2, -0.6), "t": t + 0.4, "lift": 0.0})


func _sees(p: Vector2) -> bool:
	return mv.cell_visible(Vector2i(floori(p.x), floori(p.y)))


func _tracers(id: int, e: Dictionary) -> void:
	var b = mv.world.entities.get(id)
	if b == null:
		return
	var man := _json("portal/%s.json" % _kit(b))
	var mz: Array = _json("portal/guns.json").muzzle
	for q in man.guns.slice(0, int(works[id].left)):
		var g: Vector2 = b.pos + Vector2(q[0], q[1])
		var yaw := roundf((e.pos - g).angle() / (PI / 4.0)) * (PI / 4.0)
		var from: Vector2 = mv.world_to_screen(g + Vector2.from_angle(yaw) * float(mz[0]) / 4.0) - Vector2(0, float(mz[2]) * M)
		mv.fx_layer._fx.append({"kind": "tracer", "t": 0.0, "life": 0.1, "a": from, "b": mv.world_to_screen(e.pos) - Vector2(0, 8.0 + float(lift.get(int(e.id), 0.0))), "size": 1.6, "color": Color(1.0, 0.8, 0.4)})


# ---------------------------------------------------------------- the entity layer's list
func begin(el) -> void:
	items.clear()
	shine.clear()
	lift.clear()
	_spots.clear()
	counts = {"portals": 0, "pads": 0, "craft": 0, "tube": 0, "wrecks": 0}
	for i in range(crashes.size() - 1, -1, -1):
		if not _push_crash(el, crashes[i]):
			crashes.remove_at(i)
	for i in range(ruins.size() - 1, -1, -1):
		var left := RUIN_S - (t - float(ruins[i].t))
		if left <= 0.0:
			ruins.remove_at(i)
			continue
		ruins[i].seen = bool(ruins[i].seen) or _sees(ruins[i].pos)
		if bool(ruins[i].seen) and mv.cell_explored(Vector2i(ruins[i].pos)):   # once seen it stays in the fog, as a wreck does: a portal's own eyes are gone with it
			_item(el, 0, Y_OFF_FLAT, _ruin.bind(ruins[i], mv.world_to_screen(ruins[i].pos), Color(1, 1, 1, clampf(left / 10.0, 0.0, 1.0))))
	for i in range(fxs.size() - 1, -1, -1):
		var f: Dictionary = fxs[i]
		var q: Dictionary = art.manifest(f.set).get("fx", {}).get(f.fx, {})
		var at := (t - float(f.t)) * float(q.get("fps", 12))
		if q.is_empty() or at >= float(q.n):
			fxs.remove_at(i)
		elif at >= 0.0:
			var p: Dictionary = art.fx_piece(f.set, f.fx, int(at), 0, 1, f.get("last", {}))
			f.last = p
			var g: Vector2 = mv.world_to_screen(f.pos)
			_shines(p, g - Vector2(0, f.lift))
			_item(el, 1 if float(f.lift) > 0.0 else 0, g.y + 2.0, _body.bind(p, g - Vector2(0, f.lift), Color.WHITE))


func _item(el, layer: int, y: float, what: Callable) -> void:
	el._push(layer, maxf(y, 1.0 - float(el.Y_OFF)), PAGE + items.size(), Rect2(), Vector2.ZERO, Vector2.ZERO, Color.WHITE)
	items.append(what)


func draw_item(ci: CanvasItem, i: int) -> void:
	if i < items.size():
		(items[i] as Callable).call(ci)


func _shines(p: Dictionary, at_px: Vector2) -> void:
	if not p.is_empty():
		shine.append(Rect2(at_px + p.at, p.size))


## A picture whose lamps the light layer picks out in another way (air_light13.gd SHAFT, PAD_LAMPS).
func _lamps(ci: CanvasItem, mod: Color, how: float) -> Color:
	return Color(mod.r + how, mod.g, mod.b, mod.a) if light != null and ci == light.pen else mod


static func _body(ci: CanvasItem, p: Dictionary, at_px: Vector2, mod: Color) -> void:
	AirArt13.draw_body(ci, p, at_px, 1.0, mod)


static func _shadow(ci: CanvasItem, p: Dictionary, at_px: Vector2, mod: Color) -> void:
	AirArt13.draw_shadow(ci, p, at_px, 1.0, mod)


## A building or a wreck of the entity layer's list. True: drawn here. `live` false: only remembered.
func push_static(el, e: Dictionary, g: Vector2, mod: Color, live := true) -> bool:
	var d := String(e.get("def", ""))
	if e.kind == "wreck" and UNITS.has(d):
		for c in crashes:
			if c.pos.distance_to(e.pos) < 1.0 and t - float(c.t) < CRASH + 0.3:
				return true
		_push_wreck(el, e, g, mod)
		return true
	if not is_flat(d):
		return false
	if not live and hides_memory(int(e.id), e):
		return true
	if e.kind == "wreck":
		return true   # its ruin is drawn from the event
	var r: Dictionary = works.get(int(e.id), {}) if live else {}
	if d == PAD:
		counts.pads += 1
		if not r.is_empty():
			shine.append(Rect2(g - Vector2(256, 128), Vector2(512, 256)))
		_item(el, 0, Y_OFF_FLAT, _pad.bind(e, r, g, mod))
		return true
	counts.portals += 1
	_item(el, 0, Y_OFF_FLAT, _iris.bind(e, r, g, mod))
	if not bool(e.get("built", true)) or r.is_empty():
		return true
	var man := _json("portal/%s.json" % _kit(e))
	var up := lerpf(float(r.up0), float(r.up), _u())
	if float(r.k0) + float(r.k) > 0.0:   # the lamps in the shaft, the flash of a launch and of its guns
		var half := Vector2(45.25, 22.63) * (float(e.get("size", 13)) / 2.0 + 2.0)
		shine.append(Rect2(g - half, half * 2.0))
	for i in man.guns.size():
		var q := Vector2(man.guns[i][0], man.guns[i][1])
		if up > 0.0:
			var at_px := g + ViewUtil.iso(q)
			_item(el, 0, at_px.y, _gun.bind(r, i, e.pos + q, at_px, up, q.angle(), mod))
	return true


## An aircraft of the entity layer's unit loop. True: drawn here.
func push_craft(el, id: int, dname: String, sp: Vector2, z: float, mod: Color) -> bool:
	if not is_craft(dname):
		if _winched.is_empty() or not _winched.has(id):
			return false
		var n: int = el.vis_units.size()
		if n > 0 and n == el.vis_sp.size() and int(el.vis_units[n - 1].id) == id:   # the entity layer has just listed him: no health bar over empty ground either
			el.vis_units.resize(n - 1)
			el.vis_sp.resize(n - 1)
		return true
	var c: Dictionary = wing.get(id, {})
	if c.is_empty():
		if not _alone.has(id):
			_alone[id] = true
			_asked = true
		return false
	var u := _u()
	var alt := alt_of(c, u)
	var q := pose(c, t, art, u)
	var f: Dictionary = art.frame_at(String(c.type), String(q[0]), float(q[1]), bool(q[2]))
	if f.is_empty():
		return false
	var row: int = art.row_of(String(c.type), lerp_angle(float(c.yaw0), float(c.yaw), u), ViewUtil.view_facing)
	var p: Dictionary = art.piece(String(c.type), f.sheet, f.frame, row, AirArt13.density_for(z), mv.team_color(int(c.owner)), c.last)
	c.last = p
	if p.is_empty():
		return true
	var own: float = float(p.alt_m) * 10.0
	var h := maxf(height(alt), own)
	lift[id] = h
	if h > 34.0:
		el.air_dy12[id] = 34.0 - h
	el.air_shadowed[id] = true
	counts.craft += 1
	_spots[id] = [sp - Vector2(0, h + 10.0), clampf(p.size.x * 0.36, 22.0, 80.0)]
	var hole := 0.0   # over an open portal the ground is far below: its shadow and its dust go as the blades do
	for b in works:
		if works[b].has("k") and float(works[b].k) > 0.0:
			hole = maxf(hole, smoothstep(0.1, 0.5, lerpf(float(works[b].k0), float(works[b].k), u)) * _over(int(b), c.pos))
	if hole < 1.0:
		_item(el, 0, Y_OFF_FLAT + 1.0, _shadow.bind(p, sp, Color(1, 1, 1, mod.a * (1.0 - hole) * clampf(1.15 - h / 220.0, 0.45, 1.0))))
	if h < 80.0 and (h > own or String(c.act) in ["rise", "land", "home", "station", "down", "up", "jump"]) and String(c.type) != "furies" and hole < 1.0:
		var w: Dictionary = art.fx_piece(String(c.type), "wash", int(t * 10.0) % 8, art.fx_row(String(c.type), "wash", ground_kind(c.pos)), 1)
		_item(el, 0, Y_OFF_FLAT + 1.0, _body.bind(w, sp, Color(1, 1, 1, (1.0 - hole) * (1.0 - h / 90.0))))
	if String(c.act) in ["board", "out"] and c.has("teams"):
		litter.push(el, c, sp, z, mod, u)
	_shines(p, sp - Vector2(0, h - own))
	var front := _hidden_by(sp.y, alt / 10.0, Rect2(sp + p.at - Vector2(0, h - own), p.size)) if h > 44.0 else INF
	_item(el, 1 if h > 44.0 and front == INF else 0, sp.y + 1.0 if front == INF else maxf(sp.y + 1.0, front - 1.0), _body.bind(p, sp - Vector2(0, h - own), mod))
	return true


## A building as the entity layer has just drawn it (its hook): remembered when it is higher than an aircraft on the ground.
func stands(id: int, gs: Vector2, off: Vector2, size: Vector2) -> void:
	var m := (-off.y - size.x * 0.25) / 10.0   # the picture's top over the middle of its ground, without the back half of the ground itself
	if m > 4.4:
		_tall[id] = [gs.y, Rect2(gs + off, size), m]
	else:
		_tall.erase(id)


## Depth of the first building in front of an aircraft that is higher than it flies and covers its picture; INF: none, it is over everything.
func _hidden_by(y: float, alt_m: float, r: Rect2) -> float:
	var out := INF
	var st: Dictionary = mv.snap.get("statics", {})
	for id in _tall:
		var q: Array = _tall[id]
		if float(q[2]) > alt_m and float(q[0]) > y and float(q[0]) < out and (q[1] as Rect2).intersects(r) and st.has(id):
			out = q[0]
	return out


## 1 over the opening of a portal, 0 beside it, soft at its rim.
func _over(id: int, pos: Vector2) -> float:
	var e = mv.snap.get("statics", {}).get(id)
	return 0.0 if e == null else 1.0 - smoothstep(0.36, 0.46, (e.pos as Vector2).distance_to(pos) / float(e.get("size", 6)))


func _u() -> float:
	return clampf((t - _read) * TPS, 0.0, 1.0)


## Pixels above the ground for a height in decimetres: true to scale near the ground, then flatter, so that a jet at 60 m stays on the screen with its shadow.
static func height(dm: float) -> float:
	var m := dm / 10.0
	return m * 10.0 if m <= 5.0 else 50.0 + 28.0 * log(1.0 + (m - 5.0) / 8.0)


## The picture for what an aircraft does: [sequence, seconds into it, backwards].
static func pose(c: Dictionary, now: float, a, u := 1.0) -> Array:
	var type := String(c.type)
	var age := now - float(c.since)
	var act := String(c.act)
	if type == "furies":
		var n := String(c.name) + "_"
		var s := String(FURY.get(act, "move"))
		if act == "out" and age > a.seconds_of(type, n + "launch"):
			s = "move"
		if c.fly == false and act != "out" and act != "dive":
			s = "idle"
		for x in [s, "hover" if s == "idle" else "terminal", "move"]:
			if a.seconds_of(type, n + x) > 0.0:
				return [n + x, age if s in ["launch", "dive"] else now, false]
	if act == "rise":
		var s := "launch" if not bool(c.get("open", false)) or type == "wyvern" else ("home" if type == "basilisk" else "land")
		return [s, minf(age / float(RISE.get(type, 3.0)), 1.0) * a.seconds_of(type, s) * 0.999, s != "launch"]
	if act == "land":
		var s := "home" if type == "basilisk" else ("land" if type in ["gryphon", "seraph"] else "launch")
		return [s, minf(age / LAND, 1.0) * a.seconds_of(type, s) * 0.999, type == "wyvern"]
	var q := lerpf(float(c.get("q0", 0.0)), float(c.get("q", 0.0)), u)
	if act == "home" and q > 0.0:   # down on the pad's lift, or into its tube: wings in before it goes down, and as the tube then shows it
		var flat: bool = bool(c.pad) and type in ["gryphon", "seraph"]
		var s := "home" if type == "basilisk" else ("land" if flat else "launch")
		return [s, minf(1.0, q if bool(c.pad) else q * (FOLD + DROP) / FOLD) * a.seconds_of(type, s) * 0.999, type != "basilisk" and not flat]
	if act == "down" and type in ["gryphon", "seraph"] or act == "up" and age < UP:   # on open ground: down and the ramp open, and the other way round
		var from := float(LOW.get(type, 0.0))
		var span: float = a.seconds_of(type, "land") - from
		return ["land", from + minf(age / DOWN, 1.0) * span * 0.999, false] if act == "down" else ["land", age / UP * span * 0.999, true]
	if type == "seraph" and act == "hoist":   # the litter goes down and up once for every man, in the time the rules give it; at a hospital the other way round
		return ["hoist", minf(float(c.get("hoist", 0.0)) + float(c.get("step", 0.0)) * (u - 1.0), 0.999) * a.seconds_of(type, "hoist"), bool(c.get("out", false))]
	if type == "seraph" and act == "corkscrew":
		return ["spiral", now, false]
	if float(c.alt) <= 0.0:   # on the pad or on open ground
		if type in ["gryphon", "seraph"]:
			return ["unload", now, false] if type == "gryphon" and act == "out" and (c.get("teams", []) as Array).is_empty() else ["land", 99.0, false]   # doors and ramp stay open; litter teams: air_litter13.gd
		return ["home" if type == "basilisk" else "launch", 99.0 if type == "basilisk" else 0.0, false]
	if type == "gryphon" and act == "jump":
		return ["drop", age, false]
	var shot := now - float(c.shot_at)
	var seq := ""
	match [type, String(c.shot)]:
		["wyvern", "missile"]: seq = "run" if c.fly else "station"
		["wyvern", "gun"], ["gryphon", "gun"], ["basilisk", "gun"]: seq = "gun"
		["gryphon", "missile"]: seq = "salvo"
		["gryphon", "chaff"]: seq = "chaff"
		["basilisk", "missile"]: seq = "shot"
	if seq != "" and shot < (0.3 if seq == "gun" else a.seconds_of(type, seq)):
		return [seq, fmod(shot, 0.25) if seq == "gun" else shot, false]
	var turned := now - float(c.turned)
	if turned < TURN and a.seconds_of(type, "to_cruise") > 0.0:
		return ["to_cruise", turned / TURN * a.seconds_of(type, "to_cruise") * 0.999, not c.fly]
	if c.fly and absi(int(c.bank)) > 9:
		return ["bank_r" if int(c.bank) > 0 else "bank_l", now, false]
	var hurt := 3 if float(c.hp) < 0.25 else (2 if float(c.hp) < 0.5 else (1 if float(c.hp) < 0.75 else 0))
	while hurt > 0:
		if a.seconds_of(type, "dmg%d" % hurt) > 0.0:
			return ["dmg%d" % hurt, now, false]
		hurt -= 1
	if not c.fly:
		return ["idle", now, false]
	var fast := {"wyvern": "ab", "gryphon": "dash", "basilisk": "dash"}
	if int(c.sweep) == 1 and fast.has(type):
		return [fast[type], now if type == "wyvern" else age, false]
	return ["move", now, false]


func ground_kind(p: Vector2) -> String:
	if _map.is_empty() or p.x < 0 or p.y < 0 or p.x >= float(_map[0]) or p.y >= float(_map[1]):
		return "dust"
	match int(_map[2][floori(p.y) * int(_map[0]) + floori(p.x)]):
		Terrain.WATER, Terrain.SHALLOW, Terrain.DEEP, Terrain.FORD: return "water"
		Terrain.FOREST: return "leaves"
	return "dust"


# ---------------------------------------------------------------- crash and wreck
func _push_crash(el, c: Dictionary) -> bool:
	var age := t - float(c.t)
	if age > CRASH + 14.0 or age > CRASH + 0.4 and UNITS.values().has(c.set) and _has_wreck(c.pos):
		return false
	var f: Dictionary = art.frame_at(c.set, c.seq, age)
	if f.is_empty():
		return false
	var p: Dictionary = art.piece(c.set, f.sheet, f.frame, art.row_of(c.set, float(c.yaw), ViewUtil.view_facing), 1, mv.team_color(int(c.owner)), c.last)
	c.last = p
	if p.is_empty():
		return true
	var g: Vector2 = mv.world_to_screen(c.pos)
	var fall := maxf(0.0, float(c.lift) - 34.0) * (1.0 - pow(clampf(age / 0.62, 0.0, 1.0), 2.0))
	if not c.hit and age > 0.62:
		c.hit = true
		if mv.get("fx_layer") != null:
			mv.fx_layer._e().explosion(g, 14.0 if c.set == "furies" else 26.0, "scorch")
	var fade := Color(1, 1, 1, clampf((CRASH + 14.0 - age) / 3.0, 0.0, 1.0))
	_item(el, 0, Y_OFF_FLAT + 1.0, _shadow.bind(p, g, fade))
	_shines(p, g - Vector2(0, fall))
	_item(el, 1 if fall > 10.0 else 0, g.y, _body.bind(p, g - Vector2(0, fall), fade))
	return true


func _has_wreck(pos: Vector2) -> bool:
	var st: Dictionary = mv.snap.get("statics", {})
	for id in st:
		if st[id].kind == "wreck" and (st[id].pos as Vector2).distance_to(pos) < 1.0:
			return true
	return false


func _push_wreck(el, e: Dictionary, g: Vector2, mod: Color) -> void:
	var type := String(UNITS[String(e.def)])
	var f: Dictionary = art.frame_at(type, "crash", 99.0)
	var p: Dictionary = art.piece(type, f.sheet, f.frame, art.row_of(type, float(e.get("facing", 0.0)), ViewUtil.view_facing), 1, mv.team_color(int(e.get("from_owner", -1))))
	counts.wrecks += 1
	_item(el, 0, Y_OFF_FLAT + 1.0, _shadow.bind(p, g, mod))
	_item(el, 0, g.y, _body.bind(p, g, mod))


# ---------------------------------------------------------------- portal, guns, pad
static func _kit(e: Dictionary) -> String:
	return "big" if int(e.get("size", 13)) >= 13 else ("ramp" if int(e.size) <= 6 else "cradle")


## Everything a portal or a pad can show is read on worker threads as soon as one stands on the map: when its iris moves, its guns come up or it is destroyed the
## pictures are there. (Decoding them in the frame that first drew them held the game up.) It stays as long as one stands there.
func _prepare(e: Dictionary) -> void:
	for file in ["pad/pad.json"] if String(e.def) == PAD else ["portal/%s.json" % _kit(e), "portal/guns.json"]:
		for p in _json(file).parts.values():
			if not String(p.file).ends_with("site.png"):
				_fetch(String(p.file))


func _fetch(f: String) -> void:
	if _tex.has(f):
		_tex[f][1] = t
	elif not _wait.has(f):
		var out: Array = []
		_wait[f] = [WorkerThreadPool.add_task(func() -> void: out.append(ArtCatalog.decode(AirArt13.DIR + f)), false, "air portal"), out]


## Once a frame: a few of the pictures that are ready become textures, and those of no portal on the map go.
func _pictures() -> void:
	var left := LAND_BYTES
	for f in _wait.keys():
		if left <= 0:
			break
		if WorkerThreadPool.is_task_completed(int(_wait[f][0])):
			left -= _land(f)
	for f in _tex.keys():
		if t - float(_tex[f][1]) > IDLE_S:
			_tex.erase(f)
	if art != null and art.get("others") != null:
		art.others = bytes()


## Waits for a worker that reads a picture. In an exported game it gets the picture from the renderer (ArtCatalog.decode), and the renderer answers only when this
## thread serves it: waiting without that, both would stand for ever.
static func _wait_for(id: int) -> void:
	while not WorkerThreadPool.is_task_completed(id):
		RenderingServer.force_sync()
		OS.delay_usec(200)
	WorkerThreadPool.wait_for_task_completion(id)


func _land(f: String) -> int:
	_wait_for(int(_wait[f][0]))
	var img: Image = _wait[f][1][0]
	_wait.erase(f)
	_tex[f] = [ImageTexture.create_from_image(img) if img != null else null, t]
	return img.get_data_size() if img != null else 0


func _json(file: String) -> Dictionary:
	if not _parts.has(file):
		_parts[file] = JSON.parse_string(FileAccess.get_file_as_string(AirArt13.DIR + file))
	return _parts[file]


func _picture(file: String) -> Texture2D:
	if not _tex.has(file):
		late += 1
		if _wait.has(file):
			_land(file)
		else:
			var img: Image = ArtCatalog.decode(AirArt13.DIR + file)
			_tex[file] = [ImageTexture.create_from_image(img) if img != null else null, t]
	_tex[file][1] = t
	return _tex[file][0]


## Bytes of the portal and pad pictures that are loaded now.
func bytes() -> int:
	var n := 0
	for f in _tex:
		if _tex[f][0] != null:
			n += _tex[f][0].get_width() * _tex[f][0].get_height() * 4
	return n


static func _round(at_px: Vector2, r: float, z := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 48:
		out.append(at_px + Vector2(cos(i * TAU / 48) * r * 45.25, sin(i * TAU / 48) * r * 22.63 - z * M))
	return out


## The round and all the space over it up to `z` metres: what stands in a hole may rise out of it but not show through its rim.
static func _bore(at_px: Vector2, r: float, z: float) -> PackedVector2Array:
	if z <= 0.0:
		return _round(at_px, r)
	var pts := _round(at_px, r)
	pts.append_array(_round(at_px, r, z))
	return Geometry2D.convex_hull(pts)


## Light that is strongest in the middle and gone at the edge.
static func _glow(ci: CanvasItem, g: Vector2, r: float, c: Color) -> void:
	var rim := _round(g, r)
	var none := Color(c, 0.0)
	for i in rim.size():
		ci.draw_polygon(PackedVector2Array([g, rim[i], rim[(i + 1) % rim.size()]]), PackedColorArray([c, none, none]))


## Part `f` of a picture at a place, only inside `clip`.
func _part(ci: CanvasItem, rec: Dictionary, at_px: Vector2, clip: PackedVector2Array, mod := Color.WHITE, f := 0, row := 0) -> void:
	var tex := _picture(String(rec.file))
	if tex == null:
		return
	var size := Vector2(rec.w, rec.h)
	var src := Vector2(f * size.x, row * size.y)
	var dst := (at_px - Vector2(rec.pivot[0], rec.pivot[1])).round()
	if clip.is_empty():
		ci.draw_texture_rect_region(tex, Rect2(dst, size), Rect2(src, size), mod)
		return
	cut(ci, tex, Rect2(src, size), Rect2(dst, size), clip, mod)


static func cut(ci: CanvasItem, tex: Texture2D, src: Rect2, dst: Rect2, clip: PackedVector2Array, mod: Color) -> void:
	var box := PackedVector2Array([dst.position, Vector2(dst.end.x, dst.position.y), dst.end, Vector2(dst.position.x, dst.end.y)])
	for poly in Geometry2D.intersect_polygons(box, clip):
		var uv := PackedVector2Array()
		for q in poly:
			uv.append((src.position + (q - dst.position) / dst.size * src.size) / tex.get_size())
		ci.draw_colored_polygon(poly, mod, uv, tex)


## The ground's colour where a portal lies: its cover takes it on.
func ground_color(e: Dictionary) -> Color:
	var id := int(e.id)
	if _ground.has(id):
		return _ground[id]
	var tl = mv.get("terrain_layer")
	var sum := Vector3.ZERO
	var n := 0.0
	if tl != null and not _map.is_empty() and tl.has_method("_tile_for"):
		for k in 9:
			var c := Vector2i(e.pos) + Vector2i(k % 3 - 1, k / 3 - 1) * (int(e.get("size", 6)) / 3)
			if c.x < 0 or c.y < 0 or c.x >= int(_map[0]) or c.y >= int(_map[1]):
				continue
			var img: Image = tl._tile_for(int(_map[2][c.y * int(_map[0]) + c.x]), 0, c.x, c.y)
			if img == null or img.is_compressed():
				continue
			for i in 48:
				var q := img.get_pixel(int(img.get_width() * (0.3 + 0.4 * float(i % 8) / 7.0)), int(img.get_height() * (0.35 + 0.3 * float(i / 8) / 5.0)))
				if q.a > 0.5:
					sum += Vector3(q.r, q.g, q.b)
					n += 1.0
	if n == 0.0:
		return Color(0.36, 0.41, 0.27)
	_ground[id] = Color(sum.x / n, sum.y / n, sum.z / n)
	return _ground[id]


func _iris(ci: CanvasItem, e: Dictionary, r: Dictionary, g: Vector2, mod: Color) -> void:
	var s := _kit(e)
	var man := _json("portal/%s.json" % s)
	var p: Dictionary = man.parts
	var all := PackedVector2Array()
	if not bool(e.get("built", true)):
		_part(ci, p[s + "_site"], g, all, mod)
		return
	var c := ground_color(e) * (1.0 / float(man.mean))
	c = Color(c.r * mod.r, c.g * mod.g, c.b * mod.b, 1.0)
	var k := lerpf(float(r.get("k0", 0.0)), float(r.get("k", 0.0)), _u())
	_part(ci, p[s + "_skin_cover"], g, all, c)
	if k <= 0.0:
		_part(ci, p[s + "_shut_cover"], g, all, c)
	else:
		var hole := _round(g, float(man.r))
		var up := minf(1.0, k * 3.0) * float(man.h)
		_part(ci, p[s + "_well"], g, hole, _lamps(ci, mod, AirLight13.SHAFT), 1 if fmod(t, 1.0) < 0.5 else 0)
		_tube(ci, r, g, float(man.r), mod)
		var wall := _bore(g, float(man.ro), float(man.h))
		var back := g - Vector2(0, up * M)
		_part(ci, p[s + "_collar_back"], back, wall, mod)
		_part(ci, p[s + "_collar_back_cover"], back, wall, c)
		var n := int(man.n)
		for i in range(n):
			var b: Dictionary = p["%s_blade_%d" % [s, i]]
			var at_px := g + ViewUtil.iso_raw(Vector2(b.way[0], b.way[1]) * float(man.go) * k)
			_part(ci, b, at_px, hole, mod)
			_part(ci, p["%s_blade_%d_cover" % [s, i]], at_px, hole, c)
		if k < 0.1:   # the seams part first, then the armour under them shows
			_part(ci, p[s + "_shut_cover"], g, all, Color(c, 1.0 - k / 0.1))
		_tube(ci, r, g, float(man.r), mod, true)
		_part(ci, p[s + "_collar_front"], back, wall, mod)
		_part(ci, p[s + "_collar_front_cover"], back, wall, c)
		var f := t - float(r.get("flash", -9.0))
		if f < 0.6:
			_glow(ci, g, float(man.r) * (0.9 + 0.5 * f), Color(1.0, 0.86, 0.62, 0.75 * (1.0 - f / 0.6)))
	_part(ci, p[s + "_props"], g, all, mod)
	if float(r.get("up0", 0.0)) + float(r.get("up", 0.0)) <= 0.0:
		for q in man.guns:
			_part(ci, _json("portal/guns.json").parts.turret_cover, g + ViewUtil.iso(Vector2(q[0], q[1])), all, c)
	if not r.is_empty() and float(r.hp) < 0.6:
		_part(ci, p[s + "_scar"], g, all, Color(mod, clampf((0.7 - float(r.hp)) * 2.5, 0.0, 1.0)))


## An aircraft in a tube has its wings in, as its launch begins and its landing ends; on the pad's lift the carriers stand as they landed. A Basilisk points up its ramp only on the way out; home and on the pad it lies level.
static func tube_pose(type: String, up: bool, pad: bool) -> Array:
	if pad and type in ["gryphon", "seraph"]:
		return ["land", 99.0]
	return ["home", 99.0] if type == "basilisk" and (pad or not up) else ["launch", 0.0]


## Its picture there; {} while it is being read.
func _tube_piece(x: Dictionary, pad: bool) -> Dictionary:
	var q := tube_pose(String(x.type), bool(x.up), pad)
	var f: Dictionary = art.frame_at(x.type, String(q[0]), float(q[1]))
	return art.piece(x.type, f.sheet, f.frame, art.row_of(x.type, float(x.yaw), ViewUtil.view_facing), 1, mv.team_color(int(x.owner)))


## Aircraft under the ground: first those below the blades, then (top) the one that is already through them.
func _tube(ci: CanvasItem, r: Dictionary, g: Vector2, radius: float, mod: Color, top := false) -> void:
	for x in r.get("crafts", []):
		var deep := lerpf(float(x.deep0), float(x.deep), _u())
		if (deep < 3.0) != top or deep > PITCH * 3.0:
			continue
		if bool(x.up) and not top:   # the engines light the lining before the aircraft is seen
			_glow(ci, g, radius * 0.98, Color(1.0, 0.62, 0.3, 0.5 * (1.0 - deep / (PITCH * 3.0)) * (0.85 + 0.15 * sin(t * 31.0))))
		var p := _tube_piece(x, false)   # asked for before it can be seen
		if deep > SEEN_DEEP:
			continue
		counts.tube += 1
		if p.is_empty():
			continue
		var dark := clampf(1.0 - deep / SEEN_DEEP * 0.65, 0.3, 1.0)
		cut(ci, p.tex, p.src, Rect2(g + p.at + Vector2(0, deep * M), p.size), _bore(g, radius, maxf(0.0, 5.0 - deep)), Color(mod.r * dark, mod.g * dark, mod.b * dark, 1.0))


func _gun(ci: CanvasItem, r: Dictionary, i: int, at_w: Vector2, g: Vector2, up: float, out: float, mod: Color) -> void:
	var gj := _json("portal/guns.json")
	ci.draw_colored_polygon(_round(g, 0.62), Color(0.04, 0.045, 0.05, 1.0))
	if i >= int(r.left):
		_part(ci, gj.parts.turret_stub, g, PackedVector2Array(), mod)
		return
	var yaw: float = (r.aim - at_w).angle() if r.aim != null and up >= 1.0 else out
	var col := posmod(roundi(yaw / (PI / 4.0)) + 2 * _turn(), 8)
	var kick := t - float(r.shot)
	var row := 0 if kick > 0.24 else (1 if kick < 0.12 else 2)
	_part(ci, gj.parts["turret_hurt" if float(r.hp) < 0.6 else "turret"], g + Vector2(0, (1.0 - up) * float(gj.turret_h) * M), _bore(g, 0.62, 8.0) if up < 1.0 else PackedVector2Array(), mod, col, row)
	if up >= 1.0 and kick < 0.05:
		var d := ViewUtil.iso(Vector2.from_angle(roundf(yaw / (PI / 4.0)) * (PI / 4.0))) * float(gj.muzzle[0]) / 4.0
		ci.draw_circle(g + d - Vector2(0, float(gj.muzzle[2]) * M), 5.0, Color(1.0, 0.85, 0.5, 0.9))


## Eighths of a turn /2 that the camera adds to a facing.
static func _turn() -> int:
	return posmod(roundi((ViewUtil._face0(Vector2.RIGHT)).angle() / (PI / 2.0)), 4)


func _pad(ci: CanvasItem, e: Dictionary, r: Dictionary, g: Vector2, mod: Color) -> void:
	var man := _json("pad/pad.json")
	var p: Dictionary = man.parts
	var all := PackedVector2Array()
	if not bool(e.get("built", true)):
		_part(ci, p.site, g, all, mod)
		return
	var h := float(man.hole)
	var hole := PackedVector2Array([g + Vector2(0, -h * 32.0), g + Vector2(h * 64.0, 0), g + Vector2(0, h * 32.0), g + Vector2(-h * 64.0, 0)])
	var deep := lerpf(float(r.get("lift0", 0.0)), float(r.get("lift", 0.0)), _u())
	_part(ci, p.pit, g, hole, mod)
	if deep < SEEN_DEEP:
		var dark := clampf(1.0 - deep / SEEN_DEEP * 0.6, 0.3, 1.0)
		_part(ci, p.deck, g + Vector2(0, deep * M), hole, Color(mod.r * dark, mod.g * dark, mod.b * dark, 1.0))
	_part(ci, p.slab, g, all, _lamps(ci, mod, AirLight13.PAD_LAMPS), (1 + int(t * 2.0) % 2) if bool(r.get("busy", false)) else 1 if not r.is_empty() else 0)
	for x in r.get("crafts", []):
		var q := _tube_piece(x, true)
		if deep > SEEN_DEEP:
			continue
		counts.tube += 1
		if q.is_empty():
			continue
		var box := hole.duplicate()
		for v in hole:
			box.append(v - Vector2(0, maxf(0.0, 6.0 - deep) * M * 2.0))
		cut(ci, q.tex, q.src, Rect2(g + q.at + Vector2(0, deep * M), q.size), Geometry2D.convex_hull(box), mod)
	if not r.is_empty() and float(r.hp) < 0.6:
		_part(ci, p.scar, g, all, Color(mod, clampf((0.7 - float(r.hp)) * 2.5, 0.0, 1.0)))


func _ruin(ci: CanvasItem, e: Dictionary, g: Vector2, mod: Color) -> void:
	if String(e.def) == PAD:
		_part(ci, _json("pad/pad.json").parts.ruin, g, PackedVector2Array(), mod)
	else:
		_part(ci, _json("portal/%s.json" % _kit(e)).parts[_kit(e) + "_ruin"], g, PackedVector2Array(), mod)
