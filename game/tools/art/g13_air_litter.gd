extends SceneTree
## G13 slice 5 (AIR-06): the litter teams of the UA-04 Seraph and its two guards, as pictures of their own. The approved "load" clip shows them at one fixed place
## beside the aircraft; in a match the wounded lie anywhere round it, so the game needs the same people walking there and back. They are the approved figures and the
## approved litter, unchanged: tools/art/g13_seraph_anim.gd people() and _litter(), rendered and outlined as in tools/art/g13_seraph_sheet.gd.
##   godot --headless --path . -s tools/art/g13_air_litter.gd [-- --out=res://assets/art/g13_air/litter]
## Writes litter.png and litter@2x.png (columns: FRAMES, rows: 16 facings of 22.5 degrees, the way the team walks) and litter.json. The shadow is in the picture.
const P = preload("res://tools/art/pix.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const C = preload("res://tools/art/g7_cn_lib.gd")
const G = preload("res://tools/art/g13_seraph_anim.gd")
const Sheet = preload("res://tools/art/g13_seraph_sheet.gd")
const ROWS := 16
const W := 44
const H := 38
const PIV := Vector2(22, 27)
const FRAMES := ["empty_0", "empty_1", "empty_2", "empty_3", "empty_4", "empty_5", "full_0", "full_1", "full_2", "full_3", "full_4", "full_5", "lay_0", "lay_1", "guard"]


func _init() -> void:
	var out := "res://assets/art/g13_air/litter"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	var dir := ProjectSettings.globalize_path(out) if out.begins_with("res://") else out
	DirAccess.make_dir_recursive_absolute(dir)
	var edge := 0
	for hk in [1, 2]:
		var sheet := Image.create(W * hk * FRAMES.size(), H * hk * ROWS, false, Image.FORMAT_RGBA8)
		for c in FRAMES.size():
			for r in ROWS:
				var im := cell(pose(FRAMES[c]), r, hk)
				var u := im.get_used_rect()
				edge += int(u.position.x <= 0 or u.position.y <= 0 or u.end.x >= im.get_width() or u.end.y >= im.get_height())
				sheet.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(c * W * hk, r * H * hk))
		sheet.save_png(dir.path_join("litter%s.png" % ("@2x" if hk == 2 else "")))
	var f := FileAccess.open(dir.path_join("litter.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"fw": W, "fh": H, "pivot": [int(PIV.x), int(PIV.y)], "rows": ROWS, "frames": FRAMES, "walk": 6, "fps": 8,
		"note": "made by tools/art/g13_air_litter.gd from the approved Seraph sheets' figures and litter; the shadow is in the picture"}, "  ", false))
	f.close()
	print("G13_AIR_LITTER frames=%d rows=%d cells at the edge=%d" % [FRAMES.size(), ROWS, edge])
	quit()


## The two bearers and their litter as G._load poses them, walking along +x; lay: both kneel at the litter on the ground.
static func pose(name: String) -> Dictionary:
	var a := G.hover()
	a.alt = 0.0
	var i := int(name.get_slice("_", 1))
	match name.get_slice("_", 0):
		"guard":
			a.people = [{"p": Vector3.ZERO, "yaw": 0.0, "fr": "crouch", "kit": "guard"}]
		"lay":
			a.people = [{"p": Vector3(1.35, 0, 0), "yaw": PI, "fr": "crouch", "kit": "medic"}, {"p": Vector3(-1.35, 0, 0), "yaw": 0.0, "fr": "crouch", "kit": "medic"}]
			a.litters = [{"p": Vector3(0, 0, 0.14), "yaw": 0.0, "load": i == 1}]
		var kind:
			a.people = [{"p": Vector3(1.2, 0, 0), "yaw": 0.0, "fr": "walk_%d" % i, "kit": "medic"}, {"p": Vector3(-1.2, 0, 0), "yaw": 0.0, "fr": "walk_%d" % ((i + 3) % 6), "kit": "medic"}]
			a.litters = [{"p": Vector3(0, 0, 0.85), "yaw": 0.0, "load": kind == "full"}]
	return a


static func cell(a: Dictionary, r: int, hk: int) -> Image:
	var o := PIV * hk
	var S: Array = []
	var T := M.pose(o, r * PI / 8.0)
	for lt: Dictionary in a.litters:
		G._litter(S, T, lt.p, float(lt.yaw), bool(lt.load), G.OLIVE)
	Sheet._scale(S, float(hk))
	G.people(S, T, a, float(hk), o)
	var sc = P.Canvas.new(W * hk, H * hk)
	M.shadow(sc, S, o, M.SHADOW.a, Vector2.ZERO)
	var cv = P.Canvas.new(W * hk, H * hk)
	M.render_z(cv, S, o, 7)
	for i in hk:
		C.selout(cv)
	var out: Image = sc.img
	out.blend_rect(cv.img, Rect2i(0, 0, W * hk, H * hk), Vector2i.ZERO)
	return out
