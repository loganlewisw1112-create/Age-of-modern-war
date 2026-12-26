extends "res://tools/art/g13_life_kit.gd"
## LIFE-R2 medicine floor, part 1: the machines and the cleanroom shell. The loop is 18 s (WPH 0..1 = 144 frames at 8 fps),
## so every machine multiplier is a whole number of turns or strokes per 18 s. Coordinates: tiles, z in metres.
## References: docs/g13/life/medicine/REFERENCES.md.

const PILL_R := Color8(206, 44, 52)       # capsule body
const PILL_Y := Color8(246, 200, 62)      # capsule cap
const FOIL := Color8(202, 210, 214)
const GREENX := Color8(24, 150, 78)       # pharmacy green
const AMB := Color8(222, 150, 44)         # filled vial, amber
const AQUA := Color8(74, 184, 214)        # filled vial, blue
const POWDER := Color8(244, 242, 232)
const PALLET := Color8(150, 116, 72)
const CARTON := Color8(236, 238, 232)
const KRAFT := Color8(206, 178, 130)
const TUBY := Color8(236, 206, 54)        # yellow tablet tub
const GL := Color(0.62, 0.88, 0.98, 0.26)
const GLS := Color(0.95, 1.0, 1.0, 0.34)

# the machines' anchor points: every worker route, label and the import tool read these
const BOOTH := Vector2(9.05, 0.9)
const FERM := [Vector2(12.05, 2.2), Vector2(13.8, 2.2)]
const COLS := Vector2(14.9, 1.9)
const DRYER := Vector2(18.3, 2.9)         # centre of the door
const GRAN := Vector2(10.15, 8.35)
const PRESS := Vector2(12.95, 8.55)
const BLIS := Vector2(14.5, 8.4)
const VIAL := Vector2(7.4, 11.5)
const QCB := Vector2(14.1, 12.3)


# ------------------------------------------------------------------ small helpers
## Machine clock of this floor: the 18 s crew loop, so that hands and machines meet; frozen when the machines stand.
static func mq() -> float:
	return WPH if moving() else 0.11


static func dot(pt: Dictionary, x: float, y: float, z: float, col: Color) -> void:
	if REC_ONLY:
		return
	M.dpx(pt, _T, w(Vector3(x, y, z)), col)


## Steel cabinet: body, plinth, door outlines and handles on the front, a side panel seam.
static func cab(pt: Dictionary, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, col: Color, doors := 2) -> void:
	bx(pt, x0 + 0.02, x1 - 0.02, y0, y1 - 0.02, z0, z0 + 0.1, STEEL_D)
	bx(pt, x0, x1, y0, y1, z0 + 0.1, z1, col)
	var dk := col.darkened(0.34)
	for i in doors:
		var a := lerpf(x0, x1, float(i) / doors) + 0.025
		var b := lerpf(x0, x1, float(i + 1) / doors) - 0.025
		for e in [[a, z0 + 0.2, b, z0 + 0.2], [b, z0 + 0.2, b, z1 - 0.1], [b, z1 - 0.1, a, z1 - 0.1], [a, z1 - 0.1, a, z0 + 0.2]]:
			ln(pt, Vector3(e[0], y1, e[1]), Vector3(e[2], y1, e[3]), dk, Vector3(0, 1, 0))
		ln(pt, Vector3(b - 0.05, y1, (z0 + z1) * 0.5 - 0.12), Vector3(b - 0.05, y1, (z0 + z1) * 0.5 + 0.14), HAZ_K, Vector3(0, 1, 0))
	ln(pt, Vector3(x1, y0 + 0.03, z1 - 0.14), Vector3(x1, y1 - 0.03, z1 - 0.14), dk, Vector3(1, 0, 0))


## A glass pane between two floor points (tiles), z0..z1, with two diagonal reflections.
static func pane(pt: Dictionary, a: Vector2, b: Vector2, z0: float, z1: float, col := GL, shine := true) -> void:
	pg(pt, [Vector3(a.x, a.y, z0), Vector3(b.x, b.y, z0), Vector3(b.x, b.y, z1), Vector3(a.x, a.y, z1)], col, Vector3.ZERO)
	if not shine:
		return
	for k in [[0.18, 0.05], [0.3, 0.11]]:
		var p0 := a.lerp(b, k[0])
		var p1 := a.lerp(b, k[0] + k[1])
		var q0 := a.lerp(b, k[0] + 0.3)
		var q1 := a.lerp(b, k[0] + 0.3 + k[1])
		pg(pt, [Vector3(p0.x, p0.y, z0), Vector3(p1.x, p1.y, z0), Vector3(q1.x, q1.y, z1), Vector3(q0.x, q0.y, z1)], GLS, Vector3.ZERO)


## Cleanroom wall: white kick panel, posts, clear panes with reflections, a frosted band and a solid top rail.
static func glazing(S: Array, a: Vector2, b: Vector2, h: float, kick := 0.22) -> void:
	if BSTAGE < 2:
		return
	var pt := M.part(S, 1)
	var t := 0.028
	var alx := absf(b.x - a.x) > absf(b.y - a.y)
	var n := maxi(1, int(round(a.distance_to(b) / 1.05)))
	var dx := Vector2(0.0, t) if alx else Vector2(t, 0.0)
	if BSTAGE < 3:
		bx(pt, a.x - dx.x, b.x + dx.x, a.y - dx.y, b.y + dx.y, 0.0, 0.12, CWHITE)
		return
	bx(pt, a.x - dx.x, b.x + dx.x, a.y - dx.y, b.y + dx.y, 0.0, kick, CWHITE)
	bx(pt, a.x - dx.x, b.x + dx.x, a.y - dx.y, b.y + dx.y, h, h + 0.1, SS_D)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		bx(pt, p.x - 0.018, p.x + 0.018, p.y - 0.018, p.y + 0.018, 0.0, h, SS_D)
		if i < n:
			var q := a.lerp(b, float(i + 1) / n)
			pane(pt, p, q, kick, h, GL, i % 2 == 0)
			if h > 2.0:
				pg(pt, [Vector3(p.x, p.y, 1.25), Vector3(q.x, q.y, 1.25), Vector3(q.x, q.y, 1.5), Vector3(p.x, p.y, 1.5)], Color(0.2, 0.68, 0.42, 0.5), Vector3.ZERO)


## Pharmacy cross on a wall plane. face "y": plane y = c.y looking at +y; face "x": plane x = c.x looking at +x. s = arm length, m.
static func cross(pt: Dictionary, c: Vector3, face: String, s: float, col := GREENX) -> void:
	var t := s * 0.36
	for r in [[s, t], [t, s]]:
		var u: float = r[0] / 4.0
		var v: float = r[1]
		if face == "y":
			pg(pt, [c + Vector3(-u, 0, -v), c + Vector3(u, 0, -v), c + Vector3(u, 0, v), c + Vector3(-u, 0, v)], col, Vector3(0, 1, 0))
		elif face == "x":
			pg(pt, [c + Vector3(0, -u, -v), c + Vector3(0, u, -v), c + Vector3(0, u, v), c + Vector3(0, -u, v)], col, Vector3(1, 0, 0))
		else:
			pg(pt, [c + Vector3(-u, -v / 4.0, 0), c + Vector3(u, -v / 4.0, 0), c + Vector3(u, v / 4.0, 0), c + Vector3(-u, v / 4.0, 0)], col, Vector3(0, 0, 1))


## White medicine carton with the green cross on both faces the camera sees.
static func carton(pt: Dictionary, x: float, y: float, z: float, wx := 0.42, wy := 0.42, h := 0.85) -> void:
	bx(pt, x, x + wx, y, y + wy, z, z + h, CARTON)
	cross(pt, Vector3(x + wx * 0.5, y + wy + 0.004, z + h * 0.5), "y", minf(h, wx * 4.0) * 0.36)
	cross(pt, Vector3(x + wx + 0.004, y + wy * 0.5, z + h * 0.5), "x", minf(h, wy * 4.0) * 0.36)
	ln(pt, Vector3(x + 0.02, y + wy * 0.5, z + h + 0.004), Vector3(x + wx - 0.02, y + wy * 0.5, z + h + 0.004), GREENX.lightened(0.3), Vector3(0, 0, 1))


static func pallet_of(S: Array, x: float, y: float, n: int) -> void:
	var pt := M.part(S, 1)
	bx(pt, x, x + 0.94, y, y + 0.94, 0.0, 0.08, PALLET.darkened(0.25))
	bx(pt, x, x + 0.94, y, y + 0.94, 0.12, 0.2, PALLET)
	for i in n:
		carton(pt, x + 0.03 + 0.45 * (i % 2), y + 0.03 + 0.45 * ((i / 2) % 2), 0.2 + 0.87 * (i / 4))


## One capsule lying along x (u) on a horizontal surface, or on a wall when `wall`: red half, yellow half.
static func capsule(pt: Dictionary, c: Vector3, u: float, v: float, wall := false) -> void:
	for k in [[-1.0, PILL_R], [1.0, PILL_Y]]:
		var e := Vector3(0, 0, v) if wall else Vector3(0, v / 4.0, 0)
		var a := c + Vector3(k[0] * u / 4.0, 0, 0)
		var m := c + Vector3(k[0] * u * 0.72 / 4.0, 0, 0)
		pg(pt, [c - e, m - e, a - e * 0.45, a + e * 0.45, m + e, c + e], k[1], Vector3(0, 1, 0) if wall else Vector3(0, 0, 1))
		if wall:
			ln(pt, c + e * 0.55 + Vector3(k[0] * u * 0.1 / 4.0, 0.002, 0), m + e * 0.55 + Vector3(0, 0.002, 0), Color(1, 1, 1, 0.55))


## Blister card seen on a wall: a big plain sign.
static func card_sign(pt: Dictionary, x0: float, x1: float, y: float, z0: float, z1: float, nx: int, nz: int) -> void:
	bx(pt, x0 - 0.05, x1 + 0.05, y - 0.02, y, z0 - 0.18, z1 + 0.18, STEEL_D)
	pg(pt, [Vector3(x0, y + 0.004, z0), Vector3(x1, y + 0.004, z0), Vector3(x1, y + 0.004, z1), Vector3(x0, y + 0.004, z1)], FOIL, Vector3(0, 1, 0))
	for i in nx:
		for j in nz:
			var c := Vector3(lerpf(x0, x1, (i + 0.5) / nx), y + 0.006, lerpf(z0, z1, (j + 0.5) / nz))
			var u := (x1 - x0) * 4.0 / nx * 0.38
			var v := (z1 - z0) / nz * 0.3
			pg(pt, [c + Vector3(-u * 1.12 / 4.0, 0, -v * 1.35), c + Vector3(u * 1.12 / 4.0, 0, -v * 1.35), c + Vector3(u * 1.12 / 4.0, 0, v * 1.35), c + Vector3(-u * 1.12 / 4.0, 0, v * 1.35)], FOIL.darkened(0.22), Vector3(0, 1, 0))
			capsule(pt, c + Vector3(0, 0.002, 0), u, v, true)


## Filled glass vial (oversized: 0.3 m wide, so that it survives game size).
static func vial(pt: Dictionary, x: float, y: float, z: float, liq: Color, cap := true, fill := 1.0) -> void:
	cz(pt, x, y, z, z + 0.42, 0.15, Color8(206, 232, 238), 6)
	if fill > 0.05:
		cz(pt, x, y, z, z + 0.34 * fill, 0.17, liq, 6)
	cz(pt, x, y, z + 0.42, z + 0.5, 0.09, Color8(206, 232, 238), 6)
	if cap:
		cz(pt, x, y, z + 0.5, z + 0.6, 0.13, PILL_R, 6)


## Steel tray of nx x ny vials drawn as pixels: glass, liquid, red cap.
static func vial_tray(pt: Dictionary, x0: float, x1: float, y0: float, y1: float, z: float, liq: Color, nx := 5, ny := 3, full := true) -> void:
	bx(pt, x0, x1, y0, y1, z, z + 0.07, SS)
	if not full:
		return
	for j in ny:
		for i in nx:
			var x := lerpf(x0, x1, (i + 0.5) / nx)
			var y := lerpf(y0, y1, (j + 0.5) / ny)
			for d in [0.0, 0.03]:
				ln(pt, Vector3(x + d, y, z + 0.08), Vector3(x + d, y, z + 0.34), liq if d == 0.0 else liq.lightened(0.45))
				dot(pt, x + d, y, z + 0.46, PILL_R)


## Open tub with a heap of capsules or tablets in it. lvl 0..1.
static func tub(S: Array, x: float, y: float, z: float, lvl: float, col := TUBY, cols := [PILL_R, PILL_Y, Color8(250, 250, 244)], sx := 0.2, sy := 0.16) -> void:
	var pt := M.part(S, 1)
	var h := 0.55
	bx(pt, x - sx, x + sx, y - sy, y + sy, z, z + 0.06, col.darkened(0.2))
	for e in [[x - sx, x + sx, y - sy, y - sy + 0.02], [x - sx, x - sx + 0.02, y - sy, y + sy], [x - sx, x + sx, y + sy - 0.02, y + sy], [x + sx - 0.02, x + sx, y - sy, y + sy]]:
		bx(pt, e[0], e[1], e[2], e[3], z, z + h, col)
	if lvl <= 0.02:
		return
	var q := M.part(S, 1)
	var top := z + 0.1 + (h - 0.12) * minf(1.0, lvl)
	bx(q, x - sx + 0.02, x + sx - 0.02, y - sy + 0.02, y + sy - 0.02, z + 0.06, top, (cols[0] as Color).lerp(cols[1], 0.4).darkened(0.15))
	for i in 54:
		var u := fposmod(i * 0.618034, 1.0)
		var v := fposmod(i * 0.754878, 1.0)
		var hp := 0.24 * lvl * (1.0 - maxf(absf(u - 0.5), absf(v - 0.5)) * 2.0)
		dot(q, lerpf(x - sx + 0.03, x + sx - 0.03, u), lerpf(y - sy + 0.03, y + sy - 0.03, v), top + 0.03 + hp, cols[i % cols.size()])


## Hose through points (soft white transfer tube) or thin steel line.
static func hose(pt: Dictionary, pts: Array, col := Color8(232, 234, 228), r := 0.08) -> void:
	for i in pts.size() - 1:
		cyh(pt, pts[i], pts[i + 1], r, col, 6)


static func valve(pt: Dictionary, x: float, y: float, z: float, col := RED) -> void:
	cz(pt, x, y, z - 0.12, z + 0.12, 0.15, SS_D, 8)
	cz(pt, x, y, z + 0.12, z + 0.32, 0.05, SS, 6)
	cz(pt, x, y, z + 0.32, z + 0.4, 0.17, col, 8)


static func gauge(pt: Dictionary, x: float, y: float, z: float, r := 0.2) -> void:
	cyh(pt, Vector3(x, y, z), Vector3(x, y + 0.025, z), r, CWHITE, 10)
	ln(pt, Vector3(x, y + 0.027, z), Vector3(x + 0.03, y + 0.027, z + r * 0.7), RED, Vector3(0, 1, 0))


## Touch panel on a cabinet front.
static func screen(pt: Dictionary, x0: float, x1: float, y: float, z0: float, z1: float) -> void:
	pg(pt, [Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1)], Color8(26, 32, 36), Vector3(0, 1, 0))
	var c := lc(SCREEN)
	for i in 3:
		var z := lerpf(z0, z1, 0.25 + 0.25 * i)
		ln(pt, Vector3(x0 + 0.02, y + 0.002, z), Vector3(lerpf(x0, x1, 0.55 + 0.35 * fposmod(i * 0.6 + floorf(mq() * 16.0) * 0.23, 1.0)), y + 0.002, z), c, Vector3(0, 1, 0))


# ------------------------------------------------------------------ painted floors
## Seamless resin floor, painted under the shadows: one pixel line per row, a soft sheen, a white coving line.
static func slab(x0: float, y0: float, x1: float, y1: float, col: Color, sheen := 0.10, edge := true) -> Array:
	var out: Array = []
	var n := int((y1 - y0) * 32.0)
	for i in n + 1:
		var y := lerpf(y0, y1, float(i) / n)
		var k := pow(0.5 + 0.5 * cos((y - y0) / (y1 - y0) * TAU * 1.5), 3.0) * sheen
		out.append([Vector2(x0, y), Vector2(x1, y), col.lightened(k)])
	if edge:
		out += rect_segs(x0, y0, x1, y1, col.lightened(0.5))
	return out


# ------------------------------------------------------------------ north side: goods in, active ingredient
static func goods_in(S: Array) -> void:
	if BSTAGE < 3:
		return
	var r := M.part(S, 1)
	var full := LSTATE != "input"
	for x in [7.2, 7.85, 8.5]:
		for y in [0.55, 1.15]:
			bx(r, x, x + 0.05, y, y + 0.05, 0.0, 4.6, BLUE)
	for k in 4:
		var z := 0.15 + 1.2 * k
		bx(r, 7.2, 8.55, 0.55, 1.2, z, z + 0.09, ORANGE)
		for i in 4:
			if not full and not (i == 0 and k == 0):
				continue
			var x := 7.4 + 0.33 * i
			if (i / 2 + k) % 2 == 0:
				cz(r, x, 0.88, z + 0.09, z + 1.0, 0.56, [PUMPB, PUMPB, CWHITE, Color8(60, 130, 92)][(i + k) % 4], 10)
				ringz(r, x, 0.88, z + 0.55, 0.58, PUMPB.darkened(0.3))
			else:
				for s in 3:
					bx(r, x - 0.14, x + 0.14, 0.65, 1.12, z + 0.09 + 0.27 * s, z + 0.33 + 0.27 * s, CWHITE.darkened(0.05 * (s % 2)))
	# two pallets just come off the lift: sealed drums, sacks of filler with a green mark
	if full:
		bx(r, 5.65, 6.55, 3.6, 4.5, 0.0, 0.16, PALLET)
		for i in 4:
			var dx := 5.87 + 0.45 * (i % 2)
			var dy := 3.83 + 0.45 * (i / 2)
			cz(r, dx, dy, 0.16, 1.35, 0.72, PUMPB, 12)
			ringz(r, dx, dy, 0.55, 0.76, PUMPB.darkened(0.3))
			ringz(r, dx, dy, 0.95, 0.76, PUMPB.darkened(0.3))
			cz(r, dx, dy, 1.35, 1.42, 0.55, PUMPB.lightened(0.25), 12)
		bx(r, 6.85, 7.75, 3.6, 4.5, 0.0, 0.16, PALLET)
		for k in 4:
			for i in 2:
				bx(r, 6.88 + 0.44 * i, 7.3 + 0.44 * i, 3.64, 4.46, 0.16 + 0.3 * k, 0.43 + 0.3 * k, CWHITE.darkened(0.06 * ((k + i) % 2)), Vector3(0.05, 0.05, 0.0))
				ln(r, Vector3(6.96 + 0.44 * i, 4.462, 0.3 + 0.3 * k), Vector3(7.2 + 0.44 * i, 4.462, 0.3 + 0.3 * k), GREENX, Vector3(0, 1, 0))
	# the open drum the compounder scoops from
	drum(S, 9.40, 2.2, PUMPB, 1.05, 0.55)
	if full:
		cz(M.part(S, 1), 9.40, 2.2, 1.05, 1.14, 0.42, POWDER, 10)


## Dispensing booth: walls on three sides, HEPA plenum with grille, perforated return, balance bench, strip curtain.
static func booth_weigh(S: Array, fill: float, bin_on: bool) -> void:
	if BSTAGE < 2:
		return
	var pt := M.part(S, 1)
	var x0 := BOOTH.x
	var x1 := x0 + 2.05
	bx(pt, x0, x1, 0.9, 2.1, 0.0, 0.06, SS_D)
	if BSTAGE < 3:
		return
	bx(pt, x0, x1, 0.9, 1.0, 0.0, 2.9, CWHITE.darkened(0.06))
	bx(pt, x0, x0 + 0.06, 1.0, 2.05, 0.0, 2.9, CWHITE)
	bx(pt, x0, x1, 0.9, 2.05, 2.9, 3.75, CWHITE)
	bx(pt, x0 - 0.02, x1 + 0.02, 0.88, 2.07, 3.75, 3.85, SS_D)
	for i in 14:
		ln(pt, Vector3(x0 + 0.12 + 0.14 * i, 2.052, 3.05), Vector3(x0 + 0.12 + 0.14 * i, 2.052, 3.4), STEEL_D, Vector3(0, 1, 0))
	ln(pt, Vector3(x0 + 0.05, 2.054, 3.52), Vector3(x1 - 0.05, 2.054, 3.52), GREENX, Vector3(0, 1, 0))
	cross(pt, Vector3(x1 + 0.003, 1.48, 3.33), "x", 0.36)
	for i in 14:
		for j in 3:
			bx(pt, x0 + 0.14 + 0.13 * i, x0 + 0.17 + 0.13 * i, 1.0, 1.012, 0.25 + 0.2 * j, 0.33 + 0.2 * j, STEEL_D)
	for y in [1.2, 1.4, 1.6, 1.8, 2.0]:   # clear strip curtain on the open end
		pane(pt, Vector2(x1, y - 0.09), Vector2(x1, y + 0.09), 0.1, 2.9, Color(0.75, 0.92, 0.98, 0.3), false)
	if moving():
		glow(pt, Vector3(x0 + 1.0, 1.9, 0.07), 4.4, Color(0.85, 0.95, 1.0, 0.25))
	bx(pt, x0 + 0.35, x1 - 0.2, 1.4, 1.95, 0.8, 0.9, SS)
	for x in [x0 + 0.38, x1 - 0.27]:
		bx(pt, x, x + 0.05, 1.45, 1.9, 0.0, 0.8, SS_D)
	bx(pt, x0 + 0.5, x0 + 0.9, 1.62, 1.94, 0.9, 1.05, STEEL_D)
	cz(pt, x0 + 0.7, 1.8, 1.05, 1.1, 0.62, SS, 12)
	if fill > 0.02:
		cz(pt, x0 + 0.7, 1.8, 1.1, 1.1 + 0.5 * fill, 0.5, POWDER, 10, 0.1)
	bx(pt, x0 + 1.05, x0 + 1.4, 1.22, 1.3, 1.25, 1.95, Color8(38, 44, 50))
	screen(pt, x0 + 1.08, x0 + 1.37, 1.303, 1.32, 1.88)
	if bin_on:
		cz(pt, x0 + 1.35, 1.8, 0.9, 1.42, 0.44, SS, 10)
		cz(pt, x0 + 1.35, 1.8, 1.42, 1.5, 0.48, SS_D, 10)


## Fermenter suite after the BTEC photo: jacketed vessels with a crowd of ports, gauges, valves and white hoses, a tall
## control cabinet beside each, a pipe rack behind.
static func fermenters(S: Array) -> void:
	var br := Color8(214, 170, 70)
	for i in 2:
		var x: float = FERM[i].x
		var y: float = FERM[i].y
		plinth(S, x - 0.66, x + 0.66, y - 0.65, y + 0.75, 0.2, Color8(150, 156, 154))
		if BSTAGE < 3:
			continue
		var pt := M.part(S, 1)
		for d in [Vector2(-0.3, -0.25), Vector2(0.3, -0.25), Vector2(-0.3, 0.3), Vector2(0.3, 0.3)]:
			bx(pt, x + d.x - 0.05, x + d.x + 0.05, y + d.y - 0.05, y + d.y + 0.05, 0.2, 1.1, SS_D)
		cz(pt, x, y, 0.7, 1.1, 1.0, SS_D, 18, 1.9)
		cz(pt, x, y, 1.1, 3.9, 1.9, SS, 18)
		cz(pt, x, y, 1.45, 3.0, 1.98, SS.lightened(0.07), 20)      # heating jacket
		for z in [1.4, 3.0, 3.8]:
			ringz(pt, x, y, z, 2.05, SS_D)
		cz(pt, x, y, 3.94, 4.4, 1.9, SS.lightened(0.08), 20, 0.9)
		for k in 10:                                              # lid clamps
			var t := TAU * k / 10.0
			bx(pt, x + cos(t) * 0.49 - 0.025, x + cos(t) * 0.49 + 0.025, y + sin(t) * 0.49 - 0.025, y + sin(t) * 0.49 + 0.025, 3.75, 4.05, HAZ_K)
		cz(pt, x, y, 4.4, 4.9, 0.5, STEEL_D, 10)
		cz(pt, x, y, 4.9, 5.8, 0.44, PUMPB, 10)
		cz(pt, x, y, 5.8, 5.9, 0.5, PUMPB.darkened(0.3), 10)
		var a := TAU * mq() * 9.0 + i
		for j in 3:
			var t := a + j * TAU / 3.0
			rod(pt, Vector3(x, y, 5.98), Vector3(x + cos(t) * 0.16, y + sin(t) * 0.16, 5.98), 0.08, HIVIS)
		cz(pt, x - 0.26, y - 0.16, 4.3, 6.5, 0.26, SS, 10)         # exhaust condenser
		cz(pt, x - 0.26, y - 0.16, 6.5, 6.66, 0.34, SS_D, 10)
		cz(pt, x + 0.24, y - 0.2, 4.2, 5.3, 0.16, SS, 8)
		cz(pt, x + 0.24, y - 0.2, 5.3, 5.5, 0.24, Color8(70, 120, 200), 8)
		for k in 5:                                               # head-plate ports with caps, inlet filters
			var t2 := 0.2 + k * 0.62
			var hx := x + cos(t2) * 0.33
			var hy := y + sin(t2) * 0.33
			cz(pt, hx, hy, 4.05, 4.5 + 0.12 * (k % 2), 0.11, SS_D, 6)
			cz(pt, hx, hy, 4.5 + 0.12 * (k % 2), 4.66 + 0.12 * (k % 2), 0.15, [CWHITE, PERM, CWHITE, RED, PERM][k], 6)
		gauge(pt, x + 0.1, y + 0.5, 3.45, 0.28)
		gauge(pt, x - 0.14, y + 0.5, 3.3, 0.2)
		for k in 3:                                               # side ports with valves and bottles
			var vx := x - 0.3 + 0.2 * k
			var vy := y + sqrt(maxf(0.02, 0.25 - (vx - x) * (vx - x)))
			cyh(pt, Vector3(vx, vy, 1.75), Vector3(vx, vy + 0.1, 1.75), 0.13, SS_D, 8)
			valve(pt, vx, vy + 0.12, 1.75, [RED, PERM, RED][k])
		hose(pt, [Vector3(x - 0.26, y - 0.16, 6.6), Vector3(x - 0.5, y + 0.05, 6.3), Vector3(x - 0.62, y + 0.35, 4.2), Vector3(x - 0.52, y + 0.62, 2.2), Vector3(x - 0.3, y + 0.52, 1.5)])
		hose(pt, [Vector3(x + 0.24, y - 0.2, 5.45), Vector3(x + 0.46, y - 0.05, 5.4), Vector3(x + 0.6, y + 0.2, 3.9), Vector3(x + 0.62, y + 0.4, 1.8), Vector3(x + 0.35, y + 0.62, 0.9)])
		hose(pt, [Vector3(x + 0.05, y + 0.32, 4.5), Vector3(x + 0.12, y + 0.55, 4.3), Vector3(x + 0.05, y + 0.62, 2.9), Vector3(x - 0.1, y + 0.6, 1.75)], Color8(206, 120, 60), 0.06)
		var q := M.part(S, 1, 0.5)
		var fx := x + 0.36
		var fy := y + 0.36
		bx(q, fx - 0.1, fx + 0.1, fy - 0.1, fy + 0.1, 1.85, 3.1, Color8(30, 36, 36))
		bx(q, fx - 0.07, fx + 0.12, fy - 0.07, fy + 0.12, 1.95, 2.9 if LSTATE != "input" else 2.05, AMB)
		if moving():
			for b in 6:
				var u := fposmod(WPH * 11.0 + b * 0.27 + i * 0.4, 1.0)
				var s2 := 0.045 * (b % 4)
				bx(q, fx + 0.12, fx + 0.15, fy + 0.12 - s2, fy + 0.15 - s2, 2.0 + 0.75 * u, 2.08 + 0.75 * u, Color8(255, 240, 190))
		# control cabinet: two blue readouts, touch screen, isolator (BTEC)
		var kb := M.part(S, 1)
		var cx := x + 0.72
		cab(kb, cx, cx + 0.3, y - 0.95, y - 0.6, 0.0, 3.5, SS_D.lightened(0.12), 1)
		for d in [0.03, 0.17]:
			bx(kb, cx + d, cx + d + 0.1, y - 0.6, y - 0.585, 2.95, 3.25, lc(Color8(90, 150, 230)))
		screen(kb, cx + 0.03, cx + 0.27, y - 0.595, 1.9, 2.75)
		bx(kb, cx + 0.18, cx + 0.26, y - 0.6, y - 0.57, 1.45, 1.65, RED)
	if BSTAGE < 3:
		return
	# shelf of small pressure cans in front, red-capped sample bottles
	var kc := M.part(S, 1)
	bx(kc, 12.5, 13.35, 3.0, 3.25, 0.45, 0.52, SS)
	for x in [12.52, 13.29]:
		bx(kc, x, x + 0.04, 3.02, 3.23, 0.0, 0.45, SS_D)
	for i in 4:
		cz(kc, 12.62 + 0.2 * i, 3.12, 0.52, 1.02, 0.3, SS, 10)
		cz(kc, 12.62 + 0.2 * i, 3.12, 0.52, 0.62, 0.32, HAZ_K, 10)
		cz(kc, 12.62 + 0.2 * i, 3.12, 1.02, 1.12, 0.1, RED, 6)
	pipe(S, [Vector3(FERM[0].x, 2.2, 0.8), Vector3(FERM[0].x, 3.42, 0.35), Vector3(14.75, 3.42, 0.35), Vector3(14.9, 2.2, 0.8)], br, 0.13, LSTATE != "input", 6)
	pipe(S, [Vector3(FERM[1].x, 2.2, 0.8), Vector3(FERM[1].x, 3.42, 0.35)], br, 0.13, false)
	# two media tanks and the batch desk fill the front of the bay
	for i in 2:
		var mx := 11.75 + 0.75 * i
		var p2 := M.part(S, 1)
		for d in [Vector2(-0.17, -0.17), Vector2(0.17, -0.17), Vector2(-0.17, 0.17), Vector2(0.17, 0.17)]:
			bx(p2, mx + d.x - 0.02, mx + d.x + 0.02, 4.4 + d.y - 0.02, 4.4 + d.y + 0.02, 0.0, 0.7, SS_D)
		cz(p2, mx, 4.4, 0.5, 0.8, 0.4, SS_D, 14, 1.0)
		cz(p2, mx, 4.4, 0.8, 1.9, 1.0, SS, 18)
		ringz(p2, mx, 4.4, 1.86, 1.06, SS_D)
		cz(p2, mx, 4.4, 2.0, 2.02, 0.9, [AMB, Color8(210, 226, 214)][i] if LSTATE != "input" else SS_D, 14)
		var a2 := TAU * mq() * 12.0
		rod(p2, Vector3(mx, 4.4, 2.0), Vector3(mx, 4.4, 2.9), 0.07, SS_D)
		cz(p2, mx, 4.4, 2.8, 3.2, 0.24, PUMPB, 8)
		rod(p2, Vector3(mx - cos(a2) * 0.17, 4.4 - sin(a2) * 0.17, 2.08), Vector3(mx + cos(a2) * 0.17, 4.4 + sin(a2) * 0.17, 2.08), 0.09, SS.lightened(0.2))
		beam(p2, Vector3(mx - 0.25, 4.4, 2.75), Vector3(mx + 0.25, 4.4, 2.75), 0.2, 0.1, SS_D)


## Three process columns on tripod stands (kept from round 1), hoses, pump skid with a tilted screen, buffer totes.
static func columns(S: Array) -> void:
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	var cols := [Color8(222, 170, 60), Color8(80, 180, 116), Color8(190, 86, 156)]
	var bore := [0.94, 0.78, 0.62]
	for i in 3:
		var x: float = COLS.x + 0.68 * i
		var y := COLS.y
		var r: float = bore[i]
		for d in [Vector2(-0.3, 0.14), Vector2(0.3, 0.14), Vector2(0.0, -0.3)]:
			rod(pt, Vector3(x, y, 1.0), Vector3(x + d.x, y + d.y, 0.1), 0.08, SS)
			cz(pt, x + d.x, y + d.y, 0.0, 0.18, 0.11, HAZ_K, 8)
		cz(pt, x, y, 0.95, 1.17, r + 0.14, SS_D, 18)
		cz(pt, x, y, 1.17, 2.8, r, Color8(216, 234, 238), 18)
		var band := 0.15 + 0.95 * fposmod(mq() * 3.0 + i * 0.33, 1.0)
		cz(pt, x, y, 1.2 + band * 0.9, 1.6 + band * 0.9, r + 0.03, cols[i], 18)
		cz(pt, x, y, 2.8, 3.02, r + 0.14, SS_D, 18)
		for d in [-1.0, 1.0]:
			rod(pt, Vector3(x + d * r / 4.4, y + 0.08, 0.95), Vector3(x + d * r / 4.4, y + 0.08, 3.0), 0.05, SS)
		cz(pt, x, y, 3.0, 3.6, 0.24, SS, 10)
		cz(pt, x, y, 3.6, 4.5, 0.12, SS, 8)
		cz(pt, x, y, 4.5, 4.85, 0.26, CWHITE, 10)
		hose(pt, [Vector3(x, y + 0.22, 1.05), Vector3(x + 0.05, y + 0.6, 0.25), Vector3(COLS.x + 0.2 + 0.25 * i, y + 1.02, 0.6)])
		hose(pt, [Vector3(x, y, 3.3), Vector3(x + 0.2, y + 0.2, 3.4), Vector3(x + 0.3, y + 0.4, 2.2), Vector3(x + 0.34, y + 0.7, 0.9)], cols[i].lightened(0.2), 0.06)
	var sx := COLS.x + 0.05
	bx(pt, sx, sx + 1.6, 2.85, 3.25, 0.25, 0.35, SS)
	for x in [sx + 0.05, sx + 1.5]:
		cz(pt, x, 3.15, 0.0, 0.25, 0.14, HAZ_K, 8)
	for i in 4:
		var px := sx + 0.12 + 0.22 * i
		cz(pt, px, 3.05, 0.35, 0.75, 0.22, SS_D, 8)
		cyh(pt, Vector3(px, 3.1, 0.88), Vector3(px, 3.24, 0.88), 0.22, PUMPB if i % 2 == 0 else STEEL_D, 10)
	cab(pt, sx + 1.05, sx + 1.6, 2.85, 3.15, 0.35, 1.6, SS, 2)
	pg(pt, [Vector3(sx + 1.08, 3.2, 1.6), Vector3(sx + 1.57, 3.2, 1.6), Vector3(sx + 1.57, 2.9, 2.25), Vector3(sx + 1.08, 2.9, 2.25)], Color8(36, 44, 56), Vector3(0, 0.9, 0.45))
	pg(pt, [Vector3(sx + 1.14, 3.16, 1.7), Vector3(sx + 1.51, 3.16, 1.7), Vector3(sx + 1.51, 2.95, 2.15), Vector3(sx + 1.14, 2.95, 2.15)], lc(SCREEN), Vector3(0, 0.9, 0.45))
	pipe(S, [Vector3(COLS.x + 1.36, 1.9, 4.2), Vector3(COLS.x + 1.36, 1.0, 4.2), Vector3(17.55, 1.0, 4.2), Vector3(17.75, 1.4, 3.9)], PERM, 0.12, LSTATE != "input", 6)
	tote(S, 14.85, 4.4, Color8(120, 190, 220))
	tote(S, 15.35, 4.4, Color8(240, 214, 130))
	tote(S, 15.85, 4.4, Color8(120, 190, 220))


## Production freeze dryer after the photo: the domed, clamped door nearly fills a square steel face plate, a long drum
## behind it, and an open frame full of vacuum pumps, valves and pipes. open 0..1 swings the door on its left hinge and
## shows the lit shelves of vials.
static func freeze_dryer(S: Array, open: float) -> void:
	var cx := DRYER.x
	var cy := DRYER.y
	plinth(S, 17.15, 19.85, 0.8, 3.15, 0.2, Color8(150, 156, 154))
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	var fr := Color8(84, 104, 128)
	var zc := 2.35
	var r := 1.62
	for x in [17.25, 18.95, 19.7]:
		for y in [0.95, 3.02]:
			bx(pt, x, x + 0.06, y, y + 0.06, 0.2, 4.3, fr)
		beam(pt, Vector3(x + 0.03, 0.95, 4.3), Vector3(x + 0.03, 2.78, 4.3), 0.12, 0.12, fr)
	for y in [0.98, 2.75]:
		beam(pt, Vector3(17.25, y, 4.3), Vector3(19.76, y, 4.3), 0.12, 0.12, fr)
	cyh(pt, Vector3(cx, 1.0, zc), Vector3(cx, 2.8, zc), r - 0.1, SS, 22)
	for y in [1.2, 1.7, 2.2]:
		cyh(pt, Vector3(cx, y, zc), Vector3(cx, y + 0.06, zc), r, SS_D, 22)
	# square face plate with bolts
	bx(pt, cx - 0.47, cx + 0.47, 2.78, 2.86, 0.55, 4.15, SS)
	for i in 5:
		for s in [-1.0, 1.0]:
			dot(pt, cx + s * 0.44, 2.865, 0.7 + 0.82 * i, STEEL_D)
	cyh(pt, Vector3(cx, 2.86, zc), Vector3(cx, 2.93, zc), r + 0.05, SS_D, 24)
	if open > 0.02:   # the bore: dark, five lit shelves with trays of vials
		cyh(pt, Vector3(cx, 2.93, zc), Vector3(cx, 2.935, zc), r - 0.12, Color8(22, 40, 52), 24)
		var q := M.part(S, 1, 0.1)
		for k in 5:
			var z := zc - 1.05 + 0.5 * k
			var hw := sqrt(maxf(0.1, (r - 0.2) * (r - 0.2) - (z - zc) * (z - zc))) / 4.0
			ln(q, Vector3(cx - hw, 2.945, z), Vector3(cx + hw, 2.945, z), SS.lightened(0.2), Vector3(0, 1, 0))
			var n := int(hw * 2.0 / 0.062)
			for i in n:
				var vx := cx - hw + 0.03 + 0.062 * i
				ln(q, Vector3(vx, 2.95, z + 0.08), Vector3(vx, 2.95, z + 0.24), lc(AQUA) if LSTATE == "power" else (AQUA if i % 3 != 2 else AQUA.lightened(0.4)), Vector3(0, 1, 0))
				dot(q, vx, 2.952, z + 0.33, CWHITE)
	# the door: hinge at the left of the plate
	var th := open * 1.95
	var hx := cx - (r + 0.1) / 4.0
	var at := func(f: float, out_m: float, z: float) -> Vector3:   # f metres from the hinge along the door, out_m metres outward
		return Vector3(hx + (cos(th) * f - sin(th) * out_m) / 4.0, 2.94 + (sin(th) * f + cos(th) * out_m) / 4.0, z)
	var c0 := r + 0.1
	var dr := M.part(S, 1, 0.2)
	cyh(dr, at.call(c0, 0.02, zc), at.call(c0, 0.18, zc), r, SS_D, 24)
	cyh(dr, at.call(c0, 0.18, zc), at.call(c0, 0.34, zc), r - 0.1, SS.lightened(0.12), 28)
	cyh(dr, at.call(c0, 0.34, zc), at.call(c0, 0.48, zc), r - 0.4, SS.lightened(0.17), 26)
	cyh(dr, at.call(c0, 0.48, zc), at.call(c0, 0.56, zc), r - 0.8, SS.lightened(0.24), 20)
	cyh(dr, at.call(c0, 0.56, zc), at.call(c0, 0.72, zc), 0.42, STEEL_D, 14)
	cyh(dr, at.call(c0, 0.72, zc), at.call(c0, 0.76, zc), 0.28, Color8(120, 206, 238) if moving() else Color8(40, 62, 82), 12)
	for i in 10:   # clamps round the rim: swung clear while the door is open
		var t := TAU * (i + 0.5) / 10.0
		if open < 0.02:
			var p := Vector3(cx + cos(t) * (r + 0.02) / 4.0, 2.95, zc + sin(t) * (r + 0.02))
			bx(dr, p.x - 0.025, p.x + 0.025, p.y, p.y + 0.07, p.z - 0.07, p.z + 0.07, STEEL_D)
	for z in [zc - 0.8, zc + 0.8]:
		cyh(dr, Vector3(hx, 2.88, z), at.call(0.55, 0.2, z), 0.1, STEEL_D, 8)
	# machine frame: black receiver on top, blue vacuum pumps, orange valves, pipe rows on the right-hand side
	cyh(pt, Vector3(17.45, 1.35, 4.75), Vector3(19.55, 1.35, 4.75), 0.42, Color8(34, 36, 40), 14)
	for x in [17.9, 18.9]:
		cyh(pt, Vector3(x, 1.35, 4.75), Vector3(x + 0.05, 1.35, 4.75), 0.46, ORANGE, 14)
	for i in 3:
		var y := 1.25 + 0.55 * i
		bx(pt, 19.12, 19.6, y - 0.16, y + 0.12, 0.2, 0.7, Color8(40, 70, 150))
		cyh(pt, Vector3(19.15, y, 1.0), Vector3(19.55, y, 1.0), 0.32, PUMPB, 10)
		cz(pt, 19.4, y, 1.3, 3.9, 0.1, SS, 6)
		valve(pt, 19.4, y, 2.0 + 0.45 * i, ORANGE)
		cyh(pt, Vector3(19.4, y, 3.4 - 0.4 * i), Vector3(18.75, y, 3.4 - 0.4 * i), 0.1, SS, 6)
	hose(pt, [Vector3(19.72, 2.6, 0.5), Vector3(19.72, 1.2, 0.5)], ORANGE, 0.1)
	hose(pt, [Vector3(19.72, 2.6, 1.1), Vector3(19.72, 1.2, 1.1)], PERM, 0.1)
	bx(pt, 17.75, 18.2, 2.3, 2.75, 0.2, 0.55, PUMPB)
	cab(pt, 19.05, 19.45, 2.86, 3.08, 0.2, 2.9, SS, 1)
	screen(pt, 19.1, 19.4, 3.085, 1.95, 2.6)
	bx(pt, 19.2, 19.3, 3.08, 3.11, 1.45, 1.65, RED)
	var lamp := Color8(255, 190, 60) if open > 0.02 and moving() else lc(Color8(100, 220, 110))
	cz(pt, 19.25, 2.97, 2.9, 3.35, 0.13, lamp, 8)


## Trolley of vial trays in front of the freeze dryer.
static func vial_trolley(S: Array, x: float, y: float, liq: Color, full := true, tiers := 3) -> void:
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	for d in [Vector2(-0.3, -0.17), Vector2(0.27, -0.17), Vector2(-0.3, 0.15), Vector2(0.27, 0.15)]:
		bx(pt, x + d.x, x + d.x + 0.03, y + d.y, y + d.y + 0.03, 0.15, 0.45 + 0.62 * tiers, SS_D)
		cz(pt, x + d.x + 0.015, y + d.y + 0.015, 0.0, 0.15, 0.1, HAZ_K, 6)
	for k in tiers:
		vial_tray(pt, x - 0.29, x + 0.29, y - 0.16, y + 0.16, 0.4 + 0.62 * k, liq if k % 2 == 0 else AMB, 6, 3, full)


# ------------------------------------------------------------------ cleanroom machines
## Fluid-bed granulator: a six-metre tower on four legs. by = y of the wheeled product bowl (docked at GRAN.y),
## lvl = powder in the bowl, lock 0..1 raises the bowl against the seal ring, run = powder whirling in the sight glass.
static func granulator(S: Array, by: float, lvl: float, lock: float, run: bool) -> void:
	var x := GRAN.x
	var y := GRAN.y
	if BSTAGE < 2:
		return
	var pt := M.part(S, 1)
	bx(pt, x - 0.48, x + 0.48, y - 0.45, y + 0.42, 0.0, 0.07, SS_D)
	if BSTAGE < 3:
		return
	for d in [Vector2(-0.4, -0.34), Vector2(0.4, -0.34), Vector2(-0.4, 0.34), Vector2(0.4, 0.34)]:
		cz(pt, x + d.x, y + d.y, 0.07, 3.1, 0.13, SS_D, 8)
	cz(pt, x, y, 1.62, 1.8, 1.12, SS_D, 18)
	cz(pt, x, y, 1.8, 2.9, 1.02, SS, 20, 1.5)
	cz(pt, x, y, 2.9, 4.4, 1.5, SS.lightened(0.05), 18)
	for z in [2.85, 3.6, 4.36]:
		ringz(pt, x, y, z, 1.57, SS_D)
	cz(pt, x, y, 4.5, 4.85, 1.5, SS, 20, 1.15)
	cz(pt, x, y, 4.85, 5.9, 1.15, SS.lightened(0.05), 18)
	ringz(pt, x, y, 5.3, 1.21, SS_D)
	cz(pt, x, y, 5.9, 6.15, 1.15, SS_D, 18, 0.6)
	cz(pt, x, y, 6.15, 6.5, 0.4, CWHITE, 10)
	for i in 6:   # filter shaker caps
		var t := TAU * i / 6.0
		var sh := 0.08 * maxf(0.0, sin(TAU * (mq() * 16.0 + i / 6.0))) if run else 0.0
		cz(pt, x + cos(t) * 0.2, y + sin(t) * 0.2, 5.98, 6.2 + sh, 0.13, PUMPB, 6)
	cyh(pt, Vector3(x - 0.28, y, 2.3), Vector3(x - 0.95, y, 2.3), 0.3, SS, 12)          # hot-air inlet and heater
	cab(pt, x - 1.12, x - 0.72, y - 0.28, y + 0.24, 0.0, 2.75, CWHITE, 1)
	for i in 5:
		ln(pt, Vector3(x - 1.06, y + 0.243, 1.7 + 0.16 * i), Vector3(x - 0.78, y + 0.243, 1.7 + 0.16 * i), STEEL_D, Vector3(0, 1, 0))
	gauge(pt, x - 0.1, y + 0.38, 4.0, 0.22)
	hose(pt, [Vector3(x + 0.2, y + 0.3, 2.6), Vector3(x + 0.42, y + 0.42, 2.9), Vector3(x + 0.5, y + 0.2, 4.2), Vector3(x + 0.33, y, 4.9)])
	# tall sight glass toward the camera
	var q := M.part(S, 1, 0.5)
	var fx := x + 0.27
	var fy := y + 0.27
	bx(q, fx - 0.09, fx + 0.09, fy - 0.09, fy + 0.09, 3.0, 4.25, STEEL_D)
	bx(q, fx - 0.06, fx + 0.105, fy - 0.06, fy + 0.105, 3.1, 4.15, Color8(34, 52, 62))
	if run:
		for i in 18:
			var u := fposmod(WPH * 24.0 + i * 0.137, 1.0)
			var s2 := 0.15 * fposmod(i * 0.618, 1.0)
			var v := 3.15 + 0.95 * sin(PI * u * 0.5)
			dot(q, fx + 0.108, fy + 0.1 - s2, v, POWDER)
			dot(q, fx + 0.1 - s2, fy + 0.108, 7.25 - v, POWDER)
	# control column
	cab(pt, x + 0.62, x + 0.92, y - 0.32, y - 0.05, 0.0, 2.35, SS, 1)
	screen(pt, x + 0.65, x + 0.89, y - 0.045, 1.4, 2.05)
	cz(pt, x + 0.77, y - 0.18, 2.35, 2.75, 0.12, lc(Color8(100, 220, 110)) if not run else Color8(90, 200, 250), 8)
	# the product bowl on its trolley
	var up := 0.22 * lock
	var bp := M.part(S, 1)
	for d in [Vector2(-0.22, -0.2), Vector2(0.22, -0.2), Vector2(-0.22, 0.2), Vector2(0.22, 0.2)]:
		cz(bp, x + d.x, by + d.y, 0.0, 0.18, 0.12, HAZ_K, 8)
		rod(bp, Vector3(x + d.x, by + d.y, 0.18), Vector3(x + d.x * 0.7, by + d.y * 0.7, 0.62 + up), 0.06, SS_D)
	cz(bp, x, by, 0.5 + up, 1.3 + up, 0.6, SS, 20, 1.02)
	cz(bp, x, by, 1.3 + up, 1.38 + up, 1.09, SS_D, 18)
	cz(bp, x, by, 1.38 + up, 1.385 + up, 0.94, Color8(88, 98, 104), 18)
	for i in 7:
		for j in 7:
			var dx := 0.058 * (i - 3)
			var dy := 0.058 * (j - 3)
			if dx * dx + dy * dy < 0.042:
				dot(bp, x + dx, by + dy, 1.40 + up, SS.lightened(0.2))
	if lvl > 0.03:
		cz(bp, x, by, 1.386 + up, 1.40 + 0.34 * lvl + up, 0.55 + 0.38 * lvl, POWDER, 16, 0.2)
	for s in [-0.24, 0.24]:
		rod(bp, Vector3(x + s, by + 0.22, 0.8), Vector3(x + s, by + 0.36, 1.1), 0.05, HIVIS)
	rod(bp, Vector3(x - 0.24, by + 0.36, 1.1), Vector3(x + 0.24, by + 0.36, 1.1), 0.07, HIVIS)
	for s in [-1.0, 1.0]:   # yellow clamp levers on the seal ring: up = open, down = locked
		rod(pt, Vector3(x + s * 0.27, y + 0.12, 1.7), Vector3(x + s * 0.34, y + 0.2, 1.7 + 0.45 * (1.0 - 2.0 * lock)), 0.08, HIVIS)


## Rotary tablet press after the two Fette photos: white drum base, turning die table with punches between four columns,
## white head with the pressure roller, two steel hoppers fed by curved pipes from above, chute to an open tub.
static func press(S: Array, tub_lvl: float) -> void:
	var x := PRESS.x
	var y := PRESS.y
	if BSTAGE < 2:
		return
	var pt := M.part(S, 1)
	cz(pt, x, y, 0.0, 0.12, 1.5, STEEL_D, 22)
	if BSTAGE < 3:
		return
	cz(pt, x, y, 0.12, 1.25, 1.36, CWHITE, 22)
	for z in [0.34, 1.06]:
		ringz(pt, x, y, z, 1.38, Color8(172, 180, 176))
	bx(pt, x + 0.18, x + 0.27, y + 0.24, y + 0.3, 0.45, 0.95, Color8(170, 180, 178))
	cyh(pt, Vector3(x + 0.02, y + 0.33, 0.72), Vector3(x + 0.02, y + 0.365, 0.72), 0.2, PUMPB, 12)
	bx(pt, x - 0.2, x - 0.12, y + 0.29, y + 0.34, 0.6, 0.82, HIVIS)
	bx(pt, x - 0.18, x - 0.14, y + 0.34, y + 0.355, 0.66, 0.76, RED)
	cz(pt, x, y, 1.25, 1.42, 1.44, SS_D, 24)
	var a := TAU * mq() * 8.0
	cz(pt, x, y, 1.42, 1.62, 1.12, SS, 24)
	for j in 14:   # die table: bores and punches turn; the punches drop as they pass under the roller at the front
		var t := a + j * TAU / 14.0
		var near := maxf(0.0, cos(t - PI * 0.25))
		var down := 0.34 * smoothstep(0.55, 1.0, near)
		var px := x + cos(t) * 0.235
		var py := y + sin(t) * 0.235
		cz(pt, px, py, 1.74 - down * 0.3, 2.28 - down, 0.085, SS.lightened(0.2), 6)
		cz(pt, px, py, 2.28 - down, 2.44 - down, 0.12, STEEL_D, 6)
		dot(pt, x + cos(t + 0.2) * 0.262, y + sin(t + 0.2) * 0.262, 1.635, PILL_R if j % 2 == 0 else CWHITE)
	cz(pt, x, y, 1.62, 2.95, 0.5, Color8(52, 62, 74), 14)
	for d in [Vector2(-0.31, -0.22), Vector2(0.31, -0.22), Vector2(-0.31, 0.24)]:
		cz(pt, x + d.x, y + d.y, 1.42, 2.95, 0.12, CWHITE, 8)
	bx(pt, x - 0.33, x + 0.33, y - 0.25, y + 0.27, 2.95, 3.75, CWHITE)                       # head
	bx(pt, x - 0.35, x + 0.35, y - 0.27, y + 0.29, 3.75, 3.85, PUMPB)
	bx(pt, x - 0.12, x + 0.12, y - 0.12, y + 0.12, 3.85, 4.25, CWHITE)
	cyh(pt, Vector3(x + 0.12, y + 0.27, 3.02), Vector3(x + 0.12, y + 0.34, 3.02), 0.27, SS, 14)  # pressure roller, turning
	ln(pt, Vector3(x + 0.12 - cos(a * 2.0) * 0.06, y + 0.343, 3.02 - sin(a * 2.0) * 0.24), Vector3(x + 0.12 + cos(a * 2.0) * 0.06, y + 0.343, 3.02 + sin(a * 2.0) * 0.24), HAZ_K, Vector3(0, 1, 0))
	screen(pt, x - 0.28, x - 0.06, y + 0.273, 3.1, 3.6)
	cross(pt, Vector3(x + 0.333, y + 0.02, 3.36), "x", 0.32)
	# hoppers and the curved feed pipes
	var gr := M.part(S, 1)
	for s in [-1.0, 1.0]:
		var hx: float = x + s * (0.5 if s < 0.0 else 0.47)
		var hy: float = y + (0.2 if s < 0.0 else 0.0)   # the operator's hopper stands forward, over the step
		cz(gr, hx, hy, 1.72, 2.15, 0.15, SS_D, 12, 0.56)
		cz(gr, hx, hy, 2.15, 2.62, 0.56, SS, 18)
		ringz(gr, hx, hy, 2.6, 0.62, SS_D)
		cz(gr, hx, hy, 2.74, 2.745, 0.5, POWDER if LSTATE != "input" else STEEL_D, 14)
		cyh(gr, Vector3(hx, hy, 1.78), Vector3(x + s * 0.27, y + 0.02, 1.66), 0.12, SS, 8)
		var by := y - 0.06
		var pp := [Vector3(x, by, 5.7), Vector3(x + s * 0.16, by, 5.62), Vector3(x + s * 0.31, lerpf(by, hy, 0.4), 5.3), Vector3(x + s * 0.42, lerpf(by, hy, 0.8), 4.75), Vector3(hx, hy, 4.0), Vector3(hx, hy, 2.9)]
		for i in pp.size() - 1:
			cyh(gr, pp[i], pp[i + 1], 0.2, SS.lightened(0.1), 10)
		for i in [1, 3, 4]:
			cz(gr, pp[i].x, pp[i].y, pp[i].z - 0.08, pp[i].z + 0.08, 0.25, SS_D, 10)
	if BSTAGE >= 4:   # vacuum line from the granulator to the Y piece, carried over the partition
		pipe(S, [Vector3(GRAN.x + 0.4, GRAN.y - 0.2, 1.9), Vector3(GRAN.x + 1.2, GRAN.y - 0.2, 1.9), Vector3(GRAN.x + 1.2, y - 0.06, 5.75), Vector3(x, y - 0.06, 5.75)], SS, 0.16, LSTATE != "input", 6)
	# chute with falling tablets, tub on a white stand, a full tub below
	var q := M.part(S, 1, 0.3)
	beam(q, Vector3(x + 0.34, y + 0.12, 1.6), Vector3(x + 0.54, y + 0.5, 1.45), 0.34, 0.1, SS)
	if moving():
		for i in 9:
			var u := fposmod(WPH * 32.0 + i / 9.0, 1.0)
			var v := 0.05 * ((i % 3) - 1)
			dot(q, x + 0.35 + 0.2 * u + v, y + 0.13 + 0.38 * u - v, 1.74 - 0.18 * u, [PILL_R, CWHITE, PILL_Y][i % 3])
			dot(q, x + 0.56 + v, y + 0.56 - v, 1.52 - 0.3 * u, [PILL_R, CWHITE, PILL_Y][i % 3])
	var tx := x + 0.58
	var ty := y + 0.68
	for d in [Vector2(-0.18, -0.14), Vector2(0.16, -0.14), Vector2(-0.18, 0.12), Vector2(0.16, 0.12)]:
		bx(q, tx + d.x, tx + d.x + 0.03, ty + d.y, ty + d.y + 0.03, 0.0, 0.72, CWHITE)
	bx(q, tx - 0.22, tx + 0.22, ty - 0.18, ty + 0.18, 0.72, 0.8, CWHITE)
	tub(S, tx, ty, 0.8, tub_lvl)
	tub(S, tx + 0.02, ty + 0.02, 0.04, 0.9, PUMPB)


## Operator's platform at the left hopper: grated deck 1 m up, four real treads, a hand rail.
static func press_steps(S: Array) -> void:
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	var x0 := PRESS.x - 0.96
	var x1 := x0 + 0.36
	var y0 := PRESS.y - 0.08
	bx(pt, x0, x1, y0, y0 + 0.34, 0.9, 1.0, SS)
	for i in 4:
		ln(pt, Vector3(x0 + 0.05 + 0.09 * i, y0 + 0.02, 1.005), Vector3(x0 + 0.05 + 0.09 * i, y0 + 0.32, 1.005), STEEL_D, Vector3(0, 0, 1))
	for d in [Vector2(x0, y0), Vector2(x1 - 0.03, y0), Vector2(x0, y0 + 0.31), Vector2(x1 - 0.03, y0 + 0.31)]:
		bx(pt, d.x, d.x + 0.03, d.y, d.y + 0.03, 0.0, 0.9, SS_D)
	for i in 4:
		var z := 0.8 - 0.2 * i
		var y := y0 + 0.34 + 0.1 * i
		bx(pt, x0 + 0.02, x1 - 0.02, y, y + 0.1, z - 0.06, z, SS)
		ln(pt, Vector3(x0 + 0.02, y + 0.1, z), Vector3(x1 - 0.02, y + 0.1, z), HIVIS)
	for x in [x0, x1 - 0.02]:
		beam(pt, Vector3(x + 0.01, y0 + 0.32, 0.85), Vector3(x + 0.01, y0 + 0.76, 0.02), 0.06, 0.12, SS_D)
	for e in [[Vector3(x0, y0, 1.0), Vector3(x0, y0, 2.0)], [Vector3(x0, y0, 2.0), Vector3(x0, y0 + 0.34, 2.0)], [Vector3(x0, y0 + 0.34, 1.0), Vector3(x0, y0 + 0.34, 2.0)], [Vector3(x0, y0 + 0.34, 2.0), Vector3(x0, y0 + 0.74, 1.1)], [Vector3(x0, y0 + 0.74, 0.1), Vector3(x0, y0 + 0.74, 1.1)]]:
		rod(pt, e[0], e[1], 0.05, HIVIS)


## Blister line, balcony type: a tall back housing carries the stations over a waist-high steel body with doors; the web
## runs left to right in front of it. PVC reel - rollers - heating and forming - capsule feeder - foil reel - sealing
## press - punch - cartoner, white cartons out.
static func blister_line(S: Array, adv := 0.0, at_end := true) -> void:
	var x0 := BLIS.x
	var y0 := BLIS.y
	var yb := y0 + 0.16           # front of the back housing
	var yf := y0 + 0.86           # front of the body
	if BSTAGE < 2:
		return
	plinth(S, x0, x0 + 5.15, y0 - 0.02, yf + 0.04, 0.1, Color8(150, 156, 154))
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	var zt := 1.12
	var on := LSTATE != "input"
	cab(pt, x0 + 0.55, x0 + 3.5, y0, yf, 0.1, zt, SS, 7)
	bx(pt, x0 + 0.55, x0 + 3.5, y0, yb, zt, 3.0, CWHITE)
	bx(pt, x0 + 0.52, x0 + 3.53, y0 - 0.02, yb + 0.02, 3.0, 3.12, SS_D)
	for i in 6:
		ln(pt, Vector3(x0 + 1.03 + 0.49 * i, yb + 0.002, zt), Vector3(x0 + 1.03 + 0.49 * i, yb + 0.002, 3.0), Color8(176, 184, 180), Vector3(0, 1, 0))
	ln(pt, Vector3(x0 + 0.55, yb + 0.003, 2.86), Vector3(x0 + 3.5, yb + 0.003, 2.86), GREENX, Vector3(0, 1, 0))
	ln(pt, Vector3(x0 + 0.55, yb + 0.003, 2.77), Vector3(x0 + 3.5, yb + 0.003, 2.77), GREENX, Vector3(0, 1, 0))
	bx(pt, x0 + 0.57, x0 + 3.5, yb + 0.1, yf - 0.06, zt, zt + 0.03, STEEL_D)
	var wy0 := yb + 0.16
	var wy1 := yf - 0.12
	# the web: pitch 0.32 tile, 24 steps a loop; clear pockets, then capsules, then foil on top
	var pitch := 0.32
	var u := fposmod(mq() * 24.0, 1.0)
	u = smoothstep(0.0, 0.7, u) * pitch
	var fx := x0 + 1.4          # feeder: from here on the pockets are full
	var sx := x0 + 2.5          # sealing press: from here on under foil
	var x := x0 + 0.62 + u
	while x < x0 + 3.46:
		var xb := x + pitch - 0.04
		var col := Color8(96, 142, 166) if x < sx else FOIL
		pg(pt, [Vector3(x, wy0, zt + 0.05), Vector3(xb, wy0, zt + 0.05), Vector3(xb, wy1, zt + 0.05), Vector3(x, wy1, zt + 0.05)], col)
		if x > x0 + 1.05:
			for j in 4:
				var c := Vector3((x + xb) * 0.5, lerpf(wy0, wy1, (j + 0.5) / 4.0), zt + 0.06)
				if x > fx and on:
					capsule(pt, c, 0.46, 0.16)
				else:
					pg(pt, [c + Vector3(-0.1, -0.03, 0), c + Vector3(0.1, -0.03, 0), c + Vector3(0.1, 0.03, 0), c + Vector3(-0.1, 0.03, 0)], Color8(190, 226, 240))
		x += pitch
	# PVC reel on its arm, the film over three rollers down to the body
	var a := TAU * mq() * 6.0
	bx(pt, x0 + 0.1, x0 + 0.55, y0 + 0.1, yf - 0.1, 0.1, 0.75, SS)
	bx(pt, x0 + 0.24, x0 + 0.32, y0 + 0.08, y0 + 0.16, 0.75, 2.2, SS_D)
	cyh(pt, Vector3(x0 + 0.28, y0 + 0.2, 1.75), Vector3(x0 + 0.28, yf - 0.14, 1.75), 0.86, Color8(150, 206, 232), 22)
	cyh(pt, Vector3(x0 + 0.28, yf - 0.14, 1.75), Vector3(x0 + 0.28, yf - 0.1, 1.75), 0.3, STEEL_D, 12)
	for k in 3:
		var t := a + k * TAU / 3.0
		ln(pt, Vector3(x0 + 0.28, yf - 0.095, 1.75), Vector3(x0 + 0.28 + cos(t) * 0.18, yf - 0.095, 1.75 + sin(t) * 0.74), Color8(70, 120, 150), Vector3(0, 1, 0))
	var ro := [Vector3(x0 + 0.44, 0, 2.55), Vector3(x0 + 0.66, 0, 2.3), Vector3(x0 + 0.62, 0, 1.45), Vector3(x0 + 0.78, 0, zt + 0.12)]
	for i in 4:
		cyh(pt, Vector3(ro[i].x, wy0 - 0.03, ro[i].z), Vector3(ro[i].x, wy1 + 0.04, ro[i].z), 0.12, SS.lightened(0.15), 10)
		if i < 3:
			var p: Vector3 = ro[i]
			var q: Vector3 = ro[i + 1]
			pg(pt, [Vector3(p.x, wy0, p.z + 0.1), Vector3(q.x, wy0, q.z + 0.1), Vector3(q.x, wy1, q.z + 0.1), Vector3(p.x, wy1, p.z + 0.1)], Color(0.62, 0.86, 0.95, 0.6), Vector3.ZERO)
	# heating and forming: two plates close on the web
	var k1 := 0.2 * (1.0 - absf(sin(PI * mq() * 24.0)))
	bx(pt, x0 + 0.95, x0 + 1.25, yb, wy1 + 0.02, 1.42 + k1, 1.62 + k1, Color8(196, 92, 44))
	for d in [1.02, 1.18]:
		rod(pt, Vector3(x0 + d, wy0 + 0.02, 1.62), Vector3(x0 + d, wy0 + 0.02, 2.3), 0.09, SS)
	bx(pt, x0 + 0.93, x0 + 1.27, yb, wy0 + 0.12, 2.25, 2.6, SS)
	# capsule feeder: a big open hopper of capsules, a sloping channel tray
	var hp := M.part(S, 1, 0.1)
	var hx := x0 + 1.55
	var hy := wy0 + 0.1
	cz(hp, hx, hy, 1.45, 1.8, 0.24, SS_D, 14, 0.3)
	cz(hp, hx, hy, 1.8, 2.55, 0.3, SS, 16, 0.95)
	cz(hp, hx, hy, 2.55, 2.8, 0.95, SS, 18)
	ringz(hp, hx, hy, 2.76, 1.0, SS_D)
	if on:
		cz(hp, hx, hy, 2.88, 2.96, 0.86, PILL_R.darkened(0.1), 14, 0.5)
		for i in 46:
			var t2 := i * 2.39996
			var rr := sqrt((i + 0.5) / 46.0) * 0.86
			dot(hp, hx + cos(t2) * rr / 4.0, hy + sin(t2) * rr / 4.0, 3.02 + 0.12 * (1.0 - rr), [PILL_R, PILL_Y, PILL_Y, PILL_R, CWHITE][i % 5])
	bx(hp, hx - 0.09, hx + 0.09, wy0 - 0.02, wy1 + 0.02, 1.22, 1.45, CWHITE)
	# foil reel above the press, the foil running down into it
	var fxr := x0 + 2.4
	cyh(pt, Vector3(fxr, y0 + 0.2, 2.62), Vector3(fxr, wy0 + 0.2, 2.62), 0.62, FOIL, 18)
	cyh(pt, Vector3(fxr, wy0 + 0.2, 2.62), Vector3(fxr, wy0 + 0.24, 2.62), 0.2, STEEL_D, 10)
	for k in 3:
		var t := a * 1.5 + k * TAU / 3.0
		ln(pt, Vector3(fxr, wy0 + 0.242, 2.62), Vector3(fxr + cos(t) * 0.13, wy0 + 0.242, 2.62 + sin(t) * 0.52), STEEL_D, Vector3(0, 1, 0))
	pg(pt, [Vector3(fxr + 0.13, wy0 - 0.1, 2.4), Vector3(fxr + 0.13, wy0 + 0.2, 2.4), Vector3(fxr + 0.16, wy1, 1.3), Vector3(fxr + 0.16, wy0, 1.3)], FOIL.lightened(0.3), Vector3.ZERO)
	# sealing press, four guide columns
	var k2 := 0.24 * (1.0 - absf(sin(PI * mq() * 24.0)))
	for d in [2.6, 2.86]:
		for yy in [wy0 + 0.0, wy1 + 0.02]:
			rod(pt, Vector3(x0 + d, yy, zt), Vector3(x0 + d, yy, 2.35), 0.07, SS.lightened(0.2))
	bx(pt, x0 + 2.57, x0 + 2.89, wy0 - 0.02, wy1 + 0.02, 1.3 + k2, 1.52 + k2, PUMPB)
	bx(pt, x0 + 2.56, x0 + 2.9, wy0 - 0.04, wy0 + 0.14, 2.3, 2.55, SS_D)
	cz(pt, x0 + 2.73, hy, 1.52 + k2, 2.3, 0.2, SS, 10)
	# front guards: three framed glass doors
	var gd := M.part(S, 1)
	for i in 3:
		var ga := x0 + 0.88 + 0.72 * i
		pane(gd, Vector2(ga, yf), Vector2(ga + 0.66, yf), zt + 0.05, 2.2, Color(0.7, 0.9, 0.97, 0.10))
		for e in [[ga, zt + 0.05, ga, 2.2], [ga + 0.66, zt + 0.05, ga + 0.66, 2.2], [ga, 2.2, ga + 0.66, 2.2]]:
			ln(gd, Vector3(e[0], yf, e[1]), Vector3(e[2], yf, e[3]), SS.lightened(0.2))
	# operator panel on an arm
	bx(gd, x0 + 3.68, x0 + 3.74, yf - 0.02, yf + 0.04, 0.1, 1.5, SS_D)
	bx(gd, x0 + 3.54, x0 + 3.88, yf, yf + 0.05, 1.5, 2.15, Color8(60, 66, 72))
	screen(gd, x0 + 3.57, x0 + 3.85, yf + 0.053, 1.56, 2.09)
	# punch and the cartoner: a tall white housing with a window, the magazine of flat cartons, cartons on the out belt
	var ca := x0 + 3.5
	cab(pt, ca, ca + 1.1, y0, yf - 0.04, 0.1, 1.05, CWHITE, 3)
	bx(pt, ca, ca + 1.1, y0, yb + 0.12, 1.05, 2.55, CWHITE)
	bx(pt, ca, ca + 0.16, yb + 0.12, yf - 0.04, 1.05, 2.55, CWHITE)
	bx(pt, ca, ca + 1.1, y0, yf - 0.04, 2.55, 2.75, SS)
	bx(pt, ca + 1.04, ca + 1.1, yb + 0.12, yf - 0.04, 1.9, 2.55, CWHITE)
	pane(gd, Vector2(ca + 0.16, yf - 0.04), Vector2(ca + 1.1, yf - 0.04), 1.05, 2.55, Color(0.7, 0.9, 0.97, 0.14))
	cross(pt, Vector3(ca + 0.55, yb + 0.125, 2.0), "y", 0.62)
	for i in range(-1, 4):   # the belt moves up one place each time the packer lifts the last carton
		var bxx := ca + 0.14 + 0.36 * i + 0.36 * adv
		if not on or bxx < ca + 0.1 or (i == 3 and (adv > 0.0 or not at_end)):
			continue
		carton(pt, bxx, yb + 0.34, 1.08, 0.24, 0.28, 0.6)
	bx(pt, ca + 1.1, ca + 1.62, yb + 0.16, yf - 0.1, 0.85, 1.06, STEEL_D)
	for i in 5:
		ln(pt, Vector3(ca + 1.15 + 0.1 * i, yb + 0.17, 1.065), Vector3(ca + 1.15 + 0.1 * i, yf - 0.11, 1.065), SS, Vector3(0, 0, 1))
	for d in [1.2, 1.52]:
		bx(pt, ca + d, ca + d + 0.05, yf - 0.18, yf - 0.13, 0.0, 0.85, STEEL_D)


## Vial line: washer with a turning rack, hot-air tunnel, filling machine under a glass isolator with glove ports,
## stoppering star wheel, crimper and a round table that collects the filled vials.
static func vial_line(S: Array) -> void:
	var x0 := VIAL.x
	var y0 := VIAL.y
	var yf := y0 + 0.82
	if BSTAGE < 2:
		return
	plinth(S, x0 - 0.05, x0 + 5.6, y0 - 0.05, yf + 0.06, 0.1, Color8(150, 156, 154))
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	var on := LSTATE != "input"
	var vy := y0 + 0.5
	# washer: cabinet with a round window, empty vials going in on trays at the left
	cab(pt, x0, x0 + 0.95, y0, yf, 0.1, 2.2, SS, 2)
	bx(pt, x0 - 0.02, x0 + 0.97, y0 - 0.02, yf + 0.02, 2.2, 2.32, SS_D)
	cyh(pt, Vector3(x0 + 0.47, yf, 1.45), Vector3(x0 + 0.47, yf + 0.03, 1.45), 0.52, STEEL_D, 18)
	cyh(pt, Vector3(x0 + 0.47, yf + 0.03, 1.45), Vector3(x0 + 0.47, yf + 0.04, 1.45), 0.42, Color8(90, 176, 214) if moving() else Color8(50, 74, 88), 18)
	for k in 6:
		var t := TAU * (mq() * 8.0 + k / 6.0)
		ln(pt, Vector3(x0 + 0.47, yf + 0.043, 1.45), Vector3(x0 + 0.47 + cos(t) * 0.09, yf + 0.043, 1.45 + sin(t) * 0.36), Color8(226, 244, 250), Vector3(0, 1, 0))
	cz(pt, x0 + 0.25, y0 + 0.25, 2.32, 3.1, 0.2, SS, 8)
	hose(pt, [Vector3(x0 + 0.7, y0 + 0.3, 2.3), Vector3(x0 + 0.7, y0 + 0.2, 2.9), Vector3(x0 + 0.95, y0 + 0.2, 2.9), Vector3(x0 + 1.05, y0 + 0.3, 2.2)], PERM, 0.1)
	# depyrogenation tunnel: long insulated box, red-hot window strip, two exhaust stacks
	var tx := x0 + 0.95
	cab(pt, tx, tx + 1.45, y0 + 0.08, yf - 0.04, 0.1, 0.95, SS, 4)
	bx(pt, tx, tx + 1.45, y0 + 0.08, yf - 0.04, 0.95, 2.0, CWHITE)
	pg(pt, [Vector3(tx + 0.12, yf - 0.037, 1.15), Vector3(tx + 1.33, yf - 0.037, 1.15), Vector3(tx + 1.33, yf - 0.037, 1.65), Vector3(tx + 0.12, yf - 0.037, 1.65)], Color8(255, 150, 60) if moving() else Color8(96, 60, 46), Vector3(0, 1, 0))
	var uv := fposmod(mq() * 24.0, 1.0) * 0.11
	for i in 11:
		var vx := tx + 0.13 + 0.11 * i + uv
		if vx < tx + 1.32:
			ln(pt, Vector3(vx, yf - 0.034, 1.18), Vector3(vx, yf - 0.034, 1.45), Color8(255, 236, 190), Vector3(0, 1, 0))
	for d in [0.35, 1.1]:
		cz(pt, tx + d, y0 + 0.4, 2.0, 2.9, 0.24, SS, 10)
		cz(pt, tx + d, y0 + 0.4, 2.9, 3.0, 0.34, SS_D, 10)
	# filler: white base with doors, belt of vials, glass isolator, filter hood on top
	var fx := tx + 1.45
	var fe := fx + 1.75
	cab(pt, fx, fe, y0, yf, 0.1, 1.0, CWHITE, 5)
	bx(pt, fx, fe, y0, y0 + 0.08, 1.0, 2.75, SS)
	bx(pt, fx, fe + 0.6, vy - 0.12, vy + 0.12, 1.0, 1.06, STEEL_D)
	var yh := y0 + 0.3
	bx(pt, fx - 0.02, fe + 0.02, y0 - 0.02, yh, 2.75, 3.3, CWHITE)
	for i in 11:
		ln(pt, Vector3(fx + 0.1 + 0.15 * i, yh + 0.002, 2.85), Vector3(fx + 0.1 + 0.15 * i, yh + 0.002, 3.05), STEEL_D, Vector3(0, 1, 0))
	ln(pt, Vector3(fx, yh + 0.004, 3.18), Vector3(fe, yh + 0.004, 3.18), GREENX, Vector3(0, 1, 0))
	for x in [fx, fx + 0.87, fe]:   # glass roof on thin bars
		beam(pt, Vector3(x, yh, 2.75), Vector3(x, yf, 2.75), 0.1, 0.1, SS_D)
	beam(pt, Vector3(fx, yf - 0.02, 2.75), Vector3(fe, yf - 0.02, 2.75), 0.1, 0.1, SS_D)
	pg(pt, [Vector3(fx, yh, 2.8), Vector3(fe, yh, 2.8), Vector3(fe, yf, 2.8), Vector3(fx, yf, 2.8)], Color(0.7, 0.92, 0.98, 0.16), Vector3.ZERO)
	cz(pt, fx + 0.9, y0 + 0.14, 3.3, 3.95, 0.4, SS, 12)
	for x in [fx, fe - 0.04]:
		bx(pt, x, x + 0.04, yf - 0.04, yf, 1.0, 2.75, SS_D)
	var step := smoothstep(0.0, 0.55, fposmod(mq() * 24.0, 1.0))
	var x := fx + 0.08 + 0.19 * step
	var fillx := fx + 0.55
	while x < fe + 0.5:
		var f := clampf((x - fillx) / 0.6, 0.0, 1.0)
		vial(pt, x, vy, 1.06, AMB, x > fe - 0.25, f if on else 0.0)
		x += 0.19
	var dip := 0.42 * maxf(0.0, sin(PI * clampf((fposmod(mq() * 24.0, 1.0) - 0.55) / 0.45, 0.0, 1.0)))
	bx(pt, fx + 0.52, fx + 1.24, vy - 0.08, vy + 0.05, 2.35 - dip, 2.55 - dip, PUMPB)
	for i in 4:
		rod(pt, Vector3(fx + 0.6 + 0.19 * i, vy, 2.35 - dip), Vector3(fx + 0.6 + 0.19 * i, vy, 1.95 - dip), 0.05, SS.lightened(0.3))
		hose(pt, [Vector3(fx + 0.6 + 0.19 * i, vy - 0.02, 2.5 - dip), Vector3(fx + 0.6 + 0.19 * i, y0 + 0.12, 2.65)], AMB, 0.05)
	var gd := M.part(S, 1)
	pane(gd, Vector2(fx, yf), Vector2(fx + 0.87, yf), 1.0, 2.75, Color(0.72, 0.92, 0.98, 0.15))
	pane(gd, Vector2(fx + 0.87, yf), Vector2(fe, yf), 1.0, 2.75, Color(0.72, 0.92, 0.98, 0.15))
	pane(gd, Vector2(fe, y0), Vector2(fe, yf), 1.0, 2.75, Color(0.72, 0.92, 0.98, 0.15), false)
	bx(gd, fx + 0.85, fx + 0.89, yf - 0.02, yf + 0.01, 1.0, 2.75, SS_D)
	for i in 4:   # glove ports with blue gloves
		var gx := fx + 0.22 + 0.42 * i + (0.06 if i > 1 else 0.0)
		cyh(gd, Vector3(gx, yf, 1.45), Vector3(gx, yf + 0.03, 1.45), 0.2, CWHITE, 12)
		cyh(gd, Vector3(gx, yf + 0.03, 1.45), Vector3(gx, yf + 0.035, 1.45), 0.13, Color8(60, 120, 210), 10)
	# product vessel that feeds the needles
	cz(pt, fx + 0.1, y0 - 0.28, 0.5, 0.75, 0.3, SS_D, 12, 0.62)
	cz(pt, fx + 0.1, y0 - 0.28, 0.75, 2.1, 0.62, SS, 14)
	cz(pt, fx + 0.1, y0 - 0.28, 2.1, 2.35, 0.62, SS, 14, 0.3)
	hose(pt, [Vector3(fx + 0.1, y0 - 0.28, 2.3), Vector3(fx + 0.2, y0 - 0.2, 3.0), Vector3(fx + 0.5, y0 + 0.05, 2.7)], AMB, 0.07)
	# stoppering star wheel and crimper
	var sx := fe + 0.32
	cz(pt, sx, vy + 0.02, 0.1, 1.0, 1.0, SS, 18)
	cz(pt, sx, vy + 0.02, 1.0, 1.08, 1.05, SS_D, 18)
	var sa := TAU * mq() * 4.0
	for i in 6:
		var t := sa + TAU * i / 6.0
		vial(pt, sx + cos(t) * 0.18, vy + 0.02 + sin(t) * 0.18, 1.08, AMB, true, 1.0 if on else 0.0)
	cz(pt, sx, vy + 0.02, 1.08, 2.2, 0.26, PUMPB, 12)
	cz(pt, sx, vy + 0.02, 2.2, 2.45, 0.62, SS, 14)
	for i in 6:
		var t := sa + TAU * i / 6.0
		var d2 := 0.18 * maxf(0.0, cos(t - 0.6))
		rod(pt, Vector3(sx + cos(t) * 0.13, vy + 0.02 + sin(t) * 0.13, 2.2), Vector3(sx + cos(t) * 0.17, vy + 0.02 + sin(t) * 0.17, 1.9 - d2), 0.07, SS_D)
	# accumulation table: vials ride round it
	var ax := sx + 0.62
	cz(pt, ax, vy + 0.05, 0.1, 0.95, 0.35, SS_D, 12)
	cz(pt, ax, vy + 0.05, 0.95, 1.05, 1.3, SS, 22)
	cz(pt, ax, vy + 0.05, 1.05, 1.1, 1.36, SS_D, 22)
	cz(pt, ax, vy + 0.05, 1.1, 1.105, 1.24, SS.lightened(0.15), 22)
	if on:
		for ring in [[0.255, 11], [0.165, 7], [0.075, 3]]:
			for i in int(ring[1]):
				var t := TAU * (mq() * 2.0 + float(i) / float(ring[1]))
				vial(pt, ax + cos(t) * ring[0], vy + 0.05 + sin(t) * ring[0], 1.1, AMB)
