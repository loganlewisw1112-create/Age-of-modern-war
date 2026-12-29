extends Control
## G11.1 UNDERSTRIKE floor stack: replaces the minimap while the bunker command screen is open. A live cross-section
## of the bunker (surface, B1..Bn, the next dig) beside the lift shaft: module icon, name, status lamp, parked
## vehicles and troops per floor, the cabin's position, raids flashing red. Click a floor to view it, click the
## surface row to return; the wheel scrolls long bunkers. Same palette and type as the G11 bunker card.

signal floor_picked(index: int)
signal surface_picked
signal bunker_picked(bunker_id: int)   # G13: a button of the switcher in the header row

const CivilPage13 = preload("res://presentation/hud/civil_page13.gd")
const UiKit = preload("res://presentation/ui5/kit/ui_kit.gd")
const ArtCatalog = preload("res://presentation/art/art_catalog.gd")
const Understrike11 = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Switcher13 = preload("res://presentation/hud/bunker_switcher13.gd")
const INK := Color("0c1115")
const CONCRETE := Color("454e54")
const STEEL := Color("7a898b")
const AMBER := Color("e3a83a")
const TEXT := Color("dcdfd2")
const DIM := Color("8e9893")
const RED := Color("e0605a")
const GREEN := Color("86c85e")
const ROW_H := 25.0
const HEAD_H := 22.0
const SHAFT_X := 10.0
const COMPACT_H := 20.0   # G13: rows under this height draw on one line

var entrance: Dictionary = {}
var current := 0
var switch = null               # G13: UnderViewSwitch (bunker_hud may set it; else found in the tree)
var bunkers: Array = []         # G13: Switcher13.rows for the viewed side; [] = G13 off, the G12 stack
var powered := true
var sim: SimWorld = null        # B-339: the world, so an arriving vehicle that is on its floor already counts once (bunker_hud sets it)
var t := 0.0
var _first := 0
var _hits: Array = []   # [{rect, index}] (-1 = surface)
var _sw_page := -1              # G13: switcher page; -1 follows the viewed bunker
var _sw_for := -1               # G13: the bunker the page was last set for
var _sw_lay: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true


func show_bunker(e: Dictionary, index: int, has_power: bool) -> void:
	entrance = e
	current = index
	powered = has_power
	_find_bunkers()
	var rows := _rows_visible()
	var n: int = entrance.get("understrike_floors", []).size()
	if current < _first:
		_first = current
	elif current >= _first + rows:
		_first = current - rows + 1
	_first = clampi(_first, 0, maxi(0, n + 1 - rows))
	queue_redraw()


func _process(delta: float) -> void:
	if visible:
		t += delta
		queue_redraw()


func _rows_visible() -> int:
	if g13():
		var h := _row_h()
		return maxi(3, int((size.y - HEAD_H - h) / h))
	return maxi(3, int((size.y - HEAD_H - ROW_H - 4.0) / ROW_H))


## G13 is in the match (the switcher has bunkers to list).
func g13() -> bool:
	return not bunkers.is_empty()


## A19: the row height. G12: ROW_H. G13: the surface row, the floors and the next dig share the stack (16 rows at most:
## the surface and 15 floors), so a full bunker needs no scrolling.
func _row_h() -> float:
	if not g13():
		return ROW_H
	var n: int = entrance.get("understrike_floors", []).size()
	var rows := clampi(n + 2, 6, Understrike11.MAX_FLOORS + 1)
	return minf(ROW_H, floorf((size.y - HEAD_H) / rows))


func set_bunkers(list: Array) -> void:
	bunkers = list
	queue_redraw()


## G13: the side's bunkers, read through the switch's world (the HUD may set `switch`; else it is found by name).
func _find_bunkers() -> void:
	var sw = switch
	if (sw == null or not is_instance_valid(sw)) and is_inside_tree():
		sw = get_tree().root.find_child("UnderViewSwitch", true, false)
		switch = sw
	var mv = sw.get("match_view") if sw != null and is_instance_valid(sw) else null
	var w: SimWorld = mv.get("_world") if mv != null and is_instance_valid(mv) else null
	if w != null:
		bunkers = Switcher13.rows(w, int(sw.get("player_fid")))


func _font(bold := false) -> Font:
	return UiKit.font(bold)


func _text(p: Vector2, s: String, col: Color, sz: int, bold := false) -> void:
	draw_string(_font(bold), p, s, HORIZONTAL_ALIGNMENT_LEFT, size.x - p.x - 4.0, sz, col)


func _draw() -> void:
	_hits.clear()
	_sw_lay = {}
	draw_rect(Rect2(Vector2.ZERO, size), INK)
	var floors: Array = entrance.get("understrike_floors", [])
	if floors.is_empty():
		return
	var rh := _row_h()
	var compact := rh < COMPACT_H
	draw_rect(Rect2(0, 0, size.x, HEAD_H - 2.0), Color("121a20"))
	draw_rect(Rect2(6, 6, 3, 10), AMBER)
	if g13():
		_draw_header13(floors.size())
	else:
		_text(Vector2(14, 15), "BUNKER  ·  %d/%d" % [floors.size(), Understrike11.MAX_FLOORS], TEXT, 12, true)
	# surface row
	var y := HEAD_H
	var surf := Rect2(0, y, size.x, rh - 2.0)
	_hits.append({"rect": surf, "index": -1})
	var hover_surf := surf.has_point(get_local_mouse_position())
	draw_rect(surf, Color("1d2a24") if hover_surf else Color("141d1a"))
	draw_line(Vector2(0, surf.end.y), Vector2(size.x, surf.end.y), Color("3c4a40"), 1.0)
	_text(Vector2(SHAFT_X + 16, y + ((rh - 2.0) * 0.5 + 3.5 if compact else 16.0)), "SURFACE  ·  V", GREEN if hover_surf else Color(GREEN, 0.75), 9 if compact else 12, true)
	y += rh
	# shaft
	var rows := _rows_visible()
	var shaft_top := y
	var shaft_bot := y + rows * rh
	draw_rect(Rect2(SHAFT_X - 4, shaft_top - rh, 9, shaft_bot - shaft_top + rh), Color("10171b"))
	draw_line(Vector2(SHAFT_X - 4, shaft_top - rh), Vector2(SHAFT_X - 4, shaft_bot), CONCRETE, 1.0)
	draw_line(Vector2(SHAFT_X + 4, shaft_top - rh), Vector2(SHAFT_X + 4, shaft_bot), CONCRETE, 1.0)
	var mouse := get_local_mouse_position()
	for r in rows:
		var index := _first + r
		var ry := y + r * rh
		var row := Rect2(SHAFT_X + 8, ry, size.x - SHAFT_X - 10, rh - 2.0)
		if index == floors.size():   # the next dig
			if floors.size() < Understrike11.MAX_FLOORS:
				if compact:
					_text(Vector2(row.position.x + 4, ry + 8), "B%d  ·  unexcavated" % (index + 1), Color(DIM, 0.6), 9)
				else:
					_text(Vector2(row.position.x + 4, ry + 16), "B%d  ·  unexcavated" % (index + 1), Color(DIM, 0.6), 11)
					for k in 3:
						draw_line(Vector2(row.position.x + k * 50, ry + 20), Vector2(row.position.x + k * 50 + 30, ry + 20), Color(CONCRETE, 0.6), 1.0)
			break
		if index > floors.size():
			break
		var floor: Dictionary = floors[index]
		_hits.append({"rect": row, "index": index})
		var sel := index == current
		var hostile := floor.has("raid") or floor.has("occupied_by")
		var bg := Color("3b362b") if sel else (Color("26363d") if row.has_point(mouse) else Color("151d22"))
		if hostile:
			bg = bg.lerp(Color("5a1e1a"), 0.45 + 0.35 * absf(sin(t * 4.0)))
		draw_rect(row, bg)
		if sel:
			draw_rect(Rect2(row.position, Vector2(2, row.size.y)), AMBER)
		var room: Dictionary = floor.get("room", {})
		var icon_id := "us_" + String(room.type) if not room.is_empty() else "us_dig"
		icon_id = CivilPage13.ICONS.get(String(room.get("type", "")), icon_id)   # G13 civil13
		var icon := ArtCatalog.icon(icon_id)
		var name := "Unfitted" if room.is_empty() else String(Understrike11.room_def(room.type).name)
		if String(room.get("type", "")) == "residential":
			name = "Residential"   # G13 civil13: the full name is cut off in the stack
		if not room.is_empty() and int(room.get("remaining_ticks", 0)) > 0:
			name = "Building " + name
		var vehicles: int = floor.get("vehicles", []).size()
		var troops := Understrike11.infantry_on_floor(entrance, int(floor.id)).size()
		var line := floor_line(floor, troops, sim, _font(), row.end.x - 74.0 - (row.position.x + 54.0) - 4.0)
		if compact:
			_draw_row_compact(row, index, name, vehicles, troops, hostile, floor, icon, sel)
		else:
			if icon != null:
				draw_texture_rect(icon, Rect2(row.position + Vector2(30, 2), Vector2(20, 20)), false)
			_text(Vector2(row.position.x + 4, ry + 16), "B%d" % (index + 1), AMBER if sel else TEXT, 12, true)
			_text(Vector2(row.position.x + 54, ry + 11), name, TEXT if not hostile else Color("f0b0a8"), 10, true)
			_text(Vector2(row.position.x + 54, ry + 21), line, RED if hostile else DIM, 9)
		draw_circle(Vector2(row.end.x - 7, ry + ((rh - 2.0) * 0.5 if compact else 8.0)), 2.0 if compact else 3.0, _status_color(floor))
		# G11.1 works and stairs: an amber mark while crews dig, red for a fault; a red bar under the row when the main
		# stairs below this floor have collapsed
		var works: Array = floor.get("works", [])
		var mark_y := ry + (rh - 2.0) * 0.5 - 3.0 if compact else ry + 5
		var mark := 5.0 if compact else 6.0
		if works.any(func(work): return String(work.state) == "fault"):
			draw_rect(Rect2(row.end.x - 20, mark_y, mark, mark), Color(RED, 0.6 + 0.4 * absf(sin(t * 4.0))))
		elif works.any(func(work): return String(work.state) in ["digging", "fitting"]):
			draw_rect(Rect2(row.end.x - 20, mark_y, mark, mark), Color(AMBER, 0.6 + 0.4 * absf(sin(t * 2.0))))
		if floor.has("blockage"):
			draw_rect(cut_bar(row), RED)
			if not compact:
				_text(Vector2(row.end.x - 74, ry + 21), "stairs down cut", RED, 9)
	# lift cabin in the shaft
	var lift: Dictionary = entrance.get("understrike_lift", {})
	var depth := 0.0   # 0 = surface row, k = floor k (1-based)
	if not lift.is_empty():
		var target := 0
		for i in floors.size():
			if int(floors[i].id) == int(lift.get("floor_id", -1)):
				target = i + 1
		var p := clampf(float(lift.get("ticks", 0)) / float(lift.get("travel", Understrike11.TRAVEL_TICKS)), 0.0, 1.0)
		var f := 0.0
		if bool(lift.get("up", false)):
			f = 1.0 if lift.phase == "opening" else (p if lift.phase == "travelling" else 0.0)
		else:
			f = (1.0 - p) if lift.phase == "travelling" else (1.0 if lift.phase == "closing" else 0.0)
		depth = f * target
	var k0 := int(floorf(depth))
	var ch := minf(12.0, rh - 1.0)
	var cy := lerpf(_row_y(k0), _row_y(k0 + 1), depth - k0) + rh * 0.5 - ch * 0.5
	cy = clampf(cy, HEAD_H + 2.0, size.y - 14.0 if not g13() else size.y - ch - 1.0)
	draw_rect(Rect2(SHAFT_X - 4, cy, 9, ch), Color("4f6160"))
	draw_rect(Rect2(SHAFT_X - 4, cy, 9, ch), AMBER if not lift.is_empty() else STEEL, false, 1.0)
	if _first > 0:
		_text(Vector2(size.x - 40, HEAD_H + rh + 10), "▲ %d" % _first, DIM, 9)


## G13 header: the viewed bunker and its floors beside the switcher buttons (one per own bunker).
func _draw_header13(floor_count: int) -> void:
	var cur_id := int(entrance.get("id", -1))
	var title := "%s · %d/%d" % [_bunker_name(cur_id).to_upper(), floor_count, Understrike11.MAX_FLOORS]
	_text(Vector2(14, 15), title, TEXT, 10, true)
	var tw := _font(true).get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	var x0 := 14.0 + tw + 8.0
	if cur_id != _sw_for:
		_sw_for = cur_id
		_sw_page = -1
	var avail := Rect2(x0, 3.0, size.x - x0 - 4.0, Switcher13.BTN_H)
	var page := _sw_page if _sw_page >= 0 else Switcher13.page_of(bunkers, cur_id, avail.size.x)
	_sw_lay = Switcher13.layout(bunkers, cur_id, page, avail)
	var mouse := get_local_mouse_position()
	for b in _sw_lay.buttons:
		var r: Rect2 = b.rect
		var cur: bool = b.current
		draw_rect(r, Color("3b362b") if cur else (Color("26363d") if r.has_point(mouse) else Color("1a252b")))
		draw_rect(r, AMBER if cur else CONCRETE, false, 1.0)
		var lw := _font(true).get_string_size(String(b.label), HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		draw_string(_font(true), Vector2(r.position.x + (r.size.x - lw) * 0.5, r.position.y + 12.0), String(b.label), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, AMBER if cur else TEXT)
	for k in ["prev", "next"]:
		var r: Rect2 = _sw_lay[k]
		if r.size.x <= 0.0:
			continue
		var live: bool = int(_sw_lay.page) > 0 if k == "prev" else int(_sw_lay.page) < int(_sw_lay.pages) - 1
		draw_rect(r, Color("26363d") if r.has_point(mouse) and live else Color("1a252b"))
		draw_rect(r, CONCRETE, false, 1.0)
		draw_string(_font(true), Vector2(r.position.x + 4.0, r.position.y + 12.0), "<" if k == "prev" else ">", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, TEXT if live else Color(DIM, 0.5))


func _bunker_name(id: int) -> String:
	for b in bunkers:
		if int(b.id) == id:
			return String(b.name)
	return "Bunker"


## One-line row for a stack under COMPACT_H high: B-number, icon, module, vehicles / troops (the G13 15-floor stack).
func _draw_row_compact(row: Rect2, index: int, name: String, vehicles: int, troops: int, hostile: bool, floor: Dictionary, icon: Texture2D, sel: bool) -> void:
	var base := row.position.y + row.size.y * 0.5 + 3.5
	_text(Vector2(row.position.x + 4, base), "B%d" % (index + 1), AMBER if sel else TEXT, 9, true)
	var isz := minf(row.size.y - 1.0, 10.0)
	if icon != null:
		draw_texture_rect(icon, Rect2(row.position + Vector2(27, (row.size.y - isz) * 0.5), Vector2(isz, isz)), false)
	var info := bays_text(floor, true, sim) + (" %dt" % troops if troops > 0 else "")
	if String(floor.get("room", {}).get("type", "")) == "lab":
		info = lab_line(floor, troops)
	if String(floor.get("room", {}).get("type", "")) == "maglev_terminal":
		info = mag_line(floor, troops)
	if hostile:
		info = "RAID" if floor.has("raid") else "OCCUPIED"
	var iw := _font().get_string_size(info, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
	var info_x := row.end.x - 24.0 - iw
	draw_string(_font(), Vector2(info_x, base), info, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, RED if hostile else DIM)
	draw_string(_font(true), Vector2(row.position.x + 40, base), name, HORIZONTAL_ALIGNMENT_LEFT, maxf(10.0, info_x - row.position.x - 44.0), 9, TEXT if not hostile else Color("f0b0a8"))


## Top of the row for depth k (0 = surface row, k = floor Bk).
func _row_y(k: int) -> float:
	if k <= 0:
		return HEAD_H
	return HEAD_H + _row_h() * (k - _first)


func _status_color(floor: Dictionary) -> Color:
	if floor.has("raid") or floor.has("occupied_by"):
		return RED
	if int(floor.get("repair_ticks", 0)) > 0:
		return AMBER
	var room: Dictionary = floor.get("room", {})
	if room.is_empty():
		return STEEL
	if int(room.get("remaining_ticks", 0)) > 0 or not powered or not bool(room.get("enabled", true)):
		return AMBER
	return Color("8eb7a0")


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		match mb.button_index:
			MOUSE_BUTTON_LEFT:
				var sw_hit := Switcher13.hit(_sw_lay, mb.position) if g13() else {}
				if not sw_hit.is_empty():
					_switcher_click(sw_hit)
					accept_event()
					return
				for h in _hits:
					if (h.rect as Rect2).has_point(mb.position):
						if int(h.index) < 0:
							surface_picked.emit()
						else:
							floor_picked.emit(int(h.index))
						accept_event()
						return
			MOUSE_BUTTON_WHEEL_UP:
				_first = maxi(0, _first - 1)
				accept_event()
			MOUSE_BUTTON_WHEEL_DOWN:
				var n: int = entrance.get("understrike_floors", []).size()
				_first = clampi(_first + 1, 0, maxi(0, n + 1 - _rows_visible()))
				accept_event()


## G13: a switcher button. The HUD may connect bunker_picked; with nothing connected the stack asks the switch itself.
func _switcher_click(hit: Dictionary) -> void:
	if hit.has("page"):
		var page: int = int(_sw_lay.get("page", 0)) + int(hit.page)
		_sw_page = clampi(page, 0, int(_sw_lay.get("pages", 1)) - 1)
		queue_redraw()
		return
	var id := int(hit.bunker)
	if id == int(entrance.get("id", -1)):
		return
	if get_signal_connection_list("bunker_picked").is_empty():
		if switch != null and is_instance_valid(switch):
			switch.enter(id)
	else:
		bunker_picked.emit(id)


func _get_tooltip(at_position: Vector2) -> String:
	if not g13():
		return ""
	var h := Switcher13.hit(_sw_lay, at_position)
	if h.has("bunker"):
		return "Open %s." % String(h.name)
	if h.has("page"):
		return "More bunkers."
	return ""


## The second line of a floor's row. `room` is the width left of the words "stairs down cut"; with the stairs cut the count takes its short form when the long one would run into them.
static func floor_line(floor: Dictionary, troops: int, w: SimWorld, font: Font, room: float) -> String:
	if floor.has("raid") or floor.has("occupied_by"):
		return "RAID" if floor.has("raid") else "OCCUPIED"
	if String(floor.get("room", {}).get("type", "")) == "lab":   # G13 slice 6: a lab floor has no vehicle bays
		return lab_line(floor, troops)
	if String(floor.get("room", {}).get("type", "")) == "maglev_terminal":   # G13 slice 9: its bays are the trains'
		return mag_line(floor, troops)
	var line := bays_text(floor, false, w) + (" · %d troops" % troops if troops > 0 else "")
	if floor.has("blockage") and font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x > room:
		line = bays_text(floor, true, w) + (" · %dt" % troops if troops > 0 else "")
	return line


## G13 slice 6: how far a lab floor in the works is; then only its troops.
static func mag_line(floor: Dictionary, troops: int) -> String:   # G13 slice 9
	var left := int(floor.room.get("remaining_ticks", 0))
	return "ready in %d s" % ceili(left * SimWorld.DT) if left > 0 else "%d troops" % troops if troops > 0 else "trains"


static func lab_line(floor: Dictionary, troops: int) -> String:
	if floor.room.has("up13"):
		return "being built, %d %%" % SimWorld.FullFloor13.progress(floor)
	return "%d troops" % troops if troops > 0 else "research"


## The red bar of cut stairs lies in the gap under the row (it was drawn through the row's second line).
static func cut_bar(row: Rect2) -> Rect2:
	return Rect2(row.position.x, row.end.y, row.size.x, 2.0)


## B-245: bays taken (parked vehicles by their bay size, plus bays held for arriving ones) over the floor's vehicle spaces: the
## same sum the move order's "free vehicle bays" refusal uses (a Leviathan takes two).
static func bays_text(floor: Dictionary, bare := false, w: SimWorld = null) -> String:
	var cap: int = Floor11.vehicle_capacity(floor)
	var text := "%d/%d" % [mini(bays_taken(floor, w), cap), cap]
	return text if bare else text + " bays"


## B-339: the bays parked vehicles and arriving ones take. A vehicle that is on the floor already and still drives to the bay its trip holds counts once.
static func bays_taken(floor: Dictionary, w: SimWorld = null) -> int:
	var n: int = Understrike11.bays_used(floor) + Floor11.reserved_bays(floor)
	if w == null or not floor.has("net13_reserved"):
		return n
	var trips: Dictionary = w.sys_state.get("network13", {}).get("trips", {})
	for id in floor.net13_reserved:
		var uid := int((trips.get(id, {}) as Dictionary).get("unit_id", -1))
		if floor.get("vehicles", []).any(func(u): return int(u.id) == uid):
			n -= int(floor.net13_reserved[id])
	return n


## B-339: how many bays' worth of vehicles are over the floor's spaces: on their way across a full floor, they take no space of their own, so the
## count never reads "3 / 2".
static func bays_passing(floor: Dictionary, w: SimWorld = null) -> int:
	return maxi(0, bays_taken(floor, w) - Floor11.vehicle_capacity(floor))
