extends Node2D
## G13 slice 9, maglev lines and trains on the surface map (job V2). main.gd calls attach once a match; the rail views leave everything of kind "maglev" to this file.
## The two guide beams of a laid line, the tile the crew works at, every cut, and the trains car by car at the place the simulation has them, at the map's own scale (4 m a tile). A train
## that is with its nose in the throat shows only the cars that are still under the open line. Only the viewer's own: a side that has found a tunnel is shown the tunnel
## (network_surface13), never what runs in it. Reads the world between steps only.

const Rail13 = preload("res://sim/systems/rail13.gd")
const Maglev13 = preload("res://sim/systems/maglev13.gd")
const ViewUtil = preload("res://presentation/view/view_util.gd")
const NetworkSurface13 = preload("res://presentation/view/network_surface13.gd")
const RailView13 = preload("res://presentation/view/rail_view13.gd")
const RailSurface13 = preload("res://presentation/view/rail_surface13.gd")
const C_BED := Color(0.13, 0.15, 0.18, 0.95)
const C_BEAM := Color(0.62, 0.8, 0.9, 1.0)        # cooler than the rails of slice 4: a guide beam
const C_CUT := Color(0.95, 0.25, 0.2, 1.0)
const C_CREW := Color(1.0, 0.86, 0.3, 1.0)
const C_CAR := Color(0.55, 0.6, 0.56)
const C_LOAD := Color(0.95, 0.68, 0.2)
const SIDE := 0.1                # half the way between the beams, tiles
const NOSE := 5.0                # tiles of the engine car (20 m) and of a car with its gap (18.6 m)
const CAR := 4.65
const JUMP := 6.0                # tiles: further in one step is not a run (the fastest: one tile a tick)

var mv
var t := 0.0
var _tick := -1
var _lines: Array = []           # lines(): the viewer's maglev tracks
var _trains: Array = []          # trains(): the viewer's trains in links
var _shown := {}                 # train id -> its eased place


static func attach(match_view, _hud) -> Node:
	if match_view == null or match_view.get("_world") == null or not Maglev13.on(match_view.get("_world")):
		return null
	var n: Node2D = (load("res://presentation/view/maglev_link13.gd") as GDScript).new()
	n.name = "MaglevLink13"
	n.mv = match_view
	match_view.add_child(n)
	return n


func _ready() -> void:
	z_index = 0   # as rail_surface13: on the ground, over the bored line, under buildings and units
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
	follow()
	if not _lines.is_empty() or not _trains.is_empty():
		queue_redraw()


func read(w, fid: int) -> void:
	var had := not _lines.is_empty()
	_lines = lines(w, fid)
	_trains = trains(w, fid)
	var live := {}
	for tr in _trains:
		live[int(tr.id)] = true
	for id in _shown.keys():
		if not live.has(id):
			_shown.erase(id)
	if had and _lines.is_empty():
		queue_redraw()


func follow() -> void:
	for tr in _trains:
		var m: Dictionary = _shown.get(int(tr.id), {})
		if int(m.get("link", -1)) != int(tr.link):
			m = {"link": int(tr.link)}
		_shown[int(tr.id)] = m
		RailView13._follow(m, "at", float(tr.at), _tick, t, JUMP)


## The side's maglev tracks: {id, cells, laid, cut: tile numbers, head: the tile a crew works at or -1, crew: is one at work, mend: at a cut}.
static func lines(w, fid: int) -> Array:
	var out: Array = []
	for id in Rail13.sorted(w.sys_state.rail13.tracks):
		var tk: Dictionary = w.sys_state.rail13.tracks[id]
		var link: Dictionary = w.sys_state.network13.links.get(int(id), {})
		if int(tk.owner) != fid or link.is_empty() or String(tk.kind) != "maglev" or (link.route as Array).is_empty():
			continue
		var n: int = (link.route as Array).size()
		var done := int(tk.done)
		var whole := done >= int(tk.length)
		var cut: Array = (tk.get("cut", []) as Array).map(func(i): return clampi(int(i), 0, n - 1))
		var from_a := int(tk.get("start", tk.from)) == int(tk.a)
		var laid: Array = []
		for i in mini(done + (1 if whole else 0), n):
			var k := i if from_a else n - 1 - i
			if not cut.has(k):
				laid.append(k)
		var head := -1
		if bool(tk.laying):
			head = int(cut[0]) if whole and not cut.is_empty() else (done if from_a else n - 1 - done)
		out.append({"id": int(id), "cells": (link.route as Array).duplicate(), "laid": laid, "cut": cut, "head": clampi(head, -1, n - 1), "mend": whole and not cut.is_empty()})
	return out


## The side's maglev trains inside links: at = tiles from end a, dir 1 = towards b.
static func trains(w, fid: int) -> Array:
	var out: Array = []
	for id in Rail13.sorted(w.sys_state.rail13.trains):
		var tr: Dictionary = w.sys_state.rail13.trains[id]
		if not Maglev13.is_maglev(tr) or int(tr.owner) != fid or int(tr.lk) < 0 or not w.sys_state.network13.links.has(int(tr.lk)):
			continue
		out.append({"id": int(id), "link": int(tr.lk), "at": float(tr.pos) / 1000.0, "dir": int(tr.dir), "held": String(tr.state) == "held",
			"loads": (tr.cars as Array).map(func(c): return loaded(c)), "cells": (w.sys_state.network13.links[int(tr.lk)].route as Array).duplicate()})
	return out


static func loaded(c: Dictionary) -> bool:
	return (c.goods as Dictionary).values().any(func(n): return int(n) > 0) or not (c.units as Array).is_empty() or not (c.squad as Array).is_empty() \
		or not Maglev13.MagModules13.car_crafts(c).is_empty() or int(Maglev13.Squads13.seats_taken(c)) > 0


## The pieces of a train on its line: [[from, to] in tiles, one a car, [] for one that is still or already in the throat].
static func pieces(at: float, dir: int, cars: int, n: int) -> Array:
	var out: Array = []
	var front := at
	for i in cars:
		var long := NOSE if i == 0 else CAR
		var a := clampf(front - 0.1 * dir, 0.0, n - 1.0)
		var b := clampf(front - (long - 0.1) * dir, 0.0, n - 1.0)
		out.append([a, b] if absf(a - b) > 0.05 else [])
		front -= long * dir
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


func _draw_line13(l: Dictionary, hm: Dictionary, k: float) -> void:
	var pts: Array = NetworkSurface13.smooth(l.cells)
	var n := pts.size()
	if n < 2:
		return
	var bed := PackedVector2Array()
	var beams := PackedVector2Array()
	for i in l.laid:
		var a: Vector2 = pts[i] if i == 0 else ((pts[i - 1] as Vector2) + pts[i]) * 0.5
		var b: Vector2 = pts[i] if i == n - 1 else ((pts[i] as Vector2) + pts[i + 1]) * 0.5
		bed.append(ViewUtil.world_to_screen_h(hm, a))
		bed.append(ViewUtil.world_to_screen_h(hm, b))
		var side := (b - a).normalized().orthogonal() * SIDE * k
		for s in [-1.0, 1.0]:
			beams.append(ViewUtil.world_to_screen_h(hm, a + side * s))
			beams.append(ViewUtil.world_to_screen_h(hm, b + side * s))
	if not bed.is_empty():
		draw_multiline(bed, C_BED, 8.0 * k)
		draw_multiline(beams, C_BEAM, 1.5 * k)
	for i in l.cut:
		var c := ViewUtil.world_to_screen_h(hm, pts[i])
		for s in [-1.0, 1.0]:
			draw_line(c + Vector2(-7, -4 * s) * k, c + Vector2(7, 4 * s) * k, C_CUT, 2.5 * k)
	if int(l.head) >= 0:
		draw_circle(ViewUtil.world_to_screen_h(hm, pts[int(l.head)]), (3.5 + sin(t * 5.0)) * k, C_CREW)


## As the trains of slice 4 look from above, longer: the engine car in the side's colour, a bright bar on a car that carries something, red while the train is held.
func _draw_train(tr: Dictionary, hm: Dictionary, k: float) -> void:
	var pts: Array = NetworkSurface13.smooth(tr.cells)
	if pts.size() < 2 or not _shown.has(int(tr.id)):
		return
	var team: Color = mv.team_color(int(mv.player_fid))
	var rows := pieces(float(_shown[int(tr.id)].at), int(tr.dir), (tr.loads as Array).size(), pts.size())
	for i in rows.size():
		if (rows[i] as Array).is_empty():
			continue
		var line := PackedVector2Array()
		for u in 5:      # round the bends
			line.append(ViewUtil.world_to_screen_h(hm, RailSurface13._along(pts, lerpf(rows[i][0], rows[i][1], u / 4.0))))
		draw_polyline(line, Color(0.05, 0.05, 0.06), 9.0 * k)
		draw_polyline(line, C_CUT if tr.held else team if i == 0 else C_CAR, 6.0 * k)
		if tr.loads[i]:
			draw_line(line[1], line[3], C_LOAD, 3.0 * k)
