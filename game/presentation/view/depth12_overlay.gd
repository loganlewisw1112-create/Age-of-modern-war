extends Node2D
## G12 close-out: soldier depth marks and badges over the map (sim/systems/depth12.gd, match option "Soldier depth").
##   - a red target bracket over every enemy your side has marked (shooter and spotter teams, signallers);
##   - small badges beside your own soldiers: blue for each finished course, amber for the kit, a green bar while on
##     a course, and a short red note for a few seconds when a course is dropped.
## Display only: reads the live world between sim steps, writes nothing. Hooked in MatchView like the other overlay
## layers: new(), z_index 5, add_child, setup(match_view). items() is what _draw paints (tests call it directly).

const HT = preload("res://presentation/hud/hud_theme.gd")
const Depth12 = preload("res://sim/systems/depth12.gd")

const COURSE_TAG := {"marksmanship": "MK", "cqb": "CQ", "fieldcraft": "FC", "breaching": "BR"}
const KIT_TAG := {"marksman": "SC", "breacher": "CH", "signaller": "RD"}   # scope, charges, radio
const DROP_SECS := 6

var mv
var _font: Font
var _rad := {}


func setup(view) -> void:
	mv = view
	_font = ThemeDB.fallback_font


func _process(_dt: float) -> void:
	if mv == null:
		return
	var r = mv.get("_runner")
	if r == null or int(r.task_id) < 0:   # only between sim steps (the same rule as the other world overlays)
		queue_redraw()


func _radius(def_id: String) -> float:
	if not _rad.has(def_id):
		_rad[def_id] = float(Content.unit(def_id).get("radius", 0.3))
	return float(_rad[def_id])


## [{kind: "mark"|"badge"|"course"|"drop", at: Vector2 (screen, above the unit), id, text, col, frac}]
func items() -> Array:
	var out: Array = []
	if mv == null:
		return out
	var w = mv.get("_world")
	var el = mv.get("entity_layer")
	if w == null or el == null or not Depth12.on(w):
		return out
	if int(el.lod) >= 2:
		return out   # far zoom: too small to read
	var pf := int(mv.player_fid)
	var team := int(w.factions[pf].get("team", pf)) if w.factions.has(pf) else pf
	var st: Dictionary = w.sys_state[Depth12.KEY]
	var us: Array = el.vis_units
	var sps: PackedVector2Array = el.vis_sp
	for i in mini(us.size(), sps.size()):
		var e: Dictionary = us[i]
		var uid := int(e.id)
		var rad := _radius(String(e.def))
		var head: Vector2 = sps[i] + Vector2(0, -30.0 - rad * 18.0)
		if int(e.owner) != pf:
			if Depth12.marked(w, uid, team):
				# at: the pointer, just above the health bar; c, hx, hy: the bracket round the body (below the bar)
				out.append({"kind": "mark", "at": head, "id": uid, "secs": float(int(st.marks[uid][1]) - int(w.tick)) / SimWorld.TICK_RATE,
					"c": sps[i] + Vector2(0, -4.0 - rad * 10.0), "hx": 8.0 + rad * 18.0, "hy": 10.0 + rad * 14.0})
			continue
		if not Depth12.is_soldier(e):
			continue
		var x := 8.0
		for c in Depth12.courses_of(w, uid):
			out.append({"kind": "badge", "at": head + Vector2(x, 0), "id": uid, "text": String(COURSE_TAG.get(c, String(c).left(2).to_upper())), "col": HT.BLUE})
			x += 19.0
		var k := Depth12.kit_of(w, uid)
		if k != "":
			out.append({"kind": "badge", "at": head + Vector2(x, 0), "id": uid, "text": String(KIT_TAG.get(k, k.left(2).to_upper())), "col": HT.AMBER})
		var b := Depth12.busy(w, uid)
		if not b.is_empty():
			var secs := float(Depth12.rules().get("courses", {}).get(String(b[0]), {}).get("secs", 30)) * SimWorld.TICK_RATE
			out.append({"kind": "course", "at": head + Vector2(0, -12), "id": uid, "text": String(COURSE_TAG.get(String(b[0]), "")),
				"frac": clampf(1.0 - float(int(b[1]) - int(w.tick)) / maxf(1.0, secs), 0.0, 1.0), "col": HT.GREEN})
		var d = Depth12.dropped(w, uid)
		if not d.is_empty() and int(w.tick) - int(d[2]) <= DROP_SECS * SimWorld.TICK_RATE:
			out.append({"kind": "drop", "at": head + Vector2(0, -14), "id": uid, "text": "course dropped: " + String(d[1]), "col": HT.RED})
	return out


func _draw() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for it in items():
		var p: Vector2 = it.at
		match String(it.kind):
			"mark":
				_mark(it.c, float(it.hx), float(it.hy), p, 1.0 if float(it.secs) > 2.0 else 0.45 + 0.55 * absf(sin(t * 6.0)))
			"badge":
				_pill(p, String(it.text), it.col)
			"course":
				_course(p, float(it.frac), String(it.text), it.col)
			"drop":
				_text(p, String(it.text), it.col, 10, true)


## A target bracket: four red corners round the body (below the health bar) and a pointer above the bar, outlined
## dark so it reads on snow and on mud alike. A stronger red than the HUD's alert red, which is lost on brown ground.
const MARK_RED := Color("ff4636")


func _mark(c: Vector2, hx: float, hy: float, tip: Vector2, a: float) -> void:
	var col := Color(MARK_RED, a)
	var ink := Color(0, 0, 0, 0.75 * a)
	var l := minf(hx, hy) * 0.5
	for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var corner: Vector2 = c + Vector2(s.x * hx, s.y * hy)
		var arm := PackedVector2Array([corner - Vector2(s.x * l, 0), corner, corner - Vector2(0, s.y * l)])
		draw_polyline(arm, ink, 5.0)
		draw_polyline(arm, col, 2.5)
	draw_colored_polygon(PackedVector2Array([tip + Vector2(0, 2), tip + Vector2(-8.5, -9.5), tip + Vector2(8.5, -9.5)]), ink)
	draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-6, -8), tip + Vector2(6, -8)]), col)


func _pill(p: Vector2, txt: String, col: Color) -> void:
	var r := Rect2(p + Vector2(0, -7), Vector2(17, 13))
	draw_rect(r.grow(1), Color(0, 0, 0, 0.75))
	draw_rect(r, Color(col, 0.92))
	_text(r.position + Vector2(8.5, 10.5), txt, Color("0b0e10"), 10, false)


func _course(p: Vector2, frac: float, txt: String, col: Color) -> void:
	var r := Rect2(p + Vector2(-13, 0), Vector2(26, 4))
	draw_rect(r.grow(1), Color(0, 0, 0, 0.8))
	draw_rect(Rect2(r.position, Vector2(r.size.x * frac, r.size.y)), col)
	_text(p + Vector2(0, -2), txt, col, 9, true)


func _text(at: Vector2, txt: String, col: Color, size: int, outline: bool) -> void:
	if _font == null:
		_font = ThemeDB.fallback_font
	var wd := _font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := at - Vector2(wd * 0.5, 0)
	if outline:
		draw_string_outline(_font, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 3, Color(0, 0, 0, 0.85))
	draw_string(_font, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
