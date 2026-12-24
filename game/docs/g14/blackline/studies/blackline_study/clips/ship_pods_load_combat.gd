extends RefCounted
## Loading the pods under fire. 12 Blacklines hold a ring round the ship and put aimed bursts on the men behind the sandbags; the claws press the six pods into the ground behind them.
## Pair after pair peels off, runs in, backs onto its petals and is folded, shut and hoisted; the hull turrets take over the arcs they leave. The last pair in are the last two guards.
## All aboard: red light runs along the pods, thrusters light, it lifts out still firing. One-shot. Pods, hoists, boarding: ../pod_hoist.gd. Ship and take-off: ship_pods_load.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const K = preload("../veh_kit.gd")
const D = preload("../dropship2.gd")
const W = preload("../pod_hoist.gd")
const FX = preload("../ship_fx.gd")
const V = preload("../victims.gd")
const Q = preload("squad_patrol.gd")
const G = preload("battle_18.gd")
const C0 = preload("ship_pods_load.gd")
const M = R.M
const LEN := 19.4
const LATE := 0.35             # the take-off runs this much later than in the calm clip
const ORDER := [0, 3, 1, 4, 2, 5]
const RIPPLE := 13.95
const VT := 95.0

static func info() -> Dictionary:
	return {"title": "Loading the pods under fire", "len": LEN, "loop": false, "cw": 440, "ch": 300, "px": 0.48, "py": 0.53, "views": [315, 0], "K": 4}

static var plans: Array = []
static func pods() -> Array:
	if plans.is_empty():
		for k in 6:
			var d := 0.12 + 0.09 * k
			var n := 5.0 + 0.80 * k
			var p := n + 1.36
			plans.append({"slot": ORDER[k], "down": [d, d + 1.35], "open": [n - 1.62, n - 1.08], "on": [n, n + 0.10 * (1 - 2 * (k % 2))], "pull": [p, p + 1.0], "shut": [p + 0.90, p + 1.62], "claw": [p + 1.30, p + 1.95], "lift": [p + 2.18, p + 3.50]})
	return plans

static func ground(t: float) -> Vector2:
	return C0.ground(t - LATE)

static func shipx(t: float) -> Transform3D:
	return C0.hull(t - LATE, FX.fly(C0.path(), t - LATE).X, W.sag(pods(), t))

# ================================================================ the enemy: at, up, b [t, rounds, aim point or "ship"], duck [from, to], end (99 = still there when the ship has gone), push
const FOES := [
	{"at": Vector2(8.6, 21.0), "up": 0.0, "b": [[0.30, 4, "ship"], [1.90, 3, Vector3(4.2, 9.9, 0.1)]], "duck": [[0.80, 1.75], [2.30, 2.75]], "end": 3.13, "push": Vector3(0.5, 2.5, 0.4)},
	{"at": Vector2(10.9, 21.3), "up": 0.2, "b": [[0.55, 4, "ship"], [1.65, 4, "ship"], [2.95, 3, Vector3(1.2, 9.7, 0.1)], [4.00, 3, "ship"]], "duck": [[1.10, 1.50], [2.15, 2.75], [3.35, 3.85]], "end": 4.49, "push": Vector3(-0.4, 2.2, 0.2)},
	{"at": Vector2(13.1, 20.8), "up": 0.1, "b": [[0.45, 4, "ship"], [1.45, 3, "ship"]], "duck": [[0.95, 1.30]], "end": 2.12, "push": Vector3(0.7, 2.4, 0.5)},
	{"at": Vector2(-12.7, 20.9), "up": 0.0, "b": [[0.60, 4, "ship"], [2.20, 3, "ship"], [3.10, 3, Vector3(-9.4, 4.6, 0.1)]], "duck": [[1.05, 2.05], [2.60, 2.95]], "end": 3.73, "push": Vector3(-0.3, 2.6, 0.4)},
	{"at": Vector2(-10.3, 21.3), "up": 0.3, "b": [[0.80, 4, "ship"], [2.05, 3, "ship"], [3.70, 3, Vector3(-6.2, 9.8, 0.1)], [4.60, 3, "ship"]], "duck": [[1.25, 1.85], [2.50, 3.10], [4.10, 4.45]], "end": 5.13, "push": Vector3(0.4, 2.3, 0.3)},
	{"at": Vector2(-7.9, 20.8), "up": 0.1, "b": [[0.40, 3, Vector3(-3.4, 10.0, 0.1)], [1.55, 4, "ship"], [2.45, 3, Vector3(-6.0, 9.6, 0.1)], [3.40, 3, "ship"]], "duck": [[0.75, 1.40], [2.00, 2.30], [2.80, 3.20]], "end": 3.93, "push": Vector3(-0.6, 2.4, 0.5)},
	{"at": Vector2(15.3, 20.9), "up": 4.7, "b": [[5.30, 4, "ship"], [6.50, 4, "ship"], [7.70, 4, "ship"], [8.90, 4, "ship"], [9.90, 3, "ship"]], "duck": [[5.80, 6.30], [7.00, 7.50], [8.20, 8.70], [9.40, 9.70]], "end": 10.42, "push": Vector3(0.8, 2.8, 0.7)},
	{"at": Vector2(-15.0, 21.0), "up": 4.3, "b": [[4.90, 4, "ship"], [6.10, 3, Vector3(-8.0, 3.8, 0.1)], [7.30, 4, "ship"]], "duck": [[5.40, 5.95], [6.50, 7.15]], "end": 8.08, "push": Vector3(-0.8, 2.8, 0.7)},
	{"at": Vector2(-11.5, 20.9), "up": 7.4, "b": [[8.00, 4, "ship"], [9.30, 4, "ship"], [10.70, 4, "ship"], [12.10, 4, "ship"], [13.70, 4, "ship"], [15.30, 5, "ship"], [16.60, 5, "ship"]], "duck": [[8.50, 9.10], [9.80, 10.50], [11.20, 11.90], [12.60, 13.50], [14.20, 15.05]], "end": 99.0, "push": Vector3(0, 2, 0)},
	{"at": Vector2(9.9, 21.1), "up": 8.2, "b": [[8.80, 4, "ship"], [10.10, 4, "ship"], [11.50, 4, "ship"], [13.10, 4, "ship"], [14.60, 4, "ship"], [16.00, 5, "ship"], [17.10, 4, "ship"]], "duck": [[9.30, 9.90], [10.60, 11.30], [12.00, 12.90], [13.60, 14.40]], "end": 99.0, "push": Vector3(0, 2, 0)},
	{"at": Vector2(10.0, -21.2), "up": 0.0, "b": [[0.35, 4, "ship"], [1.40, 3, Vector3(4.0, -9.9, 0.1)]], "duck": [[0.85, 1.25]], "end": 2.28, "push": Vector3(0.4, -2.5, 0.4)},
	{"at": Vector2(12.7, -20.9), "up": 0.2, "b": [[0.65, 4, "ship"], [1.85, 4, "ship"], [2.95, 3, "ship"]], "duck": [[1.15, 1.70], [2.35, 2.80]], "end": 3.73, "push": Vector3(0.5, -2.3, 0.3)},
	{"at": Vector2(-11.9, -21.0), "up": 0.0, "b": [[0.50, 3, "ship"], [1.60, 4, "ship"], [2.60, 3, Vector3(-9.6, -4.6, 0.1)]], "duck": [[0.95, 1.45], [2.10, 2.45]], "end": 3.28, "push": Vector3(-0.4, -2.4, 0.4)},
	{"at": Vector2(-8.7, -21.3), "up": 0.1, "b": [[0.75, 3, Vector3(-3.6, -9.9, 0.1)], [1.95, 4, "ship"], [3.45, 3, "ship"], [4.30, 3, "ship"]], "duck": [[1.15, 1.80], [2.45, 3.30], [3.90, 4.15]], "end": 5.08, "push": Vector3(0.3, -2.3, 0.4)},
	{"at": Vector2(0.6, -21.4), "up": 0.0, "b": [[0.90, 3, "ship"], [2.10, 3, "ship"], [4.80, 4, "ship"], [6.60, 4, "ship"], [8.40, 4, "ship"], [10.40, 4, "ship"], [12.50, 4, "ship"], [14.30, 4, "ship"], [15.70, 5, "ship"]], "duck": [[0.35, 0.75], [1.30, 1.95], [2.50, 4.65], [5.30, 6.45], [7.10, 8.25], [8.90, 10.25], [10.90, 12.35], [13.00, 14.15]], "end": 99.0, "push": Vector3(0, -2, 0)},
	{"at": Vector2(-14.6, -20.9), "up": 2.9, "b": [[3.40, 4, "ship"], [4.90, 4, "ship"], [6.20, 4, "ship"]], "duck": [[4.00, 4.75], [5.40, 6.05]], "end": 7.12, "push": Vector3(-0.8, -2.8, 0.7)}]

# ================================================================ the robots, two per pod in ORDER. pos = place in the ring, k = kneels, run = seconds to the mark, pts = the way, fire = [t, rounds, foe]
static func v(x: float, y: float) -> Vector2:
	return Vector2(x, y)

static func plan() -> Array:
	return [
		{"pos": v(9.7, -0.9), "k": 0.0, "run": 2.70, "pts": [v(5.0, -0.75), v(1.3, -0.72), v(-0.25, -1.05)], "c": true, "fire": [[0.20, 3, 11], [0.72, 2, 11]]},
		{"pos": v(8.3, -3.0), "k": 1.0, "run": 1.65, "pts": [v(6.5, -1.75), v(5.0, -1.95)], "fire": [[0.40, 3, 10], [1.12, 3, 10], [1.80, 2, 11]]},
		{"pos": v(9.6, 0.9), "k": 0.0, "run": 2.65, "pts": [v(5.0, 0.75), v(1.3, 0.72), v(-0.25, 1.05)], "c": true, "fire": [[0.15, 3, 2], [0.85, 3, 1], [1.38, 2, 2]]},
		{"pos": v(8.2, 3.0), "k": 1.0, "run": 1.65, "pts": [v(6.5, 1.75), v(5.0, 1.95)], "fire": [[0.32, 3, 1], [1.02, 2, 2], [1.74, 3, 2], [2.55, 3, 0]]},
		{"pos": v(-4.9, -8.7), "k": 1.0, "run": 1.50, "pts": [v(-4.7, -7.0)], "fire": [[0.48, 3, 13], [1.36, 3, 14], [2.18, 2, 13], [2.98, 3, 13]]},
		{"pos": v(2.6, -8.6), "k": 0.0, "run": 1.45, "pts": [v(2.35, -6.9)], "fire": [[0.24, 3, 14], [1.00, 3, 10], [1.90, 3, 10], [2.66, 3, 11], [3.34, 3, 11]]},
		{"pos": v(-4.9, 8.7), "k": 0.0, "run": 1.50, "pts": [v(-4.7, 7.0)], "fire": [[0.28, 2, 5], [0.98, 3, 5], [1.92, 3, 4], [2.72, 3, 5], [3.54, 3, 5], [4.25, 2, 4]]},
		{"pos": v(2.6, 8.6), "k": 1.0, "run": 1.45, "pts": [v(2.35, 6.9)], "fire": [[0.50, 3, 0], [1.26, 3, 0], [2.05, 2, 1], [2.74, 3, 0], [3.48, 3, 1], [4.14, 2, 1]]},
		{"pos": v(-8.4, -3.2), "k": 1.0, "run": 1.45, "pts": [v(-7.6, -2.45)], "fire": [[0.36, 3, 13], [1.20, 2, 13], [2.08, 3, 12], [2.88, 3, 12], [3.82, 3, 13], [4.68, 3, 13]]},
		{"pos": v(-10.4, -0.85), "k": 0.0, "run": 2.45, "pts": [v(-6.3, -0.72), v(-3.5, -0.72), v(-2.0, -1.05)], "c": true, "fire": [[0.58, 3, 12], [1.48, 3, 12], [2.46, 2, 12], [3.48, 3, 15], [4.02, 2, 15]]},
		{"pos": v(-8.4, 3.2), "k": 1.0, "run": 1.45, "pts": [v(-7.6, 2.45)], "fire": [[0.60, 3, 5], [1.50, 2, 4], [2.30, 3, 4], [3.18, 3, 4], [4.00, 3, 4], [4.74, 3, 4], [5.45, 3, 7], [6.00, 2, 7]]},
		{"pos": v(-10.4, 0.85), "k": 0.0, "run": 2.45, "pts": [v(-6.3, 0.72), v(-3.5, 0.72), v(-2.0, 1.05)], "c": true, "fire": [[0.22, 3, 3], [0.94, 3, 3], [1.78, 2, 3], [2.58, 3, 3], [3.34, 3, 3], [4.18, 3, 4], [4.80, 2, 7]]}]

## Hull turrets: look [t, point, swing], b [t, shots, foe]
const GUNS := {
	"rear_r": {"look": [[0.0, 4, 0.3], [5.2, 7, 0.6], [8.6, 8, 0.6]], "b": [[1.10, 4, 4], [2.75, 4, 4], [5.90, 5, 7], [6.75, 5, 7], [7.55, 5, 7], [8.65, 4, 8], [9.90, 5, 8], [11.40, 5, 8], [12.90, 5, 8], [14.50, 5, 8], [15.95, 6, 8]]},
	"rear_l": {"look": [[0.0, 13, 0.3], [5.3, 15, 0.6], [8.0, 14, 0.7]], "b": [[1.60, 4, 13], [3.05, 4, 13], [5.85, 5, 15], [6.60, 5, 15], [8.90, 4, 14], [10.80, 5, 14], [12.80, 5, 14], [14.80, 6, 14]]},
	"chin": {"look": [[0.0, 1, 0.3], [4.9, 6, 0.5], [10.9, 9, 0.5]], "b": [[1.45, 4, 1], [3.10, 4, 1], [6.00, 4, 6], [7.25, 5, 6], [8.45, 5, 6], [9.92, 5, 6], [11.20, 5, 9], [12.60, 5, 9], [14.10, 5, 9], [15.40, 6, 9]]}}

static func aimpt(i: int) -> Vector3:
	var a: Vector2 = FOES[i].at
	return Vector3(a.x, a.y, 1.02)

static func state(t: float) -> Dictionary:
	var st := C0.leaving(t - LATE, W.sag(pods(), t))
	st["t"] = t
	var g := ground(t)
	var gu := {}
	for n: String in GUNS:
		gu[n] = FX.track(n, (GUNS[n].look as Array).map(func(r): return [r[0], aimpt(r[1]) - Vector3(0, 0, 0.35), r[2]]), t, st, Vector3(-g.x, -g.y, 0))
	st["guns"] = gu
	return st

# ================================================================ building the squad
static var acts: Array = []      # [pod plan, which, actor]
static var rounds: Array = []
static var foeshots: Array = []
static var falls: Array = []
static var guns: Array = []

static func rob(i: int, t: float) -> Dictionary:
	var a: Array = acts[i]
	return W.boarder(a[0], a[1], a[2], t, shipx(t))

static func setup() -> void:
	if not acts.is_empty():
		return
	var ps := plan()
	for i in 12:
		acts.append(make(i, ps[i]))
	for n in 3:
		for i in 12:
			lay(i)
	for i in 12:
		var c: Dictionary = acts[i][2]
		for j in c.shots.size():
			var t0: float = c.shots[j]
			var m: Dictionary = R.rifle_muzzle(Q.actor(c, t0))
			rounds.append({"t": t0, "p": m.p, "d": (m.x as Vector3).normalized(), "y": m.y, "port": m.port, "L": (m.p as Vector3).distance_to(c.mark[j]), "tr": c.tr.has(j), "j": j})
	for i in FOES.size():
		var f: Dictionary = FOES[i]
		if float(f.end) < 90.0:
			var p := foe_up(i, f.end)
			var u: Vector3 = f.push
			falls.append(V.ragdoll(p, {"all": u * 0.30, "chest": u, "sh_l": u * 0.9, "neck": u * 0.8, "crown": u * 0.5}, 2.2, {"tone": 0.45, "fade": 0.22}))
			guns.append(V.toss(V.gun_x(p), u * 0.35 + Vector3(0, 0, 0.8), Vector3(1.5, 3.0 - i % 3, 1.0), 2.0))
		else:
			falls.append([])
			guns.append([])
		for b: Array in f.b:
			for j in int(b[1]):
				var t0 := float(b[0]) + 0.10 * j
				if t0 >= float(f.end):
					continue
				var a: Vector3 = V.gun_x(foe_up(i, t0)) * Vector3(0.86, 0, 0)
				var ship: bool = b[2] is String
				var e: Vector3
				var n := Vector3.ZERO
				if ship:
					var s := signf(float(f.at.y))
					var L := Vector3(lerpf(-6.5, 7.5, FX.hs(i * 7 + j, b[0])), 2.05 * s, D.HB + lerpf(0.9, 1.9, FX.hs(i * 3 + j, b[0] + 1.0)))
					var g := ground(t0 + 0.2)
					e = shipx(t0 + 0.2) * L + Vector3(g.x, g.y, 0)
					n = Vector3(0, 0.9 * s, 0.2)
				else:
					e = (b[2] as Vector3) + Vector3(0.6 * sin(j * 2.3 + i), 0.45 * sin(j * 4.1 + i * 2.0), 0.0)
				foeshots.append({"t": t0, "i": i, "a": a, "b": e, "ship": ship, "n": n, "j": j})

static func make(i: int, r: Dictionary) -> Array:
	var q: Dictionary = pods()[i / 2]
	var on: float = q.on[i % 2]
	var step := 1.05
	var b := on - step - 0.12
	var a := b - float(r.run)
	var bs: Array = []
	var keep: Array = []
	var hf := Vector2.ZERO
	var mk: Array = []
	for f: Array in r.fire:
		if float(f[0]) + 0.08 * int(f[1]) > a - 0.10:
			continue
		keep.append(f)
		var at := aimpt(f[2])
		bs.append({"t": float(f[0]), "n": int(f[1]), "at": at, "ay": 0.0, "gp": 0.0})
		hf += (Vector2(at.x, at.y) - (r.pos as Vector2)).normalized()
		for j in int(f[1]):
			mk.append(at + Vector3(0.10 * sin(j * 2.1 + float(f[0]) * 9.0), 0, 0.06 * sin(j * 3.7 + float(f[0]) * 5.0)))
	var h0 := hf.angle()
	var k: Array = [[0.0, r.k]]
	if float(r.k) > 0.0:
		k.append_array([[a - 0.30, 1.0], [a + 0.14, 0.0]])
	var way := {"a": a, "b": b, "ra": 0.42, "rb": 0.55, "pts": [r.pos] + (r.pts as Array)}
	if r.get("c", false):
		way["lead"] = false
		way["turn"] = 0.75
	var o := {"seed": i * 1.7 + 0.4, "step": step, "h": [[0.0, h0], [a - 0.17, h0]], "w": [[0.0, 1.0], [a - 0.14, 1.0], [a + 0.18, 0.0]], "k": k, "ay0": [[0.0, 0.0]], "rel": [[a - 0.12, a + 0.18]], "bs": bs, "shots": Q.bursts(keep), "tr": Q.trac(keep), "mark": mk}
	o["look"] = [[0.0, 0.0], [a + 0.5, 0.0], [a + 0.7, 0.35 - 0.7 * (i % 2)], [b - 0.3, 0.3 - 0.6 * (i % 2)], [b, 0.0]]
	var c := W.walker(q, i % 2, [way], o)
	G.aimkeys(c)
	return [q, i % 2, c]

static func lay(i: int) -> void:      # bring every burst onto its mark
	var c: Dictionary = acts[i][2]
	for b: Dictionary in c.bs:
		var m: Dictionary = R.rifle_muzzle(Q.actor(c, b.t))
		var w: Vector3 = b.at - (m.p as Vector3)
		var x: Vector3 = m.x
		var f := w.length() / (w.length() + 1.15)
		b["ay"] = float(b.ay) + f * wrapf(atan2(w.y, w.x) - atan2(x.y, x.x), -PI, PI)
		b["gp"] = float(b.gp) + f * (atan2(w.z, Vector2(w.x, w.y).length()) - asin(clampf(x.z, -1.0, 1.0)))
	G.aimkeys(c)

static func squad(t: float) -> Array:      # the first pair shut in stands last in the list
	setup()
	var o: Array = []
	for i in range(11, -1, -1):
		if t < float(acts[i][0].shut[1]):
			o.append(rob(i, t))
	return o

static func foe_up(i: int, t: float) -> Dictionary:
	var f: Dictionary = FOES[i]
	var u := R.ss(float(f.up), float(f.up) + 0.35, t) if float(f.up) > 0.0 else 1.0
	for q: Array in f.duck:
		u = minf(u, 1.0 - R.ss(float(q[0]), float(q[0]) + 0.20, t) * (1.0 - R.ss(float(q[1]) - 0.30, q[1], t)))
	var yaw: float = -PI / 2.0 if float(f.at.y) > 0.0 else PI / 2.0
	var pit := 0.0
	var k := 0.0
	for b: Array in f.b:
		var to: Vector3
		if b[2] is Vector3:
			to = b[2]
		else:
			var tt := clampf(t, float(b[0]) - 0.35, float(b[0]) + 0.5)
			var g := ground(tt)
			to = shipx(tt).origin + Vector3(g.x, g.y, 4.4)
		var a := to - Vector3(f.at.x, f.at.y, 1.0)
		var w := R.ss(float(b[0]) - 0.35, float(b[0]) - 0.05, t)
		yaw = yaw + wrapf(atan2(a.y, a.x) - yaw, -PI, PI) * w
		pit = lerpf(pit, clampf(atan2(a.z, Vector2(a.x, a.y).length()), -0.15, 0.55), w)
		for j in int(b[1]):
			var d := t - float(b[0]) - 0.10 * j
			if d >= 0.0 and d < 0.4:
				k += exp(-d / 0.05)
	return G.kneel(u, f.at, yaw, k, pit)

static func foe(i: int, t: float) -> Dictionary:
	var d := t - float(FOES[i].end)
	if d < 0.0:
		return foe_up(i, t)
	var p := V.at(falls[i], d)
	V.put_gun(p, V.at_x(guns[i], d))
	return p

# ================================================================ drawing
const BAGS := [[7.3, 16.6, 1.0], [-16.4, -6.6, 1.0], [8.4, 14.2, -1.0], [-16.0, -7.4, -1.0], [-0.8, 2.0, -1.0]]      # x from, x to, side; the row stands 0.75 m in front of the men
const WALLS := [[2.95, 9.65, 0.80, 0.20, 0.78], [-5.1, -9.75, 0.80, 0.20, 0.80], [-8.6, 4.35, 0.70, 0.20, 0.78], [-8.6, -4.35, 0.70, 0.20, 0.80], [8.7, -4.2, 0.70, 0.20, 0.78], [8.7, 4.2, 0.75, 0.20, 0.76]]

static func scenery(S: Array, T: Dictionary) -> void:
	for q: Array in WALLS:
		R.block(S, T, Vector3(q[0], q[1], float(q[4]) * 0.5), Vector3(q[2], q[3], float(q[4]) * 0.5))
	for q: Array in BAGS:
		var n := int(round((float(q[1]) - float(q[0])) / 0.51))
		for r in 5:
			var m := n - (r % 2) - (1 if r == 4 else 0)
			for j in m:
				var h := fposmod(sin(j * 12.9 + r * 78.2 + float(q[0]) * 3.1) * 43758.5, 1.0)
				G.bag(S, T, Vector3(float(q[0]) + 0.255 + 0.51 * (j + 0.5 * (r % 2) + (0.5 if r == 4 else 0.0)), float(q[2]) * 20.25 + 0.05 * (h - 0.5), 0.090 + 0.172 * r), G.SAND if h > 0.45 else G.SAND2, true)

static func props(S: Array, T: Dictionary, t: float) -> void:
	setup()
	W.seed_tubes()
	var g := ground(t)
	var o := Vector3(-g.x, -g.y, 0)
	var first := S.size()
	scenery(S, T)
	for i in FOES.size():
		V.build(S, T, foe(i, t))
	R._move(S, first, S.size(), Transform3D(Basis.IDENTITY, o))
	FX.shadow(S, state(t))
	var n := S.size()
	hardware(S, T, t)
	K.shadow_only(S, n)
	for q: Dictionary in pods():
		W.hole(S, T, q, t, o)

static func hardware(S: Array, T: Dictionary, t: float) -> void:
	var X := shipx(t)
	for q: Dictionary in pods():
		W.pod(S, T, q, t, X)
		W.hoist(S, T, q, t, X)

static func effects(S: Array, T: Dictionary, t: float) -> void:
	setup()
	if FX.layered:      # the top picture is laid over the first: what stands in front of a robot must be in it too
		var n0 := S.size()
		scenery(S, T)
		for i in FOES.size():
			V.build(S, T, foe(i, t))
		var g0 := ground(t)
		R._move(S, n0, S.size(), Transform3D(Basis.IDENTITY, Vector3(-g0.x, -g0.y, 0)))
	W.seed_tubes()
	var st := state(t)
	var g := ground(t)
	FX.ship(S, T, st)
	hardware(S, T, t)
	for q: Dictionary in pods():
		W.kick(S, q, t)
		W.glows(S, T, q, t, st.X)
	C0.ripple(S, t, st.X, RIPPLE)
	if t > 12.0:
		for i in 4:
			FX.light_up_fx(S, st, i, t - LATE - float(C0.LIT[i]))
		FX.downwash(S, T, t, state, ground)
	for nm: String in GUNS:
		var times: Array = []
		var at: Array = []
		for b: Array in GUNS[nm].b:
			for j in int(b[1]):
				times.append(float(b[0]) + 0.10 * j)
				at.append(aimpt(b[2]) - Vector3(0, 0, 0.35) + Vector3(0.8 * sin(j * 2.6 + b[0]), 0.55 * sin(j * 4.3 + b[0] * 3.0), 0.0))
		FX.cannon(S, T, t, times, func(t0, i): return FX.muzzle(state(t0), nm, i), func(t0, i): return (at[i] as Vector3) - Vector3(ground(t0).x, ground(t0).y, 0), ground)
	var first := S.size()
	var pt := M.part(S, 8)
	for s: Dictionary in rounds:
		var d := t - float(s.t)
		if d < 0.0 or d > 1.2:
			continue
		var p: Vector3 = s.p
		var x: Vector3 = s.d
		var L: float = s.L
		if d < 0.03:
			R.puff(pt, p + x * 0.03, 0.045, Color(1.0, 0.36, 0.14, 0.50))
		if d < 0.34:
			var u := d / 0.34
			for j in 2:
				R.puff(pt, p + x * (0.06 + (0.12 + 0.12 * j) * sqrt(u)) + Vector3(0, 0, 0.02 + 0.12 * u), 0.032 + 0.055 * sqrt(u), Color(0.80, 0.82, 0.84, 0.13 * (1.0 - u)))
		if s.tr:
			var a := 0.12 + VT * d
			if a < L:
				R.streak(pt, T, p + x * a, p + x * minf(L, a + 1.9), 0.013)
		G.soft(pt, p + x * L, d - L / VT, 0.17, Vector3(0, 0, 0.12), 0.42, 0.17)
		if d < 0.7 and int(s.j) % 2 == 0:
			var hh := float((int(s.j) * 37) % 11) / 11.0
			var c := R.bounce(s.port, (s.y as Vector3) * (1.35 + 0.5 * hh) + Vector3(0, 0, 1.25 + 0.45 * hh), d, 0.008, 0.42, 0.32, hh * 6.0)
			M.cyl(pt, T, c[0], c[1], 0.0085, 0.028, 4, R.flat(Color8(196, 150, 70)), {"edge": false})
	for s: Dictionary in foeshots:
		var d := t - float(s.t)
		if d < 0.0 or d > 0.8:
			continue
		var p: Vector3 = s.a
		var x := ((s.b as Vector3) - p).normalized()
		var L := p.distance_to(s.b)
		if d < 0.045:
			R.puff(pt, p + x * 0.06, 0.13, Color(1.0, 0.80, 0.38, 0.55))
			R.puff(pt, p + x * 0.04, 0.06, Color(1.0, 0.97, 0.82, 0.9))
		var a := VT * d
		if a < L:
			M.cyl(pt, T, p + x * (a + minf(L, a + 1.6)) * 0.5, x, 0.013, (minf(L, a + 1.6) - a) * 0.5, 4, R.flat(Color8(250, 238, 150)), {"edge": false})
		elif s.ship:
			FX.ricochet(S, T, s.b, (s.n as Vector3).normalized(), d - L / VT, int(s.j) + int(s.i) * 5)
		else:
			G.soft(pt, s.b, d - L / VT, 0.20, Vector3(0, 0, 0.25), 0.5, 0.18)
	for a: Array in acts:
		var c: Dictionary = a[2]
		for k: String in ["l", "r"]:
			for q: Dictionary in c.pl[k]:
				if float(q.u) < 1e5 and float(q.v1) > 2.6 and t > float(q.u) - 0.04 and t < float(q.u) + 0.32:
					G.soft(pt, (q.s as Vector3) + R.fwd(q.y, 0) * 0.12, t - float(q.u) + 0.04, 0.10, -R.fwd(q.y, 0) * 0.12, 0.34, 0.13)
	for i in FOES.size():
		var d := t - float(FOES[i].end)
		if d > 0.0 and d < 1.6:
			V.hurt(S, T, (falls[i][0].pel as Vector3) + Vector3(0, 0, 0.45), (FOES[i].push as Vector3).normalized() * -0.4 + Vector3(0, 0, 0.3), d, 0.7, i + 2)
			V.thud(S, (V.at(falls[i], 0.7).pel as Vector3) * Vector3(1, 1, 0), d - 0.55, 0.30, 0.8)
	R._move(S, first, S.size(), Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)))
