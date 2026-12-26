extends "res://tools/art/g13_geo_kit.gd"
## G13 XG-03-R - cave life: the pale cave salamander (after the olm, Proteus anguinus) in the pool of a wet cavern, and the horseshoe
## bat (after Rhinolophus ferrumequinum) where a cavern has an open mouth. Drawn from photographs (docs/g13/discoveries/CAVE_LIFE.md).
## One drawing function per animal takes the scale in pixels per metre, so the game picture and the card show the same animal.
const FLESH := Color8(238, 206, 190)
const FLESH_D := Color8(206, 156, 144)
const GILL := Color8(206, 62, 60)
const FUR := Color8(150, 116, 86)
const WING := Color8(84, 66, 58)
const LIME2 := [Color8(214, 184, 140), Color8(196, 164, 120), Color8(228, 208, 170), Color8(182, 146, 104)]
const POOL := [Vector2(3.4, 3.0), Vector2(5.0, 2.5), Vector2(6.9, 2.6), Vector2(8.2, 3.2), Vector2(8.4, 4.3), Vector2(7.4, 5.2), Vector2(5.9, 5.4), Vector2(4.5, 5.0), Vector2(3.5, 4.2)]


## A salamander seen from above: S-shaped body len m long at head point, yaw in screen radians, t swim phase.
## The body is a wave that runs from head to tail, stronger toward the flat tail; legs lie back while it swims.
static func salamander(cv, head: Vector2, yaw: float, ppm: float, t: float, amp := 1.0, flat := 0.62) -> void:
	var ln_px := 0.25 * ppm
	var n := maxi(5, int(ln_px * 1.2))
	var pts: Array = []
	var dir := Vector2(cos(yaw), sin(yaw))
	var nrm := Vector2(-dir.y, dir.x)
	for i in n + 1:
		var u := float(i) / n
		var off := amp * ln_px * (0.035 + 0.1 * u) * sin(TAU * (1.25 * u - t))
		var p := -dir * u * ln_px + nrm * off
		pts.append(head + Vector2(p.x, p.y * flat))
	var rb := maxf(0.5, ln_px * 0.032)
	if ln_px < 8.0:       # game size: a pale line three pixels long with a pink head
		for i in n:
			cv.line(int(pts[i].x), int(pts[i].y), int(pts[i + 1].x), int(pts[i + 1].y), FLESH)
		cv.px(int(pts[0].x), int(pts[0].y), Color8(255, 226, 214))
		return
	var rp: Array = C.ramp(FLESH)
	for leg in [[0.2, 0.09], [0.66, 0.07]]:      # three toes in front, two behind
		var i0 := int(leg[0] * n)
		for s in [-1.0, 1.0]:
			var a: Vector2 = pts[i0]
			var k := Vector2((nrm * s * leg[1] * 0.9 - dir * leg[1] * 0.8).x, (nrm * s * leg[1] * 0.9 - dir * leg[1] * 0.8).y * flat) * ln_px
			C.tube(cv, a, a + k, rb * 0.34, C.ramp(FLESH_D))
			for q in (3 if leg[0] < 0.5 else 2):
				var e: Vector2 = a + k
				cv.line_v(e, e + (k.normalized().rotated(0.5 * (q - 1))) * ln_px * 0.03, FLESH_D)
	for i in range(n, 0, -1):
		var u := float(i) / n
		var r := rb * (1.0 if u < 0.62 else lerpf(1.0, 0.28, (u - 0.62) / 0.38))
		C.tube(cv, pts[i], pts[i - 1], r, rp)
	for i in range(int(n * 0.14), int(n * 0.62), maxi(2, n / 26)):   # rib furrows
		cv.line_v(pts[i] - nrm * rb * 0.7, pts[i] + nrm * rb * 0.7, FLESH_D)
	var hd: Vector2 = pts[0]
	var sp := dir * ln_px
	for s in [-1.0, 1.0]:      # three red gill plumes on each side behind the head
		for g in 3:
			var g0: Vector2 = hd - Vector2(sp.x, sp.y * flat) * 0.07 + Vector2(nrm.x, nrm.y * flat) * s * rb * 0.9
			var d2: Vector2 = (nrm * s - dir * (0.35 + 0.4 * g)).normalized() * ln_px * (0.05 - 0.007 * g) * (1.0 + 0.12 * sin(TAU * t + g))
			C.tube(cv, g0, g0 + Vector2(d2.x, d2.y * flat), rb * 0.28, C.ramp(GILL))
			for f in 3:
				var m: Vector2 = g0 + Vector2(d2.x, d2.y * flat) * (0.4 + 0.28 * f)
				cv.line_v(m, m + Vector2(-dir.x, -dir.y) * ln_px * 0.018, GILL.lightened(0.2))
	C.tube(cv, hd - Vector2(sp.x, sp.y * flat) * 0.075, hd + Vector2(sp.x, sp.y * flat) * 0.03, rb * 1.08, rp)
	C.tube(cv, hd + Vector2(sp.x, sp.y * flat) * 0.02, hd + Vector2(sp.x, sp.y * flat) * 0.065, rb * 0.72, rp)   # long flat snout; no eyes to be seen


## Horseshoe bat in flight seen from the front quarter: span 0.38 m, wing angle from beat phase t.
static func bat(cv, c: Vector2, ppm: float, t: float, yaw_sign := 1.0) -> void:
	var sp := 0.19 * ppm
	var a := sin(TAU * t)                         # +1 wings up, -1 wings down
	if sp < 6.0:
		var h := int(round(a * 1.4))
		cv.px(int(c.x), int(c.y), Color8(120, 92, 70))
		for s in [-1, 1]:
			cv.px(int(c.x) + s, int(c.y) - signi(h) * mini(1, absi(h)), WING)
			cv.px(int(c.x) + 2 * s, int(c.y) - h, WING)
		return
	for s in [-1.0, 1.0]:
		var sh := c + Vector2(s * sp * 0.1, -sp * 0.06)
		var el := sh + Vector2(s * sp * 0.34, -sp * (0.1 + 0.34 * a))
		var wr := el + Vector2(s * sp * 0.22, -sp * (0.16 + 0.12 * a))
		var tips := [wr + Vector2(s * sp * 0.42, sp * (0.04 - 0.4 * a)), wr + Vector2(s * sp * 0.24, sp * (0.4 - 0.28 * a)), wr + Vector2(s * sp * 0.02, sp * (0.52 - 0.16 * a))]
		var foot: Vector2 = c + Vector2(s * sp * 0.07, sp * 0.34)
		var mem := PackedVector2Array([sh, el, wr, tips[0], (tips[0] as Vector2).lerp(tips[1], 0.5) + Vector2(-s, -1.0) * sp * 0.05, tips[1], (tips[1] as Vector2).lerp(tips[2], 0.5) + Vector2(0, -sp * 0.06), tips[2], (tips[2] as Vector2).lerp(foot, 0.5) + Vector2(0, -sp * 0.07), foot])
		C.face(cv, mem, C.ramp(WING), 2)
		for b2 in [[sh, el], [el, wr], [wr, tips[0]], [wr, tips[1]], [wr, tips[2]]]:
			C.tube(cv, b2[0], b2[1], maxf(0.7, sp * 0.018), C.ramp(Color8(150, 110, 92)))
	C.tube(cv, c + Vector2(0, sp * 0.22), c, sp * 0.12, C.ramp(FUR))
	C.blob(cv, c + Vector2(0, -sp * 0.14), sp * 0.115, C.ramp(FUR.lightened(0.08)))
	for s in [-1.0, 1.0]:
		C.face(cv, PackedVector2Array([c + Vector2(s * sp * 0.03, -sp * 0.2), c + Vector2(s * sp * 0.13, -sp * 0.18), c + Vector2(s * sp * 0.13, -sp * 0.42)]), C.ramp(Color8(172, 136, 112)), 3)
		cv.px(int(c.x + s * sp * 0.05), int(c.y - sp * 0.17), Color8(20, 16, 14))
	C.blob(cv, c + Vector2(0, -sp * 0.1), sp * 0.045, C.ramp(Color8(214, 168, 150)))        # the horseshoe-shaped nose leaf
	C.blob(cv, c + Vector2(0, -sp * 0.105), sp * 0.02, C.ramp(Color8(120, 78, 70)))


## Bat asleep: hangs by the feet, folded into its wings.
static func bat_roost(cv, c: Vector2, ppm: float, sway := 0.0) -> void:
	var h := 0.11 * ppm
	if h < 4.0:
		cv.px(int(c.x), int(c.y), WING)
		cv.px(int(c.x), int(c.y) + 1, FUR.darkened(0.2))
		return
	var tip := c + Vector2(sway * h * 0.1, h)
	for s in [-1.0, 1.0]:
		cv.line_v(c + Vector2(s * h * 0.06, 0), c + Vector2(s * h * 0.08, h * 0.16), WING.darkened(0.2))
	C.face(cv, PackedVector2Array([c + Vector2(-h * 0.12, h * 0.12), c + Vector2(h * 0.12, h * 0.12), tip + Vector2(h * 0.24, -h * 0.36), tip + Vector2(h * 0.1, -h * 0.1), tip + Vector2(-h * 0.1, -h * 0.1), tip + Vector2(-h * 0.24, -h * 0.36)]), C.ramp(WING), 2)
	C.tube(cv, c + Vector2(0, h * 0.2), tip - Vector2(0, h * 0.3), h * 0.1, C.ramp(FUR))
	C.blob(cv, tip - Vector2(0, h * 0.12), h * 0.12, C.ramp(FUR.lightened(0.08)))
	for s in [-1.0, 1.0]:
		C.face(cv, PackedVector2Array([tip + Vector2(s * h * 0.03, -h * 0.03), tip + Vector2(s * h * 0.12, -h * 0.06), tip + Vector2(s * h * 0.1, h * 0.13)]), C.ramp(Color8(172, 136, 112)), 3)


# ------------------------------------------------------------------ the habitat (called by g13_finds.gd, chamber "cavern" 10 x 7 tiles)
static var OPEN := false       # the cavern has a mouth to the surface: bats live in it
static var SHOW := [true, true]   # which animals are drawn: salamanders, bats (the game cuts them as layers of their own)
static var HARM := 0           # 0 whole, 1 disturbed (spoil in the water, few animals), 2 dead (flooded with spoil, dry)


static func habitat(S: Array) -> void:
	var g := M.part(S, -0.6)
	var wat := Color8(46, 104, 124) if HARM == 0 else (Color8(112, 104, 78) if HARM == 1 else Color8(94, 84, 66))
	var rim: Array = []
	var ins: Array = []
	for p in POOL:
		rim.append(Vector3(p.x, p.y, 0.3))
		ins.append(Vector3(lerpf(p.x, 6.0, 0.16), lerpf(p.y, 3.95, 0.16), 0.31))
	pg(g, rim, wat.lightened(0.24))
	pg(g, ins, wat)
	for i in rim.size():
		ln(g, rim[i], rim[(i + 1) % rim.size()], Color8(226, 206, 164))
	if HARM < 2:
		for k in 3:        # drips from the roof make rings on the still water
			var u := fposmod(PH * 3.0 + k / 3.0, 1.0)
			var c := [Vector2(4.6, 3.5), Vector2(6.9, 3.4), Vector2(6.2, 4.7)][k] as Vector2
			ringz(g, c.x, c.y, 0.32, 0.15 + 1.3 * u, Color8(170, 214, 224).lerp(wat, u))
			if u < 0.12:
				rod(M.part(S, 2), Vector3(c.x, c.y, 6.0 * (1.0 - u / 0.12) + 0.4), Vector3(c.x, c.y, 6.0 * (1.0 - u / 0.12) + 0.8), 0.04, Color8(200, 230, 240))
	var pt := M.part(S, 1)
	for s in [[1.3, 1.3, 3.2, 0.6], [2.0, 0.8, 1.8, 0.45], [2.7, 1.5, 1.1, 0.35], [8.9, 1.3, 2.7, 0.55], [9.3, 2.4, 1.4, 0.4], [7.9, 1.2, 1.5, 0.4], [1.1, 3.3, 1.7, 0.45], [1.7, 4.6, 0.9, 0.35], [9.2, 5.4, 1.2, 0.4], [6.1, 1.4, 1.0, 0.32], [2.6, 5.6, 0.8, 0.3]]:
		var c: Color = LIME2[int(s[0] * 10.0) % 4]
		cz(pt, s[0], s[1], 0.0, s[2] * 0.35, s[3], c, 9, s[3] * 0.72)
		cz(pt, s[0], s[1], s[2] * 0.35, s[2] * 0.75, s[3] * 0.66, c.lightened(0.05), 9, s[3] * 0.4)
		cz(pt, s[0], s[1], s[2] * 0.75, s[2], s[3] * 0.38, c.lightened(0.12), 8, 0.05)
	for c2 in [[4.3, 1.0], [0.6, 2.2]]:       # two columns, floor to roof
		cz(pt, c2[0], c2[1], 0.0, 1.3, 0.85, LIME2[1], 11, 0.5)
		cz(pt, c2[0], c2[1], 1.3, 5.4, 0.46, LIME2[0], 11, 0.42)
		cz(pt, c2[0], c2[1], 5.4, 7.2, 0.42, LIME2[2], 11, 0.95)
	for i in 15:                             # hanging stones along the roof edge
		var x := 0.9 + 0.6 * i
		var h := 0.9 + 1.7 * float(ST.hs(i, 17) % 100) / 100.0
		cz(pt, x, 0.16, 7.2 - h, 7.2, 0.04, LIME2[i % 4], 7, 0.26)
	for i in 7:
		var y := 1.0 + 0.8 * i
		var h2 := 0.8 + 1.3 * float(ST.hs(i, 23) % 100) / 100.0
		cz(pt, 0.16, y, 7.2 - h2, 7.2, 0.04, LIME2[(i + 1) % 4], 7, 0.24)
	if HARM > 0:
		ST.mound(pt, 3.2, 5.7, 0.9, 0.6, 1.3, 9, 0.0, 14)
		if HARM > 1:
			ST.mound(pt, 5.6, 4.6, 1.4, 0.8, 1.7, 10, 0.0, 20)
	animals(S)
	if HARM == 0 and not INGAME:
		person(S, 4.9, 6.1, -PI / 2, {"suit": Color8(236, 150, 44), "trousers": NAVY, "head": "hardhat", "hat": Color8(244, 244, 236), "boot": Color8(24, 24, 28), "glove": Color8(240, 200, 60)}, p_hands(2.6, -1.6, 2.8, 2.6, 1.6, 2.8, 0.0, 0.0, "tablet"))


static func animals(S: Array) -> void:
	var o: Vector2 = _T.o
	var ph := PH
	if HARM < 2 and SHOW[0]:
		var many := 9 if HARM == 0 else 2
		for i in many:
			# each drifts round its own small loop in the pool; now and then one lies still
			var a0 := i * 2.4
			var c := Vector2(6.0 + 1.35 * cos(a0) * (0.45 + 0.06 * i), 3.95 + 0.78 * sin(a0) * (0.45 + 0.06 * i))
			var t := TAU * (ph + i * 0.13)
			var p := c + Vector2(0.09 * cos(t), 0.07 * sin(t))
			var q := c + Vector2(0.09 * cos(t + 0.05), 0.07 * sin(t + 0.05))
			var sa := M.scr_w(o, w(Vector3(p.x, p.y, 0.33)))
			var sb := M.scr_w(o, w(Vector3(q.x, q.y, 0.33)))
			var yaw := (sb - sa).angle()
			M.sprite(S, w(Vector3(p.x, p.y, 0.36)), func(cv): salamander(cv, sa, yaw, 16.0, ph * 9.0 + i * 0.3), 1.0, 0.2)
	if OPEN and HARM < 2 and SHOW[1]:
		for i in (46 if HARM == 0 else 8):      # the roost, high on the back wall
			var x := 6.4 + 1.5 * float(ST.hs(i, 41) % 100) / 100.0
			var z := 5.2 + 1.1 * float(ST.hs(i, 43) % 100) / 100.0
			var sp := M.scr_w(o, w(Vector3(x, 0.2, z)))
			M.sprite(S, w(Vector3(x, 0.2, z)), func(cv): bat_roost(cv, sp, 10.0), 1.0, 0.3)
		for i in (12 if HARM == 0 else 3):
			var t := TAU * (ph + i / 12.0)
			var p3 := Vector3(6.2 + 2.6 * cos(t), 2.4 + 1.5 * sin(t), 4.6 + 1.3 * sin(t * 2.0 + i))
			var s3 := M.scr_w(o, w(p3))
			M.sprite(S, w(p3), func(cv): bat(cv, s3, 10.0, ph * 27.0 + i * 0.21), 1.0, 0.1)
