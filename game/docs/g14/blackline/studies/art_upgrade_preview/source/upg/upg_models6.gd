## Art upgrade batch 4, giants (2026-12-11): Zenith, Meteor, Pathmaker. Authored in metres at about final size.
const P = preload("upg_pose.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const V = preload("res://tools/art/g12_roster_models_veh.gd")
const U = preload("upg_models.gd")
const K = preload("upg_models2.gd")

const UP := Vector3(0, 0, 1)
const FWD := Vector3(1, 0, 0)
const BACK := Vector3(-1, 0, 0)
const BROWN := Color8(98, 66, 50)
const TANP := Color8(160, 146, 104)
const DECK := Color8(92, 98, 94)
const MARK := Color8(214, 214, 204)
const FLAME := Color8(255, 170, 70)
const FLAME_C := Color8(255, 236, 170)


static func hexs(w: float, zc: float, h: float, top := 0.7, bot := 0.6, yo := 0.0) -> PackedVector2Array:
	return PackedVector2Array([Vector2(yo + w, zc), Vector2(yo + top * w, zc + h), Vector2(yo - top * w, zc + h), Vector2(yo - w, zc),
		Vector2(yo - bot * w, zc - h), Vector2(yo + bot * w, zc - h)])


static func bsec(y0: float, y1: float, z0: float, z1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(y0, z0), Vector2(y1, z0), Vector2(y1, z1), Vector2(y0, z1)])


static func q4(x0: float, x1: float, y0: float, y1: float, z: float) -> Array:
	return [Vector3(x0, y0, z), Vector3(x0, y1, z), Vector3(x1, y1, z), Vector3(x1, y0, z)]


## Deck plating over a flat rectangle: seams every `step` metres both ways, rivets beside the cross seams.
static func plating(pt: Dictionary, T: Dictionary, x0: float, x1: float, y0: float, y1: float, z: float, step: float, col := U.SEAM) -> void:
	var nx := int(absf(x1 - x0) / step)
	for i in range(1, nx):
		var x := lerpf(x0, x1, float(i) / nx)
		M.dline(pt, T, Vector3(x, y0, z), Vector3(x, y1, z), col, UP)
		U._rivets(pt, T, Vector3(x + 0.25, y0 + 0.3, z), Vector3(x + 0.25, y1 - 0.3, z), int(absf(y1 - y0) / 0.9), UP)
	var ny := int(absf(y1 - y0) / (step * 1.5))
	for i in range(1, ny):
		var y := lerpf(y0, y1, float(i) / ny)
		M.dline(pt, T, Vector3(x0, y, z), Vector3(x1, y, z), col, UP)


static func hatch(pt: Dictionary, T: Dictionary, c: Vector3, w: float, h: float) -> void:
	U._rect(pt, T, [c + Vector3(w, -h, 0), c + Vector3(-w, -h, 0), c + Vector3(-w, h, 0), c + Vector3(w, h, 0)], U.DARK, UP)
	M.dline(pt, T, c + Vector3(0, -h * 0.6, 0), c + Vector3(0, h * 0.6, 0), U.STEEL, UP)
	for e: Array in [[1, 1], [1, -1], [-1, 1], [-1, -1]]:
		M.dpx(pt, T, c + Vector3(e[0] * w * 0.75, e[1] * h * 0.75, 0), U.RIVET, UP)


## Guard rail: stanchions with a top wire.
static func rail(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, h := 1.0) -> void:
	var n := maxi(2, int(a.distance_to(b) / 1.6))
	M.dline(pt, T, a + Vector3(0, 0, h), b + Vector3(0, 0, h), U.STEEL_D)
	M.dline(pt, T, a + Vector3(0, 0, h * 0.5), b + Vector3(0, 0, h * 0.5), U.STEEL_D)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		M.dline(pt, T, p, p + Vector3(0, 0, h), U.STEEL_D)


static func circle(pt: Dictionary, T: Dictionary, c: Vector3, r: float, col: Color, n := 28) -> void:
	for i in n:
		M.dline(pt, T, c + Vector3(cos(TAU * i / n), sin(TAU * i / n), 0) * r, c + Vector3(cos(TAU * (i + 1) / n), sin(TAU * (i + 1) / n), 0) * r, col, UP)


static func tpoly(pt: Dictionary, T: Dictionary, p: Array, nl := UP) -> void:
	M.dpoly(pt, T, p, U.TEAMG, nl, true)


## Twin-gun armoured turret on a barbette. r = half size, bl = barrel length.
static func turret(S: Array, T: Dictionary, c: Vector3, r: float, yaw: float, bl: float, lay := 2.0, el := 0.1) -> void:
	var Tt := M.sub(T, c, yaw)
	var pt := M.part(S, lay)
	var sk: Array = L.rp(U.HULL)
	var dk: Array = L.rp(U.HULL_D)
	L.cylz(pt, Tt, 0.0, 0.0, 0.0, r * 0.3, r * 1.15, dk, 14)
	L.bx(pt, Tt, -r * 1.1, r * 0.95, -r * 0.9, r * 0.9, r * 0.28, r * 1.1, sk, Vector3(r * 0.55, r * 0.2, r * 0.22))
	L.bx(pt, Tt, r * 0.55, r * 1.05, -r * 0.62, r * 0.62, r * 0.4, r * 0.9, L.rp(U.PLATE))
	L.bx(pt, Tt, -r * 0.75, -r * 0.3, -r * 0.25, r * 0.25, r * 1.1, r * 1.2, L.rp(U.PLATE))      # closed roof hatch
	L.cylz(pt, Tt, r * 0.1, -r * 0.45, r * 1.1, r * 1.3, r * 0.14, L.rp(U.DARK), 6)              # sight head
	for s: float in [-1.0, 1.0]:
		var b0 := Vector3(r * 0.95, s * r * 0.34, r * 0.66)
		var b1 := b0 + Vector3(bl, 0, bl * el)
		L.rod(pt, Tt, b0, b1, r * 0.07, L.rp(U.DARK), 6)
		L.rod(pt, Tt, b0, b0.lerp(b1, 0.3), r * 0.12, dk, 6)
		L.rod(pt, Tt, b0.lerp(b1, 0.93), b1, r * 0.1, L.rp(U.STEEL_D), 6)
		L.bx(pt, Tt, -r * 0.3, r * 0.2, minf(s * r * 0.9, s * r * 1.12), maxf(s * r * 0.9, s * r * 1.12), r * 0.55, r * 0.85, dk)     # rangefinder ear
		M.dpx(pt, Tt, Vector3(r * 0.21, s * r * 1.02, r * 0.72), U.GL_SKY, FWD)
		M.dline(pt, Tt, Vector3(-r * 0.9, s * r * 0.92, r * 0.4), Vector3(r * 0.5, s * r * 0.92, r * 0.4), U.SEAM, Vector3(0, s, 0))
	var z := r * 1.1 + 0.03
	M.dpoly(pt, Tt, [Vector3(-r * 0.8, -r * 0.2, z), Vector3(-r * 0.55, -r * 0.2, z), Vector3(-r * 0.55, r * 0.2, z), Vector3(-r * 0.8, r * 0.2, z)], U.TEAMG, UP, true)


## Close-in gun: white radome over a rotary cannon.
static func ciws(S: Array, T: Dictionary, c: Vector3, yaw: float, lay := 2.0) -> void:
	var Tt := M.sub(T, c, yaw)
	var pt := M.part(S, lay)
	L.cylz(pt, Tt, 0.0, 0.0, 0.0, 0.8, 0.9, L.rp(U.HULL_D), 10)
	L.cylz(pt, Tt, 0.0, 0.0, 0.8, 2.0, 0.7, L.rp(U.WHITE), 10)
	L.cylz(pt, Tt, 0.0, 0.0, 2.0, 2.5, 0.7, L.rp(U.WHITE), 10, {}, 0.25)
	L.rod(pt, Tt, Vector3(0.5, 0, 0.9), Vector3(2.3, 0, 1.1), 0.14, L.rp(U.DARK), 6)
	M.dpx(pt, Tt, Vector3(0.72, 0, 1.6), U.DARK, FWD)


## Vertical-launch cells, nx by ny, each with its own hatch.
static func vls(pt: Dictionary, T: Dictionary, x0: float, y0: float, z: float, nx: int, ny: int, cell: float) -> void:
	L.bx(pt, T, x0 - 0.4, x0 + nx * cell + 0.4, y0 - 0.4, y0 + ny * cell + 0.4, z - 0.3, z + 0.35, L.rp(U.HULL_D))
	var zz := z + 0.37
	for i in nx:
		for j in ny:
			var cx := x0 + (i + 0.5) * cell
			var cy := y0 + (j + 0.5) * cell
			var h := cell * 0.4
			M.dpoly(pt, T, [Vector3(cx - h, cy - h, zz), Vector3(cx + h, cy - h, zz), Vector3(cx + h, cy + h, zz), Vector3(cx - h, cy + h, zz)], U.PLATE if (i + j) % 2 == 0 else U.HULL, UP)
			M.dpx(pt, T, Vector3(cx - h * 0.7, cy, zz + 0.01), U.DARK, UP)      # hinge


static func nozzle(S: Array, T: Dictionary, x: float, y: float, z: float, r: float, ln: float, burn: float) -> void:
	var pt := M.part(S, 1.2)
	L.cylf(pt, T, x - ln, x, r * 0.82, z, L.rp(U.STEEL_D), 16, {"edge": false}, r, y)
	L.cylf(pt, T, x - ln * 1.35, x - ln, r * 0.7, z, L.rp(U.DARK), 16, {"edge": false}, r * 0.82, y)
	for k in 8:
		var an := TAU * k / 8.0
		M.dline(pt, T, Vector3(x, y + cos(an) * r * 1.01, z + sin(an) * r * 1.01), Vector3(x - ln * 1.35, y + cos(an) * r * 0.71, z + sin(an) * r * 0.71), U.HOLE, Vector3(0, cos(an), sin(an)))
	var d: Array = []
	for k in 14:
		d.append(Vector3(x - ln * 1.36, y + cos(TAU * k / 14.0) * r * 0.66, z + sin(TAU * k / 14.0) * r * 0.66))
	M.dpoly(pt, T, d, U.HOLE, BACK)
	for k in 14:
		M.dpx(pt, T, Vector3(x - ln * 1.37, y + cos(TAU * k / 14.0) * r * 0.5, z + sin(TAU * k / 14.0) * r * 0.5), U.GLOW if burn <= 0.0 else FLAME_C, BACK)
	# heat-stained petal ring and glowing throat
	L.cylf(pt, T, x - ln * 1.5, x - ln * 1.35, r * 0.62, z, L.rp(Color8(70, 62, 58)), 16, {"edge": false}, r * 0.7, y)
	for k in 16:
		var an := TAU * k / 16.0
		M.dpx(pt, T, Vector3(x - ln * 1.2, y + cos(an) * r * 0.78, z + sin(an) * r * 0.78), Color8(150, 110, 80), Vector3(0, cos(an), sin(an)))
	if burn > 0.0:
		# rocket plume: white-hot at the throat, shock diamonds, cooling to blue at the tail
		var fl := M.part(S, 1.25)
		var x0 := x - ln * 1.5
		var ln2 := r * 3.6 * burn
		var segs := [[0.0, 0.62, Color8(252, 253, 255)], [0.07, 0.7, Color8(232, 244, 255)], [0.2, 0.64, Color8(204, 232, 255)], [0.26, 0.6, Color8(246, 251, 255)],
			[0.3, 0.57, Color8(176, 218, 254)], [0.5, 0.42, Color8(150, 202, 250)], [0.55, 0.38, Color8(222, 240, 255)], [0.59, 0.35, Color8(126, 184, 246)],
			[0.8, 0.18, Color8(100, 158, 236)], [1.0, 0.02, Color8(100, 158, 236)]]
		for i in segs.size() - 1:
			var c: Color = segs[i][2]
			L.cylf(fl, T, x0 - ln2 * float(segs[i + 1][0]), x0 - ln2 * float(segs[i][0]), r * float(segs[i + 1][1]), z, [c, c, c, c, c], 12, {"edge": false}, r * float(segs[i][1]), y)
		for k in 8:      # bright streaks along the first half of the plume
			var an := TAU * k / 8.0 + 0.2
			M.dline(fl, T, Vector3(x0 - ln2 * 0.02, y + cos(an) * r * 0.64, z + sin(an) * r * 0.64), Vector3(x0 - ln2 * 0.09, y + cos(an) * r * 0.8, z + sin(an) * r * 0.8), Color8(255, 255, 255), Vector3(0, cos(an), sin(an)))
			M.dline(fl, T, Vector3(x0 - ln2 * 0.38, y + cos(an) * r * 0.62, z + sin(an) * r * 0.62), Vector3(x0 - ln2 * 0.5, y + cos(an) * r * 0.42, z + sin(an) * r * 0.42), Color8(206, 234, 255), Vector3(0, cos(an), sin(an)))


static func windows(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, dn: Vector3, n: int, ref: Vector3) -> void:
	for i in n:
		var p0 := a.lerp(b, (i + 0.08) / n)
		var p1 := a.lerp(b, (i + 0.92) / n)
		U._pane(pt, T, [p0, p1, p1 + dn, p0 + dn], ref, false)


# ---------------------------------------------------------------- aerofoil surfaces
## Tapered aerofoil panel: W = [root LE, root TE, tip LE, tip TE, normal, root thickness, tip thickness].
## Sharp leading edge, crown at 14 % chord, thin trailing edge. `le` = ramp for the leading-edge strip.
static func fo(W: Array, u: float, c: float, sd := 1.0, out := 0.04) -> Vector3:
	var a: Vector3 = (W[0] as Vector3).lerp(W[2], u)
	var b: Vector3 = (W[1] as Vector3).lerp(W[3], u)
	var th := lerpf(float(W[5]), float(W[6]), u)
	var h := 0.0
	if c < 0.14:
		h = lerpf(0.0, 0.5, c / 0.14)
	elif c < 0.6:
		h = lerpf(0.5, 0.42, (c - 0.14) / 0.46)
	else:
		h = lerpf(0.42, 0.05, (c - 0.6) / 0.4)
	return a.lerp(b, c) + (W[4] as Vector3) * (sd * (h * th + out))


static func foil(pt: Dictionary, T: Dictionary, rl: Vector3, rt: Vector3, tl: Vector3, tt: Vector3, nrm: Vector3, th0: float, th1: float,
		rp: Array, le: Array = [], cap := true) -> Array:
	var n := nrm
	if n == Vector3.ZERO:
		n = (tl - rl).cross(rt - rl).normalized()
	var W := [rl, rt, tl, tt, n, th0, th1]
	var cs := [0.0, 0.14, 0.6, 1.0]
	var ref := (rl + rt + tl + tt) * 0.25
	for sd: float in [1.0, -1.0]:
		for i in 3:
			var q := [fo(W, 0.0, cs[i], sd, 0.0), fo(W, 1.0, cs[i], sd, 0.0), fo(W, 1.0, cs[i + 1], sd, 0.0), fo(W, 0.0, cs[i + 1], sd, 0.0)]
			M.face(pt, T, q, ref, le if (i == 0 and not le.is_empty()) else rp)
	if cap:
		var tip: Array = []
		for c: float in cs:
			tip.append(fo(W, 1.0, c, 1.0, 0.0))
		tip.append(fo(W, 1.0, 0.6, -1.0, 0.0))
		tip.append(fo(W, 1.0, 0.14, -1.0, 0.0))
		M.face(pt, T, tip, ref, rp)
	M.face(pt, T, [fo(W, 0.0, 1.0, 1.0, 0.0), fo(W, 1.0, 1.0, 1.0, 0.0), fo(W, 1.0, 1.0, -1.0, 0.0), fo(W, 0.0, 1.0, -1.0, 0.0)], ref, rp)
	return W


## Control surfaces on a foil: hinge line, surface breaks, actuator fairings poking past the trailing edge, static wicks.
static func controls(pt: Dictionary, T: Dictionary, W: Array, breaks: Array, fair: Array, sd := 1.0) -> void:
	var nl: Vector3 = (W[4] as Vector3) * sd
	M.dline(pt, T, fo(W, float(breaks[0]), 0.72, sd), fo(W, float(breaks[breaks.size() - 1]), 0.72, sd), U.DARK, nl)
	for u: float in breaks:
		M.dline(pt, T, fo(W, u, 0.72, sd), fo(W, u, 1.0, sd), U.DARK, nl)
	for u: float in fair:
		var h := fo(W, u, 0.66, -1.0, 0.25)
		var e := fo(W, u, 1.0, -1.0, 0.1)
		L.rod(pt, T, h, e + (e - h).normalized() * 1.6, 0.34, L.rp(U.HULL_D), 6)
		M.dpx(pt, T, fo(W, u, 0.72, sd), U.STEEL, nl)
	for i in 4:
		var e := fo(W, 0.3 + i * 0.2, 1.0, sd)
		M.dline(pt, T, e, e + (fo(W, 0.3 + i * 0.2, 1.0, sd) - fo(W, 0.3 + i * 0.2, 0.9, sd)).normalized() * 0.8, U.DARK)


static func fpanel(pt: Dictionary, T: Dictionary, W: Array, u0: float, u1: float, c0: float, c1: float, sd := 1.0, col := U.TEAMG, team := true) -> void:
	M.dpoly(pt, T, [fo(W, u0, c0, sd), fo(W, u1, c0, sd), fo(W, u1, c1, sd), fo(W, u0, c1, sd)], col, (W[4] as Vector3) * sd, team)


## Tail fin: foil with team panel both sides, rudder hinge, ladder rungs, tip light.
static func tailfin(pt: Dictionary, T: Dictionary, rl: Vector3, rt: Vector3, tl: Vector3, tt: Vector3, th: float, s: float) -> Array:
	var W := foil(pt, T, rl, rt, tl, tt, Vector3.ZERO, th, th * 0.4, L.rp(U.HULL_D), L.rp(BROWN))
	for sd: float in [1.0, -1.0]:
		var nl: Vector3 = (W[4] as Vector3) * sd
		fpanel(pt, T, W, 0.2, 0.86, 0.2, 0.58, sd)
		M.dline(pt, T, fo(W, 0.04, 0.72, sd), fo(W, 0.97, 0.72, sd), U.DARK, nl)
		M.dline(pt, T, fo(W, 0.5, 0.72, sd), fo(W, 0.5, 1.0, sd), U.DARK, nl)
		for i in 5:
			M.dline(pt, T, fo(W, 0.03 + i * 0.03, 0.62, sd), fo(W, 0.03 + i * 0.03, 0.68, sd), U.STEEL, nl)       # rungs
		for i in 3:
			M.dline(pt, T, fo(W, 0.07, 0.3 + i * 0.04, sd), fo(W, 0.12, 0.3 + i * 0.04, sd), U.STENCIL, nl)
	M.dpx(pt, T, tl.lerp(tt, 0.5) + Vector3(0, 0, 0.3), U.RED if s < 0.0 else U.GREEN, UP)
	return W


# ---------------------------------------------------------------- fittings
## Pipe run through the points, with a flange at every joint.
static func pipe(pt: Dictionary, T: Dictionary, pts: Array, r: float, col := U.STEEL_D) -> void:
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		L.rod(pt, T, a, b, r, L.rp(col), 6)
		if a.distance_to(b) > 4.0:
			var n := int(a.distance_to(b) / 4.0)
			for k in range(1, n):
				L.rod(pt, T, a.lerp(b, float(k) / n) - (b - a).normalized() * 0.12, a.lerp(b, float(k) / n) + (b - a).normalized() * 0.12, r * 1.5, L.rp(U.STEEL), 6)
	for p: Vector3 in pts:
		L.rod(pt, T, p - Vector3(0, 0, r * 1.3), p + Vector3(0, 0, r * 1.3), r * 1.25, L.rp(U.STEEL), 6)


## Hanging wire between two points.
static func cable(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, sag: float, col := U.DARK, n := 10) -> void:
	var prev := a
	for i in range(1, n + 1):
		var t := float(i) / n
		var p := a.lerp(b, t) - Vector3(0, 0, sag * 4.0 * t * (1.0 - t))
		M.dline(pt, T, prev, p, col)
		prev = p


## Closed deck hatch: raised coaming, lid, two hinges, handwheel.
static func hatchc(pt: Dictionary, T: Dictionary, c: Vector3, w := 0.8, h := 0.65) -> void:
	L.bx(pt, T, c.x - w, c.x + w, c.y - h, c.y + h, c.z - 0.1, c.z + 0.26, L.rp(U.HULL_D))
	L.bx(pt, T, c.x - w * 0.85, c.x + w * 0.85, c.y - h * 0.85, c.y + h * 0.85, c.z + 0.26, c.z + 0.36, L.rp(U.PLATE), Vector3(0.06, 0.06, 0.06))
	for e: float in [-0.5, 0.5]:
		L.bx(pt, T, c.x - w - 0.12, c.x - w * 0.8, c.y + e * h - 0.1, c.y + e * h + 0.1, c.z + 0.24, c.z + 0.42, L.rp(U.DARK))
	circle(pt, T, c + Vector3(0.1, 0, 0.37), minf(w, h) * 0.36, U.STEEL, 8)
	M.dpx(pt, T, c + Vector3(0.1, 0, 0.38), U.DARK, UP)


static func hatchr(pt: Dictionary, T: Dictionary, c: Vector3, r := 0.6) -> void:
	L.cylz(pt, T, c.x, c.y, c.z - 0.1, c.z + 0.24, r, L.rp(U.HULL_D), 10, {"edge": false})
	L.cylz(pt, T, c.x, c.y, c.z + 0.24, c.z + 0.34, r * 0.85, L.rp(U.PLATE), 10, {"edge": false})
	circle(pt, T, c + Vector3(0, 0, 0.36), r * 0.4, U.STEEL, 8)
	L.bx(pt, T, c.x - r - 0.1, c.x - r * 0.7, c.y - 0.12, c.y + 0.12, c.z + 0.2, c.z + 0.4, L.rp(U.DARK))


static func vent(pt: Dictionary, T: Dictionary, c: Vector3, r := 0.4) -> void:
	L.cylz(pt, T, c.x, c.y, c.z, c.z + 0.7, r * 0.6, L.rp(U.HULL_D), 8, {"edge": false})
	L.cylz(pt, T, c.x, c.y, c.z + 0.7, c.z + 0.95, r, L.rp(U.PLATE), 10, {"edge": false}, r * 0.6)
	L.cylz(pt, T, c.x, c.y, c.z + 0.55, c.z + 0.7, r, L.rp(U.DARK), 10, {"edge": false})


## Life-raft canister in a cradle, lying along x.
static func raft(pt: Dictionary, T: Dictionary, c: Vector3) -> void:
	L.bx(pt, T, c.x - 0.6, c.x + 0.6, c.y - 0.3, c.y + 0.3, c.z, c.z + 0.2, L.rp(U.DARK))
	L.cylf(pt, T, c.x - 0.85, c.x + 0.85, 0.42, c.z + 0.6, L.rp(U.WHITE), 10, {"edge": false}, 0.42, c.y)
	for e: float in [-0.4, 0.4]:
		L.cylf(pt, T, c.x + e - 0.06, c.x + e + 0.06, 0.45, c.z + 0.6, L.rp(U.DARK), 10, {"edge": false}, 0.45, c.y)


static func bollards(pt: Dictionary, T: Dictionary, c: Vector3) -> void:
	L.bx(pt, T, c.x - 0.7, c.x + 0.7, c.y - 0.3, c.y + 0.3, c.z, c.z + 0.12, L.rp(U.DARK))
	for e: float in [-0.4, 0.4]:
		L.cylz(pt, T, c.x + e, c.y, c.z, c.z + 0.6, 0.18, L.rp(U.STEEL_D), 6, {"edge": false})
		L.cylz(pt, T, c.x + e, c.y, c.z + 0.6, c.z + 0.7, 0.26, L.rp(U.STEEL_D), 6, {"edge": false})


## Hose reel on a frame with the hose end hanging.
static func reel(pt: Dictionary, T: Dictionary, c: Vector3, s: float) -> void:
	L.bx(pt, T, c.x - 0.7, c.x + 0.7, c.y - 0.6, c.y + 0.6, c.z, c.z + 0.15, L.rp(U.DARK))
	L.cylr(pt, T, c.x, c.z + 0.8, c.y - 0.45, c.y + 0.45, 0.62, L.rp(Color8(40, 40, 38)), 12, {"edge": false})
	L.cylr(pt, T, c.x, c.z + 0.8, c.y - 0.52, c.y - 0.45, 0.75, L.rp(U.HAZ.darkened(0.15)), 12, {"edge": false})
	L.cylr(pt, T, c.x, c.z + 0.8, c.y + 0.45, c.y + 0.52, 0.75, L.rp(U.HAZ.darkened(0.15)), 12, {"edge": false})
	L.rod(pt, T, c + Vector3(0.6, 0, 0.5), c + Vector3(1.5, s * 0.3, 0.12), 0.08, L.rp(Color8(40, 40, 38)), 5)
	M.dpx(pt, T, c + Vector3(1.55, s * 0.3, 0.2), U.STEEL, UP)


## Fire monitor: pedestal with a red nozzle.
static func monitor(pt: Dictionary, T: Dictionary, c: Vector3, yaw: float) -> void:
	L.cylz(pt, T, c.x, c.y, c.z, c.z + 0.9, 0.16, L.rp(U.RED.darkened(0.2)), 6, {"edge": false})
	L.rod(pt, T, c + Vector3(0, 0, 0.9), c + Vector3(cos(yaw) * 1.2, sin(yaw) * 1.2, 1.25), 0.11, L.rp(U.RED.darkened(0.1)), 6)
	M.dpx(pt, T, c + Vector3(0, 0, 1.05), U.STEEL, UP)


static func ladder(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, side: Vector3, nl: Vector3) -> void:
	M.dline(pt, T, a - side, b - side, U.STEEL, nl)
	M.dline(pt, T, a + side, b + side, U.STEEL, nl)
	var n := maxi(2, int(a.distance_to(b) / 0.4))
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n)
		M.dline(pt, T, p - side, p + side, U.STEEL, nl)


static func locker(pt: Dictionary, T: Dictionary, x0: float, x1: float, y0: float, y1: float, z: float, h: float, col := U.HULL_D) -> void:
	L.bx(pt, T, x0, x1, minf(y0, y1), maxf(y0, y1), z, z + h, L.rp(col))
	M.dline(pt, T, Vector3((x0 + x1) * 0.5, minf(y0, y1) + 0.08, z + h + 0.02), Vector3((x0 + x1) * 0.5, maxf(y0, y1) - 0.08, z + h + 0.02), U.DARK, UP)


## Engine nacelle: smooth barrel, intake scoop, two bands, fuel line along the top.
static func nacelle(S: Array, T: Dictionary, x0: float, x1: float, y: float, z: float, r: float, s: float, burn: float) -> void:
	var pt := M.part(S, 1.0)
	var dk: Array = L.rp(U.HULL_D)
	L.cylf(pt, T, x0, x1, r, z, dk, 20, {"edge": false}, r, y)
	L.cylf(pt, T, x1, x1 + r * 0.9, r, z, dk, 20, {"edge": false}, r * 0.55, y)
	for fx: float in [lerpf(x0, x1, 0.3), lerpf(x0, x1, 0.75)]:
		L.cylf(pt, T, fx - 0.2, fx + 0.2, r * 1.04, z, L.rp(U.STEEL_D), 20, {"edge": false}, r * 1.04, y)
	L.bx(pt, T, lerpf(x0, x1, 0.55), x1, y - r * 0.4, y + r * 0.4, z + r * 0.8, z + r * 1.18, dk, Vector3(r * 0.5, 0.2, 0.2))      # scoop
	for i in 4:
		M.dline(pt, T, Vector3(x1 - 0.3 - i * 0.5, y - r * 0.25, z + r * 1.2), Vector3(x1 - 0.3 - i * 0.5, y + r * 0.25, z + r * 1.2), U.HOLE, UP)
	pipe(pt, T, [Vector3(lerpf(x0, x1, 0.5), y + s * r * 0.7, z + r * 0.78), Vector3(x0 + 0.6, y + s * r * 0.7, z + r * 0.78)], r * 0.05)
	hatchc(pt, T, Vector3(lerpf(x0, x1, 0.18), y, z + r * 0.97), r * 0.16, r * 0.13)
	nozzle(S, T, x0, y, z, r * 0.96, r * 0.64, burn)


## Greenhouse cockpit in the Anvil's style: armoured sill, raked dark-framed canopy with four big windscreen panes,
## three side panes a side, two roof eyebrow panes, crew visible behind the glass, wipers, console glow, door, pitots.
static func cockpit(S: Array, T: Dictionary, c: Vector3, l: float, w: float, h: float, lay: float, rake := 0.4) -> void:
	var Tc := M.sub(T, c, 0.0)
	var pt := M.part(S, lay)
	var hl := l * 0.5
	var zs := h * 0.42
	var fr: Array = L.rp(Color8(52, 58, 60))
	L.bx(pt, Tc, -hl, hl + 0.15, -w, w, 0.0, zs, L.rp(U.HULL), Vector3(0.0, 0.0, 0.0))
	L.bx(pt, Tc, -hl, hl, -w, w, zs, h, fr, Vector3(l * rake, l * 0.12, w * 0.22))
	var ff := func(u: float, v: float) -> Vector3: return Vector3(hl - l * rake * v, u * (w - w * 0.22 * v), zs + (h - zs) * v)
	var fn := Vector3(h - zs, 0, l * rake).normalized()
	var ref := Vector3(0, 0, h * 0.5)
	for i in 4:
		var u0 := -0.95 + i * 0.485
		var u1 := u0 + 0.445
		U._pane(pt, Tc, [ff.call(u0, 0.9), ff.call(u1, 0.9), ff.call(u1, 0.1), ff.call(u0, 0.1)], ref, false)
		M.dline(pt, Tc, ff.call(u0 + 0.06, 0.78) + fn * 0.06, ff.call(u0 + 0.2, 0.34) + fn * 0.06, U.GL_GLARE, fn)
		M.dline(pt, Tc, ff.call(u0 + 0.11, 0.78) + fn * 0.06, ff.call(u0 + 0.22, 0.46) + fn * 0.06, U.GL_GLARE, fn)
		M.dline(pt, Tc, ff.call(u0 + 0.04, 0.14) + fn * 0.07, ff.call(u1 - 0.04, 0.14) + fn * 0.07, U.GLOW.darkened(0.25), fn)      # console glow
		if i == 1 or i == 2:      # pilots: seat back, shoulders, helmet with visor
			var um := (u0 + u1) * 0.5
			M.dpoly(pt, Tc, [ff.call(um - 0.13, 0.66) + fn * 0.05, ff.call(um + 0.13, 0.66) + fn * 0.05, ff.call(um + 0.13, 0.16) + fn * 0.05, ff.call(um - 0.13, 0.16) + fn * 0.05], Color8(34, 40, 44), fn)
			M.dpoly(pt, Tc, [ff.call(um - 0.17, 0.36) + fn * 0.06, ff.call(um + 0.17, 0.36) + fn * 0.06, ff.call(um + 0.19, 0.16) + fn * 0.06, ff.call(um - 0.19, 0.16) + fn * 0.06], Color8(78, 84, 70), fn)
			M.dpoly(pt, Tc, [ff.call(um - 0.085, 0.6) + fn * 0.07, ff.call(um + 0.085, 0.6) + fn * 0.07, ff.call(um + 0.095, 0.38) + fn * 0.07, ff.call(um - 0.095, 0.38) + fn * 0.07], Color8(58, 66, 62), fn)
			M.dline(pt, Tc, ff.call(um - 0.08, 0.47) + fn * 0.08, ff.call(um + 0.08, 0.47) + fn * 0.08, Color8(150, 120, 60), fn)
		M.dline(pt, Tc, ff.call(u0 + 0.22, 0.1) + fn * 0.09, ff.call(u0 + 0.36, 0.52) + fn * 0.09, U.STEEL, fn)                          # wiper
	for s: float in [-1.0, 1.0]:
		var sf := func(t: float, v: float) -> Vector3:
			var b := Vector3(lerpf(hl, -hl, t), s * w, zs)
			var tp := Vector3(lerpf(hl - l * rake, -hl + l * 0.12, t), s * w * 0.78, h)
			return b.lerp(tp, v)
		var sn := Vector3(0, s * (h - zs), w * 0.22).normalized()
		for e: Array in [[0.1, 0.36], [0.4, 0.64], [0.68, 0.9]]:
			U._pane(pt, Tc, [sf.call(e[0], 0.88), sf.call(e[1], 0.88), sf.call(e[1], 0.12), sf.call(e[0], 0.12)], ref, false)
			M.dline(pt, Tc, sf.call(float(e[0]) + 0.03, 0.75) + sn * 0.06, sf.call(float(e[0]) + 0.1, 0.35) + sn * 0.06, U.GL_GLARE, sn)
		# sill: crew door with handle and step rungs, stencil, rivet line, pitot probe, nav lamp
		var yy := s * (w + 0.03)
		var nl := Vector3(0, s, 0)
		U._rect(pt, Tc, [Vector3(-hl * 0.3, yy, zs - 0.06), Vector3(-hl * 0.75, yy, zs - 0.06), Vector3(-hl * 0.75, yy, 0.08), Vector3(-hl * 0.3, yy, 0.08)], U.DARK, nl)
		M.dline(pt, Tc, Vector3(-hl * 0.36, yy, zs * 0.55), Vector3(-hl * 0.44, yy, zs * 0.55), U.STEEL, nl)
		for i in 3:
			M.dline(pt, Tc, Vector3(hl * 0.3 - i * 0.16, yy, zs * 0.35), Vector3(hl * 0.3 - i * 0.16, yy, zs * 0.75), U.STENCIL, nl)
		U._rivets(pt, Tc, Vector3(hl, yy, zs - 0.08), Vector3(-hl, yy, zs - 0.08), int(l * 2.0), nl)
		L.rod(pt, Tc, Vector3(hl + 0.1, s * w * 0.7, zs * 0.6), Vector3(hl + 1.0, s * w * 0.72, zs * 0.6), 0.04, L.rp(U.STEEL), 4)
		M.dpx(pt, Tc, Vector3(hl + 0.17, s * w * 0.85, zs * 0.4), U.HOT, FWD)
		# roof eyebrow pane
		var rz := h + 0.0
		U._pane(pt, Tc, [Vector3(hl - l * rake - 0.15, s * w * 0.1, rz), Vector3(hl - l * rake - 0.15, s * w * 0.62, rz), Vector3(hl - l * rake - 0.15 - l * 0.14, s * w * 0.62, rz), Vector3(hl - l * rake - 0.15 - l * 0.14, s * w * 0.1, rz)], ref, false)
	# nose: avionics hatch, hazard sill band, roof: blade aerials, beacon, escape hatch
	for i in 6:
		M.dpoly(pt, Tc, [Vector3(hl + 0.16, -w + (i * 2 + 0.3) * w / 6.0, zs * 0.3), Vector3(hl + 0.16, -w + (i * 2 + 1.0) * w / 6.0, zs * 0.3), Vector3(hl + 0.16, -w + (i * 2 + 1.4) * w / 6.0, zs * 0.06), Vector3(hl + 0.16, -w + (i * 2 + 0.7) * w / 6.0, zs * 0.06)], U.HAZ, FWD)
	U._rect(pt, Tc, [Vector3(hl + 0.16, -w * 0.3, zs * 0.9), Vector3(hl + 0.16, w * 0.3, zs * 0.9), Vector3(hl + 0.16, w * 0.3, zs * 0.42), Vector3(hl + 0.16, -w * 0.3, zs * 0.42)], U.DARK, FWD)
	var bx := -hl + l * 0.3
	hatchr(pt, Tc, Vector3(bx, 0.0, h), minf(0.45, w * 0.2))
	for e: float in [-0.5, 0.5]:
		M.prism(pt, Tc, [Vector3(bx + 0.9, e * w - 0.03, h + 0.7), Vector3(bx + 0.9, e * w + 0.03, h + 0.7), Vector3(bx + 0.3, e * w + 0.03, h + 0.7), Vector3(bx + 0.3, e * w - 0.03, h + 0.7)], Vector3(0.25, 0, -0.7), L.rp(U.DARK))
	L.cylz(pt, Tc, bx - 0.9, 0.0, h, h + 0.22, 0.14, L.rp(U.RED), 6, {"edge": false})


# ====================================================================== ZENITH
## Flying battleship (owner size 104 m). Arrowhead hull with a brown armoured prow, cranked delta wings with missile
## bays and tip pods, bridge tower, 64-cell vertical launcher, four heavy twin turrets, six flank turrets, twin fins.
const ZS := [[52.0, 0.9, 6.0, 0.7], [43.0, 4.6, 6.0, 2.3], [28.0, 8.2, 6.0, 3.2], [6.0, 10.5, 6.0, 3.6], [-30.0, 10.5, 6.0, 3.6], [-43.0, 8.0, 6.0, 3.0]]


static func _zs(x: float) -> Array:
	for i in ZS.size() - 1:
		if x <= float(ZS[i][0]) and x >= float(ZS[i + 1][0]):
			var t := (float(ZS[i][0]) - x) / (float(ZS[i][0]) - float(ZS[i + 1][0]))
			return [lerpf(ZS[i][1], ZS[i + 1][1], t), lerpf(ZS[i][3], ZS[i + 1][3], t)]
	return [ZS[0][1], ZS[0][3]] if x > 0.0 else [ZS[5][1], ZS[5][3]]


static func _zd(x: float, y := 0.0) -> Vector3:   # point on the deck
	return Vector3(x, y, 6.0 + float(_zs(x)[1]) + 0.04)


static func _zside(x: float, t: float, s: float, out := 0.04) -> Vector3:   # upper hull flank, t 0 = chine, 1 = deck edge
	var e := _zs(x)
	return Vector3(x, s * (lerpf(float(e[0]), 0.7 * float(e[0]), t) + out), 6.0 + float(e[1]) * t + out * 0.5)


static func zenith(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(U.HULL)
	var dk: Array = L.rp(U.HULL_D)
	var pl: Array = L.rp(U.PLATE)
	var br: Array = L.rp(BROWN)
	var secs: Array = []
	for e: Array in ZS:
		secs.append([float(e[0]), hexs(e[1], e[2], e[3])])
	M.loft(pt, T, secs.slice(1), sk)
	M.loft(pt, T, secs.slice(0, 2), br)
	var DZ := 9.6
	var wg := M.part(S, 0.9)
	for s: float in [-1.0, 1.0]:
		# cranked delta: thick inner panel blended into the hull, thin outer panel, tip pod and winglet
		var Wi := foil(wg, T, Vector3(37.0, s * 7.0, 6.5), Vector3(-41.0, s * 7.0, 6.5), Vector3(4.0, s * 24.0, 6.1), Vector3(-35.0, s * 24.0, 6.1), UP, 3.6, 1.6, sk, br, false)
		var Wo := foil(wg, T, Vector3(4.0, s * 24.0, 6.1), Vector3(-35.0, s * 24.0, 6.1), Vector3(-29.0, s * 44.6, 5.7), Vector3(-38.5, s * 44.6, 5.7), UP, 1.6, 0.5, sk, br)
		fpanel(wg, T, Wi, 0.3, 0.97, 0.2, 0.58)
		fpanel(wg, T, Wo, 0.03, 0.9, 0.2, 0.58)
		controls(wg, T, Wi, [0.45, 0.98], [0.7])
		controls(wg, T, Wo, [0.03, 0.5, 0.95], [0.28, 0.74])
		M.dline(wg, T, fo(Wi, 1.0, 0.14), fo(Wi, 1.0, 0.72), U.DARK, UP)                      # panel joint at the crank
		# six closed missile-bay doors: darker lids with hinge blocks and a centre latch
		for i in 3:
			for j in 2:
				var W: Array = Wi if i == 0 else Wo
				var u := 0.7 if i == 0 else (0.22 + (i - 1) * 0.38)
				var c0 := 0.23 + j * 0.18
				var du := 0.12 if i == 0 else 0.13
				fpanel(wg, T, W, u - du, u + du, c0, c0 + 0.15, 1.0, U.TEAMG.darkened(0.28))
				M.dline(wg, T, fo(W, u, c0), fo(W, u, c0 + 0.15), U.DARK, UP)
				for e: float in [-0.8, 0.8]:
					var hp := fo(W, u + e * du, c0 + 0.075)
					L.bx(wg, T, hp.x - 0.5, hp.x + 0.5, hp.y - 0.14, hp.y + 0.14, hp.z - 0.1, hp.z + 0.12, L.rp(U.STEEL_D))
		# fuel filler, walk strip, wing pipe run from the root to the tip pod
		circle(wg, T, fo(Wi, 0.55, 0.64), 0.5, U.HAZ, 8)
		for i in 6:
			M.dline(wg, T, fo(Wi, 0.36 + i * 0.1, 0.16), fo(Wi, 0.41 + i * 0.1, 0.16), MARK, UP)
		pipe(wg, T, [fo(Wi, 0.32, 0.63, 1.0, 0.2), fo(Wi, 1.0, 0.63, 1.0, 0.2), fo(Wo, 0.96, 0.63, 1.0, 0.2)], 0.14)
		L.cylf(wg, T, -41.5, -27.0, 0.85, 5.7, dk, 12, {"edge": false}, 0.85, s * 45.0)
		L.cylf(wg, T, -27.0, -24.0, 0.85, 5.7, L.rp(U.DARK), 12, {"edge": false}, 0.1, s * 45.0)
		L.cylf(wg, T, -43.0, -41.5, 0.3, 5.7, dk, 12, {"edge": false}, 0.85, s * 45.0)
		M.dpx(wg, T, Vector3(-27.0, s * 45.9, 5.8), U.RED if s < 0.0 else U.GREEN, Vector3(0, s, 0))
		var Wl := foil(wg, T, Vector3(-30.5, s * 45.2, 6.3), Vector3(-40.0, s * 45.2, 6.3), Vector3(-38.0, s * 47.6, 12.6), Vector3(-42.5, s * 47.6, 12.6), Vector3.ZERO, 0.6, 0.25, dk, br)
		for sd: float in [1.0, -1.0]:
			fpanel(wg, T, Wl, 0.25, 0.85, 0.2, 0.58, sd)
		# fins
		tailfin(wg, T, Vector3(-22.0, s * 10.2, 8.6), Vector3(-41.0, s * 10.2, 8.6), Vector3(-38.0, s * 13.6, 31.0), Vector3(-47.0, s * 13.6, 31.0), 1.5, s)
		nacelle(S, T, -50.0, -34.0, s * 6.6, 6.3, 4.7, s, float(a.get("burn", 1.0)))
		# hull flank: a few armour joints, one row of lit portholes, closed boat-bay doors, flank pipe, hull number
		var nl := Vector3(0, s, 0.5)
		for i in 7:
			var x := 38.0 - i * 11.0
			M.dline(pt, T, _zside(x, 0.02, s), _zside(x, 0.98, s), U.SEAM, nl)
		for i in 26:
			var x := 40.0 - i * 2.9
			M.dpx(pt, T, _zside(x, 0.6, s), U.HOT if i % 5 != 2 else U.GL_DEEP, nl)
			M.dpx(pt, T, _zside(x - 0.1, 0.6, s), U.HOLE, nl)
		for x: float in [22.0, -6.0]:
			var dq := [_zside(x, 0.92, s, 0.12), _zside(x - 5.0, 0.92, s, 0.12), _zside(x - 5.0, 0.4, s, 0.12), _zside(x, 0.4, s, 0.12)]
			M.dpoly(pt, T, dq, U.PLATE, nl)
			U._rect(pt, T, dq, U.DARK, nl)
			M.dline(pt, T, _zside(x - 2.5, 0.92, s, 0.13), _zside(x - 2.5, 0.4, s, 0.13), U.DARK, nl)
			for e: float in [0.6, 4.4]:
				L.rod(pt, T, _zside(x - e, 0.95, s, 0.1), _zside(x - e, 0.95, s, 0.1) + Vector3(0.5, 0, 0), 0.14, L.rp(U.STEEL_D), 5)      # hinges
			M.dpx(pt, T, _zside(x - 2.2, 0.62, s, 0.14), U.STEEL, nl)
		var fl: Array = []
		for x: float in [40.0, 28.0, 6.0, -30.0]:
			fl.append(_zside(x, 0.22, s, 0.22))
		pipe(pt, T, fl, 0.16)
		for i in 4:
			M.dline(pt, T, _zside(35.0 - i * 0.7, 0.45, s), _zside(35.0 - i * 0.7, 0.85, s), U.STENCIL, nl)
		M.dline(pt, T, _zside(-16.0, 0.8, s), _zside(-24.0, 0.8, s), U.FORM, nl)
	# deck: five plate joints, walk lane, team panel on the fore deck, pipe runs with valves, hatches, vents, bollards
	var dp := M.part(S, 1.05)
	for x: float in [40.0, 30.0, 18.0, -31.0]:
		var hw := 0.7 * float(_zs(x)[0]) - 0.3
		M.dline(dp, T, _zd(x, -hw), _zd(x, hw), U.SEAM, UP)
	tpoly(dp, T, [_zd(47.0, -0.9), _zd(47.0, 0.9), _zd(41.5, 2.6), _zd(41.5, -2.6)])
	L.rod(dp, T, _zd(52.0) + Vector3(0, 0, -0.4), _zd(56.5) + Vector3(0, 0, -0.6), 0.14, L.rp(U.STEEL), 5)                  # refuelling probe
	L.cylz(dp, T, 49.5, 0.0, _zd(49.5).z, _zd(49.5).z + 1.6, 0.08, L.rp(U.STEEL_D), 4, {"edge": false})                    # jackstaff
	for s: float in [-1.0, 1.0]:
		for i in 5:
			M.dline(dp, T, _zd(31.0 - i * 3.0, s * 0.6), _zd(29.6 - i * 3.0, s * 0.6), MARK, UP)
		var run: Array = []
		for x: float in [41.0, 28.0, 8.5, -16.5, -30.0]:
			run.append(_zd(x, s * (0.7 * float(_zs(x)[0]) - 0.7)) + Vector3(0, 0, 0.3))
		pipe(dp, T, run, 0.18)
		var run2: Array = []
		for x: float in [28.0, 8.5, -16.5]:
			run2.append(_zd(x, s * (0.7 * float(_zs(x)[0]) - 1.2)) + Vector3(0, 0, 0.22))
		pipe(dp, T, run2, 0.1, U.HAZ.darkened(0.25))
		for x: float in [20.0, -20.0]:      # valve wheels on the main
			var vp := _zd(x, s * (0.7 * float(_zs(x)[0]) - 0.7))
			L.cylz(dp, T, vp.x, vp.y, vp.z + 0.4, vp.z + 0.8, 0.07, L.rp(U.STEEL), 4, {"edge": false})
			circle(dp, T, vp + Vector3(0, 0, 0.84), 0.3, U.RED, 8)
		hatchc(dp, T, _zd(17.0, s * 4.4))
		hatchr(dp, T, _zd(39.5, s * 2.0), 0.5)
		hatchr(dp, T, _zd(-31.5, s * 3.2), 0.55)
		vent(dp, T, _zd(13.0, s * 6.0))
		vent(dp, T, _zd(30.0, s * 4.2), 0.35)
		bollards(dp, T, _zd(44.0, s * 1.9))
		bollards(dp, T, _zd(-41.0, s * 4.6))
		monitor(dp, T, _zd(19.5, s * 6.2), s * 0.8)
	vls(dp, T, -28.4, -5.6, DZ + 0.06, 8, 8, 1.4)
	for s: float in [-1.0, 1.0]:       # launcher coolant lines and control box
		pipe(dp, T, [Vector3(-16.6, s * 4.0, DZ + 0.3), Vector3(-17.4, s * 4.0, DZ + 0.3)], 0.14)
		locker(dp, T, -24.0, -22.0, s * 6.2, s * 7.0, DZ, 0.9)
	# superstructure: citadel, bridge with window bands, uptakes, mast with radars, laser dome
	var ss := M.part(S, 2)
	L.bx(ss, T, -16.0, 8.0, -6.4, 6.4, DZ, DZ + 5.0, sk, Vector3(3.2, 1.6, 1.4))
	cockpit(S, T, Vector3(0.3, 0.0, DZ + 5.0), 10.6, 4.4, 3.6, 2.02, 0.3)
	L.bx(ss, T, -3.6, 0.2, -2.4, 2.4, DZ + 8.6, DZ + 10.2, sk, Vector3(0.8, 0.4, 0.5))
	for s: float in [-1.0, 1.0]:
		var nl := Vector3(0, s, 0.3)
		var sp := func(x: float, t: float, o := 0.04) -> Vector3: return Vector3(x, s * (6.4 + o - 1.4 * t), DZ + 5.0 * t)
		windows(ss, T, sp.call(4.0, 0.82), sp.call(-10.0, 0.82), Vector3(0, s * 0.22, -0.8), 9, Vector3(-3, 0, DZ + 3))
		for i in 7:
			M.dpx(ss, T, sp.call(3.0 - i * 2.0, 0.4), U.HOT, nl)
		# closed weather door with dogs, ladder to the roof, cable tray with conduit along the base
		var dq := [sp.call(-11.6, 0.56, 0.1), sp.call(-13.0, 0.56, 0.1), sp.call(-13.0, 0.04, 0.1), sp.call(-11.6, 0.04, 0.1)]
		M.dpoly(ss, T, dq, U.PLATE, nl)
		U._rect(ss, T, dq, U.DARK, nl)
		M.dpx(ss, T, sp.call(-11.9, 0.3, 0.12), U.STEEL, nl)
		ladder(ss, T, sp.call(-14.0, 0.02, 0.1), sp.call(-14.0, 1.0, 0.1), Vector3(0.28, 0, 0), nl)
		pipe(ss, T, [sp.call(5.0, 0.12, 0.2), sp.call(-11.0, 0.12, 0.2)], 0.12)
		pipe(ss, T, [sp.call(5.0, 0.2, 0.18), sp.call(-11.0, 0.2, 0.18)], 0.07, U.DARK)
		# bridge wing with searchlight, whip aerial, life rafts, roof vents, satcom dome
		L.bx(ss, T, 1.0, 3.0, minf(s * 4.4, s * 5.6), maxf(s * 4.4, s * 5.6), DZ + 5.0, DZ + 5.9, dk)
		L.cylz(ss, T, 2.4, s * 5.2, DZ + 5.9, DZ + 6.5, 0.3, L.rp(U.DARK), 8, {"edge": false})
		M.dpx(ss, T, Vector3(2.72, s * 5.2, DZ + 6.3), U.HOT, FWD)
		M.dline(ss, T, Vector3(-3.4, s * 2.2, DZ + 10.2), Vector3(-4.0, s * 2.2, DZ + 13.6), U.DARK)
		for x: float in [-8.6, -11.0, -13.2]:
			raft(ss, T, Vector3(x, s * 4.55, DZ + 5.0))
		vent(ss, T, Vector3(6.4, s * 3.6, DZ + 5.0), 0.35)
		L.cylz(ss, T, -6.3, s * 0.0 + s * 0.9, DZ + 5.0, DZ + 5.4, 0.5, dk, 8, {"edge": false})
		L.cylz(ss, T, -6.3, s * 0.9, DZ + 5.4, DZ + 6.4, 0.62, L.rp(U.WHITE), 10, {"edge": false}, 0.25)
		# uptake with louvred cap and an exhaust pipe led aft
		L.bx(ss, T, -7.6, -5.6, minf(s * 1.4, s * 3.4), maxf(s * 1.4, s * 3.4), DZ + 5.0, DZ + 7.4, dk, Vector3(0.2, 0.4, 0.25))
		for i in 3:
			M.dline(ss, T, Vector3(-7.1 + i * 0.5, s * 1.8, DZ + 7.43), Vector3(-7.1 + i * 0.5, s * 3.0, DZ + 7.43), U.HOLE, UP)
		pipe(ss, T, [Vector3(-7.4, s * 3.7, DZ + 6.4), Vector3(-7.4, s * 3.7, DZ + 5.25), Vector3(-14.0, s * 3.7, DZ + 5.25)], 0.16, U.DARK)
		ciws(S, T, Vector3(10.5, s * 5.6, DZ), 0.5 * s, 2.1)
		ciws(S, T, Vector3(-33.0, s * 6.4, _zd(-33.0).z), PI - 0.5 * s, 2.1)
		# aerial wires from the mast to each fin tip
		cable(ss, T, Vector3(-2.2, s * 2.6, DZ + 14.2), Vector3(-40.0, s * 13.6, 30.6), 2.5)
	cable(ss, T, Vector3(-2.2, 0, DZ + 16.0), Vector3(49.5, 0, _zd(49.5).z + 1.6), 3.0)
	L.cylz(ss, T, -2.2, 0.0, DZ + 10.2, DZ + 16.0, 0.35, L.rp(U.STEEL_D), 8, {"edge": false})
	for z: float in [DZ + 12.0, DZ + 14.2]:
		L.rod(ss, T, Vector3(-2.2, -2.6, z), Vector3(-2.2, 2.6, z), 0.08, L.rp(U.STEEL_D), 4)
		M.dpx(ss, T, Vector3(-2.2, -2.6, z + 0.2), U.RED)
		M.dpx(ss, T, Vector3(-2.2, 2.6, z + 0.2), U.GREEN)
	var ra := float(a.get("radar", 0.6))
	var Tr := M.sub(T, Vector3(-2.2, 0, DZ + 16.0), ra)
	M.prism(ss, Tr, [Vector3(0.3, -3.2, 2.0), Vector3(0.3, 3.2, 2.0), Vector3(0.0, 3.2, 0.2), Vector3(0.0, -3.2, 0.2)], Vector3(-0.25, 0, 0), pl)
	for i in 3:
		M.dline(ss, Tr, Vector3(0.32, -1.6 + i * 1.6, 1.95), Vector3(0.02, -1.6 + i * 1.6, 0.25), U.SEAM, FWD)
	L.cylz(ss, T, -0.2, 1.3, DZ + 10.2, DZ + 11.0, 0.8, dk, 12, {"edge": false})
	L.cylz(ss, T, -0.2, 1.3, DZ + 11.0, DZ + 11.9, 0.8, L.rp(U.DARK), 12, {"edge": false}, 0.35)
	M.dpx(ss, T, Vector3(0.55, 1.3, DZ + 11.4), U.GLOW, FWD)
	M.dpx(ss, T, Vector3(-2.2, 0, DZ + 18.2), U.RED, UP)
	# main battery: two fore (the second superfiring), one on the citadel roof aft, one on the quarterdeck
	turret(S, T, _zd(35.0), 3.2, float(a.get("t1", 0.0)), 9.0, 2.0)
	L.cylz(dp, T, 24.5, 0.0, _zd(24.5).z, _zd(24.5).z + 1.6, 3.9, dk, 16, {"edge": false})
	turret(S, T, _zd(24.5) + Vector3(0, 0, 1.6), 3.2, float(a.get("t2", 0.0)), 9.0, 2.05)
	turret(S, T, Vector3(-11.0, 0, DZ + 5.0), 2.5, PI + float(a.get("t3", 0.0)), 7.5, 2.3)
	turret(S, T, _zd(-37.0), 3.0, PI + float(a.get("t4", 0.0)), 8.5, 2.0)
	# flank battery: three twin turrets on each wing root
	for s: float in [-1.0, 1.0]:
		for e: Array in [[14.0, 13.0], [-6.0, 14.5], [-25.0, 14.5]]:
			var x: float = e[0]
			L.cylz(dp, T, x, s * e[1], 5.4, 8.2, 2.4, dk, 14, {"edge": false})
			turret(S, T, Vector3(x, s * e[1], 8.2), 1.9, s * 0.5 if x > 0.0 else s * 1.2, 5.0, 2.0)


# ====================================================================== METEOR
## Drop-pod carrier (owner size 81.3 m). Twin faceted side hulls with brown armoured prows, open pod bay carrying six
## conical drop pods on clamps, forward bridge deck, aft work deck with a pod crane, swept wings, twin fins, two engines.
static func _pod(S: Array, T: Dictionary, c: Vector3, k: int) -> void:
	var pt := M.part(S, 2.0 + 0.01 * k)
	var Tp := M.sub(T, c, 0.0)
	var r0 := 3.5
	var r1 := 1.5
	var h := 7.0
	L.cylz(pt, Tp, 0.0, 0.0, 0.0, 0.8, r0 * 1.05, L.rp(U.DARK), 16, {"edge": false})                     # heat shield skirt
	L.cylz(pt, Tp, 0.0, 0.0, 0.8, h, r0, L.rp(U.HULL_D), 16, {"edge": false}, r1)
	L.cylz(pt, Tp, 0.0, 0.0, h, h + 0.9, r1 * 1.1, L.rp(U.PLATE), 12, {"edge": false})                     # docking collar
	L.cylz(pt, Tp, 0.0, 0.0, h + 0.9, h + 1.3, r1 * 0.6, L.rp(U.STEEL_D), 8, {"edge": false})
	var cp := func(an: float, t: float, out := 0.06) -> Vector3:
		var r := lerpf(r0, r1, t) + out
		return Vector3(cos(an) * r, sin(an) * r, 0.8 + (h - 0.8) * t)
	for j in 4:
		var an := PI * 0.25 + TAU * j / 4.0
		var nl := Vector3(cos(an), sin(an), 0.5)
		tpoly(pt, Tp, [cp.call(an - 0.34, 0.2), cp.call(an + 0.34, 0.2), cp.call(an + 0.34, 0.62), cp.call(an - 0.34, 0.62)], nl)       # team door
		U._rect(pt, Tp, [cp.call(an - 0.4, 0.14), cp.call(an + 0.4, 0.14), cp.call(an + 0.4, 0.7), cp.call(an - 0.4, 0.7)], U.DARK, nl)
		L.rod(pt, Tp, cp.call(an - 0.3, 0.72, 0.1), cp.call(an + 0.3, 0.72, 0.1), 0.12, L.rp(U.STEEL_D), 5)                              # hinge bar
		M.dpx(pt, Tp, cp.call(an, 0.2), U.STEEL, nl)
		# retro thruster nozzle between the doors
		var am := an + PI * 0.25
		L.rod(pt, Tp, cp.call(am, 0.12, -0.2), cp.call(am, 0.06, 0.35), 0.3, L.rp(U.DARK), 6)
		L.rod(pt, Tp, cp.call(am, 0.2, 0.1), cp.call(am, 0.9, 0.1), 0.07, L.rp(U.STEEL_D), 4)       # propellant line up the cone
	for i in 12:
		var a0 := TAU * i / 12.0
		M.dline(pt, Tp, cp.call(a0, 0.02), cp.call(a0 + TAU / 24.0, 0.02), U.HAZ, Vector3(cos(a0), sin(a0), 0.3))
	M.dpx(pt, Tp, Vector3(0, 0, h + 1.34), U.HOT, UP)
	for j in 4:      # clamp arms
		var an := TAU * j / 4.0
		L.bx(pt, Tp, cos(an) * 3.2 - 0.45, cos(an) * 3.2 + 0.45, sin(an) * 3.2 - 0.45, sin(an) * 3.2 + 0.45, 3.2, 4.2, L.rp(U.STEEL_D))
		M.dpx(pt, Tp, Vector3(cos(an) * 3.4, sin(an) * 3.4, 4.25), U.HAZ, UP)


static func _ms(x: float, t: float, s: float, out := 0.05) -> Vector3:      # outer upper flank of a side hull
	return Vector3(x, s * (lerpf(16.5, 15.3, t) + out), 5.0 + 3.0 * t + out * 0.4)


static func meteor(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(U.HULL)
	var dk: Array = L.rp(U.HULL_D)
	var pl: Array = L.rp(U.PLATE)
	var br: Array = L.rp(BROWN)
	var DZ := 8.0
	L.bx(pt, T, -12.0, 18.0, -9.0, 9.0, 2.0, 3.6, L.rp(U.DARK))                          # bay floor
	L.bx(pt, T, 18.0, 31.0, -10.0, 10.0, 2.4, DZ, sk, Vector3(2.5, 0.0, 0.0))            # forward bridge deck
	L.bx(pt, T, -36.0, -12.0, -10.0, 10.0, 2.4, DZ, sk)                                   # aft work deck
	var fz := DZ + 0.04
	for s: float in [-1.0, 1.0]:
		var yo := s * 12.5
		M.loft(pt, T, [[31.0, hexs(4.0, 5.0, 3.0, 0.7, 0.6, yo)], [-36.0, hexs(4.0, 5.0, 3.0, 0.7, 0.6, yo)], [-40.0, hexs(2.6, 5.0, 2.0, 0.7, 0.6, yo)]], sk)
		M.loft(pt, T, [[43.0, hexs(1.9, 5.2, 1.5, 0.7, 0.6, yo)], [31.0, hexs(4.0, 5.0, 3.0, 0.7, 0.6, yo)]], sk)
		M.loft(pt, T, [[50.0, hexs(0.35, 5.2, 0.3, 0.7, 0.6, yo)], [43.0, hexs(1.9, 5.2, 1.5, 0.7, 0.6, yo)]], br)
		L.rod(pt, T, Vector3(50.0, yo, 5.2), Vector3(52.5, yo, 5.2), 0.1, L.rp(U.STEEL), 4)
		# hull top: team stripe, two plate joints, hatches, vents, bollards, rafts, a pipe run with valves
		tpoly(pt, T, q4(16.0, -8.0, s * 10.6, s * 13.6, fz))
		for x: float in [22.0, -22.0]:
			M.dline(pt, T, Vector3(x, s * 9.9, fz), Vector3(x, s * 15.1, fz), U.SEAM, UP)
		hatchc(pt, T, Vector3(25.0, s * 12.4, DZ))
		hatchc(pt, T, Vector3(-27.0, s * 14.0, DZ))
		hatchr(pt, T, Vector3(19.5, s * 14.2, DZ), 0.5)
		vent(pt, T, Vector3(28.5, s * 11.0, DZ), 0.35)
		vent(pt, T, Vector3(-10.5, s * 14.4, DZ), 0.4)
		bollards(pt, T, Vector3(29.5, s * 14.3, DZ))
		bollards(pt, T, Vector3(-33.5, s * 14.3, DZ))
		for x: float in [2.0, 5.0]:
			raft(pt, T, Vector3(x, s * 14.6, DZ))
		pipe(pt, T, [Vector3(17.0, s * 14.3, DZ + 0.25), Vector3(8.0, s * 14.3, DZ + 0.25)], 0.16)
		pipe(pt, T, [Vector3(-1.0, s * 14.3, DZ + 0.25), Vector3(-9.0, s * 14.3, DZ + 0.25), Vector3(-9.0, s * 10.3, DZ + 0.25)], 0.16)
		circle(pt, T, Vector3(12.0, s * 14.3, DZ + 0.75), 0.3, U.RED, 8)
		L.cylz(pt, T, 12.0, s * 14.3, DZ + 0.3, DZ + 0.72, 0.07, L.rp(U.STEEL), 4, {"edge": false})
		for i in 9:   # amber bay-edge lights
			M.dpx(pt, T, Vector3(16.5 - i * 3.3, s * 9.9, fz), U.HAZ, UP)
		# outer flank: joints, portholes, closed cargo door with hinges, flank pipe, number
		var nl := Vector3(0, s, 0.4)
		for i in 5:
			M.dline(pt, T, _ms(26.0 - i * 13.0, 0.03, s), _ms(26.0 - i * 13.0, 0.97, s), U.SEAM, nl)
		for i in 22:
			M.dpx(pt, T, _ms(29.0 - i * 2.9, 0.62, s), U.HOT if i % 4 != 1 else U.GL_DEEP, nl)
		var dq := [_ms(9.0, 0.9, s, 0.12), _ms(3.0, 0.9, s, 0.12), _ms(3.0, 0.2, s, 0.12), _ms(9.0, 0.2, s, 0.12)]
		M.dpoly(pt, T, dq, U.PLATE, nl)
		U._rect(pt, T, dq, U.DARK, nl)
		M.dline(pt, T, _ms(6.0, 0.9, s, 0.13), _ms(6.0, 0.2, s, 0.13), U.DARK, nl)
		for e: float in [8.3, 3.7]:
			L.rod(pt, T, _ms(e, 0.94, s, 0.1), _ms(e - 0.5, 0.94, s, 0.1), 0.14, L.rp(U.STEEL_D), 5)
		pipe(pt, T, [_ms(30.0, 0.18, s, 0.22), _ms(11.0, 0.18, s, 0.22)], 0.15)
		pipe(pt, T, [_ms(1.0, 0.18, s, 0.22), _ms(-34.0, 0.18, s, 0.22)], 0.15)
		for i in 4:
			M.dline(pt, T, _ms(26.0 - i * 0.7, 0.3, s), _ms(26.0 - i * 0.7, 0.75, s), U.STENCIL, nl)
		# inner bay wall: coolant mains with a drop to every rack beam, work lamps
		var iy := s * 8.9
		pipe(pt, T, [Vector3(17.5, iy, 7.0), Vector3(-11.5, iy, 7.0)], 0.16)
		pipe(pt, T, [Vector3(17.5, iy, 6.3), Vector3(-11.5, iy, 6.3)], 0.1, U.HAZ.darkened(0.25))
		for i in 6:
			M.dpx(pt, T, Vector3(14.0 - i * 4.6, s * 8.7, 5.4), U.HOT, Vector3(0, -s, 0))
		# swept wing: thick root tapering to a thin raked tip with a winglet
		var W := foil(pt, T, Vector3(10.0, s * 15.5, 5.8), Vector3(-30.0, s * 15.5, 5.8), Vector3(-21.0, s * 38.6, 6.3), Vector3(-30.5, s * 38.6, 6.3), UP, 3.0, 0.5, sk, br)
		fpanel(pt, T, W, 0.14, 0.9, 0.2, 0.58)
		controls(pt, T, W, [0.12, 0.52, 0.94], [0.3, 0.72])
		pipe(pt, T, [fo(W, 0.1, 0.64, 1.0, 0.18), fo(W, 0.9, 0.64, 1.0, 0.18)], 0.12)
		circle(pt, T, fo(W, 0.25, 0.4), 0.45, U.HAZ, 8)
		hatchc(pt, T, fo(W, 0.5, 0.36, 1.0, 0.0), 0.7, 0.5)
		for i in 5:
			M.dline(pt, T, fo(W, 0.14 + i * 0.12, 0.16), fo(W, 0.2 + i * 0.12, 0.16), MARK, UP)
		var Wl := foil(pt, T, Vector3(-22.0, s * 38.8, 6.6), Vector3(-30.5, s * 38.8, 6.6), Vector3(-28.5, s * 40.4, 11.6), Vector3(-32.5, s * 40.4, 11.6), Vector3.ZERO, 0.5, 0.2, dk, br)
		for sd: float in [1.0, -1.0]:
			fpanel(pt, T, Wl, 0.25, 0.85, 0.2, 0.58, sd)
		M.dpx(pt, T, Vector3(-22.0, s * 39.0, 6.4), U.RED if s < 0.0 else U.GREEN, Vector3(0, s, 0))
		tailfin(pt, T, Vector3(-18.0, s * 13.2, DZ - 0.4), Vector3(-35.0, s * 13.2, DZ - 0.4), Vector3(-32.0, s * 15.6, 26.0), Vector3(-40.0, s * 15.6, 26.0), 1.2, s)
		nacelle(S, T, -44.0, -32.0, s * 12.5, 5.0, 3.3, s, float(a.get("burn", 1.0)))
		ciws(S, T, Vector3(28.0, s * 13.4, DZ), 0.4 * s, 2.1)
		cable(pt, T, Vector3(18.6, 1.5, DZ + 6.0), Vector3(-35.0, s * 15.6, 25.6), 2.0)
	# pod rack beams across the bay with hazard ends, an umbilical hose from the beams to every pod
	for x: float in [-9.0, -0.5, 8.0, 16.5]:
		L.bx(pt, T, x - 0.5, x + 0.5, -9.0, 9.0, 6.4, 7.4, L.rp(U.STEEL_D))
		for y: float in [-8.2, 7.4]:
			M.dpoly(pt, T, [Vector3(x - 0.5, y, 7.42), Vector3(x + 0.5, y, 7.42), Vector3(x + 0.5, y + 0.8, 7.42), Vector3(x - 0.5, y + 0.8, 7.42)], U.HAZ, UP)
	L.bx(pt, T, -12.0, 18.0, -0.5, 0.5, 6.4, 7.4, L.rp(U.STEEL_D))
	pipe(pt, T, [Vector3(17.5, 0.0, 7.6), Vector3(-11.5, 0.0, 7.6)], 0.14)
	var k := 0
	for x: float in [-4.7, 3.8, 12.3]:
		for y: float in [-4.4, 4.4]:
			_pod(S, T, Vector3(x, y, 3.6), k)
			var hp := M.part(S, 2.1 + 0.01 * k)
			cable(hp, T, Vector3(x, signf(y) * 0.5, 7.5), Vector3(x + 0.6, y - signf(y) * 1.0, 3.6 + 8.1), -0.9, U.HAZ.darkened(0.2), 6)
			k += 1
	# forward bridge deck: team squares, bridge house with windows, sensor dome, mast, hatches, hose reel
	tpoly(pt, T, q4(27.0, 24.0, -7.0, -4.0, fz))
	tpoly(pt, T, q4(22.0, 19.5, 3.5, 7.0, fz))
	var bh := M.part(S, 2.2)
	cockpit(S, T, Vector3(23.4, 0.0, DZ), 7.4, 3.5, 3.1, 2.22)
	for s: float in [-1.0, 1.0]:
		pipe(bh, T, [Vector3(26.5, s * 3.8, DZ + 0.25), Vector3(20.0, s * 3.8, DZ + 0.25)], 0.1)
	M.dline(bh, T, Vector3(18.9, 1.5, DZ), Vector3(18.6, 1.5, DZ + 6.0), U.DARK)
	L.cylz(bh, T, 19.0, -2.6, DZ, DZ + 1.2, 0.8, L.rp(U.WHITE), 10, {"edge": false}, 0.3)
	M.dpx(bh, T, Vector3(18.6, 1.5, DZ + 6.1), U.RED)
	reel(bh, T, Vector3(19.5, -6.5, DZ), 1.0)
	hatchc(bh, T, Vector3(28.0, 5.0, DZ))
	monitor(bh, T, Vector3(18.8, 8.6, DZ), PI)
	monitor(bh, T, Vector3(18.8, -8.6, DZ), PI)
	# aft work deck: pod crane with hydraulic ram, crates, winch, vents, landing circle, team squares, defence turret
	var cr := M.part(S, 2.2)
	L.cylz(cr, T, -20.0, 0.0, DZ, DZ + 2.2, 1.3, dk, 12, {"edge": false})
	L.bx(cr, T, -21.6, -18.6, -1.4, 1.4, DZ + 2.2, DZ + 4.0, sk, Vector3(0.4, 0.4, 0.3))
	U._pane(cr, T, [Vector3(-18.56, -1.0, DZ + 3.7), Vector3(-18.56, 1.0, DZ + 3.7), Vector3(-18.56, 1.0, DZ + 2.8), Vector3(-18.56, -1.0, DZ + 2.8)], Vector3(-20, 0, DZ + 3), false)
	L.beam(cr, T, Vector3(-19.5, 0.0, DZ + 4.0), Vector3(-12.5, 0.0, DZ + 8.4), 0.7, 0.7, L.rp(U.HAZ.darkened(0.15)))
	L.rod(cr, T, Vector3(-18.7, 0.0, DZ + 2.6), Vector3(-16.4, 0.0, DZ + 5.7), 0.2, L.rp(U.STEEL), 6)          # ram
	L.rod(cr, T, Vector3(-18.7, 0.0, DZ + 2.6), Vector3(-17.6, 0.0, DZ + 4.1), 0.3, L.rp(U.DARK), 6)
	cable(cr, T, Vector3(-21.0, 0.6, DZ + 4.0), Vector3(-12.6, 0.3, DZ + 8.7), 0.5)
	M.dline(cr, T, Vector3(-12.5, 0.0, DZ + 8.4), Vector3(-12.5, 0.0, DZ + 5.6), U.STEEL)
	L.bx(cr, T, -12.9, -12.1, -0.4, 0.4, DZ + 4.9, DZ + 5.6, L.rp(U.STEEL_D))
	L.bx(cr, T, -28.0, -25.0, -7.5, -4.5, DZ, DZ + 1.8, L.rp(Color8(86, 92, 74)))
	M.dline(cr, T, Vector3(-26.5, -7.5, DZ + 1.83), Vector3(-26.5, -4.5, DZ + 1.83), U.TAN, UP)
	L.bx(cr, T, -28.0, -26.0, 5.0, 8.0, DZ, DZ + 1.3, L.rp(U.TAN))
	L.bx(cr, T, -32.0, -30.0, -2.0, 2.0, DZ, DZ + 1.1, dk)
	for i in 4:
		M.dline(cr, T, Vector3(-31.7 + i * 0.45, -1.6, DZ + 1.13), Vector3(-31.7 + i * 0.45, 1.6, DZ + 1.13), U.HOLE, UP)
	reel(cr, T, Vector3(-15.0, -7.6, DZ), -1.0)
	hatchc(cr, T, Vector3(-15.0, 7.0, DZ), 1.0, 0.8)
	vent(cr, T, Vector3(-33.5, 7.5, DZ))
	vent(cr, T, Vector3(-33.5, -7.5, DZ))
	pipe(cr, T, [Vector3(-13.0, 3.0, DZ + 0.22), Vector3(-29.0, 3.0, DZ + 0.22), Vector3(-29.0, 0.0, DZ + 0.22)], 0.14)
	tpoly(pt, T, q4(-31.0, -34.0, -7.5, -4.0, fz))
	circle(pt, T, Vector3(-24.0, -0.5, fz), 3.0, MARK, 20)
	turret(S, T, Vector3(-31.0, 0, DZ + 1.1), 1.6, PI, 4.2, 2.4)


# ====================================================================== PATHMAKER
## Flying landing deck (owner size 54.6 m). Flat deck with three marked pads, an elevator, two deck cranes, a glazed
## cockpit nose, folded pad cassettes on outrigger arms, four ducted lift fans, twin fins with tailplanes, two engines.
static func _crane(S: Array, T: Dictionary, c: Vector3, yaw: float) -> void:
	var Tc := M.sub(T, c, yaw)
	var pt := M.part(S, 2.3)
	L.bx(pt, Tc, -1.1, 1.1, -1.1, 1.1, 0.0, 2.6, L.rp(U.HULL_D), Vector3(0.2, 0.2, 0.2))
	L.bx(pt, Tc, -1.3, 1.0, -0.9, 0.9, 2.6, 4.0, L.rp(U.HULL), Vector3(0.3, 0.2, 0.2))
	U._pane(pt, Tc, [Vector3(1.02, -0.6, 3.8), Vector3(1.02, 0.6, 3.8), Vector3(1.02, 0.6, 3.0), Vector3(1.02, -0.6, 3.0)], Vector3(0, 0, 3.4), false)
	L.beam(pt, Tc, Vector3(0.6, 0.0, 4.0), Vector3(6.6, 0.0, 8.2), 0.5, 0.5, L.rp(U.HAZ.darkened(0.15)))
	L.rod(pt, Tc, Vector3(1.0, 0.0, 2.9), Vector3(3.4, 0.0, 5.7), 0.16, L.rp(U.STEEL), 6)                  # ram
	L.rod(pt, Tc, Vector3(1.0, 0.0, 2.9), Vector3(2.1, 0.0, 4.2), 0.24, L.rp(U.DARK), 6)
	cable(pt, Tc, Vector3(-1.0, 0.3, 4.0), Vector3(6.6, 0.2, 8.5), 0.4)
	M.dline(pt, Tc, Vector3(6.6, 0.0, 8.2), Vector3(6.6, 0.0, 5.2), U.STEEL)
	L.bx(pt, Tc, 6.3, 6.9, -0.3, 0.3, 4.6, 5.2, L.rp(U.STEEL_D))
	M.dpx(pt, Tc, Vector3(6.6, 0, 8.4), U.RED)
	ladder(pt, Tc, Vector3(-1.14, 0.0, 0.1), Vector3(-1.14, 0.0, 2.6), Vector3(0, 0.25, 0), BACK)


static func _fan(S: Array, T: Dictionary, c: Vector3, r: float, ph: float) -> void:
	var pt := M.part(S, 0.95)
	L.cylz(pt, T, c.x, c.y, c.z - 2.6, c.z, r, L.rp(U.HULL_D), 20, {"edge": false})
	L.cylz(pt, T, c.x, c.y, c.z - 3.0, c.z - 2.6, r * 0.9, L.rp(U.DARK), 20, {"edge": false})
	L.cylz(pt, T, c.x, c.y, c.z, c.z + 0.25, r * 1.04, L.rp(U.STEEL_D), 20, {"edge": false}, r * 0.92)
	var d: Array = []
	for k in 20:
		d.append(c + Vector3(cos(TAU * k / 20.0) * r * 0.86, sin(TAU * k / 20.0) * r * 0.86, 0.27))
	M.dpoly(pt, T, d, U.HOLE.lightened(0.05), UP)
	for k in 7:
		var an := ph + P.ph(7) + TAU * k / 7.0
		P.disc(pt, T, [c + Vector3(cos(an) * 0.4, sin(an) * 0.4, 0.28), c + Vector3(cos(an + 0.1) * r * 0.84, sin(an + 0.1) * r * 0.84, 0.28),
			c + Vector3(cos(an + 0.45) * r * 0.84, sin(an + 0.45) * r * 0.84, 0.28)], U.STEEL_D, UP)
	L.cylz(pt, T, c.x, c.y, c.z + 0.2, c.z + 0.6, r * 0.2, L.rp(U.STEEL), 8, {"edge": false}, r * 0.1)
	for k in 2:      # guard struts
		var an := PI * 0.25 + PI * 0.5 * k
		L.rod(pt, T, c + Vector3(cos(an) * r * 0.9, sin(an) * r * 0.9, 0.34), c - Vector3(cos(an) * r * 0.9, sin(an) * r * 0.9, -0.34), 0.07, L.rp(U.STEEL_D), 4)
	circle(pt, T, c + Vector3(0, 0, 0.29), r * 0.98, U.HAZ, 20)


static func pathmaker(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(U.HULL)
	var dk: Array = L.rp(U.HULL_D)
	var br: Array = L.rp(BROWN)
	var DZ := 7.0
	M.loft(pt, T, [[17.0, hexs(8.0, 4.2, 1.9, 0.9, 0.55)], [-23.0, hexs(9.0, 4.2, 1.9, 0.9, 0.55)]], dk)          # keel
	var dq := [Vector3(18.0, -8.5, DZ), Vector3(18.0, 8.5, DZ), Vector3(10.0, 15.0, DZ), Vector3(-19.0, 15.0, DZ), Vector3(-25.0, 10.0, DZ),
		Vector3(-25.0, -10.0, DZ), Vector3(-19.0, -15.0, DZ), Vector3(10.0, -15.0, DZ)]
	M.prism(pt, T, dq, Vector3(0, 0, -1.6), L.rp(DECK))
	# nose with cockpit
	M.loft(pt, T, [[33.0, hexs(1.0, 5.0, 0.6)], [27.0, hexs(4.6, 5.3, 1.6)], [18.0, hexs(8.0, 5.5, 1.5)]], sk)
	M.loft(pt, T, [[34.5, hexs(0.3, 5.0, 0.2)], [33.0, hexs(1.0, 5.0, 0.6)]], br)
	L.rod(pt, T, Vector3(34.5, 0.0, 5.0), Vector3(36.4, 0.0, 4.9), 0.08, L.rp(U.STEEL), 4)
	var cn := M.part(S, 1.6)
	cockpit(S, T, Vector3(24.6, 0.0, 6.55), 7.6, 2.9, 2.9, 1.62)
	for s: float in [-1.0, 1.0]:
		M.dpx(pt, T, Vector3(31.5, s * 1.6, 5.2), U.HOT, FWD)
		# nose: pitot probe, access hatch, avionics vent
		L.rod(pt, T, Vector3(29.0, s * 2.6, 5.9), Vector3(31.0, s * 2.7, 5.9), 0.06, L.rp(U.STEEL), 4)
		hatchc(pt, T, Vector3(21.0, s * 5.2, 6.95), 0.7, 0.55)
	L.cylz(cn, T, 20.0, -6.6, DZ, DZ + 1.3, 1.1, L.rp(U.WHITE), 12, {"edge": false}, 0.45)     # sensor dome
	# deck: three pads, centre line, elevator, team squares, edge lights; no plate grid
	var z := DZ + 0.04
	for c: Vector3 in [Vector3(6.0, 8.6, z), Vector3(6.0, -8.6, z), Vector3(-8.5, 0.0, z)]:
		circle(pt, T, c, 5.2, MARK, 32)
		circle(pt, T, c, 5.05, MARK, 32)
		for e: float in [-1.5, 1.5]:
			M.dline(pt, T, c + Vector3(-2.3, e, 0), c + Vector3(2.3, e, 0), MARK, UP)
			M.dline(pt, T, c + Vector3(-2.3, e + 0.2, 0), c + Vector3(2.3, e + 0.2, 0), MARK, UP)
		M.dline(pt, T, c + Vector3(0, -1.5, 0), c + Vector3(0, 1.7, 0), MARK, UP)
		M.dline(pt, T, c + Vector3(0.2, -1.5, 0), c + Vector3(0.2, 1.7, 0), MARK, UP)
		for k in 4:      # recessed tie-down pots
			var tp := c + Vector3(cos(PI * 0.25 + TAU * k / 4.0), sin(PI * 0.25 + TAU * k / 4.0), 0) * 3.6
			circle(pt, T, tp, 0.25, U.HOLE, 6)
	for i in 5:
		M.dline(pt, T, Vector3(16.0 - i * 3.0, 0.0, z), Vector3(14.4 - i * 3.0, 0.0, z), MARK, UP)
	M.dpoly(pt, T, q4(-16.5, -23.0, -5.0, 5.0, z), Color8(70, 76, 74), UP)
	U._rect(pt, T, q4(-16.2, -23.3, -5.3, 5.3, z), U.HAZ, UP)
	U._rect(pt, T, q4(-16.35, -23.15, -5.15, 5.15, z), U.HAZ, UP)
	M.dline(pt, T, Vector3(-19.75, -5.0, z + 0.01), Vector3(-19.75, 5.0, z + 0.01), U.DARK, UP)
	for e: Array in [[-16.9, 4.4], [-16.9, -4.4], [-22.6, 4.4], [-22.6, -4.4]]:      # elevator lock pins
		L.bx(pt, T, float(e[0]) - 0.25, float(e[0]) + 0.25, float(e[1]) - 0.25, float(e[1]) + 0.25, DZ, DZ + 0.14, L.rp(U.STEEL_D))
	for e: Array in [[-1.5, 12.2], [-1.5, -12.2], [13.4, 2.6], [13.4, -2.6]]:
		tpoly(pt, T, q4(float(e[0]) + 1.5, float(e[0]) - 1.5, float(e[1]) - 1.5, float(e[1]) + 1.5, z))
	var kit := M.part(S, 2.2)
	for s: float in [-1.0, 1.0]:
		for i in 10:
			M.dpx(pt, T, Vector3(9.0 - i * 2.9, s * 14.7, z), U.HAZ, UP)
		# deck-edge gallery: fuel main and cable conduit along the side face, hose reel, fire monitor, hatches, vents
		pipe(pt, T, [Vector3(9.6, s * 15.3, DZ - 0.5), Vector3(-18.6, s * 15.3, DZ - 0.5)], 0.2)
		pipe(pt, T, [Vector3(9.6, s * 15.22, DZ - 1.1), Vector3(-18.6, s * 15.22, DZ - 1.1)], 0.1, U.DARK)
		reel(kit, T, Vector3(-6.0, s * 13.6, DZ), s)
		monitor(kit, T, Vector3(11.5, s * 12.6, DZ), s * 2.2)
		monitor(kit, T, Vector3(-18.0, s * 14.0, DZ), s * 1.2)
		hatchc(kit, T, Vector3(0.6, s * 3.6, DZ), 0.8, 0.6)
		hatchr(kit, T, Vector3(-13.0, s * 7.4, DZ), 0.5)
		vent(kit, T, Vector3(15.8, s * 7.0, DZ), 0.35)
		bollards(kit, T, Vector3(16.6, s * 3.0, DZ))
	# two deck cranes, tow tractor, crew shelters with closed doors
	_crane(S, T, Vector3(-3.0, -12.4, DZ), 1.2)
	_crane(S, T, Vector3(13.0, 8.2, DZ), -2.6)
	L.bx(kit, T, -13.5, -11.3, 9.6, 10.9, DZ + 0.25, DZ + 1.1, L.rp(U.HAZ.darkened(0.1)))
	L.bx(kit, T, -12.9, -12.0, 9.8, 10.7, DZ + 1.1, DZ + 1.7, L.rp(U.DARK))
	for e: Array in [[-13.1, 9.55], [-11.7, 9.55], [-13.1, 10.95], [-11.7, 10.95]]:
		L.cylr(kit, T, float(e[0]), DZ + 0.3, float(e[1]) - 0.12, float(e[1]) + 0.12, 0.3, L.rp(U.RUBBER), 8, {"edge": false})
	for s: float in [-1.0, 1.0]:
		L.bx(kit, T, -23.5, -20.5, minf(s * 11.2, s * 13.6), maxf(s * 11.2, s * 13.6), DZ, DZ + 2.2, sk, Vector3(0.3, 0.3, 0.3))
		U._pane(kit, T, [Vector3(-20.46, s * 12.4 - 0.8, DZ + 1.9), Vector3(-20.46, s * 12.4 + 0.8, DZ + 1.9), Vector3(-20.46, s * 12.4 + 0.8, DZ + 1.1), Vector3(-20.46, s * 12.4 - 0.8, DZ + 1.1)], Vector3(-22, s * 12.4, DZ + 1.5), false)
		vent(kit, T, Vector3(-22.4, s * 12.4, DZ + 2.2), 0.3)
		# folded pad cassettes: three thin stacked pads with clipped corners on tapered outrigger arms with rams
		var cp := M.part(S, 0.9)
		var y0 := s * 17.4
		var y1 := s * 25.6
		for x: float in [7.0, -4.5, -16.0]:
			L.beam(cp, T, Vector3(x, s * 13.0, 5.2), Vector3(x, s * 21.5, 3.4), 0.9, 0.7, L.rp(U.STEEL_D))
			L.rod(cp, T, Vector3(x + 0.7, s * 14.6, 5.9), Vector3(x + 0.7, s * 19.5, 4.4), 0.14, L.rp(U.STEEL), 6)
			L.rod(cp, T, Vector3(x + 0.7, s * 14.6, 5.9), Vector3(x + 0.7, s * 16.6, 5.3), 0.22, L.rp(U.DARK), 6)
		for lv in 3:
			var tz := 4.2 + lv * 0.62
			var oq := [Vector3(11.0, y0 + s * 1.0, tz), Vector3(11.0, y1 - s * 1.0, tz), Vector3(10.0, y1, tz), Vector3(-20.0, y1, tz), Vector3(-21.0, y1 - s * 1.0, tz),
				Vector3(-21.0, y0 + s * 1.0, tz), Vector3(-20.0, y0, tz), Vector3(10.0, y0, tz)]
			M.prism(cp, T, oq, Vector3(0, 0, -0.42), L.rp(TANP))
			for x: float in [9.0, -19.0]:      # stack spacers
				L.bx(cp, T, x - 0.4, x + 0.4, minf(y1 - s * 0.5, y1), maxf(y1 - s * 0.5, y1), tz - 0.62, tz - 0.42, L.rp(U.DARK))
		var tz2 := 4.2 + 2 * 0.62 + 0.03
		for i in 7:      # pad plank joints
			M.dline(cp, T, Vector3(7.0 - i * 4.0, y0 + s * 0.2, tz2), Vector3(7.0 - i * 4.0, y1 - s * 0.2, tz2), Color8(128, 116, 82), UP)
		for x: float in [3.0, -13.0]:
			for yy: float in [0.2, 0.8]:
				L.bx(cp, T, x - 0.4, x + 0.4, lerpf(y0, y1, yy) - 0.3, lerpf(y0, y1, yy) + 0.3, tz2 - 0.05, tz2 + 0.22, L.rp(U.HAZ.darkened(0.2)))   # latch
		L.rod(cp, T, Vector3(10.4, y1 + s * 0.22, tz2 - 0.25), Vector3(-20.4, y1 + s * 0.22, tz2 - 0.25), 0.18, L.rp(U.STEEL), 6)                 # roller rail
		tpoly(cp, T, q4(-2.5, -7.5, minf(s * 19.0, s * 24.0), maxf(s * 19.0, s * 24.0), tz2))
		for e: float in [11.04, -21.04]:
			for i in 3:
				var ya := minf(y0, y1) + 1.6 + i * 2.2
				M.dpoly(cp, T, [Vector3(e, ya, tz2 - 0.4), Vector3(e, ya + 1.1, tz2 - 0.4), Vector3(e, ya + 1.1, tz2 - 0.05), Vector3(e, ya, tz2 - 0.05)], U.HAZ, FWD if e > 0.0 else BACK)
		# ducted lift fans fore and aft
		for e: Array in [[17.2, 16.6, 0.3, 12.6, 12.4], [-26.6, 18.2, 0.9, -22.6, 11.6]]:
			var fc := Vector3(float(e[0]), s * float(e[1]), 5.9)
			_fan(S, T, fc, 4.3, float(e[2]))
			var root := Vector3(float(e[3]), s * float(e[4]), 5.9)
			L.beam(cp, T, root, root.lerp(fc, 0.62), 1.3, 0.9, L.rp(U.HULL_D))                # pylon
			pipe(cp, T, [root + Vector3(0, 0, 0.55), root.lerp(fc, 0.6) + Vector3(0, 0, 0.55)], 0.1)
		# fin, tailplane, engine
		tailfin(pt, T, Vector3(-11.0, s * 9.2, DZ - 0.3), Vector3(-24.0, s * 9.2, DZ - 0.3), Vector3(-22.0, s * 10.8, 21.0), Vector3(-28.0, s * 10.8, 21.0), 1.0, s)
		nacelle(S, T, -32.0, -23.0, s * 10.8, 4.4, 2.8, s, float(a.get("burn", 1.0)))
	# defence turret, mast with lights and aerial wires to the fins
	turret(S, T, Vector3(15.5, -4.5, DZ), 1.3, 0.2, 3.4, 2.4)
	L.cylz(kit, T, -24.0, 0.0, DZ, DZ + 6.0, 0.2, L.rp(U.STEEL_D), 6, {"edge": false})
	L.rod(kit, T, Vector3(-24.0, -1.8, DZ + 4.6), Vector3(-24.0, 1.8, DZ + 4.6), 0.07, L.rp(U.STEEL_D), 4)
	M.dpx(kit, T, Vector3(-24.0, -1.8, DZ + 4.8), U.RED)
	M.dpx(kit, T, Vector3(-24.0, 1.8, DZ + 4.8), U.GREEN)
	M.dpx(kit, T, Vector3(-24.0, 0, DZ + 6.1), U.HOT)
	for s: float in [-1.0, 1.0]:
		cable(kit, T, Vector3(-24.0, s * 1.8, DZ + 4.6), Vector3(-25.0, s * 10.8, 20.6), 1.2)
