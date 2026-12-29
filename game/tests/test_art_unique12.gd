extends "res://tests/test_base.gd"
## G12 ART-01 (docs/G12_FIRST_SLICE_SCOPE.md): every unit and building definition draws a picture of its own.
## Each definition is resolved to its main picture the way ArtCatalog.entity_sprite does (unit sheet from the
## infantry or vehicles section; a building's `built` state), after the art groups and shared_roster.json have
## been merged. The test fails when
##   - a definition has no sprite and would draw the placeholder silhouette (bridge_span is drawn by the bridge
##     overlay and is the one exception),
##   - two definitions, infantry included, draw the same picture (same size, same pixels),
##   - two definitions draw the same outline (same size, same alpha mask), whatever their colours,
##   - shared_roster.json borrows a sprite for an id that is not on the known list.
## tests/art_unique12_known.json holds the offenders found on 2026-12-02 (docs/g12/G12_ART_SHARING_AUDIT.md:
## 55 borrowed, 98 same picture, 43 more same outline) so the test passes today. That list is a ratchet: an
## entry that no longer offends fails the test until it is removed, and nothing may be added to it.

const KNOWN_PATH := "res://tests/art_unique12_known.json"
const ROSTER_PATH := "res://assets/art/shared_roster.json"
const ALPHA_MIN := 0.1   # a pixel belongs to the outline when its alpha is above this

static var _scan_cache: Dictionary = {}


func _known() -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string(KNOWN_PATH))
	return d if d is Dictionary else {}


func _idset(a) -> Dictionary:
	var out := {}
	if a is Array:
		for x in a:
			out[String(x)] = true
	return out


func _hash(prefix: String, bytes: PackedByteArray) -> String:
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_MD5)
	hc.update(bytes)
	return prefix + hc.finish().hex_encode()


## Main picture file of a definition, as ArtCatalog.entity_sprite picks it. "" = no sprite entry.
## Returns {file, fw, fh} (fw / fh are 0 for buildings, which draw the whole image).
func _resolve(kind: String, id: String) -> Dictionary:
	var man: Dictionary = ArtCatalog.manifest()
	if kind == "units":
		var spec: Dictionary = man.get("infantry", {}).get(id, man.get("vehicles", {}).get(id, {}))
		if spec.is_empty():
			return {}
		return {"file": String(spec.get("file", "")), "fw": int(spec.get("fw", 0)), "fh": int(spec.get("fh", 0))}
	var b: Dictionary = man.get("buildings", {}).get(id, {})
	if b.is_empty():
		return {}
	var st: Dictionary = b.get("states", {}).get("built", {})
	return {"file": String(st.get("file", "")), "fw": 0, "fh": 0}


## Resolves every definition once per run: {ids, missing: [msg], pic: {hash: [ids]}, outline: {hash: [ids]}}.
func _scan() -> Dictionary:
	if not _scan_cache.is_empty():
		return _scan_cache
	var by_file := {}   # resolved path -> [picture hash, outline hash] ("" when the image cannot be read)
	var out := {"ids": [], "missing": [], "pic": {}, "outline": {}}
	var exempt := _idset(_known().get("no_sprite_by_design", []))
	for kind in ["units", "buildings"]:
		var ids: Array = Content.ids(kind)
		ids.sort()
		for id in ids:
			out.ids.append(id)
			var r := _resolve(kind, id)
			if r.is_empty() or String(r.file) == "":
				if not exempt.has(id):
					out.missing.append("%s has no sprite entry: it draws the placeholder silhouette" % id)
				continue
			if exempt.has(id):
				out.missing.append("%s now has a sprite: remove it from no_sprite_by_design" % id)
			var rel: String = r.file
			var p := rel if rel.begins_with("res://") else ArtCatalog.BASE + rel
			if not by_file.has(p):
				var img: Image = ArtCatalog._raw_image(p) if FileAccess.file_exists(p) else ArtCatalog.decode(p)   # decode: the upgraded units' sheets stand in .cut files (G13 slice 7)
				if img == null or img.is_empty():
					by_file[p] = ["", ""]
				else:
					if img.get_format() != Image.FORMAT_RGBA8:
						img.convert(Image.FORMAT_RGBA8)
					var size := "%dx%d:" % [img.get_width(), img.get_height()]
					var bm := BitMap.new()
					bm.create_from_image_alpha(img, ALPHA_MIN)
					by_file[p] = [_hash(size, img.get_data()), _hash(size, bm.convert_to_image().get_data()),
						img.get_width(), img.get_height()]
			var h: Array = by_file[p]
			if String(h[0]) == "":
				out.missing.append("%s: picture %s is missing or unreadable (placeholder)" % [id, p])
				continue
			if int(r.fw) > int(h[2]) or int(r.fh) > int(h[3]):
				out.missing.append("%s: frame %dx%d does not fit its sheet %s (placeholder)" % [id, r.fw, r.fh, p])
				continue
			if not out.pic.has(h[0]):
				out.pic[h[0]] = []
			out.pic[h[0]].append(id)
			if not out.outline.has(h[1]):
				out.outline[h[1]] = []
			out.outline[h[1]].append(id)
	_scan_cache = out
	return out


## Group of each id (only groups with more than one member).
func _shared(groups: Dictionary) -> Dictionary:
	var out := {}
	for h in groups:
		var g: Array = groups[h]
		if g.size() > 1:
			for id in g:
				out[id] = g
	return out


func test_known_list_is_readable() -> void:
	var k := _known()
	for key in ["borrowed", "same_picture", "same_outline", "no_sprite_by_design"]:
		check(k.get(key) is Array, "%s has the list '%s'" % [KNOWN_PATH, key])
	var seen := {}
	for key in ["same_picture", "same_outline"]:
		for id in k.get(key, []):
			check(not seen.has(id), "%s is listed twice in the known offenders" % id)
			seen[id] = true
			check(not Content.unit(id).is_empty() or not Content.building(id).is_empty(),
				"known offender %s is a definition in the game" % id)


func test_no_definition_draws_the_placeholder() -> void:
	var s := _scan()
	check(s.ids.size() >= 543, "all definitions were resolved (got %d)" % s.ids.size())
	for msg in s.missing:
		check(false, msg)


func test_no_two_definitions_draw_the_same_picture() -> void:
	var s := _scan()
	var known := _idset(_known().get("same_picture", []))
	var shared := _shared(s.pic)
	var groups := 0
	for h in s.pic:
		var g: Array = s.pic[h]
		if g.size() < 2:
			continue
		groups += 1
		var fresh: Array = g.filter(func(id): return not known.has(id))
		check(fresh.size() <= 1, "same picture drawn by %s: only one may keep it, and %s are not known offenders"
			% [str(g), str(fresh)])
	for id in known:
		check(shared.has(id), "%s no longer shares a picture: remove it from same_picture in %s" % [id, KNOWN_PATH])
	print("    art_unique12: %d definitions, %d same-picture groups (%d definitions), %d known" % [
		s.ids.size(), groups, shared.size(), known.size()])


func test_no_two_definitions_draw_the_same_outline() -> void:
	var s := _scan()
	var k := _known()
	var known := _idset(k.get("same_outline", []))
	var either := _idset(k.get("same_picture", []))
	either.merge(known)
	var shared := _shared(s.outline)
	var groups := 0
	for h in s.outline:
		var g: Array = s.outline[h]
		if g.size() < 2:
			continue
		groups += 1
		var fresh: Array = g.filter(func(id): return not either.has(id))
		check(fresh.size() <= 1, "same outline drawn by %s: only one may keep it, and %s are not known offenders"
			% [str(g), str(fresh)])
	for id in known:
		check(shared.has(id), "%s no longer shares an outline: remove it from same_outline in %s" % [id, KNOWN_PATH])
	print("    art_unique12: %d same-outline groups (%d definitions), %d known beyond same_picture" % [
		groups, shared.size(), known.size()])


func test_shared_roster_only_shrinks() -> void:
	var roster = JSON.parse_string(FileAccess.get_file_as_string(ROSTER_PATH))
	if not check(roster is Dictionary, "%s is readable" % ROSTER_PATH):
		return
	var known := _idset(_known().get("borrowed", []))
	for id in roster:
		check(known.has(id), "%s borrows the sprite of %s through shared_roster.json: new entries are not allowed"
			% [id, roster[id]])
	for id in known:
		check(roster.has(id), "%s left shared_roster.json: remove it from borrowed in %s" % [id, KNOWN_PATH])


## G12 slice 5a: an owner-approved Machine redraw (assets/art/g12_machine, tools/art/g12_machine_redraw.gd) is the
## picture, wreck and icon the game draws for that definition, and no older entry of the same id is left in the way.
func test_machine_redraws_are_live() -> void:
	var grp = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/g12_machine/manifest.json"))
	if not check(grp is Dictionary and grp.get("vehicles") is Dictionary, "g12_machine manifest reads"):
		return
	var man: Dictionary = ArtCatalog.manifest()
	var n := 0
	for id in grp.vehicles:
		n += 1
		check(not Content.unit(String(id)).is_empty(), "%s is a unit definition in the game" % id)
		var spec: Dictionary = man.get("vehicles", {}).get(id, {})
		check(String(spec.get("file", "")).contains("/g12_machine/"), "%s draws its redraw (%s)" % [id, String(spec.get("file", ""))])
		check(not (man.get("infantry", {}) as Dictionary).has(id), "%s has no older foot-unit picture in front of the redraw" % id)
		check(String(man.get("vehicle_wrecks", {}).get(id, {}).get("file", "")).contains("/g12_machine/"), "%s leaves the redraw's wreck" % id)
		check(String(man.get("icons", {}).get(id, "")).contains("/g12_machine/"), "%s shows the redraw's icon" % id)
		check(_resolve("units", String(id)).get("file", "") == String(spec.get("file", "")), "%s resolves to the redraw" % id)
	check(n >= 11, "at least the 11 designs approved on 2026-12-03 are built (%d)" % n)
