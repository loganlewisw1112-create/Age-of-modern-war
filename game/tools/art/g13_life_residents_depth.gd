extends SceneTree
## For drawing residents among the furniture (POP-02): per life floor one grey picture of how far toward the camera the front-most surface of every pixel
## stands: 7 x (x + y in tiles), 0 = open floor and everything lower than 0.25 m. presentation/view/residents13.gd hides the pixels of a person behind a
## surface that is nearer than the person. The floor at rest in the `work` look, no workers; the same scene g13_life_sprites.gd cuts its layers from.
## And plan/<type>.png: the floor seen from above, 8 x 8 cells a tile, white = something between 0.25 and 1.7 m high stands there: people walk round it.
##   godot --headless --path . -s tools/art/g13_life_residents_depth.gd [-- --only=commons]

const K = preload("res://tools/art/g13_life_kit.gd")
const SPRITES = preload("res://tools/art/g13_life_sprites.gd")
const STEP := 7.0


func _init() -> void:
	var only := ""
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--only="):
			only = String(a).substr(7)
	var dir := ProjectSettings.globalize_path("res://assets/art/g13_life/residents/depth/")
	DirAccess.make_dir_recursive_absolute(dir)
	DirAccess.make_dir_recursive_absolute(dir.replace("/depth/", "/plan/"))
	for name in SPRITES.FILES:
		var type: String = SPRITES.FILES[name]
		if only != "" and only != type:
			continue
		var spec: Dictionary = load("res://tools/art/g13_life_%s.gd" % name).spec()
		K.set_canvas(spec)
		K._load_art()
		K.GAME = true
		K.LSTATE = "work"
		K.BSTAGE = 4
		K.PH = 0.11
		K.WPH = 0.11
		K.CREW = range((spec.get("cycles", []) as Array).size()).map(func(_i): return false)
		K.CLIPS = []
		K._labels = []
		K._T = K.M.pose(K.ORG, 0.0)
		var S: Array = []
		K.REC = []
		K.REC_ON = true
		(spec.hall as Callable).call(S)
		K.REC_ON = false
		_plan(S, K.REC).save_png(dir.replace("/depth/", "/plan/") + type + ".png")
		var cv = K.P.Canvas.new(K.CW, K.CH)
		var zb: PackedFloat32Array = SPRITES._render_z(cv, S, K.ORG, 3)
		var w: int = K.CW
		var out := PackedByteArray()
		out.resize(zb.size())
		for i in zb.size():
			if zb[i] < -1.0e8:
				continue
			var dy := float(i / w) + 0.5 - K.ORG.y
			var key := (zb[i] + 0.05102 * dy) / 3.2659
			if (key * 16.0 - dy) / 9.8 > 0.25:
				out[i] = clampi(int(round(key * STEP)), 1, 255)
		Image.create_from_data(w, K.CH, false, Image.FORMAT_L8, out).save_png(dir + type + ".png")
		print("DEPTH %s %dx%d origin %s" % [type, w, K.CH, str(K.ORG)])
	quit()


const FINE := 24    # samples a tile, 3 x 3 for each cell of the plan


static func _plan(S: Array, boxes: Array) -> Image:
	var hit := PackedByteArray()
	hit.resize(20 * 14 * FINE * FINE)
	for b in boxes:         # [x0, x1, y0, y1, z0, z1]
		if b[4] < 1.7 and b[5] > 0.4:
			for y in range(maxi(0, int(b[2] * FINE)), mini(14 * FINE, int(ceilf(b[3] * FINE)))):
				for x in range(maxi(0, int(b[0] * FINE)), mini(20 * FINE, int(ceilf(b[1] * FINE)))):
					hit[y * 20 * FINE + x] = 1
	for pt in S:
		if float(pt.layer) < 0.0 or pt.has("draw"):
			continue
		for fc in pt.f:
			var q: Array = fc.w
			for i in range(1, q.size() - 1):
				var a: Vector3 = q[0]
				var u: Vector3 = q[i] - a
				var v: Vector3 = q[i + 1] - a
				var n := maxi(1, int(ceilf(maxf(u.length(), v.length()) / 4.0 * FINE)))
				for j in n + 1:
					for k in n + 1 - j:
						var c := a + u * (float(j) / n) + v * (float(k) / n)
						if c.z > 0.25 and c.z < 1.7 and c.x >= 0.0 and c.y >= 0.0 and c.x < 80.0 and c.y < 56.0:
							hit[int(c.y / 4.0 * FINE) * 20 * FINE + int(c.x / 4.0 * FINE)] = 1
	var out := PackedByteArray()
	out.resize(160 * 112)
	for y in 112:
		for x in 160:
			var m := 0
			for j in 3:
				for i in 3:
					m += hit[(y * 3 + j) * 20 * FINE + x * 3 + i]
			out[y * 160 + x] = 255 if m >= 2 else 0
	return Image.create_from_data(160, 112, false, Image.FORMAT_L8, out)
