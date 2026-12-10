extends SceneTree
## G13 slice 5: the UA-02 Gryphon full animated sheets (owner 2026-12-08: true scale, 16 facings, one aircraft at a
## time, impacts with each aircraft, looping previews). Model and sequences: tools/art/g13_gryphon_anim.gd.
##
## Three modes, all deterministic:
##   godot --headless --path . -s tools/art/g13_gryphon_sheet.gd -- --cells --sheets=hover,cruise --rows=0-15 --hk=1 --tmp=<dir>
##       renders every cell (sprite and ground shadow) of the named sheets and rows to <dir> as PNGs (run several at once)
##   ... -- --fx --tmp=<dir>        renders the weapon impact and ground-wash effect cells
##   ... -- --merge --tmp=<dir> [--out=res://docs/g13/anim/gryphon]
##       crops every sheet to the union of its cells, writes <sheet>.png, <sheet>@2x.png, <sheet>_shadow(.png|@2x.png),
##       the effect sheets and gryphon_manifest.json
## Facing row r is yaw r * 22.5 deg (row 0, 4, 8, 12 = the G12 rows 0, 2, 4, 6). No team colours, so no mask.
const P = preload("res://tools/art/pix.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const C = preload("res://tools/art/g7_cn_lib.gd")
const O = preload("res://tools/art/g13_air_option_models.gd")
const G = preload("res://tools/art/g13_gryphon_anim.gd")

const ROWS := 16
const W := 760
const H := 600
const PIV := Vector2(380, 380)
const PAD := 3
const FX_W := 300
const FX_H := 240
const FX_PIV := Vector2(150, 170)
const WASH_W := 440
const WASH_H := 250
const WASH_PIV := Vector2(220, 125)
const TERRAIN := ["dust", "water", "snow", "leaves"]


func _init() -> void:
	var args := {}
	for s in OS.get_cmdline_user_args():
		var t := String(s).trim_prefix("--")
		var i := t.find("=")
		args[t if i < 0 else t.substr(0, i)] = "" if i < 0 else t.substr(i + 1)
	var tmp := String(args.get("tmp", ""))
	if tmp == "":
		print("G13_GRYPHON_SHEET need --tmp=<dir>")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(tmp)
	if args.has("cells"):
		_cells(String(args.get("sheets", "")).split(","), _rows(String(args.get("rows", "0-15"))), int(args.get("hk", "1")), tmp)
	elif args.has("fx"):
		_fx_cells(tmp)
	elif args.has("merge"):
		_merge(tmp, String(args.get("out", "res://docs/g13/anim/gryphon")))
	quit()


static func _rows(s: String) -> Array:
	var out: Array = []
	for part in s.split(","):
		if part.contains("-"):
			var ab := part.split("-")
			for r in range(int(ab[0]), int(ab[1]) + 1):
				out.append(r)
		else:
			out.append(int(part))
	return out


# ------------------------------------------------------------------ cells
func _cells(names: PackedStringArray, rows: Array, hk: int, tmp: String) -> void:
	var all := G.sheets()
	var n := 0
	var t0 := Time.get_ticks_msec()
	for nm in names:
		for f: Array in all[nm]:
			for r: int in rows:
				var res := cell(f[1], r, hk)
				(res[0] as Image).save_png(tmp.path_join("%s__%s__r%02d__k%d.png" % [nm, f[0], r, hk]))
				(res[1] as Image).save_png(tmp.path_join("%s__%s__r%02d__k%d_s.png" % [nm, f[0], r, hk]))
				n += 1
	print("G13_GRYPHON_CELLS sheets=%s rows=%d hk=%d cells=%d ms=%d" % [",".join(names), rows.size(), hk, n, Time.get_ticks_msec() - t0])


## One frame on one facing row at density hk: [sprite Image, ground-shadow Image]. The craft is rendered and
## outlined with the effects off, then the effects are laid over it from a second pass (see O.render_air).
static func cell(a: Dictionary, r: int, hk: int) -> Array:
	var w := W * hk
	var h := H * hk
	var o := PIV * hk
	var yaw := r * PI / 8.0
	var cvs: Array = []
	var shadow: Image = null
	for on: bool in [false, true]:
		O.air = on
		var cv = P.Canvas.new(w, h)
		var S: Array = []
		var T := M.pose(o, yaw)
		G.build(S, T, a)
		_scale(S, float(hk))
		G.troops(S, T, a, float(hk), o)
		if not on:
			var sc = P.Canvas.new(w, h)
			M.shadow(sc, S, o, M.SHADOW.a, Vector2.ZERO)
			shadow = sc.img
		M.render_z(cv, S, o, 7)
		cvs.append(cv)
	O.air = true
	var cv0 = cvs[0]
	var raw0: Image = (cv0.img as Image).duplicate()
	C.selout(cv0)
	if hk >= 2:
		C.selout(cv0)
	var out: Image = cv0.img
	var raw1: Image = cvs[1].img
	for y in h:
		for x in w:
			var c1 := raw1.get_pixel(x, y)
			var c0 := raw0.get_pixel(x, y)
			if c1.is_equal_approx(c0):
				continue
			var cs := out.get_pixel(x, y)
			out.set_pixel(x, y, c1 if cs.is_equal_approx(c0) else cs.lerp(c1, 0.5))
	return [out, shadow]


## Every face and decal of a built model scaled k times about the ground origin (as tools/art/g12_rb.gd _scale).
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


# ------------------------------------------------------------------ effects
## Weapon impacts (no facing): impact = the 4-tube missile hitting the ground, hits = minigun rounds striking.
## Ground wash: the ring of dust / spray / snow / leaves blown out under the craft when it is low (8-frame loop).
func _fx_cells(tmp: String) -> void:
	for hk in [1, 2]:
		for i in 10:
			_fx_render(func(pt, T): _impact(pt, T, i / 9.0), FX_W, FX_H, FX_PIV, hk).save_png(tmp.path_join("fx__impact_%d__k%d.png" % [i, hk]))
		for i in 4:
			_fx_render(func(pt, T): _hits(pt, T, i), FX_W, FX_H, FX_PIV, hk).save_png(tmp.path_join("fx__hits_%d__k%d.png" % [i, hk]))
		for ti in TERRAIN.size():
			for i in 8:
				_fx_render(func(pt, T): _wash(pt, T, TERRAIN[ti], i / 8.0), WASH_W, WASH_H, WASH_PIV, hk).save_png(tmp.path_join("fx__wash_%s_%d__k%d.png" % [TERRAIN[ti], i, hk]))
	print("G13_GRYPHON_FX ok")


static func _fx_render(fn: Callable, w: int, h: int, piv: Vector2, hk: int) -> Image:
	var cv = P.Canvas.new(w * hk, h * hk)
	var S: Array = []
	var T := M.pose(piv * hk, 0.0)
	fn.call(M.part(S, 1), T)
	_scale(S, float(hk))
	M.render_z(cv, S, piv * hk, 3)
	return cv.img


## Missile impact, t 0..1: ground flash, fireball, dirt thrown up, scorch, smoke rising and thinning.
static func _impact(pt: Dictionary, T: Dictionary, t: float) -> void:
	if t > 0.1:   # scorch on the ground, growing then fixed
		var rr := 2.6 * minf(1.0, t * 2.0)
		var pts: Array = []
		for i in 14:
			var q := TAU * i / 14.0
			pts.append(Vector3(cos(q) * rr * (0.85 + 0.15 * sin(i * 2.7)), sin(q) * rr * (0.85 + 0.15 * cos(i * 1.9)), 0.02))
		M.dpoly(pt, T, pts, Color(0.1, 0.09, 0.08, 0.75))
	if t < 0.12:
		G._puff(pt, T, Vector3(0, 0, 0.8), 2.4, Color(1.0, 0.95, 0.75, 0.6))
	G._fx(pt, T, {"k": "dust", "p": Vector3.ZERO, "r": 3.2, "t": minf(t * 1.4, 1.0)})
	if t < 0.55:   # clods of dirt thrown up and out
		for i in 12:
			var q := TAU * i / 12.0 + 0.4
			var d := 0.6 + 5.0 * t * (0.7 + 0.3 * sin(i * 1.3))
			var z := 0.4 + 14.0 * t - 26.0 * t * t * (0.8 + 0.2 * cos(i))
			if z > 0.0:
				M.dpx(pt, M.pose(T.o, 0.0), M.wm(T, Vector3(cos(q) * d, sin(q) * d, z)), Color8(70, 58, 42))
	G.fireball(pt, T, Vector3(0, 0, 0.9), 2.6, t)


## Minigun hits, frame i of 4: a stitch of small dust spurts with sparks along the ground, each spurt rising then settling.
static func _hits(pt: Dictionary, T: Dictionary, i: int) -> void:
	for k in 6:
		var age := fposmod(i - k * 0.66, 4.0) / 4.0
		var p := Vector3(-3.0 + k * 1.2, 0.6 * sin(k * 2.1), 0.0)
		var rr := 0.25 + 0.6 * age
		G._puff(pt, T, p + Vector3(0, 0, 0.3 + age * 1.2), rr, Color(C_DUST.r, C_DUST.g, C_DUST.b, 0.6 * (1.0 - age)))
		if age < 0.3:
			for j in 3:
				var q := k * 1.7 + j * 2.1
				M.dpx(pt, M.pose(T.o, 0.0), M.wm(T, p + Vector3(cos(q) * 0.5, sin(q) * 0.5, 0.4 + j * 0.2)), Color(1.0, 0.9, 0.5, 1.0))
			M.dpx(pt, M.pose(T.o, 0.0), M.wm(T, p + Vector3(0, 0, 0.1)), Color(1.0, 1.0, 0.85, 1.0))


const C_DUST := Color(0.55, 0.48, 0.36, 0.45)


## Ground wash under a low craft: particles stream outward from a 6 m core to 17 m and fade, phase t (seamless loop).
static func _wash(pt: Dictionary, T: Dictionary, kind: String, t: float) -> void:
	var col: Color
	match kind:
		"dust":
			col = Color(0.6, 0.53, 0.4, 0.5)
		"water":
			col = Color(0.9, 0.95, 1.0, 0.55)
		"snow":
			col = Color(0.96, 0.97, 1.0, 0.6)
		_:
			col = Color(0.5, 0.46, 0.32, 0.35)
	if kind == "water":   # ripple rings on the surface
		for k in 3:
			var u := fposmod(t + k / 3.0, 1.0)
			var rr := 6.0 + 11.0 * u
			for i in 40:
				var q0 := TAU * i / 40.0
				var q1 := TAU * (i + 1) / 40.0
				M.dline(pt, T, Vector3(cos(q0) * rr, sin(q0) * rr, 0.02), Vector3(cos(q1) * rr, sin(q1) * rr, 0.02), Color(0.85, 0.92, 1.0, 0.5 * (1.0 - u)))
	for i in 56:
		var q := TAU * i / 56.0 + 0.37 * sin(i * 1.9)
		var u := fposmod(t + float((i * 7) % 11) / 11.0, 1.0)
		var rr := 6.0 + 11.0 * u
		var z := 0.15 + 0.9 * u * (1.0 - u) * (1.6 if kind == "water" else 1.0)
		var p := Vector3(cos(q) * rr, sin(q) * rr, z)
		if kind == "leaves":
			var lc := Color8(78, 104, 46) if i % 3 == 0 else (Color8(120, 92, 48) if i % 3 == 1 else Color8(96, 84, 40))
			M.dpx(pt, M.pose(T.o, 0.0), M.wm(T, p + Vector3(0, 0, 0.4 * sin(u * TAU + i))), lc)
			if i % 2 == 0:
				G._puff(pt, T, p, 0.35 + 0.5 * u, Color(col.r, col.g, col.b, col.a * (1.0 - u)))
		else:
			G._puff(pt, T, p, 0.4 + 0.9 * u, Color(col.r, col.g, col.b, col.a * (1.0 - u) * (0.6 + 0.4 * sin(i * 2.3) * sin(i * 2.3))))
			if kind == "water" and i % 4 == 0:
				M.dpx(pt, M.pose(T.o, 0.0), M.wm(T, p + Vector3(0, 0, 0.6)), Color(1, 1, 1, 0.9 * (1.0 - u)))


# ------------------------------------------------------------------ merge
func _merge(tmp: String, out: String) -> void:
	var dir := ProjectSettings.globalize_path(out) if out.begins_with("res://") else out
	DirAccess.make_dir_recursive_absolute(dir)
	var all := G.sheets()
	var man := {"unit": "UA-02 Gryphon", "facings": ROWS, "row_yaw_deg": 22.5, "scale": "true scale (10 px per metre)",
		"note": "Row r faces yaw r * 22.5 deg; rows 0/4/8/12 match the G12 8-facing rows 0/2/4/6. The craft is drawn alt m above the pivot (per-frame alt below); its ground shadow is the matching _shadow sheet, drawn at the pivot. No team colours (owner), so no mask. Spinning fans are drawn turning inside each frame (blade phase per frame), so there is no separate spin layer.",
		"sheets": {}, "sequences": {}, "fx": {}}
	var bad: Array = []
	for nm: String in all:
		var frames: Array = all[nm]
		var u := Rect2i()
		var first := true
		var imgs := {}
		for f: Array in frames:
			for r in ROWS:
				for sfx: String in ["", "_s"]:
					var p := tmp.path_join("%s__%s__r%02d__k1%s.png" % [nm, f[0], r, sfx])
					var im := Image.load_from_file(p)
					if im == null:
						bad.append(p)
						continue
					var ur := im.get_used_rect()
					if ur.size.x > 0:
						u = ur if first else u.merge(ur)
						first = false
		u = u.grow(PAD).intersection(Rect2i(0, 0, W, H))
		if u.position.x <= 0 or u.position.y <= 0 or u.end.x >= W or u.end.y >= H:
			print("G13_GRYPHON_MERGE warn sheet=%s touches the canvas edge %s" % [nm, u])
		var fw := u.size.x
		var fh := u.size.y
		var piv := PIV - Vector2(u.position)
		for hk in [1, 2]:
			for sfx: String in ["", "_s"]:
				var sheet := Image.create(fw * hk * frames.size(), fh * hk * ROWS, false, Image.FORMAT_RGBA8)
				for c in frames.size():
					for r in ROWS:
						var p := tmp.path_join("%s__%s__r%02d__k%d%s.png" % [nm, frames[c][0], r, hk, sfx])
						var im := Image.load_from_file(p)
						if im == null:
							bad.append(p)
							continue
						sheet.blit_rect(im, Rect2i(u.position * hk, u.size * hk), Vector2i(c * fw * hk, r * fh * hk))
				var fname := "gryphon_%s%s%s.png" % [nm, "_shadow" if sfx == "_s" else "", "@2x" if hk == 2 else ""]
				sheet.save_png(dir.path_join(fname))
		var alts := {}
		for f: Array in frames:
			alts[f[0]] = snappedf(float((f[1] as Dictionary).alt), 0.01)
		man.sheets[nm] = {"file": "gryphon_%s.png" % nm, "hd": {"k": 2, "file": "gryphon_%s@2x.png" % nm},
			"shadow": "gryphon_%s_shadow.png" % nm, "shadow_hd": "gryphon_%s_shadow@2x.png" % nm,
			"fw": fw, "fh": fh, "pivot": [int(piv.x), int(piv.y)], "rows": ROWS,
			"frames": frames.map(func(f): return f[0]), "alt_m": alts}
		print("G13_GRYPHON_MERGE sheet=%s frames=%d cell=%dx%d pivot=%d,%d" % [nm, frames.size(), fw, fh, int(piv.x), int(piv.y)])
	for s: Array in G.seqs():
		man.sequences[s[0]] = {"sheet": s[1], "first": s[2], "n": s[3], "fps": s[4], "loop": s[5], "note": s[6]}
	# effects
	var fxs := {"impact": [10, FX_W, FX_H, FX_PIV, 14, "missile impact on the ground (play once)"],
		"hits": [4, FX_W, FX_H, FX_PIV, 12, "minigun rounds striking the ground (loop while the gun fires)"]}
	for k: String in fxs:
		var d: Array = fxs[k]
		for hk in [1, 2]:
			var sheet := Image.create(int(d[1]) * hk * int(d[0]), int(d[2]) * hk, false, Image.FORMAT_RGBA8)
			for i in int(d[0]):
				var im := Image.load_from_file(tmp.path_join("fx__%s_%d__k%d.png" % [k, i, hk]))
				if im != null:
					sheet.blit_rect(im, Rect2i(0, 0, im.get_width(), im.get_height()), Vector2i(i * int(d[1]) * hk, 0))
			sheet.save_png(dir.path_join("gryphon_fx_%s%s.png" % [k, "@2x" if hk == 2 else ""]))
		man.fx[k] = {"file": "gryphon_fx_%s.png" % k, "hd": "gryphon_fx_%s@2x.png" % k, "fw": d[1], "fh": d[2], "n": d[0],
			"pivot": [int((d[3] as Vector2).x), int((d[3] as Vector2).y)], "fps": d[4], "note": d[5]}
	for hk in [1, 2]:
		var sheet := Image.create(WASH_W * hk * 8, WASH_H * hk * TERRAIN.size(), false, Image.FORMAT_RGBA8)
		for ti in TERRAIN.size():
			for i in 8:
				var im := Image.load_from_file(tmp.path_join("fx__wash_%s_%d__k%d.png" % [TERRAIN[ti], i, hk]))
				if im != null:
					sheet.blit_rect(im, Rect2i(0, 0, im.get_width(), im.get_height()), Vector2i(i * WASH_W * hk, ti * WASH_H * hk))
		sheet.save_png(dir.path_join("gryphon_fx_wash%s.png" % ("@2x" if hk == 2 else "")))
	man.fx["wash"] = {"file": "gryphon_fx_wash.png", "hd": "gryphon_fx_wash@2x.png", "fw": WASH_W, "fh": WASH_H, "n": 8,
		"rows": TERRAIN, "pivot": [int(WASH_PIV.x), int(WASH_PIV.y)], "fps": 10,
		"note": "ground ring under the craft when low: drawn at the craft's ground point, alpha fading to 0 by 10 m of height; row by terrain"}
	var fa := FileAccess.open(dir.path_join("gryphon_manifest.json"), FileAccess.WRITE)
	fa.store_string(JSON.stringify(man, "  ", false))
	fa.close()
	print("G13_GRYPHON_MERGE done missing=%d" % bad.size())
