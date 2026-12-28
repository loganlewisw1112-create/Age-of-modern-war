extends Node2D
## G13 slice 8: the seven effect sheets of the drones (assets/art/g13_ugv/fx, drawn through composite13.fx_pick), one node above the
## effects layer, made only in a match with the rule strike13. fx_layer hands it the shots and events:
##   ugv_interceptor, ugv_lr_sam   the launch at the launcher, the missile on its way, the burst at the aircraft (in place of the G5 missile)
##   ugv_laser                     the beam from the drone to its target, renewed by every pulse
##   ugv_agl40                     the 40 mm airburst over the target, besides the ordinary tracer
##   UgvApsIntercept               the hard-kill charge towards the shot; an L hull's decoys are smoke (fx_layer's own)
##   UgvLoiter                     the canister launch, then the munition on its way (snapshot: ugv13 loiter rows)
## The relay node of a tunnel exit blinks as long as it stands. Presentation only: nothing here is read by the sim.

const Comp13 = preload("res://presentation/art/composite13.gd")
const MISSILES := {"ugv_interceptor": true, "ugv_lr_sam": true}
const LAUNCH_S := 6.0 / 14.0       # the launch sheet's own length
const MISSILE_PX_S := 560.0        # drawing speed of the missile
const BEAM_S := 0.26               # one pulse stays this long: the laser pulses every 0.2 s
const BEAM_PX := 120.0             # manifest: the beam runs this far
const HIT_PX := 8.0                # the glow at its end keeps its shape
const TIP := Vector2(21, -47)      # the missile in the last picture of the launch sheet, from the pivot
const LTIP := Vector2(17, -49)     # the munition in the last picture of the loiter sheet
const LTIP_SRC := Rect2(58, 34, 28, 26)   # that munition alone (@2x sheet, last frame)
const CRUISE := 44.0               # px above the ground on its way
const MAX := 96

var mv = null
var comp = null
var list: Array = []               # {fx, t0, at, [to], [rot], [flip], [key], [life]}
var made := {}                     # effect -> how often (tests, playtest evidence)


func setup(m, c) -> void:
	mv = m
	comp = c


func _now() -> float:
	return float(mv.anim_time())


func _add(f: Dictionary) -> void:
	made[f.fx] = int(made.get(f.fx, 0)) + 1
	if f.has("key"):
		for o in list:
			if o.get("key") == f.key:
				o.merge(f, true)
				return
	if list.size() < MAX:
		list.append(f)


## fx_layer.on_shot, for every shot in sight. True = drawn here, nothing else to draw.
func take(fl, ev: Dictionary, from: Vector2, to: Vector2) -> bool:
	var wid := String(ev.get("weapon", ""))
	if not wid.begins_with("ugv_") or int(fl.lod) >= 2:
		return false
	var lift: Array = fl._snap_lift(int(ev.get("target", -1)))
	var h: float = float(lift[0]) + 4.0 if bool(lift[1]) else 6.0
	var a: Array = fl.muzzle_point(ev, from, to, "mg")
	var el = mv.get("entity_layer")
	var b: Vector2 = fl._w2s(to) - Vector2(0, h)
	var g = el.drawn7.get(int(ev.get("target", -1))) if el != null and wid != "ugv_agl40" else null
	if g is Array and absf((g[2] as Vector2).x - b.x) < 40.0 and absf((g[2] as Vector2).y - b.y) < 90.0:
		b = (g[2] as Vector2) - Vector2(0, 4.0)   # the target as drawn: some small drones fly without an `air` row
	if wid == "ugv_laser":
		var d = el.drawn7.get(int(ev.get("shooter", -1))) if el != null else null
		var tip: Array = tips(String(d[4]), int(d[1]), true) if d is Array and d.size() >= 5 else []
		if not tip.is_empty():
			return shot(ev, (d[2] as Vector2) + tip[0], b)
	return shot(ev, a[0], b)


## a = the barrel tip, b = the target as drawn.
func shot(ev: Dictionary, a: Vector2, b: Vector2) -> bool:
	var wid := String(ev.get("weapon", ""))
	var t := _now()
	if MISSILES.has(wid):
		var flip := b.x < a.x
		var tip := a + Vector2(-TIP.x if flip else TIP.x, TIP.y)
		var fly := clampf(tip.distance_to(b) / MISSILE_PX_S, 0.12, 0.8)
		_add({"fx": "interceptor_launch", "t0": t, "at": a, "flip": flip})
		_add({"fx": "missile", "t0": t + LAUNCH_S, "at": tip, "to": b, "life": fly})
		if bool(ev.get("hit", true)):
			_add({"fx": "interceptor_burst", "t0": t + LAUNCH_S + fly, "at": b})
		return true
	if wid == "ugv_laser":
		_add({"fx": "laser_beam", "t0": t, "at": a, "to": b, "life": BEAM_S, "key": int(ev.get("shooter", -1))})
		return true
	if wid == "ugv_agl40":
		_add({"fx": "airburst_40mm", "t0": t + 0.1, "at": b})
	return false


## Barrel tip of a drone in the sheet row it is drawn in (its manifest), from the pivot: fx_layer.muzzle_point asks.
static func tips(def: String, row: int, laser := false) -> Array:
	var m: Array = Comp13.LASER_TIP.get(def, []) if laser else (Comp13.units.get(def, {}) as Dictionary).get("muzzle", [])
	return [Vector2(m[posmod(row, 8)][0], m[posmod(row, 8)][1])] if m.size() == 8 else []


## A sim event of fx_layer._on_world_events.
func event(fl, ev: Dictionary) -> void:
	if not String(ev.get("type", "")) in ["UgvApsIntercept", "UgvLoiter"]:
		return
	var p := Vector2(ev.get("pos", ev.get("from", Vector2.ZERO)))
	if int(fl.lod) >= 2 or not mv.cell_visible(Vector2i(p.floor())):
		return
	var w2s := Callable(fl, "_w2s")
	match String(ev.get("type", "")):
		"UgvApsIntercept":
			if String(ev.by) == "decoy":
				fl._fx61_smoke({"fid": ev.owner, "unit_ids": [ev.id]})
			else:
				var at: Vector2 = w2s.call(Vector2(ev.pos)) + Vector2(0, -9)
				var d: Vector2 = w2s.call(Vector2(ev.from)) - w2s.call(Vector2(ev.pos))
				d = d.normalized() if d != Vector2.ZERO else Vector2.RIGHT
				_add({"fx": "aps_intercept", "t0": _now(), "at": at + d * 14.0, "rot": d.angle()})
		"UgvLoiter":
			var a: Vector2 = fl.muzzle_point({"shooter": int(ev.id)}, p, Vector2(ev.to), "mg")[0]
			var flip: bool = (w2s.call(Vector2(ev.to)) as Vector2).x < a.x
			for i in 2:
				_add({"fx": "loiter_launch", "t0": _now() + 0.3 * i, "at": a, "flip": flip})


func _process(_d: float) -> void:
	if mv == null:
		return
	var t := _now()
	list = list.filter(func(f): return not over(f, t))
	queue_redraw()


func over(f: Dictionary, t: float) -> bool:
	var age := t - float(f.t0)
	if f.has("life"):
		return age >= float(f.life)
	var c: Dictionary = comp.fx.get(f.fx, {})
	return c.is_empty() or age * float(c.fps) >= float(c.frames)


func _state() -> Dictionary:
	var sn = mv.get("snap")
	var s = (sn.get("g71", {}) as Dictionary).get("strike13", {}) if sn is Dictionary else {}
	return s.get("fx", {}) if s is Dictionary else {}


func _draw() -> void:
	if mv == null or comp == null:
		return
	var t := _now()
	var cam = mv.get("camera")
	var hd: bool = cam != null and cam.zoom.x > 1.0
	var st := _state()
	if list.is_empty() and st.is_empty():
		return
	for n in st.get("nodes", []):   # [position, faction]
		var c := Vector2(n[0])
		if int(n[1]) == int(mv.player_fid) or mv.cell_visible(Vector2i(c.floor())):
			_pic("relay_blink", t, mv.fx_layer._w2s(c), hd)
	for m in st.get("loiter", []):   # [from, to, 0..1, seconds under way]
		_munition(m)
	for f in list:
		var age := t - float(f.t0)
		if age < 0.0:
			continue
		match String(f.fx):
			"missile":
				var p: Vector2 = (f.at as Vector2).lerp(f.to, age / float(f.life))
				var d := ((f.to as Vector2) - (f.at as Vector2)).normalized()
				draw_line(p - d * 9.0, p - d * 3.0, Color(0.8, 0.8, 0.78, 0.45), 1.5)
				draw_line(p - d * 3.0, p - d * 1.0, Color(0.95, 0.6, 0.2), 1.5)
				draw_line(p - d * 1.0, p + d * 4.0, Color(1, 1, 0.94), 1.0)
			"laser_beam":
				_beam(f, t, hd)
			_:
				_pic(String(f.fx), age, f.at, hd, bool(f.get("flip", false)), float(f.get("rot", 0.0)))
	draw_set_transform(Vector2.ZERO)


func _pic(fx: String, age: float, at: Vector2, hd: bool, flip := false, rot := 0.0) -> void:
	var p: Dictionary = comp.fx_pick(fx, age, hd)
	if p.is_empty():
		return
	draw_set_transform(at, rot, Vector2(-1.0 if flip else 1.0, 1.0))
	comp.draw(self, int(p.page), Rect2(p.off, p.size), p.src, Color.WHITE)


## The beam stretched to the range; the glow where it hits keeps its size.
func _beam(f: Dictionary, t: float, hd: bool) -> void:
	var p: Dictionary = comp.fx_pick("laser_beam", t, hd)
	if p.is_empty():
		return
	var d: Vector2 = (f.to as Vector2) - (f.at as Vector2)
	var k: float = (p.src as Rect2).size.x / (p.size as Vector2).x
	var body := BEAM_PX - HIT_PX
	var len := maxf(d.length() - HIT_PX, 1.0)
	var src: Rect2 = p.src
	draw_set_transform(f.at, d.angle())
	comp.draw(self, int(p.page), Rect2(p.off, Vector2(len, p.size.y)), Rect2(src.position, Vector2(body * k, src.size.y)), Color.WHITE)
	comp.draw(self, int(p.page), Rect2(p.off + Vector2(len, 0), Vector2(p.size.x - body, p.size.y)), Rect2(src.position + Vector2(body * k, 0), Vector2(src.size.x - body * k, src.size.y)), Color.WHITE)


## Up from the canister, level on its way, down on the target.
func _munition(m: Array) -> void:
	var k := float(m[2])
	if k <= 0.0 or float(m[3]) < 0.5:
		return   # still in the launch picture
	var p := Vector2(m[0]).lerp(Vector2(m[1]), k)
	if not mv.cell_visible(Vector2i(p.floor())):
		return
	var g: Vector2 = mv.fx_layer._w2s(p)
	var h := CRUISE * clampf((1.0 - k) * 6.0, 0.0, 1.0)
	var c: Dictionary = comp.fx.get("loiter_launch", {})
	if c.is_empty():
		return
	var q: Dictionary = comp.pick(c, int(c.frames) - 1, 0, Color.WHITE, true)
	if q.is_empty():
		return
	draw_set_transform(g, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 4.0, Color(0, 0, 0, 0.25))
	draw_set_transform(g - Vector2(0, h))
	comp.draw(self, Comp13.PAGE + int(q.rec.page), Rect2(-7, -6.5, 14, 13), Rect2((q.src as Rect2).position + LTIP_SRC.position, LTIP_SRC.size), Color.WHITE)
