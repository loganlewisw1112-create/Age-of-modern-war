extends RefCounted
## Night raid. The ship slides in black, lamps out, engines low, turns its tail to an outpost and lets eight robots down on short burns. They close on a sentry post: one man is taken with the knife,
## the other by two suppressed rounds the moment he sees it. The tower's searchlight finds them; the lamp is shot out, the gunner falls, the camp opens fire - and the ship's red lights come on from nose to tail.
## Nose gun and four missiles break the line and the fuel dump, the robots go in under it in two halves and hold the burning camp. World metres, x = way of the attack, y RIGHT. One-shot.
## Made to be seen through night.py ("night": 1). Solid things are drawn in effects() with their shadow alone in props(): the picture is made in two layers.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const FX = preload("../ship_fx.gd")
const K = preload("../gunship_kit.gd")
const DK = preload("../drop_kit.gd")
const V = preload("../victims.gd")
const Kn = preload("sneak_grab_stab.gd")
const VK = preload("../veh_kit.gd")
const M = R.M
const Q = K.Q
const Z := Vector3(0, 0, 1)
const LEN := 16.4
const TK := 6.00                   # the knife clip starts
const SEEN := 8.32                 # the beam is on them
const NS := 0.250                 # seconds per running step
const DARK := 8.86                 # the lamp dies
const WAKE := [8.92, 9.75]         # the ship's own lights
const CAM := [[0.0, -8.5, 0.0], [3.6, -7.6, 0.0], [5.2, -0.5, 0.0], [6.6, 5.5, 0.0], [8.2, 8.6, 0.0], [10.6, 10.0, 0.0], [13.4, 14.0, 0.0], [LEN, 14.8, 0.0]]

static func info() -> Dictionary:
	return {"title": "Dropship: night raid", "len": LEN, "loop": false, "cw": 456, "ch": 300, "px": 0.5, "py": 0.775, "views": [315, 270], "K": 4, "night": 1}

static func ground(t: float) -> Vector2:
	var c := Q.ch(CAM, t)
	return Vector2(c[0], c[1])

# ================================================================ the ship
const HV := Vector2(-14.8, 0.0)
static func P() -> Dictionary:
	return FX.path("night_raid", [[-0.45, HV.x - 4.0, -30.0, 8.6, 96], [0.25, HV.x - 3.4, -19.8, 7.0, 102], [0.95, HV.x - 2.0, -10.4, 5.3, 124], [1.65, HV.x - 0.6, -3.4, 4.3, 156], [2.35, HV.x, 0.0, 3.8, 180], [5.4, HV.x, 0.0, 3.8, 180], [7.0, HV.x - 2.0, -2.4, 6.6, 130], [8.4, HV.x - 2.6, -5.4, 8.2, 52],
		[9.3, -12.0, -7.6, 8.4, 9], [10.5, -3.2, -8.8, 7.9, 0], [12.0, 3.8, -9.2, 7.5, 1], [14.0, 8.4, -9.5, 7.3, 6], [LEN, 9.2, -9.6, 7.3, 9]], LEN, {"in": true, "nose": 0.85})

const SALVO := [[10.02, "belly_l", 1, Vector3(22.55, -3.3, 0.45), 0.95], [10.20, "belly_r", 1, Vector3(27.7, 2.4, 0.7), 1.35], [10.40, "belly_l", 2, Vector3(28.4, -4.2, 1.2), 1.1], [10.58, "belly_r", 2, Vector3(20.8, -7.7, 0.3), 0.9]]
const G_CHIN := [[9.42, 5, Vector3(17.5, 0.9, 0.05), Vector3(22.4, 2.4, 0.5)], [11.35, 5, Vector3(22.6, 0.4, 0.3), Vector3(26.0, -1.2, 0.5)], [12.55, 4, Vector3(27.5, 5.6, 0.1), Vector3(30.0, 7.2, 0.1)]]
static var arms := {}

static func base(t: float) -> Dictionary:
	var st := FX.fly(P(), t)
	var d := R.ss(1.10, 2.10, t) as float
	d += 0.018 * exp(-5.0 * (t - 2.10)) * sin(30.0 * (t - 2.10)) if t > 2.10 else 0.0
	st["door"] = d * (1.0 - R.ss(5.2, 6.4, t))
	st["gear"] = 0.0
	st["grip"] = snappedf(1.0 - R.ss(1.5, 1.9, t), 0.02)
	st["missiles"] = snappedf(R.ss(8.7, 9.6, t) * (1.0 - R.ss(12.6, 13.8, t)), 0.01)
	st["wake"] = R.ss(0.0, 1.0, (t - WAKE[0]) / (WAKE[1] - WAKE[0]))
	st["dim"] = lerpf(0.72, 1.0, R.ss(8.8, 9.5, t))
	var kn := 0.0
	var kr := 0.0
	for q: Array in SALVO:
		var a := t - float(q[0])
		if a > 0.0 and a < 1.6:
			kn += 0.0075 * exp(-3.2 * a) * sin(a * 7.0)
			kr += (0.006 if q[1] == "belly_l" else -0.006) * exp(-3.2 * a) * sin(a * 7.0)
	var dip: float = R.curve([[9.0, 0.0], [9.8, 0.09], [11.6, 0.09], [13.2, 0.03]], t)
	st["X"] = (st.X as Transform3D) * Transform3D(Basis(Vector3(0, 1, 0), dip - kn) * Basis(Vector3(1, 0, 0), kr), Vector3.ZERO)
	var tl: Array = []
	for i in 4:
		tl.append(clampf(float(st.tilts[i]) - dip / 0.38, -0.85, 1.2))
	st["tilts"] = tl
	return st

static func world(t: float) -> Dictionary:
	var st := base(t)
	if arms.has("chin"):
		st["guns"] = {"chin": K.look(arms.chin, t), "rear_l": K.look(arms.rear_l, t), "rear_r": K.look(arms.rear_r, t)}
	return st

static func seen(t: float) -> Dictionary:
	var st := world(t)
	var g := ground(t)
	st["X"] = Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)) * (st.X as Transform3D)
	return st

# ================================================================ the robots. at / mv / fire / low in clip time
const S1 := Vector2(10.0, 1.6)      # the man at the fire, back to the drop
const S2 := Vector2(12.7, -0.9)     # the man who sees it
const LAMP := Vector3(20.35, -6.70, 5.05)
const MAN := Vector3(20.75, -6.75, 5.25)
static func plan() -> Array:
	var d := func(x: float) -> float: return deg_to_rad(x)
	return [
		{"nm": "A", "rack": 11, "y": 0.62, "off": 2.25, "land": Vector2(1.6, -0.9), "H": d.call(20), "hop": 0.75, "free": 0.86, "v2": 2.3, "h3": 0.95, "fist": 0.0, "pop": 0.52, "side": 0.54, "up": 1.50,
			"mv": [[4.34, 5.94, [Vector2(4.6, 0.9), S1 - Vector2(1.45, 0)], 0.0, 0.0]]},
		{"nm": "B", "rack": 5, "y": -0.60, "off": 2.52, "land": Vector2(1.2, 1.5), "H": d.call(-10), "hop": 0.55, "free": 0.90, "v2": 2.1, "h3": 0.90, "fist": 1.0, "pop": 0.62, "side": -0.8, "up": 1.10,
			"mv": [[4.78, 6.42, [Vector2(3.8, -0.6), Vector2(7.15, -2.95)], d.call(12), 1.0], [11.50, 14.6, [Vector2(8.6, -3.80), Vector2(12.2, -4.35), Vector2(16.2, -2.9), Vector2(19.6, -1.2)], 0.0, 1.0]],
			"fire": [[7.32, 2, Vector3(S2.x, S2.y, 1.22)], [7.60, 1, Vector3(S2.x + 0.1, S2.y, 1.0)], [9.42, 3, Vector3(23.1, 0.6, 1.0)], [10.02, 2, Vector3(23.1, 0.6, 0.95)], [10.62, 3, Vector3(23.1, 2.6, 1.0)], [15.0, 2, Vector3(26.6, -0.6, 0.6)]], "low": [[11.55, 14.55]]},
		{"nm": "C", "rack": 10, "y": 0.55, "off": 2.88, "land": Vector2(0.6, -1.5), "H": d.call(-20), "hop": 0.85, "free": 0.90, "v2": 2.4, "h3": 1.00, "fist": 1.0, "pop": 0.54, "side": -0.72, "up": 1.15,
			"mv": [[4.95, 7.15, [Vector2(3.4, -3.4), Vector2(7.45, -5.95)], d.call(-6), 1.0], [11.35, 14.35, [Vector2(8.95, -6.85), Vector2(11.5, -6.6), Vector2(15.6, -5.0), Vector2(19.0, -3.9)], d.call(0), 0.0]],
			"fire": [[8.80, 2, LAMP], [9.34, 2, Vector3(23.1, -2.4, 1.05)], [9.90, 3, Vector3(23.1, -4.2, 1.0)], [14.75, 2, Vector3(29.0, -8.0, 0.8)]], "low": [[11.40, 14.3]]},
		{"nm": "D", "rack": 4, "y": -0.66, "off": 3.16, "land": Vector2(2.4, 2.9), "H": d.call(20), "hop": 0.60, "free": 0.84, "v2": 2.0, "h3": 0.85, "fist": 0.0, "pop": 0.54, "side": 0.9, "up": 1.30,
			"mv": [[5.18, 7.30, [Vector2(4.6, 3.7), Vector2(7.90, 6.50)], d.call(-4), 1.0], [12.30, 15.3, [Vector2(9.4, 7.05), Vector2(12.0, 6.7), Vector2(16.0, 5.7), Vector2(19.8, 4.7)], 0.0, 1.0]],
			"fire": [[9.52, 3, Vector3(23.1, 4.6, 1.0)], [10.14, 3, Vector3(23.1, 2.6, 1.0)], [10.80, 3, Vector3(23.1, 4.6, 0.95)], [11.70, 2, Vector3(26.6, 4.2, 0.95)], [15.7, 2, Vector3(31.0, 9.0, 0.7)]], "low": [[12.35, 15.25]]},
		{"nm": "E", "rack": 9, "y": 0.58, "off": 3.56, "land": Vector2(0.4, -0.6), "H": d.call(0), "hop": 0.50, "free": 0.95, "v2": 2.5, "h3": 0.95, "fist": 0.0, "pop": 0.56, "side": -0.9, "up": 1.05,
			"mv": [[5.70, 7.75, [Vector2(3.4, -4.4), Vector2(6.2, -7.6)], d.call(2), 0.0], [11.70, 14.2, [Vector2(9.0, -8.6), Vector2(13.0, -8.6), Vector2(17.2, -9.0)], d.call(-10), 1.0]],
			"fire": [[9.02, 3, MAN], [9.62, 2, Vector3(23.1, -4.2, 1.0)], [10.24, 3, Vector3(23.1, -2.4, 1.0)], [14.5, 2, Vector3(30.0, -12.0, 0.7)]], "low": [[11.75, 14.1]]},
		{"nm": "F", "rack": 3, "y": -0.56, "off": 3.86, "land": Vector2(0.9, 1.7), "H": d.call(10), "hop": 0.90, "free": 0.88, "v2": 2.2, "h3": 0.92, "fist": 1.0, "pop": 0.58, "side": 1.08, "up": 1.30,
			"mv": [[6.05, 8.05, [Vector2(3.2, 4.8), Vector2(5.75, 8.45)], d.call(-6), 1.0], [12.60, 15.4, [Vector2(7.0, 9.75), Vector2(13.0, 9.2), Vector2(16.8, 8.4)], d.call(4), 0.0]],
			"fire": [[9.70, 2, Vector3(23.1, 4.6, 1.0)], [10.36, 3, Vector3(23.1, 4.6, 1.0)], [11.05, 2, Vector3(26.6, 4.2, 0.95)], [11.95, 3, Vector3(26.6, 4.2, 0.95)]], "low": [[12.65, 15.35]]},
		{"nm": "G", "rack": 8, "y": 0.64, "off": 4.24, "land": Vector2(1.9, 0.2), "H": d.call(0), "hop": 0.70, "free": 0.86, "v2": 2.1, "h3": 0.88, "fist": 0.0, "pop": 0.60, "side": 0.9, "up": 1.20,
			"mv": [[6.40, 7.95, [Vector2(5.0, -1.0), Vector2(6.1, -0.5)], d.call(4), 0.0], [13.4, 14.5, [Vector2(9.4, 0.2)], 0.0, 1.0]],
			"fire": [[9.58, 2, Vector3(23.1, 0.6, 1.0)], [10.26, 2, Vector3(23.1, 0.6, 1.0)], [12.0, 3, Vector3(26.6, -0.6, 0.95)]], "low": [[13.45, 14.45]]},
		{"nm": "H", "rack": 2, "y": -0.62, "off": 4.54, "land": Vector2(-0.6, 0.2), "H": d.call(60), "hop": 0.65, "free": 0.90, "v2": 2.4, "h3": 1.00, "fist": 1.0, "pop": 0.62, "side": -0.54, "up": 1.10,
			"mv": [[6.80, 8.05, [Vector2(1.8, 3.6)], d.call(105), 1.0], [13.1, 14.8, [Vector2(5.0, 4.2), Vector2(8.0, 3.3)], d.call(80), 1.0]], "sweep": [[9.4, 0.0], [10.6, 0.3], [12.2, -0.25]]}]

static var acts := {}      # A after the knife
static func setup() -> void:
	if arms.has("ok") or arms.has("busy"):
		return
	arms["busy"] = 1
	var tub: Array = []
	for q: Array in SALVO:
		var m := FX.tube(base(q[0]), q[1], q[2])
		var opt := {"v0": 16.0, "acc": 95.0, "speed": 62.0, "bow": 0.34, "size": 1.0, "smoke": 0.42, "dive": Vector3(0.80, 0.0, -0.45), "t0": q[0]}
		tub.append([q[0], m.p, m.x, q[3], opt, float(q[0]) + FX.missile_time(m.p, m.x, q[3], opt)])
	arms["fly"] = tub
	arms["chin"] = K.swing("chin", [[0.5, Vector2(0.0, -0.30)], [3.0, Vector2(0.6, -0.35)], [5.0, Vector2(-0.5, -0.30)]] + K.walk_rows(G_CHIN, 0.1, 0.8) + [[13.4, Vector2(0.45, -0.28)], [15.0, Vector2(-0.2, -0.30)]], base, LEN, Vector2(2.9, 2.2))
	arms["rear_l"] = K.swing("rear_l", [[1.2, Vector2(-PI + 0.25, -0.30)], [4.2, Vector2(-PI - 0.05, -0.28)], [6.6, Vector2(-1.8, 0.0)], [9.4, Vector2(-0.50, -0.22)], [13.4, Vector2(-0.40, -0.20)]], base, LEN)
	arms["rear_r"] = K.swing("rear_r", [[1.4, Vector2(PI - 0.30, -0.30)], [4.6, Vector2(PI + 0.0, -0.28)], [6.8, Vector2(1.8, 0.0)], [9.6, Vector2(0.50, -0.22)], [13.0, Vector2(0.62, -0.25)]], base, LEN)
	var shots: Array = []
	for s: Dictionary in K.walk(G_CHIN):
		var m := FX.muzzle(world(s.t), "chin", 0)
		var p: Vector3 = m.p
		var hit: Vector3 = p + (m.x as Vector3) * p.distance_to(s.at)
		if hit.z < 0.05:
			hit = p + (m.x as Vector3) * ((p.z - 0.05) / -(m.x as Vector3).z)
		shots.append({"t": s.t, "m": m, "hit": hit, "at": s.at})
	arms["shots"] = shots
	# ---- the drop: the plan is written in clip time, the engine counts from touch-down
	DK.bay_open = 1.05
	DK.ship = world
	var rows: Array = []
	for q: Dictionary in plan():
		var bare := q.duplicate()
		bare["mv"] = [[1.0, 0.5, [(q.land as Vector2) + Vector2(0.3, 0)], q.H, 0.0]]
		bare.erase("fire")
		bare.erase("low")
		var T: float = DK._make(bare).T
		var r := q.duplicate()
		r["mv"] = (q.mv as Array).map(func(m): return [float(m[0]) - T, float(m[1]) - float(m[0]), m[2], m[3], m[4], {"n": int(round((float(m[1]) - float(m[0])) / NS))} if float(m[1]) - float(m[0]) > 1.5 else {}])
		r["fire"] = q.get("fire", []).map(func(f): return [float(f[0]) - T, f[1], f[2]])
		r["low"] = q.get("low", []).map(func(f): return [float(f[0]) - T, float(f[1]) - T])
		rows.append(r)
		if OS.has_environment("NDBG"):
			print("DBG ", q.nm, " T=", snappedf(T, 0.01), " pop=", snappedf(T + float(q.pop), 0.01), " mv0=", q.mv[0][0])
	DK.setup(rows, world)
	# ---- A gets up from the body and joins in
	var e := S1 - Vector2(1.45, 0) + Kn.E
	var a := K.make({"at": e, "o": 0.3, "h0": 0.0, "k0": 0.0, "w0": true, "hu": [[0.0, 0.0]],
		"mv": [[10.45, 11.10, [Vector2(9.6, 0.35)], 1.0, {"wr": 1}], [12.9, 15.0, [Vector2(11.3, 0.5), Vector2(13.3, 0.8), Vector2(15.6, 0.95), Vector2(18.6, 1.6)], 1.0, {"n": 9}]], "fire": [[11.40, 2, Vector3(26.6, -0.6, 0.95)], [12.35, 3, Vector3(26.6, -0.6, 0.95)], [15.3, 2, Vector3(31.0, 6.0, 0.7)]]})
	K.settle([a])
	acts["A"] = a
	arms["rounds"] = K.rounds([a])
	# ---- the enemy
	for f: Dictionary in enemies():
		K.fall(f)
		foes.append(f)
	var p2 := two_up(S2END)
	two["fall"] = V.ragdoll(p2, {"all": Vector3(0.8, 0.3, 0.1), "chest": Vector3(2.2, 0.7, 0.2), "sh_l": Vector3(1.6, 0.8, 0.2), "neck": Vector3(1.7, 0.4, 0.1), "crown": Vector3(1.0, 0.2, 0.0)}, 2.4, {"tone": 0.35, "fade": 0.2})
	two["gun"] = V.toss(V.gun_x(p2), Vector3(0.6, 0.3, 0.6), Vector3(1.5, 2.0, 1.0), 2.4)
	var p3 := top_up(TOPEND)
	var v3 := Vector3(3.3, -0.6, 1.0)
	top["fall"] = V.ragdoll(p3, {"all": v3 * 0.75, "chest": v3 * 0.35, "neck": v3 * 0.4, "crown": v3 * 0.3}, 3.0, {"tone": 0.35, "fade": 0.3})
	top["gun"] = V.toss(V.gun_x(p3), v3 * 0.8 + Vector3(0, 0.8, 0.5), Vector3(2.0, 3.0, 1.0), 3.0)
	# ---- walls
	var low := func(y: float) -> float: return 0.72 + 0.14 * sin(y * 5.0)
	for w: Array in [[8.45, -6.05, -4.45], [8.10, -3.05, -1.60], [8.90, 4.70, 6.25], [6.75, 7.10, 8.55]]:
		walls.append(K.bricks(w[0], w[1], w[2], low, 0.18))
	walls.append(K.bags(14.1, -2.2, 0.2))
	var line: Array = K.bags(22.4, -5.2, -1.6) + K.bags(22.4, -0.3, 5.4)
	var back: Array = K.bricks(25.9, -1.7, 0.5, func(y: float) -> float: return 0.90 + 0.12 * sin(y * 3.0), 0.18) + K.bricks(25.9, 3.2, 5.2, func(y: float) -> float: return 0.90 + 0.10 * sin(y * 3.0), 0.18)
	var bl: Array = []
	for i in SALVO.size():
		bl.append({"t": tub[i][5], "p": (SALVO[i][3] as Vector3) + Vector3(-0.15, 0, -0.1), "size": SALVO[i][4]})
	var spots: Array = []
	for c: Dictionary in DK.bots.map(func(b): return b.gnd) + [a]:
		for k: String in ["l", "r"]:
			for q: Dictionary in c.pl[k]:
				spots.append(q.s)
	var keep := func(x: Vector3) -> bool:
		for s: Vector3 in spots:
			if absf(s.x - x.x) < 0.62 and absf(s.y - x.y) < 0.58:
				return true
		return false
	K.burst_apart(line, bl, keep)
	walls.append(line)
	walls.append(back)
	arms["ok"] = 1

static func man(i: int, t: float) -> Dictionary:
	if i > 0 or t < TK - 0.02:
		return DK.rob(i, t)
	var X := Transform3D(Basis.IDENTITY, Vector3(S1.x - 1.45, S1.y, 0))
	var u := t - TK
	if u < Kn.LEN:
		var p := Kn.world(maxf(0.0, u))
		p["root"] = X
		var w := R.ss(-0.02, 0.22, u) as float
		if w < 1.0:      # out of the run into the clip's first stance
			var a := DK.rob(0, t)
			var o := R.mix(DK.parts(a), DK.parts(p), w)
			DK._legkeys(o, a)
			for k: String in ["l", "r"]:
				o["f" + k] = (a["f" + k] as Vector3).lerp((a.root as Transform3D).affine_inverse() * (X * (p["f" + k] as Vector3)), w)
				o["f" + k + "yaw"] = lerpf(a["f" + k + "yaw"], p["f" + k + "yaw"], w)
				o["f" + k + "pitch"] = lerpf(a["f" + k + "pitch"], p["f" + k + "pitch"], w)
				o.erase("k" + k)
			o["root"] = (a.root as Transform3D).interpolate_with(X, w)
			o.erase("pins")
			return o
		return p
	return K.rob(acts.A, t)

static func squad(t: float) -> Array:
	setup()
	var g := ground(t)
	var o: Array = []
	for i in DK.bots.size():
		if t > float(DK.bots[i].off) + 0.35:      # still aboard: drawn in effects(), the hull's shadow covers them
			var p := man(i, t)
			p["root"] = Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)) * (p.root as Transform3D)
			o.append(p)
	return o

# ================================================================ the enemy
static var foes: Array = []
static var walls: Array = []
static var two := {}
static var top := {}
const S2END := 7.40
const TOPEND := 9.12
static func enemies() -> Array:
	var b: Array = arms.fly.map(func(q): return q[5])
	return [
		{"at": Vector2(23.10, -4.20), "up": 8.95, "b": [[9.50, 4, Vector3(8.4, -5.2, 0.8)], [10.30, 3, Vector3(6.6, -7.4, 0.9)]], "duck": [[9.92, 10.24]], "end": b[0], "vel": Vector3(3.6, -1.2, 2.6)},
		{"at": Vector2(23.10, -2.40), "up": 9.10, "b": [[9.66, 4, Vector3(8.4, -4.9, 0.8)], [10.10, 3, Vector3(8.0, -2.4, 0.9)]], "end": float(b[0]) + 0.02, "vel": Vector3(3.4, 1.4, 2.8)},
		{"at": Vector2(23.10, 0.60), "up": 8.90, "b": [[9.36, 4, Vector3(8.0, -2.2, 0.8)], [10.00, 3, Vector3(8.0, -1.8, 0.7)]], "duck": [[9.62, 9.94]], "end": 10.12, "vel": Vector3(2.0, 0.4, 0.2)},
		{"at": Vector2(23.10, 2.60), "up": 9.05, "b": [[9.55, 4, Vector3(8.8, 5.2, 0.8)], [10.05, 2, Vector3(9.4, 2.0, 0.4)]], "end": 10.24, "vel": Vector3(2.2, -0.6, 0.2)},
		{"at": Vector2(23.10, 4.60), "up": 9.00, "b": [[9.42, 3, Vector3(8.8, 5.6, 0.9)], [10.55, 3, Vector3(6.7, 7.8, 0.8)]], "duck": [[9.74, 10.48]], "end": 10.88, "vel": Vector3(1.9, 0.9, 0.2)},
		{"at": Vector2(26.60, -0.60), "up": 9.35, "b": [[9.85, 4, base(9.95).X * Vector3(9.0, 0.0, 3.4)], [11.75, 3, Vector3(9.8, 0.2, 0.8)], [12.28, 1, Vector3(9.8, 0.2, 0.8)]], "duck": [[10.6, 11.7]], "end": 12.42, "vel": Vector3(2.0, 0.5, 0.2)},
		{"at": Vector2(26.60, 4.20), "up": 9.45, "b": [[9.98, 4, base(10.1).X * Vector3(9.0, 1.0, 3.4)], [11.55, 3, Vector3(8.8, 5.2, 0.8)], [11.90, 1, Vector3(6.8, 7.8, 0.9)]], "duck": [[10.6, 11.5]], "end": 12.02, "vel": Vector3(1.8, -0.8, 0.2)}]

static func two_up(t: float) -> Dictionary:      # looks out over the bags, hears something, turns, sees it, gets his rifle half up
	var a := V.stand()
	a["hyaw"] = 0.12 + 0.30 * sin(t * 0.9)
	a["cyaw"] = 0.05 * sin(t * 0.7 + 1.0)
	a["pel"] = (a.pel as Vector3) + Vector3(0, 0.010 * sin(t * 0.8), 0)
	var h: float = R.ss(6.92, 7.10, t)
	var c: float = R.ss(7.00, 7.32, t)
	a["hyaw"] = lerpf(a.hyaw, 1.05, h)
	a["cyaw"] = float(a.cyaw) + 0.55 * c
	a["pyaw"] = 0.22 * c
	var b := V.aim()
	b["cyaw"] = 0.95
	b["pyaw"] = 0.45
	b["hyaw"] = 1.10
	b["fl"] = a.fl
	b["fr"] = a.fr
	b["flyaw"] = a.flyaw
	b["fryaw"] = a.fryaw
	b["rd"] = Vector3(0.62, 0.74, -0.25)
	b["rp"] = Vector3(0.03, 0.17, 1.27)
	var p := R.mix(a, b, 0.85 * R.ss(7.10, 7.48, t))
	p["root"] = V.place(1.25, Vector3(S2.x, S2.y, 0))
	return p

const DECK := 4.20
static func top_row() -> Dictionary:
	var q := pool(8.6)
	return {"at": Vector2(MAN.x, MAN.y), "face": PI, "b": [[8.58, 4, Vector3(q.x, q.y, 0.3 - DECK)]], "end": TOPEND}

static func top_up(t: float) -> Dictionary:
	var f := top_row()
	var q := pool(t)
	f["face"] = atan2(q.y - MAN.y, q.x - MAN.x)
	var p := K.foe_up(f, t)
	p["root"] = Transform3D(Basis.IDENTITY, Vector3(0, 0, DECK)) * (p.root as Transform3D)
	return p

static func fallen(q: Dictionary, d: float) -> Dictionary:
	var p := V.at(q.fall, d)
	V.put_gun(p, V.at_x(q.gun, d))
	return p

static func one(t: float) -> Dictionary:      # the man at the fire
	var u := maxf(0.0, t - TK)
	var v := Kn.him(u)
	if u < 0.4:
		var w := 1.0 - R.ss(-0.4, 0.3, t - TK)
		v["hyaw"] = float(v.hyaw) + w * (0.25 * sin(t * 1.1) - 0.05)
		v["hpitch"] = float(v.hpitch) - w * 0.16
	v = V.bake(v)
	v["root"] = Transform3D(Basis.IDENTITY, Vector3(S1.x - 1.45, S1.y, 0))
	v["wet"] = Kn.wet(u)
	return v

# ================================================================ the searchlight and its tower
static func pool(t: float) -> Vector2:      # where the beam lies on the ground
	var c := Q.ch([[0.0, 13.0, -9.5], [2.2, 17.0, -2.0], [4.0, 17.5, 6.5], [4.6, 17.2, 7.2], [6.3, 14.9, -1.0], [7.1, 13.6, -7.0], [7.45, 13.2, -7.4], [SEEN, 9.6, -2.9], [8.60, 9.3, -2.5], [9.0, 9.2, -2.6]], t)
	return Vector2(c[0], c[1])

const LEAN := Vector3(0.990, -0.141, 0)
static func tower_x(t: float) -> Transform3D:      # its near leg is shot away: it goes over slowly, then fast, and bounces once
	var b: float = arms.fly[3][5]
	var u := t - b
	if u <= 0.0:
		return Transform3D.IDENTITY
	var a := 1.52 * pow(clampf(u / 1.35, 0.0, 1.0), 2.6)
	if u > 1.35:
		a = 1.52 - 0.07 * absf(sin((u - 1.35) * 7.0)) * exp(-4.0 * (u - 1.35))
	var c := Vector3(21.2, -6.9, 0) + LEAN * 0.9
	var ax := Z.cross(LEAN).normalized()
	return Transform3D(Basis.IDENTITY, c) * Transform3D(Basis(ax, a), Vector3(0, 0, 0.10 * R.ss(0.0, 1.2, u))) * Transform3D(Basis.IDENTITY, -c)

const WOOD := [Color8(38, 32, 25), Color8(56, 47, 36), Color8(74, 63, 48), Color8(92, 79, 61), Color8(110, 95, 74), Color8(134, 118, 94)]
const OLIVE := [Color8(38, 42, 28), Color8(58, 63, 43), Color8(78, 84, 58), Color8(98, 104, 74), Color8(116, 122, 88), Color8(144, 150, 112)]
static func tower(S: Array, T: Dictionary) -> void:
	var c := Vector3(21.2, -6.9, 0)
	var pt := M.part(S, 0)
	var q: Array = []
	for i in 4:
		var s := Vector3([-1, 1, 1, -1][i], [-1, -1, 1, 1][i], 0)
		q.append([c + s * 1.15, c + s * 0.95 + Z * DECK])
		B.rod(pt, T, q[i][0], q[i][1], 0.085, WOOD, 6)
	for i in 4:
		var a: Array = q[i]
		var b: Array = q[(i + 1) % 4]
		for h: Array in [[0.10, 0.50], [0.52, 0.94]]:
			B.rod(pt, T, (a[0] as Vector3).lerp(a[1], h[0]), (b[0] as Vector3).lerp(b[1], h[1]), 0.045, WOOD, 5)
	R.block(S, T, c + Z * (DECK - 0.07), Vector3(1.15, 1.15, 0.07), WOOD, 0.02)
	for s: Array in [[Vector3(-1.10, 0, 0.42), Vector3(0.05, 1.12, 0.42)], [Vector3(0, -1.10, 0.36), Vector3(1.05, 0.04, 0.36)], [Vector3(0, 1.10, 0.36), Vector3(1.05, 0.04, 0.36)]]:      # boarded in front and on the sides, open behind
		R.block(S, T, c + Z * DECK + (s[0] as Vector3), s[1], WOOD, 0.02)

static func lamp(S: Array, T: Dictionary, t: float) -> void:
	var g := pool(t)
	var d := (Vector3(g.x, g.y, 0) - LAMP).normalized()
	var pt := M.part(S, 1)
	B.rod(pt, T, LAMP - Z * 0.40, LAMP - Z * 0.05, 0.04, B.ST, 6)
	M.cyl(pt, T, LAMP - d * 0.05, d, 0.24, 0.20, 12, OLIVE)
	if t < DARK:
		M.cyl(pt, T, LAMP + d * 0.16, d, 0.21, 0.012, 12, R.flat(Color8(255, 250, 214)), {"edge": false})

static func drum(S: Array, T: Dictionary, c: Vector3, rp: Array) -> void:
	var pt := M.part(S, 0)
	M.cyl(pt, T, c + Z * 0.44, Z, 0.29, 0.44, 12, rp)
	for h: float in [0.30, 0.60]:
		M.cyl(pt, T, c + Z * h, Z, 0.305, 0.018, 12, rp)

const RUST := [Color8(44, 30, 24), Color8(66, 44, 34), Color8(88, 58, 44), Color8(106, 72, 55), Color8(122, 86, 67), Color8(146, 108, 88)]
const TR := Vector3(28.6, -4.2, 0)
static func truck(S: Array, T: Dictionary, OLIVE: Array) -> void:      # fuel truck, nose to the attack
	var c := Vector3.ZERO
	R.block(S, T, c + Vector3(0.2, 0, 0.80), Vector3(2.9, 0.55, 0.14), B.FR, 0.02)
	R.block(S, T, c + Vector3(-2.15, 0, 1.55), Vector3(0.75, 1.08, 0.72), OLIVE, 0.08)
	R.block(S, T, c + Vector3(-2.72, 0, 1.86), Vector3(0.20, 0.90, 0.26), B.FR, 0.02)
	var pt := M.part(S, 0)
	M.cyl(pt, T, c + Vector3(0.95, 0, 1.78), Vector3(1, 0, 0), 0.92, 2.05, 16, OLIVE)
	for x: float in [-0.4, 0.95, 2.3]:
		M.cyl(pt, T, c + Vector3(x, 0, 1.78), Vector3(1, 0, 0), 0.945, 0.04, 16, OLIVE)
	for x: float in [-2.1, 1.1, 2.3]:
		for s: float in [-1.0, 1.0]:
			M.cyl(pt, T, c + Vector3(x, s * 0.92, 0.50), Vector3(0, 1, 0), 0.50, 0.17, 14, B.FR)

const DUMP := [Vector3(27.2, 1.7, 0), Vector3(27.2, 2.4, 0), Vector3(27.2, 3.1, 0), Vector3(27.85, 2.05, 0), Vector3(27.85, 2.75, 0), Vector3(28.5, 2.4, 0), Vector3(28.5, 1.7, 0), Vector3(28.5, 3.1, 0)]
static func drum_x(i: int, t: float) -> Transform3D:
	var d := t - float(arms.fly[1][5]) - 0.02 * (i % 3)
	var p: Vector3 = DUMP[i]
	if d <= 0.0:
		return Transform3D(Basis.IDENTITY, p)
	var a := p - Vector3(27.7, 2.4, 0)
	var h := K.hs(i, 3.0)
	var v := (a * Vector3(1, 1, 0)).normalized().rotated(Z, h - 0.5) * (3.0 + 2.5 * h) + Vector3(1.4, 0, 0) + Z * (6.0 + 4.0 * K.hs(i, 7.0))
	var c := R.bounce(p + Z * 0.44, v, d, 0.30, 0.3, 0.3, h * 6.0, 8.0)
	var x: Vector3 = c[1]
	x = Vector3(0, 0, 1).slerp(x, R.ss(0.0, 0.15, d)) if x.z > -0.95 else x
	var y := x.cross(Vector3(0.3, 1, 0.1)).normalized()
	return Transform3D(Basis(y, x.cross(y), x), (c[0] as Vector3)) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.44))

const FIRE := Vector3(11.65, 1.75, 0)      # fire barrel the two sentries stand round
static var _st: Array = [-1.0, []]
static func stage(T: Dictionary, t: float) -> Array:      # everything solid that is not a robot or the ship, scene space
	if float(_st[0]) != t:
		var S: Array = []
		var g := ground(t)
		var o := Vector3(-g.x, -g.y, 0)
		for i in walls.size():
			K.draw_wall(S, T, "nw%d" % i, walls[i], t, o)
		for i in foes.size():
			if t > 6.5:
				K.draw_foe(S, T, "nf%d" % i, foes[i], t, o)
		if t < float(arms.fly[1][5]):
			K.still(S, "dump", o, func(P: Array) -> void:
				for q: Vector3 in DUMP:
					drum(P, T, q, RUST))
		else:
			for i in DUMP.size():
				var n := S.size()
				drum(S, T, Vector3.ZERO, RUST)
				R._move(S, n, S.size(), Transform3D(Basis.IDENTITY, o) * drum_x(i, t))
		K.still(S, "still", o, func(P: Array) -> void:
			drum(P, T, FIRE, RUST)
			R.block(P, T, Vector3(12.9, -2.9, 0.30), Vector3(0.36, 0.55, 0.30), OLIVE)
			R.block(P, T, Vector3(13.0, -2.75, 0.78), Vector3(0.24, 0.36, 0.18), OLIVE)
			R.block(P, T, Vector3(12.6, 3.6, 0.28), Vector3(0.50, 0.34, 0.28), OLIVE)
			pass)
		var b3: float = arms.fly[2][5]
		var wr := R.ss(0.0, 0.5, t - b3) as float      # tyres burst, it drops on its rims and leans
		K.still(S, "truck%d" % int(wr * 20.0), o, func(P: Array) -> void:
			var n := P.size()
			truck(P, T, OLIVE if t < b3 + 0.05 else B.FR)
			R._move(P, n, P.size(), Transform3D(Basis(Vector3(1, 0, 0), 0.13 * wr) * Basis(Vector3(0, 1, 0), 0.05 * wr), TR + Vector3(0.4, -0.3, -0.10) * wr)))
		var first := S.size()
		tower(S, T)
		lamp(S, T, t)
		R._move(S, first, S.size(), Transform3D(Basis.IDENTITY, o) * tower_x(t))
		first = S.size()
		V.build(S, T, one(t))
		var d := t - S2END
		V.build(S, T, two_up(t) if d < 0.0 else fallen(two, d))
		if t > 5.0:
			d = t - TOPEND
			V.build(S, T, top_up(t) if d < 0.0 else fallen(top, d))
		R._move(S, first, S.size(), Transform3D(Basis.IDENTITY, o))
		_st = [t, S]
	return _st[1]

static func props(S: Array, T: Dictionary, t: float) -> void:
	setup()
	var g := ground(t)
	var o := Vector3(g.x, g.y, 0)
	for i in SALVO.size():
		K.scorch(S, (SALVO[i][3] as Vector3) * Vector3(1, 1, 0) - o, t - float(arms.fly[i][5]), 1.35 * float(SALVO[i][4]))
	if t < DARK:      # the pool of light on the ground
		var q := pool(t)
		var c := Vector3(q.x, q.y, 0)
		var a := (c - LAMP) * Vector3(1, 1, 0)
		var pt := M.part(S, 0)
		pt["bias"] = -40.0
		for i in 6:
			var w := PackedVector3Array()
			var r := 1.75 * (1.0 - 0.11 * i)
			for j in 22:
				var e := TAU * j / 22.0
				var v := Vector3(cos(e) * r * (1.15 + a.length() * 0.035), sin(e) * r, 0).rotated(Z, atan2(a.y, a.x))
				w.append(c - o + v + Z * (0.006 + 0.002 * i))
			pt.dec.append({"k": "poly", "w": w, "col": Color(1.0, 0.97, 0.80, 0.135), "team": false, "n": Vector3.ZERO})
	for p in stage(T, t):
		var q := M.part(S, p.layer)
		for f in p.f:
			q.f.append({"w": f.w, "n": Vector3.ZERO, "c": f.c, "rp": f.rp, "team": false, "t": 0, "dt": 0, "edge": false, "glass": false})
		q.sum = p.sum
		q.n = p.n
	FX.shadow(S, seen(t))
	var n := S.size()
	packs(S, T, t, true)
	R._move(S, n, S.size(), Transform3D(Basis.IDENTITY, -o))

static func packs(S: Array, T: Dictionary, t: float, shadow: bool) -> void:
	DK.packs(S, T, t, shadow)

# ================================================================ fire and light
static func burn(S: Array, c: Vector3, r: float, k: float, t: float, seed: int) -> void:      # fire that stays on the ground: tongues that stand, lobes that tear off and rise, sooty smoke
	if k < 0.02:
		return
	for i in 5:
		var h := K.hs(i, seed)
		var a := TAU * (i * 0.2 + 0.1 * h)
		FX.flame(S, c + Vector3(cos(a), sin(a), 0) * r * 0.62 * (0.4 + 0.6 * h), Vector3(0.12 * sin(t * 3.0 + i + seed), 0.10 * sin(t * 2.3 + i * 2.0), 1.0).normalized(), r * (0.36 + 0.26 * h), k * (0.95 + 0.25 * sin(t * (7.0 + i) + seed)), t + h, seed + i, 9.5, 0.50)
	var pt := M.part(S, 8)
	for i in 9:
		var u := fposmod(t * (1.15 + 0.35 * K.hs(i, seed + 2)) + K.hs(i, seed + 4), 1.0)
		var h := K.hs(i + floorf(t * 1.15), seed)
		var q := c + Vector3((h - 0.5) * r * 1.5 + 0.35 * u, (K.hs(i, seed + 7.0) - 0.5) * r * 1.5, r * (0.5 + 2.3 * u))
		for e in 3:
			R.puff(pt, q, r * (0.52 - 0.13 * e) * (1.0 - 0.75 * u), Color(1.0, 0.36 + 0.22 * e, 0.07 + 0.16 * e, 0.075 * k * sin(PI * minf(1.0, u + 0.25))))
	for i in 7:
		var u := fposmod(t * 0.42 + i / 7.0, 1.0)
		FX.soft(pt, c + Vector3(1.6 * u * u + 0.4 * sin(i * 2.0 + t * 0.5) * u, -0.5 * u, r * 1.9 + 5.0 * u), r * (0.5 + 1.5 * u), Color(0.20, 0.18, 0.17, 0.17 * k * sin(PI * u)))

static func effects(S: Array, T: Dictionary, t: float) -> void:
	setup()
	S.append_array(stage(T, t))
	var first := S.size()
	FX.ship(S, T, seen(t))
	K.panels(S, first)
	first = S.size()
	DK.aboard(S, T, t)
	DK.packs(S, T, t)
	DK.fx(S, T, t)
	FX.downwash(S, T, t, world, Callable(), 0.75)
	# the knife
	var X := Vector3(S1.x - 1.45, S1.y, 0)
	V.hurt(S, T, V.pt(Kn.alive(Kn.STAB), "chest", V.NECK_R) + X, Vector3(0.1, 1.0, 0.25), t - TK - Kn.STAB, 0.6, 3)
	V.hurt(S, T, (V.at(two.fall, 0.0).pel as Vector3) + Z * 0.4, Vector3(0.4, 0.1, 0.3), t - S2END, 0.6, 4)
	V.thud(S, (V.at(two.fall, 0.8).pel as Vector3) * Vector3(1, 1, 0), t - S2END - 0.6, 0.28, 0.8)
	V.thud(S, (V.at(top.fall, 1.3).pel as Vector3) * Vector3(1, 1, 0), t - TOPEND - 1.05, 0.40, 0.9)
	# fire barrel
	FX.flame(S, FIRE + Z * 0.80, Vector3(0.10 * sin(t * 2.1), 0.10 * sin(t * 1.7 + 1.0), 1).normalized(), 0.30, 1.05 + 0.15 * sin(t * 8.0), t, 11, 5.6)
	# searchlight
	var pt := M.part(S, 8)
	if t < DARK:
		var q := pool(t)
		var e := Vector3(q.x, q.y, 0.0)
		for i in 2:
			var w := 1.0 - 0.45 * i
			var pts: Array = []
			var rad: Array = []
			var cols: Array = []
			for j in 15:
				var x := 0.02 + 0.94 * j / 14.0
				pts.append(LAMP.lerp(e, x))
				rad.append(lerpf(0.20, 1.50, x) * w)
				cols.append(Color(1.0, 0.97, 0.82, 0.05 + 0.25 * pow(1.0 - x, 2.2)))
			FX.tubes(pt, pts, rad, cols, 10)
	else:
		R.sparks(S, T, LAMP, t - DARK, 18, 4.5, Vector3(-0.6, 0.4, 0.6), 0.6, 5)
		if t < DARK + 0.10:
			for i in 3:
				R.puff(pt, LAMP, 0.55 - 0.15 * i, Color(1.0, 0.85, 0.5, 0.22))
	# the tower gunner
	var tr := top_row()
	var n := S.size()
	K.foe_shots(S, T, t, tr, 31)
	R._move(S, n, S.size(), Transform3D(Basis.IDENTITY, Z * DECK))
	for i in foes.size():
		var f: Dictionary = foes[i]
		K.foe_shots(S, T, t, f, i)
		var d := t - float(f.end)
		if d > 0.0 and d < 1.6:
			V.hurt(S, T, (f.fall[0].pel as Vector3) + Vector3(-0.1, 0, 0.45), (f.vel as Vector3).normalized() * -0.4 + Vector3(0, 0, 0.3), d, 0.6, i + 2)
			V.thud(S, (V.at(f.fall, 0.8).pel as Vector3) * Vector3(1, 1, 0), d - 0.6, 0.30, 0.8)
	for i in SALVO.size():
		var q: Array = arms.fly[i]
		var d := t - float(q[0])
		if d >= 0.0 and d < 4.0:
			FX.missile(S, T, d, q[1], q[2], q[3], q[4])
		FX.blast(S, T, q[3], t - float(q[5]), SALVO[i][4])
	var b2: float = arms.fly[1][5]
	FX.blast(S, T, Vector3(29.2, 4.6, 1.0), t - b2 - 0.24, 1.25)
	FX.blast(S, T, Vector3(26.4, 0.2, 0.8), t - b2 - 0.42, 0.9)
	var b3: float = arms.fly[2][5]
	FX.blast(S, T, Vector3(30.6, -5.4, 2.0), t - b3 - 0.20, 1.35)
	burn(S, Vector3(27.8, 2.4, 0.05), 1.3, R.ss(b2 + 0.15, b2 + 0.7, t), t, 3)
	burn(S, Vector3(29.7, -4.5, 1.3), 1.25, R.ss(b3 + 0.15, b3 + 0.7, t), t, 7)
	burn(S, Vector3(23.4, -3.5, 0.05), 0.55, 0.8 * R.ss(11.0, 11.6, t) * (1.0 - 0.4 * R.ss(13.0, 16.0, t)), t, 12)
	var sh: Array = arms.shots
	FX.cannon(S, T, t, sh.map(func(s): return s.t), func(_t0, i): return sh[i].m, func(_t0, i): return sh[i].hit)
	K.draw_rounds(S, T, t, arms.rounds)
	K.steps(S, t, [acts.A])
	var g := ground(t)
	R._move(S, first, S.size(), Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)))

# ================================================================ for the probe in out/night
static func solids() -> Array:
	var o: Array = []
	for w: Array in [[8.45, -6.05, -4.45], [8.10, -3.05, -1.60], [8.90, 4.70, 6.25], [6.75, 7.10, 8.55]]:
		o.append([Vector3(float(w[0]) - 0.18, w[1], 0), Vector3(float(w[0]) + 0.18, w[2], 0.8), "wall %.1f" % float(w[1])])
	o.append([FIRE - Vector3(0.29, 0.29, 0), FIRE + Vector3(0.29, 0.29, 0.88), "barrel"])
	o.append([Vector3(13.95, -2.2, 0), Vector3(14.9, 0.2, 0.86), "post bags"])
	o.append([Vector3(12.5, -3.5, 0), Vector3(13.3, -2.3, 0.96), "crate"])
	o.append([Vector3(12.1, 3.25, 0), Vector3(13.1, 3.95, 0.56), "crate2"])
	o.append([Vector3(22.25, -5.2, 0), Vector3(22.55, 5.4, 0.86), "line"])
	return o

static func lines() -> Array:
	setup()
	var o: Array = []
	for s: Dictionary in DK.rounds + arms.rounds:
		o.append([s.t, s.p, s.d, s.L, s.i])
	return o
