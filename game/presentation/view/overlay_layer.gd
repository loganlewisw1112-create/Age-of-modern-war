extends Node2D
## World-space overlays (owner: agent D).
##   mode "under" (below entities): selection rings / footprint outlines.
##   mode "over"  (above fog): HP bars, construction progress, rally lines, marquee, build ghost.

const ViewUtil = preload("res://presentation/view/view_util.gd")
const Construction = preload("res://sim/systems/construction.gd")
const Foot13 = preload("res://sim/systems/foot13.gd")  # G13 slice 8: footprints that are not square
const FFV = preload("res://presentation/view/full_floor_view13.gd")   # B-333: a damaged carrier
const Settings = preload("res://presentation/menu/settings.gd")  # G5 (UI5b): health-bar setting

var mv
var mode := "over"
var _ring_tex: Dictionary = {}   # size bucket -> Texture2D or null


func setup(view) -> void:
	mv = view


func _ring(size_tiles: float):
	var key := int(round(size_tiles * 10.0))
	if not _ring_tex.has(key):
		var t: Texture2D = ArtCatalog.selection_ring(size_tiles)
		_ring_tex[key] = null if ViewUtil.is_placeholder(t) else t
	return _ring_tex[key]


func _draw() -> void:
	var t0 := Time.get_ticks_usec()
	_draw_body()
	preload("res://presentation/view/view_util.gd").prof_add("d_ov_" + mode, t0)


## Live sim without forcing a threaded-step join (mv.world getter joins; PERFDRAW71 seq 64).
func _live_world():
	if mv == null:
		return null
	return mv.get("_world")


func _draw_body() -> void:
	if _live_world() == null:
		return
	if mode == "under":
		_draw_g6_under()
		_draw_understrike_lifts()
		_draw_rings()
	else:
		_draw_g6_over()
		_draw_understrike_assaults()
		_draw_bars()
		_draw_rally()
		_draw_ghost()
		_draw_marquee()


func _draw_understrike_assaults() -> void:
	for assault in mv.snap.get("understrike_assaults", []):
		if int(assault.owner) != int(mv.player_fid) and not mv.cell_visible(assault.cell):
			continue
		var center := Vector2(assault.cell) + Vector2(0.5, 0.5)
		var pulse := 0.65 + 0.35 * sin(float(mv.snap.get("tick", 0)) * 0.2)
		var color := Color("#efb859") if assault.digging else Color("#fa7758")
		draw_arc(_w2s(center), 19.0, 0.0, TAU, 32, Color(color, pulse), 2.0, true)


const Statics14 = preload("res://presentation/view/statics14.gd")


## The view with half a screen around it: what lies outside is not drawn (the overlays are drawn again at least ten times a second).
func _wide_rect() -> Rect2:
	if not is_inside_tree():
		return Rect2(-1.0e7, -1.0e7, 2.0e7, 2.0e7)
	var inv: Transform2D = get_viewport().get_canvas_transform().affine_inverse()
	var r := Rect2(inv * Vector2.ZERO, Vector2.ZERO).expand(inv * get_viewport_rect().size)
	return r.grow_individual(r.size.x * 0.5 + 200.0, r.size.y * 0.5 + 200.0, r.size.x * 0.5 + 200.0, r.size.y * 0.5 + 200.0)


func _draw_understrike_lifts() -> void:
	for exit in mv.snap.get("understrike_exits", []):
		if int(exit.owner) == int(mv.player_fid) or mv.cell_visible(exit.cell):
			var center := Vector2(exit.cell) + Vector2(0.5, 0.5)
			if exit.get("boring", false):
				draw_arc(_w2s(center), 13.0, 0.0, TAU, 24, Color("#efb859"), 2.0, true)
				if exit.has("def"):
					_draw_breakthrough(exit, center)
				continue
			_bunker_quad(center, Rect2(-0.55, -0.55, 1.1, 1.1), Color("#777561"))
			_bunker_quad(center, Rect2(-0.37, -0.37, 0.74, 0.74), Color("#242c28"))
			draw_circle(_w2s(center), 2.8, Color("#efb859") if exit.get("clearing", false) else Color("#a1cc91"))
	var activity := {}
	for shaft in mv.snap.get("understrike_shafts", []):
		activity[shaft.id] = shaft
	var vr := _wide_rect()
	for bid in Statics14.ids(mv.snap, "bunker", func(_k, d): return d == SimWorld.Understrike11.ENTRANCE):
		var entrance: Dictionary = mv.snap.statics[bid]
		if entrance.def != SimWorld.Understrike11.ENTRANCE or not mv.entity_visible(entrance) or not vr.has_point(ViewUtil.iso(entrance.pos)):
			continue
		var center: Vector2 = entrance.pos
		var progress := clampf(float(entrance.get("progress", 1.0)), 0, 1)
		var shaft: Dictionary = activity.get(entrance.id, {})
		_bunker_quad(center, Rect2(-1.46, -1.46, 2.92, 2.92), Color("#333b35"))
		_bunker_quad(center, Rect2(-1.32, -1.32, 2.64, 2.64), Color("#7a8275"))
		_bunker_quad(center, Rect2(-1.18, -1.18, 2.36, 2.36), Color("#62695e"))
		_bunker_quad(center, Rect2(-0.73, -1.08, 1.46, 2.48), Color("#353e39"))
		for y in [-1.05, 1.04]:
			for lane in range(7):
				_bunker_quad(center, Rect2(-0.69 + lane * 0.21, y, 0.12, 0.13), Color("#c5a65a"))
		_bunker_quad(center, Rect2(-0.72, -0.87, 1.44, 1.74), Color("#131a1a"))
		for x in [-1.1, 0.88]:
			_bunker_brace(center, x, progress)
		if not bool(entrance.get("built", true)):
			_bunker_quad(center, Rect2(-0.65, -0.79, 1.3 * progress, 1.58), Color("#657065"))
			for n in range(5):
				var spark := fposmod(float(mv.snap.get("tick", 0)) * 0.14 + n * 0.31, 1.0)
				var point := _w2s(center + Vector2(-0.65 + progress * 1.3, -0.68 + n * 0.34))
				draw_circle(point + Vector2(spark * 7.0, -spark * 11.0), 1.4, Color(1, 0.69, 0.27, 1 - spark))
			continue
		var travel := float(shaft.get("travel", -1))
		var sub_tick := float(mv.get("_alpha")) if bool(shaft.get("powered", false)) and not mv.paused else 1.0
		if travel >= 0.0:
			var previous_offset := (1.0 - sub_tick) / float(shaft.get("travel_ticks", SimWorld.Understrike11.TRAVEL_TICKS))
			travel = smoothstep(0.0, 1.0, clampf(travel + (previous_offset if shaft.up else -previous_offset), 0, 1))
		if String(shaft.get("phase", "")) in ["boarding", "roll_in", "travelling", "roll_out"]:
			var platform_depth := maxf(0.0, travel)
			var sinking := platform_depth * 42.0
			_bunker_quad(center, Rect2(-0.65, -0.78, 1.30, 1.56), Color("#46534d").darkened(platform_depth * 0.6), -sinking)
			for lane in [-0.46, 0.39]:
				_bunker_quad(center, Rect2(lane, -0.72, 0.07, 1.44), Color("#a29660").darkened(platform_depth * 0.64), -sinking + 0.5)
		_draw_lift_vehicles(entrance, shaft, center, travel, sub_tick)
		var opening := float(shaft.get("opening", 0.0))
		if shaft.get("phase") in ["opening", "closing"]:
			var previous_offset := (1.0 - sub_tick) / SimWorld.Understrike11.HATCH_TICKS
			opening += previous_offset if shaft.phase == "closing" else -previous_offset
		var slide := smoothstep(0.0, 1.0, clampf(opening, 0, 1)) * 0.68
		for offset in [-0.69 - slide, 0.02 + slide]:
			_bunker_quad(center, Rect2(offset, -0.84, 0.67, 1.68), Color("#545e52"), 2.0)
			for y in [-0.65, -0.24, 0.17, 0.58]:
				_bunker_quad(center, Rect2(offset + 0.06, y, 0.55, 0.055), Color("#2f3a34"), 3.0)
		var lamp := Color("#95b276") if shaft.is_empty() else Color("#efb859")
		for x in [-0.96, 0.99]:
			draw_circle(_w2s(center + Vector2(x, 0.88)) - Vector2(0, 6), 2.6, lamp)


## The body picture of a vehicle on the lift; a damaged freight carrier with its damage (B-333).
static func _lift_sprite(vehicle: Dictionary, proxy: Dictionary, color: Color, t: float) -> Dictionary:
	return FFV.hurt_sprite(ArtCatalog.entity_sprite(proxy, color, t), proxy, vehicle, color, t)


func _draw_lift_vehicles(entrance: Dictionary, shaft: Dictionary, center: Vector2, travel: float, sub_tick: float) -> void:
	var phase := String(shaft.get("phase", ""))
	if phase not in ["boarding", "roll_in", "travelling", "roll_out"]:
		return
	var vehicles: Array = shaft.get("vehicles", [])
	var color := Color("#7ca5b4")
	for index in vehicles.size():
		var vehicle: Dictionary = vehicles[index]
		var silhouette := center + Vector2(-0.34 + index * 0.68, 0)
		var apron: Vector2 = vehicle.apron
		var progress := 1.0 - (float(shaft.ticks) + 1.0 - sub_tick) / SimWorld.Understrike11.TRANSFER_TICKS
		progress = smoothstep(0.0, 1.0, clampf(progress, 0, 1))
		var position_on_map := silhouette
		if phase == "roll_in":
			position_on_map = apron.lerp(silhouette, progress)
		elif phase == "roll_out":
			position_on_map = silhouette.lerp(apron, progress)
		elif phase == "boarding":
			position_on_map = apron
		var direction := apron - silhouette if bool(shaft.up) else silhouette - apron
		var proxy := {"id": vehicle.id, "def": vehicle.def, "kind": "unit", "facing": direction.angle(),
			"moving": phase in ["roll_in", "roll_out"], "kits13": vehicle.get("kits13", "")}
		var sprite := _lift_sprite(vehicle, proxy, color, float(mv.get("_anim_time")))
		var tex: Texture2D = sprite.texture
		var depth := maxf(0, travel)
		var shrink := 1.0 - depth * 0.24
		var anchor := _w2s(position_on_map) + Vector2(0, depth * 42.0)
		var offset: Vector2 = sprite.offset
		var shade := Color.WHITE.darkened(depth * 0.64)
		shade.a = 1.0 - smoothstep(0.45, 0.94, depth)
		draw_texture_rect(tex, Rect2(anchor + offset * shrink, tex.get_size() * shrink), false, shade)
		_spin12_region(sprite, Rect2(anchor + offset * shrink, tex.get_size() * shrink), Rect2(Vector2.ZERO, tex.get_size()), shade)
		if sprite.has("kit"):   # G13 slice 7: its packages
			draw_texture_rect(sprite.kit.texture, Rect2(anchor + (sprite.kit.offset as Vector2) * shrink, sprite.kit.texture.get_size() * shrink), false, shade)
		if FFV.hurt_level(vehicle) == 2:
			FFV.draw_fires(self, FFV.hurt_fires(vehicle, "", ArtCatalog.facing_index(float(proxy.facing)), float(mv.get("_anim_time"))), anchor + offset * shrink, tex.get_size() * shrink, shade)


## G12 MOTION12 (spin hook): the spin layer ArtCatalog.entity_sprite attached ("spin": cutter head / rotor), drawn over
## the body into the same destination rect from the same source region (same cell size and pivot as the body). The
## breakthrough proxy carries "boring", so the cutter turns at its work speed as it climbs out. Draw-only.
func _spin12_region(sprite: Dictionary, dst: Rect2, src: Rect2, mod: Color) -> void:
	var s12 = sprite.get("spin")
	if not (s12 is Dictionary):
		return
	var st: Texture2D = s12.get("texture")
	if st != null:
		draw_texture_rect_region(st, dst, src, mod)


## G12 BOR-06: the machine cutting a surface exit, seen from above ground. While it is still deep the ground heaves
## into a spoil mound and throws dust. Over the last third of the bore a hole opens in the mound and the machine
## climbs out of it nose first, toward the camera, cutter turning; its tail stays down the hole until the exit opens.
func _draw_breakthrough(exit: Dictionary, center: Vector2) -> void:
	var done := clampf(float(exit.get("done", 0.0)), 0.0, 1.0)
	var at := _w2s(center)
	var t := float(mv.get("_anim_time"))
	var rise := smoothstep(0.66, 1.0, done)
	var rx := 16.0 + 22.0 * smoothstep(0.0, 0.7, done)
	var shake := Vector2(sin(t * 31.0), cos(t * 27.0)) * (0.6 + 0.8 * done)
	draw_colored_polygon(_oval(at + shake, rx, rx * 0.52, 0.0), Color("#4a3c2b"))
	draw_colored_polygon(_oval(at + shake + Vector2(0, -1.5), rx * 0.84, rx * 0.42, 1.7), Color("#6a563c"))
	for i in 9:   # clods on the mound
		var a := TAU * i / 9.0 + 0.4
		draw_circle(at + shake + Vector2(cos(a) * rx * 0.66, sin(a) * rx * 0.33 - 1.0), 2.0 + (i % 3), Color("#7d6747") if i % 2 == 0 else Color("#3d3124"))
	if rise > 0.0:
		draw_colored_polygon(_oval(at + Vector2(0, -2.0), rx * 0.56 * (0.5 + 0.5 * rise), rx * 0.27 * (0.5 + 0.5 * rise), 0.0), Color("#120f0c"))
		var color: Color = mv.team_color(int(exit.owner)) if mv.has_method("team_color") else Color(0.5, 0.7, 0.9)
		var proxy := {"id": int(exit.get("id", 0)), "def": String(exit.def), "kind": "unit", "facing": PI * 0.25, "boring": "up", "kits13": exit.get("kits13", "")}
		var sprite := ArtCatalog.entity_sprite(proxy, color, t)
		var tex: Texture2D = sprite.get("texture")
		if tex != null:
			var size := tex.get_size()
			var out := floorf(size.y * (0.22 + 0.5 * rise))   # rows of the sprite that are above ground: the nose end
			var offset: Vector2 = sprite.get("offset", Vector2.ZERO)
			draw_texture_rect_region(tex, Rect2(at.x + offset.x, at.y - 4.0, size.x, out), Rect2(0, size.y - out, size.x, out))
			_spin12_region(sprite, Rect2(at.x + offset.x, at.y - 4.0, size.x, out), Rect2(0, size.y - out, size.x, out), Color.WHITE)
			if sprite.has("kit"):   # G13 slice 7: the same rows of its branch
				draw_texture_rect_region(sprite.kit.texture, Rect2(at.x + offset.x, at.y - 4.0, size.x, out),
					Rect2(Vector2(0, size.y - out) + offset - (sprite.kit.offset as Vector2), Vector2(size.x, out)))
			# the hull fades into the dark of the hole where it is cut off
			for k in 4:
				draw_rect(Rect2(at.x - rx * 0.3, at.y - 4.0 + k * 2.0, rx * 0.6, 2.0), Color(0.07, 0.06, 0.05, 0.6 - 0.15 * k))
	for i in 6:   # dust thrown up off the mound
		var puff := fposmod(t * 0.9 + i * 0.19, 1.0)
		draw_circle(at + Vector2(sin(i * 2.1) * rx * 0.7, -4.0 - puff * (10.0 + 16.0 * done)), 2.0 + 4.0 * puff, Color(0.72, 0.64, 0.5, 0.5 * (1.0 - puff)))


func _oval(at: Vector2, rx: float, ry: float, phase: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 18:
		var a := TAU * i / 18.0
		var wob := 1.0 + 0.09 * sin(a * 3.0 + phase)
		pts.append(at + Vector2(cos(a) * rx * wob, sin(a) * ry * wob))
	return pts


func _bunker_brace(center: Vector2, x: float, progress: float) -> void:
	var roof := Rect2(x, -1.13, 0.24, 2.26)
	var rise := progress * 9.0
	_bunker_quad(center, roof, Color("#434c43"))
	_bunker_quad(center, roof, Color("#899083"), rise)
	draw_line(_w2s(center + roof.position), _w2s(center + roof.position) - Vector2(0, rise), Color("#404941"), 2.0)


func _bunker_quad(center: Vector2, rect: Rect2, color: Color, rise: float = 0.0) -> void:
	var vertices := PackedVector2Array()
	for offset in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]:
		vertices.append(_w2s(center + offset) - Vector2(0, rise))
	draw_primitive(vertices, PackedColorArray([color]), PackedVector2Array())   # not draw_colored_polygon: that one reports an error for marks thinner than it can cut into triangles


# ---------------------------------------------------------------- G6 (VIEW6) overlays
# Read from mv.snap only (thread rule) + immutable content. Under the entities: own minefield
# boundaries, radar / sonar ranges (radar buildings always faint, selected radars / sonar ships bright),
# own company cohesion rings, jamming fields. Over them: garrison pips (own / allied), AI-command badges.
const G6Vis = preload("res://presentation/art/g6_vis.gd")
const ISO_R := 45.254834  # screen half-width (px) of a 1-tile world radius (32 * sqrt 2)
const C_MINES := Color(1.0, 0.72, 0.25)
const C_RADAR := Color(0.4, 0.95, 0.9)
const C_SONAR := Color(0.35, 0.75, 1.0)
const C_COH := Color(0.65, 1.0, 0.55)
const C_JAM := Color(0.75, 0.55, 1.0)
var g6_drawn: Dictionary = {}  # last frame's counts (probe / tests)
var _jam_r: Dictionary = {}    # def -> jammer radius (tiles, 0 = none)


func _jam_radius(def_id: String) -> float:
	var v = _jam_r.get(def_id)
	if v == null:
		var d: Dictionary = Content.building(def_id)
		if d.is_empty():
			d = Content.unit(def_id)
		var j = d.get("jammer", d.get("jam"))
		v = float(j.get("radius", 0.0)) if j is Dictionary else 0.0
		_jam_r[def_id] = v
	return v


## G6 (VIEW6, CR 822): height-map dict of the drawn terrain ({} = flat).
func _hm() -> Dictionary:
	var tl = mv.get("terrain_layer") if mv != null else null
	return tl.height_map() if tl != null and tl.has_method("height_map") else {}


## Ground lift (px) at world p: exactly the terrain mesh (ramps slope), ViewUtil.ground_lift. sn unused (kept
## for the callers' signature).
func _lift(p: Vector2, _sn: Dictionary) -> float:
	return ViewUtil.ground_lift(_hm(), p)


## World -> canvas on the drawn (raised) ground: ViewUtil.world_to_screen_h (flat maps: the old iso spot).
func _w2s(p: Vector2) -> Vector2:
	return ViewUtil.world_to_screen_h(_hm(), p)


func _iso_circle(c: Vector2, r_tiles: float, col: Color, width: float, dashed := false) -> void:
	draw_set_transform(c, 0.0, Vector2(1.0, 0.5))
	var r := r_tiles * ISO_R
	if dashed:
		var n := clampi(int(r / 9.0), 12, 96)
		for i in n:
			if i % 2 == 0:
				draw_arc(Vector2.ZERO, r, TAU * i / n, TAU * (i + 1) / n, 3, col, width)
	else:
		draw_arc(Vector2.ZERO, r, 0, TAU, clampi(int(r / 6.0), 16, 96), col, width)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_g6_under() -> void:
	var sn: Dictionary = mv.snap
	if sn.is_empty():
		return
	var pf: int = mv.player_fid
	var allies: Array = mv._ally_fids
	var cnt := {"minefields": 0, "radar": 0, "sonar": 0, "cohesion": 0, "jam": 0}
	g6_drawn = cnt
	var tm := float(Time.get_ticks_msec()) * 0.001
	for f in G6Vis.minefields_for(sn, pf, allies):
		var r: Array = f.rect
		if r.size() < 4:
			continue
		var o := Vector2(float(r[0]), float(r[1]))
		var s := Vector2(float(r[2]) - float(r[0]) + 1.0, float(r[3]) - float(r[1]) + 1.0)
		var pts := PackedVector2Array([_w2s(o), _w2s(o + Vector2(s.x, 0)),
			_w2s(o + s), _w2s(o + Vector2(0, s.y)), _w2s(o)])
		var col := C_MINES if bool(f.get("done", false)) else Color(C_MINES, 0.55)
		for i in 4:
			draw_dashed_line(pts[i], pts[i + 1], col, 1.5, 6.0)
		cnt.minefields += 1
		# CR 843: ART-G6b mine_marker flag at the field centre (blinks; half-alpha while still being laid)
		var mk := ArtCatalog.fx_g6("mine_marker", int(tm * 1.5))
		if not mk.is_empty():
			var mc := _w2s(o + s * 0.5)
			draw_texture(mk.texture, mc + (mk.offset as Vector2), Color(1, 1, 1, 1.0 if bool(f.get("done", false)) else 0.6))
			cnt["markers"] = int(cnt.get("markers", 0)) + 1
	var sel := {}
	for id in mv.selection:
		sel[int(id)] = true
	var statics: Dictionary = sn.get("statics", {})
	for id in Statics14.ids(sn, "rings", func(k, d): return k == "building" and (G6Vis.radar_radius(d) > 0.0 or _jam_radius(d) > 0.0)):
		var st: Dictionary = statics[id]
		if st.kind != "building":
			continue
		var own := int(st.owner) == pf or allies.has(int(st.owner))
		var rr := G6Vis.radar_radius(String(st.def))
		if rr <= 0.0 and _jam_radius(String(st.def)) <= 0.0:   # SWN9: no ring for this def -> no screen position needed
			continue
		var c: Vector2 = mv.world_to_screen(st.pos) - Vector2(0, _lift(st.pos, sn))
		if rr > 0.0 and own and bool(st.get("built", true)):
			_iso_circle(c, rr, Color(C_RADAR, 0.55 if sel.has(int(id)) else 0.16), 1.5 if sel.has(int(id)) else 1.0, not sel.has(int(id)))
			cnt.radar += 1
		var jr := _jam_radius(String(st.def))
		if jr > 0.0 and bool(st.get("built", true)) and (own or mv.entity_visible(st)):
			_iso_circle(c, jr * (0.97 + 0.03 * sin(tm * 3.0)), Color(C_JAM, 0.28), 1.0, true)
			cnt.jam += 1
	var g6u: Dictionary = sn.get("g6u", {})
	var ids: PackedInt32Array = sn.get("ids", PackedInt32Array())
	for id in sel:
		var k := ids.find(int(id))
		if k < 0:
			continue
		var p: Vector2 = (sn.pos as PackedVector2Array)[k]
		var c2: Vector2 = mv.world_to_screen(p) - Vector2(0, _lift(p, sn))
		var dn: String = (sn.defs as PackedStringArray)[(sn.def as PackedInt32Array)[k]]
		var ent = g6u.get(int(id))
		if ent != null and float(ent.get("sonar", 0.0)) > 0.0:
			_iso_circle(c2, float(ent.sonar), Color(C_SONAR, 0.5), 1.5, true)
			cnt.sonar += 1
		var ur := G6Vis.radar_radius(dn)
		if ur > 0.0:
			_iso_circle(c2, ur, Color(C_RADAR, 0.5), 1.5)
			cnt.radar += 1
		var uj := _jam_radius(dn)
		if uj > 0.0:
			_iso_circle(c2, uj, Color(C_JAM, 0.4), 1.0, true)
			cnt.jam += 1
	for ring in G6Vis.cohesion_rings(sn, pf):
		var cp: Vector2 = ring[0]
		_iso_circle(mv.world_to_screen(cp) - Vector2(0, _lift(cp, sn)), float(ring[1]), Color(C_COH, 0.22), 1.0, true)
		cnt.cohesion += 1


func _draw_g6_over() -> void:
	var sn: Dictionary = mv.snap
	if sn.is_empty():
		return
	var pf: int = mv.player_fid
	var allies: Array = mv._ally_fids
	var statics: Dictionary = sn.get("statics", {})
	var pips := 0
	for bid in sn.get("garrison", {}):
		var st = statics.get(bid)
		if st == null or not (int(st.owner) == pf or allies.has(int(st.owner))):
			continue
		var g: Array = G6Vis.garrison_pips(sn, int(bid))
		var n := int(g[1])
		if n <= 0:
			continue
		var top: Vector2 = mv.world_to_screen(st.pos) - Vector2(0, _lift(st.pos, sn) + 22.0 + 10.0 * float(st.get("size", 1)))
		var x0 := top.x - float(n) * 3.5
		# CR 843: ART-G6b garrison_pip sheet (frame 0 empty slot, 1 filled in the owner's team colour)
		var tcol: Color = mv.team_color(int(st.owner)) if mv.has_method("team_color") else Color(0.55, 1.0, 0.5)
		var pe := ArtCatalog.fx_g6("garrison_pip", 0)
		var pfull := ArtCatalog.fx_g6("garrison_pip", 1, tcol)
		if n > PIP_MAX:
			# G7 ORCH (POLISH7-2 need 4393): a big garrison (the 120-slot Sentinel barracks) drew one 9 px pip per slot, a
			# ~1080 px row across the compound. Over PIP_MAX slots: one filled pip + "held/slots" count badge instead.
			var label := "%d/%d" % [int(g[0]), n]
			var fnt := ThemeDB.fallback_font
			var tw := fnt.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
			var bx := top.x - (tw + 14.0) * 0.5
			draw_rect(Rect2(Vector2(bx - 2.0, top.y - 1.0), Vector2(tw + 18.0, 13.0)), Color(0.02, 0.04, 0.03, 0.78))
			if not pfull.is_empty():
				draw_texture(pfull.texture, Vector2(bx, top.y + 4.0) + (pfull.offset as Vector2))
			else:
				draw_rect(Rect2(Vector2(bx, top.y + 2.0), Vector2(7, 7)), tcol)
			draw_string(fnt, Vector2(bx + 11.0, top.y + 10.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.85, 0.95, 0.85))
			pips += 1
			continue
		for i in n:
			var spr: Dictionary = pfull if i < int(g[0]) else pe
			if not spr.is_empty():
				draw_texture(spr.texture, Vector2(top.x - float(n - 1) * 4.5 + i * 9.0, top.y + 4.0) + (spr.offset as Vector2))
				pips += 1
				continue
			var r := Rect2(Vector2(x0 + i * 7.0, top.y), Vector2(5, 5))
			if i < int(g[0]):
				draw_rect(r, Color(0.55, 1.0, 0.5))
			draw_rect(r, Color(0.05, 0.08, 0.05, 0.9), false, 1.0)
			pips += 1
	g6_drawn["garrison_pips"] = pips
	var badges := 0
	var cmd := G6Vis.ai_commanded(sn, pf)
	if not cmd.is_empty():
		var ids: PackedInt32Array = sn.get("ids", PackedInt32Array())
		for uid in cmd:
			var k := ids.find(int(uid))
			if k < 0:
				continue
			var p: Vector2 = (sn.pos as PackedVector2Array)[k]
			var c: Vector2 = mv.world_to_screen(p) - Vector2(0, _lift(p, sn) + 34.0)
			var chev := PackedVector2Array([c + Vector2(-6, -3), c + Vector2(0, 2), c + Vector2(6, -3), c + Vector2(6, 1), c + Vector2(0, 6), c + Vector2(-6, 1)])
			draw_colored_polygon(chev, Color(0.95, 0.8, 0.3))
			draw_polyline(chev + PackedVector2Array([chev[0]]), Color(0.1, 0.08, 0.02), 1.0)
			badges += 1
	g6_drawn["ai_badges"] = badges


func _rel_color(owner: int) -> Color:
	if owner == mv.player_fid:
		return Color(0.45, 1.0, 0.45)
	if owner == -1:
		return Color(1.0, 0.9, 0.4)
	return Color(1.0, 0.35, 0.3)


func _diamond(o: Vector2, s: float) -> PackedVector2Array:
	# footprint diamond for cells [o, o+s)
	return PackedVector2Array([
		_w2s(o), _w2s(o + Vector2(s, 0)),
		_w2s(o + Vector2(s, s)), _w2s(o + Vector2(0, s))])


## G13 slice 8: the same for w x h cells.
func _diamond_wh(o: Vector2, wh: Vector2) -> PackedVector2Array:
	return PackedVector2Array([_w2s(o), _w2s(o + Vector2(wh.x, 0)), _w2s(o + wh), _w2s(o + Vector2(0, wh.y))])


const Ring13 = preload("res://presentation/view/ring13.gd")   # G13 slice 7
const _MotionW = preload("res://presentation/view/motion.gd")   # G7 WALL7
const PIP_MAX := 16   # G7: garrisons with more slots show a count badge instead of one pip per slot


func _draw_rings() -> void:
	var w = _live_world()
	if w == null:
		return
	for id in mv.selection:
		var e = w.entities.get(id)
		if e == null or not mv.entity_visible(e):
			continue
		var col := _rel_color(int(e.owner))
		if e.kind == "building":
			var g13 := 0.15 if e.has(Foot13.KEY) else 0.0   # G13 slice 8: their slabs fill the footprint and would hide the ring
			var pts := _diamond_wh(Vector2(e.cell) - Vector2.ONE * g13, Vector2(Foot13.of(e)) + Vector2.ONE * g13 * 2.0)
			pts.append(pts[0])
			draw_polyline(pts, col, 2.0)
			continue
		var rp: Vector2 = mv.render_pos(e)
		var el = mv.get("entity_layer")
		if e.kind == "resource" and el != null:
			rp = el.piles.at(e)   # G13 slice 7: where the pile is drawn
		var c: Vector2 = _w2s(rp)
		if el != null and e.kind == "unit" and not (el._ww_cells as Dictionary).is_empty():   # G7 WALL7 CR 3428: ring on the wall top
			var ww = el._ww_cells.get(Vector2i(floori(rp.x), floori(rp.y)))
			if ww != null:
				c += _MotionW.wall_top_offset(ww, rp)
		# vtol12br: an aircraft's ring is a ground ring at its ground point (with its shadow); it does not take the
		# flight lift, so it does not take the drop / hoist hover's extra height either (only the bar does, _bar_pos12)
		var r := 0.5
		if e.kind == "unit":
			r = Ring13.radius(String(e.get("art_def", e.def)), float(Content.unit(e.def).get("radius", 0.3)) + 0.25)   # G13 slice 7: round the picture
		var tex = _ring(r * 2.0)
		if tex != null:
			draw_texture(tex, c - tex.get_size() * 0.5, col)
		else:
			draw_set_transform(c, 0.0, Vector2(1.0, 0.5))
			draw_arc(Vector2.ZERO, r * 32.0, 0, TAU, 28, col, 2.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _bar(center_top: Vector2, width: float, frac: float, col: Color) -> void:
	var r := Rect2(center_top - Vector2(width * 0.5, 0), Vector2(width, 4))
	draw_rect(r.grow(1), Color(0, 0, 0, 0.8))
	draw_rect(Rect2(r.position, Vector2(width * clampf(frac, 0.0, 1.0), 4)), col)


func _hp_color(f: float) -> Color:
	if f > 0.6:
		return Color(0.35, 0.9, 0.35)
	if f > 0.3:
		return Color(0.95, 0.8, 0.25)
	return Color(0.95, 0.3, 0.25)


func _draw_bars() -> void:
	var pf: int = mv.player_fid
	# G3b (R4): only bars inside the camera view are considered
	var inv: Transform2D = get_viewport().get_canvas_transform().affine_inverse()
	var vr := Rect2(inv * Vector2.ZERO, Vector2.ZERO).expand(inv * get_viewport_rect().size).grow(120.0)
	# G3b (R4-2): iterate the entity layer's per-frame visible lists (on screen + fog rules
	# applied) and a selection set, instead of every entity x selection.has() each frame.
	var el = mv.entity_layer
	if el == null:
		return
	var selset := {}
	for sid in mv.selection:
		selset[int(sid)] = true
	var us: Array = el.vis_units
	var sps: PackedVector2Array = el.vis_sp
	var far: bool = el.lod >= 2   # far LOD: unit HP bars only for the selection
	var hb_mode := Settings.health_bars()   # G5 (UI5b): always | damaged (default, as before) | selected | off
	if far:
		us = []
		sps = PackedVector2Array()
		var wfar = _live_world()
		for sid in selset:
			var se = wfar.entities.get(sid) if wfar != null else null
			if se != null and se.kind == "unit" and mv.entity_visible(se):
				us.append(se)
				sps.append(_w2s(se.pos))
	for i in us.size():
		var e: Dictionary = us[i]
		var hp: float = e.hp
		var mhp: float = e.max_hp
		var sel_u: bool = selset.has(int(e.id))
		var show_u: bool = sel_u or (not far and (hb_mode == "always" or (hb_mode == "damaged" and hp < mhp - 0.01)))
		if hb_mode == "off" or (hb_mode == "selected" and not sel_u) or not show_u:
			continue
		var sp: Vector2 = sps[i]
		if not vr.has_point(sp):
			continue
		var frac := hp / maxf(1.0, mhp)
		var r := _radius(String(e.def))
		_bar(_bar_pos12(el, int(e.id), sp, r), 22.0 + r * 12.0, frac, _hp_color(frac))
	for b in el.vis_bld:
		var e: Dictionary = b
		var gp: Vector2 = e.pos
		if not vr.has_point(Vector2((gp.x - gp.y) * 32.0, (gp.x + gp.y) * 16.0)):
			continue
		var sel: bool = selset.has(int(e.id))
		var damaged: bool = float(e.hp) < float(e.max_hp) - 0.01
		var building_unfinished: bool = not bool(e.get("built", true))
		var show_hp: bool = hb_mode == "always" or (hb_mode == "damaged" and (sel or damaged)) or (hb_mode == "selected" and sel)
		if not (show_hp or building_unfinished or sel):
			continue
		var frac := float(e.hp) / maxf(1.0, float(e.max_hp))
		var s := int(e.size)
		var top: Vector2 = _w2s(e.pos) + Vector2(0, -s * 16 - 34)
		if show_hp:
			_bar(top, 18.0 * s + 14.0, frac, _hp_color(frac))
		if building_unfinished and int(e.owner) == pf:
			_bar(top + Vector2(0, 7), 18.0 * s + 14.0, float(e.get("progress", 0.0)), Color(1.0, 0.7, 0.2))
		# production progress of the head queue item for selected own buildings
		if sel and int(e.owner) == pf and not (e.get("queue", []) as Array).is_empty():
			var q: Dictionary = e.queue[0]
			_bar(top + Vector2(0, 7), 18.0 * s + 14.0, float(q.get("progress", 0.0)), Color(0.4, 0.75, 1.0))


var _rad: Dictionary = {}


## vtol12br: a unit's health-bar centre from its ground screen point `sp`. A craft drawn above its normal flight
## height (EntityLayer.air_dy12: the drop / hoist hover, px, minus is up) has its bar moved up by the same amount, so
## the bar keeps its place over the craft and the higher hull does not cover it.
static func _bar_pos12(el, id: int, sp: Vector2, r: float) -> Vector2:
	var dy := 0.0
	if el != null and el.get("air_dy12") is Dictionary:
		dy = float((el.air_dy12 as Dictionary).get(id, 0.0))
	return sp + Vector2(0.0, -26.0 - r * 18.0 + dy)


func _radius(def_id: String) -> float:
	var r = _rad.get(def_id)
	if r == null:
		r = float(Content.unit(def_id).get("radius", 0.3))
		_rad[def_id] = r
	return r


func _draw_rally() -> void:
	var w = _live_world()
	if w == null:
		return
	for id in mv.selection:
		var b = w.entities.get(id)
		if b == null or b.kind != "building" or int(b.owner) != mv.player_fid:
			continue
		if (Content.building(b.def).get("produces", []) as Array).is_empty():
			continue
		var a: Vector2 = _w2s(b.pos)
		var r: Vector2 = _w2s(b.get("rally", b.pos))
		var segs := int(a.distance_to(r) / 10.0)
		for i in segs:
			if i % 2 == 0:
				draw_line(a.lerp(r, float(i) / segs), a.lerp(r, float(i + 1) / segs), Color(0.4, 0.8, 1.0, 0.9), 2.0)
		draw_line(r, r + Vector2(0, -18), Color(0.85, 0.85, 0.85), 2.0)
		draw_colored_polygon(PackedVector2Array([r + Vector2(0, -18), r + Vector2(11, -14), r + Vector2(0, -10)]), Color(0.4, 0.8, 1.0))


func _draw_ghost() -> void:
	var def: String = mv.placing_def
	if def == "":
		return
	var d := Content.building(def)
	var wh := Foot13.of_def(d)
	var p: Vector2 = mv.mouse_world()
	var o: Vector2i = mv.placement_origin(def, p)
	var w = _live_world()
	var err: String = "" if w == null else Construction.placement_error(w, mv.player_fid, def, o)
	var ok := err == ""
	var fill := Color(0.2, 0.9, 0.3, 0.35) if ok else Color(0.95, 0.2, 0.15, 0.35)
	var line := Color(0.4, 1.0, 0.5, 0.95) if ok else Color(1.0, 0.35, 0.3, 0.95)
	for dy in wh.y:
		for dx in wh.x:
			var c := o + Vector2i(dx, dy)
			var cell_ok: bool = ok or (w != null and w.in_bounds(c) and Terrain.buildable(w.terrain_at(c)))
			var cf := fill if cell_ok else Color(0.95, 0.2, 0.15, 0.5)
			var pts := _diamond(Vector2(c), 1.0)
			draw_colored_polygon(pts, cf)
	for q in Content.rects(def, o, wh.x).slice(1):   # G14: a building's extra blocks
		var bo := _diamond(Vector2(q[0]), float(q[1]))
		draw_colored_polygon(bo, fill)
		bo.append(bo[0])
		draw_polyline(bo, line, 1.0)
	var outline := _diamond_wh(Vector2(o), Vector2(wh))
	outline.append(outline[0])
	draw_polyline(outline, line, 2.0)
	# tooltip: name, cost, reason (constant on-screen size regardless of zoom)
	var cost: Dictionary = d.get("cost", {})
	var parts := []
	if int(cost.get("credits", 0)) > 0: parts.append("%d cr" % int(cost.credits))
	if int(cost.get("salvage", 0)) > 0: parts.append("%d salvage" % int(cost.salvage))
	if int(cost.get("ore", 0)) > 0: parts.append("%d ore" % int(cost.ore))
	var lines := ["%s  %s" % [String(d.get("name", def)), "  ".join(parts)]]
	if not ok:
		lines.append(err)
	var anchor: Vector2 = _w2s(Vector2(o) + Vector2(wh) * 0.5) + Vector2(0, (wh.x + wh.y) * 8 + 12)
	var z: float = mv.camera.zoom.x
	draw_set_transform(anchor, 0.0, Vector2.ONE / z)
	var font := ThemeDB.fallback_font
	var y := 0.0
	for i in lines.size():
		var txt: String = lines[i]
		var fs := 15
		var tw := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_rect(Rect2(Vector2(-tw * 0.5 - 6, y - 2), Vector2(tw + 12, fs + 7)), Color(0.05, 0.06, 0.05, 0.82))
		var col := Color(0.92, 0.9, 0.8) if i == 0 else Color(1.0, 0.45, 0.4)
		draw_string(font, Vector2(-tw * 0.5, y + fs), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
		y += fs + 9
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_marquee() -> void:
	var r = mv.marquee_rect()
	if r == null:
		return
	var inv: Transform2D = get_viewport().get_canvas_transform().affine_inverse()
	var a: Vector2 = inv * (r as Rect2).position
	var b: Vector2 = inv * (r as Rect2).end
	var rr := Rect2(a, b - a)
	draw_rect(rr, Color(0.4, 1.0, 0.45, 0.12))
	draw_rect(rr, Color(0.5, 1.0, 0.55, 0.9), false, 1.5 / mv.camera.zoom.x)
