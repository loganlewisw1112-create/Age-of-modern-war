extends Control
## G13: the ledger of the tunnel map (presentation/view/tunnel_holo13.gd): a small pane of the same light that says in a few words what the mouse is on. The player drags it anywhere;
## it stays inside the window and comes back at the same place, also in the next match. Knows nothing of the world: tell() hands it the lines.

const UiKit = preload("res://presentation/ui5/kit/ui_kit.gd")
const FILE := "user://tunnel_ledger.cfg"
const C := Color(0.22, 0.78, 1.0)
const WIDE := 236.0       # it grows a little when a line needs it
const WIDEST := 330.0
const PAD := 11.0
const ROW := 17.0
const HEAD := 26.0
const TEXT := 12

var rows: Array = []
var wide := WIDE
var kept := false         # it speaks of what was clicked, not of what the mouse is on
var _of := {"what": "-"}  # what it speaks of
var _t := 0.0             # seconds since that changed
var _clock := 0.0
var _on := false
var _drag := Vector2.INF


func _init() -> void:
	name = "TunnelLedger13"
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_MOVE
	custom_minimum_size = Vector2(WIDE, 0)
	size = Vector2(WIDE, 60)
	modulate.a = 0.0
	visible = false


func _ready() -> void:
	var f := ConfigFile.new()
	position = Vector2(12, 470)   # low on the left: the messages and the stage panel stand above it
	if f.load(FILE) == OK:
		var at = f.get_value("ledger", "at", position)
		if at is Vector2 and at.is_finite():
			position = at


func open(yes: bool) -> void:
	_on = yes
	_drag = Vector2.INF
	if yes:
		_t = 0.0
		visible = true


## New lines; `of` is what they are about, so that only a new subject writes itself anew.
func tell(new_rows: Array, of: Dictionary, is_kept: bool) -> void:
	if of.get("what") != _of.get("what") or of.get("id") != _of.get("id"):
		_t = 0.0
	_of = of.duplicate()
	rows = new_rows
	wide = WIDE
	for r in rows:
		var font := UiKit.font(r.kind == "title")
		var fs := 13 if r.kind == "title" else TEXT
		wide = maxf(wide, font.get_string_size(r.t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + font.get_string_size(r.r, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + PAD * 2.0 + (30.0 if r.kind != "" else 12.0))
	wide = minf(wide, WIDEST)
	kept = is_kept


func holds_mouse() -> bool:
	return visible and (_drag != Vector2.INF or (is_inside_tree() and Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position())))


func tall() -> float:
	return HEAD + maxi(0, rows.size() - 1) * ROW + PAD


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_clock += delta
	modulate.a = move_toward(modulate.a, 1.0 if _on else 0.0, delta * 5.0)
	if not _on and modulate.a <= 0.0:
		visible = false
		return
	size = size.lerp(Vector2(wide, tall()), 1.0 - exp(-delta * 18.0))
	if get_parent() is Control:
		position = inside(position, Vector2(wide, tall()), (get_parent() as Control).size)
	queue_redraw()


## The nearest place where all of it is in the window.
static func inside(at: Vector2, own: Vector2, room: Vector2) -> Vector2:
	return at.clamp(Vector2.ZERO, (room - own).max(Vector2.ZERO))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_drag = event.position
		elif _drag != Vector2.INF:
			_drag = Vector2.INF
			var f := ConfigFile.new()
			f.set_value("ledger", "at", position)
			f.save(FILE)
		accept_event()
	elif event is InputEventMouseMotion and _drag != Vector2.INF:
		position += event.position - _drag
		accept_event()


func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.008, 0.045, 0.085, 0.86))
	draw_rect(Rect2(0, 0, w, HEAD - 4.0), Color(C, 0.10))
	for y in range(0, int(h), 3):      # the fine lines of a projection
		draw_line(Vector2(0, y), Vector2(w, y), Color(C, 0.025), 1.0)
	var scan := fposmod(_clock * 46.0, h + 60.0) - 30.0
	if scan > 0.0 and scan < h:
		draw_rect(Rect2(0, scan, w, 1.5), Color(C, 0.16))
	draw_rect(Rect2(Vector2.ZERO, size), Color(C, 0.22), false, 1.0)
	for q in [Vector2(0, 0), Vector2(w, 0), Vector2(0, h), Vector2(w, h)]:      # its corners
		var d := Vector2(1.0 if q.x == 0.0 else -1.0, 1.0 if q.y == 0.0 else -1.0) * 12.0
		draw_polyline(PackedVector2Array([q + Vector2(d.x, 0), q, q + Vector2(0, d.y)]), Color(C, 0.95), 2.0)
	for i in 6:      # where one takes hold of it
		draw_rect(Rect2(w - 20.0 + (i % 3) * 4.0, 8.0 + (i / 3) * 4.0, 2, 2), Color(C, 0.65))
	for i in rows.size():
		var r: Dictionary = rows[i]
		var title: bool = r.kind == "title"
		var y := 15.0 if title else HEAD + (i - 1) * ROW + 12.0
		if y > h - 3.0:
			break
		var shown := (_t - i * 0.02) / 0.16
		if shown <= 0.0:
			continue
		if r.lit:
			draw_rect(Rect2(3, y - 12.0, w - 6, ROW - 1.0), Color(r.c, 0.22))
			draw_rect(Rect2(3, y - 12.0, 2, ROW - 1.0), r.c)
		var x := PAD
		if r.kind == "key":
			var run := fposmod(_clock * 22.0, 15.0)
			draw_line(Vector2(x, y - 4), Vector2(x + 15, y - 4), Color(r.c, 0.6), 3.0)
			draw_line(Vector2(x + run, y - 4), Vector2(minf(x + run + 4, x + 15), y - 4), (r.c as Color).lightened(0.6), 3.0)
			x += 22.0
		var font := UiKit.font(title)
		var fs := 13 if title else 11 if r.kind == "note" else TEXT
		var end := w - PAD - (16.0 if title else 0.0)
		var rw := font.get_string_size(r.r, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x if r.r != "" else 0.0
		var said := String(r.t).left(int(ceil(String(r.t).length() * minf(shown, 1.0))))
		var ink: Color = r.c if r.kind != "key" else Color(0.72, 0.94, 1.0)
		draw_string(font, Vector2(x, y), said, HORIZONTAL_ALIGNMENT_LEFT, maxf(20.0, end - x - rw - (8.0 if rw > 0.0 else 0.0)), fs, ink.lerp(Color.WHITE, 0.3 if title else 0.12))
		if rw > 0.0 and shown >= 1.0:
			draw_string(font, Vector2(end - rw, y), r.r, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink.lerp(Color.WHITE, 0.45))
	if kept:      # clicked: a small lit mark on its edge
		draw_rect(Rect2(0, 0, 3, HEAD - 4.0), Color(1.0, 0.86, 0.45))
