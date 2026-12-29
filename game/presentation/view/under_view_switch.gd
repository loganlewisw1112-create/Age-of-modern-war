extends Node
## G11.1 UNDERSTRIKE view switcher: surface <-> bunker command screen.
##
## The bunker screen is a fixed full-screen floor view (under_floor_view.gd) on its own CanvasLayer under the HUD.
## While it is open the surface map is hidden and takes no input (MatchView.bunker_active), the match keeps running,
## and the HUD switches to bunker mode: floor stack in the minimap slot, floor / unit inspector, bunker command card.
## Entry from anywhere: B, the top-bar BUNKER button, the bunker entrance card or a bunker alert.

signal view_changed(view: String)   # "surface" | "bunker"

const UnderFloorView = preload("res://presentation/view/under_floor_view.gd")
const Understrike11 = preload("res://sim/systems/understrike11.gd")
const Network13 = preload("res://sim/systems/network13.gd")
const Floor11 = preload("res://sim/systems/understrike_floor11.gd")
const ArtCatalog = preload("res://presentation/art/art_catalog.gd")
const PREFETCH_EVERY := 30   # B-095: process frames between two looks for bunker units whose sheets are not loaded yet
const WARM_BUDGET_USEC := 2000   # B-108: surface time a frame for the warm-ups and the icons

var match_view = null
var player_fid := 0
var current_view := "surface"
var floor_view: Node2D
var _layer: CanvasLayer
var _last_floor: Dictionary = {}   # entrance id -> last viewed floor index
var _last_bunker := -1             # G13 (C13): the entrance id of the bunker screen used last; B opens it again
var _pf_frame := 0
var prefetch_calls := 0            # B-095: prefetch_bunkers calls (tests)
var _icons: Array = []             # B-095: icon ids the bunker screen shows, made one a frame on the surface
var _icons_seen: Dictionary = {}
var _warm: Array = []              # B-095: [proxy, team colour] of bunker units whose first floor picture is made ahead, one a frame
var _warm_seen: Dictionary = {}    # def|facing row|colour -> true
var warm_waits := 0                # B-108: warm-ups put back because their sheets were still decoding (tests)
var bind_us := 0                   # B-108: the last bind_match_view's wall time, us (probes)


func _ready() -> void:
	_layer = CanvasLayer.new()
	_layer.name = "BunkerLayer"
	_layer.layer = 5   # above the map, below the HUD (10)
	add_child(_layer)
	floor_view = UnderFloorView.new()
	floor_view.name = "FloorView"
	_layer.add_child(floor_view)
	floor_view.floor_requested.connect(set_floor)
	floor_view.surface_requested.connect(leave)
	floor_view.selection_changed.connect(func(_ids): _hud_call("bunker_refresh"))
	floor_view.command_requested.connect(func(cmd): _hud_call("bunker_command", [cmd]))
	floor_view.rail_picked.connect(func(what): _hud_call("bunker_rail", [what]))   # slice 4
	floor_view.maglev_picked.connect(func(what): _hud_call("bunker_maglev", [what]))   # slice 9


func bind_match_view(mv, fid: int) -> void:
	var t0 := Time.get_ticks_usec()
	match_view = mv
	player_fid = fid
	UnderFloorView.warm_art()   # B-095: the bunker screen's own art decodes on the worker pool from match start
	prefetch_bunkers()
	bind_us = Time.get_ticks_usec() - t0


## B-095: the first entry to a floor decoded every sheet its units draw with (and the screen's art) on the main thread. From match start the
## sheets of every unit in the player's bunkers and on their lifts (units being lowered) are requested ahead on the worker pool, again every
## PREFETCH_EVERY frames while on the surface; ArtCatalog.prefetch_units skips files loaded or requested and keeps at most PF_MAX running.
## A draw before a decode lands waits for it or loads the file itself: the same bytes either way. Returns the units looked at.
func prefetch_bunkers() -> int:
	var w: SimWorld = match_view.get("_world") if match_view != null else null
	if w == null:
		return 0
	prefetch_calls += 1
	var units: Array = []
	for e in w.buildings_of(player_fid, Understrike11.ENTRANCE):
		units.append_array(Floor11.bunker_units(e))
		units.append_array(e.get("understrike_lift", {}).get("units", []))
	var count := units.size()
	for e in w.buildings_of(player_fid, Understrike11.ENTRANCE):
		units.append_array(_queued_proxies(e))   # B-119: what the bunker is training appears on the floor with no lead
	ArtCatalog.prefetch_units(units)
	if _icons_seen.is_empty():   # the bunker card's own icons (drawn from the bunker art)
		var icons: Dictionary = ArtCatalog.manifest().get("icons", {})
		var rels: Array = []
		for id in icons:
			var rel = icons[id].get("file") if icons[id] is Dictionary else icons[id]
			if rel is String and String(rel).begins_with(UnderFloorView.ART):
				_queue_icon(String(id))
				rels.append(String(rel))
		ArtCatalog.prefetch_sheets(rels)   # B-108: their PNGs decode on the worker pool too; warm_step makes an icon once no decode is in flight
	for u in units:
		_queue_icon(String(u.get("def", "")))
		_queue_warm(u)
	return count


## B-119: a unit trained in the bunker appears on the viewed floor (386-450 ms freeze at "Trained: MB-12 Atlas": its sheets, never decoded
## because no unit of the def stood in a bunker yet, loaded on the main thread). The items in the entrance's production queue are stood in
## for by one proxy per unit def they spawn, so the sheets and the first hi-def frame are made ahead like those of a parked unit.
func _queued_proxies(e: Dictionary) -> Array:
	var out: Array = []
	for entry in e.get("queue", []):
		for def in Content.production(String(entry.get("item", ""))).get("spawns", []):
			out.append({"id": 0, "def": String(def), "owner": int(e.get("owner", player_fid)), "facing": 0.0})
	return out


## B-095: a parked unit's picture as the floor view asks for it (UnderFloorView.unit_pictures' proxy, standing still), made ahead on the surface
## by warm_step with ArtCatalog.warm_unit: the hi-def frame (on the build-ahead workers) or the team-tinted sheet frame the floor's first draw
## then takes from the same caches.
func _queue_warm(u: Dictionary) -> void:
	if not (match_view is Object and match_view.has_method("team_color")) or not ArtCatalog.manifest().get("vehicles", {}).has(String(u.get("def", ""))) \
			and not ArtCatalog.manifest().get("infantry", {}).has(String(u.get("def", ""))):
		return
	var col: Color = match_view.team_color(int(u.get("owner", player_fid)))
	var face := float(u.get("ufacing", u.get("facing", 0.0)))
	var key := "%s|%d|%s" % [String(u.def), ArtCatalog.facing_index(face), col.to_html()]
	if _warm_seen.has(key) or _warm_seen.size() >= 512:
		return
	_warm_seen[key] = true
	_warm.append([{"id": int(u.get("id", 0)), "def": String(u.def), "kind": "unit", "facing": face, "moving": false, "firing": 0, "boring": ""}, col])


## B-095: the icons are made ahead with ArtCatalog.icon itself (the texture the HUD then takes from its cache), one a frame.
func _queue_icon(id: String) -> void:
	if id != "" and not _icons_seen.has(id):
		_icons_seen[id] = true
		_icons.append(id)


func active() -> bool:
	return current_view == "bunker"


func entrance_id() -> int:
	return floor_view.entrance_id if active() else -1


func floor_index() -> int:
	return floor_view.floor_index


## The player's first bunker entrance with an excavated floor, or {}.
func find_entrance() -> Dictionary:
	var w: SimWorld = match_view.get("_world") if match_view != null else null
	if w == null:
		return {}
	for e in w.buildings_of(player_fid, Understrike11.ENTRANCE):
		if not e.get("understrike_floors", []).is_empty():
			return e
	return {}


## G13: the last bunker used, when it is still the player's and has floors; else {}. Always {} with G13 off.
func last_bunker_entrance() -> Dictionary:
	var w: SimWorld = match_view.get("_world") if match_view != null else null
	if w == null or not Network13.plays(w, player_fid) or _last_bunker < 0:
		return {}
	var e: Dictionary = w.entities.get(_last_bunker, {})
	if e.is_empty() or int(e.get("owner", -1)) != player_fid or e.get("understrike_floors", []).is_empty():
		return {}
	return e


## The bunker B opens: the last one used (G13), else the first (G12).
func target_entrance() -> Dictionary:
	var last := last_bunker_entrance()
	return last if not last.is_empty() else find_entrance()


func has_bunker() -> bool:
	return not find_entrance().is_empty()


## B / BUNKER button: open the bunker screen, or return to the surface when it is open.
func toggle() -> bool:
	if active():
		leave()
		return true
	var e := target_entrance()
	if e.is_empty():
		return false
	enter(int(e.id))
	return true


func enter(bunker_id: int, index: int = -1) -> void:
	var w: SimWorld = match_view.get("_world")
	var e: Dictionary = w.entities.get(bunker_id, {}) if w != null else {}
	if e.get("understrike_floors", []).is_empty():
		return
	if index < 0:
		index = int(_last_floor.get(bunker_id, 0))
	current_view = "bunker"
	_last_bunker = bunker_id
	match_view.set("bunker_active", true)
	match_view.visible = false
	if match_view.has_method("select_ids"):
		match_view.select_ids([])
	floor_view.open(match_view, player_fid, bunker_id, index)
	_sync_rect()
	_hud_call("set_bunker_mode", [true, self])
	view_changed.emit("bunker")


func leave() -> void:
	if not active():
		return
	_last_floor[floor_view.entrance_id] = floor_view.floor_index
	floor_view.close()
	current_view = "surface"
	match_view.set("bunker_active", false)
	match_view.visible = true
	_hud_call("set_bunker_mode", [false, self])
	view_changed.emit("surface")


func set_floor(index: int) -> void:
	if not active():
		return
	var n: int = floor_view.floors().size()
	floor_view.set_floor(clampi(index, 0, maxi(0, n - 1)))
	_last_floor[floor_view.entrance_id] = floor_view.floor_index
	_hud_call("bunker_refresh")


## Bunker alert / jump: open the bunker on the floor with this id.
func jump_to(bunker_id: int, floor_id: int) -> void:
	var w: SimWorld = match_view.get("_world")
	var floors: Array = w.entities.get(bunker_id, {}).get("understrike_floors", []) if w != null else []
	for i in floors.size():
		if int(floors[i].id) == floor_id:
			if active() and floor_view.entrance_id == bunker_id:
				set_floor(i)
			else:
				enter(bunker_id, i)
			return


func debug_enter(bunker_id: int) -> void:   # main.gd --debug-select=bunker_view
	enter(bunker_id, 0)


func _process(_delta: float) -> void:
	UnderFloorView.pump_art()
	ArtCatalog.hd_pump()   # B-108: lands finished sheet decodes and warm builds on the surface too (once a frame, within its budget, never waits)
	_pf_frame += 1   # B-119: also on the floor screen, where units are trained
	if _pf_frame >= PREFETCH_EVERY:
		_pf_frame = 0
		prefetch_bunkers()
	else:
		warm_step()
	if active():
		_sync_rect()
		if floor_view.entrance().is_empty():   # the entrance was destroyed while we were underground
			leave()


## B-108: the queued warm-ups and icons, within WARM_BUDGET_USEC a frame, never waiting for a decode (B-095's warm-up waited on the main thread
## for the sheet decode the prefetch had asked for a frame earlier: a 200-700 ms surface freeze). A unit whose sheets are still decoding goes to
## the back of the queue (warm_unit does nothing then); an icon is made only when no decode is in flight (its sheet may be one of them), one a
## frame. Returns the warm-ups and icons done.
func warm_step() -> int:
	var t0 := Time.get_ticks_usec()
	var done := 0
	for i in _warm.size():
		if Time.get_ticks_usec() - t0 >= WARM_BUDGET_USEC:
			break
		var q: Array = _warm.pop_front()
		if ArtCatalog.warm_unit(q[0], q[1], 0.0):
			done += 1
		else:
			_warm.append(q)
			warm_waits += 1
	if not _icons.is_empty() and not ArtCatalog.decoding() and Time.get_ticks_usec() - t0 < WARM_BUDGET_USEC:
		ArtCatalog.icon(String(_icons.pop_front()))
		done += 1
	return done


func _sync_rect() -> void:
	var hud = _hud()
	if hud != null and hud.has_method("content_rect"):
		floor_view.set_content_rect(hud.content_rect())
	else:
		var vp: Vector2 = get_viewport().get_visible_rect().size
		floor_view.set_content_rect(Rect2(0, 48, vp.x, vp.y - 48 - 270))


func _hud():
	var main := get_parent()
	return main.get("hud") if main != null else null


func _hud_call(method: String, args: Array = []) -> void:
	var hud = _hud()
	if hud != null and hud.has_method(method):
		hud.callv(method, args)
