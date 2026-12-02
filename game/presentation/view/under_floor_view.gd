extends Node2D
## G11.1 UNDERSTRIKE bunker floor view: one bunker floor as a full-screen, fixed-frame isometric map in the surface
## map's projection, tile size and pixel art (assets/art/g11_bunker, tools/art/g11_bunker.gd). The whole floor is
## framed to fit the space between the HUD's top bar and bottom panel; there is no pan, zoom or rotation.
##
## Layout (tiles, x to the lower right, y to the lower left; the camera sees the floor from +x +y):
##   back walls on x = 0 and y = 0, slab lips on the two front edges
##   lift shaft (4 x 4) in the back corner, two vehicle bays beside it, stairwell on the left
##   the module room (13 x 7) at the front right behind a low partition with blast doors
## Reads the authoritative bunker state (understrike11.gd) every frame and never mutates it. Orders go out through
## `command_requested` so the HUD previews them (blocked reasons) before issuing.

signal selection_changed(ids: Array)
signal floor_requested(index: int)
signal surface_requested
signal command_requested(cmd: Dictionary)

const ArtCatalog = preload("res://presentation/art/art_catalog.gd")
const UiKit = preload("res://presentation/ui5/kit/ui_kit.gd")
const Understrike11 = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const ART := "res://assets/art/g11_bunker/"

const W := 20
const D := 14
const TW := 32.0
const TH := 16.0
const WH := 72.0
const LIP := 44.0
const LIFT := Floor11.LIFT
const STAIRS := Floor11.STAIRS
const REAR := Floor11.REAR
const BAYS := Floor11.BAYS
const ROOM := Floor11.ROOM
const DOOR_X := Floor11.DOOR_X
const DOOR_Y := Floor11.DOOR_Y
const TUNNEL_X := 15
const BG := Color("0b0f12")
const AMBER := Color("e3a83a")
const TEXT := Color("dcdfd2")
const DIM := Color("8e9893")
const RED := Color("e0605a")
const GREEN := Color("86c85e")
const FP := {"ws_gantry": Vector2(1, 5), "st_rack": Vector2(3, 1), "pw_gen": Vector2(3, 2), "air_fan": Vector2(3, 3),
	"sc_console": Vector2(3, 1), "ws_bench": Vector2(2, 1), "bk_lockers": Vector2(2, 1), "bk_table": Vector2(2, 1),
	"pw_batt": Vector2(2, 1), "air_duct": Vector2(2, 1), "air_filter": Vector2(2, 1), "sc_monitors": Vector2(2, 1),
	"sc_sandbags": Vector2(2, 1), "ws_rack": Vector2(1, 2), "bk_bunk": Vector2(1, 2), "st_forklift": Vector2(1, 2),
	"pw_xfmr": Vector2(2, 2), "cn_scaffold": Vector2(2, 2)}

## Module layouts in tile coordinates: [prop, x, y]
const LAYOUTS := {
	"workshop": [["ws_gantry", 13.0, 8.2], ["ws_bench", 8.2, 7.3], ["ws_bench", 15.2, 7.3], ["ws_rack", 18.6, 8.0],
		["ws_rack", 18.6, 10.6], ["ws_engine", 10.0, 11.0], ["ws_welder", 8.0, 12.0], ["gen_crates", 16.5, 12.2],
		["ws_engine", 11.2, 9.1]],
	"storage": [["st_rack", 8.0, 8.0], ["st_rack", 8.0, 10.0], ["st_rack", 8.0, 12.0], ["st_rack", 13.0, 8.0],
		["st_rack", 13.0, 10.0], ["st_forklift", 16.6, 9.6], ["st_pallet", 17.2, 7.6], ["st_barrels", 18.4, 12.2],
		["st_pallet", 13.4, 12.2], ["gen_crates", 18.4, 7.6]],
	"barracks": [["bk_bunk", 8.0, 7.6], ["bk_bunk", 9.6, 7.6], ["bk_bunk", 11.2, 7.6], ["bk_bunk", 13.4, 7.6],
		["bk_bunk", 15.0, 7.6], ["bk_lockers", 17.2, 7.4], ["bk_table", 15.4, 11.4], ["bk_rack", 18.6, 9.4],
		["bk_rack", 18.6, 10.4], ["gen_crates", 18.4, 12.4]],
	"power": [["pw_gen", 8.0, 7.8], ["pw_gen", 8.0, 10.9], ["pw_xfmr", 12.6, 9.0], ["pw_batt", 16.4, 7.6],
		["pw_batt", 16.4, 9.2], ["pw_batt", 16.4, 10.8], ["st_barrels", 12.8, 12.2]],
	"air": [["air_fan", 8.0, 8.4], ["air_fan", 12.4, 8.4], ["air_filter", 17.2, 7.6], ["air_filter", 17.2, 9.4],
		["air_duct", 8.0, 7.3], ["air_duct", 10.0, 7.3], ["air_duct", 13.0, 7.3], ["air_duct", 15.0, 7.3],
		["gen_crates", 18.4, 12.3]],
	"security": [["sc_console", 8.4, 8.0], ["sc_monitors", 13.0, 7.4], ["sc_rack", 17.0, 7.5], ["sc_rack", 18.2, 7.5],
		["sc_sandbags", 10.8, 9.3], ["sc_ammo", 16.6, 11.6], ["sc_ammo", 17.8, 11.6], ["sc_console", 13.6, 11.0]],
	"_unfitted": [["cn_cones", 9.0, 9.0], ["cn_rubble", 14.6, 10.6], ["cn_lamp", 17.6, 8.0], ["cn_rubble", 10.4, 12.2],
		["cn_cones", 16.0, 12.4]],
	"_building": [["cn_scaffold", 9.0, 8.6], ["cn_scaffold", 13.6, 8.6], ["cn_lamp", 12.0, 11.8], ["cn_pallet", 17.0, 8.0],
		["cn_pallet", 17.0, 9.2], ["cn_rubble", 8.2, 12.2], ["cn_cones", 15.6, 12.4]],
}
const LIGHTS_HALL := [Vector2(3.0, 3.0), Vector2(8.5, 2.6), Vector2(12.5, 2.6), Vector2(17.0, 3.0), Vector2(3.4, 7.6),
	Vector2(3.4, 11.8)]
const LIGHTS_ROOM := [Vector2(9.5, 9.0), Vector2(13.5, 9.0), Vector2(17.5, 9.0), Vector2(9.5, 12.2), Vector2(13.5, 12.2),
	Vector2(17.5, 12.2)]

var mv = null
var fid := 0
var entrance_id := -1
var floor_index := 0
var selection: Array = []   # bunker unit ids; kept across floor switches
var attack_armed := false
var content_rect := Rect2(0, 0, 1600, 700)
var hover_id := -1
var hover_area := ""
var _scale := 1.0
var _tex: Dictionary = {}
var _props: Dictionary = {}
var _tiles: Dictionary = {}
var _loaded := false
var _glows: Node2D
var _labels: Node2D
var _drag_from = null
var _drag_now := Vector2.ZERO
var _units: Array = []   # last drawn: [{id, rect (screen), unit}]
var _t := 0.0
var _cabin := {"visible": false, "here": false, "z": 0.0}


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_glows = Node2D.new()
	_glows.name = "Lights"
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glows.material = mat
	_glows.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_glows.draw.connect(_draw_lights)
	add_child(_glows)
	_labels = Node2D.new()
	_labels.name = "Labels"
	_labels.top_level = true
	_labels.draw.connect(_draw_labels)
	add_child(_labels)
	hide()


# ---------------------------------------------------------------- public API
func open(match_view, player_fid: int, bunker_id: int, index: int) -> void:
	mv = match_view
	fid = player_fid
	entrance_id = bunker_id
	_load_art()
	floor_index = -1
	set_floor(index)
	show()


func close() -> void:
	selection.clear()
	hover_id = -1
	_drag_from = null
	hide()


func set_floor(index: int) -> void:
	floor_index = clampi(index, 0, maxi(0, floors().size() - 1))
	selection_changed.emit(selection.duplicate())


func set_content_rect(r: Rect2) -> void:
	content_rect = r


func world() -> SimWorld:
	return mv.get("_world") as SimWorld if mv != null else null   # never mv.world: that getter joins the sim


func entrance() -> Dictionary:
	var w := world()
	return w.entities.get(entrance_id, {}) if w != null else {}


func floors() -> Array:
	return entrance().get("understrike_floors", [])


func current_floor() -> Dictionary:
	var f := floors()
	return f[floor_index] if floor_index >= 0 and floor_index < f.size() else {}


## Units on this floor the player can select: parked vehicles, cargo on a docked cabin, stationed infantry.
func floor_units() -> Array:
	var out: Array = []
	var e := entrance()
	var floor := current_floor()
	if floor.is_empty():
		return out
	out.append_array(floor.get("vehicles", []))
	if bool(_cabin.get("here", false)):
		out.append_array(e.get("understrike_lift", {}).get("units", []))
	out.append_array(Understrike11.infantry_on_floor(e, int(floor.id)))
	return out


func selected_units() -> Array:
	return Floor11.bunker_units(entrance()).filter(func(u): return selection.has(int(u.id)))


func hover_text() -> String:
	if hover_id >= 0:
		for u in floor_units():
			if int(u.id) == hover_id:
				var d := Content.unit(String(u.def))
				var hp := roundi(100.0 * float(u.get("hp", 1)) / maxf(1.0, float(u.get("max_hp", 1))))
				return "%s  ·  %d%% health" % [String(d.get("name", u.def)), hp]
	var floor := current_floor()
	match hover_area:
		"lift": return "Main lift  ·  select vehicles, then right-click here to send them to the surface"
		"rear": return "Rear stairway  ·  a second route between floors; squads use it when the main landing is contested"
		"stairs": return "Stairwell  ·  select infantry, then right-click here to deploy them to the surface"
		"tunnel": return "Surface exit  ·  select vehicles, then right-click here to deploy them through it"
		"bay": return "Vehicle bay  ·  lower vehicles from the surface with the lift"
		"room":
			var room: Dictionary = floor.get("room", {})
			if Floor11.locked(floor):
				return "Blast doors sealed  ·  open them with Lockdown on the command card"
			if room.is_empty():
				return "Module slot  ·  build a module from the command card"
			return "%s  ·  %s" % [Understrike11.ROOMS[room.type].name, Understrike11.ROOMS[room.type].function]
	return ""


# ---------------------------------------------------------------- art
func _load_art() -> void:
	if _loaded:
		return
	_loaded = true
	var p := ART + "manifest.json"
	if not FileAccess.file_exists(p):
		push_warning("UnderFloorView: %s missing (run tools/art/g11_bunker.gd)" % p)
		return
	var man = JSON.parse_string(FileAccess.get_file_as_string(p))
	if not (man is Dictionary):
		return
	for name in man.get("props", {}):
		var rec: Dictionary = man.props[name]
		var t := _load_tex(ART + String(rec.file))
		if t != null:
			_tex[name] = t
			_props[name] = Vector2(float(rec.pivot[0]), float(rec.pivot[1]))
	for kind in man.get("tiles", {}):
		var arr: Array = []
		for v in int(man.tiles[kind]):
			var t2 := _load_tex(ART + "tiles/%s_%d.png" % [kind, v])
			if t2 != null:
				arr.append(t2)
		_tiles[kind] = arr


static func _load_tex(path: String) -> Texture2D:
	if FileAccess.file_exists(path):
		var bytes := FileAccess.get_file_as_bytes(path)
		var im := Image.new()
		if not bytes.is_empty() and im.load_png_from_buffer(bytes) == OK:
			return ImageTexture.create_from_image(im)
	if ResourceLoader.exists(path):
		var t = load(path)
		if t is Texture2D:
			return t
	return null


# ---------------------------------------------------------------- projection + framing
static func iso(x: float, y: float, z: float = 0.0) -> Vector2:
	return Vector2((x - y) * TW, (x + y) * TH - z)


static func cell_of(local: Vector2) -> Vector2:
	var a := local.x / TW
	var b := local.y / TH
	return Vector2((a + b) * 0.5, (b - a) * 0.5)


func _fit() -> void:
	var bounds := Rect2(-D * TW - 20.0, -WH - 40.0, (W + D) * TW + 40.0, (W + D) * TH + WH + LIP + 64.0)
	var s := minf(content_rect.size.x / bounds.size.x, content_rect.size.y / bounds.size.y)
	_scale = clampf(floorf(s * 4.0) / 4.0, 0.5, 3.0)
	var origin := content_rect.get_center() - bounds.get_center() * _scale
	position = origin.round()
	scale = Vector2(_scale, _scale)


func to_screen(cell: Vector2, z: float = 0.0) -> Vector2:
	return position + iso(cell.x, cell.y, z) * _scale


# ---------------------------------------------------------------- frame
func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_fit()
	_update_cabin()
	_update_hover()
	queue_redraw()
	_glows.queue_redraw()
	_labels.queue_redraw()


func _update_cabin() -> void:
	_cabin = {"visible": false, "here": false, "z": 0.0}
	var lift: Dictionary = entrance().get("understrike_lift", {})
	if lift.is_empty() or current_floor().is_empty():
		return
	var target_depth := 0
	var fl := floors()
	for i in fl.size():
		if int(fl[i].id) == int(lift.get("floor_id", -1)):
			target_depth = i + 1
	if target_depth == 0:
		return
	var f := 0.0   # fraction of the way from the surface (0) to the target floor (1)
	var phase := String(lift.get("phase", ""))
	var progress := clampf(float(lift.get("ticks", 0)) / Understrike11.TRAVEL_TICKS, 0.0, 1.0)
	if bool(lift.get("up", false)):
		match phase:
			"opening": f = 1.0
			"travelling": f = smoothstep(0.0, 1.0, progress)
	else:
		match phase:
			"travelling": f = smoothstep(0.0, 1.0, 1.0 - progress)
			"closing": f = 1.0
	var gap := f * target_depth - float(floor_index + 1)   # < 0: cabin above this floor, > 0: below
	if absf(gap) >= 1.0:
		return
	_cabin = {"visible": true, "here": absf(gap) < 0.02, "z": -gap * 110.0}


# ---------------------------------------------------------------- drawing (floor space)
func _draw() -> void:
	var vp := get_viewport_rect().size
	draw_rect(Rect2(-position / _scale, vp / _scale), BG)
	var floor := current_floor()
	if floor.is_empty() or _tiles.is_empty():
		return
	_draw_rock()
	_draw_floor(floor)
	_draw_markings(floor)
	_draw_lips()
	_draw_orders(floor)
	_draw_objects(floor)


func _tile(kind: String, x: int, y: int) -> Texture2D:
	var arr: Array = _tiles.get(kind, [])
	if arr.is_empty():
		return null
	var h := posmod(x * 73 + y * 151 + posmod(x * y, 7), 23)
	return arr[0] if h > arr.size() * 3 else arr[h % arr.size()]


func _draw_rock() -> void:
	for y in range(-7, D + 1):
		for x in range(-7, W + 1):
			if x >= 0 and y >= 0:
				continue
			var a := clampf(1.05 - float(maxi(-x, -y)) * 0.15, 0.0, 1.0)
			var t := _tile("rock", x, y)
			if t != null and a > 0.0:
				draw_texture(t, iso(x, y, WH) - Vector2(32, 0), Color(0.78, 0.78, 0.78, a))


func _draw_floor(floor: Dictionary) -> void:
	var dark := _dim(floor)
	# openings first: the slab drawn after them hides the parts of the shaft and stairwell under the floor in front
	_sprite("lift_pit", Vector2(LIFT.position), 0.0, dark)
	_sprite("stairs", Vector2(STAIRS.position), 0.0, dark)
	if Floor11.rear_stair_ready(floor):
		_sprite("stairs", Vector2(REAR.position), 0.0, dark)
	for y in D:
		for x in W:
			if LIFT.has_point(Vector2i(x, y)) or STAIRS.has_point(Vector2i(x, y)) \
					or (Floor11.rear_stair_ready(floor) and REAR.has_point(Vector2i(x, y))):
				continue
			var t := _tile("conc", x, y)
			if t != null:
				draw_texture(t, iso(x, y) - Vector2(32, 0), dark)


## Painted floor markings: vehicle bay brackets, the walkway lane and the module-slot tape.
func _draw_markings(floor: Dictionary) -> void:
	var paint := Color(0.86, 0.68, 0.24, 0.85)
	for c in BAYS:
		var corners := [Vector2(-1.5, -1.4), Vector2(1.5, -1.4), Vector2(1.5, 1.4), Vector2(-1.5, 1.4)]
		for k in 4:
			var a: Vector2 = c + corners[k]
			var b: Vector2 = a.lerp(c + corners[(k + 1) % 4], 0.25)
			var p: Vector2 = a.lerp(c + corners[(k + 3) % 4], 0.25)
			draw_line(iso(a.x, a.y), iso(b.x, b.y), paint, 2.0)
			draw_line(iso(a.x, a.y), iso(p.x, p.y), paint, 2.0)
	var lane := Color(0.86, 0.68, 0.24, 0.45)
	var x := 5.6
	while x < W - 0.4:
		draw_line(iso(x, 5.6), iso(minf(x + 0.5, W - 0.2), 5.6), lane, 2.0)
		x += 0.9
	var y := 5.6
	while y < D - 0.4:
		draw_line(iso(5.6, y), iso(5.6, minf(y + 0.5, D - 0.2)), lane, 2.0)
		y += 0.9
	if floor.get("room", {}).is_empty():
		var r := Rect2(ROOM.position.x + 0.6, ROOM.position.y + 0.6, ROOM.size.x - 1.2, ROOM.size.y - 1.2)
		var pts := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for k in 4:
			var a2: Vector2 = pts[k]
			var b2: Vector2 = pts[(k + 1) % 4]
			var n := int(a2.distance_to(b2) / 0.5)
			for s in n:
				if s % 2 == 0:
					var p0 := a2.lerp(b2, float(s) / n)
					var p1 := a2.lerp(b2, float(s + 1) / n)
					draw_line(iso(p0.x, p0.y), iso(p1.x, p1.y), Color(0.86, 0.68, 0.24, 0.7), 2.0)


## Route lines of the selected units on this floor (green move, red attack-move, amber leaving the floor).
func _draw_orders(floor: Dictionary) -> void:
	for u in selected_units():
		var o: Dictionary = u.get("uorder", {})
		if o.is_empty() or String(o.get("type", "")) == "hold" or not u.has("ufp") or Floor11.floor_of(entrance(), u) != floor \
				or u.has("ustair"):
			continue
		if String(o.get("phase", "")) == "blocked":   # no route: a red cross over the unit
			var c := iso((u.ufp as Vector2).x, (u.ufp as Vector2).y) + Vector2(0, -26)
			draw_line(c + Vector2(-5, -5), c + Vector2(5, 5), Color(0.95, 0.35, 0.3), 2.0)
			draw_line(c + Vector2(-5, 5), c + Vector2(5, -5), Color(0.95, 0.35, 0.3), 2.0)
			continue
		var col := Color(0.95, 0.4, 0.35, 0.8) if String(o.type) == "attack_move" else Color(0.62, 0.95, 0.55, 0.8)
		if int(o.get("floor_id", -1)) != int(floor.id):
			col = Color(0.9, 0.7, 0.3, 0.85)
		var prev: Vector2 = u.ufp
		for wp in o.get("path", []):
			draw_line(iso(prev.x, prev.y), iso((wp as Vector2).x, (wp as Vector2).y), col, 2.0)
			prev = wp
		if int(o.get("floor_id", -1)) == int(floor.id) and o.has("target"):
			var t: Vector2 = o.target
			draw_circle(iso(t.x, t.y), 4.0, col)


func _draw_lips() -> void:
	for x in W:
		_sprite("lip_y", Vector2(x, D - 1))
	for y in D:
		_sprite("lip_x", Vector2(W - 1, y))


func _sprite(name: String, cell: Vector2, z: float = 0.0, mod: Color = Color.WHITE) -> void:
	var t: Texture2D = _tex.get(name)
	if t == null:
		return
	var piv: Vector2 = _props.get(name, Vector2.ZERO)
	draw_texture(t, iso(cell.x, cell.y, z) - piv, mod)


func _dim(floor: Dictionary) -> Color:
	if floor.has("occupied_by"):
		return Color(0.80, 0.64, 0.62)
	if not _powered():
		return Color(0.64, 0.62, 0.58)
	return Color.WHITE


func _powered() -> bool:
	var w := world()
	var e := entrance()
	return w != null and not e.is_empty() and Understrike11.bunker_has_power(w, e)


func _draw_objects(floor: Dictionary) -> void:
	var items: Array = []   # [sort key, callable]
	var dark := _dim(floor)
	items.append([-2.0, _sprite.bind("wall_corner", Vector2.ZERO, 0.0, dark)])
	var tunnel := floor.has("surface_exit")
	for x in W:
		if tunnel and x >= TUNNEL_X and x < TUNNEL_X + 3:
			continue
		items.append([float(x) - 0.6, _sprite.bind("wall_x_" + _wall_deco(x), Vector2(x, 0), 0.0, dark)])
	if tunnel:
		items.append([float(TUNNEL_X) - 0.6, _sprite.bind("tunnel", Vector2(TUNNEL_X, 0), 0.0, dark)])
	for y in D:
		items.append([float(y) - 0.6, _sprite.bind("wall_y_" + _wall_deco(y + 3), Vector2(0, y), 0.0, dark)])
	if floor.has("boring"):
		items.append([float(TUNNEL_X) + 0.8, _sprite.bind("bore", Vector2(TUNNEL_X + 0.4, 0.15), 0.0, dark)])
	# partitions + blast doors around the module room
	for x in range(ROOM.position.x, W):
		if x == DOOR_X:
			items.append([float(x + ROOM.position.y) + 0.4, _sprite.bind("door_x_closed" if Floor11.locked(floor) else "door_x", Vector2(x, ROOM.position.y), 0.0, dark)])
		elif x != DOOR_X + 1:
			items.append([float(x + ROOM.position.y) - 0.1, _sprite.bind("part_x", Vector2(x, ROOM.position.y), 0.0, dark)])
	for y in range(ROOM.position.y + 1, D):
		if y == DOOR_Y:
			items.append([float(ROOM.position.x + y) + 0.4, _sprite.bind("door_y_closed" if Floor11.locked(floor) else "door_y", Vector2(ROOM.position.x, y), 0.0, dark)])
		elif y != DOOR_Y + 1:
			items.append([float(ROOM.position.x + y) - 0.1, _sprite.bind("part_y", Vector2(ROOM.position.x, y), 0.0, dark)])
	items.append([float(STAIRS.position.x + STAIRS.position.y) - 1.0, _sprite.bind("stairs_rail", Vector2(STAIRS.position), 0.0, dark)])
	if Floor11.rear_stair_ready(floor):
		items.append([float(REAR.position.x + REAR.position.y) - 1.0, _sprite.bind("stairs_rail", Vector2(REAR.position), 0.0, dark)])
	elif floor.has("rear_stair"):
		items.append([float(REAR.position.x + REAR.position.y) + 1.0, _sprite.bind("cn_scaffold", Vector2(REAR.position), 0.0, dark)])
	# lift: cabin (when on or near this floor), then the rim and guide posts
	var lift_key := float(LIFT.position.x + LIFT.position.y)
	if bool(_cabin.visible):
		var shade := dark.darkened(clampf(-float(_cabin.z) / 110.0, 0.0, 1.0) * 0.6)
		items.append([lift_key + 0.1, _sprite.bind("lift_cabin", Vector2(LIFT.position), float(_cabin.z), shade)])
	items.append([lift_key + 0.2, _sprite.bind("lift_rim", Vector2(LIFT.position), 0.0, dark)])
	# module props
	var room: Dictionary = floor.get("room", {})
	var layout_key := "_unfitted"
	if not room.is_empty():
		layout_key = "_building" if int(room.get("remaining_ticks", 0)) > 0 else String(room.type)
	for rec in LAYOUTS.get(layout_key, []):
		var fp: Vector2 = FP.get(String(rec[0]), Vector2.ONE)
		var key := float(rec[1]) + float(rec[2]) + (fp.x + fp.y) * 0.5
		items.append([key, _sprite.bind(String(rec[0]), Vector2(float(rec[1]), float(rec[2])), 0.0, dark)])
	# units
	_units.clear()
	for u in _unit_slots(floor):
		var cell: Vector2 = u.cell
		items.append([cell.x + cell.y, _draw_unit.bind(u)])
	items.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
	for it in items:
		(it[1] as Callable).call()


func _wall_deco(i: int) -> String:
	if i % 5 == 2:
		return "light"
	if i % 7 == 4:
		return "panel"
	if i % 9 == 6:
		return "vent"
	if i % 11 == 8:
		return "sign"
	return "pipes" if i % 2 == 0 else "plain"


# ---------------------------------------------------------------- units
## Where each unit on this floor stands (tile coords). Parked vehicles take the bays, cabin cargo the lift deck,
## infantry form up in the hall (or in the barracks), raiders hold the lift landing.
func _unit_slots(floor: Dictionary) -> Array:
	var out: Array = []
	var e := entrance()
	var w := world()
	var moving_ids: Array = e.get("understrike_transfer", {}).get("unit_ids", [])
	for unit in floor.get("vehicles", []):
		if moving_ids.has(int(unit.id)):
			continue   # riding the lift between floors
		out.append({"unit": unit, "cell": unit.get("ufp", BAYS[0]), "facing": float(unit.get("ufacing", PI * 0.25)), "side": fid})
	if bool(_cabin.visible):
		var cargo: Array = e.get("understrike_lift", {}).get("units", [])
		var spots := [Vector2(2.4, 3.6), Vector2(3.6, 2.4), Vector2(2.4, 2.4)]
		for i in cargo.size():
			out.append({"unit": cargo[i], "cell": Vector2(LIFT.position) + spots[i % 3], "facing": PI * 0.25,
				"side": fid, "z": float(_cabin.z)})
	for unit in Understrike11.infantry_on_floor(e, int(floor.id)):
		if unit.has("understrike_march") or unit.has("ustair") or moving_ids.has(int(unit.id)):
			continue   # on the stairs or in the lift between floors
		out.append({"unit": unit, "cell": unit.get("ufp", Floor11.STAIR_LANDING), "facing": float(unit.get("ufacing", PI * 0.25)), "side": fid})
	var hostile_owner := int(floor.get("occupied_by", floor.get("raid", {}).get("owner", -1)))
	if hostile_owner >= 0:
		var def := _hostile_def(hostile_owner)
		for r in floor.get("raiders", []):
			out.append({"unit": {"id": int(r.id), "def": def, "hp": 1, "max_hp": 1}, "cell": r.pos, "facing": float(r.get("facing", PI * 1.25)),
				"side": hostile_owner, "hostile": true})
	var tick := w.tick if w != null else 0
	for slot in out:
		var u: Dictionary = slot.unit
		slot["moving"] = u.has("uorder") and String(u.uorder.get("type", "")) != "hold" and String(u.uorder.get("phase", "")) != "lift"
		slot["firing"] = slot.get("hostile", false) and int(_t * 3.0 + float(u.id)) % 5 == 0 or tick - int(u.get("ufire", -100)) < 4
	return out


func _hostile_def(owner: int) -> String:
	var w := world()
	if w == null or not w.factions.has(owner):
		return "rifleman"
	var role := Content.role(String(w.factions[owner].get("faction_def", "")), "infantry")
	var spawns: Array = Content.production(role).get("spawns", [])
	return String(spawns[0]) if not spawns.is_empty() else role


func _draw_unit(slot: Dictionary) -> void:
	var u: Dictionary = slot.unit
	var cell: Vector2 = slot.cell
	var z := float(slot.get("z", 0.0))
	var col: Color = mv.team_color(int(slot.side)) if mv != null and mv.has_method("team_color") else Color(0.5, 0.7, 0.9)
	var hostile := bool(slot.get("hostile", false))
	var proxy := {"id": int(u.id), "def": String(u.def), "kind": "unit", "facing": float(slot.facing),
		"moving": bool(slot.get("moving", false)), "firing": 1 if bool(slot.get("firing", false)) else 0}
	var spr := ArtCatalog.entity_sprite(proxy, col, _t)
	var tex: Texture2D = spr.get("texture")
	if tex == null:
		return
	var anchor := iso(cell.x, cell.y, z)
	var sel := selection.has(int(u.id))
	if sel or hover_id == int(u.id):
		var big := not Understrike11.bunked_infantry(entrance()).has(u)
		var ring := ArtCatalog.selection_ring(1.5 if big else 0.6)
		draw_texture(ring, anchor - ring.get_size() * 0.5, Color(1, 1, 1, 1.0 if sel else 0.55))
	var off: Vector2 = spr.get("offset", Vector2.ZERO)
	var mod := Color(1, 0.86, 0.86) if hostile else Color.WHITE
	if bool(spr.get("flip_h", false)):
		draw_texture_rect(tex, Rect2(anchor + Vector2(-off.x, off.y), Vector2(-tex.get_size().x, tex.get_size().y)), false, mod)
	else:
		draw_texture(tex, anchor + off, mod)
	if hostile:
		return
	var hp := float(u.get("hp", 1)) / maxf(1.0, float(u.get("max_hp", 1)))
	if hp < 0.999 or sel:
		var bw := 22.0
		var bp := anchor + Vector2(-bw * 0.5, off.y - 5.0)
		draw_rect(Rect2(bp, Vector2(bw, 3)), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(bp, Vector2(bw * hp, 3)), GREEN if hp > 0.5 else (AMBER if hp > 0.25 else RED))
	var rect := Rect2(anchor + off, tex.get_size())
	_units.append({"id": int(u.id), "rect": Rect2(position + rect.position * _scale, rect.size * _scale), "unit": u})


# ---------------------------------------------------------------- lights (additive child)
func _draw_lights() -> void:
	var floor := current_floor()
	if floor.is_empty() or not visible:
		return
	var powered := _powered()
	var raid := floor.has("raid") or floor.has("occupied_by")
	var room: Dictionary = floor.get("room", {})
	for c in LIGHTS_HALL:
		_glow("glow_cool" if powered else "glow_amber", c, 0.42 if powered else 0.40 + 0.12 * sin(_t * 2.0 + c.x))
	for c in LIGHTS_ROOM:
		var lit := powered and not room.is_empty()
		_glow("glow_warm" if lit else "glow_amber", c, 0.45 if lit else 0.25)
	if raid:
		var pulse := 0.55 + 0.45 * absf(sin(_t * 3.2))
		_glow("glow_red", Vector2(6.5, 4.2), pulse)
		_glow("glow_red", Vector2(13.0, 10.0) if floor.has("occupied_by") else Vector2(3.0, 3.0), pulse * 0.8)


func _glow(name: String, cell: Vector2, a: float) -> void:
	var t: Texture2D = _tex.get(name)
	if t != null:
		_glows.draw_texture(t, iso(cell.x, cell.y) - t.get_size() * 0.5, Color(1, 1, 1, clampf(a, 0.0, 1.0)))


# ---------------------------------------------------------------- labels (screen space)
func _label(p: Vector2, text: String, col: Color, size: int, bold := true, center := false) -> void:
	var f: Font = UiKit.font(bold)
	var pos := p
	if center:
		pos.x -= f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * 0.5
	_labels.draw_string_outline(f, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color(0, 0, 0, 0.85))
	_labels.draw_string(f, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _draw_labels() -> void:
	var floor := current_floor()
	if floor.is_empty() or not visible:
		return
	var e := entrance()
	var w := world()
	var room: Dictionary = floor.get("room", {})
	var name := "MODULE SLOT"
	if not room.is_empty():
		name = String(Understrike11.ROOMS[room.type].name).to_upper()
	_label(to_screen(Vector2(ROOM.position.x + 0.6, ROOM.position.y + 0.3), 40.0), name, AMBER, 14)
	var lift: Dictionary = e.get("understrike_lift", {})
	var lift_text := "LIFT  ·  at surface"
	if bool(_cabin.get("here", false)):
		lift_text = "LIFT  ·  here"
	elif not lift.is_empty():
		lift_text = "LIFT  ·  moving"
	_label(to_screen(Vector2(LIFT.position.x + 2.0, LIFT.position.y + 4.7)), lift_text, TEXT, 13, true, true)
	var up := "SURFACE" if floor_index == 0 else "B%d" % floor_index
	var below := "B%d" % (floor_index + 2) if floor_index + 1 < floors().size() else "none"
	_label(to_screen(Vector2(STAIRS.position.x + 1.0, STAIRS.position.y + 3.7)), "STAIRS  up %s  ·  down %s" % [up, below], TEXT, 12, true, true)
	if floor.has("rear_stair"):
		var rs: Dictionary = floor.rear_stair
		var rtext := "REAR STAIRS  down B%d" % (floor_index + 2)
		if int(rs.get("remaining_ticks", 0)) > 0:
			rtext = "BUILDING REAR STAIRS  %d%%" % int(100.0 * (1.0 - float(rs.remaining_ticks) / Floor11.STAIR_TICKS))
		_label(to_screen(Vector2(REAR.position.x + 1.0, REAR.position.y + 3.7)), rtext, AMBER if int(rs.get("remaining_ticks", 0)) > 0 else TEXT, 12, true, true)
	elif floor_index > 0 and Floor11.rear_stair_ready(floors()[floor_index - 1]):
		_label(to_screen(Vector2(REAR.position.x + 1.0, REAR.position.y + 3.7)), "REAR STAIRS  up B%d" % floor_index, TEXT, 12, true, true)
	if e.has("understrike_transfer") or not e.get("understrike_transfer_queue", []).is_empty():
		_label(to_screen(Vector2(LIFT.position.x + 2.0, LIFT.position.y + 5.5)), "moving vehicles between floors", AMBER, 12, true, true)
	if attack_armed:
		_label(get_viewport().get_mouse_position() + Vector2(14, -10), "ATTACK MOVE", RED, 13)
	var vehicles: Array = floor.get("vehicles", [])
	for i in BAYS.size():
		_label(to_screen(BAYS[i] + Vector2(1.2, 1.9)), "BAY %d" % (i + 1), TEXT if i < vehicles.size() else DIM, 12, true, true)
	var centre := to_screen(Vector2(ROOM.position.x + ROOM.size.x * 0.5, ROOM.position.y + ROOM.size.y * 0.5), 46.0)
	if room.is_empty():
		_label(centre, "Build a module from the command card", TEXT, 14, true, true)
	elif int(room.get("remaining_ticks", 0)) > 0:
		var p := 1.0 - float(room.remaining_ticks) / Understrike11.ROOM_BUILD_TICKS
		var bw := 180.0
		var bp := centre + Vector2(-bw * 0.5, 8.0)
		_labels.draw_rect(Rect2(bp - Vector2(1, 1), Vector2(bw + 2, 8)), Color(0, 0, 0, 0.8))
		_labels.draw_rect(Rect2(bp, Vector2(bw * p, 6)), AMBER)
		var paused := w != null and not Understrike11.bunker_has_power(w, e)
		_label(centre, "CONSTRUCTION PAUSED  ·  no power" if paused else "BUILDING %s  %d%%" % [name, int(p * 100.0)], AMBER, 14, true, true)
	var banner := ""
	var bcol := RED
	if floor.has("occupied_by"):
		banner = "SECTOR OCCUPIED  ·  hostile strength %d" % int(floor.get("occupation_strength", 2))
	elif floor.has("raid"):
		# contact first; with Security online the report is revised once the raiders commit to a target
		banner = "RAID  ·  contact at the lift landing"
		if Understrike11.room_online(e, "security") and int(floor.raid.get("pressure", 0)) >= 6:
			banner = "RAID  ·  raiders heading for the %s" % (name.capitalize() if not room.is_empty() else "module slot")
	elif int(floor.get("repair_ticks", 0)) > 0:
		banner = "RESTORING SECTOR"
		bcol = AMBER
	elif not _powered():
		banner = "POWER OFFLINE  ·  emergency lighting"
		bcol = AMBER
	if banner != "":
		var bpos := to_screen(Vector2(LIFT.position.x + 8.0, LIFT.position.y - 0.5), WH + 30.0)
		_label(bpos, banner, Color(bcol, 0.75 + 0.25 * sin(_t * 4.0)), 16, true, true)
	if Floor11.locked(floor):
		var sealed := Floor11.sealed_units(e, floor).size()
		var ltext := "LOCKDOWN  ·  blast doors sealed" + ("  ·  %d of your units inside" % sealed if sealed > 0 else "")
		_label(to_screen(Vector2(ROOM.position.x + 6.5, ROOM.position.y + 0.2), 62.0), ltext, RED if floor.has("raid") or floor.has("occupied_by") else AMBER, 13, true, true)
	var badge := content_rect.position + Vector2(16, 34)
	_label(badge, "B%d" % (floor_index + 1), AMBER, 28)
	_label(badge + Vector2(60, -6), name if not room.is_empty() else "UNFITTED FLOOR", TEXT, 16)
	_label(badge + Vector2(60, 14), "%s  ·  floor %d of %d" % [String(floor.get("rock", "rock")).capitalize(), floor_index + 1, floors().size()], DIM, 12, false)
	var keys := "V / Esc  surface     PgUp / PgDn / wheel  floors"
	var kf: Font = UiKit.font(false)
	_label(Vector2(content_rect.end.x - 16 - kf.get_string_size(keys, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x, content_rect.position.y + 26), keys, DIM, 12, false)
	if _drag_from != null and (_drag_now - (_drag_from as Vector2)).length() > 6.0:
		var r := Rect2(_drag_from as Vector2, _drag_now - (_drag_from as Vector2)).abs()
		_labels.draw_rect(r, Color(0.62, 0.95, 0.55, 0.12))
		_labels.draw_rect(r, Color(0.62, 0.95, 0.55, 0.8), false, 1.0)


# ---------------------------------------------------------------- input
func _update_hover() -> void:
	var m := get_viewport().get_mouse_position()
	hover_id = -1
	if not content_rect.has_point(m):
		hover_area = ""
		return
	for i in range(_units.size() - 1, -1, -1):
		if (_units[i].rect as Rect2).has_point(m):
			hover_id = int(_units[i].id)
			break
	hover_area = _area_at(cell_of((m - position) / _scale))


func _area_at(c: Vector2) -> String:
	var ci := Vector2i(floori(c.x), floori(c.y))
	if LIFT.has_point(ci):
		return "lift"
	if STAIRS.has_point(ci):
		return "stairs"
	if current_floor().has("rear_stair") and REAR.has_point(ci):
		return "rear"
	if current_floor().has("surface_exit") and c.y < 1.5 and c.x >= TUNNEL_X and c.x < TUNNEL_X + 3:
		return "tunnel"
	for b in BAYS:
		if absf(c.x - b.x) < 1.6 and absf(c.y - b.y) < 1.5:
			return "bay"
	if ROOM.has_point(ci):
		return "room"
	return ""


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and not content_rect.has_point(mb.position):
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and attack_armed:
				attack_armed = false
				_order("attack_move", cell_of((mb.position - position) / _scale))
			elif mb.pressed:
				_drag_from = mb.position
				_drag_now = mb.position
			elif _drag_from != null:
				_finish_select(mb.position, mb.shift_pressed)
				_drag_from = null
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			_right_click()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			floor_requested.emit(floor_index - 1)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			floor_requested.emit(floor_index + 1)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		if _drag_from != null:
			_drag_now = (event as InputEventMouseMotion).position
	elif event is InputEventKey and event.pressed and not event.echo:
		var k := event as InputEventKey
		match k.keycode:
			KEY_A:
				if selection.is_empty():
					return
				attack_armed = true
			KEY_S:
				if selection.is_empty():
					return
				_order("stop", Vector2.ZERO)
			KEY_H:
				if selection.is_empty():
					return
				_order("hold", Vector2.ZERO)
			KEY_PAGEUP:
				floor_requested.emit(floor_index - 1)
			KEY_PAGEDOWN:
				floor_requested.emit(floor_index + 1)
			KEY_V, KEY_B:
				surface_requested.emit()
			KEY_ESCAPE:
				if attack_armed:
					attack_armed = false
				elif not selection.is_empty():
					selection.clear()
					selection_changed.emit(selection.duplicate())
				else:
					surface_requested.emit()
			_:
				return
		get_viewport().set_input_as_handled()


func _finish_select(at: Vector2, additive: bool) -> void:
	var picked: Array = []
	var box := Rect2(_drag_from as Vector2, at - (_drag_from as Vector2)).abs()
	if box.size.length() > 6.0:
		for rec in _units:
			if box.intersects(rec.rect):
				picked.append(int(rec.id))
	elif hover_id >= 0:
		picked.append(hover_id)
	if additive:
		for id in picked:
			if not selection.has(id):
				selection.append(id)
	else:
		selection = picked
	selection_changed.emit(selection.duplicate())


func _right_click() -> void:
	var floor := current_floor()
	var sel := selected_units()
	if floor.is_empty() or sel.is_empty():
		return
	attack_armed = false
	var here: Array = floor_units()
	var on_floor := sel.filter(func(u): return here.has(u))
	var base := {"building_id": entrance_id, "issuer": fid, "floor_id": int(floor.id)}
	var parked: Array = floor.get("vehicles", [])
	var vehicles := on_floor.filter(func(u): return parked.has(u))
	var infantry := on_floor.filter(func(u): return not parked.has(u))
	var one := int(vehicles[0].id) if vehicles.size() == 1 else -1
	var cmd := {}
	match hover_area:
		"lift":
			if not vehicles.is_empty():
				cmd = base.merged({"type": "understrike_lift", "up": true, "vehicle_id": one})
			elif not infantry.is_empty():
				cmd = base.merged({"type": "understrike_deploy_infantry"})
		"stairs":
			if not infantry.is_empty() and infantry.size() == on_floor.size():
				cmd = base.merged({"type": "understrike_deploy_infantry"})
		"tunnel":
			if not vehicles.is_empty():
				cmd = base.merged({"type": "understrike_emerge_vehicle", "vehicle_id": one})
	if not cmd.is_empty():
		command_requested.emit(cmd)
		return
	_order("move", cell_of((get_viewport().get_mouse_position() - position) / _scale))


## Floor-map order for the whole selection (units on other floors route here through the stairs or the lift).
func _order(kind: String, at: Vector2) -> void:
	var floor := current_floor()
	if floor.is_empty() or selection.is_empty():
		return
	command_requested.emit({"type": "understrike_order", "building_id": entrance_id, "issuer": fid,
		"bunker_unit_ids": selection.duplicate(), "order": kind, "floor_id": int(floor.id),
		"target_x": clampf(at.x, 0.5, W - 0.5), "target_y": clampf(at.y, 0.5, D - 0.5)})
