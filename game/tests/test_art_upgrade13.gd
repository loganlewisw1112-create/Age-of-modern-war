extends "res://tests/test_base.gd"
## G13 slice 7: the art upgrade (assets/art/g14_upgrade) in the catalog: every unit has its new sheet, wreck and icon, turning
## parts turn, and the big sheets are read one frame at a time (presentation/art/cut13.gd) with the same pixels.

const ArtCatalog = preload("res://presentation/art/art_catalog.gd")
const BatchArt = preload("res://presentation/view/batch_art.gd")
const RenderSnap = preload("res://sim/render_snap.gd")
const Cut13 = preload("res://presentation/art/cut13.gd")
const ViewFacing = preload("res://presentation/view/view_facing.gd")
const ViewUtil = preload("res://presentation/view/view_util.gd")
const DIR := "res://assets/art/g14_upgrade/"
const TEAM := Color(0.2, 0.45, 0.9)
const WHOLE_MAX := 20 * 1024 * 1024     # a hi-def sheet with its mask larger than this may not be read whole
const TURNING := ["a_transport_gunship", "a_g71_conductor", "cn_vanta_a", "a_attack_heli", "a_vtol_dropship", "a_mb_wraith", "a_mb_delver",
	"a_mb_atlas", "a_mb_viper"]


static func _ids() -> Array:
	ArtCatalog.load_all()
	var v: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(DIR + "manifest.json")) as Dictionary).vehicles
	return v.keys().filter(func(id): return not v[id].has("aux"))      # aux: further pictures of a unit (the dropship's loading sheets)


static func _unit(id: int, def: String) -> Dictionary:
	return {"id": id, "kind": "unit", "def": def, "owner": 0, "facing": 0.0, "squad_alive": 0}


func test_every_unit_uses_the_new_art() -> void:
	var ids := _ids()
	check_eq(ids.size(), 58, "55 redrawn units and the three new borers")
	var man := ArtCatalog.manifest()
	for id in ids:
		check(not Content.unit(String(id)).is_empty(), "%s is a unit of the game" % id)
		check(String(man.vehicles[id].file).begins_with(DIR), "%s: sheet %s" % [id, man.vehicles[id].file])
		check(String(man.vehicle_wrecks[id].file).begins_with(DIR), "%s: wreck" % id)
		check(String(man.icons[id]).begins_with(DIR), "%s: icon" % id)


## Rotors, fans and cutter heads are a layer of their own, and its pictures differ from phase to phase in every heading.
func test_turning_parts_turn() -> void:
	_ids()
	for id in TURNING:
		var e: Dictionary = ArtCatalog.manifest().vehicles[id]
		var sp := BatchArt.spin12_of(e, e.frames)
		if not check(not sp.is_empty(), "%s has a turning layer" % id):
			continue
		var img := ArtCatalog.decode(sp.file)
		check_eq(img.get_size(), Vector2i(int(sp.n) * int(e.fw), 8 * int(e.fh)), "%s: size of the layer" % id)
		var still := 0
		for row in 8:
			var a := img.get_region(Rect2i(0, row * int(e.fh), int(e.fw), int(e.fh))).get_data()
			var b := img.get_region(Rect2i(int(sp.n) / 2 * int(e.fw), row * int(e.fh), int(e.fw), int(e.fh))).get_data()
			still += 1 if a == b else 0
		check(still <= 3, "%s: headings where nothing turns: %d (a cutter seen from behind is hidden)" % [id, still])
		check(float(sp.hz[1]) > 0.0, "%s turns when it moves" % id)


func test_no_big_sheet_is_read_whole() -> void:
	for id in _ids():
		var sp: Dictionary = ArtCatalog.manifest().vehicles[id]
		var px := int(sp.fw) * (sp.frames as Array).size() * int(sp.fh) * int(sp.facings) * 4
		check(px * 8 <= WHOLE_MAX or Cut13.has(id), "%s: its hi-def sheet and mask take %d MB; run g14_up_install.gd and cut_units13.gd" % [id, px * 8 / 1048576])


## The sheets of a cut unit are not in the tree: every pixel of them must come back out of its .cut file. The MD5 of their pixels was taken from
## the rendered PNG files before they were deleted (cut_units13.gd, drop).
func test_cut_files_give_back_every_pixel_of_the_sheets() -> void:
	var want: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(DIR + "manifest.json")) as Dictionary).get("pixels", {})
	var n := 0
	var units := 0
	var v: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(DIR + "manifest.json")) as Dictionary).vehicles
	_ids()
	for id in v:
		if not Cut13.has(id):
			continue
		units += 1
		var e: Dictionary = v[id]
		var files: Array = [e.file, e.mask, e.hd.file, e.hd.mask]
		if e.has("spin12"):
			files.append_array([e.spin12.file, e.spin12.hd_file])
		for f in files:
			var img := Cut13.sheet(DIR + String(f))
			n += 1
			if not check(img != null, "%s can be put together" % f):
				continue
			var h := HashingContext.new()
			h.start(HashingContext.HASH_MD5)
			h.update(img.get_data())
			check_eq("%dx%d %s" % [img.get_width(), img.get_height(), h.finish().hex_encode()], want.get(f, ""), "%s: its pixels" % f)
			check(not FileAccess.file_exists(DIR + String(f)), "%s lies in the tree beside its .cut file: run tools/art/cut_units13.gd" % f)
	check_eq(n, want.size(), "every sheet in the list was looked at")
	check(units >= 52, "cut units: %d" % units)


## Every frame of every cut unit in all eight headings, tinted, against the sheet (see the test before): pixel for pixel where a pixel is drawn. No heading is a
## mirrored one (own_rows). test_anim61 test_split_atlas_blocks leaves these units to this test.
func test_same_pixels() -> void:
	var n := 0
	var cells := 0
	for id in _ids():
		if not Cut13.has(id):
			continue
		n += 1
		var ba = BatchArt.new()
		ba.hd = false
		var s: Dictionary = ba._unit_spec(id)
		var raw := ArtCatalog.decode(s.file)
		var mask := ArtCatalog.decode(s.mask)
		var c: Array = ba.cache_unit(_unit(1, id), TEAM, "t")
		var set0: Dictionary = ba.cut.sets[0]
		var fw := int(s.fw)
		var fh := int(s.fh)
		var bad := 0
		for fi in int(s.n):
			var col := raw.get_region(Rect2i(fi * fw, 0, fw, fh * 8))
			ArtCatalog.tint_bytes(col, mask.get_region(Rect2i(fi * fw, 0, fw, fh * 8)), ArtCatalog.tint_lut(TEAM))
			for row in 8:
				ba.frame_src(c, fi, row)
				var got := Image.create(fw, fh, false, Image.FORMAT_RGBA8)
				var cell: Image = (set0.recs[ba.out_page - Cut13.PAGE].tex as Texture2D).get_image().get_region(Rect2i(ba.out_src))   # the picture the map draws
				check(not ba.out_flip, "%s frame %d heading %d is its own picture" % [id, fi, row])
				got.blit_rect(cell, Rect2i(Vector2i.ZERO, cell.get_size()), Vector2i(ba.out_doff + s.pivot))
				bad += 1 if _differ(got, col.get_region(Rect2i(0, row * fh, fw, fh))) else 0
				cells += 1
		check_eq(bad, 0, "%s: pictures that differ from the sheet" % id)
	print("    cut units compared %d, pictures %d" % [n, cells])
	var one := Image.create(4, 4, false, Image.FORMAT_RGBA8)   # the comparison sees one pixel, and only a drawn one
	var two: Image = one.duplicate()
	two.set_pixel(1, 1, Color8(9, 9, 9, 0))
	check(not _differ(one, two), "a clear pixel's colour does not count")
	two.set_pixel(2, 1, Color8(0, 0, 0, 1))
	check(_differ(one, two), "one faint pixel is a difference")
	check(n >= 20, "cut units looked at: %d" % n)


static func _differ(a: Image, b: Image) -> bool:
	if a.get_size() != b.get_size():
		return true
	return _drawn(a) != _drawn(b)


## The pixels of a that are drawn, the clear ones all alike: a clear pixel has no colour to compare.
static func _drawn(a: Image) -> PackedByteArray:
	var out := Image.create(a.get_width(), a.get_height(), false, Image.FORMAT_RGBA8)
	var src := a
	if a.has_mipmaps():
		src = a.duplicate()
		src.clear_mipmaps()
	out.blit_rect_mask(src, src, Rect2i(Vector2i.ZERO, a.get_size()), Vector2i.ZERO)
	return out.get_data()


## The turning layer (rotor, propeller, cutter) is read cell by cell too: the same pixels as its sheet, on the map and as a single picture.
func test_turning_layers() -> void:
	var n := 0
	for id in _ids():
		var spec: Dictionary = ArtCatalog.manifest().vehicles[id]
		if not Cut13.has(id) or not spec.has("spin12"):
			continue
		n += 1
		var ba = BatchArt.new()
		var s: Dictionary = ba._unit_spec(id)
		var s12: Dictionary = s.spin12
		var k := 2
		var raw := ArtCatalog.decode(s12.hd_file)
		var cell := Vector2i(int(s.fw), int(s.fh)) * k
		var bad := 0
		for q in 8:
			var col := (q * 3) % int(s12.n)
			var want := raw.get_region(Rect2i(Vector2i(col, q) * cell, cell))
			if not check(ba.resolve_spin(s12, col, q, true), "%s phase %d heading %d" % [id, col, q]):
				return
			var pg: int = ba.out_page - Cut13.PAGE
			check(pg >= 0, "%s: from its cut file" % id)
			var tex: Texture2D = ba.cut.sets[pg / Cut13.COLS].recs[pg % Cut13.COLS].tex
			var got := Image.create(cell.x, cell.y, false, Image.FORMAT_RGBA8)
			got.blit_rect((tex as CanvasTexture).diffuse_texture.get_image(), Rect2i(ba.out_src.position * k, ba.out_src.size * k), Vector2i((ba.out_off + s.pivot) * k))
			bad += 1 if _differ(got, want) else 0
			want.fix_alpha_edges()
			want.generate_mipmaps()
			var one: CanvasTexture = ArtCatalog.spin_texture(s12, col, q, true)
			bad += 1 if _differ(one.diffuse_texture.get_image(), want) else 0
		check_eq(bad, 0, "%s: cells that differ from the sheet" % id)
		check(not ArtCatalog._imgs.has(String(s12.hd_file)), "%s: the whole layer is not kept" % id)
	check(n >= 10, "turning layers looked at: %d" % n)


## Only the headings on the screen are kept: 24 units marching one way need one of the eight, and the standing picture in all of them, which
## stands in while another one is read.
func test_only_the_headings_drawn_are_read() -> void:
	_ids()
	var ba = BatchArt.new()
	ba.hd = true
	var c: Array = ba.cache_unit(_unit(1, "mbt"), TEAM, "t")
	var s: Dictionary = ba.cut.sets[0]
	var move: int = (s.frames as Array).find("move")
	check(move > 0 and bool(s.split), "the battle tank's file holds a picture per heading")
	for row in [3, 3, 5]:
		check_eq(ba.cut.pick(c, move, row), move, "heading %d is there" % row)
	var kept := 0
	for r in s.recs:
		kept += 1 if r != null else 0
	check_eq(kept, 2, "two headings drawn, two pictures kept")
	var b2 = BatchArt.new()
	b2.hd = true
	b2.norm_async = true
	b2.hd_async = true
	b2.prefetch("mbt", 0, 0, TEAM, "t")
	var t := Time.get_ticks_msec()
	while b2.busy() and Time.get_ticks_msec() - t < 20000:
		b2.flush_frame()
		OS.delay_msec(2)
	var c2: Array = b2.cache_unit(_unit(2, "mbt"), TEAM, "t")
	for row in 8:
		check_eq(b2.cut.pick(c2, move, row), (s.frames as Array).find("idle"), "heading %d: the standing picture until the frame is read" % row)
	check_eq(b2.cut.blanks, 0, "never without a picture")


## What a player sees of a unit that turns while the worker threads read the new heading: in every frame a whole unit of one heading, never the
## standing picture, never without its rotor, propellers or turret; then the new heading.
func test_a_unit_that_turns_stays_whole() -> void:
	_ids()
	var V = load("res://tests/test_vtolrope12.gd")
	var w := make_world()
	var kinds := {}
	var defs := ["a_attack_heli", "a_vtol_dropship", "mbt"]
	for i in defs.size():
		kinds[w.spawn_unit(defs[i], 0, Vector2(20 + i * 6, 20))] = defs[i]
	for k in 3:
		w.step()
	RenderSnap.build(w)
	var base: Dictionary = RenderSnap.latest(w).duplicate()
	var el = V.ViewEL.new()
	el.art.hd = false
	el.art.norm_async = true
	el.icons.art = el.art
	var mv = V.StubMV.new()
	el.mv = mv
	var fl: PackedInt32Array = (base.flags as PackedInt32Array).duplicate()
	for id in kinds:
		fl[(base.ids as PackedInt32Array).find(id)] = RenderSnap.FLAG_MOVING
	base.flags = fl
	var held := {}
	_on.clear()
	var t := 10.0
	for turn: int in [0, 3, 6, 1, 4]:
		var fac: PackedFloat32Array = (base.facing as PackedFloat32Array).duplicate()
		for id in kinds:
			fac[(base.ids as PackedInt32Array).find(id)] = turn * PI / 4.0
		var sn := base.duplicate()
		sn.facing = fac
		mv.snap = sn
		var row := ViewFacing.sheet_row(turn)
		var t0 := Time.get_ticks_msec()
		var there := {}
		while there.size() < kinds.size() and Time.get_ticks_msec() - t0 < 20000:
			mv.t = t
			el._refresh(false, false)
			for id in kinds:
				var rows := _rows_drawn(el, id, kinds[id])
				if turn != 0 or there.has(id) or _on.has(id):      # nothing at all until its very first picture is read, then the whole unit
					check(not rows.is_empty(), "%s turning to %d: a whole unit of one heading, not its standing picture (%s)" % [kinds[id], turn, _seen])
				if rows.has(row):
					there[id] = true
				elif not rows.is_empty():
					held[id] = int(held.get(id, 0)) + 1
			el.art.flush_frame()
			OS.delay_msec(4)
			t += 0.016
		check_eq(there.size(), kinds.size(), "heading %d: the new pictures come" % turn)
	for id in kinds:
		check(int(held.get(id, 0)) >= 4, "%s: frames in which the last heading stood in: %d" % [kinds[id], int(held.get(id, 0))])
	while el.art.busy():
		el.art.flush_frame()
		OS.delay_msec(2)
	el.free()


## Headings in which unit id stands complete on the screen (mirrored headings share a picture): body in the moving picture, rotor or turret with it.
var _seen := ""
var _on := {}
func _rows_drawn(el, id: int, def: String) -> Array:
	var cut = el.art.cut
	var on := {}      # set -> picture
	for q in int(el._n):
		var pg: int = el._page[q]
		if pg >= Cut13.PAGE:
			var rec = cut.sets[(pg - Cut13.PAGE) / Cut13.COLS].recs[(pg - Cut13.PAGE) % Cut13.COLS]
			if rec != null and rec.tex != null:      # a picture that is not read yet draws nothing
				on[(pg - Cut13.PAGE) / Cut13.COLS] = (pg - Cut13.PAGE) % Cut13.COLS
	var c = el.art._ec.get(id)
	_seen = "nothing drawn"
	if not (c is Array) or c.size() < 48 or not on.has(int(c[46])):
		return []
	_on[id] = true
	var s: Dictionary = cut.sets[int(c[46])]
	var u: int = on[int(c[46])]
	var out: Array = []
	for r in 8:
		for i in (s.frames as Array).size():
			if int(s.units[i * 8 + r]) == u and not (s.first as Array).has(i):
				out.append(r)
				break
	_seen = "standing picture"
	if def == "mbt":
		var tc = el.art._ec.get(-6000000 - id)
		if out.is_empty() or not (tc is Array) or tc.size() < 48 or not on.has(int(tc[46])):
			_seen = "no turret, body %s" % str(out)
			return []
		return out
	var se = el.art._spc.get("%s|cut%d" % [String(c[45].def), 2 if int(c[44]) > 1 else 1])
	if out.is_empty() or se == null or not on.has(int(se[46])):
		_seen = "no rotor, body %s" % str(out)
		return []
	var s2: Dictionary = cut.sets[int(se[46])]
	var u2: int = on[int(se[46])]
	var both := out.filter(func(r): return range((s2.frames as Array).size()).any(func(i): return int(s2.units[i * 8 + r]) == u2))
	_seen = "body %s, rotor picture %d" % [out, u2]
	return both


## A picture kept on the screen by the kept entries (entity_layer, RC_FIX) is not dropped, and one that went is read again.
func test_touch_keeps_a_picture() -> void:
	_ids()
	var ba = BatchArt.new()
	ba.hd = false
	var c: Array = ba.cache_unit(_unit(1, "mbt"), TEAM, "t")
	var fi := (ba.cut.sets[0].frames as Array).find("damaged")
	ba.cut.pick(c, fi)
	var page := int((c[43] as PackedInt32Array)[fi * 8])
	ba.cut.frame += Cut13.KEEP_FRAMES * 4
	ba.cut.touch(page)
	ba.cut.bytes += Cut13.CACHE_BYTES
	ba.cut._trim()
	check(ba.cut.sets[0].recs[fi] != null, "touched: it stays")
	ba.cut.frame += Cut13.KEEP_FRAMES * 4
	ba.cut._trim()
	check(ba.cut.sets[0].recs[fi] == null, "not drawn for long: it goes")
	ba.cut.touch(page)
	check(ba.cut.sets[0].recs[fi] != null, "drawn again: it is read again")


## The single pictures (bunker floors, panels, aiming overlay): every unit in all headings, standing, moving, firing, in team colour.
func test_single_pictures() -> void:
	for id in _ids():
		if Cut13.has(id):      # sheets another test of this run has read whole
			var own: Dictionary = ArtCatalog.manifest().vehicles[id]
			for f in [own.file, own.mask, own.hd.file, own.hd.mask]:
				ArtCatalog._imgs.erase(String(f))
		var still: Dictionary = ArtCatalog.entity_sprite({"kind": "unit", "def": id, "facing": 0.0}, TEAM, 0.0)
		var red: Dictionary = ArtCatalog.entity_sprite({"kind": "unit", "def": id, "facing": 0.0}, Color.RED, 0.0)
		check(still.texture.get_image().get_data() != red.texture.get_image().get_data(), "%s shows its team" % id)
		for k in 8:
			for st in [{}, {"moving": true}, {"firing": 2}]:
				var e := {"kind": "unit", "def": id, "facing": k * PI / 4}
				e.merge(st, true)
				var d: Dictionary = ArtCatalog.entity_sprite(e, TEAM, 0.37)
				check(not d.texture.get_image().is_invisible(), "%s heading %d %s is empty" % [id, k, str(st)])
		if Cut13.has(id):
			var sp: Dictionary = ArtCatalog.manifest().vehicles[id]
			for f in [sp.file, sp.mask, sp.hd.file, sp.hd.mask]:
				check(not ArtCatalog._imgs.has(String(f)), "%s: %s was read whole" % [id, f])
		ArtCatalog._frames.clear()
		ArtCatalog.hd_clear()


# ------------------------------------------------------------------ working states (tools/art/g14_upgrade/upg_work14.gd)
const Turret13 = preload("res://presentation/view/turret13.gd")
const Ring13 = preload("res://presentation/view/ring13.gd")
## Unit -> its working pictures and the picture each is held against (the same vehicle at rest).
const STATES := {
	"a_apc": {"unload": "idle"}, "a_ambulance": {"unload": "idle"}, "a_g71_medevac_heli": {"unload": "idle"}, "a_command_vehicle": {"deployed": "idle"},
	"a_aerostat": {"deployed": "idle", "hulk": "idle"}, "a_bridge_layer": {"deployed": "idle"}, "a_loiter_truck": {"deployed": "idle"},
	"a_g71_breacher": {"work": "idle"}, "g71_purge_bot": {"work": "idle", "pulse": "idle"}, "a_airlift": {"drop": "idle"},
	"a_mlrs": {"rise_0": "idle", "rise_1": "rise_0", "fire12_0": "rise_1"}, "a_g71_mlrs": {"rise_0": "idle", "rise_1": "rise_0", "fire12_0": "rise_1"},
	"a_g71_wingman": {"release": "move"}, "g71_ucav": {"release": "move"}, "g7_a_fpv": {"release": "move"}, "g7_cn_interceptor_drone": {"release": "move"},
	"g7_cn_strike_apc": {"panels_open": "bare_idle", "launch": "panels_open", "doors_open": "bare_idle", "dome": "bare_idle", "rockets_up": "bare_idle", "rockets_fire": "rockets_up"},
	"g7_op_tactical_apc": {"panels_open": "bare_idle", "doors_open": "bare_idle", "dome": "bare_idle", "rockets_up": "bare_idle", "rockets_fire": "rockets_up"}}
## Drones: the air behind them at full speed. No opaque pixel may belong to it (an opaque one gets a dark outline).
const TRAILS := ["a_g71_wingman", "g71_ucav", "g7_a_fpv", "g7_cn_interceptor_drone", "a_drone_emp", "a_drone_frag", "a_drone_recon", "a_drone_strike", "g71_ew_drone"]


## Column `frame` of a unit's 1x sheet, eight headings.
static func _pics(id: String, frame: String, sheet: Dictionary) -> Array:
	var e: Dictionary = ArtCatalog.manifest().vehicles[id]
	var fi := (e.frames as Array).find(frame)
	if fi < 0:
		return []
	if not sheet.has(id):
		sheet[id] = ArtCatalog.decode(e.file)
	var o: Array = []
	for r in 8:
		o.append((sheet[id] as Image).get_region(Rect2i(fi * int(e.fw), r * int(e.fh), int(e.fw), int(e.fh))))
	return o


## [pixels drawn differently, of them solid in a] of two pictures.
static func _unlike(a: Image, b: Image) -> Vector2i:
	var n := 0
	var solid := 0
	for y in a.get_height():
		for x in a.get_width():
			var p := a.get_pixel(x, y)
			var q := b.get_pixel(x, y)
			if (p.a8 > 0 or q.a8 > 0) and (absi(p.a8 - q.a8) > 8 or absf(p.r - q.r) + absf(p.g - q.g) + absf(p.b - q.b) > 0.06):
				n += 1
				solid += 1 if p.a8 > 128 and q.a8 < 128 else 0
	return Vector2i(n, solid)


static func working_states_missing(states: Dictionary) -> Array:
	var bad: Array = []
	var sheet := {}
	for id in states:
		for st in states[id]:
			var a := _pics(id, st, sheet)
			var b := _pics(id, states[id][st], sheet)
			if a.is_empty() or b.is_empty():
				bad.append("%s has no %s" % [id, st if a.is_empty() else states[id][st]])
				continue
			var shown := 0
			for r in 8:
				shown += 1 if _unlike(a[r], b[r]).x >= 4 else 0
			if shown < 5:      # a rear ramp or a hatch on one side is behind the hull in up to three headings
				bad.append("%s %s: seen in %d headings only" % [id, st, shown])
		sheet.erase(id)
	return bad


## Doors, ramps, masts, launchers: every working state of the simulation has a picture of its own.
func test_working_states_have_their_own_pictures() -> void:
	_ids()
	var bad := working_states_missing(STATES)
	check(bad.is_empty(), "every working state is drawn: %s" % str(bad))
	check_eq(working_states_missing({"a_apc": {"idle": "idle"}}).size(), 1, "a state that looks like the vehicle at rest is found")


## The pallet and its parachute are whole in every heading, in both sizes: 3 px (6 at twice the size) stay free all round.
func test_the_air_drop_is_not_cut() -> void:
	_ids()
	var e: Dictionary = ArtCatalog.manifest().vehicles["a_airlift"]
	var fi := (e.frames as Array).find("drop")
	for k: int in [1, 2]:
		var img := ArtCatalog.decode(e.file if k == 1 else e.hd.file)
		var cs := Vector2i(int(e.fw), int(e.fh)) * k
		for r in 8:
			var u := img.get_region(Rect2i(Vector2i(fi, r) * cs, cs)).get_used_rect()
			var free := mini(mini(u.position.x, u.position.y), mini(cs.x - u.end.x, cs.y - u.end.y))
			check(free >= 3 * k, "%dx heading %d: %d px free round the falling load" % [k, r, free])


func test_drone_trails_are_soft() -> void:
	_ids()
	for id in TRAILS:
		var e: Dictionary = ArtCatalog.manifest().vehicles[id]
		var hd := ArtCatalog.decode(e.hd.file)
		var cs := Vector2i(int(e.fw), int(e.fh)) * 2
		var fi := (e.frames as Array).find("trail")
		if not check(fi >= 0, "%s has a picture at full speed" % id):
			continue
		var faint := 0
		var strong := 0
		for r in 8:
			var a := hd.get_region(Rect2i(Vector2i(fi, r) * cs, cs))
			for y in cs.y:
				for x in cs.x:
					var p := a.get_pixel(x, y)
					if p.a8 > 0 and p.v > 0.8 and p.s < 0.1:
						faint += 1 if p.a8 <= 100 else 0
						strong += 1 if p.a8 > 100 and p.a8 < 185 else 0      # 191 and up: glass and propeller of the drone itself
		check(faint >= 24, "%s: a faint stream is there (%d px)" % [id, faint])
		check(strong * 20 <= faint, "%s: no hard blocks in it (%d px of %d)" % [id, strong, faint])


## The rect of the solid pixels.
static func _solid(im: Image) -> Rect2i:
	var o := im.duplicate() as Image
	for y in o.get_height():
		for x in o.get_width():
			if o.get_pixel(x, y).a8 < 200:
				o.set_pixel(x, y, Color(0, 0, 0, 0))
	return o.get_used_rect()


## mbt and ifv: the hull without its turret, the turret alone on its ring; put together they are the approved whole picture.
func test_separate_turrets_fit_their_hull() -> void:
	_ids()
	Turret13._d.clear()
	var sheet := {}
	for id in ["mbt", "ifv"]:
		var d: Dictionary = Turret13.of(id)
		var e: Dictionary = ArtCatalog.manifest().vehicles[id]
		if not check(not d.is_empty() and d.own, "%s has a turning turret" % id):
			continue
		check_eq((d.tips as PackedVector2Array).size(), 8, "%s: eight barrel tips" % id)
		var s: Dictionary = ArtCatalog.manifest().vehicles[d.sheet]
		var whole := _pics(id, "idle", sheet)
		var bare := _pics(id, String(e.frames[d.bare[0]]), sheet)
		var tur := _pics(String(d.sheet), "turret", sheet)
		for r in 8:
			check(_unlike(whole[r], bare[r]).x > 60, "%s heading %d: the bare hull has no turret" % [id, r])
			var im: Image = bare[r].duplicate()
			var at := Vector2(float(e.pivot[0]), float(e.pivot[1])) + (d.ring[0] as PackedVector2Array)[r] - Vector2(float(s.pivot[0]), float(s.pivot[1]))
			im.blend_rect(tur[r], Rect2i(Vector2i.ZERO, tur[r].get_size()), Vector2i(at.round()))
			var used := _solid(whole[r])      # without the shadow: a turret alone casts none
			var got := _solid(im)
			check(maxi(maxi(absi(used.position.x - got.position.x), absi(used.position.y - got.position.y)), maxi(absi(used.end.x - got.end.x), absi(used.end.y - got.end.y))) <= 2,
				"%s heading %d: hull and turret together fill the whole picture's place (%s, %s)" % [id, r, str(got), str(used)])
		for i in (e.frames as Array).size():
			var nm := String(e.frames[i])
			var c := Turret13.split(d, e.anim61, i, false, null, 5, 1.0, 0.0)
			check(String(e.frames[c.x]).begins_with("bare_") or String(e.frames[c.x]).begins_with("hull"), "%s %s: drawn on a hull without a turret (%s)" % [id, nm, e.frames[c.x]])
			check((c.y > 0) == (nm.begins_with("fire12") or nm.begins_with("reload12")), "%s %s: turret picture %d" % [id, nm, c.y])


## A launcher goes up through its two pictures, stays up while it fires and comes down the same way; other units are left alone.
func test_launchers_rise_and_fall() -> void:
	_ids()
	for id in ["a_mlrs", "a_g71_mlrs"]:
		var fr: Array = ArtCatalog.manifest().vehicles[id].frames
		var f0 := fr.find("fire12_0")
		Turret13._rise.clear()
		Turret13._up.clear()
		var seq: Array = []
		for i in 40:
			var fi: int = f0 if i >= 4 and i < 20 else 0
			var nm := String(fr[Turret13.rise(id, fi, 7, i * 0.025)])
			if seq.is_empty() or seq[-1] != nm:
				seq.append(nm)
		check_eq(seq, ["idle", "rise_0", "rise_1", "fire12_0", "rise_1", "rise_0", "idle"], "%s: up, fire, down" % id)
	check_eq(Turret13.rise("mbt", 3, 9, 0.0), 3, "a tank has no launcher")


## The ring goes round the picture and is never smaller than before.
func test_ring_goes_round_the_picture() -> void:
	_ids()
	Ring13._r.clear()
	var sheet := {}
	for id in ["mbt", "a_apc", "a_airlift", "g7_a_fpv", "a_mlrs"]:
		var least := float(Content.unit(id).get("radius", 0.3)) + 0.25
		var r: float = Ring13.radius(id, least)
		var tex := ArtCatalog.selection_ring(r * 2.0)
		var w := (_pics(id, "idle", sheet)[3] as Image).get_used_rect().size.x
		check(r >= least and tex.get_width() + 8 >= w, "%s: ring %d px, picture %d px" % [id, tex.get_width(), w])
	check_eq(Ring13.radius("rifleman", 0.55), 0.55, "a soldier keeps his ring")


## The flame and the puff the game once laid behind every jet and drone sat beside the redrawn ones: these fly with what their pictures show.
func test_no_loose_flame_behind_the_redrawn_aircraft() -> void:
	_ids()
	var el = preload("res://presentation/view/entity_layer.gd").new()
	el.art = BatchArt.new()
	for d in [["a_strike_jet", 0], ["b_bomber", 1], ["a_drone_recon", 0], ["b_drone_recon", 1]]:
		if Content.unit(d[0]).is_empty():
			check(false, "%s is a unit" % d[0])
			continue
		var gc := {"shadows": 0, "lifted": 0, "trails": 0}
		var fl := int(RenderSnap.FLAG_MOVING) | (int(RenderSnap.FLAG_DRONE) if String(d[0]).contains("drone") else 0)
		el._g5_lift(d[0], 5, {"alt": 1.0, "ph": "sortie"}, fl, 0.0, 1.0, gc, Vector2(500, 500))
		check_eq(int(gc.trails) + int(gc.get("burner", 0)), d[1], "%s: flames and puffs laid behind it" % d[0])
	el.free()


# ------------------------------------------------------------------ the salvage beside a wreck (presentation/view/pile13.gd)
const Pile13 = preload("res://presentation/view/pile13.gd")


## Solid pixels of the wreck under the pile's picture when the pile is drawn at p.
static func _under(w: Dictionary, p: Vector2, pile: Image) -> int:
	var spec: Dictionary = ArtCatalog.manifest().vehicle_wrecks[w.def]
	var row := posmod(roundi(float(w.facing) / ArtCatalog.FACING_STEP), 8)
	var pic := ArtCatalog._image(String(spec.file)).get_region(Rect2i(0, row * int(spec.fh), int(spec.fw), int(spec.fh)))
	var d := Vector2i((ViewUtil.iso(p) - ViewUtil.iso(w.pos)).round()) + Vector2i(int(spec.pivot[0]), int(spec.pivot[1])) - Vector2i(28, 28)
	var n := 0
	for y in pile.get_height():
		for x in pile.get_width():
			var q := d + Vector2i(x, y)
			if pile.get_pixel(x, y).a > 0.7 and q.x >= 0 and q.y >= 0 and q.x < pic.get_width() and q.y < pic.get_height() and pic.get_pixelv(q).a > 0.7:
				n += 1
	return n


func test_the_salvage_lies_beside_the_wreck() -> void:
	_ids()
	var pile := ArtCatalog.decode("resources/salvage.png")
	var map := {"w": 40, "h": 40, "terrain": PackedByteArray()}
	map.terrain.resize(1600)
	var world := {"map": map}
	var before := 0
	var id := 10
	for def in ["mbt", "ifv", "a_apc", "a_mlrs", "logistics_truck", "a_sp_howitzer", "a_recon_car", "a_attack_heli", "a_vtol_dropship"]:
		for f in 8:
			id += 2
			var w := {"id": id, "kind": "wreck", "def": def, "facing": f * PI / 4, "pos": Vector2(20 + fmod(f * 0.37 + 0.3, 1.0), 20 + fmod(f * 0.61 + 0.6, 1.0))}
			var e := {"id": id + 1, "kind": "resource", "def": "salvage", "res": "salvage", "pos": ((w.pos as Vector2) + Vector2(0.7, 0.4)).floor() + Vector2(0.5, 0.5)}   # as world._spawn_scrap
			ArtCatalog._image(String(ArtCatalog.manifest().vehicle_wrecks[def].file))
			var piles = Pile13.new()
			before += 1 if _under(w, e.pos, pile) > 0 else 0
			var p: Vector2 = piles.place(e, {id: w}, world)
			check(_under(w, p, pile) <= 12, "%s heading %d: %d px of the pile lie on the wreck" % [def, f, _under(w, p, pile)])
			check(p.distance_to(e.pos) <= Pile13.REACH, "%s heading %d: %.2f tiles from its place" % [def, f, p.distance_to(e.pos)])
			check_eq(piles.at(e), p, "clicked where it is drawn")
			check_eq(piles.place(e, {}, null), p, "it stays when the wreck is gone")
	check(before >= 30, "at the simulation's place it would lie on %d of 72 wrecks" % before)
	var alone = Pile13.new()
	var far := {"id": 5, "kind": "resource", "def": "salvage", "res": "salvage", "pos": Vector2(3.5, 3.5)}
	check_eq(alone.place(far, {4: {"id": 4, "kind": "wreck", "def": "mbt", "facing": 0.0, "pos": Vector2(20, 20)}}, world), far.pos, "a pile of the map stays")


# ------------------------------------------------------------------ pictures held after an event (presentation/view/work13.gd)
func test_the_tail_opens_only_for_a_real_drop() -> void:
	_ids()
	var v: Dictionary = ArtCatalog.manifest().vehicles
	var work = preload("res://presentation/view/work13.gd").new()
	var fly: int = (v.a_airlift.frames as Array).find("move12_1")
	check_eq(work.col("a_airlift", fly, 7, 10.0), fly, "in flight the tail is shut")
	work.on_events([{"type": "AirdropOrdered", "carrier": 7}, {"type": "PalletDropped", "id": 1, "carrier": 8}, {"type": "DroneMunitionAway", "id": 9}], 10.0)
	check_eq(work.col("a_airlift", fly, 7, 10.1), fly, "an order alone opens nothing")
	check_eq(work.col("a_airlift", fly, 8, 10.1), (v.a_airlift.frames as Array).find("drop"), "the pallet leaves: the tail is open")
	check_eq(work.col("a_airlift", fly, 8, 12.0), fly, "and shut again")
	check_eq(work.col("g71_ucav", 0, 9, 10.1), (v.g71_ucav.frames as Array).find("release"), "the weapon comes off")
	check_eq(work.col("g71_ucav", 0, 9, 10.5), 0, "it flies on")
	work.on_events([{"type": "PalletDropped", "id": 1, "carrier": 8}], 20.0)
	check_eq(work.col("a_awacs", 2, 8, 20.1), 2, "an aircraft without such a picture stays as it is")


const Fx = preload("res://presentation/view/fx_layer.gd")


## The surface of MatchView the effect layer reads for one event.
class MockView:
	extends RefCounted
	var snap := {}
	var player_fid := 0
	var _ally_fids := []
	func cell_visible(_c: Vector2i) -> bool:
		return true


## The pallet and its parachute are in the airlifter's picture: the loose parachute effect hung in the air above them.
func test_no_second_parachute_beside_the_pallet() -> void:
	_ids()
	var Work13 = preload("res://presentation/view/work13.gd")
	var sn := {"ids": PackedInt32Array([7, 8]), "defs": PackedStringArray(["a_airlift", "a_awacs"]), "def": PackedInt32Array([0, 1]),
		"pos": PackedVector2Array([Vector2(3, 3), Vector2(5, 5)])}
	check(Work13.shows_drop(sn, 7), "the redrawn airlifter shows the drop itself")
	check(not Work13.shows_drop(sn, 8) and not Work13.shows_drop(sn, 9), "another or an unknown carrier does not")
	var fx = Fx.new()
	fx.mv = MockView.new()
	fx.mv.snap = sn
	for c in [[7, 0], [8, 1]]:
		fx._fx.clear()
		fx._on_world_events([{"type": "PalletDropped", "id": 1, "carrier": c[0], "owner": 0, "cell": [4, 4]}])
		check_eq(fx._fx.filter(func(f): return f.get("g6") == "chute").size(), c[1], "carrier %d: loose parachutes" % c[0])
	fx.free()
