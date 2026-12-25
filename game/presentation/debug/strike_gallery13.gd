extends Node2D
## G13 slice 8 debug scene: every strike group facility on its real footprint beside a soldier and a tank, every state,
## every camera turn, by day and night, and every drone state in 8 directions. Run it in a window:
##   godot --path game res://presentation/debug/strike_gallery13.tscn -- --out=C:/some/folder [--only=size,states,units]
## It saves one picture per page and closes; without --out it shows the pages one after another (space = next).

const Comp13 = preload("res://presentation/art/composite13.gd")
const ArtCatalog = preload("res://presentation/art/art_catalog.gd")
const ViewUtil = preload("res://presentation/view/view_util.gd")
const TEAM := Color(0.16, 0.42, 0.9)
const NIGHT_TINT := Color(0.27, 0.31, 0.50)   # fac_atmo7.NIGHT
const DEFS := ["a_anvil_drop_facility", "a_juggernaut_hangar", "a_ugv_works", "a_ugv_bay"]


class Cam:
	var zoom := Vector2.ONE

class Atmo:
	var n := 0.0
	func night_amount() -> float:
		return n
	func _tint() -> Color:
		return NIGHT_TINT

class Mv:
	var camera := Cam.new()
	var fac_atmo7 := Atmo.new()

var mv := Mv.new()
var _far_pend := false
var comp = Comp13.new()
var items: Array = []        # [depth, order, page or texture, src, dst, dsz, mod]
var marks: Array = []        # [polygon, colour]
var texts: Array = []        # [position, text]
var pages: Array = []        # [name, Callable]
var at := 0
var out := ""
var bg := Color(0.36, 0.38, 0.30)
var _sent := 0
var _tex: Dictionary = {}


func _ready() -> void:
	Comp13.open()
	var only := ["size", "states", "units"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
	if "size" in only:
		for night in [false, true]:
			for v in 4:
				pages.append(["size_view%d%s" % [v, "_night" if night else ""], _size_page.bind(v, night)])
	if "states" in only:
		for d in DEFS:
			for v in ([0, 1, 2, 3] if Comp13.blds[d].kind == "rot" else [0, 3]):
				pages.append(["%s_view%d" % [d, v], _states_page.bind(d, v)])
	if "units" in only:
		pages.append(["drones", _units_page.bind(false)])
		pages.append(["drones_tier3", _units_page.bind(true)])
	RenderingServer.set_default_clear_color(bg)
	_build()


func _build() -> void:
	var dark: bool = String(pages[at][0]).ends_with("_night")
	RenderingServer.set_default_clear_color(bg * NIGHT_TINT if dark else bg)
	items.clear()
	marks.clear()
	texts.clear()
	comp.begin_frame()
	(pages[at][1] as Callable).call()
	items.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	queue_redraw()


## What composite13.gd calls on entity_layer.
func _push(layer: int, y: float, page: int, src: Rect2, dst: Vector2, dsz: Vector2, mod: Color) -> void:
	items.append([y + layer * 100000.0, items.size(), page, src, dst, dsz, mod])


func _process(_dt: float) -> void:
	if comp.waits > 0:
		_sent = 0
		_build()
		return
	_sent += 1
	if out == "":
		if Input.is_action_just_pressed("ui_accept"):
			_next()
		return
	if _sent == 3:
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, pages[at][0]])
		print("GALLERY13 %s" % pages[at][0])
		_next()


func _next() -> void:
	at += 1
	_sent = 0
	if at >= pages.size():
		if out != "":
			get_tree().quit()
			return
		at = 0
	_build()


func _scale(k: float) -> void:
	scale = Vector2(k, k)
	mv.camera.zoom = Vector2(k, k)


func _ground(o: Vector2, wh: Vector2, col: Color, base: Vector2) -> void:
	var p := PackedVector2Array()
	for c in [o, o + Vector2(wh.x, 0), o + wh, o + Vector2(0, wh.y)]:
		p.append(ViewUtil.iso(c) + base)
	marks.append([p, col])


## A sprite of the normal unit art (frame 0) at a world point.
func _man(def: String, p: Vector2, row: int, base: Vector2, mod: Color) -> void:
	var man := ArtCatalog.manifest()
	var s: Dictionary = (man.infantry as Dictionary).get(def, (man.vehicles as Dictionary).get(def, {}))
	if s.is_empty():
		texts.append([ViewUtil.iso(p) + base, "no art " + def])
		return
	if not _tex.has(def):
		var im := ArtCatalog.decode(String(s.file)).duplicate()
		if s.has("mask"):
			ArtCatalog.tint_bytes(im, ArtCatalog.decode(String(s.mask)), ArtCatalog.tint_lut(TEAM))
		_tex[def] = ImageTexture.create_from_image(im)
	var fs := Vector2(float(s.fw), float(s.fh))
	var sp := ViewUtil.iso(p) + base
	items.append([sp.y, items.size(), _tex[def], Rect2(Vector2(0, row) * fs, fs), sp - Vector2(float(s.pivot[0]), float(s.pivot[1])), fs, mod])


func _facility(def: String, centre: Vector2, base: Vector2, x: Dictionary, e: Dictionary, mod := Color.WHITE) -> void:
	var g := ViewUtil.iso(centre) + base
	e.merge({"def": def, "built": true, "hp": 1.0, "level": 1})
	comp.building(self, e, items.size() + int(g.x) * 7919, g, g, TEAM, mod, 0.6, {"g71": {"strike13": {"b": {items.size() + int(g.x) * 7919: x}}}})


func _size_page(v: int, night: bool) -> void:
	ViewUtil.view_facing = v
	mv.fac_atmo7.n = 1.0 if night else 0.0
	_scale(0.62)
	var mod := NIGHT_TINT if night else Color.WHITE
	var spots := [Vector2(620, 420), Vector2(1950, 420), Vector2(620, 1230), Vector2(1950, 1230)]
	for i in 4:
		var def: String = DEFS[i]
		var wh := Vector2(Comp13.blds[def].foot)
		_ground(-wh * 0.5, wh, Color(0.95, 0.85, 0.2, 0.55), spots[i])
		_ground(-wh * 0.5 + Vector2(wh.x, 0), Vector2(0.4, wh.y), Color(1.0, 0.2, 0.1, 0.9), spots[i])   # the +x end (doors)
		_facility(def, Vector2.ZERO, spots[i], {"tier": 1}, {}, mod)
		_man("rifleman", Vector2(wh.x * 0.5 + 2.0, -1.5), 0, spots[i], mod)
		_man("mbt", Vector2(wh.x * 0.5 + 2.5, 1.5), 0, spots[i], mod)
		_man("rifleman", Vector2(-wh.x * 0.5 + 1.0, wh.y * 0.5 + 0.5), 2, spots[i], mod)
		_man("mbt", Vector2(-wh.x * 0.5 - 1.5, 0.0), 0, spots[i], mod)
		texts.append([spots[i] + Vector2(-120, 330), "%s %d x %d, view %d%s; red = +x end" % [def, wh.x, wh.y, v, ", night" if night else ""]])


func _states_page(def: String, v: int) -> void:
	ViewUtil.view_facing = v
	mv.fac_atmo7.n = 0.0
	var b: Dictionary = Comp13.blds[def]
	var asks: Array = []       # [label, x, e, night]
	if b.has("pad_variants"):
		for dmg in [1.0, 0.4]:
			for p in [3, 2, 1, 0]:
				asks.append(["pads %d hp %.1f" % [p, dmg], {"pads": p}, {"hp": dmg}, false])
		asks.append(["site", {}, {"built": false, "progress": 0.5}, false])
	elif b.has("state_names"):
		for n in [false, true]:
			for tier in [1, 2, 3]:
				for s in b.state_names:
					asks.append(["%s t%d%s" % [s, tier, " night" if n else ""], {"st": s, "tier": tier}, {}, n])
				asks.append(["damaged t%d%s" % [tier, " night" if n else ""], {"tier": tier}, {"hp": 0.4}, n])
		for p in [0.1, 0.5, 0.9]:
			asks.append(["build %.1f" % p, {}, {"built": false, "progress": p}, false])
	else:
		var top := 3 if b.cells.has("idle_l3") else 2
		for p in [0.0, 0.4, 0.99]:
			asks.append(["construct %.1f" % p, {}, {"built": false, "progress": p}, false])
		for lv in range(1, top + 1):
			asks.append(["idle l%d" % lv, {}, {"level": lv}, false])
			asks.append(["damaged l%d" % lv, {}, {"level": lv, "hp": 0.4}, false])
			asks.append(["burning l%d" % lv, {}, {"level": lv, "hp": 0.1}, false])
			asks.append(["ruin l%d" % lv, {"ruin": lv}, {}, false])
			for s in ["doors", "ramp", "lift", "hatch", "service"]:
				if b.cells.has("%s_l%d" % [s, lv]):
					asks.append(["%s l%d" % [s, lv], {"st": s, "k": 0.6}, {"level": lv}, false])
			if lv < top:
				asks.append(["up l%d" % lv, {"up": 0.5}, {"level": lv}, false])
			if b.cells.has("line1_picket"):
				asks.append(["lines l%d" % lv, {"lines": [[1, "breaker", 0.9], [2, "picket", 0.5]] if lv == 3 else [[1, "skyward", 0.6]]}, {"level": lv}, false])
	var cols := 3 if b.has("pad_variants") else (9 if b.has("state_names") else 7)
	var cell := Vector2(960, 620) if b.has("pad_variants") else (Vector2(760, 600) if b.has("state_names") else Vector2(470, 440))
	var rows := ceili(float(asks.size()) / cols)
	_scale(minf(1600.0 / (cols * cell.x), 1000.0 / (rows * cell.y)))
	for i in asks.size():
		var at0 := (Vector2(i % cols, i / cols) + Vector2(0.5, 0.58)) * cell
		mv.fac_atmo7.n = 1.0 if asks[i][3] else 0.0
		_ground(-Vector2(b.foot) * 0.5, Vector2(b.foot), Color(0.95, 0.85, 0.2, 0.5), at0)
		if asks[i][3]:      # its own patch of night ground: the page itself is by day
			_ground(-Vector2(b.foot) * 0.5 - Vector2.ONE, Vector2(b.foot) + Vector2(2, 2), bg * NIGHT_TINT, at0)
		if asks[i][1].has("ruin"):
			comp.wreck(self, {"def": def, "level": asks[i][1].ruin}, 900000 + i, at0, at0, TEAM, Color.WHITE, 0, 20.0)
		else:
			_facility(def, Vector2.ZERO, at0, asks[i][1], asks[i][2], NIGHT_TINT if asks[i][3] else Color.WHITE)
		texts.append([at0 + Vector2(-cell.x * 0.45, cell.y * 0.38), asks[i][0]])


func _units_page(tier3: bool) -> void:
	ViewUtil.view_facing = 0
	_scale(1.25)
	var y := 40.0
	for def in Comp13.units:
		var x0 := 60.0
		texts.append([Vector2(4, y - 26), def])
		_man("rifleman", Vector2.ZERO, 0, Vector2(x0 - 30, y + 14), Color.WHITE)
		for st in ["idle", "move", "fire", "fire_aux", "brace", "jam", "launch", "repair", "death", "wreck"]:
			if not Comp13.units[def].cells.has(st):
				x0 += 118.0
				continue
			var c: Dictionary = Comp13.units[def].cells[st]
			for r in ([0, 5] if st != "idle" else [0, 2, 5]):
				var p: Dictionary = comp.pick(c, int(c.frames) / 2, Comp13.row_index(c.rows, r), TEAM, true)
				if not p.is_empty():
					_push(0, y, Comp13.PAGE + int(p.rec.page), p.src, Vector2(x0, y + 14) + p.off, p.size, Color.WHITE)
				for o in (c.over if tier3 else {}):
					var q: Dictionary = comp.pick(c, int(c.frames) / 2, Comp13.row_index(c.rows, r), TEAM, true, o)
					if not q.is_empty():
						_push(0, y, Comp13.PAGE + int(q.rec.page), q.src, Vector2(x0, y + 14) + q.off, q.size, Color.WHITE)
				x0 += 50.0 if st == "idle" else 59.0
			texts.append([Vector2(x0 - 110, y + 34), st])
		y += 86.0


func _draw() -> void:
	for m in marks:
		draw_colored_polygon(m[0], m[1])
	for i in items:
		if i[2] is Texture2D:
			draw_texture_rect_region(i[2], Rect2(i[4], i[5]), i[3], i[6])
		else:
			comp.draw(self, i[2], Rect2(i[4], i[5]), i[3], i[6])
	var f := ThemeDB.fallback_font
	for t in texts:
		draw_string(f, t[0], t[1], HORIZONTAL_ALIGNMENT_LEFT, -1, int(14.0 / scale.x) if scale.x < 1.0 else 11)
