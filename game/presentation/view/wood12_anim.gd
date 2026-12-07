extends RefCounted
## G12 timber (wood12v; layered by wood12pv3 for the timber polish): what a timber gatherer vehicle shows, from the
## timber state the sim keeps on it. Vehicles: a_timber_harwarder, b_feller_skidder, x_log_truck (art:
## assets/art/g12_wood_units, tools/art/g12_wood_units.gd).
## Sim field (wood12.contract, board seq 1942): vehicle w12 = {"st": "park" | "drive" | "cut" | "haul" | "unload" |
## "saw", "load": logs on board, "max", "driver": unit id or -1, "cp": cut progress of the log being cut 0..1,
## "up": unload progress 0..1}.
## The state reaches the view through the snapshot hook (RenderSnap.register_g71, key "wood12v"): {vehicle id:
## PackedInt32Array([state, load, max, driver, cp x 1000, up x 1000])}, only while the Land use option is on. Read only;
## never hashed.
## The picture is the body column (col) plus layers drawn over it at the same depth (layers): the logs on board for
## the load (one layer per count), the crane parts in front of them for that frame, and while the crane works at the
## load itself one crane layer per frame and count. The manifest's "w12" table v2 (BatchArt.w12_of) lists them:
##   cut / unload  one entry per frame [col, log layer of 1 log or -1, logs drawn = load + lofs, front layer or -1,
##                 crane layer for slot 0 or -1]; the frame is picked by the sim's cp (cut) or up (unload) phase, so
##                 the log is set on the load as the sim counts it, and leaves it at the pick phase.
##   rest          {col: [log layer of 1 log, front layer]} for park, off and the haul cycle.
## What shows:
##   moving with logs aboard, or "haul"       the haul cycle by distance travelled, logs layered
##   moving empty                             the normal pick (move12 / turn / idle12)
##   "cut", standing                          the cut cycle frame at cp; slot worked = load
##   "unload", standing                       the unload cycle frame at up; harwarder and truck: slot = load - 1 until
##                                            the pick, load after it (the same log); feller: the whole hitch
##   parked with a driver and logs aboard     park (harwarder: crane at its yard rest, clear of the bunk)
##   parked with a driver, nothing aboard     the normal pick (idle12 engine loop)
##   parked with no driver, or "saw"          off: cab empty, engine off, logs layered
## When the snapshot has no cp / up (an old provider) the cycles run by time from a per-vehicle phase.
const RenderSnap = preload("res://sim/render_snap.gd")
const MotionT = preload("res://presentation/view/motion.gd")
const VehAnim61 = preload("res://presentation/view/veh_anim61.gd")

const KEY := "wood12v"
const DEFS := {"a_timber_harwarder": true, "b_feller_skidder": true, "x_log_truck": true}
const STATES := ["park", "drive", "cut", "haul", "unload", "saw"]
const PARK := 0
const DRIVE := 1
const CUT := 2
const HAUL := 3
const UNLOAD := 4
const SAW := 5
const CYCLE_S := 1.5    # seconds per cycle when the snapshot carries no phase
const HAUL_TILE := 1.5  # default haul cycles per tile

static var _registered := false


## Registers the snapshot provider once (main thread). Called the first time a timber vehicle is drawn; the provider
## list is swapped whole by RenderSnap.register_g71, so a snapshot being built keeps the old list.
static func register() -> void:
	if _registered:
		return
	_registered = true
	# a method callable on this script, not a lambda (a lambda in RenderSnap's static table crashed Godot at exit)
	RenderSnap.register_g71(KEY, Callable(load("res://presentation/view/wood12_anim.gd"), "snap"))


## State code of a w12.st string (unknown = park).
static func code(st: String) -> int:
	var i := STATES.find(st)
	return i if i >= 0 else PARK


static func _milli(x) -> int:
	return int(round(clampf(float(x), 0.0, 1.0) * 1000.0))


## Snapshot provider (sim worker thread, read only): {vehicle id: [state, load, max, driver, cp x 1000, up x 1000]}
## for every timber vehicle bound to a wood building (w.sys_state.timber12.yards[bid].v), only with Land use on.
static func snap(w, _sn: Dictionary) -> Dictionary:
	var out := {}
	if not bool(w.cfg.get("land", false)):
		return out
	var ts = w.sys_state.get("timber12")
	if not (ts is Dictionary):
		return out
	var yards = (ts as Dictionary).get("yards", {})
	if not (yards is Dictionary):
		return out
	for bid in yards:
		var y = yards[bid]
		if not (y is Dictionary):
			continue
		var vid := int((y as Dictionary).get("v", -1))
		if vid < 0:
			continue
		var e = w.entities.get(vid)
		if not (e is Dictionary):
			continue
		var t = (e as Dictionary).get("w12")
		if t is Dictionary:
			out[vid] = PackedInt32Array([code(String(t.get("st", "park"))), int(t.get("load", 0)), int(t.get("max", 0)),
				int(t.get("driver", -1)), _milli(t.get("cp", 0.0)), _milli(t.get("up", 0.0))])
	return out


## One column of the haul cycle for dist tiles travelled at k cycles per tile.
static func _by_dist(cols: Array, k: float, dist: float) -> int:
	return int(cols[posmod(int(floor(dist * k * cols.size())), cols.size())])


## Phase 0..1 of the cut (i = 4) or unload (i = 5) cycle: from the snapshot, else by time from a per-vehicle offset.
static func phase(v: PackedInt32Array, i: int, id: int, t: float) -> float:
	if v.size() > i:
		return clampf(float(v[i]) / 1000.0, 0.0, 0.9999)
	return fposmod(t / CYCLE_S + MotionT.seed_of(id), 1.0)


## The cycle entry for phase ph ([col, lb, lofs, f, cb]); [] when the table has none.
static func entry(list: Array, ph: float) -> Array:
	if list.is_empty():
		return []
	return list[clampi(int(ph * list.size()), 0, list.size() - 1)]


## The body column. w12c = BatchArt.w12_of(def) ({} = the sheet has no timber frames), v = the provider's row,
## base = the column the normal vehicle pick chose, moving = the vehicle is moving, dist = tiles travelled (the motion
## layer's track phase), id, t = view time (s).
static func pick(w12c: Dictionary, v: PackedInt32Array, base: int, moving: bool, dist: float, id: int, t: float) -> int:
	if w12c.is_empty() or v.size() < 4:
		return base
	var st := v[0]
	var load := v[1]
	var driver := v[3]
	var haul: Array = w12c.get("haul", [])
	if moving:
		if (st == HAUL or load > 0) and not haul.is_empty():
			return _by_dist(haul, float(w12c.get("haul_tile", HAUL_TILE)), dist)
		return base
	match st:
		CUT, UNLOAD:
			var e := entry(w12c.get("cut" if st == CUT else "unload", []), phase(v, 4 if st == CUT else 5, id, t))
			return int(e[0]) if not e.is_empty() else base
		SAW:
			return int(w12c.get("off", base))
	if driver < 0:
		return int(w12c.get("off", base))
	if load > 0:
		return int(w12c.get("park", base))
	return base


## The layers to draw over column fi (bottom first): log layer for the logs on board, the crane in front, the crane
## working at the load for this count. Same rules as pick; [] when nothing is on board and no crane layer applies.
static func layer_ids(w12c: Dictionary, v: PackedInt32Array, fi: int, id: int, t: float) -> Array:
	var o: Array = []
	if w12c.is_empty() or v.size() < 4:
		return o
	var st := v[0]
	var load := v[1]
	var mx := maxi(1, int(w12c.get("max", v[2])))
	if st == CUT or st == UNLOAD:
		var ph := phase(v, 4 if st == CUT else 5, id, t)
		var e := entry(w12c.get("cut" if st == CUT else "unload", []), ph)
		if not e.is_empty() and int(e[0]) == fi:
			var k := load
			if st == UNLOAD:
				k = load - 1 if (not bool(w12c.get("unload_one", true)) or ph < float(w12c.get("pick", 0.35))) else load
			var per := int(e[4]) >= 0
			var n := k if per else load + int(e[2])
			if int(e[1]) >= 0 and n >= 1:
				o.append(int(e[1]) + mini(n, mx) - 1)
			if int(e[3]) >= 0:
				o.append(int(e[3]))
			if per and k >= 0:
				o.append(int(e[4]) + mini(k, mx - 1))
			return o
	var r = (w12c.get("rest", {}) as Dictionary).get(fi)
	if r is Array and load > 0:
		if int(r[0]) >= 0:
			o.append(int(r[0]) + mini(load, mx) - 1)
		if int(r[1]) >= 0:
			o.append(int(r[1]))
	return o


static func _row(sn: Dictionary, id: int):
	var g = (sn.get("g71", {}) as Dictionary).get(KEY)
	if not (g is Dictionary):
		return null
	var v = (g as Dictionary).get(id)
	return v if v is PackedInt32Array else null


## entity_layer.gd entry: the column for timber vehicle id this frame (base when it has no timber state yet).
## sn = the render snapshot, motion = the view's motion layer (null when off).
static func col(w12c: Dictionary, sn: Dictionary, id: int, base: int, moving: bool, motion, t: float) -> int:
	register()
	if w12c.is_empty():
		return base
	var v = _row(sn, id)
	if v == null:
		return base
	var ms = (motion as MotionT).vs.get(id) if motion is MotionT else null
	var dist := VehAnim61._ms(motion, ms, "track_phase", id) if motion != null else t * 1.5
	return pick(w12c, v, base, moving, dist, id, t)


## entity_layer.gd entry: the layer ids over column fi of timber vehicle id this frame (art.resolve_w12 draws each).
static func layers(w12c: Dictionary, sn: Dictionary, id: int, fi: int, t := 0.0) -> Array:
	if w12c.is_empty():
		return []
	var v = _row(sn, id)
	if v == null:
		return []
	return layer_ids(w12c, v, fi, id, t)
