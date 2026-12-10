extends SceneTree
## G13 slice 5: the UA-05 Furies drone family's full animated sheets (owner 2026-12-08: "Approved, start the Furies";
## true scale, 8 facings for the drones, one aircraft at a time, impacts made with each one's own weapons, looping
## previews). Models and sequences: tools/art/g13_furies_anim.gd. Built as the Basilisk's
## (tools/art/g13_basilisk_sheet.gd): one full sheet per loadout variant (owner 2026-12-08: "need a full sheet for every
## variation of the furies") holding every sequence, each with @2x, ground shadow and team mask.
##
## Three modes, all deterministic:
##   godot --headless --path . -s tools/art/g13_furies_sheet.gd -- --cells --prefix=strix_w [--frames=home_] --rows=0-7 --hk=1 --tmp=<dir>
##       renders every cell (sprite, ground shadow, team mask) of the sheets whose name starts with the prefix (and of
##       the frames whose name starts with --frames)
##   ... -- --fx --tmp=<dir>        renders the weapon effect and ground-wash cells
##   ... -- --merge --tmp=<dir> [--out=res://docs/g13/anim/furies]
##       crops every sheet to the union of its cells, writes <sheet>.png, <sheet>@2x.png, <sheet>_shadow(.png|@2x.png),
##       <sheet>_mask(.png|@2x.png), the effect sheets and furies_manifest.json
## Facing row r is yaw r * 45 deg (the G12 8-facing rows).
const P = preload("res://tools/art/pix.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const C = preload("res://tools/art/g7_cn_lib.gd")
const A = preload("res://tools/art/g13_air_models.gd")
const O = preload("res://tools/art/g13_air_option_models.gd")
const G = preload("res://tools/art/g13_furies_anim.gd")
const GA = preload("res://tools/art/g13_gryphon_anim.gd")

const ROWS := 8
const W := 260
const H := 240
const PIV := Vector2(130, 170)
const PAD := 3
const TERRAIN := ["dust", "water", "snow", "leaves"]
## Effect sheets: kind -> [frames, w, h, pivot, fps, note]
const FX := {
	"warhead": [12, 200, 180, Vector2(100, 122), 14, "Strix seeker warhead striking its ground target; pivot = the point of impact (play once)"],
	"grenade": [8, 96, 84, Vector2(48, 56), 14, "one grenade or bomblet bursting on the ground (Strix bomblets, Harpy grenades); pivot = where it lands (play once)"],
	"dive": [10, 140, 126, Vector2(70, 84), 14, "Harpy dive charge on contact; pivot = the point of impact (play once)"],
	"prox": [10, 160, 160, Vector2(80, 80), 14, "Halo proximity charge bursting beside an air target; pivot = the target's point in the air (play once)"],
	"jam": [8, 176, 112, Vector2(88, 56), 10, "jammer pulse rings round the drone; pivot = the drone's centre in the air (loop while it jams)"],
}
const WASH_W := 120
const WASH_H := 76
const WASH_PIV := Vector2(60, 38)


func _init() -> void:
	var args := {}
	for s in OS.get_cmdline_user_args():
		var t := String(s).trim_prefix("--")
		var i := t.find("=")
		args[t if i < 0 else t.substr(0, i)] = "" if i < 0 else t.substr(i + 1)
	var tmp := String(args.get("tmp", ""))
	if tmp == "":
		print("G13_FURIES_SHEET need --tmp=<dir>")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(tmp)
	if args.has("cells"):
		_cells(String(args.get("prefix", "")), String(args.get("frames", "")), _rows(String(args.get("rows", "0-7"))), int(args.get("hk", "1")), tmp)
	elif args.has("fx"):
		_fx_cells(tmp)
	elif args.has("merge"):
		_merge(tmp, String(args.get("out", "res://docs/g13/anim/furies")))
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
func _cells(prefix: String, frames: String, rows: Array, hk: int, tmp: String) -> void:
	var all := G.sheets()
	var n := 0
	var t0 := Time.get_ticks_msec()
	for nm: String in all:
		if not nm.begins_with(prefix):
			continue
		for f: Array in all[nm]:
			if frames != "" and not String(f[0]).begins_with(frames):
				continue
			for r: int in rows:
				var res := cell(f[1], r, hk)
				(res[0] as Image).save_png(tmp.path_join("%s__%s__r%02d__k%d.png" % [nm, f[0], r, hk]))
				(res[1] as Image).save_png(tmp.path_join("%s__%s__r%02d__k%d_s.png" % [nm, f[0], r, hk]))
				(res[2] as Image).save_png(tmp.path_join("%s__%s__r%02d__k%d_m.png" % [nm, f[0], r, hk]))
				n += 1
	print("G13_FURIES_CELLS prefix=%s rows=%d hk=%d cells=%d ms=%d" % [prefix, rows.size(), hk, n, Time.get_ticks_msec() - t0])


## One frame on one facing row at density hk: [sprite Image, ground-shadow Image, team mask Image]. The drone is rendered
## and outlined with the effects off, then the effects are laid over it from a second pass (see O.render_air).
static func cell(a: Dictionary, r: int, hk: int) -> Array:
	var w := W * hk
	var h := H * hk
	var o := PIV * hk
	var yaw := r * PI / 4.0
	var cvs: Array = []
	var shadow: Image = null
	for on: bool in [false, true]:
		O.air = on
		var cv = P.Canvas.new(w, h)
		var S: Array = []
		var T := M.pose(o, yaw)
		G.build(S, T, a)
		_scale(S, float(hk))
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
	var msk: Image = cv0.mask
	var raw1: Image = cvs[1].img
	for y in h:
		for x in w:
			var c1 := raw1.get_pixel(x, y)
			var c0 := raw0.get_pixel(x, y)
			if c1.is_equal_approx(c0):
				continue
			var cs := out.get_pixel(x, y)
			out.set_pixel(x, y, c1 if cs.is_equal_approx(c0) else cs.lerp(c1, 0.5))
			msk.set_pixel(x, y, Color(0, 0, 0, 0))   # air over a team patch keeps its own colour
	return [out, shadow, msk]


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
## Each drone's own weapons (owner: "custom impact/explosion animations for all of these air vehicles missles/weapons":
## Strix warhead, bomblets and jammer; Harpy grenades, dive and jammer; Halo proximity charge) and the small ground wash
## under a low Harpy or Halo.
func _fx_cells(tmp: String) -> void:
	for hk in [1, 2]:
		for k: String in FX:
			var d: Array = FX[k]
			for i in int(d[0]):
				var t := i / float(int(d[0]) - 1) if k != "jam" else i / float(d[0])
				_fx_render(func(pt, T): _fx(pt, T, k, t), int(d[1]), int(d[2]), d[3], hk).save_png(tmp.path_join("fx__%s_%d__k%d.png" % [k, i, hk]))
		for ti in TERRAIN.size():
			for i in 8:
				_fx_render(func(pt, T): _wash(pt, T, TERRAIN[ti], i / 8.0), WASH_W, WASH_H, WASH_PIV, hk).save_png(tmp.path_join("fx__wash_%s_%d__k%d.png" % [TERRAIN[ti], i, hk]))
	print("G13_FURIES_FX ok")


static func _fx_render(fn: Callable, w: int, h: int, piv: Vector2, hk: int) -> Image:
	var cv = P.Canvas.new(w * hk, h * hk)
	var S: Array = []
	var T := M.pose(piv * hk, 0.0)
	fn.call(M.part(S, 1), T)
	_scale(S, float(hk))
	M.render_z(cv, S, piv * hk, 3)
	return cv.img


static func _fx(pt: Dictionary, T: Dictionary, k: String, t: float) -> void:
	match k:
		"warhead":
			_ground_blast(pt, T, t, 1.9, 3.8, 7)
		"grenade":
			_ground_blast(pt, T, t, 0.55, 1.6, 3)
		"dive":
			_ground_blast(pt, T, t, 1.1, 2.6, 5)
		"prox":
			_prox(pt, T, t)
		_:
			_jam(pt, T, t)


## Ground burst of size r at t 0..1: white flash, fireball, a ring of dust thrown out to dr, fragments (frag = how far
## in metres), a scorch spreading under it and grey-black smoke rising after.
static func _ground_blast(pt: Dictionary, T: Dictionary, t: float, r: float, dr: float, frag: float) -> void:
	var fl := M.pose(T.o, 0.0)
	A._disc(pt, T, Vector3(0, 0, 0.01), Vector3(0, 0, 1), r * 0.8 * clampf(t * 5.0, 0.2, 1.0), Color8(34, 31, 27), 12)
	if t < 0.12:
		GA._puff(pt, T, Vector3(0, 0, r * 0.4), r * 1.1, Color(1.0, 0.97, 0.85, 0.8))
	for i in 12:   # dust thrown out low
		var q := TAU * i / 12.0 + 0.2
		var rr := dr * (0.25 + 0.75 * sqrt(t))
		GA._puff(pt, T, Vector3(cos(q) * rr, sin(q) * rr, 0.15 + t * r * 0.4), r * (0.3 + 0.35 * t), Color(GA.C_DUST.r, GA.C_DUST.g, GA.C_DUST.b, GA.C_DUST.a * (1.0 - t * 0.85)))
	GA.fireball(pt, T, Vector3(0, 0, r * 0.25), r, t)
	if t < 0.45:   # fragments racing out
		for i in 18:
			var q := TAU * i / 18.0 + 0.5 * sin(i * 1.7)
			var d := frag * t / 0.45 * (0.6 + 0.4 * sin(i * 2.3) * sin(i * 2.3))
			M.dpx(pt, fl, M.wm(T, Vector3(cos(q) * d, sin(q) * d, 0.2 + 0.6 * sin(i * 1.1) * (1.0 - t))), Color(0.16, 0.15, 0.14, 0.95))
	if t > 0.35:   # smoke rising and drifting
		var u := (t - 0.35) / 0.65
		for i in 4:
			var v := (float(i) + u) / 4.0
			GA._puff(pt, T, Vector3(-v * r * 0.6, v * r * 0.3, r * 0.6 + v * r * 2.4), r * (0.4 + 0.6 * v), Color(0.2, 0.2, 0.19, 0.6 * (1.0 - v * 0.6) * minf(1.0, u * 3.0)))


## Halo proximity charge bursting in the air: flash, a shell of fragments racing out, small fireball, a dark puff that
## hangs in the air, bits falling.
static func _prox(pt: Dictionary, T: Dictionary, t: float) -> void:
	var fl := M.pose(T.o, 0.0)
	if t < 0.12:
		GA._puff(pt, T, Vector3.ZERO, 1.5, Color(1.0, 0.97, 0.85, 0.8))
	if t < 0.5:
		var rr := 0.6 + 7.0 * t
		for i in 34:
			var q := TAU * i / 34.0 * 3.0 + 0.7 * sin(i * 1.3)
			var e := asin(clampf(1.0 - 2.0 * fposmod(i * 0.618, 1.0), -1.0, 1.0))
			var p := Vector3(cos(q) * cos(e), sin(q) * cos(e), sin(e)) * rr * (0.85 + 0.15 * sin(i * 2.1))
			M.dpx(pt, fl, M.wm(T, p), Color(0.16, 0.15, 0.14, 0.95 * (1.0 - t / 0.5)))
		if t < 0.25:
			for i in 8:
				var q := TAU * i / 8.0 + 0.4
				M.dpx(pt, fl, M.wm(T, Vector3(cos(q), sin(q), 0.4 * sin(i * 1.7)) * rr * 0.6), Color(1.0, 0.85, 0.45, 1.0))
	GA.fireball(pt, T, Vector3.ZERO, 1.2, t)
	if t > 0.3:
		var u := (t - 0.3) / 0.7
		for i in 4:
			var q := TAU * i / 4.0 + 0.3
			GA._puff(pt, T, Vector3(cos(q) * 0.5 + u * 0.5, sin(q) * 0.5, 0.4 + u * 0.5), 0.7 + 0.7 * u, Color(0.15, 0.15, 0.14, 0.6 * (1.0 - u * 0.75)))
	if t > 0.15:
		for i in 6:
			var q := TAU * i / 6.0 + 0.9
			var d := 0.8 + 2.0 * t
			M.dpx(pt, fl, M.wm(T, Vector3(cos(q) * d, sin(q) * d, 0.6 * t - 6.0 * (t - 0.15) * (t - 0.15))), Color8(40, 38, 34))


## Jammer pulse rings round the drone, phase t (seamless loop): three broken rings widening and fading, faint sparkle.
static func _jam(pt: Dictionary, T: Dictionary, t: float) -> void:
	var fl := M.pose(T.o, 0.0)
	var C_J := G.C_JAM
	for k in 3:
		var u := fposmod(t + k / 3.0, 1.0)
		var rr := 0.4 + 4.4 * u
		var n := 40
		for i in n:
			if (i + k * 3) % 5 == 4:
				continue
			var q0 := TAU * i / n
			var q1 := TAU * (i + 1) / n
			M.dline(pt, T, Vector3(cos(q0) * rr, sin(q0) * rr, 0.0), Vector3(cos(q1) * rr, sin(q1) * rr, 0.0), Color(C_J.r, C_J.g, C_J.b, 0.75 * (1.0 - u)))
	for i in 10:
		var q := TAU * i / 10.0 + t * 2.0
		var d := 1.0 + 3.0 * fposmod(i * 0.37 + t, 1.0)
		M.dpx(pt, fl, M.wm(T, Vector3(cos(q) * d, sin(q) * d, 0.3 * sin(i * 2.0 + t * TAU))), Color(C_J.r, C_J.g, C_J.b, 0.7))
	GA._puff(pt, T, Vector3.ZERO, 0.35, Color(C_J.r, C_J.g, C_J.b, 0.3))


const R0 := 0.5
const R1 := 2.6


## Ground wash under a low Harpy or Halo: particles stream outward from an R0 core to R0 + R1 and fade, phase t.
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
	var fl := M.pose(T.o, 0.0)
	if kind == "water":
		for k in 3:
			var u := fposmod(t + k / 3.0, 1.0)
			var rr := R0 + R1 * u
			for i in 32:
				var q0 := TAU * i / 32.0
				var q1 := TAU * (i + 1) / 32.0
				M.dline(pt, T, Vector3(cos(q0) * rr, sin(q0) * rr, 0.02), Vector3(cos(q1) * rr, sin(q1) * rr, 0.02), Color(0.85, 0.92, 1.0, 0.5 * (1.0 - u)))
	for i in 36:
		var q := TAU * i / 36.0 + 0.37 * sin(i * 1.9)
		var u := fposmod(t + float((i * 7) % 11) / 11.0, 1.0)
		var rr := R0 + R1 * u
		var p := Vector3(cos(q) * rr, sin(q) * rr, 0.06 + 0.35 * u * (1.0 - u))
		if kind == "leaves":
			var lc := Color8(78, 104, 46) if i % 3 == 0 else (Color8(120, 92, 48) if i % 3 == 1 else Color8(96, 84, 40))
			M.dpx(pt, fl, M.wm(T, p + Vector3(0, 0, 0.15 * sin(u * TAU + i))), lc)
			if i % 2 == 0:
				GA._puff(pt, T, p, 0.15 + 0.2 * u, Color(col.r, col.g, col.b, col.a * (1.0 - u)))
		else:
			GA._puff(pt, T, p, 0.16 + 0.32 * u, Color(col.r, col.g, col.b, col.a * (1.0 - u) * (0.6 + 0.4 * sin(i * 2.3) * sin(i * 2.3))))
			if kind == "water" and i % 4 == 0:
				M.dpx(pt, fl, M.wm(T, p + Vector3(0, 0, 0.25)), Color(1, 1, 1, 0.9 * (1.0 - u)))


# ------------------------------------------------------------------ merge
func _merge(tmp: String, out: String) -> void:
	var dir := ProjectSettings.globalize_path(out) if out.begins_with("res://") else out
	DirAccess.make_dir_recursive_absolute(dir)
	var all := G.sheets()
	var man := {"unit": "UA-05 Furies (Strix, Harpy, Halo)", "facings": ROWS, "row_yaw_deg": 45.0, "scale": "true scale (10 px per metre)",
		"note": "One sheet set per loadout variant (see variants). Row r faces yaw r * 45 deg (the G12 8-facing rows). The drone's centre is drawn alt m above the pivot (per-frame alt below); its ground shadow is the matching _shadow sheet, drawn at the pivot. Team patches: the _mask sheet marks team-colour pixels (as G12); the Harpy has none (as approved). Props, ring air and pulses are drawn turning inside each frame, so there is no separate spin layer.",
		"variants": {}, "sheets": {}, "sequences": {}, "fx": {}}
	for v: Array in G.VARIANTS:
		man.variants[v[0]] = {"drone": v[1], "label": v[3]}
	var bad: Array = []
	for nm: String in all:
		var frames: Array = all[nm]
		var u := Rect2i()
		var first := true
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
		u = u.merge(Rect2i(int(PIV.x) - 2, int(PIV.y) - 2, 4, 4))   # keep the ground point inside the cell (tail-sitters cast almost no shadow)
		u = u.grow(PAD).intersection(Rect2i(0, 0, W, H))
		if u.position.x <= 0 or u.position.y <= 0 or u.end.x >= W or u.end.y >= H:
			print("G13_FURIES_MERGE warn sheet=%s touches the canvas edge %s" % [nm, u])
		var fw := u.size.x
		var fh := u.size.y
		var piv := PIV - Vector2(u.position)
		for hk in [1, 2]:
			for sfx: String in ["", "_s", "_m"]:
				var sheet := Image.create(fw * hk * frames.size(), fh * hk * ROWS, false, Image.FORMAT_RGBA8)
				for c in frames.size():
					for r in ROWS:
						var p := tmp.path_join("%s__%s__r%02d__k%d%s.png" % [nm, frames[c][0], r, hk, sfx])
						var im := Image.load_from_file(p)
						if im == null:
							bad.append(p)
							continue
						sheet.blit_rect(im, Rect2i(u.position * hk, u.size * hk), Vector2i(c * fw * hk, r * fh * hk))
				var hd := "@2x" if hk == 2 else ""
				var fname := "%s%s%s.png" % [nm, "_shadow" if sfx == "_s" else "", hd]
				if sfx == "_m":   # G12 naming: <stem>_mask.png beside <stem>.png
					fname = "%s%s_mask.png" % [nm, hd]
				sheet.save_png(dir.path_join(fname))
		var alts := {}
		for f: Array in frames:
			alts[f[0]] = snappedf(float((f[1] as Dictionary).alt), 0.01)
		man.sheets[nm] = {"file": "%s.png" % nm, "mask": "%s_mask.png" % nm,
			"hd": {"k": 2, "file": "%s@2x.png" % nm, "mask": "%s@2x_mask.png" % nm},
			"shadow": "%s_shadow.png" % nm, "shadow_hd": "%s_shadow@2x.png" % nm,
			"fw": fw, "fh": fh, "pivot": [int(piv.x), int(piv.y)], "rows": ROWS,
			"frames": frames.map(func(f): return f[0]), "alt_m": alts}
		print("G13_FURIES_MERGE sheet=%s frames=%d cell=%dx%d pivot=%d,%d" % [nm, frames.size(), fw, fh, int(piv.x), int(piv.y)])
	for s: Array in G.seqs():
		man.sequences[s[0]] = {"sheet": s[1], "first": s[2], "n": s[3], "fps": s[4], "loop": s[5], "note": s[6]}
	for k: String in FX:
		var d: Array = FX[k]
		for hk in [1, 2]:
			var sheet := Image.create(int(d[1]) * hk * int(d[0]), int(d[2]) * hk, false, Image.FORMAT_RGBA8)
			for i in int(d[0]):
				var im := Image.load_from_file(tmp.path_join("fx__%s_%d__k%d.png" % [k, i, hk]))
				if im == null:
					bad.append("fx %s %d" % [k, i])
					continue
				sheet.blit_rect(im, Rect2i(0, 0, im.get_width(), im.get_height()), Vector2i(i * int(d[1]) * hk, 0))
			sheet.save_png(dir.path_join("furies_fx_%s%s.png" % [k, "@2x" if hk == 2 else ""]))
		man.fx[k] = {"file": "furies_fx_%s.png" % k, "hd": "furies_fx_%s@2x.png" % k, "fw": d[1], "fh": d[2], "n": d[0],
			"pivot": [int((d[3] as Vector2).x), int((d[3] as Vector2).y)], "fps": d[4], "note": d[5]}
	for hk in [1, 2]:
		var sheet := Image.create(WASH_W * hk * 8, WASH_H * hk * TERRAIN.size(), false, Image.FORMAT_RGBA8)
		for ti in TERRAIN.size():
			for i in 8:
				var im := Image.load_from_file(tmp.path_join("fx__wash_%s_%d__k%d.png" % [TERRAIN[ti], i, hk]))
				if im == null:
					bad.append("wash %s %d" % [TERRAIN[ti], i])
					continue
				sheet.blit_rect(im, Rect2i(0, 0, im.get_width(), im.get_height()), Vector2i(i * WASH_W * hk, ti * WASH_H * hk))
		sheet.save_png(dir.path_join("furies_fx_wash%s.png" % ("@2x" if hk == 2 else "")))
	man.fx["wash"] = {"file": "furies_fx_wash.png", "hd": "furies_fx_wash@2x.png", "fw": WASH_W, "fh": WASH_H, "n": 8,
		"rows": TERRAIN, "pivot": [int(WASH_PIV.x), int(WASH_PIV.y)], "fps": 10,
		"note": "ground ring under a low Harpy or Halo: drawn at the drone's ground point, alpha fading to 0 by 5 m of height; row by terrain"}
	var fa := FileAccess.open(dir.path_join("furies_manifest.json"), FileAccess.WRITE)
	fa.store_string(JSON.stringify(man, "  ", false))
	fa.close()
	print("G13_FURIES_MERGE done missing=%d" % bad.size())
