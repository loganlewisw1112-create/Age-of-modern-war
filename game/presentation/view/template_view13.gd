extends Node2D
## G13 slice 7 TPL-02: the ghosts of a base template on the map: its roads, every building with a mark for its state, and the reason of each one that cannot
## stand or has to wait. It draws only what template_page13.gd hands it (Template13.check's answer), never the match itself. Also the marks of the states,
## shared with the plan page and its list: each state has a shape of its own, so nobody needs the colours to tell them apart.

const ViewUtil = preload("res://presentation/view/view_util.gd")
const HT = preload("res://presentation/hud/hud_theme.gd")
const COLORS := {"ready": HT.GREEN, "later": HT.YELLOW, "there": HT.BLUE, "no": HT.RED, "skip": HT.DIM, "now": HT.AMBER}
const LABELS := 6          # reasons written on the map at once; the panel has them all
const FS := 14
const NAME := "TemplateView13"

var mv = null
var parts: Array = []      # [{n, cell, size, state (a key of COLORS), words, why}]
var lanes: Array = []      # Rect2i on the map
var area := Rect2i()       # the whole template
var over := -1             # the part under the mouse
var title := ""            # one line under the template: its name, what the mouse does, or why the order is refused
var bad := false           # that line is a refusal
var _zoom := 0.0
var _facing := -1


static func of(match_view) -> Node2D:
	return match_view.get_node_or_null(NAME) if match_view is Node else null


static func attach(match_view) -> Node2D:
	var v := of(match_view)
	if v == null:
		v = new()
		v.name = NAME
		v.mv = match_view
		v.z_index = 6
		match_view.add_child(v)
	return v


func show_plan(rect: Rect2i, roads: Array, rows: Array, line: String, refused: bool, mouse_part: int) -> void:
	var next := [rect, roads, rows, line, refused, mouse_part]
	if visible and next == [area, lanes, parts, title, bad, over]:
		return
	area = rect
	lanes = roads
	parts = rows
	title = line
	bad = refused
	over = mouse_part
	visible = true
	queue_redraw()


func clear() -> void:
	parts = []
	lanes = []
	visible = false


func _process(_delta: float) -> void:
	if visible and mv.camera != null and (mv.camera.zoom.x != _zoom or ViewUtil.view_facing != _facing):
		queue_redraw()   # lines and words keep their size on the screen; Q and E turn the map


## The mark of a state around `c`: a tick, a clock, a square, a cross, a bar, a triangle.
static func draw_mark(on: CanvasItem, c: Vector2, r: float, state: String) -> void:
	var col: Color = COLORS.get(state, HT.TEXT)
	var wide := maxf(1.5, r * 0.28)
	match state:
		"ready":
			on.draw_polyline(PackedVector2Array([c + Vector2(-r, 0.05 * r), c + Vector2(-0.3 * r, 0.75 * r), c + Vector2(r, -0.75 * r)]), col, wide, true)
		"later":
			on.draw_arc(c, r * 0.9, 0.0, TAU, 24, col, wide * 0.8, true)
			on.draw_polyline(PackedVector2Array([c + Vector2(0, -0.55 * r), c, c + Vector2(0.45 * r, 0.2 * r)]), col, wide * 0.8, true)
		"there":
			on.draw_rect(Rect2(c - Vector2(r, r) * 0.75, Vector2(r, r) * 1.5), col)
		"no":
			on.draw_line(c + Vector2(-r, -r) * 0.75, c + Vector2(r, r) * 0.75, col, wide, true)
			on.draw_line(c + Vector2(r, -r) * 0.75, c + Vector2(-r, r) * 0.75, col, wide, true)
		"skip":
			on.draw_line(c + Vector2(-r, 0) * 0.85, c + Vector2(r, 0) * 0.85, col, wide, true)
		"box_on", "box_off":   # a box to tick
			on.draw_rect(Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), HT.TEXT, false, 1.5)
			if state == "box_on":
				draw_mark(on, c, r * 0.8, "ready")
		"now":
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.6 * r, -0.8 * r), c + Vector2(0.9 * r, 0), c + Vector2(-0.6 * r, 0.8 * r)]), col)


## A mark as a small control for a list.
class Mark extends Control:
	var state := "":
		set(v):
			state = v
			queue_redraw()

	func _init(s := "", side := 16.0) -> void:
		state = s
		custom_minimum_size = Vector2(side, side)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		(load("res://presentation/view/template_view13.gd") as GDScript).draw_mark(self, size * 0.5, minf(size.x, size.y) * 0.36, state)


func _w2s(p: Vector2) -> Vector2:
	var cam = mv.camera
	return ViewUtil.world_to_screen_h(cam.height_map() if cam != null and cam.has_method("height_map") else {}, p)


func _shape(r: Rect2i) -> PackedVector2Array:
	var o := Vector2(r.position)
	var e := Vector2(r.end)
	return PackedVector2Array([_w2s(o), _w2s(Vector2(e.x, o.y)), _w2s(e), _w2s(Vector2(o.x, e.y))])


## The part whose ghost lies on this tile, -1 for none.
func part_at(cell: Vector2i) -> int:
	for p in parts:
		if Rect2i(p.cell, p.size).has_point(cell):
			return int(p.n)
	return -1


func _dashed(pts: PackedVector2Array, col: Color, width: float, dash: float) -> void:
	for i in pts.size():
		draw_dashed_line(pts[i], pts[(i + 1) % pts.size()], col, width, dash)


func _draw() -> void:
	if mv == null or area.size == Vector2i.ZERO:
		return
	_zoom = mv.camera.zoom.x if mv.camera != null else 1.0
	_facing = int(ViewUtil.view_facing)
	var px := 1.0 / _zoom
	_dashed(_shape(area), Color(0.95, 0.92, 0.8, 0.75), 1.5 * px, 8.0 * px)
	for l in lanes:
		var pts := _shape(l)
		draw_colored_polygon(pts, Color(0.85, 0.82, 0.7, 0.16))
		_dashed(pts, Color(0.85, 0.82, 0.7, 0.45), 1.0 * px, 5.0 * px)
	for p in parts:
		_part(p, px)
	_reasons(px)


func _part(p: Dictionary, px: float) -> void:
	var pts := _shape(Rect2i(p.cell, p.size))
	var state := String(p.state)
	var col: Color = COLORS.get(state, HT.TEXT)
	draw_colored_polygon(pts, Color(col, 0.08 if state == "skip" else 0.3))
	var edge := 3.0 if int(p.n) == over else 1.8
	if state in ["later", "skip"]:
		_dashed(pts, Color(col, 0.95), edge * px, 5.0 * px)
	else:
		pts.append(pts[0])
		draw_polyline(pts, Color(col, 0.95), edge * px, true)
	var tile: float = absf(_w2s(Vector2(p.cell) + Vector2(1, 0)).x - _w2s(Vector2(p.cell)).x)
	var r := clampf(tile * 0.32 * minf(p.size.x, 2.0), 3.0 * px, 13.0 * px)
	var c := _w2s(Vector2(p.cell) + Vector2(p.size) * 0.5)
	draw_circle(c, r * 1.55, Color(0.04, 0.05, 0.045, 0.72))
	draw_mark(self, c, r, state)


## One label for each reason, at the first building it stands for; the building under the mouse always has its own.
func _reasons(px: float) -> void:
	var groups := {}
	var order: Array = []
	for p in parts:
		if int(p.n) == over or not String(p.state) in ["no", "later"] or String(p.why) == "":
			continue
		var key := "%s|%s|%s" % [p.state, p.words, p.why]
		if not groups.has(key):
			groups[key] = {"p": p, "n": 0}
			order.append(key)
		groups[key].n += 1
	order.sort_custom(func(a, b): return String(a).begins_with("no") and not String(b).begins_with("no"))
	var taken: Array = []
	for p in parts:
		if int(p.n) == over:
			_label(p, 1, px, taken, true)
	for key in order.slice(0, LABELS):
		_label(groups[key].p, int(groups[key].n), px, taken, false)
	if title != "":
		var low := _w2s(Vector2(area.end)) + Vector2(0, 14.0 * px)
		_box(_wrap(title, 48), low + Vector2(0, 19.0 * px * (_wrap(title, 48).size() - 1)), px, taken, HT.RED if bad else HT.TEXT)


func _label(p: Dictionary, n: int, px: float, taken: Array, mouse: bool) -> void:
	var state := String(p.state)
	var head: String = ("%d x " % n if n > 1 else "") + String(p.words) + (": " + String(p.why) if String(p.why) != "" else "")
	if mouse and String(p.why) == "":
		head += {"ready": ": can be built here", "skip": ": left out", "there": ": stands", "now": ": being built"}.get(state, "")
	_box(_wrap(head, 30), _w2s(Vector2(p.cell) + Vector2(p.size) * 0.5) - Vector2(0, 22.0 * px), px, taken, COLORS.get(state, HT.TEXT))


## A sentence in lines of about n letters.
static func _wrap(words: String, n: int) -> Array:
	var out: Array = [""]
	for word in words.split(" "):
		if String(out.back()) != "" and String(out.back()).length() + word.length() >= n:
			out.append("")
		out[-1] = (String(out.back()) + " " + word).strip_edges()
	return out


## Words on a dark plate, moved up until they cover no other plate. at: the middle of its lower edge, in map pixels.
func _box(lines: Array, at: Vector2, px: float, taken: Array, col: Color) -> void:
	var font := ThemeDB.fallback_font
	var wide := 0.0
	for l in lines:
		wide = maxf(wide, font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, FS).x)
	var box := Vector2(wide + 12.0, lines.size() * (FS + 5.0) + 4.0) * px
	var r := Rect2(at - Vector2(box.x * 0.5, box.y), box)
	for i in 12:
		var hit: Array = taken.filter(func(t): return t.intersects(r))
		if hit.is_empty():
			break
		r.position.y = hit[0].position.y - box.y - 2.0 * px
	taken.append(r)
	draw_set_transform(r.position, 0.0, Vector2.ONE * px)
	draw_rect(Rect2(Vector2.ZERO, r.size / px), Color(0.05, 0.06, 0.05, 0.86))
	for i in lines.size():
		draw_string(font, Vector2(6.0, 2.0 + FS + i * (FS + 5.0)), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, FS, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
