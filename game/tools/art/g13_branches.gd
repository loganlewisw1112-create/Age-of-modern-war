extends SceneTree
## G13 slice 7: the one branch part of each of the twelve borers (CS7.BRANCHES), as a picture of its own on top of the approved sheet.
## Same way of working as the package kits (g13_packages.gd, reused through g13_branches_lib.gd): the borer is built from the model of the
## sheet the game loads, in the pose of the frame, and hides what stands behind it; the spinning cutter is never covered.
##   godot --headless --path . -s tools/art/g13_branches.gd -- [--ids=a,b] [--out=<abs dir>]           the pictures and manifest.json
##   godot --headless --path . -s tools/art/g13_branches.gd -- --look=<abs dir> [--ids=] [--rows=1,3]   borer and part drawn together, for design
##   godot --headless --path . -s tools/art/g13_branches.gd -- --lay=<abs dir> [--ids=] [--rows=] [--frames=idle,bore_0]   as the game lays them
const LIB = preload("res://tools/art/g13_branches_lib.gd")
const H = preload("res://tools/art/g13_branches_hull.gd")
const K = preload("res://tools/art/g13_branches_kits.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const P = preload("res://tools/art/pix.gd")
const C = preload("res://tools/art/g7_cn_lib.gd")


func _init() -> void:
	var op := {"out": ProjectSettings.globalize_path("res://assets/art/g13_branches"), "ids": ",".join(H.BORERS), "look": "", "lay": "", "rows": "0,1,2,3,4,5,6,7",
		"frames": "idle"}
	for x in OS.get_cmdline_user_args():
		for k in op:
			if String(x).begins_with("--%s=" % k):
				op[k] = String(x).substr(k.length() + 3)
	var G := LIB.draw()
	if op.look == "" and op.lay == "":
		DirAccess.make_dir_recursive_absolute(op.out)
	var man := {}
	if FileAccess.file_exists(op.out + "/manifest.json"):
		man = JSON.parse_string(FileAccess.get_file_as_string(op.out + "/manifest.json")).packs13
	var bad := 0
	for id in String(op.ids).split(","):
		var h = H.new(id)
		var pk := String(K.OF[id])
		var t0 := Time.get_ticks_msec()
		if op.lay != "":
			for nm in String(op.frames).split(","):
				if not (h.e.frames as Array).has(nm):
					continue
				for r in String(op.rows).split(","):
					for hk: int in [1, 2]:
						lay(h, man["%s|%s" % [id, pk]], op.out, nm, int(r), hk).save_png("%s/%s_%s_%s%s.png" % [op.lay, id, nm, r, "_1x" if hk == 1 else ""])
			continue
		if op.look != "":
			for r in String(op.rows).split(","):
				for w: String in ["none", "branch"]:
					for hk: int in [1, 2]:
						together(h, pk, h.pose("idle"), int(r), hk, w == "branch").save_png("%s/%s_%s_%s%s.png" % [op.look, id, w, r, "_1x" if hk == 1 else ""])
			print("BRANCHES look %s" % id)
			continue
		var q: float = h.align()
		if q < 0.98:
			print("BRANCHES_FAIL %s: the model does not match the sheet in use (%.3f of the pixels equal)" % [id, q])
			bad += 1
			continue
		var e: Dictionary = G._sheet(h, pk, h.body(h.pose("idle"), 0, 1.0), "", op.out, "%s_%s" % [id, pk])
		man["%s|%s" % [id, pk]] = e
		print("BRANCHES %s|%s cell=%dx%d cols=%d worst=%.2f match=%.3f %.0fs" % [id, pk, e.fw, e.fh, e.cols, e.worst_px, q, (Time.get_ticks_msec() - t0) / 1000.0])
		var f := FileAccess.open(op.out + "/manifest.json", FileAccess.WRITE)       # after each borer: a stopped run loses one, not all
		f.store_string(JSON.stringify({"packs13": man}, "\t"))
		f.close()
	quit(1 if bad > 0 else 0)


## Borer and part drawn in one go (design view, also shows what the hold-out hides).
static func together(h, pk: String, a: Dictionary, r: int, hk: int, with: bool) -> Image:
	var size := Vector2i(330, 260) * hk
	var o := Vector2(170, 165) * hk
	var S: Array = h.body(a, r, float(hk), o)
	if with:
		var B: Array = []
		K.build(B, h.id, pk, h.hull_t(a, r, o), h.turret_t(a, r, o), [], float(hk))
		if hk != 1:
			H.RB._scale(B, float(hk))
		S.append_array(B)
	var cv = P.Canvas.new(size.x, size.y)
	M.shadow(cv, S, o)
	M.render_z(cv, S, o, h.seed)
	C.selout(cv)
	return cv.img


static var _im := {}
static func _img(p: String) -> Image:
	if not _im.has(p):
		_im[p] = Image.load_from_file(p)
	return _im[p]


## Live sheet, first picture of the spinning cutter, then the part from the finished pictures: what the drawing job has to do.
static func lay(h, e: Dictionary, src: String, nm: String, r: int, hk: int) -> Image:
	var g := Vector2i(70, 60) * hk
	var cs := Vector2i(int(h.e.fw), int(h.e.fh)) * hk
	var im := Image.create(cs.x + 2 * g.x, cs.y + 2 * g.y, false, Image.FORMAT_RGBA8)
	im.blend_rect(h.live(nm, r, hk), Rect2i(Vector2i.ZERO, cs), g)
	if h.e.get("spin12") is Dictionary and not (h.e.spin12.skip as Array).has(nm):
		h.spin_px(r, hk)
		im.blend_rect(h._im["s%d" % hk], Rect2i(Vector2i(0, r) * cs, cs), g)
	var fi: int = (h.e.frames as Array).find(nm)
	var d := Vector2i(int(e.off[r][fi][0]), int(e.off[r][fi][1])) if hk == 1 else Vector2i(int(e.off2[r][fi][0]), int(e.off2[r][fi][1]))
	var c := Vector2i(int(e.fw), int(e.fh)) * hk
	var p := g + Vector2i(int(h.e.pivot[0]), int(h.e.pivot[1])) * hk
	im.blend_rect(_img(src + "/" + String(e.file if hk == 1 else e.hd_file)), Rect2i(Vector2i(int(e.col[fi]), r) * c, c), p - Vector2i(int(e.pivot[0]), int(e.pivot[1])) * hk + d)
	return im
