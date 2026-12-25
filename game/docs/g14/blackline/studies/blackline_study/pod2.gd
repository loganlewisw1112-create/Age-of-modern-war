extends RefCounted
## POD2: drop pod for TWO Blacklines, curled up face to face inside each other. 2.15 m nose to tail, 1.29 m across; fits dropship2.gd PODL 2.15 / PODR 0.65.
##
## Axes: x forward, y right, z up, metres. LANDED origin = ground level on the pod axis, nose 0.44 m in the ground. The two ways out are -x (robot 0) and +x (robot 1).
## In the ship:   P.build(S, T, P.CARRIED.merged({"X": D.pod_slot(i, drop) * P.HANG}))      (HANG puts the origin on the nose tip)
##                robots: p = P.fold_pose(which, 0.0); p.root = D.pod_slot(i, drop) * P.HANG * p.root
## Claws: steel ring BAND_R at heights BAND_Z0..BAND_Z1 above the landed origin = 1.57..1.65 m above the nose tip.
##
## build(S, T, p)   p = any of:
##   open    0 shut .. 1 all four petals on the ground. Two are the ways out; the two side ones carry half of the tail each. Nothing stays standing.
##   u       same u as the robots (or [u0, u1] when the two do not move together): runs the shoe plates out along their slots
##   fall    0 lattice fins folded on the roof .. 1 fins out and nose glowing;   burn 0..1 braking jets;   port(i) = mouth and blast direction of jet i, 0-7
##   scorch  0 clean .. 1 burnt by the fall;   crater 0..1 earth thrown up round it;   lit 0/1 lights;   X placement
## fold_pose(which, u)   full pose of robot 0 or 1, root included, in landed pod space (multiply root by X when the pod stands elsewhere)
##   u 0.00        curled: knees to chest, chin down, left arm over the partner's knees, own rifle upright in the right hand
##     0.03-0.34   shoe plates fire the pair 1.2 m apart, back first; from 0.14 the head and arms come loose
##     0.34-0.44   brake: weight runs on, left hand lands on the petal rim, right foot leaves its shoe
##     0.40-0.74   half turn on the ball of the left foot while hips, spine and head uncurl; right hand slides to the grip, left hand takes the fore-end
##     0.74-0.82   right foot lands, knees take the weight;   0.84-1.00 eye behind the optic, rifle aimed. The two fire lines are exactly opposite.
##   Clean from the partner at every u (mesh probe). Needs open >= 0.75 before u passes 0.10. One unfold = T_FOLD seconds.
## drop(t)     t = seconds from the hit: {"X","fall","burn","crater","open","u",...} for build(); hand its u and X to fold_pose. Falls at 45 m/s, brakes to 9, hits, petals slam, robots aim at 1.98 s
## reload(t)   the way back, t = 0..T_BACK: robots turn, sit, curl in (u 1..0, slow), then the petals rise and lock
const K = preload("veh_kit.gd")
const R = preload("rig.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const B = preload("blackline_model.gd")

const DEF := {"u": 0.0, "open": 0.0, "fall": 0.0, "burn": 0.0, "scorch": 1.0, "crater": 0.0, "lit": 1.0, "X": Transform3D.IDENTITY}
const CARRIED := {"fall": 0.0, "scorch": 0.0}
const T_FOLD := 1.70                 # seconds, curled to aimed
const T_OPEN := [0.10, 0.32]         # petals: bolts blow, petals flat (seconds after the hit)
const T_OUT := 0.28                  # u starts
const T_BACK := 5.2
const TIP := -0.44                   # nose tip, landed: 0.44 m of the pod is in the ground
const HANG := Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.44))      # puts the origin on the nose tip: ship.pod_slot(i) * HANG
const LEN := 2.15                    # nose tip to tail
const WIDE := 1.29                   # largest width, closed
const BAND_Z0 := 1.13                # steel ring for the ship's claws, height above the LANDED origin (add 0.44 from the nose tip)
const BAND_Z1 := 1.21
const BAND_R := 0.595
const RUN := 1.20                    # how far the shoe plates run out
const SPLAY := 0.62                  # the half turn goes this much further: both feet end on the flat of the petal, and the two lines of fire stay exactly opposite
const FLOOR := 0.10
const HZ := 0.08                     # petal hinge height
const HR := 0.545                    # petal hinge, distance from the axis
const LAY := 1.614                   # petal angle when it lies on the ground
const TH := 0.030                    # shell thickness
const PC := [-52.0, -22.0, 22.0, 52.0]      # corner angles of a way-out petal
const WC := [-38.0, -16.0, 16.0, 38.0]      # and of a side petal
const HC := [-90.0, -68.0, -38.0, -16.0, 16.0, 38.0, 68.0, 90.0]      # half of the tail, on a side petal
const SHELL := [[0.06, 0.600], [0.30, 0.612], [0.85, 0.612], [1.24, 0.575]]      # height, corner radius
const TAIL := [[1.24, 0.575], [1.33, 0.545], [1.52, 0.355], [1.68, 0.175]]
const NOSE := [[-0.44, 0.03], [-0.30, 0.20], [-0.10, 0.45], [0.03, 0.585]]


static func sm(a: float, b: float, u: float) -> float:
	return smoothstep(a, b, u)

## Tread of the open pod at distance x from the axis: [height, slope angle (down +)].
static func petal_z(x: float) -> Array:
	if x <= HR:
		return [FLOOR, 0.0]
	var h := func(l: float) -> float: return HZ + cos(LAY) * l + sin(LAY) * (HR - (rad(HZ + l) - TH) * cos(deg_to_rad(float(PC[2]))))
	var l := clampf((x - HR) / sin(LAY), 0.0, 1.16)
	return [minf(FLOOR, h.call(l)), atan2(h.call(l) - h.call(l + 0.1), 0.1)]

## The curl. Found by a search over all joints: the smallest cylinder in which two of these, half a turn apart, touch nowhere and can also be drawn straight apart.
const PEL := 0.2213
const CURL := {"at": Vector3(-0.3757, -0.0024, 0.0), "yaw": 0.1313, "exit": 0.0857}
static func folded() -> Dictionary:
	var h := Vector3(0, 0, PEL)
	return R.full({"pel": h, "ppitch": 0.2557, "cpitch": -0.5943, "cyaw": 0.15, "hpitch": -1.0, "hyaw": 0.0784, "hoff": Vector3(-0.0709, 0.0296, -0.075),
		"fl": Vector3(0.6286, -0.1137, -0.2016) + h, "fr": Vector3(0.5549, 0.2374, -0.2063) + h, "flpitch": 0.0453, "frpitch": 0.0, "flyaw": 0.0, "fryaw": 0.0,
		"kl": Vector3(0.5, -0.1981, 1), "kr": Vector3(0.5, 0.2045, 1),
		"lh": {"p": Vector3(0.3337, -0.1151, 0.4830) + h, "x": Vector3(0.2, 1, -0.2), "z": Vector3(0.9, -0.2, 0.4), "curl": 0.45},
		"rh": {"p": Vector3(0.5223, 0.3783, -0.1514) + h, "x": Vector3(0.1, -1, -0.3), "z": Vector3(1, 0.1, 0), "curl": 0.45},
		"polel": Vector3(1.1384, -1.7918, 0.1844), "poler": Vector3(0.5047, 1.8170, 0.8106),
		"rp": Vector3(0.4943, 0.4180, 0.8427) + h, "rd": Vector3(-0.0032, -0.0250, -1).normalized(), "ru": Vector3(cos(-0.1279), sin(-0.1279), 0)})

static func slide(u: float) -> float:       # the shoe plates run out: spring off, brake at the stop
	var w := clampf((u - 0.03) / 0.31, 0.0, 1.0)
	return RUN * (w * w * (1.0 + 2.0 * w * (1.0 - w)) if w < 0.0 else smoothstep(0.0, 1.0, pow(w, 1.15)))

static func swing(u: float) -> float:       # half turn to the robot's right, on the ball of the left foot
	return (PI + SPLAY + CURL.exit - CURL.yaw) * sm(0.40, 0.74, u)

static func fold0(u: float) -> Transform3D:      # robot 0 while its feet are in the shoes; the pair is turned so that the way out is -x
	var X := K.at(CURL.at, CURL.yaw)
	X = Transform3D(Basis(Vector3(0, 0, 1), -float(CURL.exit)), Vector3.ZERO) * X
	var s := slide(u)
	X.origin.x -= s
	X.origin.y -= 0.075 * sm(0.12, 0.55, s)
	return X

static func sole(yaw: float, pitch: float, slope := Vector2.ZERO) -> Basis:      # foot axes; slope = how fast the ground falls away along x and y
	var n := Vector3(slope.x, slope.y, 1).normalized()
	var d := Vector3(cos(yaw), sin(yaw), 0)
	var f := (d - n * d.dot(n)).normalized()
	f = (f * cos(pitch) + n * sin(pitch)).normalized()
	var r := (n - f * n.dot(f)).normalized().cross(f)
	return Basis(f, r, f.cross(r))

static func fold_pose(which: int, u: float) -> Dictionary:
	u = clampf(u, 0.0, 1.0)
	var a := folded()
	var e := R.full(R.combat())
	var pull := a.duplicate()      # sliding: the curl opens a little, eyes up
	pull.merge({"pel": Vector3(0.04, 0, 0.245), "hpitch": -0.35, "hoff": Vector3(0.0, 0.0, -0.02), "cyaw": 0.12, "cpitch": -0.55, "ppitch": 0.15, "poler": Vector3(-0.8, 1.2, -0.9)}, true)
	pull["polel"] = Vector3(-0.2, -1.4, 0.2)
	pull["rp"] = Vector3(0.43, 0.395, 1.32)
	var brake := pull.duplicate()      # at the stop: weight runs on backwards, left hand catches it, right foot comes out to turn
	brake.merge({"pel": Vector3(0.05, -0.01, 0.35), "ppitch": 0.05, "cpitch": -0.50, "cyaw": 0.25, "hyaw": 0.75, "hpitch": -0.10,
		"fr": Vector3(0.40, 0.265, 0.15), "frpitch": -0.22, "fryaw": 0.35, "kr": Vector3(0.6, 0.45, 1),
		"polel": Vector3(-0.5, -1.0, 0.3), "rp": Vector3(0.36, 0.40, 1.32), "rd": Vector3(0.12, 0.08, -1).normalized()}, true)
	var rise := brake.duplicate()      # turning: rifle lifts clear of the right knee before it swings across
	rise.merge({"flpitch": -0.22, "pel": Vector3(0.05, 0.0, 0.43), "pyaw": 0.05, "cyaw": 0.30, "cpitch": -0.40, "fl": Vector3(0.44, -0.07, 0.046), "fr": Vector3(0.10, 0.37, 0.16), "frpitch": -0.60, "kr": Vector3(0.6, 0.35, 1),
		"rp": Vector3(0.25, 0.49, 1.54), "rd": Vector3(0.42, 0.10, -0.85).normalized(), "ru": Vector3(0.85, 0, 0.42).normalized(), "poler": Vector3(-0.8, 1.2, -0.7)}, true)
	var mid := R.full({"pel": Vector3(0.05, 0.0, 0.56), "pyaw": 0.10, "ppitch": 0.02, "cyaw": 0.35, "cpitch": -0.34, "hyaw": 0.75, "hpitch": -0.10,
		"fl": Vector3(0.36, -0.10, 0.046), "fr": Vector3(0.10, 0.34, 0.25), "flpitch": -0.22, "frpitch": -0.25, "flyaw": 0.0, "fryaw": 0.35, "kl": Vector3(0.6, -0.15, 1), "kr": Vector3(0.6, 0.45, 1),
		"rp": Vector3(0.24, 0.32, 1.26), "rd": Vector3(0.80, -0.05, -0.55), "ru": Vector3(0.62, 0, 0.72), "polel": Vector3(-0.2, -0.8, -1), "poler": Vector3(-0.5, 0.9, -0.5)})
	var touch := e.duplicate()
	touch["pel"] = Vector3(-0.04, 0, 0.86)
	touch["rp"] = (e.rp as Vector3) + Vector3(0, 0, 0.88 - (e.pel as Vector3).z)
	touch["cpitch"] = -0.34
	var low := e.duplicate()
	low["pel"] = Vector3(-0.05, 0, 0.80)
	low["cpitch"] = -0.42
	low["rp"] = (e.rp as Vector3) + Vector3(0, 0, 0.82 - (e.pel as Vector3).z)
	for q: Dictionary in [e, touch, low]:      # knees named in every key, so that none of them flips half way
		var kf := R.frames(R.full(q))
		q["kl"] = kf.kd_l
		q["kr"] = kf.kd_r
	var p := R.keys([[0.0, a], [0.14, a], [0.27, pull], [0.41, brake], [0.50, rise], [0.59, mid], [0.74, touch], [0.82, low, "o"], [1.0, e]], u)
	# rifle: held by the barrel from the start; the hand works back to the grip on the way up
	p["rp"] = (p.rp as Vector3) + Vector3(0, 0, 0.035) * sin(PI * clampf((u - 0.14) / 0.13, 0.0, 1.0))
	var held := func(q: Dictionary, at: float) -> Dictionary:
		return {"p": (q.rp as Vector3) + (q.rd as Vector3).normalized() * at + Vector3(0.0, 0.135, 0), "x": Vector3(0.1, -1, -0.3), "z": Vector3(1, 0.1, 0), "curl": 0.6}
	if u < 0.30:
		p["rh"] = R.mix_item(a.rh, held.call(p, 0.62), sm(0.14, 0.28, u))
	elif u < 0.60:
		p["rh"] = [held.call(p, 0.62), "rifle", sm(0.42, 0.55, u)]
	# left hand: up over the knee, down outside it to catch the ground, then to the rifle
	var H := func(q: Vector3, x: Vector3, z: Vector3, c: float) -> Dictionary: return {"p": q, "x": x, "z": z, "curl": c}
	var tr := [[0.0, a.lh], [0.13, a.lh], [0.21, H.call(Vector3(0.36, -0.33, 0.78), Vector3(0.6, 0.2, 0.2), Vector3(0.2, -0.4, 0.9), 0.3)], [0.29, H.call(Vector3(0.20, -0.50, 0.46), Vector3(0.6, -0.3, -0.7), Vector3(0.3, -0.7, 0.6), 0.2)],
		[0.37, H.call(Vector3(0.05, -0.38, 0.312), Vector3(0.45, -0.35, -0.75), Vector3(0, 0, 1), 0.1)], [0.43, H.call(Vector3(0.05, -0.38, 0.312), Vector3(0.45, -0.35, -0.75), Vector3(0, 0, 1), 0.1)], [0.53, H.call(Vector3(0.22, -0.46, 0.74), Vector3(0.8, -0.1, -0.2), Vector3(0, -0.6, 0.6), 0.3)]]
	p["lh"] = tr[-1][1]
	for i in tr.size() - 1:
		if u < float(tr[i + 1][0]):
			p["lh"] = R.mix_item(tr[i][1], tr[i + 1][1], sm(tr[i][0], tr[i + 1][0], u))
			break
	if u > 0.53:
		p["lh"] = [tr[-1][1], "rifle", sm(0.53, 0.68, u)] if u < 0.68 else "rifle"
	if u >= 0.72:      # eye settles in behind the optic
		var q := R.sight(p.duplicate(), Vector3(1, 0, 0))
		var w := sm(0.72, 0.84, u)
		p["rp"] = (p.rp as Vector3).lerp(q.rp, w)
		p["rd"] = R._dir(p.rd, q.rd, w)
		p["ru"] = R._dir(p.ru, q.ru, w)
	# root: carried by the shoes, then turning on the ball of the left foot, which stays where it is
	var X := fold0(u)
	var y := swing(u)
	if u > 0.34:
		var piv: Vector3 = X * Vector3((a.fl as Vector3).x + 0.05, (a.fl as Vector3).y, 0.0)
		var yaw := atan2(X.basis.x.y, X.basis.x.x) + y
		var fl: Vector3 = p.fl
		var ball := Vector3(fl.x, fl.y, 0) + Vector3(cos(p.flyaw), sin(p.flyaw), 0) * 0.05
		X = K.at(Vector3.ZERO, yaw)
		X.origin = Vector3(piv.x, piv.y, 0) - X.basis * ball
	X.origin.z = petal_z(-(X * (p.fl as Vector3)).x)[0]
	for k: String in ["l", "r"]:      # soles follow the ground under them
		var f: Vector3 = p["f" + k]
		var w: Vector3 = X * f
		var g := petal_z(-w.x)
		var down := X.basis.inverse() * Vector3(-sin(g[1]), 0, 0)
		p["f" + k] = Vector3(f.x, f.y, maxf(f.z, (0.015 if k == "l" else 0.006) + 0.17 * sin(maxf(0.0, -float(p["f" + k + "pitch"])))) + float(g[0]) - X.origin.z)
		p["f" + k + "B"] = sole(p["f" + k + "yaw"], p["f" + k + "pitch"], Vector2(-down.x, -down.y) * -1.0)
	if u >= 0.74:
		p["cl"] = "flat"
		p["cr"] = "flat"
	p["root"] = X if which == 0 else K.at(Vector3.ZERO, PI) * X
	return p

## Fall, hit, slam open, uncurl. t = 0 is the hit.
static func drop(t: float) -> Dictionary:
	var z := 0.0
	if t < 0.0:
		var b := minf(-t, 0.45)
		z = 9.0 * b + 40.0 * b * b + 45.0 * maxf(0.0, -t - 0.45)
	else:
		z = -0.030 * exp(-t * 16.0) * cos(t * 55.0)
	var w := clampf((t - float(T_OPEN[0])) / (float(T_OPEN[1]) - float(T_OPEN[0])), 0.0, 1.0)
	var o := w * w      # they fall faster and faster, slap the ground and hop once
	if t > float(T_OPEN[1]):
		var k := (t - float(T_OPEN[1])) / 0.13
		o = 1.0 - 0.045 * maxf(0.0, 4.0 * k * (1.0 - k)) if k < 1.0 else 1.0
	return {"X": Transform3D(Basis.IDENTITY, Vector3(0, 0, z)), "fall": 1.0 - sm(0.0, 0.10, t), "burn": sm(-0.50, -0.44, t) * (1.0 - sm(-0.03, 0.02, t)), "crater": sm(-0.01, 0.09, t), "open": o, "u": clampf((t - T_OUT) / T_FOLD, 0.0, 1.0)}

## Curl back in and shut.
static func reload(t: float) -> Dictionary:
	return {"u": 1.0 - sm(0.0, 3.7, t), "open": 1.0 - sm(3.8, 5.0, t), "fall": 0.0, "burn": 0.0}

static func landed0(_w, _u): return R.full(R.combat())
static func ready0(_w, _u): return R.ready()
static func stand0(_w, _u): return R.full({})

# ================================================================ the pod
static func pt3(deg: float, r: float, z: float) -> Vector3:
	return Vector3(cos(deg_to_rad(deg)) * r, sin(deg_to_rad(deg)) * r, z)

static func hot(a: Array, b: Array, w: float) -> Array:
	var o: Array = []
	for i in a.size():
		o.append((a[i] as Color).lerp(b[i], w))
	return o

static func rad(z: float) -> float:      # corner radius of the shell at height z
	var t: Array = SHELL if z <= float(SHELL[-1][0]) else TAIL
	for j in t.size() - 1:
		if z <= float(t[j + 1][0]):
			return lerpf(t[j][1], t[j + 1][1], (z - float(t[j][0])) / (float(t[j + 1][0]) - float(t[j][0])))
	return t[-1][1]

static func petal_frame(T, q: float, open: float) -> Dictionary:      # q = 0, 180 ways out; 90, -90 sides. local x out, z up when shut
	var a := deg_to_rad(q)
	return M.sub(M.sub(T, Vector3(cos(a) * HR, sin(a) * HR, HZ), a), Vector3.ZERO, 0.0, -open * LAY)

static func port(i: int) -> Dictionary:      # braking jet i, 0-7, pod shut: p = mouth, x = blast direction
	var a: float = [28.0, 71.0, 109.0, 152.0, 208.0, 251.0, 289.0, 332.0][i]
	return {"p": pt3(a, 0.520, 1.385), "x": (pt3(a, 0.60, 0.0) + Vector3(0, 0, -0.80)).normalized(), "a": a}

static func build(S: Array, T: Dictionary, p0 := {}) -> void:
	var p: Dictionary = p0.merged(DEF)
	var n0 := S.size()
	B.rng.seed = 55
	B.lit = float(p.lit)
	var sc := float(p.scorch)
	var skin := hot(B.PL, K.SC, sc * 0.08)
	var uu: Array = p.u if p.u is Array else [p.u, p.u]
	var open := float(p.open)
	base(S, T, sc, float(p.fall))
	for q: float in [90.0, -90.0, 180.0, 0.0]:
		petal(S, T, q, open, sc, skin)
		if absf(q) == 90.0:
			tail(S, T, q, open, float(p.fall), sc, float(p.burn))
			clip(S, T, q, open)
	for i in 2:
		shoes(S, T, i, float(uu[i]))
	if float(p.crater) > 0.0:
		earth(S, T, float(p.crater))
	K.move(S, n0, p.X)
	K.clip_ground(S, n0)

static func cut(q: float) -> Array:
	return PC if fposmod(q, 180.0) < 1.0 else WC

static func _band(pt, F, z0: float, r0: float, z1: float, r1: float, rp: Array, o := {}) -> void:
	for q: float in [0.0, 90.0, 180.0, 270.0]:
		var c := cut(q)
		for i in 3:
			K.fc(pt, F, [pt3(q + c[i], r0, z0), pt3(q + c[i + 1], r0, z0), pt3(q + c[i + 1], r1, z1), pt3(q + c[i], r1, z1)], Vector3(0, 0, (z0 + z1) * 0.5), rp, o)

static func _poly(r: float, z: float) -> Array:
	var o: Array = []
	for q: float in [0.0, 90.0, 180.0, 270.0]:
		for i in 3:
			o.append(pt3(q + cut(q)[i], r, z))
	return o

static func lanes() -> Array:      # world y of robot 0's two shoes, left then right; robot 1 has the mirror pair
	var X := fold0(0.0)
	var a := folded()
	return [(X * (a.fl as Vector3)), (X * (a.fr as Vector3))]

static func base(S, T, sc: float, fall: float) -> void:
	var pt := M.part(S, 1)
	for i in 3:
		_band(pt, T, NOSE[i][0], NOSE[i][1], NOSE[i + 1][0], NOSE[i + 1][1], hot(B.PL, K.SC, clampf(sc * (1.15 - 0.30 * i), 0.0, 1.0)))
	for i in 3:      # heat tiles: staggered seams, a few gone
		var a: Array = NOSE[i]
		var b: Array = NOSE[i + 1]
		for k in 18:
			var d := k * 20.0 + (10.0 if i % 2 == 0 else 0.0)
			var n := (pt3(d, b[0] - a[0], 0.0) + Vector3(0, 0, a[1] - b[1])).normalized()
			K.seam(pt, T, [pt3(d, a[1] * 0.985, a[0]), pt3(d, b[1] * 0.985, b[0])], n, Color8(14, 11, 10))
			if B.rng.randf() < 0.35 * sc and i > 0:
				var u := d + 2.0
				K.mark(pt, T, [pt3(u, lerpf(a[1], b[1], 0.2) * 0.985, lerpf(a[0], b[0], 0.2)), pt3(u + 15.0, lerpf(a[1], b[1], 0.2) * 0.985, lerpf(a[0], b[0], 0.2)), pt3(u + 15.0, lerpf(a[1], b[1], 0.75) * 0.985, lerpf(a[0], b[0], 0.75)), pt3(u, lerpf(a[1], b[1], 0.75) * 0.985, lerpf(a[0], b[0], 0.75))], n, Color8(58, 40, 32))
	_band(pt, T, NOSE[3][0], NOSE[3][1], NOSE[3][0] + 0.012, 0.615, B.PH)
	_band(pt, T, NOSE[3][0] + 0.012, 0.615, 0.052, 0.615, B.PH)
	M.face(pt, T, _poly(0.615, 0.052), Vector3.ZERO, B.FR)
	_band(pt, T, 0.052, 0.525, FLOOR, 0.525, B.PH)
	K.fc(pt, T, _poly(0.525, FLOOR), Vector3.ZERO, K.IN)
	var up := Vector3(0, 0, 1)
	for i in 2:      # four shoe slots, two each way
		var s := 1.0 if i == 0 else -1.0
		for l: Vector3 in lanes():
			var y := s * l.y
			var x1 := -s * sqrt(maxf(0.0, 0.49 * 0.49 - y * y))
			var x0 := s * (l.x + 0.10)
			K.mark(pt, T, [Vector3(x0, y - 0.016, FLOOR), Vector3(x1, y - 0.016, FLOOR), Vector3(x1, y + 0.016, FLOOR), Vector3(x0, y + 0.016, FLOOR)], up, B.SEAM)
	for q: float in [90.0, -90.0]:
		K.strip(pt, T, pt3(q - 24.0, 0.48, FLOOR + 0.002), pt3(q + 24.0, 0.48, FLOOR + 0.002), 0.016, up, 0.0)
	for i in 4:      # barbed blades on the nose: they hold the pod in the ground
		var F := M.sub(T, Vector3.ZERO, deg_to_rad(45.0 + 90.0 * i))
		M.prism(pt, F, [Vector3(0.05, -0.012, -0.43), Vector3(0.27, -0.012, -0.33), Vector3(0.345, -0.012, -0.365), Vector3(0.43, -0.012, -0.19), Vector3(0.50, -0.012, -0.215), Vector3(0.61, -0.012, 0.03), Vector3(0.50, -0.012, 0.03)], Vector3(0, 0.022, 0), hot(B.KN, K.SC, 0.5 * sc))
	if fall > 0.0:      # glow of the nose on the way down, fading toward the collar
		var g := M.part(S, 2)
		for i in 9:
			var a: Array = _nose(i / 3.0)
			var b: Array = _nose((i + 1) / 3.0)
			var h := 1.0 - i / 9.0
			for q: float in [0.0, 90.0, 180.0, 270.0]:
				var CUT := cut(q)
				for j in 3:
					var o := [pt3(q + CUT[j], a[1], a[0]), pt3(q + CUT[j + 1], a[1], a[0]), pt3(q + CUT[j + 1], b[1], b[0]), pt3(q + CUT[j], b[1], b[0])]
					var n := (pt3(q + (CUT[j] + CUT[j + 1]) * 0.5, b[0] - a[0], 0.0) + Vector3(0, 0, a[1] - b[1])).normalized()
					M.dpoly(g, T, o.map(func(v): return v + n * 0.010), Color(1.0, 0.22 + 0.60 * h * h, 0.06 + 0.44 * h * h * h, fall * clampf(1.15 * h, 0.0, 0.92)), n)

static func _nose(u: float) -> Array:
	var i := mini(int(u), 2)
	return [lerpf(NOSE[i][0], NOSE[i + 1][0], u - i), lerpf(NOSE[i][1], NOSE[i + 1][1], u - i)]

## Thin curved sheet between two heights: rows = [z, r], CUT = corner angles. off = the frame's origin.
static func _sheet(pt, F, off: Vector3, rows: Array, CUT: Array, skin: Array, inner: Array) -> void:
	var P := func(d: float, r: float, z: float) -> Vector3: return pt3(d, r, z) - off
	var n := CUT.size() - 1
	for j in rows.size() - 1:
		var a: Array = rows[j]
		var b: Array = rows[j + 1]
		for i in n:
			var c: Vector3 = P.call(0.0, 0.0, (a[0] + b[0]) * 0.5)
			K.fc(pt, F, [P.call(CUT[i], a[1], a[0]), P.call(CUT[i + 1], a[1], a[0]), P.call(CUT[i + 1], b[1], b[0]), P.call(CUT[i], b[1], b[0])], c, skin)
			var u := [P.call(CUT[i], a[1] - TH, a[0]), P.call(CUT[i + 1], a[1] - TH, a[0]), P.call(CUT[i + 1], b[1] - TH, b[0]), P.call(CUT[i], b[1] - TH, b[0])]
			var m: Vector3 = (u[0] + u[2]) * 0.5
			K.fc(pt, F, u, m + (m - c), inner)
		for e: int in [0, n]:      # long edges
			K.fc(pt, F, [P.call(CUT[e], a[1], a[0]), P.call(CUT[e], b[1], b[0]), P.call(CUT[e], b[1] - TH, b[0]), P.call(CUT[e], a[1] - TH, a[0])], P.call(0.0, a[1], (a[0] + b[0]) * 0.5), B.PH)
	for e: int in [0, rows.size() - 1]:
		var r: float = rows[e][1]
		var z: float = rows[e][0]
		for i in n:
			K.fc(pt, F, [P.call(CUT[i], r, z), P.call(CUT[i + 1], r, z), P.call(CUT[i + 1], r - TH, z), P.call(CUT[i], r - TH, z)], P.call(0.0, r - 0.02, (float(rows[0][0]) + float(rows[-1][0])) * 0.5), B.PH)

static func petal(S, T, q: float, open: float, sc: float, skin: Array) -> void:
	var F := petal_frame(T, q, open)
	var off := Vector3(HR, 0, HZ)
	var pt := M.part(S, 1)
	var CUT := cut(q)
	var out := absf(q) != 90.0      # a way out, not a side
	_sheet(pt, F, off, SHELL, CUT, skin, K.IN)
	var c := cos(deg_to_rad(float(CUT[2])))
	var hw := sin(deg_to_rad(float(CUT[2])))
	var fp := func(y: float, z: float, h := 0.0) -> Vector3: return Vector3(rad(z) * c + h, y, z) - off      # on the middle facet
	for e: Array in [[0.10, 0.60, B.PH, 0.60], [0.66, 1.09, B.PL, 0.10]]:
		var z0: float = e[0]
		var z1: float = e[1]
		var w0: float = rad(z0) * hw - 0.016
		var w1: float = rad(z1) * hw - 0.016
		var n: Vector3 = fp.call(0.0, z1) - fp.call(0.0, z0)
		n = Vector3(n.z, 0, -n.x).normalized()
		K.pl(pt, F, [fp.call(-w0, z0), fp.call(w0, z0), fp.call(w1, 0.36), fp.call(w1 * 0.30, z1), fp.call(-w1 * 0.30, z1), fp.call(-w1, 0.36)] if z0 < 0.5 else [fp.call(-w0 * 0.30, z0), fp.call(w0 * 0.30, z0), fp.call(w1, 0.90), fp.call(w1, z1), fp.call(-w1, z1), fp.call(-w1, 0.90)], n, 0.018, 0.016, hot(e[2], K.SC, sc * float(e[3])), 0.4)
	var ns := Vector3(1, 0, 0)
	if out:      # two lights: this one carries two
		for s: float in [-1.0, 1.0]:
			K.strip(pt, F, fp.call(s * 0.095, 0.605, 0.004), fp.call(s * 0.205, 0.765, 0.004), 0.030, ns, 0.12)
	else:
		K.vent(pt, F, fp.call(0.0, 0.90, 0.020), Vector3(0, 0.055, 0), Vector3(0, 0, 0.08), ns, 5)
	for s: float in [-1.0, 1.0]:      # armour on the narrow facets, clamp rail along the long edges
		var np := func(u: float, z: float) -> Vector3: return pt3(s * float(CUT[2]), rad(z), z).lerp(pt3(s * float(CUT[3]), rad(z), z), u) - off
		for e: Array in [[0.12, 0.62, 0.42], [0.70, 1.08, 0.10]]:
			var z0: float = e[0]
			var z1: float = e[1]
			var n: Vector3 = (np.call(1.0, z0) - np.call(0.0, z0)).cross(np.call(0.0, z1) - np.call(0.0, z0)).normalized()
			n = n if n.x > 0.0 else -n
			K.pl(pt, F, [np.call(0.12, z0), np.call(0.74, z0 + 0.05), np.call(0.74, z1), np.call(0.12, z1 - 0.05)], n, 0.016, 0.014, hot(B.PH, K.SC, sc * float(e[2])), 0.4)
		var kz := [[0.07, 0.030], [0.20, 0.036], [0.60, 0.020], [1.00, 0.034], [1.11, 0.006]]
		for i in kz.size() - 1:
			var a: float = kz[i][0]
			var b: float = kz[i + 1][0]
			var e := func(d: float, z: float, h: float) -> Vector3: return pt3(s * (float(CUT[3]) - d), rad(z) + h, z) - off
			var o := [e.call(0.5, a, -0.01), e.call(0.5, b, -0.01), e.call(0.5, b, kz[i + 1][1]), e.call(0.5, a, kz[i][1])]
			var w := [e.call(4.0, a, -0.01), e.call(4.0, b, -0.01), e.call(2.8, b, kz[i + 1][1]), e.call(2.8, a, kz[i][1])]
			var m: Vector3 = (o[0] + o[2] + w[0] + w[2]) * 0.25
			K.fc(pt, F, o, m, B.PH)
			K.fc(pt, F, w, m, B.PH)
			K.fc(pt, F, [o[2], o[3], w[3], w[2]], m, B.PH)
			K.wear(pt, F, [w[3], w[2]], pt3(s * float(CUT[3]), 1.0, 0.0), 0.5, false)
		for z: float in [0.32, 0.90]:      # blown bolts
			K.bolt(pt, F, np.call(0.86, z), pt3(s * (float(CUT[2]) + float(CUT[3])) * 0.5, 1.0, 0.0))
	for i in 3:      # steel ring for the ship's claws, one piece per petal
		var a: float = CUT[i]
		var b: float = CUT[i + 1]
		var o := [pt3(a, BAND_R, BAND_Z0) - off, pt3(b, BAND_R, BAND_Z0) - off, pt3(b, BAND_R, BAND_Z1) - off, pt3(a, BAND_R, BAND_Z1) - off]
		K.fc(pt, F, o, -off, B.KN, {"dt": -1})
		for e: Array in [[BAND_Z0, -1.0], [BAND_Z1, 1.0]]:
			K.fc(pt, F, [pt3(a, BAND_R, e[0]) - off, pt3(b, BAND_R, e[0]) - off, pt3(b, 0.565, float(e[0]) + 0.012 * float(e[1])) - off, pt3(a, 0.565, float(e[0]) + 0.012 * float(e[1])) - off], Vector3(0, 0, (BAND_Z0 + BAND_Z1) * 0.5) - off, B.KN, {"dt": -1})
	for k in 14:      # soot licking up from the nose
		var y := (-0.90 + 0.138 * k) * hw * 0.58
		var h := (0.10 + 0.28 * fposmod(sin(k * 7.3 + q) * 43.7, 1.0)) * sc
		var z1 := minf(0.43, 0.10 + h)
		M.dpoly(pt, F, [fp.call(y - 0.014, 0.10, 0.0215), fp.call(y + 0.014, 0.10, 0.0215), fp.call(y + 0.003, z1, 0.0215), fp.call(y - 0.003, z1, 0.0215)], Color(0.05, 0.04, 0.035, 0.42), ns)
	# inside
	var fi := func(y: float, z: float) -> Vector3: return Vector3((rad(z) - TH) * c, y, z) - off
	var ni := Vector3(-1, 0, 0)
	if out:
		for l: Vector3 in lanes():      # shoe slots run on down the petal; robot 0 leaves over q = 180
			var y := -l.y      # petal frame is turned half round for robot 0
			K.mark(pt, F, [fi.call(y - 0.016, 0.10), fi.call(y + 0.016, 0.10), fi.call(y + 0.016, 0.86), fi.call(y - 0.016, 0.86)], ni, B.SEAM)
			for d: float in [-0.024, 0.024]:
				K.seam(pt, F, [fi.call(y + d, 0.10), fi.call(y + d, 0.86)], ni, Color8(96, 98, 104))
		for k in 5:      # tread ribs
			var z := 0.24 + 0.18 * k
			K.seam(pt, F, [fi.call(-0.205, z), fi.call(0.205, z)], ni, Color8(74, 76, 82))
	else:
		for s: float in [-1.0, 1.0]:
			B.cable(pt, F, [fi.call(s * 0.10, 0.14) + ni * 0.006, fi.call(s * 0.12, 0.45) + ni * 0.006, fi.call(s * 0.09, 0.80) + ni * 0.006, fi.call(s * 0.05, 1.16) + ni * 0.006], 0.008)
	for s: float in [-1.0, 1.0]:      # light line down each side, latch claws at the tip
		var d := s * (float(CUT[2]) + 4.0)
		K.strip(pt, F, pt3(d, rad(0.2) - TH - 0.004, 0.18) - off, pt3(d, rad(1.0) - TH - 0.004, 1.0) - off, 0.012, pt3(180.0 + s * (float(CUT[2]) + 8.0), 1.0, 0.0), 0.0)
	K.hinge(pt, M.sub(T, Vector3.ZERO, deg_to_rad(q)), Vector3(HR + 0.030, -0.60 * hw, HZ - 0.018), Vector3(HR + 0.030, 0.60 * hw, HZ - 0.018), 0.024, 7)

## Half of the tail, carried by side petal q: roof, four braking jets, two lattice fins.
static func tail(S, T, q: float, open: float, fall: float, sc: float, burn: float) -> void:
	var F := petal_frame(T, q, open)
	var off := Vector3(HR, 0, HZ)
	var pt := M.part(S, 2)
	var rp := hot(B.PL, K.SC, sc * 0.12)
	_sheet(pt, F, off, TAIL, HC, rp, K.IN)
	var top: float = TAIL[-1][0]
	var ro: Array = HC.map(func(d): return pt3(d, float(TAIL[-1][1]) - 0.005, top) - off)
	K.fc(pt, F, ro, -off, B.PH)
	K.fc(pt, F, HC.map(func(d): return pt3(d, float(TAIL[-1][1]) - 0.03, top - 0.02) - off), Vector3(0, 0, 9), K.IN)
	B.bx(pt, F, 0.015 - off.x, 0.12 - off.x, -0.075, 0.075, top - off.z, top + 0.020 - off.z, B.PH, 0.012)
	B.plate(pt, F, [Vector3(0.105, 0.055, top + 0.021) - off, Vector3(0.030, 0.055, top + 0.021) - off, Vector3(0.030, -0.055, top + 0.021) - off, Vector3(0.105, -0.055, top + 0.021) - off], K.Z, 0.010, 0.008, B.TM, {"team": true})
	for s: float in [-1.0, 1.0]:      # inside: gas bottles for the jets
		B.rod(pt, F, Vector3(0.10, s * 0.09, 1.33) - off, Vector3(0.10, s * 0.33, 1.33) - off, 0.048, B.ST, 9)
		B.rod(pt, F, Vector3(0.10, s * 0.33, 1.33) - off, Vector3(0.10, s * 0.37, 1.33) - off, 0.048, B.PH, 9, 0.02)
	for e: Array in [[-1, 0.0], [0, 0.0], [1, 0.0]]:      # roof armour between the fins and jets
		var k: int = e[0]
		var ca: Array = [-34.0, -20.0] if k < 0 else ([20.0, 34.0] if k > 0 else [-14.0, 14.0])
		var m: float = (float(ca[0]) + float(ca[1])) * 0.5
		var g := func(d: float, z: float) -> Vector3: return pt3(d, rad(z), z) - off
		var h0 := 1.43 if k == 0 else 1.45
		var o: Array = [g.call(ca[0], h0), g.call(ca[1], h0), g.call(ca[1], 1.515), g.call(ca[0], 1.515)]
		var n: Vector3 = (pt3(m, 0.19, 0) + Vector3(0, 0, 0.18)).normalized()
		if k == 0:
			K.pl(pt, F, o, n, 0.016, 0.012, B.PH, 0.4)
	for i in HC.size() - 1:      # roof seams
		var k := (pt3((float(HC[i]) + float(HC[i + 1])) * 0.5, 0.19, 0.0) + Vector3(0, 0, 0.19)).normalized()
		for z: float in [1.375, 1.60]:
			K.seam(pt, F, [pt3(HC[i], rad(z), z) - off, pt3(HC[i + 1], rad(z), z) - off], k)
	for d: float in [-68.0, -38.0, -16.0, 16.0, 38.0, 68.0]:
		K.wear(pt, F, [pt3(d, 0.545, 1.33) - off, pt3(d, 0.355, 1.52) - off], pt3(d, 1.0, 1.0), 0.35, false)
	var i0 := 0 if q > 0.0 else 4
	for i in range(i0, i0 + 4):      # canted jets with scorched lips
		var o := port(i)
		var U := Basis(Vector3(0, 0, 1), -deg_to_rad(q))
		var x: Vector3 = U * (o.x as Vector3)
		var c: Vector3 = U * (o.p as Vector3) - off
		B.rod(pt, F, c - x * 0.10, c + x * 0.045, 0.034, hot(B.ST, K.SC, 0.5 * sc), 10, 0.046)
		B.disc(pt, F, c + x * 0.047, x, 0.034, Color8(8, 7, 7).lerp(Color8(255, 190, 120), burn), 10)
		if burn > 0.0:
			for k in 16:
				var u := k / 15.0
				pt.dec.append({"k": "puff", "a": M.wm(F, c + x * (0.06 + 0.62 * u * burn)), "r": 0.026 + 0.050 * sin(PI * minf(1.0, u * 0.8 + 0.12)), "col": Color(1.0, lerpf(0.90, 0.30, sqrt(u)), lerpf(0.70, 0.10, sqrt(u)), burn * (0.15 * (1.0 - u) + 0.02)), "n": Vector3.ZERO})
	K.strip(pt, F, Vector3(0.462, -0.07, 1.405) - off, Vector3(0.462, 0.07, 1.405) - off, 0.018, Vector3(0.7, 0, 0.7), 0.08)
	# lattice fins: folded they lie on the roof, falling they stand out
	var a := lerpf(0.0, 0.62, smoothstep(0.0, 1.0, fall))
	for s: float in [-1.0, 1.0]:
		var rest := atan2(0.38, -0.33)      # along the roof, up and in
		var A := M.sub(M.sub(F, pt3(s * 45.0, 0.545, 1.29) - off, deg_to_rad(s * 45.0)), Vector3.ZERO, 0.0, rest - a * 1.75)
		var f := M.part(S, 2)
		var L := 0.44
		B.rod(f, A, Vector3(0, -0.10, 0), Vector3(0, 0.10, 0), 0.020, B.ST, 8)
		var o := [Vector3(0.02, -0.09, 0), Vector3(0.09, -0.15, 0), Vector3(L, -0.095, 0), Vector3(L, 0.095, 0), Vector3(0.09, 0.15, 0), Vector3(0.02, 0.09, 0)]
		for k in 6:
			var u: Vector3 = o[k]
			var v: Vector3 = o[(k + 1) % 6]
			var d := (v - u).normalized()
			_slat(f, A, u - d * 0.007, v + d * 0.007, 0.012, 0.032, B.PH)
		for k in 4:
			_slat(f, A, Vector3(0.05 + 0.095 * k, -0.11, 0), Vector3(minf(L - 0.01, 0.145 + 0.095 * k), 0.11, 0), 0.006, 0.026, hot(B.ST, K.SC, 0.5 * sc))
			_slat(f, A, Vector3(0.05 + 0.095 * k, 0.11, 0), Vector3(minf(L - 0.01, 0.145 + 0.095 * k), -0.11, 0), 0.006, 0.026, hot(B.ST, K.SC, 0.5 * sc))
		K.strip(f, A, Vector3(L + 0.008, -0.04, 0), Vector3(L + 0.008, 0.04, 0), 0.012, Vector3(1, 0, 0), 0.0)

static func _slat(pt, F, a: Vector3, b: Vector3, w: float, h: float, rp: Array) -> void:
	var d := (b - a).normalized()
	var v := Vector3(-d.y, d.x, 0) * w
	var z := Vector3(0, 0, h * 0.5)
	var c := (a + b) * 0.5
	for q: Array in [[a - v - z, b - v - z, b - v + z, a - v + z], [a + v - z, b + v - z, b + v + z, a + v + z], [a - v + z, b - v + z, b + v + z, a + v + z], [a - v - z, b - v - z, b + v - z, a + v - z]]:
		M.face(pt, F, q, c, rp, {"edge": false})

## Spring clip for the rifle, on side petal q: the jaws open inward, so the falling petal simply leaves the rifle in the robot's hand.
static func clip(S, T, q: float, open: float) -> void:
	var F := petal_frame(T, q, open)
	var off := Vector3(HR, 0, HZ)
	var X := (K.at(Vector3.ZERO, deg_to_rad(-q)) if q > 0.0 else K.at(Vector3.ZERO, deg_to_rad(-q) + PI)) * fold0(0.0)
	var a := folded()
	var c := M.part(S, 1)
	for d: float in [0.30, 0.62]:
		var g: Vector3 = X * ((a.rp as Vector3) + (a.rd as Vector3) * d) + Vector3(0, 0, FLOOR)
		var wall := (rad(g.z) - TH) * cos(deg_to_rad(float(WC[2])))
		if absf(g.y) > rad(g.z) * sin(deg_to_rad(float(WC[2]))):
			wall -= (absf(g.y) - rad(g.z) * sin(deg_to_rad(float(WC[2])))) * 0.55
		var x := g.x + 0.040
		if wall - x > 0.008:
			B.bx(c, F, x - off.x, wall + 0.01 - off.x, g.y - 0.020, g.y + 0.020, g.z - 0.022 - off.z, g.z + 0.022 - off.z, B.PH, 0.004)

## Robot i's two shoe plates: they hold the feet, run out along the slots and stay where they stop. The left one is a turntable.
static func shoes(S, T, i: int, u: float) -> void:
	var X := fold0(u)
	var a := folded()
	var Q := K.at(Vector3.ZERO, PI * i)
	for k: String in ["l", "r"]:
		var w: Vector3 = X * (a["f" + k] as Vector3) + X.basis.x * 0.03
		var g := petal_z(-w.x)
		var pt := M.part(S, 1)
		var B1 := sole(atan2(X.basis.x.y, X.basis.x.x), 0.0, Vector2(-tan(g[1]), 0.0))
		var c := Q * Vector3(w.x, w.y, float(g[0]))
		var F := B.fx(T, c, Q.basis * B1.x, Q.basis * B1.z)
		if k == "l":
			B.disc(pt, F, Vector3(0.02, 0, 0.0105), Vector3(0, 0, 1), 0.066, Color8(104, 106, 112), 18)
			B.rod(pt, F, Vector3(0.02, 0, 0.0), Vector3(0.02, 0, 0.010), 0.070, B.ST, 18)
		B.bx(pt, F, -0.115, 0.165, -0.050, 0.050, 0.0, 0.008, B.PH, 0.004)
		if u < 0.40:
			K.strip(pt, F, Vector3(-0.117, -0.03, 0.005), Vector3(-0.117, 0.03, 0.005), 0.008, Vector3(-1, 0, 0), 0.0)

static func earth(S, T, w: float) -> void:
	var pt := M.part(S, 0)
	var rp := B.ramp([[38, 34, 28], [56, 50, 41], [76, 68, 56], [94, 85, 70], [110, 100, 84], [132, 122, 104]])
	for i in 20:
		var a := i * 18.0 + 6.0 * sin(i * 5.1)
		var r0 := 0.45
		var r1 := 0.66 + 0.05 * sin(i * 3.7)
		var r2 := r1 + (0.16 + 0.10 * absf(sin(i * 2.3))) * w
		var seam := absf(fposmod(a - 52.0, 90.0) - 45.0)
		var h := (0.018 + 0.012 * absf(sin(i * 4.9)) + (0.07 if absf(absf(fposmod(a, 180.0) - 90.0) - 40.0) < 8.0 else 0.0)) * w
		var g := 10.5
		var top := pt3(a, r1, h)
		var o := [pt3(a - g, r2 * 0.94, 0.0), pt3(a, r2, 0.0), pt3(a + g, r2 * 0.95, 0.0)]
		var b := [pt3(a - g, r0, h * 0.35), pt3(a + g, r0, h * 0.35)]
		var c := pt3(a, r1, -0.2)
		for q: Array in [[o[0], o[1], top], [o[1], o[2], top], [o[2], b[1], top], [b[1], b[0], top], [b[0], o[0], top]]:
			M.face(pt, T, q, c, rp, {"edge": false})
	for i in 22:      # clods thrown out between the petals
		var a: float = [45.0, 135.0, 225.0, 315.0][i % 4] + 22.0 * sin(i * 12.9)
		var r := 0.95 + 0.85 * fposmod(i * 0.618, 1.0)
		var z := 0.014 + 0.018 * fposmod(i * 0.37, 1.0)
		M.cyl(pt, T, pt3(a, r * (0.7 + 0.3 * w), z * 0.8), K.Z, z * 1.5, z * 0.8, 5, rp, {"edge": false}, i * 1.3, z * 0.9)

static func curled0(_w, _u): return fold_pose(0, 0.0)
static func probe_open(S, T, u: float) -> void: build(S, T, {"u": u, "open": 1.0})
static func probe_shut(S, T, _u: float) -> void: build(S, T, {})
static func probe_drop(S, T, v: float) -> void: build(S, T, {"open": v})
