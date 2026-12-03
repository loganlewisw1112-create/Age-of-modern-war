extends SceneTree
## G12 ART-05: the wider art audit. For every unit and building definition it resolves the main picture the way
## ArtCatalog.entity_sprite does, plus the wreck, the command icon and the separate turret sheet, and groups the
## definitions that draw the same picture or the same outline in each of those four places.
##   godot --headless --path . -s tools/art/g12_art_audit.gd -- [--sheets=docs/g12/contact/audit]
## Writes docs/g12/g12_art_audit.json (every group, with faction and class of each member) and, with --sheets, one
## contact sheet per faction of the first frame of every definition, marked where it shares a picture or outline.

const L = preload("res://tools/art/g12_lib.gd")
const OUT := "res://docs/g12/g12_art_audit.json"
const ALPHA_MIN := 0.1

var _files := {}


func _init() -> void:
	var sheets := ""
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--sheets="):
			sheets = String(a).substr(9)
	var man: Dictionary = ArtCatalog.manifest()
	var defs: Array = []
	var groups := {"picture": {}, "outline": {}, "wreck": {}, "wreck_outline": {}, "icon": {}, "turret": {}}
	var none := {"picture": [], "wreck": [], "icon": []}
	for kind in ["units", "buildings"]:
		var ids: Array = Content.ids(kind)
		ids.sort()
		for id in ids:
			var d: Dictionary = Content.unit(id) if kind == "units" else Content.building(id)
			var spec: Dictionary = man.get("infantry", {}).get(id, man.get("vehicles", {}).get(id, {}))
			var cls := "building"
			if kind == "units":
				cls = "infantry" if man.get("infantry", {}).has(id) else String(d.get("element_class", d.get("move_class", "vehicle")))
				if String(d.get("move_class", "")).begins_with("air"):
					cls = "aircraft"
				elif String(d.get("move_class", "")).begins_with("naval"):
					cls = "naval"
				elif cls != "infantry":
					cls = "vehicle"
			var rec := {"id": String(id), "faction": String(d.get("faction", "shared")), "class": cls, "name": String(d.get("name", id))}
			var main := ""
			var fw := 0
			var fh := 0
			if kind == "units" and not spec.is_empty():
				main = String(spec.get("file", ""))
				fw = int(spec.get("fw", 0))
				fh = int(spec.get("fh", 0))
			elif kind == "buildings":
				main = String(man.get("buildings", {}).get(id, {}).get("states", {}).get("built", {}).get("file", ""))
			rec["file"] = main
			rec["fw"] = fw
			rec["fh"] = fh
			defs.append(rec)
			if not _add(groups.picture, groups.outline, main, id):
				none.picture.append(String(id))
			if kind == "units" and cls != "infantry":
				var wk: Dictionary = man.get("vehicle_wrecks", {}).get(id, {})
				if not _add(groups.wreck, groups.wreck_outline, String(wk.get("file", "")), id):
					none.wreck.append(String(id))
			var ic = man.get("icons", {}).get(id)
			if not _add(groups.icon, {}, String(ic) if ic is String else "", id):
				none.icon.append(String(id))
			var tur = spec.get("anim61", {}).get("turret") if not spec.is_empty() else null
			if tur is Dictionary:
				_add(groups.turret, {}, String(tur.get("file", "")), id)
	var by_id := {}
	for rec in defs:
		by_id[rec.id] = rec
	var report := {"definitions": defs.size(), "generated_by": "tools/art/g12_art_audit.gd", "none": none}
	var shares := {}   # id -> {what: [other ids]}
	for what in groups:
		var list: Array = []
		for h in groups[what]:
			var g: Array = groups[what][h]
			if g.size() < 2:
				continue
			if what in ["outline", "wreck_outline"]:   # an outline group that is also one picture group is counted there
				var pic_key := "picture" if what == "outline" else "wreck"
				var same_pic := false
				for h2 in groups[pic_key]:
					var g2: Array = groups[pic_key][h2]
					if g2.size() >= g.size() and g.all(func(x): return g2.has(x)):
						same_pic = true
				if same_pic:
					continue
			var members: Array = []
			for id in g:
				members.append({"id": id, "faction": by_id[id].faction, "class": by_id[id]["class"]})
				if not shares.has(id):
					shares[id] = {}
				shares[id][what] = g.filter(func(x): return x != id)
			list.append(members)
		list.sort_custom(func(a, b): return a.size() > b.size())
		report[what] = list
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(JSON.stringify(report, "\t"))
	f.close()
	for what in groups:
		var n := 0
		for g in report[what]:
			n += (g as Array).size()
		print("G12_AUDIT %s groups=%d definitions=%d" % [what, (report[what] as Array).size(), n])
	print("G12_AUDIT none picture=%d wreck=%d icon=%d of %d" % [none.picture.size(), none.wreck.size(), none.icon.size(), defs.size()])
	if sheets != "":
		_sheets(sheets, defs, shares)
	quit(0)


## Hashes the picture at `rel` and files `id` under its picture hash and outline hash. False when there is none.
func _add(pics: Dictionary, outlines: Dictionary, rel: String, id: String) -> bool:
	if rel == "":
		return false
	var p := rel if rel.begins_with("res://") else ArtCatalog.BASE + rel
	if not _files.has(p):
		var img: Image = ArtCatalog._raw_image(p) if FileAccess.file_exists(p) else null
		if img == null or img.is_empty():
			_files[p] = []
		else:
			if img.get_format() != Image.FORMAT_RGBA8:
				img.convert(Image.FORMAT_RGBA8)
			var size := "%dx%d:" % [img.get_width(), img.get_height()]
			var bm := BitMap.new()
			bm.create_from_image_alpha(img, ALPHA_MIN)
			_files[p] = [_hash(size, img.get_data()), _hash(size, bm.convert_to_image().get_data())]
	var h: Array = _files[p]
	if h.is_empty():
		return false
	for pair in [[pics, h[0]], [outlines, h[1]]]:
		var into: Dictionary = pair[0]
		if not into.has(pair[1]):
			into[pair[1]] = []
		into[pair[1]].append(id)
	return true


func _hash(prefix: String, bytes: PackedByteArray) -> String:
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_MD5)
	hc.update(bytes)
	return prefix + hc.finish().hex_encode()


## One sheet per faction: the first frame of every definition, sorted by class, with a note where it shares.
func _sheets(dir: String, defs: Array, shares: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + dir))
	var by_faction := {}
	for rec in defs:
		if not by_faction.has(rec.faction):
			by_faction[rec.faction] = []
		by_faction[rec.faction].append(rec)
	for faction in by_faction:
		var list: Array = by_faction[faction]
		list.sort_custom(func(a, b): return [a["class"], a.id] < [b["class"], b.id])
		var cells: Array = []
		for rec in list:
			var cv := Image.create(150, 110, false, Image.FORMAT_RGBA8)
			var rel := String(rec.file)
			if rel != "":
				var p := rel if rel.begins_with("res://") else ArtCatalog.BASE + rel
				var img: Image = ArtCatalog._raw_image(p) if FileAccess.file_exists(p) else null
				if img != null and not img.is_empty():
					if img.get_format() != Image.FORMAT_RGBA8:
						img.convert(Image.FORMAT_RGBA8)
					var fr := img
					if int(rec.fw) > 0 and int(rec.fw) <= img.get_width() and int(rec.fh) <= img.get_height():
						fr = img.get_region(Rect2i(0, 0, int(rec.fw), int(rec.fh)))
					var u := fr.get_used_rect()
					if u.size.x > 0:
						fr = fr.get_region(u)
						var k := minf(1.0, minf(146.0 / fr.get_width(), 106.0 / fr.get_height()))
						if k < 1.0:
							fr.resize(maxi(1, int(fr.get_width() * k)), maxi(1, int(fr.get_height() * k)), Image.INTERPOLATE_NEAREST)
						cv.blend_rect(fr, Rect2i(Vector2i.ZERO, fr.get_size()), Vector2i((150 - fr.get_width()) / 2, 108 - fr.get_height()))
			var sh: Dictionary = shares.get(rec.id, {})
			var sub := String(rec["class"]).to_upper()
			if sh.has("picture"):
				sub = ("PIC=" + String(sh.picture[0]).to_upper()).left(23)
			elif sh.has("outline"):
				sub = ("SHAPE=" + String(sh.outline[0]).to_upper()).left(23)
			elif rel == "":
				sub = "NO SPRITE"
			cells.append({"img": cv, "pivot": Vector2(75, 100), "label": String(rec.id).to_upper().left(23), "sub": sub})
		var per := 96
		for part in int(ceil(float(cells.size()) / per)):
			var chunk := cells.slice(part * per, (part + 1) * per)
			L.sheet(chunk, 8, 1, "G12 ART AUDIT - %s - SHEET %d - FIRST FRAME OF EVERY DEFINITION. PIC= SAME PICTURE AS, SHAPE= SAME OUTLINE AS" % [String(faction).to_upper(), part + 1],
				dir.path_join("audit_%s_%d.png" % [faction, part + 1]))
		print("G12_AUDIT sheet %s definitions=%d" % [faction, cells.size()])
