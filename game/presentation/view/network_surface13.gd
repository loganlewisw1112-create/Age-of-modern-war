extends Node2D
## G13 LOG-01a: the player's bored links drawn on the surface map (CONTRACTS C13, C11).
## Dug tiles from the end the Leviathan started at while it bores, the whole line once open, a red mark where a link is cut,
## the bore head at the growing end. Reads the world between steps only; draws nothing without a bunker network.

const KEY := "network13"
const C_DUG := Color(0.62, 0.45, 0.24, 0.85)
const C_OPEN := Color(0.89, 0.66, 0.23, 0.9)
const C_LINED := Color(0.72, 0.78, 0.8, 0.95)
const C_CUT := Color(0.95, 0.25, 0.2, 1.0)
const C_HEAD := Color(1.0, 0.9, 0.4, 1.0)
const HALF := 0.3   # half the diamond of one tile, in tiles

var mv
var hud
var _acc := 0.0
var _segs: Array = []   # [{cells, dug, state, lined, head, cut}] for the player's links


static func attach(match_view, the_hud) -> Node:
	if match_view == null:
		return null
	var w = match_view.get("_world")
	if w == null or not w.sys_state.has(KEY):
		return null
	var n: Node2D = (load("res://presentation/view/network_surface13.gd") as GDScript).new()
	n.name = "NetworkSurface13"
	n.mv = match_view
	n.hud = the_hud
	match_view.add_child(n)
	return n


func _ready() -> void:
	z_index = 1
	z_as_relative = false


func _process(delta: float) -> void:
	_acc += delta
	if _acc < 0.2 or mv == null or not mv.visible:
		return
	_acc = 0.0
	if mv.has_method("world_readable") and not mv.world_readable():
		return
	_segs = segments(mv._world, int(mv.player_fid))
	queue_redraw()


## What to draw for one side: [{cells: Array[Vector2i], dug: int, state, lined, head: int, cut: int}].
## `dug` = how many route cells (from `from_end`) are bored; head = index of the growing end (-1 when none); cut = index or -1.
static func segments(w, fid: int) -> Array:
	var out: Array = []
	if w == null or not w.sys_state.has(KEY):
		return out
	var net: Dictionary = w.sys_state[KEY]
	var ids: Array = net.links.keys()
	ids.sort()
	for id in ids:
		var link: Dictionary = net.links[id]
		var pa: Dictionary = net.portals.get(int(link.a), {})
		var ea: Dictionary = w.entities.get(int(pa.get("bunker", -1)), {})
		var pb: Dictionary = net.portals.get(int(link.b), {})
		var eb: Dictionary = w.entities.get(int(pb.get("bunker", -1)), {})
		if not ((not ea.is_empty() and int(ea.owner) == fid) or (not eb.is_empty() and int(eb.owner) == fid)):
			continue
		var cells: Array = link.route
		var n := cells.size()
		var state := String(link.state)
		var rec := {"cells": cells, "dug": n, "state": state, "lined": bool(link.get("lined", false)), "head": -1, "cut": -1, "from_b": false}
		if state == "boring" and link.has("bore"):
			var bore: Dictionary = link.bore
			var from_b := int(bore.from) == int(link.b)
			var done := clampi(int(bore.done), 0, n)
			rec.from_b = from_b
			if bore.has("span"):   # a re-bore: the line is dug except the span, which grows
				rec.dug = n
				rec.head = clampi(done, 0, n - 1)
			else:
				rec.dug = done + 1
				rec.head = clampi(done, 0, n - 1) if not from_b else clampi(n - 1 - done, 0, n - 1)
		if link.has("cut"):
			rec.cut = clampi(int(link.cut.get("at", n / 2)), 0, n - 1)
		out.append(rec)
	return out


## Indexes of the route cells to draw as bored: the first `dug` from the start end (or the last `dug` for a bore from b).
static func dug_indexes(rec: Dictionary) -> Array:
	var n: int = (rec.cells as Array).size()
	var out: Array = []
	for i in mini(int(rec.dug), n):
		out.append(n - 1 - i if bool(rec.from_b) else i)
	return out


func _diamond(c: Vector2i, h: float) -> PackedVector2Array:
	var m := Vector2(c) + Vector2(0.5, 0.5)
	return PackedVector2Array([mv.world_to_screen(m + Vector2(0, -h)), mv.world_to_screen(m + Vector2(h, 0)),
		mv.world_to_screen(m + Vector2(0, h)), mv.world_to_screen(m + Vector2(-h, 0))])


func _draw() -> void:
	if mv == null:
		return
	for rec in _segs:
		var cells: Array = rec.cells
		var col := C_LINED if bool(rec.lined) else (C_OPEN if String(rec.state) in ["open", "blocked"] else C_DUG)
		if String(rec.state) == "collapsed" or String(rec.state) == "severed":
			col = col.darkened(0.4)
		for i in dug_indexes(rec):
			draw_colored_polygon(_diamond(cells[i], HALF), col)
		if int(rec.head) >= 0:
			var hp := _diamond(cells[int(rec.head)], HALF * 1.5)
			draw_colored_polygon(hp, C_HEAD)
		if int(rec.cut) >= 0:
			var m: Vector2 = mv.world_to_screen(Vector2(cells[int(rec.cut)]) + Vector2(0.5, 0.5))
			draw_line(m + Vector2(-9, -9), m + Vector2(9, 9), C_CUT, 4.0)
			draw_line(m + Vector2(-9, 9), m + Vector2(9, -9), C_CUT, 4.0)
