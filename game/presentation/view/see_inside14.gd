extends Node2D
## G14 see-inside: a soft circle at the mouse in which the player's own Blackline building (and its rack tower) is cut open
## and shows what is really going on in there. TAB (or F6) turns it on and off, SHIFT + wheel sizes the circle.
## Reads one snapshot provider ("bl14in"); never hashed, gives no orders. Pictures: assets/art/g14_blackline/inside.

const RenderSnap = preload("res://sim/render_snap.gd")
const ViewUtil = preload("res://presentation/view/view_util.gd")
const UiKit = preload("res://presentation/ui5/kit/ui_kit.gd")
const Store = preload("res://presentation/menu/settings.gd")
const B14 = preload("res://sim/systems/blackline14_base.gd")
const SHADER = preload("res://presentation/view/see_inside14.gdshader")
const PATH := "res://presentation/view/see_inside14.gd"
const DIR := "res://assets/art/g14_blackline/inside/"
const KEY := "bl14in"
const PAGE := 1 << 24        # entity-layer page number of the first inside picture
const TILE := 1024           # sheets of the inside pictures (pack.py keeps every live piece inside one)
const PAD := 8
const TAG_OUT := 4.0
const TAG_IN := 8.0
const R_MIN := 90.0          # circle radius in ground pixels (the building's picture is 1269 wide)
const R_MAX := 420.0
const R_STD := 210.0
const OPEN_S := 0.15
const FPS := 12.0            # the machines' pictures change this often
const ART := {"a_blacksite": "site", "a_bl_racktower": "tower"}
const PIVOT := {"site": Vector2(-6, 0), "tower": Vector2(0, -2)}      # the spot of the model (metres) that stands on the building's map position
const NEAR := [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]

static var me = null         # the match's node
static var live := false     # the snapshot provider works only while the mode is on
static var _art := {}        # "site0" -> {base, live, i}

var mv
var hud
var view               # the window (a test puts its own here)
var on := false
var radius := R_STD
var open := 0.0
var label_text := ""
var _mouse := Vector2(-1, -1)
var _at := Vector2.ZERO      # circle middle, canvas pixels
var _r := 1.0
var _seen := {}              # id -> [def, canvas point of its map position, frame]
var _cut := {}               # id -> slot
var _slots: Array = []       # {vp, pic, org, s, size, id, art, list, key}
var _t := 0.0
var _mat: ShaderMaterial
var _tip: PanelContainer
var _tip_l: Label
var _save_in := -1.0
var _holes := {}         # fog layer, night tint -> [its own shader, the same with a hole]
var _frame := -1
var _load := {}              # art name -> worker task id


class Pic extends Node2D:
	var boss
	var slot: Dictionary
	func _draw() -> void: boss.paint(self, slot)


# ---------------------------------------------------------------- snapshot
static func register() -> void:
	if not RenderSnap.g71_keys().has(KEY):
		RenderSnap.register_g71(KEY, Callable(load(PATH), "snap"))


## Sim worker thread, read only: what is inside every finished Blackline building.
static func snap(w, _sn: Dictionary) -> Dictionary:
	var out := {}
	if not live:
		return out
	var st = w.sys_state.get("blackline14")
	if not (st is Dictionary):
		return out
	for id in st.sites:
		var b = w.entities.get(int(id))
		if b == null or not bool(b.built) or not b.has("bl"):
			continue
		var l: Dictionary = b.bl
		var on_: bool = B14.powered(w, b)
		var free_: bool = w.factions[int(b.owner)].has("unlimited")
		var d := {"o": int(b.owner), "hp": float(b.hp) / maxf(1.0, float(b.max_hp)), "on": on_, "racks": (l.racks as Array).size(), 
			"wait": (l.wait as Array).size(), "out": (l.dout as Array).size(), "lost": (l.lost as Array).size(), "wp": int(l.wp), "ore": int(l.ore),
			"noore": int(l.ore) < int(B14.R().get("weapon_ore", 10)) and not free_, "full": int(l.wp) >= int(B14.R().get("spare_max", 48)),
			"guards": (l.gids as Array).size(), "item": "", "p": 0.0, "ship": l.ship != null, "cargo": 0, "ships": B14._count(w, b, "a_bl_dropship"),
			"trucks": B14._count(w, b, "a_bl_truck"), "cars": 0, "lift": 0.0, "wait_max": int(B14.R().get("wait_max", 36)), "ore_max": int(B14.R().get("ore_max", 600))}
		d["works"] = on_ and not d.full and not d.noore
		for k in B14.ROOM:
			d.cars += B14._count(w, b, String(k)) * int(B14.ROOM[k])
		if l.ship != null:
			d.cargo = (l.ship.get("cargo", []) as Array).size()
		if not (b.queue as Array).is_empty():
			d.item = String(b.queue[0].item)
			d.p = clampf(float(b.queue[0].get("progress", 0.0)), 0.0, 1.0)
		var r: Dictionary = l.roof
		if not r.is_empty():      # the roof lift: up while the doors open, down after a landing
			var k := float(w.tick - int(r.t)) / B14.ROOF_STEP      # five pictures outside: doors, doors open, lift half up, lift up, ship gone
			if String(r.ph) == "open" and (r.has("out") or r.has("new")):
				d.lift = clampf((k - 1.5) * 0.5, 0.0, 1.0)
				d.ship = true
			elif String(r.ph) == "shut" and l.ship != null:
				d.lift = clampf((3.5 - k) * 0.5, 0.0, 1.0)
		out[int(id)] = d
		var t = B14.tower_of(w, b)
		if t != null and bool(t.built):
			out[int(t.id)] = {"o": int(b.owner), "hp": float(t.hp) / maxf(1.0, float(t.max_hp)), "on": on_, "n": maxi(0, d.racks - 48), "room": B14.rack_room(w, b) - 48, "tower": true}
			d["tower"] = true
	return out


func data() -> Dictionary:
	var g: Dictionary = mv.snap.get("g71", {})
	if g.has(KEY) and not (g[KEY] as Dictionary).is_empty():
		return g[KEY]
	return {}


# ---------------------------------------------------------------- the entity layer asks these (cheap while the mode is off)
static func seen(id: int, e: Dictionary, ground: Vector2, mod: Color) -> Color:
	if me == null or not is_instance_valid(me) or not (me.on or me.open > 0.0):
		return mod
	me._seen[id] = [String(e.def), ground, Engine.get_process_frames()]
	return Color(mod.r, mod.g, mod.b, mod.a + TAG_OUT) if me._cut.has(id) else mod


static func push(layer, id: int, y: float, x: float, wd: float, mod: Color) -> void:
	if mod.a < TAG_OUT or me == null:
		return
	var i := int(me._cut[id])
	var s: Dictionary = me._slots[i]
	var a := maxf(x, s.org.x)
	var b := minf(x + wd, s.org.x + s.size / s.s)
	if b > a:
		layer._push(0, y, PAGE + i, Rect2(), Vector2(a, s.org.y), Vector2(b - a, s.size / s.s), Color(mod.r, mod.g, mod.b, mod.a - TAG_OUT + TAG_IN))


static func quad(layer, i: int, at: Vector2, sz: Vector2, mod: Color) -> void:
	if me == null or not is_instance_valid(me) or i >= me._slots.size():
		return
	var s: Dictionary = me._slots[i]
	layer.draw_texture_rect_region(s.vp.get_texture(), Rect2(at, sz), Rect2((at - s.org) * s.s, sz * s.s), mod)


# ---------------------------------------------------------------- node
static func attach(match_view, hud_) -> void:
	register()
	live = false
	var n: Node2D = load(PATH).new()
	n.name = "SeeInside14"
	n.mv = match_view
	n.hud = hud_
	me = n
	match_view.add_child(n)


func _ready() -> void:
	if view == null:
		view = get_viewport()
	radius = clampf(float(Store._c().get_value("game", "see_inside_r", R_STD)), R_MIN, R_MAX)
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	for i in 2:      # one for the building, one for its tower
		var vp := SubViewport.new()
		vp.transparent_bg = true
		vp.disable_3d = true
		vp.size = Vector2i(64, 64)
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		vp.gui_disable_input = true
		var pic := Pic.new()
		var s := {"vp": vp, "pic": pic, "org": Vector2.ZERO, "s": 1.0, "size": 64.0, "id": -1, "art": "", "list": [], "key": "", "dim": 1.0}
		pic.boss = self
		pic.slot = s
		vp.add_child(pic)
		add_child(vp)
		_slots.append(s)
	var cl := CanvasLayer.new()
	cl.layer = 9      # under the HUD
	add_child(cl)
	_tip = PanelContainer.new()
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.065, 0.08, 0.82)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 7
	sb.content_margin_right = 7
	sb.content_margin_top = 2
	sb.content_margin_bottom = 3
	_tip.add_theme_stylebox_override("panel", sb)
	_tip_l = Label.new()
	_tip_l.add_theme_font_override("font", UiKit.font(false))
	_tip_l.add_theme_font_size_override("font_size", 15)
	_tip_l.add_theme_color_override("font_color", Color(0.93, 0.95, 0.97))
	_tip.add_child(_tip_l)
	_tip.visible = false
	cl.add_child(_tip)


func _exit_tree() -> void:
	if me == self:
		me = null
		live = false
	for k in _load:
		WorkerThreadPool.wait_for_task_completion(_load[k])
	_load.clear()
	_art.clear()


func toggle() -> void:
	on = not on
	live = on
	if on:
		_fetch()


## Paused (no new snapshot comes): read the standing world once.
func _fetch() -> void:
	if not mv.sim_busy() and mv.get("_world") != null:
		var g: Dictionary = (mv.snap.get("g71", {}) as Dictionary).duplicate()
		g[KEY] = snap(mv._world, {})
		mv.snap["g71"] = g


func _typing() -> bool:
	var c = view.gui_get_focus_owner()
	return c is LineEdit or c is TextEdit


## A menu or full screen of the game lies over the map.
func _covered() -> bool:
	return (is_inside_tree() and get_tree().paused) or bool(mv.get("bunker_active")) or (hud != null and hud.get("visible") == false) or (mv.get_parent() != null and mv.get_parent().get("_pause") != null)


func _input(ev: InputEvent) -> void:
	if ev is InputEventMouse:
		_mouse = ev.position


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and (ev.keycode == KEY_TAB or ev.keycode == KEY_F6):
		if ev.ctrl_pressed or ev.alt_pressed or ev.meta_pressed or ev.shift_pressed or _typing() or _covered():
			return
		if ev.keycode == KEY_TAB and hud != null and (hud._hotkeys as Dictionary).has("TAB"):
			return      # an open card with tabs keeps TAB
		toggle()
		view.set_input_as_handled()
	elif ev is InputEventMouseButton and ev.pressed and on and ev.shift_pressed and not _covered() and (ev.button_index == MOUSE_BUTTON_WHEEL_UP or ev.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		radius = clampf(radius * (1.12 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.12), R_MIN, R_MAX)
		_save_in = 0.8
		view.set_input_as_handled()


func _process(dt: float) -> void:
	if _save_in >= 0.0:
		_save_in -= dt
		if _save_in < 0.0:
			Store.set_value("game", "see_inside_r", roundf(radius))
			Store.save()
	if not on and open <= 0.0:
		return
	if not bool(mv.paused):
		_t += dt * minf(2.0, float(mv.speed))
	elif on and data().is_empty():
		_fetch()
	var d := data()
	var want := {}
	var to_canvas: Transform2D = view.get_canvas_transform()
	var m: Vector2 = to_canvas.affine_inverse() * _mouse
	var zoom := to_canvas.get_scale().x
	var vs: Vector2 = view.get_visible_rect().size
	var over = view.gui_get_hovered_control()
	var fr := Engine.get_process_frames()
	var here := false
	if on and not _covered() and Rect2(Vector2.ZERO, vs).has_point(_mouse) and (over == null or over.mouse_filter != Control.MOUSE_FILTER_STOP):
		var rr := minf(radius, vs.y * 0.42 / zoom)
		for id in _seen.keys():
			if fr - int(_seen[id][2]) > 30:
				_seen.erase(id)
				continue
			var q = d.get(id)
			if q == null or int(q.o) != int(mv.player_fid):
				continue
			var hull := _hull(ART[_seen[id][0]])
			var c: Vector2 = m - _origin(id)
			if Geometry2D.is_point_in_polygon(c, hull[0]) or (hull.size() > 1 and Geometry2D.is_point_in_polygon(c, hull[1])):
				here = true
				want[id] = 0.0
			else:
				var near := INF
				for h in hull:
					for i in h.size():
						near = minf(near, c.distance_to(Geometry2D.get_closest_point_to_segment(c, h[i], h[(i + 1) % h.size()])))
				if near < rr:
					want[id] = near
		if here:
			_at = m
			_r = rr
	open = move_toward(open, 1.0 if here else 0.0, dt / OPEN_S)
	if here:
		_assign(want)
	elif open <= 0.0:
		_cut.clear()
	for id in _cut.keys():
		if not d.has(id):      # gone, or a ruin now
			_cut.erase(id)
	_circle(d, to_canvas, fr)
	_label(d, m, here)


func _assign(want: Dictionary) -> void:
	var best := {}
	for id in want:
		var a: String = ART[_seen[id][0]]
		if not best.has(a) or float(want[id]) < float(want[best[a]]):
			best[a] = id
	_cut.clear()
	if best.has("site"):
		_cut[best.site] = 0
	if best.has("tower"):
		_cut[best.tower] = 1


func _circle(d: Dictionary, xf: Transform2D, _fr: int) -> void:
	var el = mv.entity_layer
	if _cut.is_empty():
		if el.material == _mat:
			el.material = null
		_hole(false)
		for s in _slots:
			s.vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	var e := open * open * (3.0 - 2.0 * open)
	el.material = _mat
	var r := _r * (0.72 + 0.28 * e)
	_mat.set_shader_parameter("at", _at)
	_mat.set_shader_parameter("r", r)
	_mat.set_shader_parameter("k", e)
	var full: Transform2D = view.get_final_transform() * xf
	var s := full.get_scale().x
	var half := ceilf(_r * s) + 2.0
	var org: Vector2 = ((full * _at) - Vector2(half, half)).floor()
	for i in _slots.size():
		var sl: Dictionary = _slots[i]
		var id = _cut.find_key(i)
		if id == null:
			sl.vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
			continue
		var px := int(ceilf(half * 2.0 / 32.0)) * 32
		if sl.vp.size.x != px:
			sl.vp.size = Vector2i(px, px)
		sl.vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		sl.org = full.affine_inverse() * org
		sl.s = s
		sl.size = float(px)
		var art: String = ART[_seen[id][0]] if _seen.has(id) else ""
		if art == "":
			continue
		var nm := art + str(posmod(int(ViewUtil.view_facing), 4))
		var a = _pics(nm)
		if a == null:
			_cut.erase(id)      # its pictures are still being read
			continue
		var k: float = float(a.i.k)
		sl.pic.position = (_origin(id) - sl.org) * s
		sl.pic.scale = Vector2.ONE * (s / k)
		var step := int(_t * FPS)
		var q: Dictionary = d[id]
		var key := "%s %d %d %d" % [nm, id, step, int(float(q.get("lift", 0.0)) * 60.0)]
		if key != sl.key or bool(mv.paused):
			sl.key = key
			sl.art = nm
			sl.list = compose(q, _t)
			sl.dim = (1.0 if bool(q.on) else 0.62) * (0.72 if float(q.hp) < 0.33 else (0.88 if float(q.hp) < 0.66 else 1.0))
			sl.pic.queue_redraw()
	_hole(not _cut.is_empty())


## The far end of the player's own building can lie in the grey fog, and at night the whole picture is dark. The live inside
## stays lit: while the circle is open the shaders of the fog and of the night tint get a hole where an inside picture is drawn.
func _hole(open_: bool) -> void:
	var at7 = mv.get("fac_atmo7")
	for n in [mv.get("fog_layer"), at7.get("dark") if at7 != null else null]:
		if n == null or not (n.material is ShaderMaterial):
			continue
		var m: ShaderMaterial = n.material
		var h: Array = _holes.get(n, [])
		if not open_:
			if not h.is_empty() and m.shader == h[1]:
				m.shader = h[0]
			continue
		if h.is_empty() or m.shader != h[1]:
			if h.is_empty() or m.shader != h[0]:
				h = [m.shader, Shader.new()]
				h[1].code = hole_code(m.shader.code)
				_holes[n] = h
			m.shader = h[1]
		m.set_shader_parameter("s14_c", Vector4(_at.x, _at.y, _mat.get_shader_parameter("r"), _mat.get_shader_parameter("k")))
		for i in _slots.size():
			var s: Dictionary = _slots[i]
			m.set_shader_parameter("s14_t%d" % i, s.vp.get_texture())
			m.set_shader_parameter("s14_o%d" % i, Vector4(s.org.x, s.org.y, s.s / s.size, 0.0 if _cut.find_key(i) == null else 1.0))


static func hole_code(c: String) -> String:
	c = c.replace("shader_type canvas_item;", """shader_type canvas_item;
uniform sampler2D s14_t0 : filter_nearest;
uniform sampler2D s14_t1 : filter_nearest;
uniform vec4 s14_c = vec4(0.0);
uniform vec4 s14_o0 = vec4(0.0);
uniform vec4 s14_o1 = vec4(0.0);
varying vec2 s14_p;
float s14() {
	float a = 0.0;
	if (distance(s14_p, s14_c.xy) >= s14_c.z) { return 0.0; }
	vec2 u = (s14_p - s14_o0.xy) * s14_o0.z;
	if (s14_o0.w > 0.5 && u.x > 0.0 && u.y > 0.0 && u.x < 1.0 && u.y < 1.0) { a = texture(s14_t0, u).a; }
	u = (s14_p - s14_o1.xy) * s14_o1.z;
	if (s14_o1.w > 0.5 && u.x > 0.0 && u.y > 0.0 && u.x < 1.0 && u.y < 1.0) { a = max(a, texture(s14_t1, u).a); }
	return a * s14_c.w * (1.0 - smoothstep(0.833, 1.0, distance(s14_p, s14_c.xy) / max(s14_c.z, 1.0)));
}""")
	var line := "s14_p = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;"
	c = c.replace("void vertex() {", "void vertex() {\n\t" + line) if c.contains("void vertex() {") else c.replace("void fragment() {", "void vertex() {\n\t" + line + "\n}\nvoid fragment() {")
	c = c.replace("return vec4(col, max(fogged, u));", "return vec4(col, max(fogged, u) * (1.0 - s14()));")
	return c.replace("COLOR = vec4(mix(lc, vec3(1.0, 0.95, 0.85), bayl), 1.0);", "COLOR = vec4(mix(mix(lc, vec3(1.0, 0.95, 0.85), bayl), vec3(1.0), 0.9 * s14()), 1.0);")


func paint(c: Node2D, s: Dictionary) -> void:
	var a = _art.get(s.art)
	if a == null:
		return
	var mod := Color(s.dim, s.dim, s.dim)
	var b: Array = a.i.base
	for q in a.base:
		var r := Rect2i(q[0])
		var at := Rect2i(floori(float(r.position.x + PAD) / TILE) * TILE, floori(float(r.position.y + PAD) / TILE) * TILE, TILE, TILE).intersection(r)
		c.draw_texture_rect_region(q[1], Rect2(b[0] + at.position.x, b[1] + at.position.y, at.size.x, at.size.y), Rect2(at.position - r.position, at.size), mod)
	var L := []
	for n in s.list:
		var g = a.i.p.get(n[0])
		if g != null:
			L.append([g[6], g, n[1]])
	L.sort_custom(func(x, y): return x[0] < y[0])
	for n in L:
		var g: Array = n[1]
		var pg := int(g[1]) / TILE
		c.draw_texture_rect_region(a.live[pg][1], Rect2(g[4], g[5] - n[2] * a.i.k, g[2], g[3]), Rect2(g[0], int(g[1]) - pg * TILE, g[2], g[3]), mod)


# ---------------------------------------------------------------- pictures: read on a worker the first time a side is shown
func _pics(nm: String):
	if _art.has(nm):
		var a = _art[nm]
		if a.has("base"):
			return a
		if _load.has(nm) and WorkerThreadPool.is_task_completed(_load[nm]):
			WorkerThreadPool.wait_for_task_completion(_load[nm])
			_load.erase(nm)
			if a.has("bad"):
				return null      # no pictures for this side: the building simply stays shut
			for k in _art.keys():      # only the side the player looks from stays in memory
				if k != nm and k.left(-1) == nm.left(-1) and not _load.has(k):
					_art.erase(k)
			a["ready"] = true
			return null
		if a.has("ready"):      # one sheet a frame goes to the graphics card, so turning the view does not stutter
			for k in ["live", "base"]:
				for q in a["im_" + k]:
					if q[1] is Image:
						q[1] = ImageTexture.create_from_image(q[1])
						return null
			a["live"] = a.im_live
			a["base"] = a.im_base
			return a
		if not _load.has(nm) and not a.has("bad") and not a.has("ready"):
			_art.erase(nm)
		return null
	_art[nm] = {}
	var box: Dictionary = _art[nm]
	_load[nm] = WorkerThreadPool.add_task(func(): _read(nm, box))
	return null


## A packed game holds the picture as a texture, not as its file.
static func _picture(path: String) -> Image:
	if not FileAccess.file_exists(path):
		return (load(path) as Texture2D).get_image()
	var im := Image.new()
	im.load_webp_from_buffer(FileAccess.get_file_as_bytes(path))
	return im


static func _read(nm: String, box: Dictionary) -> void:
	for e in [".json", "_base.webp", "_live.webp"]:
		if not FileAccess.file_exists(DIR + nm + e) and not ResourceLoader.exists(DIR + nm + e):
			box["bad"] = true
			return
	box["i"] = JSON.parse_string(FileAccess.get_file_as_string(DIR + nm + ".json"))
	for k in ["base", "live"]:
		var im := _picture(DIR + nm + "_" + k + ".webp")
		var tiles := []      # [place in the picture, sheet]
		for y in range(0, im.get_height(), TILE):
			for x in range(0, im.get_width(), 2 * TILE if k == "live" else TILE):
				var r := Rect2i(x, y, 2 * TILE if k == "live" else TILE, TILE)
				if k == "base":
					r = r.grow(PAD)      # neighbours overlap, so no seam shows when the picture is drawn smaller
				r = r.intersection(Rect2i(Vector2i.ZERO, im.get_size()))
				var t := im.get_region(r)
				t.generate_mipmaps()
				tiles.append([r, t])
		box["im_" + k] = tiles


# ---------------------------------------------------------------- where things are
## Model metres -> ground pixels from the model's origin, for the side the player looks from.
static func proj(p: Vector3, f: int) -> Vector2:
	var q := p
	match f:
		1: q = Vector3(p.y, -p.x, p.z)
		2: q = Vector3(-p.x, -p.y, p.z)
		3: q = Vector3(-p.y, p.x, p.z)
	return Vector2((q.x - q.y) * 8.0, (q.x + q.y) * 4.0 - q.z * 9.8)


func _origin(id: int) -> Vector2:      # canvas point of the model's origin
	var c: Vector2 = PIVOT[ART[_seen[id][0]]]
	return (_seen[id][1] as Vector2) - proj(Vector3(c.x, c.y, 0), posmod(int(ViewUtil.view_facing), 4)) + Vector2(0, 0.667)


static func _box(a: Array, f: int) -> PackedVector2Array:
	var p := PackedVector2Array()
	for x in [a[0], a[1]]: for y in [a[2], a[3]]: for z in [a[4], a[5]]:
		p.append(proj(Vector3(x, y, z), f))
	return Geometry2D.convex_hull(p)


static func _hull(art: String) -> Array:
	var f := posmod(int(ViewUtil.view_facing), 4)
	if art == "tower":
		return [_box([-7.6, 7.6, -7.6, 7.6, 0.0, 23.0], f)]
	return [_box([-42.0, 16.0, -22.0, 22.0, 0.0, 13.4], f), _box([-78.0, -42.0, 0.3, 12.2, 0.0, 9.0], f)]


## Rooms, upper floor first: [what, x0, x1, y0, y1, floor, top] in model metres.
const ROOMS := [["wait", -29.3, -21.9, 11.2, 21.3, 6.8, 8.6], ["line", -21.9, 15.3, 11.2, 21.3, 6.8, 8.8], ["pair", -41.2, -29.3, 11.2, 21.3, 6.8, 9.0],
	["guards", -6.0, 8.0, -21.3, -11.0, 6.8, 8.6], ["ctrl", 8.0, 15.3, -21.3, -11.0, 6.8, 8.6], ["power", -20.0, -6.0, -21.3, -11.0, 6.8, 8.6],
	["ship", -16.4, 11.0, -10.0, 10.0, 6.8, 11.0],
	["cars", -20.0, 15.3, 11.2, 21.3, 0.0, 3.5], ["shop", -41.2, -20.0, 11.2, 21.3, 0.0, 3.5], ["racks", -16.6, 15.3, -10.3, 10.3, 0.0, 3.0],
	["trucks", -41.2, 15.3, -21.3, -11.0, 0.0, 3.5], ["wp", -64.0, -47.0, 0.6, 12.0, 0.0, 4.5], ["ore", -78.0, -64.0, 0.6, 12.0, 0.0, 9.0]]


static func room_at(p: Vector2, f: int, d: Dictionary) -> String:
	for r in ROOMS:
		if r[0] == "ship" and not bool(d.get("ship", false)):
			continue      # an empty hangar is open to the hall below
		if Geometry2D.is_point_in_polygon(p, _box(r.slice(1), f)):
			return r[0]
	return ""


const NAMES := {"a_nightline": "Nightline", "a_mastodon": "Mastodon", "a_bl_lifeline": "Lifeline", "a_bl_truck": "Atlas truck", "a_bl_oretruck": "Ore truck", "a_bl_oretrailer": "Ore trailer"}
const ROBOTS := {"a_bl_squad": 1, "a_bl_rebuild": 1}


## One short name and one short number.
static func words(what: String, d: Dictionary) -> String:
	var p := "%d%%" % int(float(d.get("p", 0.0)) * 100.0)
	var it := String(d.get("item", ""))
	match what:
		"tower": return "Rack tower  %d / %d" % [d.n, d.room]
		"racks": return "Racks  %d / 48" % mini(48, d.racks)
		"wait": return "Waiting  %d / %d" % [d.wait, d.wait_max]
		"line": return "Robot line  " + (p if ROBOTS.has(it) else "idle")
		"pair": return "Heavy shop  " + (p if it == "a_bl_pair" else "idle")
		"shop": return (NAMES[it] + "  " + p) if NAMES.has(it) else "Vehicle shop  idle"
		"cars": return "Vehicles  %d / %d" % [d.cars, B14.HALL]
		"trucks": return "Atlas trucks  %d / 2" % d.trucks
		"ship": return "Dropship  %d / 24" % d.cargo
		"power": return "Power  " + ("on" if d.on else "off")
		"guards": return "Guards  %d / 10" % d.guards
		"ctrl": return "Lost robots  %d" % d.lost
		"wp": return "Weapons  " + ("no power" if not d.on else ("no ore" if d.noore and not d.full else "%d / 48" % d.wp))
		"ore": return "Ore  %d / %d" % [d.ore, d.ore_max]
	return ""


func _label(d: Dictionary, m: Vector2, here: bool) -> void:
	label_text = ""
	if here and open > 0.5:
		var f := posmod(int(ViewUtil.view_facing), 4)
		for id in _cut:
			if not _seen.has(id):
				continue
			var a: String = ART[_seen[id][0]]
			var c := m - _origin(id)
			if a == "tower":
				if Geometry2D.is_point_in_polygon(c, _hull(a)[0]):
					label_text = words("tower", d[id])
					break
			else:
				label_text = words(room_at(c, f, d[id]), d[id])
	_tip.visible = label_text != ""
	if _tip.visible:
		_tip_l.text = label_text
		_tip.reset_size()
		var vs: Vector2 = view.get_visible_rect().size
		_tip.position = (_mouse + Vector2(-_tip.size.x * 0.5, 26.0)).clamp(Vector2(4, 4), vs - _tip.size - Vector2(4, 4)).round()


# ---------------------------------------------------------------- what is drawn: [[picture, pixels up]] from the real state
static func _loop(k: float, off := 0) -> int: return posmod(int(k) + off, 8)


static func compose(d: Dictionary, t: float) -> Array:
	var L := []
	var step := t * FPS
	if d.has("tower") and d.has("n"):
		var n := ceili(48.0 * float(d.n) / maxf(1.0, float(d.room)))
		for i in n:
			L.append(["dk_%d" % i, 0.0])
		var h := pingpong(t * 0.5, 14.0) if d.on and n > 0 else 2.0
		L.append(["tl_%d" % int(h), 0.0])
		return L
	var on_: bool = d.on
	var it := String(d.item)
	var p := float(d.p)
	for i in mini(48, d.racks):
		L.append(["rk_%d" % i, 0.0])
	for i in mini(36, d.wait):
		L.append(["wt_%d" % i, 0.0])
	for i in mini(12, d.out):
		L.append(["dt_%d" % i, 0.0])
	# --- robots on the lines: one behind the other, each stops at every station
	var busy := {}
	if ROBOTS.has(it):
		var done := 0
		for j in 6:
			var s := p * 11.0 - float(j / 2) * 1.9
			if s < 0.0:
				continue
			if s >= 7.6:
				if done < 4:
					L.append(["out_%d" % done, 0.0])
				done += 1
				continue
			var k := mini(7, int(s))
			var fr := s - k
			var m := 0 if fr < 0.6 or k == 7 else 1 + int((fr - 0.6) * 10.0)
			L.append(["ln_%d_%d_%d" % [j % 2, k, mini(4, m)], 0.0])
			if m == 0:
				busy[(j % 2) * 10 + k] = 1
	for b in 2:
		for k in 8 - b:
			var q := 5
			if on_ and busy.has(b * 10 + k):
				q = _loop(step * 0.8, k * 3 + b)
				if q < 3 and [[0, 5], [0, 4]][b].has(k):
					L.append(["spk_%d_%d_%d" % [b, k, int(step) % 2], 0.0])
			elif on_:      # now and then an arm turns once, to keep warm
				q = _loop(clampf(fposmod(t * 6.0 + (k * 5 + b * 3) * 17.0, 240.0), 0.0, 8.0), 5)
			L.append(["arm_%d_%d_%d" % [b, k, q], 0.0])
		L.append(["hand_%d_%d" % [b, _loop(step * 0.8, b * 4) if on_ and int(d.wait) > 0 and int(d.wp) > 0 else 5], 0.0])
	if it == "a_bl_pair":
		L.append(["pr_%d" % mini(3, int(p * 4.0)), 0.0])
	var car: bool = NAMES.has(it)
	L.append(["shop_0_%d" % (_loop(step * 0.6) if car and on_ else 5), 0.0])
	if car:
		L.append(["v_%s_%d" % [it, mini(5, int(p * 6.0))], 0.0])
	# --- weapons and ore
	for i in mini(48, d.wp):
		L.append(["gun_%d" % i, 0.0])
	var lv := ceili(8.0 * float(d.ore) / maxf(1.0, float(d.ore_max)))
	if lv > 0:
		L.append(["lev_%d" % mini(8, lv), 0.0])
		L.append(["ore_%d" % clampi(ceili(lv * 0.5), 1, 4), 0.0])
	var run: bool = d.works
	L.append(["wk_%d" % (int(step * 0.7) % 8 if run else 0), 0.0])
	L.append(["ram_%d" % (_loop(step) if run else 5), 0.0])
	for i in 4:
		L.append(["wa_%d_%d" % [i, _loop(step * 0.7, i * 3) if run else 5], 0.0])
	L.append(["wl_%d" % (int(pingpong(t * 1.4, 5.9)) if run else 0), 0.0])
	# --- lift, dropship, people
	var moving: bool = on_ and (int(d.out) > 0 or int(d.wait) > 0)
	L.append(["car_%d" % int(pingpong(t * 2.0, 7.9) if moving else 0.0), 0.0])
	if d.ship:
		var u := float(d.lift)
		L.append(["shipup" if u > 0.2 else "ship", u * 10.7 * 9.8])
	for w in 2:
		var u := fposmod(t * [0.75, 0.9][w] * 1.45, 64.0)
		L.append(["cw_%d_%d_%d" % [w, 0 if u < 32.0 else 1, int(u) % 32], 0.0])
	return L
