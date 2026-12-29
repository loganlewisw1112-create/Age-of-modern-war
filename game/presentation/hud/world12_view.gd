extends Node2D
## G12 close-out: what the player sees of the Forge languages and the ecology in a match. No new sprite art.
##   Barks (option languages): a ForgeBark from one of the player's units, or from a unit the player can see, shows
##     over it for a few seconds: the unit's name and its line in its language, the English subtitle under it.
##     The bark follows the unit while it moves, and stays where the unit died (draw12z, follow_barks).
##     At most MAX_BARKS at once (the sim already limits how often a side speaks).
##   Intercepts: a ForgeIntercept heard by the player's side goes to the alerts feed (the message log) with what the
##     side makes out of it and the word it learned.
##   Ecology map (option ecology): F8 or the "Ecology map" button colours every region by plant health (green
##     full, yellow half, brown bare; water and ground with no plants are left clear). The panel under the button
##     names the region under the mouse: ground, plant health, animals. The button stands in the HUD's group bar beside the idle
##     button, so it keeps the HUD's scale and is hidden with it inside a bunker, where F8 does nothing.
##     G13 slice 6 (rule finds13, with ecology on or off): the player's own caverns and hydroponics floors, a ring at the bunker
##     each lies under (green whole, yellow harmed, brown dead) and a line in the panel with what lives there (Cave13.map_rows).
## attach(mv, hud) adds it to the match view only when the match has one of those options on; it reads the world
## only between steps (mv.world_readable()).
## Dev: --eco-overlay (after `--`) starts with the ecology map shown (screenshots).

const UiKit = preload("res://presentation/ui5/kit/ui_kit.gd")
const EcoMatch12 = preload("res://sim/systems/eco_match12.gd")
const KEY_F := "forge12m"
const KEY_E := "eco12m"
const KEY_C := "cave13"
const CAVE_LINES := 6           # habitats named in the panel
const BARK_S := 4.5
const MAX_BARKS := 4
const C_BARE := Color(0.50, 0.30, 0.14)
const C_HALF := Color(0.90, 0.80, 0.20)
const C_FULL := Color(0.18, 0.72, 0.26)

var mv
var hud
var barks: Array = []        # {pos, head, sub, until}
var eco_shown := false
var _lang := false
var _eco := false
var _caves := false
var cave_rows: Array = []    # Cave13.map_rows of the player's side, as last read
var _clock := 0.0
var _acc := 1.0
var _polys: Array = []       # region index -> PackedVector2Array (canvas)
var _cols: Array = []        # region index -> Color (alpha 0 = not drawn)
var _eco_layer: Node2D
var _btn: Button
var _panel: Label
var _box: PanelContainer


static func attach(view, the_hud) -> Node:
	if view == null:
		return null
	var w = view.get("_world")
	if w == null:
		return null
	var lang: bool = w.sys_state.has(KEY_F)
	var eco: bool = w.sys_state.has(KEY_E)
	var caves: bool = w.sys_state.has(KEY_C)
	if not lang and not eco and not caves:
		return null
	var n = (load("res://presentation/hud/world12_view.gd") as GDScript).new()
	n.name = "World12View"
	n.mv = view
	n.hud = the_hud
	n._lang = lang
	n._eco = eco
	n._caves = caves
	view.add_child(n)
	return n


func _ready() -> void:
	z_index = 6
	if mv.has_signal("world_events"):
		mv.world_events.connect(_on_events)
	if not _eco and not _caves:
		return
	_eco_layer = Node2D.new()
	_eco_layer.z_as_relative = false
	_eco_layer.z_index = 1   # over the ground, under units and buildings (entity layer is 2), so team colours stay true
	_eco_layer.draw.connect(_draw_eco)
	add_child(_eco_layer)
	if hud == null:
		return
	_btn = UiKit.button("Ecology map", "F8", "Colour every region by the health of its plants: green full, yellow half, brown stripped bare." if _eco else \
		"Show what lives in your caverns and hydroponics floors: green whole, yellow harmed, brown dead.")
	_btn.custom_minimum_size = Vector2(0, 28)
	_btn.toggle_mode = true
	_btn.toggled.connect(func(on: bool): _show_eco(on))
	hud.extras.bar.add_child(_btn)
	hud.extras.bar.move_child(_btn, 0)
	# the key: bottom left on a dark box, above the hover line (hud.gd BOTTOM_H + 10..32) and left of the cargo strip
	_box = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.07, 0.06, 0.82)
	sb.border_color = Color(0.55, 0.6, 0.45, 0.9)
	sb.set_border_width_all(1)
	sb.set_content_margin_all(8)
	_box.add_theme_stylebox_override("panel", sb)
	_box.anchor_top = 1.0
	_box.anchor_bottom = 1.0
	_box.offset_left = 12.0
	_box.offset_right = 330.0
	_box.offset_bottom = -260.0
	_box.offset_top = -330.0
	_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_box.visible = false
	hud.layer.root.add_child(_box)
	_panel = Label.new()
	_panel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel.custom_minimum_size = Vector2(300, 0)
	_panel.add_theme_font_size_override("font_size", 14)
	_panel.add_theme_color_override("font_color", Color(0.92, 0.95, 0.88))
	_box.add_child(_panel)
	if OS.get_cmdline_user_args().has("--eco-overlay"):
		_btn.button_pressed = true


func _show_eco(on: bool) -> void:
	eco_shown = on
	if _btn != null and _btn.button_pressed != on:
		_btn.set_pressed_no_signal(on)
	if _box != null:
		_box.visible = on and not _below()
	_acc = 1.0
	if _eco_layer != null:
		_eco_layer.queue_redraw()


## The key stands above the list of the selected units (Roster71Panel), which grows upward in the same corner.
func _place_box() -> void:
	var root: Control = hud.layer.root
	var list = root.get_node_or_null("Roster71Panel")
	var bottom := -260.0
	if list != null and list.visible:
		bottom = minf(bottom, list.position.y - root.size.y - 8.0)
	_box.offset_bottom = bottom
	_box.offset_top = bottom - 70.0


func _unhandled_input(event: InputEvent) -> void:
	if (_eco or _caves) and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F8 and not _below():
		_show_eco(not eco_shown)
		get_viewport().set_input_as_handled()


## A bunker screen is open: the surface map and all that belongs to it are out of sight.
func _below() -> bool:
	return mv != null and mv.get("bunker_active") == true


func _world():
	return mv.get("_world") if mv != null else null


func _process(dt: float) -> void:
	_clock += dt
	if not barks.is_empty():
		var keep: Array = []
		for b in barks:
			if float(b.until) > _clock:
				keep.append(b)
		barks = keep
		follow_barks()
		queue_redraw()
	if not ((_eco or _caves) and eco_shown):
		return
	if _box != null:
		_box.visible = not _below()
		_place_box()
	_acc += dt
	if _acc < 1.0 or not mv.world_readable():
		return
	_acc = 0.0
	var w = _world()
	if w == null or not (w.sys_state.has(KEY_E) or w.sys_state.has(KEY_C)):
		return
	_refresh_eco(w)


# ---------------------------------------------------------------- barks and intercepts
func _on_events(evs: Array) -> void:
	var pf := int(mv.get("player_fid"))
	for ev in evs:
		match String(ev.get("type", "")):
			"ForgeBark":
				var p: Vector2 = ev.get("pos", Vector2.ZERO)
				if int(ev.get("owner", -1)) != pf and not mv.cell_visible(Vector2i(floori(p.x), floori(p.y))):
					continue
				var nm := String(ev.get("name", ""))
				barks.append({"pos": p, "id": int(ev.get("id", -1)), "owner": int(ev.get("owner", -1)),
					"head": ("%s: %s" % [nm, String(ev.native)]) if nm != "" else String(ev.native),
					"sub": "\"%s\"" % String(ev.subtitle), "until": _clock + BARK_S})
				while barks.size() > MAX_BARKS:
					barks.pop_front()
				queue_redraw()
			"ForgeIntercept":
				if int(ev.get("listener", -1)) == pf and hud != null and hud.has_method("notify"):
					for ln in intercept_lines(ev):
						hud.notify(ln, Color(0.72, 0.84, 1.0))


## G12 close-out (draw12z): a bark follows its unit for its BARK_S seconds. Each frame it takes the point where the
## entity layer drew the unit this frame (smooth, between sim steps); when the unit was not drawn, its sim position.
## An enemy unit is followed only while the player can see it (else the bark stays where it was last seen, so it
## gives nothing away). When the unit dies (it leaves the world) the bark stays where the unit was last drawn.
## The world is read only between steps (mv.world_readable()); in a step the last known point is kept.
func follow_barks() -> void:
	var w = _world()
	var readable: bool = w != null and mv.has_method("world_readable") and mv.world_readable()
	var pf := int(mv.get("player_fid")) if mv.get("player_fid") != null else -1
	var want: Dictionary = {}   # unit id -> barks that follow it
	for b in barks:
		var id := int(b.get("id", -1))
		if id < 0:
			continue
		if readable:
			var e = w.entities.get(id)
			if e == null or String(e.get("kind", "unit")) != "unit" or float(e.get("hp", 1.0)) <= 0.0:
				b["id"] = -1   # dead: stays put (its last drawn point, else its last position)
				continue
			var p: Vector2 = e.pos
			b["seen"] = int(b.get("owner", -1)) == pf or not mv.has_method("cell_visible") \
				or mv.cell_visible(Vector2i(floori(p.x), floori(p.y)))
			if bool(b.seen):
				b["pos"] = p
		b.erase("sp")
		if bool(b.get("seen", true)):
			if not want.has(id):
				want[id] = []
			(want[id] as Array).append(b)
	if want.is_empty():
		return
	var el = mv.get("entity_layer")
	if el == null or not (el.get("vis_units") is Array):
		return
	var vu: Array = el.vis_units
	var vs: PackedVector2Array = el.vis_sp
	for i in mini(vu.size(), vs.size()):
		var bs = want.get(int((vu[i] as Dictionary).get("id", -1)))
		if bs != null:
			for b in bs:
				b["sp"] = vs[i]


## The canvas point a bark is drawn over: the unit's drawn point when follow_barks found one, else its position.
func bark_point(b: Dictionary) -> Vector2:
	return (b.sp as Vector2) if b.has("sp") else mv.world_to_screen(b.pos)


## The message-log lines for an intercept: the line as heard, then what the side makes of it and the word it
## learned. Two short lines, so neither is cut off by the alerts feed (about 65 characters wide).
static func intercept_lines(ev: Dictionary) -> Array:
	var heard := "Intercepted, %s: \"%s\"." % [String(ev.get("lang_name", "enemy")), String(ev.get("native", ""))]
	var s := ""
	if String(ev.get("subtitle", "")) != "":
		s = "It means: \"%s\"" % String(ev.subtitle)
	elif int(ev.get("known", 0)) == 0:
		s = "We make out nothing yet."
	else:
		var words: Array = []
		for t in String(ev.get("gloss", "")).split(" ", false):
			if not t.contains("?"):
				words.append(t)
		s = "We make out %d of %d words: %s." % [int(ev.get("known", 0)), int(ev.get("total", 0)), ", ".join(words)]
	if String(ev.get("learned", "")) != "":
		s += " New word: %s (%d known)." % [String(ev.learned), int(ev.get("words", 0))]
	return [heard, s]


## Both lines as one (logs and tests).
static func intercept_text(ev: Dictionary) -> String:
	return " ".join(intercept_lines(ev))


func _draw() -> void:
	if barks.is_empty():
		return
	var font: Font = ThemeDB.fallback_font
	for b in barks:
		var at: Vector2 = bark_point(b) + Vector2(0, -52)
		var hw := font.get_string_size(String(b.head), HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		var sw := font.get_string_size(String(b.sub), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		var wd := maxf(hw, sw) + 12.0
		draw_rect(Rect2(at + Vector2(-wd * 0.5, -16), Vector2(wd, 36)), Color(0.05, 0.06, 0.08, 0.72))
		draw_string(font, at + Vector2(-hw * 0.5, 0), String(b.head), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0, 0.86, 0.55))
		draw_string(font, at + Vector2(-sw * 0.5, 15), String(b.sub), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.9, 0.92, 0.95))


# ---------------------------------------------------------------- ecology map
static func health_colour(h: float) -> Color:
	var c := C_BARE.lerp(C_HALF, clampf(h * 2.0, 0.0, 1.0)) if h < 0.5 else C_HALF.lerp(C_FULL, clampf((h - 0.5) * 2.0, 0.0, 1.0))
	c.a = 0.34
	return c


func _refresh_eco(w) -> void:
	cave_rows = SimWorld.Cave13.map_rows(w, int(mv.get("player_fid"))) if w.sys_state.has(KEY_C) else []
	if not w.sys_state.has(KEY_E):
		_polys = []
		_cols = []
		_eco_layer.queue_redraw()
		if _panel != null:
			_panel.text = cave_text(cave_rows)
		return
	var st: Dictionary = w.sys_state[KEY_E]
	var cols := int(st.cols)
	var rows := int(st.rows)
	if _polys.size() != cols * rows:
		_polys = []
		for i in cols * rows:
			var x0 := float((i % cols) * EcoMatch12.REGION)
			var y0 := float((i / cols) * EcoMatch12.REGION)
			var s := float(EcoMatch12.REGION)
			_polys.append(PackedVector2Array([mv.world_to_screen(Vector2(x0, y0)), mv.world_to_screen(Vector2(x0 + s, y0)),
				mv.world_to_screen(Vector2(x0 + s, y0 + s)), mv.world_to_screen(Vector2(x0, y0 + s))]))
	_cols = []
	for i in cols * rows:
		var had := float((st.plants0 as Dictionary).get(i, 0.0)) >= 1.0
		_cols.append(health_colour(EcoMatch12.plant_health(w, i)) if had else Color(0, 0, 0, 0))
	_eco_layer.queue_redraw()
	if _panel != null:
		var mp: Vector2 = mv.mouse_world() if mv.has_method("mouse_world") else Vector2(-1, -1)
		var line := ""
		if mp.x >= 0.0 and mp.y >= 0.0 and mp.x < float(w.map.w) and mp.y < float(w.map.h):
			var lines: Array = EcoMatch12.info(w, {"pos": mp})
			if not lines.is_empty():
				line = "\n" + String(lines[0]).replace("Ground: ", "Under the mouse: ")
		_panel.text = "Plant health by region: green full, yellow half, brown bare." + line + ("\n" + cave_text(cave_rows) if _caves else "")


## The panel's lines about life underground.
static func cave_text(rows: Array) -> String:
	if rows.is_empty():
		return "Underground: you have opened no wet cavern and built no hydroponics floor yet."
	var out := "Underground, a ring at each bunker: green whole, yellow harmed, brown dead."
	for row in rows.slice(0, CAVE_LINES):
		out += "\n%s: %s" % [row.name, row.text]
	return out + ("\nand %d more" % (rows.size() - CAVE_LINES) if rows.size() > CAVE_LINES else "")


static func look_colour(look: int) -> Color:
	return [C_FULL, C_HALF, C_BARE][clampi(look, 0, 2)]


func _draw_eco() -> void:
	if not eco_shown:
		return
	for i in mini(_polys.size(), _cols.size()):
		var c: Color = _cols[i]
		if c.a > 0.0:
			_eco_layer.draw_colored_polygon(_polys[i], c)
	var at := {}   # habitats of one bunker so far: their rings lie in one another
	for row in cave_rows:
		var n := int(at.get(int(row.bunker), 0))
		at[int(row.bunker)] = n + 1
		_eco_layer.draw_arc(mv.world_to_screen(Vector2(row.cell) + Vector2(1.5, 1.5)), 52.0 + 9.0 * n, 0.0, TAU, 40, look_colour(int(row.look)), 5.0, true)
