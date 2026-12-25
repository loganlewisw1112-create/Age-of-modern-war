extends RefCounted
## BLACKLINE back gear: the magnetic waist rail, six charges, and the seeker (disc <-> spider).   const G = preload("../gear.gd")
## Owner: "a new attachable/detachable directly from their back (small/sleek charges) (3max of any variation)", "side by side at the waist", seeker "a and b" (rolls AND walks).
##
## WHAT THE REAL WORLD GAVE US (ideas only, no single thing copied)
## - Magnetic demolition charges and small selectable munitions (SLAM class): one steel magnet face, one hand places it, a separate arming step.
##   -> same magnet ring under all six, one dock fits all, every hub visibly turns or rises when it arms.
## - Puck-shaped wireless sensors: sealed thick shell, light ring under the lid, woken by a magnet. -> family shape, light in the lid, dock lamp that knows the dock is full.
## - Throwable scout robots (Throwbot class): soft lugged wheels take the landing, nothing sticks out. -> the seeker's lugged grip ring.
## - Gyrover (Carnegie Mellon single-wheel robot): the wheel is the shell, the works hang level inside. -> the seeker's core stays level while the ring turns round it.
## - Wheel-leg robots and MorpHex: a rim cut into hinged arcs that become legs. -> the grip ring is six arcs, each one the armoured upper leg of the spider.
## - Salto and T-RHex climbing robots: hooked spine toes that grip as the leg loads. -> needle toes, legs that pull tight when latched.
##
## HOW TO TELL THEM APART (shape first, then light): frag = toothed ring, red | breach = square, amber X | emp = open ring with a floating core, ice blue |
##   smoke = pale hexagon, white | thermite = three lobes round a cream cup, orange | seeker = tyre with one red eye.
## SIZES  charges 11-13 cm across, 3.5-4 cm thick. Spider 25 cm toe to toe, belly 5 cm up.
##
## ITEMS  like rig.gd: {"p": centre of the charge, "x": its top, "z": lid direction, away from the magnet}. A Transform3D works everywhere too.
##   G.dock(p, i)                 item seated in dock i of pose p. 0 = left, 1 = middle, 2 = right. Body space like R.holstered: blend hand-overs with R.mix_item.
##   G.dock(p, i, 0.09)           the same, pulled 9 cm straight off its magnet. ALWAYS leave (and return) along this line for the first 6 cm, then swing away.
##   G.on(point, normal, up)      item sitting with its magnet on a surface.
##   G.hold(item, dir, curl)      hand dictionary for lh / rh: palm on the lid, fingers over the rim toward dir. At the dock use dir = -item.x (wrist above, fingers under the pull lip).
##                                Hand comes in with curl 0.15, closes to 0.62 in about 0.12 s. Right hand: docks 2 and 1; left hand: docks 0 and 1. Worked example: clips/zz_gear_mount.gd.
##   G.palm(item, dir, curl)      the other grip: charge lies on the open palm, magnet down, lid in full view (arming, showing, bowling a seeker). dir = wrist toward charge.
## DRAW   call these from effects() (reaches the game sprites) or props() (casts a shadow, but is left out of the sprites).
##   G.mount(S, T, p, load)       rail plus charges. load = [left, middle, right], each "" or a type name or {"type": "emp", "armed": 0.6}. Follows root, xf.pelvis, hide pelvis, lit.
##   G.charge(S, T, item, type, opts)   type is one of G.TYPES. opts:
##     armed 0..1 | lit 0..1 (blink it) | stuck 0..1 (breach, thermite: claws swing out and bite) | burn 0..1 (thermite) | drip Vector3 (which way melt runs, default down)
##     t seconds (flicker, sparks, arcs) | root: p.root when a rolled or thrown robot holds it (items stay in body space)
##     thermite and burn glow, melt and sparks are part of the charge; smoke, blasts and EMP waves are not: draw those in the clip.
##   G.shade(S, ground_point, r)  soft contact shadow for anything small drawn from effects().
## SEEKER  one body for everything; the charge type "seeker" is the same thing folded.
##   G.seeker(S, T, item, o)      o: open 0..1 | feet [6 points] | spin (ring angle) | drive 0..1 (red gap glow) | eye 0..1 (raised; default = open) | look (yaw of the eye) | lit | root
##   G.seeker_roll(S, T, contact, dir, spin, o)     standing on its edge at a ground point; spin = metres / G.TYRE. o.side 1 / -1 = eye on its right / left, o.lean, o.n = surface normal.
##   G.roll_item(contact, dir, side, lean, n)       the same pose as an item.
##   G.seeker_spider(S, T, item, feet, o)           legs solved to six toe points on any surface. Order: right front, right middle, right rear, left rear, left middle, left front.
##   G.stand(point, normal, fwd, h)                 item for a spider on a surface, h = body height (stand 0.050, crouch 0.030, clamped 0.0225).
##   G.stance(item, h, spread, proj)                six resting toes under that item. proj = Callable(point) -> point on the surface; G.post(centre, axis, r) wraps toes round a pole.
##   G.skitter(ride, t, cyc, h, proj)               six toes of a tripod run. ride = Callable(time) -> item. A toe that is down stays nailed to the surface.
##                                                  Top speed before legs overreach is about 0.09 / cyc m/s (cyc 0.10 -> 0.9, 0.08 -> 1.1, 0.07 -> 1.3). Walls work: ride's item says which way is up.
##   G.leap(a, b, u, rise, toes_a, toes_b)          [item, toes] at u 0..1 of a jump from item a to item b: legs push, trail, then reach.
##   G.latch(point, normal, up, u, proj)            [item, toes] clamped on; u 0 = just touched, 1 = pulled tight.
##   G.beep(t, total)                               0..1 lamp for a countdown that blinks faster and faster, solid for the last 0.12 s.
##   Unfold with spin at a multiple of 60 degrees (G.six(angle)), so the legs sit evenly beside the eye. The whole story, ready to copy: clips/zz_seeker.gd state(t).
## TIMES that look right: arm 0.15-0.25 s, unfold 0.28-0.35 s, crouch 0.18 s, leap 0.25-0.30 s, clamp 0.09 s.
## CLEARANCE (measured on the wave-1 clips, 2026-12-22): clean in all standing, moving, kneeling and prone clips. It touches in being_repaired (rifle lying behind the
##   left dock). A rifle slung low across the back goes through the rail: sling it above the belt or leave the docks empty. Second-wave clips that do this today: all_fours_run, blade_sharpen,
##   boost_over, ladder_climb, ledge_pullup, neck_snap, one_arm_pistol, sneak_grab_stab. High knees behind the hip also hit it: ledge_pullup, wall_run, boost_over; bullet_bend folds the chest onto it. In dodge_roll, thrown_getup, blown_apart, joint_getup, core_overload the charges go 2-10 cm into the ground while the robot lies on its back: leave the docks empty there.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const B = preload("blackline_model.gd")
const R = preload("rig.gd")

const TYPES := ["frag", "breach", "emp", "smoke", "thermite", "seeker"]
const HB := 0.0175      # centre to magnet face
const TYRE := 0.0635    # seeker rolling radius
const UP := Vector3(0, 0, 1)

const RED := Color8(255, 44, 32)
const AMBER := Color8(255, 190, 30)
const ICE := Color8(96, 196, 255)
const PALE := Color8(226, 236, 232)
const FIRE := Color8(255, 134, 24)   # more than 0.45 green, or the small-size renderer turns it red
static var ASH := B.ramp([[46, 49, 52], [72, 76, 79], [114, 118, 121], [142, 146, 148], [166, 170, 171], [210, 214, 215]])   # smoke lid
static var CER := B.ramp([[70, 62, 54], [104, 93, 82], [138, 126, 112], [168, 156, 141], [194, 183, 168], [222, 214, 201]])  # thermite crucible
static var COP := B.ramp([[40, 26, 20], [68, 44, 33], [98, 64, 46], [130, 88, 62], [160, 112, 82], [204, 156, 120]])         # emp windings

# ---------------------------------------------------------------- frames and small solids
static func X(it) -> Transform3D:
	if it is Transform3D:
		return it
	var z: Vector3 = (it.z as Vector3).normalized()
	var x: Vector3 = ((it.x as Vector3) - z * z.dot(it.x)).normalized()
	return Transform3D(Basis(x, z.cross(x), z), it.p)

static func to_item(x: Transform3D) -> Dictionary:
	return {"p": x.origin, "x": x.basis.x, "z": x.basis.z}

static func F(T: Dictionary, x: Transform3D) -> Dictionary:
	return B.fx(T, x.origin, x.basis.x, x.basis.z)

static func rz(a: float) -> Transform3D:
	return Transform3D(Basis(UP, a), Vector3.ZERO)

static func at(p: Vector3, b := Basis.IDENTITY) -> Transform3D:
	return Transform3D(b, p)

static func pol(a: float, r: float, z := 0.0) -> Vector3:
	return Vector3(cos(a) * r, sin(a) * r, z)

static func circ(n: int, ph := 0.0) -> Array:
	var o := []
	for i in n:
		o.append(Vector2.from_angle(ph + TAU * i / n))
	return o

## Outline (counter-clockwise, Vector2) stacked up z; prof = [[z, scale], ...]. o.open: no end caps.
static func stack(pt, f, ol: Array, prof: Array, rp: Array, o := {}) -> void:
	var n := ol.size()
	var side := {"edge": false, "dt": int(o.get("dt", 0))}
	for i in prof.size() - 1:
		var z0: float = prof[i][0]
		var z1: float = prof[i + 1][0]
		var s0: float = prof[i][1]
		var s1: float = prof[i + 1][1]
		for j in n:
			var a: Vector2 = ol[j]
			var b: Vector2 = ol[(j + 1) % n]
			var e := (b - a).normalized()
			var q := [Vector3(a.x * s0, a.y * s0, z0), Vector3(b.x * s0, b.y * s0, z0), Vector3(b.x * s1, b.y * s1, z1), Vector3(a.x * s1, a.y * s1, z1)]
			var nn := Vector3(e.y * (z1 - z0), -e.x * (z1 - z0), -(s1 - s0) * ((a + b) * 0.5).length()).normalized()
			M.face(pt, f, q, (q[0] + q[1] + q[2] + q[3]) * 0.25 - nn * 0.01, rp, side)
	if not o.get("open", false):
		for e in [0, prof.size() - 1]:
			var s: float = prof[e][1]
			var z: float = prof[e][0]
			M.face(pt, f, ol.map(func(v): return Vector3(v.x * s, v.y * s, z)), Vector3(0, 0, z + (0.01 if e == 0 else -0.01)), rp, {"dt": int(o.get("dt", 0))})

static func lathe(pt, f, prof: Array, rp: Array, n := 24, o := {}) -> void:
	stack(pt, f, circ(n, PI / n), prof, rp, o)

## Curved bar: angles a0..a1, radii r0..r1, heights z0..z1.
static func arcbar(pt, f, a0: float, a1: float, r0: float, r1: float, z0: float, z1: float, rp: Array, n := 4, bev := 0.0) -> void:
	var sec := [[r0, z0], [r1 - bev, z0], [r1, z0 + bev], [r1, z1 - bev], [r1 - bev, z1], [r0, z1]] if bev > 0.0 else [[r0, z0], [r1, z0], [r1, z1], [r0, z1]]
	var m := sec.size()
	for i in n:
		var a := lerpf(a0, a1, float(i) / n)
		var b := lerpf(a0, a1, float(i + 1) / n)
		var ref := pol((a + b) * 0.5, (r0 + r1) * 0.5, (z0 + z1) * 0.5)
		for j in m:
			var u: Array = sec[j]
			var v: Array = sec[(j + 1) % m]
			M.face(pt, f, [pol(a, u[0], u[1]), pol(b, u[0], u[1]), pol(b, v[0], v[1]), pol(a, v[0], v[1])], ref, rp, {"edge": false})
	for e in 2:
		var a := a0 if e == 0 else a1
		var ref := pol(lerpf(a0, a1, 0.5), (r0 + r1) * 0.5, (z0 + z1) * 0.5)
		M.face(pt, f, sec.map(func(u): return pol(a, u[0], u[1])), ref, rp, {"edge": false})

# flat marks, all a hair above their surface
static func ring(pt, f, z: float, r0: float, r1: float, a0: float, a1: float, col: Color, n := 6, up := 1.0) -> void:
	for i in n:
		var a := lerpf(a0, a1, float(i) / n)
		var b := lerpf(a0, a1, float(i + 1) / n)
		M.dpoly(pt, f, [pol(a, r0, z), pol(a, r1, z), pol(b, r1, z), pol(b, r0, z)], col, Vector3(0, 0, up))

static func dot(pt, f, c: Vector3, r: float, col: Color, k := 14, n := UP) -> void:
	B.disc(pt, f, c, n, r, col, k)

static func quad(pt, f, c: Vector3, u: Vector3, v: Vector3, col: Color, n := UP) -> void:
	M.dpoly(pt, f, [c - u - v, c + u - v, c + u + v, c - u + v], col, n)

static func band(pt, f, r: float, z0: float, z1: float, a0: float, a1: float, col: Color, n := 3) -> void:   # mark on an upright round wall
	for i in n:
		var a := lerpf(a0, a1, float(i) / n)
		var b := lerpf(a0, a1, float(i + 1) / n)
		M.dpoly(pt, f, [pol(a, r, z0), pol(b, r, z0), pol(b, r, z1), pol(a, r, z1)], col, pol((a + b) * 0.5, 1.0))

static func h01(i: float) -> float:
	return fposmod(sin(i * 12.9898 + 4.1) * 43758.5453, 1.0)

static func chips(pt, f, z: float, r: float, seed: float, n := 7) -> void:   # bright worn spots on a round lid edge
	for i in n:
		var a := TAU * h01(seed + i * 3.1)
		var l := 0.05 + 0.16 * h01(seed + i * 7.7)
		M.dline(pt, f, pol(a, r, z), pol(a + l, r, z), B.CHIP.darkened(0.35 * h01(seed + i)), UP)

## Colour of a light: 0 = a dark tinted lens (still tells the type), 1 = full on.
static func lamp(c: Color, v: float) -> Color:
	return c.darkened(0.62).lerp(c, clampf(v, 0.0, 1.0))

static func hot(c: Color, v: float) -> Color:
	return lamp(c, v).lerp(c.lerp(Color.WHITE, 0.75), clampf(v * 2.6 - 1.6, 0.0, 1.0))

static func glow(pt, x: Transform3D, z: float, r: float, c: Color, a: float) -> void:   # light spilling over a lid: lies flat above it, so it is never cut by the body
	if a > 0.004:
		for i in 9:
			B.disc(pt, R._T(), x * Vector3(0, 0, z + 0.0002 * i), x.basis.z, r * (1.0 - 0.10 * i), Color(c.r, c.g, c.b, minf(a * 0.17, 0.2)), 26)

static func halo(pt, x: Transform3D, p: Vector3, r: float, c: Color, a: float) -> void:   # soft bloom
	if a > 0.004:
		for i in 7:   # many faint layers: no visible rim
			R.puff(pt, x * p, r * (1.0 - 0.13 * i), Color(c.r, c.g, c.b, minf(a * 0.30, 0.2)))

# ---------------------------------------------------------------- the rail on the lower back
const TILT := 0.16
static func _dock(i: int) -> Transform3D:   # dock in the pelvis frame: origin on the magnet face, x up, z out of the back
	var s := float(i - 1)
	var a := 0.10 * s
	var n := Vector3(-cos(a) * cos(TILT), sin(a) * cos(TILT), sin(TILT))
	return X({"p": Vector3(-0.139 - 0.006 * absf(s), 0.125 * s, 0.142), "x": UP, "z": n})

static func _pel(p: Dictionary) -> Transform3D:
	var f: Dictionary = R.frames(p).pelvis
	return Transform3D(Basis(B.bd(f, Vector3(1, 0, 0)), B.bd(f, Vector3(0, 1, 0)), B.bd(f, UP)), f.pos)

static func dock(p: Dictionary, i: int, out := 0.0) -> Dictionary:
	return to_item(_pel(p) * _dock(i) * at(Vector3(0, 0, HB + out)))

static func on(point: Vector3, normal: Vector3, up := UP) -> Dictionary:
	var n := normal.normalized()
	return {"p": point + n * HB, "x": up if absf(up.normalized().dot(n)) < 0.99 else Vector3(1, 0, 0), "z": n}

static func hold(it, dir: Vector3, curl := 0.62) -> Dictionary:
	var x := X(it)
	var z := x.basis.z
	var d := (dir - z * dir.dot(z)).normalized()
	return {"p": x.origin + z * 0.0345 - d * 0.050, "x": d, "z": z, "curl": curl}

static func palm(it, dir: Vector3, curl := 0.22) -> Dictionary:
	var x := X(it)
	var z := x.basis.z
	var d := (dir - z * dir.dot(z)).normalized()
	return {"p": x.origin - z * 0.0355 - d * 0.098, "x": d, "z": -z, "curl": curl}

static func mount(S: Array, T: Dictionary, p: Dictionary, load := ["", "", ""]) -> void:
	if (p.get("hide", []) as Array).has("pelvis"):
		return
	var w: Transform3D = p.get("root", Transform3D.IDENTITY) * (p.get("xf", {}) as Dictionary).get("pelvis", Transform3D.IDENTITY)
	var pel := w * _pel(p)
	var lit := float(p.get("lit", 1.0))
	var pt := M.part(S, 3)
	var f := F(T, pel)
	B.bx(pt, f, -0.128, -0.108, -0.034, 0.034, 0.078, 0.172, B.FR, 0.006)   # spine block on the power cell
	for s: float in [-1.0, 1.0]:                                             # arms bolted to the hip guards
		var o := Vector3(0, s * 0.092, 0)
		M.prism(pt, f, [o + Vector3(-0.038, 0, 0.074), o + Vector3(-0.038, 0, 0.112), o + Vector3(-0.092, 0, 0.160), o + Vector3(-0.134, 0, 0.166), o + Vector3(-0.134, 0, 0.122), o + Vector3(-0.098, 0, 0.112), o + Vector3(-0.066, 0, 0.074)], Vector3(0, s * 0.017, 0), B.PL)
		B.rod(pt, f, Vector3(-0.056, s * 0.088, 0.092), Vector3(-0.056, s * 0.114, 0.092), 0.0095, B.ST, 10)
		B.disc(pt, f, Vector3(-0.056, s * 0.1145, 0.092), Vector3(0, s, 0), 0.0045, B.SEAM, 8)
		M.dline(pt, f, Vector3(-0.092, s * 0.1095, 0.158), Vector3(-0.042, s * 0.1095, 0.112), B.PH[4], Vector3(0, s, 0))
		var a := _dock(1) * Vector3(0, s * 0.063, -0.010)                    # hinge knuckles between the plates
		var u := _dock(1).basis.x
		B.rod(pt, f, a - u * 0.026, a + u * 0.026, 0.0085, B.PH, 8)
		B.rod(pt, f, a - u * 0.031, a + u * 0.031, 0.0045, B.ST, 6)
	for i in 3:
		var dx := pel * _dock(i)
		var l = load[i] if i < load.size() else ""
		var ld: Dictionary = l if l is Dictionary else {"type": String(l)}
		_dockplate(S, T, dx, String(ld.type) != "", lit)
		if String(ld.type) != "":
			charge(S, T, dx * at(Vector3(0, 0, HB)), ld.type, ld.merged({"lit": lit}))

static func _dockplate(S: Array, T: Dictionary, x: Transform3D, full: bool, lit: float) -> void:
	var pt := M.part(S, 3)
	var f := F(T, x)
	var pts := [Vector2(0.040, -0.030), Vector2(0.040, 0.030), Vector2(0.026, 0.056), Vector2(-0.026, 0.056), Vector2(-0.040, 0.030), Vector2(-0.040, -0.030), Vector2(-0.026, -0.056), Vector2(0.026, -0.056)]
	stack(pt, f, pts, [[-0.016, 0.92], [-0.013, 1.0], [-0.0075, 1.0], [-0.0055, 0.955]], B.PL)
	lathe(pt, f, [[-0.006, 0.0465], [-0.002, 0.0465], [-0.0006, 0.0445]], B.PH, 24)
	dot(pt, f, Vector3(0, 0, -0.0002), 0.0415, B.SEAM, 24)   # cup: dark well, four magnet arcs, contact pins
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		ring(pt, f, 0.0001, 0.0290, 0.0385, a - 0.62, a + 0.62, B.ST[2], 5)
		ring(pt, f, 0.0003, 0.0365, 0.0385, a - 0.62, a + 0.62, B.ST[4], 5)
	ring(pt, f, 0.0001, 0.0165, 0.0185, 0.0, TAU, B.PH[3], 18)
	for i in 3:
		dot(pt, f, pol(TAU * i / 3.0, 0.0085, 0.0003), 0.0030, Color8(190, 160, 96), 8)
	for s: float in [-1.0, 1.0]:
		dot(pt, f, Vector3(0.0, s * 0.0505, -0.0050), 0.0030, B.CHIP.darkened(0.3), 7)
	var q := M.part(S, 3)   # spring latch over the top rim, carries the status light
	B.bx(q, f, 0.038, 0.076, -0.0125, 0.0125, -0.013, -0.004, B.PL, 0.003)
	M.prism(q, f, [Vector3(0.0655, -0.0125, -0.006), Vector3(0.0765, -0.0125, -0.006), Vector3(0.0765, -0.0125, 0.0125), Vector3(0.0725, -0.0125, 0.0165), Vector3(0.0655, -0.0125, 0.0165)], Vector3(0, 0.025, 0), B.PH)
	var v := (1.0 if full else 0.0) * lit
	quad(q, f, Vector3(0.0700, 0, 0.0170), Vector3(0.0022, 0, 0), Vector3(0, 0.0088, 0), Color8(44, 14, 13).lerp(RED, v))
	quad(q, f, Vector3(0.0770, 0, 0.0050), Vector3(0, 0.0088, 0), Vector3(0, 0, 0.0028), Color8(44, 14, 13).lerp(RED, v), Vector3(1, 0, 0))
	if v > 0.4:
		halo(q, x, Vector3(0.076, 0, 0.018), 0.014, RED, 0.16 * v)

# ---------------------------------------------------------------- charges
static func charge(S: Array, T: Dictionary, it, type: String, opts := {}) -> void:
	var x: Transform3D = (opts.get("root", Transform3D.IDENTITY) as Transform3D) * X(it)
	if type == "seeker":
		var o := opts.duplicate()
		o.erase("root")
		o["drive"] = float(opts.get("armed", 0.0))
		seeker(S, T, x, o)
		return
	var pt := M.part(S, 6)
	var f := F(T, x)
	var a := float(opts.get("armed", 0.0))
	var v := float(opts.get("lit", 1.0)) * lerpf(0.54 if type == "frag" else 0.72, 1.0, a)   # carried charges keep a low light: it is how you tell them apart at game size
	lathe(pt, f, [[-0.0175, 0.0415], [-0.0130, 0.0430]], B.FR, 24)   # shared: magnet ring underneath, pull lip at -x
	ring(pt, f, -0.0177, 0.0335, 0.0405, 0.0, TAU, B.ST[3], 24, -1.0)
	dot(pt, f, Vector3(0, 0, -0.0177), 0.0330, B.SEAM, 20, -UP)
	for i in 4:
		ring(pt, f, -0.0179, 0.0190, 0.0300, TAU * i / 4.0 + 0.12, TAU * (i + 1) / 4.0 - 0.12, B.ST[2], 5, -1.0)
	var lr: float = {"frag": 0.0645, "breach": 0.0590, "emp": 0.0645, "smoke": 0.0610, "thermite": 0.0455}[type]
	M.prism(pt, f, [Vector3(-lr, -0.0085, -0.0015), Vector3(-lr, 0.0085, -0.0015), Vector3(-lr + 0.010, 0.0130, -0.0015), Vector3(-lr + 0.010, -0.0130, -0.0015)], Vector3(0, 0, -0.0100), B.PH)
	match type:
		"frag": _frag(S, T, pt, f, x, a, v)
		"breach": _breach(S, T, pt, f, x, a, v, float(opts.get("stuck", 0.0)))
		"emp": _emp(S, T, pt, f, x, a, v, float(opts.get("t", 0.0)))
		"smoke": _smoke(S, T, pt, f, x, a, v)
		"thermite": _thermite(S, T, pt, f, x, a, v, opts)

static func _frag(S, T, pt, f, x: Transform3D, a: float, v: float) -> void:   # toothed ring, red
	var ol := []
	for i in 12:
		var c := TAU * i / 12.0
		for q in [[-0.200, 0.0550], [-0.170, 0.0620], [0.170, 0.0620], [0.200, 0.0550]]:
			ol.append(Vector2.from_angle(c + q[0]) * float(q[1]))
	stack(pt, f, ol, [[-0.0135, 0.95], [-0.0115, 1.0], [-0.0035, 1.0], [-0.0022, 0.955]], B.PL)
	stack(pt, f, ol, [[-0.0012, 0.955], [0.0001, 1.0], [0.0062, 1.0], [0.0085, 0.95]], B.PL)
	lathe(pt, f, [[0.0080, 0.0475], [0.0125, 0.0465], [0.0145, 0.0435]], B.PH, 24)
	ring(pt, f, 0.0148, 0.0275, 0.0400, 0.0, TAU, B.SEAM, 24)
	for i in 6:
		var c := TAU * (i + 0.5) / 6.0
		ring(pt, f, 0.0151, 0.0290, 0.0385, c - 0.42, c + 0.42, lamp(RED, v), 4)
		ring(pt, f, 0.0153, 0.0322, 0.0353, c - 0.36, c + 0.36, hot(RED, v), 4)
	chips(pt, f, 0.0149, 0.0432, 3.0)
	var h := x * at(Vector3(0, 0, 0.0060 * a)) * rz(0.785 * a)   # arming hub: turns 45 degrees and rises
	var fh := F(T, h)
	var q := M.part(S, 6)
	stack(q, fh, circ(8, PI / 8), [[0.0080, 0.0225], [0.0172, 0.0225], [0.0190, 0.0200]], B.PH)
	dot(q, fh, Vector3(0, 0, 0.0193), 0.0125, B.SEAM, 14)
	quad(q, fh, Vector3(0, 0, 0.0195), Vector3(0.0090, 0, 0), Vector3(0, 0.0024, 0), lamp(RED, v))   # one bar: lies along = safe, turned = live
	quad(q, fh, Vector3(0, 0, 0.0197), Vector3(0.0078, 0, 0), Vector3(0, 0.0012, 0), hot(RED, v))
	if a > 0.05:
		band(q, F(T, x), 0.0228, 0.0149, 0.0149 + 0.0055 * a, 0.0, TAU, hot(RED, v), 16)
		glow(q, x, 0.0280, 0.060, RED, 0.12 * v * a)

static func _breach(S, T, pt, f, x: Transform3D, a: float, v: float, k: float) -> void:   # square slab, amber X, corner claws
	var h := 0.0515
	var c := 0.0145
	var ol := [Vector2(h, -h + c), Vector2(h, h - c), Vector2(h - c, h), Vector2(-h + c, h), Vector2(-h, h - c), Vector2(-h, -h + c), Vector2(-h + c, -h), Vector2(h - c, -h)]
	stack(pt, f, ol, [[-0.0140, 0.93], [-0.0115, 1.0], [0.0030, 1.0], [0.0060, 0.94]], B.PL)
	stack(pt, f, ol, [[0.0058, 0.80], [0.0105, 0.77], [0.0125, 0.72]], B.PH)
	for i in 4:   # edge plates between the claws, with two slots
		var fr := F(T, x * rz(TAU * i / 4.0))
		M.prism(pt, fr, [Vector3(h + 0.003, -0.020, -0.0095), Vector3(h + 0.003, 0.020, -0.0095), Vector3(h - 0.001, 0.024, -0.0095), Vector3(h - 0.001, -0.024, -0.0095)], Vector3(0, 0, 0.011), B.PH)
		for s: float in [-1.0, 1.0]:
			quad(pt, fr, Vector3(h + 0.0034, s * 0.010, -0.004), Vector3(0, 0.0070, 0), Vector3(0, 0, 0.0014), B.SEAM, Vector3(1, 0, 0))
	for i in 4:   # the X
		var c2 := PI / 4 + TAU * i / 4.0
		var u := pol(c2, 1.0)
		var w := pol(c2 + PI / 2, 1.0)
		quad(pt, f, u * 0.0290 + UP * 0.0128, u * 0.0135, w * 0.0092, B.SEAM)
		quad(pt, f, u * 0.0290 + UP * 0.0131, u * 0.0122, w * 0.0076, lamp(AMBER, v))
		quad(pt, f, u * 0.0290 + UP * 0.0133, u * 0.0112, w * 0.0036, hot(AMBER, v))
	var q := M.part(S, 6)
	var hub := x * at(Vector3(0, 0, 0.0045 * a)) * rz(PI / 4 * a)
	var fh := F(T, hub)
	stack(q, fh, circ(4, PI / 4), [[0.0100, 0.0190], [0.0165, 0.0190], [0.0182, 0.0165]], B.PH)
	dot(q, fh, Vector3(0, 0, 0.0185), 0.0070, B.SEAM, 12)
	dot(q, fh, Vector3(0, 0, 0.0187), 0.0050, hot(AMBER, v), 10)
	if a > 0.05:
		glow(q, x, 0.0240, 0.062, AMBER, 0.11 * v * a)
	for i in 4:   # corner claws: folded over the corner, swing out and down to bite the wall
		var hinge := x * rz(PI / 4 + TAU * i / 4.0) * at(Vector3(0.0560, 0, 0.0045))
		var fg := F(T, hinge * at(Vector3.ZERO, Basis(Vector3(0, 1, 0), lerpf(-PI, 0.85, k))))
		var j := M.part(S, 6)
		B.rod(j, F(T, hinge), Vector3(0, -0.0095, 0), Vector3(0, 0.0095, 0), 0.0045, B.ST, 8)
		M.prism(j, fg, [Vector3(-0.002, -0.0065, -0.0042), Vector3(0.0170, -0.0065, -0.0036), Vector3(0.0290, -0.0065, 0.0030), Vector3(0.0170, -0.0065, 0.0018), Vector3(-0.002, -0.0065, 0.0022)], Vector3(0, 0.0130, 0), B.PH)

static func _emp(S, T, pt, f, x: Transform3D, a: float, v: float, t: float) -> void:   # open ring, floating core, blue-white
	lathe(pt, f, [[-0.0140, 0.0345], [-0.0140, 0.0560], [-0.0110, 0.0605], [0.0080, 0.0605], [0.0125, 0.0560], [0.0125, 0.0375], [0.0095, 0.0345], [-0.0140, 0.0345]], B.PL, 24, {"open": true})
	for i in 12:   # black windings with a copper edge
		var c := TAU * (i + 0.5) / 12.0
		arcbar(pt, f, c - 0.185, c + 0.185, 0.0370, 0.0600, 0.0060, 0.0142, B.PH if i % 3 == 0 else B.PL, 2, 0.0035)
		arcbar(pt, f, c - 0.185, c + 0.185, 0.0570, 0.0618, -0.0120, 0.0100, B.PH if i % 3 == 0 else B.PL, 2, 0.0010)
		if i % 3 != 0:
			for e: float in [-0.095, 0.0, 0.095]:
				ring(pt, f, 0.0144, 0.0385, 0.0560, c + e - 0.013, c + e + 0.013, COP[3], 1)
	for i in 12:   # light in the gaps
		var c := TAU * i / 12.0
		ring(pt, f, 0.0128, 0.0375, 0.0590, c - 0.076, c + 0.076, lamp(ICE, v), 1)
		ring(pt, f, 0.0130, 0.0400, 0.0565, c - 0.045, c + 0.045, hot(ICE, v), 1)
		band(pt, f, 0.0609, -0.0110, 0.0080, c - 0.074, c + 0.074, lamp(ICE, v * 0.9), 1)
	ring(pt, f, 0.0129, 0.0352, 0.0372, 0.0, TAU, lamp(ICE, v), 24)
	var q := M.part(S, 6)
	lathe(q, f, [[-0.0140, 0.0300], [-0.0105, 0.0300]], B.FR, 16)
	for i in 3:   # spokes
		B.bx(q, F(T, x * rz(TAU * i / 3.0 + 0.5)), 0.012, 0.037, -0.0032, 0.0032, -0.0100, 0.0020 + 0.004 * a, B.PH, 0.0010)
	var z := 0.0050 * a
	lathe(q, f, [[-0.0105, 0.0120], [0.0040 + z, 0.0165], [0.0090 + z, 0.0165], [0.0125 + z, 0.0125]], B.PH, 16)
	dot(q, f, Vector3(0, 0, 0.0128 + z), 0.0112, B.SEAM, 16)
	dot(q, f, Vector3(0, 0, 0.0130 + z), 0.0098, lamp(ICE, v), 14)
	dot(q, f, Vector3(0, 0, 0.0132 + z), 0.0060, hot(ICE, v), 12)
	if a > 0.05:
		glow(q, x, 0.0240, 0.070, ICE, 0.13 * v * a)
	if a > 0.6:   # small arcs from core to ring
		for i in 3:
			var s := floorf(t * 18.0) + i * 7.0
			var c := TAU * h01(s)
			var p0 := pol(c, 0.0130, 0.0140 + z)
			for j in 4:
				var w := (j + 1) / 4.0
				var p1 := pol(c + (h01(s + j * 3.3) - 0.5) * 0.55, lerpf(0.0130, 0.0440, w), 0.0150 + 0.0070 * sin(PI * w) + 0.004 * h01(s + j))
				M.dline(q, f, p0, p1, Color8(214, 240, 255))
				p0 = p1

static func _smoke(S, T, pt, f, x: Transform3D, a: float, v: float) -> void:   # hexagon can, pale lid that lifts off its vents
	var hex := circ(6, 0.0)
	var ol := []
	for i in 6:
		var p0: Vector2 = hex[i]
		ol.append(p0.lerp(hex[(i + 5) % 6], 0.14))
		ol.append(p0.lerp(hex[(i + 1) % 6], 0.14))
	stack(pt, f, ol, [[-0.0140, 0.0600], [-0.0115, 0.0640], [-0.0010, 0.0640], [0.0015, 0.0610]], B.PL)
	stack(pt, f, ol, [[0.0010, 0.0500], [0.0110 + 0.008 * a, 0.0500]], B.FR)
	for i in 6:
		var fr := F(T, x * rz(TAU * (i + 0.5) / 6.0))
		quad(pt, fr, Vector3(0.0557, 0, -0.0062), Vector3(0, 0.0160, 0), Vector3(0, 0, 0.0016), B.SEAM, Vector3(1, 0, 0))
		if a > 0.05:
			quad(pt, fr, Vector3(0.0438, 0, 0.0085 + 0.004 * a), Vector3(0, 0.0190, 0), Vector3(0, 0, 0.0040 * a), hot(PALE, v), Vector3(1, 0, 0))
	var lid := x * at(Vector3(0, 0, 0.0085 * a))
	var fl := F(T, lid)
	var q := M.part(S, 6)
	stack(q, fl, ol, [[0.0060, 0.0600], [0.0080, 0.0630], [0.0125, 0.0630], [0.0155, 0.0580]], ASH)
	for r: float in [0.0535, 0.0290]:
		for i in 12:
			var u: Vector2 = ol[i] * r
			var w: Vector2 = ol[(i + 1) % 12] * r
			M.dpoly(q, fl, [Vector3(u.x, u.y, 0.0157), Vector3(w.x, w.y, 0.0157), Vector3(w.x * 0.97, w.y * 0.97, 0.0157), Vector3(u.x * 0.97, u.y * 0.97, 0.0157)], ASH[0], UP)
	for i in 6:   # radial slots, wide enough to read as a grille
		var fr := F(T, lid * rz(TAU * (i + 0.5) / 6.0))
		for s: float in [-1.0, 0.0, 1.0]:
			quad(q, fr, Vector3(0.0370 - 0.002 * absf(s), s * 0.0085, 0.0158), Vector3(0.0085 - 0.0022 * absf(s), 0, 0), Vector3(0, 0.0022, 0), B.SEAM)
	lathe(q, fl, [[0.0150, 0.0205], [0.0185, 0.0200], [0.0200, 0.0175]], B.PL, 18)
	dot(q, fl, Vector3(0, 0, 0.0203), 0.0120, B.SEAM, 16)
	ring(q, fl, 0.0205, 0.0062, 0.0105, 0.0, TAU, lamp(PALE, v), 16)
	ring(q, fl, 0.0207, 0.0075, 0.0092, 0.0, TAU, hot(PALE, v), 16)
	if a > 0.05:
		glow(q, x, 0.0260, 0.060, PALE, 0.09 * v * a)

static func _thermite(S, T, pt, f, x: Transform3D, a: float, v: float, o: Dictionary) -> void:   # three lobes round a pale crucible, orange
	var k := float(o.get("stuck", 0.0))
	var b := float(o.get("burn", 0.0))
	var t := float(o.get("t", 0.0))
	var ol := []
	for i in 3:
		var c := TAU * i / 3.0
		for q in [[-0.86, 0.0400], [-0.50, 0.0560], [-0.26, 0.0635], [0.26, 0.0635], [0.50, 0.0560], [0.86, 0.0400]]:
			ol.append(Vector2.from_angle(c + q[0]) * float(q[1]))
	stack(pt, f, ol, [[-0.0140, 0.93], [-0.0115, 1.0], [0.0050, 1.0], [0.0085, 0.92]], B.PL)
	for i in 3:
		var xr := x * rz(TAU * i / 3.0)
		var fr := F(T, xr)
		var lob := [Vector3(0.0585, -0.0120, 0.0122), Vector3(0.0585, 0.0120, 0.0122), Vector3(0.0350, 0.0175, 0.0122), Vector3(0.0350, -0.0175, 0.0122)]
		M.prism(pt, fr, lob, Vector3(0, 0, -0.0042), B.PH)
		for j in 3:   # heat slots, glow with the burn
			var c := lerpf(v * (0.8 - 0.25 * j), 1.0, b)
			quad(pt, fr, Vector3(0.0395 + j * 0.0062, 0, 0.0126), Vector3(0.0018, 0, 0), Vector3(0, 0.0128 - j * 0.0017, 0), hot(FIRE, c))
		var hinge := xr * at(Vector3(0.0610, 0, 0.0000))   # claw at each lobe tip
		var fg := F(T, hinge * at(Vector3.ZERO, Basis(Vector3(0, 1, 0), lerpf(-PI / 2, 0.62, k))))
		var j := M.part(S, 6)
		B.rod(j, F(T, hinge), Vector3(0, -0.0100, 0), Vector3(0, 0.0100, 0), 0.0040, B.ST, 8)
		for s: float in [-1.0, 1.0]:
			M.prism(j, fg, [Vector3(0.0, s * 0.0055 - 0.0020, -0.0028), Vector3(0.0140, s * 0.0055 - 0.0020, -0.0022), Vector3(0.0290, s * 0.0055 - 0.0020, 0.0030), Vector3(0.0130, s * 0.0055 - 0.0020, 0.0022), Vector3(0.0, s * 0.0055 - 0.0020, 0.0028)], Vector3(0, 0.0040, 0), B.ST)
	var q := M.part(S, 6)   # crucible: opens like a valve when armed
	lathe(q, f, [[0.0060, 0.0325], [0.0140, 0.0315], [0.0185, 0.0285], [0.0185, 0.0205], [0.0120, 0.0190]], CER, 20, {"open": true})
	var core := lerpf(v, 1.0, b)
	dot(q, f, Vector3(0, 0, 0.0122), 0.0196, lamp(FIRE, core * 0.8), 20)
	dot(q, f, Vector3(0, 0, 0.0124), 0.0120 + 0.006 * b, hot(FIRE, core), 16)
	if b > 0.0:
		dot(q, f, Vector3(0, 0, 0.0126), 0.0160 * b, Color8(255, 246, 214), 16)
	for e: float in [-1.0, 1.0]:   # two half doors over the well, slide apart when armed
		var g := 0.0036 + 0.0130 * maxf(a, b)
		var d := []
		for i in 9:
			var c := lerpf(-1.0, 1.0, i / 8.0) * acos(clampf(g / 0.0198, 0.0, 1.0))
			d.append(Vector3(sin(c) * 0.0198, e * cos(c) * 0.0198, 0.0172))
		if g < 0.0185:
			M.prism(q, f, d, Vector3(0, 0, -0.0022), B.PH)
	if a > 0.05 and b < 0.05:
		glow(q, x, 0.0240, 0.058, FIRE, 0.12 * v * a)
	if b > 0.0:
		_burn(S, T, x, b, t, o.get("drip", Vector3(0, 0, -1)))

static func _burn(S, T, x: Transform3D, b: float, t: float, down: Vector3) -> void:
	var pt := M.part(S, 8)
	var n := x.basis.z
	var c := x.origin
	var fl := b * (0.86 + 0.14 * sin(t * 61.0) * sin(t * 37.0))
	for i in 14:   # light thrown on the surface round it
		B.disc(pt, R._T(), c + n * (0.0012 - HB + 0.0001 * i), n, 0.26 * fl * (1.0 - 0.055 * i), Color(1.0, 0.50, 0.12, 0.050), 26)
	for i in 10:   # over the charge itself
		B.disc(pt, R._T(), c + n * (0.022 + 0.0003 * i), n, 0.085 * fl * (1.0 - 0.09 * i), Color(1.0, 0.62 + 0.03 * i, 0.22 + 0.06 * i, 0.10), 22)
	for i in 6:   # glare, floats in front
		R.puff(pt, c + n * 0.034, 0.030 * fl * (1.0 - 0.13 * i), Color(1.0, 0.90 + 0.016 * i, 0.62 + 0.06 * i, 0.20))
	for i in 44:   # white-hot spray, short and dense, falling
		var age := t - h01(i * 1.7) * 0.34
		var d := fposmod(age, 0.34)
		var s := floorf(age / 0.34) * 13.0 + i
		var dir := (n * (0.55 + 0.7 * h01(s)) + x.basis.x * (h01(s + 2.2) - 0.5) * 1.7 + x.basis.y * (h01(s + 5.5) - 0.5) * 1.7) * (0.9 + 0.9 * h01(s + 9.0)) * b
		var e := maxf(0.0, d - 0.016)
		var p := c + n * 0.018 + dir * d + Vector3(0, 0, -4.9 * d * d)
		M.dline(pt, T, c + n * 0.018 + dir * e + Vector3(0, 0, -4.9 * e * e), p, Color8(255, 250, 224) if d < 0.09 else (Color8(255, 190, 84) if d < 0.20 else Color8(255, 136, 40)))
	var g := down - n * down.dot(n)   # melt running over the surface below it
	if g.length() > 0.2:
		g = g.normalized()
		var w := n.cross(g)
		for i in 4:
			var s: Vector3 = c - n * (HB - 0.0015) + w * (i - 1.5) * 0.021 + g * 0.040
			var l := b * (0.075 + 0.055 * h01(i + 3.0) + 0.006 * sin(t * 9.0 + i * 2.0))
			var u := w * (0.0058 - 0.0009 * absf(i - 1.5))
			M.dpoly(pt, T, [s - u, s + u, s + u * 0.8 + g * l, s + g * (l + 0.007), s - u * 0.8 + g * l], Color8(240, 122, 24))
			M.dpoly(pt, T, [s - u * 0.55 + n * 0.0006, s + u * 0.55 + n * 0.0006, s + u * 0.45 + g * l * 0.75 + n * 0.0006, s - u * 0.45 + g * l * 0.75 + n * 0.0006], Color8(255, 214, 120))

static func shade(S: Array, c: Vector3, r: float, a := 0.30) -> void:
	var pt := M.part(S, 0)
	for i in 16:
		B.disc(pt, R._T(), Vector3(c.x, c.y, 0.001), UP, r * (1.0 - 0.055 * i), Color(0.03, 0.04, 0.03, a / 11.0), 26)

# ---------------------------------------------------------------- the seeker
## Leg 0 is described folded, in the disc's own frame (hip on +x). Each link is then moved as a rigid body about real pins.
const HIP := Vector3(0.0420, 0, 0)
const KNEE_A := 1.152      # 66 degrees round the ring
const KNEE_R := 0.0500
const TIP_A := -0.436
const TIP_R := 0.0460
const BLADE_Z := -0.0115   # the blade lies this far under the upper leg

static func six(a: float) -> float:   # nearest ring angle where the legs sit evenly
	return roundf(a / (TAU / 6.0)) * TAU / 6.0

static func leg_angle(i: int) -> float:
	return deg_to_rad(30.0 + 60.0 * i)

static func seeker(S: Array, T: Dictionary, it, o := {}) -> void:
	var rt: Transform3D = o.get("root", Transform3D.IDENTITY)
	var x := rt * X(it)
	var op := clampf(float(o.get("open", 0.0)), 0.0, 1.0)
	var lit := float(o.get("lit", 1.0))
	var drive := float(o.get("drive", op)) * lit
	var pt := M.part(S, 6)
	var f := F(T, x)
	var rx := x * rz(float(o.get("spin", 0.0)))
	var fr := F(T, rx)
	# the core: stays level, never turns with the ring
	lathe(pt, f, [[-0.0175, 0.0285], [-0.0140, 0.0300], [-0.0140, 0.0318], [0.0115, 0.0318], [0.0150, 0.0290]], B.PL, 24)
	dot(pt, f, Vector3(0, 0, -0.0177), 0.0235, B.SEAM, 20, -UP)
	for i in 4:
		ring(pt, f, -0.0179, 0.0130, 0.0215, TAU * i / 4.0 + 0.16, TAU * (i + 1) / 4.0 - 0.16, B.ST[2], 5, -1.0)
	for s: float in [-1.0, 1.0]:   # level fins beside the eye: the horizon of the gyro
		B.bx(pt, f, -0.0215, 0.0150, s * 0.0195 - 0.0028, s * 0.0195 + 0.0028, 0.0140, 0.0172, B.PH, 0.0008)
	for i in 3:
		quad(pt, f, Vector3(-0.0225 + i * 0.0045, 0, 0.0153), Vector3(0.0011, 0, 0), Vector3(0, 0.0105, 0), B.SEAM)
	chips(pt, f, 0.0152, 0.0288, 11.0, 5)
	# the hip ring: turns with the tyre
	lathe(pt, fr, [[-0.0060, 0.0345], [-0.0060, 0.0400], [0.0085, 0.0400], [0.0085, 0.0345], [-0.0060, 0.0345]], B.FR, 24, {"open": true})
	var ol := []
	for i in 6:   # cover plate, notched over every hip so the hinge shows and the leg can rise through it
		var c := leg_angle(i)
		for q in [[-0.30, 0.0515], [-0.235, 0.0375], [0.235, 0.0375], [0.30, 0.0515], [0.52, 0.0520]]:
			ol.append(Vector2.from_angle(c + q[0]) * float(q[1]))
	_annulus(pt, fr, ol, 0.0345, 0.0088, 0.0132, B.PH)
	ring(pt, f, 0.0100, 0.0316, 0.0346, 0.0, TAU, lamp(RED, drive), 30)
	ring(pt, f, -0.0138, 0.0302, 0.0318, 0.0, TAU, lamp(RED, drive), 30, -1.0)
	for i in 6:
		var a := leg_angle(i) + deg_to_rad(30.0)
		dot(pt, fr, pol(a, 0.0430, 0.0135), 0.0022, B.SEAM, 8)
		M.dline(pt, fr, pol(a - 0.20, 0.0500, 0.0135), pol(a + 0.20, 0.0500, 0.0135), B.CHIP.darkened(0.15 + 0.4 * h01(i * 5.0)), UP)
	var feet: Array = o.get("feet", [])
	if feet.is_empty() and op > 0.0:
		feet = stance(it, 0.050)
	for i in 6:
		_leg(S, T, rx * rz(leg_angle(i)), rt * (feet[i] as Vector3) if op > 0.0 else Vector3.ZERO, op)
	# the eye: flush in the lid, lifts on its yoke and tips forward to look ahead
	var e := smoothstep(0.0, 1.0, float(o.get("eye", op)))
	var g := M.part(S, 6)
	var piv := x * at(Vector3(0.0040, 0, 0.0135 + 0.0115 * e)) * rz(float(o.get("look", 0.0)) * e)
	var ex := piv * at(Vector3.ZERO, Basis(Vector3(0, 1, 0), 1.25 * e))
	var fe := F(T, ex)
	if e > 0.02:
		for s: float in [-1.0, 1.0]:
			B.rod(g, F(T, piv), Vector3(-0.004, s * 0.0130, -0.0125 * e), Vector3(0, s * 0.0130, 0), 0.0024, B.ST, 6)
		B.rod(g, F(T, piv), Vector3(0, -0.0150, 0), Vector3(0, 0.0150, 0), 0.0028, B.ST, 6)
	lathe(g, fe, [[-0.0080, 0.0080], [-0.0040, 0.0112], [0.0040, 0.0118], [0.0055, 0.0108]], B.PH, 16)
	dot(g, fe, Vector3(0, 0, 0.0058), 0.0100, B.SEAM, 16)
	dot(g, fe, Vector3(0, 0, 0.0061), 0.0082, lamp(RED, lit * 1.2), 16)
	dot(g, fe, Vector3(0, 0, 0.0064), 0.0044, B.HOT if lit > 0.5 else lamp(RED, lit), 12)
	halo(g, ex, Vector3(0, 0, 0.010), 0.030, RED, 0.16 * lit)

static func _annulus(pt, f, ol: Array, r0: float, z0: float, z1: float, rp: Array) -> void:
	var n := ol.size()
	for j in n:
		var a: Vector2 = ol[j]
		var b: Vector2 = ol[(j + 1) % n]
		var ia := a.normalized() * r0
		var ib := b.normalized() * r0
		var a2 := a * 0.975
		var b2 := b * 0.975
		var no := {"edge": false}
		M.face(pt, f, [Vector3(ia.x, ia.y, z1), Vector3(ib.x, ib.y, z1), Vector3(b2.x, b2.y, z1), Vector3(a2.x, a2.y, z1)], Vector3(a.x, a.y, z0 - 0.01), rp, no)
		M.face(pt, f, [Vector3(ia.x, ia.y, z0), Vector3(ib.x, ib.y, z0), Vector3(b.x, b.y, z0), Vector3(a.x, a.y, z0)], Vector3(a.x, a.y, z1 + 0.01), rp, no)
		var m := (a + b) * 0.5
		var e := (b - a).normalized()
		M.face(pt, f, [Vector3(a.x, a.y, z0), Vector3(b.x, b.y, z0), Vector3(b2.x, b2.y, z1), Vector3(a2.x, a2.y, z1)], Vector3(m.x - e.y * 0.01, m.y + e.x * 0.01, (z0 + z1) * 0.5), rp, no)

## One leg. h = the leg's own disc frame (hip on +x), toe = where the tip must be, op = how far unfolded.
static func _leg(S: Array, T: Dictionary, h: Transform3D, toe: Vector3, op: float) -> void:
	var knee := pol(KNEE_A, KNEE_R)
	var tip := pol(TIP_A, TIP_R)
	var l1 := HIP.distance_to(knee)
	var l2 := knee.distance_to(tip)
	var psi0 := atan2(knee.y - HIP.y, knee.x - HIP.x)
	var kap0 := fposmod(atan2(tip.y - knee.y, tip.x - knee.x) - psi0, TAU)
	var psi := psi0
	var lift := 0.0
	var roll := 0.0
	var kap := kap0
	if op > 0.0:
		var d := h.affine_inverse() * toe - HIP
		var hd := maxf(0.02, Vector2(d.x, d.y).length())
		var ps := atan2(d.y, d.x) + asin(clampf(-BLADE_Z / hd, -0.5, 0.5))
		var n := clampf(Vector2(hd, d.z).length(), 0.025, (l1 + l2) * 0.995)
		var li := atan2(d.z, hd) + acos(clampf((l1 * l1 + n * n - l2 * l2) / (2.0 * l1 * n), -1.0, 1.0))
		var ka := PI - acos(clampf((l1 * l1 + l2 * l2 - n * n) / (2.0 * l1 * l2), -1.0, 1.0))
		# order of the unfolding: the ring sixth swings out, then the leg twists, rises, and the blade drops
		psi = lerpf(psi0, ps, smoothstep(0.0, 0.60, op))
		roll = lerpf(0.0, -PI / 2, smoothstep(0.28, 0.72, op))
		lift = lerpf(0.0, li, smoothstep(0.22, 0.85, op))
		kap = lerpf(kap0, ka, smoothstep(0.30, 1.0, op))
	var c0 := at(HIP) * rz(psi0)
	var c := at(HIP) * rz(psi) * at(Vector3.ZERO, Basis(Vector3(0, 1, 0), -lift)) * at(Vector3.ZERO, Basis(Vector3(1, 0, 0), roll))
	var k := at(Vector3(l1, 0, 0))
	var up := h * c * c0.affine_inverse()                                          # upper leg = a sixth of the grip ring
	var lo := h * (c * k * rz(kap)) * (c0 * k * rz(kap0)).affine_inverse()         # blade
	var pt := M.part(S, 6)
	var f := F(T, up)
	var fh := F(T, h)
	B.rod(pt, fh, HIP + Vector3(0, 0, -0.0060), HIP + Vector3(0, 0, 0.0085), 0.0052, B.ST, 10)   # hip barrel, stays on the ring
	dot(pt, fh, HIP + Vector3(0, 0, 0.0088), 0.0026, B.SEAM, 8)
	var a0 := KNEE_A - TAU / 6.0 + 0.012
	var a1 := KNEE_A - 0.012
	arcbar(pt, f, a0, a1, 0.0545, 0.0610, -0.0118, 0.0118, B.FR, 5, 0.0035)          # rubber
	arcbar(pt, f, a0 + 0.05, a1 - 0.05, 0.0528, 0.0560, -0.0090, 0.0126, B.PL, 5)    # rim
	for i in 5:   # lugs
		var a := lerpf(a0, a1, (i + 0.5) / 5.0)
		arcbar(pt, f, a - 0.055, a + 0.055, 0.0595, TYRE, -0.0095, 0.0095, B.PL, 1, 0.0014)
	ring(pt, f, 0.0128, 0.0533, 0.0552, a0 + 0.07, a1 - 0.07, B.ST[3], 5)
	M.prism(pt, f, [HIP + Vector3(-0.0010, -0.0045, 0.0050), HIP + Vector3(0.0065, 0.0030, 0.0050), pol(0.52, 0.0545, 0.0050), pol(KNEE_A, 0.0548, 0.0050), pol(KNEE_A + 0.05, 0.0465, 0.0050), pol(0.60, 0.0478, 0.0050), HIP + Vector3(-0.0030, 0.0070, 0.0050)], Vector3(0, 0, -0.0095), B.PH)
	B.rod(pt, f, knee + Vector3(0, 0, BLADE_Z - 0.0010), knee + Vector3(0, 0, 0.0078), 0.0043, B.ST, 10)   # knee pin
	# blade: a thin, slightly curved sickle that clears the core when folded; bright cutting edge, needle toe
	var q := M.part(S, 6)
	var g := F(T, lo)
	var ch := tip - knee
	var out_n := pol((KNEE_A + TIP_A) * 0.5, 1.0)
	var pts := []
	for i in 8:
		var s := i / 7.0
		var c1 := knee + ch * s + out_n * 0.0075 * 4.0 * s * (1.0 - s) + UP * lerpf(-0.0076, BLADE_Z, s)
		var w := 0.0050 * pow(1.0 - s, 0.75) + 0.0004
		if i == 0:
			w = 0.0040
		pts.append([c1 + out_n * w, c1 - out_n * w])
	var dn := Vector3(0, 0, -0.0028)
	for i in 7:
		var a: Vector3 = pts[i][0]
		var b2: Vector3 = pts[i + 1][0]
		var c2: Vector3 = pts[i + 1][1]
		var d2: Vector3 = pts[i][1]
		var ref := (a + b2 + c2 + d2) * 0.25 + dn * 0.5
		var no := {"edge": false}
		M.face(q, g, [a, b2, c2, d2], ref, B.GN, no)
		M.face(q, g, [a + dn, b2 + dn, c2 + dn, d2 + dn], ref, B.GN, no)
		M.face(q, g, [a, b2, b2 + dn, a + dn], ref, B.ST, no)
		M.face(q, g, [d2, c2, c2 + dn, d2 + dn], ref, B.GN, no)
		var e0 := out_n * (0.0018 * (1.0 - i / 7.0) + 0.0003)
		var e1 := out_n * (0.0018 * (1.0 - (i + 1) / 7.0) + 0.0003)
		for z: Vector3 in [UP * 0.0003, dn - UP * 0.0003]:
			M.dpoly(q, g, [a + z, b2 + z, b2 - e1 + z, a - e0 + z], B.ST[4], Vector3(0, 0, signf(z.z)))
	M.face(q, g, [pts[0][0], pts[0][1], pts[0][1] + dn, pts[0][0] + dn], knee + ch * 0.1, B.GN, {"edge": false})

static func roll_item(contact: Vector3, dir: Vector3, side := 1.0, lean := 0.0, n := UP) -> Dictionary:
	var d := dir.normalized()
	return {"p": contact + n.rotated(d, lean) * TYRE, "x": d, "z": (n.cross(d) * side).rotated(d, lean)}

static func seeker_roll(S: Array, T: Dictionary, contact: Vector3, dir: Vector3, spin: float, o := {}) -> void:
	var side := float(o.get("side", 1.0))
	var q := {"drive": 1.0, "eye": 0.0}.merged(o, true)
	q["spin"] = spin * side
	seeker(S, T, roll_item(contact, dir, side, float(o.get("lean", 0.0)), o.get("n", UP)), q)

static func seeker_spider(S: Array, T: Dictionary, it, feet: Array, o := {}) -> void:
	var q := {"open": 1.0}.merged(o, true)
	q["feet"] = feet
	seeker(S, T, it, q)

static func stand(point: Vector3, normal: Vector3, fwd: Vector3, h := 0.050) -> Dictionary:
	var n := normal.normalized()
	return {"p": point + n * h, "x": (fwd - n * fwd.dot(n)).normalized(), "z": n}

static func home(i: int, spread := 0.122) -> Vector3:   # resting toe, from the point under the belly
	return pol(deg_to_rad([38.0, 92.0, 143.0, -143.0, -92.0, -38.0][i]), spread * [1.06, 0.98, 1.04, 1.04, 0.98, 1.06][i])

static func stance(it, h := 0.050, spread := 0.122, proj := Callable()) -> Array:
	var x := X(it)
	var o := []
	for i in 6:
		var p: Vector3 = x * (home(i, spread) - UP * h)
		o.append(proj.call(p) if proj.is_valid() else p)
	return o

static func skitter(ride: Callable, t: float, cyc := 0.10, h := 0.050, proj := Callable()) -> Array:
	var o := []
	for i in 6:
		var off := (0.5 if i % 2 == 1 else 0.0) + 0.03 * i   # two tripods; a hair of ripple keeps it alive
		var ph := t / cyc + off
		var n := floorf(ph)
		var u := ph - n
		var plant := func(m: float) -> Vector3:   # where toe i stands during step m: its home at the middle of that step
			var p: Vector3 = X(ride.call((m + 0.27 - off) * cyc)) * (home(i) - UP * h)
			return proj.call(p) if proj.is_valid() else p
		var a: Vector3 = plant.call(n)
		if u < 0.54:
			o.append(a)
		else:
			var b: Vector3 = plant.call(n + 1.0)
			var w := smoothstep(0.0, 1.0, (u - 0.54) / 0.46)
			o.append(a.lerp(b, w) + X(ride.call(t)).basis.z * 0.026 * sin(PI * w) * minf(1.0, a.distance_to(b) / 0.015))
	return o

static func latch(point: Vector3, normal: Vector3, up: Vector3, u := 1.0, proj := Callable()) -> Array:
	var e := 1.0 - pow(1.0 - clampf(u, 0.0, 1.0), 3.0)
	var h := lerpf(0.048, 0.0225, e)
	var it := stand(point, normal, up, h)
	return [it, stance(it, h, lerpf(0.128, 0.104, e), proj)]

static func leap(a: Dictionary, b: Dictionary, u: float, rise := 0.25, toes_a := [], toes_b := []) -> Array:
	var w := clampf(u, 0.0, 1.0)
	var xa := X(a)
	var xb := X(b)
	var it := Transform3D(xa.basis.orthonormalized().slerp(xb.basis.orthonormalized(), smoothstep(0.10, 0.92, w)), xa.origin.lerp(xb.origin, w) + UP * 4.0 * rise * w * (1.0 - w))
	var from: Array = toes_a if not toes_a.is_empty() else stance(a)
	var to: Array = toes_b if not toes_b.is_empty() else stance(b)
	var o := []
	for i in 6:
		var hm := home(i)
		var trail := it * Vector3(hm.x * 0.62 - 0.050, hm.y * 0.62, -0.058)     # swept back, thin arrow shape
		var claw := it * Vector3(hm.x * 1.02, hm.y * 1.02, -0.052)              # thrown open, toes first
		var q := (from[i] as Vector3).lerp(trail, smoothstep(0.0, 0.16, w)).lerp(claw, smoothstep(0.55, 1.0, w))
		o.append(q.lerp(to[i], smoothstep(0.88, 1.0, w)))
	return [to_item(it), o]

## For stance / latch / skitter: pulls toe points onto a round pole (through c, along ax, radius r).
static func post(c: Vector3, ax: Vector3, r: float) -> Callable:
	return func(p: Vector3) -> Vector3:
		var foot := c + ax.normalized() * (p - c).dot(ax.normalized())
		return foot + (p - foot).normalized() * r

static func beep(t: float, total: float) -> float:
	if t < 0.0 or t > total - 0.12:
		return 1.0
	var u := t / total
	return 1.0 if fposmod(total * 3.0 * (u + 1.6 * u * u * u), 1.0) < 0.45 else 0.12
