extends SceneTree
## G13 UGV Works (8 x 5 tiles) + UGV Bay garage module (4 x 5 tiles, snaps to the Works' rollout end): models and
## every animation sheet of docs/g13/ugv/UGV_FLEET_SPEC.md sections 3a, 4, 5b, 5c. True scale, metres (house mesh
## kit, 4 m per 64x32 tile); fixed building orientation (yaw 0: the long axis runs down-right on screen, the rollout
## door end and the open gallery side face the camera so the assembly line reads).
## Look (owner I10): Human A industrial hall, gunmetal plating, cyan line lights, team panels; layout borrows the
## software-defined, reconfigurable production cell idea of Anduril Arsenal-1 (research R10).
##
##   godot --headless --path . -s tools/art/g13_ugv_works.gd -- --out=<dir> [--only=works|bay] [--hk=1,2]
## Writes one PNG per animation (frames left to right, one row), @2x, team masks, and ugv_works_manifest.json /
## ugv_bay_manifest.json (pivot = footprint centre on the ground). Assembly-line sheets are overlay layers (pixels
## that differ from the empty-line frame of the same level), one per role per line.
const U = preload("res://tools/art/g13_ugv_models.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const P = preload("res://tools/art/pix.gd")
const C = preload("res://tools/art/g7_cn_lib.gd")
const SH = preload("res://tools/art/g13_ugv_sheet.gd")

const CONC := Color8(122, 124, 114)
const CONC_D := Color8(96, 98, 90)
const WALL := Color8(92, 100, 84)
const WALL_D := Color8(68, 74, 62)
const ROOF := Color8(84, 88, 90)
const STEELB := Color8(100, 106, 108)
const YEL := Color8(214, 176, 52)
const ARM := Color8(206, 164, 58)       # industrial robot arms (safety yellow)
const GLASS := Color8(70, 120, 140)
const CYAN := Color8(110, 232, 248)
const RED := Color8(220, 56, 44)
const TEAM := Color8(200, 40, 40)
const DARK := Color8(30, 32, 32)

## Footprints (metres): Works 32 x 20 (8 x 5 tiles), Bay 16 x 20 (4 x 5 tiles).
const WORKS := {"hx": 16.0, "hy": 10.0, "canvas": [640, 600, Vector2(320, 410)]}
const BAY := {"hx": 8.0, "hy": 10.0, "canvas": [440, 480, Vector2(220, 320)]}
## Assembly lines: centre y, station f positions [chassis, tracks, payload, scan], roll-off end.
const LINES := {1: {"y": 2.6, "st": [-8.0, -3.0, 2.0, 7.0]}, 2: {"y": -1.6, "st": [-5.5, -0.5, 4.5, 9.5]}}
const CORE := {"picket": "a_ugv_l_picket", "skyward": "a_ugv_m_skyward", "breaker": "a_ugv_h_breaker"}

static var K := 1.0


func _init() -> void:
	var args := {}
	for s in OS.get_cmdline_user_args():
		var t := String(s).trim_prefix("--")
		var i := t.find("=")
		args[t if i < 0 else t.substr(0, i)] = "" if i < 0 else t.substr(i + 1)
	var out := String(args.get("out", "res://assets/art/g13_ugv/buildings"))
	var hks: Array = [1, 2]
	if args.has("hk"):
		hks = []
		for x in String(args.hk).split(","):
			hks.append(int(x))
	var only := String(args.get("only", ""))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	if only != "bay":
		var t0 := Time.get_ticks_msec()
		var n := _works_all(out, hks)
		print("G13_UGV_WORKS works %d frames %d ms" % [n, Time.get_ticks_msec() - t0])
	if only != "works":
		var t0 := Time.get_ticks_msec()
		var n := _bay_all(out, hks)
		print("G13_UGV_WORKS bay %d frames %d ms" % [n, Time.get_ticks_msec() - t0])
	quit()


static func f(a: Dictionary, k: String, d := 0.0) -> float:
	return float(a.get(k, d))


static func _ramp01(t: float, a: float, b: float) -> float:
	return clampf((t - a) / (b - a), 0.0, 1.0)


# ------------------------------------------------------------------ shared pieces
static func _slab(S: Array, T: Dictionary, hx: float, hy: float, con: float) -> void:
	var pt := M.part(S, 0, -50.0)
	var z1 := 0.2 * _ramp01(con, 0.0, 0.1)
	if z1 <= 0.01:
		z1 = 0.02
	L.bx(pt, T, -hx, hx, -hy, hy, 0.0, z1, L.rp(CONC), Vector3.ZERO, {"edge": false})
	if con < 0.1:
		return
	for i in range(1, int(hx / 4.0) * 2):
		var x := -hx + i * 4.0
		M.dline(pt, T, Vector3(x, -hy + 0.1, z1 + 0.002), Vector3(x, hy - 0.1, z1 + 0.002), CONC_D, Vector3(0, 0, 1))
	for i in range(1, int(hy / 4.0) * 2):
		var y := -hy + i * 4.0
		M.dline(pt, T, Vector3(-hx + 0.1, y, z1 + 0.002), Vector3(hx - 0.1, y, z1 + 0.002), CONC_D, Vector3(0, 0, 1))


## Steel column (I-beam look) from z0 to z1.
static func _col(pt: Dictionary, T: Dictionary, x: float, y: float, z0: float, z1: float, w := 0.35) -> void:
	if z1 - z0 < 0.05:
		return
	L.bx(pt, T, x - w * 0.5, x + w * 0.5, y - w * 0.5, y + w * 0.5, z0, z1, L.rp(STEELB), Vector3.ZERO, {"edge": false})


## Scaffolding grid along a wall line (a -> b) up to height h.
static func _scaffold(S: Array, T: Dictionary, a: Vector3, b: Vector3, h: float) -> void:
	var pt := M.part(S, 3, 0.5)
	var d := b - a
	var n := maxi(2, int(d.length() / 2.0))
	var sc := Color8(170, 150, 90)
	for i in n + 1:
		var p := a + d * (float(i) / n)
		M.dline(pt, T, p, p + Vector3(0, 0, h), sc, Vector3.ZERO)
	var lv := 0.0
	while lv <= h:
		M.dline(pt, T, a + Vector3(0, 0, lv), b + Vector3(0, 0, lv), sc, Vector3.ZERO)
		lv += 2.0


## Tower crane for construction / level-up (outside a corner): mast, jib turning with phase.
static func _tower_crane(S: Array, T: Dictionary, at: Vector3, h: float, ph: float) -> void:
	var pt := M.part(S, 4, 1.0)
	L.beam(pt, T, at, at + Vector3(0, 0, h), 0.6, 0.6, L.rp(YEL))
	var J := M.sub(T, at + Vector3(0, 0, h), -0.9 + 0.5 * sin(ph * TAU))
	L.beam(pt, J, Vector3(-3.0, 0, 0.3), Vector3(12.0, 0, 0.3), 0.4, 0.4, L.rp(YEL))
	L.bx(pt, J, -3.2, -1.8, -0.5, 0.5, -0.2, 0.6, L.rp(CONC_D))
	var hook := Vector3(8.0 + 2.0 * sin(ph * TAU * 2.0), 0, 0.2)
	M.dline(pt, J, hook, hook - Vector3(0, 0, h * 0.6), DARK, Vector3.ZERO)


## Industrial robot arm (6-axis look): base at b, turns yaw, shoulder angle s1, elbow s2 (rad), reach scale k.
static func _arm(S: Array, T: Dictionary, b: Vector3, yaw: float, s1: float, s2: float, k := 1.0) -> void:
	var pt := M.part(S, 2, 0.2)
	L.cylz(pt, T, b.x, b.y, b.z, b.z + 0.35 * k, 0.38 * k, L.rp(DARK), 10)
	var A := M.sub(T, b + Vector3(0, 0, 0.35 * k), yaw)
	L.cylz(pt, A, 0.0, 0.0, 0.0, 0.5 * k, 0.28 * k, L.rp(ARM), 10)
	var sh := Vector3(0, 0, 0.6 * k)
	var e := sh + Vector3(cos(s1), 0, sin(s1)) * 1.6 * k
	var w := e + Vector3(cos(s1 + s2), 0, sin(s1 + s2)) * 1.3 * k
	L.beam(pt, A, sh, e, 0.26 * k, 0.3 * k, L.rp(ARM))
	L.beam(pt, A, e, w, 0.2 * k, 0.22 * k, L.rp(ARM))
	L.bx(pt, A, w.x - 0.12 * k, w.x + 0.12 * k, -0.12 * k, 0.12 * k, w.z - 0.3 * k, w.z, L.rp(DARK))
	M.dpx(pt, A, e + Vector3(0, -0.14 * k, 0), CYAN, Vector3(0, -1, 0))


static func _disc(cv, c: Vector2, r: float, col: Color) -> void:
	U._disc(cv, c, r, col)


static func _fires(S: Array, T: Dictionary, pts: Array, ph: float, big: float) -> void:
	var o: Vector2 = T.o
	for i in pts.size():
		var w := M.wm(T, pts[i])
		var sp := M.scr_w(o, w * K)
		var fl := 0.75 + 0.25 * sin(ph * TAU * 2.0 + i * 1.9)
		M.sprite(S, w + Vector3(0, 0, 3.0), func(cv):
			var r := (3.0 + 3.0 * fl) * big * K
			_disc(cv, sp + Vector2(0, -r * 1.6), r * 1.5, Color(0.16, 0.16, 0.16, 0.45))
			_disc(cv, sp + Vector2(0, -r * 0.5), r, Color(1.0, 0.45, 0.12, 0.85))
			_disc(cv, sp, r * 0.55, Color(1.0, 0.85, 0.35, 0.95)), 9.0)


static func _smoke(S: Array, T: Dictionary, pts: Array, ph: float, big: float) -> void:
	var o: Vector2 = T.o
	for i in pts.size():
		var w := M.wm(T, pts[i])
		var sp := M.scr_w(o, w * K)
		M.sprite(S, w + Vector3(0, 0, 3.0), func(cv):
			for j in 3:
				var t := fmod(ph + j / 3.0, 1.0)
				_disc(cv, sp + Vector2(2.0 * j, -t * 16.0) * K, (2.0 + t * 4.0) * big * K, Color(0.3, 0.3, 0.3, 0.45 * (1.0 - t))), 9.0)


static func _beacon(S: Array, T: Dictionary, p: Vector3, on: bool) -> void:
	var pt := M.part(S, 4, 0.5)
	M.dpx(pt, T, p, RED if on else Color8(90, 30, 26), Vector3.ZERO)
	M.dpx(pt, T, p + Vector3(0, 0, -0.1), RED if on else Color8(90, 30, 26), Vector3.ZERO)


## Drone model placed in a building scene at world point at (design units scaled to true size; parts subset).
static func _drone(S: Array, T: Dictionary, id: String, at: Vector3, a: Dictionary, yaw := 0.0) -> void:
	var S2: Array = []
	var T0 := M.pose(T.o, yaw)
	var keepK := U.K
	U.K = K * U.size_k(id)
	U.build(S2, T0, id, a)
	U.K = keepK
	SH._scale(S2, U.size_k(id))
	_move(S2, M.wm(T, at))
	M.merge(S, S2, 2.0)


static func _move(S2: Array, v: Vector3) -> void:
	for p in S2:
		p.sum = p.sum + v * float(maxi(1, p.n))
		for fc in p.f:
			var w: PackedVector3Array = fc.w
			for i in w.size():
				w[i] = w[i] + v
			fc.w = w
			fc.c = fc.c + v
		for d in p.dec:
			if d.has("a"):
				d.a = d.a + v
			if d.has("b"):
				d.b = d.b + v
			if d.has("w"):
				var dw: PackedVector3Array = d.w
				for i in dw.size():
					dw[i] = dw[i] + v
				d.w = dw


# ------------------------------------------------------------------ UGV Works
## a: lvl 1..3, con 0..1 (construction), up 0..1 (raising lvl -> lvl+1), t idle phase, dmg "" / damaged / burning /
## ruin, line {n, id, fr 0..11} (assembly), arms_rest, door (line 1), door2.
static func works(S: Array, T: Dictionary, a: Dictionary) -> void:
	var lvl := int(a.get("lvl", 1))
	var con := f(a, "con", 1.0)
	var up := f(a, "up")
	var t := f(a, "t")
	var dmg := String(a.get("dmg", ""))
	var ruin := dmg == "ruin"
	var hx: float = WORKS.hx
	var hy: float = WORKS.hy
	_slab(S, T, hx, hy, con)
	if con < 0.1:
		_tower_crane(S, T, Vector3(hx - 1.5, hy - 1.5, 0.2), 22.0, con * 3.0)
		return
	var H := 8.0
	var wz := H * _ramp01(con, 0.4, 0.7)                         # walls rise
	var cz := H * _ramp01(con, 0.12, 0.4)                        # columns rise
	if ruin:
		wz = 3.0
		cz = 3.5
	var f0 := -14.0
	var f1 := 13.0
	var y0 := -8.0
	var y1 := 8.0
	# ---- columns (whole frame)
	var cp := M.part(S, 1, 0.0)
	var xs: Array = []
	var x := f0
	while x <= f1 + 0.01:
		xs.append(x)
		x += 4.5
	for xx: float in xs:
		_col(cp, T, xx, y0, 0.2, cz)
		_col(cp, T, xx, y1, 0.2, (cz if not ruin else 2.2 + fmod(xx * 7.3, 2.0)))
	# ---- back walls (-y long wall, -x end wall): tall, panelled
	if wz > 0.05:
		var bw := M.part(S, 1, -1.0)
		L.bx(bw, T, f0, f1, y0 - 0.5, y0, 0.2, wz, L.rp(WALL), Vector3.ZERO, {"edge": false})
		L.bx(bw, T, f0 - 0.5, f0, y0 - 0.5, y1, 0.2, wz, L.rp(WALL_D), Vector3.ZERO, {"edge": false})
		# front long side: low parapet (open gallery) so the line reads
		var pz := minf(wz, 1.4)
		L.bx(bw, T, f0, f1, y1, y1 + 0.4, 0.2, pz, L.rp(WALL), Vector3(0.0, 0.0, 0.05))
		M.dline(bw, T, Vector3(f0 + 0.5, y1 + 0.41, pz - 0.25), Vector3(f1 - 0.5, y1 + 0.41, pz - 0.25), CYAN, Vector3(0, 1, 0))
		M.dpoly(bw, T, [Vector3(-4.0, y1 + 0.405, 0.35), Vector3(2.0, y1 + 0.405, 0.35), Vector3(2.0, y1 + 0.405, 1.05), Vector3(-4.0, y1 + 0.405, 1.05)], TEAM, Vector3(0, 1, 0), true)
		_label(bw, T, Vector3(2.6, y1 + 0.405, 0.5), "UGV WORKS", Vector3(0, 1, 0))
		# door end wall (+x) with roll-up door openings for line 1 (and line 2 at L3)
		_door_wall(S, T, f1, y0, y1, wz, lvl, f(a, "door"), f(a, "door2"), ruin, up if lvl == 2 else 0.0)
		# panel seams on the back wall
		if not ruin:
			var sx := f0 + 1.5
			while sx < f1:
				M.dline(bw, T, Vector3(sx, y0 - 0.51, 0.4), Vector3(sx, y0 - 0.51, wz - 0.3), WALL_D, Vector3(0, -1, 0))
				sx += 1.5
	if con < 0.95 and con >= 0.1:
		_scaffold(S, T, Vector3(f0 - 1.0, y1 + 1.2, 0.2), Vector3(f1 + 1.0, y1 + 1.2, 0.2), minf(H + 1.0, wz + 2.0))
		_scaffold(S, T, Vector3(f1 + 1.2, y0, 0.2), Vector3(f1 + 1.2, y1 + 1.0, 0.2), minf(H + 1.0, wz + 2.0))
		_tower_crane(S, T, Vector3(hx - 1.0, hy - 1.0, 0.2), 22.0, con * 3.0)
	if con < 0.7:
		return
	# ---- roof: trusses, closed panels over the back third, open bay over the lines with retracted panels
	var rk := _ramp01(con, 0.7, 0.85)
	if not ruin:
		var rp := M.part(S, 3, 0.0)
		for xx: float in xs:
			if (xx - f0) / (f1 - f0) <= rk:
				L.beam(rp, T, Vector3(xx, y0, H), Vector3(xx, y1, H), 0.3, 0.5, L.rp(STEELB))
		if rk >= 1.0:
			L.bx(rp, T, f0 - 0.3, f1 + 0.3, y0 - 0.6, -3.4, H, H + 0.35, L.rp(ROOF), Vector3(0.0, 0.0, 0.0))
			L.bx(rp, T, f0 - 0.3, f1 + 0.3, 7.2, y1 + 0.5, H, H + 0.25, L.rp(ROOF))
			# retracted roof panels stacked on the closed section (slid open)
			for i in 3:
				L.bx(rp, T, f0 + 0.2, f1 - 0.2, -4.6 + i * 0.15, -3.5 + i * 0.15, H + 0.35 + i * 0.18, H + 0.5 + i * 0.18, L.rp(Color8(96, 100, 102)))
			var sx := f0 + 1.0
			while sx < f1:
				M.dline(rp, T, Vector3(sx, y0 - 0.5, H + 0.36), Vector3(sx, -3.5, H + 0.36), Color8(70, 74, 76), Vector3(0, 0, 1))
				sx += 1.2
			# gantry crane rails + moving bridge
			for ry: float in [-3.4, 7.2]:
				L.beam(rp, T, Vector3(f0, ry, H + 0.4), Vector3(f1, ry, H + 0.4), 0.25, 0.25, L.rp(YEL))
			var cf := lerpf(-9.0, 8.0, 0.5 + 0.5 * sin(t * TAU))
			L.beam(rp, T, Vector3(cf, -3.4, H + 0.6), Vector3(cf, 7.2, H + 0.6), 0.5, 0.6, L.rp(YEL))
			L.bx(rp, T, cf - 0.4, cf + 0.4, 2.2, 3.0, H + 0.2, H + 0.9, L.rp(DARK))
			M.dline(rp, T, Vector3(cf, 2.6, H + 0.2), Vector3(cf, 2.6, H - 2.5), DARK, Vector3.ZERO)
			_beacon(S, T, Vector3(f1 + 0.2, y0 - 0.2, H + 1.2), fmod(t * 6.0, 2.0) < 1.0)
			# roof team square
			M.dpoly(rp, T, [Vector3(-12.0, -7.6, H + 0.36), Vector3(-8.5, -7.6, H + 0.36), Vector3(-8.5, -5.2, H + 0.36), Vector3(-12.0, -5.2, H + 0.36)], TEAM, Vector3(0, 0, 1), true)
	else:
		# collapsed trusses
		var rp := M.part(S, 3, 0.0)
		for i in xs.size():
			var xx: float = xs[i]
			if i % 2 == 0:
				L.beam(rp, T, Vector3(xx, y0, 3.2), Vector3(xx + 1.5, y1 - 2.0, 0.4), 0.3, 0.5, L.rp(Color8(56, 50, 44)))
	if con < 0.85:
		return
	# ---- office / control block (-x, -y corner) two storeys, glazed control room facing the line
	var op := M.part(S, 2, -0.5)
	var oz := 6.0 if not ruin else 2.5
	L.bx(op, T, f0, -9.0, y0, -3.6, 0.2, oz, L.rp(WALL_D))
	if not ruin:
		L.glass(op, T, Vector3(-9.0 + 0.01, -7.4, 3.6), Vector3(-9.0 + 0.01, -3.9, 3.6), Vector3(-9.0 + 0.01, -3.9, 5.4), Vector3(-9.0 + 0.01, -7.4, 5.4), Vector3(1, 0, 0))
		L.glass(op, T, Vector3(f0 + 0.5, -3.59, 3.6), Vector3(-9.5, -3.59, 3.6), Vector3(-9.5, -3.59, 5.4), Vector3(f0 + 0.5, -3.59, 5.4), Vector3(0, 1, 0))
		for i in 4:
			M.dpx(op, T, Vector3(-9.0 + 0.02, -7.0 + i * 0.9, 4.4), CYAN, Vector3(1, 0, 0))
	# ---- assembly lines
	_line(S, T, 1, a)
	if lvl >= 3 or (lvl == 2 and up > 0.0):
		_line(S, T, 2, a, 1.0 if lvl >= 3 else _ramp01(up, 0.3, 1.0))
	# ---- level dressing
	var k2 := 1.0 if lvl >= 2 else (up if lvl == 1 else 0.0)
	var k3 := 1.0 if lvl >= 3 else (up if lvl == 2 else 0.0)
	_works_detail(S, T, a, lvl)
	_works_l2(S, T, a, k2)
	_works_l3(S, T, a, k3)
	_mast_works(S, T, a, lvl, up)
	if up > 0.0 and up < 1.0:
		_tower_crane(S, T, Vector3(-hx + 1.0, -hy + 1.0, 0.2), 24.0, up * 2.0)
		_scaffold(S, T, Vector3(f0 - 1.2, y0 - 1.2, 0.2), Vector3(f0 - 1.2, y1, 0.2), H + 3.0)
	# ---- damage
	match dmg:
		"damaged":
			_works_scorch(S, T, 0.6)
			_smoke(S, T, [Vector3(-6.0, -6.0, H + 0.5), Vector3(5.0, 7.5, H)], t, 1.2)
		"burning":
			_works_scorch(S, T, 0.8)
			_fires(S, T, [Vector3(-6.0, -6.0, H + 0.4), Vector3(4.0, -5.0, H + 0.4), Vector3(9.0, 7.5, H), Vector3(-11.0, -5.0, 6.2)], t, 1.4)
		"ruin":
			_works_scorch(S, T, 1.0, true)
			_rubble(S, T, f0, f1, y0, y1)
			_smoke(S, T, [Vector3(-4.0, 0.0, 2.0), Vector3(6.0, -4.0, 2.0)], t, 1.4)


static func _label(pt: Dictionary, T: Dictionary, p: Vector3, s: String, nl: Vector3) -> void:
	# tiny stencil bars standing in for lettering (reads as signage at game zoom)
	for i in s.length():
		if s[i] == " ":
			continue
		M.dline(pt, T, p + Vector3(i * 0.42, 0, 0), p + Vector3(i * 0.42, 0, 0.42), Color8(228, 228, 216), nl)


static func _door_wall(S: Array, T: Dictionary, xw: float, y0: float, y1: float, wz: float, lvl: int, door: float, door2: float, ruin: bool, up: float) -> void:
	var pt := M.part(S, 2, 1.0)
	var dz := 4.6
	var two := lvl >= 3 or up > 0.6
	var spans: Array = [[y0, -3.2], [0.0, 1.1], [4.3, y1 + 0.4]] if two else [[y0, 1.1], [4.3, y1 + 0.4]]
	for sp in spans:
		L.bx(pt, T, xw, xw + 0.5, float(sp[0]), float(sp[1]), 0.2, wz, L.rp(WALL_D), Vector3.ZERO, {"edge": false})
	# lintels over the door openings
	var doors: Array = [[1.1, 4.3, door]]
	if two:
		doors.append([-3.2, 0.0, door2])
	for d in doors:
		var ya := float(d[0])
		var yb := float(d[1])
		if wz > dz:
			L.bx(pt, T, xw, xw + 0.5, ya, yb, dz, wz, L.rp(WALL_D), Vector3.ZERO, {"edge": false})
		if ruin:
			continue
		var bz := 0.2 + (dz - 0.2) * float(d[2])     # roll-up door: bottom edge rises with the open fraction
		var dp := M.part(S, 2, 1.1)
		if bz < dz - 0.2 and wz >= dz:
			L.bx(dp, T, xw + 0.1, xw + 0.35, ya, yb, bz, dz, L.rp(Color8(110, 116, 104)), Vector3.ZERO, {"edge": false})
			var zz := bz + 0.3
			while zz < dz - 0.1:
				M.dline(dp, T, Vector3(xw + 0.36, ya + 0.1, zz), Vector3(xw + 0.36, yb - 0.1, zz), Color8(84, 90, 80), Vector3(1, 0, 0))
				zz += 0.35
		# hazard stripes on the jambs + door light
		for yy: float in [ya - 0.05, yb + 0.05]:
			for k in 6:
				M.dline(dp, T, Vector3(xw + 0.52, yy, 0.3 + k * 0.7), Vector3(xw + 0.52, yy, 0.6 + k * 0.7), YEL if k % 2 == 0 else DARK, Vector3(1, 0, 0))
		M.dpx(dp, T, Vector3(xw + 0.52, (ya + yb) * 0.5, dz + 0.3), CYAN if float(d[2]) > 0.5 else Color8(240, 160, 40), Vector3(1, 0, 0))


## One assembly line: conveyor, 3 stations of paired arms, scan arch, and (when a.line matches) the drone in build.
static func _line(S: Array, T: Dictionary, n: int, a: Dictionary, grow := 1.0) -> void:
	var ln: Dictionary = LINES[n]
	var y: float = ln.y
	var st: Array = ln.st
	var cf0: float = float(st[0]) - 3.0
	var cf1 := 13.2
	var pt := M.part(S, 1, 0.5)
	var z := 0.2 + 0.45 * grow
	L.bx(pt, T, cf0, cf0 + (cf1 - cf0) * grow, y - 1.35, y + 1.35, 0.2, z, L.rp(Color8(64, 68, 70)), Vector3.ZERO, {"edge": false})
	if grow < 1.0:
		return
	var D := 0.0
	var ln_a: Dictionary = a.get("line", {})
	var active := int(ln_a.get("n", 0)) == n
	var fr := int(ln_a.get("fr", -1)) if active else -1
	if active:
		D = fr * 0.3
	var rx := cf0 + 0.2 + fposmod(D, 0.5)
	while rx < cf1:
		M.dline(pt, T, Vector3(rx, y - 1.3, z + 0.004), Vector3(rx, y + 1.3, z + 0.004), Color8(96, 100, 102), Vector3(0, 0, 1))
		rx += 0.5
	for s: float in [-1.0, 1.0]:
		M.dline(pt, T, Vector3(cf0, y + s * 1.36, z - 0.1), Vector3(cf1, y + s * 1.36, z - 0.1), CYAN, Vector3(0, s, 0))
		M.dline(pt, T, Vector3(cf0, y + s * 1.6, 0.21), Vector3(cf1, y + s * 1.6, 0.21), YEL, Vector3(0, 0, 1))
	# station arms: rest pose unless this line is building
	for i in 3:
		var sf: float = st[i]
		var busy := active and fr >= i * 2 and fr <= i * 2 + 3
		var ph := float(fr - i * 2) / 3.0 if busy else 0.0
		for s: float in [-1.0, 1.0]:
			var s1 := 0.9 + (0.35 * sin(ph * PI) if busy else 0.0)
			var s2 := -1.7 - (0.5 * sin(ph * PI) if busy else 0.0)
			_arm(S, T, Vector3(sf, y + s * 1.85, 0.2), -s * PI * 0.5 + (0.25 * sin(ph * TAU) if busy else 0.0), s1, s2, 1.0)
	# scan arch
	var sf3: float = st[3]
	var ap := M.part(S, 2, 0.3)
	for s: float in [-1.0, 1.0]:
		L.bx(ap, T, sf3 - 0.2, sf3 + 0.2, y + s * 1.7 - 0.2, y + s * 1.7 + 0.2, 0.2, 3.4, L.rp(STEELB))
	L.bx(ap, T, sf3 - 0.25, sf3 + 0.25, y - 1.9, y + 1.9, 3.2, 3.6, L.rp(STEELB))
	if active and (fr == 6 or fr == 7):
		var sz := 0.8 + 2.4 * (0.25 if fr == 6 else 0.75)
		M.dline(ap, T, Vector3(sf3 + 0.3, y - 1.5, sz), Vector3(sf3 + 0.3, y + 1.5, sz), CYAN, Vector3(1, 0, 0))
		M.dline(ap, T, Vector3(sf3 + 0.32, y - 1.5, sz + 0.05), Vector3(sf3 + 0.32, y + 1.5, sz + 0.05), Color8(200, 250, 255), Vector3(1, 0, 0))
	if not active:
		return
	# the drone in build
	var id: String = ln_a.id
	var parts: Array
	var at := 0.0
	match fr:
		0, 1:
			parts = ["hull"]
			at = st[0]
		2, 3:
			parts = ["hull", "tracks"]
			at = lerpf(st[0], st[1], 0.6 if fr == 2 else 1.0)
		4, 5:
			parts = ["hull", "tracks"] if fr == 4 else ["hull", "tracks", "payload"]
			at = lerpf(st[1], st[2], 0.6 if fr == 4 else 1.0)
		6, 7:
			parts = ["hull", "tracks", "payload", "mast"]
			at = st[3]
		_:
			parts = ["hull", "tracks", "payload", "mast"]
			at = lerpf(st[3] + 1.5, 15.5, (fr - 8) / 3.0)
	var lift := 0.0 if fr >= 2 else 0.25            # chassis held on the jig before the tracks go on
	_drone(S, T, id, Vector3(at, y, z + lift), {"parts": parts, "D": D, "bob": 0.0})


static func _works_l2(S: Array, T: Dictionary, a: Dictionary, k: float) -> void:
	if k <= 0.0:
		return
	var t := f(a, "t")
	var H := 8.0
	var ruin := String(a.get("dmg", "")) == "ruin"
	var pt := M.part(S, 3, 0.4)
	# raised clerestory roof bay with louvres over the closed section
	var cz := H + 0.35 + 1.6 * _ramp01(k, 0.0, 0.6)
	if not ruin and cz > H + 0.5:
		L.bx(pt, T, -12.0, 8.0, -7.4, -5.0, H + 0.35, cz, L.rp(WALL_D), Vector3(0.0, 0.0, 0.2))
		var lx := -11.6
		while lx < 7.8:
			M.dline(pt, T, Vector3(lx, -4.99, H + 0.6), Vector3(lx, -4.99, cz - 0.2), DARK, Vector3(0, 1, 0))
			lx += 0.4
	# three cooling stacks outside the -x end
	var sz := 11.5 * _ramp01(k, 0.3, 1.0)
	for i in 3:
		var y := -6.0 + i * 3.0
		if sz > 0.3:
			L.cylz(pt, T, -15.3, y, 0.2, sz if not ruin else minf(sz, 3.0 + i), 0.55, L.rp(STEELB), 10)
			if not ruin and k >= 1.0:
				M.dline(pt, T, Vector3(-15.3 + 0.56, y, sz - 1.0), Vector3(-15.3 + 0.56, y, sz - 0.6), RED, Vector3(1, 0, 0))
	if k >= 1.0 and not ruin:
		_smoke(S, T, [Vector3(-15.3, -6.0, 11.8), Vector3(-15.3, 0.0, 11.8)], t, 0.8)


static func _works_l3(S: Array, T: Dictionary, a: Dictionary, k: float) -> void:
	if k <= 0.0:
		return
	var t := f(a, "t")
	var ruin := String(a.get("dmg", "")) == "ruin"
	var pt := M.part(S, 3, 0.6)
	# energy storage pods on the front apron (camera-facing long side; clear of the Bay, which attaches at +x)
	var n := int(3 * _ramp01(k, 0.0, 0.7) + 0.001)
	for i in n:
		var x := 2.2 + i * 2.6
		L.bx(pt, T, x, x + 2.2, 8.55, 9.95, 0.2, 2.4, L.rp(Color8(80, 88, 74)), Vector3(0.05, 0.05, 0.05))
		M.dline(pt, T, Vector3(x + 0.2, 9.96, 2.0), Vector3(x + 2.0, 9.96, 2.0), CYAN, Vector3(0, 1, 0))
		M.dpoly(pt, T, [Vector3(x + 0.25, 9.96, 0.6), Vector3(x + 0.95, 9.96, 0.6), Vector3(x + 0.95, 9.96, 1.4), Vector3(x + 0.25, 9.96, 1.4)], TEAM, Vector3(0, 1, 0), true)
		M.dpoly(pt, T, [Vector3(x + 1.5, 9.96, 0.8), Vector3(x + 1.8, 9.96, 1.1), Vector3(x + 1.5, 9.96, 1.4), Vector3(x + 1.2, 9.96, 1.1)], BOLL, Vector3(0, 1, 0))
		for j in 6:
			M.dline(pt, T, Vector3(x + 2.21, 8.7 + j * 0.2, 0.5), Vector3(x + 2.21, 8.7 + j * 0.2, 2.2), Color8(60, 66, 56), Vector3(1, 0, 0))
	# radar dome on the closed roof (-x, -y corner)
	if k >= 0.7 and not ruin:
		var H := 8.35
		L.cylz(pt, T, -11.0, -6.0, H, H + 1.2, 1.0, L.rp(STEELB), 12)
		L.cylz(pt, T, -11.0, -6.0, H + 1.2, H + 3.0, 1.5, L.rp(Color8(214, 218, 210)), 14, {}, 0.2)
		var R := M.sub(T, Vector3(-11.0, -6.0, H + 3.1), t * TAU)
		M.dline(pt, R, Vector3(0, 0, 0), Vector3(0.0, 0.0, 0.8), DARK, Vector3.ZERO)
		M.dline(pt, R, Vector3(-0.6, 0, 0.8), Vector3(0.6, 0, 0.8), DARK, Vector3.ZERO)


static func _mast_works(S: Array, T: Dictionary, a: Dictionary, lvl: int, up: float) -> void:
	if String(a.get("dmg", "")) == "ruin":
		return
	var t := f(a, "t")
	var big := lvl >= 2 or (lvl == 1 and up >= 1.0)
	var h := 14.0 if big else 11.0
	var pt := M.part(S, 4, 0.3)
	var b := Vector3(14.6, 9.1, 0.2)     # front corner: visible, and clear of the Bay that snaps to the +x end
	for s in [Vector2(-0.4, -0.4), Vector2(0.4, -0.4), Vector2(0.4, 0.4), Vector2(-0.4, 0.4)]:
		L.rod(pt, T, b + Vector3(s.x * 1.5, s.y * 1.5, 0), b + Vector3(s.x * 0.4, s.y * 0.4, h), 0.06, L.rp(STEELB))
	var z := 1.5
	while z < h:
		var w := lerpf(0.6, 0.16, z / h)
		M.dline(pt, T, b + Vector3(-w, -w, z), b + Vector3(w, w, z + 1.2), STEELB, Vector3.ZERO)
		z += 1.5
	var D := M.sub(T, b + Vector3(0, 0, h), t * TAU * (1.0 if big else 0.0))
	L.bx(pt, D, -0.3, 0.3, -0.9, 0.9, 0.0, 0.25, L.rp(Color8(210, 214, 206)))
	if big:
		L.cylf(pt, D, 0.3, 0.5, 0.9, 0.9, L.rp(Color8(200, 204, 196)), 12, {}, 0.3)
	_beacon(S, T, b + Vector3(0, 0, h + 0.6), fmod(t * 6.0 + 1.0, 2.0) < 1.0)


static func _works_scorch(S: Array, T: Dictionary, k: float, ruin := false) -> void:
	var pt := M.part(S, 5, 0.0)
	var c := Color(0.06, 0.05, 0.04, 0.35 + 0.4 * k)
	var rz := 0.22 if ruin else 8.8          # on the floor once the roof is gone
	M.dpoly(pt, T, [Vector3(-9.0, -7.6, rz), Vector3(-2.0, -7.6, rz), Vector3(-3.0, -4.0, rz), Vector3(-8.0, -4.5, rz)], c, Vector3(0, 0, 1))
	M.dpoly(pt, T, [Vector3(13.6, 2.0, 1.0), Vector3(13.6, 6.0, 1.0), Vector3(13.6, 5.0, 6.0), Vector3(13.6, 3.0, 5.0)], c, Vector3(1, 0, 0))


static func _rubble(S: Array, T: Dictionary, f0: float, f1: float, y0: float, y1: float) -> void:
	var pt := M.part(S, 2, 0.8)
	for i in 14:
		var x := lerpf(f0 + 1.0, f1 - 1.0, fmod(i * 0.618, 1.0))
		var y := lerpf(y0 + 1.0, y1 - 1.0, fmod(i * 0.377 + 0.2, 1.0))
		var s := 0.6 + fmod(i * 0.91, 1.0) * 1.2
		L.bx(pt, T, x - s, x + s, y - s * 0.6, y + s * 0.6, 0.2, 0.2 + s * 0.7, L.rp(Color8(74, 72, 66) if i % 3 else WALL_D), Vector3(s * 0.2, s * 0.3, s * 0.2))


# ------------------------------------------------------------------ UGV Bay
## a: lvl 1..2, con, up (second storey 0..1), t, dmg, doors 0..1, ramp 0..1, lift 0..1, hatch 0..1, arms phase.
static func bay(S: Array, T: Dictionary, a: Dictionary) -> void:
	var lvl := int(a.get("lvl", 1))
	var con := f(a, "con", 1.0)
	var up := f(a, "up")
	var t := f(a, "t")
	var dmg := String(a.get("dmg", ""))
	var ruin := dmg == "ruin"
	var hx: float = BAY.hx
	var hy: float = BAY.hy
	_slab(S, T, hx, hy, con)
	if con < 0.1:
		_tower_crane(S, T, Vector3(hx - 1.0, hy - 1.0, 0.2), 18.0, con * 3.0)
		return
	var H := 6.0
	var f0 := -7.5
	var f1 := 5.5
	var y0 := -9.0
	var y1 := 9.0
	var wz := H * _ramp01(con, 0.4, 0.7)
	var cz := H * _ramp01(con, 0.12, 0.4)
	if ruin:
		wz = 2.4
		cz = 2.8
	var cp := M.part(S, 1, 0.0)
	var x := f0
	while x <= f1 + 0.01:
		_col(cp, T, x, y0, 0.2, cz)
		_col(cp, T, x, y1, 0.2, cz if not ruin else 1.8)
		x += 3.25
	if wz > 0.05:
		var bw := M.part(S, 1, -1.0)
		L.bx(bw, T, f0, f1, y0 - 0.4, y0, 0.2, wz, L.rp(WALL), Vector3.ZERO, {"edge": false})
		# receiving wall (-x) toward the Works door: two openings matching the Works lines
		for sp in [[y0, -3.2], [0.0, 1.1], [4.3, y1]]:
			L.bx(bw, T, f0 - 0.4, f0, float(sp[0]), float(sp[1]), 0.2, wz, L.rp(WALL_D), Vector3.ZERO, {"edge": false})
		if wz > 4.6:
			L.bx(bw, T, f0 - 0.4, f0, -3.2, 4.3, 4.6, wz, L.rp(WALL_D), Vector3.ZERO, {"edge": false})
		# exit wall (+x) with two roll-up doors
		var k2w := 1.0 if lvl >= 2 else up
		_bay_doors(S, T, f1, y0, y1, wz, f(a, "doors"), ruin, k2w >= 0.4, f(a, "lg"))
		# open service side (+y): canopy columns only, low kerb
		L.bx(bw, T, f0, f1, y1, y1 + 0.3, 0.2, minf(wz, 0.6), L.rp(WALL))
		M.dline(bw, T, Vector3(f0 + 0.3, y1 + 0.31, 0.45), Vector3(f1 - 0.3, y1 + 0.31, 0.45), CYAN, Vector3(0, 1, 0))
		M.dpoly(bw, T, [Vector3(-5.0, y0 - 0.41, 1.0), Vector3(-1.0, y0 - 0.41, 1.0), Vector3(-1.0, y0 - 0.41, 2.6), Vector3(-5.0, y0 - 0.41, 2.6)], TEAM, Vector3(0, -1, 0), true)
	if con < 0.95:
		_scaffold(S, T, Vector3(f0, y1 + 1.0, 0.2), Vector3(f1 + 1.0, y1 + 1.0, 0.2), minf(H + 1.0, wz + 2.0))
		_tower_crane(S, T, Vector3(hx - 0.8, hy - 0.8, 0.2), 18.0, con * 3.0)
	if con < 0.7:
		return
	# roof
	if not ruin and con >= 0.85:
		var rp := M.part(S, 3, 0.0)
		L.bx(rp, T, f0 - 0.3, f1 + 0.3, y0 - 0.5, y1 + 0.5, H, H + 0.4, L.rp(ROOF))
		var deck := lvl >= 2 or up > 0.0
		for i in (0 if deck else 4):
			L.bx(rp, T, -6.0 + i * 3.0, -4.8 + i * 3.0, -6.0, -3.8, H + 0.4, H + 0.9, L.rp(STEELB))      # vents
			M.dpx(rp, T, Vector3(-5.4 + i * 3.0, -4.9, H + 0.91), DARK, Vector3(0, 0, 1))
		if not deck:
			M.dpoly(rp, T, [Vector3(-1.0, 2.0, H + 0.41), Vector3(3.0, 2.0, H + 0.41), Vector3(3.0, 6.5, H + 0.41), Vector3(-1.0, 6.5, H + 0.41)], Color8(60, 100, 120), Vector3(0, 0, 1))   # skylight
			_beacon(S, T, Vector3(f1 + 0.2, y0, H + 0.9), fmod(t * 6.0, 2.0) < 1.0)
	elif ruin:
		var rp := M.part(S, 3, 0.0)
		L.beam(rp, T, Vector3(f0, y0, 2.4), Vector3(f1, y1 - 3.0, 0.5), 0.3, 0.5, L.rp(Color8(56, 50, 44)))
	if con < 0.85:
		return
	# service lanes along the open side: gantry arms over two (four at L2) service spots + parked drones in storage
	var arms := f(a, "arms")
	var nsv := 4 if lvl >= 2 else 2
	for i in nsv:
		var sf := -5.5 + i * 3.0
		if not ruin:
			var gp := M.part(S, 2, 0.4)
			L.beam(gp, T, Vector3(sf, 5.0, H - 0.2), Vector3(sf, 8.6, H - 0.2), 0.25, 0.3, L.rp(YEL))
			var ph := fmod(arms + i * 0.35, 1.0)
			_arm(S, M.sub(T, Vector3(sf, 6.8, H - 0.4), 0.0, PI), Vector3.ZERO, 0.6 * sin(ph * TAU), 0.9 + 0.25 * sin(ph * TAU), -1.6 - 0.3 * cos(ph * TAU), 0.8)
	if not ruin:
		var park: Array = [["a_ugv_l_picket", Vector3(-5.5, 6.8, 0.2)], ["a_ugv_m_skyward", Vector3(-2.5, 6.8, 0.2)], ["a_ugv_l_breaker", Vector3(-4.6, -5.5, 0.2)], ["a_ugv_h_breaker", Vector3(-1.6, -6.3, 0.2)], ["a_ugv_m_picket", Vector3(-1.0, 2.6, 0.2)]]
		for pk in park:
			var hatch := arms > 0.0 and (pk[0] as String) in ["a_ugv_l_picket", "a_ugv_m_skyward"]
			_drone(S, T, pk[0], pk[1], {"hatch": 0.8 if hatch else 0.0, "scan": t})
	# apron: launch ramp (L2) and tunnel hatch (L2)
	_bay_apron(S, T, f1, lvl, a)
	_bay_detail(S, T, a, lvl)
	# second storey (L2): deck structure on the roof + vehicle lift tower
	var k2 := 1.0 if lvl >= 2 else up
	if k2 > 0.0 and not ruin:
		_bay_l2(S, T, a, k2, f0, f1, y0, y1, H)
	if up > 0.0 and up < 1.0:
		_tower_crane(S, T, Vector3(hx - 0.8, -hy + 0.8, 0.2), 20.0, up * 2.0)
		_scaffold(S, T, Vector3(f0, y1 + 0.8, H), Vector3(f1, y1 + 0.8, H), 5.5)
	match dmg:
		"damaged":
			_smoke(S, T, [Vector3(-3.0, -4.0, H + 0.5)], t, 1.0)
		"burning":
			_fires(S, T, [Vector3(-3.0, -4.0, H + 0.4), Vector3(2.0, 6.0, H), Vector3(-6.0, 3.0, 2.0)], t, 1.2)
		"ruin":
			_rubble(S, T, f0, f1, y0, y1)
			_smoke(S, T, [Vector3(-2.0, 0.0, 2.0)], t, 1.2)


static func _bay_doors(S: Array, T: Dictionary, xw: float, y0: float, y1: float, wz: float, door: float, ruin: bool, lift := false, lg := 0.0) -> void:
	var pt := M.part(S, 2, 1.0)
	var dz := 4.2
	var spans: Array = [[y0, -8.9], [-5.3, -3.4], [0.0, 1.0], [4.4, y1]] if lift else [[y0, -3.4], [0.0, 1.0], [4.4, y1]]
	for sp in spans:
		L.bx(pt, T, xw, xw + 0.4, float(sp[0]), float(sp[1]), 0.2, wz, L.rp(WALL_D), Vector3.ZERO, {"edge": false})
	if lift and not ruin:
		# the lift's apron-side landing door (through-car: drones drive straight on from the apron / tunnel hatch).
		# Open-mesh roller grille + glazed transom, so the car can be seen in the shaft at every point of the ride.
		var STG := Color8(120, 126, 130)
		var GLS := Color8(150, 196, 214)
		if wz > dz:
			for zb: float in [dz, wz - 0.15]:
				L.bx(pt, T, xw, xw + 0.4, -8.9, -5.3, zb, zb + 0.15, L.rp(STG), Vector3.ZERO, {"edge": false})
			for yb: float in [-7.7, -6.5]:
				L.bx(pt, T, xw + 0.1, xw + 0.3, yb - 0.06, yb + 0.06, dz, wz, L.rp(STG), Vector3.ZERO, {"edge": false})
			for q in 3:
				var yy := -8.7 + q * 1.2
				M.dline(pt, T, Vector3(xw + 0.31, yy, dz + 0.5), Vector3(xw + 0.31, yy + 0.45, minf(wz - 0.3, dz + 1.6)), GLS, Vector3(1, 0, 0))
		var bz := 0.2 + (dz - 0.2) * lg
		if bz < dz - 0.2 and wz >= dz:
			L.bx(pt, T, xw + 0.1, xw + 0.3, -8.9, -5.3, bz, bz + 0.18, L.rp(Color8(96, 110, 118)), Vector3.ZERO, {"edge": false})
			var zz := bz + 0.4
			while zz < dz - 0.05:
				M.dline(pt, T, Vector3(xw + 0.31, -8.85, zz), Vector3(xw + 0.31, -5.35, zz), Color8(88, 100, 108), Vector3(1, 0, 0))
				zz += 0.4
			for q in 9:
				var yy := -8.85 + q * 0.4375
				M.dline(pt, T, Vector3(xw + 0.31, yy, bz + 0.18), Vector3(xw + 0.31, yy, dz), Color8(88, 100, 108), Vector3(1, 0, 0))
		for k in 5:
			M.dline(pt, T, Vector3(xw + 0.42, -8.95, 0.3 + k * 0.75), Vector3(xw + 0.42, -8.95, 0.65 + k * 0.75), YEL if k % 2 == 0 else DARK, Vector3(1, 0, 0))
			M.dline(pt, T, Vector3(xw + 0.42, -5.25, 0.3 + k * 0.75), Vector3(xw + 0.42, -5.25, 0.65 + k * 0.75), YEL if k % 2 == 0 else DARK, Vector3(1, 0, 0))
		_label(pt, T, Vector3(xw + 0.42, -8.4, dz + 0.35), "LIFT", Vector3(1, 0, 0))
	for d in [[-3.4, 0.0], [1.0, 4.4]]:
		var ya := float(d[0])
		var yb := float(d[1])
		if wz > dz:
			L.bx(pt, T, xw, xw + 0.4, ya, yb, dz, wz, L.rp(WALL_D), Vector3.ZERO, {"edge": false})
		if ruin:
			continue
		var bz := 0.2 + (dz - 0.2) * door
		if bz < dz - 0.2 and wz >= dz:
			L.bx(pt, T, xw + 0.08, xw + 0.3, ya, yb, bz, dz, L.rp(Color8(110, 116, 104)), Vector3.ZERO, {"edge": false})
			var zz := bz + 0.3
			while zz < dz - 0.1:
				M.dline(pt, T, Vector3(xw + 0.31, ya + 0.1, zz), Vector3(xw + 0.31, yb - 0.1, zz), Color8(84, 90, 80), Vector3(1, 0, 0))
				zz += 0.35
		for k in 5:
			M.dline(pt, T, Vector3(xw + 0.42, ya - 0.05, 0.3 + k * 0.75), Vector3(xw + 0.42, ya - 0.05, 0.65 + k * 0.75), YEL if k % 2 == 0 else DARK, Vector3(1, 0, 0))
		M.dpx(pt, T, Vector3(xw + 0.42, (ya + yb) * 0.5, dz + 0.3), CYAN if door > 0.5 else Color8(240, 160, 40), Vector3(1, 0, 0))


static func _bay_apron(S: Array, T: Dictionary, f1: float, lvl: int, a: Dictionary) -> void:
	var ruin := String(a.get("dmg", "")) == "ruin"
	var pt := M.part(S, 1, 0.8)
	# lane arrows on the apron
	for y: float in [-1.7, 2.7]:
		M.dpoly(pt, T, [Vector3(f1 + 0.8, y - 0.5, 0.21), Vector3(f1 + 1.8, y, 0.21), Vector3(f1 + 0.8, y + 0.5, 0.21)], YEL, Vector3(0, 0, 1))
	if lvl < 2 or ruin:
		return
	# launch ramp: slides out of the lane 2 door sill and tilts up (owner I6: ramp launch / speed burst)
	var r := f(a, "ramp")
	var rp := M.part(S, 1, 0.9)
	var x0 := f1 + 0.4
	var x1 := x0 + 2.2 * r
	if r > 0.05:
		var tilt := 0.6 * r
		M.face(rp, T, [Vector3(x0, -3.2, 0.25), Vector3(x1, -3.2, 0.25 + tilt), Vector3(x1, -0.2, 0.25 + tilt), Vector3(x0, -0.2, 0.25)], Vector3((x0 + x1) * 0.5, -1.7, -1.0), L.rp(STEELB))
		for s: float in [-2.8, -0.6]:
			M.dline(rp, T, Vector3(x0, s, 0.26), Vector3(x1, s, 0.26 + tilt), YEL, Vector3(0, 0, 1))
		M.dline(rp, T, Vector3(x1, -3.1, 0.26 + tilt), Vector3(x1, -0.3, 0.26 + tilt), CYAN, Vector3(0, 0, 1))
	# tunnel hatch (UNDERSTRIKE / rally tunnel deploy): two leaves sliding apart, ramp mouth with cyan edge lights
	var h := f(a, "hatch")
	var hp := M.part(S, 1, 0.85)
	var hx0 := f1 + 0.5
	var hx1 := f1 + 2.3
	var hy0 := -9.2
	var hy1 := -5.4
	M.dpoly(hp, T, [Vector3(hx0, hy0, 0.205), Vector3(hx1, hy0, 0.205), Vector3(hx1, hy1, 0.205), Vector3(hx0, hy1, 0.205)], Color8(16, 18, 18), Vector3(0, 0, 1))
	for i in 4:
		var yy := lerpf(hy0 + 0.2, hy1 - 0.2, i / 3.0)
		M.dpx(hp, T, Vector3(hx0 + 0.1, yy, 0.21), CYAN, Vector3(0, 0, 1))
		M.dpx(hp, T, Vector3(hx1 - 0.1, yy, 0.21), CYAN, Vector3(0, 0, 1))
	var mid := (hy0 + hy1) * 0.5
	var gap := (hy1 - hy0) * 0.5 * h
	L.bx(hp, T, hx0, hx1, hy0 - gap * 0.6, mid - gap, 0.2, 0.34, L.rp(Color8(96, 100, 90)))
	L.bx(hp, T, hx0, hx1, mid + gap, hy1 + gap * 0.6, 0.2, 0.34, L.rp(Color8(96, 100, 90)))
	for yy: float in [hy0 - gap * 0.6, hy1 + gap * 0.6]:
		M.dline(hp, T, Vector3(hx0, yy, 0.35), Vector3(hx1, yy, 0.35), YEL, Vector3(0, 0, 1))


## Bay L2 (owner 2026-12-10, I16: "the lift to second story needs a complete redesign - better functionality and
## design as well as efficiently capable + an open lift door for the UGVs to drive through on the second story
## (second story should have room for as many UGVs as possible inside (the smaller ones))").
## Upper storey = an open-sided parking deck (parking-garage style: walls on the two far sides, columns + 1 m parapet
## on the camera sides). 32 nose-out bays for L-class drones (1.5 m wide x 1.8 m deep; an L hull is 1.6 x 1.3 m) in
## four columns off two drive aisles (2.4 m: a skid-steer drone pivots on the spot, diagonal ~2.1 m), every bay with
## direct aisle access (no tandem parking). M/H hulls do not fit a deck bay and keep to the 12 ground-floor slots.
## Lift = an enclosed steel hoistway inside the footprint at the exit-wall corner (x 1.6..5.5, y -9..-5.2):
## 3.5 x 3.4 m car with a 3.2 m turntable floor, so drones board from the apron/tunnel side (+x door) or from inside
## the bay (-x door) and leave the car nose-first through the deck door; 2 L or 1 M per trip. Twin guide rails,
## counterweight, roof machine room, glazed outer face, light curtains, call panels, and a 3.1 m bi-parting upper
## landing door on the camera-facing +y face that opens straight onto the deck's landing and spine aisle.
const LIFT := {"x0": 1.6, "x1": 5.5, "y0": -9.0, "y1": -5.2}
const PARK_IDS := ["a_ugv_l_picket", "a_ugv_l_skyward", "a_ugv_l_breaker"]
## Deck bay columns: [centre x, y start, bay count, yaw (0 = nose +x)].
const DECK_COLS := [[4.35, -1.3, 5, PI], [0.15, -5.2, 7, 0.0], [-1.65, -8.6, 9, PI], [-5.85, -8.6, 11, 0.0]]
const BAY_W := 1.5
const BAY_D := 1.8

## Lift ride, 6 frames: two light drones that drove on from the apron (facing -x) ride up while the turntable swings
## them to face the deck door, the door opens and they drive off onto the landing. Play reversed for a ride down.
const LIFT_RIDE := [
	{"lvl": 2, "lift": 0.0, "lg": 1.0, "lu": 0.0, "rot": 0.0, "cargo": ["a_ugv_l_picket", "a_ugv_l_breaker"]},
	{"lvl": 2, "lift": 0.0, "lg": 0.0, "lu": 0.0, "rot": 0.0, "cargo": ["a_ugv_l_picket", "a_ugv_l_breaker"]},
	{"lvl": 2, "lift": 0.35, "lg": 0.0, "lu": 0.0, "rot": 0.5, "cargo": ["a_ugv_l_picket", "a_ugv_l_breaker"]},
	{"lvl": 2, "lift": 0.7, "lg": 0.0, "lu": 0.0, "rot": 1.0, "cargo": ["a_ugv_l_picket", "a_ugv_l_breaker"]},
	{"lvl": 2, "lift": 1.0, "lg": 0.0, "lu": 0.0, "rot": 1.0, "cargo": ["a_ugv_l_picket", "a_ugv_l_breaker"]},
	{"lvl": 2, "lift": 1.0, "lg": 0.0, "lu": 1.0, "rot": 1.0, "cargo": ["a_ugv_l_picket", "a_ugv_l_breaker"], "cargo_d": 2.2},
]


static func deck_bays() -> Array:
	var out: Array = []
	for c in DECK_COLS:
		for i in int(c[2]):
			out.append([Vector2(float(c[0]), float(c[1]) + BAY_W * (i + 0.5)), float(c[3])])
	return out


static func _quad(pt: Dictionary, T: Dictionary, x0: float, x1: float, y0: float, y1: float, z: float, col: Color) -> void:
	M.dpoly(pt, T, [Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(x1, y1, z), Vector3(x0, y1, z)], col, Vector3(0, 0, 1))


static func _bay_l2(S: Array, T: Dictionary, a: Dictionary, k: float, f0: float, f1: float, y0: float, y1: float, H: float) -> void:
	var t := f(a, "t")
	var D0 := H + 0.4                    # deck floor (top of the ground-floor roof slab)
	var CH := 3.6                        # clear height
	var RZ := D0 + CH                    # underside of the deck roof
	var g := _ramp01(k, 0.0, 0.55)
	var rk := _ramp01(k, 0.55, 0.85)
	var pt := M.part(S, 3, 0.5)
	var wz := D0 + CH * g
	# ---- deck floor: aisles (darker), landing hatch, queue box, bay lines, direction arrows, service niche
	if k >= 0.2:
		var fl := M.part(S, 3, 0.2)
		var AS := Color8(74, 76, 74)
		var z := D0 + 0.004
		_quad(fl, T, -4.95, -2.55, -8.6, 6.2, z, AS)              # aisle W
		_quad(fl, T, -4.95, 5.25, 6.2, 8.6, z, AS)                # cross aisle X
		_quad(fl, T, 1.05, 3.45, -5.2, 6.2, z, AS)                # spine S
		_quad(fl, T, 1.05, 5.25, -5.2, -2.8, z, AS)               # lift landing
		var z2 := D0 + 0.006
		for q in 9:                                               # landing hatching
			var xx := 1.3 + q * 0.45
			M.dline(fl, T, Vector3(xx, -5.15, z2), Vector3(xx - 0.25, -2.85, z2), YEL if q % 2 == 0 else DARK, Vector3(0, 0, 1))
		for e in [[3.45, -2.8, 5.25, -2.8], [5.25, -2.8, 5.25, -1.3], [5.25, -1.3, 3.45, -1.3], [3.45, -1.3, 3.45, -2.8]]:
			M.dline(fl, T, Vector3(e[0], e[1], z2), Vector3(e[2], e[3], z2), YEL, Vector3(0, 0, 1))   # queue box
		M.dline(fl, T, Vector3(3.45, -2.8, z2), Vector3(5.25, -1.3, z2), YEL, Vector3(0, 0, 1))
		for c in [[2.25, -1.0, PI * 0.5], [2.25, 3.0, PI * 0.5], [0.0, 7.4, PI], [-3.75, 3.0, -PI * 0.5], [-3.75, -3.0, -PI * 0.5]]:
			var d := Vector3(cos(float(c[2])), sin(float(c[2])), 0)
			var n := Vector3(-d.y, d.x, 0)
			var p := Vector3(float(c[0]), float(c[1]), z2)
			M.dpoly(fl, T, [p - d * 0.4 - n * 0.4, p + d * 0.45, p - d * 0.4 + n * 0.4, p - d * 0.15], Color8(226, 226, 214), Vector3(0, 0, 1))
		var W8 := Color8(226, 226, 214)
		for c in DECK_COLS:
			var cx: float = c[0]
			var ys: float = c[1]
			var nb: int = c[2]
			var xa := cx - BAY_D * 0.5
			var xb := cx + BAY_D * 0.5
			for i in nb + 1:
				M.dline(fl, T, Vector3(xa, ys + i * BAY_W, z2), Vector3(xb, ys + i * BAY_W, z2), W8, Vector3(0, 0, 1))
			var back := xa if float(c[3]) == 0.0 else xb
			M.dline(fl, T, Vector3(back, ys, z2), Vector3(back, ys + nb * BAY_W, z2), W8, Vector3(0, 0, 1))
		# service niche beside the shaft: twin fast chargers + battery cabinet
		L.bx(fl, T, -0.6, 0.6, -8.9, -8.3, D0, D0 + 1.6, L.rp(Color8(70, 76, 80)), Vector3.ZERO, {"edge": false})
		for q in 3:
			M.dpx(fl, T, Vector3(-0.4 + q * 0.4, -8.29, D0 + 1.2), CYAN if fmod(t * 3.0 + q, 2.0) < 1.4 else Color8(240, 160, 40), Vector3(0, 1, 0))
		for cx: float in [0.9, 1.35]:
			L.bx(fl, T, cx - 0.15, cx + 0.15, -8.6, -8.3, D0, D0 + 1.1, L.rp(Color8(80, 90, 96)))
			M.dpx(fl, T, Vector3(cx, -8.29, D0 + 0.9), CYAN, Vector3(0, 1, 0))
	# ---- far walls (-x, -y), columns + parapets on the camera sides, roof slab with soffit lights
	if g > 0.0:
		L.bx(pt, T, f0, f1, y0 - 0.4, y0, D0, wz, L.rp(WALL), Vector3.ZERO, {"edge": false})
		L.bx(pt, T, f0 - 0.4, f0, y0 - 0.4, y1, D0, wz, L.rp(WALL_D), Vector3.ZERO, {"edge": false})
		_ribs_y(pt, T, y0 - 0.405, f0, f1, D0 + 0.3, wz - 0.2, Vector3(0, -1, 0), Color8(76, 82, 70))
		var cp := M.part(S, 3, 0.55)
		var yy := -1.5
		while yy <= y1 + 0.01:
			_col(cp, T, f1 - 0.1, yy, D0, wz, 0.3)
			yy += 3.5
		var xx := f0
		while xx <= f1 + 0.01:
			_col(cp, T, xx, y1 - 0.1, D0, wz, 0.3)
			xx += 3.25
		var pz := D0 + minf(1.0, CH * g)
		L.bx(cp, T, f1 - 0.25, f1 + 0.05, -5.2, y1, D0, pz, L.rp(WALL))
		L.bx(cp, T, f0, 3.9, y1 - 0.25, y1 + 0.05, D0, pz, L.rp(WALL))          # gap at the stair landing
		M.dline(cp, T, Vector3(f1 + 0.06, -5.0, pz - 0.2), Vector3(f1 + 0.06, y1 - 0.2, pz - 0.2), CYAN, Vector3(1, 0, 0))
		M.dline(cp, T, Vector3(f0 + 0.2, y1 + 0.06, pz - 0.2), Vector3(3.8, y1 + 0.06, pz - 0.2), CYAN, Vector3(0, 1, 0))
		_ribs_y(cp, T, y1 + 0.055, f0, 3.9, D0 + 0.1, pz - 0.05, Vector3(0, 1, 0), Color8(76, 82, 70))
	if rk > 0.0:
		var rp := M.part(S, 4, 0.0)
		var xr := f0 - 0.3 + (f1 + 0.6 - f0) * rk
		L.bx(rp, T, f0 - 0.3, xr, y0 - 0.5, y1 + 0.3, RZ, RZ + 0.4, L.rp(ROOF))
		if rk >= 1.0:
			M.dpoly(rp, T, [Vector3(f1 + 0.31, -3.6, RZ + 0.05), Vector3(f1 + 0.31, 0.4, RZ + 0.05), Vector3(f1 + 0.31, 0.4, RZ + 0.35), Vector3(f1 + 0.31, -3.6, RZ + 0.35)], TEAM, Vector3(1, 0, 0), true)
			_label(rp, T, Vector3(f1 + 0.31, 1.2, RZ + 0.02), "UGV BAY", Vector3(1, 0, 0))
			var lx := f0 + 1.0
			while lx < f1:
				M.dpx(rp, T, Vector3(lx, y1 - 0.4, RZ - 0.02), Color8(250, 246, 220), Vector3(0, 0, -1))
				lx += 2.0
	# ---- parked light drones, nose-out in their bays (a few left free: the deck is shown busy, not full)
	if k >= 1.0:
		var bays := deck_bays()
		for b in bays.size():
			if b in [2, 9, 17, 26]:
				continue
			var c: Vector2 = bays[b][0]
			_drone(S, T, PARK_IDS[b % 3], Vector3(c.x, c.y, D0), {"scan": fmod(t + b * 0.13, 1.0)}, float(bays[b][1]))
	_bay_lift(S, T, a, k, H, D0, RZ + 0.4)


## The lift. a.lift 0..1 = car at ground..deck, a.lg = apron-side ground door open (drawn in _bay_doors),
## a.lu = deck landing door open (default 1: idle shows the car parked up with the door open), a.rot = turntable
## 0 (cargo facing -x, as boarded from the apron) .. 1 (facing +y, the deck door), a.cargo = drone ids riding,
## a.cargo_d = how far the cargo has driven out through the deck door.
static func _bay_lift(S: Array, T: Dictionary, a: Dictionary, k: float, H: float, D0: float, top: float) -> void:
	var x0: float = LIFT.x0
	var x1: float = LIFT.x1
	var y0: float = LIFT.y0
	var y1: float = LIFT.y1
	var g := _ramp01(k, 0.0, 0.6)
	var lp := M.part(S, 4, 0.25)
	var cz_top := 0.2 + (top + 1.2 - 0.2) * g
	var STL := Color8(120, 126, 130)
	for c in [[x0 + 0.15, y0 + 0.15], [x1 - 0.15, y0 + 0.15], [x1 - 0.15, y1 - 0.15], [x0 + 0.15, y1 - 0.15]]:
		L.bx(lp, T, float(c[0]) - 0.15, float(c[0]) + 0.15, float(c[1]) - 0.15, float(c[1]) + 0.15, 0.2, cz_top, L.rp(STL), Vector3.ZERO, {"edge": false})
	if k < 1.0:
		return
	var lift := f(a, "lift", 1.0)
	var lu := f(a, "lu", 1.0)
	var rot := f(a, "rot", 1.0)
	var lg := f(a, "lg", 0.0)
	var GL := Color8(150, 196, 214)
	var dw := M.part(S, 3, 0.35)
	# ground: -x face (inside the bay) roll-up door + header, +y face solid with a hazard band (faces the open side)
	var bz := 0.2 + 3.8 * f(a, "li", 0.0)
	if bz < 3.8:
		L.bx(dw, T, x0, x0 + 0.12, y0 + 0.3, y1 - 0.3, bz, 4.0, L.rp(Color8(96, 110, 118)), Vector3.ZERO, {"edge": false})
	L.bx(dw, T, x0, x0 + 0.12, y0 + 0.3, y1 - 0.3, 4.0, D0 - 0.4, L.rp(WALL_D), Vector3.ZERO, {"edge": false})
	L.bx(dw, T, x0 + 0.3, x1 - 0.3, y1 - 0.15, y1, 0.2, H, L.rp(WALL_D), Vector3.ZERO, {"edge": false})
	for q in 8:
		M.dline(dw, T, Vector3(x0 + 0.4 + q * 0.42, y1 + 0.01, 0.4), Vector3(x0 + 0.6 + q * 0.42, y1 + 0.01, 0.9), YEL if q % 2 == 0 else DARK, Vector3(0, 1, 0))
	_label(dw, T, Vector3(x0 + 1.0, y1 + 0.01, 2.6), "LIFT", Vector3(0, 1, 0))
	# deck level, +y face: a framed portal (2.7 m wide x 2.6 m clear: takes an H hull) with striped jambs, lit header,
	# bi-parting leaves that retract into the jamb pockets, light curtains and a READY / HOLD status bar
	var dx0 := 2.2
	var dx1 := 4.9
	var dh := 2.6
	L.bx(dw, T, x0 + 0.3, dx0, y1 - 0.15, y1, D0, top - 0.4, L.rp(WALL_D), Vector3.ZERO, {"edge": false})
	L.bx(dw, T, dx1, x1 - 0.3, y1 - 0.15, y1, D0, top - 0.4, L.rp(WALL_D), Vector3.ZERO, {"edge": false})
	L.bx(dw, T, dx0, dx1, y1 - 0.15, y1, D0 + dh, top - 0.4, L.rp(WALL_D), Vector3.ZERO, {"edge": false})
	for jx: Array in [[dx0 - 0.35, dx0], [dx1, dx1 + 0.35]]:          # proud steel portal frame
		L.bx(dw, T, float(jx[0]), float(jx[1]), y1, y1 + 0.12, D0, D0 + dh + 0.35, L.rp(STL), Vector3.ZERO, {"edge": false})
		var q := 0
		var zz := D0 + 0.1
		while zz < D0 + dh:
			M.dline(dw, T, Vector3(float(jx[0]) + 0.02, y1 + 0.13, zz), Vector3(float(jx[1]) - 0.02, y1 + 0.13, zz + 0.3), YEL if q % 2 == 0 else DARK, Vector3(0, 1, 0))
			zz += 0.32
			q += 1
	L.bx(dw, T, dx0 - 0.35, dx1 + 0.35, y1, y1 + 0.12, D0 + dh, D0 + dh + 0.35, L.rp(STL), Vector3.ZERO, {"edge": false})
	var half := (dx1 - dx0) * 0.5
	var leaf := half * (1.0 - lu)
	if leaf > 0.05:
		for e0: float in [dx0, dx1]:
			var e1 := e0 + leaf if e0 == dx0 else e0 - leaf
			# closed = dark steel leaves with hazard chevrons: reads clearly against the lit open state
			L.bx(dw, T, minf(e0, e1), maxf(e0, e1), y1 - 0.12, y1 - 0.02, D0, D0 + dh, L.rp(Color8(66, 74, 80)), Vector3.ZERO, {"edge": false})
			var qz := D0 + 0.4
			var qi := 0
			while qz < D0 + dh - 0.3:
				M.dline(dw, T, Vector3(minf(e0, e1) + 0.05, y1 - 0.01, qz), Vector3(maxf(e0, e1) - 0.05, y1 - 0.01, qz + 0.35), YEL if qi % 2 == 0 else DARK, Vector3(0, 1, 0))
				qz += 0.5
				qi += 1
			M.dline(dw, T, Vector3(e1, y1 + 0.01, D0 + 0.1), Vector3(e1, y1 + 0.01, D0 + dh - 0.1), YEL, Vector3(0, 1, 0))
	for xx: float in [dx0 + 0.02, dx1 - 0.02]:
		for q in 5:
			M.dpx(dw, T, Vector3(xx, y1 + 0.01, D0 + 0.3 + q * 0.45), RED, Vector3(0, 1, 0))
	var ready := lu > 0.5 and lift >= 0.99
	M.dpoly(dw, T, [Vector3(dx0, y1 + 0.13, D0 + dh + 0.1), Vector3(dx1, y1 + 0.13, D0 + dh + 0.1), Vector3(dx1, y1 + 0.13, D0 + dh + 0.25), Vector3(dx0, y1 + 0.13, D0 + dh + 0.25)],
		Color8(80, 230, 90) if ready else Color8(220, 56, 44), Vector3(0, 1, 0))
	_label(dw, T, Vector3(dx0 + 0.6, y1 + 0.01, D0 + dh + 0.45), "LIFT", Vector3(0, 1, 0))
	# lit shaft interior at deck level (pale walls + light pool) so the open portal reads as a lit opening, not a gap
	var LIT := Color8(206, 210, 200)
	M.dpoly(dw, T, [Vector3(x0 + 0.3, y0 + 0.02, D0), Vector3(x1 - 0.3, y0 + 0.02, D0), Vector3(x1 - 0.3, y0 + 0.02, top - 0.4), Vector3(x0 + 0.3, y0 + 0.02, top - 0.4)], LIT, Vector3(0, 1, 0))
	M.dpoly(dw, T, [Vector3(x0 + 0.13, y0 + 0.3, D0), Vector3(x0 + 0.13, y1 - 0.15, D0), Vector3(x0 + 0.13, y1 - 0.15, top - 0.4), Vector3(x0 + 0.13, y0 + 0.3, top - 0.4)], Color8(184, 188, 180), Vector3(1, 0, 0))
	for e in [dx0 - 0.36, dx1 + 0.36]:
		M.dline(dw, T, Vector3(e, y1 + 0.13, D0), Vector3(e, y1 + 0.13, D0 + dh + 0.35), CYAN, Vector3(0, 1, 0))
		for zz: float in [D0 + 1.1, D0 + 1.35]:
			M.dpx(dw, T, Vector3(e + (0.17 if e < 3.5 else -0.17), y1 + 0.14, zz), Color8(80, 230, 90) if ready else Color8(220, 56, 44), Vector3(0, 1, 0))
	# lit car interior: strip light under the header so the open door reads as a lit opening
	M.dline(dw, T, Vector3(dx0 + 0.1, y1 - 0.2, D0 + dh - 0.05), Vector3(dx1 - 0.1, y1 - 0.2, D0 + dh - 0.05), Color8(250, 246, 220), Vector3(0, 0, -1))
	L.bx(dw, T, x0 + 0.35, x0 + 0.7, y1, y1 + 0.12, D0 + 1.0, D0 + 1.6, L.rp(Color8(70, 76, 80)))
	M.dpx(dw, T, Vector3(x0 + 0.52, y1 + 0.13, D0 + 1.35), CYAN, Vector3(0, 1, 0))
	# deck level, +x face (outside wall): glazed so the car reads from outside; mullions + girts + glints
	var gx := x1 + 0.02
	for z: float in [D0, D0 + 1.9, top - 0.4]:
		L.beam(lp, T, Vector3(gx, y0 + 0.15, z), Vector3(gx, y1 - 0.15, z), 0.14, 0.16, L.rp(STL))
	for yy: float in [-7.8, -6.5]:
		L.beam(lp, T, Vector3(gx, yy, D0), Vector3(gx, yy, top - 0.4), 0.1, 0.1, L.rp(STL))
	for q in 3:
		var yy := y0 + 0.6 + q * 1.25
		M.dline(lp, T, Vector3(gx + 0.08, yy, D0 + 0.5), Vector3(gx + 0.08, yy + 0.5, D0 + 1.4), GL, Vector3(1, 0, 0))
		M.dline(lp, T, Vector3(gx + 0.08, yy, D0 + 2.3), Vector3(gx + 0.08, yy + 0.5, D0 + 3.2), GL, Vector3(1, 0, 0))
	# guide rails on the far face
	for rx: float in [2.6, 4.5]:
		M.dline(lp, T, Vector3(rx, y0 + 0.31, 0.3), Vector3(rx, y0 + 0.31, top), DARK, Vector3(0, 1, 0))
	# machine room on the roof
	var mr := M.part(S, 5, 0.1)
	L.bx(mr, T, x0 + 0.2, x1 - 0.2, y0 + 0.4, y1 - 0.4, top, top + 1.2, L.rp(Color8(96, 102, 104)), Vector3(0.05, 0.05, 0.05))
	for q in 5:
		M.dline(mr, T, Vector3(x1 - 0.19, y0 + 0.8 + q * 0.5, top + 0.3), Vector3(x1 - 0.19, y0 + 0.8 + q * 0.5, top + 0.9), DARK, Vector3(1, 0, 0))
	_label(mr, T, Vector3(x0 + 0.5, y1 - 0.39, top + 0.45), "LIFT", Vector3(0, 1, 0))
	M.dpx(mr, T, Vector3(x0 + 2.4, y1 - 0.39, top + 1.0), Color8(80, 230, 90) if lift >= 0.99 or lift <= 0.01 else Color8(240, 160, 40), Vector3(0, 1, 0))
	# car: deck slab, turntable ring + direction tick, rail on the back edge, LED edge on the door side
	var cz := 0.25 + (D0 - 0.25) * lift
	var cp := M.part(S, 3, 0.3)
	var ccx := (x0 + x1) * 0.5
	var ccy := (y0 + y1) * 0.5
	L.bx(cp, T, x0 + 0.2, x1 - 0.2, y0 + 0.35, y1 - 0.2, cz - 0.3, cz, L.rp(Color8(150, 156, 152)), Vector3.ZERO, {"edge": false})
	var ang := PI - PI * 0.5 * rot
	for q in 24:
		var a0 := TAU * q / 24.0
		var a1 := TAU * (q + 1) / 24.0
		M.dline(cp, T, Vector3(ccx + cos(a0) * 1.6, ccy + sin(a0) * 1.6, cz + 0.01), Vector3(ccx + cos(a1) * 1.6, ccy + sin(a1) * 1.6, cz + 0.01), BOLL if q % 2 == 0 else DARK, Vector3(0, 0, 1))
	M.dline(cp, T, Vector3(ccx, ccy, cz + 0.012), Vector3(ccx + cos(ang) * 1.5, ccy + sin(ang) * 1.5, cz + 0.012), CYAN, Vector3(0, 0, 1))
	L.rod(cp, T, Vector3(x0 + 0.3, y0 + 0.4, cz + 1.1), Vector3(x1 - 0.3, y0 + 0.4, cz + 1.1), 0.04, L.rp(BOLL))
	for px: float in [x0 + 0.3, ccx, x1 - 0.3]:
		L.rod(cp, T, Vector3(px, y0 + 0.4, cz), Vector3(px, y0 + 0.4, cz + 1.1), 0.035, L.rp(BOLL))
	M.dline(cp, T, Vector3(x0 + 0.25, y1 - 0.19, cz - 0.15), Vector3(x1 - 0.25, y1 - 0.19, cz - 0.15), CYAN, Vector3(0, 1, 0))
	# crosshead + ropes to the machine room; counterweight on the far wall moving opposite to the car
	var ch := cz + 3.0
	L.beam(cp, T, Vector3(ccx, y0 + 0.4, ch), Vector3(ccx, y1 - 0.3, ch), 0.2, 0.25, L.rp(STL))
	for ry: float in [-0.25, 0.0, 0.25]:
		M.dline(cp, T, Vector3(ccx, ccy + ry, ch + 0.13), Vector3(ccx, ccy + ry, top), Color8(40, 40, 40), Vector3.ZERO)
	var cw := (top - 1.6) - (top - 2.0) * lift
	L.bx(cp, T, x1 - 1.0, x1 - 0.45, y0 + 0.2, y0 + 0.36, cw, cw + 1.4, L.rp(Color8(60, 62, 60)))
	# cargo: side by side on the turntable, swung by it, then driving out nose-first
	var cargo: Array = a.get("cargo", [])
	var hd := Vector2(cos(ang), sin(ang))
	var lat := Vector2(-hd.y, hd.x)
	var dd := f(a, "cargo_d")
	for i in cargo.size():
		var off := lat * (0.0 if cargo.size() == 1 else (-0.8 + 1.6 * i)) + hd * dd
		_drone(S, T, cargo[i], Vector3(ccx + off.x, ccy + off.y, cz + (0.0 if dd < 1.0 else D0 - cz)), {"scan": 0.2}, ang)


# ------------------------------------------------------------------ rendering + sheets
static func render(kind: String, a: Dictionary, k: int) -> Array:
	var cd: Array = (WORKS if kind == "works" else BAY).canvas
	var w := int(cd[0]) * k
	var h := int(cd[1]) * k
	var o: Vector2 = (cd[2] as Vector2) * k
	var cv = P.Canvas.new(w, h)
	K = float(k)
	var T := M.pose(o, 0.0)
	var S: Array = []
	if kind == "works":
		works(S, T, a)
	else:
		bay(S, T, a)
	if k != 1:
		SH._scale(S, float(k))
	M.shadow(cv, S, o)
	M.render_z(cv, S, o, 11)
	C.selout(cv)
	if k >= 2:
		C.selout(cv)
	K = 1.0
	return [cv.img, cv.mask]


## Renders a strip (frames left to right), crops to the union, writes png + mask (+ @2x) and records it.
static func strip(kind: String, name: String, frames: Array, out: String, k: int, man: Dictionary, fps: int, loop: bool, base_a := {}) -> int:
	var imgs: Array = []
	var msks: Array = []
	var bi: Image = null
	var bm: Image = null
	if not base_a.is_empty():
		var b := render(kind, base_a, k)
		bi = b[0]
		bm = b[1]
	for a: Dictionary in frames:
		var r := render(kind, a, k)
		if bi != null:
			imgs.append(SH.diff(bi, r[0]))
			msks.append(SH.diff(bm, r[1]))
		else:
			imgs.append(r[0])
			msks.append(r[1])
	var rect := SH._union(imgs)
	var sfx := "" if k == 1 else "@%dx" % k
	var fn := "%s_%s" % [("ugv_works" if kind == "works" else "ugv_bay"), name]
	SH.compose([imgs], rect).save_png(ProjectSettings.globalize_path(out.path_join(fn + sfx + ".png")))
	SH.compose([msks], rect).save_png(ProjectSettings.globalize_path(out.path_join(fn + sfx + "_mask.png")))
	var cd: Array = (WORKS if kind == "works" else BAY).canvas
	var o: Vector2 = (cd[2] as Vector2) * k
	var ent: Dictionary = man.anims.get(name, {})
	ent["file"] = fn + ".png"
	ent["frames"] = frames.size()
	ent["fps"] = fps
	ent["loop"] = loop
	ent[("cell" if k == 1 else "cell" + sfx)] = [rect.size.x, rect.size.y]
	ent[("pivot" if k == 1 else "pivot" + sfx)] = [o.x - rect.position.x, o.y - rect.position.y]
	if not base_a.is_empty():
		ent["overlay"] = true
	man.anims[name] = ent
	return frames.size() + (1 if bi != null else 0)


static func _seq(n: int, fn: Callable) -> Array:
	var out: Array = []
	for i in n:
		out.append(fn.call(i))
	return out


func _works_all(out: String, hks: Array) -> int:
	var man := {"id": "a_ugv_works", "name": "UGV Works", "footprint_tiles": [8, 5], "footprint_m": [32, 20],
		"pivot_is": "footprint centre on the ground (composites loader: 8 x 5, rollout door on the +x short end)",
		"attach": {"a_ugv_bay": "snaps to the +x end; combined footprint 12 x 5"}, "anims": {},
		"spec": "docs/g13/ugv/UGV_FLEET_SPEC.md 3a / 5b", "lines": {"1": "built at L1", "2": "built at L3"}}
	var n := 0
	for k: int in hks:
		n += strip("works", "construct", _seq(8, func(i): return {"lvl": 1, "con": (i + 1) / 8.0}), out, k, man, 6, false)
		for lv in [1, 2, 3]:
			n += strip("works", "idle_l%d" % lv, _seq(6, func(i): return {"lvl": lv, "t": i / 6.0}), out, k, man, 6, true)
			for d in ["damaged", "ruin"]:
				n += strip("works", "%s_l%d" % [d, lv], [{"lvl": lv, "dmg": d}], out, k, man, 1, false)
			n += strip("works", "burning_l%d" % lv, _seq(6, func(i): return {"lvl": lv, "dmg": "burning", "t": i / 6.0}), out, k, man, 8, true)
		n += strip("works", "up_l1_l2", _seq(10, func(i): return {"lvl": 1, "up": (i + 1) / 10.0, "t": i / 10.0}), out, k, man, 6, false)
		n += strip("works", "up_l2_l3", _seq(10, func(i): return {"lvl": 2, "up": (i + 1) / 10.0, "t": i / 10.0}), out, k, man, 6, false)
		for role: String in CORE:
			for ln in [1, 2]:
				var lv := 1 if ln == 1 else 3
				var id: String = CORE[role]
				n += strip("works", "line%d_%s" % [ln, role], _seq(12, func(i): return {"lvl": lv, "t": 0.0, "line": {"n": ln, "id": id, "fr": i}, "door": 1.0 if (ln == 1 and i >= 8) else 0.0, "door2": 1.0 if (ln == 2 and i >= 8) else 0.0}),
					out, k, man, 6, false, {"lvl": lv, "t": 0.0})
	man["line_note"] = "line<n>_<role>: overlay over idle frame 0 of the level the line exists at (line 1: L1+, line 2: L3). Shows the core variant of the role (picket L, skyward M, breaker H) going chassis -> tracks -> payload -> scan -> roll-off through the door; the door opens in the overlay."
	_save(out.path_join("ugv_works_manifest.json"), man)
	return n


func _bay_all(out: String, hks: Array) -> int:
	var man := {"id": "a_ugv_bay", "name": "UGV Bay", "footprint_tiles": [4, 5], "footprint_m": [16, 20],
		"pivot_is": "footprint centre on the ground; snaps to the UGV Works +x end (receiving doors on the -x side)",
		"anims": {}, "spec": "docs/g13/ugv/UGV_FLEET_SPEC.md 4 / 5c"}
	var n := 0
	for k: int in hks:
		n += strip("bay", "construct", _seq(8, func(i): return {"lvl": 1, "con": (i + 1) / 8.0}), out, k, man, 6, false)
		n += strip("bay", "up_l1_l2", _seq(10, func(i): return {"lvl": 1, "up": (i + 1) / 10.0, "t": i / 10.0}), out, k, man, 6, false)
		for lv in [1, 2]:
			n += strip("bay", "idle_l%d" % lv, _seq(6, func(i): return {"lvl": lv, "t": i / 6.0}), out, k, man, 6, true)
			n += strip("bay", "doors_l%d" % lv, _seq(6, func(i): return {"lvl": lv, "doors": i / 5.0}), out, k, man, 10, false)
			n += strip("bay", "service_l%d" % lv, _seq(6, func(i): return {"lvl": lv, "arms": (i + 0.5) / 6.0}), out, k, man, 8, true)
			for d in ["damaged", "ruin"]:
				n += strip("bay", "%s_l%d" % [d, lv], [{"lvl": lv, "dmg": d}], out, k, man, 1, false)
			n += strip("bay", "burning_l%d" % lv, _seq(6, func(i): return {"lvl": lv, "dmg": "burning", "t": i / 6.0}), out, k, man, 8, true)
		n += strip("bay", "ramp_l2", _seq(6, func(i): return {"lvl": 2, "ramp": i / 5.0, "doors": 1.0}), out, k, man, 10, false)
		n += strip("bay", "lift_l2", _seq(6, func(i): return LIFT_RIDE[i]), out, k, man, 6, false)
		n += strip("bay", "hatch_l2", _seq(6, func(i): return {"lvl": 2, "hatch": i / 5.0}), out, k, man, 8, false)
	man["note"] = "Ramp launch, vehicle lift and tunnel hatch exist from Bay L2 (spec 4). doors / service exist at both levels. Play construct then idle_l1; up_l1_l2 then idle_l2."
	_save(out.path_join("ugv_bay_manifest.json"), man)
	return n


static func _save(path: String, d: Dictionary) -> void:
	var fa := FileAccess.open(ProjectSettings.globalize_path(path), FileAccess.WRITE)
	fa.store_string(JSON.stringify(d, "\t"))
	fa.close()


# ------------------------------------------------------------------ detail pass (owner 2026-12-10, I15: "the building and
# module garage each need intricate and realistic details/functionalities"). Real-world references: robot work cells
# behind yellow mesh guarding with an operator HMI per cell; automated guided vehicles (AGV) kitting parts to the
# line; rooftop HVAC / exhaust plant and a solar array (Anduril Arsenal-1's renderings show a solar roof, research
# R10); a transformer yard for the line's power draw; ribbed metal cladding; bollards, painted walkways, CCTV, wall
# packs. Bay: traffic lights over the drive doors, EV-style charging pedestals (hybrid drones, research R9), a
# wash-down arch, inspection pits, battery-cassette racks and ammo lockers (rearm bay, research R10), a relay mast
# for the link (spec 2a), external stair to the L2 deck.
const BOLL := Color8(222, 186, 40)
const HVAC := Color8(150, 156, 150)
const SOLAR := Color8(44, 70, 110)
const MESH := Color8(214, 178, 48)


static func _bollard(pt: Dictionary, T: Dictionary, x: float, y: float) -> void:
	L.cylz(pt, T, x, y, 0.2, 1.1, 0.12, L.rp(BOLL), 6, {"edge": false})
	M.dline(pt, T, Vector3(x + 0.12, y + 0.12, 0.8), Vector3(x + 0.12, y + 0.12, 0.95), DARK, Vector3(1, 1, 0))


## Rooftop condenser / AHU: box, two fan discs whose blades turn with phase t.
static func _hvac(S: Array, T: Dictionary, c: Vector3, w: float, d: float, h: float, t: float) -> void:
	var pt := M.part(S, 4, 0.1)
	L.bx(pt, T, c.x - w * 0.5, c.x + w * 0.5, c.y - d * 0.5, c.y + d * 0.5, c.z, c.z + h, L.rp(HVAC), Vector3(0.05, 0.05, 0.05))
	for i in 4:
		M.dline(pt, T, Vector3(c.x + w * 0.5 + 0.005, c.y - d * 0.4 + i * d * 0.25, c.z + 0.1), Vector3(c.x + w * 0.5 + 0.005, c.y - d * 0.4 + i * d * 0.25, c.z + h - 0.1), Color8(110, 116, 110), Vector3(1, 0, 0))
	for k in 2:
		var fc := Vector3(c.x - w * 0.25 + k * w * 0.5, c.y, c.z + h + 0.01)
		var r := minf(w * 0.22, d * 0.4)
		M.dpoly(pt, T, U._circ(0.0, 0.0, 0.0, 1.0, 12).map(func(q): return fc + Vector3(q.y * r, q.z * r, 0.0)), Color8(40, 44, 44), Vector3(0, 0, 1))
		for b in 3:
			var an := t * TAU * 2.0 + b * TAU / 3.0 + k
			M.dline(pt, T, fc, fc + Vector3(cos(an) * r * 0.9, sin(an) * r * 0.9, 0.0), Color8(120, 126, 122), Vector3(0, 0, 1))


## Tilted solar panel rows on the closed roof.
static func _solar(S: Array, T: Dictionary, x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	var pt := M.part(S, 4, 0.05)
	var y := y0
	while y + 1.0 <= y1:
		M.face(pt, T, [Vector3(x0, y, z + 0.2), Vector3(x1, y, z + 0.2), Vector3(x1, y + 1.0, z + 0.6), Vector3(x0, y + 1.0, z + 0.6)], Vector3((x0 + x1) * 0.5, y + 0.5, z - 1.0), L.rp(SOLAR))
		var x := x0 + 1.0
		while x < x1:
			M.dline(pt, T, Vector3(x, y + 0.02, z + 0.21), Vector3(x, y + 0.98, z + 0.59), Color8(90, 120, 160), Vector3(0, -0.4, 1))
			x += 1.0
		y += 1.6


## Ribbed cladding lines on a wall face at x = const (normal nx) or y = const (normal ny).
static func _ribs_x(pt: Dictionary, T: Dictionary, x: float, y0: float, y1: float, z0: float, z1: float, nl: Vector3, col: Color) -> void:
	var y := y0 + 0.35
	while y < y1:
		M.dline(pt, T, Vector3(x, y, z0), Vector3(x, y, z1), col, nl)
		y += 0.5


static func _ribs_y(pt: Dictionary, T: Dictionary, y: float, x0: float, x1: float, z0: float, z1: float, nl: Vector3, col: Color) -> void:
	var x := x0 + 0.35
	while x < x1:
		M.dline(pt, T, Vector3(x, y, z0), Vector3(x, y, z1), col, nl)
		x += 0.5


static func _cctv(pt: Dictionary, T: Dictionary, p: Vector3, nl: Vector3) -> void:
	M.dline(pt, T, p, p + nl * 0.4, Color8(200, 204, 198), Vector3.ZERO)
	M.dpx(pt, T, p + nl * 0.45 + Vector3(0, 0, -0.05), DARK, Vector3.ZERO)
	M.dpx(pt, T, p + nl * 0.45 + Vector3(0, 0, -0.15), Color8(220, 60, 50), Vector3.ZERO)


static func _wallpack(pt: Dictionary, T: Dictionary, p: Vector3, nl: Vector3) -> void:
	M.dpoly(pt, T, [p + Vector3(0, -0.18, -0.12) * Vector3(1, absf(nl.x), 1) + Vector3(-0.18 * absf(nl.y), 0, 0), p + Vector3(0, 0.18, -0.12) * Vector3(1, absf(nl.x), 1) + Vector3(0.18 * absf(nl.y), 0, 0),
		p + Vector3(0, 0.18, 0.12) * Vector3(1, absf(nl.x), 1) + Vector3(0.18 * absf(nl.y), 0, 0), p + Vector3(0, -0.18, 0.12) * Vector3(1, absf(nl.x), 1) + Vector3(-0.18 * absf(nl.y), 0, 0)], LAMP_W, nl)


const LAMP_W := Color8(240, 232, 190)


## Parts crate / pallet stack.
static func _crate(pt: Dictionary, T: Dictionary, x: float, y: float, w: float, d: float, h: float, col: Color) -> void:
	L.bx(pt, T, x - w * 0.5, x + w * 0.5, y - d * 0.5, y + d * 0.5, 0.2, 0.32, L.rp(Color8(130, 104, 70)), Vector3.ZERO, {"edge": false})
	L.bx(pt, T, x - w * 0.45, x + w * 0.45, y - d * 0.45, y + d * 0.45, 0.32, 0.32 + h, L.rp(col), Vector3(0.02, 0.02, 0.02))
	M.dline(pt, T, Vector3(x + w * 0.45 + 0.005, y - d * 0.45, 0.32 + h * 0.5), Vector3(x + w * 0.45 + 0.005, y + d * 0.45, 0.32 + h * 0.5), DARK, Vector3(1, 0, 0))


## Robot-cell guarding: yellow mesh panels on posts around a station, gaps where the conveyor passes.
static func _guard(S: Array, T: Dictionary, sf: float, y: float, hs := 1.0) -> void:
	var pt := M.part(S, 2, 0.15)
	var hx := 1.6
	var hy := 2.3
	var h := 1.9
	for s: float in [-1.0, 1.0]:
		var yy := y + s * hy
		for x: float in [sf - hx, sf, sf + hx]:
			L.bx(pt, T, x - 0.05, x + 0.05, yy - 0.05, yy + 0.05, 0.2, 0.2 + h, L.rp(MESH), Vector3.ZERO, {"edge": false})
		M.dline(pt, T, Vector3(sf - hx, yy, 0.2 + h), Vector3(sf + hx, yy, 0.2 + h), MESH, Vector3(0, s, 0))
		M.dline(pt, T, Vector3(sf - hx, yy, 0.4), Vector3(sf + hx, yy, 0.4), MESH, Vector3(0, s, 0))
		var x := sf - hx + 0.25
		while x < sf + hx:
			M.dline(pt, T, Vector3(x, yy, 0.4), Vector3(x, yy, 0.2 + h), Color8(170, 144, 50), Vector3(0, s, 0))
			x += 0.25
	# HMI pedestal outside the front guard, screen facing the aisle
	var hm := M.part(S, 2, 0.2)
	var hy0 := y + hs * (hy + 0.1)
	var hy1 := y + hs * (hy + 0.5)
	var ya := minf(hy0, hy1)
	var yb := maxf(hy0, hy1)
	L.bx(hm, T, sf + hx + 0.1, sf + hx + 0.5, ya, yb, 0.2, 1.4, L.rp(Color8(70, 76, 80)))
	M.dpoly(hm, T, [Vector3(sf + hx + 0.51, ya + 0.05, 1.0), Vector3(sf + hx + 0.51, yb - 0.05, 1.0), Vector3(sf + hx + 0.51, yb - 0.05, 1.32), Vector3(sf + hx + 0.51, ya + 0.05, 1.32)], Color8(60, 170, 200), Vector3(1, 0, 0))
	M.dpx(hm, T, Vector3(sf + hx + 0.3, yb + 0.01, 1.2), RED, Vector3(0, 1, 0))      # e-stop
	M.dpx(hm, T, Vector3(sf + hx + 0.3, (ya + yb) * 0.5, 1.6), Color8(80, 220, 90), Vector3.ZERO)   # stack light


static func _works_detail(S: Array, T: Dictionary, a: Dictionary, lvl: int) -> void:
	var ruin := String(a.get("dmg", "")) == "ruin"
	var t := f(a, "t")
	var H := 8.0
	var dp := M.part(S, 2, 0.6)
	# ---- outer skin: ribbed cladding on the camera-facing door end; plinth; downpipes; wall packs; CCTV; signage
	if not ruin:
		_ribs_x(dp, T, 13.505, -8.0, 8.4, 0.9, H - 0.2, Vector3(1, 0, 0), Color8(58, 62, 52))
		L.bx(dp, T, 13.0, 13.6, -8.5, 8.4, 0.2, 0.75, L.rp(CONC_D), Vector3.ZERO, {"edge": false})
		for y: float in [-8.3, 8.2]:
			L.bx(dp, T, 13.5, 13.7, y - 0.1, y + 0.1, 0.2, H, L.rp(Color8(80, 84, 78)), Vector3.ZERO, {"edge": false})
		for y: float in [-6.0, 6.2]:
			_wallpack(dp, T, Vector3(13.52, y, 5.6), Vector3(1, 0, 0))
		_cctv(dp, T, Vector3(13.5, 7.9, 6.6), Vector3(0.7, 0.7, -0.2))
		_cctv(dp, T, Vector3(-14.5, 8.3, 6.6), Vector3(-0.2, 1.0, -0.2))
		# personnel door with awning + steps, between the rollout doors and the front corner
		L.bx(dp, T, 13.5, 13.56, 5.3, 6.3, 0.75, 2.9, L.rp(Color8(70, 96, 110)))
		L.bx(dp, T, 13.5, 14.3, 5.1, 6.5, 3.1, 3.2, L.rp(STEELB))
		for i in 3:
			L.bx(dp, T, 13.6, 14.4 - i * 0.25, 5.2, 6.4, 0.2 + i * 0.18, 0.38 + i * 0.18, L.rp(CONC))
		M.dpx(dp, T, Vector3(13.57, 6.15, 1.8), STEELB, Vector3(1, 0, 0))
		M.dpoly(dp, T, [Vector3(13.52, 5.4, 3.3), Vector3(13.52, 6.2, 3.3), Vector3(13.52, 6.2, 3.6), Vector3(13.52, 5.4, 3.6)], Color8(60, 170, 90), Vector3(1, 0, 0))   # exit sign
		# gallery parapet: cladding ribs + fire hose cabinets on columns
		_ribs_y(dp, T, 8.405, -14.0, 13.0, 0.3, 1.3, Vector3(0, 1, 0), Color8(76, 82, 70))
		for x: float in [-9.5, 0.0, 9.0]:
			M.dpoly(dp, T, [Vector3(x, 8.18, 2.0), Vector3(x + 0.5, 8.18, 2.0), Vector3(x + 0.5, 8.18, 2.6), Vector3(x, 8.18, 2.6)], RED, Vector3(0, 1, 0))
	# ---- front apron: painted walkway, bollards, parts delivery area with pallets, crates, track spools, forklift
	var ap := M.part(S, 1, 0.7)
	for x in range(-14, 2, 2):
		M.dpoly(ap, T, [Vector3(x, 8.6, 0.205), Vector3(x + 1.0, 8.6, 0.205), Vector3(x + 1.0, 9.3, 0.205), Vector3(x, 9.3, 0.205)], Color8(70, 140, 90), Vector3(0, 0, 1))
	for x: float in [-6.0, -1.0, 1.5, 10.6, 14.2]:
		_bollard(ap, T, x, 9.7)
	for c in [[-15.2, 9.2, 1.0, 1.0, 0.9, Color8(98, 104, 82)], [-15.2, 8.0, 1.0, 1.0, 1.4, Color8(88, 96, 78)], [-12.9, 9.4, 1.2, 0.9, 0.7, Color8(92, 98, 100)]]:
		_crate(ap, T, c[0], c[1], c[2], c[3], c[4], c[5])
	for i in 3:
		L.cylr(ap, T, -11.2 + i * 0.75, 0.55, 9.0, 9.8, 0.33, L.rp(Color8(42, 42, 40)), 10, {"edge": false})     # track belt rolls
	# forklift parked at the delivery area
	var fk := M.part(S, 2, 0.7)
	L.bx(fk, T, -8.9, -7.7, 9.0, 9.9, 0.3, 1.0, L.rp(BOLL), Vector3(0.1, 0.05, 0.05))
	L.bx(fk, T, -8.75, -8.1, 9.05, 9.85, 1.0, 2.0, L.rp(DARK))
	L.bx(fk, T, -7.7, -7.6, 9.1, 9.8, 0.25, 2.4, L.rp(Color8(60, 62, 60)))
	for y: float in [9.15, 9.75]:
		L.bx(fk, T, -7.6, -6.7, y - 0.05, y + 0.05, 0.25, 0.32, L.rp(STEELB))
	# ---- transformer yard (-x strip, front): two transformers with cooling fins, fence, hazard plate
	if not ruin:
		var ty := M.part(S, 1, 0.8)
		for y: float in [4.6, 7.0]:
			L.bx(ty, T, -15.9, -14.8, y - 0.9, y + 0.9, 0.2, 2.2, L.rp(Color8(110, 118, 104)), Vector3(0.05, 0.05, 0.05))
			for i in 6:
				M.dline(ty, T, Vector3(-15.75 + i * 0.16, y + 0.91, 0.5), Vector3(-15.75 + i * 0.16, y + 0.91, 2.0), Color8(80, 86, 76), Vector3(0, 1, 0))
			for i in 3:
				L.cylz(ty, T, -15.35, y - 0.5 + i * 0.5, 2.2, 2.75, 0.08, L.rp(Color8(200, 190, 170)), 6, {"edge": false})    # bushings
		# chain-link fence on posts around the yard, gate side facing the camera, big hazard plate
		for yy in [3.4, 4.6, 5.8, 7.0, 8.2]:
			L.bx(ty, T, -14.75, -14.6, yy - 0.06, yy + 0.06, 0.2, 2.1, L.rp(Color8(170, 176, 170)), Vector3.ZERO, {"edge": false})
		for zz: float in [0.25, 1.15, 2.05]:
			M.dline(ty, T, Vector3(-14.58, 3.4, zz), Vector3(-14.58, 8.2, zz), Color8(180, 186, 180), Vector3(1, 0, 0))
		var my := 3.5
		while my < 8.2:
			M.dline(ty, T, Vector3(-14.58, my, 0.25), Vector3(-14.58, my + 0.3, 2.05), Color8(140, 146, 140), Vector3(1, 0, 0))
			my += 0.3
		M.dpoly(ty, T, [Vector3(-14.56, 5.3, 0.9), Vector3(-14.56, 6.3, 0.9), Vector3(-14.56, 6.3, 1.7), Vector3(-14.56, 5.3, 1.7)], BOLL, Vector3(1, 0, 0))
		M.dpoly(ty, T, [Vector3(-14.55, 5.6, 1.0), Vector3(-14.55, 6.0, 1.0), Vector3(-14.55, 5.8, 1.55)], DARK, Vector3(1, 0, 0))
	# ---- door apron (+x): lane chevrons out of each rollout door
	for y: float in [2.7] + ([-1.6] if lvl >= 3 else []):
		for i in 3:
			var x := 13.9 + i * 0.7
			M.dpoly(ap, T, [Vector3(x, y - 1.2, 0.206), Vector3(x + 0.35, y, 0.206), Vector3(x, y + 1.2, 0.206), Vector3(x + 0.15, y, 0.206)], BOLL, Vector3(0, 0, 1))
	_bollard(ap, T, 13.9, 0.7)
	_bollard(ap, T, 13.9, 4.7)
	if ruin:
		return
	# ---- roof plant on the closed section: solar rows, 3 HVAC units, exhaust fans, roof hatch, rail, lightning rods
	var rz := H + 0.35
	if lvl >= 2:
		_solar(S, T, 8.6, 12.8, -8.2, -5.0, rz)          # the L2 clerestory takes the rest of the closed roof
	else:
		_solar(S, T, -2.0, 12.0, -8.2, -5.0, rz)
	_hvac(S, T, Vector3(-6.5, -6.6, rz), 2.2, 1.4, 1.0, t)
	_hvac(S, T, Vector3(-3.8, -6.6, rz), 2.2, 1.4, 1.0, t + 0.3)
	var rp := M.part(S, 4, 0.2)
	for x: float in [12.4, 10.2]:
		L.cylz(rp, T, x, -4.2, rz, rz + 0.6, 0.35, L.rp(STEELB), 8)
		L.cylz(rp, T, x, -4.2, rz + 0.6, rz + 0.75, 0.45, L.rp(Color8(90, 94, 96)), 8)
	L.bx(rp, T, -0.8, 0.2, -4.4, -3.6, rz, rz + 0.3, L.rp(Color8(90, 94, 96)))
	M.dline(rp, T, Vector3(-14.2, -8.45, rz + 1.0), Vector3(13.2, -8.45, rz + 1.0), BOLL, Vector3.ZERO)
	for x in range(-14, 14, 3):
		M.dline(rp, T, Vector3(x, -8.45, rz), Vector3(x, -8.45, rz + 1.0), BOLL, Vector3.ZERO)
	for x: float in [-13.8, 12.8]:
		M.dline(rp, T, Vector3(x, -8.3, rz), Vector3(x, -8.3, rz + 1.6), Color8(200, 200, 190), Vector3.ZERO)
	# hanging high-bay lights under the trusses over the open bay
	var x2 := -13.0
	while x2 < 13.0:
		M.dpx(rp, T, Vector3(x2, 0.2, H - 0.3), Color8(250, 246, 220), Vector3.ZERO)
		M.dpx(rp, T, Vector3(x2, 5.0, H - 0.3), Color8(250, 246, 220), Vector3.ZERO)
		x2 += 4.5
	# ---- interior: cable tray + electrical cabinets + tool boards on the back wall, banner on the end wall
	var ip := M.part(S, 1, 0.3)
	L.beam(ip, T, Vector3(-8.5, -7.7, 5.2), Vector3(12.5, -7.7, 5.2), 0.5, 0.12, L.rp(Color8(120, 124, 120)))
	for x: float in [-6.0, -4.8, 2.0, 3.2, 9.0]:
		L.bx(ip, T, x, x + 1.0, -7.95, -7.55, 0.2, 2.2, L.rp(Color8(150, 156, 150)))
		M.dline(ip, T, Vector3(x + 0.5, -7.54, 0.4), Vector3(x + 0.5, -7.54, 2.0), DARK, Vector3(0, 1, 0))
		M.dpx(ip, T, Vector3(x + 0.8, -7.54, 1.9), Color8(80, 220, 90), Vector3(0, 1, 0))
	for x: float in [-1.5, 6.0]:
		M.dpoly(ip, T, [Vector3(x, -7.99, 1.2), Vector3(x + 1.8, -7.99, 1.2), Vector3(x + 1.8, -7.99, 2.6), Vector3(x, -7.99, 2.6)], Color8(70, 76, 70), Vector3(0, 1, 0))
		for i in 5:
			M.dpx(ip, T, Vector3(x + 0.3 + i * 0.3, -7.98, 1.9), STEELB, Vector3(0, 1, 0))
	M.dpoly(ip, T, [Vector3(-13.99, -2.0, 4.5), Vector3(-13.99, 5.5, 4.5), Vector3(-13.99, 5.5, 6.8), Vector3(-13.99, -2.0, 6.8)], TEAM, Vector3(1, 0, 0), true)
	_label(ip, T, Vector3(-13.98, -1.2, 5.3), "UGV WORKS", Vector3(1, 0, 0))
	# parts racks along the back wall (track sets, hull plates, turret modules), AGV lane + AGV kitting the line
	var rk := M.part(S, 1, 0.35)
	for x: float in [-8.0, -3.0, 4.0]:
		L.bx(rk, T, x, x + 3.6, -7.4, -6.6, 0.2, 2.6, L.rp(Color8(70, 90, 140)), Vector3.ZERO, {"edge": false, "caps": true})
		for lv: float in [0.9, 1.7, 2.5]:
			M.dline(rk, T, Vector3(x, -6.59, lv), Vector3(x + 3.6, -6.59, lv), Color8(214, 120, 40), Vector3(0, 1, 0))
			var cols := [Color8(42, 42, 40), Color8(88, 96, 78), Color8(76, 82, 86)]
			for k in 4:
				M.dpoly(rk, T, [Vector3(x + 0.2 + k * 0.85, -6.58, lv - 0.7), Vector3(x + 0.8 + k * 0.85, -6.58, lv - 0.7), Vector3(x + 0.8 + k * 0.85, -6.58, lv - 0.15), Vector3(x + 0.2 + k * 0.85, -6.58, lv - 0.15)], cols[(k + int(lv)) % 3], Vector3(0, 1, 0))
	var lane_y := -5.4
	M.dline(rk, T, Vector3(-8.5, lane_y - 0.6, 0.205), Vector3(12.5, lane_y - 0.6, 0.205), BOLL, Vector3(0, 0, 1))
	M.dline(rk, T, Vector3(-8.5, lane_y + 0.6, 0.205), Vector3(12.5, lane_y + 0.6, 0.205), BOLL, Vector3(0, 0, 1))
	var ax := lerpf(-7.5, 11.0, 0.5 + 0.5 * sin(t * TAU))
	var ag := M.part(S, 2, 0.35)
	L.bx(ag, T, ax - 1.1, ax + 1.1, lane_y - 0.6, lane_y + 0.6, 0.2, 0.62, L.rp(Color8(236, 128, 40)), Vector3(0.06, 0.06, 0.04))
	L.bx(ag, T, ax - 0.85, ax + 0.85, lane_y - 0.45, lane_y + 0.45, 0.62, 1.2, L.rp(Color8(42, 42, 40)))     # track set on the AGV
	L.cylz(ag, T, ax + 0.9, lane_y + 0.45, 0.62, 1.05, 0.08, L.rp(BOLL), 6)
	M.dpx(ag, T, Vector3(ax + 0.71, lane_y, 0.4), CYAN, Vector3(1, 0, 0))
	M.dpx(ag, T, Vector3(ax, lane_y, 1.05), Color8(240, 160, 40), Vector3.ZERO)
	# robot-cell guarding + HMI at the 3 stations of each built line
	for n in ([1, 2] if lvl >= 3 else [1]):
		var ln: Dictionary = LINES[n]
		for i in 3:
			_guard(S, T, float(ln.st[i]), float(ln.y), 1.0 if n == 1 else -1.0)
	# office roof AC + stair rail detail
	_hvac(S, T, Vector3(-11.5, -5.5, 6.0), 1.6, 1.2, 0.8, t + 0.6)


static func _bay_detail(S: Array, T: Dictionary, a: Dictionary, lvl: int) -> void:
	var ruin := String(a.get("dmg", "")) == "ruin"
	var t := f(a, "t")
	var doors := f(a, "doors")
	var H := 6.0
	var f1 := 5.5
	# ruined L2: the collapsed second-storey floor slab and the lift tower stumps
	if ruin and lvl >= 2:
		var rp := M.part(S, 3, 0.9)
		M.face(rp, T, [Vector3(-6.5, -8.0, 0.4), Vector3(4.5, -8.0, 3.6), Vector3(4.5, 4.0, 3.0), Vector3(-6.5, 4.0, 0.3)], Vector3(-1.0, -2.0, -3.0), L.rp(Color8(78, 76, 70)))
		for c in [[1.6, -9.0], [5.5, -9.0], [5.5, -5.2], [1.6, -5.2]]:
			L.bx(rp, T, float(c[0]) - 0.15, float(c[0]) + 0.15, float(c[1]) - 0.15, float(c[1]) + 0.15, 0.2, 2.0 + fmod(float(c[0]) * 3.1, 1.5), L.rp(STEELB))
		_rubble(S, T, -7.0, 5.0, -8.0, 8.5)
	var dp := M.part(S, 2, 0.6)
	if not ruin:
		# exit wall: cladding ribs, bay numbers over the doors, traffic lights (green when open), wall packs, CCTV
		_ribs_x(dp, T, f1 + 0.405, -9.0, 9.0, 0.7, H - 0.2, Vector3(1, 0, 0), Color8(58, 62, 52))
		for d in [[-1.7, "2"], [2.7, "1"]]:
			var y: float = d[0]
			var W8 := Color8(232, 232, 220)
			var x := f1 + 0.42
			# bay number painted ~1.1 m tall over the door, in block strokes 0.18 m wide
			# on the +x wall the viewer's left is +y, so glyph x-offsets are mirrored (gx = y - u)
			if d[1] == "1":
				M.dpoly(dp, T, [Vector3(x, y - 0.09, 4.4), Vector3(x, y + 0.09, 4.4), Vector3(x, y + 0.09, 5.5), Vector3(x, y - 0.09, 5.5)], W8, Vector3(1, 0, 0))
				M.dpoly(dp, T, [Vector3(x, y + 0.35, 5.25), Vector3(x, y + 0.09, 5.5), Vector3(x, y + 0.09, 5.32), Vector3(x, y + 0.3, 5.1)], W8, Vector3(1, 0, 0))
			else:
				for seg in [[-0.35, 5.36, 0.35, 5.5], [0.2, 4.95, 0.35, 5.5], [-0.35, 4.88, 0.35, 5.02], [-0.35, 4.4, -0.2, 5.0], [-0.35, 4.4, 0.35, 4.54]]:
					var u0: float = y - float(seg[0])
					var u1: float = y - float(seg[2])
					M.dpoly(dp, T, [Vector3(x, u0, seg[1]), Vector3(x, u1, seg[1]), Vector3(x, u1, seg[3]), Vector3(x, u0, seg[3])], W8, Vector3(1, 0, 0))
			# traffic lights: housings with a red and a green lamp, green when the door is open
			for s: float in [-1.0, 1.0]:
				var ly := y + s * 1.95
				L.bx(dp, T, f1 + 0.4, f1 + 0.62, ly - 0.16, ly + 0.16, 2.9, 3.75, L.rp(DARK))
				var red := doors < 0.95
				M.dpoly(dp, T, [Vector3(f1 + 0.63, ly - 0.1, 3.42), Vector3(f1 + 0.63, ly + 0.1, 3.42), Vector3(f1 + 0.63, ly + 0.1, 3.62), Vector3(f1 + 0.63, ly - 0.1, 3.62)], RED if red else Color8(70, 30, 26), Vector3(1, 0, 0))
				M.dpoly(dp, T, [Vector3(f1 + 0.63, ly - 0.1, 3.02), Vector3(f1 + 0.63, ly + 0.1, 3.02), Vector3(f1 + 0.63, ly + 0.1, 3.22), Vector3(f1 + 0.63, ly - 0.1, 3.22)], Color8(30, 70, 34) if red else Color8(80, 230, 90), Vector3(1, 0, 0))
		for y: float in [-4.45, 6.6]:
			_wallpack(dp, T, Vector3(f1 + 0.42, y, 4.8), Vector3(1, 0, 0))
		_cctv(dp, T, Vector3(f1 + 0.4, 8.9, 5.6), Vector3(0.7, 0.7, -0.2))
		# personnel door + exit sign (clear of the wash arch on the +y apron)
		L.bx(dp, T, f1 + 0.4, f1 + 0.46, -4.9, -4.0, 0.2, 2.5, L.rp(Color8(70, 96, 110)))
		M.dpoly(dp, T, [Vector3(f1 + 0.47, -4.8, 2.6), Vector3(f1 + 0.47, -4.1, 2.6), Vector3(f1 + 0.47, -4.1, 2.85), Vector3(f1 + 0.47, -4.8, 2.85)], Color8(60, 170, 90), Vector3(1, 0, 0))
		# roof: relay mast for the drone link (spec 2a: Bay is a link source), HVAC, safety rail
		var rp := M.part(S, 4, 0.3)
		var mb := Vector3(-6.0, -7.5, H + 0.4)
		var mh := 4.5 if lvl < 2 else 7.0
		if lvl >= 2:
			mb = Vector3(-6.0, -7.5, H + 4.4)
		L.beam(rp, T, mb, mb + Vector3(0, 0, mh), 0.3, 0.3, L.rp(STEELB))
		for k in 3:
			var an := k * TAU / 3.0
			var pz := mb.z + mh - 0.9
			L.bx(rp, T, mb.x + cos(an) * 0.35 - 0.08, mb.x + cos(an) * 0.35 + 0.08, mb.y + sin(an) * 0.35 - 0.2, mb.y + sin(an) * 0.35 + 0.2, pz, pz + 0.9, L.rp(Color8(214, 218, 210)))
		M.dpx(rp, T, mb + Vector3(0, 0, mh + 0.15), RED if fmod(t * 6.0, 2.0) < 1.0 else Color8(90, 30, 26), Vector3.ZERO)
		if lvl < 2:
			_hvac(S, T, Vector3(1.5, -6.6, H + 0.4), 2.0, 1.3, 0.9, t)
			M.dline(rp, T, Vector3(-7.6, 9.4, H + 1.4), Vector3(5.6, 9.4, H + 1.4), BOLL, Vector3.ZERO)
			for x in range(-7, 6, 3):
				M.dline(rp, T, Vector3(x, 9.4, H + 0.4), Vector3(x, 9.4, H + 1.4), BOLL, Vector3.ZERO)
		else:
			_hvac(S, T, Vector3(-2.6, -7.0, H + 4.4), 2.2, 1.4, 1.0, t)
			_hvac(S, T, Vector3(-2.6, -4.6, H + 4.4), 2.2, 1.4, 1.0, t + 0.4)
			# roof safety rail round the deck roof (posts + top and mid rails)
			var rz := H + 4.4
			var rr := [Vector3(-7.3, -8.8, 0), Vector3(5.3, -8.8, 0), Vector3(5.3, 8.8, 0), Vector3(-7.3, 8.8, 0)]
			for i in 4:
				var a0: Vector3 = rr[i] + Vector3(0, 0, rz)
				var a1: Vector3 = rr[(i + 1) % 4] + Vector3(0, 0, rz)
				for hz: float in [0.55, 1.1]:
					M.dline(rp, T, a0 + Vector3(0, 0, hz), a1 + Vector3(0, 0, hz), BOLL, Vector3.ZERO)
				var nseg := int(a0.distance_to(a1) / 2.0)
				for j in nseg + 1:
					var q := a0.lerp(a1, float(j) / maxf(1.0, nseg))
					M.dline(rp, T, q, q + Vector3(0, 0, 1.1), BOLL, Vector3.ZERO)
	# apron: charging pedestals (cable loop, status light pulse), drainage grate, hydrant, bollards, keep-clear hatch
	var ap := M.part(S, 1, 0.75)
	for y: float in [0.5, 4.9]:
		L.bx(ap, T, f1 + 0.7, f1 + 1.1, y - 0.2, y + 0.2, 0.2, 1.5, L.rp(Color8(200, 204, 196)), Vector3(0.03, 0.03, 0.03))
		M.dpoly(ap, T, [Vector3(f1 + 1.11, y - 0.12, 1.0), Vector3(f1 + 1.11, y + 0.12, 1.0), Vector3(f1 + 1.11, y + 0.12, 1.35), Vector3(f1 + 1.11, y - 0.12, 1.35)], Color8(40, 60, 70), Vector3(1, 0, 0))
		var pulse := 0.5 + 0.5 * sin(t * TAU * 2.0 + y)
		M.dpx(ap, T, Vector3(f1 + 1.11, y, 1.45), Color(0.3, 0.7 + 0.3 * pulse, 1.0, 1.0), Vector3(1, 0, 0))
		M.dline(ap, T, Vector3(f1 + 1.11, y + 0.15, 0.9), Vector3(f1 + 1.35, y + 0.25, 0.4), DARK, Vector3.ZERO)
		M.dline(ap, T, Vector3(f1 + 1.35, y + 0.25, 0.4), Vector3(f1 + 1.11, y + 0.15, 0.5), DARK, Vector3.ZERO)
		_bollard(ap, T, f1 + 1.6, y)
	M.dpoly(ap, T, [Vector3(7.6, -4.5, 0.206), Vector3(7.9, -4.5, 0.206), Vector3(7.9, 8.8, 0.206), Vector3(7.6, 8.8, 0.206)], Color8(40, 42, 40), Vector3(0, 0, 1))
	var gy := -4.4
	while gy < 8.8:
		M.dline(ap, T, Vector3(7.6, gy, 0.207), Vector3(7.9, gy, 0.207), Color8(110, 112, 104), Vector3(0, 0, 1))
		gy += 0.25
	L.cylz(ap, T, 7.6, -9.6, 0.2, 0.95, 0.14, L.rp(RED), 6, {"edge": false})
	# wash-down arch on the apron (pressure-wash gantry for returning drones): striped posts, nozzle bar, spray
	if not ruin:
		var wa := M.part(S, 2, 0.8)
		for y: float in [5.8, 9.0]:
			L.bx(wa, T, 6.3, 6.7, y - 0.18, y + 0.18, 0.2, 3.6, L.rp(BOLL))
			for k in 5:
				M.dline(wa, T, Vector3(6.71, y - 0.17, 0.5 + k * 0.7), Vector3(6.71, y + 0.17, 0.8 + k * 0.7), DARK, Vector3(1, 0, 0))
		L.bx(wa, T, 6.25, 6.75, 5.6, 9.2, 3.4, 3.85, L.rp(STEELB))
		M.dline(wa, T, Vector3(6.76, 5.8, 3.6), Vector3(6.76, 9.0, 3.6), CYAN, Vector3(1, 0, 0))
		if fmod(t * 3.0, 1.0) < 0.5:
			for i in 6:
				var yy := 6.1 + i * 0.55
				M.dline(wa, T, Vector3(6.5, yy, 3.35), Vector3(6.5 + 0.25 * sin(i + t * 9.0), yy + 0.1, 1.0), Color(0.75, 0.88, 1.0, 0.85), Vector3.ZERO)
			_smoke(S, T, [Vector3(6.5, 7.4, 1.6)], t, 0.6)
	if ruin:
		return
	# interior service side: inspection-pit grates under the service spots, tool chests, battery-cassette rack,
	# ammo lockers, fire cabinets on the columns
	var ip := M.part(S, 1, 0.4)
	var nsv := 4 if lvl >= 2 else 2
	for i in nsv:
		var sf := -5.5 + i * 3.0
		M.dpoly(ip, T, [Vector3(sf - 0.8, 6.0, 0.206), Vector3(sf + 0.8, 6.0, 0.206), Vector3(sf + 0.8, 7.8, 0.206), Vector3(sf - 0.8, 7.8, 0.206)], Color8(30, 32, 32), Vector3(0, 0, 1))
		var gx := sf - 0.7
		while gx < sf + 0.8:
			M.dline(ip, T, Vector3(gx, 6.05, 0.207), Vector3(gx, 7.75, 0.207), Color8(96, 98, 92), Vector3(0, 0, 1))
			gx += 0.2
		M.dline(ip, T, Vector3(sf - 0.85, 5.95, 0.207), Vector3(sf + 0.85, 5.95, 0.207), BOLL, Vector3(0, 0, 1))
	for x: float in [-7.0, 3.6]:
		L.bx(ip, T, x, x + 0.9, 8.3, 8.8, 0.2, 1.2, L.rp(Color8(190, 50, 40)), Vector3(0.02, 0.02, 0.02))     # tool chests
		for k in 3:
			M.dline(ip, T, Vector3(x + 0.1, 8.81, 0.5 + k * 0.25), Vector3(x + 0.8, 8.81, 0.5 + k * 0.25), Color8(120, 30, 24), Vector3(0, 1, 0))
	# battery-cassette rack (charged = cyan, charging = amber, blink with t)
	L.bx(ip, T, -3.4, -1.0, -8.9, -8.3, 0.2, 2.4, L.rp(Color8(70, 76, 80)), Vector3.ZERO, {"edge": false})
	for r in 3:
		for c in 4:
			var on := fmod(t * 4.0 + r + c * 0.5, 2.0) < 1.0 or (r + c) % 3 != 0
			M.dpx(ip, T, Vector3(-3.2 + c * 0.6, -8.29, 0.6 + r * 0.65), CYAN if on else Color8(240, 160, 40), Vector3(0, 1, 0))
	# ammo lockers with hazard diamonds
	for x: float in [-6.5, -4.9]:
		L.bx(ip, T, x, x + 1.3, -8.95, -8.15, 0.2, 1.6, L.rp(Color8(88, 96, 70)), Vector3(0.02, 0.02, 0.02))
		M.dpoly(ip, T, [Vector3(x + 0.65, -8.14, 0.8), Vector3(x + 0.85, -8.14, 1.0), Vector3(x + 0.65, -8.14, 1.2), Vector3(x + 0.45, -8.14, 1.0)], Color8(230, 120, 40), Vector3(0, 1, 0))
	# L2: external stair (steel stringers, 14 treads, landing, handrail on posts) from the front strip to the deck
	if lvl >= 2:
		var sp := M.part(S, 3, 0.9)
		var x0 := 0.4
		var x1 := 4.5
		var zt := H + 0.4
		for yy: float in [9.45, 10.0]:
			L.beam(sp, T, Vector3(x0, yy, 0.25), Vector3(x1, yy, zt), 0.1, 0.22, L.rp(STEELB))
		for i in 14:
			var k := (i + 0.5) / 14.0
			var tx := lerpf(x0, x1, k)
			var tz := lerpf(0.2, zt, k)
			L.bx(sp, T, tx - 0.15, tx + 0.15, 9.47, 9.98, tz - 0.05, tz, L.rp(Color8(150, 154, 150)), Vector3.ZERO, {"edge": false})
		L.bx(sp, T, x1, x1 + 1.0, 9.45, 10.0, zt - 0.08, zt, L.rp(Color8(150, 154, 150)))
		for k in 4:
			var px := lerpf(x0, x1, k / 3.0)
			var pz := lerpf(0.2, zt, k / 3.0)
			L.rod(sp, T, Vector3(px, 10.0, pz), Vector3(px, 10.0, pz + 1.0), 0.04, L.rp(BOLL))
		L.rod(sp, T, Vector3(x0, 10.0, 1.2), Vector3(x1, 10.0, zt + 1.0), 0.04, L.rp(BOLL))
		L.rod(sp, T, Vector3(x1, 10.0, zt + 1.0), Vector3(x1 + 1.0, 10.0, zt + 1.0), 0.04, L.rp(BOLL))
