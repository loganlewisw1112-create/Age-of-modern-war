extends SceneTree
## G18 Vhessar v2 (owner-approved concept sheets 2026-12-10 15:59): full animated sheets for one unit, 8 facings, every
## set in /home/claude/vh18/v2/shotlists_v2.json. Copy of tools/art/g18_vh_sheet.gd (v1, untouched) pointed at the v2
## models. The unit model is tools/art/g18_vh2_<id>.gd and must provide:
##   const NAME, SIZE_M, CELL (Vector2i, 1x cell size), PIV (Vector2, 1x pivot = ground point under the body)
##   static func sets() -> Dictionary   {set: {"kind": .., "fps": .., "loop": bool, "frames": [pose dict, ..]}}
##   static func build(S: Array, T: Dictionary, a: Dictionary) -> void   (T = ground pose at the pivot, facing in it)
## Usage (from the game dir):
##   godot --headless --path . -s tools/art/g18_vh2_sheet.gd -- --unit=<id> [--sets=a,b] [--out=res://docs/g19/vhessar_v2]
## Writes docs/g19/vhessar_v2/<id>/: <id>_<set>.png, <id>_<set>@2x.png, <id>_<set>_mask.png, <id>_<set>@2x_mask.png,
## <id>_icon.png (32x32) and <id>_manifest.json (sets, frames, cell, pivot, fps, loop). Sheets are untinted with a
## team mask (grey cloth = team), like assets/art/g12_machine. Facing row r uses V7.row_yaw(r) (as every G12 sheet).
## Every cell is rendered twice (effects off, then on) and the effects are laid over the outlined body (as
## tools/art/g13_gryphon_sheet.gd), so beams and auras get no black outline.
const P = preload("res://tools/art/pix.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const C = preload("res://tools/art/g7_cn_lib.gd")
const V7 = preload("res://tools/art/g7_cn_vehicles.gd")
const K = preload("res://tools/art/g18_vh2_kit.gd")


func _init() -> void:
	var args := {}
	for s in OS.get_cmdline_user_args():
		var t := String(s).trim_prefix("--")
		var i := t.find("=")
		args[t if i < 0 else t.substr(0, i)] = "" if i < 0 else t.substr(i + 1)
	var uid := String(args.get("unit", ""))
	if uid == "":
		print("G18_VH2_SHEET need --unit=<id>")
		quit(1)
		return
	var U = load("res://tools/art/g18_vh2_%s.gd" % uid)
	if U == null:
		print("G18_VH2_SHEET no model tools/art/g18_vh2_%s.gd" % uid)
		quit(1)
		return
	var out := String(args.get("out", "res://docs/g19/vhessar_v2")).path_join(uid)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var only: Array = []
	if args.has("sets") and String(args.sets) != "":
		only = Array(String(args.sets).split(","))
	var t0 := Time.get_ticks_msec()
	var all: Dictionary = U.sets()
	var man := {"unit": uid, "name": U.NAME, "faction": "vhessar", "facings": 8, "px_per_m": 10, "size_m": U.SIZE_M,
		"generator": "tools/art/g18_vh2_sheet.gd + tools/art/g18_vh2_%s.gd" % uid, "version": "v2", "sheets": []}
	var cw: int = U.CELL.x
	var ch: int = U.CELL.y
	var ncell := 0
	for st: String in all:
		var sd: Dictionary = all[st]
		var frames: Array = sd.frames
		var nf := frames.size()
		man.sheets.append({"set": st, "kind": sd.kind, "file": "%s_%s.png" % [uid, st], "hd": "%s_%s@2x.png" % [uid, st],
			"mask": "%s_%s_mask.png" % [uid, st], "hd_mask": "%s_%s@2x_mask.png" % [uid, st],
			"frames": range(nf).map(func(j): return "%s_%d" % [st, j]), "cell": [cw, ch], "pivot": [int(U.PIV.x), int(U.PIV.y)],
			"fps": sd.get("fps", 10), "loop": false if String(sd.kind) in ["defense", "disrupted"] else sd.get("loop", true),
			"hold_last": String(sd.kind) in ["defense", "disrupted"] or not sd.get("loop", true),
			"root_motion_m": sd.get("root_motion_m", [])})
		# defense sets play once into the guard pose and hold it (review rev-1: looping dropped and re-raised the guard);
		# disrupted (EMP) plays once into the sagged, dark state and holds it (review rev-3: the loop seam popped)
		if not only.is_empty() and not only.has(st):
			continue
		for hk in [1, 2]:
			var sheet := Image.create(cw * hk * nf, ch * hk * 8, false, Image.FORMAT_RGBA8)
			var mask := Image.create(cw * hk * nf, ch * hk * 8, false, Image.FORMAT_RGBA8)
			for r in 8:
				for j in nf:
					var res := cell(U, frames[j], r, hk)
					sheet.blit_rect(res[0], Rect2i(0, 0, cw * hk, ch * hk), Vector2i(j * cw * hk, r * ch * hk))
					mask.blit_rect(res[1], Rect2i(0, 0, cw * hk, ch * hk), Vector2i(j * cw * hk, r * ch * hk))
					ncell += 1
			var sfx := "" if hk == 1 else "@2x"
			sheet.save_png(ProjectSettings.globalize_path(out.path_join("%s_%s%s.png" % [uid, st, sfx])))
			mask.save_png(ProjectSettings.globalize_path(out.path_join("%s_%s%s_mask.png" % [uid, st, sfx])))
	# command icon: idle frame 0, facing row 1, fitted into 32x32 over a dark lapis tile
	var first: String = all.keys()[0]
	var ic := cell(U, (all[first].frames as Array)[0], 1, 2)[0] as Image
	man["icon"] = "%s_icon.png" % uid
	_icon(ic).save_png(ProjectSettings.globalize_path(out.path_join("%s_icon.png" % uid)))
	man["contact"] = "%s_contact.png" % uid
	man["previews"] = []
	var mp := ProjectSettings.globalize_path(out.path_join("%s_manifest.json" % uid))
	if FileAccess.file_exists(mp) and not only.is_empty():
		var old = JSON.parse_string(FileAccess.get_file_as_string(mp))
		if old is Dictionary and old.has("previews"):
			man["previews"] = old.previews
	var f := FileAccess.open(mp, FileAccess.WRITE)
	f.store_string(JSON.stringify(man, "  "))
	f.close()
	print("G18_VH2_SHEET unit=%s sets=%d cells=%d ms=%d" % [uid, all.size(), ncell, Time.get_ticks_msec() - t0])
	quit()


## One frame on one facing row at density hk: [sprite Image (untinted), team mask Image].
static func cell(U, a: Dictionary, r: int, hk: int) -> Array:
	var w: int = U.CELL.x * hk
	var h: int = U.CELL.y * hk
	var o: Vector2 = U.PIV * hk
	var yaw := V7.row_yaw(r)
	var cvs: Array = []
	K.HD = hk >= 2
	K.DENS = 1
	for on: bool in [false, true]:
		K.FX = on
		var cv = P.Canvas.new(w, h)
		var S: Array = []
		var T := M.pose(o, yaw)
		U.build(S, T, a)
		_scale(S, float(hk))
		if not on:
			M.shadow(cv, S, o)
		M.render_z(cv, S, o, 7)
		cvs.append(cv)
	K.FX = true
	K.HD = false
	var cv0 = cvs[0]
	var raw0: Image = (cv0.img as Image).duplicate()
	C.selout(cv0)
	if hk >= 2:
		C.selout(cv0)
	var outi: Image = cv0.img
	var raw1: Image = cvs[1].img
	for y in h:
		for x in w:
			var c1 := raw1.get_pixel(x, y)
			var c0 := raw0.get_pixel(x, y)
			if c1.is_equal_approx(c0):
				continue
			var cs := outi.get_pixel(x, y)
			outi.set_pixel(x, y, c1 if cs.is_equal_approx(c0) else cs.lerp(c1, 0.5))
	var mk := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var m0: Image = cv0.mask
	for y in h:
		for x in w:
			if m0.get_pixel(x, y).a > 0.0 and outi.get_pixel(x, y).a > 0.0:
				mk.set_pixel(x, y, Color(1, 1, 1, 1))
	return [outi, mk]


## Every face and decal of a built model scaled k times about the ground origin (as tools/art/g13_gryphon_sheet.gd).
static func _scale(S: Array, k: float) -> void:
	if k == 1.0:
		return
	for p in S:
		p.sum = p.sum * k
		for fc in p.f:
			var w: PackedVector3Array = fc.w
			for i in w.size():
				w[i] = w[i] * k
			fc.w = w
			fc.c = fc.c * k
		for d in p.dec:
			if d.has("a"):
				d.a = d.a * k
			if d.has("b"):
				d.b = d.b * k
			if d.has("w"):
				var dw: PackedVector3Array = d.w
				for i in dw.size():
					dw[i] = dw[i] * k
				d.w = dw


## 32x32 command icon: the sprite cropped to its opaque box, scaled to fit 28 px, on a near-black green tile, bronze rim.
static func _icon(img: Image) -> Image:
	var rect := img.get_used_rect()
	var src := img.get_region(rect) if rect.size.x > 0 else img
	var s := 28.0 / float(maxi(src.get_width(), src.get_height()))
	src.resize(maxi(1, int(src.get_width() * s)), maxi(1, int(src.get_height() * s)), Image.INTERPOLATE_NEAREST)
	var ic := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	ic.fill(K.SKIN_K)
	for i in 32:
		for e in [0, 31]:
			ic.set_pixel(i, e, K.BRONZE)
			ic.set_pixel(e, i, K.BRONZE)
	ic.blend_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), Vector2i((32 - src.get_width()) / 2, (32 - src.get_height()) / 2))
	return ic
