extends RefCounted
## G13 NET-03: the bunker switcher in the header row of the floor stack (bunker_stack.gd draws it). One small button per
## own bunker, the viewed one lit; when they do not all fit the row shows "<" and ">" and pages through them (R9: every
## bunker stays reachable). All of it is pure: the stack asks for a layout, draws it, and hit-tests the same rects.
## Off (G13 not in the match): no rows, no layout, nothing drawn.

const Network13 = preload("res://sim/systems/network13.gd")
const BTN_H := 16.0
const GAP := 2.0
const ARROW_W := 14.0
const MIN_W := 16.0
const CHAR_W := 6.0


## The side's bunkers for the switcher, sorted by id: [{id, name, floors, label}]. [] when G13 is off.
static func rows(w: SimWorld, fid: int) -> Array:
	var out: Array = []
	if w == null or not Network13.plays(w, fid):
		return out
	for b in Network13.bunker_list(w, fid):
		var row: Dictionary = (b as Dictionary).duplicate()
		row["label"] = label_of(String(row.name))
		out.append(row)
	return out


## "Bunker 12" -> "12"; any other name is cut to 6 characters.
static func label_of(bunker_name: String) -> String:
	if bunker_name.begins_with("Bunker "):
		return bunker_name.trim_prefix("Bunker ")
	return bunker_name.left(6)


static func button_w(label: String) -> float:
	return maxf(MIN_W, CHAR_W * label.length() + 8.0)


## Page starts for a row of width `width`: each page is the buttons that fit beside the two arrows (one page: no arrows).
static func page_starts(list: Array, width: float) -> Array:
	var starts: Array = [0]
	if list.is_empty():
		return starts
	var total := 0.0
	for b in list:
		total += button_w(String(b.label)) + GAP
	if total - GAP <= width:
		return starts
	var room := width - 2.0 * (ARROW_W + GAP)
	var used := 0.0
	for i in list.size():
		var bw := button_w(String(list[i].label))
		if used > 0.0 and used + bw > room:
			starts.append(i)
			used = 0.0
		used += bw + GAP
	return starts


## The page that holds bunker `current_id`.
static func page_of(list: Array, current_id: int, width: float) -> int:
	var starts := page_starts(list, width)
	var at := 0
	for i in list.size():
		if int(list[i].id) == current_id:
			at = i
	var page := 0
	for p in starts.size():
		if int(starts[p]) <= at:
			page = p
	return page


## Layout inside `avail`: {buttons: [{rect, id, label, name, current}], prev: Rect2, next: Rect2, page, pages}.
## prev / next are empty rects when one page holds everything. `page` is clamped.
static func layout(list: Array, current_id: int, page: int, avail: Rect2) -> Dictionary:
	var starts := page_starts(list, avail.size.x)
	var out := {"buttons": [], "prev": Rect2(), "next": Rect2(), "page": 0, "pages": starts.size()}
	if list.is_empty():
		return out
	page = clampi(page, 0, starts.size() - 1)
	out.page = page
	var x := avail.position.x
	var multi := starts.size() > 1
	if multi:
		out.prev = Rect2(x, avail.position.y, ARROW_W, BTN_H)
		out.next = Rect2(avail.end.x - ARROW_W, avail.position.y, ARROW_W, BTN_H)
		x += ARROW_W + GAP
	var first := int(starts[page])
	var last := int(starts[page + 1]) if page + 1 < starts.size() else list.size()
	for i in range(first, last):
		var b: Dictionary = list[i]
		var bw := button_w(String(b.label))
		out.buttons.append({"rect": Rect2(x, avail.position.y, bw, BTN_H), "id": int(b.id), "label": String(b.label),
			"name": String(b.name), "current": int(b.id) == current_id})
		x += bw + GAP
	return out


## What a click at p does: {"bunker": id}, {"page": +1 | -1}, or {} (nothing).
static func hit(lay: Dictionary, p: Vector2) -> Dictionary:
	for b in lay.get("buttons", []):
		if (b.rect as Rect2).has_point(p):
			return {"bunker": int(b.id), "name": String(b.name)}
	if (lay.get("prev", Rect2()) as Rect2).has_point(p) and int(lay.get("page", 0)) > 0:
		return {"page": -1}
	if (lay.get("next", Rect2()) as Rect2).has_point(p) and int(lay.get("page", 0)) < int(lay.get("pages", 1)) - 1:
		return {"page": 1}
	return {}
