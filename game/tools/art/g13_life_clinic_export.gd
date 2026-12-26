extends SceneTree
## G13 slice 3: the clinic wing as game layers (assets/art/g13_life/clinic/), cut from the design script g13_life_clinic.gd in the format of
## g13_life_sprites.gd (life_view13.gd loads it). Nothing is redrawn: every layer is made of pixels of the script's own render.
##   godot --headless --path . -s tools/art/g13_life_clinic_export.gd [-- --look=work,quiet,..] [--manifest]
##   godot --headless --path . -s tools/art/g13_life_clinic_export.gd -- --verify --out=<abs dir>
## The canvas is the wing alone (4 x 3 tiles, origin = its north corner); everything outside it is clear. Layers:
##   <look>.png        the wing at rest: floor, cladding, furniture; no medics, cabinet empty, no door
##   still, store (5 steps: 0, 3, 6, 9, 12 vials), motion (40 frames), crew0 / crew1 (the 30 s loops), as on the life floors
##   doorn / doorw     the doorway, green cross and green way for a wing behind the north / the west wall
##   rockx / rocky     the rock above the cladding on the two back walls, with the look's own light
## Looks: work, quiet (nobody ill), input (no medicine), nocrew, power, damaged, off (switched off), build1..3.
const CL = preload("res://tools/art/g13_life_clinic.gd")
const SP = preload("res://tools/art/g13_life_sprites.gd")
const M = CL.M
const P = CL.P
const T := 16
const ATLAS_W := 2048
const LOOPF := 240                 # frames of the medics' 30 s loops
const MOTION := 40                 # monitors (20), drips (8) and breathing (40) repeat after 5 s
const FIRE := 48
const RECT := Rect2i(224, 96, 304, 240)
const LOOKS := ["work", "quiet", "input", "nocrew", "power", "damaged", "off", "build1", "build2", "build3"]

var _dir := ProjectSettings.globalize_path("res://assets/art/g13_life/clinic/")
var _spec: Dictionary
var _tiles: Array = []
var _seen := {}


func _init() -> void:
	var looks: Array = LOOKS
	var verify := false
	var out := ""
	for a in OS.get_cmdline_user_args():
		var s := String(a)
		if s.begins_with("--look="):
			looks = Array(s.substr(7).split(","))
		elif s == "--manifest":
			looks = []
		elif s == "--verify":
			verify = true
		elif s.begins_with("--out="):
			out = s.substr(6)
	DirAccess.make_dir_recursive_absolute(_dir)
	CL.canvas()
	CL._load_art()
	CL.GAME = true
	_spec = CL.spec()
	for look in looks:
		if verify:
			_verify(String(look), out)
		else:
			_export(String(look))
	if not verify:
		_manifest()
	quit()


# ---------------------------------------------------------------- rendering
## Frame f (8 a second) of a look: {px, band, size}. crew = posts with a medic, door = "" | n | w, fx = with fire and smoke, rock = walls drawn (only for the rock layers).
func _shot(look: String, f: int, crew: Array, store: float, door := "", fx := false) -> Dictionary:
	CL.FX = fx or not look == "damaged"
	var stage := int(look.substr(5)) if look.begins_with("build") else 4
	var state := "build" if stage < 4 else ("work" if look == "quiet" else look)
	CL.LSTATE = state
	CL.QUIET = look == "quiet"
	CL.BSTAGE = stage
	CL.WPH = fposmod(float(f) / LOOPF, 1.0)
	CL.PH = fposmod(float(f) / LOOPF * 5.0, 1.0)
	CL.CREW = [crew.has(0), crew.has(1)]
	CL.STORE = store
	CL.SIDE = door
	CL.SIGNS = []
	CL.BRIGHT = []
	var keep := [CL.ORG, CL.CW, CL.CH]
	var g := RECT.grow(6)
	CL.ORG = (keep[0] as Vector2) - Vector2(g.position)
	CL.CW = g.size.x
	CL.CH = g.size.y
	var base := Image.create(g.size.x, g.size.y, false, Image.FORMAT_RGBA8)
	for y in 3:
		for x in 4:
			CL._blit(base, CL._tile("conc" if stage >= 2 else "rock", x, y), CL.iso(x, y) - Vector2(32, 0), Color.WHITE if stage >= 2 else Color(1.25, 1.2, 1.12))
	var laid: Array = []
	if stage >= 3:
		laid.append_array(CL.slab(0.1, 0.1, 4.0, 3.0, Color8(150, 170, 160), 0.08))
		laid.append_array(CL.slab(2.2, 1.15, 3.7, 2.35, Color8(188, 196, 180), 0.08))
		laid.append_array(CL.slab(0.14, 0.14, 2.05, 0.86, Color8(166, 184, 186), 0.08))
	CL._paint(base, laid + CL.way(door, stage))
	var img := base.duplicate()
	var band := _scene(img, [])
	var clear := _alpha(img)
	if not CL.SIGNS.is_empty():
		var calls: Array = CL.SIGNS.duplicate()
		var bright: Array = CL.BRIGHT.duplicate()
		var plain: Image = img.duplicate()
		CL.shine(img, _spec, state, stage)
		var lit: Image = base.duplicate()
		var band2 := _scene(lit, calls)
		CL.BRIGHT = bright
		SP._signs(img, plain, lit, band, band2)
		var c2 := _alpha(lit)
		for i in clear.size():
			clear[i] = maxi(clear[i], c2[i])
	else:
		CL.shine(img, _spec, state, stage)
	CL.ORG = keep[0]
	CL.CW = keep[1]
	CL.CH = keep[2]
	return _cut(img, clear, band, g)


## What the light may touch: the alpha of the picture before it (the light falls on the whole canvas).
static func _alpha(img: Image) -> PackedByteArray:
	var d := img.get_data()
	var out := PackedByteArray()
	out.resize(d.size() / 4)
	for i in out.size():
		out[i] = d[i * 4 + 3]
	return out


static func _cut(img: Image, alpha: PackedByteArray, band: PackedInt32Array, g: Rect2i) -> Dictionary:
	var d := img.get_data()
	for i in alpha.size():
		d[i * 4 + 3] = alpha[i]
		if alpha[i] == 0:
			d[i * 4] = 0
			d[i * 4 + 1] = 0
			d[i * 4 + 2] = 0
	var cut := Image.create_from_data(g.size.x, g.size.y, false, Image.FORMAT_RGBA8, d).get_region(Rect2i(Vector2i(6, 6), RECT.size))
	var bo := PackedInt32Array()
	for y in RECT.size.y:
		var i := (y + 6) * g.size.x + 6
		bo.append_array(band.slice(i, i + RECT.size.x))
	return {"px": cut.get_data().to_int32_array(), "band": bo, "size": RECT.size}


## As g13_life_sprites.gd _scene: the wing (with the lit signs in `extra`) over img; returns the depth band of every pixel (-1 = floor).
static func _scene(img: Image, extra: Array) -> PackedInt32Array:
	CL._labels = []
	CL._T = M.pose(CL.ORG, 0.0)
	var S: Array = []
	CL._wing(S)
	for c in extra:
		(c as Callable).call(S)
	var cv = P.Canvas.new(CL.CW, CL.CH)
	M.shadow(cv, S, CL.ORG)
	var zb: PackedFloat32Array = SP._render_z(cv, S, CL.ORG, 3)
	var w: int = CL.CW
	var out := PackedInt32Array()
	out.resize(w * int(CL.CH))
	out.fill(-1)
	for y in int(CL.CH):
		var dy := (float(y) + 0.5 - CL.ORG.y)
		for i in range(y * w, (y + 1) * w):
			if zb[i] > -1.0e8:
				out[i] = clampi(int((zb[i] + 0.05102 * dy) / 3.2659), 0, 8)
	SP._selout(cv, out)
	CL._blit(img, cv.img, Vector2.ZERO)
	return out


## The rock wall of one tile behind the cladding ("x": behind y = 0, "y": behind x = 0), in the look's light; its band is the tile's x + y.
func _rock(look: String, side: String, cell: int) -> Dictionary:
	var stage := int(look.substr(5)) if look.begins_with("build") else 4
	var state := "build" if stage < 4 else ("work" if look == "quiet" else look)
	_shot(look, 0, [], 0.0)                         # sets the look's bright spots
	var g := RECT.grow(6)
	var keep := [CL.ORG, CL.CW, CL.CH]
	CL.ORG = (keep[0] as Vector2) - Vector2(g.position)
	CL.CW = g.size.x
	CL.CH = g.size.y
	var img := Image.create(g.size.x, g.size.y, false, Image.FORMAT_RGBA8)
	if side == "x":
		if cell == 0:
			CL._sprite(img, "wall_corner", Vector2.ZERO)
		CL._sprite(img, "wall_x_plain", Vector2(cell, 0))
	else:
		CL._sprite(img, "wall_y_plain", Vector2(0, cell))
	var a := _alpha(img)
	CL.shine(img, _spec, state, stage)
	CL.ORG = keep[0]
	CL.CW = keep[1]
	CL.CH = keep[2]
	var band := PackedInt32Array()
	band.resize(a.size())
	band.fill(cell)
	return _cut(img, a, band, g)


# ---------------------------------------------------------------- layers (as g13_life_sprites.gd)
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


## Adds what differs between shot b and shot a to frame f; a = null: everything of b that is not floor (floor = false) or not clear (true).
func _add(layer: Dictionary, f: int, a, b: Dictionary, all := false) -> void:
	var w: int = b.size.x
	var cells := {}
	for i in (b.px as PackedInt32Array).size():
		var bd: int = b.band[i]
		if a == null:
			if (bd < 0 and not all) or b.px[i] == 0:
				continue
		else:
			if a.px[i] == b.px[i]:
				continue
			bd = maxi(bd, a.band[i])
		var x := i % w
		var y := i / w
		var key := Vector3i(x / T, y / T, bd)
		if not cells.has(key):
			var nw := PackedInt32Array()
			nw.resize(T * T)
			cells[key] = nw
		cells[key][(y % T) * T + x % T] = b.px[i]
	for key in cells:
		var per: Array = layer.bands.get(key.z, [])
		if per.is_empty():
			for k in int(layer.frames):
				per.append(PackedInt32Array())
			layer.bands[key.z] = per
		var q: PackedInt32Array = per[f]
		q.append_array(PackedInt32Array([_tile_id(cells[key]), key.x, key.y]))
		per[f] = q


func _export(look: String) -> void:
	var t0 := Time.get_ticks_msec()
	_tiles = []
	_seen = {}
	var layers := {}
	var rest := _shot(look, 0, [], 0.0)
	Image.create_from_data(RECT.size.x, RECT.size.y, false, Image.FORMAT_RGBA8, (rest.px as PackedInt32Array).to_byte_array()).save_png(_dir + look + ".png")
	layers["still"] = SP._layer(1)
	_add(layers.still, 0, null, rest)
	for s in ["x", "y"]:
		layers["rock" + s] = SP._layer(1)
		for c in (4 if s == "x" else 3):
			_add(layers["rock" + s], 0, null, _rock(look, s, c), true)
	for s in ["n", "w"]:
		layers["door" + s] = SP._layer(1)
		_add(layers["door" + s], 0, rest, _shot(look, 0, [], 0.0, s))
	if not look.begins_with("build"):
		layers["store"] = SP._layer(5)
		for k in range(1, 5):
			_add(layers.store, k, rest, _shot(look, 0, [], k * 0.25))
	var n: int = {"work": MOTION, "damaged": FIRE}.get(look, 0)
	if n > 0:
		layers["motion"] = SP._layer(n)
		for f in n:
			_add(layers.motion, f, rest, _shot(look, f, [], 0.0, "", true))
	print("CLINICX %s still, store, motion: %d tiles, %d s" % [look, _tiles.size(), (Time.get_ticks_msec() - t0) / 1000])
	if look in ["work", "quiet", "input"]:
		var bases := {}
		for j in 2:
			var frames := LOOPF if look == "work" else 1
			var ly := SP._layer(frames)
			for f in frames:
				var k := f % MOTION
				if not bases.has(k):
					bases[k] = _shot(look, k, [], 0.0)
				_add(ly, f, bases[k], _shot(look, f, [j], 0.0))
			layers["crew%d" % j] = ly
			print("CLINICX %s crew %d: %d tiles, %d s" % [look, j, _tiles.size(), (Time.get_ticks_msec() - t0) / 1000])
	_save(look, layers)
	print("CLINICX %s done: %d tiles, %d s" % [look, _tiles.size(), (Time.get_ticks_msec() - t0) / 1000])


func _save(look: String, layers: Dictionary) -> void:
	var cols := ATLAS_W / T
	var img := Image.create(ATLAS_W, maxi(1, (_tiles.size() + cols - 1) / cols) * T, false, Image.FORMAT_RGBA8)
	for i in _tiles.size():
		img.blit_rect(Image.create_from_data(T, T, false, Image.FORMAT_RGBA8, _tiles[i]), Rect2i(0, 0, T, T), Vector2i(i % cols, i / cols) * T)
	img.save_png(_dir + look + "_a.png")
	var fa := FileAccess.open(_dir + look + "_a.bin", FileAccess.WRITE)
	fa.store_buffer(var_to_bytes(layers).compress(FileAccess.COMPRESSION_ZSTD))
	fa.close()
	var raw := FileAccess.open(_dir + look + "_a.len", FileAccess.WRITE)
	raw.store_string(str(var_to_bytes(layers).size()))
	raw.close()


## Which tiles the furniture fills (between knee and head height): a tenth of the tile or more, because a squad
## needs the whole tile (a bed or a cabinet is only half a tile deep). The test compares this list with what the simulation blocks.
func _blocked() -> Array:
	CL.LSTATE = "work"
	CL.BSTAGE = 4
	CL.QUIET = false
	CL.CREW = [false, false]
	CL.SIDE = ""
	CL.REC = []
	CL.REC_ON = true
	CL._T = M.pose(CL.ORG, 0.0)
	var S: Array = []
	CL._wing(S)
	CL.REC_ON = false
	var n := {}
	for b in CL.REC:
		if String(b[6]).ends_with("person") or String(b[6]) == "clinic shell" or b[4] > 1.7 or b[5] < 0.4:
			continue
		for y in range(int(ceilf(b[2] * 8.0 - 0.5)), int(ceilf(b[3] * 8.0 - 0.5))):
			for x in range(int(ceilf(b[0] * 8.0 - 0.5)), int(ceilf(b[1] * 8.0 - 0.5))):
				n[Vector2i(x, y)] = true
	var per := {}
	for c in n:
		per[c / 8] = int(per.get(c / 8, 0)) + 1
	print("CLINICX cover of the 12 tiles in 64ths: ", range(12).map(func(i): return int(per.get(Vector2i(i % 4, i / 4), 0))))
	var out: Array = []
	for y in 3:
		for x in 4:
			if int(per.get(Vector2i(x, y), 0)) >= 6:
				out.append([x, y])
	return out


func _manifest() -> void:
	var looks := {}
	for look in LOOKS:
		if FileAccess.file_exists(_dir + look + "_a.bin"):
			looks[look] = {"ground": look + ".png", "atlas": look + "_a.png", "quads": look + "_a.bin", "bytes": int(FileAccess.get_file_as_string(_dir + look + "_a.len"))}
	var o: Vector2 = CL.ORG - Vector2(RECT.position)
	var fa := FileAccess.open(_dir + "manifest.json", FileAccess.WRITE)
	fa.store_string(JSON.stringify({"type": "clinic", "tile": T, "size": [RECT.size.x, RECT.size.y], "origin": [int(o.x), int(o.y)], "posts": 2, "looks": looks,
		"blocked": _blocked(), "source": "tools/art/g13_life_clinic_export.gd from g13_life_clinic.gd"}, "\t"))
	fa.close()


# ---------------------------------------------------------------- verify
## Puts the layers back together as the view does and counts the pixels that differ from a whole render with both medics and 6 vials.
func _verify(look: String, out: String) -> void:
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_dir + "manifest.json"))
	var l: Dictionary = man.looks[look]
	var layers: Dictionary = bytes_to_var(FileAccess.get_file_as_bytes(_dir + String(l.quads)).decompress(int(l.bytes), FileAccess.COMPRESSION_ZSTD))
	var atlas := Image.load_from_file(_dir + String(l.atlas))
	atlas.convert(Image.FORMAT_RGBA8)
	for f in ([0, 57, 131, 208] if look == "work" else [0, 6]):
		var img := Image.load_from_file(_dir + String(l.ground))
		img.convert(Image.FORMAT_RGBA8)
		for b in range(-1, 9):
			for name in ["still", "doorn", "store", "motion", "crew0", "crew1"]:
				if not layers.has(name) or not (layers[name].bands as Dictionary).has(b):
					continue
				var q: PackedInt32Array = layers[name].bands[b][2 if name == "store" else f % int(layers[name].frames)]
				for i in range(0, q.size(), 3):
					img.blend_rect(atlas, Rect2i(Vector2i(q[i] % (ATLAS_W / T), q[i] / (ATLAS_W / T)) * T, Vector2i(T, T)), Vector2i(q[i + 1], q[i + 2]) * T)
		var want := _shot(look, f, [0, 1], 0.5, "n", true)
		var got := img.get_data().to_int32_array()
		var bad := 0
		for i in got.size():
			if absi((got[i] >> 24 & 255) - (want.px[i] >> 24 & 255)) > 8 or ((got[i] ^ want.px[i]) & 0xf0f0f0) != 0 and (want.px[i] >> 24 & 255) > 8:
				bad += 1
		print("CLINICX verify %s frame %d: %d of %d pixels differ" % [look, f, bad, got.size()])
		if out != "":
			DirAccess.make_dir_recursive_absolute(out)
			img.save_png(out.path_join("%s_%03d.png" % [look, f]))
			Image.create_from_data(RECT.size.x, RECT.size.y, false, Image.FORMAT_RGBA8, (want.px as PackedInt32Array).to_byte_array()).save_png(out.path_join("%s_%03d_want.png" % [look, f]))
