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
signal rail_picked(what: Dictionary)   # slice 4: {kind: train | station | lift | hub, id}
signal maglev_picked(what: Dictionary)   # slice 9: {kind: place, id (maglev_floor13.PLACES or a bay "A1:0"), building_id, floor_id}; {} when it is given up
signal command_requested(cmd: Dictionary)

const ArtCatalog = preload("res://presentation/art/art_catalog.gd")
const UiKit = preload("res://presentation/ui5/kit/ui_kit.gd")
const Understrike11 = preload("res://sim/systems/understrike11.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const Works = preload("res://sim/systems/understrike_works11.gd")
const HT = preload("res://presentation/hud/hud_theme.gd")
const PortalView13 = preload("res://presentation/view/portal_view13.gd")
const RailView13 = preload("res://presentation/view/rail_view13.gd")
const Trips13 = preload("res://sim/systems/trips13.gd")
const PackageLook13 = preload("res://presentation/view/package_look13.gd")   # G13 slice 7: package kits
const FFV = preload("res://presentation/view/full_floor_view13.gd")   # G13 slice 2: full floors drawn from the ART2 manifests
const FindsView13 = preload("res://presentation/view/finds_view13.gd")   # G13 slice 6: finds, refinery, the three machines
const CameraRig13 = preload("res://presentation/view/camera_rig.gd")
const LabView13 = preload("res://presentation/view/lab_view13.gd")   # G13 slice 6: the lab floor and its strip of add-on bays
const StripCanvas13 = preload("res://presentation/view/strip_canvas13.gd")
const Clinic13 = preload("res://presentation/view/clinic_view13.gd")   # G13 slice 3: the clinic wing's own pictures
const FullFloor13 = preload("res://sim/systems/fullfloor13.gd")
const Residents13 = preload("res://presentation/view/residents13.gd")   # G13 slice 3 POP-02: the people of a civilian bunker on the open floor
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
const ROOM := Floor11.ROOM
const DOOR_X := Floor11.DOOR_X
const DOOR_Y := Floor11.DOOR_Y
const TUNNEL_X := 15
const BG := Color("0b0f12")
const AMBER := Color("e3a83a")
const TEXT := Color("dcdfd2")
const DIM := Color("8e9893")
const PLATE := Color(0.03, 0.04, 0.05, 0.82)
const FLOOR_KEYS := "V / Esc  surface     PgUp / PgDn / wheel  floors"
const RED := Color("e0605a")
const GREEN := Color("86c85e")
## Rock columns that would stand in front of a tile (toward the camera) and hide it: cut away to floor level.
const CUT := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2), Vector2i(2, 3)]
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
var view_mode := "hall"   # G13 slice 2 (D14): "hall" | "rooms" (Back Rooms, SHIFT+R), slice 6: | "strip" (the add-on labs, panned); presentation only, reset to "hall" when the floor changes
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
var _floor_layer: Node2D   # B-086: the floor pass (floor, markings, ground decals), drawn behind the light pools
var _glows: Node2D
var _labels: Node2D
var _strip_layer: Node2D   # slice 6: the strip, between this view's own drawing and the lights
var _look := {}          # _frame_look(): the full floor's picture both passes draw this frame
var _look_key := []
var _ci: CanvasItem = self   # where the floor-pass helpers draw: _floor_layer inside its own draw, else this view
var _drag_from = null
var _drag_now := Vector2.ZERO
var _units: Array = []   # last drawn: [{id, rect (screen), unit}]
var _t := 0.0
var _cabin := {"visible": false, "here": false, "z": 0.0}
var plan_mode := {}        # {kind: corridor | wing | stair, template}: a dig tool is armed
var picked_find := -1      # G13 slice 6: the find the player clicked (its chamber or its mark), the refinery wing, the add-on lab (-1: none)
var picked_plant := -1
var picked_addon := -1
var strip_focus := LabView13.START   # the point of the strip in the middle of the screen (local px): the pan. The view's alone, never an order, a save or the hash
var picked_work := -1      # G13 B-356: the clinic wing the player clicked (-1: none); its card shows while no unit is selected
var _plan := {}            # what the armed tool would dig under the cursor (Works.plan + the sim's verdict)
var _plan_from = null      # corridor drag: the tile the press started on
var _dig := {"open": {}, "planned": {}, "doors": {}, "shown": {}, "cut": {}, "blueprint": false}
var _intel := {}           # floor id -> last raider positions seen with sensor coverage
var _intel_live := true
const PORTAL_LABEL_Y := 128.0   # px above the floor: over the chamber's wall top (sprite pivot y -121)
var _rail13 := RailView13.new()        # G13 slice 4: station, hub, freight lift and trains, drawn from their own manifest
var _portal13 := PortalView13.new()   # G13: the link portal drawn from its own manifest
var _residents := Residents13.new()
var maglev_pan := FFV.MaglevFloor13.Pan.new()   # slice 9: where the player looks on the maglev terminal; never in the simulation
var _portals: Array = []              # PortalView13.info() of every portal wing on this floor (empty with G13 off)
var _portal_anim: Dictionary = {}     # portal id -> {leaf, boom} frames in play
var _portal_notes: Array = []         # [{cell, text}] a vehicle waiting at the portal and why
var _ring: Dictionary = {}            # unit id -> PortalView13.ring_drive() for a vehicle driving out of or into a mouth
var _entering: Array = []             # slots of vehicles that are in a link already but still drive into its mouth
var _ring_pieces: Dictionary = {}      # key of a ring drawing -> its PortalView13.ring_pieces (see _draw_in_ring)
var _enter_pid: Dictionary = {}        # unit id -> portal id it drives into (kept after the sim's `entered` is over, while the picture goes on)
var _enter_go: Dictionary = {}         # unit id -> tick its drive into a mouth began (after its turn)
var _faces: Dictionary = {}           # unit id -> the facing drawn (vehicles turn with their path or at a rate; the sim sets its facing at once)
var _face_tick := -1
var _face_goal: Dictionary = {}       # unit id -> {goal, ufp, trail, still, row_at, driving, travel, moved}: the hull's path chord and row state (B-102; view only, never saved)
const FACE_REACH_MAX := 1.5   # tiles: the hull points from its path this far behind its centre to this far ahead (at most HALF_LEN, B-102)
const FACE_ROW_TICKS := 4     # a sprite row once shown is kept this many ticks (no one-frame row, B-096)
const FACE_ROW_MARGIN := 0.12 # radians: a hull enters a new row only when its goal is this far inside it (a grazing jog does not flick a row, a stop does not pop one)
const FACE_STOP_TICKS := 4    # ticks without moving before a vehicle counts as stopped (then the sim's facing is the goal)
const FACE_JUMP := 3.0        # tiles: a vehicle that moved further between two updates was placed, not driven: its facing shows at once
const FACE_SLIDE := 0.2       # tiles: a hull more than 45 degrees off its travel turns fast enough to drive at most about this far so (B-110; an IFV, 0.216 a tick, turns to within 45 degrees in one update)
const FACE_REVERSE := PI * 0.6   # radians: an update's travel turned further than this from the last one reversed or pivoted: its trail is not behind it
const FACE_TRAIL_STEP := 0.05 # tiles between the trail's kept points (the newest is always the vehicle)
const FACE_TRAIL_MAX := 64    # trail points at most (A-code-10 F5; the distance trim keeps about FACE_REACH_MAX / FACE_TRAIL_STEP)
const FF_BUDGET_USEC := 2000   # B-080: main-thread time a frame gives to starting floor-frame rebuilds (finished ones are always installed)
const FF_RUNNING := 8          # rebuilds on the worker pool at once (a floor's vehicles turning together finish in about two frames)
const FF_QUEUE := 96           # rebuilds waiting; a picture wanted now goes first, prefetch is dropped when full
var _tags: Array = []          # B-339: screen boxes of the floor tags drawn this frame, so no tag is drawn over another
var _ff_queue: Array = []      # [[texture, view scale]] waiting
var _ff_running: Array = []    # _ff_job dicts on the worker pool (never changed once the task starts)
var _ff_tasks: Dictionary = {}   # B-083: job id -> WorkerThreadPool task id; main thread only, the worker never sees it
var _ff_seq := 0
const FF_WAITED_KEEP := 256   # B-094
var _ff_waited: Array = []     # task ids waited on, in order (tests: each exactly once)
var _ff_pending: Dictionary = {}   # cache key -> true: queued or running
var _ff_units: Dictionary = {}     # unit id -> true: its built frames were queued since this floor was entered
var ff_usec := 0               # floor-frame work on the main thread since the last _pump_floor_frames, that call included (tests, cost)


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# B-086: draw order is floor layer, light pools, then this view (lips, orders, units, walls, props), then labels.
	# The additive pools light the floor and what is painted on it, never a unit, wall or prop standing over it.
	_floor_layer = Node2D.new()
	_floor_layer.name = "Floor"
	_floor_layer.show_behind_parent = true
	_floor_layer.draw.connect(_draw_floor_pass)
	add_child(_floor_layer)
	_glows = Node2D.new()
	_glows.name = "Lights"
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glows.material = mat
	_glows.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_glows.show_behind_parent = true
	_glows.draw.connect(_draw_lights)
	add_child(_glows)
	_strip_layer = StripCanvas13.new()
	_strip_layer.name = "Strip"
	add_child(_strip_layer)
	_labels = Node2D.new()
	_labels.name = "Labels"
	_labels.top_level = true
	_labels.draw.connect(_draw_labels)
	add_child(_labels)
	hide()


# ---------------------------------------------------------------- public API
func open(match_view, player_fid: int, bunker_id: int, index: int) -> void:
	mv = match_view
	if mv is Object and mv.has_signal("world_events") and not mv.world_events.is_connected(_on_hand_over):
		mv.world_events.connect(_on_hand_over)
	fid = player_fid
	entrance_id = bunker_id
	FFV.Life.leave(bunker_id)
	FindsView13.leave(bunker_id)
	LabView13.leave(bunker_id)
	ArtCatalog.prefetch_units(Floor11.bunker_units(entrance()))   # B-095: the hi-def sheets of every vehicle and unit here decode on the worker pool
	_load_art()
	_face_clear()
	_scaffold_at = []
	floor_index = -1
	set_floor(index)
	show()


func close() -> void:
	selection.clear()
	hover_id = -1
	_drag_from = null
	plan_mode = {}
	_plan = {}
	_plan_from = null
	_ff_stop(false)
	FFV.Life.leave()
	if _strip_layer != null:
		_strip_layer.clear()   # before its pictures go
	FindsView13.leave()
	LabView13.leave()
	_residents.leave()
	_face_clear()
	hide()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_ff_stop(false)   # B-080: no rebuild left running on the worker pool
		FFV.Life.leave()
		FindsView13.leave()
		LabView13.leave()
		art_wait()        # B-095: nor the art decode
		FFV.finish_jobs()   # nor a full floor's sheets
		FFV.MaglevFloor13.finish()   # nor the maglev terminal's


## Arm a dig tool (command card): the dig zones drop to a floor-level plan and the cursor carries the footprint.
func begin_plan(kind: String, template: String = "") -> void:
	plan_mode = {"kind": kind, "template": template}
	_plan_from = null
	_drag_from = null
	attack_armed = false
	selection_changed.emit(selection.duplicate())


func cancel_plan() -> void:
	if plan_mode.is_empty():
		return
	plan_mode = {}
	_plan = {}
	_plan_from = null
	selection_changed.emit(selection.duplicate())


func set_floor(index: int) -> void:
	var was := floor_index
	floor_index = clampi(index, 0, maxi(0, floors().size() - 1))
	if floor_index != was:
		view_mode = "hall"
		strip_focus = LabView13.START
		_clear_picked13()
	_ff_units.clear()   # B-080: the vehicles on the floor entered queue their frames again
	_ff_queue.clear()
	_ff_pending.clear()
	for job in _ff_running:
		_ff_pending[job.key] = true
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
		out.append_array(_cabin_riders())
	out.append_array(Understrike11.infantry_on_floor(e, int(floor.id)))
	return out


func selected_units() -> Array:
	return Floor11.bunker_units(entrance()).filter(func(u): return selection.has(int(u.id)))


func hover_text() -> String:
	if not plan_mode.is_empty():
		if String(plan_mode.kind) in ["corridor", "gallery"]:
			return "%s  ·  press on a back wall or a passage and drag through the rock  ·  %s" % ["Vehicle Gallery" if String(plan_mode.kind) == "gallery" else "Corridor",
				"vehicles and infantry" if String(plan_mode.kind) == "gallery" else "infantry only"]
		return "Move the footprint over the rock behind a back wall and click to place it"
	if hover_id >= 0:
		for u in floor_units():
			if int(u.id) == hover_id:
				var d := Content.unit(String(u.def))
				var hp := roundi(100.0 * float(u.get("hp", 1)) / maxf(1.0, float(u.get("max_hp", 1))))
				return "%s  ·  %d%% health" % [String(d.get("name", u.def)), hp]
	var floor := current_floor()
	if hover_area.begins_with("mag:"):
		return FFV.MaglevFloor13.hover_text(hover_area)   # slice 9
	if hover_area.begins_with("wing:"):
		var def: Dictionary = Works.template_def(hover_area.trim_prefix("wing:"))
		return "%s  ·  %s" % [def.name, def.function]
	match hover_area:
		"lift": return "Main lift  ·  select vehicles, then right-click here to send them to the surface"
		"rear": return "Rear stairway  ·  a second route between floors; squads use it when the main landing is contested"
		"stairs":
			if floor.has("blockage") or (floor_index > 0 and floors()[floor_index - 1].has("blockage")):
				return "Main stairs  ·  one flight has collapsed: reopen it or dig a bypass from the command card"
			return "Stairwell  ·  select infantry, then right-click here to deploy them to the surface"
		"tunnel": return "Surface exit  ·  select vehicles, then right-click here to deploy them through it"
		"bay": return "Vehicle bay  ·  lower vehicles from the surface with the lift"
		"dugstair": return "Dug stairway  ·  squads use it when the main landing is contested or the main stairs are blocked"
		"corridor": return "Corridor  ·  infantry only"
		"planned": return "Planned dig  ·  crews open it one tile at a time"
		"room":
			var room: Dictionary = floor.get("room", {})
			if Floor11.locked(floor):
				return "Blast doors sealed  ·  open them with Lockdown on the command card"
			if room.is_empty():
				return "Module slot  ·  build a module from the command card"
			return "%s  ·  %s" % [Understrike11.room_def(room.type).name, Understrike11.room_def(room.type).function]
	return ""


# ---------------------------------------------------------------- art
func _load_art() -> void:
	if _loaded:
		return
	_loaded = true
	var a := _art_now()
	if not _portal13.loaded:   # as PortalView13.load_art fills it
		_portal13.loaded = true
		_portal13.man = a.portal_man
		for name in a.portal_tex:
			_portal13.tex[name] = a.portal_tex[name]
	var p := ART + "manifest.json"
	if not FileAccess.file_exists(p):
		push_warning("UnderFloorView: %s missing (run tools/art/g11_bunker.gd)" % p)
		return
	if not (a.man is Dictionary):
		return
	for name in a.tex:
		_tex[name] = a.tex[name]
		_props[name] = a.props[name]
	for kind in a.tiles:
		_tiles[kind] = (a.tiles[kind] as Array).duplicate()


## B-095: the view's own art (the bunker manifest's props and floor tiles, the G13 portal's props) never changes, so it is loaded once per
## session into _art and shared by every floor view. warm_art() (the bunker switch, at match start) decodes the PNGs on the worker pool
## (B-083 rule: the worker writes only its pre-filled result, the task id stays on the main thread and is waited exactly once); pump_art()
## then makes their textures a few per frame within ART_BUDGET_USEC. _art_now takes what is there and finishes the rest at once: same files,
## same decode, textures made in the same order, so the view draws the same pixels with or without the lead.
const ART_BUDGET_USEC := 2000
static var _art: Dictionary = {}       # finished: {man, portal_man, portal_tex, tex, props, tiles}; {} until complete
static var _art_plan: Dictionary = {}  # {man, portal_man, files: [[path, loader fallback]], decoded: [Image or null], made: [Texture2D or null]}
static var _art_job: Dictionary = {}   # {id, out}: the decode on the worker pool (main thread only)
static var art_waited := 0             # decode tasks waited (tests: each exactly once)


## Starts the decode on the worker pool (once). Main thread.
static func warm_art() -> void:
	if not _art.is_empty() or not _art_job.is_empty():
		return
	_art_begin()
	if not _art_plan.decoded.is_empty() or _art_plan.files.is_empty():
		return
	var out: Array = []
	out.resize(_art_plan.files.size())
	var id := WorkerThreadPool.add_task(_art_decode.bind((_art_plan.files as Array).duplicate(true), out), false, "floor art")
	_art_job = {"id": id, "out": out}


## Once a frame (the bunker switch): when the decode is done, makes textures in file order within ART_BUDGET_USEC.
static func pump_art() -> void:
	if not _art.is_empty() or _art_plan.is_empty():
		return
	if not _art_job.is_empty():
		if not WorkerThreadPool.is_task_completed(int(_art_job.id)):
			return
		art_wait()
	if _art_plan.decoded.is_empty() and not _art_plan.files.is_empty():
		return
	var t0 := Time.get_ticks_usec()
	while _art_plan.made.size() < _art_plan.files.size() and Time.get_ticks_usec() - t0 < ART_BUDGET_USEC:
		_art_make()
	if _art_plan.made.size() == _art_plan.files.size():
		_art_finish()


## Waits for the running decode (once) and keeps its images. Main thread; nothing is left on the worker pool after it.
static func art_wait() -> void:
	if _art_job.is_empty():
		return
	WorkerThreadPool.wait_for_task_completion(int(_art_job.id))
	art_waited += 1
	_art_plan.decoded = _art_job.out
	_art_job = {}


## Tests: forget the art (a running decode is waited first).
static func art_reset() -> void:
	art_wait()
	_art = {}
	_art_plan = {}


## The finished art, made at once from whatever the lead got done (the decode here when it never started).
static func _art_now() -> Dictionary:
	if _art.is_empty():
		_art_begin()
		art_wait()
		if _art_plan.decoded.is_empty() and not _art_plan.files.is_empty():
			var out: Array = []
			out.resize(_art_plan.files.size())
			_art_decode(_art_plan.files, out)
			_art_plan.decoded = out
		while _art_plan.made.size() < _art_plan.files.size():
			_art_make()
		_art_finish()
	return _art


## Both manifests and the files they name, in the order the old loader made them: portal props, bunker props, tiles. Main thread.
static func _art_begin() -> void:
	if not _art_plan.is_empty():
		return
	var pman = null
	if FileAccess.file_exists(PortalView13.DIR + "manifest.json"):
		pman = JSON.parse_string(FileAccess.get_file_as_string(PortalView13.DIR + "manifest.json"))
	var man = null
	if FileAccess.file_exists(ART + "manifest.json"):
		man = JSON.parse_string(FileAccess.get_file_as_string(ART + "manifest.json"))
	var files: Array = []
	if pman is Dictionary:
		for name in pman.get("props", {}):
			files.append([PortalView13.DIR + String(pman.props[name].file), false])   # PortalView13._load_tex: raw PNG only
	if man is Dictionary:
		for name in man.get("props", {}):
			files.append([ART + String(man.props[name].file), true])
		for kind in man.get("tiles", {}):
			for v in int(man.tiles[kind]):
				files.append([ART + "tiles/%s_%d.png" % [kind, v], true])
	_art_plan = {"man": man, "portal_man": pman, "files": files, "decoded": [], "made": []}


## Worker thread (or main, with no lead): writes only out's pre-filled slots.
static func _art_decode(files: Array, out: Array) -> void:
	for i in files.size():
		out[i] = _png(String(files[i][0]))


## The decode of _load_tex and PortalView13._load_tex: the file's PNG as an Image, or null. Touches nothing shared.
static func _png(path: String) -> Image:
	return FFV.ArtFile13.image(path)


## The texture of the next file, as _load_tex makes it (an imported texture when there is no raw PNG and the loader may fall back). Main thread.
static func _art_make() -> void:
	var i: int = _art_plan.made.size()
	var f: Array = _art_plan.files[i]
	var im = _art_plan.decoded[i]
	var t: Texture2D = null
	if im is Image:
		t = ImageTexture.create_from_image(im)
	elif bool(f[1]) and ResourceLoader.exists(String(f[0])):
		var r = load(String(f[0]))
		if r is Texture2D:
			t = r
	_art_plan.decoded[i] = null
	_art_plan.made.append(t)


static func _art_finish() -> void:
	var made: Array = _art_plan.made
	var a := {"man": _art_plan.man, "portal_man": {}, "portal_tex": {}, "tex": {}, "props": {}, "tiles": {}}
	var i := 0
	var pman = _art_plan.portal_man
	if pman is Dictionary:
		a.portal_man = pman.get("props", {})
		for name in a.portal_man:
			if made[i] != null:
				a.portal_tex[name] = made[i]
			i += 1
	var man = _art_plan.man
	if man is Dictionary:
		for name in man.get("props", {}):
			var rec: Dictionary = man.props[name]
			if made[i] != null:
				a.tex[name] = made[i]
				a.props[name] = Vector2(float(rec.pivot[0]), float(rec.pivot[1]))
			i += 1
		for kind in man.get("tiles", {}):
			var arr: Array = []
			for v in int(man.tiles[kind]):
				if made[i] != null:
					arr.append(made[i])
				i += 1
			a.tiles[kind] = arr
	_art = a
	_art_plan = {}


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


## The mode drawn: "rooms" only on a floor that has back rooms to show (a finished full floor).
func shown_mode() -> String:
	var floor := current_floor()
	if view_mode == "strip":   # slice 6: only on a lab floor that has one
		return "strip" if LabView13.has_strip(entrance(), floor) else "hall"
	var room: Dictionary = floor.get("room", {})
	# A52: a floor whose dig / fit stage art is drawn (ad_pass) has its Back Rooms picture too
	return "rooms" if view_mode == "rooms" and (room.has("full13") or FFV.stage_art(floor, "rooms") != "") else "hall"


## The mode of the hall's own picture: the strip lies beside the hall, which stands as in the hall mode.
func _pic_mode() -> String:
	var mode := shown_mode()
	return "hall" if mode == "strip" else mode


## Where parked vehicles stand on the viewed floor (D11): G12's two bays, or the full floor's own points.
## POP-02: the residents drawn on this floor in the last frame, back to front: [{id, rect}], rect in the same pixels as the mouse position.
func residents_drawn() -> Array:
	return _residents.drawn


func bay_points() -> Array:
	return Floor11.bay_points(current_floor())


## A parked vehicle's spot: its own `ufp`, else (a full floor) where the bays it holds put it, else the first bay.
func _home_cell(floor: Dictionary, unit: Dictionary) -> Vector2:
	if unit.has("ufp"):
		return unit.ufp
	if floor.get("room", {}).has("full13"):
		return FullFloor13.bay_spot(floor, unit)
	var pts := Floor11.bay_points(floor)
	return pts[0] if not pts.is_empty() else Floor11.lift_at(floor)


## The Back Rooms frame (s2 section 4): one fixed frame of the hall and every back room of the type, the same 0.25 scale steps, no pan or zoom.
func _fit_rooms() -> void:
	var type := FFV.type_of(current_floor(), "rooms")   # a full floor's, or the type whose stage art is drawn
	var bounds := FFV.AirFloor13.bounds(current_floor()) if FFV.AirFloor13.uses(current_floor()) else FFV.rooms_bounds(type)
	var s := minf(content_rect.size.x / bounds.size.x, content_rect.size.y / bounds.size.y)
	_scale = clampf(floorf(s * 4.0) / 4.0, 0.25, 3.0)
	position = FFV.MaglevFloor13.lies_at(content_rect.get_center(), bounds.get_center(), _scale)   # beside the whole px: an air floor is made of pieces, and stray px stood in them
	scale = Vector2(_scale, _scale)


## Slice 6: the strip's own frame, one scale for the window and the panned point in the middle. Everything that turns the pointer into a tile
## divides by the same `position` and `_scale`, so a click hits what is drawn after a pan.
func _fit_strip() -> void:
	_scale = LabView13.strip_scale(content_rect.size)
	strip_focus = LabView13.clamp_focus(strip_focus, content_rect.size, _scale)
	position = (content_rect.get_center() - strip_focus * _scale).round()
	scale = Vector2(_scale, _scale)


## The strip has a canvas of its own over the hall's: everything in it lies nearer to the eye than anything west of the hall's edge.
func _step_strip() -> void:
	var on := shown_mode() == "strip"
	_strip_layer.visible = on
	if on:
		_strip_layer.step(self, current_floor(), entrance(), _t)
	else:
		_strip_layer.clear()


## Moves the strip under the window by `by` screen px (the picture goes the other way).
func pan_strip(by: Vector2) -> void:
	if shown_mode() == "strip":
		strip_focus = LabView13.clamp_focus(strip_focus + by / _scale, content_rect.size, _scale)


const PAN_SPEED := 900.0   # screen px a second: the map's own (match_view.gd)
const PAN_KEYS := {KEY_LEFT: Vector2.LEFT, KEY_RIGHT: Vector2.RIGHT, KEY_UP: Vector2.UP, KEY_DOWN: Vector2.DOWN}

## The held arrow keys and the window's edge pan the strip as they pan the map.
func _pan_input(delta: float) -> void:
	if not is_inside_tree() or not get_window().has_focus():
		return
	var dir := Vector2.ZERO
	for k in PAN_KEYS:
		if Input.is_physical_key_pressed(k):
			dir += PAN_KEYS[k]
	if mv is Object and bool(mv.get("_edge_pan_enabled")):
		dir += CameraRig13.edge_dir(get_viewport().get_mouse_position(), get_viewport_rect().size)
	if dir != Vector2.ZERO:
		pan_strip(dir.normalized() * PAN_SPEED * delta)


func _clear_picked13() -> void:
	picked_find = -1
	picked_plant = -1
	picked_addon = -1


func _fit_view() -> void:
	if FFV.MaglevFloor13.uses(current_floor()):   # slice 9: 48 x 29 tiles, it pans
		FFV.MaglevFloor13.fit(self)
		return
	if shown_mode() == "rooms" or FFV.AirFloor13.uses(current_floor()):   # slice 5: an air floor is one picture, hall and rooms
		_fit_rooms()
	elif shown_mode() == "strip":
		_fit_strip()
	else:
		_fit()


func _fit() -> void:
	var bounds := Rect2(-D * TW - 20.0, -WH - 40.0, (W + D) * TW + 40.0, (W + D) * TH + WH + LIP + 64.0)
	# the dig zone behind the west wall reaches 200 px past the floor's left corner: keep it on screen too
	var s := minf((content_rect.size.x - 400.0) / bounds.size.x, content_rect.size.y / bounds.size.y)
	_scale = clampf(floorf(s * 4.0) / 4.0, 0.5, 3.0)
	position = FFV.MaglevFloor13.lies_at(content_rect.get_center(), bounds.get_center(), _scale)   # as in _fit_rooms
	scale = Vector2(_scale, _scale)


func to_screen(cell: Vector2, z: float = 0.0) -> Vector2:
	return position + iso(cell.x, cell.y, z) * _scale


# ---------------------------------------------------------------- frame
func _process(delta: float) -> void:
	FFV.MaglevFloor13.pump(self)   # slice 9: also hidden, until its pictures are gone
	if not visible:
		return
	_t += delta
	Clinic13.pulse(world(), entrance(), _world_free())   # before the life floors' pulse, which moves the loading on
	FFV.Life.pulse(world(), entrance(), _world_free())
	LabView13.pulse(world(), fid, entrance(), current_floor(), _world_free(), view_mode == "strip")
	FindsView13.pulse(world(), fid, entrance(), current_floor(), _world_free())
	if shown_mode() == "strip":
		_pan_input(delta)
	_fit_view()
	_update_plan()
	_update_dig()
	_update_portals(delta)
	if RailView13.on(world()):
		_rail13.step(world(), entrance(), floor_index, _world_free(), delta)
	_residents.pulse(self, delta, _world_free())
	_update_scaffold(delta)
	_update_cabin()
	_update_hover()
	_pump_floor_frames()
	queue_redraw()
	_floor_layer.queue_redraw()
	_glows.queue_redraw()
	_labels.queue_redraw()
	_step_strip()


## B-346: how much of the Workshop's bay 4 scaffold stands (FFV._draw_layer). It starts to go when the vehicle starts for the bay and comes back once the
## vehicle has left it; a floor just opened shows it as it is.
var _scaffold := 1.0
var _scaffold_at: Array = []   # [bunker, floor id] it was last shown for

func _update_scaffold(delta: float) -> void:
	var floor := current_floor()
	var goal := 1.0 if FFV.scaffold_stands(floor, entrance()) else 0.0
	var at := [entrance_id, int(floor.get("id", -1))]
	_scaffold = goal if at != _scaffold_at else move_toward(_scaffold, goal, delta / FFV.SCAFFOLD_TIME)
	_scaffold_at = at


# ---------------------------------------------------------------- G13 link portal
func _update_portals(delta: float) -> void:
	var w := world()
	_portals = PortalView13.scan(w, current_floor())
	var zone := String(_portals[0].zone) if not _portals.is_empty() else "n"
	if w != null and PortalView13.on(w):
		PortalView13.step_anim(_portal_anim, _portals, w.tick, Engine.get_process_frames(), _portal13.swing_rates(zone))
		_update_ring(w)
		_update_faces(w, true)
	else:
		_ring.clear()
		_update_faces(w, false)
	_portal_notes = []
	for t in PortalView13.waiting(w, entrance(), current_floor()):
		_portal_notes.append({"cell": t.cell, "text": String(t.reason) if String(t.reason) != "" else "Waiting at the portal."})


## Vehicles driving out of a mouth (trip.emerge, still on the floor) or into one (trip.entered: already the trip's unit, drawn here). The picture's drive is
## longer than the sim's (_carry): it goes on into the dark after the vehicle is in the link and starts before it comes out (B-052).
func _update_ring(w) -> void:
	_ring.clear()
	_entering.clear()
	for k in _enter_go.keys():
		if not net_has_entered(w, int(k)) and not _tail_alive(w, int(k)):
			_enter_go.erase(k)
			_enter_pid.erase(k)
	var floor := current_floor()
	var net: Dictionary = w.sys_state[PortalView13.KEY]
	for tid in _emerge_open.keys():
		if not net.trips.has(tid):
			_emerge_open.erase(tid)
	for id in net.trips:
		var trip: Dictionary = net.trips[id]
		var unit := {}
		var rec := {}
		if trip.has("emerge"):
			var pid := int(trip.emerge.portal)
			unit = _floor_unit(floor, int(trip.unit_id))
			if not unit.is_empty():
				var c := _carry(unit)
				rec = PortalView13.ring_drive("emerge", Trips13.portal_zone(w, pid), w.tick, int(trip.emerge.at) - int(c.ext), int(c.ticks),
					float(c.run), SimWorld.Network13.Links13.eye(w, pid))
		if not rec.is_empty():
			_ring[int(unit.id)] = rec
			continue
		var inside: Dictionary = trip.get("unit", {})   # s2-dbg51: read once: a step on the sim's thread may let it out meanwhile (trip.unit = {})
		if not inside.is_empty():
			var uid2 := int(inside.id)
			if trip.has("entered"):
				_enter_pid[uid2] = int(trip.entered.portal)
			var pid2 := int(_enter_pid.get(uid2, -1))
			if pid2 >= 0 and int(_portal_floor_id(w, pid2)) == int(floor.id) and (trip.has("entered") or _tail_alive(w, uid2)):   # the drive into this floor's mouth; a vehicle that went in on another floor is not drawn here (its way out is _pre_emerge's)
				var cc := _carry(inside)
				var aligned := absf(angle_difference(float(_faces.get(uid2, 0.0)), float(inside.get("ufacing", 0.0)))) < 0.05
				if aligned and not _enter_go.has(uid2):
					_enter_go[uid2] = w.tick   # the turn is finished: only now does the nose go into the ring
				var r2 := PortalView13.ring_drive("enter", Trips13.portal_zone(w, pid2), w.tick, int(_enter_go.get(uid2, w.tick + 100000)), int(cc.ticks),
					float(cc.run), SimWorld.Network13.Links13.eye(w, pid2))
				_entering.append({"unit": inside, "cell": r2.cell, "key_cell": r2.key_cell, "ring": r2, "side": fid, "static": true,
					"facing": float(_faces.get(uid2, inside.get("ufacing", 0.0)))})
			else:
				_pre_emerge(w, trip, inside, floor, net)


## The picture of a vehicle that is still in a link for `_carry.ext` more ticks before it comes out at an eye of this floor, driving out of the dark. Only what the
## sim will do anyway at that eye: the last leg's bay is reserved or an intermediate bunker, the way is open and the lane is clear.
var _emerge_open := {}   # B-328: trip id -> the last answer of Trips13.emerge_block, true: it comes out
var _asked := {}         # B-328: this view's own store of the way searches behind those answers (Trips13._hull_way)


## B-328: true while no sim step runs on its thread, as the other views ask it (a stand-in view of a test has no thread).
func _world_free() -> bool:
	return not (mv is Object and mv.has_method("world_readable")) or mv.world_readable()


## MatchView has just joined a sim step and starts the next one after this: the world is free at every such hand-over, also at a speed that leaves no whole
## frame free (B-328). So the questions of _pre_emerge are asked here, ASK_AHEAD ticks early: the answer is there on the first frame that draws the picture.
func _on_hand_over(_events: Array) -> void:
	var w := world()
	if visible and w != null:
		Clinic13.pulse(w, entrance(), _world_free())
		FFV.Life.pulse(w, entrance(), _world_free())
		LabView13.pulse(w, fid, entrance(), current_floor(), _world_free(), view_mode == "strip")
		FindsView13.pulse(w, fid, entrance(), current_floor(), _world_free())
	if not visible or w == null or not PortalView13.on(w) or not _world_free():
		return
	if RailView13.on(w):
		_rail13.read(w, entrance(), floor_index)   # slice 4
	FFV.MaglevFloor13.read(w, entrance(), floor_index, fid)   # slice 9
	var net: Dictionary = w.sys_state[PortalView13.KEY]
	var floor := current_floor()
	for id in net.trips:
		_ask_emerge(w, net.trips[id], floor, net)


const ASK_AHEAD := 6   # ticks: a hand-over comes at least every MatchView.THREAD_MAX_K, one more may run meanwhile


## The coming-out of `trip` at an eye of `floor`: {end: its portal, left: ticks until it is there, carry}, {} when it comes out elsewhere or not soon.
func _emerge_soon(trip: Dictionary, unit: Dictionary, floor: Dictionary, net: Dictionary) -> Dictionary:
	var route: Array = trip.get("route", [])
	var leg := int(trip.get("leg", 0))
	if not (String(trip.phase) in ["in_link", "returning"]) or leg < 0 or leg >= route.size():
		return {}
	var link: Dictionary = net.links.get(int(route[leg]), {})
	if link.is_empty():
		return {}
	var end := int(link.b) if int(trip.dir) > 0 else int(link.a)
	var port: Dictionary = net.portals.get(end, {})
	if port.is_empty() or int(port.bunker) != entrance_id or int(port.floor_id) != int(floor.get("id", -1)):
		return {}
	var c := _carry(unit)
	var rem := int(link.length) * 1000 - int(trip.pos) if int(trip.dir) > 0 else int(trip.pos)
	var left := ceili(float(rem) / float(maxi(1, int(trip.step))))
	return {"end": end, "left": left, "carry": c} if left <= int(c.ext) + ASK_AHEAD else {}


## Asks the sim, while no step runs, whether the vehicle of `trip` comes out here; the answer stands until the next one (_emerge_open).
func _ask_emerge(w, trip: Dictionary, floor: Dictionary, net: Dictionary) -> void:
	var unit: Dictionary = trip.get("unit", {})
	if unit.is_empty() or _emerge_soon(trip, unit, floor, net).is_empty():
		_emerge_open.erase(int(trip.id))
	else:   # A27: the sim's one pure answer to every gate (owner, closed floor, lane, mouth, hall, next bunker, void hold)
		_emerge_open[int(trip.id)] = Trips13.emerge_block(w, trip, _asked) == ""


func _pre_emerge(w, trip: Dictionary, unit: Dictionary, floor: Dictionary, net: Dictionary) -> void:
	if _world_free():
		_ask_emerge(w, trip, floor, net)
	var soon := _emerge_soon(trip, unit, floor, net)
	if soon.is_empty() or int(soon.left) > int(soon.carry.ext) or not bool(_emerge_open.get(int(trip.id), false)):
		return
	var end := int(soon.end)
	var left := int(soon.left)
	var c: Dictionary = soon.carry
	var seen := unit.duplicate()
	seen.ufacing = Trips13.exit_angle(w, end)   # nose out, as _exit will leave it
	var r := PortalView13.ring_drive("emerge", Trips13.portal_zone(w, end), w.tick, w.tick + left - int(c.ext), int(c.ticks), float(c.run),
		SimWorld.Network13.Links13.eye(w, end))
	_entering.append({"unit": seen, "cell": r.cell, "key_cell": r.key_cell, "ring": r, "side": fid, "static": true, "facing": float(seen.ufacing)})


## The drive the picture of vehicle `unit` makes through a ring: {run: tiles of the centre from the eye, ticks: its length at the vehicle's own speed, ext:
## ticks it runs longer than the sim's Trips13.drive_ticks}. At least the sim's own run, so a def with a short body is never shortened.
func _carry(unit: Dictionary) -> Dictionary:
	var run := Trips13.run_tiles(unit)
	var run_v := maxf(run, PortalView13.carry_run(Trips13.half_len(unit), float(PortalView13.body(String(unit.def)).h)))
	var base := Trips13.drive_ticks(unit)
	var ticks := ceili(float(base) * run_v / run)
	return {"run": run_v, "ticks": ticks, "ext": ticks - base}


## The picture of a vehicle that went into a link is still driving into the dark (past the sim's own end of the drive).
func _tail_alive(w, uid: int) -> bool:
	for t in (w.sys_state[PortalView13.KEY].trips as Dictionary).values():
		var unit: Dictionary = t.get("unit", {})   # read once (_update_ring)
		if int(t.unit_id) == uid and not unit.is_empty() and not t.has("emerge"):
			return w.tick < int(_enter_go.get(uid, w.tick + 100000)) + int(_carry(unit).ticks)
	return false


## The ring record plus the vehicle's box (length, half width, height) for the cut at the wall.
func _ring_box(rd: Dictionary, unit: Dictionary) -> Dictionary:
	var r := rd.duplicate()
	var body := PortalView13.body(String(unit.def))   # measured widths, never guessed from the bay count (B-031)
	r.half_len = Trips13.half_len(unit)
	r.hw = body.hw
	r.h = body.h
	r.lead = 0.0   # the picture's drive (_carry) runs on until the vehicle is as dark as the tunnel floor: the full FADE_DEPTH
	return r


func _portal_floor_id(w, pid: int) -> int:
	return int((w.sys_state[PortalView13.KEY].portals.get(pid, {}) as Dictionary).get("floor_id", -1))


func net_has_entered(w, uid: int) -> bool:
	for t in (w.sys_state[PortalView13.KEY].trips as Dictionary).values():
		if int(t.unit_id) == uid and t.has("entered"):
			return true
	return false


func _floor_unit(floor: Dictionary, id: int) -> Dictionary:
	for u in floor.get("vehicles", []):
		if int(u.id) == id:
			return u
	return {}


## A vehicle's drawn facing (B-102). The sim sets its facing to each waypoint's heading at once (G12 `_walk`), so a driving hull follows its own path
## instead: it points along the chord from its path `_reach` behind its centre (where it drove) to `_reach` ahead (its order's path), as a vehicle whose
## ends ride on its path. A turn turns the hull with the path (from before the corner to after it, never more than 45 degrees off), and waypoint wobble
## and a sub-tile jog average out over the chord, by distance, not time. Stopped (FACE_STOP_TICKS), on a trip without its floor order (its own facings, B-118/B-123), at a work post or
## working the eye (B-079) it turns toward that facing at its size's rate (Trips13.turn_rate). Rows change one at a time and each is kept FACE_ROW_TICKS
## (`_row_step`). B-110: the sim drives at full speed from its first tick, whatever the hull's facing, so a driving hull more than 45 degrees off its
## travel (a start or a redirect with the path behind it, a corner sharper than 90 degrees) skips the dwell and the margin and turns as fast as it drives:
## at least a row an update, enough to slide at most about FACE_SLIDE. B-111: on its last leg the hull may enter the sim facing's row (the row it stops
## in) without the margin, and a stopped hull keeps its row for a sub-margin difference, so nothing pops after a stop. First sight, a placement, a load
## and a return to the bunker (B-109) show the facing at once. `g13` false: a G12 match, same rules, its borers' post facing as it was.
## Infantry are not drawn from here.
const FACE_STEP_MAX := PI * 0.25 - 0.01   # radians an ordinary update turns at most (never two rows at once); also how far a driving goal may be off its travel
func _update_faces(w, g13: bool) -> void:
	if w == null:
		_faces.clear()
		_face_goal.clear()
		return
	if _face_tick >= 0 and w.tick < _face_tick:   # a load or a rewind: nothing drawn before it holds
		_faces.clear()
		_face_goal.clear()
	var ticks: int = 0 if _face_tick < 0 or w.tick < _face_tick else int(w.tick) - _face_tick
	var dt := float(ticks) * SimWorld.DT
	_face_tick = w.tick
	var seen := {}
	var posts := borer_posts(current_floor())   # a machine at its work post turns to the post's facing, never snaps to it
	var in_trip := _trip_units(w) if g13 else {}
	for u in current_floor().get("vehicles", []):
		var id := int(u.id)
		if posts.has(id) and not g13:
			continue
		seen[id] = true
		var g := _hull_goal(id, u, ticks, w.tick)
		var own := not in_trip.has(id) or _trip_drive(id, u)   # B-118/B-123: a trip vehicle with its floor order has its own hull too, driving or stopped
		var base := float(g.goal) if own else float(u.get("ufacing", PI * 0.25))
		var target := float(posts[id].facing) if posts.has(id) else (_eye_facing(u, base) if g13 else base)
		var plain := own and not posts.has(id) and target == base   # its own hull: not a trip's, a post's or the eye's facing
		var drive := bool(g.driving) and plain
		var cur := float(_faces.get(id, target))
		var step := 0.0 if ticks == 0 else (FACE_STEP_MAX if drive else minf(Trips13.turn_rate(u) * dt, FACE_STEP_MAX))
		var off := absf(angle_difference(cur, float(g.travel)))
		var far := drive and ticks > 0 and float(g.moved) > 0.0 and off > FACE_STEP_MAX
		if far:   # B-110: the rest of the way into its travel's own row (half a row off), spread over about FACE_SLIDE of driving, at least a row an update
			step = maxf(FACE_STEP_MAX, (off - PI * 0.125) * float(g.moved) / FACE_SLIDE)
		var free_row := _face_row(float(u.get("ufacing", 0.0))) if drive and _last_leg(u) else -1
		_faces[id] = _row_step(g, cur, target, step, plain, free_row, far, w.tick)
	for slot in _entering:
		var id2 := int(slot.unit.id)
		seen[id2] = true
		_faces[id2] = PortalView13.turn_toward(float(_faces.get(id2, slot.facing)), float(slot.unit.get("ufacing", 0.0)), Trips13.turn_rate(slot.unit) * dt)
		slot.facing = _faces[id2]
	for id in _faces.keys():
		if not seen.has(id):
			_faces.erase(id)
	for id in _face_goal.keys():
		if not seen.has(id):
			_face_goal.erase(id)


## B-102: `u`'s hull state after `ticks` more ticks: {goal: the facing it turns toward, driving: true while it follows its path chord}. Driving, the goal is
## the chord from its trail `_reach` behind to its order's path `_reach` ahead; stopped for FACE_STOP_TICKS, the sim's facing (and the trail starts again).
## A one-tick pause keeps the chord. A vehicle first seen or found far from where it was is placed: its drawn facing is dropped, so the caller shows it at once.
## B-110: `travel` is the heading of its last move and `moved` how far it went this update; the goal is never more than FACE_STEP_MAX off that travel (the
## chord of a corner sharper than 90 degrees is), and a move that reverses or pivots (FACE_REVERSE) starts the trail again from where it turned.
func _hull_goal(id: int, u: Dictionary, ticks: int, tick: int) -> Dictionary:
	var raw := float(u.get("ufacing", PI * 0.25))
	var at := Vector2(u.get("ufp", Vector2.ZERO))
	var g: Dictionary = _face_goal.get(id, {})
	if g.is_empty() or at.distance_to(Vector2(g.ufp)) > FACE_JUMP:
		_faces.erase(id)
		g = {"goal": raw, "ufp": at, "trail": [at], "still": FACE_STOP_TICKS, "row_at": tick, "driving": false, "travel": raw, "moved": 0.0}
		_face_goal[id] = g
		return g
	if ticks <= 0:
		return g
	var prev := Vector2(g.ufp)
	var moved := at.distance_to(prev) > 0.0001
	g.ufp = at
	g.moved = at.distance_to(prev) if moved else 0.0
	g.still = 0 if moved else int(g.still) + ticks
	if int(g.still) >= FACE_STOP_TICKS:
		g.trail = [at]
		g.goal = raw
		g.driving = false
		return g
	if moved:
		var travel := (at - prev).angle()
		if absf(angle_difference(float(g.travel), travel)) > FACE_REVERSE:
			g.trail = [prev]
		g.travel = travel
		var reach := _reach(u)
		g.trail = _trail_add(g.trail, at, reach)
		var chord := _path_ahead(u, at, reach) - _trail_back(g.trail, reach)
		if chord.length() > 0.01:
			g.goal = PortalView13.turn_toward(travel, chord.angle(), FACE_STEP_MAX)
			g.driving = true
	return g


## B-109: nothing drawn before holds (a return to the bunker shows the sim's facings at once, as G12 did).
func _face_clear() -> void:
	_faces.clear()
	_face_goal.clear()
	_face_tick = -1


## True while `u` drives its order's last leg (the sim's facing is then the one it stops with) or has no order.
static func _last_leg(u: Dictionary) -> bool:
	return ((u.get("uorder", {}) as Dictionary).get("path", []) as Array).size() <= 1


## `trail` with the vehicle's new point `at`, trimmed to `reach` tiles and FACE_TRAIL_MAX points; a point closer than FACE_TRAIL_STEP to the kept
## point before it replaces the newest instead of adding one (A-code-10 F5: a slow mover kept reach/speed points).
static func _trail_add(trail: Array, at: Vector2, reach: float) -> Array:
	var out := trail.duplicate()
	if out.size() >= 2 and (out[out.size() - 2] as Vector2).distance_to(at) < FACE_TRAIL_STEP:
		out[out.size() - 1] = at
	else:
		out.append(at)
	out = _trail_trim(out, reach)
	return out.slice(maxi(0, out.size() - FACE_TRAIL_MAX))


## Tiles from a vehicle's centre to the path points its hull points between: its half length, at most FACE_REACH_MAX.
func _reach(u: Dictionary) -> float:
	return minf(Trips13.half_len(u), FACE_REACH_MAX)


## The point `reach` tiles back along `trail` (oldest first, the newest is the vehicle); its oldest point when the trail is shorter.
static func _trail_back(trail: Array, reach: float) -> Vector2:
	var p: Vector2 = trail.back()
	var left := reach
	for i in range(trail.size() - 2, -1, -1):
		var q: Vector2 = trail[i]
		if p.distance_to(q) >= left:
			return p.move_toward(q, left)
		left -= p.distance_to(q)
		p = q
	return p


## `trail` without the points older than the one `reach` tiles back.
static func _trail_trim(trail: Array, reach: float) -> Array:
	var left := reach
	for i in range(trail.size() - 1, 0, -1):
		left -= (trail[i] as Vector2).distance_to(trail[i - 1])
		if left <= 0.0:
			return trail.slice(i - 1)
	return trail


## The point `reach` tiles ahead of `at` along `u`'s order path (sim waypoints, read only); its last waypoint when the path is shorter, `at` with none.
static func _path_ahead(u: Dictionary, at: Vector2, reach: float) -> Vector2:
	var p := at
	var left := reach
	for q in (u.get("uorder", {}) as Dictionary).get("path", []):
		if not (q is Vector2 or q is Vector2i):
			break
		var q2 := Vector2(q)
		if p.distance_to(q2) >= left:
			return p.move_toward(q2, left)
		left -= p.distance_to(q2)
		p = q2
	return p


## One update of a drawn facing from `cur` toward `target` by at most `step`. The sprite row (`_face_row`) changes only one at a time, not within
## FACE_ROW_TICKS of the last change (B-096: no one-frame row), and for a vehicle's own hull (`sticky`, driving or stopped) only when the target is
## FACE_ROW_MARGIN inside the new row, unless the new row is `free_row` (B-111: the row it will stop in); otherwise the facing stops at the edge of its
## row. `far` (B-110: more than 45 degrees off its travel): no dwell and no margin, and `step` may pass more than one row.
func _row_step(g: Dictionary, cur: float, target: float, step: float, sticky: bool, free_row: int, far: bool, tick: int) -> float:
	var next := PortalView13.turn_toward(cur, target, step)
	var row := _face_row(cur)
	if _face_row(next) == row:
		return next
	if far:
		g.row_at = tick
		return next
	var held := tick - int(g.get("row_at", tick - FACE_ROW_TICKS)) < FACE_ROW_TICKS
	var grazes := sticky and _face_row(next) != free_row and _face_row(PortalView13.turn_toward(target, cur, FACE_ROW_MARGIN)) == row
	if held or grazes:
		var centre := roundf(cur / (PI * 0.25)) * PI * 0.25
		return wrapf(centre + signf(angle_difference(cur, next)) * (PI * 0.125 - 0.001), -PI, PI)
	g.row_at = tick
	return next


## The sprite row of world facing `f` before the camera's shift (ArtCatalog.facing_index rounds the same 45-degree steps).
static func _face_row(f: float) -> int:
	return posmod(int(roundf(f / (PI * 0.25))), 8)


## Unit ids with a link trip going (their facings are the trip's own).
func _trip_units(w) -> Dictionary:
	var out := {}
	var net: Dictionary = w.sys_state.get("network13", {})
	for tid in net.get("trips", {}):
		var t: Dictionary = net.trips[tid]
		out[int(t.get("unit_id", (t.get("unit", {}) as Dictionary).get("id", -1)))] = true
	return out


## B-118: true while trip vehicle `u` has an order on this floor (from its bay to the staging point or the eye, from the eye to its bay or the lift):
## the sim drives it at full speed from its first tick, so its hull follows its path as any vehicle's (B-102, B-110). B-123: also while it stands with
## that order (way blocked, a lift or queue wait, a make-way stop), so a stopped hull keeps its row for a sub-margin difference (B-111) as any vehicle's.
## Its trip's own facings stay the trip's: the turn on the spot at the staging point (no order), the drive out of the ring (_ring, its order held) and
## into it (_entering).
func _trip_drive(id: int, u: Dictionary) -> bool:
	return u.has("uorder") and not _ring.has(id)


## B-079: the facing a vehicle not at a work post turns toward. A Leviathan or Atlas that works a portal's link (its job, or an order to that eye) and is inside
## the portal's chamber faces the eye, as it will at its post: the sim's path may end in a sideways step onto the eye, and following that step's heading
## and then the post's showed the machine side-on for a frame. Anything else: `sim_facing`.
const CHAMBER_DEPTH := 4.3   # the door's hinge line, tiles from the wing's origin across the lane (PortalView13.FOOT leaf_w)
func _eye_facing(u: Dictionary, sim_facing: float) -> float:
	var id := int(u.id)
	var order: Dictionary = u.get("uorder", {})
	for i in _portals:
		var link: Dictionary = i.link
		var works := int(link.get("bore", {}).get("borer", -2)) == id or int(link.get("lining", {}).get("atlas", -2)) == id
		if not works and (order.has("net13_bore") or order.has("net13_line")):
			works = Vector2(order.get("target", Vector2(-99, -99))).distance_to(i.eye) < 0.01
		if not works:
			continue
		var rel: Vector2 = Vector2(u.get("ufp", Vector2(-99, -99))) - Vector2(i.origin)
		if String(i.zone) == "w":
			rel = Vector2(rel.y, rel.x)
		if rel.x >= 0.0 and rel.x <= 5.0 and rel.y >= 0.0 and rel.y <= CHAMBER_DEPTH:
			return PI if String(i.zone) == "w" else -PI * 0.5
	return sim_facing


func _portal_of(work: Dictionary) -> Dictionary:
	for i in _portals:
		if int(i.pid) == int(work.id):
			return i
	return {}


func _unit_at_eye(i: Dictionary) -> bool:
	for unit in current_floor().get("vehicles", []):
		if Vector2(unit.get("ufp", Vector2(-9, -9))).distance_to(i.eye) < 1.6:
			return true
	return false


## The portal's sorted parts join the floor's item list; its ground pictures were drawn first (_draw_portals).
func _portal_items(items: Array, dark: Color) -> void:
	for i in _portals:
		var anim: Dictionary = _portal_anim.get(int(i.pid), {})
		for part in PortalView13.parts(i).sorted:
			if _portal13.tex.has(part.name):
				var key := _portal13.key_of(i, String(part.name))
				if String(part.name).begins_with("rubble") and _unit_at_eye(i):
					key = (i.origin as Vector2).x + (i.origin as Vector2).y + 2.0   # a machine standing at the mouth is drawn over the heap, not under it
				items.append([key, _portal13.draw_part.bind(self, i, String(part.name), String(part.mode), _t, anim, dark), PortalView13.part_boxes(i, String(part.name), anim), "p"])


func _draw_portals(floor: Dictionary) -> void:
	var dark := _dim(floor)
	for i in _portals:
		_portal13.draw_ground(_ci, i, dark)


# ---------------------------------------------------------------- dug works (corridors, wings, stairways)
## What this floor's works have dug or planned, and which rock is cut away to floor level so it stays in view.
func _update_dig() -> void:
	var floor := current_floor()
	var open := {}
	var planned := {}
	var doors := {}
	for work in floor.get("works", []):
		var cells: Array = work.cells
		for i in cells.size():
			if i < int(work.done):
				open[cells[i]] = work
			else:
				planned[cells[i]] = work
		for c in work.get("doors", []):
			doors[c] = true
	var shown := {}
	for c in open:
		shown[c] = true
	for c in planned:
		shown[c] = true
	for c in floor.get("faults", []):
		shown[c] = true
	for c in _plan.get("cells", []):
		shown[c] = true
	var blueprint := not plan_mode.is_empty()
	var cut := {}
	var front: Array = shown.keys()
	if blueprint:   # a dig tool is armed: both zones drop to floor level, like a plan drawing
		for y in range(-Works.REACH, D):
			for x in range(-Works.REACH, W):
				var c := Vector2i(x, y)
				if Works.diggable(c) and not shown.has(c):
					cut[c] = true
					front.append(c)
	for c in front:
		for o in CUT:
			var n: Vector2i = c + o
			if (n.x < 0 or n.y < 0) and not shown.has(n):
				cut[n] = true
	_dig = {"open": open, "planned": planned, "doors": doors, "shown": shown, "cut": cut, "blueprint": blueprint}


## A tile the player needs to see: dug, planned, under the ghost, or (with a dig tool armed) anywhere in a dig zone.
func _seen(c: Vector2i) -> bool:
	return _dig.shown.has(c) or (bool(_dig.blueprint) and Works.diggable(c))


## Would a full-height wall on the far-y edge of tile (x, y) hide a tile the player needs to see?
func _hides_x(x: int, y: int) -> bool:
	for o in [Vector2i(0, -1), Vector2i(-1, -1), Vector2i(-1, -2), Vector2i(-2, -2), Vector2i(-2, -3)]:
		if _seen(Vector2i(x, y) + o):
			return true
	return false


## The same for a wall on the far-x edge.
func _hides_y(x: int, y: int) -> bool:
	for o in [Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(-2, -1), Vector2i(-2, -2), Vector2i(-3, -2)]:
		if _seen(Vector2i(x, y) + o):
			return true
	return false


func _cell_points(c: Vector2i, inset: float = 0.06) -> PackedVector2Array:
	var a := Vector2(c) + Vector2(inset, inset)
	var b := Vector2(c) + Vector2(1.0 - inset, 1.0 - inset)
	return PackedVector2Array([iso(a.x, a.y), iso(b.x, a.y), iso(b.x, b.y), iso(a.x, b.y)])


func _outline_cell(c: Vector2i, col: Color, width: float = 1.5) -> void:
	var p := _cell_points(c)
	p.append(p[0])
	_ci.draw_polyline(p, col, width)


func _fill_cell(c: Vector2i, col: Color) -> void:
	_ci.draw_colored_polygon(_cell_points(c, 0.0), col)


func _mouse_cell(m: Vector2) -> Vector2i:
	var c := cell_of((m - position) / _scale)
	return Vector2i(floori(c.x), floori(c.y))


## Footprint origin for the cursor: centred on it and kept inside the dig zone on that side of the hall, so pointing
## near a back wall from inside the hall places the footprint against that wall. `wall`: the footprint needs a
## vehicle door, so it always sits against the wall.
func _snap(cell: Vector2i, size: Vector2i, wall: bool = false) -> Vector2i:
	var north := cell.x >= cell.y
	if cell.y < 0 and cell.x >= 0:
		north = true
	elif cell.x < 0 and cell.y >= 0:
		north = false
	var o := cell - size / 2
	if north:
		o.y = -size.y if wall else clampi(o.y, -Works.REACH, -size.y)
		o.x = clampi(o.x, maxi(0, -3 - o.y), Works.NORTH_MAX_X + 1 - size.x)
	else:
		o.x = -size.x if wall else clampi(o.x, -Works.REACH, -size.x)
		o.y = clampi(o.y, maxi(0, -3 - o.x), D - size.y)
	return o


## The rock tile behind the back wall a hall tile touches (the tile itself when it touches none).
func _across(c: Vector2i) -> Vector2i:
	if c.y == 0 and c.x <= Works.NORTH_MAX_X:
		return Vector2i(c.x, -1)
	if c.x == 0:
		return Vector2i(-1, c.y)
	return c


static func _line(a: Vector2i, b: Vector2i) -> Array:
	var out: Array = [a]
	var c := a
	while c != b:
		c += Vector2i(signi(b.x - c.x), 0) if c.x != b.x else Vector2i(0, signi(b.y - c.y))
		out.append(c)
	return out


func _clear(path: Array) -> bool:
	return path.all(func(c): return Works.diggable(c) and not _dig.open.has(c) and not _dig.planned.has(c))


## A corridor from the press tile to the release tile: an L through the rock (whichever leg order is clear). A press
## or release on a hall tile at a back wall starts or ends the corridor with a door through that wall.
func _corridor(a: Vector2i, b: Vector2i) -> Dictionary:
	var out := {"cells": [], "from_hall": false, "to_hall": false}
	var s := a
	var e := b
	if Works.is_hall(s):
		s = _across(s)
		if Works.is_hall(s):
			return out
		out.from_hall = true
	if Works.is_hall(e):
		var r := _across(e)
		if Works.is_hall(r) or a == b:
			e = s
		else:
			e = r
			out.to_hall = true
	var p1 := _line(s, Vector2i(e.x, s.y)) + _line(Vector2i(e.x, s.y), e).slice(1)
	var p2 := _line(s, Vector2i(s.x, e.y)) + _line(Vector2i(s.x, e.y), e).slice(1)
	out.cells = p2 if (not _clear(p1) and _clear(p2)) else p1
	return out


## The plan command the armed tool would issue for the cursor position ({} when it points at nothing).
func _plan_cmd(m: Vector2) -> Dictionary:
	var cell := _mouse_cell(m)
	var kind := String(plan_mode.kind)
	var base := {"type": "understrike_plan", "building_id": entrance_id, "issuer": fid,
		"floor_id": int(current_floor().id), "kind": kind}
	if kind in ["corridor", "gallery"]:
		var c := _corridor(_plan_from if _plan_from != null else cell, cell)
		return base.merged(c) if not (c.cells as Array).is_empty() else {}
	var size: Vector2i = Works.STAIR_SIZE if kind == "stair" else Works.template_def(plan_mode.template).size
	var o := _snap(cell, size, kind == "wing" and bool(Works.template_def(plan_mode.template).vehicles))
	if kind == "wing" and String(plan_mode.template) == "station":
		o = Vector2i(RailView13.ORIGIN)   # slice 4: a station has one place, beside the lift's shaft
	return base.merged({"template": String(plan_mode.get("template", "")), "x": o.x, "y": o.y})


func _update_plan() -> void:
	_plan = {}
	var w := world()
	var floor := current_floor()
	if plan_mode.is_empty() or w == null or floor.is_empty():
		return
	var m := get_viewport().get_mouse_position()
	if not content_rect.has_point(m):
		return
	var cmd := _plan_cmd(m)
	if cmd.is_empty():
		return
	_plan = Works.plan(w, entrance(), floor, cmd)
	if String(_plan.error) == "":
		_plan.error = w.preview_command(cmd)   # power, a raid on the floor, the price
	elif String(cmd.kind) in ["corridor", "gallery"]:
		_plan.cells = cmd.cells


## The armed dig tool's ghost: the tiles it would dig (green), or why it cannot (red, reason beside the cursor).
func _draw_plan() -> void:
	if plan_mode.is_empty() or _plan.is_empty():
		return
	var ok := String(_plan.get("error", "")) == ""
	var col := Color(0.52, 0.9, 0.5) if ok else Color(0.95, 0.4, 0.35)
	for c in _plan.get("cells", []):
		_fill_cell(c, Color(col, 0.28))
		_outline_cell(c, Color(col, 0.9))
	for c in _plan.get("doors", []):
		_outline_cell(c, Color(1, 1, 1, 0.95), 2.5)
	var size: Vector2i = _plan.get("size", Vector2i.ZERO)
	if size != Vector2i.ZERO:
		var o: Vector2i = _plan.origin
		var pts := PackedVector2Array([iso(o.x, o.y), iso(o.x + size.x, o.y), iso(o.x + size.x, o.y + size.y), iso(o.x, o.y + size.y)])
		if (_plan.get("cells", []) as Array).is_empty():
			draw_colored_polygon(pts, Color(col, 0.22))
		pts.append(pts[0])
		draw_polyline(pts, Color(col, 0.95), 2.0)


func _plan_input(mb: InputEventMouseButton) -> void:
	if mb.button_index == MOUSE_BUTTON_RIGHT:
		if mb.pressed:
			cancel_plan()
		return
	if String(plan_mode.kind) in ["corridor", "gallery"]:
		if mb.pressed:
			_plan_from = _mouse_cell(mb.position)
		elif _plan_from != null:
			var cmd := _plan_cmd(mb.position) if content_rect.has_point(mb.position) else {}
			_plan_from = null
			if not cmd.is_empty():
				command_requested.emit(cmd)   # the tool stays armed: draw the next stretch, or right-click to finish
	elif mb.pressed:
		var cmd2 := _plan_cmd(mb.position)
		if cmd2.is_empty():
			return
		var ok := String(_plan.get("error", "x")) == ""
		command_requested.emit(cmd2)
		if ok:
			cancel_plan()


## Works drawn with the depth-sorted objects: rock walls of dug tiles, wing fittings, construction gear, stair rails.
func _dig_objects(floor: Dictionary, items: Array, dark: Color) -> void:
	var open: Dictionary = _dig.open
	for c in open:
		if String(open[c].get("template", "")) == "portal" or (String(open[c].get("template", "")) == "station" and RailView13.station_shown(floor)):
			continue   # the portal's own chamber pictures stand there (slice 4: the station's too)
		if FindsView13.uses(entrance(), floor, open[c]) and Works.rect_of(open[c]).has_point(c):
			continue   # slice 6: the chamber's picture has its own walls
		var back := Vector2i(c.x, c.y - 1)
		if not _seen(back) and not _dig.cut.has(back) and not Works.is_hall(back):
			items.append([float(c.x + c.y) - 0.6, _sprite.bind("wall_x_plain", Vector2(c), 0.0, dark)])
		var side := Vector2i(c.x - 1, c.y)
		if not _seen(side) and not _dig.cut.has(side) and not Works.is_hall(side):
			items.append([float(c.x + c.y) - 0.6, _sprite.bind("wall_y_plain", Vector2(c), 0.0, dark)])
	for work in floor.get("works", []):
		var kind := String(work.kind)
		var state := String(work.state)
		var cells: Array = work.cells
		var o := Vector2(work.get("origin", Vector2i.ZERO))
		if state in ["digging", "fault"] and int(work.done) < cells.size():
			var head := Vector2(cells[int(work.done)])
			items.append([head.x + head.y + 0.6, _sprite.bind("cn_rubble", head, 0.0, dark)])
			if int(work.done) > 0:
				var last := Vector2(cells[int(work.done) - 1])
				items.append([last.x + last.y + 0.5, _sprite.bind("cn_lamp", last, 0.0, dark)])
		if kind == "wing" and String(work.template) == "portal":
			if state == "fitting":   # the scaffold and pallet stand on the chamber stages
				var po := o + Vector2(float(Works.template_def("portal").size.x) * 0.5 - 1.0, 4.0)
				items.append([po.x + po.y + 2.0, _sprite.bind("cn_scaffold", po, 0.0, dark)])
				items.append([o.x + o.y + 1.0, _sprite.bind("cn_pallet", o + Vector2(0.0, 3.0), 0.0, dark)])
		elif Clinic13.uses(work):
			items.append_array(Clinic13.items(self, self, floor, entrance(), work, _t))
		elif FindsView13.uses(entrance(), floor, work):
			items.append_array(FindsView13.items(self, self, floor, entrance(), work, _t))
		elif kind == "wing" and not (String(work.template) == "station" and state in ["fitting", "done"]):   # slice 4: rail_view13 draws the station
			var def: Dictionary = Works.template_def(work.template)
			if state == "done":
				for p in def.props:
					var fp := Vector2(maxi(1, int(p[3])), maxi(1, int(p[4])))
					var at := o + Vector2(float(p[1]), float(p[2]))
					items.append([at.x + at.y + (fp.x + fp.y) * 0.5, _sprite.bind(String(p[0]), at, 0.0, dark)])
			elif state == "fitting":
				var mid := o + Vector2(def.size) * 0.5 - Vector2(1, 1)
				items.append([mid.x + mid.y + 2.0, _sprite.bind("cn_scaffold", mid, 0.0, dark)])
				items.append([o.x + o.y + 1.0, _sprite.bind("cn_pallet", o, 0.0, dark)])
		elif kind in ["stair", "foot"] and state in ["fitting", "done"]:
			if kind == "stair":
				items.append([o.x + o.y - 1.0, _sprite.bind("stairs_rail", o, 0.0, dark)])
			elif state == "done":   # the foot of a dug stairway: a flight rising to the floor above
				items.append([o.x + o.y + 2.5, _sprite.bind("stairs_up", o, 0.0, dark)])
			if state == "fitting":
				items.append([o.x + o.y + 3.0, _sprite.bind("cn_scaffold", o, 0.0, dark)])
	_portal_items(items, dark)
	_rail13.add_items(self, floor, items, dark)
	# a collapsed main flight: rubble over the stairwell on both of its floors
	if floor.has("blockage") or (floor_index > 0 and floors()[floor_index - 1].has("blockage")):
		var s := Vector2(STAIRS.position)
		for off in [Vector2(-0.1, 0.1), Vector2(0.8, 0.5), Vector2(0.1, 1.1), Vector2(0.9, 1.6), Vector2(0.2, 2.0)]:
			items.append([s.x + s.y + off.x + off.y + 1.0, _sprite.bind("cn_rubble", s + off, 0.0, dark)])
		items.append([s.x + s.y + 5.4, _sprite.bind("cn_cones", s + Vector2(2.0, 1.2), 0.0, dark)])


## Painted marks inside finished wings: the service bay of a Workshop Wing.
func _draw_dig_marks(floor: Dictionary) -> void:
	var paint := Color(0.86, 0.68, 0.24, 0.85)
	for work in floor.get("works", []):
		if String(work.kind) != "wing" or String(work.state) != "done" or not bool(Works.template_def(work.template).vehicles) \
				or String(work.template) in ["portal", "station", "find_chamber", "find_cavern"]:   # the portal paints its own apron, the station its platform
			continue
		var c: Vector2 = Vector2(work.origin) + (Works.template_def(work.template).bay as Vector2)
		var corners := [Vector2(-1.3, -1.1), Vector2(1.3, -1.1), Vector2(1.3, 1.1), Vector2(-1.3, 1.1)]
		for k in 4:
			var a: Vector2 = c + corners[k]
			var b: Vector2 = a.lerp(c + corners[(k + 1) % 4], 0.25)
			var p: Vector2 = a.lerp(c + corners[(k + 3) % 4], 0.25)
			_ci.draw_line(iso(a.x, a.y), iso(b.x, b.y), paint, 2.0)
			_ci.draw_line(iso(a.x, a.y), iso(p.x, p.y), paint, 2.0)


func _update_cabin() -> void:
	_cabin = {"visible": false, "here": false, "z": 0.0}
	var lift: Dictionary = entrance().get("understrike_lift", {})
	if lift.is_empty() and not current_floor().is_empty():
		_update_transfer_cabin()   # B-292: the cabin between two floors, carrying riders
		return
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
	var progress := clampf(float(lift.get("ticks", 0)) / float(lift.get("travel", Understrike11.TRAVEL_TICKS)), 0.0, 1.0)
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


## B-292: where the cabin is while it carries riders between floors (entrance.understrike_transfer {unit_ids, from, to, ticks, total}): the way
## from the `from` floor to the `to` floor by the sim's own ticks; held at the landing (ticks 0) it stays on `to`. Reads only.
func _update_transfer_cabin() -> void:
	var t: Dictionary = entrance().get("understrike_transfer", {})
	if t.is_empty():
		return
	var a := Floor11.floor_index(entrance(), int(t.get("from", -1))) + 1
	var b := Floor11.floor_index(entrance(), int(t.get("to", -1))) + 1
	if a <= 0 or b <= 0:
		return
	var total := maxf(1.0, float(t.get("total", t.get("ticks", 1))))
	var progress := clampf(1.0 - float(t.get("ticks", 0)) / total, 0.0, 1.0)
	var at := lerpf(float(a), float(b), smoothstep(0.0, 1.0, progress))
	var gap := at - float(floor_index + 1)
	if absf(gap) >= 1.0:
		return
	_cabin = {"visible": true, "here": absf(gap) < 0.02, "z": -gap * 110.0, "transfer": true}


## B-292: the units riding in the cabin: the surface lift's cargo, or the floor-to-floor cabin's riders (found among the bunker's units).
func _cabin_riders() -> Array:
	var e := entrance()
	var lift: Dictionary = e.get("understrike_lift", {})
	if not lift.is_empty():
		return lift.get("units", [])
	var out: Array = []
	for id in e.get("understrike_transfer", {}).get("unit_ids", []):
		var u := Floor11.find_unit(e, int(id))
		if not u.is_empty():
			out.append(u)
	return out


## B-292: the lift label's words: where the cabin really is.
func _lift_words(e: Dictionary) -> String:
	var t: Dictionary = e.get("understrike_transfer", {})
	if not t.is_empty() and e.get("understrike_lift", {}).is_empty():
		var to := Floor11.floor_index(e, int(t.get("to", -1))) + 1
		if int(t.get("ticks", 0)) <= 0:
			return "waiting at B%d" % to
		return "moving B%d to B%d" % [Floor11.floor_index(e, int(t.get("from", -1))) + 1, to]
	if bool(_cabin.get("here", false)):
		return "here"
	if not e.get("understrike_lift", {}).is_empty():
		return "moving"
	return "idle"


# ---------------------------------------------------------------- drawing (floor space)
## B-086: the floor pass, on _floor_layer (behind the light pools and this view): background, rock, floor, markings,
## dig marks, portal ground decals and the deepening pit.
func _draw_floor_pass() -> void:
	_ci = _floor_layer
	var vp := get_viewport_rect().size
	var floor := current_floor()
	_ci.draw_rect(Rect2(-position / _scale, vp / _scale), _behind(floor))
	if FFV.MaglevFloor13.uses(floor):   # slice 9: its pictures hold the rock, the ground, the main lift and the stairs
		FFV.MaglevFloor13.draw_ground(_ci, floor, world(), entrance(), _t, Color.WHITE)
	elif not floor.is_empty() and not _tiles.is_empty():
		_draw_rock()
		_draw_floor(floor)
		_draw_markings(floor)
		_draw_dig_marks(floor)
		Clinic13.draw_ground(_ci, self, floor, entrance(), _t)
		FindsView13.draw_ground(_ci, self, floor, entrance(), _t)
		_draw_portals(floor)
		_rail13.draw_ground(self, floor, _dim(floor))
		_draw_deepening(floor)
	_ci = self


## The colour behind the floor. A full floor's sheets have BG as their own ground, and raiders who hold the floor darken the picture: then what lies round
## it darkens too, or the picture's edge shows as a box round the hall.
func _behind(floor: Dictionary) -> Color:
	return BG * _dim(floor) if floor.has("occupied_by") and not _frame_look(floor).is_empty() else BG


## The full floor's picture this frame, {} while none is loaded (then the plain walls, floor and front edge stand). Asked once a frame for both passes:
## each asked for itself, and when the last sheet came in between them the frame had the plain walls and the picture's.
func _frame_look(floor: Dictionary) -> Dictionary:
	var key := [Engine.get_process_frames(), int(floor.get("id", -1)), _pic_mode()]
	if _look_key != key:
		_look_key = key
		_look = FFV.standing(floor, _pic_mode(), world(), entrance())
	return _look


func _draw() -> void:
	_ci = self   # B-093: an error inside a floor pass helper must not leave the layer as the canvas
	var floor := current_floor()
	if floor.is_empty() or _tiles.is_empty():
		return
	if (has_lips(floor) or _frame_look(floor).is_empty()) and not FFV.MaglevFloor13.uses(floor):
		_draw_lips()
	_draw_orders(floor)
	_draw_objects(floor)
	_draw_plan()


func _tile(kind: String, x: int, y: int) -> Texture2D:
	var arr: Array = _tiles.get(kind, [])
	if arr.is_empty():
		return null
	var h := posmod(x * 73 + y * 151 + posmod(x * y, 7), 23)
	return arr[0] if h > arr.size() * 3 else arr[h % arr.size()]


func _draw_rock() -> void:
	var open: Dictionary = _dig.open
	for y in range(-7, D + 1):
		for x in range(-7, W + 1):
			if x >= 0 and y >= 0:
				continue
			var c := Vector2i(x, y)
			if open.has(c):
				continue   # dug: the floor pass draws it
			var a := clampf(1.05 - float(maxi(-x, -y)) * 0.15, 0.0, 1.0)
			var t := _tile("rock", x, y)
			if t == null or a <= 0.0:
				continue
			if _seen(c) or _dig.cut.has(c):
				_ci.draw_texture(t, iso(x, y) - Vector2(32, 0), Color(0.47, 0.48, 0.5, a))   # cut away to floor level
			else:
				_ci.draw_texture(t, iso(x, y, WH) - Vector2(32, 0), Color(0.78, 0.78, 0.78, a))


func _draw_floor(floor: Dictionary) -> void:
	var dark := _dim(floor)
	# openings first: the slab drawn after them hides the parts of the shaft and stairwell under the floor in front
	_sprite("lift_pit", Vector2(LIFT.position), 0.0, dark)
	_sprite("stairs", Vector2(STAIRS.position), 0.0, dark)
	if Floor11.rear_stair_ready(floor):
		_sprite("stairs", Vector2(REAR.position), 0.0, dark)
	var wells: Array = []
	for work in floor.get("works", []):
		if String(work.kind) == "stair" and String(work.state) in ["fitting", "done"]:
			_sprite("stairs", Vector2(work.origin), 0.0, dark)
			wells.append(Works.well_of(work))
	for y in D:
		for x in W:
			if LIFT.has_point(Vector2i(x, y)) or STAIRS.has_point(Vector2i(x, y)) \
					or (Floor11.rear_stair_ready(floor) and REAR.has_point(Vector2i(x, y))):
				continue
			var t := _tile("conc", x, y)
			if t != null:
				_ci.draw_texture(t, iso(x, y) - Vector2(32, 0), dark)
	if FFV.uses(floor, _pic_mode()):   # G13: the approved ground (walls, lift pit, stairs, loops, shadows) over the G12 tiles
		_draw_picture_ground(floor, _frame_look(floor), Color(1, 1, 1) if not floor.has("occupied_by") else dark)
	# dug rock: passages a shade darker than rooms
	var open: Dictionary = _dig.open
	for c in open:
		if wells.any(func(r): return (r as Rect2i).has_point(c)):
			continue
		var work: Dictionary = open[c]
		var t2 := _tile("conc", c.x, c.y)
		if t2 != null:
			var room: bool = String(work.kind) == "wing" and Works.rect_of(work).has_point(c)
			_ci.draw_texture(t2, iso(c.x, c.y) - Vector2(32, 0), dark if room else dark * Color(0.8, 0.83, 0.88))
	if bool(_dig.blueprint):   # a dig tool is armed: show how far the two dig zones reach
		for y in range(-Works.REACH, D):
			for x in range(-Works.REACH, W):
				var z := Vector2i(x, y)
				if Works.diggable(z) and not open.has(z):
					_outline_cell(z, Color(0.89, 0.66, 0.23, 0.13), 1.0)
	# still to dig: outlined; the tile crews are on pulses; a fault is marked red
	for c in _dig.planned:
		var work2: Dictionary = _dig.planned[c]
		var cells: Array = work2.cells
		if String(work2.state) == "fault" and work2.get("fault") == c:
			_fill_cell(c, Color(0.88, 0.3, 0.25, 0.3 + 0.15 * sin(_t * 4.0)))
			_outline_cell(c, Color(0.95, 0.4, 0.35, 0.95), 2.0)
			continue
		if String(work2.state) == "digging" and int(work2.done) < cells.size() and cells[int(work2.done)] == c:
			_fill_cell(c, Color(0.89, 0.66, 0.23, 0.16 + 0.1 * sin(_t * 5.0)))
		_outline_cell(c, Color(0.89, 0.66, 0.23, 0.5))
	for c in floor.get("faults", []):   # faults crews have found stay marked for later plans
		if not open.has(c) and not _dig.planned.has(c):
			_outline_cell(c, Color(0.95, 0.4, 0.35, 0.75))


## B-222: the room's label, bay words, bay brackets and lamp pools are not drawn when the floor's picture holds the room: a finished full floor or a stage's art.
func _picture_holds_room(floor: Dictionary) -> bool:
	return floor.get("room", {}).has("full13") or FFV.uses(floor, _pic_mode()) or RailView13.is_hub(floor)


## Painted floor markings: vehicle bay brackets, the walkway lane and the module-slot tape.
func _draw_markings(floor: Dictionary) -> void:
	if _picture_holds_room(floor):
		return   # a full floor's (or a stage's) bays, lanes and tape are in its picture
	var paint := Color(0.86, 0.68, 0.24, 0.85)
	for c in Floor11.bay_points(floor):
		var corners := [Vector2(-1.5, -1.4), Vector2(1.5, -1.4), Vector2(1.5, 1.4), Vector2(-1.5, 1.4)]
		for k in 4:
			var a: Vector2 = c + corners[k]
			var b: Vector2 = a.lerp(c + corners[(k + 1) % 4], 0.25)
			var p: Vector2 = a.lerp(c + corners[(k + 3) % 4], 0.25)
			_ci.draw_line(iso(a.x, a.y), iso(b.x, b.y), paint, 2.0)
			_ci.draw_line(iso(a.x, a.y), iso(p.x, p.y), paint, 2.0)
	var lane := Color(0.86, 0.68, 0.24, 0.45)
	var x := 5.6
	while x < W - 0.4:
		_ci.draw_line(iso(x, 5.6), iso(minf(x + 0.5, W - 0.2), 5.6), lane, 2.0)
		x += 0.9
	var y := 5.6
	while y < D - 0.4:
		_ci.draw_line(iso(5.6, y), iso(5.6, minf(y + 0.5, D - 0.2)), lane, 2.0)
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
					_ci.draw_line(iso(p0.x, p0.y), iso(p1.x, p1.y), Color(0.86, 0.68, 0.24, 0.7), 2.0)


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


func _draw_picture_ground(floor: Dictionary, look: Dictionary, mod: Color) -> void:
	FFV.draw_ground(_ci, floor, _pic_mode(), world(), entrance(), _t, mod, _scaffold, look)


## B-337: a full floor's picture (also a stage's, a life floor's) has its own front edge.
func has_lips(floor: Dictionary) -> bool:
	return not FFV.uses(floor, _pic_mode())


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
	_ci.draw_texture(t, iso(cell.x, cell.y, z) - piv, mod)


func _dim(floor: Dictionary) -> Color:
	if floor.has("occupied_by"):
		return Color(0.80, 0.64, 0.62)
	if not _powered():
		return Color(0.64, 0.62, 0.58)
	return LabView13.light(_frame_look(floor))   # slice 6: white but in a lab without its crew


func _powered() -> bool:
	var w := world()
	var e := entrance()
	return w != null and not e.is_empty() and Understrike11.bunker_has_power(w, e)



func _draw_objects(floor: Dictionary) -> void:
	var items := _object_items(floor, _frame_look(floor))
	items.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
	if not _portals.is_empty():
		items = PortalView13.order_items(items)
	for it in items:
		(it[1] as Callable).call()


## Everything the sorted pass draws, unsorted: [sort key, callable (, box, "u")]. A test compares these lists (G12 floors draw as before).
func _object_items(floor: Dictionary, look = null) -> Array:
	var items: Array = []   # [sort key, callable]
	var dark := _dim(floor)
	if FFV.MaglevFloor13.uses(floor):   # slice 9: walls, stairs and the lift's posts are in the picture
		items = FFV.MaglevFloor13.prop_items(self, floor, world(), entrance(), _t, Color.WHITE)
		if bool(_cabin.visible):
			items.append([float(LIFT.position.x + LIFT.position.y) + 0.1, _sprite.bind("lift_cabin", Vector2(LIFT.position), float(_cabin.z), dark)])
		return _unit_items(floor, items)
	var ff := FFV.uses(floor, _pic_mode())   # G13: a full floor's picture holds the module room's walls, partitions and props
	if not ff and not (_hides_x(0, 0) and _hides_y(0, 0)):   # both walls beside the corner are cut away: no lone pillar
		items.append([-2.0, _sprite.bind("wall_corner", Vector2.ZERO, 0.0, dark)])
	var tunnel := floor.has("surface_exit")
	if look == null:
		look = FFV.standing(floor, _pic_mode(), world(), entrance())
	var walls: bool = not ff or look.is_empty()   # slice 4: the plain walls stand until the picture is loaded
	for x in (W if walls else 0):   # B-337: the picture has the hall's walls, with the approved gates to the back rooms in them
		if tunnel and x >= TUNNEL_X and x < TUNNEL_X + 3:
			continue
		if _dig.doors.has(Vector2i(x, -1)) and _dig.open.has(Vector2i(x, -1)):
			continue   # a doorway into a dug passage
		if _hides_x(x, 0):
			items.append([float(x) - 0.1, _sprite.bind("part_x", Vector2(x, 0), 0.0, dark)])
		else:
			items.append([float(x) - 0.6, _sprite.bind("wall_x_" + _wall_deco(x), Vector2(x, 0), 0.0, dark)])
	if tunnel:
		items.append([float(TUNNEL_X) - 0.6, _sprite.bind("tunnel", Vector2(TUNNEL_X, 0), 0.0, dark)])
	var gap13 := RailView13.wall_gap(floor)   # slice 4: the station's or the hub's own pieces stand in the west wall
	for y in (D if walls else 0):
		if gap13.has(y):
			continue
		if _dig.doors.has(Vector2i(-1, y)) and _dig.open.has(Vector2i(-1, y)):
			continue
		if _hides_y(0, y):
			items.append([float(y) - 0.1, _sprite.bind("part_y", Vector2(0, y), 0.0, dark)])
		else:
			items.append([float(y) - 0.6, _sprite.bind("wall_y_" + _wall_deco(y + 3), Vector2(0, y), 0.0, dark)])
	if floor.has("boring"):
		items.append([float(TUNNEL_X) + 0.8, _sprite.bind("bore", Vector2(TUNNEL_X + 0.4, 0.15), 0.0, dark)])
	# partitions + blast doors around the module room (a full floor has none: the hall is one room)
	var hall := ff or RailView13.is_hub(floor)
	for x in range(ROOM.position.x, W if not hall else ROOM.position.x):
		if x == DOOR_X:
			items.append([float(x + ROOM.position.y) + 0.4, _sprite.bind("door_x_closed" if Floor11.locked(floor) else "door_x", Vector2(x, ROOM.position.y), 0.0, dark)])
		elif x != DOOR_X + 1:
			items.append([float(x + ROOM.position.y) - 0.1, _sprite.bind("part_x", Vector2(x, ROOM.position.y), 0.0, dark)])
	for y in range(ROOM.position.y + 1, D if not hall else ROOM.position.y + 1):
		if y == DOOR_Y:
			items.append([float(ROOM.position.x + y) + 0.4, _sprite.bind("door_y_closed" if Floor11.locked(floor) else "door_y", Vector2(ROOM.position.x, y), 0.0, dark)])
		elif y != DOOR_Y + 1:
			items.append([float(ROOM.position.x + y) - 0.1, _sprite.bind("part_y", Vector2(ROOM.position.x, y), 0.0, dark)])
	items.append([float(STAIRS.position.x + STAIRS.position.y) - 1.0, _sprite.bind("stairs_rail", Vector2(STAIRS.position), 0.0, dark)])
	var rear_down := Floor11.rear_stair_ready(floor)
	if rear_down:
		items.append([float(REAR.position.x + REAR.position.y) - 1.0, _sprite.bind("stairs_rail", Vector2(REAR.position), 0.0, dark)])
	if floor.has("rear_up") and int(floor.rear_up) == 0:
		# the stairway built on the floor above arrives here as a flight rising to it; beside this floor's own
		# way down it takes the far half of the stairwell
		items.append([float(REAR.position.x + REAR.position.y) + 2.5,
			_sprite.bind("stairs_up_half" if rear_down else "stairs_up", Vector2(REAR.position), 0.0, dark)])
	if (floor.has("rear_stair") and not rear_down) or int(floor.get("rear_up", 0)) > 0:
		items.append([float(REAR.position.x + REAR.position.y) + 3.0, _sprite.bind("cn_scaffold", Vector2(REAR.position), 0.0, dark)])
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
		layout_key = "_building" if int(room.get("remaining_ticks", 0)) > 0 or room.has("up13") else String(room.type)   # G13: an upgrade without approved stage art stands as G12's building site
	if ff:
		items.append_array(FFV.prop_items(self, floor, _pic_mode(), world(), entrance(), _t, Color.WHITE, _scaffold, look))
		layout_key = ""
	for rec in LAYOUTS.get(layout_key, []):
		var fp: Vector2 = FP.get(String(rec[0]), Vector2.ONE)
		var key := float(rec[1]) + float(rec[2]) + (fp.x + fp.y) * 0.5
		items.append([key, _sprite.bind(String(rec[0]), Vector2(float(rec[1]), float(rec[2])), 0.0, dark)])
	_dig_objects(floor, items, dark)
	_residents.items(self, floor, items)
	return _unit_items(floor, items)


func _unit_items(floor: Dictionary, items: Array) -> Array:
	_units.clear()
	for u in _unit_slots(floor):
		var cell: Vector2 = u.get("key_cell", u.cell)
		if _portals.is_empty():
			items.append([cell.x + cell.y, _draw_unit.bind(u)])
		else:
			items.append([cell.x + cell.y, _draw_unit.bind(u), PortalView13.slot_box(u), "u"])   # B-042: boxes settle it against the portal's parts
	return items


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
## A squad on its way to another floor stands at the foot of the main stairs while they are closed (review R2-2).
static func waits_at_stairs(w: SimWorld, unit: Dictionary) -> bool:
	return w != null and unit.has("understrike_march") and w.tick > int(unit.understrike_march.step_at) + 5


## Where each unit on this floor stands (tile coords). Parked vehicles take the bays, cabin cargo the lift deck,
## infantry form up in the hall (or in the barracks), raiders hold the lift landing.
func _unit_slots(floor: Dictionary) -> Array:
	var out: Array = []
	var e := entrance()
	var w := world()
	var moving_ids: Array = e.get("understrike_transfer", {}).get("unit_ids", [])
	var posts := borer_posts(floor)
	for unit in floor.get("vehicles", []):
		if moving_ids.has(int(unit.id)):
			continue   # riding the lift between floors
		if posts.has(int(unit.id)):   # G12 BOR-06: a borer that is cutting stands at its rock face, not in its bay
			var post: Dictionary = posts[int(unit.id)]
			out.append({"unit": unit, "cell": post.cell, "facing": float(_faces.get(int(unit.id), post.facing)), "side": fid, "boring": String(post.boring)})
			continue
		var slot := {"unit": unit, "cell": _home_cell(floor, unit), "facing": float(_faces.get(int(unit.id), unit.get("ufacing", PI * 0.25))), "side": fid}
		if _ring.has(int(unit.id)):   # driving through a mouth: drawn behind its ring's plane, sorted at the eye
			var rd: Dictionary = _ring[int(unit.id)]
			slot.cell = rd.cell
			slot.key_cell = rd.key_cell
			slot.ring = _ring_box(rd, unit)
		out.append(slot)
	for en in _entering:
		en.ring = _ring_box(en.ring, en.unit)
	out.append_array(_entering)   # G13: just into a link, still driving into its mouth
	for t in PortalView13.waiting(w, e, floor):   # G13: back from a link with no bay free, standing at the eye
		if not (t.unit as Dictionary).is_empty():   # let out by a step on the sim's thread since `waiting` looked
			out.append({"unit": t.unit, "cell": t.cell, "facing": PI * 0.5, "side": fid, "static": true})
	if bool(_cabin.visible):
		var cargo: Array = _cabin_riders()
		var spots := [Vector2(2.4, 3.6), Vector2(3.6, 2.4), Vector2(2.4, 2.4)]
		for i in cargo.size():
			out.append({"unit": cargo[i], "cell": Vector2(LIFT.position) + spots[i % 3], "facing": PI * 0.25,
				"side": fid, "z": float(_cabin.z)})
	for unit in Understrike11.infantry_on_floor(e, int(floor.id)):
		var held := waits_at_stairs(w, unit)
		if unit.has("understrike_march") and not held or unit.has("ustair") or moving_ids.has(int(unit.id)):
			continue   # on the stairs or in the lift between floors
		out.append({"unit": unit, "cell": Floor11.STAIR_LANDING + Vector2(int(unit.id) % 4 * 0.45, int(unit.id) / 4 % 3 * 0.45) if held else unit.get("ufp", Floor11.STAIR_LANDING), "facing": float(unit.get("ufacing", PI * 0.25)), "side": fid})
	var hostile_owner := int(floor.get("occupied_by", floor.get("raid", {}).get("owner", -1)))
	_intel_live = true
	if hostile_owner < 0:
		_intel.erase(int(floor.id))
	if hostile_owner >= 0:
		var def := _hostile_def(hostile_owner)
		# sensors (bunker power) or friendly eyes on the floor give live contacts; without either the map keeps the
		# last positions seen
		_intel_live = _powered() or not out.is_empty()
		var contacts: Array = []
		if _intel_live:
			for r in floor.get("raiders", []):
				contacts.append({"id": int(r.id), "pos": r.pos, "facing": float(r.get("facing", PI * 1.25))})
			_intel[int(floor.id)] = contacts
		else:
			contacts = _intel.get(int(floor.id), [])
		for r in contacts:
			out.append({"unit": {"id": int(r.id), "def": def, "hp": 1, "max_hp": 1}, "cell": r.pos, "facing": float(r.facing),
				"side": hostile_owner, "hostile": true, "ghost": not _intel_live})
	var tick := w.tick if w != null else 0
	for slot in out:
		var u: Dictionary = slot.unit
		if slot.has("boring"):
			slot["moving"] = false
			slot["firing"] = false
			continue
		slot["moving"] = u.has("uorder") and String(u.uorder.get("type", "")) != "hold" and String(u.uorder.get("phase", "")) != "lift"
		slot["firing"] = (slot.get("hostile", false) and not slot.get("ghost", false) and int(_t * 3.0 + float(u.id)) % 5 == 0) 	or tick - int(u.get("ufire", -100)) < 4
	return out


## G12 BOR-06: where each working borer on this floor stands. {unit id: {cell, facing, boring}}.
## The borer cutting a surface exit drives into the tunnel mouth in the back wall as the bore advances ("up").
## A works borer (one that speeds floor digging) stands behind the cell being cut in the first live dig and moves up
## a tile each time a cell is finished ("level").
## G12: where the next floor is being sunk, on the deepest floor: a cut in the hall floor beside the lift shaft.
const SINK := Rect2(1.4, 6.3, 2.6, 2.0)
const SINK_POST := Vector2(5.5, 7.3)   # the deepening borer stands here, nose to the cut


## The deepening job when `floor` is the one it is dug from, else {}.
func deepening(floor: Dictionary) -> Dictionary:
	var w := world()
	var e := entrance()
	if w == null or e.is_empty():
		return {}
	var job: Dictionary = Understrike11.deepening(w, e)
	return job if not job.is_empty() and int(job.floor_id) == int(floor.get("id", -1)) else {}


## The cut where the next floor down is being dug: a pit that darkens as it deepens, a hazard edge, the ramp the
## spoil comes up, and how far along it is.
func _draw_deepening(floor: Dictionary) -> void:
	var job := deepening(floor)
	if job.is_empty():
		return
	var done := float(job.done)
	var r := SINK
	var rim := PackedVector2Array([iso(r.position.x, r.position.y), iso(r.end.x, r.position.y), iso(r.end.x, r.end.y), iso(r.position.x, r.end.y)])
	_ci.draw_colored_polygon(rim, Color(0.10, 0.09, 0.08))
	var drop := 6.0 + 26.0 * done   # the far walls of the pit show more as it gets deeper
	var back := PackedVector2Array([rim[0], rim[1], rim[1] + Vector2(0, drop), rim[0] + Vector2(0, drop)])
	var side := PackedVector2Array([rim[0], rim[3], rim[3] + Vector2(0, drop * 0.55), rim[0] + Vector2(0, drop)])
	_ci.draw_colored_polygon(back, Color(0.26, 0.23, 0.20))
	_ci.draw_colored_polygon(side, Color(0.20, 0.18, 0.16))
	var ramp := PackedVector2Array([rim[1], rim[2], rim[2].lerp(rim[3], 0.45), rim[1].lerp(rim[0], 0.45) + Vector2(0, drop * 0.8)])
	_ci.draw_colored_polygon(ramp, Color(0.33, 0.30, 0.26))   # the spoil ramp on the side the machine works from
	for i in 4:
		var a: Vector2 = rim[i]
		var b: Vector2 = rim[(i + 1) % 4]
		for k in 6:   # hazard edge: amber and dark dashes
			_ci.draw_line(a.lerp(b, k / 6.0), a.lerp(b, (k + 0.5) / 6.0), AMBER, 2.0)
	var t := float(Time.get_ticks_msec()) * 0.001
	if _powered() and not floor.has("raid"):
		for n in 5:   # dust rising off the cut while crews work
			var ph := fposmod(t * 0.5 + n * 0.2, 1.0)
			var at := iso(r.position.x + 0.5 + 0.4 * n, r.position.y + 1.0) + Vector2(sin(t + n) * 4.0, drop * 0.5 - ph * 30.0)
			_ci.draw_circle(at, 3.0 + ph * 5.0, Color(0.62, 0.57, 0.50, 0.30 * (1.0 - ph)))


func borer_posts(floor: Dictionary) -> Dictionary:
	var posts := {}
	var sink := deepening(floor)
	if int(sink.get("borer", -1)) >= 0:
		posts[int(sink.borer)] = {"cell": SINK_POST, "facing": PI, "boring": "level"}
	var job: Dictionary = floor.get("boring", {})
	if job.has("borer"):
		var done := 1.0 - float(job.ticks) / maxf(1.0, float(job.get("total", job.ticks)))
		posts[int(job.borer)] = {"cell": Vector2(TUNNEL_X + 1.5, 1.9 - 1.5 * done), "facing": -PI * 0.5, "boring": "up"}
	var w13 := world()
	if PortalView13.on(w13):   # G13: the Leviathan or Atlas working a link stands at the portal's eye, nose to the face
		for i in _portals:
			var jobs: Dictionary = {}
			var bore: Dictionary = (i.link as Dictionary).get("bore", {})
			var lining: Dictionary = (i.link as Dictionary).get("lining", {})
			if bool(i.boring) and not bore.is_empty() and String(bore.get("pause", "")) == "":
				jobs[int(bore.get("borer", -1))] = true
			elif bool(i.boring) and not lining.is_empty() and String(lining.get("pause", "")) == "":
				jobs[int(lining.get("atlas", -1))] = true
			for id in jobs:
				for unit in floor.get("vehicles", []):
					if int(unit.id) == int(id) and Vector2(unit.get("ufp", Vector2(-9, -9))).distance_to(i.eye) < 0.8:
						posts[int(id)] = {"cell": i.eye, "facing": PI if String(i.zone) == "w" else -PI * 0.5, "boring": "up"}
	var diggers: Array = []
	for unit in floor.get("vehicles", []):
		var support: Dictionary = Content.unit(String(unit.def)).get("understrike_support", {})
		if not posts.has(int(unit.id)) and (int(support.get("dig_work", 0)) > 0 or int(support.get("excavation_work", 0)) > 0):
			diggers.append(unit)
	for work in floor.get("works", []):
		if diggers.is_empty():
			break
		var cells: Array = work.cells
		var at := int(work.done)
		if String(work.state) != "digging" or at >= cells.size():
			continue
		var head := Vector2(cells[at])
		var dir := Vector2(0, -1)
		if at > 0:
			dir = (head - Vector2(cells[at - 1])).normalized()
		elif cells.size() > 1:
			dir = (Vector2(cells[1]) - head).normalized()
		var unit: Dictionary = diggers.pop_front()
		posts[int(unit.id)] = {"cell": head + Vector2(0.5, 0.5) - dir * 0.8, "facing": dir.angle(), "boring": "level"}
	return posts


func _hostile_def(owner: int) -> String:
	var w := world()
	if w == null or not w.factions.has(owner):
		return "rifleman"
	var role := Content.role(String(w.factions[owner].get("faction_def", "")), "infantry")
	var spawns: Array = Content.production(role).get("spawns", [])
	return String(spawns[0]) if not spawns.is_empty() else role


## A vehicle's picture cut at the ring's plane: what is in front of the plane is drawn as it is, what has gone behind it darkens with depth and
## thins out (PortalView13.ring_pieces, vertex colours; whole pixels, no scaling). The body, the spin layer and the shadow in the picture follow one rule.
## `size_in`: the picture's local size when it is not the texture's own (a hi-def frame rebuilt at screen size, floor_frame).
func _draw_in_ring(tex: Texture2D, at: Vector2, flip: bool, mod: Color, ring: Dictionary, size_in := Vector2.ZERO) -> void:
	var size := size_in if size_in != Vector2.ZERO else tex.get_size()
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for pc in _ring_cut(at, size, ring):
		var pts: PackedVector2Array = pc.pts
		var base := points.size()
		for k in pts.size():
			var u := (pts[k].x - at.x) / size.x
			points.append(pts[k])
			uvs.append(Vector2(1.0 - u if flip else u, (pts[k].y - at.y) / size.y))
			cols.append((pc.cols[k] as Color) * mod)
		for k in range(1, pts.size() - 1):
			idx.append_array([base, base + k, base + k + 1])
	if not idx.is_empty():   # one draw call for every piece (they are many small convex pieces)
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, points, cols, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())


## A straight line cut and darkened like the picture whose _ring_cut is `pieces`.
func _line_in_ring(a: Vector2, b: Vector2, col: Color, width: float, pieces: Array) -> void:
	for q in PortalView13.line_pieces(pieces, a, b):
		draw_line(q[0], q[1], col * (q[2] as Color), width)


## PortalView13.ring_pieces of a picture at `at` with `size`, kept while nothing moves.
func _ring_cut(at: Vector2, size: Vector2, ring: Dictionary) -> Array:
	var lane: float = (ring.key_cell as Vector2).x if String(ring.zone) != "w" else (ring.key_cell as Vector2).y
	var key := [at, size, String(ring.zone), float(ring.plane), ring.cell, float(ring.half_len), float(ring.hw), float(ring.h), lane, float(ring.get("lead", 0.0))]
	if not _ring_pieces.has(key):   # the pieces only change when the vehicle moves (a tick), not at every redraw
		if _ring_pieces.size() > 24:
			_ring_pieces.clear()
		_ring_pieces[key] = PortalView13.ring_pieces(Rect2(at, size), String(ring.zone), float(ring.plane), ring.cell, float(ring.half_len), float(ring.hw), float(ring.h), lane, float(ring.get("lead", 0.0)))
	return _ring_pieces[key]


## B-077 (A34): a unit's hi-def frame (HD12: a CanvasTexture of 2x texels with mipmaps and linear filtering) as this view draws it, at
## `view_scale`: {texture, size (local)}. Drawn as it is, the GPU blended two mip levels of the frame, each a plain average of straight alpha,
## so at this view's scale (0.75 on a 1600x900 window: 2.7 texels a pixel) thin parts let the floor through and every edge got a soft second
## outline. Rebuilt here once at the screen's own size: one texel per screen pixel, no mipmaps, drawn unfiltered like the hall; each pixel
## takes the alpha-weighted colour of the source texels whose centres fall in it and the highest alpha among them, so what is solid in the
## hi-def frame is solid on screen however thin. At 2x and up (a texel per pixel or more) the full frame itself, unfiltered. A pixel-art
## frame is the same when the view is below 1x (unfiltered, it would drop every fourth texel at 0.75); at 1x and up it is drawn as it is.
static var _hd_floor: Dictionary = {}
const FF_CACHE := 400   # rebuilt frames kept; when full the oldest is dropped
static func floor_frame(tex: Texture2D, view_scale: float) -> Dictionary:
	var direct := _ff_direct(tex, view_scale)
	if not direct.is_empty():
		return direct
	var key := [tex.get_instance_id(), view_scale]
	if not _hd_floor.has(key):
		var job := _ff_job(tex, view_scale)
		_ff_work(job)
		_ff_keep(job)
	return _hd_floor[key]


## floor_frame's answer when there is nothing to rebuild (not a hi-def frame, or a pixel-art frame at 1x and up): the texture as it is; else {}.
static func _ff_direct(tex: Texture2D, view_scale: float) -> Dictionary:
	var hd := tex is CanvasTexture and (tex as CanvasTexture).diffuse_texture != null
	if tex == null or not (hd or (tex is ImageTexture and view_scale < 1.0)):
		return {"texture": tex, "size": tex.get_size() if tex != null else Vector2.ZERO}
	return {}


## B-080: the main thread's part of a rebuild: a copy of the source image (the only call to the renderer) and the frame's size.
static func _ff_job(tex: Texture2D, view_scale: float) -> Dictionary:
	var src: Image = (tex as CanvasTexture).diffuse_texture.get_image() if tex is CanvasTexture else tex.get_image()
	# B-083: "res" is the worker's only output, pre-filled so the worker sets values and never adds a key (no resize across threads).
	return {"key": [tex.get_instance_id(), view_scale], "tex": tex, "size": tex.get_size(), "scale": view_scale,
		"src": src.duplicate() if src != null and not src.is_empty() else null, "res": {"image": null, "out_size": Vector2.ZERO}}


## B-080: the pure part of a rebuild: job.src (its own copy) made RGBA8 without mipmaps and reduced to the screen's size, into job.image
## (none: the source texture is drawn as it is). Touches no texture, renderer, node or world, so it runs on WorkerThreadPool.
static func _ff_work(job: Dictionary) -> void:
	var src: Image = job.src
	if src == null:
		return
	src.clear_mipmaps()
	if src.get_format() != Image.FORMAT_RGBA8:
		src.convert(Image.FORMAT_RGBA8)
	var size: Vector2 = job.size
	var vs := float(job.scale)
	var px := Vector2i(maxi(1, roundi(size.x * vs)), maxi(1, roundi(size.y * vs)))
	if px.x >= src.get_width() or px.y >= src.get_height():
		job.res["image"] = src
		job.res["out_size"] = size
	else:
		job.res["image"] = _reduce_solid(src, px)
		job.res["out_size"] = Vector2(px) / vs


## B-080: a finished rebuild into the cache (main thread: the texture is made here). A frame already there stays (same bytes, same texture).
static func _ff_keep(job: Dictionary) -> void:
	if _hd_floor.has(job.key):
		return
	var out := {"texture": job.tex, "size": job.size}
	if job.res.image != null:
		out = {"texture": ImageTexture.create_from_image(job.res.image), "size": job.res.out_size, "solid": _solid(job.res.image)}
	while _hd_floor.size() >= FF_CACHE:
		_hd_floor.erase(_hd_floor.keys()[0])
	_hd_floor[job.key] = out


## `src` (RGBA8) shrunk to `px`: every source texel goes to the pixel its centre falls in; a pixel's colour is the alpha-weighted mean of
## its texels, its alpha their highest (see floor_frame). B-080: integer sums (the old float sums were exact: at most 16 texels of 255 x 255),
## only the used rectangle, one int a texel and one write a run of texels that share a pixel. Pure: safe on a worker thread.
@warning_ignore("integer_division")
static func _reduce_solid(src: Image, px: Vector2i) -> Image:
	var sw := src.get_width()
	var sh := src.get_height()
	var used := src.get_used_rect()
	var p := src.get_data().to_int32_array()   # a texel: r | g << 8 | b << 16 | a << 24
	var cx := PackedInt32Array()
	cx.resize(sw)
	for x in sw:
		cx[x] = mini(int((x + 0.5) * px.x / sw), px.x - 1)
	var n := px.x * px.y
	var acc := PackedInt32Array()
	acc.resize(n * 4)
	var top := PackedInt32Array()
	top.resize(n)
	var x0 := used.position.x
	var x1 := used.end.x
	for y in range(used.position.y, used.end.y):
		var row := mini(int((y + 0.5) * px.y / sh), px.y - 1) * px.x
		var i := y * sw + x0
		var o := -1
		var r := 0
		var g := 0
		var b := 0
		var s := 0
		var t := 0
		for x in range(x0, x1):
			var v := p[i]
			i += 1
			var a := (v >> 24) & 255
			if a == 0:
				continue
			var at := row + cx[x]
			if at != o:
				if o >= 0:
					acc[o * 4] += r
					acc[o * 4 + 1] += g
					acc[o * 4 + 2] += b
					acc[o * 4 + 3] += s
					if t > top[o]:
						top[o] = t
				o = at
				r = 0
				g = 0
				b = 0
				s = 0
				t = 0
			r += (v & 255) * a
			g += ((v >> 8) & 255) * a
			b += ((v >> 16) & 255) * a
			s += a
			if a > t:
				t = a
		if o >= 0:
			acc[o * 4] += r
			acc[o * 4 + 1] += g
			acc[o * 4 + 2] += b
			acc[o * 4 + 3] += s
			if t > top[o]:
				top[o] = t
	var res := PackedByteArray()
	res.resize(n * 4)
	for o in n:
		var s := acc[o * 4 + 3]
		if s > 0:   # round half up, as int(sum / s + 0.5) did
			res[o * 4] = mini(255, (acc[o * 4] * 2 + s) / (s * 2))
			res[o * 4 + 1] = mini(255, (acc[o * 4 + 1] * 2 + s) / (s * 2))
			res[o * 4 + 2] = mini(255, (acc[o * 4 + 2] * 2 + s) / (s * 2))
			res[o * 4 + 3] = top[o]
	return Image.create_from_data(px.x, px.y, false, Image.FORMAT_RGBA8, res)


## B-080: floor_frame for drawing, without waiting: the rebuilt frame when it is ready, else {} with its rebuild queued first.
func _ff_live(tex: Texture2D, view_scale: float) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var out := _ff_direct(tex, view_scale)
	if out.is_empty():
		out = _hd_floor.get([tex.get_instance_id(), view_scale], {})
		if out.is_empty():
			_ff_want(tex, view_scale, true)
	ff_usec += Time.get_ticks_usec() - t0
	return out


## B-080: queue the rebuild of `tex` at `view_scale` (once): first (a picture wanted now) or last (prefetch, dropped when the queue is full).
func _ff_want(tex: Texture2D, view_scale: float, first: bool) -> void:
	var key := [tex.get_instance_id(), view_scale]
	if _hd_floor.has(key) or not _ff_direct(tex, view_scale).is_empty():
		return
	if _ff_pending.has(key):
		if first:   # prefetched and still waiting: wanted now, so it goes first
			for i in _ff_queue.size():
				if (_ff_queue[i][0] as Texture2D).get_instance_id() == key[0] and float(_ff_queue[i][1]) == view_scale:
					if i > 0:
						_ff_queue.push_front(_ff_queue.pop_at(i))
					break
		return
	if first:
		_ff_queue.push_front([tex, view_scale])
		if _ff_queue.size() > FF_QUEUE:
			var drop: Array = _ff_queue.pop_back()
			_ff_pending.erase([(drop[0] as Texture2D).get_instance_id(), drop[1]])
	elif _ff_queue.size() < FF_QUEUE:
		_ff_queue.push_back([tex, view_scale])
	else:
		return
	_ff_pending[key] = true


## B-080: once a frame (_process): installs the rebuilds the worker pool finished, then starts queued ones while the frame's budget lasts.
## The frames are byte for byte floor_frame's (the same _ff_job, _ff_work, _ff_keep); only _ff_work leaves the main thread.
func _pump_floor_frames() -> void:
	var t0 := Time.get_ticks_usec()
	ff_usec = 0
	var i := 0
	while i < _ff_running.size():
		var job: Dictionary = _ff_running[i]
		if WorkerThreadPool.is_task_completed(int(_ff_tasks[job.id])):
			_ff_wait(job)
			_ff_keep(job)
			_ff_pending.erase(job.key)
			_ff_running.remove_at(i)
		else:
			i += 1
	while not _ff_queue.is_empty() and _ff_running.size() < FF_RUNNING and Time.get_ticks_usec() - t0 < FF_BUDGET_USEC:
		var q: Array = _ff_queue.pop_front()
		var job := _ff_job(q[0], float(q[1]))
		_ff_seq += 1
		job["id"] = _ff_seq   # before add_task: the job is not changed once the worker has it
		_ff_tasks[_ff_seq] = WorkerThreadPool.add_task(_ff_work.bind(job), false, "floor_frame")
		_ff_running.append(job)
	ff_usec += Time.get_ticks_usec() - t0


## B-083: the one place a task is waited on (Godot needs it for every task): once, then forgotten.
func _ff_wait(job: Dictionary) -> void:
	var id := int(_ff_tasks[job.id])
	WorkerThreadPool.wait_for_task_completion(id)
	_ff_waited.append(id)
	if _ff_waited.size() > FF_WAITED_KEEP:
		_ff_waited = _ff_waited.slice(_ff_waited.size() - FF_WAITED_KEEP)   # B-094: the tests read the recent ones; the list does not grow for the whole session
	_ff_tasks.erase(job.id)


## B-080: every rebuild on the worker pool waited for; installed when `install` (tests), else dropped (closing, freeing). The queue is emptied.
func _ff_stop(install: bool) -> void:
	for job in _ff_running:
		_ff_wait(job)
		if install:
			_ff_keep(job)
	_ff_running.clear()
	_ff_queue.clear()
	_ff_pending.clear()


## B-080: a vehicle first drawn on this floor: the rest of its hi-def frames that ArtCatalog has already built are queued (its current sheet row
## first, then the rows nearest it, the way it turns). Frames not built yet are not built here: that is ArtCatalog's cost, paid where drawn.
func _ff_prefetch(slot: Dictionary, col: Color) -> void:
	var u: Dictionary = slot.unit
	if _ff_units.has(int(u.id)):
		return
	_ff_units[int(u.id)] = true
	var spec: Dictionary = ArtCatalog._man.get("vehicles", {}).get(String(u.get("def", "")), {})
	var h = spec.get("hd")
	if not (h is Dictionary) or int(spec.get("facings", 8)) != 8:
		return
	var row := ArtCatalog.unit_sheet_row(ArtCatalog.facing_index(float(slot.facing)), 8)
	for d in 5:
		for r in ([row] if d == 0 or d == 4 else [posmod(row + d, 8), posmod(row - d, 8)]):
			for fi in (spec.get("frames", []) as Array).size():
				var t = ArtCatalog._hdf.get(_ff_art_key(h, col, fi, r))
				if t is Texture2D:
					_ff_want(t, _scale, false)


## The key ArtCatalog.hd_sprite caches the hi-def frame (frame, row) under (test_floor_hd13 checks it still matches).
static func _ff_art_key(h: Dictionary, col: Color, frame: int, row: int) -> String:
	return "%s|%s|%d|%d" % [String(h.file), col.to_html(), frame, row]


## B-077: what _draw_unit puts on the floor for the sprite `spr` anchored at `anchor`, without drawing it: {texture, at (local top-left, on the
## screen's pixel grid), size (local), flip} for the body and, when it has one, the same for the spin layer under "spin". {} without a picture.
## B-080 `live` (drawing): a frame still being rebuilt is not waited for; its stand-in (_ff_stand_in) is drawn and "pending" is set.
func floor_pictures(spr: Dictionary, anchor: Vector2, live := false) -> Dictionary:
	var tex: Texture2D = spr.get("texture")
	if tex == null:
		return {}
	var off: Vector2 = spr.get("offset", Vector2.ZERO)
	var flip := bool(spr.get("flip_h", false))
	var ff := _ff_live(tex, _scale) if live else floor_frame(tex, _scale)
	var pending := ff.is_empty()
	if pending:
		ff = _ff_stand_in(tex)
	var sz: Vector2 = ff.size
	var out := {"texture": ff.texture, "at": _on_grid(anchor + (Vector2(-off.x - sz.x, off.y) if flip else off)), "size": sz, "flip": flip, "solid": ff.get("solid")}
	var s12 = spr.get("spin")
	if s12 is Dictionary and (s12 as Dictionary).get("texture") != null:
		var fs := _ff_live(s12.texture, _scale) if live else floor_frame(s12.texture, _scale)
		if fs.is_empty():
			pending = true
			fs = _ff_stand_in(s12.texture)
		out["spin"] = {"texture": fs.texture, "at": _on_grid(anchor + (s12.get("offset", Vector2.ZERO) as Vector2)), "size": fs.size, "flip": false, "solid": fs.get("solid")}
	var kit = spr.get("kit")   # G13 slice 7: its packages, over the body and the spin layer (a borer's branch lies over its cutter)
	if kit is Dictionary:
		var fk := _ff_live(kit.texture, _scale) if live else floor_frame(kit.texture, _scale)
		if fk.is_empty():
			pending = true
			fk = _ff_stand_in(kit.texture)
		# placed from the body, whole screen pixels away: it never moves against it
		out["kit"] = {"texture": fk.texture, "at": out.at + _on_grid((kit.offset as Vector2) - off), "size": fk.size, "flip": false, "solid": fk.get("solid")}
	if pending:
		out["pending"] = true
	return out


## B-080: what is drawn for the few frames a rebuild takes: the frame's own texels at their own size, unfiltered (the hi-def frame's level 0,
## never its mipmaps or linear filter, so solid stays solid and nothing shows through). No build at all, and the same art as the rebuilt frame
## (a synchronous rebuild of one frame takes up to 41 ms; the pixel-art frame is other art: .plan/g13/run/evidence/s1/fx37-cost.log).
static func _ff_stand_in(tex: Texture2D) -> Dictionary:
	var t: Texture2D = (tex as CanvasTexture).diffuse_texture if tex is CanvasTexture else tex
	return {"texture": t, "size": tex.get_size()}


## A local point moved onto the screen's pixel grid (the view's position is whole pixels: see _fit).
func _on_grid(p: Vector2) -> Vector2:
	return (p * _scale).round() / _scale


func _blit(pic: Dictionary, mod: Color) -> void:
	var sz: Vector2 = pic.size
	if bool(pic.flip):
		draw_texture_rect(pic.texture, Rect2(pic.at + Vector2(sz.x, 0.0), Vector2(-sz.x, sz.y)), false, mod)
	else:
		draw_texture_rect(pic.texture, Rect2(pic.at, sz), false, mod)


## B-077: the picture of `slot` as _draw_unit draws it: floor_pictures of the unit's sprite at its anchor, plus "sprite" (ArtCatalog.entity_sprite's
## dict), "anchor" and "hd" (the source is the hi-def frame). {} without a picture. Draws nothing.
## B-080 `live`: as _draw_unit draws it this frame (floor_pictures `live`).
func unit_pictures(slot: Dictionary, live := false) -> Dictionary:
	var u: Dictionary = slot.unit
	var cell: Vector2 = slot.cell
	var col: Color = mv.team_color(int(slot.side)) if mv is Object and mv.has_method("team_color") else Color(0.5, 0.7, 0.9)
	var proxy := {"id": int(u.id), "def": String(u.def), "kind": "unit", "facing": float(slot.facing),
		"moving": bool(slot.get("moving", false)), "firing": 1 if bool(slot.get("firing", false)) else 0,
		"boring": String(slot.get("boring", ""))}
	if u.has("kits13") or u.has("design13"):
		proxy["kits13"] = PackageLook13.of(u)
	var spr := ArtCatalog.entity_sprite(proxy, col, _t)
	spr = FFV.hurt_sprite(spr, proxy, u, col, _t)   # B-330: a damaged carrier
	spr = FindsView13.work_sprite(spr, proxy, entrance(), current_floor(), col, _t)   # slice 6: a machine at a find, a spoil truck
	var anchor := iso(cell.x, cell.y, float(slot.get("z", 0.0)))
	var pics := floor_pictures(spr, anchor, live)
	if live and not bool(slot.get("hostile", false)):
		_ff_prefetch(slot, col)
	if not pics.is_empty():
		pics["sprite"] = spr
		pics["anchor"] = anchor
		pics["hd"] = spr.has("hd")
	return pics


func _draw_unit(slot: Dictionary) -> void:
	var u: Dictionary = slot.unit
	var cell: Vector2 = slot.cell
	var hostile := bool(slot.get("hostile", false))
	var pics := unit_pictures(slot, true)
	if pics.is_empty():
		return
	var spr: Dictionary = pics.sprite
	var tex: Texture2D = spr.texture
	var anchor: Vector2 = pics.anchor
	var rdrive: Dictionary = slot.get("ring", {})
	var cut_only := false
	if rdrive.is_empty() and not _portals.is_empty():   # G13: a machine working or waiting at a mouth is cut by the ring like one driving through it
		for pi in _portals:
			var cut := PortalView13.cut_for(String(pi.zone), pi.eye, cell, Trips13.half_len(u))
			if not cut.is_empty():
				rdrive = _ring_box(cut, u)
				cut_only = true
				break
	var sel := selection.has(int(u.id))
	if (sel or hover_id == int(u.id)) and (rdrive.is_empty() or cut_only):
		var big := not Understrike11.bunked_infantry(entrance()).has(u)
		var ring := ArtCatalog.selection_ring(1.5 if big else 0.6)
		draw_texture(ring, anchor - ring.get_size() * 0.5, Color(1, 1, 1, 1.0 if sel else 0.55))
	var off: Vector2 = spr.get("offset", Vector2.ZERO)
	var mod := Color(1, 0.86, 0.86) if hostile else Color.WHITE
	var shown: Array = [pics]   # B-347: the pictures a click on it can hit
	_deck_pic = {}
	if bool(slot.get("ghost", false)):
		mod = Color(1, 0.8, 0.8, 0.4)   # last known position, not a live contact
	if not rdrive.is_empty():
		var rdeck := _deck13(slot, pics)   # A53: the kneeling / loaded carrier at the mouth is cut by the ring like its body
		var rpic: Texture2D = FFV.state_pic(rdeck, ArtCatalog.facing_index(float(slot.facing))) if rdeck != "" else null
		if rpic != null:
			_draw_in_ring(rpic, pics.at, false, mod, rdrive, pics.size)
		else:
			_draw_in_ring(pics.texture, pics.at, bool(pics.flip), mod, rdrive, pics.size)
		if pics.has("spin"):
			_draw_in_ring(pics.spin.texture, pics.spin.at, false, mod, rdrive, pics.spin.size)
		if pics.has("kit"):
			_draw_in_ring(pics.kit.texture, pics.kit.at, false, mod, rdrive, pics.kit.size)
		_draw_passenger13(slot, pics, mod, rdrive)   # B-334: its load goes through the ring with it
		if rpic != null:
			shown[0] = {"texture": rpic, "at": pics.at, "size": pics.size, "flip": false}
		_draw_fires13(slot, pics, rdeck, mod, rdrive)
		if not cut_only:
			return
	if rdrive.is_empty():
		var deck := _deck13(slot, pics)
		if deck == "":
			_blit(pics, mod)
		else:   # A53: the whole carrier frame (kneeling, pallets, strapped goods) replaces the standing body
			FFV.draw_state(self, deck, ArtCatalog.facing_index(float(slot.facing)), pics.at, (pics.size as Vector2).x / float(FFV.carrier_entry().get("fw", 185)), mod)
			shown[0] = {"texture": FFV.state_pic(deck, ArtCatalog.facing_index(float(slot.facing))), "at": pics.at, "size": pics.size, "flip": false}
		if pics.has("spin"):
			_blit(pics.spin, mod)
		if pics.has("kit"):
			_blit(pics.kit, mod)
		_draw_passenger13(slot, pics, mod)
		_draw_fires13(slot, pics, deck, mod)
	for l in ["spin", "kit"]:
		if pics.has(l):
			shown.append(pics[l])
	if not _deck_pic.is_empty():
		shown.append(_deck_pic)
	if hostile:
		return
	var hp := float(u.get("hp", 1)) / maxf(1.0, float(u.get("max_hp", 1)))
	if hp < 0.999 or sel:
		var bw := 22.0
		var bp := anchor + Vector2(-bw * 0.5, off.y - 5.0)
		draw_rect(Rect2(bp, Vector2(bw, 3)), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(bp, Vector2(bw * hp, 3)), GREEN if hp > 0.5 else (AMBER if hp > 0.25 else RED))
	var rect := Rect2(anchor + off, tex.get_size())
	if bool(slot.get("static", false)):
		return   # not one of this floor's units: nothing to select
	var rec := {"id": int(u.id), "rect": Rect2(position + rect.position * _scale, rect.size * _scale), "unit": u, "pics": shown}
	if not rdrive.is_empty():
		rec["ring"] = rdrive
	_units.append(rec)


## A53 (B-144): the carrier frame for a goods carrier's deck, read only from the sim's fields (Trips13.portal_view for the kneel, the unit's cargo
## for the pallets). "" for any other unit, a carrier with a vehicle aboard, or a mirrored picture: the body is drawn as before. Reads, never writes.
func _deck13(slot: Dictionary, pics: Dictionary) -> String:
	var u: Dictionary = slot.unit
	if not Trips13.is_carrier(u) or not Trips13.passenger_of(u).is_empty() or bool(pics.flip):
		return ""
	var w := world()
	var v := {}
	var net: Dictionary = w.sys_state.get(PortalView13.KEY, {})
	for id in net.get("trips", {}):
		var trip: Dictionary = net.trips[id]
		if int(trip.get("unit_id", -1)) == int(u.id) and trip.has("kneel"):
			v = FFV.view_fields(w, trip)
			break
	var cargo := 0
	for g in Trips13.goods_of(u).values():
		cargo += int(g)
	return FFV.hurt_frame(FFV.deck_frame(v, cargo, SimWorld.Network13.Freight13.load_max()), u)


## B-330: the moving fires of a heavily damaged carrier, over its body and its load. `ring`: the cut record at a tunnel mouth.
func _draw_fires13(slot: Dictionary, pics: Dictionary, deck: String, mod: Color, ring := {}) -> void:
	var fires := FFV.hurt_fires(slot.unit, deck, ArtCatalog.facing_index(float(slot.facing)), _t)
	if not fires.is_empty():
		FFV.draw_fires(self, fires, pics.at, pics.size, mod, ring, float(slot.facing))


## G13 (A42): a carrier with a vehicle aboard. Over the carrier's frame: the bed layer, the passenger's own sprite at the row's deck_anchor, the lash
## layer, then the chains from each tie point to the passenger's lower hull corners. Nothing is drawn for an empty carrier.
## B-334: with `ring` (the carrier's own cut record at a tunnel mouth) every part is cut and darkened like the carrier's body.
func _draw_passenger13(slot: Dictionary, pics: Dictionary, mod: Color, ring := {}) -> void:
	var u: Dictionary = slot.unit
	if not Trips13.is_carrier(u):
		return
	var pass_u := Trips13.passenger_of(u)
	if pass_u.is_empty() or bool(pics.flip):
		return
	var entry := FFV.carrier_entry()
	var layers := FFV.carrier_layers()
	var k: float = (pics.size as Vector2).x / float(entry.get("fw", 185))
	var row := ArtCatalog.facing_index(float(slot.facing))
	var stage := 3   # lashed down: the arms are all the way up while it carries
	var parts := FFV.carrier_parts(entry, row, stage, true)
	var origin: Vector2 = pics.at
	var col: Color = mv.team_color(int(pass_u.get("owner", slot.side))) if mv is Object and mv.has_method("team_color") else Color(0.5, 0.7, 0.9)
	var ptex: Dictionary = {}
	for part in parts:
		match String(part.kind):
			"bed", "lash":
				if ring.is_empty():
					FFV.draw_layer(self, layers, entry, String(part.frame), row, origin, k, mod)
				else:
					var lpic := FFV.layer_pic(String(part.frame), row)
					if lpic != null:
						_draw_in_ring(lpic, origin, false, mod, ring, pics.size)
			"passenger":
				var proxy := {"id": int(pass_u.id), "def": String(pass_u.def), "kind": "unit", "facing": float(slot.facing) + PI}
				if pass_u.has("design13"):
					proxy["kits13"] = PackageLook13.of(pass_u)
				var spr := ArtCatalog.entity_sprite(proxy, col, _t)
				ptex = floor_pictures(spr, origin + (part.anchor as Vector2) * k, true)
				if not ptex.is_empty():
					if ring.is_empty():
						_blit(ptex, mod)
						if ptex.has("kit"):
							_blit(ptex.kit, mod)
					else:
						_draw_in_ring(ptex.texture, ptex.at, bool(ptex.flip), mod, ring, ptex.size)
						if ptex.has("kit"):
							_draw_in_ring(ptex.kit.texture, ptex.kit.at, false, mod, ring, ptex.kit.size)
					parts = FFV.carrier_parts(entry, row, stage, true, (ptex.size as Vector2) / k, -(spr.get("offset", Vector2.ZERO) as Vector2) / k)
			"chain":
				var c0 := origin + (part.from as Vector2) * k
				var c1 := origin + (part.to as Vector2) * k
				if ring.is_empty():
					draw_line(c0, c1, Color(0.16, 0.17, 0.18), 2.0)
					draw_line(c0 + Vector2(0, -1), c1 + Vector2(0, -1), Color(0.55, 0.57, 0.6), 1.0)
				else:
					var pieces := _ring_cut(origin, pics.size, ring)
					_line_in_ring(c0, c1, Color(0.16, 0.17, 0.18), 2.0, pieces)
					_line_in_ring(c0 + Vector2(0, -1), c1 + Vector2(0, -1), Color(0.55, 0.57, 0.6), 1.0, pieces)
	_deck_pic = ptex


# ---------------------------------------------------------------- lights (additive child)
func _draw_lights() -> void:
	var floor := current_floor()
	if floor.is_empty() or not visible:
		return
	var powered := _powered()
	var raid := floor.has("raid") or floor.has("occupied_by")
	var room: Dictionary = floor.get("room", {})
	for c in ([] if FFV.Life.uses(floor) or FFV.MaglevFloor13.uses(floor) else LIGHTS_HALL):   # a life floor's picture (and the maglev terminal's) has its own lamps; its lift deck stays plain steel
		_glow("glow_cool" if powered else "glow_amber", c, 0.42 if powered else 0.40 + 0.12 * sin(_t * 2.0 + c.x))
	for c in ([] if _picture_holds_room(floor) else LIGHTS_ROOM):   # a full floor (or a dig / fit-out stage picture) has no module room to light
		var lit := powered and not room.is_empty()
		_glow("glow_warm" if lit else "glow_amber", c, 0.45 if lit else 0.25)
	for work in floor.get("works", []):
		if Clinic13.uses(work) or FindsView13.uses(entrance(), floor, work):
			continue   # its picture has its own lamps
		if String(work.kind) == "wing" and String(work.state) == "done" and String(work.template) != "portal":   # the portal chamber has its own lamps; a glow over it washes the parked machine pale
			_glow("glow_warm" if powered else "glow_amber", Vector2(work.origin) + Vector2(work.size) * 0.5, 0.4)
		elif String(work.state) in ["digging", "fitting"] and int(work.done) > 0:
			_glow("glow_amber", Vector2(work.cells[int(work.done) - 1]) + Vector2(0.5, 0.5), 0.35)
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


## B-293: a floor tag that never covers a vehicle. The text's box is tested against the vehicles drawn this frame (_units, screen space); it slides up or
## down the free floor in small steps, then further off and to the sides (B-339). Units under the tag are always hulls (a crew figure is narrower).
## `beside` (slice 4): a tag that belongs to the one above it takes the nearest free spot, sideways too, before it goes further down.
func _label_clear(p: Vector2, text: String, col: Color, size: int, bold := true, center := false, beside := false) -> Vector2:
	var f: Font = UiKit.font(bold)
	var wd := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var at := Vector2.INF if beside else clear_label_spot(p, wd, size, center, _units, _scale, _tags)
	if not at.is_finite():
		at = wide_label_spot(p, wd, size, center, _units, _scale, _tags, content_rect)
	if at.is_finite():
		_tags.append(label_box(at, wd, size, center))
		_label(at, text, col, size, bold, center)
	return at


## A line with a fixed place (what goes on here, the floor's name): the tags drawn after it step clear of it.
## How far right of the floor's big number its name begins: from B10 on the number is wider than the usual 60.
static func name_x(index: int) -> float:
	return maxf(60.0, UiKit.font(true).get_string_size("B%d" % (index + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x + 12.0)


func _fixed(p: Vector2, text: String, col: Color, size: int, bold := true, center := false) -> void:
	_tags.append(label_box(p, UiKit.font(bold).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x, size, center))
	_label(p, text, col, size, bold, center)


## B-339: a tag that is always drawn (stairs, works, the build line): it steps clear of the tags drawn before it, further off when nothing near is clear,
## and stays where it is only when the whole neighbourhood is taken.
func _tag(p: Vector2, text: String, col: Color, size: int, bold := true, center := false) -> void:
	var wd := UiKit.font(bold).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var at := clear_label_spot(p, wd, size, center, [], _scale, _tags)
	if not at.is_finite():
		at = wide_label_spot(p, wd, size, center, [], _scale, _tags, content_rect)
	if not at.is_finite():
		at = p
	_tags.append(label_box(at, wd, size, center))
	_label(at, text, col, size, bold, center)


## The screen box a tag of width `wd` covers when it is drawn at `at`.
static func label_box(at: Vector2, wd: float, size: int, center: bool) -> Rect2:
	return Rect2(at.x - (wd * 0.5 if center else 0.0) - 2.0, at.y - float(size), wd + 4.0, float(size) + 5.0)


## B-302: a second tag under a first one that may have moved: never higher than 15 px below it (`first` is Vector2.INF when it was left out).
static func tag_below(p: Vector2, first: Vector2) -> Vector2:
	return p if not first.is_finite() else Vector2(p.x, maxf(p.y, first.y + 15.0))


## B-293/B-302: where a tag of width `wd` can stand: `p` itself, else the nearest step up or down the free floor that clears every drawn hull;
## Vector2.INF when nowhere near is clear (the tag is left out rather than drawn over a vehicle). B-339: `tags` = the boxes of the tags drawn before it.
static func clear_label_spot(p: Vector2, wd: float, size: int, center: bool, units: Array, view_scale: float, tags: Array = []) -> Vector2:
	for step in [0, 1, -1, 2, -2, 3, -3]:
		var at := p + Vector2(0.0, 16.0 * float(step))
		var box := label_box(at, wd, size, center)
		if not label_hits_vehicle(box, units, view_scale) and not tags.any(func(t): return (t as Rect2).intersects(box)):
			return at
	return Vector2.INF


## B-339: a tag may move, not disappear: the nearest spot further up, down or beside `p` that clears every hull and tag and lies inside `area` (the screen
## between the top bar and the bottom panel). Vector2.INF only when the whole neighbourhood is taken.
static func wide_label_spot(p: Vector2, wd: float, size: int, center: bool, units: Array, view_scale: float, tags: Array, area: Rect2) -> Vector2:
	var best := Vector2.INF
	for row in range(-8, 9):
		for col in range(-8, 9):
			var at := p + Vector2(32.0 * float(col), 16.0 * float(row))
			if best.is_finite() and p.distance_squared_to(at) >= p.distance_squared_to(best):
				continue
			var box := label_box(at, wd, size, center)
			if area.encloses(box) and not label_hits_vehicle(box, units, view_scale) and not tags.any(func(t): return (t as Rect2).intersects(box)):
				best = at
	return best


## True when a screen box overlaps a drawn hull (a unit picture wider than 30 view px; `units` as _draw_unit stores them: {rect in screen px}).
static func label_hits_vehicle(box: Rect2, units: Array, view_scale: float) -> bool:
	for u in units:
		var r: Rect2 = u.rect
		if r.size.x / view_scale >= 30.0 and r.intersects(box):
			return true
	return false


func _draw_labels() -> void:
	var floor := current_floor()
	_tags.clear()
	if floor.is_empty() or not visible:
		return
	if FFV.MaglevFloor13.uses(floor):
		FFV.MaglevFloor13.draw_header(self)
	var e := entrance()
	var w := world()
	var room: Dictionary = floor.get("room", {})
	var name := "MODULE SLOT"
	if not room.is_empty():
		name = String(Understrike11.room_def(room.type).name).to_upper()
	_draw_state_labels(floor, e, room, name)   # first: the names of places make way for what goes on
	if FFV.MaglevFloor13.uses(floor):
		_tags.append_array(FFV.MaglevFloor13.line_boxes(self))
	var at := Vector2(ROOM.position.x + 0.6, ROOM.position.y + 0.3)
	for i in _portals:
		if String(i.look) == "launch":   # the launch fan's stand stands under the label's corner: the label moves down and left of it onto the open floor
			at += Vector2(0.3, 1.1)
	if not _picture_holds_room(floor):   # a full floor is one hall: no module tag over its picture (B-222: nor over a stage's)
		_label_clear(to_screen(at, 40.0), name, AMBER, 14)
	var lift_text := "LIFT  ·  " + _lift_words(e)
	var lift_at := _label_clear(to_screen(Vector2(LIFT.position.x + 2.0, LIFT.position.y + 4.7)), lift_text, TEXT, 13, true, true)   # B-302: never over a cabin rider
	var sink := deepening(floor)
	if not sink.is_empty():   # G12: the next floor being dug
		_tag(to_screen(Vector2(SINK.position.x - 1.2, SINK.get_center().y), 34.0), "DIGGING B%d  ·  %d%%" % [int(sink.depth), int(round(float(sink.done) * 100.0))], AMBER, 13, true, true)
	var up := "SURFACE" if floor_index == 0 else "B%d" % floor_index
	var below := "B%d" % (floor_index + 2) if floor_index + 1 < floors().size() else "none"
	var fallen := floor.has("blockage")
	if fallen:
		below = "COLLAPSED"
	if floor_index > 0 and floors()[floor_index - 1].has("blockage"):
		up = "COLLAPSED"
		fallen = true
	_tag(to_screen(Vector2(STAIRS.position.x + 1.0, STAIRS.position.y + 3.7)), "STAIRS  up %s  ·  down %s" % [up, below], RED if fallen else TEXT, 12, true, true)
	if floor.get("blockage", {}).has("clearing"):
		var done := 1.0 - float(floor.blockage.clearing) / Works.REOPEN_TICKS
		_tag(to_screen(Vector2(STAIRS.position.x + 1.0, STAIRS.position.y + 4.5)), "CLEARING THE STAIRS  %d%%" % int(done * 100.0), AMBER, 12, true, true)
	# the rear stairwell: down from the floor that built it, up from the floor below
	var rear_parts: Array = []
	var rear_left := 0
	if floor.has("rear_up"):
		rear_left = int(floor.rear_up)
		rear_parts.append("up B%d" % floor_index)
	if floor.has("rear_stair"):
		rear_left = maxi(rear_left, int(floor.rear_stair.get("remaining_ticks", 0)))
		rear_parts.append("down B%d" % (floor_index + 2))
	if not rear_parts.is_empty():
		var rtext := "REAR STAIRS  " + "  ·  ".join(rear_parts)
		if rear_left > 0:
			rtext = "BUILDING REAR STAIRS  %d%%" % int(100.0 * (1.0 - float(rear_left) / Floor11.STAIR_TICKS))
		# below the foot of a rising flight, so the label does not sit on its steps
		_tag(to_screen(Vector2(REAR.position.x + 1.0, REAR.position.y + (4.5 if floor.has("rear_up") else 3.7))), rtext, AMBER if rear_left > 0 else TEXT, 12, true, true)
	if e.has("understrike_transfer") or not e.get("understrike_transfer_queue", []).is_empty():
		_label_clear(tag_below(to_screen(Vector2(LIFT.position.x + 2.5, LIFT.position.y + 5.5)), lift_at), "vehicles in transit", AMBER, 12, true, true, true)
	if attack_armed:
		_label(get_viewport().get_mouse_position() + Vector2(14, -10), "ATTACK MOVE", RED, 13)
	var vehicles: Array = floor.get("vehicles", [])
	var bays := Floor11.bay_points(floor)
	if not _picture_holds_room(floor):   # no words over a full floor's art (B-222: nor a stage's)
		for i in bays.size():
			_label_clear(to_screen(bays[i] + Vector2(1.2, 1.9)), "BAY %d" % (i + 1), TEXT if i < vehicles.size() else DIM, 12, true, true)
	var centre := to_screen(Vector2(ROOM.position.x + ROOM.size.x * 0.5, ROOM.position.y + ROOM.size.y * 0.5), 46.0)
	if room.is_empty():
		if not floor.has("raid") and not floor.has("occupied_by"):   # nothing can be built among raiders
			_tag(centre, "Build a module from the command card", TEXT, 14, true, true)
	elif int(room.get("remaining_ticks", 0)) > 0:
		var p := 1.0 - float(room.remaining_ticks) / maxf(1.0, float(room.get("total13", Understrike11.room_def(room.type).get("ticks", Understrike11.ROOM_BUILD_TICKS))))
		var bw := 180.0
		var bp := centre + Vector2(-bw * 0.5, 8.0)
		_labels.draw_rect(Rect2(bp - Vector2(1, 1), Vector2(bw + 2, 8)), Color(0, 0, 0, 0.8))
		_labels.draw_rect(Rect2(bp, Vector2(bw * p, 6)), AMBER)
		var paused := w != null and not Understrike11.bunker_has_power(w, e)
		_tag(centre, "CONSTRUCTION PAUSED  ·  no power" if paused else "BUILDING %s  %d%%" % [name, int(p * 100.0)], AMBER, 14, true, true)
	for l in LabView13.labels(self, floor, e):   # slice 6: the bays' names
		_tag(to_screen(l[0], 84.0), l[1], AMBER if l[2] else DIM, 12, true, true)
	_draw_work_labels(floor)
	if FFV.MaglevFloor13.uses(floor):
		FFV.MaglevFloor13.draw_labels(self)   # slice 9
	if _drag_from != null and shown_mode() != "strip" and (_drag_now - (_drag_from as Vector2)).length() > 6.0:
		var r := Rect2(_drag_from as Vector2, _drag_now - (_drag_from as Vector2)).abs()
		_labels.draw_rect(r, Color(0.62, 0.95, 0.55, 0.12))
		_labels.draw_rect(r, Color(0.62, 0.95, 0.55, 0.8), false, 1.0)


## The floor's title at the upper left (badge, name, rock) and the keys at the upper right: [[place, text, size, bold]].
func _title_texts(floor: Dictionary, title: String) -> Array:
	var badge := content_rect.position + Vector2(16, 34)
	var beside := name_x(floor_index)
	var wide: float = UiKit.font(false).get_string_size(FLOOR_KEYS, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	return [[badge, "B%d" % (floor_index + 1), 28, true], [badge + Vector2(beside, -6), title, 16, true],
		[badge + Vector2(beside, 14), "%s  ·  floor %d of %d" % [String(floor.get("rock", "rock")).capitalize(), floor_index + 1, floors().size()], 12, false],
		[Vector2(content_rect.end.x - 16 - wide, content_rect.position.y + 26), FLOOR_KEYS, 12, false]]


## The dark plates under the title and under the keys. Only the strip has them: its white lab floor reaches up there.
func title_plates(floor: Dictionary, title: String) -> Array:
	if shown_mode() != "strip":
		return []
	var boxes := _title_texts(floor, title).map(func(t): return label_box(t[0], UiKit.font(t[3]).get_string_size(t[1], HORIZONTAL_ALIGNMENT_LEFT, -1, t[2]).x, t[2], false))
	return [boxes[0].merge(boxes[1]).merge(boxes[2]).grow(5.0), boxes[3].grow(5.0)]


## What goes on here (raid, fault, power, lockdown) and the floor's name.
func _draw_state_labels(floor: Dictionary, e: Dictionary, room: Dictionary, name: String) -> void:
	var banner := ""
	var bcol := RED
	if floor.has("occupied_by"):
		banner = "SECTOR OCCUPIED  ·  hostile strength %d" % int(floor.get("occupation_strength", 2))
	elif floor.has("raid"):
		# contact first; with Security online the report is revised once the raiders commit to a target
		banner = "RAID  ·  contact at the lift landing"
		if Understrike11.room_online(e, "security") and int(floor.raid.get("pressure", 0)) >= 6:
			banner = "RAID  ·  raiders heading for the %s" % (name.capitalize() if not room.is_empty() else "module slot")
	elif not Works.faulted(floor).is_empty():
		banner = "FAULT FOUND  ·  approve shoring or cancel the plan on the command card"
		bcol = AMBER
	elif floor.has("blockage") and not floor.blockage.has("clearing") and not floor.blockage.has("bypass"):
		banner = "MAIN STAIRS TO B%d COLLAPSED  ·  reopen them or dig a bypass" % (floor_index + 2)
	elif floor_index > 0 and floors()[floor_index - 1].has("occupied_by") and floors()[floor_index - 1].has("blockage") and world().sys_state.has("network13"):   # slice 6 (review F-2)
		banner = "RAIDERS HOLD B%d, STAIRS UP COLLAPSED  ·  " % floor_index + ("clearing them from here" if floors()[floor_index - 1].blockage.has("clearing") else "Reopen Stairs on the command card")
	elif int(floor.get("repair_ticks", 0)) > 0:
		banner = "RESTORING SECTOR"
		bcol = AMBER
	elif not _powered():
		banner = "POWER OFFLINE  ·  emergency lighting"
		bcol = AMBER
	if banner != "":
		var bpos := Vector2(content_rect.get_center().x, content_rect.position.y + 58.0)   # top centre: clear of the dig zones
		_fixed(bpos, banner, Color(bcol, 0.75 + 0.25 * sin(_t * 4.0)), 16, true, true)
	if (floor.has("raid") or floor.has("occupied_by")) and not _intel_live:
		_fixed(Vector2(content_rect.get_center().x, content_rect.position.y + 78.0), "NO SENSOR COVERAGE  ·  last known contacts", AMBER, 12, true, true)
	var title := name if not room.is_empty() else "UNFITTED FLOOR"
	for plate in title_plates(floor, title):
		_labels.draw_rect(plate, PLATE)
	var texts := _title_texts(floor, title)
	_fixed(texts[0][0], texts[0][1], AMBER, 28)
	_fixed(texts[1][0], texts[1][1], TEXT, 16)
	_fixed(texts[2][0], texts[2][1], DIM, 12, false)
	_fixed(texts[3][0], texts[3][1], DIM, 12, false)
	if not plan_mode.is_empty():
		var kind2 := String(plan_mode.kind)
		var tool := "Vehicle Gallery" if kind2 == "gallery" else "Corridor" if kind2 == "corridor" else ("Stairway Down" if kind2 == "stair" else String(Works.template_def(plan_mode.template).name))
		var how := "press and drag through the rock behind a back wall" if kind2 in ["corridor", "gallery"] else "click the rock behind a back wall to place it"
		_fixed(Vector2(content_rect.get_center().x, content_rect.position.y + 28), "DIG PLAN  ·  %s  ·  %s  ·  right-click or Esc to finish" % [tool, how], AMBER, 14, true, true)
	if Floor11.locked(floor):
		var sealed := Floor11.sealed_units(e, floor).size()
		var ltext := "LOCKDOWN  ·  blast doors sealed" + ("  ·  %d of your units inside" % sealed if sealed > 0 else "")
		var lcol := RED if floor.has("raid") or floor.has("occupied_by") else AMBER
		if _picture_holds_room(floor):   # slice 4: a full floor has vehicles and rooms where the partition stands: the line goes under the banner, over nothing
			var row := 58.0 if banner == "" else 98.0 if lcol == RED and not _intel_live else 78.0
			_fixed(Vector2(content_rect.get_center().x, content_rect.position.y + row), ltext, lcol, 13, true, true)
		else:
			_tag(to_screen(Vector2(ROOM.position.x + 6.5, ROOM.position.y + 0.2), 62.0), ltext, lcol, 13, true, true)


## Names and progress of the works on this floor, and the armed dig tool's prompt and price.
func _draw_work_labels(floor: Dictionary) -> void:
	for work in floor.get("works", []):
		var kind := String(work.kind)
		var state := String(work.state)
		var cells: Array = work.cells
		if cells.is_empty():
			continue
		var title := ""
		var col := AMBER
		match kind:
			"wing": title = String(Works.template_def(work.template).name).to_upper()
			"stair": title = "STAIRWAY  down B%d" % (floor_index + 2)
			"foot": title = "STAIRWAY  up B%d" % floor_index
		match state:
			"digging":
				title = ("%s  ·  " % title if title != "" else "") + "DIGGING %d%%" % int(100.0 * float(work.done) / cells.size())
			"fitting":
				title += "  ·  " + (PortalView13.stage_words(String(_portal_of(work).get("look", ""))) if kind == "wing" and String(work.template) == "portal" and not _portal_of(work).is_empty() else "FITTING OUT")
			"fault":
				title = "FAULT  ·  shore it or cancel the plan"
				col = RED
			"done":
				if kind != "wing":
					col = TEXT
				else:
					var says := FindsView13.words(entrance(), floor, work)   # slice 6
					title += "  ·  " + says if says != "" else ""
				if kind in ["stair", "foot"] and not bool(work.get("linked", false)):
					title += "  ·  other end still digging"
		if title == "":
			continue
		var at: Vector2 = Vector2(cells[mini(int(work.done), cells.size() - 1)]) + Vector2(0.5, 0.5)
		if not kind in ["corridor", "gallery"]:
			at = Vector2(work.origin) + Vector2(Vector2(work.size).x * 0.5, 0.2)
		var lift := 16.0 if kind in ["corridor", "gallery"] else 34.0
		if kind == "wing" and FindsView13.uses(entrance(), floor, work):
			lift = 96.0   # slice 6: over the wall, clear of what was found
		if kind == "wing" and String(work.template) == "portal":
			lift = PORTAL_LABEL_Y + (24.0 if String(_portal_of(work).get("label", "")) != "" else 0.0)   # above the chamber's wall top, clear of the machine, the ring and the rubble
		_tag(to_screen(at, lift), title, col, 12, true, true)
	for i in _portals:   # G13: bore progress, or why the link is shut
		if String(i.label) != "":
			_tag(to_screen((i.origin as Vector2) + Vector2(2.5, 0.2), PORTAL_LABEL_Y), String(i.label), i.color, 13, true, true)
	for n in _portal_notes:
		_tag(to_screen(n.cell as Vector2, PORTAL_LABEL_Y + 48.0), String(n.text), RED, 12, true, true)
	if plan_mode.is_empty() or _plan.is_empty():
		return
	var m := get_viewport().get_mouse_position() + Vector2(18, 22)
	if String(_plan.get("error", "")) != "":
		_label(m, String(_plan.error), RED, 13)
	else:
		_label(m, "%s  ·  about %d s" % [HT.cost_text(_plan.cost), int(_plan.seconds)], GREEN, 13)


# ---------------------------------------------------------------- input
func _update_hover() -> void:
	var m := get_viewport().get_mouse_position()
	hover_id = -1
	if not content_rect.has_point(m):
		hover_area = ""
		return
	hover_id = _unit_at(m)
	hover_area = _area_at(cell_of((m - position) / _scale))


# ---------------------------------------------------------------- the unit under the pointer (B-347)
## A picture's cell is mostly empty (the carrier's is 185 x 148 px) and the bays of a full floor are close, so a cell says little about who stands there.
## In a G13 match a click, the hover and a drag box take the unit whose drawn pixels are there, the front one first. G13 off: the last drawn cell, as in G12.
const PICK_MARGIN := 6.0        # screen px beside a unit's pixels that still take it (the nearest one) when no unit's own pixels are there
var _deck_pic := {}             # the picture of the vehicle on the deck of the carrier just drawn (_draw_passenger13), {} without one
static var _solids: Dictionary = {}   # texture -> BitMap of its solid pixels, for the pictures that are drawn without a rebuild


## The unit under the screen point `m`, -1 for none.
func _unit_at(m: Vector2) -> int:
	var by_pixel := PortalView13.on(world())
	var close: Array = []
	for i in range(_units.size() - 1, -1, -1):
		var rec: Dictionary = _units[i]
		if not by_pixel:
			if (rec.rect as Rect2).has_point(m):
				return int(rec.id)
		elif (rec.rect as Rect2).grow(PICK_MARGIN).has_point(m):
			if _shows_at(rec, m):
				return int(rec.id)
			close.append(rec)
	if close.is_empty():
		return -1
	for ring in [2.0, 4.0, PICK_MARGIN]:
		for k in 8:
			var at := m + Vector2.from_angle(k * PI * 0.25) * float(ring)
			for rec in close:
				if _shows_at(rec, at):
					return int(rec.id)
	return -1


## True when a solid pixel of the unit (its body, the vehicle on its deck, its rotor) is drawn at the screen point `m`; what a tunnel mouth cuts off is not.
func _shows_at(rec: Dictionary, m: Vector2) -> bool:
	if not rec.has("pics"):
		return (rec.rect as Rect2).has_point(m)
	var p := (m - position) / _scale
	for pic in rec.pics:
		if (pic as Dictionary).is_empty() or not Rect2(pic.at, pic.size).has_point(p):
			continue
		var solid := _solid_of(pic)
		if solid != null:
			var uv: Vector2 = (p - (pic.at as Vector2)) / (pic.size as Vector2)
			if bool(pic.flip):
				uv.x = 1.0 - uv.x
			var size := solid.get_size()
			if not solid.get_bitv(Vector2i(uv * Vector2(size)).clamp(Vector2i.ZERO, size - Vector2i.ONE)):
				continue
		if not rec.has("ring") or _ring_cut(pic.at, pic.size, rec.ring).any(func(pc): return Geometry2D.is_point_in_polygon(p, pc.pts)):
			return true
	return false


## True when a solid pixel of the unit is drawn inside the screen box.
func _shows_in(rec: Dictionary, box: Rect2) -> bool:
	if not box.intersects(rec.rect):
		return false
	if box.encloses(rec.rect) or not PortalView13.on(world()):
		return true
	var part := box.intersection(rec.rect)
	for y in range(floori(part.position.y), ceili(part.end.y)):
		for x in range(floori(part.position.x), ceili(part.end.x)):
			if _shows_at(rec, Vector2(x, y) + Vector2(0.5, 0.5)):
				return true
	return false


## Which pixels of a drawn picture are solid: a rebuilt frame brings it along (_ff_keep), any other texture is read once. null: no pixels to read.
static func _solid_of(pic: Dictionary) -> BitMap:
	if pic.get("solid") != null:
		return pic.solid
	var tex: Texture2D = pic.texture
	if not _solids.has(tex):
		if _solids.size() >= 64:
			_solids.clear()
		_solids[tex] = _solid(tex.get_image())
	return _solids[tex]


static func _solid(img: Image) -> BitMap:
	if img == null or img.is_empty():
		return null
	if img.is_compressed():
		img.decompress()
	var out := BitMap.new()
	out.create_from_image_alpha(img, 0.5)
	return out


func _area_at(c: Vector2) -> String:
	if FFV.MaglevFloor13.uses(current_floor()):
		return FFV.MaglevFloor13.area_at(self, c)   # slice 9
	var ci := Vector2i(floori(c.x), floori(c.y))
	if _dig.open.has(ci):
		var work: Dictionary = _dig.open[ci]
		match String(work.kind):
			"wing": return "wing:" + String(work.template) if Works.rect_of(work).has_point(ci) else "corridor"
			"stair", "foot": return "dugstair"
		return "corridor"
	if _dig.planned.has(ci):
		return "planned"
	if LIFT.has_point(ci):
		return "lift"
	if STAIRS.has_point(ci):
		return "stairs"
	if (current_floor().has("rear_stair") or current_floor().has("rear_up")) and REAR.has_point(ci):
		return "rear"
	if current_floor().has("surface_exit") and c.y < 1.5 and c.x >= TUNNEL_X and c.x < TUNNEL_X + 3:
		return "tunnel"
	for b in bay_points():
		if absf(c.x - b.x) < 1.6 and absf(c.y - b.y) < 1.5:
			return "bay"
	if ROOM.has_point(ci):
		return "room"
	return ""


## Marks the event handled; a view outside the scene tree (tests) has no viewport.
func _handled() -> void:
	var vp := get_viewport()
	if vp != null:
		vp.set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if FFV.MaglevFloor13.uses(current_floor()) and FFV.MaglevFloor13.input(self, event):   # slice 9: a move over the floor
		_handled()
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and not content_rect.has_point(mb.position):
			return
		if not plan_mode.is_empty() and mb.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			_plan_input(mb)
			_handled()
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
		_handled()
	elif event is InputEventMouseMotion:
		var held := (event as InputEventMouseMotion).button_mask
		if shown_mode() == "strip" and plan_mode.is_empty() and (_drag_from != null or held & MOUSE_BUTTON_MASK_MIDDLE != 0):
			pan_strip(-(event as InputEventMouseMotion).relative)   # the strip is dragged; a press that does not move picks
		if _drag_from != null:
			_drag_now = (event as InputEventMouseMotion).position
	elif event is InputEventKey and event.pressed and not event.echo:
		var k := event as InputEventKey
		match k.keycode:
			KEY_A:
				if not selected_units().any(Floor11.armed):
					return   # nobody, or only machines without a weapon
				attack_armed = true
			KEY_S:
				if selection.is_empty():
					return
				_order("stop", Vector2.ZERO)
			KEY_H:
				if selection.is_empty():
					return
				_order("hold", Vector2.ZERO)
			KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN:   # held: _pan_input
				if shown_mode() != "strip":
					return
			KEY_PAGEUP:
				floor_requested.emit(floor_index - 1)
			KEY_PAGEDOWN:
				floor_requested.emit(floor_index + 1)
			KEY_V, KEY_B:
				surface_requested.emit()
			KEY_ESCAPE:
				if not plan_mode.is_empty():
					cancel_plan()
				elif attack_armed:
					attack_armed = false
				elif not selection.is_empty() or picked_work >= 0 or picked_find >= 0 or picked_plant >= 0 or picked_addon >= 0:
					picked_work = -1   # G13 B-356
					_clear_picked13()
					selection.clear()
					selection_changed.emit(selection.duplicate())
				else:
					surface_requested.emit()
			_:
				return
		_handled()


func _finish_select(at: Vector2, additive: bool) -> void:
	var picked: Array = []
	var box := Rect2(_drag_from as Vector2, at - (_drag_from as Vector2)).abs()
	if box.size.length() > 6.0 and shown_mode() == "strip":
		return   # that was a pan
	if box.size.length() > 6.0:
		for rec in _units:
			if _shows_in(rec, box):
				picked.append(int(rec.id))
	elif hover_id >= 0:
		picked.append(hover_id)
	elif not additive and FFV.MaglevFloor13.uses(current_floor()) and FFV.MaglevFloor13.pick(self, at):
		return   # slice 9: a place of the terminal; the selected units stay selected
	else:   # slice 4: a click on a train, the platform, the freight lift or the hub opens its card
		var rail := _rail13.pick((at - position) / _scale, cell_of((at - position) / _scale)) if RailView13.on(world()) else {}
		if not rail.is_empty() and not additive:
			rail_picked.emit(rail)
			return   # the selected vehicles stay selected: the lift and the train take them from there
	if additive:
		for id in picked:
			if not selection.has(id):
				selection.append(id)
	else:
		selection = picked
	picked_work = Clinic13.pick(self, (at - position) / _scale) if picked.is_empty() and box.size.length() <= 6.0 else -1   # G13 B-356
	_clear_picked13()
	if picked.is_empty() and box.size.length() <= 6.0:
		var p13 := FindsView13.pick(self, (at - position) / _scale)   # slice 6
		picked_find = int(p13.get("find_id", -1))
		picked_plant = int(p13.get("work_id", -1)) if picked_find < 0 else -1
		picked_addon = int(LabView13.pick(self, (at - position) / _scale).get("addon", -1))
	selection_changed.emit(selection.duplicate())


## dbg39: `at` (a floor cell) aims the floor order without the mouse (a headless test of the view); by default the mouse aims it.
func _right_click(at: Vector2 = Vector2.INF) -> void:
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
	var e := entrance()
	var infantry := on_floor.filter(func(u): return not parked.has(u) and not Floor11.is_vehicle(e, u))   # B-299: a cabin rider is a vehicle, never infantry
	var one := int(vehicles[0].id) if vehicles.size() == 1 else -1
	var cmd := {}
	match hover_area:
		"lift":
			if not vehicles.is_empty():
				cmd = base.merged({"type": "understrike_lift", "up": true, "vehicle_id": one})
			elif not infantry.is_empty() and infantry.size() == on_floor.size():   # B-299 (orch round21): a vehicle selected (a cabin rider too): never an infantry deploy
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
	if at == Vector2.INF:
		if not is_inside_tree():
			return   # no viewport, no mouse to aim the floor order at (a headless test of the view)
		at = cell_of((get_viewport().get_mouse_position() - position) / _scale)
	if shown_mode() == "strip" and at.x >= W:
		return   # nothing drives into the labs
	_order("move", at)


## Floor-map order for the whole selection (units on other floors route here through the stairs or the lift).
func _order(kind: String, at: Vector2) -> void:
	var floor := current_floor()
	if floor.is_empty() or selection.is_empty() or (FFV.MaglevFloor13.uses(floor) and not Rect2(0, 0, W, D).has_point(at)):   # slice 9: beyond the floor grid
		return
	var target := Vector2(clampf(at.x, 0.5, W - 0.5), clampf(at.y, 0.5, D - 0.5))
	if _dig.open.has(Vector2i(floori(at.x), floori(at.y))):
		target = at   # a dug tile behind a back wall
	command_requested.emit({"type": "understrike_order", "building_id": entrance_id, "issuer": fid,
		"bunker_unit_ids": selection.duplicate(), "order": kind, "floor_id": int(floor.id),
		"target_x": target.x, "target_y": target.y})
