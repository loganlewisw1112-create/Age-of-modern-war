extends SceneTree
## Renders the buggy with the game's renderer. args: --out=<png> --k=<scale> --yaws=<deg,deg> [--bg=1] [--elev=]
const P = preload("res://tools/art/pix.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const C = preload("res://tools/art/g7_cn_lib.gd")
const CM = preload("res://tools/art/g12_catalog_models.gd")
const V7 = preload("res://tools/art/g7_cn_vehicles.gd")
const H = preload("res://tools/art/g6_lib.gd")

## Real size of the vehicle (owner, 2026-12-22: large ATV). The model is drawn 5.84 m long; x 0.42 = 2.45 m bumper to bumper.
const SIZE := 0.42

func _init() -> void:
	var o := {}
	for s in OS.get_cmdline_user_args():
		var p := String(s).trim_prefix("--").split("=", true, 1)
		if p.size() == 2:
			o[p[0]] = p[1]
	var mod = load((get_script() as Script).resource_path.get_base_dir() + "/buggy_model.gd")
	var k := float(o.get("k", "1")) * SIZE   # --k = zoom, 1 = true game size
	var a := {"hk": k * float(o.get("ss", "1")), "px": k, "elev": float(o.get("elev", "0.6")), "steer": float(o.get("steer", "0"))}
	var i := 0
	var yaws: Array = Array(String(o.get("yaws", "0")).split(","))
	if yaws[0] == "rows":   # the game's own facing order; rows:a:b picks a range
		yaws = range(int(o.get("a", "0")), int(o.get("b", "8"))).map(func(r): return str(rad_to_deg(V7.row_yaw(r))))
		i = int(o.get("a", "0"))
	if o.has("fig"):
		(L.scale_figure().img as Image).save_png(String(o.fig))
	var ss := int(o.get("ss", "1"))   # draw ss times larger, then average down: small fittings blend instead of dropping out
	k *= ss
	for ys in yaws:
		var w := (int(118 * k / ss) + 24) * ss
		var h := (int(112 * k / ss) + 24) * ss
		var cv = P.Canvas.new(w, h)
		var pv := Vector2(int(w * 0.5), int(h * 0.68))
		var S: Array = []
		var f := func(S2, T2): mod.buggy(S2, T2, a)
		CM._place(f, S, M.pose(pv, deg_to_rad(float(ys))), k, Vector3.ZERO)
		for p in S:   # the renderer darkens faces under 0.95 m; keep that shading where the full-size design has it
			for fc in p.f:
				var z: float = fc.c.z
				if z > 0.05 and z < 0.95 and z / SIZE >= 0.95:
					fc.dt += 1
		M.shadow(cv, S, pv)
		M.render_z(cv, S, pv, 12)
		if ss > 1:
			cv = _down(cv, ss)
		C.selout(cv)
		var im: Image = H.tint(cv.img, cv.mask, L.TEAM)
		var u := im.get_used_rect()
		var path := String(o.out).replace("%", str(i))
		im.save_png(path)
		print("OK k=%s yaw=%s size=%s canvas=%s faces=%d" % [k, ys, u, im.get_size(), S.reduce(func(n, p): return n + p.f.size(), 0)])
		i += 1
	quit(0)


## Average every n x n block into one pixel. Solid pixels stay fully solid, ground shadow stays see-through.
static func _down(cv, n: int):
	var w: int = int(cv.w) / n
	var h: int = int(cv.h) / n
	var out = P.Canvas.new(w, h)
	for y in h:
		for x in w:
			var sum := Vector3.ZERO
			var solid := 0
			var sh := 0.0
			var tm := 0
			var lamp := 0
			var amber := 0
			for j in n:
				for i in n:
					var c: Color = cv.img.get_pixel(x * n + i, y * n + j)
					if c.a > 0.6:
						solid += 1
						sum += Vector3(c.r, c.g, c.b)
						lamp += int(c.r > 0.9 and c.g > 0.88 and c.b > 0.7)
						amber += int(c.r > 0.75 and c.r > c.b * 2.4 and c.r > c.g * 1.5)
						tm += int(cv.mask.get_pixel(x * n + i, y * n + j).a > 0.5)
					else:
						sh += c.a
			var area := n * n
			if solid * 100 >= area * 42:
				sum /= float(solid)
				sum = (sum - Vector3.ONE * 0.34) * 1.3 + Vector3.ONE * 0.36   # win back the contrast averaging takes away
				var col := Color(clampf(sum.x, 0.07, 1.0), clampf(sum.y, 0.07, 1.0), clampf(sum.z, 0.07, 1.0))
				if lamp * 100 >= area * 17:
					col = Color8(255, 250, 226)
				elif amber * 100 >= area * 30:
					col = Color8(228, 120, 44)
				out.team = tm * 100 >= area * 34
				if out.team:
					col = Color8(152, 152, 152)
				out.px(x, y, col)
				out.team = false
			elif sh / area > 0.12:
				out.img.set_pixel(x, y, Color(M.SHADOW.r, M.SHADOW.g, M.SHADOW.b, M.SHADOW.a))
	return out
