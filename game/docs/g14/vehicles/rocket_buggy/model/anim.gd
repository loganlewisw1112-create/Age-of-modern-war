extends SceneTree
## Buggy clips. args: --clip=drive|fire|drivefire|drivehit|wreck|death|reload|turn|impact|salvo|idle|emp|repair|driveside --row=0-7 --k=<zoom, 2 = hi-def game size> --ss=<oversample> --out=<dir> [--from= --to= --step=]
## Each frame: c_NNN.png (vehicle), b_NNN.png (effects behind it, ground marks), f_NNN.png (effects in front). The
## effect canvases are wider than the vehicle's; every canvas has its pivot at the point written to meta.json.
const P = preload("res://tools/art/pix.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const C = preload("res://tools/art/g7_cn_lib.gd")
const CM = preload("res://tools/art/g12_catalog_models.gd")
const H = preload("res://tools/art/g6_lib.gd")
const V7 = preload("res://tools/art/g7_cn_vehicles.gd")
const SIZE := 0.42
const WR := 0.78
const LOOP := TAU * WR      # drive loop = one full wheel turn, in model metres
const DN := 36              # drive frames (50 a second)
const FN := 92              # fire frames (25 a second)
const LEN := {"drive": 36, "drivehit": 36, "fire": 92, "wreck": 36, "death": 80, "reload": 160, "turn": 288, "impact": 60, "salvo": 100, "drivefire": 144, "idle": 120, "emp": 110, "repair": 200, "driveside": 216}
const VIEWS := {"fire": [230, 210, 0.70], "drivefire": [250, 214, 0.69], "driveside": [270, 226, 0.66], "death": [250, 250, 0.68], "wreck": [190, 210, 0.74], "reload": [262, 170, 0.60], "repair": [262, 190, 0.63], "turn": [520, 330, 0.53], "impact": [180, 180, 0.78], "salvo": [380, 270, 0.66]}
const T0 := 12              # first rocket
const GAP := 2              # frames between rockets
# drivefire: four wheel turns at the drive clip's 50 frames a second, same rocket timing as the standing salvo
const DF_T0 := 16
const DF_GAP := 4
const DS_T0 := 50            # driveside: the launcher swings out to the right first
const DS_YAW := 1.40
const DF_V := LOOP / (DN * 0.02)      # ground speed, model metres a second

var mod
var k := 0.84
var yaw := 0.0

func _init() -> void:
	var o := {}
	for s in OS.get_cmdline_user_args():
		var p := String(s).trim_prefix("--").split("=", true, 1)
		if p.size() == 2:
			o[p[0]] = p[1]
	var dir := (get_script() as Script).resource_path.get_base_dir()
	mod = load(dir + "/buggy_model.gd")
	var rnd = load(dir + "/render.gd")
	var clip := String(o.get("clip", "drive"))
	var ss := int(o.get("ss", "4"))
	k = float(o.get("k", "2")) * SIZE
	yaw = V7.row_yaw(int(o.get("row", "0")))
	var out := String(o.out)
	DirAccess.make_dir_recursive_absolute(out)
	var sim := fire_sim() if clip == "fire" else (fire_sim(LEN.drivefire, 0.02, DF_T0, DF_GAP, 2) if clip == "drivefire" else (emp_sim() if clip == "emp" else (fire_sim(LEN.driveside, 0.02, DS_T0, DF_GAP, 2) if clip == "driveside" else [])))
	var n: int = LEN[clip]
	puffy = clip not in ["drive", "fire", "drivefire", "driveside"]
	var vw: Array = VIEWS.get(clip, [170, 150, 0.62])
	var w := int((190 if clip in ["reload", "death", "wreck", "repair"] else 122) * k) + 24
	var h := int((170 if clip in ["reload", "death", "wreck", "repair"] else 118) * k) + 24
	var pv := Vector2(int(w * 0.5), int(h * 0.68))
	var fw := int(vw[0] * k)
	var fh := int(vw[1] * k)
	var fp := Vector2(int(fw * 0.5), int(fh * vw[2]))
	var pos: Array = []
	if clip == "turn":
		for i in n:
			var tq := turn_at(i)
			var sp := M.scr_w(Vector2.ZERO, tq[0] * k)
			pos.append([roundi(sp.x), roundi(sp.y)])
	var step := int(o.get("step", "1"))
	for i in range(int(o.get("from", "0")), mini(n, int(o.get("to", str(n)))), step):
		var a: Dictionary = pose_of(clip, i, sim)
		if clip == "turn":
			yaw = turn_at(i)[1]
		a["hk"] = k * ss
		a["px"] = k
		var id := "%03d.png" % i
		if clip == "wreck" and i > 0:   # the wreck itself does not move, only its fire
			DirAccess.copy_absolute(out + "/c_000.png", out + "/c_" + id)
		elif not o.has("fx") and clip != "impact" and clip != "salvo":   # --fx=1 redraws only the effect layers
			car(a, w, h, pv, ss, rnd).save_png(out + "/c_" + id)
		var back := Image.create(fw, fh, false, Image.FORMAT_RGBA8)
		var front := Image.create(fw, fh, false, Image.FORMAT_RGBA8)
		match clip:
			"drive": drive_fx(back, front, fp, i, a)
			"drivehit": drive_fx(back, front, fp, i, a, true)
			"fire": paint(back, front, fp, fire_list(i, sim))
			"drivefire": drive_fx(back, front, fp, i % DN, a, false, fire_list(i, sim, 0.02, DF_T0, DF_GAP, DF_V, LEN.drivefire))
			"driveside": drive_fx(back, front, fp, i % DN, a, false, fire_list(i, sim, 0.02, DS_T0, DF_GAP, DF_V, LEN.driveside, clip))
			"wreck": paint(back, front, fp, fires(i, 1.0), -2.5)
			"death": death_fx(back, front, fp, i)
			"turn": turn_fx(back, front, fp, i)
			"impact": paint(back, front, fp, impact(i * 0.04 - 0.24, Vector3.ZERO, 1.0, 3, Vector3(0.72, 0.30, -0.62).normalized()))
			"salvo": salvo_fx(back, front, fp, i)
			"idle": paint(back, front, fp, exhaust(i, n))
			"emp": emp_fx(back, front, fp, i, a)
			"repair": repair_fx(back, front, fp, i, a)
		back.save_png(out + "/b_" + id)
		front.save_png(out + "/f_" + id)
	var fwd := M.scr_w(Vector2.ZERO, Vector3(cos(yaw), sin(yaw), 0.0) * k)
	var meta := {"pv": [pv.x, pv.y], "fp": [fp.x, fp.y], "n": n, "fwd": [fwd.x, fwd.y], "loop": LOOP, "k": k, "pos": pos}
	FileAccess.open(out + "/meta.json", FileAccess.WRITE).store_string(JSON.stringify(meta))
	print("DONE %s row=%s" % [clip, o.get("row", "0")])
	quit(0)

func car(a: Dictionary, w: int, h: int, pv: Vector2, ss: int, rnd) -> Image:
	var cv = P.Canvas.new(w * ss, h * ss)
	var S: Array = []
	var f := func(S2, T2): mod.buggy(S2, T2, a)
	CM._place(f, S, M.pose(pv * ss, yaw), k * ss, Vector3.ZERO)
	for p in S:
		for fc in p.f:
			var z: float = fc.c.z / ss
			if fc.c.z > 0.05 and fc.c.z < 0.95 and z / k >= 0.95:
				fc.dt += 1
	M.shadow(cv, S, pv * ss)
	M.render_z(cv, S, pv * ss, 12)
	if ss > 1:
		cv = rnd._down(cv, ss)
	C.selout(cv)
	return H.tint(cv.img, cv.mask, L.TEAM)

# ---------------------------------------------------------------- drive
## Ground height under a wheel, periodic over one loop so the clip repeats without a jump.
static func ground(x: float, side: float) -> float:
	var q := TAU * x / LOOP
	return 0.115 * sin(q + side * 0.9) + 0.075 * sin(2.0 * q + 1.1 - side * 0.7) + 0.035 * sin(5.0 * q + side * 1.9)

static func drive_pose(i: int) -> Dictionary:
	return drive_pose_raw(LOOP * i / DN, TAU * i / DN)

static func drive_pose_raw(D: float, q: float) -> Dictionary:
	var wz := [ground(D + 1.72, -1), ground(D + 1.72, 1), ground(D - 2.0, -1), ground(D - 2.0, 1)]
	# the body follows the wheels late and smoothed: average the ground it crossed over the last stretch
	var g := func(x: float, side: float) -> float:
		var t := 0.0
		for j in 6:
			t += ground(D + x - 0.12 - j * 0.13, side)
		return t / 6.0
	var fl: float = g.call(1.72, -1)
	var fr: float = g.call(1.72, 1)
	var rl: float = g.call(-2.0, -1)
	var rr: float = g.call(-2.0, 1)
	return {"D": D, "wz": wz, "heave": (fl + fr + rl + rr) * 0.25 + 0.05 * sin(2.0 * q), "pitch": (fl + fr - rl - rr) * 0.5 / 3.72 * 0.95 + 0.006,
		"roll": (fr + fl * -1.0 + rr - rl) * 0.5 / 3.0 * 0.8, "whip": Vector2(0.45 + 0.22 * sin(2.0 * q + 0.6), 0.16 * sin(3.0 * q)),
		"kick": [0.008 * sin(5.0 * q), 0.008 * sin(5.0 * q + 1.0)], "elev": 0.6 + 0.006 * sin(4.0 * q)}

func w3(x: float, y: float, z: float) -> Vector3:
	return Vector3(x * cos(yaw) - y * sin(yaw), x * sin(yaw) + y * cos(yaw), z)

func drive_fx(back: Image, front: Image, fp: Vector2, i: int, _a: Dictionary, hit := false, extra: Array = []) -> void:
	var D := LOOP * i / DN
	var lug := LOOP / 15.0
	for s: float in [-1.0, 1.0]:   # tyre prints left on the ground
		for j in 27:
			var x := -2.0 - fposmod(D, lug) - j * lug
			var al := 0.42 * clampf(1.0 - j / 27.0, 0.0, 1.0)
			for e in [-0.2, 0.0, 0.2]:
				var c := M.scr_w(fp, w3(x + absf(e) * 0.8, s * 1.5 + e, 0) * k)
				blot(back, c, maxf(0.7, 0.10 * k * 9.0), Color(0.23, 0.25, 0.19, al), false)
	var list: Array = []
	var r := RandomNumberGenerator.new()
	for wh in 4:
		var s := -1.0 if wh % 2 == 0 else 1.0
		var rear := wh >= 2
		var ne := 12 if rear else 6
		for e in ne:
			for back_loops in 2:   # dust lives two loops, thin at the end
				r.seed = wh * 100 + e
				var age := fposmod(float(i) / DN - float(e) / ne, 1.0) + back_loops
				var life := age / (1.7 if rear else 0.9)
				if life >= 1.0:
					continue
				var x := (-2.35 if rear else 1.3) - LOOP * age * r.randf_range(0.42, 0.62)
				var y := s * 1.5 + r.randf_range(-0.3, 0.3) + s * age * r.randf_range(0.1, 0.55)
				var z := 0.15 + (1.0 - exp(-2.2 * age)) * r.randf_range(0.4, 1.25)
				var rad := (0.20 + 0.75 * sqrt(age)) * r.randf_range(0.75, 1.15) * (1.0 if rear else 0.6)
				list.append([w3(x, y, z), rad, Color(0.62, 0.58, 0.47).lightened(r.randf_range(0.0, 0.12)), 0.55 * pow(1.0 - life, 1.3) * minf(1.0, age * 9.0)])
		if rear:   # clods flung off the tread
			for e in 9:
				r.seed = wh * 200 + e
				var age := fposmod(float(i) / DN - float(e) / 9.0, 1.0)
				var tt := age * 0.72
				var z := 0.3 + r.randf_range(2.0, 3.4) * tt - 6.0 * tt * tt
				if z > 0.0:
					list.append([w3(-2.4 - LOOP * age * r.randf_range(0.5, 0.95), s * 1.5 + r.randf_range(-0.3, 0.3), z), 0.06, Color(0.25, 0.22, 0.17), 1.0])
	if hit:   # black smoke torn back from the engine deck, a lick of flame, sparks off the flat tyre
		for e in 14:
			for b in 3:
				r.seed = 3000 + e
				var age := fposmod(float(i) / DN - e / 14.0, 1.0) + b
				var life := age / 2.6
				if life >= 1.0:
					continue
				var p := w3(-2.1 - LOOP * age * r.randf_range(0.34, 0.46), r.randf_range(-0.2, 0.2) + r.randf_range(-0.3, 0.3) * age, 2.95 + 1.5 * age + r.randf_range(-0.1, 0.3))
				list.append([p, 0.22 + 0.72 * sqrt(age) * r.randf_range(0.8, 1.15), Color(0.17, 0.16, 0.155).lerp(Color(0.42, 0.41, 0.39), life), 0.72 * pow(1.0 - life, 1.1)])
		for e in 6:
			r.seed = 3100 + e
			var age := fposmod(2.0 * i / DN - e / 6.0, 1.0)
			list.append([w3(-2.1 - 0.9 * age, r.randf_range(-0.22, 0.22), 2.85 + 0.55 * age), 0.24 * (1.0 - age) + 0.05, Color(1.0, 0.85, 0.42).lerp(Color(0.92, 0.36, 0.10), age), 0.95])
	list.append_array(extra)
	paint(back, front, fp, list)

# ---------------------------------------------------------------- fire
## Springs driven by each launch: the body rocks back on its suspension, the pods jump in their cradle, the aerial whips.
func fire_sim(n := FN, fdt := 0.04, t0 := T0, gap := GAP, laps := 1) -> Array:
	var out: Array = []
	var pt := 0.0; var pv := 0.0; var ro := 0.0; var rv := 0.0; var he := 0.0; var hv := 0.0
	var el := 0.60; var ev := 0.0; var ki := [0.0, 0.0]; var kv := [0.0, 0.0]; var wx := 0.0; var wv := 0.0
	var fired := [0, 0]
	var sub := 8
	var dt := fdt / sub
	for ii in n * laps:   # a looping clip runs a lap first, so the springs carry over the seam
		var i: int = ii % n
		if i == 0:
			fired = [0, 0]
		var shot := i - t0
		if shot >= 0 and shot % gap == 0 and shot / gap < 20:
			var sd := (shot / gap) % 2
			fired[sd] += 1
			pv += 0.24
			hv -= 0.42
			rv += (0.13 if sd == 1 else -0.13)
			kv[sd] += 3.6
			ev += 0.18
		# aim: lift to 0.74 before the salvo, back down afterwards
		var goal := 0.60
		if i >= 2 and i < t0 + 20 * gap + 8:
			goal = 0.74
		for j in sub:
			ev += (-210.0 * (el - goal) - 19.0 * ev) * dt; el += ev * dt
			pv += (-150.0 * pt - 7.5 * pv) * dt; pt += pv * dt
			hv += (-190.0 * he - 8.0 * hv) * dt; he += hv * dt
			rv += (-170.0 * ro - 8.0 * rv) * dt; ro += rv * dt
			wv += (-70.0 * wx - 2.6 * wv + pv * 26.0) * dt; wx += wv * dt
			for q in 2:
				kv[q] += (-420.0 * ki[q] - 26.0 * kv[q]) * dt; ki[q] += kv[q] * dt
		out.append({"pitch": pt, "roll": ro, "heave": he, "elev": el, "kick": [ki[0], ki[1]], "fired": [fired[0], fired[1]],
			"whip": Vector2(wx, wx * 0.25), "wz": [0.0, 0.0, 0.0, 0.0]})
	return out.slice(n * (laps - 1))

## How far smoke let go t seconds ago has dropped behind: it keeps the buggy's speed for a moment, then stands still.
func behind(speed: float, t: float) -> Vector3:
	return w3(-speed * (t - (1.0 - exp(-7.0 * t)) / 7.0), 0.0, 0.0)

## Everything the salvo puts in the air. speed > 0: the buggy is moving, so rockets keep its speed while smoke and
## dust lose it and are left behind; lap > 0: the clip loops and old smoke carries over the seam.
func fire_list(i: int, sim: Array, fdt := 0.04, t0 := T0, gap := GAP, speed := 0.0, lap := 0, clip := "drivefire") -> Array:
	var list: Array = []
	var r := RandomNumberGenerator.new()
	var W := M.pose(Vector2.ZERO, yaw)
	var wind := Vector3(-0.35, 0.95, 0.0)
	for n in 20:
		var born := t0 + n * gap
		var age := (i - born) * fdt
		if age < 0.0 and lap > 0:
			age += lap * fdt
		if age < 0.0:
			continue
		r.seed = 900 + n
		var tb: Array = mod.tube(W, pose_of(clip, born, sim) if speed > 0.0 else sim[born], -1.0 if n % 2 == 0 else 1.0, n / 2)
		var mz: Vector3 = tb[0]
		var br: Vector3 = tb[1]
		var d: Vector3 = tb[2]
		var fd := (d + Vector3(r.randf_range(-0.02, 0.02), r.randf_range(-0.02, 0.02), 0)).normalized()
		# the rocket: leaves fast and keeps accelerating
		var tr := age + 0.012
		var go := 26.0 * tr + 0.5 * 170.0 * tr * tr
		if go < 34.0:
			var hd := mz + fd * (go + 0.5)
			list.append(["rocket", hd, fd, 1.25, go + 0.5])
		# burnt motor smoke strung along the path
		for j in 27:
			var at := 0.5 + j * 0.6 + r.randf_range(-0.12, 0.12)
			if at > go - 1.0:
				break
			var a2 := age - (sqrt(26.0 * 26.0 + 2.0 * 170.0 * at) - 26.0) / 170.0
			var life := a2 / (1.15 - j * 0.017)
			if a2 < 0.0 or life >= 1.0:
				continue
			var p := mz + fd * at + wind * a2 * (0.8 + 0.5 * r.randf()) + Vector3(0, 0, 0.35 * a2) + behind(speed, a2)
			list.append([p, 0.16 + 0.62 * sqrt(a2) * r.randf_range(0.8, 1.2), Color(0.80, 0.79, 0.76).darkened(0.18 * life), 0.42 * pow(1.0 - life, 1.4)])
		# muzzle flash and puff
		if age < 0.05:
			list.append(["glow", mz + d * 0.3, 0.55, d * 1.1, n])
			list.append(["glow", br - d * 0.3, 0.62, d * -1.9, n + 40])
		elif age < 0.09:
			list.append(["glow", br - d * 0.8, 0.40, d * -1.3, n + 80])
		# backblast: jet out of the breech, hits the ground behind and rolls outward as dust
		for j in 5:
			var v := r.randf_range(5.0, 11.0)
			var sp := Vector3(r.randf_range(-0.9, 0.9), r.randf_range(-0.9, 0.9), r.randf_range(-0.3, 0.5))
			var life := age / r.randf_range(0.75, 1.45)
			if life >= 1.0:
				continue
			var run := v * (1.0 - exp(-4.2 * age)) / 4.2
			var p := br - d * (0.3 + run * 1.5) + sp * age * 1.4 + wind * age * 0.9 + behind(speed, age)
			if p.z < 0.35:   # rolls along the ground instead of sinking into it
				var over := 0.35 - p.z
				p += Vector3(-d.x, -d.y, 0).normalized() * over * 0.6
				p.z = 0.35
			p.z += 0.5 * age * age
			var hot := clampf(1.0 - age / 0.12, 0.0, 1.0)
			var c := Color(0.74, 0.71, 0.64).darkened(0.1 * life).lerp(Color(1.0, 0.72, 0.36), hot * 0.7)
			list.append([p, 0.24 + 0.85 * sqrt(age) * r.randf_range(0.8, 1.15), c, 0.62 * pow(1.0 - life, 1.4)])
	return list

# ---------------------------------------------------------------- effect painting (hard-edged discs, two tones)
## list: [world pos, radius, colour, alpha] | ["glow", pos, radius] | ["rocket", nose pos, direction, length]
func paint(back: Image, front: Image, fp: Vector2, list: Array, ref := 0.0) -> void:
	for e: Array in list:
		if e[0] is String and e[0] == "mark":
			mark(back, M.scr_w(fp, e[1] * k), float(e[2]) * k * 8.0, e[3], int(e[4]))
	list = list.filter(func(e): return not (e[0] is String and e[0] == "mark"))
	list.sort_custom(func(a, b): return _dep(a) < _dep(b))
	for e: Array in list:
		var img := front if _dep(e) - ref > 1.2 else back
		if e[0] is String and e[0] == "glow":
			flash(img, M.scr_w(fp, e[1] * k), M.scr_w(fp, (e[1] + e[3]) * k), float(e[2]) * k * 9.0, int(e[4]))
		elif e[0] is String:
			var tail: Vector3 = e[1] - e[2] * float(e[3])
			for j in 6:   # flame
				var q := j / 5.0
				if float(e[4]) - float(e[3]) - 0.15 - 1.5 * q < 0.0:   # still inside the tube
					continue
				blot(img, M.scr_w(fp, (tail - e[2] * (0.15 + 1.5 * q)) * k), maxf(0.6, (0.20 - 0.13 * q) * k * 9.0), Color(1.0, 0.95, 0.75).lerp(Color(0.95, 0.45, 0.12), q), false)
			var n := maxi(4, int(float(e[3]) * k * 10.0))
			for j in n:
				var q := float(j) / (n - 1)
				if float(e[4]) - float(e[3]) * (1.0 - q) < 0.0:
					continue
				blot(img, M.scr_w(fp, tail.lerp(e[1], q) * k), maxf(0.6, 0.062 * k * 9.0), Color8(60, 62, 64) if q < 0.7 else Color8(196, 190, 172), false)
		else:
			blot(img, M.scr_w(fp, e[0] * k), float(e[1]) * k * 9.0, Color(e[2].r, e[2].g, e[2].b, e[3]), true)

func _dep(e: Array) -> float:
	var p: Vector3 = e[1] if e[0] is String else e[0]
	return p.dot(M.VIEW) - 1.0

var puffy := false
func blot(img: Image, c: Vector2, r: float, col: Color, shade: bool) -> void:
	if col.a < 0.03:
		return
	var x0 := maxi(0, int(floor(c.x - r)))
	var x1 := mini(img.get_width() - 1, int(ceil(c.x + r)))
	var y0 := maxi(0, int(floor(c.y - r)))
	var y1 := mini(img.get_height() - 1, int(ceil(c.y + r)))
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var v := Vector2(x + 0.5 - c.x, y + 0.5 - c.y) / maxf(r, 0.5)
			var l := v.length_squared()
			if shade and r > 2.0:   # lumpy smoke edge
				var an := v.angle()
				l *= 1.12 + 0.20 * sin(an * 3.0 + r * 1.7) + 0.13 * sin(an * 5.0 + r * 3.1)
			if l > 1.0:
				continue
			var q := col
			if shade:
				var cut := v.x * 0.5 + v.y * 0.85
				if puffy:   # rounded light and shadow, not straight cuts
					var dl := (v - Vector2(-0.28, -0.42)).length()
					cut = 1.0 if dl > 1.02 else (-1.0 if dl < 0.42 else 0.0)
				if cut > 0.32:
					q = Color(col.r * 0.80, col.g * 0.80, col.b * 0.80, col.a)
				elif cut < -0.45:
					q = Color(minf(1, col.r * 1.10), minf(1, col.g * 1.10), minf(1, col.b * 1.10), col.a)
				if l > 0.72:
					q.a *= 0.55
			img.set_pixel(x, y, img.get_pixel(x, y).blend(q))

## Ragged flame tongue from c toward tip: three nested heats, spikes differ per shot (seed).
func flash(img: Image, c: Vector2, tip: Vector2, r: float, sd: int) -> void:
	var ax := tip - c
	var ln := maxf(ax.length(), r)
	ax = ax.normalized() if ax.length() > 0.01 else Vector2(1, 0)
	var sz := int(ln + r) + 2
	for q: Array in [[1.0, Color(0.93, 0.42, 0.12)], [0.70, Color(1.0, 0.73, 0.28)], [0.40, Color(1.0, 0.97, 0.84)]]:
		for y in range(-sz, sz + 1):
			for x in range(-sz, sz + 1):
				var p := Vector2(floor(c.x) + x, floor(c.y) + y)
				if p.x < 0 or p.y < 0 or p.x >= img.get_width() or p.y >= img.get_height():
					continue
				var v := p + Vector2(0.5, 0.5) - c
				var al := v.dot(ax)
				var ac := v.dot(Vector2(-ax.y, ax.x))
				var u := al / (ln if al > 0.0 else r * 0.7)
				var w := ac / r
				var an := atan2(w, u)
				var lim: float = q[0] * (0.78 + 0.16 * sin(an * 7.0 + sd * 2.3) + 0.10 * sin(an * 11.0 + sd))
				# narrows to a point along the jet
				if Vector2(u, w * (1.0 + 1.5 * maxf(0.0, u))).length() < lim:
					img.set_pixelv(p, q[1])

# ---------------------------------------------------------------- poses of the other clips
func pose_of(clip: String, i: int, sim: Array) -> Dictionary:
	match clip:
		"drive": return drive_pose(i)
		"fire": return sim[i]
		"drivefire":
			var a := drive_pose(i % DN)
			var b: Dictionary = sim[i]
			for q in ["pitch", "roll", "heave", "whip"]:
				a[q] += b[q]
			a["elev"] = float(b.elev) + float(a.elev) - 0.6
			a["kick"] = [float(a.kick[0]) + float(b.kick[0]), float(a.kick[1]) + float(b.kick[1])]
			a["fired"] = b.fired
			return a
		"driveside":
			var a := drive_pose(i % DN)
			var b: Dictionary = sim[i]
			var ty: float = key([[6, 0.0], [44, DS_YAW], [138, DS_YAW], [180, 0.0]], i)
			a["tyaw"] = ty
			a["pitch"] += float(b.pitch) * cos(ty) - float(b.roll) * sin(ty)
			a["roll"] += float(b.roll) * cos(ty) + float(b.pitch) * sin(ty)   # the kick now lifts the side it fires from
			a["heave"] += b.heave
			a["whip"] += Vector2(b.whip.x * cos(ty), -b.whip.x * sin(ty))
			a["elev"] = float(b.elev) + float(a.elev) - 0.6
			a["kick"] = [float(a.kick[0]) + float(b.kick[0]), float(a.kick[1]) + float(b.kick[1])]
			a["fired"] = b.fired
			return a
		"drivehit": return hit_pose(i)
		"wreck": return wreck_pose(1.0)
		"death": return death_pose(i)
		"reload": return reload_pose(i)
		"idle": return idle_pose(i)
		"emp": return sim[i]
		"repair": return repair_pose(i)
		"turn":
			var a := drive_pose(0)
			var D := LOOP * 20.0 * i / 288.0
			a = drive_pose_at(D)
			var tn := turn_at(i)
			a["steer"] = 0.40 * float(tn[2])
			a["roll"] = float(a.roll) - 0.075 * float(tn[3])   # leans out of the bend
			a["whip"] = Vector2(0.3, -0.45 * float(tn[3])) + Vector2(0.08 * sin(D), 0.06 * sin(D * 1.3))
			return a
	return {}

static func drive_pose_at(D: float) -> Dictionary:
	return drive_pose_raw(D, TAU * D / LOOP)

## Damaged: sagging on the right front with a flat tyre, a limp in the roll, right pod knocked out of line.
static func hit_pose(i: int) -> Dictionary:
	var a := drive_pose(i)
	var q := TAU * i / DN
	a["dmg"] = 1.0
	a["pitch"] = float(a.pitch) - 0.035 + 0.016 * sin(q * 2.0)
	a["roll"] = float(a.roll) + 0.055 + 0.022 * sin(q * 2.0 + 0.8)
	a["heave"] = float(a.heave) - 0.09
	(a.wz as Array)[1] = float(a.wz[1]) - 0.13 - 0.03 * sin(q * 2.0)
	for j in 4:
		a.wz[j] = maxf(float(a.wz[j]), -0.17)
	a["elev"] = 0.50 + 0.012 * sin(4.0 * q)
	a["kick"] = [0.0, 0.10]
	a["fired"] = [4, 6]
	return a

const POD_REST := Vector3(-1.4, 5.0, 0.44)
const WHEEL_REST := Vector3(-0.4, -5.6, 0.40)

static func wreck_pose(u: float) -> Dictionary:
	return {"dmg": 1.0, "burn": u, "heave": -0.42 * u, "pitch": 0.085 * u, "roll": -0.115 * u, "tyaw": 0.55 * u, "elev": lerpf(0.6, -0.10, u), "splay": 0.34 * u,
		"off": [false, true], "loose": [[POD_REST, 0.65, 0.0, 0.0, 1.0, 10]], "fired": [10, 10], "wheel_off": [WHEEL_REST, 0.5, -PI * 0.5], "whip": Vector2(0.8, 0.3)}

const BOOM := 6      # frame the vehicle blows up
static func death_pose(i: int) -> Dictionary:
	if i < BOOM:
		return {"dmg": 1.0, "elev": 0.5, "roll": 0.055, "pitch": -0.035, "heave": -0.09, "wz": [0.0, -0.13, 0.0, 0.0], "fired": [4, 6], "kick": [0.0, 0.1]}
	var t := (i - BOOM + 0.5) * 0.04
	var u := smoothstep(0.0, 0.46, t)
	var a := wreck_pose(u)
	a["burn"] = clampf(t / 0.16, 0.0, 1.0)
	# thrown up by the blast, falls, thumps down and settles
	var hop := maxf(0.0, 5.2 * t - 11.5 * t * t)
	var after := maxf(0.0, t - 0.45)
	var thump := -0.10 * exp(-after * 9.0) * cos(after * 26.0) if after > 0.0 else 0.0
	a["heave"] = float(a.heave) + hop + thump
	a["roll"] = float(a.roll) - 0.20 * hop + thump * 0.25
	a["pitch"] = float(a.pitch) + 0.14 * hop
	var wz := hop * 0.8
	a["wz"] = [wz, wz * 0.7, wz, wz]
	var v := clampf(t / 1.15, 0.0, 1.0)   # pod: high tumbling arc, one low bounce
	var p0 := Vector3(-0.45, 0.78, 3.76)
	var at := p0.lerp(POD_REST, v) + Vector3(0, 0, 4.0 * 5.2 * v * (1.0 - v))
	var tb := clampf((t - 1.15) / 0.28, 0.0, 1.0)
	at.z += 4.0 * 0.5 * tb * (1.0 - tb)
	a["loose"] = [[at, 0.65 * v, 0.6 * (1.0 - v) + TAU * 2.0 * v, 0.5 * sin(PI * v), 1.0, 10]]
	var w := clampf(t / 1.5, 0.0, 1.0)    # wheel: bounces away upright, then topples flat
	var wq := Vector3(-2.0, -1.5, 0.78).lerp(WHEEL_REST, 1.0 - pow(1.0 - w, 1.7))
	var tip := smoothstep(0.62, 1.0, w)
	wq.z = lerpf(0.78, 0.40, tip) + absf(sin(PI * 2.4 * w)) * 1.9 * pow(1.0 - w, 1.6)
	a["wheel_off"] = [wq, 0.5 * w, -PI * 0.5 * tip]
	a["D"] = -6.0 * (1.0 - pow(1.0 - w, 2.0)) * 0.0
	return a

## Value of a keyed track [[frame, value], ...] with eased segments.
static func key(tr: Array, i: float):
	if i <= float(tr[0][0]):
		return tr[0][1]
	for j in tr.size() - 1:
		if i < float(tr[j + 1][0]):
			return lerp(tr[j][1], tr[j + 1][1], smoothstep(0.0, 1.0, (i - float(tr[j][0])) / (float(tr[j + 1][0]) - float(tr[j][0]))))
	return tr[-1][1]

## Reload: pods level, each loader pulls the empty pod off its side hub, sets it down, fits the full one from the ground.
const R_MAN := [[0, Vector2(-0.45, 6.6)], [18, Vector2(-0.45, 2.25)], [28, Vector2(-0.45, 2.25)], [44, Vector2(-0.45, 3.3)], [62, Vector2(-0.45, 5.4)], [84, Vector2(-0.45, 5.6)], [98, Vector2(2.35, 5.6)], [110, Vector2(2.35, 5.6)], [130, Vector2(-0.45, 2.7)], [136, Vector2(-0.45, 2.25)], [142, Vector2(-0.45, 2.25)], [158, Vector2(-0.45, 4.4)]]
const R_OLD := [[28, Vector3(-0.45, 0.78, 3.76)], [44, Vector3(-0.45, 1.9, 3.55)], [62, Vector3(-0.45, 4.0, 2.7)], [76, Vector3(-0.45, 4.2, 0.45)]]
const R_NEW := [[102, Vector3(2.35, 4.2, 0.45)], [114, Vector3(2.2, 4.2, 2.6)], [130, Vector3(-0.45, 1.25, 3.76)], [136, Vector3(-0.45, 0.78, 3.76)]]
static func reload_pose(i: int) -> Dictionary:
	var a := {"elev": key([[2, 0.6], [16, 0.0], [142, 0.0], [156, 0.6]], i), "fired": [10, 10], "off": [false, false], "loose": [], "men": []}
	var give := 0.0
	for sd in 2:
		var s := -1.0 if sd == 0 else 1.0
		var t := float(i) - (0.0 if sd == 1 else 2.0)
		var fl := func(v: Vector3) -> Vector3: return Vector3(v.x, v.y * s, v.z)
		if t > 28.0 and t < 136.0:
			a.off[sd] = true
		if t >= 136.0:
			a.fired[sd] = 0
		if t > 28.0:
			a.loose.append([fl.call(key(R_OLD, t)), 0.0, 0.0, 0.0, s, 10])
		if t < 136.0:
			a.loose.append([fl.call(key(R_NEW, t)), 0.0, 0.0, 0.0, s, 0])
		var m: Vector2 = key(R_MAN, t)
		var step := 0.0
		for j in int(t):
			step += (key(R_MAN, j + 1.0) as Vector2).distance_to(key(R_MAN, float(j))) / (0.60 / 0.42)
		var mv: Vector2 = (key(R_MAN, t + 0.5) as Vector2) - (key(R_MAN, t - 0.5) as Vector2)
		var man := {"id": sd, "p": Vector3(m.x, m.y * s, 0), "yaw": -PI * 0.5 * s, "step": step, "amp": clampf(mv.length() / 0.12, 0.0, 1.0),
			"dir": Vector3(mv.x, mv.y * s, 0).normalized() if mv.length() > 0.001 else Vector3(0, -s, 0)}
		# which pod the hands are on: reach out before, let go after
		var g = null
		var hold := 0.0
		if t > 16.0 and t < 84.0:
			g = key(R_OLD, t)
			hold = clampf((t - 16.0) / 7.0, 0.0, 1.0) * clampf((84.0 - t) / 7.0, 0.0, 1.0)
		elif t > 95.0 and t < 148.0:
			g = key(R_NEW, t)
			hold = clampf((t - 95.0) / 7.0, 0.0, 1.0) * clampf((148.0 - t) / 7.0, 0.0, 1.0)
		if g != null:
			hold = smoothstep(0.0, 1.0, hold)
			var low := clampf((2.5 - g.z) / 2.0, 0.0, 1.0)
			man["crouch"] = low * hold
			var hands: Array = []
			for h: float in [-1.0, 1.0]:
				# the loader faces the vehicle, so left and right along x swap with the side
				var hx: float = g.x + h * s * 0.52
				var on := Vector3(hx, (g.y + 0.38) * s, g.z - 0.12)
				var rest := Vector3(m.x + h * s * 0.52, (m.y - 0.3) * s, 2.1 - 0.9 * low * hold)
				hands.append(rest.lerp(on, hold))
			man["hands"] = hands
		a.men.append(man)
		give += s * (0.02 * exp(-maxf(0.0, t - 136.0) * 0.25) * sin((t - 136.0) * 0.9) if t > 136.0 else 0.0)
		give += s * (0.022 * exp(-maxf(0.0, t - 30.0) * 0.2) * sin((t - 30.0) * 0.8) if t > 30.0 and t < 60.0 else 0.0)
	a["roll"] = give
	return a

# ---------------------------------------------------------------- figure of eight
const TR := LOOP * 10.0 / TAU
## [position, yaw, steer -1..1, lean -1..1] at frame i: one circle to the right, one to the left.
static func turn_at(i: int) -> Array:
	var u := 2.0 * i / 288.0
	var sg := 1.0 if u < 1.0 else -1.0
	var an := TAU * fposmod(u, 1.0)
	var p := Vector3(TR * sin(an), sg * TR * (1.0 - cos(an)), 0)
	var fr := fposmod(i, 144.0)
	var ease := func(lag: float) -> float:   # steering swaps over around the crossing
		var d := fr - lag
		if d > 72.0:
			d -= 144.0
		return sg * clampf(d / 7.0, -1.0, 1.0) if absf(d) < 7.0 and d >= 0.0 else (sg if d >= 0.0 else (-sg if fr < 72.0 else sg))
	# whole figure turned an eighth so both circles sit side by side on the screen
	var q := -PI * 0.25 + PI * 0.5
	q = -PI * 0.25
	return [Vector3(p.x * cos(q) - p.y * sin(q), p.x * sin(q) + p.y * cos(q), 0), sg * an + q, ease.call(0.0), ease.call(5.0)]

func turn_fx(back: Image, front: Image, fp: Vector2, i: int) -> void:
	var list: Array = []
	var r := RandomNumberGenerator.new()
	for b in 150:   # tyre prints fade over the last half lap
		var j := posmod(i - b, 288)
		var q := turn_at(j)
		for s: float in [-1.0, 1.0]:
			var c: Vector3 = q[0] + Vector3(cos(q[1]) * -2.0 - sin(q[1]) * s * 1.5, sin(q[1]) * -2.0 + cos(q[1]) * s * 1.5, 0)
			for e in [-0.17, 0.17]:
				blot(back, M.scr_w(fp, (c + Vector3(-sin(q[1]) * e, cos(q[1]) * e, 0)) * k), maxf(0.7, 0.8 * k), Color(0.23, 0.25, 0.19, 0.34 * (1.0 - b / 150.0)), false)
		if b < 26:
			for s: float in [-1.0, 1.0]:
				r.seed = j * 2 + int(s > 0.0)
				var age := b * 0.04
				var life := age / 1.04
				var outw := -s if false else 1.0
				var c: Vector3 = q[0] + Vector3(cos(q[1]) * -2.3 - sin(q[1]) * s * 1.5, sin(q[1]) * -2.3 + cos(q[1]) * s * 1.5, 0)
				c += Vector3(sin(q[1]), -cos(q[1]), 0) * float(q[2]) * age * r.randf_range(0.6, 1.9) * outw   # thrown to the outside of the bend
				c.z = 0.15 + 0.9 * (1.0 - exp(-2.0 * age)) * r.randf_range(0.5, 1.2)
				list.append([c, (0.2 + 0.75 * sqrt(age)) * r.randf_range(0.75, 1.1), Color(0.62, 0.58, 0.47), 0.5 * pow(1.0 - life, 1.3) * minf(1.0, age * 9.0 + 0.2)])
	var here: Vector3 = turn_at(i)[0]
	paint(back, front, fp, list, here.dot(M.VIEW))

# ---------------------------------------------------------------- explosions, fire, impacts
## One blast of size z at p, age seconds after it goes off: flash, fireball turning to black smoke, dirt spray, dust ring.
func blast(list: Array, p: Vector3, age: float, z: float, sd: int, dirt := true) -> void:
	if age < 0.0:
		return
	var r := RandomNumberGenerator.new()
	if age < 0.10:
		list.append(["glow", p + Vector3(0, 0, 0.9 * z), (2.3 if age < 0.05 else 1.5) * z, Vector3(0, 0, 2.2 * z), sd])
	for j in 46:   # fireball rolling up into smoke
		r.seed = sd * 100 + j
		var d := Vector3(r.randfn(0.0, 1.0), r.randfn(0.0, 1.0), r.randf_range(0.1, 1.5)).normalized()
		var e := 1.0 - exp(-r.randf_range(5.0, 9.0) * age)
		var life := age / r.randf_range(1.1, 2.1)
		if life >= 1.0:
			continue
		var q := p + d * e * r.randf_range(0.5, 2.7) * z + Vector3(-0.35, 0.95, 0) * age * 0.7 + Vector3(0, 0, (0.4 + 1.25 * age) * z)
		var heat := clampf(1.0 - age / r.randf_range(0.20, 0.48), 0.0, 1.0)
		var c := Color(0.20, 0.185, 0.175).lerp(Color(0.46, 0.44, 0.42), life)
		if heat > 0.0:
			c = Color(0.62, 0.20, 0.07).lerp(Color(1.0, 0.62, 0.18), minf(1.0, heat * 1.7)).lerp(Color(1.0, 0.95, 0.74), clampf(heat * 2.2 - 1.2, 0.0, 1.0)) if heat > 0.12 else c
		list.append([q, (0.36 + 0.72 * sqrt(age)) * z * r.randf_range(0.55, 1.2), c, 0.95 if heat > 0.12 else 0.78 * pow(1.0 - life, 1.1)])
	if dirt:   # column of earth thrown straight up, falling back as it thins
		for j in 26:
			r.seed = sd * 100 + 400 + j
			var life := age / r.randf_range(0.7, 1.25)
			if life >= 1.0:
				continue
			var up := r.randf_range(3.0, 15.0) * age - 8.5 * age * age
			if up > 0.0:
				var sp := 0.25 + 0.10 * up
				list.append([p + Vector3(r.randfn(0.0, sp), r.randfn(0.0, sp), up) * z, (0.24 + 0.30 * sqrt(age)) * z * r.randf_range(0.7, 1.2), Color(0.30, 0.25, 0.19).lerp(Color(0.52, 0.47, 0.38), life), 0.9 * pow(1.0 - life, 0.8)])
	for j in (20 if dirt else 12):   # clods and fragments on real arcs, some trailing dust
		r.seed = sd * 100 + 50 + j
		var a := r.randf() * TAU
		var v := Vector3(cos(a) * r.randf_range(1.5, 6.5), sin(a) * r.randf_range(1.5, 6.5), r.randf_range(6.0, 14.5)) * sqrt(z)
		var q := p + Vector3(0, 0, 0.2) + v * age - Vector3(0, 0, 11.5 * age * age)
		if q.z > 0.0:
			list.append([q, r.randf_range(0.07, 0.17) * z, Color(0.24, 0.19, 0.14) if dirt else Color(0.13, 0.13, 0.13), 1.0])
			if j % 3 == 0:
				for h in 4:
					var ta := age - 0.035 * (h + 1)
					if ta > 0.0:
						list.append([p + Vector3(0, 0, 0.2) + v * ta - Vector3(0, 0, 11.5 * ta * ta), 0.13 * z, Color(0.50, 0.45, 0.37), 0.5 - 0.1 * h])
	for j in 18:   # dust pushed out along the ground
		r.seed = sd * 100 + 80 + j
		var life := age / r.randf_range(0.7, 1.3)
		if life >= 1.0:
			continue
		var a := TAU * j / 18.0 + r.randf_range(-0.15, 0.15)
		var run := (1.0 - exp(-4.5 * age)) * r.randf_range(2.6, 4.0) * z
		list.append([p + Vector3(cos(a) * run, sin(a) * run, 0.3 + 0.5 * age), (0.3 + 0.9 * sqrt(age)) * z * 0.8, Color(0.60, 0.55, 0.45), 0.5 * pow(1.0 - life, 1.4)])

func impact(t: float, p: Vector3, z: float, sd: int, dir: Vector3) -> Array:
	var list: Array = []
	if t < 0.0:   # the rocket arriving
		list.append(["rocket", p + dir * t * 95.0, dir, 1.25, 99.0])
		for j in 8:
			list.append([p + dir * (t * 95.0 - 2.6 - j * 0.8), 0.2 + 0.03 * j, Color(0.78, 0.77, 0.74), 0.42 - 0.045 * j])
		return list
	list.append(["mark", p, 1.75 * z * minf(1.0, 0.4 + t * 6.0), 0.75, sd])
	blast(list, p, t, z, sd)
	for j in 9:   # the crater goes on smoking
		var r := RandomNumberGenerator.new()
		r.seed = sd * 100 + 300 + j
		var a := t - 0.5 - j * 0.14
		var life := a / 1.0
		if a > 0.0 and life < 1.0:
			list.append([p + Vector3(r.randf_range(-0.4, 0.4) - 0.35 * a, r.randf_range(-0.4, 0.4) + 0.9 * a, 0.3 + 1.7 * a) * z, (0.25 + 0.45 * a) * z, Color(0.36, 0.35, 0.33), 0.42 * (1.0 - life) * minf(1.0, a * 6.0)])
	return list

func salvo_fx(back: Image, front: Image, fp: Vector2, i: int) -> void:
	var list: Array = []
	var r := RandomNumberGenerator.new()
	for n in 20:
		r.seed = 7000 + n * 13
		var p := Vector3(r.randf_range(-6.5, 6.5), r.randf_range(-6.5, 6.5), 0)
		var t := i * 0.04 - 0.30 - n * 0.08
		if t > -0.24:
			list.append_array(impact(t, p, r.randf_range(0.72, 0.95), 20 + n, Vector3(0.72, -0.30, -0.62).normalized()))
	paint(back, front, fp, list)

## Fires on the wreck, periodic over 36 frames. on = 0-1 how far they have caught.
func fires(i: int, on: float) -> Array:
	var list: Array = [["mark", Vector3(-0.3, 0, 0), 4.0, 0.62, 5]]
	var r := RandomNumberGenerator.new()
	var seats := [[w3(-2.0, 0.0, 2.35), 1.0], [w3(-0.5, 0.3, 2.75), 0.8], [w3(1.7, -0.2, 1.95), 0.6], [w3(POD_REST.x, POD_REST.y, 0.8), 0.42], [w3(-2.0, -1.0, 0.8), 0.55]]
	var u := float(i) / 36.0
	for f in seats.size():
		var p: Vector3 = seats[f][0]
		var z: float = float(seats[f][1]) * on
		if z < 0.05:
			continue
		for e in 5:   # flame tongues: each one licks up and drops back at its own beat
			r.seed = 5000 + f * 50 + e
			var beat := [2.0, 3.0, 4.0, 3.0, 5.0][e] as float
			var lick := 0.62 + 0.38 * sin(TAU * (u * beat + r.randf()))
			var q := p + Vector3(r.randf_range(-0.7, 0.7), r.randf_range(-0.6, 0.6), 0.0) * z
			var sway := 0.22 * sin(TAU * (u * 2.0 + r.randf()))
			list.append(["glow", q, (0.30 + 0.12 * lick) * z, Vector3(-0.15 + sway, 0.35 - sway, (0.9 + 1.5 * lick) * r.randf_range(0.75, 1.2)) * z, e * 3 + (i / 3) % 12])
		for e in 7:   # sparks and torn-off licks
			r.seed = 5300 + f * 50 + e
			var age := fposmod(u * 2.0 + e / 7.0, 1.0)
			list.append([p + Vector3(r.randf_range(-0.6, 0.6) - 0.4 * age, r.randf_range(-0.6, 0.6) + 0.8 * age, 1.0 + 2.4 * age) * z, 0.12 * (1.0 - age) * z + 0.03, Color(1.0, 0.70, 0.25).lerp(Color(0.90, 0.32, 0.08), age), 0.95])
		if f < 3:
			for e in 12:   # smoke column
				for b in 2:
					r.seed = 5600 + f * 50 + e
					var age := fposmod(u + e / 12.0, 1.0) + b
					var life := age / 2.0
					var q := p + Vector3(-0.35, 0.95, 0) * age * age * 0.75 + Vector3(r.randf_range(-0.3, 0.3), r.randf_range(-0.3, 0.3), 1.1 + 2.7 * age) * lerpf(1.0, z, 0.5)
					list.append([q, (0.32 + 0.62 * sqrt(age)) * z * r.randf_range(0.85, 1.15), Color(0.13, 0.125, 0.12).lerp(Color(0.38, 0.37, 0.36), life), 0.70 * pow(1.0 - life, 0.9) * minf(1.0, age * 5.0) * on])
	return list

func death_fx(back: Image, front: Image, fp: Vector2, i: int) -> void:
	var t := (i - BOOM) * 0.04
	var list: Array = []
	if t >= 0.0:
		list = fires(i % 36, smoothstep(0.35, 1.6, t))
		(list[0] as Array)[2] = 4.0 * minf(1.0, 0.3 + t * 4.0)
		(list[0] as Array)[3] = 0.62
		blast(list, w3(-0.6, 0.0, 1.6), t, 1.45, 71, false)
		blast(list, w3(-0.3, 0.4, 2.9), t - 0.44, 0.75, 72, false)
		blast(list, w3(-1.9, -0.2, 2.2), t - 0.76, 0.6, 73, false)
		var q: Array = death_pose(i).loose[0]
		var r := RandomNumberGenerator.new()
		for j in 9:   # the flung pod trails smoke
			if i - j >= BOOM and t < 1.5:
				r.seed = i - j
				var c: Vector3 = death_pose(i - j).loose[0][0]
				list.append([w3(c.x, c.y, c.z), 0.22 + 0.06 * j, Color(0.25, 0.24, 0.23), 0.55 - 0.055 * j])
		for n in 5:   # rockets cooking off in all directions
			r.seed = 800 + n
			var a := r.randf() * TAU
			var d := Vector3(cos(a), sin(a), r.randf_range(0.35, 1.1)).normalized()
			var tt := t - 0.20 - n * 0.15
			if tt > 0.0 and tt < 0.40:
				var go := 22.0 * tt + 60.0 * tt * tt
				list.append(["rocket", w3(-0.3, 0.2, 3.0) + d * go, d, 1.0, go])
				for h in 7:
					if go - 2.0 - h * 0.8 > 0.0:
						list.append([w3(-0.3, 0.2, 3.0) + d * (go - 2.0 - h * 0.8), 0.18 + 0.05 * h, Color(0.75, 0.74, 0.71), 0.5 - 0.06 * h])
	paint(back, front, fp, list, -2.5)

## Scorched ground: ragged flattened burn with a darker heart.
func mark(img: Image, c: Vector2, r: float, al: float, sd: int) -> void:
	var rx := r * 1.41
	var g := RandomNumberGenerator.new()
	g.seed = sd * 31 + 7
	var ph: Array = []
	for h in 7:
		ph.append([[2, 3, 4, 7, 11, 17, 26][h], g.randf() * TAU, [0.13, 0.11, 0.09, 0.08, 0.06, 0.05, 0.04][h]])
	for y in range(maxi(0, int(c.y - r)), mini(img.get_height(), int(c.y + r) + 1)):
		for x in range(maxi(0, int(c.x - rx * 1.4)), mini(img.get_width(), int(c.x + rx * 1.4) + 1)):
			var v := Vector2((x + 0.5 - c.x) / rx, (y + 0.5 - c.y) / (rx * 0.5))
			var an := v.angle()
			var wob := 1.0
			for h: Array in ph:
				wob += float(h[2]) * sin(an * float(h[0]) + float(h[1]))
			var l := v.length() * wob
			if l < 1.0:
				img.set_pixel(x, y, img.get_pixel(x, y).blend(Color(0.12, 0.11, 0.09, al * (1.0 if l < 0.42 else (0.72 if l < 0.72 else 0.38)))))

# ---------------------------------------------------------------- idle, EMP, repair
## Engine running: a fast shake through the body, answered by the aerial.
static func shake(i: int, amt := 1.0) -> Dictionary:
	var q := TAU * i / 4.0
	return {"heave": 0.018 * amt * sin(q), "roll": 0.0045 * amt * sin(q + 0.9), "pitch": 0.0025 * amt * cos(q)}

## Standing with the engine running while the launcher looks left and right. Loops.
static func idle_pose(i: int) -> Dictionary:
	var tr := [[0, 0.0], [8, 0.0], [34, -0.50], [54, -0.50], [92, 0.42], [104, 0.42], [120, 0.0]]
	var a := shake(i)
	var y: float = key(tr, i)
	var vel: float = key(tr, minf(120.0, i + 1.0)) - key(tr, maxf(0.0, i - 1.0))
	a["tyaw"] = y
	a["elev"] = key([[0, 0.60], [10, 0.60], [36, 0.50], [54, 0.50], [90, 0.66], [104, 0.66], [120, 0.60]], i)
	a["roll"] = float(a.roll) + 0.22 * vel
	a["whip"] = Vector2(0.10 * sin(TAU * i / 40.0), 0.16 * sin(TAU * i / 60.0 + 0.7) + 1.2 * vel)
	return a

## Exhaust from the two tail pipes. Loops every n frames; from, to = frames the engine runs between.
func exhaust(i: int, n: int, stop := 9999, start := -9999) -> Array:
	var list: Array = []
	var r := RandomNumberGenerator.new()
	var life := 30
	for b in range(i - life + 1, i + 1):
		if posmod(b, 4) != 0 or (b >= stop and b < start):
			continue
		var kick := 1.0 + 1.6 * clampf(1.0 - (b - start) / 14.0, 0.0, 1.0) if b >= start else 1.0   # a dark cough as it restarts
		for s: float in [-1.0, 1.0]:
			r.seed = 8000 + posmod(b, n) * 2 + int(s > 0.0)
			var t := (i - b) * 0.04
			var u := float(i - b) / life
			var p := w3(-2.78 - 1.5 * (1.0 - exp(-3.0 * t)) * r.randf_range(0.7, 1.1), s * 0.42 + r.randf_range(-0.1, 0.1) * t, 1.80 + 0.75 * t) + Vector3(-0.35, 0.95, 0) * t * 0.6
			list.append([p, (0.10 + 0.34 * sqrt(t)) * sqrt(kick) * r.randf_range(0.85, 1.15), Color(0.44, 0.43, 0.42).darkened(0.35 * (kick - 1.0)), 0.34 * minf(kick, 2.0) * pow(1.0 - u, 1.4)])
	return list

const E_HIT := 14     # the pulse
const E_LAMP := 70    # lamps start to flicker back
const E_ENG := 78     # engine catches
## The pulse kills everything: lamps out, engine dead, launcher sags on its rams, then it all restarts.
func emp_sim() -> Array:
	var out: Array = []
	var el := 0.60; var ev := 0.0; var pt := 0.0; var pv := 0.0; var ro := 0.0; var rv := 0.0; var wx := 0.0; var wv := 0.0
	for i in LEN.emp:
		var dead: bool = i >= E_HIT and i < E_ENG
		if i == E_HIT:
			pv -= 0.55; rv += 0.40; wv += 9.0
		if i == E_ENG:
			pv += 0.30; rv -= 0.45; wv -= 5.0
		var goal := 0.04 if i >= E_HIT + 3 and i < E_ENG + 5 else 0.60
		for j in 8:
			var dt := 0.005
			ev += ((-26.0 if goal < 0.1 else -60.0) * (el - goal) - (4.2 if goal < 0.1 else 13.0) * ev) * dt; el += ev * dt
			if el < 0.0:   # hits its stop and bounces
				el = 0.0
				pv -= ev * 0.10
				ev = -ev * 0.34
			pv += (-150.0 * pt - 7.5 * pv) * dt; pt += pv * dt
			rv += (-170.0 * ro - 8.0 * rv) * dt; ro += rv * dt
			wv += (-70.0 * wx - 2.6 * wv) * dt; wx += wv * dt
		var a := shake(i, 0.0 if dead else 1.0 + 2.2 * clampf(1.0 - (i - E_ENG) / 14.0, 0.0, 1.0) * float(i >= E_ENG))
		a["heave"] = float(a.heave) - 0.05 * smoothstep(E_HIT, E_HIT + 8.0, i) * (1.0 - smoothstep(E_ENG, E_ENG + 8.0, i))
		a["pitch"] = float(a.pitch) + pt
		a["roll"] = float(a.roll) + ro
		a["elev"] = el
		a["whip"] = Vector2(wx * 0.6, wx)
		var lamp := 1.0
		if i >= E_HIT and i < E_LAMP:
			lamp = 0.8 if i in [16, 19] else 0.0
		elif i >= E_LAMP and i < E_LAMP + 14:
			lamp = [0.7, 0.1, 0.0, 0.0, 0.9, 0.2, 0.0, 0.0, 0.5, 1.0, 0.3, 1.0, 0.6, 1.0][i - E_LAMP]
		a["lamp"] = lamp
		out.append(a)
	return out

func emp_fx(back: Image, front: Image, fp: Vector2, i: int, a: Dictionary) -> void:
	paint(back, front, fp, exhaust(i, LEN.emp, E_HIT, E_ENG))
	if i < E_HIT - 1 or i > 62:
		return
	var st := 1.0 - smoothstep(20.0, 62.0, i)
	var r := RandomNumberGenerator.new()
	var W := M.pose(Vector2.ZERO, yaw)
	var made := 0
	for j in 90:
		if made >= int(1.0 + 13.0 * st * st):
			break
		r.seed = (i / 2) * 97 + j   # each arc holds for two frames
		var s := -1.0 if r.randf() < 0.5 else 1.0
		var p: Vector3
		var e: Vector3
		var nm: Vector3
		if r.randf() < 0.36:   # between the launcher's tubes and the roof
			var tb: Array = mod.tube(W, a, s, r.randi() % 10)
			p = (tb[0] as Vector3) if r.randf() < 0.6 else (tb[1] as Vector3)
			e = p + Vector3(r.randf_range(-0.9, 0.9), r.randf_range(-0.9, 0.9), r.randf_range(-1.0, 0.4))
			nm = M.VIEW
		else:                  # along the hull side and down to the wheels
			var x := r.randf_range(-2.6, 2.2)
			var lv := r.randi_range(1, 3)
			var lift := Vector3(0, 0, 0.14)
			var h: Vector3 = mod.hp(s, x, lv, r.randf(), 0.10) + lift
			var g: Vector3 = mod.hp(s, clampf(x + r.randf_range(-1.3, 1.3), -2.7, 2.5), r.randi_range(1, 3), r.randf(), 0.10) + lift
			if r.randf() < 0.3:
				g = Vector3(1.72 if x > -0.2 else -2.0, s * 1.95, 0.78 + r.randf_range(-0.5, 0.5))
			p = w3(h.x, h.y, h.z); e = w3(g.x, g.y, g.z); nm = w3(0.0, s, 0.45)
		if nm.dot(M.VIEW) < 0.05:
			continue
		made += 1
		arc(front, fp, p, e, r)

## Jagged blue-white spark between two points.
func arc(img: Image, fp: Vector2, p: Vector3, e: Vector3, r: RandomNumberGenerator) -> void:
	var pts: Array = [p]
	for q in range(1, 7):
		pts.append(p.lerp(e, q / 6.0) + Vector3(r.randf_range(-0.14, 0.14), r.randf_range(-0.14, 0.14), r.randf_range(-0.14, 0.14)))
	for lay: Array in [[0.055, Color(0.35, 0.62, 1.0, 0.5), 1.3], [0.022, Color(0.90, 0.97, 1.0), 0.55]]:
		for q in 6:
			var c0 := M.scr_w(fp, pts[q] * k)
			var c1 := M.scr_w(fp, pts[q + 1] * k)
			var m := maxi(1, int(c0.distance_to(c1)))
			for w in m:
				blot(img, c0.lerp(c1, float(w) / m), maxf(lay[2], float(lay[0]) * k * 9.0), lay[1], false)

# Each welder: walk [frame, place], jobs [from, to, weld point, facing, crouch]
const W_R := [[0, Vector2(1.72, 6.6)], [16, Vector2(1.72, 3.25)], [70, Vector2(1.72, 3.25)], [82, Vector2(0.25, 2.75)], [109, Vector2(0.25, 2.75)], [114, Vector2(-0.6, 2.75)], [120, Vector2(-0.6, 2.75)], [128, Vector2(-1.6, 3.2)], [146, Vector2(-1.6, 3.2)], [196, Vector2(1.2, 7.2)]]
const J_R := [[18, 48, Vector3(1.72, 2.0, 0.95), -PI * 0.5, 1.0], [50, 68, Vector3(1.45, 1.32, 1.95), -PI * 0.5, 0.25], [84, 108, Vector3(0.30, 1.38, 2.20), -PI * 0.5, 0.1], [115, 120, Vector3(-0.85, 1.36, 2.62), -PI * 0.5, 0.0], [129, 144, Vector3(-1.75, 1.40, 2.42), -PI * 0.5, 0.0]]
const W_L := [[0, Vector2(1.45, -6.6)], [15, Vector2(1.45, -2.8)], [36, Vector2(1.45, -2.8)], [44, Vector2(-0.7, -2.75)], [61, Vector2(-0.7, -2.75)], [68, Vector2(-2.2, -3.2)], [80, Vector2(-2.2, -3.2)], [87, Vector2(-3.7, -2.4)], [94, Vector2(-4.15, -0.1)], [146, Vector2(-4.15, -0.1)], [196, Vector2(-6.2, -3.6)]]
const J_L := [[17, 36, Vector3(1.50, -1.18, 2.15), PI * 0.5, 0.1], [45, 60, Vector3(-0.75, -1.40, 2.40), PI * 0.5, 0.1], [69, 80, Vector3(-2.2, -1.36, 2.35), PI * 0.5, 0.0], [96, 143, Vector3(-2.45, 0.0, 2.95), 0.0, 0.0]]

static func welder(id: int, path: Array, jobs: Array, i: int) -> Dictionary:
	var p: Vector2 = key(path, i)
	var mv: Vector2 = (key(path, i + 0.5) as Vector2) - (key(path, i - 0.5) as Vector2)
	var step := 0.0
	for j in i:
		step += (key(path, j + 1.0) as Vector2).distance_to(key(path, float(j))) / (0.60 / 0.42)
	# heading: along the walk, or toward the job in hand, eased by averaging nearby frames
	var h := Vector2.ZERO
	for d in range(-4, 5):
		var q := float(i + d)
		var v: Vector2 = (key(path, q + 0.5) as Vector2) - (key(path, q - 0.5) as Vector2)
		for jb: Array in jobs:
			if q >= jb[0] - 3 and q <= jb[1] + 1:
				v = Vector2(cos(jb[3]), sin(jb[3])) * 0.2
		h += v.limit_length(0.2)
	var m := {"id": id, "p": Vector3(p.x, p.y, 0), "yaw": h.angle() if h.length() > 0.001 else 0.0, "step": step, "amp": clampf(mv.length() / 0.12, 0.0, 1.0),
		"dir": Vector3(mv.x, mv.y, 0).normalized() if mv.length() > 0.001 else Vector3(cos(h.angle()), sin(h.angle()), 0)}
	for jb: Array in jobs:
		var on := smoothstep(jb[0] - 5.0, float(jb[0]), i) * (1.0 - smoothstep(float(jb[1]), jb[1] + 5.0, i))
		if on <= 0.0:
			continue
		var fw := Vector3(cos(jb[3]), sin(jb[3]), 0)
		var sd := Vector3(-fw.y, fw.x, 0)
		var at: Vector3 = jb[2] + weave(i)
		m["crouch"] = float(jb[4]) * on
		var chest := Vector3(p.x, p.y, 0) + Vector3(0, 0, 3.1 - 1.5 * float(jb[4]) * on)
		var reach := at - fw * 0.55 - chest
		var grip := chest + reach.limit_length(1.30)
		var hands: Array = []
		for s: float in [-1.0, 1.0]:
			hands.append((chest + sd * 0.5 * s + fw * 0.3 - Vector3(0, 0, 1.0)).lerp(grip + sd * (0.05 if s < 0.0 else 0.22) - fw * (0.0 if s < 0.0 else 0.22), on))
		m["hands"] = hands
		m["tool"] = [hands[0], (hands[0] as Vector3).lerp(at, 0.9) if on > 0.8 else (hands[0] as Vector3) + fw * 0.6]
	return m

static func weave(i: int) -> Vector3:
	return Vector3(0.10 * sin(i * 0.31), 0.0, 0.07 * sin(i * 0.47))

static func repair_pose(i: int) -> Dictionary:
	var up := smoothstep(34.0, 50.0, i)      # the corner is jacked level and the wheel set straight
	var bob := 0.018 * exp(-maxf(0.0, i - 50.0) * 0.16) * sin((i - 50.0) * 0.7) if i > 50 else 0.0
	var on := i >= 156                       # engine back
	var a := shake(i, (1.0 + 2.0 * clampf(1.0 - (i - 156) / 14.0, 0.0, 1.0)) if on else 0.0)
	a["dmg"] = 1.0
	a["mend"] = float(i)
	a["trued"] = up
	a["roll"] = float(a.roll) + 0.055 * (1.0 - up) - bob
	a["pitch"] = float(a.pitch) - 0.035 * (1.0 - up) + bob * 0.5
	a["heave"] = float(a.heave) - 0.09 * (1.0 - up)
	a["wz"] = [0.0, -0.13 * (1.0 - up), 0.0, 0.0]
	a["elev"] = lerpf(0.5, 0.6, smoothstep(158.0, 176.0, i))
	a["fired"] = [4, 6]
	a["kick"] = [0.0, 0.1 * (1.0 - smoothstep(100.0, 108.0, i))]
	a["lamp"] = 0.0 if i < 150 else ([0.8, 0.1, 0.0, 0.9, 0.3, 1.0][i - 150] if i < 156 else 1.0)
	a["men"] = [welder(0, W_L, J_L, i), welder(1, W_R, J_R, i)]
	return a

func repair_fx(back: Image, front: Image, fp: Vector2, i: int, _a: Dictionary) -> void:
	var list := exhaust(i, LEN.repair, -9999, 156)
	var r := RandomNumberGenerator.new()
	for b in range(i - 60, i + 1):   # smoke from the engine deck thins out and stops as it is mended
		if posmod(b, 3) != 0:
			continue
		var am := 1.0 - smoothstep(96.0, 138.0, b)
		if am <= 0.02:
			continue
		r.seed = 8800 + posmod(b, 90)
		var t := (i - b) * 0.04
		var u := (i - b) / 61.0
		list.append([w3(-2.1 + r.randf_range(-0.2, 0.2), r.randf_range(-0.25, 0.25), 2.95 + 1.7 * t) + Vector3(-0.35, 0.95, 0) * t * t * 0.45, (0.17 + 0.40 * sqrt(t)) * r.randf_range(0.85, 1.15), Color(0.17, 0.16, 0.155).lerp(Color(0.42, 0.41, 0.39), u), 0.6 * am * pow(1.0 - u, 1.1)])
	paint(back, front, fp, list)
	for w in 2:
		for jb: Array in [J_L, J_R][w]:
			var at: Vector3 = jb[2] + weave(i)
			var out := Vector3(1.5 - cos(jb[3]), -0.7 * sin(jb[3]), 0.15)   # fans out beside the welder, not over them
			if (jb[2] as Vector3).z > 2.9:
				out = Vector3(-0.4, 0.0, 1.0)
			var img := front if w3(out.x, out.y, out.z).dot(M.VIEW) > 0.0 else back
			for q in range(maxi(jb[0], i - 9), mini(jb[1], i + 1)):   # sparks live on after the arc breaks
				if welding(q, w):
					spray(img, fp, jb[2] + weave(q), out, (i - q) * 0.04, 3, q * 31 + w)
			if i >= jb[0] and i < jb[1] and welding(i, w):
				var c := M.scr_w(fp, w3(at.x, at.y, at.z) * k)
				var rr := 0.10 + 0.05 * float((i * 7 + w) % 3)
				blot(img, c, rr * 2.6 * k * 9.0, Color(0.45, 0.72, 1.0, 0.28), false)
				blot(img, c, rr * 1.6 * k * 9.0, Color(0.62, 0.84, 1.0, 0.45), false)
				blot(img, c, maxf(0.8, rr * k * 9.0), Color(0.95, 0.99, 1.0), false)

static func welding(i: int, w: int) -> bool:
	return (i + w * 9) % 20 < 15

func spray(img: Image, fp: Vector2, at: Vector3, d: Vector3, age: float, cnt: int, sd: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = sd
	for j in cnt:
		var u := (d + Vector3(r.randf_range(-0.8, 0.8), r.randf_range(-0.8, 0.8), r.randf_range(-0.2, 0.9))).normalized() * r.randf_range(2.0, 5.5)
		if age > r.randf_range(0.12, 0.36):
			continue
		for q in 3:
			var t := maxf(0.0, age - q * 0.012)
			var p := at + u * t - Vector3(0, 0, 11.5 * t * t)
			if p.z > 0.0:
				blot(img, M.scr_w(fp, w3(p.x, p.y, p.z) * k), maxf(0.55, 0.028 * k * 9.0), Color(1.0, 0.9, 0.55).lerp(Color(1.0, 0.45, 0.1), q / 2.0), false)
