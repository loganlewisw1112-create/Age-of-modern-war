extends "res://tests/rail13_base.gd"
## G13 slice 9 LOG-05a on the screen: the maglev terminal in the bunker view (presentation/view/maglev_floor13.gd). Its approved pictures on one plan, moved under the screen, pointed at
## after every move, in every state; loaded in pieces and let go; nothing of it in the simulation, nothing for anybody else.

const Mod = preload("res://sim/systems/mag_modules13.gd")
const Maglev13 = preload("res://sim/systems/maglev13.gd")
const C9 = preload("res://sim/systems/content13_s9.gd")
const M = preload("res://presentation/view/maglev_floor13.gd")
const FFV = preload("res://presentation/view/full_floor_view13.gd")
const MagArt13 = preload("res://presentation/art/mag_art13.gd")
const APPROVED := "res://docs/g13/maglev/art/MANIFEST.json"
const SIZES := [Rect2(0, 48, 1280, 420), Rect2(0, 56, 1366, 460), Rect2(0, 56, 1600, 600), Rect2(0, 56, 1920, 754), Rect2(0, 64, 2560, 1100), Rect2(0, 80, 3840, 1700)]


func _mag() -> SimWorld:
	return _world({"maglev13": true})


## One more, empty floor under the bunker, as a finished dig leaves it.
func _deep(w: SimWorld, e: Dictionary) -> Dictionary:
	var depth: int = (e.understrike_floors as Array).size() + 1
	e.understrike_floors.append(Understrike._new_floor(w, e, depth, Understrike.rock_at(w, e.cell, depth)))
	e.understrike_floors[-1].vehicles = []
	return e.understrike_floors[-1]


## Two terminals and a lined link without track: [w, a, b, link id].
func _line() -> Array:
	var w := _mag()
	var bs := _bunkers(w, 2)
	for e in bs:
		Maglev13.build_now(w, e, _deep(w, e))
	var lid := _link(w, bs[0], bs[1], 12, false)
	w.sys_state.network13.links[lid].lined = true
	return [w, bs[0], bs[1], lid]


func _lay(link: int) -> Dictionary:
	return {"type": "rail13_lay", "issuer": 0, "link_id": link, "kind": "maglev"}


## A view of the deepest floor of `e`, not in the tree: nothing runs by itself.
func _look(w: SimWorld, e: Dictionary, rect := Rect2(0, 56, 1920, 754), fid := 0):
	MagArt13.shared()      # the lists are read here, in line
	M.movers = Callable()
	M.film = {}
	M.seen = {}
	var v = load("res://presentation/view/under_floor_view.gd").new()
	v.mv = {"_world": w}
	v.fid = fid
	v.entrance_id = int(e.id)
	v.floor_index = e.understrike_floors.size() - 1
	v.content_rect = rect
	v.visible = true
	M.read(w, e, v.floor_index, fid)
	v._fit_view()
	return v


func _built(w: SimWorld, T: Dictionary, keys := ["weapons", "storage", "air", "service", "heavy"]) -> void:
	for k in keys:
		Mod.finish(w, T, k)


func _go(v, id: String) -> void:
	check(M.jump(v, id), "jump to " + id)
	M.step(v, 100.0)


func _screen_of(v, part: String, f: float, r: float) -> Vector2:
	return v.position + M.px(M.canvas(part, f, r)) * v._scale


## [world, bunker, its terminal]
func _own() -> Array:
	var a := _line()
	return [a[0], a[1], Maglev13.terminal(a[0], int(a[1].id))]


# ---------------------------------------------------------------- what is drawn
func test_only_the_finished_terminal_is_drawn_and_only_for_its_owner() -> void:
	var w := _mag()
	var e: Dictionary = _bunkers(w, 1)[0]
	var f := _deep(w, e)
	f.room = {"id": w._new_id(), "type": C9.TERMINAL, "remaining_ticks": 100}
	check(not M.uses(f) and not FFV.uses(f, "hall"), "being built: the building site of every floor")
	f.room.full13 = C9.TERMINAL
	check(not M.uses(f), "also with its name already on it")
	Maglev13.build_now(w, e, f)
	check(M.uses(f) and FFV.uses(f, "hall") and FFV.uses(f, "rooms"), "finished: its own picture")
	check(not M.uses(e.understrike_floors[0]), "another floor is as before")
	var v = _look(w, e)
	check_eq(M.parts(), ["hall", "rooms", "throat"], "its owner sees hall, rooms and throat")
	M.read(w, e, v.floor_index, 1)
	check_eq([M.seen, M.parts(), M.near(v), M.words().tags + M.words().lines], [{}, [], [], []], "another side sees nothing of it, no words either")
	check_eq(M.point(v, v.content_rect.get_center()), {}, "and points at nothing")
	var T := Maglev13.terminal(w, int(e.id))
	e.owner = 1
	M.read(w, e, v.floor_index, 0)
	check_eq(M.seen, {}, "a captured terminal shows nothing to the one who lost it")
	M.read(w, e, v.floor_index, 1)
	check_eq(M.seen, {}, "nor to the captor")
	e.owner = 0
	T.owner = 1
	M.read(w, e, v.floor_index, 0)
	check_eq(M.seen, {}, "nor does another's terminal in a taken bunker")
	v.free()


func _approved(view: String) -> Dictionary:
	for i in JSON.parse_string(FileAccess.get_file_as_string(APPROVED)).items:
		if String(i.file).ends_with("/floors/floor_%s.webp" % view):
			return i
	return {}


func _rows(left: PackedVector2Array, r: Rect2) -> Array:
	var out: Array = []
	for y in range(0, int(r.size.y), 2):
		var x0 := int(r.size.x)
		var x1 := -1
		for x in range(0, int(r.size.x), 2):
			if Geometry2D.is_point_in_polygon(r.position + Vector2(x, y) + Vector2.ONE, left):
				x0 = mini(x0, x)
				x1 = x
		if x1 >= x0:
			out.append(Rect2i(x0, y, x1 - x0 + 2, 2))
	return out


## What the view hands to the canvas, put together by hand: each piece cut at its part's band as _put cuts it, held against the approved film by hash.
func test_the_drawn_floor_is_the_approved_one() -> void:
	var a := _own()
	_built(a[0], a[2])
	var v = _look(a[0], a[1])
	var art = MagArt13.new()
	art.threaded = false
	art.as_images = true
	art.clock_test = 1000
	art.open()
	for dir in MagArt13.MORE:
		art.add(dir)
	var was = MagArt13._shared
	MagArt13._shared = art
	art.pool.limit = 1024 * 1024 * 1024      # four films without letting go of anything, beside what other tests left in memory
	for part in M.PARTS:
		var rows := {}      # piece -> what of it lies in the band, two lines at a time
		var name: String = M.PARTS[part].view
		var item := _approved(name)
		var size: Vector2i = art.size_of(name)
		for k in [0, 14, 47]:
			M.film = {name: k}
			var im := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
			im.fill(M.BG)
			var at := M.corner(part)
			var cut := 0
			var got: Dictionary = art.pieces(name, M.actors(name, 3.0))
			check(got.ready, "%s, picture %d: all its pieces are there" % [part, k])
			for p in got.pieces:
				var r := Rect2(at + Vector2(p[1]), Vector2(p[2].size))
				var left := M._cut(part, r)
				if left.is_empty():
					cut += 1
				elif left.size() == 1:
					im.blend_rect(p[0], p[2], p[1])
				else:      # only what lies in the band
					if not rows.has(r):
						rows[r] = _rows(left, r)
					for q in rows[r]:
						im.blend_rect(p[0], Rect2i(p[2].position + q.position, q.size), p[1] + q.position)
			var h := HashingContext.new()
			h.start(HashingContext.HASH_SHA256)
			h.update(im.get_data())
			check_eq(h.finish().hex_encode(), String(item.frame_rgba_sha256[k]), "%s, picture %d: nothing of the approved floor is changed or cut off" % [part, k])
			if part == "hall":
				check(cut > 0, "the hall's empty ground beyond its band is left out (%d pieces)" % cut)
	M.film = {}
	MagArt13._shared = was
	v.free()


func test_the_parts_lie_apart_on_one_plan() -> void:
	MagArt13.shared()
	for p in M.PARTS:
		var g := Rect2(M.canvas(p, M.GROUND[p].position.x, M.GROUND[p].position.y), M.GROUND[p].size)
		for q in [g.position + Vector2.ONE, g.get_center(), g.end - Vector2.ONE]:
			check_eq(M.part_at(q), p, "%s holds its own ground" % p)
		for o in M.PARTS:
			if o != p:
				check(not g.intersects(Rect2(M.canvas(o, M.GROUND[o].position.x, M.GROUND[o].position.y), M.GROUND[o].size)), "%s and %s do not meet" % [p, o])
	check_eq(M.canvas("rooms", 50.0, 0.0).x, 50.0, "a door in the north wall leads straight up to its room")
	check_eq(M.metres(M.px(Vector2(77, 9))), Vector2(77, 9), "metres to px and back")
	check_eq(M.px(Vector2(77, 9)) * 1.0, MagArt13.shared().spot("maglev", 77.0, 9.0) - MagArt13.shared()._views.maglev.origin, "the reader's own measure")
	check_eq(M.px(Vector2(8, 12)), load("res://presentation/view/under_floor_view.gd").iso(2.0, 3.0), "and the bunker view's: 4 m a tile")


## The picture is the state: machines at rest, those of a module only when it is built; nobody and nothing moves by itself.
func test_nothing_moves_without_a_reason() -> void:
	var a := _own()
	var v = _look(a[0], a[1])
	var names := func(view: String, t: float) -> Array: return M.actors(view, t).map(func(q): return q[0])
	for view in ["maglev", "maglev_rooms", "maglev_throat"]:
		check_eq(M.actors(view, 0.0), M.actors(view, 1.7), view + ": it stands")
	var on: Array = names.call("maglev", 0.0)
	check(on.has("crane") and on.has("lift") and on.has("table_t1") and on.has("gates"), "the terminal's own machines are there")
	check(not on.any(func(n): return n.begins_with("train_") or n.begins_with("crew_") or n.begins_with("file_") or n.begins_with("parked_") or n.begins_with("cart")), "no train, vehicle or person: %s" % str(on))
	check(not on.any(func(n): return n.begins_with("srv_") or n.begins_with("wpn_") or n.begins_with("stk_") or n == "turntable"), "no machine of a module that is not built")
	check_eq(names.call("maglev_rooms", 0.0), [], "the rooms stand empty")
	check_eq(M.unbuilt(), ["weapons", "storage", "air"], "and dark")
	var dark := M._shades()
	for i in dark.size():
		for j in i:
			check(Geometry2D.intersect_polygons(dark[i], dark[j]).is_empty(), "no spot is darkened twice")
	for key in M.unbuilt():
		var mid: Vector2 = M.px(M.canvas("rooms", M.MODULE_ROOM[key].get_center().x, M.MODULE_ROOM[key].get_center().y))
		check(dark.any(func(d): return Geometry2D.is_point_in_polygon(mid, d)), "%s is dark" % key)
	for m in [["weapons", "wpn_"], ["storage", "stk_"], ["storage", "hb_"], ["air", "rewing_"], ["air", "turntable"]]:
		a[2].mods = {}
		_built(a[0], a[2], [m[0]])
		M.read(a[0], a[1], v.floor_index, 0)
		check(names.call("maglev_rooms", 0.0).any(func(n): return n.begins_with(m[1])), "%s brings %s" % m)
		check(not M.unbuilt().has(m[0]) and M.unbuilt().size() == 2, "%s: its room is lit, the others not" % m[0])
	_built(a[0], a[2])
	M.read(a[0], a[1], v.floor_index, 0)
	for view in ["maglev", "maglev_rooms", "maglev_heavy", "maglev_throat"]:
		check_eq(M.actors(view, 0.0), MagArt13.shared().rest(view), view + ": all built, all machines at rest as approved")
	v.free()


## Job V2's place: what moves takes the place of the same machine at rest, and the next picture is asked for ahead.
func test_what_moves_replaces_what_rests() -> void:
	var a := _own()
	_built(a[0], a[2])
	var v = _look(a[0], a[1])
	var asked: Array = []
	M.movers = func(view: String, t: float) -> Array:
		asked.append([view, snappedf(t, 0.001)])
		return [["lift", int(t * 12.0) % 48], ["doors_a1", 3], ["train_a1", 9]] if view == "maglev" else []
	var on := M.actors("maglev", 1.0)
	check_eq(on.filter(func(q): return q[0] == "lift"), [["lift", 12]], "one lift, the one that moves")
	check(on.has(["doors_a1", 3]) and not on.any(func(q): return q[0] == "rest_doors_a1") and on.any(func(q): return q[0] == "rest_doors_a2" or q[0] == "doors_a2"), "the open doors for the shut ones, on that track only")
	check(on.has(["train_a1", 9]) and on.any(func(q): return q[0] == "crane"), "a train comes in, the crane still rests")
	var guest: Array = MagArt13.shared().car("maglev", "nose_run", 60.0, 33.1)
	M.movers = func(_view: String, _t: float) -> Array: return [guest]
	check_eq(M.actors("maglev", 0.0).size(), MagArt13.shared().rest("maglev").size() + 1, "a guest replaces nobody")
	M.movers = func(view: String, t: float) -> Array:
		asked.append([view, snappedf(t, 0.001)])
		return []
	asked.clear()
	M._asked.clear()
	M._ahead(MagArt13.shared(), "maglev", 2.0)
	check_eq(asked, [["maglev", snappedf(2.0 + 1.0 / 12.0, 0.001)]], "the next picture of the film is asked for")
	M._ahead(MagArt13.shared(), "maglev", 2.01)
	check_eq(asked.size(), 1, "once for each picture")
	M._ahead(MagArt13.shared(), "maglev", 2.09)
	check_eq(asked.size(), 2, "and again for the one after")
	M.movers = Callable()
	v.free()


# ---------------------------------------------------------------- moving
func test_the_scale_is_every_floors_and_the_place_is_the_views() -> void:
	var a := _own()
	_built(a[0], a[2])
	var before: String = a[0].state_hash()
	for rect in SIZES:
		var v = _look(a[0], a[1], rect)
		var s: float = v._scale
		v._fit()
		check_eq(v._scale, s, "%s: full game scale, as every floor" % rect)
		v._fit_view()
		var seen_at := {}
		for j in M.JUMPS:
			_go(v, j[0])
			var p := _screen_of(v, j[2], j[3].x, j[3].y)
			check(p.distance_to(rect.get_center()) <= 1.0, "%s, %s: in the middle of the screen (%s)" % [rect, j[1], p])
			seen_at[v.position] = true
		check_eq(seen_at.size(), M.JUMPS.size(), "each jump goes somewhere else")
		for n in range(2, 13):      # every scale of a floor: the middle of a screen px never lies on the border of two px of a picture
			v.maglev_pan.zoom = n * 0.25
			v._fit_view()
			var near := 1.0
			for x in 24:
				var q: Vector2 = (Vector2(x + 0.5, x + 0.5) - v.position) / v._scale
				near = minf(near, minf(q.distance_to(Vector2(roundf(q.x), q.y)), q.distance_to(Vector2(q.x, roundf(q.y)))))
			check(near > 0.02, "%s, scale %s: %.3f px beside a border" % [rect, v._scale, near])
		v.free()
	check_eq(a[0].state_hash(), before, "the simulation knows nothing of it")
	check(not str(a[0].sys_state.maglev13).contains("pan"), "no place in the terminal's record")


func test_moves_glide_and_never_leave_the_floor() -> void:
	var a := _own()
	var v = _look(a[0], a[1])
	var from: Vector2 = v.maglev_pan.at
	M.jump(v, "lift")
	var goal: Vector2 = v.maglev_pan.goal
	var last := from.distance_to(goal)
	var steps := 0
	while v.maglev_pan.at != goal and steps < 200:
		M.step(v, 1.0 / 60.0)
		var d: float = v.maglev_pan.at.distance_to(goal)
		check(d < last, "nearer with every picture")
		check(last - d < from.distance_to(goal) * 0.2, "and no jump")
		last = d
		steps += 1
	check(steps > 20 and steps < 120, "it takes %d pictures, a second or two" % steps)
	for by in [Vector2(9000, 0), Vector2(-9000, 0), Vector2(0, 9000), Vector2(0, -9000), Vector2(9000, 9000)]:
		for i in 5:
			M.push(v, by, true)
		M.step(v, 0.1)
		var c := M.point(v, v.content_rect.get_center() + Vector2(0, 1 if by.y <= 0 else -1))
		var m := M.metres(v.maglev_pan.at)
		check(M.parts().any(func(p): return (M.PARTS[p].box as Rect2).grow(0.1).has_point(m)), "pushed by %s the middle of the screen is still on the floor: %s %s" % [by, m, c])
	check(not M.jump(v, "heavy"), "no heavy strip yet")
	check_eq(M.jumps().filter(func(j): return j.why != "").map(func(j): return j.id), ["heavy"], "and the button can say why")
	M.look_at(v, M.px(M.canvas("heavy", 90, 140)), true)
	check(M.metres(v.maglev_pan.at).y <= 116.1, "nor can one look into the rock where it would be")
	_built(a[0], a[2])
	M.read(a[0], a[1], v.floor_index, 0)
	check(M.jump(v, "heavy"), "built: one can")
	v.free()


func _key(code: int, down := true) -> InputEventKey:
	var k := InputEventKey.new()
	k.keycode = code
	k.physical_keycode = code
	k.pressed = down
	return k


func _button(index: int, at: Vector2, down := true) -> InputEventMouseButton:
	var b := InputEventMouseButton.new()
	b.button_index = index
	b.position = at
	b.pressed = down
	return b


func _motion(at: Vector2, by: Vector2, mask := MOUSE_BUTTON_MASK_MIDDLE) -> InputEventMouseMotion:
	var m := InputEventMouseMotion.new()
	m.position = at
	m.relative = by
	m.button_mask = mask
	return m


func test_the_middle_button_the_arrows_and_the_edge_move_it() -> void:
	var a := _own()
	for rect in [SIZES[0], SIZES[3], SIZES[5]]:
		var v = _look(a[0], a[1], rect)
		_go(v, "yard")
		var mid: Vector2 = rect.get_center()
		var before := M.point(v, mid)
		v._unhandled_input(_button(MOUSE_BUTTON_MIDDLE, mid))
		v._unhandled_input(_motion(mid + Vector2(120, -60), Vector2(120, -60)))
		M.step(v, 0.0)
		var after := M.point(v, mid + Vector2(120, -60))
		check(Vector2(after.f - before.f, after.r - before.r).length() < 0.3, "scale %s: the ground stays under the hand" % v._scale)
		v._unhandled_input(_motion(mid, Vector2(-30, 0), 0))
		check(not v.maglev_pan.drag, "let go outside the window: it hangs no longer")
		v._unhandled_input(_button(MOUSE_BUTTON_MIDDLE, mid, false))
		v._unhandled_input(_button(MOUSE_BUTTON_MIDDLE, Vector2(mid.x, rect.end.y + 40)))
		check(not v.maglev_pan.drag, "pressed on the panel below it moves nothing")
		v.free()
	var v = _look(a[0], a[1])
	check(M.input(v, _key(KEY_LEFT)) and v.maglev_pan.keys.has(KEY_LEFT), "an arrow is held")
	check(M.input(v, _key(KEY_LEFT, false)) and v.maglev_pan.keys.is_empty(), "and let go")
	M.input(v, _key(KEY_UP))
	var was: Vector2 = v.maglev_pan.goal
	M.step(v, 0.1)
	check(v.maglev_pan.keys.is_empty() and v.maglev_pan.goal == was, "a key whose release was never heard is not held for ever")
	for c in [[KEY_LEFT, Vector2.LEFT], [KEY_RIGHT, Vector2.RIGHT], [KEY_UP, Vector2.UP], [KEY_DOWN, Vector2.DOWN]]:
		check_eq(M.WAY[c[0]], c[1], "arrow %s" % c[1])
	check(not M.input(v, _key(KEY_S)) and not M.input(v, _key(KEY_PAGEUP)) and not M.input(v, _button(MOUSE_BUTTON_LEFT, Vector2(500, 300))), "the other keys and buttons do what they do on every floor")
	v.floor_index = 0
	v._unhandled_input(_button(MOUSE_BUTTON_MIDDLE, Vector2(900, 400)))
	check(not v.maglev_pan.drag, "another floor does not move")
	v.free()


func test_the_place_is_kept_for_each_floor_and_back_rooms_leads_to_the_rooms() -> void:
	var a := _line()
	var v = _look(a[0], a[1])
	var told := [0]
	v.selection_changed.connect(func(_s): told[0] += 1)
	_go(v, "lift")
	var there: Vector2 = v.position
	v.set_floor(0)
	v._fit_view()
	v._fit()
	var plain: Vector2 = v.position
	v._fit_view()
	check_eq(v.position, plain, "a plain floor lies as before")
	v.set_floor(a[1].understrike_floors.size() - 1)
	M.read(a[0], a[1], v.floor_index, 0)
	v._fit_view()
	check_eq(v.position, there, "back on the terminal one looks where one looked")
	v.entrance_id = int(a[2].id)      # the other bunker's terminal has a place of its own
	M.read(a[0], a[2], v.floor_index, 0)
	v._fit_view()
	check(v.position != there, "the other terminal opens where every terminal opens")
	_go(v, "crane")
	v.entrance_id = int(a[1].id)
	M.read(a[0], a[1], v.floor_index, 0)
	v._fit_view()
	check_eq(v.position, there, "and the first is still where it was left")
	v.view_mode = "rooms"
	v._fit_view()
	M.step(v, 100.0)
	check_eq(M.point(v, v.content_rect.get_center()).part, "rooms", "Back Rooms goes there")
	v.view_mode = "hall"
	v._fit_view()
	M.step(v, 100.0)
	check_eq(M.point(v, v.content_rect.get_center()).part, "hall", "and Hall goes back")
	told[0] = 0
	_go(v, "rooms")
	check_eq([v.view_mode, told[0]], ["rooms", 1], "moved there by hand, the button knows")
	v.free()


func test_the_overview_map() -> void:
	var a := _own()
	_built(a[0], a[2])
	var v = _look(a[0], a[1], SIZES[5])
	check(v._scale != 1.0, "at another scale than 1: %s" % v._scale)
	_go(v, "crane")
	var o := M.overview(v)
	check_eq(o.parts.map(func(p): return p.id), ["hall", "rooms", "throat", "heavy"], "every part")
	for p in o.parts:
		for q in p.outline:
			check((o.bounds as Rect2).grow(0.1).has_point(q), "%s lies on the map" % p.id)
	check((o.window as Rect2).has_point(o.at) and (o.window as Rect2).size.is_equal_approx(v.content_rect.size / v._scale), "the window is what the screen shows")
	M.look_at(v, o.parts[1].outline[0].lerp(o.parts[1].outline[2], 0.5))
	M.step(v, 100.0)
	check_eq(M.point(v, v.content_rect.get_center()).part, "rooms", "a click on the map goes there")
	M.show_at(v, 181, 15)
	M.step(v, 100.0)
	check_eq(M.place_at(M.point(v, v.content_rect.get_center())), "substation", "an alert shows its place")
	v.free()


# ---------------------------------------------------------------- pointing
## At every window size, after every jump and after a push: the middle of each place on the screen is that place; hover, click and outline agree.
func test_a_click_hits_the_right_place_after_every_move() -> void:
	var a := _own()
	_built(a[0], a[2])
	for rect in SIZES:
		var v = _look(a[0], a[1], rect)
		var hit := {}
		for j in M.JUMPS:
			_go(v, j[0])
			for push in [Vector2.ZERO, Vector2(-133, 71)]:
				M.push(v, push, true)
				M.step(v, 0.0)
				for id in ["A1:0", "A1:5", "A2:2", "A2:5"] + M.PLACES.map(func(p): return p[0]):
					var where := M.rect_of(id)
					var spots: Array = [(where[1] as Rect2).get_center()]
					if id in ["A1", "A2", "BY", "troughs", "spmt"]:
						spots = [Vector2((where[1] as Rect2).end.x - 5.0, (where[1] as Rect2).get_center().y)]      # their middle has bays, gantry and tubes on it
					if id == "crossing":
						spots = [Vector2(136, 5)]
					for c in spots:
						var at := _screen_of(v, where[0], c.x, c.y)
						if not rect.has_point(at):
							continue
						var got := M.place_at(M.point(v, at))
						if got != id:
							check(false, "%s after %s: %s is hit as %s" % [rect, j[0], id, got])
						hit[id] = true
						var area: String = v._area_at(v.cell_of((at - v.position) / v._scale))
						check_eq(area, id if id in ["lift", "stairs"] else "mag:" + id, "hover")
		check_eq((["A1:0", "A1:5", "A2:2", "A2:5"] + M.PLACES.map(func(p): return p[0])).filter(func(id): return not hit.has(id)), [], "%s: every place was on the screen once" % rect)
		v.free()


func test_a_click_chooses_a_place_and_keeps_the_units() -> void:
	var a := _own()
	var v = _look(a[0], a[1])
	var told: Array = []
	v.maglev_picked.connect(func(what): told.append(what))
	v.selection = [77]
	_go(v, "west_bays")
	var at := _screen_of(v, "hall", 20.0, 30.0)
	v._drag_from = at
	v._finish_select(at, false)
	check_eq(told, [{"kind": "place", "id": "A1:0", "building_id": int(a[1].id), "floor_id": int(a[1].understrike_floors[-1].id)}], "bay 1 of track A1")
	check_eq([v.selection, v.maglev_pan.picked], [[77], "A1:0"], "the unit stays selected")
	check(not M.input(v, _key(KEY_ESCAPE)), "Escape first gives up the units")
	v.selection = []
	check(M.input(v, _key(KEY_ESCAPE)) and v.maglev_pan.picked == "" and told[-1] == {}, "then the place")
	v._drag_from = at
	v._finish_select(at, false)
	var free := _screen_of(v, "hall", 60.0, 8.0)
	v._drag_from = free
	v._finish_select(free, false)
	check_eq([told[-1], v.maglev_pan.picked], [{}, ""], "a click on open ground gives it up")
	v.hover_id = 5
	v._drag_from = at
	v._finish_select(at, false)
	check_eq([v.selection, v.maglev_pan.picked], [[5], ""], "a unit that stands there goes first")
	check(M.hover_text("mag:A1:5").contains("aircraft crane") and M.hover_text("mag:A2:5").contains("vehicles"), "names of the bays")
	check_eq(M.hover_text("mag:storage"), "Storage module  ·  not built", "hover says what is missing")
	v.hover_area = "mag:T1"
	v.hover_id = -1
	check_eq(v.hover_text(), "Transfer table T1", "through the view")
	v.free()


func test_an_order_beyond_the_floor_grid_goes_nowhere() -> void:
	var a := _own()
	var v = _look(a[0], a[1])
	var sent: Array = []
	v.command_requested.connect(func(c): sent.append(c))
	v.selection = [5]
	v._order("move", Vector2(40.0, 20.0))
	check_eq(sent, [], "not to the edge of the small grid instead")
	v._order("move", Vector2(9.0, 5.0))
	check_eq(sent.size(), 1, "inside it as ever")
	v.free()


# ---------------------------------------------------------------- states
func test_the_state_on_the_screen() -> void:
	var a := _line()
	var w: SimWorld = a[0]
	var e: Dictionary = a[1]
	var T := Maglev13.terminal(w, int(e.id))
	var f: Dictionary = e.understrike_floors[-1]
	var v = _look(w, e)
	var lines := func() -> String:
		M.read(w, e, v.floor_index, 0)
		return " | ".join(M.words().lines.map(func(l): return l[0]) + M.words().tags.map(func(l): return l[1]))
	check(lines.call().contains("NO MAGLEV LINE YET"), "waiting for its first line")
	check_eq([M.tint(), M.rubble()], [Color.WHITE, 0], "bright and whole")
	do_cmd(w, 0, _lay(a[3]))
	_run(w, 40)
	var track: Dictionary = w.sys_state.rail13.tracks[a[3]]
	check(not lines.call().contains("NO MAGLEV LINE YET") and not lines.call().contains("CUT"), "a line is laid")
	check_eq(M.seen.links.size(), 1, "one link")
	check_eq(M.seen.links[0].side, Maglev13.throat(track, int(e.id)), "at its side")
	track.cut = [3]
	check(lines.call().contains("CUT OFF"), "its only line cut: cut off (%s)" % lines.call())
	var more := track.duplicate(true)
	more.cut = []
	w.sys_state.rail13.tracks[99999] = more
	check(lines.call().contains("LINE CUT  ·  ") and not lines.call().contains("CUT OFF"), "one of two cut: it says which")
	w.sys_state.rail13.tracks.erase(99999)
	track.cut = []
	T.hp = C9.TERMINAL_HP * 60 / 100
	check(lines.call().contains("TERMINAL DAMAGED  ·  60% left"), "damaged: %s" % lines.call())
	check_eq(M.rubble(), 4, "with rubble by its damage")
	T.hp = C9.TERMINAL_HP * 10 / 100
	lines.call()
	check_eq(M.rubble(), 9, "more of it")
	T.hp = C9.TERMINAL_HP
	T.sub.hp = 0
	check(lines.call().contains("SUBSTATION  ·  wrecked"), "the substation is wrecked")
	T.sub.hp = C9.SUB_HP
	T.sub.trip_until = w.tick + 50
	check(lines.call().contains("SUBSTATION  ·  tripped"), "or has tripped")
	T.sub.trip_until = 0
	f.room.cut13 = true
	lines.call()
	check_eq([M.seen.state, M.tint()], ["shutdown", M.DARK], "cut in a shortage: dark")
	f.room.erase("cut13")
	var gens: Array = e.understrike_floors.filter(func(q): return String(q.get("room", {}).get("type", "")) == "power")
	for q in gens:
		q.room.remaining_ticks = 50
	e.power = 0
	f.occupied_by = 1
	lines.call()
	check_eq([M.seen.state, M.seen.held, M.tint()], ["emergency", true, M.HELD], "held by raiders")
	f.erase("occupied_by")
	f.repair_ticks = 100
	lines.call()
	check_eq([M.tint(), M.rubble()], [M.HELD, M.RUBBLE.size()], "being restored: rubble everywhere")
	f.erase("repair_ticks")
	T.jobs.append({"what": "storage", "left": 25, "total": 100, "paid": {}, "pause": ""})
	check(lines.call().contains("STORAGE MODULE  ·  being built, 75%"), "a module being built: %s" % lines.call())
	T.jobs.clear()
	Maglev13.lose_terminal(w, int(e.id), 1, "gone")
	f.room = {}
	lines.call()
	check(M.seen.is_empty() and not M.uses(f), "wrecked: the floor is an empty one")
	first_error = ""
	v.free()


## Rubble lies on free ground: not on a track, in a ramp, on a lift, in a bay.
func test_rubble_lies_where_nothing_drives() -> void:
	for p in M.RUBBLE:
		check_eq(M.place_at({"part": "hall", "f": p.x, "r": p.y}), "", "rubble at %s" % p)


# ---------------------------------------------------------------- the view reads only a copy
func test_the_copy_holds_nothing_of_the_world() -> void:
	var a := _line()
	do_cmd(a[0], 0, _lay(a[3]))
	_run(a[0], 5)
	var v = _look(a[0], a[1])
	var was := str(M.seen)
	var T := Maglev13.terminal(a[0], int(a[1].id))
	T.hp = 7
	T.mods.storage = {"hp": 1}
	T.sub.hp = 0
	a[1].understrike_floors[-1].occupied_by = 1
	a[0].sys_state.rail13.tracks[a[3]].cut = [1]
	check_eq(str(M.seen), was, "the copy is as it was taken")
	var before: String = a[0].state_hash()
	for i in 3:
		M.prop_items(v, a[1].understrike_floors[-1], null, {}, i * 0.4, Color.WHITE)      # no world, no bunker: it does not need them
		M.step(v, 0.1)
		M.words()
		M.overview(v)
	check_eq(str(M.seen), was, "drawing takes nothing from the world")
	check_eq(a[0].state_hash(), before, "and changes nothing")
	v.free()


class Busy:
	extends RefCounted
	var _world = null
	var free := true
	func world_readable() -> bool:
		return free


func test_nothing_is_read_while_a_step_runs() -> void:
	var a := _own()
	var v = _look(a[0], a[1])
	var mv := Busy.new()
	mv._world = a[0]
	v.mv = mv
	M.pump(v)
	check_eq(int(M.seen.hp), 100, "at rest it is read")
	a[2].hp = C9.TERMINAL_HP / 2
	mv.free = false
	M.pump(v)
	check_eq(int(M.seen.hp), 100, "while the rules run the old copy stays")
	mv.free = true
	M.pump(v)
	check_eq(int(M.seen.hp), 50, "then the new one")
	v._on_hand_over([])
	check_eq(int(M.seen.hp), 50, "the hand-over reads too")
	v.fid = 1
	v._on_hand_over([])
	check(M.seen.is_empty(), "for the player at the screen only")
	v.fid = 0
	v._on_hand_over([])
	v.floor_index = 0
	M.pump(v)
	check(M.seen.is_empty(), "another floor: nothing is held")
	v.free()


# ---------------------------------------------------------------- pictures in memory
## A reader of its own in the shared place, with workers as in the game, whose clock the test moves.
func _fresh():
	MagArt13._shared = null
	M._opening = []
	M._ticked = -1


func test_loaded_in_pieces_and_let_go() -> void:
	var was = MagArt13.shared()
	_fresh()
	check(M.reader() == null, "the lists are read by a worker: the first question does not wait")
	var t0 := Time.get_ticks_msec()
	while M.reader() == null and Time.get_ticks_msec() - t0 < 10000:
		OS.delay_msec(2)
	var art = M.reader()
	check(art != null and MagArt13._shared == art and art.views() == was.views() and art.views().size() > 4, "then it is the one reader of the game, with every list: %d" % (0 if art == null else art.views().size()))
	check_eq(int(art.stats().bytes), 0, "without a picture")
	art.as_images = true
	art.clock_test = 1000
	var a := _own()
	_built(a[0], a[2])
	M.read(a[0], a[1], a[1].understrike_floors.size() - 1, 0)
	var v = load("res://presentation/view/under_floor_view.gd").new()
	v.mv = {"_world": a[0]}
	v.entrance_id = int(a[1].id)
	v.floor_index = a[1].understrike_floors.size() - 1
	v.content_rect = Rect2(0, 48, 1280, 420)
	v.visible = true
	v._fit_view()
	_go(v, "lift")
	check(not M.near(v).has("throat"), "the throat is far from the terminal lift: %s" % str(M.near(v)))
	t0 = Time.get_ticks_msec()
	var turns := 0
	var whole := false
	while not whole and Time.get_ticks_msec() - t0 < 20000:
		M._ticked = -1
		M.pump(v)
		whole = true
		for part in M.near(v):
			whole = art.want(M.PARTS[part].view, M.actors(M.PARTS[part].view, 0.0)) and whole
		turns += 1
		OS.delay_msec(1)
	check(whole and turns > 5, "whole after %d turns" % turns)
	check(art._live.keys().all(func(k): return not String(k).begins_with("maglev_throat/")), "what is not near is not read")
	var held := int(art.stats().bytes)
	check(held > 20 * 1024 * 1024 and held < 96 * 1024 * 1024, "%d MB held, under the goal of 96" % (held / 1048576))
	v.visible = false
	for i in 4:
		M._ticked = -1
		M.pump(v)
	check(int(art.stats().bytes) == held, "a quick look elsewhere loses nothing")
	art.clock_test += MagArt13.STILL_MS + 1
	for i in 4:
		M._ticked = -1
		M.pump(v)
	check_eq([int(art.stats().bytes), int(art.stats().chunks), art.busy()], [0, 0, false], "closed: everything is let go")
	var n: int = art._ticks
	M._ticked = -1
	M.pump(v)
	check_eq(art._ticks, n, "and then nothing runs any more")
	v.visible = true
	M.pump(v)
	n = art._ticks
	M.tick_art()
	check_eq(art._ticks, n, "two who draw from it count one picture, not two")
	v.free()
	MagArt13._shared = was


func test_no_work_is_left_when_the_view_goes() -> void:
	var was = MagArt13._shared
	_fresh()
	M.reader()
	var a := _own()
	var v = load("res://presentation/view/under_floor_view.gd").new()
	v.free()
	check(M._opening.is_empty(), "the lists' worker is waited for")
	while M.reader() == null:
		OS.delay_msec(1)
	var art = M.reader()
	M.read(a[0], a[1], a[1].understrike_floors.size() - 1, 0)
	art.want("maglev", M.actors("maglev", 0.0))
	check(art.busy(), "pictures are being read")
	var ids: Array = art._jobs.values().filter(func(j): return not j.has("todo") and int(j.get("id", -1)) >= 0).map(func(j): return int(j.id))
	check(not ids.is_empty(), "by workers: %d" % ids.size())
	v = load("res://presentation/view/under_floor_view.gd").new()
	v.free()
	Engine.print_error_messages = false      # asking after a finished worker is an error, and the answer
	check(ids.all(func(id): return WorkerThreadPool.wait_for_task_completion(id) == ERR_INVALID_PARAMETER), "each worker was waited for")
	Engine.print_error_messages = true
	check(not art.busy() and int(art.stats().bytes) == 0 and M.seen.is_empty(), "the view gone: no worker, no picture, no copy")
	MagArt13._shared = was


func test_one_budget_with_the_air_wing() -> void:
	var was = MagArt13._shared
	_fresh()
	while M.reader() == null:
		OS.delay_msec(1)
	var air = M.AirArt13.shared()
	var had: int = air._bytes
	air._bytes = 40 * 1024 * 1024
	check_eq(M.reader().pool.used(), 40 * 1024 * 1024, "the air wing's pictures count")
	air._bytes = had
	M.reader()
	check_eq((M.reader().pool._of as Array).size(), 2, "joined once")
	var kept: Dictionary = air._live
	var clock: int = air.clock_test
	var mb := 1024 * 1024
	air.clock_test = 100000
	air._live = {"left long ago": {"bytes": 30 * mb, "used": 91000}, "left just now": {"bytes": 30 * mb, "used": 99000}, "on the screen": {"bytes": 36 * mb, "used": 100000}}
	air._bytes = 96 * mb
	var pool = M.reader().pool
	check(pool.room(40 * mb, M.reader()._give), "a terminal opened after an air floor gets its room at once")
	check_eq(air._live.keys(), ["left just now", "on the screen"], "from the picture unseen for longest")
	check_eq(air._bytes, 66 * mb, "and the air wing's own count is right")
	check(not pool.room(100 * mb, M.reader()._give), "but not for more than there is")
	check_eq(air._live.keys(), ["on the screen"], "what is being drawn stays")
	air._live = kept
	air._bytes = had
	air.clock_test = clock
	MagArt13._shared = was


# ---------------------------------------------------------------- the view's own passes
## The G12 hall's walls, posts, front edge, lamps and labels of bays stay away; the lift's cabin and the units stay.
func test_nothing_of_the_plain_hall_is_drawn_over_it() -> void:
	var a := _own()
	var v = _look(a[0], a[1])
	v._load_art()
	v._cabin = {"visible": true, "here": true, "z": 0.0}
	var floor: Dictionary = a[1].understrike_floors[-1]
	v._frame_look(floor)
	var items: Array = v._object_items(floor)
	var sprites: Array = items.filter(func(i): return String((i[1] as Callable).get_method()) == "_sprite").map(func(i): return (i[1] as Callable).get_bound_arguments()[0])
	check_eq(sprites, ["lift_cabin"], "of the G12 pictures only the cabin that stands there")
	check_eq(items.filter(func(i): return float(i[0]) == -1000.0).size(), M.near(v).size(), "one band of machines for each part near the screen")
	check(items.any(func(i): return float(i[0]) == -900.0), "the rooms that are not built lie in the dark")
	v.maglev_pan.picked = "T1"
	check(v._object_items(floor).any(func(i): return float(i[0]) == -800.0), "the chosen place is marked")
	a[2].hp = C9.TERMINAL_HP / 2
	M.read(a[0], a[1], v.floor_index, 0)
	check_eq(v._object_items(floor).filter(func(i): return String((i[1] as Callable).get_method()) == "_sprite" and (i[1] as Callable).get_bound_arguments()[0] == "cn_rubble").size(), 5, "rubble among the units")
	v.free()
