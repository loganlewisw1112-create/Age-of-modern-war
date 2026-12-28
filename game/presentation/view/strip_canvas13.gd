extends Node2D
## G13 slice 6: the canvas of the add-on strip (lab_view13.gd says what is on it). Every part of the strip is a canvas item of its own, laid in the order of its
## key, and stays until it shows something else: a step of one lab's loop draws that lab's people, machines and carts again and nothing that stands still.
## Drawn as one picture the strip took 9 ms of a frame, six times a second.

const LabView13 = preload("res://presentation/view/lab_view13.gd")

var redrawn := 0          # parts painted since the strip came into sight (tests)
var _cells := {}          # name -> [canvas item, its place in the order, what it shows]
var _groups := {}         # piece -> {fixed, step, still: [names], moving: [names]}


func step(v, floor: Dictionary, e: Dictionary, t: float) -> void:
	var keys: Dictionary = LabView13.draw_keys(v, floor, e, t)
	for g in _groups.keys():
		if not keys.has(g):
			_leave(_groups[g].still + _groups[g].moving, [])
			_groups.erase(g)
	for g in keys:
		var was: Dictionary = _groups.get(g, {})
		var fixed: bool = not was.is_empty() and was.fixed == keys[g].fixed
		if fixed and was.step == keys[g].step:
			continue
		var now := {"fixed": keys[g].fixed, "step": keys[g].step, "still": was.still if fixed else [], "moving": []}
		for cell in LabView13.cells(g, v, floor, e, t, fixed):
			now["moving" if cell.moves else "still"].append(cell.name)
			_show(cell, LabView13.place(v))
		if not was.is_empty():
			_leave(was.moving if fixed else was.still + was.moving, now.still + now.moving)
		_groups[g] = now


func _show(cell: Dictionary, at: Vector2) -> void:
	if not _cells.has(cell.name):
		var item := RenderingServer.canvas_item_create()
		RenderingServer.canvas_item_set_parent(item, get_canvas_item())
		RenderingServer.canvas_item_set_default_texture_filter(item, RenderingServer.CANVAS_ITEM_TEXTURE_FILTER_NEAREST)
		RenderingServer.canvas_item_set_transform(item, Transform2D(0.0, at))
		_cells[cell.name] = [item, null, null]
	var c: Array = _cells[cell.name]
	if c[1] != cell.order:
		c[1] = cell.order
		RenderingServer.canvas_item_set_draw_index(c[0], cell.order)
	if c[2] != cell.shows:
		c[2] = cell.shows
		redrawn += 1
		RenderingServer.canvas_item_clear(c[0])
		cell.paint.call(c[0])


## The parts of `names` that are not in `kept` go.
func _leave(names: Array, kept: Array) -> void:
	for n in names:
		if not n in kept and _cells.has(n):
			RenderingServer.free_rid(_cells[n][0])
			_cells.erase(n)


## Out of sight: nothing is kept, the pictures behind it may go.
func clear() -> void:
	_leave(_cells.keys(), [])
	_groups.clear()
	redrawn = 0


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		clear()
