extends RefCounted
## G13 slice 5: the seven air floors in the bunker view, from the approved pictures of assets/art/g13_air/floors (AirArt13 loads and frees them). A picture holds the
## hall, its back rooms, the crews, carts and aircraft of the loop, so the G12 walls and props stay away (full_floor_view13.gd asks uses()). The simulation's state
## picks the picture and says whether its loop runs. States without an approved picture get what the slice 2 and 3 floors get: a floor being dug or fitted out is
## the G12 building site (uses() is false until it is finished), no power or switched off stands still and dark, a held or wrecked one is tinted, with rubble.

const AirArt13 = preload("res://presentation/art/air_art13.gd")
const FullFloor13 = preload("res://sim/systems/fullfloor13.gd")
const BUSY := ["deck", "launch", "sink", "tow"]          # a craft on its way: the picture with the lift at work
const TURNS := ["service", "repair"]                     # a craft on the turn-round places
const LIFT_VIEW := {"air_gryphon": "gryphon_lift", "air_wyvern": "wyvern_full"}
const TURN_VIEW := {"air_gryphon": "gryphon_turn", "air_wyvern": "wyvern_turn"}
const RUBBLE := [Vector2(6.2, 5.1), Vector2(11.4, 8.3), Vector2(7.6, 11.2), Vector2(15.8, 4.2), Vector2(3.1, 9.4)]

static var seen := {}            # floor id -> {way, turn, module}: read by air_surface13.gd between two steps
static var _now := {}            # floor id -> {view, from}: the picture shown and when its loop began


static func uses(floor: Dictionary) -> bool:
	var room: Dictionary = floor.get("room", {})
	return room.has("full13") and int(room.get("remaining_ticks", 0)) <= 0 and not AirArt13.shared().floor_views(String(room.full13)).is_empty()


## What the simulation says about the floors of its aircraft; called with the world at rest.
static func read(w) -> void:
	seen = {}
	var s: Dictionary = w.sys_state.get("air_wing13", {})
	for id in s.get("floors", {}):
		seen[int(id)] = {"way": false, "turn": false}
	for id in s.get("crafts", {}):
		var c: Dictionary = s.crafts[id]
		if seen.has(int(c.floor)):
			if String(c.state) in BUSY:
				seen[int(c.floor)].way = true
			elif String(c.state) in TURNS:
				seen[int(c.floor)].turn = true


## The picture for a floor: what its aircraft do decides, a floor with one picture has that one.
static func view_of(floor: Dictionary) -> String:
	var type := String(floor.room.full13)
	var views: Array = AirArt13.shared().floor_views(type)
	var s: Dictionary = seen.get(int(floor.get("id", -1)), {})
	if type == "air_seraph" and floor.room.has("module13") and views.size() > 1:
		return String(views[1])
	if bool(s.get("way", false)) and LIFT_VIEW.has(type):
		return LIFT_VIEW[type]
	if bool(s.get("turn", false)) and TURN_VIEW.has(type):
		return TURN_VIEW[type]
	return String(views[0])


## running | shutdown (no power, switched off) | emergency (raid, held, wrecked): the slice 2 rule.
static func state_of(floor: Dictionary, w, e: Dictionary) -> String:
	return FullFloor13.look_state(floor, w, e)


## Picture and frame now. A new picture comes in at the end of the old one's loop, so nobody jumps; a floor that stands keeps its frame.
static func now(floor: Dictionary, t: float, running: bool) -> Dictionary:
	var art = AirArt13.shared()
	var id := int(floor.get("id", -1))
	var want := view_of(floor)
	var n: Dictionary = _now.get(id, {})
	if n.is_empty() or n.t > t:
		n = {"view": want, "from": t, "frame": 0, "t": t, "last": false}
		_now[id] = n
	if not running:
		n.from += t - float(n.t)
	n.t = t
	var loop := float(art.floor_view(n.view).frames) * float(art._floors().ms) / 1000.0
	n.last = n.view != want and t - float(n.from) >= loop - 2.0   # it does not begin again: the next picture takes the room
	if n.last and art.floor_ready(want, 0) and t - float(n.from) >= loop:   # asked for in time to be there when the loop ends
		n.view = want
		n.from = t
		n.last = false
	n.frame = art.floor_frame_at(n.view, t - float(n.from))
	return n


static func bounds(floor: Dictionary) -> Rect2:
	var v: Dictionary = AirArt13.shared().floor_view(view_of(floor))
	var up := Vector2(0, float(v.get("up", 0)))   # rows added above the approved picture (a roof corner): they do not make the floor smaller or move it
	return Rect2(up - Vector2(v.origin[0], v.origin[1]), Vector2(v.size[0], v.size[1]) - up)


static func tint(state: String, mod: Color) -> Color:
	match state:
		"shutdown":
			return Color(0.40, 0.43, 0.50)
		"emergency":
			return Color(0.80, 0.58, 0.55)
	return mod


## Layer 0 and 1: the ground, and what lies flat on it.
static func draw_ground(ci: CanvasItem, floor: Dictionary, w, e: Dictionary, t: float, mod: Color) -> void:
	var state := state_of(floor, w, e)
	var n := now(floor, t, state == "running")
	var art = AirArt13.shared()
	if not art.floor_ready(n.view, int(n.frame), n.last):
		return
	var at := -Vector2(art.floor_view(n.view).origin[0], art.floor_view(n.view).origin[1])
	if state != "running":   # the picture's own background takes the tint too: so does everything round it, or its edge would show
		ci.draw_rect(bounds(floor).grow(6000.0), Color("0b0f12") * tint(state, mod))
	for layer in 2:
		art.draw_floor_layer(ci, n.view, layer, int(n.frame), at, 1.0, tint(state, mod))


## The bands of what stands, as sorted items of the view: [depth in tiles, Callable].
static func prop_items(ci: CanvasItem, floor: Dictionary, w, e: Dictionary, t: float, mod: Color) -> Array:
	var out: Array = []
	var state := state_of(floor, w, e)
	var n := now(floor, t, state == "running")
	var art = AirArt13.shared()
	if not art.floor_ready(n.view, int(n.frame), n.last):
		return out
	var v: Dictionary = art.floor_view(n.view)
	for layer in range(2, v.layers.size()):
		out.append([float(v.layers[layer].depth_tiles), art.draw_floor_layer.bind(ci, String(n.view), layer, int(n.frame), -Vector2(v.origin[0], v.origin[1]), 1.0, tint(state, mod))])
	if int(floor.get("repair_ticks", 0)) > 0 and ci.has_method("_sprite"):
		for p in RUBBLE:
			out.append([p.x + p.y + 1.0, ci._sprite.bind("cn_rubble", p, 0.0, mod)])
	return out
