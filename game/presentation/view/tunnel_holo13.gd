extends Node2D
## G13: the tunnel map, a hologram over the battlefield that the player switches on and off (F7 or the Tunnels button). Nothing of the underground is drawn on the map while it is off
## (owner, 2026-12-29: no lines on the ground all the time). On: the map dims, and the player's own bunkers and tunnels glow through it, with what moves in them.
## It is a model of what lies below: the ground turns to dark glass, every bunker hangs under its ring as a stack of lit floors with its lift, and the tunnels run between the floors they
## really leave from. A road tunnel is a glass tube, rails run in a railway tunnel, light races through a maglev tunnel. Red is broken or raided, amber is being built.
## No words but the bunkers' names stand on the map. A small ledger the player can drag anywhere (hud/tunnel_ledger13.gd) says what the mouse is on: a bunker and its floors, a tunnel, a train.
## A click keeps that in the ledger, and its place in the model lit, until the next click.
## The still part is one mesh, built when something changes; tunnel_holo13.gdshader moves the light in it and unfolds it. Reads the world between steps only, and only while it is on.

const Net = preload("res://presentation/view/network_surface13.gd")
const RailSurface13 = preload("res://presentation/view/rail_surface13.gd")
const MaglevLink13 = preload("res://presentation/view/maglev_link13.gd")
const RailView13 = preload("res://presentation/view/rail_view13.gd")
const Rail13 = preload("res://sim/systems/rail13.gd")
const Maglev13 = preload("res://sim/systems/maglev13.gd")
const FindsView13 = preload("res://presentation/view/finds_view13.gd")
const ViewUtil = preload("res://presentation/view/view_util.gd")
const Understrike11 = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const UiKit = preload("res://presentation/ui5/kit/ui_kit.gd")
const NetworkPage13 = preload("res://presentation/hud/network_page13.gd")
const Ledger13 = preload("res://presentation/hud/tunnel_ledger13.gd")
const SHADER = preload("res://presentation/view/tunnel_holo13.gdshader")
const GRID_SHADER = preload("res://presentation/view/tunnel_grid13.gdshader")
const ENTRANCE := "a_understrike_entrance"

const C_ROAD := Color(0.22, 0.78, 1.0)
const C_RAIL := Color(0.30, 1.0, 0.82)
const C_MAGLEV := Color(0.42, 0.56, 1.0)
const C_WORK := Color(1.0, 0.72, 0.25)
const C_BROKEN := Color(1.0, 0.22, 0.20)
const C_IDLE := Color(0.16, 0.40, 0.62)      # a floor without a room, or shut off
const C_WORD := Color(0.72, 0.94, 1.0)
const C_DIM := Color(0.0, 0.02, 0.055, 0.72)
enum {TUBE, RAIL, MAGLEV, PLAN, BREAK, RING, PLATE, WALL, SHAFT, TIE, BORE}   # what the shader draws on a piece: UV.y holds 4 * kind + the place across it (-1..1)
const HALF := 15.0        # pixels from the middle of a tube to where its glow ends
const DISC := Vector2(44.0, 22.0)   # pixels of a bunker's disc for each tile of its size
const HALF_TILE := Vector2(32.0, 16.0)
const GAP := 13.0         # pixels from one floor to the next below it (the shader has the same number)
const DEPTHS := 16.0      # COLOR.a of a corner: its depth in floors * DEPTHS / 255
const RINGS := 12         # bunkers the grid can glow around
const RISE := 0.7         # seconds until the light has run over the map
const EVERY := 0.25       # seconds between two looks at the network while it is on

var mv
var on := false
var glow := 0.0           # 0 off .. 1 on
var _sweep := 0.0         # pixels the light has run from the middle of the picture
var _wait := 0.0
var _t := 0.0
var _tick := -1
var _sig := ""
var _rows := {"links": [], "bunkers": [], "finds": []}
var _movers: Array = []   # [{link, id, cells, spans: [[from, to] tiles], held}] now
var _shown := {}          # mover -> its eased place
var _mesh: MeshInstance2D
var _live: Node2D
var _grid: Node2D
var _words: Node2D
var _ways := {}           # link -> its middle line at its true depth, one point a tile
var _lifts := {}          # bunker -> depth of its lift now, in floors
var _cabs := {}           # bunker -> the eased one
var _age := 0.0           # seconds since it was switched on
var over := {}            # what the mouse is on: {what: "bunker" | "link" | "mover", id, floor: of a bunker, 1 for B1, 0 for none}; {} for nothing
var pick := {}            # and what was clicked last
var ledger: Control
var _facing := -1
var _press := Vector2.INF
var _signs: Node2D


static func attach(match_view, hud) -> Node:
	if match_view == null or match_view.get("_world") == null or not match_view.get("_world").sys_state.has(Net.KEY):
		return null
	var n: Node2D = (load("res://presentation/view/tunnel_holo13.gd") as GDScript).new()
	n.name = "TunnelHolo13"
	n.mv = match_view
	match_view.add_child(n)
	var layer = hud.get("layer") if hud != null else null
	var root = layer.get("root") if layer != null else null
	if root is Control:
		n.ledger = Ledger13.new()
		root.add_child(n.ledger)
	return n


## The one of this match, or null.
static func of(match_view) -> Node:
	return match_view.get_node_or_null("TunnelHolo13") if match_view != null else null


## Is there anything to show: does this side own a bunker with a floor.
static func has_any(w, fid: int) -> bool:
	return w != null and w.sys_state.has(Net.KEY) and SimWorld.Network13.plays(w, fid) and w.buildings_of(fid, ENTRANCE).any(func(e): return not (e.get("understrike_floors", []) as Array).is_empty())


func _init() -> void:
	z_index = 6   # over the units, the fog and the marks, under the panels
	z_as_relative = false
	visible = false
	_signs = Node2D.new()
	_signs.modulate = Color(0.7, 0.95, 1.0)
	_signs.draw.connect(_draw_signs)
	add_child(_signs)
	_grid = Node2D.new()
	_grid.material = ShaderMaterial.new()
	_grid.material.shader = GRID_SHADER
	_grid.draw.connect(func(): _grid.draw_rect(_view(), Color.WHITE))
	add_child(_grid)
	_mesh = MeshInstance2D.new()
	_mesh.material = ShaderMaterial.new()
	_mesh.material.shader = SHADER
	add_child(_mesh)
	_live = Node2D.new()
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_live.material = add
	_live.draw.connect(_draw_live)
	add_child(_live)
	_words = Node2D.new()
	_words.draw.connect(_draw_words)
	add_child(_words)


func _ready() -> void:
	if mv is Object and mv.has_signal("world_events"):
		mv.world_events.connect(_look)


func toggle() -> void:
	on = not on
	if on:
		_wait = 0.0
		_tick = -1
		if glow <= 0.0:
			_sweep = 0.0
			_age = 0.0
			_shown.clear()
			_cabs.clear()
			pick = {}
			var cam = mv.get("camera") if mv != null else null
			for n in [_mesh, _grid]:
				n.material.set_shader_parameter("origin", cam.position if cam is Node2D else Vector2.ZERO)
		_look()
	if ledger != null:
		ledger.open(on)


func _process(delta: float) -> void:
	if not on and glow <= 0.0:
		return
	if mv == null or not mv.visible:
		return
	_t += delta
	_wait -= delta
	_age += delta
	glow = move_toward(glow, 1.0 if on else 0.0, delta / (0.35 if on else 0.25))
	visible = glow > 0.0
	_sweep += delta * _reach() / RISE
	if ViewUtil.view_facing != _facing:      # the camera was turned: all of the model turns with it at once
		_facing = ViewUtil.view_facing
		_wait = 0.0
	_look()
	for m in _movers:
		var s: Dictionary = _shown.get(m.key, {})
		if int(s.get("link", -1)) != int(m.link):
			s = {"link": int(m.link)}
		_shown[m.key] = s
		RailView13._follow(s, "at", float(m.at), _tick, _t, 6.0)
	for id in _lifts:
		_cabs[id] = lerpf(float(_cabs.get(id, _lifts[id])), float(_lifts[id]), 1.0 - exp(-delta * 9.0))
	for n in [_mesh, _grid]:
		n.material.set_shader_parameter("glow", glow)
		n.material.set_shader_parameter("sweep", _sweep)
	_mesh.material.set_shader_parameter("speed", _reach() / RISE)
	_grid.material.set_shader_parameter("px", 1.0 / _zoom())
	if is_inside_tree():
		var mouse := get_global_mouse_position()
		_grid.material.set_shader_parameter("mouse", mouse)
		var now := under(mouse) if ledger == null or not ledger.holds_mouse() else over
		if now != over:
			over = now
			_wait = 0.0      # say it at once
	_signs.modulate.a = glow
	_words.modulate.a = glow
	queue_redraw()
	_grid.queue_redraw()
	_live.queue_redraw()
	_words.queue_redraw()


## A click (not a drag) keeps what is under the mouse in the ledger, or lets it go. The map still gets the click: it selects as always.
func _unhandled_input(event: InputEvent) -> void:
	if not on or not (event is InputEventMouseButton) or event.button_index != MOUSE_BUTTON_LEFT:
		return
	if event.pressed:
		_press = event.position
	elif event.position.distance_to(_press) < 6.0:
		pick = {} if over == pick else over.duplicate()
		_wait = 0.0


## Is a thing still in the network.
func _there(t: Dictionary) -> bool:
	match t.get("what", ""):
		"bunker":
			return (_rows.bunkers as Array).any(func(b): return int(b.id) == int(t.id))
		"link":
			return (_rows.links as Array).any(func(l): return int(l.id) == int(t.id))
		"mover":
			return _movers.any(func(m): return m.key == t.id)
	return false


## What the ledger speaks of: the thing under the mouse, else the one that was clicked.
func target() -> Dictionary:
	return over if not over.is_empty() else pick


## What of the model lies under a point of the map: what moves first, then a bunker and its floor, else the nearest tunnel.
func under(at: Vector2) -> Dictionary:
	var hm := _hm()
	for m in _movers:
		var line: PackedVector2Array = _ways.get(int(m.link), PackedVector2Array())
		if line.size() > 1 and _shown.has(m.key):
			for part in spans(m, float(_shown[m.key].at), line.size()):
				if RailSurface13._along(Array(line), (part[0] + part[1]) * 0.5).distance_to(at) < 20.0 * _k():
					return {"what": "mover", "id": m.key}
	for b in _rows.bunkers:
		var d := at - ViewUtil.world_to_screen_h(hm, b.mid)
		var half := HALF_TILE * float(b.size)
		var n: int = (b.floors as Array).size()
		var edge := half.y * (1.0 - absf(d.x) / half.x)      # the front edge of the ground above
		if absf(d.x) < half.x and d.y > -edge and d.y < edge + n * GAP:
			return {"what": "bunker", "id": int(b.id), "floor": clampi(int((d.y - edge) / GAP) + 1, 1, n) if d.y > edge else 0}
	var best := {}
	var near := 14.0 * _k()
	for l in _rows.links:
		var line: PackedVector2Array = _ways.get(int(l.id), PackedVector2Array())
		for i in line.size() - 1:
			var gap := at.distance_to(Geometry2D.get_closest_point_to_segment(at, line[i], line[i + 1]))
			if gap < near:
				near = gap
				best = {"what": "link", "id": int(l.id)}
	return best


## Pixels of the map from the middle of the picture past its corner.
func _reach() -> float:
	return get_viewport_rect().size.length() / _zoom() * 0.75 if is_inside_tree() else 1000.0


## The part of the map in the window.
func _view() -> Rect2:
	if not is_inside_tree():
		return Rect2()
	var win := get_viewport_rect()
	var back := get_canvas_transform().affine_inverse()
	return Rect2(back * win.position, win.size * back.get_scale()).grow(8.0)


func _zoom() -> float:
	var cam = mv.get("camera") if mv != null else null
	return maxf(snappedf(cam.zoom.x, 0.05), 0.05) if cam != null and cam.get("zoom") != null else 1.0


func _hm() -> Dictionary:
	var cam = mv.get("camera") if mv != null else null
	return cam.height_map() if cam != null and cam.has_method("height_map") else {}


## Lines keep a width that can be read when the map is small.
func _k() -> float:
	return maxf(1.0, 0.8 / _zoom())


# ================================================================ reading
func _look(_events: Array = []) -> void:
	if not on or mv == null or not mv.visible or (mv.has_method("world_readable") and not mv.world_readable()):
		return
	var w = mv.get("_world")
	if w == null:
		return
	var fid := int(mv.player_fid)
	if int(w.tick) != _tick:
		_tick = int(w.tick)
		_movers = movers(w, fid)
		_lifts = lifts(w, fid)
		var live := {}
		for m in _movers:
			live[m.key] = true
		for key in _shown.keys():
			if not live.has(key):
				_shown.erase(key)
	if _wait > 0.0:
		return
	_wait = EVERY
	_rows = read(w, fid)
	if not _there(pick):
		pick = {}
	if ledger != null:
		var t := target()
		ledger.tell(lines(w, fid, _rows, _movers, t), t, over.is_empty() and not pick.is_empty())
	var sig := "%s|%d|%.2f" % [str(_rows), ViewUtil.view_facing, _zoom()]
	if sig != _sig:
		_sig = sig
		var hm := _hm()
		_mesh.mesh = build(_rows, hm, _k())
		_ways.clear()
		for l in _rows.links:
			_ways[int(l.id)] = way(l, hm)
		var spots := PackedVector3Array()
		for b in (_rows.bunkers as Array).slice(0, RINGS):
			var o := ViewUtil.world_to_screen_h(hm, b.mid)
			spots.append(Vector3(o.x, o.y, float(b.size) * DISC.x))
		_grid.material.set_shader_parameter("count", spots.size())
		spots.resize(RINGS)
		_grid.material.set_shader_parameter("spots", spots)
		_signs.queue_redraw()


## Copies of what one side owns: {links: [{id, cells, kinds: one a tile, lined: tiles, state, breaks: tiles, head: the tile being worked or -1, from, to: {id, mid, size, floor: 1 for B1, name} of the own bunker at each end or null}],
## bunkers: [{id, mid, size, name, floors: [{name, look}] from B1 down}], finds}.
static func read(w, fid: int) -> Dictionary:
	var out := {"links": [], "bunkers": [], "finds": FindsView13.surface_rows(w, fid)}
	if w == null or not w.sys_state.has(Net.KEY):
		return out
	for e in w.buildings_of(fid, ENTRANCE):
		if not (e.get("understrike_floors", []) as Array).is_empty():
			out.bunkers.append({"id": int(e.id), "mid": middle(e), "size": int(e.size), "name": Rail13.name_of(w, int(e.id)).to_upper(), "floors": (e.understrike_floors as Array).map(floor_row)})
	var tracks := {}
	if w.sys_state.has("rail13"):
		for l in RailSurface13.lines(w, fid) + (MaglevLink13.lines(w, fid) if Maglev13.on(w) else []):
			tracks[int(l.id)] = l
	for s in Net.segments(w, fid):
		var n: int = (s.cells as Array).size()
		if n < 2:
			continue
		var kinds: Array = []
		kinds.resize(n)
		kinds.fill(PLAN)
		for i in Net.dug_indexes(s):
			kinds[i] = TUBE
		var breaks: Array = [] if int(s.cut) < 0 else [int(s.cut)]
		var head := int(s.head)
		var tk: Dictionary = tracks.get(int(s.id), {})
		if not tk.is_empty():
			var mag: bool = String(w.sys_state.rail13.tracks[int(s.id)].kind) == "maglev"
			for i in tk.laid:
				kinds[i] = MAGLEV if mag else RAIL
			breaks.append_array(tk.cut)
			breaks.append_array((w.sys_state.rail13.tracks[int(s.id)].get("line", {}).get("cut", []) as Array).map(func(i): return clampi(int(i), 0, n - 1)))
			head = maxi(head, int(tk.head))
		var ends: Array = [null, null]
		for q in 2:
			var e: Dictionary = w.entities.get(int(s.ends[q]), {})
			if not e.is_empty() and int(e.owner) == fid:
				ends[q] = {"id": int(e.id), "mid": middle(e), "size": int(e.size), "floor": floor_of(w, int(s.id), q, e, not tk.is_empty()), "name": Rail13.name_of(w, int(e.id))}
		var once := {}
		for i in breaks:
			once[int(i)] = true
		out.links.append({"id": int(s.id), "cells": (s.cells as Array).duplicate(), "kinds": kinds, "lined": Net.lined_indexes(s), "state": String(s.state), "breaks": once.keys(), "head": head, "from": ends[0], "to": ends[1]})
	return out


## A floor as the model shows it. look: "" | idle | work | alarm | rail | maglev.
static func floor_row(floor: Dictionary) -> Dictionary:
	var room: Dictionary = floor.get("room", {})
	var type := String(room.get("type", ""))
	var name := "Empty floor" if type == "" else String(Understrike11.room_def(type).get("name", type.capitalize()))
	var look := "idle" if type == "" else "maglev" if type.begins_with("maglev") else "rail" if type in ["station", "hub"] else ""
	if floor.has("raid") or floor.has("occupied_by"):
		return {"name": name, "look": "alarm"}
	if int(floor.get("repair_ticks", 0)) > 0 or int(room.get("remaining_ticks", 0)) > 0:
		return {"name": name, "look": "work"}
	return {"name": name, "look": "idle" if not bool(room.get("enabled", true)) else look}


## The floor a tunnel leaves a bunker from, 1 for B1: that of its station once rails lie in it, else that of its gate.
static func floor_of(w, link: int, end: int, e: Dictionary, tracked := false) -> int:
	var net: Dictionary = w.sys_state[Net.KEY]
	var id := int(net.portals.get(int(net.links[link]["b" if end == 1 else "a"]), {}).get("floor_id", -1))
	if tracked:
		var rail: Dictionary = w.sys_state.rail13
		var stop: Dictionary = Maglev13.terminal(w, int(e.id)) if String(rail.tracks[link].kind) == "maglev" else rail.stations.get(int(e.id), rail.hubs.get(int(e.id), {}))
		if Floor11.floor_index(e, int(stop.get("floor_id", -1))) >= 0:
			id = int(stop.floor_id)
	return maxi(1, Floor11.floor_index(e, id) + 1)


## Where the main lift of each bunker is now: {bunker: depth in floors, 0 at the surface}.
static func lifts(w, fid: int) -> Dictionary:
	var out := {}
	if w == null or not w.sys_state.has(Net.KEY):
		return out
	for e in w.buildings_of(fid, ENTRANCE):
		if (e.get("understrike_floors", []) as Array).is_empty():
			continue
		var lift: Dictionary = e.get("understrike_lift", {})
		var f := 0.0
		if not lift.is_empty():
			var p := clampf(float(lift.get("ticks", 0)) / float(lift.get("travel", Understrike11.TRAVEL_TICKS)), 0.0, 1.0)
			if bool(lift.get("up", false)):
				f = 1.0 if lift.phase == "opening" else (p if lift.phase == "travelling" else 0.0)
			else:
				f = (1.0 - p) if lift.phase == "travelling" else (1.0 if lift.phase == "closing" else 0.0)
			f *= float(Floor11.floor_index(e, int(lift.get("floor_id", -1))) + 1)
		out[int(e.id)] = f
	return out


static func middle(e: Dictionary) -> Vector2:
	return Vector2(e.cell) + Vector2(int(e.size), int(e.size)) * 0.5


## What moves in the side's tunnels: [{key, link, at: tiles from end a, dir, cars: 0 for a vehicle, loaded: how many of them, held}].
static func movers(w, fid: int) -> Array:
	var out: Array = []
	if w == null or not w.sys_state.has(Net.KEY):
		return out
	for s in Net.segments(w, fid):
		var n: int = (s.cells as Array).size()
		for r in s.riders:
			out.append({"key": "v%d" % int(r.id), "link": int(s.id), "at": float(r.at) / 1000.0 * float(n - 1), "dir": 1 if r.toward_b else -1, "cars": 0, "loaded": int(r.loaded), "held": r.held})
	if w.sys_state.has("rail13"):
		for t in RailSurface13.trains(w, fid):
			out.append({"key": "t%d" % int(t.id), "link": int(t.link), "at": t.at, "dir": t.dir, "cars": (t.cars as Array).size(), "loaded": (t.cars as Array).filter(func(c): return String(c).ends_with("+")).size(), "held": t.held})
		if Maglev13.on(w):
			for t in MaglevLink13.trains(w, fid):
				out.append({"key": "t%d" % int(t.id), "link": int(t.link), "at": t.at, "dir": t.dir, "cars": (t.loads as Array).size(), "loaded": (t.loads as Array).count(true), "held": t.held, "mag": true})
	return out


# ================================================================ the still part
class Pieces:
	var at := PackedVector2Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()

	## deep: how many floors below the ground each corner lies; the shader lowers it.
	func quad(p: Array, u: Array, v: Array, kind: int, c: Color, deep := [0.0, 0.0, 0.0, 0.0]) -> void:
		var b := at.size()
		for i in 4:
			at.append(p[i])
			uv.append(Vector2(u[i], kind * 4.0 + float(v[i])))
			col.append(Color(c, clampf(float(deep[i]) * DEPTHS / 255.0, 0.0, 1.0)))
		idx.append_array([b, b + 1, b + 2, b, b + 2, b + 3])


## One mesh of glowing pieces for all tunnels and bunkers, null when there is nothing.
static func build(rows: Dictionary, hm: Dictionary, k: float) -> ArrayMesh:
	var g := Pieces.new()
	for l in rows.links:
		_link(g, l, hm, k)
	for b in rows.bunkers:
		_stack(g, b, ViewUtil.world_to_screen_h(hm, b.mid), k)
	if g.at.is_empty():
		return null
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = g.at
	a[Mesh.ARRAY_TEX_UV] = g.uv
	a[Mesh.ARRAY_COLOR] = g.col
	a[Mesh.ARRAY_INDEX] = g.idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	var box := m.get_aabb()      # the shader lowers the corners: without this the engine drops the model when only its deep part is in the window
	box.size += Vector3(0.0, 256.0 / DEPTHS * GAP, 1.0)
	m.custom_aabb = box
	return m


## Depth in floors of the floor plate, and of the middle of the room above it, on floor 1, 2, ...
static func plate_at(floor: int) -> float:
	return float(floor) - 0.1


static func room_at(floor: int) -> float:
	return float(floor) - 0.4


static func look_colour(look: String) -> Color:
	return {"idle": C_IDLE, "work": C_WORK, "alarm": C_BROKEN, "rail": C_RAIL, "maglev": C_MAGLEV}.get(look, C_ROAD)


## A bunker: its ring on the ground, its floors below it one by one, the shaft through them.
static func _stack(g: Pieces, b: Dictionary, o: Vector2, k: float) -> void:
	var r: Vector2 = DISC * float(b.size)
	var h: Vector2 = HALF_TILE * float(b.size)
	var n: int = (b.floors as Array).size()
	var box := [-1.0, 1.0, 1.0, -1.0]
	var tall := [-1.0, -1.0, 1.0, 1.0]
	var low := plate_at(n)
	for x in [-h.x, h.x, 0.0]:      # the edges of the block of earth it stands in
		var q := o + Vector2(x, h.y if x == 0.0 else 0.0)
		g.quad([q + Vector2(-2, 0) * k, q + Vector2(2, 0) * k, q + Vector2(2, 0) * k, q + Vector2(-2, 0) * k], box, tall, TIE, C_ROAD, [0.0, 0.0, low, low])
	for i in range(n - 1, -1, -1):
		var c := look_colour(b.floors[i].look)
		var d := plate_at(i + 1)
		var up := d - 0.62
		var w := o + Vector2(-h.x, 0)
		var s := o + Vector2(0, h.y)
		var e := o + Vector2(h.x, 0)
		g.quad([o + Vector2(0, -h.y), e, s, w], box, tall, PLATE, c, [d, d, d, d])
		g.quad([w, s, s, w], [0.0, float(b.size), float(b.size), 0.0], tall, WALL, c, [up, up, d, d])
		g.quad([s, e, e, s], [float(b.size), 2.0 * b.size, 2.0 * b.size, float(b.size)], tall, WALL, c, [up, up, d, d])
		if b.floors[i].look == "alarm":
			_spot(g, o, 34.0 * k, C_BROKEN, BREAK, d)
	g.quad([o + Vector2(-9, 0), o + Vector2(9, 0), o + Vector2(9, 0), o + Vector2(-9, 0)], box, tall, SHAFT, C_ROAD, [0.0, 0.0, low, low])
	g.quad([o + Vector2(-r.x, -r.y), o + Vector2(r.x, -r.y), o + Vector2(r.x, r.y), o + Vector2(-r.x, r.y)], box, tall, RING, C_ROAD)


## The middle line of a route on the drawn ground, one point a tile. Smoothed on the screen once more: hills must not bend a line that runs under them.
static func points(cells: Array, hm: Dictionary) -> Array:
	var pts: Array = Net.smooth(cells).map(func(c): return ViewUtil.world_to_screen_h(hm, c))
	for i in 2:
		pts = Net._avg(pts, 6)
	return pts


## How deep a tunnel lies at one of its tiles: it leaves each bunker level, from its own floor, and slopes between them.
static func deep(l: Dictionary, tile: float) -> float:
	var a: Variant = l.get("from")
	var b: Variant = l.get("to")
	var da := room_at(int((a if a != null else b).floor)) if a != null or b != null else room_at(1)
	var db := room_at(int(b.floor)) if b != null else da
	return lerpf(da, db, smoothstep(0.1, 0.9, tile / maxf(1.0, (l.cells as Array).size() - 1.0)))


## The middle line at its depth, one point a tile.
static func way(l: Dictionary, hm: Dictionary) -> PackedVector2Array:
	var pts := points(l.cells, hm)
	for i in pts.size():
		pts[i] += Vector2(0, deep(l, i) * GAP)
	return PackedVector2Array(pts)


## The middle line of a link on the ground, from the wall of one bunker to the wall of the other: [points, the tile each one belongs to].
static func path(l: Dictionary, hm: Dictionary) -> Array:
	var pts := points(l.cells, hm)
	var tile: Array = range(pts.size())
	_trim(pts, tile, l.get("from"), hm)
	pts.reverse()
	tile.reverse()
	_trim(pts, tile, l.get("to"), hm)
	pts.reverse()
	tile.reverse()
	return [PackedVector2Array(pts), tile]


## 1 on the outline of a bunker's ground, less inside it.
static func wall(d: Vector2, size: float) -> float:
	return absf(d.x) / (HALF_TILE.x * size) + absf(d.y) / (HALF_TILE.y * size)


## Takes off what lies inside the bunker at the front end.
static func _trim(pts: Array, tile: Array, end: Variant, hm: Dictionary) -> void:
	if end == null:
		return
	var o := ViewUtil.world_to_screen_h(hm, end.mid)
	var size := float(end.size)
	if wall(pts[0] - o, size) >= 1.0:
		return
	while pts.size() > 2 and wall(pts[1] - o, size) < 1.0:
		pts.pop_front()
		tile.pop_front()
	var a := 0.0
	var b := 1.0
	for i in 8:      # the place on the first piece where it crosses the wall
		var m := (a + b) * 0.5
		if wall(pts[0].lerp(pts[1], m) - o, size) < 1.0:
			a = m
		else:
			b = m
	pts[0] = pts[0].lerp(pts[1], a)


static func colour(kind: int, state: String) -> Color:
	if state in ["collapsed", "severed"]:
		return C_BROKEN
	return C_MAGLEV if kind == MAGLEV else C_RAIL if kind == RAIL else C_WORK if state == "boring" else C_ROAD


static func _link(g: Pieces, l: Dictionary, hm: Dictionary, k: float) -> void:
	var got := path(l, hm)
	var pts: PackedVector2Array = got[0]
	var n := pts.size()
	var low: Array = []
	var side: Array = []
	for i in n:
		low.append(deep(l, float(got[1][i])))
	for i in n:      # across the line as it is seen, slope and all
		var d := pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)] + Vector2(0, (low[mini(i + 1, n - 1)] - low[maxi(i - 1, 0)]) * GAP)
		side.append(d.normalized().orthogonal() * HALF * k if d.length() > 0.01 else Vector2(0, HALF * k))
	var u := fposmod(int(l.id) * 137.0, 720.0)      # the lights of two tunnels do not beat together
	for i in n - 1:
		var long := pts[i].distance_to(pts[i + 1]) / k
		var a := int(got[1][i])
		var b := int(got[1][i + 1])
		var kind := PLAN if PLAN in [l.kinds[a], l.kinds[b]] else mini(l.kinds[a], l.kinds[b])   # rails begin where both tiles have them
		var c := colour(kind, l.state)
		if (l.breaks as Array).any(func(q): return absi(int(q) - a) <= 1):
			c = C_BROKEN
		g.quad([pts[i] - side[i], pts[i] + side[i], pts[i + 1] + side[i + 1], pts[i + 1] - side[i + 1]], [u, u, u + long, u + long], [-1.0, 1.0, 1.0, -1.0], kind, c if l.lined.has(a) else c * 0.7,   # bare rock is paler than a lined tunnel
				[low[i], low[i], low[i + 1], low[i + 1]])
		if a % 8 == 4 and kind != PLAN:      # a thread up to the ground above it: how deep it lies
			var q := pts[i]
			g.quad([q + Vector2(-1.5, 0) * k, q + Vector2(1.5, 0) * k, q + Vector2(1.5, 0) * k, q + Vector2(-1.5, 0) * k], [-1.0, 1.0, 1.0, -1.0], [-1.0, -1.0, 1.0, 1.0], TIE, c * 0.8, [0.0, 0.0, low[i], low[i]])
		u += long
	for b in l.breaks:
		var i := _near(got[1], int(b))
		_spot(g, pts[i], 30.0 * k, C_BROKEN, BREAK, low[i])
	if int(l.head) >= 0:
		var i := _near(got[1], int(l.head))
		_spot(g, pts[i], 26.0 * k, C_WORK, BORE, low[i])


## The point of a tile, or the end of the line when the tile lies inside a ring.
static func _near(tile: Array, i: int) -> int:
	return clampi(i - int(tile[0]), 0, tile.size() - 1)


static func _spot(g: Pieces, o: Vector2, r: float, c: Color, kind: int, d: float) -> void:
	g.quad([o + Vector2(-r, -r * 0.5), o + Vector2(r, -r * 0.5), o + Vector2(r, r * 0.5), o + Vector2(-r, r * 0.5)], [-1.0, 1.0, 1.0, -1.0], [-1.0, -1.0, 1.0, 1.0], kind, c, [d, d, d, d])


# ================================================================ drawn each frame
func _draw() -> void:
	draw_rect(_view(), Color(C_DIM, C_DIM.a * glow))


func _draw_signs() -> void:
	if (_rows.finds as Array).is_empty():
		return
	var hm := _hm()
	FindsView13.draw_signs(_signs, _rows.finds, func(cell: Vector2i): return ViewUtil.world_to_screen_h(hm, Vector2(cell) + Vector2(0.5, 0.5)), 0.0)


func _draw_live() -> void:
	var hm := _hm()
	var k := _k()
	var up := clampf((_age - RISE - 0.2) * 3.0, 0.0, 1.0) * glow      # what moves comes last, when the model stands
	if up <= 0.0:
		return
	for t in [pick, over] if over != pick else [over]:
		_draw_light(t, hm, k, up * (0.75 + 0.25 * sin(_t * 5.0)))
	for m in _movers:
		var pts: Array = Array(_ways.get(int(m.link), PackedVector2Array()))
		if not _shown.has(m.key) or pts.size() < 2:
			continue
		var at := float(_shown[m.key].at)
		var c := C_BROKEN if m.held else Color(0.75, 0.95, 1.0)
		var lit := spans(m, at, pts.size())
		if lit.is_empty():
			continue
		if not m.held:      # the light it draws behind it
			var tail := PackedVector2Array()
			var fade := PackedColorArray()
			var last: float = lit.back()[1] if float(m.dir) > 0.0 == (lit.back()[1] < lit.back()[0]) else lit.back()[0]
			for q in 9:
				tail.append(RailSurface13._along(pts, clampf(last - float(m.dir) * q * 0.8, 0.0, pts.size() - 1.0)))
				fade.append(Color(c, 0.5 * up * pow(1.0 - q / 8.0, 2.0)))
			_live.draw_polyline_colors(tail, fade, 6.0 * k, true)
		for s in lit:
			var line := PackedVector2Array()
			for q in 5:   # round the bends
				line.append(RailSurface13._along(pts, lerpf(s[0], s[1], q / 4.0)))
			for layer in [[16.0, 0.10], [9.0, 0.26], [4.0, 0.95]]:
				_live.draw_polyline(line, Color(c, layer[1] * up), layer[0] * k, true)
	for b in _rows.bunkers:      # the cab of the main lift
		var o := ViewUtil.world_to_screen_h(hm, b.mid) + Vector2(0, float(_cabs.get(int(b.id), 0.0)) * GAP)
		for layer in [[15.0, 9.0, 0.16], [9.0, 5.0, 0.85]]:
			_live.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -layer[1]), o + Vector2(layer[0], 0), o + Vector2(0, layer[1]), o + Vector2(-layer[0], 0)]), Color(C_WORD, layer[2] * up))


## The place in the model of what the ledger speaks of.
func _draw_light(t: Dictionary, hm: Dictionary, k: float, a: float) -> void:
	if t.get("what") == "link" and _ways.has(t.id):
		_live.draw_polyline(_ways[t.id], Color(C_WORD, 0.24 * a), 17.0 * k, true)
	for b in _rows.bunkers:
		if t.get("what") != "bunker" or int(b.id) != int(t.id):
			continue
		var h: Vector2 = HALF_TILE * float(b.size)
		var o := ViewUtil.world_to_screen_h(hm, b.mid)
		var n: int = (b.floors as Array).size()
		var from := 0.0 if int(t.floor) == 0 else plate_at(int(t.floor)) - 0.7
		var to := plate_at(n) if int(t.floor) == 0 else plate_at(int(t.floor))
		var box := PackedVector2Array([o + Vector2(-h.x, from * GAP), o + Vector2(0, h.y + from * GAP), o + Vector2(h.x, from * GAP), o + Vector2(h.x, to * GAP), o + Vector2(0, h.y + to * GAP), o + Vector2(-h.x, to * GAP)])
		_live.draw_colored_polygon(box, Color(C_WORD, (0.05 if int(t.floor) == 0 else 0.42) * a))
		box.append(box[0])
		_live.draw_polyline(box, Color(C_WORD, 0.8 * a), 1.5 * k, true)


func _draw_words() -> void:
	var hm := _hm()
	var z := _zoom()
	var font := UiKit.font(true)
	var size := int(round(clampf(get_viewport_rect().size.y / 1080.0, 0.75, 2.0) * 14.0 / z))
	for b in _rows.bunkers:
		var word := String(b.name)
		var o := ViewUtil.world_to_screen_h(hm, b.mid) + Vector2(-font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * 0.5, -float(b.size) * DISC.y - size * 0.5)
		_words.draw_string_outline(font, o, word, HORIZONTAL_ALIGNMENT_LEFT, -1, size, int(ceil(5.0 / z)), Color(0.0, 0.03, 0.08, 0.85))
		_words.draw_string(font, o, word, HORIZONTAL_ALIGNMENT_LEFT, -1, size, C_WORD)


static func _main_kind(l: Dictionary) -> int:
	return MAGLEV if MAGLEV in l.kinds else RAIL if RAIL in l.kinds else TUBE


# ================================================================ what the ledger says
static func _line(t: String, r := "", c: Color = C_WORD, kind := "", lit := false) -> Dictionary:
	return {"t": t, "r": r, "c": c, "kind": kind, "lit": lit}


static func _many(n: int, one: String) -> String:
	return "%d %s%s" % [n, one, "" if n == 1 else "s"]


## The ledger's lines for one target ({} = the whole network): [{t: words, r: words at the right, c: colour, kind: "title" | "key" | "note" | "", lit}].
static func lines(w, fid: int, rows: Dictionary, moving: Array, t: Dictionary) -> Array:
	match t.get("what", ""):
		"bunker":
			for b in rows.bunkers:
				if int(b.id) == int(t.id):
					return _of_bunker(w, rows, b, int(t.floor))
		"link":
			for l in rows.links:
				if int(l.id) == int(t.id):
					return _of_link(l, moving)
		"mover":
			for m in moving:
				if m.key == t.id:
					return _of_mover(w, fid, rows, m)
	return _of_all(rows, moving)


static func _of_all(rows: Dictionary, moving: Array) -> Array:
	var out: Array = [_line("Underground", "", C_WORD, "title"), _line("Bunkers", str((rows.bunkers as Array).size()))]
	var count := {}
	for l in rows.links:
		var c := colour(_main_kind(l), l.state)
		if not (l.breaks as Array).is_empty():
			c = C_BROKEN
		count[c] = int(count.get(c, 0)) + 1
	for p in [[C_ROAD, "Road tunnels"], [C_RAIL, "Rail tunnels"], [C_MAGLEV, "Maglev tunnels"], [C_WORK, "Being dug"], [C_BROKEN, "Broken"]]:
		if count.has(p[0]):
			out.append(_line(p[1], str(count[p[0]]), p[0], "key"))
	var raided := 0
	for b in rows.bunkers:
		raided += (b.floors as Array).filter(func(f): return f.look == "alarm").size()
	if raided > 0:
		out.append(_line("Floors under attack", str(raided), C_BROKEN))
	out.append(_line("On the move", str(moving.size())))
	out.append(_line("Point at anything. Click to keep it.", "", C_IDLE.lightened(0.35), "note"))
	return out


static func _of_bunker(w, rows: Dictionary, b: Dictionary, floor: int) -> Array:
	var out: Array = [_line(String(b.name).capitalize(), _many((b.floors as Array).size(), "floor"), C_WORD, "title")]
	var e: Dictionary = w.entities.get(int(b.id), {})
	var floors: Array = e.get("understrike_floors", [])
	for i in (b.floors as Array).size():
		var f: Dictionary = b.floors[i]
		var right: String = {"alarm": "ENEMY", "work": "in work"}.get(f.look, "")
		if right == "" and i < floors.size():
			var men := Understrike11.infantry_on_floor(e, int(floors[i].id)).size()
			var cars: int = (floors[i].get("vehicles", []) as Array).size()
			right = ", ".join([[cars, "vehicle"], [men, "soldier"]].filter(func(p): return p[0] > 0).map(func(p): return _many(p[0], p[1])))
		out.append(_line("B%d  %s" % [i + 1, f.name], right, look_colour(f.look), "", floor == i + 1))
	var to: Array = []
	for l in rows.links:
		for q in [["from", "to"], ["to", "from"]]:
			if l[q[0]] != null and int(l[q[0]].id) == int(b.id) and l[q[1]] != null:
				to.append(String(l[q[1]].name).trim_prefix("Bunker "))
	if not to.is_empty():
		out.append(_line("Tunnels to", ", ".join(to), C_WORD, "note"))
	return out


static func _of_link(l: Dictionary, moving: Array) -> Array:
	var kind := _main_kind(l)
	var out: Array = [_line({MAGLEV: "Maglev tunnel", RAIL: "Rail tunnel"}.get(kind, "Road tunnel"), "", colour(kind, "open"), "title")]
	if l.from != null and l.to != null:
		out.append(_line("%s to %s" % [l.from.name, l.to.name]))
	var n: int = (l.kinds as Array).size()
	if l.state in ["collapsed", "severed"]:
		out.append(_line("State", "collapsed", C_BROKEN))
	elif not (l.breaks as Array).is_empty():
		out.append(_line("State", "being reopened" if l.state == "boring" else "cut", C_WORK if l.state == "boring" else C_BROKEN))
	elif l.state == "boring":
		out.append(_line("State", "dug %d %%" % int(100.0 * (l.kinds as Array).filter(func(q): return q != PLAN).size() / maxf(1.0, n)), C_WORK))
	elif int(l.head) >= 0:
		out.append(_line("State", "track being laid", C_WORK))
	else:
		out.append(_line("State", "open"))
	out.append(_line("Walls", "lined" if (l.lined as Array).size() >= n else "bare rock" if (l.lined as Array).is_empty() else "lined %d %%" % int(100.0 * (l.lined as Array).size() / n)))
	out.append(_line("Length", _many(n, "tile")))
	out.append(_line("Inside now", str(moving.filter(func(m): return int(m.link) == int(l.id)).size())))
	return out


static func _of_mover(w, fid: int, rows: Dictionary, m: Dictionary) -> Array:
	var name: String = NetworkPage13._trip_unit_name(w, fid, int(String(m.key).substr(1))) if int(m.cars) == 0 else "Maglev train" if m.get("mag", false) else "Train"
	var out: Array = [_line(name, "", C_WORD, "title")]
	for l in rows.links:
		if int(l.id) == int(m.link):
			var end: Variant = l.to if int(m.dir) > 0 else l.from
			if end != null:
				out.append(_line("Next stop", String(end.name)))
	if int(m.cars) > 0:
		out.append(_line("Cars", "%d, %d loaded" % [m.cars, m.loaded]))
	elif int(m.loaded) > 0:
		out.append(_line("Load", "yes"))
	out.append(_line("State", "waiting" if m.held else "moving", C_BROKEN if m.held else C_WORD))
	return out


## The lit pieces of a mover in tiles along its tunnel: one a car that is out in the open line, one short piece for a vehicle.
static func spans(m: Dictionary, at: float, n: int) -> Array:
	if int(m.cars) == 0:
		return [[clampf(at - 0.35, 0.0, n - 1.0), clampf(at + 0.35, 0.0, n - 1.0)]]
	if m.get("mag", false):
		return MaglevLink13.pieces(at, int(m.dir), int(m.cars), n).filter(func(p): return not (p as Array).is_empty())
	var out: Array = []
	for i in int(m.cars):
		var front := clampf(at - float(m.dir) * 3.5 * i, 0.0, n - 1.0)
		var back := clampf(at - float(m.dir) * (3.5 * i + 3.2), 0.0, n - 1.0)
		if absf(front - back) > 0.05:
			out.append([front, back])
	return out
