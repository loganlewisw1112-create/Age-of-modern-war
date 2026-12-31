extends Node2D
## G12 slice 12 (FX12): runtime effects that make unit animation vivid. Drawn by the engine as vector triangles
## with per-vertex colour gradients, so every effect is sharp at any zoom (0.5 .. 2.5).
## This layer ADDS to VFX61 (fx_layer.gd + fx61_engine.gd) and never repeats it. VFX61 already draws, per shot: the
## flash glow + flame sprite, the ground light, mg / autocannon casings, barrel smoke, launcher backblast puffs and the
## class tracer line; per snapshot: a dust puff behind moving ground vehicles. FX12 adds:
##   firing:  flash SHAPE per weapon (flash-hider petals on rifles / mgs, forward cone + side spurts on autocannon,
##            muzzle-brake side jets + reddish intermediate-flash disc on tank guns / artillery), a short soft bloom on
##            the hull side, a moving tracer head (automatic weapons; 1 in 4 rifle shots), rifle cases and mg belt links
##            that arc and bounce, a ground dust ring + low dust cloud under heavy guns, a ground dust fan behind
##            launchers (the backblast lifting dust).
##   moving:  grit + low dust behind both tracks / rear wheels in proportion to speed, footfall puffs for walkers and
##            soldiers, exhaust from engines (darker and denser with speed), rotor-wash rings + outwash dust under
##            airborne rotorcraft (stronger low and hovering), flame flicker + heat shimmer behind jets.
##   idle:    light exhaust haze from vehicles with an engine.
## Soft dust / smoke / bloom blobs are quads with one smooth radial-gradient texture (no edges, so no pixels at any zoom);
## flash shapes, tracers, cases, rings and jets are pure vector triangles.
## Every effect is scaled to the unit (art cell size) and the weapon (VFX61 class flash size), lives a physically
## plausible time (flash 30-60 ms, smoke / dust 1-2.5 s, dust settles) and is varied from a deterministic seed
## (unit id, shot number, sim tick): the same input gives the same particles. Display only: reads the render snapshot,
## the art manifest and fx_layer's last measured barrel tip; never writes the simulation.
## Cost: particle cap per quality, units off screen / in fog skipped, nothing at far LOD.

const ViewUtil = preload("res://presentation/view/view_util.gd")
const RenderSnap = preload("res://sim/render_snap.gd")
const Core = preload("res://presentation/view/fx61_core.gd")
const AC = preload("res://presentation/art/art_catalog.gd")
const G5Art = preload("res://presentation/art/g5_art.gd")

const CAP := {"low": 350, "medium": 600, "high": 900}
const DT := 1.0 / 20.0           # sim step (sim/world.gd DT)
const SEG := 8                   # rim segments of a soft fan (all fans: one cached index pattern)

enum K { PUFF, RING, STREAK, CASE, STAR, JET }
enum L { GROUND, OVER, ADD }

class P:
	var k := 0
	var l := 1
	var p := Vector2.ZERO
	var v := Vector2.ZERO
	var g := 0.0          # gravity px/s^2 (screen down)
	var up := 0.0         # buoyancy px/s^2 (screen up)
	var drag := 0.0
	var t := 0.0          # < 0 = delayed start
	var life := 1.0
	var r0 := 1.0
	var r1 := 1.0
	var c := Color.WHITE
	var sq := 1.0         # y squash (ground ellipses: 0.5)
	var dir := Vector2.RIGHT
	var len := 0.0
	var n := 0            # prongs (STAR)
	var gy := INF         # ground y (CASE bounce)
	var bounces := 0
	var rot := 0.0
	var spin := 0.0
	var fl := 0.0         # flicker seed

var mv = null
var off := OS.get_environment("FX12_OFF") == "1"   # perf A/B: FX12 off
var lod := 0
var q := "medium"
var cap := 900
var parts: Array = []            # Array[P]
var made: Dictionary = {}        # effect name -> count (tests / evidence)
var dropped := 0                 # spawns refused by the cap
var drawn := 0
var now := 0.0
var _tick := -1
var _act: Array = []             # per-snapshot active emitters [id, idx, kind, info, k(speed 0..1.2), moving, airborne, alt, landed]
var _acc: Dictionary = {}        # id -> [exhaust, dust, grit, step, wash, shimmer] accumulators
var _step_side: Dictionary = {}  # id -> next foot (0 / 1)
var _was_firing: Dictionary = {} # id -> FLAG_FIRING in the previous snapshot
var _shot_t: Dictionary = {}     # id -> time of the last ShotFired drawn (FLAG_FIRING fallback is skipped near it)
var _shot_n: Dictionary = {}     # id -> shots drawn (seed)
var _info: Dictionary = {}       # def -> {kind, fw, fh, s, exhaust, speed, weapon}
var _rng := RandomNumberGenerator.new()
var _nodes: Array = []           # [ground, over, add] proxies
var _mesh: Array = []            # per layer [points, colors, indices] (built once per frame)
var _bp := PackedVector2Array()  # layer being built: points / colours / indices (members: no copy per append)
var _bc := PackedColorArray()
var _bi := PackedInt32Array()
var _fp := PackedVector2Array()  # soft fans of the layer being built (fixed SEG + 1 vertices each)
var _fc := PackedColorArray()
var _fan_ix := PackedInt32Array() # cached blob index pattern for as many blobs as ever built
var _fan_uv := PackedVector2Array()


class Proxy:
	extends Node2D
	var cb: Callable

	func _draw() -> void:
		if cb.is_valid():
			cb.call(self)


func setup(view) -> void:
	mv = view
	set_quality(Core.quality_setting())
	if _nodes.is_empty():
		for li in 3:
			var nd := Proxy.new()
			nd.name = ["Fx12Ground", "Fx12Over", "Fx12Add"][li]
			if li == L.GROUND:
				nd.z_as_relative = false
				nd.z_index = 1     # under units (z 2), over the terrain / rings
			if li == L.ADD:
				var m := CanvasItemMaterial.new()
				m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
				nd.material = m
			var idx := li
			nd.cb = func(ci): _submit(ci, idx)
			add_child(nd)
			_nodes.append(nd)
	_mesh = [[PackedVector2Array(), PackedColorArray(), PackedInt32Array()],
		[PackedVector2Array(), PackedColorArray(), PackedInt32Array()],
		[PackedVector2Array(), PackedColorArray(), PackedInt32Array()]]


func set_quality(qn) -> void:
	q = Core.norm_quality(qn)
	cap = int(CAP.get(q, 900))


# ------------------------------------------------------------------ helpers
func _made(k: String, n: int = 1) -> void:
	made[k] = int(made.get(k, 0)) + n


func _w2s(p: Vector2) -> Vector2:
	var fl = mv.get("fx_layer") if mv != null else null
	if fl != null and fl.has_method("_w2s") and fl.get("mv") != null:
		return fl._w2s(p)
	return ViewUtil.iso(p)


func _vr() -> Rect2:
	if not is_inside_tree():
		return Rect2(-1.0e7, -1.0e7, 2.0e7, 2.0e7)
	var inv: Transform2D = get_viewport().get_canvas_transform().affine_inverse()
	var vs: Vector2 = get_viewport_rect().size
	return Rect2(inv * Vector2.ZERO, Vector2.ZERO).expand(inv * vs).grow(96.0)


func _visible_cell(w: Vector2) -> bool:
	return mv == null or not mv.has_method("cell_visible") or mv.cell_visible(Vector2i(floori(w.x), floori(w.y)))


func wind() -> Vector2:
	return Vector2(10.0 + 4.0 * sin(now * 0.05), -2.0 + sin(now * 0.11))


## Deterministic seed from integers (never randf on a shared rng).
func _seed(a: int, b: int, c: int) -> void:
	_rng.seed = hash([a, b, c, 1212])


func _r(lo: float, hi: float) -> float:
	return _rng.randf_range(lo, hi)


func _new(k: int, l: int, p: Vector2, life: float) -> P:
	if parts.size() >= cap:
		dropped += 1
		return null
	var o := P.new()
	o.k = k
	o.l = l
	o.p = p
	o.life = life
	parts.append(o)
	return o


func _puff(l: int, p: Vector2, v: Vector2, life: float, r0: float, r1: float, c: Color, drag := 1.2, up := 0.0, delay := 0.0, sq := 1.0) -> P:
	var o := _new(K.PUFF, l, p, life)
	if o != null:
		o.v = v
		o.r0 = r0
		o.r1 = r1
		o.c = c
		o.drag = drag
		o.up = up
		o.t = -delay
		o.sq = sq
	return o


func _ring(p: Vector2, life: float, r0: float, r1: float, c: Color, delay := 0.0) -> P:
	var o := _new(K.RING, L.GROUND, p, life)
	if o != null:
		o.r0 = r0
		o.r1 = r1
		o.c = c
		o.sq = 0.5
		o.t = -delay
	return o


## Per-def facts from the art manifest + content: kind (tracked / wheeled / hover / walker / foot / rotor / jet / ship /
## none), art cell size, unit scale, engine exhaust, top speed (tiles/s), main weapon.
func info(def: String) -> Dictionary:
	var d = _info.get(def)
	if d != null:
		return d
	var man: Dictionary = AC.manifest()
	var ud: Dictionary = Content.unit(def)
	var mc := String(ud.get("move_class", "vehicle"))
	var v = (man.get("vehicles", {}) as Dictionary).get(def)
	var inf = (man.get("infantry", {}) as Dictionary).get(def)
	var kind := "wheeled"
	var fw := 40.0
	var fh := 40.0
	var a61: Dictionary = {}
	if v is Dictionary:
		fw = float(v.get("fw", 40))
		fh = float(v.get("fh", 40))
		a61 = v.get("anim61") if v.get("anim61") is Dictionary else {}
	elif inf is Dictionary:
		fw = float(inf.get("fw", 24))
		fh = float(inf.get("fh", 24))
	if mc == "foot" or (inf is Dictionary and not (v is Dictionary)):
		kind = "walker" if (inf is Dictionary and bool(inf.get("legged", false)) and fw >= 40.0) else "foot"
	elif mc.begins_with("naval"):
		kind = "ship"
	elif (v is Dictionary and bool(v.get("air", false))) or mc.begins_with("air"):
		kind = "jet" if (a61.has("burner") or mc == "air_high") else "rotor"
	elif mc == "hover":
		kind = "hover"
	elif a61.has("track"):
		kind = "tracked"
	elif a61.has("move") and a61.get("move") is Array and not (a61.get("move") as Array).is_empty() 			and String((a61.get("move") as Array)[0]).begins_with("walk"):
		kind = "walker"
	var s := clampf(fw / 44.0, 0.45, 2.6) if kind != "foot" else 0.5
	var pulse := a61.has("pulse")   # energy machines (pulse frame): no combustion engine
	d = {"def": def, "kind": kind, "fw": fw, "fh": fh, "s": s,
		"exhaust": kind in ["tracked", "wheeled", "hover"] and not pulse,
		"speed": maxf(0.2, float(ud.get("speed", 2.0))), "weapon": String(ud.get("weapon", "")),
		"alt": float(v.get("altitude", 16)) if v is Dictionary else 16.0,
		"own_flame": v is Dictionary and bool(v.get("own_rows", false))}   # G13 slice 7: a redrawn aircraft, its flames are in its pictures
	_info[def] = d
	return d


## Screen direction of world facing f at world point w (honours the view rotation and the iso projection).
func _sdir(w: Vector2, f: float) -> Vector2:
	var d := _w2s(w + Vector2(cos(f), sin(f)) * 0.5) - _w2s(w)
	return d.normalized() if d.length_squared() > 1e-6 else Vector2.RIGHT


func _lift(id: int, alt: float, def: String) -> float:
	if alt <= 0.0:
		return 0.0
	var fl = mv.get("fx_layer") if mv != null else null
	if fl != null and fl.has_method("_snap_lift") and fl.get("mv") != null:
		return float(fl._snap_lift(id)[0])
	return G5Art.lift_px(def, alt, id, now)


# ------------------------------------------------------------------ firing
## ShotFired from MatchView (after fx_layer.on_shot, so fx_layer.muzzle7_last holds this shot's measured barrel tip).
func on_shot(ev: Dictionary) -> void:
	if off:
		return
	var sid := int(ev.get("shooter", -1))
	_shot_t[sid] = now
	if lod >= 2 or bool(ev.get("ciws7", false)):
		return
	var from: Vector2 = ev.get("from", Vector2.ZERO)
	var to: Vector2 = ev.get("to", Vector2.ZERO)
	if not (_visible_cell(from) or _visible_cell(to)):
		return
	var cls: String = Core.weapon_class(String(ev.get("weapon", "")))
	var ground := _w2s(from)
	var a := Vector2.INF
	var fl = mv.get("fx_layer") if mv != null else null
	if fl != null:
		var ml = fl.get("muzzle7_last")
		if ml is Array and (ml as Array).size() >= 3 and int(ml[0]) == sid and (ml[2] as Vector2).distance_to(ground) < 64.0:
			a = ml[1]
			ground = ml[2]
	var sn: Dictionary = mv.snap if mv != null and mv.get("snap") is Dictionary else {}
	var def := ""
	var alt := 0.0
	var i: int = mv.snap_index(sid) if mv != null and mv.has_method("snap_index") else -1
	if i >= 0 and sn.has("defs"):
		def = String((sn.defs as PackedStringArray)[(sn.def as PackedInt32Array)[i]])
		var ar = (sn.get("air", {}) as Dictionary).get(sid)
		alt = float(ar.alt) if ar is Dictionary else 0.0
	var lift := _lift(sid, alt, def) if def != "" else 0.0
	if a == Vector2.INF:
		var h := 8.0 + float(Content.unit(def).get("radius", 0.3)) * 12.0 if def != "" else 10.0
		ground.y -= lift
		a = ground + Core.muzzle_offset(def, cls, (to - from).angle(), h)
	var b := _w2s(to) + Vector2(0, -8.0)
	var n: int = int(_shot_n.get(sid, 0))
	_shot_n[sid] = n + 1
	_shot_t[sid] = now
	var tick := int(sn.get("tick", 0))
	var s := float(info(def).s) if def != "" else 1.0
	fire(sid, n, tick, cls, a, b, ground + Vector2(0, lift) if lift > 0.0 else ground, s, lift > 0.0)


## All firing effects of one shot: muzzle screen point a, target screen point b, gun ground point, unit scale s.
func fire(sid: int, n: int, tick: int, cls: String, a: Vector2, b: Vector2, ground: Vector2, s: float, airborne := false) -> void:
	var pr: Dictionary = Core.params(cls)
	var flash: float = float(pr.flash)
	if flash <= 0.0:
		return
	_seed(sid, n, tick)
	var dir := (b - a).normalized() if a.distance_squared_to(b) > 1.0 else Vector2.RIGHT
	var side := Vector2(-dir.y, dir.x)
	var ws := flash / 3.0                     # weapon size: rifle 1 .. artillery 4
	var warm := Color(1.0, 0.78, 0.42)
	_made("fire_" + cls)
	# hull-side bloom: a soft warm pool over the hull next to the muzzle (VFX61 lights the ground, not the hull)
	var hull := a.lerp(ground + Vector2(0, -6.0 * s), 0.45)
	var br := (6.0 + float(pr.light) * 0.32) * clampf(s, 0.6, 1.8)
	var bc := Color(0.55, 0.95, 1.0, 0.5) if cls == "energy" else Color(1.0, 0.72, 0.38, 0.42 + 0.05 * minf(ws, 3.0))
	var bl := _puff(L.ADD, hull, Vector2.ZERO, 0.06 + 0.012 * ws, br, br * 1.15, bc, 0.0)
	if bl != null:
		_made("bloom_hull")
	if cls in ["energy", "flame"]:
		return
	# flash shape (tens of ms)
	var life := 0.03 + 0.008 * ws + _r(0.0, 0.01)
	var st := _new(K.STAR, L.ADD, a, life)
	if st != null:
		st.dir = dir
		st.rot = _r(-0.25, 0.25)
		st.fl = _r(0.0, 100.0)
		st.c = warm
		match cls:
			"rifle", "mg":
				st.n = 4 if cls == "rifle" else 5        # flash-hider slots: radial petals + a short forward cone
				st.len = (3.2 if cls == "rifle" else 4.4) * clampf(s * 1.4, 0.7, 1.6) * _r(0.85, 1.2)
			"autocannon":
				st.n = 2                                 # forward cone + two side spurts
				st.len = 7.0 * _r(0.85, 1.2)
			"rocket":
				st.n = 0
				st.len = 4.0
			_:
				st.n = -2                                # muzzle brake: two lateral jets
				st.len = (9.0 if cls == "cannon" else 12.0) * _r(0.9, 1.15)
		_made("flash_shape")
	if cls in ["cannon", "artillery"]:
		# intermediate flash: a reddish disc just ahead of the muzzle
		_puff(L.ADD, a + dir * ws * 3.0, dir * 20.0, life * 1.4, ws * 2.2, ws * 3.4, Color(1.0, 0.45, 0.2, 0.55), 0.0)
	if lod >= 1:
		return
	# tracer head travelling to the target (automatic weapons; 1 in 4 rifle rounds is a tracer)
	if cls in ["mg", "autocannon"] or (cls == "rifle" and n % 4 == 3):
		var d := a.distance_to(b)
		var tr := _new(K.STREAK, L.ADD, a, clampf(d / 2600.0, 0.04, 0.3))
		if tr != null:
			tr.dir = dir
			tr.v = dir * d / tr.life
			tr.len = (9.0 if cls == "rifle" else 13.0) * (1.4 if cls == "autocannon" else 1.0)
			tr.r0 = 1.0 if cls != "autocannon" else 1.6
			tr.c = Color(1.0, 0.55, 0.25) if cls == "autocannon" else Color(1.0, 0.72, 0.4)
			_made("tracer_head")
	# ejected cases (rifle) / belt links (mg): arc out to the right of the bore, bounce on the ground, rest, fade
	if cls in ["rifle", "mg"] and not airborne:
		var c := _new(K.CASE, L.OVER, a - dir * 2.0, 1.1 + _r(0.0, 0.4))
		if c != null:
			var sd := side if side.y <= 0.3 else -side
			c.v = sd * _r(28.0, 46.0) + Vector2(0, -_r(38.0, 62.0)) - dir * _r(0.0, 10.0)
			c.g = 380.0
			c.gy = maxf(ground.y + _r(-2.0, 2.5), c.p.y)   # G13 slice 7: a long gun pointing at the viewer ends below its unit on the screen
			c.spin = _r(14.0, 26.0) * (1.0 if _rng.randf() < 0.5 else -1.0)
			c.len = 1.6 if cls == "rifle" else 1.3
			c.r0 = 0.7
			c.c = Color(0.95, 0.75, 0.32) if cls == "rifle" else Color(0.42, 0.42, 0.4)
			_made("case" if cls == "rifle" else "link")
	# heavy guns: blast overpressure lifts a ring of dust around the gun + a low dust cloud that drifts and settles
	if cls in ["cannon", "artillery"] and not airborne:
		var R := (24.0 if cls == "cannon" else 34.0) * clampf(s, 0.7, 1.6)
		var dc := _dust_at(ground)
		_ring(ground, 0.55, R * 0.2, R, Color(dc.r, dc.g, dc.b, 0.42))
		_made("dust_ring")
		var np := 9 if q != "low" else 5
		for k in np:
			var ang := TAU * (k + _r(0.0, 0.6)) / np
			var rd := Vector2(cos(ang), sin(ang) * 0.5)
			_puff(L.GROUND, ground + rd * R * 0.35, rd * _r(45.0, 80.0) + dir * 18.0, _r(1.3, 2.2), 3.0 * s, _r(10.0, 15.0) * s,
				Color(dc.r, dc.g, dc.b, 0.3), 1.6, 4.0, 0.02, 0.8)
		_made("gun_dust", np)
	# launcher backblast lifts a fan of dust behind it on the ground (VFX61 draws the hot gas puffs at the tube)
	if cls == "rocket" and not airborne:
		var dc2 := _dust_at(ground)
		for k in 6:
			var ang2 := dir.angle() + PI + _r(-0.6, 0.6)
			var bd := Vector2(cos(ang2), sin(ang2) * 0.6)
			_puff(L.GROUND, ground + bd * 4.0, bd * _r(60.0, 110.0), _r(1.1, 1.9), 2.5, _r(9.0, 14.0), Color(dc2.r, dc2.g, dc2.b, 0.3), 2.0, 5.0, k * 0.015, 0.8)
		_made("backblast_dust")


func _dust_at(sp: Vector2) -> Color:
	var sn: Dictionary = mv.snap if mv != null and mv.get("snap") is Dictionary else {}
	var tr = sn.get("terrain")
	var mw := int(sn.get("map_w", 0))
	if tr is PackedByteArray and mw > 0:
		var w: Vector2 = ViewUtil.iso_inv_raw(sp) if ViewUtil.view_facing == 0 else Vector2(-1, -1)
		var idx := floori(w.y) * mw + floori(w.x)
		if idx >= 0 and idx < (tr as PackedByteArray).size():
			return Core.dust_color(int((tr as PackedByteArray)[idx]))
	return Color(0.46, 0.39, 0.29)


# ------------------------------------------------------------------ snapshot scan (once per sim tick)
func _scan(sn: Dictionary) -> void:
	_tick = int(sn.get("tick", -1))
	_act.clear()
	if lod >= 2 or not sn.has("flags"):
		return
	var flg: PackedInt32Array = sn.flags
	var pos: PackedVector2Array = sn.pos
	var prv: PackedVector2Array = sn.get("prev", sn.pos)
	var fac: PackedFloat32Array = sn.facing
	var ids: PackedInt32Array = sn.ids
	var defs: PackedStringArray = sn.defs
	var dix: PackedInt32Array = sn.def
	var air: Dictionary = sn.get("air", {})
	var vr := _vr()
	var wide := vr.grow(200.0)
	var skip := RenderSnap.FLAG_ABOARD | RenderSnap.FLAG_HID
	var nf: Dictionary = {}
	for i in int(sn.n):
		var fl: int = flg[i]
		var id: int = ids[i]
		if fl & RenderSnap.FLAG_FIRING:
			nf[id] = true
		if fl & skip:
			continue
		if lod >= 1 and not (fl & RenderSnap.FLAG_FIRING):
			continue   # view12: every continuous emitter is close-LOD only; firing units still go on for the flag fallback
		var p: Vector2 = pos[i]
		if not wide.has_point(ViewUtil.iso(p)):
			continue   # G14: off the screen whatever the ground's height
		var sp := _w2s(p)
		if not vr.has_point(sp) or not _visible_cell(p):
			continue
		var def := defs[dix[i]]
		var inf := info(def)
		var kind := String(inf.kind)
		if kind == "ship":
			continue
		var moving := (fl & RenderSnap.FLAG_MOVING) != 0
		var spd := p.distance_to(prv[i]) / DT if p.distance_squared_to(prv[i]) < 4.0 else 0.0
		var k := clampf(spd / float(inf.speed), 0.0, 1.2) if moving else 0.0
		if moving and k < 0.15:
			k = 0.15
		var a = air.get(id)
		var alt := float(a.alt) if a is Dictionary else 0.0
		var landed := (fl & RenderSnap.FLAG_LANDED) != 0 or alt <= 0.0
		# FLAG_FIRING fallback: a rising edge with no ShotFired drawn for this unit lately (snapshot-only feeds)
		if (fl & RenderSnap.FLAG_FIRING) and not _was_firing.has(id) and now - float(_shot_t.get(id, -9.0)) > 0.5:
			_fire_from_flag(id, i, def, inf, p, fac[i], alt)
		var wants := moving or bool(inf.exhaust) or (kind in ["rotor", "jet"] and not landed)
		if wants and lod == 0:
			_act.append([id, i, kind, inf, k, moving, not landed, alt, fac[i]])
	_was_firing = nf


func _fire_from_flag(id: int, i: int, def: String, inf: Dictionary, p: Vector2, f: float, alt: float) -> void:
	var cls: String = Core.weapon_class(String(inf.weapon))
	var ground := _w2s(p)
	var lift := _lift(id, alt, def)
	var dir := _sdir(p, f)
	var mz := ground + Vector2(0, -lift)
	var off := Core.muzzle_offset(def, cls, f, 8.0 + float(Content.unit(def).get("radius", 0.3)) * 12.0)
	mz += off
	var n: int = int(_shot_n.get(id, 0))
	_shot_n[id] = n + 1
	fire(id, n, _tick, cls, mz, mz + dir * 200.0, ground, float(inf.s), lift > 0.0)
	_made("fire_flag")


# ------------------------------------------------------------------ continuous emitters (per frame)
func _emit(delta: float) -> void:
	var sn: Dictionary = mv.snap if mv != null and mv.get("snap") is Dictionary else {}
	if sn.is_empty():
		return
	var pos: PackedVector2Array = sn.pos
	var prv: PackedVector2Array = sn.get("prev", sn.pos)
	var al: float = float(mv.get("_alpha")) if mv != null and mv.get("_alpha") != null else 1.0
	var qk := 0.5 if q == "low" else (0.75 if q == "medium" else 1.0)
	var fi := int(now * 60.0)
	for e in _act:
		if parts.size() >= cap:
			break      # full: no new ambient particles this frame (shots still get their flash when room frees)
		var id: int = e[0]
		var i: int = e[1]
		if i >= pos.size():
			continue
		var kind: String = e[2]
		var inf: Dictionary = e[3]
		var k: float = e[4]
		var moving: bool = e[5]
		var f: float = e[8]
		var w: Vector2 = pos[i]
		if prv[i].distance_squared_to(w) < 4.0:
			w = prv[i].lerp(w, al)
		var ac: Array = _acc.get(id, [0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
		_acc[id] = ac
		var s: float = inf.s
		var tiles: float = float(inf.fw) / 64.0
		var fw := Vector2(cos(f), sin(f))
		var sd := Vector2(-fw.y, fw.x)
		match kind:
			"tracked", "wheeled", "hover":
				if moving and lod == 0:
					var tracked := kind == "tracked"
					ac[1] += delta * (6.0 if tracked else 4.0) * k * qk * 2.0
					ac[2] += delta * (16.0 if tracked else 5.0) * k * qk * 2.0
					var dc := _dust_at(_w2s(w))
					while ac[1] >= 1.0:
						ac[1] -= 1.0
						_seed(id, _tick, int(ac[3] * 7.0) + 11 + fi)
						ac[3] += 1.0
						for side in [-1.0, 1.0]:
							var wp: Vector2 = w - fw * tiles * 0.42 + sd * side * tiles * (0.26 if tracked else 0.22)
							var gp := _w2s(wp)
							var bdir := _w2s(wp - fw * 0.3) - gp
							_puff(L.GROUND, gp + Vector2(_r(-1, 1), _r(-1, 0)), bdir.normalized() * _r(10.0, 22.0) * k + Vector2(0, -_r(3.0, 8.0)),
								_r(1.4, 2.4), 2.0 * s, _r(8.0, 13.0) * s, Color(dc.r, dc.g, dc.b, 0.26 * clampf(k, 0.4, 1.0)), 1.4, 0.0, 0.0, 0.75)
						_made("track_dust" if tracked else "wheel_dust")
					while ac[2] >= 1.0:
						ac[2] -= 1.0
						_seed(id, _tick, int(ac[3] * 13.0) + 29 + fi)
						ac[3] += 1.0
						var sdv := -1.0 if _rng.randf() < 0.5 else 1.0
						var wp2: Vector2 = w - fw * tiles * 0.4 + sd * sdv * tiles * 0.26
						var gp2 := _w2s(wp2)
						var bd2 := (_w2s(wp2 - fw * 0.3) - gp2).normalized()
						var gr := _new(K.CASE, L.OVER, gp2 + Vector2(0, -1), _r(0.35, 0.6))
						if gr != null:
							gr.v = bd2 * _r(20.0, 45.0) * k + Vector2(_r(-6, 6), -_r(30.0, 60.0) * k)
							gr.g = 260.0
							gr.gy = gp2.y + _r(0.0, 3.0)
							gr.len = _r(0.8, 1.4) * clampf(s, 0.7, 1.3)
							gr.r0 = 0.8
							gr.spin = _r(-12, 12)
							gr.bounces = 2      # grit does not bounce: dies on landing
							gr.c = Color(dc.r * 0.6, dc.g * 0.6, dc.b * 0.6, 0.9)
							_made("grit")
				if bool(inf.exhaust) and lod == 0:
					var rate := (2.5 if not moving else 3.0 + 6.0 * k) * qk
					ac[0] += delta * rate
					while ac[0] >= 1.0:
						ac[0] -= 1.0
						_seed(id, _tick, int(ac[3] * 3.0) + 41 + fi)
						ac[3] += 1.0
						var ep: Vector2 = _w2s(w - fw * tiles * 0.33 + sd * tiles * 0.12) + Vector2(0, -float(inf.fh) * 0.22)
						var col := Color(0.32, 0.31, 0.3, 0.16 + 0.12 * k) if moving else Color(0.5, 0.53, 0.58, 0.11)
						_puff(L.OVER, ep, Vector2(_r(-3, 3), -_r(10.0, 18.0)) + wind() * 0.4, _r(1.0, 1.8) * (1.0 if moving else 1.3),
							1.2 * s, _r(6.0, 9.0) * s, col, 0.8, 6.0)
						_made("exhaust_idle" if not moving else "exhaust")
			"walker", "foot":
				if moving and lod == 0:
					var hz := (0.9 + 1.0 * k) if kind == "walker" else (1.6 + 1.4 * k)
					ac[3] += delta * hz * 2.0
					if ac[3] >= 1.0:
						ac[3] -= floorf(ac[3])
						var ft: int = int(_step_side.get(id, 0))
						_step_side[id] = 1 - ft
						_seed(id, _tick, ft + 53 + fi)
						var fp: Vector2 = _w2s(w + sd * (1.0 if ft == 0 else -1.0) * tiles * (0.18 if kind == "walker" else 0.05) + fw * tiles * 0.08)
						var dc2 := _dust_at(fp)
						if kind == "walker":
							_ring(fp, 0.45, 1.5 * s, 9.0 * s, Color(dc2.r, dc2.g, dc2.b, 0.34))
							for j in 3:
								var a2 := _r(0.0, TAU)
								_puff(L.GROUND, fp, Vector2(cos(a2), sin(a2) * 0.5) * _r(14.0, 28.0) + Vector2(0, -4), _r(0.8, 1.3), 1.5 * s, _r(5.0, 8.0) * s,
									Color(dc2.r, dc2.g, dc2.b, 0.26), 2.2, 0.0, 0.0, 0.7)
							_made("footfall_walker")
						elif qk >= 0.75 or ft == 0:
							_puff(L.GROUND, fp, Vector2(_r(-4, 4), -_r(2.0, 5.0)) - _sdir(w, f) * 6.0 * k, _r(0.5, 0.8), 0.8, _r(2.4, 3.6),
								Color(dc2.r, dc2.g, dc2.b, 0.2), 2.5, 0.0, 0.0, 0.7)
							_made("footfall")
			"rotor":
				if bool(e[6]) and lod == 0:
					var alt: float = e[7]
					var inten := clampf(1.15 - alt, 0.25, 1.0) * (0.65 if moving else 1.0)
					ac[4] += delta * inten * 5.5 * qk
					var gp3 := _w2s(w)
					var R := float(inf.fw) * 0.75 * clampf(s, 0.6, 1.8)
					var dc3 := _dust_at(gp3)
					while ac[4] >= 1.0:
						ac[4] -= 1.0
						_seed(id, _tick, int(ac[3] * 5.0) + 67 + fi)
						ac[3] += 1.0
						_ring(gp3, 0.75, R * 0.25, R * _r(0.9, 1.15), Color(dc3.r, dc3.g, dc3.b, 0.24 * inten))
						for j in 2:
							var a3 := _r(0.0, TAU)
							var rd := Vector2(cos(a3), sin(a3) * 0.5)
							_puff(L.GROUND, gp3 + rd * R * 0.7, rd * _r(50.0, 90.0) * inten, _r(0.9, 1.5), 2.5, _r(8.0, 12.0) * s,
								Color(dc3.r, dc3.g, dc3.b, 0.22 * inten), 1.8, 0.0, 0.0, 0.75)
						_made("rotor_wash")
			"jet":
				if bool(e[6]) and lod == 0 and not bool(inf.own_flame):
					var lift := _lift(id, float(e[7]), String(inf.def))
					var dir := _sdir(w, f)
					var tail := _w2s(w) + Vector2(0, -lift) - dir * float(inf.fw) * 0.36
					ac[5] += delta * 14.0 * qk
					while ac[5] >= 1.0:
						ac[5] -= 1.0
						_seed(id, _tick, int(ac[3] * 3.0) + 79 + fi)
						ac[3] += 1.0
						var sh := _new(K.STREAK, L.OVER, tail - dir * _r(0.0, 3.0), _r(0.25, 0.4))
						if sh != null:
							sh.dir = dir
							sh.v = -dir * _r(30.0, 50.0) + Vector2(0, _r(-3, 3))
							sh.len = _r(7.0, 12.0) * s
							sh.r0 = 2.2 * s
							sh.fl = _r(0.0, 50.0)
							sh.c = Color(0.85, 0.88, 0.95, 0.09)
							_made("heat_shimmer")
					var jt := _new(K.JET, L.ADD, tail, delta * 1.05)
					if jt != null:
						jt.dir = -dir
						jt.len = (4.0 + 2.0 * sin(now * 47.0 + id) + 1.5 * sin(now * 83.0 + id * 1.7)) * s
						jt.r0 = 1.4 * s
						jt.c = Color(1.0, 0.62, 0.3, 0.7)
						_made("jet_flame")


# ------------------------------------------------------------------ per frame
func tick(delta: float) -> void:
	if off:
		return
	now += delta
	if lod >= 2:
		if not parts.is_empty():
			parts.clear()
			_redraw()
		_act.clear()
		return
	var sn: Dictionary = mv.snap if mv != null and mv.get("snap") is Dictionary else {}
	if not sn.is_empty() and int(sn.get("tick", -1)) != _tick:
		var t0 := Time.get_ticks_usec()
		_scan(sn)
		ViewUtil.prof_add("p_fx12_scan", t0)
	var t1 := Time.get_ticks_usec()
	_emit(delta)
	_step(delta)
	ViewUtil.prof_add("p_fx12", t1)
	if _acc.size() > 4096:
		_acc.clear()
		_step_side.clear()
		_shot_n.clear()
		_shot_t.clear()
	_redraw()
	if mv != null and mv.get("_fps_log") == true and int(now / 4.0) != int((now - delta) / 4.0):
		print("FX12 parts=%d cap=%d drawn=%d dropped=%d made=%s" % [parts.size(), cap, drawn, dropped, str(made)])


func _step(delta: float) -> void:
	var keep: Array = []
	var wv := wind()
	for o: P in parts:
		o.t += delta
		if o.t < 0.0:
			keep.append(o)
			continue
		if o.t >= o.life:
			continue
		match o.k:
			K.CASE:
				o.v.y += o.g * delta
				o.p += o.v * delta
				o.rot += o.spin * delta
				if o.p.y >= o.gy and o.v.y > 0.0:
					o.p.y = o.gy
					if o.bounces >= 2:
						o.v = Vector2.ZERO
						o.spin = 0.0
						o.g = 0.0
					else:
						o.bounces += 1
						o.v = Vector2(o.v.x * 0.55, -o.v.y * 0.35)
						o.spin *= 0.5
			K.STREAK:
				o.p += o.v * delta
			K.PUFF:
				o.v += (Vector2(0, -o.up) + wv * 0.35) * delta
				o.v *= maxf(0.0, 1.0 - o.drag * delta)
				o.p += o.v * delta
			_:
				o.p += o.v * delta
		keep.append(o)
	parts = keep


func _redraw() -> void:
	for nd in _nodes:
		nd.queue_redraw()


# ------------------------------------------------------------------ drawing (vector triangles, per-vertex colour)
## Soft round blob: one quad textured with a smooth radial falloff (a gradient has no edge to pixelate, so it stays
## clean at every zoom), tinted by cc. u = major axis, ra / rb = radii. (rc kept for the call sites: rim is transparent.)
func _fan(m, c: Vector2, u: Vector2, ra: float, rb: float, cc: Color, _rc: Color, _seg: int) -> void:
	var ua := u * ra
	var vb := Vector2(-u.y, u.x) * rb
	_fp.append(c - ua - vb)
	_fp.append(c + ua - vb)
	_fp.append(c + ua + vb)
	_fp.append(c - ua + vb)
	_fc.append(cc)
	_fc.append(cc)
	_fc.append(cc)
	_fc.append(cc)


static var _soft: Texture2D = null


static func soft_tex() -> Texture2D:
	if _soft == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.62), Color(1, 1, 1, 0.18), Color(1, 1, 1, 0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 128
		t.height = 128
		_soft = t
	return _soft


func _fan_buffers(nf: int) -> Array:
	var have := _fan_ix.size() / 6
	if have < nf:
		for f in range(have, nf):
			var b := f * 4
			_fan_ix.append_array(PackedInt32Array([b, b + 1, b + 2, b, b + 2, b + 3]))
			_fan_uv.append_array(PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]))
	return [_fan_ix.slice(0, nf * 6), _fan_uv.slice(0, nf * 4)]


func _quad(m, a: Vector2, b: Vector2, w0: float, w1: float, ca: Color, cb: Color) -> void:
	var d := b - a
	if d.length_squared() < 1e-6:
		return
	var nrm := Vector2(-d.y, d.x).normalized()
	var s := _bp.size()
	_bp.append(a + nrm * w0)
	_bp.append(a - nrm * w0)
	_bp.append(b - nrm * w1)
	_bp.append(b + nrm * w1)
	_bc.append(ca)
	_bc.append(ca)
	_bc.append(cb)
	_bc.append(cb)
	_bi.append(s)
	_bi.append(s + 1)
	_bi.append(s + 2)
	_bi.append(s)
	_bi.append(s + 2)
	_bi.append(s + 3)


func _tri(m, a: Vector2, b: Vector2, c: Vector2, ca: Color, cb: Color) -> void:
	var s := _bp.size()
	_bp.append_array([a, b, c])
	_bc.append_array([ca, ca, cb])
	_bi.append_array([s, s + 1, s + 2])


func _annulus(m, c: Vector2, r: float, wdt: float, sq: float, col: Color, seg: int) -> void:
	var b := _bp.size()
	var z := Color(col.r, col.g, col.b, 0.0)
	for j in seg:
		var a := TAU * j / seg
		var dv := Vector2(cos(a), sin(a) * sq)
		_bp.append_array([c + dv * maxf(0.0, r - wdt), c + dv * r, c + dv * (r + wdt * 0.6)])
		_bc.append_array([z, col, z])
	for j in seg:
		var i0 := b + j * 3
		var i1 := b + ((j + 1) % seg) * 3
		_bi.append_array([i0, i0 + 1, i1 + 1, i0, i1 + 1, i1, i0 + 1, i0 + 2, i1 + 2, i0 + 1, i1 + 2, i1 + 1])


var _circ_t: Dictionary = {}


func _circ(seg: int) -> PackedVector2Array:
	var t = _circ_t.get(seg)
	if t == null:
		t = PackedVector2Array()
		for j in seg:
			t.append(Vector2(cos(TAU * j / seg), sin(TAU * j / seg)))
		_circ_t[seg] = t
	return t


## Builds the triangle lists of every live particle (culled to the view) once per frame.
func _build() -> void:
	var vr := _vr()
	drawn = 0
	var by: Array = [[], [], []]
	for o: P in parts:
		if o.t >= 0.0 and vr.has_point(o.p):
			by[o.l].append(o)
	for li in 3:
		_bp = PackedVector2Array()
		_bc = PackedColorArray()
		_bi = PackedInt32Array()
		_fp = PackedVector2Array()
		_fc = PackedColorArray()
		for o: P in by[li]:
			_build_one(null, o)
		drawn += (by[li] as Array).size()
		var fb: Array = _fan_buffers(_fp.size() / 4)
		_mesh[li] = [_bp, _bc, _bi, _fp, _fc, fb[0], fb[1]]


func _build_one(m, o: P) -> void:
		var u := clampf(o.t / o.life, 0.0, 1.0)
		match o.k:
			K.PUFF:
				var r := lerpf(o.r0, o.r1, 1.0 - (1.0 - u) * (1.0 - u))
				var a := o.c.a * (1.0 - u) * (1.0 - u) if o.l != L.ADD else o.c.a * (1.0 - u)
				if o.l != L.ADD and u < 0.12:
					a *= u / 0.12   # soft fade-in for smoke / dust
				_fan(m, o.p, Vector2.RIGHT, r, r * o.sq, Color(o.c.r, o.c.g, o.c.b, a), Color(o.c.r, o.c.g, o.c.b, 0.0), SEG)
			K.RING:
				var r2 := lerpf(o.r0, o.r1, 1.0 - pow(1.0 - u, 3.0))
				_annulus(m, o.p, r2, 2.0 + r2 * 0.22, o.sq, Color(o.c.r, o.c.g, o.c.b, o.c.a * (1.0 - u)), 16)
			K.STREAK:
				var a2 := o.c.a * (1.0 - u * 0.5) if o.l == L.ADD else o.c.a * sin(u * PI)
				var wig := Vector2(-o.dir.y, o.dir.x) * sin(now * 31.0 + o.fl) * 0.8 if o.l == L.OVER else Vector2.ZERO
				_quad(m, o.p - o.dir * o.len + wig, o.p, o.r0 * 0.3, o.r0, Color(o.c.r, o.c.g, o.c.b, 0.0), Color(o.c.r, o.c.g, o.c.b, a2))
				if o.l == L.ADD:
					_fan(m, o.p, Vector2.RIGHT, o.r0 * 1.6, o.r0 * 1.6, Color(1.0, 0.95, 0.8, a2), Color(o.c.r, o.c.g, o.c.b, 0.0), 6)
			K.CASE:
				var rest: bool = o.g == 0.0
				var a3 := o.c.a * (1.0 if not rest else clampf((o.life - o.t) / 0.4, 0.0, 1.0))
				var d := Vector2(cos(o.rot), sin(o.rot)) * o.len * 0.5
				_quad(m, o.p - d, o.p + d, o.r0 * 0.5, o.r0 * 0.5, Color(o.c.r, o.c.g, o.c.b, a3), Color(o.c.r * 1.15, o.c.g * 1.1, o.c.b, a3))
			K.STAR:
				_draw_star(m, o, u)
			K.JET:
				var tip := o.p + o.dir * o.len
				var nv := Vector2(-o.dir.y, o.dir.x) * o.r0
				_tri(m, o.p + nv, o.p - nv, tip, Color(1.0, 0.9, 0.6, o.c.a), Color(o.c.r, o.c.g * 0.6, o.c.b * 0.4, 0.0))
				_fan(m, o.p, o.dir, o.r0 * 1.4, o.r0, Color(1.0, 0.85, 0.55, o.c.a * 0.8), Color(1.0, 0.5, 0.2, 0.0), 8)


## Flash shape: a hot core, then per class radial petals (flash hider), a forward cone + side spurts (autocannon) or
## two lateral jets out of the muzzle brake plus a forward lobe (tank guns / artillery). Brightest in the first frame.
func _draw_star(m, o: P, u: float) -> void:
	var a := (1.0 - u) * (0.85 + 0.15 * sin(o.fl + now * 90.0))
	var hot := Color(1.0, 0.97, 0.85, a)
	var c0 := Color(o.c.r, o.c.g, o.c.b, a * 0.9)
	var z := Color(o.c.r, o.c.g * 0.7, o.c.b * 0.5, 0.0)
	var d := o.dir.rotated(o.rot * 0.2)
	var sd := Vector2(-d.y, d.x)
	var L0 := o.len * (0.7 + 0.5 * u)
	_fan(m, o.p + d * L0 * 0.15, d, L0 * 0.35 + 1.0, L0 * 0.25 + 0.8, hot, z, 8)
	if o.n > 0:
		_tri(m, o.p + sd * L0 * 0.16, o.p - sd * L0 * 0.16, o.p + d * L0 * 1.25, c0, z)
		for j in o.n:
			var ang := o.rot + TAU * (j + 0.5) / o.n
			var pd := (d.rotated(ang) * Vector2(1.0, 0.8)).normalized()
			var w := L0 * 0.1
			var pn := Vector2(-pd.y, pd.x)
			var ln := L0 * (0.55 if o.n == 2 else 0.6) * (1.0 + 0.25 * sin(o.fl + j * 2.3))
			if o.n == 2:
				pd = (d * 0.35 + sd * (1.0 if j == 0 else -1.0)).normalized()
				pn = Vector2(-pd.y, pd.x)
			_tri(m, o.p + d * L0 * 0.1 + pn * w, o.p + d * L0 * 0.1 - pn * w, o.p + d * L0 * 0.1 + pd * ln, c0, z)
	elif o.n < 0:
		var br := o.p + d * L0 * 0.12
		for sgn in [1.0, -1.0]:
			var jd: Vector2 = (sd * sgn + d * 0.25).normalized()
			var jn := Vector2(-jd.y, jd.x)
			_tri(m, br + jn * L0 * 0.12, br - jn * L0 * 0.12, br + jd * L0 * 0.9, c0, z)
			_fan(m, br + jd * L0 * 0.45, jd, L0 * 0.35, L0 * 0.16, Color(c0.r, c0.g * 0.8, c0.b * 0.6, a * 0.55), z, 8)
		_fan(m, o.p + d * L0 * 0.8, d, L0 * 0.7, L0 * 0.38, Color(1.0, 0.6, 0.3, a * 0.6), z, 10)


func _submit(ci: CanvasItem, li: int) -> void:
	if li == 0:
		var t0 := Time.get_ticks_usec()
		_build()   # the ground proxy draws first in tree order: build all three lists once per frame
		ViewUtil.prof_add("d_fx12_build", t0)
	var m: Array = _mesh[li] if li < _mesh.size() else []
	if m.size() < 7:
		return
	if not (m[5] as PackedInt32Array).is_empty():
		RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), m[5], m[3], m[4], m[6], PackedInt32Array(),
			PackedFloat32Array(), soft_tex().get_rid())
	if not (m[2] as PackedInt32Array).is_empty():
		RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), m[2], m[0], m[1])


## Test / evidence: a digest of every live particle (kind, position, size, colour), identical for identical input.
func digest() -> String:
	var h := []
	for o: P in parts:
		h.append([o.k, o.l, snappedf(o.p.x, 0.001), snappedf(o.p.y, 0.001), snappedf(o.r1, 0.001), snappedf(o.len, 0.001), o.c.to_html()])
	return str(hash(h)) + ":" + str(parts.size())
