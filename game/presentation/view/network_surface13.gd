extends Node2D
## G13 LOG-01a: the player's bored links drawn on the surface map (CONTRACTS C13, C11).
## Dug tiles from the end the Leviathan started at while it bores, the whole line once open, a red mark where a link is cut,
## the bore head at the growing end. Reads the world between steps only; draws nothing without a bunker network.

const KEY := "network13"
const ViewUtil = preload("res://presentation/view/view_util.gd")
const FindsView13 = preload("res://presentation/view/finds_view13.gd")   # slice 6
## Two looks were drawn and compared (RUN/evidence/s1/wp3d-look1/2-*.png): 1 = trench (light lip, dark body), 2 = tube (shaded cylinder).
static var look := 1
const C_CUT := Color(0.95, 0.25, 0.2, 1.0)
const C_HEAD := Color(1.0, 0.86, 0.3, 1.0)
const C_ROCK := Color(0.52, 0.49, 0.45, 1.0)
const C_CARRIER := Color(0.35, 0.85, 1.0, 1.0)   # B-146: a vehicle riding the link (the carrier's own cyan, red while it is held at a cut)
const HW := 0.15   # half the width of the route ribbon, in tiles

var mv
var hud
var _acc := 0.0
var _segs: Array = []   # [{cells, dug, state, lined, head, cut}] for the player's links
var _sig := ""
var _finds: Array = []   # slice 6: the signs over the finds this side knows (FindsView13.surface_rows), [] in a match without finds
var _polys: Array = []   # [[PackedVector2Array, Color]] built only when the links, the view or the zoom change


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
	z_index = 0   # on the ground: above terrain and creep, below props, buildings and units
	z_as_relative = false
	if mv != null and mv.get("baseprops_layer") != null and mv.baseprops_layer.get_parent() == mv:
		mv.move_child(self, mv.baseprops_layer.get_index())


func _process(delta: float) -> void:
	_acc += delta
	if _acc < 0.2 or mv == null or not mv.visible:
		return
	_acc = 0.0
	if mv.has_method("world_readable") and not mv.world_readable():
		return
	_segs = segments(mv._world, int(mv.player_fid))
	_finds = FindsView13.surface_rows(mv._world, int(mv.player_fid))
	var sig := "%s|%s|%d|%.2f|%d" % [str(_segs), str(_finds), ViewUtil.view_facing, _zoom(), FindsView13.sign_beat(_finds, _now())]
	if sig != _sig:
		_sig = sig
		_polys = build(_segs)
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
		var rec := {"cells": cells, "dug": n, "state": state, "lined": bool(link.get("lined", false)), "head": -1, "cut": -1, "from_b": false,
			"lined_n": n if bool(link.get("lined", false)) else 0, "lined_from_b": false, "riders": riders(w, int(id), fid)}
		if state == "open" and link.has("lining"):   # B-029: the lined part grows tile by tile from the end the Atlas started at
			rec.lined_n = clampi(int(link.lining.get("done", 0)), 0, n)
			rec.lined_from_b = int(link.lining.get("from", -1)) == int(link.b)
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


## B-146: the side's vehicles inside link `link_id` now: [{at: 0..1000 along the route from end a, held: bool, loaded: bool, toward_b: bool}].
static func riders(w, link_id: int, fid: int) -> Array:
	var out: Array = []
	var net: Dictionary = w.sys_state[KEY]
	var link: Dictionary = net.links.get(link_id, {})
	var span := maxi(1, int(link.get("length", 1)) * 1000)
	var ids: Array = net.get("trips", {}).keys()
	ids.sort()
	for id in ids:
		var trip: Dictionary = net.trips[id]
		if int(trip.owner) != fid or not String(trip.phase) in ["in_link", "held", "returning"] or (trip.get("unit", {}) as Dictionary).is_empty() \
				or SimWorld.Network13.Trips13.link_of(trip) != link_id:
			continue
		var cargo: Dictionary = SimWorld.Network13.Trips13.goods_of(trip.unit)
		out.append({"at": clampi(int(trip.pos) * 1000 / span, 0, 1000), "held": String(trip.phase) == "held", "loaded": not cargo.is_empty(),
			"toward_b": int(trip.dir) > 0})
	return out


## Indexes of the route cells to draw as bored: the first `dug` from the start end (or the last `dug` for a bore from b).
static func dug_indexes(rec: Dictionary) -> Array:
	var n: int = (rec.cells as Array).size()
	var out: Array = []
	for i in mini(int(rec.dug), n):
		out.append(n - 1 - i if bool(rec.from_b) else i)
	return out


## Indexes of the route cells drawn lined: the whole line once lined, else the first `lined_n` from the end the lining started at.
static func lined_indexes(rec: Dictionary) -> Array:
	var n: int = (rec.cells as Array).size()
	var out: Array = []
	for i in mini(int(rec.get("lined_n", n if bool(rec.get("lined", false)) else 0)), n):
		out.append(n - 1 - i if bool(rec.get("lined_from_b", false)) else i)
	return out



static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _zoom() -> float:
	var cam = mv.get("camera")
	return snappedf(cam.zoom.x, 0.05) if cam != null and cam.get("zoom") != null else 1.0


func _hm() -> Dictionary:
	var cam = mv.get("camera")
	return cam.height_map() if cam != null and cam.has_method("height_map") else {}


## Canvas point of a world tile position, on the drawn ground.
func _pt(hm: Dictionary, p: Vector2) -> Vector2:
	return ViewUtil.world_to_screen_h(hm, p)


## The route is a 4-connected staircase; drawn as it is, it zigzags on screen. The centre line is the staircase averaged
## three times over shrinking windows of cells (ends pinned on the entrances): a gentle bend that still follows the tiles.
static func smooth(cells: Array) -> Array:
	var pts: Array = []
	for c in cells:
		pts.append(Vector2(c) + Vector2(0.5, 0.5))
	for win in [7, 5, 4]:
		pts = _avg(pts, win)
	return pts


static func _avg(pts: Array, win: int) -> Array:
	var n := pts.size()
	var out: Array = []
	for i in n:
		var k := mini(win, mini(i, n - 1 - i))   # symmetric, so the ends stay pinned
		var sum := Vector2.ZERO
		for j in range(i - k, i + k + 1):
			sum += pts[j] as Vector2
		out.append(sum / float(2 * k + 1))
	return out


## Unit direction of the centre line between points i and i+1 (clamped at the ends).
static func _dir(pts: Array, i: int) -> Vector2:
	var a := clampi(i, 0, pts.size() - 2)
	var d: Vector2 = (pts[a + 1] as Vector2) - (pts[a] as Vector2)
	return d.normalized() if d.length() > 0.0001 else Vector2(1, 0)


## A band along the route for the points `idx`, from lateral offset o0 to o1 (tiles). Each point owns the stretch from the
## midpoint before it to the midpoint after it; neighbours share their edges exactly, so a translucent colour never doubles up.
func _band(out: Array, hm: Dictionary, pts: Array, idx: Array, o0: float, o1: float, col: Color) -> void:
	var n := pts.size()
	for i in idx:
		var p: Vector2 = pts[i]
		var pa: Vector2 = p if i == 0 else ((pts[i - 1] as Vector2) + p) * 0.5
		var pb: Vector2 = p if i == n - 1 else (p + (pts[i + 1] as Vector2)) * 0.5
		var da := _dir(pts, i - 1)
		var db := _dir(pts, i)
		var na := da.orthogonal()
		var nb := db.orthogonal()
		out.append([PackedVector2Array([_pt(hm, pa + na * o0), _pt(hm, pb + nb * o0), _pt(hm, pb + nb * o1), _pt(hm, pa + na * o1)]), col])


## All polygons for the given segments, bottom layer first (C13: boring dug part and working face, open, lined, blocked, collapsed, severed).
func build(segs: Array) -> Array:
	var out: Array = []
	var hm := _hm()
	var k := maxf(1.0, 0.8 / maxf(_zoom(), 0.05))   # keep it readable when zoomed out
	var hw := HW * k
	for rec in segs:
		var pts: Array = smooth(rec.cells)
		var n := pts.size()
		if n == 0:
			continue
		var state := String(rec.state)
		var lined_at: Array = lined_indexes(rec)
		var dead := state in ["collapsed", "severed"]
		var dug: Array = dug_indexes(rec)
		var cut := int(rec.cut)
		var gap := 0 if cut < 0 or not state in ["blocked", "collapsed"] else (1 if state == "blocked" else 2)
		var shown: Array = []
		var planned: Array = []
		for i in n:
			if dug.has(i):
				if gap == 0 or absi(i - cut) > gap:
					shown.append(i)
			elif i % 2 == 0:
				planned.append(i)
		var open_idx: Array = shown.filter(func(i): return not lined_at.has(i))
		var lined_idx: Array = shown.filter(func(i): return lined_at.has(i))
		_band(out, hm, pts, planned, -0.04 * k, 0.04 * k, Color(0.1, 0.07, 0.04, 0.9))   # planned, not yet bored: dashes on the ground
		_paint(out, hm, pts, open_idx, hw, k, false, state, dead)
		_paint(out, hm, pts, lined_idx, hw, k, true, state, dead)
		if gap > 0:
			_rubble(out, hm, pts, cut, hw, gap, state == "collapsed")
		if int(rec.head) >= 0:
			_head(out, hm, pts, int(rec.head), hw, bool(rec.from_b))
		for r in rec.get("riders", []):
			_rider(out, hm, pts, r, hw)
	return out.filter(func(pc): return drawable(pc[0]))


## False for a piece without an area, or one that the ground's slope turns against itself on the screen: the engine cannot fill it and would say so each time.
static func drawable(poly: PackedVector2Array) -> bool:
	return not Geometry2D.triangulate_polygon(poly).is_empty()


## One run of tiles in its own look: lined (grey ribbed ribbon), boring (brown), or open (sand).
func _paint(out: Array, hm: Dictionary, pts: Array, idx: Array, hw: float, k: float, lined: bool, state: String, dead: bool) -> void:
	if idx.is_empty():
		return
	var n := pts.size()
	var lip := Color(0.88, 0.80, 0.60)
	var body := Color(0.05, 0.04, 0.04, 0.55)
	var core := Color(0.95, 0.68, 0.2, 0.9)
	if lined:
		lip = Color(0.72, 0.77, 0.80)
		body = Color(0.30, 0.34, 0.37, 0.62)
		core = Color(0.14, 0.16, 0.19, 0.8)
	if state == "boring":
		lip = Color(0.80, 0.58, 0.30)
		body = Color(0.30, 0.19, 0.10, 0.6)
		core = Color(0.05, 0.04, 0.03, 0.8)
	if dead:
		core = Color(0.55, 0.15, 0.12, 0.9) if state == "severed" else Color(0.5, 0.36, 0.14, 0.7)
	_band(out, hm, pts, idx, -hw, hw, body)
	_band(out, hm, pts, idx, hw - 0.05 * k, hw, lip)   # crisp edge lines
	_band(out, hm, pts, idx, -hw, -hw + 0.05 * k, lip)
	if lined:
		_band(out, hm, pts, idx, -hw * 0.4, hw * 0.4, core)
		for i in idx:   # lining joints: one rib across each tile
			if int(i) % 2 == 0 and i < n - 1:
				var p: Vector2 = pts[i]
				var d := _dir(pts, i)
				out.append([PackedVector2Array([_pt(hm, p - d * 0.04 + d.orthogonal() * hw), _pt(hm, p + d * 0.04 + d.orthogonal() * hw), _pt(hm, p + d * 0.04 - d.orthogonal() * hw), _pt(hm, p - d * 0.04 - d.orthogonal() * hw)]), lip])
	elif state in ["open", "blocked"] or dead:
		_band(out, hm, pts, idx, -hw * 0.14, hw * 0.14, core)
	else:
		_band(out, hm, pts, idx, -hw * 0.35, hw * 0.35, core)


## A rock-fall across the cut: dark rim, brown heap, faceted boulders lit from the upper left, a cross on top.
## `size` 1 = blocked (small heap, amber cross), 2 = collapsed (a long heap that fills the gap, red cross).
func _rubble(out: Array, hm: Dictionary, pts: Array, at: int, hw: float, size: int, collapsed: bool) -> void:
	var c: Vector2 = pts[at]
	var d := _dir(pts, at)
	var n := d.orthogonal()
	var along := 0.5 + 0.6 * float(size - 1)
	var across := hw * (3.2 if collapsed else 2.4)
	for ring in [[1.14, Color(0.09, 0.07, 0.06)], [1.0, Color(0.46, 0.41, 0.35)]]:
		var heap := PackedVector2Array()
		for q in 12:
			var a := TAU * float(q) / 12.0
			var wob := 0.86 + 0.14 * float((q * 5 + at) % 3)
			heap.append(_pt(hm, c + d * (cos(a) * along * float(ring[0]) * wob) + n * (sin(a) * across * float(ring[0]) * wob)))
		out.append([heap, ring[1]])
	var count := 7 + size * 4
	for j in count:
		var u := float((j * 37 + at * 11) % 100) / 100.0 - 0.5
		var v := float((j * 53 + at * 7) % 100) / 100.0 - 0.5
		var p := c + d * (u * along * 1.5) + n * (v * across * 1.6)
		var r := (0.1 + 0.035 * float(j % 3)) * (1.3 if collapsed else 1.0)
		var base := Color(0.55, 0.51, 0.46).darkened(0.12 * float(j % 3))
		var lo := PackedVector2Array([_pt(hm, p + Vector2(-r, r * 0.6)), _pt(hm, p + Vector2(0, -r)), _pt(hm, p + Vector2(r, r * 0.6)), _pt(hm, p + Vector2(0.2 * r, r))])
		out.append([lo, base.darkened(0.3)])
		out.append([PackedVector2Array([lo[0], lo[1], _pt(hm, p + Vector2(0.1 * r, 0))]), base.lightened(0.25)])
	var m := _pt(hm, c)
	var cross := Color(0.95, 0.25, 0.2) if collapsed else Color(1.0, 0.8, 0.2)
	for dd: Vector2 in [Vector2(1, 1), Vector2(1, -1)]:
		for e in [[5.0, Color(0, 0, 0, 0.9)], [3.0, cross]]:
			var w: float = e[0]
			out.append([PackedVector2Array([m + dd * 6 + Vector2(-w, 0), m + dd * 6 + Vector2(w, 0), m - dd * 6 + Vector2(w, 0), m - dd * 6 + Vector2(-w, 0)]), e[1]])


## The working face: a bright wedge on the head tile pointing the way it digs, with the sparks behind it.
func _head(out: Array, hm: Dictionary, cells: Array, i: int, hw: float, from_b: bool) -> void:
	var c: Vector2 = cells[i]
	var nxt: int = i - 1 if from_b else i + 1
	var dir := Vector2(1, 0)
	if nxt >= 0 and nxt < cells.size():
		dir = ((cells[nxt] as Vector2) - c).normalized()
	var n := dir.orthogonal()
	var tip := c + dir * 0.5
	out.append([PackedVector2Array([_pt(hm, c - dir * 0.3 + n * hw * 1.5), _pt(hm, tip), _pt(hm, c - dir * 0.3 - n * hw * 1.5)]), Color(0.55, 0.3, 0.08)])
	out.append([PackedVector2Array([_pt(hm, c - dir * 0.15 + n * hw), _pt(hm, tip - dir * 0.05), _pt(hm, c - dir * 0.15 - n * hw)]), C_HEAD])
	for s: float in [-1.0, 1.0]:
		var p := c - dir * 0.42 + n * hw * 1.7 * s
		out.append([PackedVector2Array([_pt(hm, p + Vector2(0, -0.05)), _pt(hm, p + Vector2(0.05, 0)), _pt(hm, p + Vector2(0, 0.05)), _pt(hm, p + Vector2(-0.05, 0))]), C_HEAD])


## B-146: a carrier (or any vehicle) in the link: a dark-edged arrow on the line at the trip's progress, pointing the way it drives; a pale
## block on its back when it carries goods; red while it waits at a cut. About a tile long, so it reads at the default zoom.
func _rider(out: Array, hm: Dictionary, pts: Array, r: Dictionary, hw: float) -> void:
	var n := pts.size()
	var f := float(int(r.at)) / 1000.0 * float(n - 1)
	var i := clampi(int(floor(f)), 0, n - 1)
	var j := mini(i + 1, n - 1)
	var c: Vector2 = (pts[i] as Vector2).lerp(pts[j], f - float(i))
	var d := _dir(pts, i) * (1.0 if bool(r.toward_b) else -1.0)
	var o := d.orthogonal()
	var col := C_CUT if bool(r.held) else C_CARRIER
	var rim := Color(0.04, 0.05, 0.07, 0.95)
	var half := 0.55
	var wide := maxf(hw * 2.2, 0.3)
	out.append([PackedVector2Array([_pt(hm, c + d * (half + 0.12)), _pt(hm, c - d * (half + 0.1) + o * (wide + 0.1)), _pt(hm, c - d * (half * 0.5)), _pt(hm, c - d * (half + 0.1) - o * (wide + 0.1))]), rim])
	out.append([PackedVector2Array([_pt(hm, c + d * half), _pt(hm, c - d * half + o * wide), _pt(hm, c - d * (half * 0.55)), _pt(hm, c - d * half - o * wide)]), col])
	if bool(r.loaded):
		var q := c - d * 0.12
		out.append([PackedVector2Array([_pt(hm, q + d * 0.14 + o * 0.1), _pt(hm, q - d * 0.14 + o * 0.1), _pt(hm, q - d * 0.14 - o * 0.1), _pt(hm, q + d * 0.14 - o * 0.1)]), Color(1.0, 0.95, 0.7)])


func _draw() -> void:
	for pc in _polys:
		draw_colored_polygon(pc[0], pc[1])
	if not _finds.is_empty():
		var hm := _hm()
		FindsView13.draw_signs(self, _finds, func(cell: Vector2i): return _pt(hm, Vector2(cell) + Vector2(0.5, 0.5)), _now())
