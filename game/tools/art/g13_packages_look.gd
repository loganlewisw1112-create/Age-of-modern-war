extends SceneTree
## G13 slice 7: puts the finished kits (assets/art/g13_packages) over the live vehicle pictures the way the game does, for sheets and checks.
##   godot --headless --path . -s tools/art/g13_packages_look.gd -- --out=<abs dir> [--ids=a,b] [--src=<abs dir of the kits>] [--rows=1,3] [--frame=idle] [--raise=up_3]
## One picture a vehicle, kit and row: <id>_<pack>_<row>.png at double density and <..>_1x.png at the game's normal size, "none" = without a kit.
const H = preload("res://tools/art/g13_packages_hull.gd")
const PACKS := ["none", "plates", "slat", "mast", "cage", "nose"]


func _init() -> void:
	var op := {"out": "", "src": ProjectSettings.globalize_path("res://assets/art/g13_packages"), "ids": ",".join(H.ARMOURED + H.TRUCKS), "rows": "1,3", "frame": "idle", "raise": ""}
	for x in OS.get_cmdline_user_args():
		var s := String(x)
		for k in op:
			if s.begins_with("--%s=" % k):
				op[k] = s.substr(k.length() + 3)
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(op.src + "/manifest.json")).packs13
	for id in String(op.ids).split(","):
		var h = H.new(id)
		for pk in PACKS:
			var e = man.get("%s|%s" % [id, pk])
			if pk != "none" and e == null:
				continue
			for r in String(op.rows).split(","):
				for hk: int in [1, 2]:
					var im := compose(h, e if e is Dictionary else {}, op.src, String(op.frame), int(r), hk, String(op.raise))
					im.save_png("%s/%s_%s_%s%s.png" % [op.out, id, pk, r, "_1x" if hk == 1 else ""])
	quit(0)


static var _im := {}
static func _img(p: String) -> Image:
	if not _im.has(p):
		_im[p] = Image.load_from_file(p) if FileAccess.file_exists(p) else load("res://presentation/art/cut13.gd").sheet(p)
	return _im[p]


## The kit cell of entry e for frame nm, laid on canvas im whose drawing point is at p.
static func lay(im: Image, e: Dictionary, src: String, frames: Array, nm: String, r: int, hk: int, p: Vector2i, raise := "") -> void:
	var fi := frames.find(nm)
	var col: int = int(e.col[fi])
	var d := Vector2i(int(e.off[r][fi][0]), int(e.off[r][fi][1])) * hk if hk == 1 else Vector2i(int(e.off2[r][fi][0]), int(e.off2[r][fi][1]))
	if raise != "" and e.has("raise"):
		col = int(e.raise[raise])
	var cs := Vector2i(int(e.fw), int(e.fh)) * hk
	im.blend_rect(_img(src + "/" + String(e.file if hk == 1 else e.hd_file)), Rect2i(Vector2i(col, r) * cs, cs), p - Vector2i(int(e.pivot[0]), int(e.pivot[1])) * hk + d)


static func compose(h, e: Dictionary, src: String, nm: String, r: int, hk: int, raise := "", tr := -1) -> Image:
	var g := Vector2i(50, 60) * hk
	var cs := Vector2i(int(h.e.fw), int(h.e.fh)) * hk
	var im := Image.create(cs.x + 2 * g.x, cs.y + 2 * g.y, false, Image.FORMAT_RGBA8)
	var p := g + Vector2i(int(h.e.pivot[0]), int(h.e.pivot[1])) * hk
	var split: bool = H.SPLIT.has(h.id)
	var hn := nm
	if split:
		hn = String(h.e.anim61.turret13.bare.get(nm, nm))
	im.blend_rect(h.live(hn, r, hk), Rect2i(Vector2i.ZERO, cs), g)
	if e.has("file"):
		lay(im, e, src, h.e.frames, hn, r, hk, p, raise)
	if split:
		var es: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(h.dir + "manifest.json")).vehicles[h.id + "_tur"]
		var tn := nm if (es.frames as Array).has(nm) else "turret"
		var q: Array = h.e.anim61.turret13.ring[hn][r]
		var t := p + Vector2i((Vector2(float(q[0]), float(q[1])) * hk).round())
		var t_r := r if tr < 0 else tr
		var ts := Vector2i(int(es.fw), int(es.fh)) * hk
		im.blend_rect(_img(h.dir + String(es.file if hk == 1 else es.hd.file)), Rect2i(Vector2i((es.frames as Array).find(tn), t_r) * ts, ts),
			t - Vector2i(int(es.pivot[0]), int(es.pivot[1])) * hk)
		if e.has("turret"):
			lay(im, e.turret, src, es.frames, tn, t_r, hk, t, raise)
	return im
