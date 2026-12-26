extends "res://tools/art/g13_life_support_fx.gd"
## LIFE-01a life support floor, part 1: machines. Coordinates: tiles, z in metres. The loop is 18 s like the other civil
## floors. Colours of the flows: ochre = stale air, light blue = clean air, green = oxygen, teal = scrubbing liquid,
## red = hot water, dark blue = cooled water. References: docs/g13/life/life_support/WRITEUP.md.

const STALE := Color8(214, 152, 48)
const FRESH := Color8(92, 196, 240)
const OXY := Color8(70, 190, 104)
const AMINE := Color8(60, 200, 178)
const RICH := Color8(142, 132, 50)
const HOT := Color8(222, 66, 44)
const COOL := Color8(46, 96, 190)
const ZINC := Color8(170, 178, 182)
const CREAM := Color8(214, 214, 202)
const SKID := Color8(84, 132, 164)
const DRUMG := Color8(120, 142, 148)
const PSAK := Color8(44, 50, 58)

const FILT_X := [7.55, 8.45, 9.35, 10.25, 11.15]     # gas filter stacks
const FILT_Y := 1.5
const AHU0 := 13.7
const AHU1 := 19.5
const AHUF := 2.9                                    # front face of the air handler
const SCR := [Vector2(7.3, 8.75), Vector2(8.95, 8.75)]
const STRIP := Vector2(10.45, 8.6)
const TANKS := [Vector2(17.65, 8.45), Vector2(19.1, 8.45)]
const TR := 2.15
const TH := 5.4
const BANK_Y := 9.55
const SLOT_X := 14.85
const FILL_X := 16.1
const HP := [Vector2(12.0, 11.45), Vector2(15.85, 11.45)]
const MAN_X := [8.15, 8.65, 9.15, 9.65, 10.15, 10.65]
const MAN_Y := 11.75


## Start and length of a step of a K.route list (walk, sec and w steps), as progress 0..1 at the present moment.
static func at_step(steps: Array, id: String) -> float:
	var tm := route_times(steps, WS)
	for i in steps.size():
		if String(steps[i].get("id", "")) == id:
			return clampf((WPH * WS - float(tm[i][0])) / maxf(0.001, float(tm[i][1])), 0.0, 1.0)
	push_error("route: no step " + id)
	return 0.0


# ------------------------------------------------------------------ ducts
## Painted arrow on a duct: axis = the way the duct runs, d = its direction (+1 / -1), s = half length in metres.
static func arrow(pt: Dictionary, c: Vector3, axis: String, d: float, s: float, col: Color) -> void:
	for q in [[[-1.0, 0.32], [0.1, 0.32], [0.1, -0.32], [-1.0, -0.32]], [[0.1, 0.85], [1.0, 0.0], [0.1, -0.85]]]:
		var pts: Array = []
		for uv in q:
			var u: float = uv[0] * s * d
			var v: float = uv[1] * s * 0.62
			match axis:
				"x": pts.append(c + Vector3(u / 4.0, 0, v))
				"y": pts.append(c + Vector3(0, u / 4.0, v))
				_: pts.append(c + Vector3(v / 4.0 * 0.7071, -v / 4.0 * 0.7071, u))
		pg(pt, pts, col, Vector3.ZERO)


## Round galvanised duct through points: folded seams every 1.2 m, a coloured band and a flow arrow every 3.6 m; the
## arrows light one after another while the fans run.
static func duct(S: Array, pts: Array, r: float, col: Color, every := 3.6) -> void:
	if BSTAGE < 4:
		return
	var pt := M.part(S, 1)
	var q := M.part(S, 1, 0.1)
	var run := 0.9
	var n := 0
	var body := ZINC.lerp(col, 0.3)
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		cyh(pt, a, b, r, body, 14)
		var len := w(a).distance_to(w(b))
		var dir := (b - a) / len
		var s := 0.5
		while s < len:
			cyh(pt, a + dir * s, a + dir * (s + 0.07), r + 0.035, body.darkened(0.28), 14)
			s += 1.2
		while run < len:
			var c := a + dir * run
			cyh(pt, c - dir * 0.95, c - dir * 0.6, r + 0.03, col, 14)
			cyh(pt, c + dir * 0.6, c + dir * 0.95, r + 0.03, col, 14)
			var on := not moving() or (n - int(floorf(PH * 12.0))) % 3 == 0
			var ac := col.lightened(0.55) if on and moving() else col.darkened(0.05)
			var dx := w(b) - w(a)
			if absf(dx.x) > absf(dx.y) and absf(dx.x) > absf(dx.z):
				arrow(q, c + Vector3(0, (r + 0.05) / 4.0, 0.05), "x", signf(dx.x), 0.56, ac)
			elif absf(dx.y) > absf(dx.z):
				arrow(q, c + Vector3((r + 0.05) / 4.0, 0, 0.05), "y", signf(dx.y), 0.56, ac)
			else:
				arrow(q, c + Vector3(1, 1, 0) * (r + 0.05) / 4.0 * 0.72, "z", signf(dx.z), 0.42, ac)
			run += every
			n += 1
		run -= len
		if i > 0:   # a segmented elbow
			M.cyl(pt, _T, w(a), Vector3(0, 0, 1), r * 1.03, r * 0.9, 12, L.rp(body), {}, 0.2)


static func hanger(S: Array, x: float, y: float, z: float, r: float) -> void:
	if BSTAGE < 2:
		return
	var pt := M.part(S, 1)
	for d in [-1.0, 1.0]:
		bx(pt, x - 0.03, x + 0.03, y + d * (r / 4.0 + 0.04) - 0.03, y + d * (r / 4.0 + 0.04) + 0.03, 0.0, z, STEEL_D)
	bx(pt, x - 0.03, x + 0.03, y - r / 4.0 - 0.07, y + r / 4.0 + 0.07, z - r - 0.14, z - r, STEEL_D)


## Dial on a +y face: white disc, dark rim, coloured sector, needle at val 0..1.
static func dial(pt: Dictionary, x: float, y: float, z: float, r: float, val: float, col := RED) -> void:
	cyh(pt, Vector3(x, y, z), Vector3(x, y + 0.02, z), r + 0.05, HAZ_K, 14)
	cyh(pt, Vector3(x, y + 0.02, z), Vector3(x, y + 0.026, z), r, CWHITE, 14)
	var t := lerpf(PI * 1.2, -PI * 0.2, clampf(val, 0.0, 1.0))
	ln(pt, Vector3(x, y + 0.03, z), Vector3(x + cos(t) * r * 0.9 / 4.0, y + 0.03, z + sin(t) * r * 0.9), col, Vector3(0, 1, 0))
	ln(pt, Vector3(x + 0.004, y + 0.03, z + 0.05), Vector3(x + cos(t) * r * 0.9 / 4.0, y + 0.03, z + sin(t) * r * 0.9), col, Vector3(0, 1, 0))


# ------------------------------------------------------------------ 1 outside air: blast valve and gas filters
static func intake_room(S: Array, _t: Dictionary) -> void:
	var pt := M.part(S, 1)
	# the shaft from the surface, the blast valve in it (a thick bolted ring with a hand wheel), a sump for its dust
	cz(pt, 6.0, -1.5, 0.3, 1.9, 2.0, SS_D, 18)
	cz(pt, 6.0, -1.5, 1.9, 7.0, 1.45, ZINC, 18)
	for z in [2.2, 4.4]:
		cz(pt, 6.0, -1.5, z, z + 0.3, 1.9, Color8(150, 66, 52), 18)
		for i in 10:
			var a := TAU * i / 10.0
			cz(pt, 6.0 + cos(a) * 0.42, -1.5 + sin(a) * 0.42, z + 0.3, z + 0.42, 0.1, HAZ_K, 5)
	bx(pt, 6.55, 6.95, -1.0, -0.65, 0.0, 1.9, CWHITE)
	bx(pt, 6.6, 6.9, -0.65, -0.64, 1.1, 1.6, SCREEN if LSTATE == "work" else SS_D)


static func filters(S: Array) -> void:
	if BSTAGE < 2:
		return
	var pt := M.part(S, 1)
	bx(pt, 7.0, 11.75, 1.0, 2.5, 0.0, 0.12, Color8(128, 134, 132))
	for x in [7.1, 9.0, 11.6]:   # frame that carries the header
		for y in [1.08, 1.92]:
			bx(pt, x, x + 0.05, y, y + 0.05, 0.12, 4.0, SKID.darkened(0.15))
		beam(pt, Vector3(x + 0.025, 1.08, 4.0), Vector3(x + 0.025, 1.97, 4.0), 0.14, 0.14, SKID.darkened(0.15))
	if BSTAGE < 3:
		return
	for i in 5:
		var x: float = FILT_X[i]
		# four grey filter drums on one another, a clamped rim round each, the black pipe down their middle
		cz(pt, x, FILT_Y, 0.12, 0.34, 0.7, STEEL_D, 16)
		for k in 4:
			var z := 0.34 + 0.5 * k
			cz(pt, x, FILT_Y, z, z + 0.42, 1.12, DRUMG, 20)
			cz(pt, x, FILT_Y, z + 0.3, z + 0.42, 1.2, DRUMG.lightened(0.22), 20)
			cz(pt, x, FILT_Y, z + 0.42, z + 0.5, 1.0, STEEL_D, 18)
			bx(pt, x - 0.05, x + 0.05, FILT_Y + 0.27, FILT_Y + 0.3, z + 0.1, z + 0.24, OXY if k > 0 else HIVIS)
			for a in [0.35, 1.2]:
				bx(pt, x + cos(a) * 0.29 - 0.02, x + cos(a) * 0.29 + 0.02, FILT_Y + sin(a) * 0.29 - 0.02, FILT_Y + sin(a) * 0.29 + 0.02, z + 0.24, z + 0.46, HAZ_K)
		cz(pt, x, FILT_Y, 2.34, 2.85, 0.26, HAZ_K, 10)
		cz(pt, x, FILT_Y, 2.85, 2.97, 0.36, CWHITE, 10)
		cz(pt, x, FILT_Y, 2.97, 3.4, 0.3, DRUMG.lightened(0.1), 10)      # butterfly valve
		cz(pt, x, FILT_Y, 3.4, 3.52, 0.42, SS_D, 12)
		cyh(pt, Vector3(x, FILT_Y, 3.18), Vector3(x, FILT_Y + 0.16, 3.18), 0.1, HAZ_K, 6)
		wheel(M.part(S, 1, 0.3), x, FILT_Y + 0.17, 3.18, 0.28, 0.4 + i, HAZ_K)
		dial(pt, x + 0.17, FILT_Y + 0.24, 2.62, 0.17, 0.35 + 0.08 * i + 0.03 * sin(TAU * mph() * 3.0 + i))
	# clean-air collector at their feet, on trestles
	for x in [7.4, 9.0, 10.7]:
		for d in [-0.1, 0.1]:
			rod(pt, Vector3(x + d, 2.3, 0.0), Vector3(x, 2.2, 0.5), 0.07, SS)
	for i in 5:
		cyh(pt, Vector3(FILT_X[i], 1.7, 0.42), Vector3(FILT_X[i], 2.1, 0.42), 0.22, DRUMG, 10)
	cyh(pt, Vector3(7.2, 2.15, 0.62), Vector3(11.7, 2.15, 0.62), 0.38, DRUMG.lerp(FRESH, 0.35), 14)
	for i in 5:
		cyh(pt, Vector3(7.75 + 0.9 * i, 2.15, 0.62), Vector3(7.88 + 0.9 * i, 2.15, 0.62), 0.42, FRESH, 14)
	if BSTAGE >= 4:   # raw air header above
		duct(S, [Vector3(6.0, -0.3, 3.95), Vector3(6.0, FILT_Y, 3.95), Vector3(11.5, FILT_Y, 3.95)], 0.42, STALE.lerp(ZINC, 0.55), 4.4)
		cyh(pt, Vector3(11.5, FILT_Y, 3.95), Vector3(11.56, FILT_Y, 3.95), 0.48, SS_D, 14)
		# filtered air: up from the collector into the mixing section of the air handler
		duct(S, [Vector3(11.65, 2.15, 0.62), Vector3(12.45, 2.15, 0.62), Vector3(12.45, 2.15, 4.6), Vector3(14.15, 2.15, 4.6), Vector3(14.15, 2.15, 3.3)], 0.36, FRESH, 3.0)
	# spare filter drums on a pallet, one still in its film
	bx(pt, 7.2, 8.3, 3.35, 4.25, 0.0, 0.16, PALLET)
	for i in 4:
		cz(pt, 7.48 + 0.54 * (i % 2), 3.6 + 0.42 * (i / 2), 0.16, 0.58, 0.95, HAZ_K.lightened(0.12), 16)
		cz(pt, 7.48 + 0.54 * (i % 2), 3.6 + 0.42 * (i / 2), 0.58, 0.64, 0.8, DRUMG, 16)
	for i in 3:
		cz(pt, 7.48 + 0.54 * (i % 2), 3.6 + 0.42 * (i / 2), 0.68, 1.1, 0.95, HAZ_K.lightened(0.12) if i != 1 else Color8(150, 196, 214), 16)
		cz(pt, 7.48 + 0.54 * (i % 2), 3.6 + 0.42 * (i / 2), 1.1, 1.16, 0.8, DRUMG, 16)


# ------------------------------------------------------------------ 2 air handler
## Pleated panel, 0.92 x 0.76 m, dirt 0..1; seen from the front (axis "y") or from the side ("x").
static func fpanel(pt: Dictionary, c: Vector3, dirt: float, axis := "y") -> void:
	var col := Color8(240, 242, 232).lerp(Color8(98, 86, 66), dirt)
	var dk := col.darkened(0.25)
	if axis == "y":
		bx(pt, c.x - 0.115, c.x + 0.115, c.y - 0.012, c.y + 0.012, c.z - 0.38, c.z + 0.38, FRESH.darkened(0.25))
		pg(pt, [c + Vector3(-0.1, 0.014, -0.31), c + Vector3(0.1, 0.014, -0.31), c + Vector3(0.1, 0.014, 0.31), c + Vector3(-0.1, 0.014, 0.31)], col, Vector3(0, 1, 0))
		for i in 4:
			ln(pt, c + Vector3(-0.075 + 0.05 * i, 0.016, -0.28), c + Vector3(-0.075 + 0.05 * i, 0.016, 0.28), dk, Vector3(0, 1, 0))
	else:
		bx(pt, c.x - 0.012, c.x + 0.012, c.y - 0.115, c.y + 0.115, c.z - 0.38, c.z + 0.38, FRESH.darkened(0.25))
		pg(pt, [c + Vector3(0.014, -0.1, -0.31), c + Vector3(0.014, 0.1, -0.31), c + Vector3(0.014, 0.1, 0.31), c + Vector3(0.014, -0.1, 0.31)], col, Vector3(1, 0, 0))
		for i in 4:
			ln(pt, c + Vector3(0.016, -0.075 + 0.05 * i, -0.28), c + Vector3(0.016, -0.075 + 0.05 * i, 0.28), dk, Vector3(1, 0, 0))


const PAN := Vector3(15.12, 2.86, 1.62)              # the panel the air engineer changes
const WASHX := 14.12


## Four sections in the direction of the air: mixing box, filter wall (door open), red-hot coil, two fans.
static func air_handler(S: Array, slot_dirt: float, wash: Dictionary) -> void:
	plinth(S, AHU0 - 0.1, AHU1 + 0.1, 0.95, AHUF + 0.1, 0.22)
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	var yf := AHUF
	var fr := Color8(122, 132, 138)
	bx(pt, AHU0 - 0.03, AHU1 + 0.03, 1.02, yf + 0.03, 0.22, 0.46, ORANGE.darkened(0.1))
	bx(pt, AHU0, AHU1, 1.05, yf - 0.12, 0.46, 3.3, CREAM)
	# front skin only where the sections are closed: x ranges
	for d in [[AHU0, 14.68], [16.72, AHU1]]:
		bx(pt, d[0], d[1], yf - 0.12, yf, 0.46, 3.3, CREAM)
	var q := M.part(S, 1, 0.3)
	for x in [AHU0, 14.68, 15.72, 16.72, 18.1, AHU1]:
		bx(q, x - 0.03, x + 0.03, yf - 0.12, yf + 0.025, 0.46, 3.3, fr)
	bx(q, AHU0, AHU1, yf - 0.12, yf + 0.025, 3.2, 3.32, fr)
	bx(q, AHU0, AHU1, yf - 0.12, yf + 0.025, 0.46, 0.56, fr)
	ln(q, Vector3(AHU0, yf + 0.028, 3.02), Vector3(14.65, yf + 0.028, 3.02), FRESH, Vector3(0, 1, 0))
	# mixing box: access door with a handle, two damper levers, a dial
	bx(q, 13.82, 14.5, yf, yf + 0.012, 0.7, 2.5, CREAM.lightened(0.12))
	bx(q, 14.4, 14.46, yf + 0.012, yf + 0.05, 1.4, 1.8, HAZ_K)
	for k in 2:
		cyh(q, Vector3(13.95 + 0.3 * k, yf, 2.78), Vector3(13.95 + 0.3 * k, yf + 0.04, 2.78), 0.14, STEEL_D, 8)
		rod(q, Vector3(13.95 + 0.3 * k, yf + 0.05, 2.78), Vector3(14.03 + 0.3 * k, yf + 0.05, 3.0), 0.05, RED)
	# filter wall: dark box, 4 x 3 pleated panels; one of them is being changed
	pg(q, [Vector3(14.71, yf - 0.1, 0.56), Vector3(15.69, yf - 0.1, 0.56), Vector3(15.69, yf - 0.1, 3.2), Vector3(14.71, yf - 0.1, 3.2)], Color8(24, 28, 30), Vector3(0, 1, 0))
	for i in 4:
		for k in 3:
			var c := Vector3(14.87 + 0.25 * i - 0.0, yf - 0.05, 0.98 + 0.86 * k - 0.0)
			if i == 1 and k == 1:
				if slot_dirt >= 0.0:
					fpanel(q, Vector3(PAN.x, yf - 0.05, 1.84), slot_dirt)
				continue
			fpanel(q, c, [0.1, 0.45, 0.2, 0.3, 0.6, 0.0, 0.35, 0.5, 0.15, 0.05, 0.4, 0.25][i * 3 + k])
	# the filter section's door, swung open to the right
	bx(q, 15.7, 15.74, yf, yf + 0.44, 0.6, 3.1, CREAM.lightened(0.05))
	bx(q, 15.74, 15.76, yf + 0.3, yf + 0.36, 1.5, 1.8, HAZ_K)
	# coil: copper return bends over glowing fins, hot when the plant runs
	var hot := LSTATE in ["work", "idle", "nocrew"]
	pg(q, [Vector3(15.78, yf - 0.1, 0.56), Vector3(16.69, yf - 0.1, 0.56), Vector3(16.69, yf - 0.1, 3.2), Vector3(15.78, yf - 0.1, 3.2)], Color8(92, 30, 24) if hot else Color8(38, 34, 36), Vector3(0, 1, 0))
	for i in 11:
		var x := 15.82 + 0.083 * i
		ln(q, Vector3(x, yf - 0.095, 0.6), Vector3(x, yf - 0.095, 3.16), Color8(150, 60, 42) if hot else Color8(80, 84, 88), Vector3(0, 1, 0))
	for k in 7:
		var z := 0.76 + 0.36 * k
		rod(q, Vector3(15.82, yf - 0.06, z), Vector3(16.65, yf - 0.06, z), 0.075, Color8(236, 112, 60) if hot else Color8(150, 92, 60))
		cyh(q, Vector3(16.65 if k % 2 == 0 else 15.82, yf - 0.06, z), Vector3(16.65 if k % 2 == 0 else 15.82, yf - 0.06, minf(z + 0.36, 3.1)), 0.075, Color8(206, 122, 66), 6)
	if moving():
		glow(q, Vector3(16.25, yf + 0.25, 0.05), 3.2, Color(1.0, 0.4, 0.2, 0.2))
	# two axial fans behind wire guards, 1.9 m across
	var a := TAU * mph() * 3.0
	for i in 2:
		var cx := 17.42 + 1.38 * i
		cyh(q, Vector3(cx, yf, 1.86), Vector3(cx, yf + 0.06, 1.86), 1.18, fr, 26)
		cyh(q, Vector3(cx, yf + 0.06, 1.86), Vector3(cx, yf + 0.065, 1.86), 1.04, Color8(20, 26, 32), 26)
		for j in 6:
			var t := a * (1.0 if i == 0 else -1.0) + j * TAU / 6.0
			var t2 := t + 0.5
			pg(q, [Vector3(cx + cos(t) * 0.05, yf + 0.07, 1.86 + sin(t) * 0.2), Vector3(cx + cos(t) * 0.245, yf + 0.07, 1.86 + sin(t) * 0.98),
				Vector3(cx + cos(t2) * 0.245, yf + 0.07, 1.86 + sin(t2) * 0.98), Vector3(cx + cos(t2) * 0.05, yf + 0.07, 1.86 + sin(t2) * 0.2)], [Color8(196, 206, 210), Color8(150, 162, 170)][j % 2], Vector3(0, 1, 0))
		cyh(q, Vector3(cx, yf + 0.07, 1.86), Vector3(cx, yf + 0.1, 1.86), 0.26, ORANGE, 10)
		for r in [0.55, 0.85]:
			for j in 20:
				var t0 := TAU * j / 20.0
				var t1 := TAU * (j + 1) / 20.0
				ln(q, Vector3(cx + cos(t0) * r / 4.0, yf + 0.105, 1.86 + sin(t0) * r), Vector3(cx + cos(t1) * r / 4.0, yf + 0.105, 1.86 + sin(t1) * r), Color8(70, 78, 84), Vector3(0, 1, 0))
	# control box, conduit; roof seams, supply plenum with a flexible collar
	bx(q, 18.02, 18.2, yf + 0.025, yf + 0.12, 1.2, 2.3, CWHITE)
	for k in 3:
		bx(q, 18.07, 18.15, yf + 0.12, yf + 0.135, 1.45 + 0.27 * k, 1.6 + 0.27 * k, lc(Color8(100, 220, 110)) if k == 2 else [RED, HIVIS][k])
	for x in [14.68, 15.72, 16.72, 18.1]:
		bx(pt, x - 0.02, x + 0.02, 1.05, yf, 3.3, 3.37, fr)
	bx(pt, 17.3, 19.0, 1.25, 2.1, 3.3, 3.55, HAZ_K)
	bx(pt, 17.3, 19.0, 1.25, 2.1, 3.55, 3.95, ZINC)
	for d in [[17.3, 3.95, 19.0, 3.55], [17.3, 3.55, 19.0, 3.95]]:
		ln(pt, Vector3(d[0], 2.102, d[1]), Vector3(d[2], 2.102, d[3]), SS_D, Vector3(0, 1, 0))
	for y in [1.4, 1.8, 2.2, 2.6]:   # east end panel joints, a louvre
		ln(pt, Vector3(AHU1 + 0.003, y, 0.5), Vector3(AHU1 + 0.003, y, 3.25), fr, Vector3(1, 0, 0))
	bx(pt, 14.9, 16.4, 1.5, 2.3, 3.3, 3.5, CREAM.darkened(0.12))
	bx(pt, 14.95, 15.3, 1.55, 1.9, 3.5, 3.62, STEEL_D)
	for d in [[13.78, 14.9, 1.2], [13.78, 17.2, 2.75], [19.42, 19.42, 0.0]]:   # guard rail along the front and the east end of the roof
		if d[2] > 0.0 and d[2] < 2.0:
			continue
		var a0 := Vector2(d[0], 2.78) if d[2] > 0.0 else Vector2(19.42, 1.15)
		var a1 := Vector2(19.42, 2.78)
		var m := 9 if d[2] > 0.0 else 3
		for z in [3.85, 4.3]:
			rod(pt, Vector3(a0.x, a0.y, z), Vector3(a1.x, a1.y, z), 0.035, HIVIS)
		for i in m + 1:
			var g := a0.lerp(a1, float(i) / m)
			rod(pt, Vector3(g.x, g.y, 3.3), Vector3(g.x, g.y, 4.3), 0.035, HIVIS)
	for s in [-0.09, 0.09]:
		rod(pt, Vector3(AHU1 + 0.05, 2.0 + s, 0.25), Vector3(AHU1 + 0.05, 2.0 + s, 4.2), 0.045, HIVIS)
	for k in 8:
		ln(pt, Vector3(AHU1 + 0.06, 1.91, 0.6 + 0.4 * k), Vector3(AHU1 + 0.06, 2.09, 0.6 + 0.4 * k), HIVIS)
	for h in [[16.85, 17.2, 1.4, 2.0], [16.85, 17.2, 2.2, 2.6], [19.08, 19.35, 1.5, 2.3]]:   # hatches with handles
		bx(pt, h[0], h[1], h[2], h[3], 3.3, 3.4, CREAM.darkened(0.2))
		ln(pt, Vector3(h[0] + 0.08, h[3] - 0.08, 3.41), Vector3(h[1] - 0.08, h[3] - 0.08, 3.41), HAZ_K)
	if BSTAGE >= 4:   # supply main: along the north wall over the lift, down the west wall, out to the riser
		# out of the fan box: a bolted collar, a mitred bend, then along the wall
		cz(pt, 18.15, 1.72, 3.95, 4.03, 0.74, SS_D, 18)
		cz(pt, 18.15, 1.72, 4.03, 4.12, 0.64, HAZ_K, 18)
		var bend := [Vector3(18.15, 1.72, 4.05), Vector3(18.15, 1.72, 4.55), Vector3(18.15, 1.69, 4.75), Vector3(18.15, 1.63, 4.9), Vector3(18.15, 1.55, 4.98), Vector3(18.15, 1.45, 5.0)]
		for i in bend.size() - 1:
			cyh(pt, bend[i], bend[i + 1], 0.5, ZINC.lerp(FRESH, 0.3).darkened(0.12 * (i % 2)), 16)
		cz(pt, 18.15, 1.72, 4.22, 4.44, 0.53, FRESH, 16)
		duct(S, [Vector3(18.15, 1.45, 5.0), Vector3(18.15, 0.62, 5.0), Vector3(0.55, 0.62, 5.0), Vector3(0.55, 7.42, 5.0), Vector3(0.55, 7.42, 3.2), Vector3(-0.8, 7.42, 3.2)], 0.5, FRESH)
	_washer(S, wash)


## Cabinet that blows a filter panel clean: a dirty panel goes in below, rides up through the air knives, waits clean on top.
static func _washer(S: Array, wsh: Dictionary) -> void:
	var pt := M.part(S, 1)
	var x0 := WASHX - 0.19
	var x1 := WASHX + 0.19
	bx(pt, x0, x1, 3.12, 3.16, 0.0, 2.7, SKID)
	bx(pt, x0, x0 + 0.03, 3.16, 3.5, 0.0, 2.7, SKID)
	bx(pt, x1 - 0.03, x1, 3.16, 3.5, 0.0, 2.7, SKID)
	bx(pt, x0, x1, 3.12, 3.5, 2.7, 2.95, SKID.lightened(0.1))
	bx(pt, x0, x1, 3.16, 3.5, 0.0, 0.5, SKID)
	pg(pt, [Vector3(x0 + 0.03, 3.165, 0.5), Vector3(x1 - 0.03, 3.165, 0.5), Vector3(x1 - 0.03, 3.165, 2.7), Vector3(x0 + 0.03, 3.165, 2.7)], Color8(22, 28, 34), Vector3(0, 1, 0))
	cz(pt, x0 + 0.1, 3.3, 2.95, 3.15, 0.2, ORANGE, 8)
	cz(pt, x1 - 0.08, 3.4, 2.95, 3.3, 0.1, lc(Color8(100, 220, 110)), 8)
	var q := M.part(S, 1, 0.2)
	for p in wsh.get("panels", []):   # [z, dirt]
		fpanel(q, Vector3(WASHX, 3.42, p[0]), p[1])
	if bool(wsh.get("air", false)):
		for k in 7:
			var u := fposmod(PH * 9.0 + k / 7.0, 1.0)
			dot(q, x0 + 0.05 + 0.045 * k, 3.45, 1.55 + 0.2 * u, Color8(200, 236, 250))


# ------------------------------------------------------------------ 3 carbon dioxide scrubbers
static func scrubbers(S: Array) -> void:
	plinth(S, 6.45, 11.2, 7.65, 10.25, 0.12, Color8(136, 142, 130))
	if BSTAGE >= 2:   # yellow-topped spill kerb
		var k := M.part(S, 0)
		for e in [[6.45, 11.2, 10.2, 10.25], [11.15, 11.2, 7.65, 10.25], [6.45, 6.5, 7.65, 10.25]]:
			bx(k, e[0], e[1], e[2], e[3], 0.12, 0.32, HIVIS)
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	for i in 2:
		var x: float = SCR[i].x
		var y: float = SCR[i].y
		cz(pt, x, y, 0.12, 0.5, 1.5, STEEL_D, 20)
		cz(pt, x, y, 0.5, 5.3, 1.32, SS.lightened(0.06), 22)
		cz(pt, x, y, 5.3, 5.75, 1.32, SS, 22, 0.55)
		for z in [0.5, 1.75, 3.95, 5.2]:
			cz(pt, x, y, z, z + 0.14, 1.45, SS_D, 22)
			for j in 9:
				var t := -0.5 + TAU * j / 18.0
				bx(pt, x + cos(t) * 0.35 - 0.014, x + cos(t) * 0.35 + 0.014, y + sin(t) * 0.35 - 0.014, y + sin(t) * 0.35 + 0.014, z - 0.1, z + 0.24, HAZ_K)
		# tall sight glass on the face to the camera: spray falling over the packing, the liquid sump below
		var q := M.part(S, 1, 0.4)
		var c := Vector2(x, y) + Vector2(1, 1) * 0.245
		var r := Vector2(0.7071, -0.7071)
		var quad := func(hw: float, z0: float, z1: float, n: float, col: Color) -> void:
			var m := c + Vector2(n, n)
			pg(q, [Vector3(m.x - r.x * hw, m.y - r.y * hw, z0), Vector3(m.x + r.x * hw, m.y + r.y * hw, z0), Vector3(m.x + r.x * hw, m.y + r.y * hw, z1), Vector3(m.x - r.x * hw, m.y - r.y * hw, z1)], col, Vector3.ZERO)
		quad.call(0.15, 0.72, 1.62, 0.0, HAZ_K)
		quad.call(0.115, 0.8, 1.54, 0.004, Color8(28, 60, 60))
		quad.call(0.115, 0.8, 1.22 + 0.03 * sin(TAU * mph() * 2.0 + i), 0.008, AMINE)
		quad.call(0.15, 2.05, 3.85, 0.0, HAZ_K)
		quad.call(0.115, 2.13, 3.77, 0.004, Color8(30, 74, 76) if LSTATE != "power" else Color8(20, 28, 30))
		for k in 4:   # packing rings
			quad.call(0.115, 2.24 + 0.4 * k, 2.32 + 0.4 * k, 0.006, Color8(120, 132, 128))
		if moving():
			for k in 16:
				var u := fposmod(PH * 6.0 + k * 0.382, 1.0)
				var o := -0.1 + 0.2 * fposmod(k * 0.618, 1.0)
				var m := c + r * o + Vector2(0.01, 0.01)
				ln(q, Vector3(m.x, m.y, 3.7 - 1.5 * u), Vector3(m.x, m.y, 3.56 - 1.5 * u), AMINE.lightened(0.45))
		dial(pt, x - 0.12, y + 0.37, 4.6, 0.22, 0.4 + 0.1 * i, HOT)
		valve(pt, x + 0.3, y + 0.33, 0.85, RED)
	# stripper: a slimmer hot column in red-brown lagging with steel straps, the vapour head on top
	var sx := STRIP.x
	var sy := STRIP.y
	cz(pt, sx, sy, 0.12, 0.7, 1.05, STEEL_D, 18)
	cz(pt, sx, sy, 0.7, 5.6, 0.9, Color8(168, 78, 56), 18)
	for k in 6:
		cz(pt, sx, sy, 1.0 + 0.84 * k, 1.09 + 0.84 * k, 0.95, SS, 18)
	cz(pt, sx, sy, 5.6, 6.0, 0.9, SS, 18, 0.35)
	cyh(pt, Vector3(sx - 0.02, sy + 0.3, 1.2), Vector3(sx + 0.45, sy + 0.3, 1.2), 0.42, SS, 14)      # reboiler
	cyh(pt, Vector3(sx + 0.45, sy + 0.3, 1.2), Vector3(sx + 0.49, sy + 0.3, 1.2), 0.5, HOT, 14)
	dial(pt, sx - 0.02, sy + 0.26, 3.2, 0.24, 0.8, HOT)
	# plate heat exchanger between lean and rich liquid, two circulation pumps in front
	bx(pt, 9.55, 9.62, 9.55, 9.95, 0.12, 1.75, SKID)
	bx(pt, 10.18, 10.25, 9.55, 9.95, 0.12, 1.75, SKID)
	for k in 9:
		bx(pt, 9.63 + 0.06 * k, 9.665 + 0.06 * k, 9.58, 9.92, 0.3, 1.6, SS if k % 2 == 0 else SS_D)
	for z in [0.4, 1.55]:
		rod(pt, Vector3(9.5, 9.96, z), Vector3(10.3, 9.96, z), 0.05, HAZ_K)
	pump(S, 7.25, 9.8, Color8(40, 128, 118), 0.72)
	pump(S, 8.55, 9.8, Color8(120, 112, 50), 0.72)
	# liquid lines: rich down and across to the stripper, lean back to the spray heads
	pipe(S, [Vector3(7.3, 9.12, 0.62), Vector3(8.95, 9.12, 0.62), Vector3(9.05, 9.8, 0.62)], RICH, 0.1, true, 5)
	pipe(S, [Vector3(8.3, 9.8, 1.35), Vector3(8.3, 10.05, 2.0), Vector3(9.7, 10.05, 2.0), Vector3(9.7, 9.98, 1.5)], RICH, 0.1, true, 5)
	pipe(S, [Vector3(10.1, 9.98, 1.5), Vector3(10.1, 10.05, 2.35), Vector3(10.95, 10.05, 2.35), Vector3(10.95, 8.9, 2.35), Vector3(10.95, 8.9, 5.1), Vector3(10.6, 8.75, 5.1)], RICH, 0.1, true, 5)
	pipe(S, [Vector3(10.0, 9.98, 0.5), Vector3(10.0, 10.12, 0.5), Vector3(7.0, 10.12, 0.5), Vector3(6.95, 9.8, 0.75)], AMINE, 0.1, true, 5)
	pipe(S, [Vector3(7.03, 9.8, 1.35), Vector3(7.03, 9.45, 2.6), Vector3(8.1, 9.25, 2.6), Vector3(8.1, 9.25, 5.0), Vector3(7.62, 8.95, 5.0)], AMINE, 0.1, true, 5)
	pipe(S, [Vector3(8.1, 9.25, 5.0), Vector3(8.65, 9.02, 5.0)], AMINE, 0.1, false)
	if BSTAGE < 4:
		return
	# stale air in from the riser, at the foot of both towers; clean air out of their heads, over the aisle
	for p in [1.7, 4.6]:
		hanger(S, p, 8.25, 3.25, 0.5)
	duct(S, [Vector3(-0.8, 8.25, 3.25), Vector3(5.85, 8.25, 3.25), Vector3(5.85, 8.25, 1.15), Vector3(5.85, 9.35, 1.15), Vector3(6.65, 9.35, 1.15), Vector3(7.05, 9.0, 1.15)], 0.5, STALE, 2.6)
	cyh(pt, Vector3(7.5, 8.55, 1.15), Vector3(8.75, 8.55, 1.15), 0.42, ZINC, 12)
	cyh(pt, Vector3(7.95, 8.55, 1.15), Vector3(8.02, 8.55, 1.15), 0.47, STALE, 12)
	if LSTATE == "damaged":   # the length over the aisle has come down
		duct(S, [Vector3(7.3, 8.75, 5.7), Vector3(7.3, 8.75, 6.3), Vector3(12.9, 8.75, 6.3), Vector3(12.9, 7.1, 6.3)], 0.42, FRESH, 3.2)
		duct(S, [Vector3(12.9, 4.6, 6.3), Vector3(12.9, 1.75, 6.3), Vector3(13.95, 1.75, 6.3), Vector3(13.95, 1.75, 3.3)], 0.42, FRESH, 3.2)
		duct(S, [Vector3(11.6, 6.9, 0.45), Vector3(13.3, 5.75, 0.45)], 0.42, FRESH, 2.4)
		for e in [Vector3(12.9, 7.1, 6.3), Vector3(12.9, 4.6, 6.3), Vector3(13.3, 5.75, 0.45)]:
			cyh(pt, e, e + Vector3(0.0, 0.02, 0.0), 0.36, HAZ_K, 14)
	else:
		duct(S, [Vector3(7.3, 8.75, 5.7), Vector3(7.3, 8.75, 6.3), Vector3(8.95, 8.75, 6.3), Vector3(12.9, 8.75, 6.3), Vector3(12.9, 1.75, 6.3), Vector3(13.95, 1.75, 6.3), Vector3(13.95, 1.75, 3.3)], 0.42, FRESH, 3.2)
	cyh(pt, Vector3(8.95, 8.75, 5.7), Vector3(8.95, 8.75, 6.3), 0.42, ZINC, 12)
	stand(S, 12.9, 7.1, 5.9)
	stand(S, 12.9, 4.95, 5.9)
	# the carbon dioxide leaves by its own thin grey pipe
	pipe(S, [Vector3(10.45, 8.6, 5.95), Vector3(10.45, 8.6, 6.9), Vector3(10.45, 7.75, 6.9), Vector3(6.2, 7.75, 6.9), Vector3(6.2, 7.75, 4.1), Vector3(-0.6, 7.86, 4.1)], Color8(110, 114, 118), 0.11, true, 6)
	stand(S, 6.2, 7.75, 4.0)


# ------------------------------------------------------------------ 4 oxygen
## One pressure-swing skid as in the photograph: two tall dark vessels, four thin sieve columns, a white cabinet with
## vents, screen and red switch, steel pipework with angle valves on a black pallet.
static func psa(S: Array, x: float, y: float, n: int) -> void:
	if BSTAGE < 2:
		return
	var pt := M.part(S, 1)
	bx(pt, x, x + 1.3, y, y + 0.95, 0.0, 0.18, HAZ_K)
	if BSTAGE < 3:
		return
	for i in 2:
		var vx := x + 0.27 + 0.68 * i
		cz(pt, vx, y + 0.3, 0.18, 0.5, 0.35, PSAK, 14, 0.78)
		cz(pt, vx, y + 0.3, 0.5, 2.9, 0.78, PSAK, 18)
		cz(pt, vx, y + 0.3, 2.9, 3.2, 0.78, PSAK, 18, 0.3)
		cz(pt, vx, y + 0.3, 3.2, 3.4, 0.24, HAZ_K, 8)
		cz(pt, vx, y + 0.3, 1.95, 2.1, 0.81, OXY, 18)
		cz(pt, vx, y + 0.3, 1.7, 1.78, 0.81, CWHITE, 18)
		for d in [-0.12, 0.12]:
			cz(pt, vx + d, y + 0.62, 0.55, 2.65, 0.15, SS_D, 8)
			cz(pt, vx + d, y + 0.62, 2.65, 2.75, 0.2, HAZ_K, 8)
	bx(pt, x + 0.36, x + 0.94, y + 0.62, y + 0.84, 0.85, 2.35, CWHITE)
	for k in 5:
		for d in [0.4, 0.82]:
			ln(pt, Vector3(x + d, y + 0.843, 2.18 - 0.09 * k), Vector3(x + d + 0.08, y + 0.843, 2.18 - 0.09 * k), STEEL_D, Vector3(0, 1, 0))
	bx(pt, x + 0.53, x + 0.77, y + 0.84, y + 0.855, 1.25, 2.2, SS)
	screen(pt, x + 0.56, x + 0.74, y + 0.858, 1.75, 2.1)
	cyh(pt, Vector3(x + 0.65, y + 0.85, 1.48), Vector3(x + 0.65, y + 0.88, 1.48), 0.13, RED, 8)
	# the two beds take turns: the lamp over the working one is lit
	var bed := int(floorf(mph() * 2.0 + 0.5 * n)) % 2
	for i in 2:
		var on := i == bed and LSTATE == "work"
		cz(pt, x + 0.27 + 0.68 * i, y + 0.52, 3.05, 3.25, 0.13, Color8(120, 255, 150) if on else Color8(50, 84, 58), 8)
		if on:
			glow(pt, Vector3(x + 0.27 + 0.68 * i, y + 0.52, 3.15), 0.9, Color(0.4, 1.0, 0.5, 0.25))
	for i in 2:   # pipework at the front, angle valves
		var vx := x + 0.22 + 0.68 * i
		rod(pt, Vector3(vx, y + 0.76, 0.3), Vector3(vx, y + 0.76, 0.85), 0.07, SS.lightened(0.2))
		rod(pt, Vector3(vx + 0.18, y + 0.8, 0.3), Vector3(vx + 0.1, y + 0.76, 0.95), 0.06, SS.lightened(0.2))
		cyh(pt, Vector3(vx + 0.05, y + 0.8, 0.55), Vector3(vx + 0.13, y + 0.86, 0.55), 0.09, CWHITE, 6)
	rod(pt, Vector3(x + 0.08, y + 0.86, 0.34), Vector3(x + 1.22, y + 0.86, 0.34), 0.07, SS.lightened(0.2))
	rod(pt, Vector3(x + 0.27, y + 0.3, 3.45), Vector3(x + 0.95, y + 0.3, 3.45), 0.09, SS.lightened(0.15))


## One 50-litre bottle: dark body, white shoulder, brass valve; the full ones carry a green collar.
static func bottle(pt: Dictionary, x: float, y: float, z: float, full := true) -> void:
	cz(pt, x, y, z, z + 1.35, 0.18, Color8(104, 116, 130), 8)
	cz(pt, x, y, z + 1.18, z + 1.3, 0.185, OXY if full else HIVIS, 8)
	cz(pt, x, y, z + 1.35, z + 1.55, 0.17, CWHITE, 8, 0.06)
	cz(pt, x, y, z + 1.55, z + 1.66, 0.06, Color8(206, 164, 70), 6)


## The reserve: two rows of bottles in a chained rack, a green header with a coiled tail to each. level = share full.
static func bottle_bank(S: Array, level: float, slot: int) -> void:   # slot: 0 none, 1 empty bottle, 2 full bottle in the free place
	if BSTAGE < 2:
		return
	var pt := M.part(S, 1)
	var x0 := 11.75
	var x1 := 15.15
	bx(pt, x0, x1, BANK_Y - 0.25, BANK_Y + 0.13, 0.0, 0.12, STEEL_D)
	if BSTAGE < 3:
		return
	for x in [x0, 12.85, 13.98, x1 - 0.04]:
		bx(pt, x, x + 0.04, BANK_Y - 0.25, BANK_Y - 0.21, 0.0, 2.4, HIVIS)
		bx(pt, x, x + 0.04, BANK_Y + 0.1, BANK_Y + 0.13, 0.0, 0.95, HIVIS)
		beam(pt, Vector3(x + 0.02, BANK_Y - 0.23, 0.95), Vector3(x + 0.02, BANK_Y + 0.12, 0.95), 0.06, 0.06, HIVIS)
	var n := 28
	for i in n:
		var c := i % 14
		var row := i / 14
		var x := x0 + 0.17 + 0.235 * c
		var y := BANK_Y - 0.14 + 0.16 * row
		if row == 1 and c == 13:
			if slot > 0 and BSTAGE >= 4:
				bottle(pt, SLOT_X, y, 0.12, slot == 2)
			continue
		if BSTAGE >= 4 or i % 3 == 0:
			bottle(pt, x, y, 0.12, float(i) / n < level)
	rod(pt, Vector3(x0, BANK_Y + 0.12, 0.92), Vector3(x1 - 0.42, BANK_Y + 0.12, 0.92), 0.04, SS)
	if BSTAGE < 4:
		return
	rod(pt, Vector3(x0, BANK_Y - 0.22, 2.3), Vector3(x1, BANK_Y - 0.22, 2.3), 0.09, OXY)
	for c in 14:
		var x := x0 + 0.17 + 0.235 * c
		hose(pt, [Vector3(x, BANK_Y - 0.21, 2.28), Vector3(x + 0.05, BANK_Y - 0.12, 2.12), Vector3(x + 0.02, BANK_Y - 0.05, 1.95), Vector3(x, BANK_Y + 0.0, 1.76)], OXY.lightened(0.25), 0.03)
	dial(pt, 12.0, BANK_Y - 0.17, 2.62, 0.26, 0.15 + 0.7 * level, OXY.darkened(0.2))


## Filling post: compressor in a cage, one filling place with a hinged guard, a tall pressure column that climbs.
static func filler(S: Array, port: int, press: float) -> void:   # port: 0 empty, 1 bottle being filled, 2 full
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	var x := FILL_X
	var y := BANK_Y
	bx(pt, x - 0.62, x - 0.2, y - 0.25, y + 0.1, 0.0, 0.2, STEEL_D)
	bx(pt, x - 0.6, x - 0.22, y - 0.22, y + 0.06, 0.2, 0.95, ORANGE)
	cz(pt, x - 0.41, y - 0.08, 0.95, 1.5, 0.3, SS_D, 10)
	for k in 4:
		cz(pt, x - 0.41, y - 0.08, 1.0 + 0.13 * k, 1.05 + 0.13 * k, 0.36, SS, 10)
	bx(pt, x - 0.17, x + 0.25, y - 0.24, y - 0.16, 0.0, 2.5, CWHITE)
	bx(pt, x - 0.17, x + 0.25, y - 0.16, y + 0.12, 0.0, 0.1, STEEL_D)
	pg(pt, [Vector3(x + 0.12, y - 0.158, 0.7), Vector3(x + 0.21, y - 0.158, 0.7), Vector3(x + 0.21, y - 0.158, 2.35), Vector3(x + 0.12, y - 0.158, 2.35)], HAZ_K, Vector3(0, 1, 0))
	pg(pt, [Vector3(x + 0.135, y - 0.156, 0.76), Vector3(x + 0.195, y - 0.156, 0.76), Vector3(x + 0.195, y - 0.156, 0.76 + 1.52 * press), Vector3(x + 0.135, y - 0.156, 0.76 + 1.52 * press)], OXY.lightened(0.3), Vector3(0, 1, 0))
	dial(pt, x - 0.06, y - 0.155, 2.15, 0.2, press, HOT)
	cz(pt, x + 0.2, y - 0.2, 2.5, 2.8, 0.12, lc(Color8(100, 220, 110)) if port != 1 else Color8(255, 190, 60), 8)
	if port > 0 and BSTAGE >= 4:
		bottle(pt, x, y + 0.02, 0.1, port == 2)
		if port == 1:
			hose(pt, [Vector3(x - 0.06, y - 0.15, 1.95), Vector3(x - 0.1, y - 0.04, 1.6), Vector3(x - 0.04, y + 0.0, 1.62), Vector3(x, y + 0.02, 1.74)], OXY.lightened(0.25), 0.04)
	elif BSTAGE >= 4:
		hose(pt, [Vector3(x - 0.06, y - 0.15, 1.95), Vector3(x - 0.09, y - 0.08, 1.5), Vector3(x - 0.08, y - 0.1, 1.1)], OXY.lightened(0.25), 0.04)


# ------------------------------------------------------------------ 5 heat: pumps, tanks, manifold
## Industrial heat pump skid as in the photograph: blue base frame, finned motor and compressor, silver lagged vessel
## with a bright elbow, the tall evaporator with its dials, the white switch cabinet with vents.
static func heat_pump(S: Array, x: float, y: float) -> void:
	if BSTAGE < 2:
		return
	var pt := M.part(S, 1)
	var x1 := x + 3.2
	for yy in [y, y + 0.92]:
		beam(pt, Vector3(x, yy, 0.16), Vector3(x1, yy, 0.16), 0.2, 0.3, SKID)
	for i in 6:
		beam(pt, Vector3(x + 0.05 + 0.62 * i, y, 0.16), Vector3(x + 0.05 + 0.62 * i, y + 0.92, 0.16), 0.16, 0.2, SKID.darkened(0.15))
	if BSTAGE < 3:
		return
	# evaporator: tall blue shell, dials down its front
	cz(pt, x + 0.33, y + 0.42, 0.3, 2.7, 0.95, SKID, 18)
	cz(pt, x + 0.33, y + 0.42, 2.7, 2.95, 0.95, SKID, 18, 0.5)
	for z in [0.65, 2.45]:
		cz(pt, x + 0.33, y + 0.42, z, z + 0.12, 1.05, SKID.darkened(0.25), 18)
	for k in 3:
		dial(pt, x + 0.3, y + 0.68, 1.08 + 0.52 * k, 0.17, [0.3, 0.6, 0.5][k] + 0.05 * sin(TAU * mph() * 4.0 + k), HOT)
	# compressor and finned motor on their raised bed
	var sh := 0.006 * sin(TAU * mph() * 16.0) if moving() else 0.0
	bx(pt, x + 0.85, x + 2.3, y + 0.3, y + 0.82, 0.3, 0.75, SKID.darkened(0.08))
	cyh(pt, Vector3(x + 0.9, y + 0.56 + sh, 1.2), Vector3(x + 1.3, y + 0.56 + sh, 1.2), 0.56, SKID, 14)
	for k in 3:
		cyh(pt, Vector3(x + 0.95 + 0.13 * k, y + 0.56 + sh, 1.2), Vector3(x + 0.99 + 0.13 * k, y + 0.56 + sh, 1.2), 0.66, SKID.darkened(0.2), 14)
	cyh(pt, Vector3(x + 1.3, y + 0.56, 1.2), Vector3(x + 1.48, y + 0.56, 1.2), 0.24, HIVIS, 10)
	cyh(pt, Vector3(x + 1.48, y + 0.56 + sh, 1.25), Vector3(x + 2.2, y + 0.56 + sh, 1.25), 0.6, SKID.lightened(0.08), 16)
	for k in 7:
		cyh(pt, Vector3(x + 1.54 + 0.085 * k, y + 0.56 + sh, 1.25), Vector3(x + 1.57 + 0.085 * k, y + 0.56 + sh, 1.25), 0.68, SKID.darkened(0.12), 16)
	cyh(pt, Vector3(x + 2.2, y + 0.56, 1.25), Vector3(x + 2.24, y + 0.56, 1.25), 0.5, HAZ_K, 14)
	bx(pt, x + 1.72, x + 1.98, y + 0.42, y + 0.7, 1.85, 2.15, SKID)
	# condenser: silver lagged drum above and behind, the bright elbow
	cyh(pt, Vector3(x + 0.75, y + 0.2, 2.35), Vector3(x + 2.2, y + 0.2, 2.35), 0.52, SS.lightened(0.18), 18)
	for k in 4:
		cyh(pt, Vector3(x + 0.8 + 0.44 * k, y + 0.2, 2.35), Vector3(x + 0.84 + 0.44 * k, y + 0.2, 2.35), 0.56, SS_D, 18)
	cyh(pt, Vector3(x + 1.1, y + 0.45, 1.7), Vector3(x + 1.1, y + 0.45, 3.1), 0.24, SS.lightened(0.22), 12)
	cyh(pt, Vector3(x + 1.1, y + 0.45, 3.1), Vector3(x + 0.55, y + 0.42, 3.25), 0.24, SS.lightened(0.22), 12)
	cyh(pt, Vector3(x + 0.55, y + 0.42, 3.25), Vector3(x + 0.38, y + 0.42, 2.8), 0.24, SS.lightened(0.22), 12)
	for xx in [x + 0.9, x + 2.0]:
		bx(pt, xx, xx + 0.05, y + 0.08, y + 0.12, 0.3, 1.95, SKID)
	# white cabinet, three doors
	bx(pt, x + 2.42, x1, y + 0.42, y + 0.85, 0.32, 2.75, Color8(232, 234, 226))
	for i in 3:
		var a := x + 2.42 + 0.26 * i
		ln(pt, Vector3(a, y + 0.853, 0.36), Vector3(a, y + 0.853, 2.72), STEEL, Vector3(0, 1, 0))
		for k in 4:
			ln(pt, Vector3(a + 0.06, y + 0.853, 2.55 - 0.09 * k), Vector3(a + 0.2, y + 0.853, 2.55 - 0.09 * k), STEEL_D, Vector3(0, 1, 0))
			ln(pt, Vector3(a + 0.06, y + 0.853, 0.85 - 0.09 * k), Vector3(a + 0.2, y + 0.853, 0.85 - 0.09 * k), STEEL_D, Vector3(0, 1, 0))
	screen(pt, x + 2.99, x + 3.13, y + 0.856, 1.75, 2.15)
	bx(pt, x + 2.47, x + 2.56, y + 0.85, y + 0.9, 1.45, 1.7, RED)
	for k in 3:
		bx(pt, x + 2.72 + 0.06 * k, x + 2.75 + 0.06 * k, y + 0.85, y + 0.865, 1.9, 2.0, lc(Color8(100, 220, 110)) if k == 0 else HIVIS)


## Hot water store: silver cladding with riveted seams; a wide window strip shows how far down the hot layer reaches.
static func heat_tank(S: Array, x: float, y: float, level: float) -> void:
	plinth(S, x - 0.62, x + 0.62, y - 0.62, y + 0.62, 0.22)
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	cz(pt, x, y, 0.22, TH, TR, Color8(196, 202, 204), 28)
	cz(pt, x, y, TH, TH + 0.4, TR, Color8(206, 212, 214), 28, TR * 0.45)
	cz(pt, x, y, TH + 0.4, TH + 0.62, 0.4, STEEL_D, 10)
	for z in [0.3, 1.55, 2.8, 4.05, 5.2]:
		cz(pt, x, y, z, z + 0.08, TR + 0.035, Color8(132, 140, 144), 28)
	cz(pt, x, y, TH - 0.55, TH - 0.28, TR + 0.03, HOT, 28)
	cz(pt, x, y, 0.42, 0.66, TR + 0.03, COOL, 28)
	var q := M.part(S, 1, 0.3)
	var c := Vector2(x, y) + Vector2(1, 1) * (TR + 0.1) / 4.0 * 0.7071
	var r := Vector2(0.7071, -0.7071)
	var quad := func(hw: float, z0: float, z1: float, n: float, col: Color) -> void:
		var m := c + Vector2(n, n)
		pg(q, [Vector3(m.x - r.x * hw, m.y - r.y * hw, z0), Vector3(m.x + r.x * hw, m.y + r.y * hw, z0), Vector3(m.x + r.x * hw, m.y + r.y * hw, z1), Vector3(m.x - r.x * hw, m.y - r.y * hw, z1)], col, Vector3.ZERO)
	quad.call(0.12, 0.85, 4.65, 0.0, HAZ_K)
	for k in 10:   # hot above, cool below
		var u := (k + 0.5) / 10.0
		var hotl := u > 1.0 - level
		var col := HOT.lerp(Color8(255, 176, 70), (1.0 - u) / maxf(0.1, level)) if hotl else COOL.lerp(Color8(70, 150, 210), u)
		if BSTAGE < 4:
			col = Color8(50, 54, 58)
		quad.call(0.085, 0.95 + 0.36 * k, 1.27 + 0.36 * k, 0.004, col if LSTATE != "power" else col.darkened(0.3))
	# ladder with a cage hoop
	var lx := x + TR / 4.0 + 0.03
	for s in [-0.08, 0.08]:
		rod(q, Vector3(lx, y - 0.1 + s, 0.2), Vector3(lx, y - 0.1 + s, TH + 0.5), 0.045, HIVIS)
	for k in 12:
		ln(q, Vector3(lx, y - 0.18, 0.5 + 0.42 * k), Vector3(lx, y - 0.02, 0.5 + 0.42 * k), HIVIS)


## Heating manifold: a red supply header over a blue return header on a frame; six circuits, each with a hand wheel.
static func manifold(S: Array, turn: float, val: float) -> void:
	if BSTAGE < 2:
		return
	var pt := M.part(S, 1)
	var x0 := 7.75
	var x1 := 11.05
	var y := MAN_Y
	for x in [x0 + 0.05, 9.4, x1 - 0.1]:
		bx(pt, x, x + 0.05, y - 0.22, y - 0.17, 0.0, 2.5, STEEL_D)
		bx(pt, x - 0.03, x + 0.08, y - 0.25, y + 0.1, 0.0, 0.08, STEEL_D)
	if BSTAGE < 3:
		return
	cyh(pt, Vector3(x0, y - 0.1, 2.0), Vector3(x1, y - 0.1, 2.0), 0.3, HOT, 14)
	cyh(pt, Vector3(x0, y - 0.1, 0.6), Vector3(x1, y - 0.1, 0.6), 0.3, COOL, 14)
	for h in [2.0, 0.6]:
		for x in [x0, x1]:
			cyh(pt, Vector3(x - 0.02, y - 0.1, h), Vector3(x + 0.02, y - 0.1, h), 0.38, SS_D, 14)
	for i in 6:
		var x: float = MAN_X[i]
		cz(pt, x, y - 0.1, 2.25, 3.0, 0.11, HOT, 8)
		cz(pt, x + 0.14, y - 0.1, 0.85, 3.0, 0.11, COOL, 8)
		cz(pt, x, y - 0.1, 2.4, 2.62, 0.17, SS_D, 8)
		cyh(pt, Vector3(x, y - 0.08, 1.25), Vector3(x, y + 0.03, 1.25), 0.09, SS_D, 6)
		cz(pt, x, y - 0.1, 0.9, 1.75, 0.1, HOT.darkened(0.1), 8)
		cz(pt, x, y - 0.1, 1.12, 1.38, 0.18, SS_D, 8)
		wheel(M.part(S, 1, 0.3), x, y + 0.04, 1.25, 0.24, turn if i == 0 else 0.5 * i, RED)
		dial(pt, x + 0.02, y + 0.02, 1.78, 0.13, val if i == 0 else 0.45 + 0.06 * (i % 3), HOT)
	bx(pt, x0, x1, y - 0.2, y + 0.0, 3.0, 3.1, SS_D)
	pump(S, 9.3, 12.75, Color8(196, 60, 44), 0.8)
	pump(S, 10.4, 12.75, Color8(196, 60, 44), 0.8)


## Cap of a rock loop: heat drawn from the rock 100 m down.
static func rock_loop(S: Array, x: float, y: float) -> void:
	if BSTAGE < 2:
		return
	var pt := M.part(S, 1)
	cz(pt, x, y, 0.0, 0.16, 0.75, Color8(120, 122, 116), 14)
	if BSTAGE < 3:
		return
	cz(pt, x, y, 0.16, 0.75, 0.34, Color8(40, 60, 90), 12)
	cz(pt, x, y, 0.75, 0.9, 0.44, SS_D, 12)
	for i in 6:
		cz(pt, x + cos(TAU * i / 6.0) * 0.085, y + sin(TAU * i / 6.0) * 0.085, 0.9, 0.98, 0.05, HAZ_K, 5)
	valve(pt, x, y, 1.1, COOL)


# ------------------------------------------------------------------ 6 control position
## Mimic board 11 m long: the air circuit in lamps, three great bars for oxygen, carbon dioxide and warmth.
static func board(S: Array) -> void:
	if BSTAGE < 2:
		return
	var pt := M.part(S, 1)
	var x0 := 4.35
	var x1 := 7.3
	var y := 11.45
	for x in [x0 + 0.1, 5.8, x1 - 0.14]:
		bx(pt, x, x + 0.05, y - 0.2, y - 0.14, 0.0, 3.3, STEEL_D)
	if BSTAGE < 3:
		return
	bx(pt, x0, x1, y - 0.14, y, 0.75, 3.3, Color8(52, 68, 78))
	bx(pt, x0 - 0.03, x1 + 0.03, y - 0.16, y + 0.03, 3.3, 3.42, SS_D)
	var q := M.part(S, 1, 0.2)
	var on := LSTATE != "power" and BSTAGE >= 4
	var line := func(a: Vector2, b: Vector2, col: Color) -> void:
		var c := col if on else col.darkened(0.7)
		for d in [0.0, 0.1]:
			ln(q, Vector3(a.x, y + 0.004, a.y + d), Vector3(b.x, y + 0.004, b.y + d), c, Vector3(0, 1, 0))
	# the circuit: people (figure) -> scrubber -> air handler -> people
	line.call(Vector2(4.5, 1.2), Vector2(5.05, 1.2), STALE)
	line.call(Vector2(5.05, 1.2), Vector2(5.05, 1.7), STALE)
	line.call(Vector2(5.05, 2.4), Vector2(5.05, 2.85), FRESH)
	line.call(Vector2(5.05, 2.85), Vector2(5.75, 2.85), FRESH)
	line.call(Vector2(4.5, 1.2), Vector2(4.5, 2.6), STALE)
	bx(q, 4.97, 5.13, y, y + 0.02, 1.75, 2.4, AMINE if on else AMINE.darkened(0.7))
	cyh(q, Vector3(5.6, y, 2.3), Vector3(5.6, y + 0.02, 2.3), 0.42, FRESH if on else FRESH.darkened(0.7), 14)
	cyh(q, Vector3(5.6, y + 0.02, 2.3), Vector3(5.6, y + 0.03, 2.3), 0.28, Color8(28, 38, 46), 12)
	line.call(Vector2(5.6, 1.85), Vector2(5.6, 1.2), FRESH)
	line.call(Vector2(5.2, 1.2), Vector2(5.6, 1.2), FRESH)
	if on and moving():
		var u := fposmod(PH * 4.0, 1.0)
		bx(q, lerpf(4.52, 5.0, u), lerpf(4.52, 5.0, u) + 0.05, y, y + 0.03, 1.16, 1.36, STALE.lightened(0.6))
		bx(q, 5.02, 5.08, y, y + 0.03, lerpf(2.4, 2.8, u), lerpf(2.4, 2.8, u) + 0.12, FRESH.lightened(0.6))
	# three bars with a white mark where they should stand
	var lv: Array = {"work": [0.7, 0.3, 0.66], "idle": [0.8, 0.2, 0.7], "power": [0.0, 0.0, 0.0], "nocrew": [0.55, 0.55, 0.5], "damaged": [0.35, 0.9, 0.3]}.get(LSTATE, [0.7, 0.3, 0.66])
	for i in 3:
		var bx0 := 6.05 + 0.4 * i
		pg(q, [Vector3(bx0, y + 0.004, 0.95), Vector3(bx0 + 0.26, y + 0.004, 0.95), Vector3(bx0 + 0.26, y + 0.004, 3.1), Vector3(bx0, y + 0.004, 3.1)], Color8(16, 22, 28), Vector3(0, 1, 0))
		var h: float = 1.0 + 2.05 * (float(lv[i]) + 0.02 * sin(TAU * mph() * 2.0 + i))
		if on:
			pg(q, [Vector3(bx0 + 0.04, y + 0.006, 1.0), Vector3(bx0 + 0.22, y + 0.006, 1.0), Vector3(bx0 + 0.22, y + 0.006, h), Vector3(bx0 + 0.04, y + 0.006, h)], [OXY.lightened(0.25), STALE.lightened(0.1), HOT.lightened(0.1)][i], Vector3(0, 1, 0))
		ln(q, Vector3(bx0, y + 0.008, [2.35, 1.7, 2.3][i]), Vector3(bx0 + 0.26, y + 0.008, [2.35, 1.7, 2.3][i]), CWHITE, Vector3(0, 1, 0))


## Sloped control desk with keys, two screens and a telephone; the stool.
static func console(S: Array, x: float, y: float) -> void:
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	bx(pt, x - 0.62, x + 0.62, y - 0.2, y + 0.08, 0.0, 0.82, Color8(96, 112, 122))
	pg(pt, [Vector3(x - 0.62, y + 0.1, 0.84), Vector3(x + 0.62, y + 0.1, 0.84), Vector3(x + 0.62, y - 0.14, 1.12), Vector3(x - 0.62, y - 0.14, 1.12)], Color8(150, 162, 164), Vector3(0, 0.5, 0.86))
	bx(pt, x - 0.62, x + 0.62, y - 0.2, y - 0.14, 0.82, 1.14, Color8(96, 112, 122))
	for i in 11:
		for k in 2:
			dot(pt, x - 0.55 + 0.1 * i, y + 0.03 - 0.08 * k, 0.94 + 0.09 * k, lc([Color8(100, 230, 120), HIVIS, FRESH, RED][(i + k * 2) % 4]) if LSTATE == "power" else [Color8(100, 230, 120), HIVIS, FRESH, RED][(i + k * 2) % 4])
	for i in 2:
		var sx := x - 0.42 + 0.46 * i
		bx(pt, sx, sx + 0.36, y - 0.22, y - 0.17, 1.15, 1.85, Color8(30, 34, 38))
		screen(pt, sx + 0.02, sx + 0.34, y - 0.168, 1.2, 1.8)
	bx(pt, x + 0.5, x + 0.58, y - 0.1, y + 0.06, 1.0, 1.12, RED)
	cz(pt, x - 0.34, y + 0.42, 0.0, 0.07, 0.38, STEEL_D, 12)
	cz(pt, x - 0.34, y + 0.42, 0.07, 0.5, 0.09, STEEL_L, 8)
	cz(pt, x - 0.34, y + 0.42, 0.5, 0.62, 0.38, Color8(50, 66, 90), 12)


## Hand-cranked ventilator for the worst day: a cast fan case on a pedestal, a long crank, a canvas sleeve to the header.
static func hand_fan(S: Array, x: float, y: float) -> void:
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	bx(pt, x - 0.22, x + 0.22, y - 0.16, y + 0.16, 0.0, 0.1, STEEL_D)
	bx(pt, x - 0.07, x + 0.07, y - 0.08, y + 0.04, 0.1, 0.8, Color8(150, 60, 44))
	cyh(pt, Vector3(x, y - 0.1, 1.25), Vector3(x, y + 0.02, 1.25), 0.6, Color8(176, 72, 52), 16)
	cyh(pt, Vector3(x, y + 0.02, 1.25), Vector3(x, y + 0.05, 1.25), 0.42, Color8(120, 48, 36), 14)
	cz(pt, x + 0.1, y - 0.04, 1.5, 2.15, 0.22, Color8(206, 196, 164), 10)
	rod(pt, Vector3(x, y + 0.06, 1.25), Vector3(x + 0.09, y + 0.06, 0.95), 0.06, SS)
	rod(pt, Vector3(x + 0.09, y + 0.05, 0.95), Vector3(x + 0.09, y + 0.13, 0.95), 0.06, HAZ_K)


## Spare fan rotor on a cradle.
static func spare_fan(S: Array, x: float, y: float) -> void:
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	bx(pt, x - 0.3, x + 0.3, y - 0.12, y + 0.12, 0.0, 0.16, PALLET)
	for d in [-0.2, 0.2]:
		beam(pt, Vector3(x + d, y, 0.16), Vector3(x, y, 1.05), 0.1, 0.1, SKID)
	for j in 6:
		var t := j * TAU / 6.0 + 0.3
		pg(pt, [Vector3(x + cos(t) * 0.04, y + 0.05, 1.05 + sin(t) * 0.16), Vector3(x + cos(t) * 0.23, y + 0.05, 1.05 + sin(t) * 0.92),
			Vector3(x + cos(t + 0.55) * 0.23, y + 0.05, 1.05 + sin(t + 0.55) * 0.92), Vector3(x + cos(t + 0.55) * 0.04, y + 0.05, 1.05 + sin(t + 0.55) * 0.16)], [Color8(206, 214, 218), Color8(150, 162, 170)][j % 2], Vector3(0, 1, 0))
	cyh(pt, Vector3(x, y, 1.05), Vector3(x, y + 0.08, 1.05), 0.24, ORANGE, 10)
