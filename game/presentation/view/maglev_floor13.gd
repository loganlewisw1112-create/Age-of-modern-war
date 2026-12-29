extends RefCounted
## G13 slice 9 LOG-05a: the maglev terminal on the bunker screen, from the approved pictures (art/mag_art13.gd loads and frees them).
## The floor is wider than the screen, so it alone moves under it (owner's view decision B and navigation decision C): at the scale of every other floor, by arrows, the
## screen's edge, the middle button and jumps, always gliding. Its four approved pictures lie on ONE plan, so that a move goes from one to the other: the hall, behind its
## north wall the rooms, west of it the throat, south of it the heavy strip (once built). Between them lies rock: PARTS says how far each is moved out of its true place.
##
## The picture is the state: the machines stand at rest, and only what `movers` names moves. What stands on the floor besides, vehicles and squads of the G12 floor grid, is
## drawn by under_floor_view over the machines. Nothing here reads the world while the rules run: read() copies what is needed when it rests, everything else uses `seen`.
## Where the player looks is held by the view (Pan) and nowhere else.
##
## FOR JOB V2 (trains, vehicles, tables, lift, grid): set `movers`, see there; sprites of your own: maglev_yard13.items (each [depth in tiles, Callable], drawn above the machines and
## sorted with the units); read(): call goes to maglev_yard13.read. canvas(part, f, r) says where metres of the hall lie on the plan. if you draw maglev pictures elsewhere (link, throat): reader() and tick_art().
## FOR JOB V3 (page, cards, overview map, alerts): jumps, jump, overview, look_at, show_at, pick (signal maglev_picked of the view), words, seen.

const MagArt13 = preload("res://presentation/art/mag_art13.gd")
const AirArt13 = preload("res://presentation/art/air_art13.gd")
const Yard = preload("res://presentation/view/maglev_yard13.gd")
const CameraRig = preload("res://presentation/view/camera_rig.gd")
const FullFloor13 = preload("res://sim/systems/fullfloor13.gd")
const C9 = preload("res://sim/systems/content13_s9.gd")

const TERMINAL := "maglev_terminal"
const BG := Color("0b0f12")            # the pictures' own ground
const PX := Vector2(8, 4)              # px of a metre: x = (f - r) * 8, y = (f + r) * 4, as every bunker floor (4 m a tile)

## view: its name in MagArt13; at: metres of the plan where the picture's own metres begin; box: where the middle of the screen may go, joined to the hall's;
## f, r: the band of the plan that is this picture's. A picture is cut off there: beyond it holds only its empty ground, which would cover its neighbour.
const PARTS := {
	"hall": {"view": "maglev", "at": Vector2(0, 0), "box": Rect2(0, 0, 192, 116), "f": [-36.0, 9999.0], "r": [-36.5, 124.6]},
	"rooms": {"view": "maglev_rooms", "at": Vector2(12, -128), "box": Rect2(12, -128, 140, 132), "f": [-9999.0, 9999.0], "r": [-9999.0, -36.5]},
	"throat": {"view": "maglev_throat", "at": Vector2(-258, 24), "box": Rect2(-258, 24, 262, 92), "f": [-9999.0, -36.0], "r": [-36.5, 9999.0]},
	"heavy": {"view": "maglev_heavy", "at": Vector2(0, 161), "box": Rect2(0, 112, 192, 89), "f": [-36.0, 9999.0], "r": [124.6, 9999.0]},
}
const GROUND := {"hall": Rect2(0, 0, 192, 116), "rooms": Rect2(12, -64, 144, 78), "throat": Rect2(-200, 24, 212, 92), "heavy": Rect2(0, 116, 192, 36)}      # metres of the hall a picture's ground covers
const AHEAD := 200.0                   # px round the screen from which a picture is loaded; PROVISIONAL

## The owner's five jumps, and one to each of the other pictures. Metres of the hall.
const JUMPS := [["west_bays", "West bays", "hall", Vector2(50, 56)], ["crane", "Aircraft crane", "hall", Vector2(114, 30)], ["yard", "Yard", "hall", Vector2(100, 76)],
	["lift", "Terminal lift", "hall", Vector2(172, 57)], ["heavy", "Heavy strip", "heavy", Vector2(96, 134)], ["rooms", "Rooms", "rooms", Vector2(84, -30)], ["throat", "Throat", "throat", Vector2(-100, 66)]]

const WAY := {KEY_LEFT: Vector2.LEFT, KEY_RIGHT: Vector2.RIGHT, KEY_UP: Vector2.UP, KEY_DOWN: Vector2.DOWN}
const OFF_EDGE := Vector2(0.125, 0.125)      # screen px, see lies_at
const GLIDE := 7.0                     # how fast a move settles (1 / s); PROVISIONAL
const MODULE_ACTORS := {"wpn_": "weapons", "stk_": "storage", "hb_": "storage", "srv_": "service", "turntable": "air", "rewing_": "air", "parts_": "air", "cradle": "air"}
## The room of a module: metres of the hall. The service point stands in the hall.
const MODULE_ROOM := {"weapons": Rect2(16, -18, 22, 18), "storage": Rect2(44, -36, 42, 36), "air": Rect2(90, -64, 62, 64), "service": Rect2(142, 53.5, 23, 6.5)}
const TALL := {"weapons": 14.0, "storage": 18.0, "air": 14.0}      # metres what stands in the room reaches up
const BESIDE := {"weapons": 5.0, "storage": 18.0, "air": 4.0}      # the same where the next room begins

## What can be pointed at: [id, name, part, metres of the hall]; the first that holds the point. From docs/g13/maglev/layout_v7.json.
const PLACES := [
	["lift", "Main lift", "hall", Rect2(4, 4, 16, 16)], ["stairs", "Main stairs", "hall", Rect2(4, 36, 8, 12)],
	["terminal_lift", "Terminal lift", "hall", Rect2(170, 45, 16, 24)], ["substation", "Power substation", "hall", Rect2(172, 12, 18, 6.5)],
	["service", "Vehicle service point", "hall", Rect2(142, 53.5, 23, 6.5)], ["booth", "Control booth", "hall", Rect2(4, 54, 12, 6)],
	["T1", "Transfer table T1", "hall", Rect2(152, 20.5, 18.6, 16.5)], ["T2", "Transfer table T2", "hall", Rect2(152, 76.5, 18.6, 16.5)],
	["H1", "Holding siding H1", "hall", Rect2(170.6, 20.6, 19.4, 3.8)], ["H2", "Holding siding H2", "hall", Rect2(170.6, 87.6, 19.4, 3.8)],
	["ramp_wn", "Ramp to the west underpass", "hall", Rect2(34, 11.5, 40, 7.5)], ["ramp_wi", "Ramp to the west underpass", "hall", Rect2(34, 53, 40, 7.5)],
	["ramp_ws", "Ramp to the west underpass", "hall", Rect2(34, 93, 40, 7.5)], ["ramp_en", "Ramp to the east underpass", "hall", Rect2(86, 11.5, 40, 7.5)],
	["ramp_ei", "Ramp to the east underpass", "hall", Rect2(86, 53, 40, 7.5)], ["ramp_es", "Ramp to the east underpass", "hall", Rect2(86, 93, 40, 7.5)],
	["A1", "Track A1", "hall", Rect2(0, 31.2, 192, 3.8)], ["A2", "Track A2", "hall", Rect2(0, 77, 192, 3.8)], ["BY", "Bypass track", "hall", Rect2(0, 108.5, 192, 3.8)],
	["crossing", "Aircraft crossing", "hall", Rect2(126, 0, 20, 26)],
	["weapons", "Weapons lift room", "rooms", Rect2(16, -18, 22, 18)], ["storage", "Storage module", "rooms", Rect2(44, -36, 42, 36)], ["air", "Air transfer hangar", "rooms", Rect2(90, -64, 62, 64)],
	["heavy_lift", "Heavy lift", "heavy", Rect2(4, 132, 24, 20)], ["big_tube", "Big launch tube", "heavy", Rect2(156, 134, 32, 18)],
	["gantry", "Heavy gantry", "heavy", Rect2(70, 117, 30, 29)], ["troughs", "Heavy tracks", "heavy", Rect2(0, 119, 192, 12)], ["spmt", "Transporter lane", "heavy", Rect2(28, 133, 128, 10)],
	["throat", "Throat of the link", "throat", Rect2(-200, 24, 200, 92)],
]
const BAY_F := 11.4                    # six bays of 18.6 m on each side of A1 and A2
const BAY_R := {"A1": [26.0, 40.2], "A2": [71.8, 86.0]}
const BAY_USE := ["vehicles", "vehicles", "supply dock", "fuel and bulk", "troop doors", "aircraft crane"]

const RUBBLE := [Vector2(26, 8), Vector2(118, 43), Vector2(66, 50), Vector2(148, 64), Vector2(20, 88), Vector2(104, 90), Vector2(176, 98), Vector2(80, 8), Vector2(44, 64), Vector2(136, 104)]      # free ground; the first ones first
const DARK := Color(0.40, 0.43, 0.50)          # the tints of the air floors
const HELD := Color(0.80, 0.58, 0.55)
const AMBER := Color("e3a83a")
const RED := Color("e0605a")

## Job V2: func(view name of MagArt13, seconds) -> Array of what moves or is not at rest now, as MagArt13.draw takes it: [actor, frame] or guests of car() and train(). An actor
## named here takes the place of the same machine at rest. It is asked again for the next picture of the film, ahead of time: it must answer for any second and change nothing.
static var movers := Callable(Yard, "movers")
static var film := {}                  # tests, tools: view name -> a frame of the whole approved film
static var seen := {}                  # what read() copied of the open terminal; {} none
static var _ticked := -1
static var _joined = null
static var _opening := []              # the reader being made on a worker: [task id, out]
static var _cuts := {}                 # part and place of a piece -> its polygon, where the band's edge crosses it
static var _asked := {}                # view name -> the picture of the film that was asked for ahead


## Where the player looks on the terminal floor. Held by the view; never in the simulation, never saved.
class Pan:
	var floor_id := -1
	var at := Vector2.ZERO             # px of the plan in the middle of the screen
	var goal := Vector2.ZERO           # where it glides to
	var places := {}                   # floor id -> where the player looked last
	var keys := {}                     # arrows held down
	var drag := false
	var mode := "hall"                 # the view's view_mode, as this last left it
	var picked := ""                   # the place the player clicked
	var edges := true
	var zoom := 0.0                    # tests, tools: another scale than that of every other floor


static func uses(floor: Dictionary) -> bool:
	var room: Dictionary = floor.get("room", {})
	return String(room.get("full13", "")) == TERMINAL and int(room.get("remaining_ticks", 0)) <= 0


# ---------------------------------------------------------------- the state
## under_floor_view, with the world at rest: everything the picture needs is copied here, no reference into the world is kept. A terminal that is not the viewer's shows nothing.
static func read(w, e: Dictionary, floor_index: int, fid := -1) -> void:
	seen = {}
	var floors: Array = e.get("understrike_floors", [])
	if w == null or floor_index < 0 or floor_index >= floors.size() or not uses(floors[floor_index]):
		return
	var Maglev13 = SimWorld.Network13.Maglev13
	var floor: Dictionary = floors[floor_index]
	if not Maglev13.on(w):
		return
	var T: Dictionary = Maglev13.terminal(w, int(e.id))
	if T.is_empty() or int(T.floor_id) != int(floor.id) or int(e.owner) != int(T.owner) or (fid >= 0 and int(T.owner) != fid):
		Yard.seen = {}
		return
	var out := {"bunker": int(e.id), "floor_id": int(floor.id), "state": FullFloor13.look_state(floor, w, e), "reason": Maglev13.shut(w, T), "power": Maglev13.power_error(w, T),
		"held": floor.has("occupied_by") or floor.has("raid"), "mending": int(floor.get("repair_ticks", 0)) > 0, "hp": int(T.hp) * 100 / C9.TERMINAL_HP,
		"sub": _sub(w, T.sub), "mods": {}, "heavy": not (T.heavy as Dictionary).is_empty(), "links": [], "tick": int(w.tick)}
	if out.state == "running" and out.power != "":     # its own room was cut in a shortage
		out.state = "shutdown"
	for key in C9.MODULES:
		out.mods[key] = {"built": T.mods.has(key) if key != "heavy" else out.heavy, "done": -1}
	for job in T.jobs:
		if out.mods.has(String(job.get("what", ""))) and int(job.get("total", 0)) > 0:
			out.mods[String(job.what)].done = 100 - int(job.left) * 100 / int(job.total)
	var tracks: Dictionary = w.sys_state.rail13.tracks
	for id in Maglev13.sorted(tracks):
		var t: Dictionary = tracks[id]
		if Maglev13.is_maglev(t) and out.bunker in [int(t.a), int(t.b)]:
			var there: int = int(t.b) if int(t.a) == out.bunker else int(t.a)
			out.links.append({"id": int(id), "name": SimWorld.Network13.Rail13.name_of(w, there), "side": Maglev13.throat(t, out.bunker), "cut": not (t.get("cut", []) as Array).is_empty(),
				"open": Maglev13.passes(w, out.bunker, there)})
	seen = out
	Yard.read(w, e)


static func _sub(w, sub: Dictionary) -> String:
	if int(sub.get("hp", 0)) <= 0 or sub.has("wreck"):
		return "wrecked"
	return "tripped" if int(sub.get("trip_until", 0)) > w.tick else "" if bool(sub.get("on", true)) else "off"


static func built(module: String) -> bool:
	return bool(seen.get("mods", {}).get(module, {}).get("built", false))


static func tint(mod := Color.WHITE) -> Color:
	match String(seen.get("state", "")):
		"shutdown":
			return DARK
		"emergency":
			return HELD
	return mod


## The parts there are now.
static func parts() -> Array:
	return [] if seen.is_empty() else PARTS.keys().filter(func(p): return p != "heavy" or bool(seen.heavy))


## What stands on a picture now, for MagArt13.draw: its machines at rest, less those of modules that are not built, and what moves.
static func actors(view: String, t: float) -> Array:
	var art = reader()
	if film.has(view):
		return art.whole(view, int(film[view]))
	var on: Array = art.rest(view).filter(func(q): return _stands(String(q[0])))
	if movers.is_valid():
		var more: Array = movers.call(view, t)
		var names := {}
		for q in more:
			if q.size() == 2:
				names[String(q[0])] = true
		on = on.filter(func(q): return not names.has(String(q[0]).trim_prefix("rest_")))
		on.append_array(more)
	return on


static func _stands(actor: String) -> bool:
	for key in MODULE_ACTORS:
		if actor.begins_with(key):
			return built(MODULE_ACTORS[key])
	return true


# ---------------------------------------------------------------- the plan
## px of the plan (the view's own px) of metres of the plan.
static func px(m: Vector2, up := 0.0) -> Vector2:
	return Vector2((m.x - m.y) * PX.x, (m.x + m.y) * PX.y - up * 9.8)


static func metres(p: Vector2) -> Vector2:
	return Vector2(p.x / PX.x + p.y / PX.y, p.y / PX.y - p.x / PX.x) * 0.5


## How far a part is moved out of its true place, in metres.
static func gap(part: String) -> Vector2:
	return (PARTS[part].at as Vector2) - (MagArt13.HALL.get(PARTS[part].view, Vector2.ZERO) as Vector2)


## Metres of the hall, as the simulation and the layout have them -> metres of the plan.
static func canvas(part: String, f: float, r: float) -> Vector2:
	return Vector2(f, r) + gap(part)


static func part_at(m: Vector2) -> String:
	for p in PARTS:
		if m.x >= PARTS[p].f[0] and m.x < PARTS[p].f[1] and m.y >= PARTS[p].r[0] and m.y < PARTS[p].r[1]:
			return p
	return "hall"


## Where a picture's first px lies on the plan.
static func corner(part: String) -> Vector2:
	return px(PARTS[part].at) - (reader()._views[PARTS[part].view].origin as Vector2)


## The outline of the ground of a part, px of the plan: for the overview map.
static func outline(part: String) -> PackedVector2Array:
	return _quad(part, GROUND[part])


static func _quad(part: String, r: Rect2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for c in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		out.append(px(canvas(part, c.x, c.y)))
	return out


# ---------------------------------------------------------------- moving over it
## under_floor_view._fit_view: the scale of every other floor; the place is where the player looks.
static func fit(view) -> void:
	view._fit()
	if view.maglev_pan.zoom > 0.0:
		view._scale = view.maglev_pan.zoom
		view.scale = Vector2.ONE * view._scale
	step(view, view.get_process_delta_time())


static func step(view, delta: float) -> void:
	var p: Pan = view.maglev_pan
	var id := int(view.current_floor().get("id", -1))
	if p.floor_id != id:
		if p.floor_id >= 0:
			p.places[p.floor_id] = p.goal
		p.floor_id = id
		p.at = p.places.get(id, px(canvas("hall", JUMPS[0][3].x, JUMPS[0][3].y)))
		p.goal = p.at
		p.picked = ""
		p.drag = false
		p.keys.clear()
		_mode(view, p)
	elif view.view_mode != p.mode:     # the Back Rooms button, SHIFT+R
		jump(view, "rooms" if view.view_mode == "rooms" else "west_bays")
	var dir := _keys(p) + _edge(view, p)
	if dir != Vector2.ZERO and delta > 0.0:
		var cam = view.mv.get("camera") if view.mv is Object else null
		var speed: float = cam.edge_pan_speed() if cam is Object and cam.has_method("edge_pan_speed") else CameraRig.PAN_BASE
		push(view, dir.normalized() * speed * (CameraRig.FAST_MULT if Input.is_key_pressed(KEY_SHIFT) else 1.0) * delta / view._scale)
	p.goal = clamp_at(p.goal)
	p.at = p.goal if p.at.distance_to(p.goal) < 0.5 else p.at.lerp(p.goal, 1.0 - exp(-GLIDE * maxf(0.0, delta)))
	view.position = lies_at(view.content_rect.get_center(), p.at, view._scale)


## Where the plan lies on the screen when its place `at` is in the middle. An eighth of a px beside the whole px: the scales are quarters, and on a whole px the middle of a screen px
## would fall just on the border of two px of the pictures. Each of the small pieces they are made of then takes the one or the other of them, and a shadow shows through as dark dots.
static func lies_at(middle: Vector2, at: Vector2, s: float) -> Vector2:
	return (middle - at * s).round() + OFF_EDGE


static func _keys(p: Pan) -> Vector2:
	var d := Vector2.ZERO
	for k in p.keys.keys():
		if not Input.is_physical_key_pressed(k):      # let go where we did not hear of it
			p.keys.erase(k)
			continue
		d += WAY[k]
	return d


static func _edge(view, p: Pan) -> Vector2:
	if not p.edges or p.drag or not view.is_inside_tree() or not view.get_window().has_focus() or (view.mv is Object and view.mv.get("_edge_pan_enabled") == false):
		return Vector2.ZERO
	return CameraRig.edge_dir(view.get_viewport().get_mouse_position(), view.get_viewport_rect().size)


## Moves the place looked at by px of the plan. `now`: without gliding, as the ground under a hand.
static func push(view, by: Vector2, now := false) -> void:
	look_at(view, view.maglev_pan.goal + by, now)


## The place looked at, px of the plan (overview gives them).
static func look_at(view, at: Vector2, now := false) -> void:
	var p: Pan = view.maglev_pan
	p.goal = clamp_at(at)
	if now:
		p.at = p.goal
	_mode(view, p)


## An alert or a card shows a place: metres of the hall, as the simulation has them.
static func show_at(view, f: float, r: float, part := "hall") -> void:
	look_at(view, px(canvas(part, f, r)))


## The nearest place the middle of the screen may take: on one of the parts there are.
static func clamp_at(at: Vector2) -> Vector2:
	var m := metres(at)
	var best := at
	var off := INF
	for part in (parts() if not seen.is_empty() else ["hall"]):
		var b: Rect2 = PARTS[part].box
		var q := px(m.clamp(b.position, b.end))
		if q.distance_to(at) < off:
			off = q.distance_to(at)
			best = q
	return best


## The Back Rooms button says where one looks.
static func _mode(view, p: Pan) -> void:
	p.mode = "rooms" if part_at(metres(p.goal)) == "rooms" else "hall"
	if view.view_mode != p.mode:
		view.view_mode = p.mode
		view.selection_changed.emit(view.selection.duplicate())      # the cards look again


## [{id, name, why}]: why is empty, or why there is nothing to jump to yet.
static func jumps() -> Array:
	return JUMPS.map(func(j): return {"id": j[0], "name": j[1], "why": "" if parts().has(j[2]) else "Build the heavy strip first." if j[2] == "heavy" else "There is no maglev terminal here."})


static func jump(view, id: String) -> bool:
	for j in JUMPS:
		if j[0] == id and parts().has(j[2]):
			show_at(view, j[3].x, j[3].y, j[2])
			return true
	return false


## For the overview map: {bounds, window (px of the plan on the screen), at, parts [{id, outline}]}. look_at takes a point of it.
static func overview(view) -> Dictionary:
	var all := Rect2()
	var list: Array = []
	for part in parts():
		var o := outline(part)
		list.append({"id": part, "outline": o})
		for q in o:
			all = Rect2(q, Vector2.ZERO) if all == Rect2() else all.expand(q)
	return {"bounds": all, "parts": list, "at": view.maglev_pan.at, "window": window(view)}


static func window(view) -> Rect2:
	return Rect2((view.content_rect.position - view.position) / view._scale, view.content_rect.size / view._scale)


## The same for the whole window: what is drawn. The bottom panel leaves gaps.
static func _screen(view) -> Rect2:
	var see := window(view)
	if view.is_inside_tree():
		see = see.merge(Rect2(-view.position / view._scale, view.get_viewport_rect().size / view._scale))
	return see.grow(2.0)


## under_floor_view._unhandled_input, first: true when the event was a move over the floor.
static func input(view, event: InputEvent) -> bool:
	var p: Pan = view.maglev_pan
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_MIDDLE:
		p.drag = event.pressed and view.content_rect.has_point(event.position)
		return true
	if event is InputEventMouseMotion and p.drag:
		if event.button_mask & MOUSE_BUTTON_MASK_MIDDLE == 0:      # let go outside the window
			p.drag = false
			return false
		p.goal = p.at
		push(view, -event.relative / view._scale, true)
		return true
	if event is InputEventKey:
		var k: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		if WAY.has(k):
			if event.pressed:
				p.keys[k] = true
			else:
				p.keys.erase(k)
			return true
		if k == KEY_ESCAPE and event.pressed and p.picked != "" and view.selection.is_empty() and view.plan_mode.is_empty() and not view.attack_armed:
			_pick(view, "")
			return true
	return false


# ---------------------------------------------------------------- pointing
## Screen px -> {part, f, r}: metres of the hall, as the simulation has them. {} outside every part.
static func point(view, m: Vector2) -> Dictionary:
	var c := metres((m - view.position) / view._scale)
	var part := part_at(c)
	if not parts().has(part):
		return {}
	var h := c - gap(part)
	return {"part": part, "f": h.x, "r": h.y}


## The id of the place at a point ("" none): one of PLACES, or a bay "A1:0" to "A2:5".
static func place_at(at: Dictionary) -> String:
	if at.is_empty():
		return ""
	var q := Vector2(at.f, at.r)
	if at.part == "hall":
		for track in BAY_R:
			var i := floori((q.x - BAY_F) / 18.6)
			if i >= 0 and i < 6 and q.y >= BAY_R[track][0] and q.y < BAY_R[track][1]:
				return "%s:%d" % [track, i]
	for p in PLACES:
		if p[2] == at.part and (p[3] as Rect2).has_point(q):
			return p[0]
	return ""


## [part, metres of the hall] of a place.
static func rect_of(id: String) -> Array:
	if id.contains(":"):
		var r: Array = BAY_R[id.get_slice(":", 0)]
		return ["hall", Rect2(BAY_F + 18.6 * int(id.get_slice(":", 1)), r[0], 18.6, r[1] - r[0])]
	for p in PLACES:
		if p[0] == id:
			return [p[2], p[3]]
	return []


static func name_of(id: String) -> String:
	if id.contains(":"):
		var i := int(id.get_slice(":", 1))
		return "Track %s, bay %d  ·  %s" % [id.get_slice(":", 0), i + 1, "vehicles" if id == "A2:5" else BAY_USE[i]]
	for p in PLACES:
		if p[0] == id:
			return p[1]
	return ""


## under_floor_view._area_at: the main lift and the main stairs keep their own names, so that orders given there work as on every floor.
static func area_at(view, cell: Vector2) -> String:
	var id := place_at(point(view, view.position + px(cell * 4.0) * view._scale))
	return id if id in ["", "lift", "stairs"] else "mag:" + id


static func hover_text(area: String) -> String:
	var id := area.trim_prefix("mag:")
	var text := name_of(id)
	var words := module_words(id)
	return text if words == "" else "%s  ·  %s" % [text, words]


## "" for a module that stands, or for anything else.
static func module_words(id: String) -> String:
	if not seen.get("mods", {}).has(id) or built(id):
		return ""
	var done := int(seen.mods[id].done)
	return "not built" if done < 0 else "being built, %d%%" % done


## A click where no unit stands. True: it chose a place; units keep their selection, as with a click on a rail train.
static func pick(view, at: Vector2) -> bool:
	var id := place_at(point(view, at))
	if id in ["lift", "stairs"]:
		id = ""
	if id == "" and view.maglev_pan.picked == "":
		return false
	_pick(view, id)
	return id != ""


static func _pick(view, id: String) -> void:
	view.maglev_pan.picked = id
	view.maglev_picked.emit({} if id == "" else {"kind": "place", "id": id, "building_id": int(seen.bunker), "floor_id": int(seen.floor_id)})


# ---------------------------------------------------------------- the pictures
## under_floor_view._process, first, also while the view is hidden: the reader goes on until it has let go of everything.
static func pump(view) -> void:
	Yard.tick_grid()
	if view.visible and uses(view.current_floor()):
		if not seen.is_empty() and int(seen.floor_id) != int(view.current_floor().id):
			seen = {}
		if view._world_free():
			read(view.world(), view.entrance(), view.floor_index, view.fid)
		Yard.step(view._t)
		tick_art()
		return
	seen = {}
	Yard.seen = {}
	if MagArt13._shared != null and (int(MagArt13._shared.stats().bytes) > 0 or MagArt13._shared.busy()):
		tick_art()


## The reader of the pictures, null while it is being made: its lists take some 60 ms, so a worker reads them. Whoever draws maglev pictures asks here, not shared().
static func reader():
	if MagArt13._shared == null:
		if _opening.is_empty():
			var out: Array = []
			_opening = [WorkerThreadPool.add_task(_open.bind(out), false, "maglev lists"), out]
		if not WorkerThreadPool.is_task_completed(int(_opening[0])):
			return null
		WorkerThreadPool.wait_for_task_completion(int(_opening[0]))
		MagArt13._shared = _opening[1][0]
		_opening = []
	if _joined != MagArt13._shared:
		_joined = MagArt13._shared
		_joined.pool.join(_air_bytes, _air_give)      # one budget with the air wing's pictures
	return _joined


## What MagArt13.shared() does, on a worker: files and lists only.
static func _open(out: Array) -> void:
	var a = MagArt13.new()
	for dir in [MagArt13.DIR] + MagArt13.MORE:
		var why: String = a.add(dir)
		if why != "":
			push_warning("maglev art refused: " + why)
	out.append(a)


## Once a frame, whoever draws from the reader: it counts frames to know what is still being drawn.
static func tick_art() -> void:
	if _ticked != Engine.get_process_frames():
		_ticked = Engine.get_process_frames()
		if reader() != null:
			_joined.tick()
			_joined.make_room(AirArt13._shared)


static func _air_bytes() -> int:
	return int(AirArt13._shared.stats().bytes) if AirArt13._shared != null else 0


## The air wing keeps a floor's pictures 12 s after it was left, up to 96 MB: without this the terminal would stand half drawn as long. What nobody draws now goes first,
## the longest unseen before the others; what is on the screen stays.
static func _air_give(over: int) -> int:
	var air = AirArt13._shared
	if air == null:
		return 0
	var now: int = air._clock()
	var idle: Array = air._live.keys().filter(func(key): return now - int(air._live[key].used) > AirArt13.BUSY_MS)
	idle.sort_custom(func(a, b): return int(air._live[a].used) < int(air._live[b].used))
	var had: int = air._bytes
	for key in idle:
		if had - air._bytes >= over:
			break
		air._drop(key)
	return had - air._bytes


## The view goes for good: no work is left in the pool (the engine hangs in its shutdown otherwise, B-095), and no picture.
static func finish() -> void:
	seen = {}
	Yard.seen = {}
	_asked.clear()
	if not _opening.is_empty():
		WorkerThreadPool.wait_for_task_completion(int(_opening[0]))
		_opening = []
	var art = MagArt13._shared
	if art == null:
		return
	art._queue.clear()
	for key in art._jobs.keys():
		if not art._jobs[key].has("todo") and int(art._jobs[key].id) >= 0:
			WorkerThreadPool.wait_for_task_completion(int(art._jobs[key].id))      # a decode, some 50 ms at most; it needs nothing of the main thread
			art._jobs.erase(key)
	art.clear()


## The parts whose picture is on the screen, near it, or where the player is going.
static func near(view) -> Array:
	var see := _screen(view).grow(AHEAD / view._scale)
	var there := Rect2(see.position + view.maglev_pan.goal - view.maglev_pan.at, see.size)
	return parts().filter(func(part): return _touches(part, see) or _touches(part, there))


static func _touches(part: String, see: Rect2) -> bool:
	return not Geometry2D.intersect_polygons(PackedVector2Array([see.position, Vector2(see.end.x, see.position.y), see.end, Vector2(see.position.x, see.end.y)]), _quad(part, GROUND[part].grow_individual(37, 37, 8, 8))).is_empty()


static func draw_ground(ci: CanvasItem, _floor: Dictionary, _w, _e: Dictionary, t: float, mod: Color) -> void:
	var view = ci if ci.has_method("current_floor") else ci.get_parent()
	var see := _screen(view)
	ci.draw_rect(see, BG * tint(mod))
	var art = reader()
	if art == null:
		return
	for part in near(view):
		var name: String = PARTS[part].view
		var on := actors(name, t)
		_ahead(art, name, t)
		var got: Dictionary = art.pieces(name, on)
		var at := corner(part)
		for i in int(got.empty):
			_put(ci, part, got.pieces[i], at, see, tint(mod))


## The next picture of the film is asked for one picture early: a chunk takes some frames to come in.
static func _ahead(art, name: String, t: float) -> void:
	if not movers.is_valid() or film.has(name):
		return
	var k := floori(t * art.fps)
	if int(_asked.get(name, -1)) != k:
		_asked[name] = k
		art.want(name, actors(name, t + 1.0 / art.fps))


## What stands, as sorted items of the view: [depth in tiles, Callable]. The machines first, then rubble, V2's sprites and the view's units.
static func prop_items(ci: CanvasItem, _floor: Dictionary, _w, _e: Dictionary, t: float, mod: Color) -> Array:
	var out: Array = []
	var view = ci if ci.has_method("current_floor") else ci.get_parent()
	if reader() == null:
		return out
	for part in near(view):
		out.append([-1000.0, _draw_actors.bind(ci, view, part, t, mod)])
	if near(view).has("rooms") and not unbuilt().is_empty() and not film.has(PARTS.rooms.view):
		out.append([-900.0, _draw_unbuilt.bind(ci, view, t, mod)])
	if view.maglev_pan.picked != "":
		out.append([-800.0, _draw_picked.bind(ci, view.maglev_pan.picked)])
	for i in rubble():
		var cell: Vector2 = RUBBLE[i] * 0.25
		out.append([cell.x + cell.y + 1.0, ci._sprite.bind("cn_rubble", cell, 0.0, tint(mod))])
	if not seen.is_empty():
		out.append_array(Yard.items(ci, t, tint(mod)))
	return out


static func _draw_actors(ci: CanvasItem, view, part: String, t: float, mod: Color) -> void:
	var name: String = PARTS[part].view
	var got: Dictionary = reader().pieces(name, actors(name, t))
	var see := _screen(view)
	for i in range(int(got.empty), got.pieces.size()):
		_put(ci, part, got.pieces[i], corner(part), see, tint(mod))


## One piece of a picture. Beyond its part's band it is empty ground and is left out.
static func _put(ci: CanvasItem, part: String, p: Array, at: Vector2, see: Rect2, mod: Color, room := "") -> void:
	var r := Rect2(at + Vector2(p[1]), Vector2(p[2].size))
	if not see.intersects(r):
		return
	var cut: PackedVector2Array = _cut(part, r) if room == "" else _in_room(room, r)
	if cut.is_empty():
		return
	if cut.size() == 1:
		ci.draw_texture_rect_region(p[0], r, Rect2(p[2]), mod)
		return
	var uv := PackedVector2Array()
	var full := Vector2(p[0].get_size())
	for q in cut:
		uv.append((q - r.position + Vector2(p[2].position)) / full)
	ci.draw_colored_polygon(cut, mod, uv, p[0])


## [one point]: the whole piece lies in the band; []: none of it; else what of it does.
static func _cut(part: String, r: Rect2) -> PackedVector2Array:
	var key := "%s %s" % [part, r]
	if not _cuts.has(key):
		if _cuts.size() > 4000:
			_cuts.clear()
		var box := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
		var f: Array = PARTS[part].f
		var a: Array = PARTS[part].r
		var inside := 0
		for q in box:
			var m := metres(q)
			inside += int(m.x >= f[0] and m.x <= f[1] and m.y >= a[0] and m.y <= a[1])
		if inside == 4:
			_cuts[key] = PackedVector2Array([Vector2.ZERO])
		else:
			var got := Geometry2D.intersect_polygons(box, PackedVector2Array([px(Vector2(f[0], a[0])), px(Vector2(f[1], a[0])), px(Vector2(f[1], a[1])), px(Vector2(f[0], a[1]))]))
			_cuts[key] = got[0] if not got.is_empty() else PackedVector2Array()
	return _cuts[key]


static func _in_room(room: String, r: Rect2) -> PackedVector2Array:
	var got := Geometry2D.intersect_polygons(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), shade(room, BESIDE[room]))
	return got[0] if not got.is_empty() else PackedVector2Array()


## A room whose module is not built lies in the dark: the approved picture shows it fitted out. What stands in a room reaches up before the one behind it, so the
## rooms that are built are laid over the dark again.
static func _draw_unbuilt(ci: CanvasItem, view, t: float, mod: Color) -> void:
	for dark in _shades():
		ci.draw_colored_polygon(dark, Color(BG * tint(mod), 0.78))
	var name: String = PARTS.rooms.view
	var got: Dictionary = reader().pieces(name, actors(name, t))
	for key in TALL:
		if built(key):
			for p in got.pieces:
				_put(ci, "rooms", p, corner("rooms"), _screen(view), tint(mod), key)
	for key in unbuilt():
		var q := _quad("rooms", MODULE_ROOM[key])
		q.append(q[0])
		ci.draw_polyline(q, Color(AMBER, 0.55), 2.0)


## The dark of the rooms that are not built, neighbours in one piece: where two overlap it is not darker.
static func _shades() -> Array:
	var out: Array = []
	for key in unbuilt():
		var one := shade(key)
		for i in range(out.size() - 1, -1, -1):
			var both := Geometry2D.merge_polygons(out[i], one)
			if both.size() == 1:
				one = both[0]
				out.remove_at(i)
		out.append(one)
	return out


static func unbuilt() -> Array:
	return TALL.keys().filter(func(key): return not seen.is_empty() and not built(key))


## The room and what stands in it, px of the plan.
static func shade(module: String, tall := 0.0) -> PackedVector2Array:
	if tall <= 0.0:
		tall = TALL[module]
	var r: Rect2 = MODULE_ROOM[module]
	var c := func(f: float, a: float, up: float) -> Vector2: return px(canvas("rooms", f, a), up)
	return PackedVector2Array([c.call(r.position.x, r.end.y, 0.0), c.call(r.position.x, r.end.y, tall), c.call(r.position.x, r.position.y, tall), c.call(r.end.x, r.position.y, tall), c.call(r.end.x, r.position.y, 0.0), c.call(r.end.x, r.end.y, 0.0)])


## How many heaps lie in the hall: by its damage, all while crews mend it.
static func rubble() -> int:
	if seen.is_empty():
		return 0
	return RUBBLE.size() if bool(seen.mending) else clampi((100 - int(seen.hp)) / 10, 0, RUBBLE.size())


static func _draw_picked(ci: CanvasItem, id: String) -> void:
	var r := rect_of(id)
	if r.is_empty():
		return
	var q := _quad(r[0], r[1])
	for i in 4:
		for to in [q[(i + 1) % 4], q[(i + 3) % 4]]:
			ci.draw_line(q[i], q[i].lerp(to, 0.22), Color(0.62, 0.95, 0.55, 0.9), 2.0)


# ---------------------------------------------------------------- words
## {tags: [[metres of the plan, text, colour]], lines: [[text, colour]]}. Only what is wrong or missing: no words over the approved picture otherwise. What
## under_floor_view says of every floor (raid, held, restoring, no power, lockdown) is not said twice.
static func words() -> Dictionary:
	var out := {"tags": [], "lines": []}
	if seen.is_empty():
		return out
	for key in unbuilt():
		var r: Rect2 = MODULE_ROOM[key]
		out.tags.append([canvas("rooms", r.get_center().x, r.get_center().y), "%s  ·  %s" % [name_of(key).to_upper(), module_words(key)], AMBER])
	if module_words("service").begins_with("being"):
		out.tags.append([MODULE_ROOM.service.get_center(), "%s  ·  %s" % [name_of("service").to_upper(), module_words("service")], AMBER])
	if seen.sub != "":
		out.tags.append([Vector2(181, 15), "SUBSTATION  ·  " + {"off": "switched off"}.get(seen.sub, seen.sub), RED if seen.sub == "wrecked" else AMBER])
	if int(seen.hp) < 100:
		out.lines.append(["TERMINAL DAMAGED  ·  %d%% left" % int(seen.hp), RED if int(seen.hp) < 50 else AMBER])
	var cut: Array = seen.links.filter(func(l): return bool(l.cut))
	if not cut.is_empty() and cut.size() == seen.links.size():
		out.lines.append(["CUT OFF  ·  every maglev line from here is cut", RED])
	elif not cut.is_empty():
		out.lines.append(["LINE CUT  ·  " + ", ".join(cut.map(func(l): return String(l.name))), RED])
	elif seen.links.is_empty():
		out.lines.append(["NO MAGLEV LINE YET  ·  lay maglev on a lined link", AMBER])
	if seen.state == "running" and seen.reason != "":
		out.lines.append([String(seen.reason), AMBER])
	return out


## The floor moves under the title, the keys and the state: they get a dark ground to be read on.
static func draw_header(view) -> void:
	var r: Rect2 = view.content_rect
	var low := r.position + Vector2(0, 64)
	view._labels.draw_rect(Rect2(r.position, Vector2(r.size.x, 64)), Color(BG, 0.72))
	view._labels.draw_polygon(PackedVector2Array([low, low + Vector2(r.size.x, 0), low + Vector2(r.size.x, 64), low + Vector2(0, 64)]), PackedColorArray([Color(BG, 0.72), Color(BG, 0.72), Color(BG, 0.0), Color(BG, 0.0)]))


## The dark grounds of the warning lines under the state of the floor, one a line. under_floor_view keeps them free: the names of places (STAIRS) step clear of them.
static func line_boxes(view) -> Array:
	var out: Array = []
	for line in words().lines:
		var c := Vector2(view.content_rect.get_center().x, view.content_rect.position.y + 98.0 + 20.0 * out.size())
		var w: float = view.UiKit.font(true).get_string_size(line[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		out.append(Rect2(c.x - w * 0.5 - 8.0, c.y - 14.0, w + 16.0, 20.0))
	return out


## The labels' own layer, over everything.
static func draw_labels(view) -> void:
	var say := words()
	var boxes := line_boxes(view)
	for i in say.tags.size():
		var at: Vector2 = say.tags[i][0]
		var p: Vector2 = view.to_screen(at * 0.25)
		if view.content_rect.has_point(p):
			view._tag(p, say.tags[i][1], say.tags[i][2], 13, true, true)
			var box: Rect2 = view._tags[-1]      # where it found room: once more, on a dark ground
			view._labels.draw_rect(box.grow_individual(5, 1, 5, 1), Color(BG, 0.85))
			view._label(Vector2(box.get_center().x, box.position.y + 13.0), say.tags[i][1], say.tags[i][2], 13, true, true)
	for i in say.lines.size():
		view._labels.draw_rect(boxes[i], Color(BG, 0.85))      # the floor moves under it
		view._fixed(Vector2((boxes[i] as Rect2).get_center().x, (boxes[i] as Rect2).position.y + 14.0), say.lines[i][0], say.lines[i][1], 13, true, true)
	var keys := "Arrows / screen edge / middle button  move over the floor"
	var wide: float = view.UiKit.font(false).get_string_size(keys, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	view._fixed(Vector2(view.content_rect.end.x - 16 - wide, view.content_rect.position.y + 44), keys, view.DIM, 12, false)
