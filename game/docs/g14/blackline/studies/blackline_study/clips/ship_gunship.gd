extends RefCounted
## Fire support. Six robots are pinned behind broken walls by a machine gun and a sandbag line. The ship slides in low behind them, its left rear gun firing on the way in, noses down, ripples seven missiles
## over their heads and breaks the line; in the same second they rise and bound forward in two halves under its guns. Its fire lifts to the ground beyond before the first robot enters. They hold the position, the ship swings round and covers.
## World metres, x forward, y RIGHT; ground() is the camera. Solid things are drawn in effects() with their shadow alone in props(), so the picture may be made in two layers.
const K = preload("../gunship_kit.gd")
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const FX = preload("../ship_fx.gd")
const V = preload("../victims.gd")
const M = R.M
const Q = K.Q
const Z := Vector3(0, 0, 1)
const LEN := 17.5
const CAM := [[0.0, -1.0, 2.0], [2.9, -3.5, 4.0], [5.6, -3.2, 3.8], [9.0, -0.8, 1.6], [13.4, 6.2, -2.2], [17.5, 6.6, -2.4]]

static func info() -> Dictionary:
	return {"title": "Dropship: fire support", "len": LEN, "loop": false, "cw": 460, "ch": 300, "px": 0.5, "py": 0.71, "views": [0, 315], "K": 4}

static func ground(t: float) -> Vector2:
	var c := Q.ch(CAM, t)
	return Vector2(c[0], c[1])

# ================================================================ the ship
static func P() -> Dictionary:
	return FX.path("gunship", [[0.0, -52, 2.5, 9.0, 26], [1.3, -31, 2.0, 7.6, 31], [2.5, -17.4, 0.8, 6.2, 30], [3.35, -14.0, -0.5, 5.9, 28], [5.3, -13.0, -2.0, 6.0, -4], [7.0, -11.8, -4.6, 6.2, -28], [9.4, -9.0, -8.6, 6.4, -28], [12.4, -2.6, -11.4, 6.4, -10], [14.8, 0.8, -11.8, 6.3, 5], [17.5, 1.6, -11.9, 6.3, 8]], LEN, {"in": true, "mass": 0.34, "nose": 0.75})

const SALVO := [[3.62, "belly_l", 1, Vector3(11.70, 0.80, 0.50)], [3.80, "belly_r", 1, Vector3(11.75, -2.00, 0.45)], [3.98, "belly_l", 0, Vector3(11.70, 3.70, 0.45)], [4.16, "belly_r", 0, Vector3(16.05, 2.20, 0.50)],
	[4.34, "belly_l", 2, Vector3(12.30, -0.70, 0.10)], [4.52, "belly_r", 2, Vector3(16.05, -0.20, 0.40)], [4.70, "belly_l", 4, Vector3(12.20, 5.10, 0.20)],
	[6.10, "roof", 1, Vector3(16.10, 4.70, 0.50)], [6.36, "roof", 0, Vector3(19.60, -1.60, 0.05)]]
const G_CHIN := [[2.80, 5, Vector3(10.4, 5.2, 0.1), Vector3(11.3, 2.6, 0.5)], [5.80, 5, Vector3(10.6, -7.3, 0.1), Vector3(12.5, -6.05, 0.7)], [6.80, 5, Vector3(10.9, 5.9, 0.1), Vector3(11.5, 7.7, 0.6)],
	[7.95, 5, Vector3(15.4, -4.4, 0.2), Vector3(15.8, -1.8, 0.6)], [8.90, 4, Vector3(11.5, 7.6, 0.5), Vector3(11.5, 6.2, 0.5)], [9.70, 5, Vector3(23.0, -6.0, 0.05), Vector3(24.0, -1.0, 0.05)], [10.95, 5, Vector3(23.5, 1.0, 0.05), Vector3(24.0, 6.0, 0.05)]]
const G_LEFT := [[2.95, 6, Vector3(10.0, -8.4, 0.1), Vector3(11.4, -5.2, 0.5)]]
const G_RIGHT := [[7.55, 6, Vector3(15.3, -4.8, 0.1), Vector3(15.8, -1.4, 0.6)], [8.45, 6, Vector3(15.2, -0.8, 0.1), Vector3(15.9, 2.4, 0.6)]]

static func base(t: float) -> Dictionary:      # without the turning guns
	var st := FX.fly(P(), t)
	var dip: float = R.curve([[2.75, 0.0], [3.55, 0.15], [5.2, 0.15], [6.4, 0.09], [9.0, 0.08], [11.0, 0.02], [12.5, 0.05]], t)      # noses down on the target; the thrusters lean back to hold it there
	var kr := 0.0
	var kn := 0.0
	for q: Array in SALVO:      # every launch pushes back at its own corner
		var d := t - float(q[0])
		if d > 0.0 and d < 1.6:
			var w := exp(-3.2 * d) * sin(d * 7.0)
			kn += 0.0075 * w
			kr += (0.006 if q[1] == "belly_l" else (-0.006 if q[1] == "belly_r" else 0.0)) * w
	var X: Transform3D = st.X
	st["X"] = X * Transform3D(Basis(Vector3(0, 1, 0), dip - kn) * Basis(Vector3(1, 0, 0), kr), Vector3.ZERO)
	var tl: Array = []
	for i in 4:
		tl.append(clampf(float(st.tilts[i]) - dip / 0.38, -0.85, 1.2))
	st["tilts"] = tl
	st["gear"] = 0.0
	st["missiles"] = snappedf(R.ss(2.35, 3.35, t) * (1.0 - R.ss(9.6, 10.8, t)), 0.01)
	st["aa"] = snappedf(R.ss(4.9, 5.75, t) * (1.0 - R.ss(9.0, 10.0, t)), 0.01)
	st["aa_yaw"] = snappedf(R.curve([[5.6, 0.0], [6.05, 0.30], [8.4, 0.34], [8.9, 0.0]], t), 0.01)
	return st

static var arms := {}
static func state(t: float) -> Dictionary:      # world metres
	setup()
	var st := base(t)
	st["guns"] = {"chin": K.look(arms.chin, t), "rear_l": K.look(arms.rear_l, t), "rear_r": K.look(arms.rear_r, t)}
	return st

static func seen(t: float) -> Dictionary:      # as the picture sees it
	var st := state(t)
	var g := ground(t)
	st["X"] = Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)) * (st.X as Transform3D)
	return st

# ================================================================ the robots
static func plan() -> Array:
	var down := [[0.0, 2.3], [4.2, 2.3], [4.6, 1.0], [12.0, 1.0], [14.0, 0.5]]
	return [
		{"nm": "L1", "at": Vector2(-3.72, -5.85), "o": 0.10, "hu": down, "look": [[0.0, 0.5], [0.9, 0.5], [1.2, -0.4], [2.2, -0.4], [2.5, 0.1]], "up": [[2.55, 3.30], [4.10, 99.0]],
			"mv": [[4.42, 6.60, [Vector2(-1.9, -7.35), Vector2(3.30, -6.15)], 1.0, {}], [9.35, 12.30, [Vector2(3.6, -7.3), Vector2(4.7, -7.7), Vector2(7.5, -8.2), Vector2(11.8, -8.6), Vector2(14.3, -7.0)], 1.0, {"th": -62}]],
			"fire": [[2.70, 3, Vector3(12.6, -6.0, 1.05)], [4.18, 2, Vector3(12.6, -6.0, 1.05)], [6.72, 2, Vector3(12.6, -3.9, 0.95)], [7.02, 3, Vector3(12.6, -3.9, 1.10)], [7.74, 2, Vector3(16.6, -2.6, 0.95)], [8.42, 3, Vector3(16.6, -2.6, 0.95)], [12.75, 2, Vector3(24.0, -17.0, 0.5)]]},
		{"nm": "L2", "at": Vector2(-3.72, -4.60), "o": 0.32, "hu": [[0.0, 2.3], [6.2, 1.8], [6.8, 1.0], [14.0, 0.5]], "look": [[0.0, -0.3], [1.5, -0.35], [1.8, 0.6], [2.8, 0.6], [3.1, 0.0]], "up": [[0.55, 1.12], [3.50, 99.0]],
			"mv": [[6.55, 9.45, [Vector2(-2.45, -3.15), Vector2(3.0, -3.3), Vector2(7.65, -3.7)], 1.0, {}], [11.95, 14.25, [Vector2(8.0, -2.65), Vector2(9.0, -2.3), Vector2(11.6, -2.3), Vector2(15.0, -2.9)], 1.0, {"th": -8}]],
			"fire": [[0.66, 3, Vector3(12.6, -3.9, 1.05)], [3.70, 2, Vector3(12.6, -6.0, 1.05)], [4.60, 3, Vector3(12.6, -5.6, 1.0)], [5.22, 3, Vector3(12.6, -3.9, 0.95)], [5.95, 2, Vector3(12.6, -3.9, 0.95)], [9.66, 2, Vector3(16.6, -2.6, 0.95)], [10.34, 3, Vector3(16.65, -2.6, 1.10)], [11.10, 2, Vector3(20.0, -5.0, 0.6)]]},
		{"nm": "C1", "at": Vector2(-3.72, -0.65), "o": 0.21, "hu": [[0.0, 2.3], [6.2, 1.8], [6.8, 1.0], [14.0, 0.5]], "look": [[0.0, 0.7], [0.7, 0.7], [1.0, 0.2], [2.0, 0.2], [2.3, -0.8], [3.0, -0.8], [3.3, 0.0]], "up": [[3.62, 99.0]],
			"mv": [[6.80, 9.72, [Vector2(-2.45, -2.05), Vector2(3.0, -1.5), Vector2(7.65, -0.55)], 1.0, {}], [12.10, 14.55, [Vector2(8.0, 0.45), Vector2(9.0, 0.75), Vector2(11.8, -0.3), Vector2(15.0, -0.75)], 0.0, {"th": 4}]],
			"fire": [[3.82, 2, Vector3(12.6, 2.4, 1.0)], [4.72, 3, Vector3(12.6, -3.9, 0.95)], [5.50, 2, Vector3(16.6, -2.6, 0.95)], [6.28, 2, Vector3(16.6, -2.6, 0.95)], [9.94, 2, Vector3(16.6, -2.9, 0.95)], [10.75, 2, Vector3(20.0, 0.5, 0.6)]]},
		{"nm": "C2", "at": Vector2(-3.72, 0.65), "o": 0.44, "hu": down, "look": [[0.0, -0.6], [1.1, -0.6], [1.4, 0.3], [2.4, 0.3], [2.7, 0.0]], "up": [[1.55, 2.15], [4.06, 99.0]],
			"mv": [[4.34, 6.50, [Vector2(-2.45, 2.10), Vector2(3.30, 1.50)], 1.0, {}], [9.48, 12.30, [Vector2(3.6, 2.65), Vector2(4.8, 2.85), Vector2(7.4, 2.1), Vector2(10.9, 1.7), Vector2(13.1, 1.6)], 0.0, {"th": 20, "raise": 11.10}]],
			"fire": [[1.64, 3, Vector3(12.6, 1.0, 1.05)], [6.62, 2, Vector3(16.6, 4.4, 0.95)], [7.04, 3, Vector3(16.6, -2.2, 0.95)], [7.86, 2, Vector3(12.6, 7.2, 0.95)], [8.52, 3, Vector3(16.6, -2.4, 0.95)], [12.52, 2, Vector3(22.0, 4.0, 0.6)]]},
		{"nm": "R1", "at": Vector2(-3.72, 4.60), "o": 0.05, "hu": [[0.0, 2.3], [6.2, 1.8], [6.8, 1.0], [14.0, 0.5]], "look": [[0.0, 0.2], [0.8, 0.2], [1.1, 0.8], [1.9, 0.8], [2.2, 0.0]], "up": [[2.30, 2.95], [3.72, 99.0]],
			"mv": [[6.68, 9.60, [Vector2(-2.45, 3.15), Vector2(3.0, 3.6), Vector2(7.65, 3.9)], 1.0, {}], [12.00, 14.45, [Vector2(8.0, 4.95), Vector2(9.0, 5.35), Vector2(11.8, 4.9), Vector2(15.0, 4.1)], 1.0, {"th": 14}]],
			"fire": [[2.42, 3, Vector3(12.6, 3.4, 1.05)], [3.90, 2, Vector3(12.6, 7.2, 1.0)], [4.68, 3, Vector3(12.6, 7.2, 0.95)], [5.36, 2, Vector3(12.6, 7.2, 0.95)], [6.10, 3, Vector3(12.6, 7.2, 0.95)], [9.80, 3, Vector3(12.6, 7.2, 0.95)], [10.50, 2, Vector3(12.6, 7.2, 0.95)]]},
		{"nm": "R2", "at": Vector2(-3.72, 5.85), "o": 0.37, "hu": down, "look": [[0.0, -0.5], [1.4, -0.5], [1.7, 0.5], [2.6, 0.5], [2.9, 0.0]], "up": [[3.05, 3.60], [4.16, 99.0]],
			"mv": [[4.54, 6.66, [Vector2(-1.9, 7.35), Vector2(3.30, 6.30)], 1.0, {}], [9.40, 12.50, [Vector2(3.6, 7.5), Vector2(4.7, 7.85), Vector2(7.2, 8.7), Vector2(11.0, 9.6), Vector2(14.3, 7.7)], 1.0, {"th": 66, "raise": 10.80}]],
			"fire": [[3.16, 2, Vector3(12.6, 7.2, 1.05)], [6.80, 3, Vector3(12.6, 7.2, 0.95)], [7.42, 2, Vector3(12.6, 7.2, 0.95)], [8.20, 3, Vector3(16.6, 4.4, 0.95)], [11.12, 3, Vector3(12.65, 7.2, 1.10)], [12.95, 2, Vector3(22.0, 19.0, 0.5)]]}]

# ================================================================ the enemy
const TOP := Vector3(-2.10, 0, 0)
static func enemies() -> Array:
	var bm: Array = arms.boom
	var hull := func(t: float, p: Vector3) -> Vector3: return (base(t).X as Transform3D) * p
	return [
		{"at": Vector2(12.75, 0.75), "hmg": 1, "gap": 0.085, "b": [[0.10, 11, Vector3(-2.0, -0.5, 0.85)], [1.30, 9, Vector3(-2.0, -5.2, 0.85)], [2.35, 9, Vector3(-2.0, 5.2, 0.85)], [3.45, 9, Vector3(-2.0, 0.6, 0.85)]], "end": bm[0], "vel": Vector3(4.2, -1.0, 2.6)},
		{"at": Vector2(12.80, 1.70), "b": [[0.75, 3, Vector3(-2.0, 1.1, 0.8)], [2.95, 3, Vector3(-2.0, 1.3, 0.7)]], "end": float(bm[0]) + 0.02, "vel": Vector3(3.2, 2.6, 2.2)},
		{"at": Vector2(12.65, -1.70), "b": [[0.40, 4, Vector3(-2.0, -1.0, 0.9)], [1.75, 4, hull.call(1.8, Vector3(9.0, -2.0, 3.6))], [2.55, 3, hull.call(2.6, Vector3(7.0, -1.0, 3.6))]], "duck": [[2.95, 3.9]], "end": bm[1], "vel": Vector3(3.8, 0.8, 2.6)},
		{"at": Vector2(12.65, -3.90), "b": [[0.90, 3, Vector3(-2.0, -4.4, 0.9)], [3.30, 3, Vector3(-2.0, -4.9, 0.9)], [6.78, 2, Vector3(3.2, -6.2, 0.6)]], "duck": [[1.10, 1.9], [2.1, 3.0], [4.35, 6.72]], "end": 7.13, "vel": Vector3(1.9, 0.7, 0.2)},
		{"at": Vector2(12.65, 3.45), "b": [[0.25, 3, Vector3(-2.0, 4.3, 0.9)], [1.95, 4, hull.call(2.05, Vector3(8.0, 1.0, 3.6))], [3.20, 3, hull.call(3.3, Vector3(8.0, 1.0, 3.6))]], "end": bm[2], "vel": Vector3(3.6, -0.8, 2.9)},
		{"at": Vector2(12.65, 7.20), "b": [[0.60, 4, Vector3(-2.0, 5.6, 0.9)], [1.60, 3, Vector3(-2.0, 4.6, 0.8)], [2.75, 3, Vector3(-2.0, 6.0, 0.9)], [11.04, 2, Vector3(9.5, 9.2, 1.0)]], "duck": [[3.95, 10.98]], "end": 11.24, "vel": Vector3(1.5, -1.5, 0.2)},
		{"at": Vector2(12.65, -6.05), "b": [[0.35, 3, Vector3(-2.0, -5.9, 0.9)], [1.55, 4, Vector3(-2.0, -6.2, 0.7)], [2.45, 3, Vector3(-2.0, -5.0, 0.9)], [5.55, 3, Vector3(2.0, -6.8, 0.5)]], "duck": [[2.92, 3.6], [4.2, 5.45]], "end": 6.27, "vel": Vector3(2.7, 1.7, 1.0)},
		{"at": Vector2(16.75, -2.60), "b": [[0.70, 3, Vector3(-2.0, -1.0, 1.0)], [2.10, 3, Vector3(-2.0, -4.0, 1.0)], [3.85, 3, Vector3(-2.0, 0.0, 1.0)], [10.38, 1, Vector3(7.6, -3.4, 0.8)]], "duck": [[4.4, 10.32]], "end": 10.50, "vel": Vector3(2.0, 0.6, 0.2)},
		{"at": Vector2(16.75, 1.90), "b": [[1.05, 3, Vector3(-2.0, 1.0, 1.0)], [2.70, 4, hull.call(2.8, Vector3(9.0, 0.0, 3.4))], [3.95, 3, Vector3(-2.0, 4.0, 1.0)]], "end": bm[3], "vel": Vector3(3.5, 0.9, 2.7)},
		{"at": Vector2(16.75, 4.45), "b": [[0.50, 3, Vector3(-2.0, 5.0, 1.0)], [2.25, 4, hull.call(2.35, Vector3(8.0, 2.0, 3.6))], [5.95, 3, Vector3(3.2, 1.6, 0.8)]], "duck": [[4.5, 5.85]], "end": bm[7], "vel": Vector3(3.7, -1.6, 2.6)}]

# ================================================================ building it once
static var acts: Array = []
static var rounds: Array = []
static var foes: Array = []
static var walls: Array = []
static var gun_fall: Array = []
static var shots := {}

static func setup() -> void:
	if arms.has("ok") or arms.has("busy"):
		return
	arms["busy"] = 1
	var bm: Array = []
	var fly: Array = []
	for q: Array in SALVO:
		var m := FX.tube(base(q[0]), q[1], q[2])
		var opt := {"v0": 16.0, "acc": 95.0, "speed": 62.0, "bow": 0.36, "size": 1.0, "smoke": 0.42, "dive": Vector3(0.80, 0.0, -0.50)}
		if q[1] == "roof":
			opt.merge({"bow": 0.55, "dive": Vector3(0.55, 0.0, -0.85), "speed": 55.0}, true)
		var tf := FX.missile_time(m.p, m.x, q[3], opt)
		opt["t0"] = q[0]
		fly.append([q[0], m.p, m.x, q[3], opt])
		bm.append(float(q[0]) + tf)
	arms["boom"] = bm
	arms["fly"] = fly
	arms["chin"] = K.swing("chin", [[0.9, Vector2(0.0, -0.35)]] + K.walk_rows(G_CHIN, 0.1, 0.95) + [[11.6, Vector2(0.55, -0.30)], [13.6, Vector2(-0.35, -0.28)], [15.2, Vector2(0.10, -0.30)]], base, LEN, Vector2(2.9, 2.2))
	arms["rear_l"] = K.swing("rear_l", K.walk_rows(G_LEFT, 0.1, 1.9) + [[3.65, Vector2(-1.75, 0.02)], [5.2, Vector2(-2.7, -0.10)], [8.6, Vector2(-1.7, 0.03)], [11.2, Vector2(-0.52, -0.22)], [13.8, Vector2(-0.38, -0.20)]], base, LEN)
	arms["rear_r"] = K.swing("rear_r", [[1.2, Vector2(1.8, 0.05)], [3.6, Vector2(0.9, 0.0)]] + K.walk_rows(G_RIGHT, 0.1, 1.5) + [[9.0, Vector2(0.55, -0.20)], [11.4, Vector2(1.9, 0.02)], [13.2, Vector2(2.8, -0.12)]], base, LEN)
	arms["ok"] = 1
	for k: Array in [["chin", G_CHIN], ["rear_l", G_LEFT], ["rear_r", G_RIGHT]]:      # a shell lands where the barrel really points
		var o: Array = []
		for s: Dictionary in K.walk(k[1]):
			var m := FX.muzzle(state(s.t), k[0], o.size())
			var p: Vector3 = m.p
			var hit: Vector3 = p + (m.x as Vector3) * p.distance_to(s.at)
			if hit.z < 0.05:
				hit = p + (m.x as Vector3) * ((p.z - 0.05) / -(m.x as Vector3).z)
			o.append({"t": s.t, "m": m, "hit": hit, "at": s.at})
		shots[k[0]] = o
	for q: Dictionary in plan():
		acts.append(K.make(q))
	K.settle(acts)
	rounds = K.rounds(acts)
	foes = enemies()
	for f: Dictionary in foes:
		K.fall(f)
	gun_fall = V.toss(V.gun_x(K.foe_up(foes[0], foes[0].end)), Vector3(3.0, -1.6, 3.6), Vector3(2.0, 5.0, 3.0), 3.0)
	var ragged := func(y: float) -> float: return 0.99 - 0.25 * maxf(0.0, sin(y * 7.0 + 0.5))
	var low := func(y: float) -> float: return 0.62 + 0.16 * sin(y * 5.0)
	var second := func(y: float) -> float: return 0.86 + 0.14 * sin(y * 3.0)
	for y: float in [-5.25, 0.0, 5.25]:
		walls.append(K.bricks(-2.15, y - 1.22, y + 1.22, ragged))
	for q: Array in [[4.42, -6.45, -4.9], [4.42, 0.3, 1.85], [4.42, 5.1, 6.65], [8.80, -4.9, -3.55], [8.80, -1.9, -0.65], [8.80, 2.9, 4.25]]:
		walls.append(K.bricks(q[0], q[1], q[2], low, 0.20))
	var line: Array = K.bags(11.95, -7.1, -4.9) + K.bags(11.95, -4.7, -0.95) + K.bags(11.75, -0.35, 1.95) + K.bags(11.95, 2.5, 5.6) + K.bags(11.95, 6.2, 8.2)
	var back: Array = K.bricks(16.05, -4.0, 5.8, second, 0.18)
	var bl: Array = []
	for i in SALVO.size():
		bl.append({"t": bm[i], "p": (SALVO[i][3] as Vector3) + Vector3(-0.15, 0, -0.1), "size": 0.95})
	var spots: Array = []
	for c: Dictionary in acts:
		for k: String in ["l", "r"]:
			for q: Dictionary in c.pl[k]:
				spots.append(q.s)
	var keep := func(e: Vector3) -> bool:
		for s: Vector3 in spots:
			if absf(s.x - e.x) < 0.62 and absf(s.y - e.y) < 0.58:
				return true
		return false
	K.burst_apart(line, bl, keep)
	K.burst_apart(back, bl, keep)
	walls.append(line)
	walls.append(back)

# ================================================================ the picture
static func squad(t: float) -> Array:
	setup()
	var o: Array = acts.map(func(c): return K.rob(c, t))
	K.sign_(o[2], t, 0.72, [[0.0, Vector3(0.13, -0.10, 0.26)], [0.95, Vector3(0.13, -0.10, 0.26)]])      # calls the ship: hand to the side of the head
	K.sign_(o[2], t, 4.02, [[0.0, Vector3(0.05, -0.32, 0.46)], [0.22, Vector3(0.05, -0.32, 0.48)], [0.40, Vector3(0.46, -0.30, 0.10)], [0.62, Vector3(0.46, -0.30, 0.08)]])      # go
	var g := ground(t)
	for p: Dictionary in o:
		p["root"] = Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)) * (p.root as Transform3D)
	return o

static var _st: Array = [-1.0, []]
static func stage(T: Dictionary, t: float) -> Array:      # walls, sandbags and men, scene space
	if float(_st[0]) != t:
		var S: Array = []
		var g := ground(t)
		var o := Vector3(-g.x, -g.y, 0)
		for i in walls.size():
			K.draw_wall(S, T, "gw%d" % i, walls[i], t, o)
		for i in foes.size():
			K.draw_foe(S, T, "gf%d" % i, foes[i], t, o)
		var first := S.size()
		var d := t - float(foes[0].end)
		var X := V.gun_x(K.foe_up(foes[0], t)) if d < 0.0 else V.at_x(gun_fall, d)
		K.hmg(S, B.fx(T, X.origin, X.basis.x, X.basis.z))
		if d < 0.0:
			K.tripod(S, T, X * Vector3(0.42, 0, -0.06), PI)
		R._move(S, first, S.size(), Transform3D(Basis.IDENTITY, o))
		_st = [t, S]
	return _st[1]

static func props(S: Array, T: Dictionary, t: float) -> void:
	setup()
	var g := ground(t)
	for i in SALVO.size():
		K.scorch(S, (SALVO[i][3] as Vector3) * Vector3(1, 1, 0) - Vector3(g.x, g.y, 0), t - float(arms.boom[i]), 1.25)
	for p in stage(T, t):
		var q := M.part(S, p.layer)
		for f in p.f:
			q.f.append({"w": f.w, "n": Vector3.ZERO, "c": f.c, "rp": f.rp, "team": false, "t": 0, "dt": 0, "edge": false, "glass": false})
		q.sum = p.sum
		q.n = p.n
	FX.shadow(S, seen(t))

static func effects(S: Array, T: Dictionary, t: float) -> void:
	setup()
	S.append_array(stage(T, t))
	var first := S.size()
	FX.ship(S, T, seen(t))
	K.panels(S, first)
	first = S.size()
	for i in SALVO.size():
		var q: Array = arms.fly[i]
		var d := t - float(q[0])
		if d >= 0.0 and d < 4.0:
			FX.missile(S, T, d, q[1], q[2], q[3], q[4])
		FX.blast(S, T, q[3], t - float(arms.boom[i]), 0.78)
	for k: String in shots:
		var o: Array = shots[k]
		FX.cannon(S, T, t, o.map(func(s): return s.t), func(_t0, i): return o[i].m, func(_t0, i): return o[i].hit)
	K.draw_rounds(S, T, t, rounds)
	K.steps(S, t, acts)
	for i in foes.size():
		var f: Dictionary = foes[i]
		K.foe_shots(S, T, t, f, i)
		var d := t - float(f.end)
		if d > 0.0 and d < 1.6:
			V.hurt(S, T, (f.fall[0].pel as Vector3) + Vector3(-0.1, 0, 0.45), (f.vel as Vector3).normalized() * -0.4 + Vector3(0, 0, 0.3), d, 0.6, i + 2)
			V.thud(S, (V.at(f.fall, 0.8).pel as Vector3) * Vector3(1, 1, 0), d - 0.6, 0.30, 0.8)
	FX.downwash(S, T, t, base, Callable(), 0.8)
	var g := ground(t)
	R._move(S, first, S.size(), Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)))
