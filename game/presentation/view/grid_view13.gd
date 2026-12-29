extends Node2D
## G13 slice 9, the shared grid on the surface map (job V2). main.gd calls attach once a match. Along a maglev line the power line of its owner: carrying (the arrows run the way the power
## goes), whole, cooling down, cut at the tile where it is cut, with the crew's mark while one mends it; at the bunker what its substation does: gives, takes, short, tripped, wrecked. Pictures:
## the approved small signs of grid_art13. The numbers come from Grid13.page, for the viewer's side only. Reads the world between steps only.

const Rail13 = preload("res://sim/systems/rail13.gd")
const Maglev13 = preload("res://sim/systems/maglev13.gd")
const Grid13 = preload("res://sim/systems/grid13.gd")
const ViewUtil = preload("res://presentation/view/view_util.gd")
const NetworkSurface13 = preload("res://presentation/view/network_surface13.gd")
const RailSurface13 = preload("res://presentation/view/rail_surface13.gd")
const GridArt13 = preload("res://presentation/art/grid_art13.gd")
const ArtCatalog = preload("res://presentation/art/art_catalog.gd")
const ROOT := "res://assets/art/g13_grid/icons/"
const STRIP := 16.0              # pixels of one piece of a line's sign
const OFF := 0.32                # tiles beside the middle of the track
const DARK := Color(0.45, 0.47, 0.5)

var mv
var t := 0.0
var _tick := -1
var _rows := {"lines": [], "subs": []}


static func attach(match_view, _hud) -> Node:
	if match_view == null or match_view.get("_world") == null or not Maglev13.on(match_view.get("_world")) or not Grid13.on(match_view.get("_world")):
		return null
	var n: Node2D = (load("res://presentation/view/grid_view13.gd") as GDScript).new()
	n.name = "GridView13"
	n.mv = match_view
	match_view.add_child(n)
	return n


func _ready() -> void:
	z_index = 0
	z_as_relative = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if mv is Object and mv.has_signal("world_events"):
		mv.world_events.connect(_look)
	if mv != null and mv.get("baseprops_layer") != null and mv.baseprops_layer.get_parent() == mv:
		mv.move_child(self, mv.baseprops_layer.get_index())


func _look(_events: Array = []) -> void:
	var w = mv.get("_world") if mv != null and mv.visible else null
	if w != null and (not mv.has_method("world_readable") or mv.world_readable()) and int(w.tick) != _tick and (_tick < 0 or int(w.tick) / 5 != _tick / 5 or int(w.tick) < _tick):
		_tick = int(w.tick)      # four times a second is enough: the grid settles once a second
		_rows = read(w, int(mv.player_fid))


func _process(delta: float) -> void:
	if mv == null or not mv.visible:
		return
	t += delta
	_look()
	queue_redraw()


## Copies for one side: {lines: [{id, cells, look: carry|whole|cooling|dead, to_b, laid: tiles from the end it began at, from_a, cuts, crew: tile a crew works at or -1}], subs: [{bunker, cell, size, mark}]}.
static func read(w, fid: int) -> Dictionary:
	var out := {"lines": [], "subs": []}
	var page: Dictionary = Grid13.page(w, fid)
	if page.is_empty():
		return out
	for r in page.lines:
		var tk: Dictionary = w.sys_state.rail13.tracks.get(int(r.link_id), {})
		var link: Dictionary = w.sys_state.network13.links.get(int(r.link_id), {})
		if tk.is_empty() or link.is_empty() or int(tk.owner) != fid or not tk.has("line"):
			continue
		var L: Dictionary = tk.line
		var n: int = (link.route as Array).size()
		var cuts: Array = (L.cut as Array).map(func(i): return clampi(int(i), 0, n - 1))
		out.lines.append({"id": int(r.link_id), "cells": (link.route as Array).duplicate(), "look": line_look(r), "to_b": int(r.to) == int(tk.b), "laid": int(L.done) + (1 if int(L.done) >= int(tk.length) else 0),
			"from_a": int(tk.get("start", tk.from)) == int(tk.a), "cuts": cuts, "crew": int(cuts[0]) if not cuts.is_empty() and int(L.get("work", 0)) > 0 else -1})
	for b in page.bunkers:
		var e: Dictionary = w.entities.get(int(b.bunker), {})
		if e.is_empty() or int(e.owner) != fid:
			continue
		var T: Dictionary = Maglev13.terminal(w, int(b.bunker))
		var mark := "" if T.is_empty() else sub_mark(b, T.sub, int(w.tick))
		if mark != "":
			out.subs.append({"bunker": int(b.bunker), "cell": e.cell, "size": int(e.size), "mark": mark})
	return out


## A line's sign: what Grid13 says of it, nothing guessed.
static func line_look(r: Dictionary) -> String:
	match String(r.state):
		"live":
			return "carry" if int(r.flow) > 0 else "whole"
		"cooling":
			return "cooling"
	return "dead"


## A bunker's sign: wrecked and tripped come before what it gives or takes.
static func sub_mark(b: Dictionary, sub: Dictionary, tick: int) -> String:
	if int(sub.get("hp", 0)) <= 0 or sub.has("wreck"):
		return "mark_cut"
	if int(sub.get("trip_until", 0)) > tick:
		return "mark_tripped"
	return "mark_short" if int(b.short) > 0 else "mark_shares" if int(b.out) > 0 else "mark_takes" if int(b["in"]) > 0 else ""


func _draw() -> void:
	if mv == null:
		return
	var cam = mv.get("camera")
	var zoom: float = snappedf(cam.zoom.x, 0.05) if cam != null and cam.get("zoom") != null else 1.0
	var hm: Dictionary = cam.height_map() if cam != null and cam.has_method("height_map") else {}
	var k := maxf(1.0, 0.8 / maxf(zoom, 0.05))
	for l in _rows.lines:
		_draw_line13(l, hm, k)
	for s in _rows.subs:
		var at: Vector2 = ViewUtil.world_to_screen_h(hm, Vector2(s.cell) + Vector2(s.size, 0))
		_icon(s.mark, 0, at + Vector2(0, -10) * k, k)


func _icon(name: String, frame: int, at: Vector2, k: float, turn := 0.0, tint := Color.WHITE) -> void:
	var tex: Texture2D = ArtCatalog._texture(ROOT + name + ".png")
	if tex == null:
		return
	var size := Vector2(tex.get_width() / (4.0 if name == "map_carry" or name == "line_carry" else 1.0), tex.get_height())
	draw_set_transform(at, turn, Vector2(k, k))
	draw_texture_rect_region(tex, Rect2(-(size * 0.5).floor(), size), Rect2(size.x * frame, 0, size.x, size.y), tint)
	draw_set_transform(Vector2.ZERO)


func _draw_line13(l: Dictionary, hm: Dictionary, k: float) -> void:
	var pts: Array = NetworkSurface13.smooth(l.cells)
	var n := pts.size()
	if n < 2:
		return
	var path := PackedVector2Array()
	for i in n:
		var way: Vector2 = ((pts[mini(i + 1, n - 1)] as Vector2) - pts[maxi(i - 1, 0)]).normalized()
		path.append(ViewUtil.world_to_screen_h(hm, (pts[i] as Vector2) + way.orthogonal() * OFF * k))
	if not l.to_b:
		path.reverse()      # its signs run the way the power goes
	var cuts: Array = (l.cuts as Array).map(func(i): return i if l.to_b else n - 1 - i)
	for q in strips(path, STRIP * k):
		var tile := int(round(q[2]))
		var own: int = tile if l.to_b else n - 1 - tile
		if (own if l.from_a else n - 1 - own) >= int(l.laid):
			continue
		if cuts.has(tile):
			_icon("map_cut", 0, q[0], k, q[1])
		elif l.look == "carry":
			_icon("map_carry", int(t * 12.0 / 3.0) % 4, q[0], k, q[1])
		elif l.look == "cooling":
			_icon("map_cooling", 0, q[0], k, q[1])
		else:
			_icon("map_whole", 0, q[0], k, q[1], DARK if l.look == "dead" else Color.WHITE)
	for i in cuts:
		_icon("mark_cut", 0, path[i] + Vector2(0, -12) * k, k)
	if int(l.crew) >= 0:
		_icon("line_repair", 0, path[int(l.crew) if l.to_b else n - 1 - int(l.crew)] + Vector2(0, -26) * k, k)


## Pieces of a line of this length laid end to end: [[middle, angle, tile], ...].
static func strips(path: PackedVector2Array, long: float) -> Array:
	var out: Array = []
	var at := long * 0.5
	var gone := 0.0
	for i in range(1, path.size()):
		var d := path[i - 1].distance_to(path[i])
		while d > 0.0 and at <= gone + d:
			var u := (at - gone) / d
			out.append([path[i - 1].lerp(path[i], u), (path[i] - path[i - 1]).angle(), float(i - 1) + u])
			at += long
		gone += d
	return out
