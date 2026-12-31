class_name ArtCatalog
extends RefCounted
## Runtime access to the generated pixel art (owner: agent C-art). Contract: docs/CONTRACTS.md section 7.
## PNGs are read from res://assets/generated/ with Image.load_from_file (no import pipeline), described by
## manifest.json (written by tools/gen_art.gd). Team colour is applied lazily per (sprite, colour) from a
## greyscale mask. Missing art never crashes: it returns a magenta placeholder.

const BASE := "res://assets/generated/"
const FACING_STEP := PI / 4.0

static var _placeholder: Texture2D = null
static var _loaded := false
static var _man: Dictionary = {}
static var _imgs: Dictionary = {}    # rel path -> Image (null when missing)
static var _texs: Dictionary = {}    # rel path -> Texture2D
static var _sheets: Dictionary = {}  # "rel|#color" -> tinted Image
static var _frames: Dictionary = {}  # "rel|#color|col|row" -> Texture2D
static var _fx: Dictionary = {}
static var _sil: Dictionary = {}   # G5 scaffold: "class|#color" -> silhouette Texture2D
static var anim8_off := false     # G8 ANIM8: true while tools/art/g8_anim8.gd bakes (raw sheets, no join)
static var _k8: Dictionary = {}    # G8 ANIM8: sheet / mask rel path -> [side sheet res path, fw, n0] joined in _image
static var _rings: Dictionary = {}
static var _fog: Dictionary = {}


static func load_all() -> void:
	if _loaded:
		return
	_loaded = true
	# res:// paths work both from source and inside an exported .pck (globalize_path does not).
	var p := BASE + "manifest.json"
	if FileAccess.file_exists(p):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(p))
		if parsed is Dictionary:
			_man = parsed
	if _man.is_empty():
		push_warning("ArtCatalog: manifest.json missing; run tools/gen_art.gd. Using placeholders.")
	_merge_g5()
	_merge_anim8()
	_merge_shared_art()


## Variants can share a chassis, uniform or facility prefab. Standalone artwork takes precedence.
static func _merge_shared_art() -> void:
	var path := "res://assets/art/shared_roster.json"
	var aliases = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not aliases is Dictionary:
		return
	for id in aliases:
		var source: String = aliases[id]
		for section in ["infantry", "vehicles", "buildings", "vehicle_wrecks", "icons"]:
			var entries: Dictionary = _man.get(section, {})
			if entries.has(source) and not entries.has(id):
				entries[id] = entries[source]


# ---------------------------------------------------------------- G5 art groups (VIEW5)
## G5 art agents ship one manifest per group (assets/art/<group>/manifest.json, same schema as the
## base manifest, paths relative to that folder). Each present group is merged into the catalog at
## load: every ".png" string is rebased to an absolute res:// path, and section entries are added
## only for keys the base manifest does not define (new ids only; lod_icons merge per faction).
## A group that has not landed yet simply contributes nothing (placeholder_for keeps drawing).
## G6 (VIEW6, CR artcatalog_g6_groups): the ART-G6 / ART-G6b groups use the same schema and merge
## through the same path after the G5 groups (new ids only). g6_bld buildings carry `g6: {variants:
## "rot", fire}` (G5Art.variant_of reads g5 or g6); squads carry their own fw/fh (b_conscripts 64x44).
const G5_GROUPS := ["g5_units", "g5_bld", "g5_air", "g5_naval", "g6_units", "g6_bld", "g6_new", "g61_bearer", "drone7", "g7_cn", "g7_turrets", "g7_threats", "g7_threats2", "g7_growths", "g7_turrets2", "g7_rollout", "g7_baseprops", "g7_fac7f", "g7_seq7", "g7_life7", "g7_wallturret", "g7_atmo7", "g7_eng7", "g7_sentinels", "g7_vanta", "g7_cnsuits", "g7_ciws7", "g7_icons7", "g8_supply", "g14_blackline", "g71_farp", "g71_fires", "g71_defences", "g71_army", "g71_damage", "g71_cn", "g71_siege", "g71_special", "g71_fleet", "g71_hive9", "g10_coalition", "g11_bunker", "g12_roster", "g12_borers", "g12_catalog", "g12_machine", "g12_cnb", "g12_fit", "g12_wrecks", "g12_anim", "g12_land", "g12_wood_units", "g12_wood_bld", "g12_farm_b", "g12_farm_a", "g13_carrier", "g13_civil_icons", "g14_upgrade", "g13_air_icons"]  # + G12 timber gatherer vehicles (wood12v) and wood buildings (wood12b); + G10 Shadow Coalition approved-core bulk (tools/art/g10_coalition.gd); TECHNICAL/SAFEHOUSE deferred; + G9 HIVE9 blended Machine roster (tools/art/g71_hive9.gd); + G7.1 Wave6 specials/fleet (g71_special.gd / g71_fleet.gd); + G7.1 Wave6 siege Machines (tools/art/g71_siege.gd); + G7.1 CNOPS71 hospital (tools/art/g71_cn.gd); + G7.1 DAMAGE71 field surgery tent (tools/art/g71_damage.gd);+ G7.1 BASTION71 turret / wall / engineer art (tools/art/g71_defences.gd); + G7.1 FIRES71 FO team / MLRS art; + G7.1 ARTFIX71 FARP art (a_g71_farp); + G7 AIRV7 CN Vanta loadout sheets; + G7 SENTART7 Sentinel sheets; + G6.1 BEARER61 CR seq 331; + G7 DRONE7 CR; + G7 THREAT7 / FISSURE7 CRs; + ART7F facility art; + G7 WTUR7 wall turrets; + G7 EXO7 counter-nanite armoured suits (13.9c-20)
const G5_SKIP := ["files", "version", "group", "tile"]
static var g5_groups: Array = []   # groups merged this session (tests / playtest evidence; G6 groups too)


static func _merge_g5() -> void:
	_merge_groups(G5_GROUPS)


## G13 slice 8: adds one more art group later, for a match that needs it (composite13.gd). Existing entries stay.
static func merge_group(grp: String) -> void:
	load_all()
	if not g5_groups.has(grp):
		_merge_groups([grp])


static func _merge_groups(groups: Array) -> void:
	for grp in groups:
		var p := "res://assets/art/%s/manifest.json" % grp
		if not FileAccess.file_exists(p):
			continue
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(p))
		if not (parsed is Dictionary):
			push_warning("ArtCatalog: %s unreadable; skipped" % p)
			continue
		var m: Dictionary = _rebase(parsed, "res://assets/art/%s/" % grp)
		for sec in m:
			if G5_SKIP.has(sec):
				continue
			var v = m[sec]
			if not (v is Dictionary):
				if not _man.has(sec):
					_man[sec] = v
				continue
			if not (_man.get(sec) is Dictionary):
				_man[sec] = {}
			var dst: Dictionary = _man[sec]
			for k in v:
				if grp == "g12_machine" and sec in ["vehicles", "vehicle_wrecks", "icons", "lod_class", "specials"]:
					# G12 slice 5a: an owner-approved redraw replaces the older picture of the same definition
					dst[k] = v[k]
					if sec == "vehicles":
						(_man.get("infantry", {}) as Dictionary).erase(k)
				elif grp == "g12_fit" and sec in ["infantry", "vehicles", "buildings", "icons"]:
					# G12 slice 5c: the same sheet with the definition's own equipment replaces the shared outline
					dst[k] = v[k]
				elif grp == "g12_anim" and sec in ["vehicles", "icons"]:
					# G12 slice 6: the same sheet with the G6.1 movement frames added replaces the three-frame one.
					# REBUILD12: a unit rebuilt as a model brings its own command icon, cut from the new sheet
					dst[k] = v[k]
				elif grp == "g14_upgrade" and sec in ["vehicles", "vehicle_wrecks", "icons"]:
					# Art upgrade (owner 2026-12-11): a Human A vehicle redrawn as a full model at true size replaces its
					# older picture, wreck and command icon
					dst[k] = v[k]
				elif grp == "g12_wrecks" and sec in ["vehicle_wrecks", "icons"]:
					# G12 slice 5d: a wreck made from the definition's own sheet replaces a shared one
					dst[k] = v[k]
				elif grp == "g12_cnb" and sec in ["infantry", "vehicles", "vehicle_wrecks", "icons"]:
					# G12 slice 5b: Human B's own Counter-Nanite line replaces the copies of Human A's pictures
					dst[k] = v[k]
					if sec == "infantry":
						(_man.get("vehicles", {}) as Dictionary).erase(k)
				elif grp == "g71_hive9" and sec in ["vehicles", "infantry", "icons"]:
					dst[k] = v[k]
					if sec != "icons":
						var previous: Dictionary = _man.get("infantry" if sec == "vehicles" else "vehicles", {})
						previous.erase(k)
						var wrecks: Dictionary = _man.get("vehicle_wrecks", {})
						var base: String = v[k].get("g9", {}).get("base", "")
						if not wrecks.has(k) and wrecks.has(base):
							wrecks[k] = wrecks[base]
				elif not dst.has(k):
					dst[k] = v[k]
				elif sec == "lod_icons" and dst[k] is Dictionary and v[k] is Dictionary:
					(dst[k] as Dictionary).merge(v[k], false)
				elif sec == "command_icons" and dst[k] is Array and v[k] is Array:
					# G6 (CR 843): g5_bld and g6_bld both list command icon ids: union, G5 order first
					for x in v[k]:
						if not (dst[k] as Array).has(x):
							(dst[k] as Array).append(x)
		g5_groups.append(grp)
		if grp.begins_with("g6"):
			if not (_man.get("g6_groups") is Array):
				_man["g6_groups"] = []
			(_man.g6_groups as Array).append(grp)
		if not (_man.get("g5_groups") is Array):
			_man["g5_groups"] = []
		(_man.g5_groups as Array).append(grp)


static func _rebase(v, root: String):
	if v is Dictionary:
		var o := {}
		for k in v:
			o[k] = _rebase(v[k], root)
		return o
	if v is Array:
		var a := []
		for x in v:
			a.append(_rebase(x, root))
		return a
	if v is String and (v as String).ends_with(".png") and not (v as String).begins_with("res://"):
		return root + v
	return v


static func manifest() -> Dictionary:
	load_all()
	return _man


static func _ph() -> Texture2D:
	if _placeholder == null:
		var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		img.fill(Color.MAGENTA)
		_placeholder = ImageTexture.create_from_image(img)
	return _placeholder


## Raw file decode (same decoder, same pixels as Image.load_from_file). Decoding the
## bytes ourselves skips Godot's "Loaded resource as image file, this will not work
## on export" warning that load_from_file prints for every IMPORTED res:// PNG (36 per
## test_view6 run: G5 command icons, a_drone_recon, mbt). Exported builds have no raw
## PNG: art_file13.gd reads the imported copy there.
const ArtFile13 = preload("res://presentation/art/art_file13.gd")
static func _raw_image(p: String) -> Image:
	var ext := p.get_extension().to_lower()
	if ext != "png" and ext != "jpg" and ext != "jpeg" and ext != "webp":
		return Image.load_from_file(p)
	if not FileAccess.file_exists(p):
		return ArtFile13.image(p)   # an exported game
	var bytes := FileAccess.get_file_as_bytes(p)
	if bytes.is_empty():
		return null
	var img := Image.new()
	var err := OK
	if ext == "png":
		err = img.load_png_from_buffer(bytes)
	elif ext == "webp":
		err = img.load_webp_from_buffer(bytes)
	else:
		err = img.load_jpg_from_buffer(bytes)
	return img if err == OK else null


## draw12z (probe evidence): files decoded and sheets tinted through _image / _sheet, i.e. on the main thread (worker
## threads call decode / tint_bytes directly), with their time in microseconds.
static var main_decodes := 0
static var main_tints := 0
static var main_us := 0
static var main_files: Array = []   # the last 40 files decoded on the main thread (probe evidence)


static func _image(rel: String) -> Image:
	if _imgs.has(rel):
		return _imgs[rel]
	if _pf_jobs.has(rel):   # B-095: requested ahead: wait for that decode (same bytes) rather than start a second one
		_pf_land(rel, true)
		if _imgs.has(rel):
			return _imgs[rel]
	var t := Time.get_ticks_usec()
	var img := decode(rel, _k8.get(rel) if not anim8_off else null)
	_imgs[rel] = img
	if rel != "":
		main_decodes += 1
		main_us += Time.get_ticks_usec() - t
		main_files.append(rel.get_file())
		if main_files.size() > 40:
			main_files.pop_front()
	return img


## The file as _image builds it (RGBA8, joined with its G8 side sheet when k8, the _k8 entry, is given), without the
## cache. view12e: it touches no shared state, so a worker thread may call it (the main thread reads _k8 for it).
const CUT_DIR := "res://assets/art/g14_upgrade/units/"
static func decode(rel: String, k8 = null) -> Image:
	var img: Image = null
	var p := rel if rel.begins_with("res://") else BASE + rel  # G5 groups carry absolute paths
	if rel != "" and ArtFile13.exists(p):
		img = _raw_image(p)  # the raw PNG from source, its imported copy in an exported game; never a texture (hang)
	elif rel != "" and ResourceLoader.exists(p):
		# exported build: only the imported (lossless) texture is packed, not the raw PNG
		var tex = load(p)
		if tex is Texture2D:
			img = tex.get_image()
	elif rel != "" and p.begins_with(CUT_DIR):   # G13 slice 7: the big sheets of the art upgrade stand in the units' .cut files only
		img = load("res://presentation/art/cut13.gd").sheet(p)
	if img != null and img.is_empty():
		img = null
	if img != null:
		if img.is_compressed():
			img.decompress()
		if img.get_format() != Image.FORMAT_RGBA8:
			img.convert(Image.FORMAT_RGBA8)
		if k8 is Array:
			img = _join8(img, k8)
	return img


# ---------------------------------------------------------------- G8 (ANIM8, G7_REFERENCE 13.9c-52)
## tools/art/g8_anim8.gd bakes the blast throw / knock-down / unconscious / wake-up columns (g61_anim.gd SET8) as side
## sheets in assets/art/g8_anim8/ (the soldier sheets themselves stay untouched). A def whose every sheet has a side
## sheet baked from the same source bytes (md5; not checkable in an export, where the raw PNG is not packed) gets the
## SET8 names appended to its frames, and _image returns sheet + side sheet side by side (columns n0.. = SET8).
const K8_DIR := "res://assets/art/g8_anim8/"
static func _merge_anim8() -> void:
	if anim8_off:
		return
	var p := K8_DIR + "manifest.json"
	if not FileAccess.file_exists(p):
		return
	var m = JSON.parse_string(FileAccess.get_file_as_string(p))
	if not (m is Dictionary) or not (m.get("sheets") is Dictionary) or not (m.get("set") is Array):
		return
	var sh: Dictionary = m.sheets
	var set8: Array = m.set
	var inf = _man.get("infantry")
	if not (inf is Dictionary):
		return
	for def in m.get("defs", []):
		var spec = inf.get(def)
		if not (spec is Dictionary):
			continue
		var frames: Array = spec.get("frames", [])
		if frames.has(set8[0]):
			continue
		var files: Array = [String(spec.get("file", ""))]
		var al = spec.get("alive_sheets", {})
		if al is Dictionary:
			for k in al:
				if al[k] is Dictionary:
					files.append(String(al[k].get("file", "")))
		var ok := true
		for f in files:
			var e = sh.get(f)
			ok = ok and e is Dictionary and int(e.n0) == frames.size() and int(e.fw) == int(spec.get("fw", 0))
			if ok:
				var src: String = String(f) if String(f).begins_with("res://") else BASE + String(f)
				if FileAccess.file_exists(src) and FileAccess.get_md5(src) != String(e.md5):
					ok = false
		if not ok:
			continue
		for f in files:
			var e: Dictionary = sh[f]
			_k8[f] = [K8_DIR + String(e.file), int(e.fw), int(e.n0)]
			if String(e.mask) != "" and String(e.mask_of) != "":
				_k8[String(e.mask_of)] = [K8_DIR + String(e.mask), int(e.fw), int(e.n0)]
		spec["frames"] = frames + set8
		spec["anim8"] = {"base": frames.size(), "v": 1}


static func _join8(img: Image, e: Array) -> Image:
	var side: Image = null
	var sp := String(e[0])
	if ArtFile13.exists(sp):
		side = _raw_image(sp)
	elif ResourceLoader.exists(sp):
		var tex = load(sp)
		if tex is Texture2D:
			side = tex.get_image()
	if side == null or side.is_empty():
		return img
	if side.is_compressed():
		side.decompress()
	if side.get_format() != Image.FORMAT_RGBA8:
		side.convert(Image.FORMAT_RGBA8)
	var w0 := int(e[1]) * int(e[2])
	var out := Image.create(w0 + side.get_width(), maxi(img.get_height(), side.get_height()), false, Image.FORMAT_RGBA8)
	out.blit_rect(img, Rect2i(0, 0, mini(w0, img.get_width()), img.get_height()), Vector2i.ZERO)
	out.blit_rect(side, Rect2i(Vector2i.ZERO, side.get_size()), Vector2i(w0, 0))
	return out


static func _texture(rel: String) -> Texture2D:
	if _texs.has(rel):
		return _texs[rel]
	var img := _image(rel)
	var t: Texture2D = ImageTexture.create_from_image(img) if img != null else _ph()
	_texs[rel] = t
	return t


## Sheet tinted with the team colour wherever the mask is set (mask "" = untinted).
static func _sheet(rel: String, mask: String, col: Color) -> Image:
	var key := "%s|%s" % [rel, col.to_html()]
	if _sheets.has(key):
		return _sheets[key]
	if _tint_jobs.has(key):   # B-108: tinted ahead on the worker pool: wait for it (same bytes) rather than tint a second time
		_tint_land(key, true)
		if _sheets.has(key):
			return _sheets[key]
	var img := _image(rel)
	var m := _image(mask) if mask != "" else null
	if img != null and m != null and m.get_size() == img.get_size():
		var t := Time.get_ticks_usec()
		img = img.duplicate()
		tint_bytes(img, m, tint_lut(col))   # G12 close-out (view12): same pixels as the per-pixel loop, about 10x faster
		main_tints += 1
		main_us += Time.get_ticks_usec() - t
	_sheets[key] = img
	return img


## G12 close-out (view12): team tint table. Tinted colour depends only on the base red byte (team colour times
## 0.45 + 0.9 * red), so the 256 results are made once per colour with the very calls the old per-pixel loop made
## (get_pixel / Color / clamp / set_pixel), which keeps every byte identical. 768 bytes: r, g, b per base red.
## Main thread only (cached); a worker thread gets the table passed in.
static var _tluts: Dictionary = {}
static func tint_lut(col: Color) -> PackedByteArray:
	var key := col.to_html()
	if _tluts.has(key):
		return _tluts[key]
	var src := Image.create(256, 1, false, Image.FORMAT_RGBA8)
	for r in 256:
		src.set_pixel(r, 0, Color8(r, 0, 0, 255))
	var dst := Image.create(256, 1, false, Image.FORMAT_RGBA8)
	for x in 256:
		var b := src.get_pixel(x, 0)
		var k := 0.45 + b.r * 0.9
		dst.set_pixel(x, 0, Color(col.r * k, col.g * k, col.b * k, 1.0).clamp())
	var d := dst.get_data()
	var lut := PackedByteArray()
	lut.resize(768)
	for x in 256:
		lut[x * 3] = d[x * 4]
		lut[x * 3 + 1] = d[x * 4 + 1]
		lut[x * 3 + 2] = d[x * 4 + 2]
	_tluts[key] = lut
	return lut


## Tints img in place where the mask m is not clear (alpha kept), from a tint_lut table. Works on the byte arrays, so
## it is safe on a worker thread for images no other thread touches. No-op when the sizes or formats do not fit.
static func tint_bytes(img: Image, m: Image, lut: PackedByteArray) -> void:
	if img == null or m == null or m.get_size() != img.get_size() or lut.size() != 768 or img.has_mipmaps():
		return
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	var md: PackedByteArray = m.get_data() if m.get_format() == Image.FORMAT_RGBA8 and not m.has_mipmaps() else PackedByteArray()
	if md.is_empty():
		var mc := m.duplicate()
		mc.clear_mipmaps()
		mc.convert(Image.FORMAT_RGBA8)
		md = mc.get_data()
	var d := img.get_data()
	var n := d.size()
	var i := 3
	while i < n:
		if md[i] != 0:
			var j := d[i - 3] * 3
			d[i - 3] = lut[j]
			d[i - 2] = lut[j + 1]
			d[i - 1] = lut[j + 2]
		i += 4
	img.set_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, d)


static func _frame(rel: String, mask: String, col: Color, fw: int, fh: int, cx: int, cy: int) -> Texture2D:
	var key := "%s|%s|%d|%d" % [rel, col.to_html(), cx, cy]
	if _frames.has(key):
		return _frames[key]
	var sheet := _sheet(rel, mask, col)
	var t: Texture2D = _ph()
	if sheet != null and (cx + 1) * fw <= sheet.get_width() and (cy + 1) * fh <= sheet.get_height():
		t = ImageTexture.create_from_image(sheet.get_region(Rect2i(cx * fw, cy * fh, fw, fh)))
	_frames[key] = t
	return t


static func _ihash(x: int, y: int, s: int) -> int:
	var h := (x * 374761393 + y * 668265263 + s * 1442695041) & 0xFFFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
	return (h ^ (h >> 16)) & 0xFFFF


# ---------------------------------------------------------------- terrain
static func terrain_texture(code: int, variant: int) -> Texture2D:
	load_all()
	var t: Dictionary = _man.get("terrain", {}).get(str(code), {})
	if t.is_empty():
		return _ph()
	var n := maxi(1, int(t.get("variants", 1)))
	return _texture("terrain/%s_%d.png" % [String(t.name), posmod(variant, n)])


static func terrain_variants(code: int) -> int:
	load_all()
	if code == 4:  # water: variants are animation phases; a static bake uses phase 0 (seamless waves)
		return 1
	return maxi(1, int(_man.get("terrain", {}).get(str(code), {}).get("variants", 1)))


## Animated water tile for time t (seconds). Optional API.
static func water_frame(t_seconds: float) -> Texture2D:
	return terrain_texture(4, int(floor(t_seconds * 3.0)))


static func decor(code: int, cell: Vector2i) -> Dictionary:
	load_all()
	var kind := ""
	var h := _ihash(cell.x, cell.y, 17)
	if code == 3:
		kind = "tree"
	elif code == 7 and h % 100 < 70:
		kind = "rock"
	if kind == "":
		return {}
	var list: Array = _man.get("decor", {}).get(kind, [])
	if list.is_empty():
		return {}
	var d: Dictionary = list[_ihash(cell.x, cell.y, 23) % list.size()]
	var jx := _ihash(cell.x, cell.y, 29) % 13 - 6
	var jy := _ihash(cell.x, cell.y, 31) % 7 - 3
	return {"texture": _texture(String(d.file)), "offset": Vector2(-float(d.pivot[0]) + jx, -float(d.pivot[1]) + jy)}


# ---------------------------------------------------------------- entities
static func facing_index(facing: float) -> int:
	# G8 ART8/ANIM8: world bearing row, then ViewFacing.sheet_row shifts for camera (4 view × 2 rows = 8).
	var VF = load("res://presentation/view/view_facing.gd")
	var row := posmod(int(round(facing / FACING_STEP)), 8)
	return VF.sheet_row(row) if VF != null else row


## Four-facing sheets store the even rows of the standard eight-facing layout.
static func unit_sheet_row(row: int, facings: int) -> int:
	return ((row + 1) >> 1) & 3 if facings == 4 else row


static func entity_sprite(e: Dictionary, team_color: Color, anim_time: float) -> Dictionary:
	load_all()
	var def := String(e.get("def", ""))
	match String(e.get("kind", "")):
		"unit":
			var spec: Dictionary = _man.get("infantry", {}).get(def, _man.get("vehicles", {}).get(def, {}))
			if not spec.is_empty():
				var frames: Array = spec.frames
				var boring := String(e.get("boring", ""))
				var fi := unit_frame(e, spec, anim_time)
				var row := facing_index(float(e.get("facing", 0.0)))
				var srow := unit_sheet_row(row, int(spec.get("facings", 8)))
				var kit := _kit13(e, def, spec, maxi(0, fi), srow, team_color, anim_time) if e.has("kits13") or e.has("design13") else {}   # G13 slice 7
				if not kit.is_empty():
					fi = kit.body
				var out := {}
				if hd_on:   # G12 slice 12 (HD12): the hi-def frame, same size and offset as the normal one
					out = hd_sprite(spec, team_color, maxi(0, fi), srow)
				var used_hd := not out.is_empty()
				if out.is_empty():
					out = _sheet_sprite(spec, team_color, maxi(0, fi), srow)
				# G12 MOTION12: the spin layer (rotor / prop / fan / cutter) for this frame, drawn by the caller over the body
				# at the same anchor: "spin": {texture, offset} (absent on skip frames / units without spin12)
				var sp12 := spin12_cols(def, spec, frames)
				if not sp12.is_empty():
					var stt := "work" if boring != "" or is_working(e) else ("move" if bool(e.get("moving", false)) or bool(e.get("airborne", false)) else "idle")
					var VA = load("res://presentation/view/veh_anim61.gd")
					var scol: int = VA.spin_col(sp12, int(e.get("id", 0)), stt, anim_time, maxi(0, fi))
					if scol >= 0:
						var spt = spin_texture(sp12, scol, srow, used_hd)
						if spt != null:
							out = out.duplicate()
							out["spin"] = {"texture": spt, "offset": Vector2(-float(spec.pivot[0]), -float(spec.pivot[1]))}
				if not kit.is_empty() and used_hd == (int(kit.k) == 2):   # both sharp or both soft
					out["kit"] = kit.over   # {texture, offset}: drawn over the body and its spin layer, at the same anchor
				return out
		"building":
			var b: Dictionary = _man.get("buildings", {}).get(def, {})
			if not b.is_empty():
				var st := "built"
				if not bool(e.get("built", true)):
					st = "build_%d" % clampi(int(float(e.get("progress", 0.0)) * 3.0), 0, 2)
				var s: Dictionary = b.states.get(st, b.states.built)
				var img := _sheet(String(s.file), String(s.mask), team_color)
				if img != null:
					return {"texture": _frame(String(s.file), String(s.mask), team_color, img.get_width(), img.get_height(), 0, 0),
						"offset": Vector2(-float(b.pivot[0]), -float(b.pivot[1])), "flip_h": false}
		"resource":
			var r: Dictionary = _man.get("resources", {}).get(String(e.get("res", def)), _man.get("resources", {}).get(def, {}))
			if not r.is_empty():
				return {"texture": _texture(String(r.file)), "offset": Vector2(-float(r.pivot[0]), -float(r.pivot[1])), "flip_h": false}
		"wreck":
			var vw: Dictionary = _man.get("vehicle_wrecks", {}).get(def, {})
			if not vw.is_empty():
				var facings := maxi(1, int(vw.get("facings", 1)))
				var row := unit_sheet_row(facing_index(float(e.get("facing", 0.0))), facings)
				return _sheet_sprite(vw, Color.WHITE, 0, posmod(row, facings), false)
			var rb: Dictionary = _man.get("rubble", {}).get(str(clampi(int(e.get("size", 1)), 1, 3)), {})
			if not rb.is_empty():
				return {"texture": _texture(String(rb.file)), "offset": Vector2(-float(rb.pivot[0]), -float(rb.pivot[1])), "flip_h": false}
	return placeholder_for(e, team_color)  # G5 scaffold: team-tinted silhouette by class (was a magenta square)


## G13 slice 7: the package kits on unit e (its "kits13" text or design13): {body: the frame column drawn under them, k: density, over: {texture,
## offset}}; {} without kits, or while their sheets are still being read (the vehicle is drawn as it is until then).
static var _look_scr = null
static func _look13():   # loaded late: package_look13.gd names this script
	if _look_scr == null:
		_look_scr = load("res://presentation/view/package_look13.gd")
	return _look_scr


static func _kit13(e: Dictionary, def: String, spec: Dictionary, fi: int, srow: int, team: Color, anim_time: float) -> Dictionary:
	var kits: String = _look13().of(e)
	var k := _density13(spec)
	if kits == "" or int(spec.get("facings", 8)) != 8 or not _look13().ready(def, kits, k):
		return {}
	var hp := float(e.get("hp_frac", float(e.get("hp", 1.0)) / maxf(1.0, float(e.get("max_hp", e.get("hp", 1.0))))))
	var cols: Vector2i = _look13().columns(def, spec, fi, bool(e.get("moving", false)), int(e.get("id", 0)), hp, anim_time)
	var over: Dictionary = _look13().over(def, spec, kits, cols, srow, team, k)
	return {} if over.is_empty() else {"body": cols.x, "k": k, "over": over}


## The density entity_sprite draws spec at: 2 hi-def, 1 normal.
static func _density13(spec: Dictionary) -> int:
	var h = spec.get("hd")
	return 2 if hd_on and h is Dictionary and int(h.get("k", 0)) == 2 and String(h.get("file", "")) != "" and int(spec.get("facings", 8)) == 8 else 1


## B-108: the sheet column entity_sprite draws for unit e (its state, and its ANIM12 set at anim_time); -1 when the sheet has no such
## frame (column 0 is drawn then). Same rules, moved out of entity_sprite so the bunker switch can name the frame it warms.
static func unit_frame(e: Dictionary, spec: Dictionary, anim_time: float) -> int:
	var def := String(e.get("def", ""))
	var frames: Array = spec.frames
	var fi := 0
	var boring := String(e.get("boring", ""))
	if boring != "" and frames.has("bore_0"):
		fi = bore_frame(frames, boring, anim_time, int(e.get("id", 0)))
	elif int(e.get("firing", 0)) > 0:
		fi = frames.find("fire")
	elif bool(e.get("deployed", false)) and frames.has("deployed"):
		fi = frames.find("deployed")  # G4b: mortar set up (ART-U-3 CR seq 1935)
	elif is_working(e) and frames.has("work"):
		fi = frames.find("work")      # G4b: engineer laying a mine / planting a charge
	elif is_unloading(e) and frames.has("unload"):
		fi = frames.find("unload")    # G4b: APC / halftrack ramp down
	elif bool(e.get("moving", false)):
		var ph := int(floor(anim_time * 6.0 + int(e.get("id", 0)) * 0.37))
		if frames.has("walk_a"):
			fi = frames.find("walk_a") if ph % 2 == 0 else frames.find("walk_b")
		elif frames.has("worm_0"):
			fi = bore_frame(frames, "level", anim_time, int(e.get("id", 0)))   # G12: a worm borer snakes as it drives
		elif frames.has("track_1"):
			fi = frames.find(["move", "track_1", "track_2"][posmod(ph, 3)])
		else:
			fi = frames.find("move") if ph % 2 == 0 else 0
	var v12 := anim12_cols(def, spec, frames)   # G12 slice 12 (ANIM12): same sets as the batch path
	if not v12.is_empty() and boring == "" and not (bool(e.get("deployed", false)) and frames.has("deployed")) \
			and not (is_working(e) and frames.has("work")) and not (is_unloading(e) and frames.has("unload")):
		fi = anim12_frame(e, v12, maxi(0, fi), anim_time)
	return fi


## G12 slice 12 (ANIM12): vehicle selector columns of def (BatchArt.veh_cols), {} unless the sheet has an ANIM12 set.
static var _v12: Dictionary = {}
static func anim12_cols(def: String, spec: Dictionary, frames: Array) -> Dictionary:
	var v = _v12.get(def)
	if v == null:
		v = {}
		var an = spec.get("anim61")
		if an is Dictionary and (an.has("idle12") or an.has("move12") or an.has("fire12")):
			var d: Dictionary = load("res://presentation/view/batch_art.gd").veh_cols(spec, frames)
			if load("res://presentation/view/veh_anim61.gd").has12(d):
				v = d
		_v12[def] = v
	return v


## G12 MOTION12: the unit's spin layer (BatchArt.spin12_of), {} when it has none. Cached per def.
static var _sp12: Dictionary = {}
static func spin12_cols(def: String, spec: Dictionary, frames: Array) -> Dictionary:
	var v = _sp12.get(def)
	if v == null:
		v = load("res://presentation/view/batch_art.gd").spin12_of(spec, frames)
		_sp12[def] = v
	return v


## G12 MOTION12: one cell (col, sheet row) of a spin layer as a texture, untinted (team tint off). hd: from hd_file (2x
## cell) with mipmaps and linear filtering, reporting the normal cell size like hd_sprite. null when the sheet is missing
## or too small.
static var _spt: Dictionary = {}
static func spin_texture(sp12: Dictionary, col: int, row: int, hd: bool):
	var file := String(sp12.get("hd_file", "")) if hd else String(sp12.get("file", ""))
	if file == "":
		hd = false
		file = String(sp12.get("file", ""))
	var key := "%s|%d|%d" % [file, col, row]
	if _spt.has(key):
		return _spt[key]
	if _spin_jobs.has(key):   # B-108: cut ahead on the worker pool: wait for it (same bytes) rather than cut it a second time
		_spin_land(key, true)
		if _spt.has(key):
			return _spt[key]
	var t = null
	var k := 2 if hd else 1
	var fw := int(sp12.get("fw", 0))
	var fh := int(sp12.get("fh", 0))
	var img: Image = null if _spin_cut(sp12) else _image(file)
	if _spin_cut(sp12) or (img != null and fw > 0 and fh > 0 and img.get_width() >= (col + 1) * fw * k and img.get_height() >= (row + 1) * fh * k):
		var fr: Image = _cut13().cell_work(sp12, _cut13().spin_index(sp12.def), PackedByteArray(), col, row, k) if img == null \
				else img.get_region(Rect2i(col * fw * k, row * fh * k, fw * k, fh * k))
		if hd:
			if img != null or not _cut13().edged(_cut13().spin_index(sp12.def)):
				fr.fix_alpha_edges()
			fr.generate_mipmaps()
		t = _spin_tex(fr, fw, fh, hd)
	_spt[key] = t
	return t


## G13 slice 7: does Cut13 hold this turning layer cell by cell? Main thread.
static func _spin_cut(sp12: Dictionary) -> bool:
	return String(sp12.get("def", "")) != "" and not _cut13().spin_index(String(sp12.def)).is_empty()


## The texture spin_texture keeps for a cut spin cell fr (hd: alpha edges fixed and mipmapped already).
static func _spin_tex(fr: Image, fw: int, fh: int, hd: bool) -> Texture2D:
	if not hd:
		return ImageTexture.create_from_image(fr)
	var it := ImageTexture.create_from_image(fr)
	it.set_size_override(Vector2i(fw, fh))
	var ct := CanvasTexture.new()
	ct.diffuse_texture = it
	ct.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return ct


## B-108: a spin cell cut on the worker pool for the surface warm-up (B-083 rule as the decodes: the worker writes only its pre-filled result,
## task ids stay on the main thread, each waited once: hd_pump when finished, spin_texture when the draw needs it first, hd_flush, hd_clear).
static var _spin_jobs: Dictionary = {}   # spin_texture key -> {id, out, fw, fh, hd}, main thread only


## Starts the cut of spin cell (col, row) as spin_texture(sp12, col, row, hd) makes it, when its sheet is loaded and it is not made or running.
static func _spin_start(sp12: Dictionary, col: int, row: int, hd: bool) -> void:
	var file := String(sp12.get("hd_file", "")) if hd else String(sp12.get("file", ""))
	if file == "":
		hd = false
		file = String(sp12.get("file", ""))
	var key := "%s|%d|%d" % [file, col, row]
	var k := 2 if hd else 1
	var fw := int(sp12.get("fw", 0))
	var fh := int(sp12.get("fh", 0))
	var img = _imgs.get(file)
	if _spin_cut(sp12):
		if not _spt.has(key) and not _spin_jobs.has(key):
			var o := {"img": null}
			_spin_jobs[key] = {"id": WorkerThreadPool.add_task(_spin_cut_work.bind(sp12, _cut13().spin_index(sp12.def), col, row, hd, o), false, "spin cell"),
				"out": o, "fw": fw, "fh": fh, "hd": hd}
		return
	if _spt.has(key) or _spin_jobs.has(key) or not (img is Image) or fw <= 0 or fh <= 0 \
			or img.get_width() < (col + 1) * fw * k or img.get_height() < (row + 1) * fh * k:
		return
	var out := {"img": null}
	var id := WorkerThreadPool.add_task(_spin_work.bind(img, Rect2i(col * fw * k, row * fh * k, fw * k, fh * k), hd, out), false, "spin cell")
	_spin_jobs[key] = {"id": id, "out": out, "fw": fw, "fh": fh, "hd": hd}


## Worker thread: reads img (never written once loaded), writes only the pre-filled out["img"].
static func _spin_work(img: Image, r: Rect2i, hd: bool, out: Dictionary) -> void:
	var fr := img.get_region(r)
	if hd:
		fr.fix_alpha_edges()
		fr.generate_mipmaps()
	out["img"] = fr


## The same for a turning layer Cut13 holds: reads the one cell from the unit's file.
static func _spin_cut_work(sp12: Dictionary, idx: Dictionary, col: int, row: int, hd: bool, out: Dictionary) -> void:
	var fr: Image = _cut_scr.cell_work(sp12, idx, PackedByteArray(), col, row, 2 if hd else 1)
	if fr != null and hd:
		if not _cut_scr.edged(idx):
			fr.fix_alpha_edges()
		fr.generate_mipmaps()
	out["img"] = fr


## Waits for the cut of key (once) and, when keep and the cell is still not made, keeps its texture in _spt.
static func _spin_land(key: String, keep: bool) -> void:
	var j: Dictionary = _spin_jobs[key]
	WorkerThreadPool.wait_for_task_completion(int(j.id))
	_spin_jobs.erase(key)
	if keep and not _spt.has(key) and j.out.img != null:
		_spt[key] = _spin_tex(j.out.img, int(j.fw), int(j.fh), bool(j.hd))


## G12 slice 12 (ANIM12): the non-batch frame of an ANIM12 unit, by the same rules as VehAnim61.pick12. No motion
## state here: a proxy may carry fire_age (s since the shot), turn_rate (rad/s), dist (tiles travelled), hp_frac;
## else a firing unit replays fire12 + reload12 back to back, distance is time x 1.5 tiles/s.
static func anim12_frame(e: Dictionary, v12: Dictionary, base: int, anim_time: float) -> int:
	var VA = load("res://presentation/view/veh_anim61.gd")
	var id := int(e.get("id", 0))
	var moving := bool(e.get("moving", false))
	var firing := int(e.get("firing", 0)) > 0
	var age := float(e.get("fire_age", -1.0))
	if age < 0.0 and firing:
		var per := float(v12.get("fire12_s", VA.FIRE12_S)) + float(v12.get("reload12_s", VA.RELOAD12_S))
		age = fposmod(anim_time + float(id) * 0.37, per)
	var hp := float(e.get("hp_frac", float(e.get("hp", 1.0)) / maxf(1.0, float(e.get("max_hp", e.get("hp", 1.0))))))
	# no distance on a plain entity: move12 steps 6 frames per second, the old non-batch move / walk cadence
	var ml: Array = v12.get("move12", [0])
	var dist := float(e.get("dist", (anim_time * 6.0 + float(id) * 0.37 + 0.001) / (float(v12.get("move12_tile", VA.TILE12)) * maxf(1.0, ml.size()))))
	return int(VA.pick12(v12, base, not moving and not firing, moving, firing, age, float(e.get("turn_rate", 0.0)),
		dist, id, hp, anim_time))


## G12 BOR-06: the frame of a borer that is cutting. `dir` is "level" (along a floor) or "up" (to the surface).
## A worm borer (Delver) swings side to side when it cuts level and up and down when it climbs. A borer with a
## pitching head (Phantom) lays the head flat to cut level and tilts it up to climb. The others turn their cutter.
static func bore_frame(frames: Array, dir: String, anim_time: float, id: int) -> int:
	var ph := int(floor(anim_time * 8.0 + id * 0.37))
	var set := "dive" if dir == "up" else "worm"
	if frames.has(set + "_0"):
		var n := 0
		while frames.has("%s_%d" % [set, n]):
			n += 1
		return frames.find("%s_%d" % [set, posmod(ph, n)])
	if dir != "up" and frames.has("level_0"):   # a rigid borer with a pitching head lays it flat to cut level
		return frames.find("level_%d" % posmod(ph, 3))
	return frames.find("bore_%d" % posmod(ph, 3))


## G4b (UI4B-3): engineer at work. Accepts a live unit dict (order lay_mine / plant_charge with
## order.t > 0) or a render proxy carrying `working`.
static func is_working(e: Dictionary) -> bool:
	if bool(e.get("working", false)):
		return true
	var o = e.get("order")
	if not (o is Dictionary):
		return false
	var ot = o.get("type")
	return (ot == "lay_mine" or ot == "plant_charge") and int(o.get("t", 0)) > 0


## G4b (UI4B-3): carrier unloading. A render proxy carries `unloading` (snapshot FLAG_UNLOAD);
## a live dict counts while it still has cargo and is within 4 tiles of its unload_order target.
static func is_unloading(e: Dictionary) -> bool:
	if bool(e.get("unloading", false)):
		return true
	var uo = e.get("unload_order")
	if not (uo is Dictionary) or (e.get("cargo", []) as Array).is_empty():
		return false
	var tg = uo.get("target")
	return tg is Vector2 and e.get("pos") is Vector2 and (e.pos as Vector2).distance_to(tg) <= 4.0


## Bridge-span overlay for ONE bridge cell (G2). state: "intact" | "damaged" | "ruined".
## Draw at world_to_screen(cell + Vector2(0.5, 0.5)) + offset (anchor = cell centre, like decor()),
## over the terrain bake and under entities. The outer cells of the |x - y| <= 1 road band carry the
## railings (side from sign(cell.x - cell.y)); the variant is deterministic per cell.
## Unknown state or missing art -> {texture: placeholder, offset: (-8, -16)}.
static func bridge_overlay(state: String, cell: Vector2i) -> Dictionary:
	load_all()
	var b: Dictionary = _man.get("bridge", {})
	var d := cell.x - cell.y
	var side := "r" if d > 0 else ("l" if d < 0 else "c")
	var st: Dictionary = b.get("states", {}).get(state, {})
	var files: Array = st.get(side, [])
	if files.is_empty():
		return {"texture": _ph(), "offset": Vector2(-8, -16)}
	var rel := String(files[_ihash(cell.x, cell.y, 41) % files.size()])
	var piv: Array = b.get("pivot", [32, 40])
	return {"texture": _texture(rel), "offset": Vector2(-float(piv[0]), -float(piv[1]))}


# ---------------------------------------------------------------- G6 fx sheets + command icons (VIEW6, CR 843)
## ART-G6b fx_g6 sheet spec {file, mask, frames, fw, fh, pivot}: mine_marker (2 frames: flag, blink),
## garrison_pip (2: empty slot, filled in the team colour via its mask), sonar_ping (8: expanding iso ring).
## {} when the g6_bld group has not shipped (callers keep their procedural fallback).
static func fx_g6_spec(name: String) -> Dictionary:
	load_all()
	var s = (_man.get("fx_g6", {}) as Dictionary).get(name)
	return s if s is Dictionary and (s as Dictionary).has("file") else {}


## Frame `frame` (wraps) of an fx_g6 sheet as {texture, offset = -pivot, flip_h}, tinted with `team` where the
## sheet's mask is set; {} = no sheet.
static func fx_g6(name: String, frame: int, team := Color.WHITE) -> Dictionary:
	var s := fx_g6_spec(name)
	if s.is_empty():
		return {}
	return _sheet_sprite(s, team, posmod(frame, maxi(1, int(s.get("frames", 1)))), 0, s.has("mask"))


## ART-G6b command icon set {commands: [...], modes: [...]}; each id's art is ArtCatalog.icon(id).
static func command_icons() -> Dictionary:
	load_all()
	var c = _man.get("command_icons", {})
	return c if c is Dictionary else {}


## G12 slice 12 (HD12): hi-def unit art switch (ART_HD=0 in the environment turns it off; BatchArt.hd is the batch twin).
static var hd_on := OS.get_environment("ART_HD") != "0"


## Frame (frame, row) of a unit's hi-def sheet (spec.hd {k: 2, file, mask}) as a sprite dict like _sheet_sprite: the texture
## holds k times the pixels (with mipmaps, linear filtering) but reports the normal cell size (size override), so a
## consumer that draws it at its size and offset puts the unit exactly where and as big as the normal frame. {} when the
## unit has no hi-def sheet, the sheet is not k times the cell, or it has no such column (normal frame then).
static var _hdf: Dictionary = {}
static func hd_sprite(spec: Dictionary, col: Color, frame: int, row: int) -> Dictionary:
	var h = spec.get("hd")
	if not (h is Dictionary) or int(h.get("k", 0)) != 2 or String(h.get("file", "")) == "":
		return {}
	if int(spec.get("facings", 8)) != 8:   # four-facing sheets keep the normal frame (see BatchArt.hd_spec)
		return {}
	var k := 2
	var fw := int(spec.fw)
	var fh := int(spec.fh)
	var key := "%s|%s|%d|%d" % [String(h.file), col.to_html(), frame, row]
	var t = _hdf.get(key)
	if t == null:
		_hd_drawn.erase(key)   # built here (never cached, or the cache was cleared): its neighbours are due again
		t = false
		var t0 := Time.get_ticks_usec()
		var fr := hd_frame(spec, col, frame, row)
		if fr != null:
			t = hd_texture(fr, fw, fh)
		_hdf[key] = t
		hd_sync_builds += 1
		hd_sync_us += Time.get_ticks_usec() - t0
	if hd_ahead_on:
		_hd_ahead(key, spec, col, frame, row)
	if not (t is Texture2D):
		return {}
	return {"texture": t, "offset": Vector2(-float(spec.pivot[0]), -float(spec.pivot[1])), "flip_h": false, "hd": k}


## B-082: hi-def frames a unit is about to turn to, built ahead on worker threads (B-083 rule: a worker writes only into its pre-filled
## result, task ids stay on the main thread). The first draw of (frame, row) queues the same frame at the two sheet rows each side; hd_sprite
## pumps once a frame: finished builds become the texture the synchronous build makes (same image function), new ones start, within
## HD_BUDGET_USEC. A frame drawn before its build lands is built synchronously as before: a draw never waits and never shows anything else.
const HD_BUDGET_USEC := 1000
const HD_RUNNING := 4     # builds on the worker pool at once
const HD_QUEUE := 64      # queued builds; the oldest is dropped past this
const HD_DRAWN := 4096    # drawn keys remembered; the set starts over past this (rows are queued again, nothing else)
static var hd_ahead_on := true
static var hd_ahead_built := 0    # builds landed from a worker (probe evidence)
static var hd_sync_builds := 0   # builds made on first draw, on the main thread (sheet loads included)
static var hd_sync_us := 0
static var _hd_drawn: Dictionary = {}    # keys drawn once (their neighbours were queued)
static var _hd_queue: Array = []         # [key, spec, col, frame, row], oldest first
static var _hd_queued: Dictionary = {}   # key -> true while in _hd_queue
static var _hd_jobs: Dictionary = {}     # key -> {id, out, img, file, fw, fh}, running (main thread only)
static var _hd_pumped := -1


## The frame after `frame` in its numbered sequence (move12_0 .. move12_5, round again), or `frame` when it stands alone.
static func _next_frame(frames: Array, frame: int) -> int:
	var n := String(frames[frame])
	var base := n.rstrip("0123456789")
	if base == n:
		return frame
	if frame + 1 < frames.size() and String(frames[frame + 1]).rstrip("0123456789") == base:
		return frame + 1
	var i := frame
	while i > 0 and String(frames[i - 1]).rstrip("0123456789") == base and String(frames[i - 1]) != base:
		i -= 1
	return i


static func _hd_ahead(key: String, spec: Dictionary, col: Color, frame: int, row: int) -> void:
	hd_pump()
	if _hd_drawn.has(key):
		return
	if _hd_drawn.size() >= HD_DRAWN:
		_hd_drawn.clear()
	_hd_drawn[key] = true
	var due := [[frame, posmod(row + 1, 8)], [frame, posmod(row - 1, 8)], [frame, posmod(row + 2, 8)], [frame, posmod(row - 2, 8)]]
	if bool(spec.get("cut", false)):   # G13 slice 7: a frame of a cut sheet is read from its file, so the next one of the sequence comes first
		due.push_front([_next_frame(spec.frames, frame), row])
	for q in due:
		var fi: int = q[0]
		var r: int = q[1]
		var k2 := "%s|%s|%d|%d" % [String(spec.hd.file), col.to_html(), fi, r]
		if _hdf.has(k2) or _hd_jobs.has(k2) or _hd_queued.has(k2):
			continue
		_hd_queue.append([k2, spec, col, fi, r])
		_hd_queued[k2] = true
		if _hd_queue.size() > HD_QUEUE:
			_hd_queued.erase(_hd_queue.pop_front()[0])


## Once a process frame (main thread): lands finished builds, then starts queued ones, while the frame's HD_BUDGET_USEC lasts.
static func hd_pump() -> void:
	var f := Engine.get_process_frames()
	if f == _hd_pumped:
		return
	_hd_pumped = f
	var t0 := Time.get_ticks_usec()
	_pf_pump(t0)
	for key in _tint_jobs.keys():   # B-108
		if Time.get_ticks_usec() - t0 >= HD_BUDGET_USEC:
			break
		if WorkerThreadPool.is_task_completed(int(_tint_jobs[key].id)):
			_tint_land(key, true)
	for key in _spin_jobs.keys():   # B-108
		if Time.get_ticks_usec() - t0 >= HD_BUDGET_USEC:
			break
		if WorkerThreadPool.is_task_completed(int(_spin_jobs[key].id)):
			_spin_land(key, true)
	for key in _hd_jobs.keys():
		if Time.get_ticks_usec() - t0 >= HD_BUDGET_USEC:
			break
		if WorkerThreadPool.is_task_completed(int(_hd_jobs[key].id)):
			_hd_land(key)
	while not _hd_queue.is_empty() and _hd_jobs.size() < HD_RUNNING and Time.get_ticks_usec() - t0 < HD_BUDGET_USEC:
		var q: Array = _hd_queue.pop_front()
		_hd_queued.erase(q[0])
		_hd_start(q[0], q[1], q[2], q[3], q[4])


## Waits for every running build and lands it (tests; a level change may call it too).
static func hd_flush() -> void:
	for key in _hd_jobs.keys():
		_hd_land(key)
	for rel in _pf_jobs.keys():
		_pf_land(rel, true)
	for key in _tint_jobs.keys():
		_tint_land(key, true)
	for key in _spin_jobs.keys():
		_spin_land(key, true)


## Empties the hi-def frame cache and the build ahead with it: running builds are waited and dropped (none lands), the queue and the drawn keys
## are cleared, so the next draw queues its neighbours again. Use it instead of clearing _hdf by hand.
static func hd_clear() -> void:
	for key in _hd_jobs.keys():
		_hd_land(key, false)
	for rel in _pf_jobs.keys():
		_pf_land(rel, false)
	for key in _tint_jobs.keys():
		_tint_land(key, false)
	for key in _spin_jobs.keys():
		_spin_land(key, false)
	_hd_queue.clear()
	_hd_queued.clear()
	_hd_drawn.clear()
	_hdf.clear()


## B-095: the first draw of a def's hi-def frame loaded its sheet and mask (a PNG decode, mean ~190 ms each) on the main thread, 15 of them at
## the first entry to a bunker floor. prefetch_units / prefetch_sheets start those decodes on the worker pool ahead (same B-083 rule: a worker
## writes only its pre-filled result, task ids and the request list stay on the main thread, every task is waited exactly once: when _image needs
## the file, when hd_pump sees it finished, in hd_flush / hd_clear). A sheet needed with no request, or with the request beyond PF_MAX, loads
## synchronously as before; decode is the same function, so the pixels are the same.
const PF_MAX := 64        # sheet decodes requested and not yet landed; further requests are ignored (they load on first draw)
const PF_BUDGET_USEC := 1000
static var pf_requested := 0    # decodes started on a worker (probe evidence)
static var pf_landed := 0       # of those, landed into _imgs
static var _pf_jobs: Dictionary = {}   # rel -> {id, out}, main thread only


## Unit dicts (entities with "def"): every sheet a draw of the def reads is requested: its hi-def sheet and mask, the normal sheet and mask, and
## the spin layer's files. Main thread.
static func prefetch_units(units: Array) -> void:
	load_all()
	var seen := {}
	for u in units:
		var def := String(u.get("def", "")) if u is Dictionary else ""
		if def == "" or seen.has(def):
			continue
		seen[def] = true
		prefetch_sheets(unit_files(def))


## The files a draw of unit def reads: the normal sheet and mask, the hi-def sheet and mask, the spin layer's files ("" where there is none);
## [] for a def without a unit sheet.
static func unit_files(def: String) -> Array:
	load_all()
	var spec: Dictionary = _man.get("infantry", {}).get(def, _man.get("vehicles", {}).get(def, {}))
	if spec.is_empty():
		return []
	var cut := bool(spec.get("cut", false))   # G13 slice 7: its sheets are never read whole
	var rels: Array = [] if cut else [String(spec.get("file", "")), String(spec.get("mask", ""))]
	var h = spec.get("hd")
	if hd_on and not cut and h is Dictionary and int(h.get("k", 0)) == 2 and int(spec.get("facings", 8)) == 8:
		rels.append_array([String(h.get("file", "")), String(h.get("mask", ""))])
	var sp12 := spin12_cols(def, spec, spec.get("frames", []))
	if not sp12.is_empty() and not _spin_cut(sp12):
		rels.append_array([String(sp12.get("file", "")), String(sp12.get("hd_file", "")) if hd_on else ""])
	return rels


## B-108: true when every file of rels is in _imgs. The others are requested (prefetch_sheets); nothing here waits or decodes, so a caller can
## look again on a later frame. Main thread.
static func sheets_ready(rels: Array) -> bool:
	prefetch_sheets(rels)
	for rel in rels:
		if String(rel) != "" and not _imgs.has(String(rel)):
			return false
	return true


## B-108: true while a sheet decode requested ahead has not landed (a draw of that file now would wait for it).
static func decoding() -> bool:
	return not _pf_jobs.is_empty()


## B-108: the picture entity_sprite will draw for unit e at anim_time, made ahead without ever waiting. False, with nothing done, while the def's
## sheets are not all decoded (they are requested); the caller tries again later. Else true: its hi-def frame is queued to the build-ahead
## workers (hd_frame_image; hd_pump lands it as the texture hd_sprite keeps), or a unit drawn from its normal sheet gets its team-tinted frame
## here (_sheet_sprite, as the draw). Main thread.
static func warm_unit(e: Dictionary, team_color: Color, anim_time: float) -> bool:
	var def := String(e.get("def", ""))
	var rels := unit_files(def)
	var spec: Dictionary = _man.get("infantry", {}).get(def, _man.get("vehicles", {}).get(def, {}))
	var cut := bool(spec.get("cut", false))
	if rels.is_empty() and not cut:
		return true
	if not sheets_ready(rels):
		return false
	if (e.has("kits13") or e.has("design13")) and _look13().of(e) != "" and not _look13().ready(def, _look13().of(e), _density13(spec)):   # G13 slice 7
		return false
	var fi := maxi(0, unit_frame(e, spec, anim_time))
	var srow := unit_sheet_row(facing_index(float(e.get("facing", 0.0))), int(spec.get("facings", 8)))
	var h = spec.get("hd")
	if cut and not hd_on:   # G13 slice 7: one small picture, made here
		_sheet_sprite(spec, team_color, fi, srow)
		_warm_spin(e, def, spec, fi, srow, anim_time, hd_on)
		return true
	if hd_on and h is Dictionary and int(h.get("k", 0)) == 2 and String(h.get("file", "")) != "" and int(spec.get("facings", 8)) == 8:
		var key := "%s|%s|%d|%d" % [String(h.file), team_color.to_html(), fi, srow]
		if not (_hdf.has(key) or _hd_jobs.has(key) or _hd_queued.has(key)):
			_hd_queue.append([key, spec, team_color, fi, srow])
			_hd_queued[key] = true
			if _hd_queue.size() > HD_QUEUE:
				_hd_queued.erase(_hd_queue.pop_front()[0])
		_warm_spin(e, def, spec, fi, srow, anim_time, true)
		return true
	var mask := String(spec.get("mask", ""))
	var img = _imgs.get(String(spec.file))
	var m = _imgs.get(mask) if mask != "" else null
	if img is Image and m is Image and m.get_size() == (img as Image).get_size() and not _sheets.has("%s|%s" % [String(spec.file), team_color.to_html()]):
		_tint_start(String(spec.file), mask, team_color)   # the team tint of the whole sheet (5-15 ms) runs on a worker; the frame comes after
		return false
	_sheet_sprite(spec, team_color, fi, srow)
	_warm_spin(e, def, spec, fi, srow, anim_time, false)
	return true


## B-108: the spin cell entity_sprite draws over unit e (same state rules), cut ahead on the worker pool.
static func _warm_spin(e: Dictionary, def: String, spec: Dictionary, fi: int, srow: int, anim_time: float, hd: bool) -> void:
	var sp12 := spin12_cols(def, spec, spec.get("frames", []))
	if sp12.is_empty():
		return
	var stt := "work" if String(e.get("boring", "")) != "" or is_working(e) else ("move" if bool(e.get("moving", false)) or bool(e.get("airborne", false)) else "idle")
	var scol: int = load("res://presentation/view/veh_anim61.gd").spin_col(sp12, int(e.get("id", 0)), stt, anim_time, fi)
	if scol >= 0:
		_spin_start(sp12, scol, srow, hd)


## B-108: the team tint of a normal sheet (_sheet) made on the worker pool for the surface warm-up. Same B-083 rule as the decodes: the worker
## writes only its pre-filled result, task ids stay on the main thread and each is waited exactly once (hd_pump when finished, _sheet when the
## draw needs it first, hd_flush, hd_clear). Same duplicate and tint_bytes as _sheet, so the same bytes.
static var _tint_jobs: Dictionary = {}   # "rel|#colour" -> {id, out}, main thread only


## Starts the tint of loaded sheet rel with loaded mask in team colour col, unless it is made or running. Main thread.
static func _tint_start(rel: String, mask: String, col: Color) -> void:
	var key := "%s|%s" % [rel, col.to_html()]
	if _sheets.has(key) or _tint_jobs.has(key):
		return
	var out := {"img": null}
	var id := WorkerThreadPool.add_task(_tint_work.bind(_imgs[rel], _imgs[mask], tint_lut(col), out), false, "sheet tint")
	_tint_jobs[key] = {"id": id, "out": out}


## Worker thread: reads img and m (never written once loaded), writes only the pre-filled out["img"].
static func _tint_work(img: Image, m: Image, lut: PackedByteArray, out: Dictionary) -> void:
	var t := img.duplicate()
	tint_bytes(t, m, lut)
	out["img"] = t


## Waits for the tint of key (once) and, when keep and the sheet is still not made, keeps it in _sheets.
static func _tint_land(key: String, keep: bool) -> void:
	var j: Dictionary = _tint_jobs[key]
	WorkerThreadPool.wait_for_task_completion(int(j.id))
	_tint_jobs.erase(key)
	if keep and not _sheets.has(key):
		_sheets[key] = j.out.img


## Starts the decode of each file not loaded or requested yet, at most PF_MAX outstanding. Main thread.
static func prefetch_sheets(rels: Array) -> void:
	for rel in rels:
		var r := String(rel)
		if r == "" or _imgs.has(r) or _pf_jobs.has(r) or _pf_jobs.size() >= PF_MAX:
			continue
		var out := {"img": null}
		var id := WorkerThreadPool.add_task(_pf_work.bind(r, _k8.get(r) if not anim8_off else null, out), false, "hd sheet")
		_pf_jobs[r] = {"id": id, "out": out}
		pf_requested += 1


## Worker thread: writes only the pre-filled out["img"].
static func _pf_work(rel: String, k8, out: Dictionary) -> void:
	out["img"] = decode(rel, k8)


## Waits for a worker task that may decode a packed texture, and serves the renderer meanwhile. In an exported build decode() takes the pixels
## from a texture (Texture2D.get_image), and the renderer answers a worker only when the main thread lets it: a plain wait here never ended
## (G13 slice 5, 2026-12-28; tests/test_packed_wait13.gd). Main thread, each task once.
static func serve_task(id: int) -> void:
	while not WorkerThreadPool.is_task_completed(id):
		RenderingServer.force_sync()
		OS.delay_usec(100)
	WorkerThreadPool.wait_for_task_completion(id)


## Waits for the request of rel (once) and, when keep and the file is still not loaded, stores it in _imgs.
static func _pf_land(rel: String, keep: bool) -> void:
	var j: Dictionary = _pf_jobs[rel]
	serve_task(int(j.id))
	_pf_jobs.erase(rel)
	if keep and not _imgs.has(rel):
		_imgs[rel] = j.out.img
		pf_landed += 1


## Once a process frame: lands the finished requests within the budget.
static func _pf_pump(t0: int) -> void:
	for rel in _pf_jobs.keys():
		if Time.get_ticks_usec() - t0 >= PF_BUDGET_USEC:
			break
		if WorkerThreadPool.is_task_completed(int(_pf_jobs[rel].id)):
			_pf_land(rel, true)


static func _hd_land(key: String, keep := true) -> void:
	var j: Dictionary = _hd_jobs[key]
	WorkerThreadPool.wait_for_task_completion(int(j.id))
	_hd_jobs.erase(key)
	var img = j.out.img
	if keep and img is Image and not _hdf.has(key) and _imgs.get(String(j.file)) == j.img:   # not drawn meanwhile, sheet not replaced
		_hdf[key] = hd_texture(img, int(j.fw), int(j.fh))
		hd_ahead_built += 1


## Starts the build of a queued frame when its sheet (and mask) are already loaded; the draw path loads sheets, never this one.
static func _hd_start(key: String, spec: Dictionary, col: Color, frame: int, row: int) -> void:
	var h: Dictionary = spec.hd
	var file := String(h.file)
	var mf := String(h.get("mask", ""))
	if bool(spec.get("cut", false)):   # G13 slice 7: the worker reads the one frame it needs
		var def := file.get_file().get_basename().trim_suffix("@2x")
		if not _hdf.has(key) and _cut13().has(def):
			var o := {"img": null}
			var t := WorkerThreadPool.add_task(_hd_cut_work.bind(spec, _cut13().index(def), frame, row, hd_tint_lut(col), o), false, "hd frame")
			_hd_jobs[key] = {"id": t, "out": o, "img": _imgs.get(file), "file": file, "fw": int(spec.fw), "fh": int(spec.fh)}
		return
	if _hdf.has(key) or not _imgs.has(file) or (mf != "" and not _imgs.has(mf)):
		return
	var k := 2
	var fw := int(spec.fw)
	var fh := int(spec.fh)
	var img: Image = _imgs[file]
	if img == null or img.get_height() < fh * k * 8 or img.get_width() < (frame + 1) * fw * k:
		return
	var m: Image = _imgs[mf] if mf != "" else null
	if m != null and m.get_size() != img.get_size():
		m = null
	var out := {"img": null}
	var r := Rect2i(frame * fw * k, row * fh * k, fw * k, fh * k)
	var id := WorkerThreadPool.add_task(_hd_work.bind(img, m, r, col, hd_tint_lut(col), out), false, "hd frame")
	_hd_jobs[key] = {"id": id, "out": out, "img": img, "file": file, "fw": fw, "fh": fh}


## Worker thread: as hd_frame for a cut sheet; writes only the pre-filled out["img"].
static func _hd_cut_work(spec: Dictionary, idx: Dictionary, frame: int, row: int, lut: PackedByteArray, out: Dictionary) -> void:
	var one: Image = _cut_scr.cell_work(spec, idx, lut, frame, row, 2)
	if one != null:
		if not _cut_scr.edged(idx):
			_fix_alpha_edges(one)
		one.generate_mipmaps()
	out["img"] = one


## Worker thread: writes only the pre-filled out["img"].
static func _hd_work(img: Image, m: Image, r: Rect2i, col: Color, lut: PackedByteArray, out: Dictionary) -> void:
	out["img"] = hd_frame_image(img, m, r, col, lut)


## B-082: the image hd_sprite makes frame (frame, row) from (team-tinted, alpha edges fixed, mipmapped), or null when the sheet is missing or
## too small. Main thread (it fills the sheet and table caches).
static func hd_frame(spec: Dictionary, col: Color, frame: int, row: int) -> Image:
	var h: Dictionary = spec.hd
	var k := 2
	var fw := int(spec.fw)
	var fh := int(spec.fh)
	if bool(spec.get("cut", false)):   # G13 slice 7: a big sheet is read one frame at a time
		var one: Image = _cut13().cell_image(spec, hd_tint_lut(col), frame, row, k)
		if one != null:
			if not _cut13().edged(_cut13().index(String(spec.file).get_file().get_basename())):
				_fix_alpha_edges(one)
			one.generate_mipmaps()
			return one
	var img := _image(String(h.file))
	var nrows := int(spec.get("facings", 8))
	if img == null or img.get_height() < fh * k * nrows or img.get_width() < (frame + 1) * fw * k:
		return null
	var m := _image(String(h.get("mask", ""))) if String(h.get("mask", "")) != "" else null
	if m != null and m.get_size() != img.get_size():
		m = null
	return hd_frame_image(img, m, Rect2i(frame * fw * k, row * fh * k, fw * k, fh * k), col, hd_tint_lut(col))


## B-082: the texture hd_sprite keeps for a hi-def frame image (k times the cell, reports the cell size, linear filtering with mipmaps).
static func hd_texture(fr: Image, fw: int, fh: int) -> Texture2D:
	var it := ImageTexture.create_from_image(fr)
	it.set_size_override(Vector2i(fw, fh))
	var ct := CanvasTexture.new()
	ct.diffuse_texture = it
	ct.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return ct


## B-082: region r of the hi-def sheet img, tinted where the mask m (same size, or null) is not clear, alpha edges fixed and mipmapped. The
## tint works on the byte arrays inside the mask's used rect, from lut = hd_tint_lut(col): the same bytes as G12's get_pixel / set_pixel loop
## (tests/test_hd_build13 compares them), many times faster. Touches nothing shared: a worker thread may call it for images no thread writes.
static func hd_frame_image(img: Image, m: Image, r: Rect2i, col: Color, lut: PackedByteArray) -> Image:
	var fr := img.get_region(r)
	if m != null:
		var mr := m.get_region(r)
		var u := mr.get_used_rect()   # the texels with alpha > 0, the old loop's test
		if u.has_area():
			if fr.get_format() == Image.FORMAT_RGBA8 and mr.get_format() == Image.FORMAT_RGBA8 and lut.size() == 1024:
				_hd_tint(fr, mr, u, lut)
			else:
				_hd_tint_px(fr, mr, col)
	_fix_alpha_edges(fr)
	fr.generate_mipmaps()
	return fr


## B-082: Image.fix_alpha_edges on the part that can change: a texel takes the colour of the nearest texel with alpha >= 20 within 4 texels,
## and every such texel lies in the used rect (alpha > 0), so texels more than 4 from it keep their bytes. The crop sees the same candidates in
## the same order (same ties), so the bytes are the whole-frame call's; on a vehicle frame it is about half the texels.
static func _fix_alpha_edges(fr: Image) -> void:
	var u := fr.get_used_rect()
	var c := u.grow(4).intersection(Rect2i(Vector2i.ZERO, fr.get_size()))
	if not u.has_area() or c.size == fr.get_size() or fr.get_format() != Image.FORMAT_RGBA8:
		fr.fix_alpha_edges()
		return
	var part := fr.get_region(c)
	part.fix_alpha_edges()
	fr.blit_rect(part, Rect2i(Vector2i.ZERO, c.size), c.position)


static func _hd_tint(fr: Image, mr: Image, u: Rect2i, lut: PackedByteArray) -> void:
	var w := fr.get_width()
	var md := mr.get_data()
	var d := fr.get_data()
	for y in range(u.position.y, u.end.y):
		var i := (y * w + u.position.x) * 4 + 3
		var e := i + u.size.x * 4
		while i < e:
			if md[i] != 0:
				var j := d[i - 3] * 3
				d[i - 3] = lut[j]
				d[i - 2] = lut[j + 1]
				d[i - 1] = lut[j + 2]
				d[i] = lut[768 + d[i]]
			i += 4
	fr.set_data(w, fr.get_height(), false, Image.FORMAT_RGBA8, d)


## Any other format (the sheets _image gives are RGBA8): G12's per-texel loop.
static func _hd_tint_px(fr: Image, mr: Image, col: Color) -> void:
	for y in fr.get_height():
		for x in fr.get_width():
			if mr.get_pixel(x, y).a > 0.0:
				var b := fr.get_pixel(x, y)
				var kk := 0.45 + b.r * 0.9
				fr.set_pixel(x, y, Color(col.r * kk, col.g * kk, col.b * kk, b.a).clamp())


## B-082: hi-def tint table for col, 1024 bytes: r, g, b per base red byte (768), then the alpha per base alpha byte (256). Each entry is made
## by the very calls of G12's per-texel loop (get_pixel / Color / clamp / set_pixel) on exact source bytes; the tinted colour depends only on
## the red byte and the alpha only on the alpha byte, so the table gives every byte the loop gave. Main thread (cached).
static var _hd_luts: Dictionary = {}
static func hd_tint_lut(col: Color) -> PackedByteArray:
	var key := col.to_html()
	if _hd_luts.has(key):
		return _hd_luts[key]
	var sb := PackedByteArray()
	sb.resize(512 * 4)
	for v in 256:
		sb[v * 4] = v          # red ramp, opaque
		sb[v * 4 + 3] = 255
		sb[(256 + v) * 4 + 3] = v   # alpha ramp
	var src := Image.create_from_data(512, 1, false, Image.FORMAT_RGBA8, sb)
	for x in 512:
		var b := src.get_pixel(x, 0)
		var kk := 0.45 + b.r * 0.9
		src.set_pixel(x, 0, Color(col.r * kk, col.g * kk, col.b * kk, b.a).clamp())
	var d := src.get_data()
	var lut := PackedByteArray()
	lut.resize(1024)
	for v in 256:
		lut[v * 3] = d[v * 4]
		lut[v * 3 + 1] = d[v * 4 + 1]
		lut[v * 3 + 2] = d[v * 4 + 2]
		lut[768 + v] = d[(256 + v) * 4 + 3]
	_hd_luts[key] = lut
	return lut


static var _cut_scr = null
static func _cut13():   # loaded late: cut13.gd names this script
	if _cut_scr == null:
		_cut_scr = load("res://presentation/art/cut13.gd")
	return _cut_scr


static func _sheet_sprite(spec: Dictionary, col: Color, frame: int, row: int, tinted := true) -> Dictionary:
	var mask := String(spec.get("mask", "")) if tinted else ""
	if bool(spec.get("cut", false)):   # G13 slice 7
		var key := "%s|%s|%d|%d" % [String(spec.file), col.to_html() if tinted else "", frame, row]
		if not _frames.has(key):
			var one: Image = _cut13().cell_image(spec, tint_lut(col) if tinted else PackedByteArray(), frame, row, 1)
			if one != null:
				_frames[key] = ImageTexture.create_from_image(one)
		if _frames.has(key):
			return {"texture": _frames[key], "offset": Vector2(-float(spec.pivot[0]), -float(spec.pivot[1])), "flip_h": false}
	var t := _frame(String(spec.file), mask, col, int(spec.fw), int(spec.fh), frame, row)
	return {"texture": t, "offset": Vector2(-float(spec.pivot[0]), -float(spec.pivot[1])), "flip_h": false}


# ---------------------------------------------------------------- effects / UI
## Effects: muzzle, explosion_small, explosion_large, smoke; G2: disabled_smoke (6-frame loop, pivot at
## the base of the column), pinned (2-frame marker), cover (1-frame pip), retreat (2-frame chevron, +x).
static func effect_frames(name: String) -> Array:
	load_all()
	if _fx.has(name):
		return _fx[name]
	var spec: Dictionary = _man.get("effects", {}).get(name, {})
	var arr: Array = []
	var img := _image(String(spec.get("file", "")))
	if img != null:
		var fw := int(spec.fw)
		for i in int(spec.frames):
			arr.append(ImageTexture.create_from_image(img.get_region(Rect2i(i * fw, 0, fw, int(spec.fh)))))
	if arr.is_empty():
		arr = [_ph()]
	_fx[name] = arr
	return arr


const ICONS13 := {"us_hub": "res://assets/art/g13_rail/icons/a_g13_rail_engine.png",   # G13 slice 4: the Transport Hub's icon is the rail engine (its art group has a loader of its own)
	"us_maglev_terminal": "res://assets/art/g13_maglev/icons/a_g13_maglev_nose.png"}   # G13 slice 9: the nose of the approved train sheet
static var icon13 := Callable()   # G13 slice 8: set by composite13.gd open(): definition id -> Image or null


static func icon(id: String) -> Texture2D:
	load_all()
	var rel = _man.get("icons", {}).get(id, ICONS13.get(id))
	if rel is Dictionary:
		rel = rel.get("file")
	if rel is String:
		var authored := _texture(rel)
		if authored == _ph() or authored.get_size() == Vector2(32, 32):
			return authored
		var fitted := "fitted_icon:" + String(rel)
		if not _texs.has(fitted):
			_texs[fitted] = _fit_icon(authored.get_image())
		return _texs[fitted]
	var item := Content.production(id)
	var units: Array = item.get("spawns", [])
	var def := String(units[0]) if not units.is_empty() else id
	var key := "derived_icon:" + def
	if _texs.has(key):
		return _texs[key]
	var im13 = icon13.call(def) if icon13.is_valid() else null
	if im13 != null:
		_texs[key] = _fit_icon(im13)
		return _texs[key]
	var spec: Dictionary = _man.get("infantry", {}).get(def, _man.get("vehicles", {}).get(def, {}))
	var building: Dictionary = _man.get("buildings", {}).get(def, {})
	var path: String = spec.get("file", building.get("states", {}).get("built", {}).get("file", ""))
	var src := _image(path)
	if src == null:
		return _ph()
	var frame := src if spec.is_empty() else src.get_region(Rect2i(0, 0, int(spec.fw), int(spec.fh)))
	var tex := _fit_icon(frame)
	_texs[key] = tex
	return tex


## G13 slice 7: the icon of one unit, with the packages seen on it. icon() for everything without packages.
static func icon_of(e: Dictionary) -> Texture2D:
	return _look13().icon(String(e.def), e) if e.has("design13") else icon(String(e.def))


static func _fit_icon(frame: Image) -> Texture2D:
	var box := frame.get_used_rect()
	if not box.has_area():
		return _ph()
	var crop := frame.get_region(box)
	var scale := 28.0 / float(maxi(box.size.x, box.size.y))
	crop.resize(maxi(1, roundi(box.size.x * scale)), maxi(1, roundi(box.size.y * scale)), Image.INTERPOLATE_LANCZOS)
	var tile := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	crop.convert(Image.FORMAT_RGBA8)
	tile.blit_rect(crop, Rect2i(Vector2i.ZERO, crop.get_size()), (tile.get_size() - crop.get_size()) / 2)
	return ImageTexture.create_from_image(tile)


## Iso ellipse ring sized to `size_tiles` (footprint width in tiles); drawn centred on the entity.
static func selection_ring(size_tiles: float) -> Texture2D:
	var s := snappedf(clampf(size_tiles, 0.25, 8.0), 0.25)   # 8 (G13 slice 7): round the largest transport aircraft
	if _rings.has(s):
		return _rings[s]
	var rx := maxf(9.0, s * 32.0 * 0.92)
	var ry := rx * 0.5
	var w := int(ceil(rx * 2.0)) + 4
	var h := int(ceil(ry * 2.0)) + 4
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var cx := w * 0.5
	var cy := h * 0.5
	for y in h:
		for x in w:
			var dx := (x + 0.5 - cx) / rx
			var dy := (y + 0.5 - cy) / ry
			var d := sqrt(dx * dx + dy * dy)
			var px := absf(d - 1.0) * rx
			if px < 1.6:
				var a := 1.0 if px < 0.8 else 0.5
				var front := 1.0 if dy > -0.2 else 0.7
				img.set_pixel(x, y, Color(0.62, 0.95, 0.55, a * front))
	var t := ImageTexture.create_from_image(img)
	_rings[s] = t
	return t


static func fog_tile(kind: String) -> Texture2D:
	load_all()
	if _fog.has(kind):
		return _fog[kind]
	var rel = _man.get("fog", {}).get(kind)
	var t: Texture2D = _texture(String(rel)) if rel != null else _ph()
	if t == _ph() and (kind == "unexplored" or kind == "explored"):
		var img := Image.create(64, 32, false, Image.FORMAT_RGBA8)
		var c := Color(0.03, 0.035, 0.04, 1.0) if kind == "unexplored" else Color(0.10, 0.12, 0.16, 0.55)
		for y in 32:
			var hw := (y + 1) * 2 if y < 16 else (32 - y) * 2
			for x in range(32 - hw, 32 + hw):
				img.set_pixel(x, y, c)
		t = ImageTexture.create_from_image(img)
	_fog[kind] = t
	return t


## G5 scaffold (CONTRACTS_G5 section 2.7): a unit/building with no art yet draws as a team-tinted
## silhouette by class, so new ids are visible and readable before their art lands.
## Classes: infantry dot, vehicle box, air delta, naval hull, building block.
static func placeholder_for(e: Dictionary, team_color: Color) -> Dictionary:
	var cls := "vehicle"
	if String(e.get("kind", "")) == "building":
		cls = "building"
	else:
		var mc := String(Content.unit(String(e.get("def", ""))).get("move_class", e.get("move_class", "vehicle")))
		if mc == "foot":
			cls = "foot"
		elif mc.begins_with("air"):
			cls = "air"
		elif mc.begins_with("naval"):
			cls = "naval"
	var key := "%s|%s" % [cls, team_color.to_html(false)]
	if not _sil.has(key):
		_sil[key] = ImageTexture.create_from_image(_silhouette(cls, team_color))
	var sz: int = 32 if cls == "building" else 20
	return {"texture": _sil[key], "offset": Vector2(-sz / 2.0, -sz * 0.75), "flip_h": false}


static func _silhouette(cls: String, col: Color) -> Image:
	var sz: int = 32 if cls == "building" else 20
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var dark := col.darkened(0.45)
	var c := Vector2(sz / 2.0, sz / 2.0)
	for y in sz:
		for x in sz:
			var p := Vector2(x + 0.5, y + 0.5)
			var inside := false
			match cls:
				"foot":
					inside = p.distance_to(c) <= sz * 0.28
				"air":
					var dy := p.y - sz * 0.15
					inside = dy >= 0.0 and dy <= sz * 0.7 and absf(p.x - c.x) <= dy * 0.62
				"naval":
					inside = absf(p.y - c.y) <= sz * 0.18 and absf(p.x - c.x) <= sz * 0.45 - absf(p.y - c.y) * 0.8
				"building":
					inside = x >= 3 and x < sz - 3 and y >= 6 and y < sz - 3
				_:
					inside = x >= 3 and x < sz - 3 and y >= 6 and y < sz - 5
			if inside:
				var edge := false
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var q: Vector2i = Vector2i(x, y) + (d as Vector2i)
					if q.x < 0 or q.y < 0 or q.x >= sz or q.y >= sz:
						edge = true
				img.set_pixel(x, y, dark if edge else col)
	return img
