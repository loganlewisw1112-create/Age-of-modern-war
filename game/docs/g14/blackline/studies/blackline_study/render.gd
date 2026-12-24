extends SceneTree
## Renders Blackline with the game's own renderer. --out=<png, % = facing> --k=<zoom, 1 = true game size> --ss=<supersample>
## --rows=0,1,.. (game facings) or --yaw=<deg> --pose=low|aim [--unit=enforcer] [--fig=png]
const P = preload("res://tools/art/pix.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const C = preload("res://tools/art/g7_cn_lib.gd")
const CM = preload("res://tools/art/g12_catalog_models.gd")
const V7 = preload("res://tools/art/g7_cn_vehicles.gd")
const H = preload("res://tools/art/g6_lib.gd")

static var clean := false
static var gain := 2.5
static var lift := 0.20

func _init() -> void:
	var o := {}
	for s in OS.get_cmdline_user_args():
		var p := String(s).trim_prefix("--").split("=", true, 1)
		if p.size() == 2:
			o[p[0]] = p[1]
	var B = load((get_script() as Script).resource_path.get_base_dir() + "/blackline_model.gd")
	var A = load((get_script() as Script).resource_path.get_base_dir() + "/clips.gd")
	A.B = B
	if o.has("check"):
		A.check()
		quit(0)
		return
	# --clip=advance_fire --step=<s per frame> --from= --to= ; & in the file name = frame number
	var clip := String(o.get("clip", ""))
	var step := float(o.get("step", "0.04"))
	var ss := int(o.get("ss", "4"))
	var k := float(o.get("k", "1")) * ss
	B.fine = k >= 7.0
	B.bold = float(o.get("bold", "0"))
	clean = B.bold > 0.0
	if o.get("unit", "") == "enforcer":   # drawn as the game draws it
		gain = 1.0
		lift = 0.15
	elif k / ss >= 1.5:   # hi-def has room for the detail: keep it black
		gain = 1.55
		lift = 0.165
	if o.has("fig"):
		(L.scale_figure().img as Image).save_png(String(o.fig))
	var ys: Array = []
	if o.has("yaw"):
		ys = [["y", deg_to_rad(float(o.yaw))]]
	else:
		for r in String(o.get("rows", "0,1,2,3,4,5,6,7")).split(","):
			ys.append([r, V7.row_yaw(int(r))])
	var pvx := float(o.get("px", "0.5"))
	for y in ys:
		for fr in (range(int(o.get("from", "0")), int(o.get("to", "1"))) if clip != "" else [0]):
			var w := (int((66 if clip != "" else 50) * k / ss) + 14) * ss
			var h := (int((40 if clip != "" else 33) * k / ss) + 14) * ss
			var cv = P.Canvas.new(w, h)
			var pv := Vector2(int(w / ss * pvx) * ss, int(h * (0.72 if clip != "" else 0.80)))
			var S: Array = []
			var pose: Dictionary = A.call(clip, fr * step) if clip != "" else (B.aim() if o.get("pose", "low") == "aim" else B.low_ready())
			var f := func(S2, T2):
				if o.get("unit", "") == "enforcer":
					CM.enforcer(S2, T2)
				else:
					B.build(S2, T2, pose)
			CM._place(f, S, M.pose(pv, float(y[1])), k, Vector3.ZERO)
			var zt := 0.0
			for p in S:
				for fc in p.f:
					for q in fc.w:
						zt = maxf(zt, q.z / k)
					var z: float = fc.c.z
					if z > 0.05 and z < 0.95 and int(fc.t) < 0:   # hull-grime rule of the vehicle renderer: not for a soldier's legs
						fc.dt += 1
			M.shadow(cv, S, pv)
			if clip != "":
				CM._place(func(S2, T2): A.effects(S2, T2, fr * step), S, M.pose(pv, float(y[1])), k, Vector3.ZERO)
			M.render_z(cv, S, pv, 12)
			if ss > 1:
				cv = _down(cv, ss)
			C.selout(cv)
			var im: Image = H.tint(cv.img, cv.mask, L.TEAM)
			im.save_png(String(o.out).replace("%", str(y[0])).replace("&", "%03d" % fr))
			if fr == int(o.get("from", "0")):
				print("OK row=%s yaw=%.2f used=%s size=%s pivot=%s top=%.2f m faces=%d" % [y[0], rad_to_deg(y[1]), im.get_used_rect(), im.get_size(), pv / ss, zt, S.reduce(func(n, p): return n + p.f.size(), 0)])
	quit(0)

## Average each n x n block to one pixel; red lights and the team plate are kept instead of being averaged away.
static func _down(cv, n: int):
	var w: int = int(cv.w) / n
	var h: int = int(cv.h) / n
	var out = P.Canvas.new(w, h)
	var area := float(n * n)
	var u: Rect2i = (cv.img as Image).get_used_rect()   # skip the empty canvas round the robot
	for y in range(u.position.y / n, mini(h, u.end.y / n + 1)):
		for x in range(u.position.x / n, mini(w, u.end.x / n + 1)):
			var sum := Vector3.ZERO
			var solid := 0
			var sh := 0.0
			var red := 0
			var tm := 0
			var gas := Vector3.ZERO
			var ga := 0.0
			for j in n:
				for i in n:
					var c: Color = cv.img.get_pixel(x * n + i, y * n + j)
					if c.a > 0.6:
						solid += 1
						sum += Vector3(c.r, c.g, c.b)
						red += int(c.r > 0.7 and c.r > c.g * 2.2)
						tm += int(cv.mask.get_pixel(x * n + i, y * n + j).a > 0.5)
					elif c.a > 0.0 and c.r + c.g + c.b > 0.9:
						gas += Vector3(c.r, c.g, c.b) * c.a
						ga += c.a
					else:
						sh += c.a
			if solid >= area * 0.40:
				sum /= float(solid)
				sum = (sum - Vector3.ONE * 0.15) * gain + Vector3.ONE * lift   # small sprites: open up the grey edge light
				var col := Color(clampf(sum.x, 0.05, 1.0), clampf(sum.y, 0.05, 1.0), clampf(sum.z, 0.055, 1.0))
				if clean:   # few flat tones instead of a grey mix: black, plate, lit plate, edge light, steel
					var v := (col.r + col.g + col.b) / 3.0
					col = Color8(17, 18, 22)
					for q in [[0.15, Color8(38, 41, 48)], [0.25, Color8(62, 67, 77)], [0.37, Color8(104, 111, 124)], [0.52, Color8(172, 180, 194)]]:
						if v > float(q[0]):
							col = q[1]
				if red >= area * 0.10:
					col = Color8(255, 52, 38)
				out.team = tm >= area * 0.28
				if out.team:
					col = Color8(152, 152, 152)
				out.px(x, y, col)
				out.team = false
			elif ga / area > 0.03 and ga > sh:
				var gc := gas / ga
				out.img.set_pixel(x, y, Color(gc.x, gc.y, gc.z, minf(0.55, ga / area)))
			elif sh / area > 0.12:
				out.img.set_pixel(x, y, Color(M.SHADOW.r, M.SHADOW.g, M.SHADOW.b, M.SHADOW.a))
	return out
