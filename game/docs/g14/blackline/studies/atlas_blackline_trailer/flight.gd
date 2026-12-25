extends RefCounted
## Where the wall mechanic flies. A pose = {"p": middle of its back, "yaw", "fan" 0..1, "tuck" 0..1, "arm": 0..1, "reach": launch arm, "s": home wall}.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const D = preload("mechanic.gd")
const X = preload("trailer.gd")
const REACH := 0.62      # how far the folding arm pushes it out before the fans open
const HZ := 1.32         # pocket height above the floor
const CZ := 1.22         # cruising height
const LZ := 0.92         # height for passing under the roof gun and its lift

static func pose(s: float, x: float, y: float, z: float, tuck := 0.0, yaw := 99.0) -> Dictionary:
	return {"s": s, "p": Vector3(x, y, X.FL + z), "yaw": -s * PI / 2.0 if yaw > 90.0 else yaw, "fan": 1.0, "tuck": tuck, "arm": 0.0, "reach": 0.0}
static func home(s: float) -> Dictionary:
	var q := pose(s, X.MX, s * (X.IW - 0.012), HZ)
	q.fan = 0.0
	return q
static func draw(S: Array, T: Dictionary, q: Dictionary, spin := 0.0) -> void:
	var F := M.sub(T, q.p, q.yaw)
	if q.has("tl"):
		D.mechanic(S, F, q.fan, q.tl, q.tr, spin, q.arm, q.tuck)
	else:
		D.mechanic(S, F, q.fan, Vector3(0.52, -0.10, -0.16), Vector3(0.52, 0.12, -0.10), spin, q.arm, q.tuck)
	if float(q.reach) > 0.0:
		D.launch(S, M.sub(T, Vector3(X.MX, float(q.s) * (X.IW - 0.012), X.FL + HZ), -float(q.s) * PI / 2.0), q.reach)
## Out of the pocket on the folding arm; the last pose has the fans open and tucked.
static func launch(s: float) -> Array:
	var o: Array = []
	for i in 12:
		var r := REACH * (i + 1) / 12.0
		var q := home(s)
		q.p.y -= s * r
		q.reach = r
		o.append(q)
	var l := pose(s, X.MX, s * (X.IW - 0.012 - REACH), HZ, 1.0)
	l.reach = REACH
	o.append(l)
	return o
static func leg(a: Dictionary, b: Dictionary, step := 0.10) -> Array:
	var n := maxi(1, int(ceil((a.p as Vector3).distance_to(b.p) / step)))
	n = maxi(n, int(ceil(absf(float(b.tuck) - float(a.tuck)) * 8.0)))
	var o: Array = []
	for i in n:
		var t := (i + 1.0) / n
		var q := b.duplicate()
		q.p = (a.p as Vector3).lerp(b.p, t)
		q.tuck = lerpf(a.tuck, b.tuck, t)
		q.yaw = lerpf(a.yaw, b.yaw, t)
		o.append(q)
	return o
static func way(ps: Array) -> Array:
	var o: Array = [ps[0]]
	for i in ps.size() - 1:
		o.append_array(leg(ps[i], ps[i + 1]))
	return o
static func start(s: float) -> Dictionary:
	return pose(s, X.MX, s * (X.IW - 0.012 - REACH), HZ, 1.0)
## Back along the walkway to the last dock.
static func aft(s: float) -> Array:
	return way([start(s), pose(s, X.MX, s * 0.40, HZ, 1.0), pose(s, X.MX, s * 0.30, CZ, 0.0), pose(s, X.dock(11).origin.x - 0.10, s * 0.30, CZ, 0.0)])
## Forward past the side doors, between the heavy and the spotter, under the gun and lift, to the shelves against the front wall.
static func fore(s: float) -> Array:
	var gap := 0.105 - s * -0.06
	return way([start(s), pose(s, X.MX, s * 0.40, HZ, 1.0), pose(s, 4.70, gap, LZ, 1.0), pose(s, 7.34, gap, LZ, 1.0), pose(s, 7.34, gap, LZ - 0.12, 1.0), pose(s, 7.34, -s * 0.72, LZ - 0.12, 1.0)])
## A full turn on the spot in the walkway, fans out.
static func turn(s: float) -> Array:
	var o: Array = []
	for i in 24:
		var a := TAU * i / 24.0
		o.append(pose(s, -1.0, 0.0, CZ, 0.0, a))
		(o[-1].p as Vector3)
		o[-1].p -= Vector3(cos(a), sin(a), 0) * 0.06      # turns about its own middle
	return o
## Two mechanics meeting in the walkway.
static func pass_by(s: float) -> Array:
	var o: Array = []
	for i in 13:
		o.append(pose(s, -1.0 + s * (1.5 - 0.25 * i), s * 0.47, CZ, 0.0))
	return o
## In front of dock i, facing the robot, both tools on its shoulder.
static func mend(i: int) -> Dictionary:
	var at := X.dock(i).origin
	var s := -1.0 if i < 12 else 1.0
	var q := pose(s, at.x, s * 0.45, 1.36, 0.0, s * PI / 2.0)
	q.arm = 1.0
	q["tl"] = Vector3(0.58, -0.10, 0.08)
	q["tr"] = Vector3(0.60, 0.12, 0.10)
	return q
## Behind the stowed roof gun, facing forward, tools on the breech and the belt box.
static func service(s: float) -> Dictionary:
	var q := pose(s, 4.95, s * 0.72, 1.62, 0.0, 0.0)
	q.arm = 1.0
	return q
