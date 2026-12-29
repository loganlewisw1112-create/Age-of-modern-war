extends SceneTree
## Art upgrade import (owner 2026-12-11): installs sprite sets built by up14_run.gd into the game.
##   godot --headless --path . -s tools/art/g14_upgrade/g14_up_install.gd -- "--src=<abs dir>,<abs dir>" ["--stills=<abs dir>"]
## Each --src folder holds a manifest.json ({"vehicles": {...}}) and units/*.png from up14_run.gd.
##   assets/art/g14_upgrade/  every id that is a unit in content/: its sheets, a command icon cut from the new
##                            sheet and a wreck made from the new sheet (as tools/art/g12_wrecks.gd makes them).
##                            ArtCatalog merges this group last; it replaces the older picture of the same unit.
##   assets/art/g14_staged/   every other id (aircraft with approved art but no unit definition yet): sheets only.
##                            Not in ArtCatalog.G5_GROUPS, so the game does not load it.
## Both folders are rewritten whole. With --add only the units in --src are written; the others in g14_upgrade stay as they are.
## A unit whose hi-def sheet and team mask need more than CUT_MB once decoded is marked "cut": the game reads it one frame at a time
## (presentation/art/cut13.gd). Run tools/art/cut_units13.gd after every install: it writes the unit's .cut file, puts the MD5 of the sheets'
## pixels into the manifest ("pixels", kept by --add) and deletes the PNG sheets of the cut units. Prints G14_UP_INSTALL game=<n> staged=<n> files=<n> bad=<n>; exit 1 when bad > 0.
const P = preload("res://tools/art/pix.gd")
const C = preload("res://tools/art/g7_cn_lib.gd")
const GEN = preload("res://tools/gen_art.gd")
const W = preload("res://tools/art/g12_wrecks.gd")

const OUT := "res://assets/art/g14_upgrade/"
const STAGED := "res://assets/art/g14_staged/"
const CUT_MB := 20.0
## g12_rb.gd centres an aircraft's picture on the old one. A craft that also stands on the ground beside men and vehicles has its pivot moved
## back to the point of the ground below its middle (pixels right, down): there its loading pictures (up14_bay.gd) stand too.
const GROUND_OFF := {"a_vtol_dropship": Vector2i(4, 21)}
const GIANT_STILLS := ["aw_zenith", "aw_meteor", "aw_overlord"]


func _init() -> void:
	var srcs: Array = []
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--src="):
			for x in String(a).substr(6).split(",", false):
				srcs.append(String(x).strip_edges().replace("\\", "/").trim_suffix("/"))
	if srcs.is_empty():
		print("G14_UP_INSTALL needs --src=<abs dir>[,<abs dir>]")
		quit(1)
		return
	var game := _blank("g14_upgrade", "Art upgrade (owner 2026-12-11): Human A vehicles redrawn as full models at true size. Built by tools/art/g14_upgrade/up14_run.gd, installed by g14_up_install.gd.")
	game.manifest["vehicle_wrecks"] = {}
	game.manifest["icons"] = {}
	var add := OS.get_cmdline_user_args().has("--add")
	if add:
		game.manifest = JSON.parse_string(FileAccess.get_file_as_string(OUT + "manifest.json"))
	var staged := _blank("g14_staged", "Art upgrade (owner 2026-12-11): approved art for aircraft that have no unit definition yet. Staged only: not in ArtCatalog.G5_GROUPS.")
	var bad := 0
	for src in srcs:
		var man = JSON.parse_string(FileAccess.get_file_as_string(String(src) + "/manifest.json"))
		if not (man is Dictionary) or not (man.get("vehicles") is Dictionary):
			print("G14_UP_INSTALL bad source %s" % src)
			bad += 1
			continue
		var ids: Array = (man.vehicles as Dictionary).keys()
		ids.sort()
		for id in ids:
			var e: Dictionary = (man.vehicles[id] as Dictionary).duplicate(true)
			var a61: Dictionary = e.get("anim61", {})
			# the old separate turret sheet belongs to the old picture; the ANIM12 frames draw the whole machine
			if not a61.has("turret13"):
				a61.erase("turret")
			if e.get("g7") is Dictionary:   # nor do the old roof guns (presentation/view/apc_gun7.gd): the new hull carries its own
				if not a61.has("turret13"):
					(e.g7 as Dictionary).erase("gun_mounts")
			e["own_rows"] = true            # every heading shows its own approved picture, none is a mirrored one (BatchArt._v61_block)
			_stand(e, GROUND_OFF.get(String(id), Vector2i.ZERO))
			var out: Dictionary = game if not Content.unit(String(id)).is_empty() or bool(e.get("aux", false)) else staged   # aux = a turning part of a unit (up14_parts.gd)
			var files := {}
			_refs(e, files)
			var ok := true
			for rel in files:
				var im: Image = null
				if FileAccess.file_exists(String(src) + "/" + String(rel)):
					im = Image.load_from_file(String(src) + "/" + String(rel))
				else:
					im = _shared(String(rel))   # a small shared picture the old entry named (a drone's ground shadow)
				if im == null or im.is_empty():
					print("G14_UP_INSTALL %s: %s is named by its entry but is not in %s" % [id, rel, src])
					ok = false
					continue
				out.images[rel] = im
			if not ok:
				bad += 1
				continue
			out.manifest.vehicles[id] = e
			var isrc := "%s/icons/%s_src.png" % [src, id]
			if out == game and not bool(e.get("aux", false)):
				_extras(game, String(id), e, Image.load_from_file(isrc) if FileAccess.file_exists(isrc) else null)
	# the three largest aircraft: a full sheet at their size is wider than a texture may be, so their approved
	# pictures are staged as stills (facings 0, 1, 3, 5 at 2x) until G14 gives them a unit and a split sheet
	for a in OS.get_cmdline_user_args():
		if not String(a).begins_with("--stills="):
			continue
		var sd := String(a).substr(9).replace("\\", "/").trim_suffix("/")
		staged.manifest["stills"] = {}
		for id in GIANT_STILLS:
			var fl: Array = []
			for k in [0, 1, 3, 5]:
				var im := Image.load_from_file("%s/%s_f%d.png" % [sd, id, k]) if FileAccess.file_exists("%s/%s_f%d.png" % [sd, id, k]) else null
				if im == null or im.is_empty():
					print("G14_UP_INSTALL %s: still for facing %d is not in %s" % [id, k, sd])
					bad += 1
					continue
				staged.images["stills/%s_f%d.png" % [id, k]] = im
				fl.append("stills/%s_f%d.png" % [id, k])
			staged.manifest.stills[id] = {"files": fl, "facings": [0, 1, 3, 5], "scale": 2,
				"note": "approved still pictures at 2x game size; no animation frames and no team mask yet"}
	for id in game.manifest.vehicles:
		var v: Dictionary = game.manifest.vehicles[id]
		v.erase("cut")
		if v.has("hd") and float(v.fw) * float(v.fh) * (v.frames as Array).size() * float(v.facings) * 4.0 * 4.0 * 2.0 / 1048576.0 > CUT_MB:
			v["cut"] = true
	var n := 0
	if add:
		if not (staged.manifest.vehicles as Dictionary).is_empty():
			print("G14_UP_INSTALL --add is for units of the game only: %s" % str(staged.manifest.vehicles.keys()))
			quit(1)
			return
		var had: Dictionary = game.manifest.get("files", {})
		n = int(GEN.save(game, OUT))
		var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OUT + "manifest.json"))
		man.files.merge(had)   # save() lists only what it wrote
		var mf := FileAccess.open(ProjectSettings.globalize_path(OUT + "manifest.json"), FileAccess.WRITE)
		mf.store_string(JSON.stringify(man, "  ", true))
		mf.close()
	else:
		for o in [[game, OUT], [staged, STAGED]]:
			_clear(String(o[1]))
		n = int(GEN.save(game, OUT)) + int(GEN.save(staged, STAGED))
	print("G14_UP_INSTALL game=%d staged=%d files=%d bad=%d" % [(game.manifest.vehicles as Dictionary).size(),
		(staged.manifest.vehicles as Dictionary).size(), n, bad])
	quit(1 if bad > 0 else 0)


## Moves the pivot of an entry by d pixels, and every point that is counted from it.
static func _stand(e: Dictionary, d: Vector2i) -> void:
	if d == Vector2i.ZERO:
		return
	for s in [e, e.get("shadow"), e.get("shadow_sheet")]:
		if s is Dictionary:
			s.pivot = [int(s.pivot[0]) + d.x, int(s.pivot[1]) + d.y]
	for k in ["muzzle", "smoke"]:
		var rows = (e.get("anim61", {}) as Dictionary).get(k)
		if rows is Array:
			for p in rows:
				p[0] = float(p[0]) - d.x
				p[1] = float(p[1]) - d.y
	var tr = (e.get("anim61", {}) as Dictionary).get("turret13")
	var rows: Array = (tr.ring as Dictionary).values() if tr is Dictionary else []
	for m in (e.get("g7", {}) as Dictionary).get("gun_mounts", []) if tr is Dictionary else []:
		rows.append(m.anchor)
	for rw in rows:
		for p in rw:
			p[0] = float(p[0]) - d.x
			p[1] = float(p[1]) - d.y
	if e.get("sling") is Dictionary:
		e.sling["ground_dy"] = d.y      # entity_layer._g5_slung: the load hangs under the hull, not under the pivot


func _blank(group: String, note: String) -> Dictionary:
	return {"images": {}, "manifest": {"version": 2, "tile": [64, 32], "group": group, "_note": note, "vehicles": {}}}


## A file the carried-over entry names that the build did not make: the same file in the older art groups.
func _shared(rel: String) -> Image:
	var d := DirAccess.open("res://assets/art")
	if d == null:
		return null
	var names: Array = Array(d.get_directories())
	names.sort()
	for g in names:
		if String(g).begins_with("g14_"):
			continue
		var p := "res://assets/art/%s/%s" % [g, rel]
		if FileAccess.file_exists(p):
			return Image.load_from_file(ProjectSettings.globalize_path(p))
	return null


## Every "<folder>/<name>.png" string anywhere in an entry is a file of this unit.
func _refs(v, files: Dictionary) -> void:
	if v is Dictionary:
		for k in v:
			_refs(v[k], files)
	elif v is Array:
		for x in v:
			_refs(x, files)
	elif v is String and String(v).ends_with(".png") and not String(v).begins_with("res://"):
		files[String(v)] = true


## The command icon and the wreck, both from the new sheet's 1x picture.
func _extras(out: Dictionary, id: String, e: Dictionary, isrc: Image = null) -> void:
	var img: Image = out.images[String(e.file)]
	var fw := int(e.fw)
	var fh := int(e.fh)
	if isrc != null:      # drawn at the icon's own size
		C.icon(out, id, isrc, isrc.get_width(), isrc.get_height(), 0)
	else:
		C.icon(out, id, img, fw, fh, 1)
	var hx := maxi(0, (e.frames as Array).find("hulk")) * fw      # what is left of a unit that loses a part (the balloon of the aerostat)
	var air := bool(e.get("air", false)) or bool(Content.unit(id).get("is_air", false))
	var piv := Vector2(float(e.pivot[0]), float(e.pivot[1]))
	var sheet := Image.create(fw, fh * 8, false, Image.FORMAT_RGBA8)
	for k in 8:
		var cv = P.Canvas.new(fw, fh)
		W._hulk(cv, img.get_region(Rect2i(hx, k * fh, fw, fh)), piv, 0.3 if air else 0.14, absi(id.hash()) % 9973 + k)
		sheet.blit_rect(cv.img, Rect2i(0, 0, fw, fh), Vector2i(0, k * fh))
	out.images["wrecks/%s_wreck.png" % id] = sheet
	out.manifest.vehicle_wrecks[id] = {"file": "wrecks/%s_wreck.png" % id, "fw": fw, "fh": fh,
		"pivot": [int(piv.x), int(piv.y)], "frames": ["wreck"], "facings": 8}


func _clear(dir: String) -> void:
	var root := ProjectSettings.globalize_path(dir)
	for sub in ["units", "wrecks", "icons", "stills"]:
		var d := DirAccess.open(root.path_join(sub))
		if d != null:
			for fn in d.get_files():
				if fn.ends_with(".png"):
					d.remove(fn)
