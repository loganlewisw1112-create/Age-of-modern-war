extends Node2D
## G13 slice 4 (LOG-03, LOG-04-R): the player's railway on the surface map. The rails in the bored links (laid, the tile being laid, cut), the trains in
## them car by car, and the freight lift's hatch beside the bunker's entrance with the deck and its vehicles. Reads the world between steps only.

const Rail13 = preload("res://sim/systems/rail13.gd")
const Trains13 = preload("res://sim/systems/trains13.gd")
const Construction = preload("res://sim/systems/construction.gd")
const ViewUtil = preload("res://presentation/view/view_util.gd")
const NetworkSurface13 = preload("res://presentation/view/network_surface13.gd")
const RailView13 = preload("res://presentation/view/rail_view13.gd")
const ArtCatalog = preload("res://presentation/art/art_catalog.gd")
const C_RAIL := Color(0.86, 0.89, 0.92, 1.0)
const C_TIE := Color(0.2, 0.17, 0.14, 0.95)
const C_CUT := Color(0.95, 0.25, 0.2, 1.0)
const C_LAY := Color(1.0, 0.86, 0.3, 1.0)
const SIDE := 0.085              # half the gauge drawn, tiles (wider when zoomed out)
const HEADROOM := 70.0           # pixels a load shows over the hatch before the deck is up

var mv
var hud
var t := 0.0
var _tick := -1
var _lines: Array = []           # [{pts, laid, head, cut}] of the player's tracks
var _trains: Array = []          # last read: [{id, link, tail, held, cars, pts}]
var _shown: Dictionary = {}      # train id -> eased place on its line
var _hatch: Dictionary = {}      # bunker id -> {cell, lift, hurt, power}
var _ease: Dictionary = {}       # bunker id -> {z.., leaf}
var _spots: Dictionary = {}      # bunker id -> the hatch's cell, kept once found


static func attach(match_view, the_hud) -> Node:
	if match_view == null or not RailView13.on(match_view.get("_world")):
		return null
	RailView13.warm()
	var n: Node2D = (load("res://presentation/view/rail_surface13.gd") as GDScript).new()
	n.name = "RailSurface13"
	n.mv = match_view
	n.hud = the_hud
	match_view.add_child(n)
	return n


func _ready() -> void:
	z_index = 0   # on the ground, over the bored line, under buildings and units
	z_as_relative = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if mv is Object and mv.has_signal("world_events"):
		mv.world_events.connect(_look)
	if mv != null and mv.get("baseprops_layer") != null and mv.baseprops_layer.get_parent() == mv:
		mv.move_child(self, mv.baseprops_layer.get_index())


## Between two steps of the simulation, and once a frame when it is at rest.
func _look(_events: Array = []) -> void:
	var w = mv.get("_world") if mv != null and mv.visible else null
	if w != null and (not mv.has_method("world_readable") or mv.world_readable()) and int(w.tick) != _tick:
		_tick = int(w.tick)
		read(w, int(mv.player_fid))


func _process(delta: float) -> void:
	if mv == null or not mv.visible:
		return
	t += delta
	_look()
	for tr in _trains:
		var m: Dictionary = _shown.get(int(tr.id), {})
		if int(m.get("link", -1)) != int(tr.link):
			m = {"link": int(tr.link)}
		_shown[int(tr.id)] = m
		RailView13._follow(m, "at", float(tr.at), _tick, t, 3.0)
	for b in _hatch:
		var h: Dictionary = _hatch[b]
		var m: Dictionary = _ease.get(b, {"leaf": 0.0})
		_ease[b] = m
		var l: Dictionary = h.lift
		var goal := float(l.depth)
		if String(l.state) in ["moving", "leaving"]:
			goal = 1.0 - RailView13.lift_show(1.0 - goal, int(l.ticks)) if l.up else RailView13.lift_show(goal, int(l.ticks))
		if String(l.state) == "boarding":
			m["z"] = move_toward(float(m.get("z", goal)), goal, delta / (float(l.ticks) / 40.0))
			m["z_goal"] = m.z
			m["z_from"] = m.z
			m["z_tick"] = _tick
			m["z_at"] = t
			m["z_dur"] = 0.05
		else:
			RailView13._follow(m, "z", goal, _tick, t, 2.0)
		m["leaf"] = move_toward(float(m.leaf), 1.0 if hatch_open(l) else 0.0, delta / 1.2)
	queue_redraw()


## The leaves part when the deck is on its way up or stands at the top with work to do, and close behind it.
static func hatch_open(lift: Dictionary) -> bool:
	var top := float(lift.depth) < 0.6   # 36 ticks below, 1.8 s: the leaves need 1.2 s
	return top and (String(lift.state) in ["moving", "leaving"] or (String(lift.state) == "boarding" and not bool(lift.up)))


## Copies what the map shows for one side out of the world.
func read(w, fid: int) -> void:
	_lines = lines(w, fid)
	_trains = trains(w, fid)
	var live := {}
	for tr in _trains:
		live[int(tr.id)] = true
	for id in _shown.keys():
		if not live.has(id):
			_shown.erase(id)
	_hatch.clear()
	var rail: Dictionary = w.sys_state.rail13
	for b in Rail13.sorted(rail.lifts):
		var e: Dictionary = w.entities.get(int(b), {})
		if e.is_empty() or int(e.owner) != fid:
			continue
		if not _spots.has(b):
			_spots[b] = hatch_cell(w, e)
		if _spots[b] == Vector2i(-1, -1):
			continue
		var look := RailView13.look(w, e, 0)
		if not (look.lift as Dictionary).is_empty():
			_hatch[b] = {"cell": _spots[b], "lift": look.lift, "power": look.power}
			for u in look.lift.units:   # its pictures are ready before the deck comes up, and before the vehicle stands on the map
				ArtCatalog.warm_unit(_as_unit(u, look.lift), mv.team_color(int(mv.player_fid)), 0.0)


## Where the hatch lies: the first free 3 x 3 place that touches the entrance, on the side where the lift sets vehicles down.
static func hatch_cell(w, e: Dictionary) -> Vector2i:
	var n := int(e.size)
	var c: Vector2i = e.cell
	var mid := (n - 3) / 2
	var places: Array = [c + Vector2i(mid, n), c + Vector2i(n, mid), c + Vector2i(-3, mid), c + Vector2i(mid, -3), c + Vector2i(n, n), c + Vector2i(-3, n), c + Vector2i(n, -3), c + Vector2i(-3, -3)]
	for at in places:
		var ok := true
		for y in 3:
			for x in 3:
				var q: Vector2i = at + Vector2i(x, y)
				if not w.in_bounds(q) or Construction.building_at_cell(w, q) or not SimWorld.Movement.is_passable(w, q, "vehicle"):
					ok = false
		if ok:
			return at
	return Vector2i(-1, -1)


## The side's tracks: {id, cells, laid: indexes of whole tiles, cut: indexes, head: the tile being laid or -1}.
static func lines(w, fid: int) -> Array:
	var out: Array = []
	var rail: Dictionary = w.sys_state.rail13
	for id in Rail13.sorted(rail.tracks):
		var tk: Dictionary = rail.tracks[id]
		var link: Dictionary = w.sys_state.network13.links.get(int(id), {})
		if int(tk.owner) != fid or link.is_empty():
			continue
		var n: int = (link.route as Array).size()
		var cut: Array = (tk.get("cut", []) as Array).map(func(i): return int(i))
		var laid: Array = []
		var done := int(tk.done)
		var from_a := int(tk.get("start", tk.from)) == int(tk.a)   # start: the end the first tiles lie at (board need s4.track_start), kept when the other end resumes
		for i in mini(done + (1 if done >= int(tk.length) else 0), n):
			var k := i if from_a else n - 1 - i
			if not cut.has(k):
				laid.append(k)
		var head := -1
		if bool(tk.laying):
			head = (int(cut[0]) if done >= int(tk.length) and not cut.is_empty() else (done if from_a else n - 1 - done))
		out.append({"id": int(id), "cells": link.route, "laid": laid, "cut": cut, "head": clampi(head, -1, n - 1)})
	return out


## The side's trains inside links: `at` = tiles from end a.
static func trains(w, fid: int) -> Array:
	var out: Array = []
	var rail: Dictionary = w.sys_state.rail13
	for id in Rail13.sorted(rail.trains):
		var tr: Dictionary = rail.trains[id]
		if int(tr.owner) != fid or int(tr.lk) < 0 or not w.sys_state.network13.links.has(int(tr.lk)):
			continue
		out.append({"id": int(id), "link": int(tr.lk), "at": float(tr.pos) / 1000.0, "dir": int(tr.dir), "held": bool(tr.get("hold", false)) or String(tr.state) == "held",
			"cars": (tr.cars as Array).map(func(c): return String(c.type) if Trains13.total(c.goods) == 0 and (c.vehicle as Dictionary).is_empty() else String(c.type) + "+"),
			"cells": w.sys_state.network13.links[int(tr.lk)].route})
	return out


func _draw() -> void:
	if mv == null:
		return
	var cam = mv.get("camera")
	var zoom: float = snappedf(cam.zoom.x, 0.05) if cam != null and cam.get("zoom") != null else 1.0
	var hm: Dictionary = cam.height_map() if cam != null and cam.has_method("height_map") else {}
	var k := maxf(1.0, 0.8 / maxf(zoom, 0.05))
	for l in _lines:
		_draw_line13(l, hm, k)
	for tr in _trains:
		_draw_train(tr, hm, k)
	for b in _hatch:
		_draw_hatch(int(b), _hatch[b], hm)


func _p(hm: Dictionary, p: Vector2) -> Vector2:
	return ViewUtil.world_to_screen_h(hm, p)


func _draw_line13(l: Dictionary, hm: Dictionary, k: float) -> void:
	var pts: Array = NetworkSurface13.smooth(l.cells)
	var n := pts.size()
	if n < 2:
		return
	var ties := PackedVector2Array()
	var rails := PackedVector2Array()
	for i in l.laid:
		var a: Vector2 = pts[i] if i == 0 else ((pts[i - 1] as Vector2) + pts[i]) * 0.5
		var b: Vector2 = pts[i] if i == n - 1 else ((pts[i] as Vector2) + pts[i + 1]) * 0.5
		var side := (b - a).normalized().orthogonal() * SIDE * k
		for s in [-1.0, 1.0]:
			rails.append(_p(hm, a + side * s))
			rails.append(_p(hm, b + side * s))
		for q in [0.25, 0.75]:
			var m := a.lerp(b, q)
			ties.append(_p(hm, m - side * 1.5))
			ties.append(_p(hm, m + side * 1.5))
	if not ties.is_empty():
		draw_multiline(ties, C_TIE, 2.0 * k)
		draw_multiline(rails, C_RAIL, 1.0 * k)
	for i in l.cut:
		var c := _p(hm, pts[clampi(i, 0, n - 1)])
		for s in [-1.0, 1.0]:
			draw_line(c + Vector2(-7, -4 * s) * k, c + Vector2(7, 4 * s) * k, C_CUT, 2.5 * k)
	if int(l.head) >= 0:
		var c := _p(hm, pts[int(l.head)])
		draw_circle(c, (3.5 + sin(t * 5.0)) * k, C_LAY)


## Seen from above through the ground: a dark roof with the side's colour, one piece a car, goods or a vehicle aboard in amber, red while held.
func _draw_train(tr: Dictionary, hm: Dictionary, k: float) -> void:
	var pts: Array = NetworkSurface13.smooth(tr.cells)
	if pts.size() < 2 or not _shown.has(int(tr.id)):
		return
	var at := float(_shown[int(tr.id)].at)
	var team: Color = mv.team_color(int(mv.player_fid))
	for i in (tr.cars as Array).size():
		var mid := at - float(tr.dir) * (1.75 + 3.5 * i)
		var q := PackedVector2Array()
		for s in [-1.6, 1.6]:
			var g := mid + float(s) * float(tr.dir)
			if g < -0.6 or g > pts.size() - 0.4:
				continue
			q.append(_p(hm, _along(pts, g)))
		if q.size() < 2:
			continue   # still in the station behind the end of the line
		draw_line(q[0], q[1], Color(0.05, 0.05, 0.06), 9.0 * k)
		draw_line(q[0], q[1], C_CUT if tr.held else team if i == 0 else Color(0.62, 0.66, 0.62), 6.0 * k)
		if String(tr.cars[i]).ends_with("+"):
			draw_line(q[0].lerp(q[1], 0.25), q[0].lerp(q[1], 0.75), Color(0.95, 0.68, 0.2), 3.0 * k)


static func _along(pts: Array, at: float) -> Vector2:
	var i := clampi(int(floor(at)), 0, pts.size() - 2)
	return (pts[i] as Vector2).lerp(pts[i + 1], clampf(at - i, 0.0, 1.0))


func _draw_hatch(b: int, h: Dictionary, hm: Dictionary) -> void:
	var m: Dictionary = _ease.get(b, {})
	if m.is_empty():
		return
	var c := Vector2(h.cell)
	var o := _p(hm, c)
	var l: Dictionary = h.lift
	var man := RailView13.man()
	var busy := String(l.state) in ["moving", "leaving", "boarding"] and bool(h.power)
	var hole := PackedVector2Array([o, o + Vector2(96, 48), o + Vector2(0, 96), o + Vector2(-96, 48)])
	_sprite("ground", 1 if busy and int(t * 2.5) % 2 == 0 else 0, o)
	var depth := float(m.get("z", 0.0)) * float(l.height)   # metres below the ground
	var leaf := float(m.leaf)
	if leaf > 0.02 and depth < 6.0:
		var spec: Dictionary = man.rooms.station.props.lift_deck
		var tex: Texture2D = ArtCatalog._texture(RailView13.ROOT + String(spec.file))
		var at := o + RailView13.iso(-3.0, 0.0, -depth * RailView13.PPM) - Vector2(spec.pivot[0], spec.pivot[1])   # the deck lies at (3, 0) of its wing
		var shade := 1.0 - clampf(depth / 7.0, 0.0, 0.85)
		var mod := Color(shade, shade, shade)
		if tex != null:
			RailView13._cut(self, tex, Rect2(0, 0, spec.w, spec.h), Rect2(at, Vector2(spec.w, spec.h)), hole, func(_q: Vector2) -> Color: return mod)
	if leaf < 0.98:
		_sprite("leaves", int(leaf * 5.0 + 0.01), o)
	if leaf > 0.3 and depth < 6.0:   # its load stands up through the hole
		var win := PackedVector2Array([o + Vector2(-96, -HEADROOM), o + Vector2(96, -HEADROOM), o + Vector2(96, 48), o + Vector2(0, 96), o + Vector2(-96, 48)])
		for i in (l.units as Array).size():
			var u: Dictionary = l.units[i]
			var spr := ArtCatalog.entity_sprite(_as_unit(u, l), mv.team_color(int(mv.player_fid)), t)
			var tex: Texture2D = spr.get("texture")
			if tex == null:
				continue
			var place := Vector2(1.5 + [0.0, -0.95, 0.95][i % 3], 1.6)
			var at := o + RailView13.iso(place.x, place.y, -depth * RailView13.PPM) + (spr.get("offset", Vector2.ZERO) as Vector2)
			var shade := 1.0 - clampf(depth / 7.0, 0.0, 0.85)
			var mod := Color(shade, shade, shade)
			RailView13._cut(self, tex, Rect2(Vector2.ZERO, tex.get_size()), Rect2(at, tex.get_size()), win, func(_q: Vector2) -> Color: return mod, bool(spr.get("flip_h", false)))


static func _as_unit(u: Dictionary, lift: Dictionary) -> Dictionary:
	return {"id": int(u.id), "def": String(u.def), "kind": "unit", "facing": -PI * 0.5 if lift.up else PI * 0.5}


func _sprite(name: String, frame: int, o: Vector2) -> void:
	var p := RailView13.prop("hatch", name)
	var tex: Texture2D = ArtCatalog._texture(RailView13.ROOT + String(p.get("file", "")))
	if p.is_empty() or tex == null:
		return
	draw_texture_rect_region(tex, Rect2(o - Vector2(p.pivot[0], p.pivot[1]), Vector2(p.w, p.h)), Rect2(clampi(frame, 0, int(p.frames) - 1) * float(p.w), 0, p.w, p.h))
