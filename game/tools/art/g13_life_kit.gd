extends "res://tools/art/g13_floor_kit.gd"
## G13 slice 3 LIFE-R1: shared kit of the three life-support floors (water, medicine, hydroponics). Extends the approved
## floor kit (same hall, camera, scale: 4 m tile, 1.8 m person = 18 px). Adds pipes with visible flow, tanks with level
## gauges, pumps, a civilian worker rig with its own poses and tools (never a soldier), and the floor states.

const RAW := Color8(132, 112, 70)      # raw water
const FILT := Color8(112, 158, 164)    # filtered water
const PERM := Color8(62, 138, 224)     # clean water
const BRINE := Color8(206, 116, 40)    # brine / drain
const DOSE := Color8(226, 190, 52)     # dosing / nutrient
const SS := Color8(176, 184, 186)      # stainless
const SS_D := Color8(120, 130, 136)
const CWHITE := Color8(222, 224, 216)
const PUMPB := Color8(44, 92, 190)
const PLINTH := Color8(150, 66, 52)
const LEAF := Color8(78, 150, 62)
const LEAF_L := Color8(138, 196, 82)
const HIVIS := Color8(232, 204, 48)

static var LSTATE := "work"   # work | idle | power | input | damaged | nocrew | build
static var BSTAGE := 4        # construction: 1 dug, 2 plinths and supports, 3 machines set, 4 piped and running

## Worker loops are longer than the 6 s machine loop (spec key "worker_s", seconds, a multiple of 6); WPH is their
## phase 0..1 and the machines run 3 times under an 18 s loop. PH stays the machine phase.
static var WPH := 0.0
static var SIGNS: Array = []    # Callables(S): lit signs, tested for depth in the scene but not dimmed by the state lighting
static var CLIPS: Array = []    # loop frames only: screen rects that will be seen; repeated detail elsewhere is skipped
static var PROBE := false       # route() asks "which way would the worker face?" without drawing
static var PROBE_YAW := 0.0
static var TURN = null          # yaw that replaces the one a step asks for, while the worker turns
static var BRIGHT: Array = []   # [x, y, z m, radius px]: spots the state dimming leaves lit
static var PLOG_ON := false
static var PLOG: Array = []     # [style, x, y, yaw, walk, z] of every person() call (tools/art/g13_life_audit.gd)

## The game export (g13_life_sprites.gd) draws the floor as the simulation has it: GAME on, CREW[i] = post i has a worker
## ([] = every post), STORE / STORE_W = the shown level 0..1 of the floor's store and of its water tank (< 0: the sheet's).
static var GAME := false
static var CREW: Array = []
static var STORE := -1.0
static var STORE_W := -1.0

const WALK_MS := 1.4            # walking speed, m/s
const STRIDE := 1.44            # metres travelled in one walk phase (two steps); a planted foot moves back this fast
const UNIT_M := 0.106           # one rig unit in metres (head top 17 units = 1.8 m)

## Worker looks, as on the Storage floor: a strong top over dark navy legs, a cap colour per job group.
const NAVY := Color8(30, 38, 66)
const LOOK_OPS := {"suit": Color8(255, 214, 24), "trousers": NAVY, "head": "hardhat", "hat": Color8(255, 236, 60), "boot": Color8(24, 24, 28), "glove": Color8(240, 130, 36)}
const LOOK_TECH := {"suit": Color8(255, 214, 24), "trousers": NAVY, "head": "hardhat", "hat": Color8(232, 50, 34), "boot": Color8(24, 24, 28), "glove": Color8(60, 200, 130)}
const LOOK_LAB := {"suit": Color8(244, 246, 238), "trousers": NAVY, "coat": true, "head": "cap", "hat": Color8(232, 50, 34), "boot": Color8(24, 24, 28), "glove": Color8(70, 130, 232)}
const LOOK_GROW := {"suit": Color8(244, 246, 236), "trousers": NAVY, "head": "cap", "hat": Color8(255, 120, 20), "boot": Color8(24, 24, 28), "glove": Color8(255, 120, 20)}


## Machines, pipes and pumps run in the working state only.
static func moving() -> bool:
	return BSTAGE >= 4 and LSTATE == "work"


## True while the worker of post i stands there and works: the things that worker moves follow the loop, else they rest.
static func posted(i: int) -> bool:
	return LSTATE == "work" and (CREW.is_empty() or bool(CREW[i]))


## Draws the workers the simulation has, one per filled post: the loop while the floor runs, a waiting figure while it stands
## for want of input or room. A floor without power, damaged or uncrewed has nobody at its posts. wait = [Callable(S)] per post.
static func game_crew(S: Array, loops: Array, wait: Array) -> void:
	for i in loops.size():
		if CREW.is_empty() or bool(CREW[i]):
			if LSTATE == "work":
				(loops[i] as Callable).call(S)
			elif LSTATE in ["idle", "input"]:
				(wait[i] as Callable).call(S)


## Loop phase of the machines: frozen when they are stopped.
static func mph() -> float:
	return PH if moving() else 0.11


static func staffed() -> bool:
	return BSTAGE >= 4


static func lc(on_work: Color) -> Color:
	match LSTATE:
		"work": return on_work
		"idle": return Color8(226, 170, 50)
		"input": return Color8(226, 170, 50) if int(PH * 8.0) % 2 == 0 else Color8(96, 78, 40)
		"power": return Color8(52, 56, 54)
		"damaged": return Color8(226, 56, 40)
		"nocrew": return Color8(226, 170, 50)
	return Color8(52, 56, 54)


# ------------------------------------------------------------------ solids
## Cylinder between two points (x, y tiles, z metres), r metres.
static func cyh(pt: Dictionary, a: Vector3, b: Vector3, r: float, col: Color, n := 10) -> void:
	if REC_ONLY or a.distance_to(b) < 0.001:
		return
	var wa := w(a)
	var wb := w(b)
	M.cyl(pt, _T, (wa + wb) * 0.5, wb - wa, r, wa.distance_to(wb) * 0.5, n, L.rp(col), {}, PI / n)


static func ringz(pt: Dictionary, x: float, y: float, z: float, r: float, col: Color) -> void:
	cz(pt, x, y, z, z + 0.14, r, col, 14)


## A pipe run through points; flanges at the joints; bright slugs travel along it while it carries flow.
static func pipe(S: Array, pts: Array, col: Color, r := 0.16, flow := true, speed := 6) -> void:
	if BSTAGE < 4:
		return
	var pt := M.part(S, 1)
	var total := 0.0
	for i in pts.size() - 1:
		cyh(pt, pts[i], pts[i + 1], r, col, 8)
		total += w(pts[i]).distance_to(w(pts[i + 1]))
	for i in pts.size():
		var p: Vector3 = pts[i]
		cz(pt, p.x, p.y, p.z - r * 1.3, p.z + r * 1.3, r * 1.35, col.darkened(0.3), 8)
	if not flow or not moving():
		return
	var gap := 2.4
	var off := fposmod(PH * speed, 1.0) * gap
	var run := off
	while run < total:
		var acc := 0.0
		for i in pts.size() - 1:
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			var sl := w(a).distance_to(w(b))
			if run <= acc + sl:
				var q := a.lerp(b, (run - acc) / maxf(0.01, sl))
				var d := (w(b) - w(a)).normalized() * 0.3 / 4.0
				cyh(pt, q - Vector3(d.x, d.y, d.z * 4.0), q + Vector3(d.x, d.y, d.z * 4.0), r * 1.18, col.lightened(0.6), 8)
				break
			acc += sl
		run += gap


static func stand(S: Array, x: float, y: float, z: float) -> void:
	if BSTAGE < 2:
		return
	var pt := M.part(S, 1)
	bx(pt, x - 0.03, x + 0.03, y - 0.03, y + 0.03, 0.0, z, STEEL_D)
	bx(pt, x - 0.09, x + 0.09, y - 0.09, y + 0.09, 0.0, 0.08, STEEL_D)


static func plinth(S: Array, x0: float, x1: float, y0: float, y1: float, h := 0.3, col := Color8(128, 130, 122)) -> void:
	if BSTAGE < 2:
		return
	var pt := M.part(S, 0)
	bx(pt, x0, x1, y0, y1, 0.0, h, col)


## Upright tank with a domed top, hoops, ladder and a level gauge on the face toward the camera (level 0..1).
static func tank(S: Array, x: float, y: float, r: float, h: float, col: Color, level: float, liquid: Color) -> void:
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	cz(pt, x, y, 0.0, 0.3, r + 0.15, STEEL_D, 18)
	cz(pt, x, y, 0.3, h, r, col, 18)
	cz(pt, x, y, h, h + 0.35, r * 0.82, col.darkened(0.06), 18, r * 0.35)
	cz(pt, x, y, h + 0.35, h + 0.55, 0.35, STEEL_D, 8)
	for i in 3:
		ringz(pt, x, y, 0.6 + (h - 0.9) * i / 2.0, r + 0.05, col.darkened(0.28))
	var q := M.part(S, 1, 0.4)
	var gx := x + (r + 0.14) / 4.0 * 0.72
	var gy := y + (r + 0.14) / 4.0 * 0.72
	bx(q, gx - 0.07, gx + 0.07, gy - 0.07, gy + 0.07, 0.6, h - 0.3, Color8(36, 40, 42))
	if level > 0.02:
		bx(q, gx - 0.05, gx + 0.09, gy - 0.05, gy + 0.09, 0.7, 0.7 + (h - 1.1) * level, liquid)
	# ladder on the +x side
	var lx := x + (r + 0.1) / 4.0
	for s in [-0.08, 0.08]:
		rod(q, Vector3(lx, y - 0.05 + s, 0.3), Vector3(lx, y - 0.05 + s, h + 0.4), 0.04, HIVIS)
	var z := 0.7
	while z < h:
		ln(q, Vector3(lx, y - 0.13, z), Vector3(lx, y + 0.03, z), HIVIS)
		z += 0.45


## Centrifugal pump set along x: concrete plinth, finned motor, coupling guard, volute with suction and delivery.
## The suction is at the +x end (flip: at the -x end); the delivery nozzle stands on the volute.
static func pump(S: Array, x: float, y: float, col := PUMPB, big := 1.0, flip := false) -> void:
	var d := -1.0 if flip else 1.0
	var u := func(o: float) -> float: return x + o * big * d
	plinth(S, minf(u.call(-0.5), u.call(0.55)), maxf(u.call(-0.5), u.call(0.55)), y - 0.22 * big, y + 0.22 * big, 0.3, PLINTH)
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	var z := 0.3 + 0.55 * big
	var shake := 0.006 * sin(TAU * mph() * 16.0) if moving() else 0.0
	cyh(pt, Vector3(u.call(-0.42), y + shake, z), Vector3(u.call(0.02), y + shake, z), 0.5 * big, col, 12)
	for i in 4:
		var fx: float = u.call(-(0.36 - 0.09 * i))
		cyh(pt, Vector3(fx, y + shake, z), Vector3(fx + 0.02 * d, y + shake, z), 0.58 * big, col.darkened(0.3), 12)
	cyh(pt, Vector3(u.call(0.02), y, z), Vector3(u.call(0.2), y, z), 0.2 * big, HIVIS, 8)
	var a := TAU * mph() * 6.0
	ln(pt, Vector3(u.call(0.11), y + 0.06, z + 0.21 * big), Vector3(u.call(0.11), y + 0.06 + 0.05 * cos(a), z + 0.21 * big + 0.18 * sin(a)), HAZ_K)
	cyh(pt, Vector3(u.call(0.2), y, z), Vector3(u.call(0.42), y, z), 0.56 * big, col, 12)
	cz(pt, u.call(0.31), y, z + 0.45 * big, z + 1.0 * big, 0.18 * big, SS, 8)
	cyh(pt, Vector3(u.call(0.42), y, z), Vector3(u.call(0.6), y, z), 0.2 * big, SS, 8)
	bx(pt, minf(u.call(-0.3), u.call(-0.16)), maxf(u.call(-0.3), u.call(-0.16)), y - 0.04, y + 0.04, z + 0.45 * big, z + 0.72 * big, GUN)


## Instrument cabinet with a screen and three state lamps on the +y face.
static func panel(S: Array, x0: float, x1: float, y: float, h := 2.0) -> void:
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	bx(pt, x0, x1, y - 0.12, y, 0.0, h, CWHITE)
	var scr := Color8(28, 34, 34) if LSTATE == "power" else (SCREEN if LSTATE == "work" else Color8(190, 140, 60))
	pg(pt, [Vector3(x0 + 0.06, y + 0.002, h - 0.8), Vector3(x1 - 0.06, y + 0.002, h - 0.8), Vector3(x1 - 0.06, y + 0.002, h - 0.2),
		Vector3(x0 + 0.06, y + 0.002, h - 0.2)], scr, Vector3(0, 1, 0))
	for i in 3:
		var lx := lerpf(x0 + 0.1, x1 - 0.1, i / 2.0)
		var c := lc(Color8(100, 220, 110)) if i == int(mph() * 3.0) % 3 or LSTATE != "work" else Color8(60, 130, 70)
		bx(pt, lx - 0.035, lx + 0.035, y, y + 0.03, h - 1.2, h - 1.0, c)


static func wheel(pt: Dictionary, x: float, y: float, z: float, r: float, turn: float, col := RED) -> void:
	var pts: Array = []
	for i in 9:
		var t := TAU * i / 8.0 + turn
		pts.append(Vector3(x + cos(t) * r / 4.0, y, z + sin(t) * r))
	for i in 8:
		ln(pt, pts[i], pts[i + 1], col)
	for i in [0, 2, 4, 6]:
		ln(pt, Vector3(x, y, z), pts[i], col.darkened(0.2))


static func drum(S: Array, x: float, y: float, col: Color, h := 1.1, r := 0.45) -> void:
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	cz(pt, x, y, 0.0, h, r, col, 12)
	ringz(pt, x, y, h * 0.3, r + 0.04, col.darkened(0.3))
	ringz(pt, x, y, h * 0.72, r + 0.04, col.darkened(0.3))
	cz(pt, x, y, h, h + 0.05, r * 0.7, col.lightened(0.2), 10)


static func puddle(S: Array, x: float, y: float, rx: float, ry: float, col := Color(0.25, 0.45, 0.62, 0.75)) -> void:
	var gm := M.part(S, -1)
	var pts: Array = []
	for i in 16:
		var t := TAU * i / 16.0
		var k := 1.0 + 0.25 * sin(i * 2.7)
		pts.append(Vector3(x + cos(t) * rx * k, y + sin(t) * ry * k, 0.03))
	pg(gm, pts, col)


static func spray(S: Array, x: float, y: float, z: float, col: Color, dx := 0.5, dy := 0.3) -> void:
	var pt := M.part(S, 2)
	for i in 26:
		var u := fposmod(PH * 3.0 + i / 26.0, 1.0)
		var sp := 0.5 + 0.5 * fposmod(i * 0.618, 1.0)
		var px := x + dx * u * sp
		var py := y + dy * u * (1.0 - sp)
		var pz := maxf(0.05, z + 2.2 * u * sp - 5.0 * u * u)
		bx(pt, px - 0.02, px + 0.02, py - 0.02, py + 0.02, pz, pz + 0.12, col.lightened(0.35 * (i % 3) / 2.0))


static func smoke(S: Array, x: float, y: float, z: float) -> void:
	var pt := M.part(S, 3)
	for i in 7:
		var u := fposmod(PH + i / 7.0, 1.0)
		glow(pt, Vector3(x + 0.35 * u + 0.08 * sin(i * 3.0), y - 0.15 * u, z + 3.6 * u), 0.8 + 1.8 * u, Color(0.16, 0.15, 0.14, 0.62 * (1.0 - u)))


static func scorch(S: Array, x: float, y: float, r: float) -> void:
	var gm := M.part(S, -1)
	glow(gm, Vector3(x, y, 0.02), r, Color(0.05, 0.04, 0.03, 0.55))
	for i in 9:
		var px := x + 0.55 * cos(i * 2.4) * (0.3 + 0.08 * i)
		var py := y + 0.4 * sin(i * 2.4) * (0.3 + 0.08 * i)
		var pt := M.part(S, 1)
		bx(pt, px, px + 0.09, py, py + 0.07, 0.0, 0.12 + 0.05 * (i % 3), Color8(58, 52, 46), Vector3(0.3 * (i % 2), 0.0, i * 0.7))


## Stage 1 and 2 ground works: setting-out lines, spoil heaps, a mini excavator, cable drums and pipe stacks.
static func site(S: Array, marks: Array) -> void:
	if BSTAGE >= 4:
		return
	var gm := M.part(S, -1)
	for r in marks:
		for e in [[r[0], r[2], r[1], r[2]], [r[1], r[2], r[1], r[3]], [r[1], r[3], r[0], r[3]], [r[0], r[3], r[0], r[2]]]:
			ln(gm, Vector3(e[0], e[1], 0.04), Vector3(e[2], e[3], 0.04), HIVIS, Vector3(0, 0, 1))
	if BSTAGE == 1:
		var pt := M.part(S, 1)
		for h in [[9.0, 3.0], [15.5, 10.0], [8.0, 11.5]]:
			cz(pt, h[0], h[1], 0.0, 1.4, 2.6, Color8(112, 98, 80), 12, 0.3)
		bx(pt, 11.0, 12.2, 8.4, 9.2, 0.3, 1.1, HIVIS)
		bx(pt, 10.9, 12.3, 8.25, 8.45, 0.0, 0.5, HAZ_K)
		bx(pt, 10.9, 12.3, 9.15, 9.35, 0.0, 0.5, HAZ_K)
		bx(pt, 11.05, 11.5, 8.55, 9.05, 1.1, 2.3, GLASS)
		rod(pt, Vector3(12.1, 8.8, 1.1), Vector3(12.8, 8.8, 2.6), 0.18, HIVIS)
		rod(pt, Vector3(12.8, 8.8, 2.6), Vector3(13.3, 8.8, 0.7), 0.13, HIVIS)
		bx(pt, 13.15, 13.55, 8.6, 9.0, 0.2, 0.75, STEEL_D)
	if BSTAGE <= 3:
		var pt2 := M.part(S, 1)
		for i in 5:
			cyh(pt2, Vector3(16.0, 5.5 + 0.14 * i, 0.2), Vector3(19.0, 5.5 + 0.14 * i, 0.2), 0.22, SS_D, 8)
		for i in 3:
			drum(S, 6.0 + 0.45 * i, 6.0, Color8(150, 110, 70), 0.9, 0.55)
		if BSTAGE >= 2:
			robot_hoist(S, 10.0, 6.1)


static func robot_hoist(S: Array, x: float, y: float) -> void:
	var pt := M.part(S, 1)
	bx(pt, x - 0.45, x + 0.45, y - 0.25, y + 0.25, 0.15, 0.7, HIVIS)
	rod(pt, Vector3(x, y, 0.7), Vector3(x, y, 3.8), 0.14, HIVIS)
	rod(pt, Vector3(x, y, 3.8), Vector3(x + 1.0, y - 0.2, 4.2), 0.11, HIVIS)
	ln(pt, Vector3(x + 1.0, y - 0.2, 4.2), Vector3(x + 1.0, y - 0.2, 2.2), HAZ_K)


# ------------------------------------------------------------------ civilian workers (never soldiers)
## style: {suit, trousers, boot, glove, head: "hardhat"|"hood"|"cap"|"hair", hat, vest, coat}
## pose:  {walk: phase 0..1 or -1, crouch 0..1, lean, lh, rh: Vector3(forward, right, above hip), prop, t}
## Local units are the soldier rig's (hip 7.4, head top about 17: 1.8 m).
static func person(S: Array, x: float, y: float, yaw: float, st: Dictionary, po: Dictionary, z := 0.0) -> void:
	if PROBE:
		PROBE_YAW = yaw
		return
	if TURN != null:
		yaw = TURN
	if REC_ON:
		REC.append([x - 0.05, x + 0.05, y - 0.05, y + 0.05, z, z + 1.8, REC_SRC + ":person"])
	if PLOG_ON:
		PLOG.append([st, x, y, yaw, float(po.get("walk", -1.0)), z])
	if REC_ONLY:
		return
	var p := w(Vector3(x, y, z))
	var o: Vector2 = _T.o
	M.sprite(S, p, func(cv): _draw_person(cv, M.scr_w(o, p).floor(), face_k(yaw), st, po), 1.0, 0.0)


## One foot in rig units at walk phase u: x = fore / aft of the hips, y = lift. Planted for half the phase, moving back
## linearly (STRIDE metres per phase = no slide), then swung forward in the air.
static func foot(u: float) -> Vector2:
	var p := fposmod(u, 1.0)
	var a := STRIDE / 4.0 / UNIT_M
	if p < 0.5:
		return Vector2(a * (1.0 - 4.0 * p), 0.0)
	var v := (p - 0.5) * 2.0
	return Vector2(a * (2.0 * ss(0.0, 1.0, v) - 1.0), sin(PI * v) * 1.3)


static func _draw_person(cv, o: Vector2, k: int, st: Dictionary, po: Dictionary) -> void:
	var walk := float(po.get("walk", -1.0))
	var crouch := float(po.get("crouch", 0.0))
	var lean := float(po.get("lean", 0.0))
	var hz := 7.4 - crouch * 3.4
	var ph := TAU * walk
	var R := {"a": k * PI / 4.0, "o": o, "tilt": 0.0, "bob": absf(sin(ph)) * 0.6 if walk >= 0.0 else 0.0, "lean": lean, "hip": hz, "sc": 1.0}
	var suit: Array = C.ramp(st.suit)
	var trou: Array = C.ramp(st.get("trousers", st.suit))
	var boot: Array = C.ramp(st.get("boot", Color8(38, 36, 34)))
	var glove: Array = C.ramp(st.get("glove", Color8(170, 128, 100)))
	C.ground_shadow(cv, o + Vector2(0, 0.5), 4.6, 1.9)
	var lh: Vector3 = po.get("lh", Vector3(0.6, -3.0, 0.6))
	var rh: Vector3 = po.get("rh", Vector3(0.6, 3.0, 0.6))
	if walk >= 0.0 and not po.has("lh"):
		lh.x = 0.4 - foot(walk).x * 0.55
		rh.x = 0.4 + foot(walk).x * 0.55
	var parts: Array = []
	for s in [-1.0, 1.0]:
		var ft := foot(walk + (0.0 if s > 0 else 0.5)) if walk >= 0.0 else Vector2.ZERO
		var off: float = ft.x
		var lift: float = ft.y
		parts.append({"d": C.fdep(R, off * 0.5, s * 1.2), "k": "leg", "s": s, "b": Vector3(off * 0.5 + crouch * 2.8 + 0.2, s * 1.4, hz * 0.5 + lift * 0.5), "c": Vector3(off, s * 1.45, 0.6 + lift)})
	parts.append({"d": C.fdep(R, 0, 0), "k": "torso"})
	parts.append({"d": C.fdep(R, lean + 0.3, 0) + 0.02, "k": "head"})
	for s in [-1.0, 1.0]:
		var h: Vector3 = lh if s < 0 else rh
		parts.append({"d": C.fdep(R, (lean + h.x) * 0.5, s * 2.3) + 0.01, "k": "arm", "s": s, "h": Vector3(h.x + lean, h.y, hz + h.z)})
	var prop := String(po.get("prop", ""))
	if prop != "":
		var mid := (lh + rh) * 0.5
		var at := rh if prop in ["bottle", "scoop", "shears", "radio"] else mid
		parts.append({"d": C.fdep(R, at.x + lean, at.y) + 0.06, "k": "prop"})
	parts.sort_custom(func(a, b): return a.d < b.d)
	for q in parts:
		match String(q.k):
			"leg":
				var a := C.fpt(R, 0.0, q.s * 1.0, hz)
				var b := C.fpt(R, q.b.x, q.b.y, q.b.z)
				var c := C.fpt(R, q.c.x, q.c.y, q.c.z)
				C.tube(cv, a, b, 1.0, trou)
				C.tube(cv, b, c, 0.82, trou)
				C.tube(cv, c, C.fpt(R, q.c.x + 1.2, q.c.y, q.c.z - 0.2), 0.85, boot)
			"torso":
				C.tube(cv, C.fpt(R, 0, 0, hz + 0.4), C.fpt(R, lean * 0.5, 0, hz + 2.2), 1.6, suit)
				C.tube(cv, C.fpt(R, lean * 0.6, 0, hz + 2.4), C.fpt(R, lean, 0, hz + 4.3), 1.85, suit)
				C.tube(cv, C.fpt(R, lean, -1.9, hz + 4.6), C.fpt(R, lean, 1.9, hz + 4.6), 0.95, suit)
				if st.get("coat", false):
					for s in [-0.8, 0.8]:
						C.tube(cv, C.fpt(R, lean * 0.3, s, hz + 1.0), C.fpt(R, -0.2, s * 1.4, hz - 2.4), 1.05, suit)
				if st.has("vest"):
					var v: Array = C.ramp(st.vest)
					C.tube(cv, C.fpt(R, lean * 0.7 + 0.5, 0, hz + 1.8), C.fpt(R, lean * 0.9 + 0.4, 0, hz + 4.2), 1.5, v)
				else:
					C.tube(cv, C.fpt(R, 0.0, -1.5, hz + 0.6), C.fpt(R, 0.0, 1.5, hz + 0.6), 0.5, C.ramp(st.suit.darkened(0.4)))
			"head":
				var hc := C.fpt(R, lean + 0.3, 0, hz + 7.2)
				var face := C.fpt(R, lean + 1.7, 0, hz + 7.0)
				var front := C.depth(float(R.a), 1.0, 0.0) > -0.3
				match String(st.get("head", "hair")):
					"hood":
						C.blob(cv, hc, 2.3, suit)
						if front:
							C.blob(cv, face, 1.0, C.ramp(Color8(170, 128, 100)))
							C.blob(cv, C.fpt(R, lean + 2.0, 0, hz + 6.2), 0.8, C.ramp(Color8(110, 170, 196)))
					_:
						C.blob(cv, hc, 1.9, C.ramp(Color8(170, 128, 100)))
						var hat: Array = C.ramp(st.get("hat", Color8(70, 48, 34)))
						C.blob(cv, hc + Vector2(0, -1.0), 1.75, hat)
						if String(st.get("head", "hair")) == "hardhat":
							C.tube(cv, C.fpt(R, lean + 0.3, -2.4, hz + 7.7), C.fpt(R, lean + 0.3, 2.4, hz + 7.7), 0.5, hat)
						elif String(st.get("head", "hair")) == "cap" and front:
							C.tube(cv, C.fpt(R, lean + 1.0, 0, hz + 7.9), C.fpt(R, lean + 2.6, 0, hz + 7.8), 0.55, hat)
			"arm":
				var s: float = q.s
				var sh := C.fpt(R, lean, s * 2.4, hz + 4.5)
				var hd: Vector3 = q.h
				var el := C.fpt(R, (lean + hd.x) * 0.5 - 0.4, (s * 2.4 + hd.y) * 0.5 + s * 0.8, (hz + 4.5 + hd.z) * 0.5 - 0.9)
				var hp := C.fpt(R, hd.x, hd.y, hd.z)
				C.tube(cv, sh, el, 0.85, suit)
				C.tube(cv, el, hp, 0.72, suit)
				C.blob(cv, hp, 0.8, glove)
			"prop":
				_prop(cv, R, prop, Vector3(lh.x + lean, lh.y, hz + lh.z), Vector3(rh.x + lean, rh.y, hz + rh.z), float(po.get("t", 0.0)))


static func _p(R: Dictionary, v: Vector3) -> Vector2:
	return C.fpt(R, v.x, v.y, v.z)


static func _prop(cv, R: Dictionary, prop: String, l: Vector3, r: Vector3, t: float) -> void:
	var m := (l + r) * 0.5
	var f := Vector3(1, 0, 0)
	var side := Vector3(0, 1, 0)
	var up := Vector3(0, 0, 1)
	match prop:
		"wheel":
			for i in 10:
				var a := TAU * i / 10.0 + t * TAU
				cv.line_v(_p(R, m + f * 0.8 + side * cos(a) * 2.6 + up * sin(a) * 2.6), _p(R, m + f * 0.8 + side * cos(a + TAU / 10.0) * 2.6 + up * sin(a + TAU / 10.0) * 2.6), RED)
			cv.line_v(_p(R, l + f * 0.5), _p(R, r + f * 0.5), RED)
		"bottle":
			C.tube(cv, _p(R, r + f * 0.6 - up * 0.6), _p(R, r + f * 0.6 + up * 1.4), 0.8, C.ramp(Color8(150, 215, 240)))
			C.blob(cv, _p(R, r + f * 0.6 + up * 2.0), 0.5, C.ramp(Color8(40, 70, 150)))
		"tablet":
			C.tube(cv, _p(R, m - side * 1.2 + up * 0.3), _p(R, m + side * 1.2 + up * 0.3), 1.2, C.ramp(Color8(36, 40, 46)))
			cv.line_v(_p(R, m - side * 0.8 + up * 0.8), _p(R, m + side * 0.8 + up * 0.8), SCREEN)
		"scoop":
			C.tube(cv, _p(R, r), _p(R, r + f * 2.6 + up * 0.2), 0.45, C.ramp(SS))
			C.blob(cv, _p(R, r + f * 3.2 + up * 0.2), 1.1, C.ramp(SS))
			if t > 0.5:
				C.blob(cv, _p(R, r + f * 3.2 + up * 0.8), 0.8, C.ramp(Color8(244, 244, 236)))
		"bin":   # lidded stainless powder bin
			C.tube(cv, _p(R, m + f * 1.2 - up * 1.2), _p(R, m + f * 1.2 + up * 1.4), 2.3, C.ramp(SS))
			C.tube(cv, _p(R, m + f * 1.2 - side * 2.0 + up * 1.7), _p(R, m + f * 1.2 + side * 2.0 + up * 1.7), 0.5, C.ramp(SS_D))
		"carton":
			C.tube(cv, _p(R, m + f * 0.8 - side * 1.8), _p(R, m + f * 0.8 + side * 1.8), 2.1, C.ramp(Color8(212, 198, 164)))
			cv.line_v(_p(R, m + f * 2.4 - side * 1.2), _p(R, m + f * 2.4 + side * 1.2), RED)
		"tray":   # seedling tray
			C.tube(cv, _p(R, m + f * 1.0 - side * 3.0), _p(R, m + f * 1.0 + side * 3.0), 1.0, C.ramp(Color8(44, 48, 50)))
			for i in 5:
				C.blob(cv, _p(R, m + f * 1.0 + side * (i - 2) * 1.3 + up * 1.3), 0.6, C.ramp(LEAF_L))
		"shears":
			cv.line_v(_p(R, r), _p(R, r + f * 2.4 + up * 0.8), SS)
			cv.line_v(_p(R, r), _p(R, r + f * 2.4 - up * 0.6), SS)
		"radio":   # handset at the ear: dark body, aerial, red lamp
			C.tube(cv, _p(R, r - up * 0.8), _p(R, r + up * 1.6), 0.85, C.ramp(Color8(26, 28, 32)))
			cv.line_v(_p(R, r + up * 1.8), _p(R, r + up * 4.6), Color8(26, 28, 32))
			var led := _p(R, r + up * 1.4)
			cv.px(int(led.x), int(led.y), Color8(255, 70, 50))


## Pose helpers.
static func p_walk(u: float, prop := "") -> Dictionary:
	var d := {"walk": fposmod(u, 1.0)}
	if prop != "":
		d["prop"] = prop
		d["lh"] = Vector3(2.6, -1.6, 2.4)
		d["rh"] = Vector3(2.6, 1.6, 2.4)
	return d


static func p_hands(lf: float, lr: float, lz: float, rf: float, rr: float, rz: float, crouch := 0.0, lean := 0.0, prop := "", t := 0.0) -> Dictionary:
	return {"lh": Vector3(lf, lr, lz), "rh": Vector3(rf, rr, rz), "crouch": crouch, "lean": lean, "prop": prop, "t": t}


## A worker who walks a polyline during [a, b] of the loop.
static func go(S: Array, st: Dictionary, pts: Array, a: float, b: float, prop := "", z := 0.0) -> void:
	var t := clampf((PH - a) / (b - a), 0.0, 1.0)
	var q := along(pts, t)
	person(S, (q.p as Vector2).x, (q.p as Vector2).y, float(q.yaw), st, p_walk(float(q.d) / STRIDE, prop), z)


## Length of a route in metres.
static func route_m(pts: Array) -> float:
	var d := 0.0
	for i in pts.size() - 1:
		d += (pts[i] as Vector2).distance_to(pts[i + 1]) * 4.0
	return d


## A worker's whole loop: t seconds into a loop of loop_s seconds. steps = [{"walk": [Vector2...], "prop": "", "carry":
## Callable(x, y, yaw)} or {"w": weight, "f": Callable(u 0..1)} or {"sec": seconds, "f": ...}]. Walks always take length /
## WALK_MS and "sec" steps their seconds; the "w" steps share what is left. Changes of facing are turned through.
static func route(S: Array, st: Dictionary, steps: Array, t: float, loop_s: float, z := 0.0) -> void:
	turned(func(tt: float) -> void: _route(S, st, steps, tt, loop_s, z), t)


static func _route(S: Array, st: Dictionary, steps: Array, t: float, loop_s: float, z: float) -> void:
	var tm := route_times(steps, loop_s)
	var tt := fposmod(t, loop_s)
	for i in steps.size():
		var s: Dictionary = steps[i]
		if tt < float(tm[i][0]) + float(tm[i][1]) or i == steps.size() - 1:
			var u := clampf((tt - float(tm[i][0])) / maxf(0.001, float(tm[i][1])), 0.0, 1.0)
			if s.has("walk"):
				var q := along(s.walk, u)
				var p: Vector2 = q.p
				person(S, p.x, p.y, float(q.yaw), st, p_walk(float(q.d) / STRIDE, String(s.get("prop", ""))), z)
				if s.has("carry") and not PROBE:
					(s.carry as Callable).call(p.x, p.y, float(q.yaw) if TURN == null else float(TURN))
			else:
				(s.f as Callable).call(u)
			return


## [start, length] in seconds of every step of a route.
static func route_times(steps: Array, loop_s: float) -> Array:
	var fixed := 0.0
	var weights := 0.0
	for s in steps:
		if s.has("walk"):
			fixed += route_m(s.walk) / WALK_MS
		elif s.has("sec"):
			fixed += float(s.sec)
		else:
			weights += float(s.w)
	if fixed > loop_s + 0.01:
		push_error("route: %.1f s of fixed steps do not fit a %.1f s loop" % [fixed, loop_s])
	var out: Array = []
	var at := 0.0
	for s in steps:
		var d: float = route_m(s.walk) / WALK_MS if s.has("walk") else (float(s.sec) if s.has("sec") else maxf(0.0, loop_s - fixed) * float(s.w) / maxf(0.001, weights))
		out.append([at, d])
		at += d
	return out


## Runs one worker step function (seconds) with turn frames: where the facing changes, the drawn facing is the mean of
## the moments just before and after, so a worker turns through the facings in between (three frames for half a turn).
static func turned(step: Callable, t: float) -> void:
	var rec := [REC_ON, REC_ONLY]
	REC_ON = false
	REC_ONLY = true
	PROBE = true
	TURN = null
	var ref := 0.0
	var acc := 0.0
	var spread := 0.0
	for i in 4:
		step.call(t + 0.125 * (i - 1.5))
		if i == 0:
			ref = PROBE_YAW
		var d := wrapf(PROBE_YAW - ref, -PI, PI)
		if absf(absf(d) - PI) < 0.05:   # half a turn: past the camera side, so the face shows
			d = PI if cos(ref + PI * 0.25) > -0.001 else -PI
		acc += d
		spread = maxf(spread, absf(d))
	PROBE = false
	REC_ON = rec[0]
	REC_ONLY = rec[1]
	if spread > 0.3:
		TURN = ref + acc / 4.0
	step.call(t)
	TURN = null


static func fix_yaw(yaw: float) -> float:
	return yaw if TURN == null else float(TURN)


## World point (tiles, z metres) of a rig-unit offset (forward, right, above hip) of a worker as drawn.
static func rig_pt(x: float, y: float, yaw: float, v: Vector3, crouch := 0.0, z := 0.0) -> Vector3:
	var a := face_k(fix_yaw(yaw)) * PI / 4.0
	var f := Vector2(cos(a), sin(a)) * v.x + Vector2(-sin(a), cos(a)) * v.y
	return Vector3(x + f.x * UNIT_M / 4.0, y + f.y * UNIT_M / 4.0, z + (7.4 - crouch * 3.4 + v.z) * UNIT_M)


## Pose whose hands touch two world points (left, right); an arm never grows past 6.8 rig units from the shoulder.
static func p_reach(x: float, y: float, yaw: float, l: Vector3, r: Vector3, crouch := 0.0, lean := 0.0, prop := "", t := 0.0, z := 0.0) -> Dictionary:
	var a := face_k(fix_yaw(yaw)) * PI / 4.0
	var hz := 7.4 - crouch * 3.4
	var out := {"crouch": crouch, "lean": lean, "prop": prop, "t": t}
	for h in [["lh", l, -2.4], ["rh", r, 2.4]]:
		var d := Vector2((h[1] as Vector3).x - x, (h[1] as Vector3).y - y) * 4.0 / UNIT_M
		var v := Vector3(d.x * cos(a) + d.y * sin(a), -d.x * sin(a) + d.y * cos(a), ((h[1] as Vector3).z - z) / UNIT_M - hz)
		var sh := Vector3(lean, float(h[2]), 4.5)
		if v.distance_to(sh) > 6.8:
			v = sh + (v - sh).normalized() * 6.8
		out[h[0]] = Vector3(v.x - lean, v.y, v.z)
	return out


## False only in a loop frame where the point is far outside every loop crop.
static func seen(x: float, y: float, z: float) -> bool:
	if CLIPS.is_empty():
		return true
	var p := iso(x, y, z * 9.8)
	for r in CLIPS:
		if (r as Rect2).has_point(p):
			return true
	return false


## Pale floor mats at the worker posts, so a figure always stands against a plain ground.
static func pads(S: Array, pts: Array, col := Color8(176, 178, 164)) -> void:
	if BSTAGE < 4:
		return
	var gm := M.part(S, -0.9)   # mats over the paint, gratings over the mats, in every frame
	for p in pts:
		pg(gm, [Vector3(p.x - 0.34, p.y - 0.34, 0.015), Vector3(p.x + 0.34, p.y - 0.34, 0.015), Vector3(p.x + 0.34, p.y + 0.34, 0.015), Vector3(p.x - 0.34, p.y + 0.34, 0.015)], col)


# ------------------------------------------------------------------ state signs (one shape and colour per state)
const SIGN_MAST := Vector2(1.0, 1.0)     # beside the back lift mast


## Glyph polygons in (u right, v up), -1..1. work = running chevrons, idle = stacked full bars, input = struck-out
## ring, power = bolt, nocrew = a person, damaged = a cross.
static func glyph(state: String) -> Array:
	var out: Array = []
	var rect := func(u0: float, u1: float, v0: float, v1: float) -> Array:
		return [Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)]
	match state:
		"work":
			for k in 3:
				var o := -0.95 + 0.62 * k + 0.62 * fposmod(PH * 6.0, 1.0) - 0.3
				out.append([Vector2(o, 0.8), Vector2(o + 0.3, 0.8), Vector2(o + 0.72, 0.0), Vector2(o + 0.42, 0.0)])
				out.append([Vector2(o + 0.42, 0.0), Vector2(o + 0.72, 0.0), Vector2(o + 0.3, -0.8), Vector2(o, -0.8)])
		"idle":
			for k in 3:
				out.append(rect.call(-0.66, 0.66, -0.7 + 0.52 * k, -0.34 + 0.52 * k))
			out.append(rect.call(-0.95, -0.78, -0.92, 0.9))
			out.append(rect.call(0.78, 0.95, -0.92, 0.9))
			out.append(rect.call(-0.95, 0.95, -0.95, -0.8))
		"input":
			for i in 16:
				var a0 := TAU * i / 16.0
				var a1 := TAU * (i + 1) / 16.0
				out.append([Vector2(cos(a0), sin(a0)) * 0.95, Vector2(cos(a1), sin(a1)) * 0.95, Vector2(cos(a1), sin(a1)) * 0.66, Vector2(cos(a0), sin(a0)) * 0.66])
			out.append([Vector2(-0.68, 0.48), Vector2(-0.48, 0.68), Vector2(0.68, -0.48), Vector2(0.48, -0.68)])
		"power":
			out.append([Vector2(0.2, 1.0), Vector2(-0.55, -0.1), Vector2(0.02, -0.1), Vector2(0.2, 0.2)])
			out.append([Vector2(-0.05, 0.2), Vector2(0.55, 0.2), Vector2(-0.22, -1.0), Vector2(0.02, -0.1)])
		"nocrew":
			var head: Array = []
			for i in 10:
				head.append(Vector2(cos(TAU * i / 10.0) * 0.34, 0.62 + sin(TAU * i / 10.0) * 0.34))
			out.append(head)
			out.append([Vector2(-0.62, 0.18), Vector2(0.62, 0.18), Vector2(0.46, -0.35), Vector2(-0.46, -0.35)])
			out.append(rect.call(-0.44, -0.08, -1.0, -0.35))
			out.append(rect.call(0.08, 0.44, -1.0, -0.35))
		"damaged":
			out.append([Vector2(-0.95, 0.62), Vector2(-0.62, 0.95), Vector2(0.95, -0.62), Vector2(0.62, -0.95)])
			out.append([Vector2(0.62, 0.95), Vector2(0.95, 0.62), Vector2(-0.62, -0.95), Vector2(-0.95, -0.62)])
	return out


static func state_col() -> Color:
	var blink := int(PH * 8.0) % 2 == 1
	match LSTATE:
		"work": return Color8(80, 255, 120)
		"idle": return Color8(80, 214, 255)
		"input": return Color8(196, 128, 20) if blink else Color8(255, 184, 30)
		"power": return Color8(255, 56, 40)
		"nocrew": return Color8(255, 236, 140)
		"damaged": return Color8(170, 26, 20) if blink else Color8(255, 40, 30)
	return Color8(80, 84, 80)


## The hall's state sign: a cased board on the back lift mast, only while the floor is stopped (ruling s3.sign_ruling: the
## lift deck stays plain steel in every state, a working floor has no sign).
static func state_sign(S: Array) -> void:
	if BSTAGE < 4 or LSTATE == "work":
		return
	var col := state_col()
	var r := Vector2(0.7071, -0.7071)   # screen right, in tiles
	var pt := M.part(S, 2)
	var m := SIGN_MAST
	var pole := Color8(74, 78, 80)
	rod(pt, Vector3(m.x, m.y, 0.0), Vector3(m.x, m.y, 7.4), 0.2, pole)
	bx(pt, m.x - 0.12, m.x + 0.12, m.y - 0.12, m.y + 0.12, 0.0, 0.12, STEEL_D)
	var zc := 5.2
	var at := func(u: float, v: float, n: float) -> Vector3:
		var q: Vector2 = m + r * u * 0.62 + Vector2(n, n)
		return Vector3(q.x, q.y, zc + v * 2.2)
	var n0 := 0.05
	var n1 := 0.2
	for v in [-0.6, 0.6]:   # two brackets and clamps from the pole to the casing
		beam(pt, at.call(-0.35, v, 0.03), at.call(0.35, v, 0.03), 0.12, 0.16, STEEL_L)
	var q := M.part(S, 3)
	var c := 1.2
	# casing: lit top, dark right and left cheeks, front frame, recessed screen
	pg(q, [at.call(-c, c, n0), at.call(c, c, n0), at.call(c, c, n1), at.call(-c, c, n1)], Color8(150, 156, 156), Vector3.ZERO)
	pg(q, [at.call(-c, -c, n1), at.call(c, -c, n1), at.call(c, c, n1), at.call(-c, c, n1)], Color8(84, 90, 92), Vector3.ZERO)
	pg(q, [at.call(-c, -c - 0.1, n1), at.call(c, -c - 0.1, n1), at.call(c, -c + 0.05, n1), at.call(-c, -c + 0.05, n1)], Color8(44, 48, 50), Vector3.ZERO)
	pg(q, [at.call(-1.04, -1.04, n1 + 0.002), at.call(1.04, -1.04, n1 + 0.002), at.call(1.04, 1.04, n1 + 0.002), at.call(-1.04, 1.04, n1 + 0.002)], Color8(14, 16, 18), Vector3.ZERO)
	for poly in glyph(LSTATE):
		var pts: Array = []
		for uv in poly:
			pts.append(at.call(uv.x * 0.94, uv.y * 0.94, n1 + 0.004))
		pg(q, pts, col, Vector3.ZERO)
	# supply cable: out of the casing, a slack loop, down the pole into a junction box
	var last: Vector3 = at.call(0.8, -c, 0.12)
	for i in 6:
		var u := (i + 1) / 6.0
		var p: Vector3 = (at.call(0.8, -c, 0.12) as Vector3).lerp(Vector3(m.x + 0.06, m.y + 0.06, 1.2), u) - Vector3(0, 0, 0.7 * sin(PI * u))
		rod(q, last, p, 0.06, HAZ_K)
		last = p
	bx(q, m.x + 0.02, m.x + 0.12, m.y + 0.02, m.y + 0.12, 0.8, 1.3, STEEL_L)


## Lights along both edges of the drive aisle: amber with no input, red when damaged, off in every other state.
static func aisle_lights(S: Array) -> void:
	if BSTAGE < 4 or not LSTATE in ["input", "damaged"]:
		return
	var pt := M.part(S, -1)
	var col := state_col()
	var x := 5.5
	while x < 19.8:
		for y in [5.42, 6.68]:
			pg(pt, [Vector3(x - 0.09, y - 0.07, 0.03), Vector3(x + 0.09, y - 0.07, 0.03), Vector3(x + 0.09, y + 0.07, 0.03), Vector3(x - 0.09, y + 0.07, 0.03)], col, Vector3.ZERO)
		x += 0.55


## The store that tells the state, on an upright tank (x, y tiles, r and h metres): two bright collars round its top and a
## wide level panel on its face. Idle: cyan and filled to the top. No input: amber, empty.
static func full_mark(x: float, y: float, r: float, h: float, col := Color8(80, 214, 255), fill := 1.0) -> void:
	BRIGHT.append([x, y, h * 0.6, r * 16.0 + 30.0])
	SIGNS.append(func(S: Array) -> void:
		var pt := M.part(S, 2)
		for z in [h + 0.05, h - 0.5]:
			for i in 24:
				var a0 := TAU * i / 24.0
				var a1 := TAU * (i + 1) / 24.0
				if sin(a0 + 0.13) + cos(a0 + 0.13) < -0.45:
					continue   # the far side is behind the store
				for dz in [0.0, 0.1, 0.2]:
					ln(pt, Vector3(x + cos(a0) * (r + 0.12) / 4.0, y + sin(a0) * (r + 0.12) / 4.0, z + dz), Vector3(x + cos(a1) * (r + 0.12) / 4.0, y + sin(a1) * (r + 0.12) / 4.0, z + dz), col)
		var q := M.part(S, 3)
		var c := Vector2(x, y) + Vector2(1, 1) * (r + 0.3) / 4.0 * 0.7071
		var half := Vector2(0.7071, -0.7071) * clampf(r * 0.42, 0.5, 2.0) / 4.0
		var quad := func(k: float, z0: float, z1: float) -> Array:
			return [Vector3(c.x - half.x * k, c.y - half.y * k, z0), Vector3(c.x + half.x * k, c.y + half.y * k, z0),
				Vector3(c.x + half.x * k, c.y + half.y * k, z1), Vector3(c.x - half.x * k, c.y - half.y * k, z1)]
		var z0 := h * 0.14
		var z1 := h * 0.82
		pg(q, quad.call(1.25, z0 - 0.25, z1 + 0.25), col, Vector3.ZERO)
		pg(q, quad.call(1.0, z0, z1), Color8(14, 16, 18), Vector3.ZERO)
		if fill > 0.0:
			var n := 4
			for i in n:
				if float(i) / n >= fill:
					break
				pg(q, quad.call(0.82, lerpf(z0, z1, (i + 0.12) / n), lerpf(z0, z1, (i + 0.88) / n)), col, Vector3.ZERO)
		else:
			pg(q, quad.call(0.82, z0 + 0.1, z0 + 0.35), Color8(255, 60, 40), Vector3.ZERO))


## The same mark for a square store (half = half its side in tiles): a frame of three lines round it at two heights and the
## bar panel on a cased board at its corner, as on the medicine pallets.
static func full_mark_sq(x: float, y: float, half: float, h: float, col := Color8(80, 214, 255)) -> void:
	BRIGHT.append([x, y, h * 0.6, half * 64.0 + 34.0])
	SIGNS.append(func(S: Array) -> void:
		var g := M.part(S, 3)
		for z in [h * 0.45, h + 0.05]:
			for dz in [0.0, 0.1, 0.2]:
				for e in [[1, -1, 1, 1], [1, 1, -1, 1]]:   # the two sides the camera sees
					ln(g, Vector3(x + half * e[0], y + half * e[1], z + dz), Vector3(x + half * e[2], y + half * e[3], z + dz), col)
				if z > h:
					for e in [[-1, -1, 1, -1], [-1, 1, -1, -1]]:
						ln(g, Vector3(x + half * e[0], y + half * e[1], z + dz), Vector3(x + half * e[2], y + half * e[3], z + dz), col)
		var p := Vector2(x + half + 0.08, y + half + 0.08)
		rod(g, Vector3(p.x, p.y, 0.0), Vector3(p.x, p.y, 2.4), 0.12, STEEL_D)
		cz(g, p.x, p.y, 0.0, 0.1, 0.4, STEEL_D, 10)
		var bar := func(u: float, z0: float, z1: float, n: float, c: Color) -> void:
			pg(g, [Vector3(p.x - u + n, p.y + u + n, z0), Vector3(p.x + u + n, p.y - u + n, z0), Vector3(p.x + u + n, p.y - u + n, z1), Vector3(p.x - u + n, p.y + u + n, z1)], c, Vector3.ZERO)
		bar.call(0.26, 1.5, 3.7, 0.03, Color8(110, 116, 118))
		bar.call(0.22, 1.6, 3.6, 0.035, Color8(14, 16, 18))
		for i in 4:
			bar.call(0.17, 1.72 + 0.46 * i, 2.06 + 0.46 * i, 0.04, col))


## One frame of a floor with the state's own lighting and signs: {img, labels}. spec "machines" positions carry the
## working light pools.
static func compose(spec: Dictionary, state: String, stage: int, ph: float, wph: float) -> Dictionary:
	LSTATE = state
	BSTAGE = stage
	WPH = wph
	SIGNS = []
	BRIGHT = []
	var r := build(spec, ph)
	var img: Image = r.img
	var plain: Image = img.duplicate() if not SIGNS.is_empty() else null
	light(img, spec, state, stage)
	if plain != null:   # the scene again with the signs standing in it: only pixels a sign really shows are taken over
		var s2 := spec.duplicate()
		var calls := SIGNS.duplicate()
		s2["hall"] = func(S: Array) -> void:
			(spec.hall as Callable).call(S)
			for c2 in calls:
				(c2 as Callable).call(S)
		var bright := BRIGHT.duplicate()
		var lit: Image = build(s2, ph).img
		BRIGHT = bright
		SIGNS = calls
		var a := plain.get_data()
		var b := lit.get_data()
		for i in range(0, a.size(), 4):
			if a[i] != b[i] or a[i + 1] != b[i + 1] or a[i + 2] != b[i + 2]:
				var n := i / 4
				var px := n % img.get_width()
				var py := n / img.get_width()
				var c3 := lit.get_pixel(px, py)
				# the sign's own shadow on the floor belongs to the dimmed scene
				if c3.r <= plain.get_pixel(px, py).r and c3.g <= plain.get_pixel(px, py).g and c3.b <= plain.get_pixel(px, py).b and c3.v > 0.12:
					var o := img.get_pixel(px, py)
					var p0 := plain.get_pixel(px, py)
					img.set_pixel(px, py, Color(o.r * c3.r / maxf(0.01, p0.r), o.g * c3.g / maxf(0.01, p0.g), o.b * c3.b / maxf(0.01, p0.b)))
				else:
					img.set_pixel(px, py, c3)
	return r


## The state's own light over the finished picture.
static func light(img: Image, spec: Dictionary, state: String, stage: int) -> void:
	if stage >= 4:
		match state:
			"work":
				for m in spec.get("machines", []):
					_pool(img, iso(float(m.at[0]), float(m.at[1]) + 0.4, 0.0), 100.0, Color(1.0, 0.95, 0.78, 0.2))
			"idle":
				_dim(img, Color(0.02, 0.04, 0.09, 0.56))
			"nocrew":
				_dim(img, Color(0.01, 0.02, 0.07, 0.62))
			"input":
				_dim(img, Color(0.16, 0.08, 0.0, 0.3))
			"damaged":
				_dim(img, Color(0.22, 0.01, 0.0, 0.2))
			"power":
				for y in img.get_height():
					for x in img.get_width():
						var c := img.get_pixel(x, y)
						img.set_pixel(x, y, Color(c.r * 0.34, c.g * 0.36, c.b * 0.44, c.a))
				for p in spec.get("lamps", []):
					_emergency_lamp(img, iso(float(p[0]), float(p[1]), 30.0))


## Drops the faces and marks that lie wholly outside the crop (the margin keeps their shadows). The order numbers of the
## parts (sum, n) stay, so the picture is the same.
static func _prune(S: Array, r: Rect2) -> void:
	for pt in S:
		if pt.has("draw"):
			continue
		var fs: Array = []
		for fc in pt.f:
			var bb := Rect2(M.scr_w(ORG, fc.w[0]), Vector2.ZERO)
			for i in range(1, fc.w.size()):
				bb = bb.expand(M.scr_w(ORG, fc.w[i]))
			if bb.grow(1.0).intersects(r):
				fs.append(fc)
		pt.f = fs
		var ds: Array = []
		for d in pt.dec:
			var pts: Array = [d.a] if d.k == "px" else ([d.a, d.b] if d.k == "line" else Array(d.get("w", [])))
			if pts.is_empty():
				ds.append(d)
				continue
			var bb := Rect2(M.scr_w(ORG, pts[0]), Vector2.ZERO)
			for i in range(1, pts.size()):
				bb = bb.expand(M.scr_w(ORG, pts[i]))
			if bb.grow(1.0).intersects(r):
				ds.append(d)
		pt.dec = ds


## Loop frames: only the crops are rendered. bg = the hall picture without its machines; at / size as in the sheet crops.
static func crop_frame(spec: Dictionary, bg: Image, r: Rect2i, ph: float, wph: float) -> Image:
	LSTATE = "work"
	BSTAGE = 4
	WPH = wph
	PH = ph
	SIGNS = []
	BRIGHT = []
	_labels = []
	var keep := [ORG, CW, CH]
	var g := r.grow(6)
	ORG = (keep[0] as Vector2) - Vector2(g.position)
	CW = g.size.x
	CH = g.size.y
	CLIPS = [Rect2(-70, -70, g.size.x + 140, g.size.y + 170)]
	_T = M.pose(ORG, 0.0)
	var S: Array = []
	(spec.hall as Callable).call(S)
	_prune(S, CLIPS[0])
	var img := bg.get_region(g)
	_blit(img, _render(S, true, 3), Vector2.ZERO)
	light(img, spec, "work", 4)
	CLIPS = []
	ORG = keep[0]
	CW = keep[1]
	CH = keep[2]
	return img.get_region(Rect2i(Vector2i(6, 6), r.size))


## Dim the whole screen except soft round holes at the BRIGHT spots.
static func _dim(img: Image, col: Color) -> void:
	var ov := Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
	ov.fill(col)
	for b in BRIGHT:
		var c := iso(float(b[0]), float(b[1]), float(b[2]) * 9.8)
		var rad := float(b[3])
		for y in range(maxi(0, int(c.y - rad)), mini(img.get_height(), int(c.y + rad) + 1)):
			for x in range(maxi(0, int(c.x - rad)), mini(img.get_width(), int(c.x + rad) + 1)):
				var d := Vector2(x - c.x, y - c.y).length() / rad
				if d < 1.0:
					var a := col.a * clampf((d - 0.55) / 0.45, 0.0, 1.0)
					if a < ov.get_pixel(x, y).a:
						ov.set_pixel(x, y, Color(col.r, col.g, col.b, a))
	img.blend_rect(ov, Rect2i(Vector2i.ZERO, ov.get_size()), Vector2i.ZERO)


static var _pools: Dictionary = {}


static func _pool(img: Image, c: Vector2, rad: float, col: Color) -> void:
	var key := "%d/%s" % [int(rad), col.to_html()]
	if not _pools.has(key):
		var p := Image.create(int(rad * 2), int(rad), false, Image.FORMAT_RGBA8)
		for y in p.get_height():
			for x in p.get_width():
				var d := Vector2((x - rad) / rad, (y - rad * 0.5) / (rad * 0.5)).length()
				p.set_pixel(x, y, Color(col.r, col.g, col.b, col.a * clampf(1.0 - d * d, 0.0, 1.0)))
		_pools[key] = p
	var im: Image = _pools[key]
	img.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(int(c.x - rad), int(c.y - rad * 0.5)))


static func _emergency_lamp(img: Image, c: Vector2) -> void:
	for y in range(-40, 41):
		for x in range(-64, 65):
			var d := Vector2(x / 64.0, y / 40.0).length()
			var px := int(c.x) + x
			var py := int(c.y) + 30 + y
			if d < 1.0 and px >= 0 and py >= 0 and px < img.get_width() and py < img.get_height():
				var o := img.get_pixel(px, py)
				var k := (1.0 - d) * 0.45
				img.set_pixel(px, py, Color(o.r + k * 0.8, o.g + k * 0.12, o.b + k * 0.08, o.a))
	img.fill_rect(Rect2i(int(c.x) - 3, int(c.y) - 3, 7, 5), Color8(255, 80, 60))


# ------------------------------------------------------------------ labels and floor furniture
static func lanes(extra := []) -> Array:
	var out: Array = []
	out += hatch_segs(5.2, 5.35, 20.0, 6.75, Color(0.95, 0.78, 0.2, 0.14), 0.7)   # drive aisle, lift to the east wing door
	out += rect_segs(5.2, 5.35, 19.95, 6.75, Color(0.95, 0.78, 0.2, 0.6))
	out += rect_segs(0.3, 5.35, 5.2, 8.6, Color(0.92, 0.92, 0.88, 0.35), 0.25)     # lift and stair landing: kept clear
	out += extra
	return out


static func room_shell(pt: Dictionary, x0: float, x1: float, y0: float, y1: float) -> void:
	bx(pt, x0 + 0.02, x1 - 0.02, y0 + 0.02, y0 + 0.2, 0.0, 0.1, STEEL_D)


# ------------------------------------------------------------------ shared plant furniture
## Motor control centre / switchgear: a row of grey cubicles with breaker handles and lamps, facing +y.
static func mcc(S: Array, x0: float, x1: float, y: float, h := 2.2) -> void:
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	var n := maxi(1, int((x1 - x0) / 0.3))
	for i in n:
		var a := lerpf(x0, x1, float(i) / n)
		var b := lerpf(x0, x1, float(i + 1) / n) - 0.02
		bx(pt, a, b, y - 0.18, y, 0.0, h, Color8(150, 158, 156))
		ln(pt, Vector3(a + 0.04, y + 0.002, h - 0.7), Vector3(b - 0.04, y + 0.002, h - 0.7), STEEL_D, Vector3(0, 1, 0))
		bx(pt, a + 0.05, a + 0.09, y, y + 0.02, h - 0.45, h - 0.25, lc(Color8(100, 220, 110)) if i % 3 != 1 else Color8(60, 100, 70))
		bx(pt, b - 0.1, b - 0.06, y, y + 0.02, 0.8, 1.2, HAZ_K)
	bx(pt, x0, x1, y - 0.18, y, h, h + 0.12, STEEL_D)


## Operator desk with two or three screens and a stool (a foot, a post, a round seat) on its +y side for the operator.
static func desk(S: Array, x: float, y: float, seat := Vector2(0.1, 0.32)) -> void:
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	bx(pt, x - 0.45, x + 0.45, y - 0.18, y + 0.14, 0.75, 0.85, Color8(96, 100, 104))
	for d in [-0.42, 0.37]:
		bx(pt, x + d, x + d + 0.05, y - 0.15, y + 0.1, 0.0, 0.75, STEEL_D)
	for i in 3:
		var sx := x - 0.4 + 0.28 * i
		bx(pt, sx, sx + 0.25, y - 0.14, y - 0.1, 0.95, 1.5, Color8(30, 34, 38))
		pg(pt, [Vector3(sx + 0.02, y - 0.098, 1.0), Vector3(sx + 0.23, y - 0.098, 1.0), Vector3(sx + 0.23, y - 0.098, 1.45), Vector3(sx + 0.02, y - 0.098, 1.45)],
			Color8(28, 30, 32) if LSTATE == "power" else (SCREEN.darkened(0.25 * (i % 2)) if LSTATE == "work" else Color8(180, 134, 56)), Vector3(0, 1, 0))
	cz(pt, x + seat.x, y + seat.y, 0.0, 0.07, 0.34, STEEL_D, 12)
	cz(pt, x + seat.x, y + seat.y, 0.07, 0.5, 0.09, STEEL_L, 8)
	cz(pt, x + seat.x, y + seat.y, 0.5, 0.6, 0.35, Color8(50, 66, 90), 12)


## Caged 1 m3 chemical tote.
static func tote(S: Array, x: float, y: float, liquid: Color) -> void:
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	bx(pt, x - 0.14, x + 0.14, y - 0.14, y + 0.14, 0.0, 0.14, Color8(150, 116, 72))
	bx(pt, x - 0.13, x + 0.13, y - 0.13, y + 0.13, 0.14, 1.2, Color8(214, 220, 214))
	bx(pt, x - 0.132, x + 0.132, y - 0.132, y + 0.132, 0.18, 0.18 + (0.7 if LSTATE != "input" else 0.1), liquid.lightened(0.3))
	for i in 4:
		var u := x - 0.135 + 0.09 * i
		ln(pt, Vector3(u, y + 0.14, 0.14), Vector3(u, y + 0.14, 1.2), STEEL_D, Vector3(0, 1, 0))
	cz(pt, x, y, 1.2, 1.3, 0.14, RED, 8)


## Floor drain grating (painted flat).
static func grate(S: Array, x0: float, x1: float, y0: float, y1: float) -> void:
	var gm := M.part(S, -0.8)
	pg(gm, [Vector3(x0, y0, 0.01), Vector3(x1, y0, 0.01), Vector3(x1, y1, 0.01), Vector3(x0, y1, 0.01)], Color8(36, 40, 42))
	var x := x0 + 0.08
	while x < x1:
		ln(gm, Vector3(x, y0, 0.02), Vector3(x, y1, 0.02), STEEL, Vector3(0, 0, 1))
		x += 0.14


## Green emergency shower and eyewash.
static func shower(S: Array, x: float, y: float) -> void:
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	var g := Color8(60, 160, 90)
	rod(pt, Vector3(x, y, 0.0), Vector3(x, y, 2.4), 0.07, g)
	rod(pt, Vector3(x, y, 2.4), Vector3(x + 0.18, y, 2.4), 0.06, g)
	cz(pt, x + 0.2, y, 2.2, 2.4, 0.2, g, 8, 0.06)
	cz(pt, x, y, 0.95, 1.1, 0.26, CWHITE, 10)


## Overhead cable tray on the north wall with drops.
static func tray_run(S: Array, x0: float, x1: float, y: float, drops: Array) -> void:
	if BSTAGE < 4:
		return
	var pt := M.part(S, 1)
	bx(pt, x0, x1, y - 0.07, y + 0.07, 5.9, 6.0, STEEL_D)
	ln(pt, Vector3(x0, y, 6.01), Vector3(x1, y, 6.01), HAZ_K, Vector3(0, 0, 1))
	for d in drops:
		ln(pt, Vector3(d, y + 0.07, 5.9), Vector3(d, y + 0.07, 2.4), HAZ_K, Vector3(0, 1, 0))


## Status stack lamps on posts: green working, amber idle (steady), amber flashing with a ring at the starved inlet,
## red damaged. They are what tells the states apart at a distance. `inlet` = the point that lacks input.
static func beacons(S: Array, pts: Array, inlet := Vector3(-9, -9, 0)) -> void:
	if BSTAGE < 4:
		return
	SIGNS.append(func(Sx: Array) -> void:
		aisle_lights(Sx)
		state_sign(Sx))
	var pt := M.part(S, 1)
	var col := lc(Color8(90, 230, 120))
	var lit := LSTATE != "power"
	for p in pts:
		rod(pt, Vector3(p.x, p.y, 0.0), Vector3(p.x, p.y, 2.9), 0.08, STEEL_D)
		cz(pt, p.x, p.y, 2.9, 3.5, 0.28, col, 8)
		cz(pt, p.x, p.y, 3.5, 3.65, 0.32, STEEL_D, 8)
		if lit:
			var a := 0.3 if LSTATE in ["idle", "input", "damaged", "nocrew"] else 0.2
			glow(pt, Vector3(p.x, p.y, 3.2), 3.0 if LSTATE != "work" else 1.4, Color(col.r, col.g, col.b, a))
			glow(pt, Vector3(p.x, p.y, 0.05), 3.8 if LSTATE != "work" else 1.6, Color(col.r, col.g, col.b, a * 0.6))
	if LSTATE == "input" and inlet.x > -5.0:
		BRIGHT.append([inlet.x, inlet.y, 2.0, 90.0])
		SIGNS.append(func(Sx: Array) -> void:
			var g := M.part(Sx, 3)
			var am := Color8(255, 180, 40)
			for k in [0.8, 0.9, 1.0]:
				for i in 24:
					var a0 := TAU * i / 24.0
					var a1 := TAU * (i + 0.6) / 24.0
					ln(g, inlet + Vector3(cos(a0) * k, sin(a0) * k, 0.0), inlet + Vector3(cos(a1) * k, sin(a1) * k, 0.0), am)
			# warning sign: an empty-supply triangle above the inlet
			rod(g, inlet, inlet + Vector3(0.0, 0.0, 1.9), 0.1, STEEL_L)
			cz(g, inlet.x, inlet.y, 0.0, 0.12, 0.45, STEEL_D, 10)
			var t := inlet + Vector3(0.02, 0.02, 1.7)
			pg(g, [t + Vector3(-0.3, 0.3, 0.0), t + Vector3(0.3, -0.3, 0.0), t + Vector3(0.0, 0.0, 1.9)], am, Vector3.ZERO)
			for d in [-0.02, 0.02]:
				ln(g, t + Vector3(d + 0.01, -d + 0.01, 0.62), t + Vector3(d + 0.01, -d + 0.01, 1.2), HAZ_K)
				ln(g, t + Vector3(d + 0.01, -d + 0.01, 0.25), t + Vector3(d + 0.01, -d + 0.01, 0.35), HAZ_K))


## No crew: every post is empty and says so - a lit amber ring on the floor, a pale full-size figure of the missing
## worker (head, shoulders, legs; 18 px) and a pointer over it. Drawn after the lights go down.
static func empty_posts(S: Array, pts: Array) -> void:
	for p in pts:
		BRIGHT.append([p.x, p.y, 0.9, 42.0])
	SIGNS.append(func(Sx: Array) -> void:
		var g := M.part(Sx, 3)
		var am := Color8(255, 180, 40)
		for p in pts:
			for k in [0.46, 0.54]:
				for i in 12:
					var a0 := TAU * i / 12.0
					var a1 := TAU * (i + 0.6) / 12.0
					ln(g, Vector3(p.x + cos(a0) * k, p.y + sin(a0) * k, 0.05), Vector3(p.x + cos(a1) * k, p.y + sin(a1) * k, 0.05), am)
			var o: Vector2 = _T.o
			var wp := w(Vector3(p.x, p.y, 0.0))
			M.sprite(Sx, wp, func(cv): _draw_ghost(cv, M.scr_w(o, wp).floor()), 1.0, 0.0)
			pg(g, [Vector3(p.x - 0.18, p.y + 0.18, 3.8), Vector3(p.x + 0.18, p.y - 0.18, 3.8), Vector3(p.x, p.y, 2.5)], am, Vector3.ZERO))


static func _draw_ghost(cv, o: Vector2) -> void:
	var c: Array = C.ramp(Color8(255, 240, 170))
	for s in [-1.0, 1.0]:
		C.tube(cv, o + Vector2(s * 1.4, -7.0), o + Vector2(s * 2.1, -0.5), 1.1, c)
		C.tube(cv, o + Vector2(s * 3.2, -12.0), o + Vector2(s * 4.0, -6.5), 0.8, c)
	C.tube(cv, o + Vector2(0, -12.0), o + Vector2(0, -7.5), 2.3, c)
	C.tube(cv, o + Vector2(-2.6, -12.2), o + Vector2(2.6, -12.2), 1.1, c)
	C.blob(cv, o + Vector2(0, -16.0), 2.3, c)


static func flames(S: Array, x: float, y: float, z: float, k := 1.0) -> void:
	var pt := M.part(S, 2)
	glow(pt, Vector3(x, y, 0.05), 5.0 * k, Color(1.0, 0.5, 0.15, 0.28))
	for i in 7:
		var dx := 0.09 * (i - 3)
		var h := (0.7 + 0.8 * fposmod(i * 0.618 + PH * 3.0, 1.0)) * k
		pg(pt, [Vector3(x + dx - 0.09, y - dx * 0.4, z), Vector3(x + dx + 0.09, y - dx * 0.4, z), Vector3(x + dx, y - dx * 0.4, z + h * 1.5)], Color8(232, 92, 30), Vector3.ZERO)
		pg(pt, [Vector3(x + dx - 0.045, y - dx * 0.4 + 0.02, z), Vector3(x + dx + 0.045, y - dx * 0.4 + 0.02, z), Vector3(x + dx, y - dx * 0.4 + 0.02, z + h * 0.8)], Color8(255, 210, 70), Vector3.ZERO)
