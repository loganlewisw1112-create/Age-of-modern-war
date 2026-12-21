extends SceneTree
## Courser-only frames (deploy, ATGM, drone launch) drawn through the REBUILD12 cell code (tools/art/g12_rb.gd _cell),
## in a built unit's cell: one 8-row strip per pose at 1x and 2x, with its team mask.
##   godot --headless --path . -s tools/art/g13_courser_extra.gd -- --id=<id> --out=<dir> --fw= --fh= --px= --py= --ox= --oy=
##       "--pose=name|key:v,..." ...
const RB = preload("res://tools/art/g12_rb.gd")


func _init() -> void:
	var d := {}
	var poses: Array = []
	for a in OS.get_cmdline_user_args():
		var s := String(a)
		if s.begins_with("--pose="):
			var nm := s.substr(7).split("|")
			var pa := {}
			if nm.size() > 1:
				for kv in String(nm[1]).split(",", false):
					var p := kv.split(":")
					pa[String(p[0])] = float(p[1])
			poses.append([String(nm[0]), pa])
		elif s.begins_with("--") and s.contains("="):
			var i := s.find("=")
			d[s.substr(2, i - 2)] = s.substr(i + 1)
	var id := String(d.id)
	var lb: Dictionary = RB.libs()[id]
	var ctx := RB._ctx(id, RB.base(id), lb)
	ctx.fw = int(d.fw)
	ctx.fh = int(d.fh)
	ctx.piv = Vector2(float(d.px), float(d.py))
	ctx.off = Vector2(float(d.ox), float(d.oy))
	for pz in poses:
		for hk: float in [1.0, 2.0]:
			var cw := int(ctx.fw * hk)
			var ch := int(ctx.fh * hk)
			var img := Image.create(cw, ch * 8, false, Image.FORMAT_RGBA8)
			var msk := Image.create(cw, ch * 8, false, Image.FORMAT_RGBA8)
			for r in 8:
				var cv = RB._cell(ctx, r, pz[1], hk)
				img.blit_rect(cv.img, Rect2i(0, 0, cw, ch), Vector2i(0, r * ch))
				msk.blit_rect(cv.mask, Rect2i(0, 0, cw, ch), Vector2i(0, r * ch))
			img.save_png("%s/%s_k%d.png" % [d.out, pz[0], int(hk)])
			msk.save_png("%s/%s_k%d_mask.png" % [d.out, pz[0], int(hk)])
	print("EXTRA ok %s poses=%d" % [id, poses.size()])
	quit(0)
