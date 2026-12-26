extends SceneTree
## G13 slice 3 LIFE-01a art: the life floors (water plant, medicine lab, hydroponics, life support, commons, residential quarters) as game layers, cut from their
## design scripts (g13_life_{water,medicine,hydro,support,commons,residential}.gd on g13_life_kit.gd). Nothing is redrawn: every layer is made of
## pixels of the scripts' own render, so the layers put back together are that render (--verify compares them).
##   godot --headless --path . -s tools/art/g13_life_sprites.gd -- --type=water|medicine|hydro|support|commons|residential [--look=work,idle,..]
##   godot --headless --path . -s tools/art/g13_life_sprites.gd -- --verify --type=water [--out=<abs dir>]
##   godot --headless --path . -s tools/art/g13_life_sprites.gd -- --type=water --out=<abs dir> --peek=<look>:<first>:<last>:<step>[:x:y:z:w:h] ..
##     (whole renders with every post filled, for looking at; nothing is exported)
## Per look (work, idle, input, nocrew, power, damaged, build1..3), in assets/art/g13_life/<type>/:
##   <look>.png        the whole floor at rest: no workers, stores empty. Drawn in the floor pass
##   <look>_a.png/.bin the atlas (16 px tiles, each kept once) and the quads of its layers:
##     still    what stands on the floor, cut by depth (one band a tile of x + y), so vehicles and squads go between
##     store / storew   steps 1-4 of the floor's store and of its second one (hydroponics' water, life support's hot water) over the empty one
##     motion   the machines (work), the blinking lamps (input), fire and smoke (damaged), the fan at night (residential, idle), 8 frames a second
##     crewN    post N's worker with everything that worker moves (work, 18 s); one waiting figure (idle, input)
## Bands: 0.. = x + y of the surface in tiles; -1 = lies on the floor (drawn in the floor pass, under every unit).
const K = preload("res://tools/art/g13_life_kit.gd")
const M = K.M
const P = K.P
const C = K.C
const T := 16
const ATLAS_W := 2048
const LOOPF := 144                 # frames of a worker's 18 s loop
const LOOKS := ["work", "idle", "input", "nocrew", "power", "damaged", "build1", "build2", "build3"]
const FILES := {"water": "water_plant", "medicine": "medicine_lab", "hydro": "hydroponics", "support": "life_support", "commons": "commons", "residential": "residential"}
## looks: only those the simulation can ask for (Life13 never holds these floors for want of input or a full store).
## Frames after which the machines repeat, with the crops each layer is cut from: [x, y, z m, width, height]. walls / open: hall tiles [x, y, w, h]
## _blocked shuts (glass walls, the brine pit) or leaves open (beside the lift, the way to the stairs and the posts) whatever stands there.
const DEFS := {
	"water": {"walls": [[18, 12, 2, 2]], "open": [[5, 0, 1, 5], [3, 8, 1, 1], [8, 11, 1, 1], [9, 12, 1, 1], [11, 13, 1, 1]],
		"motion": 48, "store": [6.0, 10.5, 3.4, 210, 170], "crew": [[11.8, 3.5, 1.2, 150, 110], [16.2, 8.85, 1.0, 130, 100], [8.75, 12.1, 1.0, 170, 110],
		[18.1, 9.85, 1.0, 140, 130], [11.6, 13.2, 1.0, 90, 80]]},
	"medicine": {"walls": [[8, 7, 12, 1], [6, 7, 1, 2], [7, 10, 1, 1]], "open": [[5, 0, 1, 5], [8, 0, 1, 1], [7, 8, 2, 1], [9, 9, 1, 1], [13, 13, 1, 1]],
		"motion": 144, "store": [17.6, 12.0, 1.3, 210, 170], "crew": [[10.0, 4.4, 1.2, 190, 170], [11.7, 3.1, 1.4, 110, 84], [10.2, 9.1, 1.8, 130, 130],
		[12.75, 9.2, 1.9, 140, 130], [18.4, 10.0, 1.2, 230, 170], [15.0, 12.7, 1.1, 120, 90]]},
	"hydro": {"open": [[5, 0, 1, 5], [4, 10, 2, 1], [15, 12, 4, 1]],
		"motion": 48, "store": [5.78, 7.58, 1.2, 120, 110], "storew": [17.2, 8.4, 1.9, 120, 110], "crew": [[10.4, 12.9, 2.4, 120, 130], [6.05, 10.55, 1.0, 170, 120],
		[6.55, 4.75, 1.9, 130, 130], [18.1, 12.0, 1.0, 140, 110], [2.6, 12.4, 1.0, 260, 150]]},
	# life support: the control board stands across the tiles 4-5, 12; open: along the bottle bank, and over the yellow steps to the control position
	"support": {"looks": ["work", "nocrew", "power", "damaged", "build1", "build2", "build3"], "walls": [[4, 12, 2, 1]],
		"open": [[5, 0, 1, 5], [11, 10, 6, 1], [11, 11, 1, 1], [9, 12, 3, 1]],
		"motion": 48, "store": [13.45, 9.5, 1.3, 170, 130], "storew": [18.2, 8.6, 2.9, 170, 190], "crew": [[14.65, 3.6, 1.2, 180, 140], [15.0, 9.85, 1.2, 230, 170],
		[7.9, 12.2, 1.4, 230, 170]]},
	# commons: half walls, glass and tables are thinner than a tile, so the tiles are set by hand: a walker steps from tile middle to tile middle, and
	# no such step may cross one of them. Canteen aisles x 13, 17, 19 and the row y 7; classroom aisle x 9; the way in to the kitchen (5, 9);
	# the hall's ways in between its planters at x 11, 14 and 18-19. Row y 0 stays open for loads from a portal in the north wall.
	"commons": {"looks": ["work", "nocrew", "power", "damaged", "build1", "build2", "build3"],
		"walls": [[6, 1, 3, 4], [10, 1, 1, 4], [12, 2, 2, 1], [15, 1, 1, 2], [12, 3, 1, 1], [14, 3, 2, 1], [17, 1, 2, 1], [17, 3, 1, 1], [19, 3, 1, 1], [12, 4, 2, 1], [15, 4, 3, 1],
			[6, 7, 4, 1], [6, 8, 1, 1], [5, 10, 1, 4], [6, 11, 3, 1], [10, 7, 1, 7], [12, 8, 1, 6], [14, 8, 3, 6], [18, 8, 1, 6]],
		"open": [[0, 0, 20, 1], [5, 1, 1, 9], [9, 1, 1, 4], [11, 1, 1, 4], [12, 1, 3, 1], [14, 2, 1, 1], [16, 1, 1, 3], [13, 3, 1, 1], [18, 3, 1, 1], [14, 4, 1, 1], [18, 4, 2, 1], [19, 1, 1, 2], [17, 2, 2, 1],
			[6, 9, 4, 1], [9, 10, 1, 2], [9, 8, 1, 1], [11, 7, 9, 1], [11, 8, 1, 6], [13, 8, 1, 6], [17, 8, 1, 6], [19, 8, 1, 6], [6, 12, 4, 1]],
		"motion": 48, "crew": [[9.0, 9.0, 1.2, 180, 140], [9.85, 8.35, 1.2, 150, 130], [7.35, 11.6, 1.2, 190, 140], [7.9, 1.0, 1.4, 200, 140]]},
	# residential quarters: no posts, `idle` is the night picture. Thin walls and racks, so the tiles are set by hand as in the commons: only what is
	# listed in "open" stays open. Cabin corridors y 1 and 3, aisles in front of rack rows 1 and 3 (y 8, 10; rows 2 and 4 by a straight line from x 13),
	# basins y 8, laundry y 12. Row y 0 stays open for loads from a portal in the north wall although the first cabins' backs reach into it.
	"residential": {"looks": ["work", "idle", "power", "damaged", "build1", "build2", "build3"], "walls": [[0, 0, 20, 14]],
		"open": [[0, 0, 20, 1], [0, 1, 5, 4], [0, 5, 1, 7], [1, 9, 2, 3], [5, 1, 15, 1], [5, 2, 2, 1], [5, 3, 15, 1], [5, 4, 2, 1], [19, 2, 1, 1], [19, 4, 1, 1], [0, 5, 20, 2],
			[0, 7, 7, 2], [13, 7, 1, 7], [9, 8, 11, 1], [3, 9, 1, 3], [6, 9, 1, 1], [5, 10, 4, 1], [14, 10, 6, 1], [4, 11, 2, 1], [8, 11, 1, 3],
			[10, 11, 1, 1], [6, 12, 1, 1], [10, 12, 9, 1], [4, 13, 4, 1]],
		"motion": 48, "night": [16, [0.78, 13.505, 1.15, 90, 90]], "crew": []},
}

var _type := ""
var _spec: Dictionary
var _def: Dictionary
var _bg := {}
var _dir := ""


func _init() -> void:
	var looks: Array = []
	var verify := false
	var only_manifest := false
	var cover := false
	var out := ""
	var peeks: Array = []
	for a in OS.get_cmdline_user_args():
		var s := String(a)
		if s.begins_with("--type="):
			_type = s.substr(7)
		elif s.begins_with("--look="):
			looks = Array(s.substr(7).split(","))
		elif s == "--manifest":
			only_manifest = true
		elif s == "--cover":
			cover = true
		elif s == "--verify":
			verify = true
		elif s.begins_with("--out="):
			out = s.substr(6)
		elif s.begins_with("--peek="):
			peeks.append(s.substr(7).split(":"))
	_spec = load("res://tools/art/g13_life_%s.gd" % _type).spec()
	_def = DEFS[_type]
	if looks.is_empty():
		looks = _def.get("looks", LOOKS)
	_dir = ProjectSettings.globalize_path("res://assets/art/g13_life/%s/" % FILES[_type])
	DirAccess.make_dir_recursive_absolute(_dir)
	K.set_canvas(_spec)
	K._load_art()
	K.GAME = true
	if cover:   # for setting DEFS walls and open: the shares _blocked judges by
		var n := _cover()
		for y in 14:
			print("COVER %s %2d %s" % [_type, y, " ".join(PackedStringArray(range(20).map(func(x): return "%2d" % n[y * 20 + x])))])
		quit()
		return
	for p in peeks:
		_peek(p, out)
	if not peeks.is_empty():
		quit()
		return
	if only_manifest:
		looks = []
	var blocked := _blocked()   # before any look is drawn: the scripts keep what the last look left standing
	for look in looks:
		if verify:
			_verify(String(look), out)
		else:
			_export(String(look))
	if not verify:
		_manifest(blocked)
	quit()


# ---------------------------------------------------------------- rendering
static func _mask(n: int, on: Array) -> Array:
	return range(n).map(func(i): return on.has(i))


## One moment (frame f of 8 a second) inside rect r of the kit's canvas: {px: PackedInt32Array, band: PackedInt32Array, size}.
## crew = the posts that have a worker, store / storew = levels 0..1.
func _shot(look: String, f: int, r: Rect2i, crew: Array, store: float, storew := 0.0) -> Dictionary:
	var stage := int(look.substr(5)) if look.begins_with("build") else 4
	var state := "build" if stage < 4 else look
	var loop_s := float(_spec.get("worker_s", 18.0))
	var loop_f := loop_s * 8.0
	var wph := fposmod(float(f) / loop_f, 1.0)
	var ph := fposmod(float(f) / loop_f * loop_s / 6.0, 1.0)
	K.LSTATE = state
	K.BSTAGE = stage
	K.WPH = wph
	K.PH = ph
	K.CREW = _mask(int((_spec.cycles as Array).size()), crew)
	K.STORE = store
	K.STORE_W = storew
	if not _bg.has(look):
		var empty := _spec.duplicate()
		empty["hall"] = func(_S: Array) -> void: pass
		_bg[look] = K.build(empty, 0.11).img
		K.PH = ph
	K.SIGNS = []
	K.BRIGHT = []
	var keep := [K.ORG, K.CW, K.CH]
	var g := r.grow(6)
	K.ORG = (keep[0] as Vector2) - Vector2(g.position)
	K.CW = g.size.x
	K.CH = g.size.y
	K.CLIPS = [Rect2(-70, -70, g.size.x + 140, g.size.y + 170)]
	var base: Image = Image.create(g.size.x, g.size.y, false, Image.FORMAT_RGBA8)
	base.fill(K.VOID)
	var in_ := g.intersection(Rect2i(Vector2i.ZERO, (_bg[look] as Image).get_size()))
	base.blit_rect(_bg[look], in_, in_.position - g.position)
	var img: Image = base.duplicate()
	var band := _scene(img, [])
	if not K.SIGNS.is_empty():
		var calls: Array = K.SIGNS.duplicate()
		var bright: Array = K.BRIGHT.duplicate()
		var plain: Image = img.duplicate()
		K.light(img, _spec, state, stage)
		var lit: Image = base.duplicate()
		var band2 := _scene(lit, calls)
		K.BRIGHT = bright
		_signs(img, plain, lit, band, band2)
	else:
		K.light(img, _spec, state, stage)
	K.CLIPS = []
	K.ORG = keep[0]
	K.CW = keep[1]
	K.CH = keep[2]
	# cut the margin off
	var cut := img.get_region(Rect2i(Vector2i(6, 6), r.size))
	cut.convert(Image.FORMAT_RGBA8)
	var bo := PackedInt32Array()
	for y in r.size.y:
		var i := (y + 6) * g.size.x + 6
		bo.append_array(band.slice(i, i + r.size.x))
	return {"px": cut.get_data().to_int32_array(), "band": bo, "size": r.size}


## The hall scene (with the lit signs in `extra`) over img; returns the depth band of every pixel (-1 = floor).
func _scene(img: Image, extra: Array) -> PackedInt32Array:
	K._labels = []
	K._T = M.pose(K.ORG, 0.0)
	var S: Array = []
	(_spec.hall as Callable).call(S)
	for c in extra:
		(c as Callable).call(S)
	K._prune(S, K.CLIPS[0])
	var cv = P.Canvas.new(K.CW, K.CH)
	M.shadow(cv, S, K.ORG)
	var zb := _render_z(cv, S, K.ORG, 3)
	var w: int = K.CW
	var h: int = K.CH
	var out := PackedInt32Array()
	out.resize(w * h)
	out.fill(-1)
	for y in h:
		var dy := (float(y) + 0.5 - K.ORG.y)
		var o := y * w
		for i in range(o, o + w):
			var d := zb[i]
			if d > -1.0e8:
				out[i] = clampi(int((d + 0.05102 * dy) / 3.2659), 0, 34)
	_selout(cv, out)
	K._blit(img, cv.img, Vector2.ZERO)
	return out


## M.render_z, handing out its depth buffer.
static func _render_z(cv, S: Array, o: Vector2, seed: int) -> PackedFloat32Array:
	for pt in S:
		pt["c"] = pt.sum / float(maxi(1, pt.n))
	var order := S.duplicate()
	order.sort_custom(func(x, y):
		if float(x.layer) != float(y.layer):
			return float(x.layer) < float(y.layer)
		return M._depth(x.c) + float(x.bias) < M._depth(y.c) + float(y.bias))
	var zb := PackedFloat32Array()
	zb.resize(int(cv.w) * int(cv.h))
	zb.fill(-1.0e9)
	var sp0 := P.speckle(0.03, seed)
	var ox := int(o.x)
	var oy := int(o.y)
	var sp := func(x: int, y: int, c: Color) -> Color: return sp0.call(x - ox + 4096, y - oy + 4096, c)
	var late: Array = []
	M._ids = PackedInt32Array()
	M._ids.resize(zb.size())
	M._ids.fill(-1)
	var multi := false
	for pt in order:
		if float(pt.layer) >= 0.0 or pt.has("draw"):
			continue
		for fc in pt.f:
			M._fill(cv, fc, o, sp)
		for d in pt.dec:
			M._dec(cv, d, o)
	for n in order.size():
		var pt: Dictionary = order[n]
		if float(pt.layer) < 0.0 and not pt.has("draw"):
			continue
		M._zid = int(pt.get("obj", 0))
		if pt.has("draw"):
			M._zid = 1000 + n
			multi = true
			M._sprite_z(cv, zb, pt, o)
			continue
		if M._zid != 0:
			multi = true
		var fs: Array = []
		for fc in pt.f:
			if (fc.n as Vector3).dot(M.VIEW) > 0.015:
				fs.append(fc)
		fs.sort_custom(func(x, y): return M._depth(x.c) < M._depth(y.c))
		for fc in fs:
			M._fill_z(cv, zb, fc, o, sp)
		for d in pt.dec:
			if d.n != Vector3.ZERO and (d.n as Vector3).dot(M.VIEW) <= 0.015:
				continue
			if (d.col as Color).a < 0.98:
				late.append(d)
			else:
				M._dec_z(cv, zb, d, o, true)
	if multi:
		M._edges(cv, zb)
	late.sort_custom(func(x, y): return M._dmid(x) < M._dmid(y))
	M._zid = 0
	for d in late:
		M._dec_z(cv, zb, d, o, false)
	return zb


## C.selout (the dark outline round every shape), on the alpha bytes so empty floor costs little; an outline pixel gets the
## band of the shape it belongs to.
static func _selout(cv, band: PackedInt32Array) -> void:
	var src: Image = (cv.img as Image).duplicate()
	src.convert(Image.FORMAT_RGBA8)
	var a := src.get_data()
	var w: int = cv.w
	var h: int = cv.h
	for y in h:
		var i := y * w * 4 + 3
		for x in w:
			if a[i] < 153:
				var r := x + 1 < w and a[i + 4] >= 153
				var dn := y + 1 < h and a[i + w * 4] >= 153
				var le := x > 0 and a[i - 4] >= 153
				var up := y > 0 and a[i - w * 4] >= 153
				if r or dn or le or up:
					var here: Color = cv.img.get_pixel(x, y)
					var lit := Color(0, 0, 0, 0)
					if r:
						lit = src.get_pixel(x + 1, y)
					elif dn:
						lit = src.get_pixel(x, y + 1)
					var dark := le or up
					var col: Color = C.OUTLINE
					if lit.a > 0.0 and not dark:
						col = P.mix(C._tone(lit, 0.42, C.COLD, 0.12, 0.08), C.OUTLINE, 0.3)
						col.a = 1.0
					cv.img.set_pixel(x, y, here.blend(col))
					var n := y * w + x
					var b := band[n]
					for q in [[r, 1], [dn, w], [le, -1], [up, -w]]:
						if q[0]:
							b = maxi(b, band[n + int(q[1])])
					band[n] = b
			i += 4


## K.compose's sign pass: pixels a lit sign really shows are taken from the lit scene, its shadow stays in the dimmed one.
static func _signs(img: Image, plain: Image, lit: Image, band: PackedInt32Array, band2: PackedInt32Array) -> void:
	var a := plain.get_data().to_int32_array()
	var b := lit.get_data().to_int32_array()
	var w := img.get_width()
	for n in a.size():
		if a[n] == b[n]:
			continue
		var x := n % w
		var y := n / w
		var c3 := lit.get_pixel(x, y)
		var p0 := plain.get_pixel(x, y)
		if c3.r <= p0.r and c3.g <= p0.g and c3.b <= p0.b and c3.v > 0.12:
			var o := img.get_pixel(x, y)
			img.set_pixel(x, y, Color(o.r * c3.r / maxf(0.01, p0.r), o.g * c3.g / maxf(0.01, p0.g), o.b * c3.b / maxf(0.01, p0.b)))
		else:
			img.set_pixel(x, y, c3)
			band[n] = band2[n]


# ---------------------------------------------------------------- layers
var _tiles: Array = []          # PackedByteArray of every atlas tile
var _seen := {}                 # tile bytes' hash -> [indices]


func _tile_id(t: PackedInt32Array) -> int:
	var b := t.to_byte_array()
	var key := hash(b)
	for i in _seen.get(key, []):
		if _tiles[i] == b:
			return i
	if not _seen.has(key):
		_seen[key] = []
	_seen[key].append(_tiles.size())
	_tiles.append(b)
	return _tiles.size() - 1


## Adds what differs between shot b and shot a (null: everything that stands on the floor) to frame `f` of a layer.
## `at` = the shot's corner inside the crop. A pixel goes to the nearer band of its old and new surface.
func _add(layer: Dictionary, f: int, a, b: Dictionary, at: Vector2i) -> void:
	var w: int = b.size.x
	var h: int = b.size.y
	var pb: PackedInt32Array = b.px
	var bb: PackedInt32Array = b.band
	var pa: PackedInt32Array = a.px if a != null else PackedInt32Array()
	var ba: PackedInt32Array = a.band if a != null else PackedInt32Array()
	var cells := {}                 # Vector3i(tile x, tile y, band) -> pixels
	for y in h:
		var o := y * w
		if a != null and pa.slice(o, o + w) == pb.slice(o, o + w):
			continue
		for x in w:
			var i := o + x
			var bd := bb[i]
			if a == null:
				if bd < 0:
					continue
			else:
				if pa[i] == pb[i]:
					continue
				bd = maxi(bd, ba[i])
			var cx := x + at.x
			var cy := y + at.y
			var key := Vector3i(cx / T, cy / T, bd)
			if not cells.has(key):
				var nw := PackedInt32Array()
				nw.resize(T * T)
				cells[key] = nw
			cells[key][(cy % T) * T + cx % T] = pb[i]
	for key in cells:
		var per: Array = layer.bands.get(key.z, [])
		if per.is_empty():
			for k in int(layer.frames):
				per.append(PackedInt32Array())
			layer.bands[key.z] = per
		var id := _tile_id(cells[key])
		var q: PackedInt32Array = per[f]   # a packed array out of an Array is a copy
		q.append_array(PackedInt32Array([id, key.x, key.y]))
		per[f] = q


static func _layer(frames: int, hz := 8.0) -> Dictionary:
	return {"frames": frames, "hz": hz, "bands": {}}


func _rect(c: Array) -> Rect2i:
	var p := K.iso(float(c[0]), float(c[1]), float(c[2]) * 9.8)
	return Rect2i(int(p.x) - int(c[3]) / 2, int(p.y) - int(c[4]) / 2, int(c[3]), int(c[4])).intersection(K.CROP)


## The store of a look at rest: idle means full.
static func _rest(look: String) -> float:
	return 1.0 if look == "idle" else 0.0


func _export(look: String) -> void:
	var t0 := Time.get_ticks_msec()
	_tiles = []
	_seen = {}
	var full: Rect2i = K.CROP
	var layers := {}
	var rest := _shot(look, 0, full, [], _rest(look))
	print("LIFEX %s %s one full shot %d ms" % [_type, look, Time.get_ticks_msec() - t0])
	Image.create_from_data(full.size.x, full.size.y, false, Image.FORMAT_RGBA8, (rest.px as PackedInt32Array).to_byte_array()).save_png(_dir + look + ".png")
	layers["still"] = _layer(1)
	_add(layers.still, 0, null, rest, Vector2i.ZERO)
	if not look.begins_with("build"):
		for s in ["store", "storew"]:
			if not _def.has(s) or (s == "store" and look == "idle"):
				continue
			var r := _rect(_def[s])
			var a := _shot(look, 0, r, [], _rest(look))
			layers[s] = _layer(5)
			for k in range(1, 5):
				_add(layers[s], k, a, _shot(look, 0, r, [], k * 0.25 if s == "store" else _rest(look), k * 0.25 if s == "storew" else 0.0), r.position - full.position)
	var n: int = {"work": int(_def.motion), "input": 2, "damaged": 48}.get(look, 0)
	if n > 0:
		layers["motion"] = _layer(n, 8.0 if look != "input" else 8.0 / 6.0)
		for f in n:
			_add(layers.motion, f, rest, _shot(look, f if look != "input" else f * 6, full, [], _rest(look)), Vector2i.ZERO)
			if f % 12 == 0:
				print("LIFEX %s %s motion %d tiles %d  %d s" % [_type, look, f, _tiles.size(), (Time.get_ticks_msec() - t0) / 1000])
	if look == "idle" and _def.has("night"):
		var rn := _rect(_def.night[1])
		var still := _shot(look, 0, rn, [], 1.0)
		layers["motion"] = _layer(int(_def.night[0]))
		for f in int(_def.night[0]):
			_add(layers.motion, f, still, _shot(look, f, rn, [], 1.0), rn.position - full.position)
	if look in ["work", "idle", "input"]:
		for j in _def.crew.size():
			var r2 := _rect(_def.crew[j])
			var frames := LOOPF if look == "work" else 1
			var ly := _layer(frames)
			var bases := {}
			for f in frames:
				var k := f % int(_def.motion)
				if not bases.has(k):
					bases[k] = _shot(look, k, r2, [], _rest(look))
				_add(ly, f, bases[k], _shot(look, f, r2, [j], _rest(look)), r2.position - full.position)
			layers["crew%d" % j] = ly
			print("LIFEX %s %s crew %d tiles %d  %d s" % [_type, look, j, _tiles.size(), (Time.get_ticks_msec() - t0) / 1000])
	_save(look, layers)
	print("LIFEX %s %s done: %d tiles, %d s" % [_type, look, _tiles.size(), (Time.get_ticks_msec() - t0) / 1000])


## The atlas and the quads: per layer and band one PackedInt32Array a frame, [tile, x, y] in tiles of the crop.
func _save(look: String, layers: Dictionary) -> void:
	var cols := ATLAS_W / T
	var rows := maxi(1, (_tiles.size() + cols - 1) / cols)
	var img := Image.create(ATLAS_W, rows * T, false, Image.FORMAT_RGBA8)
	for i in _tiles.size():
		img.blit_rect(Image.create_from_data(T, T, false, Image.FORMAT_RGBA8, _tiles[i]), Rect2i(0, 0, T, T), Vector2i(i % cols, i / cols) * T)
	img.save_png(_dir + look + "_a.png")
	var fa := FileAccess.open(_dir + look + "_a.bin", FileAccess.WRITE)
	fa.store_buffer(var_to_bytes(layers).compress(FileAccess.COMPRESSION_ZSTD))
	fa.close()
	var raw := FileAccess.open(_dir + look + "_a.len", FileAccess.WRITE)
	raw.store_string(str(var_to_bytes(layers).size()))
	raw.close()


## How much of every hall tile is under a thing between knee and head height (0.4-1.8 m), in 64ths, 20 a row: the boxes and upright cylinders the
## script draws, and every face of its solids (tubes and vessels lying down record no box).
func _cover() -> PackedInt32Array:
	K.LSTATE = "work"
	K.BSTAGE = 4
	K.PH = 0.1
	K.WPH = 0.0
	K.CREW = _mask(int((_spec.cycles as Array).size()), [])
	K.SIGNS = []
	K.BRIGHT = []
	K.REC = []
	K.REC_ON = true
	K.CLIPS = []
	K._labels = []
	K._T = M.pose(K.ORG, 0.0)
	var S: Array = []
	(_spec.hall as Callable).call(S)
	K.REC_ON = false
	var hit := {}
	for b in K.REC:
		if b[4] < 1.8 and b[5] > 0.4:
			for y in range(int(ceilf(b[2] * 8.0 - 0.5)), int(ceilf(b[3] * 8.0 - 0.5))):
				for x in range(int(ceilf(b[0] * 8.0 - 0.5)), int(ceilf(b[1] * 8.0 - 0.5))):
					hit[Vector2i(x, y)] = true
	for pt in S:
		if float(pt.layer) < 0.0 or pt.has("draw"):
			continue
		for fc in pt.f:
			var q: Array = fc.w
			var n := q.size()
			for i in range(1, n - 1):   # a fan of triangles, sampled finer than the eighths of a tile
				var a: Vector3 = q[0]
				var u: Vector3 = q[i] - a
				var v: Vector3 = q[i + 1] - a
				var k := clampi(int(ceilf(maxf(u.length(), v.length()) / 0.4)), 1, 60)
				for s in k + 1:
					for t in k + 1 - s:
						var p := a + u * (float(s) / k) + v * (float(t) / k)
						if p.z > 0.4 and p.z < 1.8:
							hit[Vector2i(int(floorf(p.x * 2.0)), int(floorf(p.y * 2.0)))] = true
	var out := PackedInt32Array()
	out.resize(280)
	for c in hit:
		if c.x >= 0 and c.y >= 0 and c.x < 160 and c.y < 112:
			out[c.y / 8 * 20 + c.x / 8] += 1
	return out


## The tiles a vehicle or squad cannot cross: a quarter of the tile or more under a machine, and the glass walls (DEFS "walls"), without the
## tiles that must stay open (DEFS "open").
func _blocked() -> Array:
	var n := _cover()
	var out: Array = []
	for y in 14:
		for x in 20:
			var at := [x, y]
			if (n[y * 20 + x] >= 16 or _in(_def.get("walls", []), at)) and not _in(_def.get("open", []), at):
				out.append(at)
	return out


static func _in(rects: Array, c: Array) -> bool:
	return rects.any(func(r): return c[0] >= r[0] and c[0] < r[0] + r[2] and c[1] >= r[1] and c[1] < r[1] + r[3])


func _manifest(blocked: Array) -> void:
	var looks := {}
	for look in LOOKS:
		if FileAccess.file_exists(_dir + look + "_a.bin"):
			looks[look] = {"ground": look + ".png", "atlas": look + "_a.png", "quads": look + "_a.bin", "bytes": int(FileAccess.get_file_as_string(_dir + look + "_a.len"))}
	var o: Vector2 = K.ORG - Vector2(K.CROP.position)
	var man := {"type": FILES[_type], "tile": T, "size": [K.CROP.size.x, K.CROP.size.y], "origin": [int(o.x), int(o.y)], "posts": _def.crew.size(),
		"looks": looks, "blocked": blocked, "source": "tools/art/g13_life_sprites.gd from g13_life_%s.gd" % _type}
	var scr: GDScript = load("res://tools/art/g13_life_%s.gd" % _type)
	if _type == "commons":   # [x, y, looks (0 north, 1 south), way x, way y, room]: g13_life_commons_parts.gd seats()
		man["seats"] = scr.seats().map(func(s): return s.map(func(v): return v if v is String else snappedf(float(v), 0.001)))
	if _type == "residential":   # g13_life_residential.gd doors(), berths(), places()
		for k in ["doors", "berths", "places"]:
			man[k] = scr.call(k).map(func(s): return s.map(func(v): return v if v is String else snappedf(float(v), 0.001)))
	var fa := FileAccess.open(_dir + "manifest.json", FileAccess.WRITE)
	fa.store_string(JSON.stringify(man, "\t"))
	fa.close()


## Saves frames first..last of a look as they are drawn, whole or cut to a crop [x, y, z m, width, height].
func _peek(p: PackedStringArray, out: String) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var r: Rect2i = K.CROP
	if p.size() > 4:
		r = _rect([p[4], p[5], p[6], p[7], p[8]])
	var all: Array = range(_def.crew.size()) if p[0] in ["work", "idle", "input"] else []
	for f in range(int(p[1]), int(p[2]) + 1, int(p[3])):
		var a := _shot(p[0], f, r, all, 1.0 if p[0] == "idle" else 0.5, 0.5 if _def.has("storew") else 0.0)
		Image.create_from_data(r.size.x, r.size.y, false, Image.FORMAT_RGBA8, (a.px as PackedInt32Array).to_byte_array()).save_png(
			out.path_join("%s_%s_%s_%03d.png" % [_type, p[0], "all" if p.size() <= 4 else "%s_%s" % [p[4], p[5]], f]))


# ---------------------------------------------------------------- verify
## Puts the layers of a look back together as the game does and counts the pixels that differ from a fresh whole render
## with every post filled and the store at step 2.
func _verify(look: String, out: String) -> void:
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_dir + "manifest.json"))
	var l: Dictionary = man.looks[look]
	var layers: Dictionary = bytes_to_var(FileAccess.get_file_as_bytes(_dir + String(l.quads)).decompress(int(l.bytes), FileAccess.COMPRESSION_ZSTD))
	var ground := Image.load_from_file(_dir + String(l.ground))
	ground.convert(Image.FORMAT_RGBA8)
	var atlas := Image.load_from_file(_dir + String(l.atlas))
	var full: Rect2i = K.CROP
	for f in ([0, 31, 77, 118] if look == "work" else [0, 6]):
		var img: Image = ground.duplicate()
		for b in range(-1, 35):
			for name in ["still", "store", "storew", "motion", "crew0", "crew1", "crew2", "crew3", "crew4", "crew5"]:
				if not layers.has(name) or not (layers[name].bands as Dictionary).has(b):
					continue
				var k: int = 2 if String(name).begins_with("store") else (int(f * float(layers[name].hz) / 8.0) % int(layers[name].frames))
				var q: PackedInt32Array = layers[name].bands[b][k]
				for i in range(0, q.size(), 3):
					var src := Rect2i(Vector2i(q[i] % (ATLAS_W / T), q[i] / (ATLAS_W / T)) * T, Vector2i(T, T))
					img.blend_rect(atlas, src, Vector2i(q[i + 1], q[i + 2]) * T)
		var all: Array = range(_def.crew.size()) if look in ["work", "idle", "input"] else []
		var built := not look.begins_with("build")      # a floor still being built has no store layers: its stores are empty
		var want := _shot(look, f, full, all, _rest(look) if look == "idle" or not built else 0.5, 0.5 if _def.has("storew") and built else 0.0)
		var got := img.get_data().to_int32_array()
		var bad := 0
		for i in got.size():
			if got[i] != want.px[i]:
				bad += 1
		print("LIFEX verify %s %s frame %d: %d of %d pixels differ" % [_type, look, f, bad, got.size()])
		if out != "":
			DirAccess.make_dir_recursive_absolute(out)
			img.save_png(out.path_join("%s_%s_%03d.png" % [_type, look, f]))
			Image.create_from_data(full.size.x, full.size.y, false, Image.FORMAT_RGBA8, (want.px as PackedInt32Array).to_byte_array()).save_png(out.path_join("%s_%s_%03d_want.png" % [_type, look, f]))
