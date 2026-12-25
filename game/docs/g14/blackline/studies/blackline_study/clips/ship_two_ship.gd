extends RefCounted
## Two ships. They come in as a pair, low and close. The far one stops nose to the enemy, breaks the middle of a sandbag line with three missiles and keeps it down with its nose gun, while the near one swings its tail round,
## lands and lets seven robots out over the ramp. Then they change places: the near one lifts, turns its nose in and takes over the guns; the far one shows its tail and drops six more by jetpack on the left flank. A second
## machine gun opens on them; the near ship breaks it. Both teams go in together and hold the line, the two ships side by side over them. One-shot, daylight.
## World metres, x = way of the attack, y RIGHT; ground() is the camera. The ramp run is the one of ship_land_storm (its ship rests at its own origin, tail to -x): W sets it down here, turned half round.
## Solid things are drawn in effects() with their shadow alone in props(): the picture is made in two layers.
const R = preload("../rig.gd")
const FX = preload("../ship_fx.gd")
const K = preload("../gunship_kit.gd")
const DK = preload("../drop_kit.gd")
const V = preload("../victims.gd")
const H = preload("ship_load.gd")
const L = preload("ship_land_storm.gd")
const B = preload("../blackline_model.gd")
const M = R.M
const Q = K.Q
const Z := Vector3(0, 0, 1)
const LEN := 16.6
const A0 := Vector2(-14.0, 6.0)      # where the near ship lands
const HV := Vector2(-14.8, -13.0)    # where the far ship drops its team
const CAM := [[0.0, -25.0, 1.0], [0.8, -18.5, 1.0], [2.0, -10.0, 0.6], [3.4, -6.0, 0.4], [5.4, -3.6, 0.4], [7.6, -3.4, 0.4], [9.6, -4.6, 0.2], [11.6, -2.4, 0.2], [13.6, 0.6, 0.0], [LEN, 1.8, 0.0]]

static func info() -> Dictionary:
	return {"title": "Dropship: two-ship landing", "len": LEN, "loop": false, "cw": 460, "ch": 300, "px": 0.5, "py": 0.74, "views": [315, 270], "K": 4}

static func ground(t: float) -> Vector2:
	var c := Q.ch(CAM, t)
	return Vector2(c[0], c[1])

# ================================================================ the ships
static var W := Transform3D(Basis(Vector3(0, 0, 1), PI), Vector3(-14.0, 6.0, 0))      # ship_land_storm's place -> here
static func lp(x: float, y: float) -> Vector2:      # a point here, as ship_land_storm sees it
	return Vector2(A0.x - x, A0.y - y)

static var _up := false
static func PA() -> void:      # first call names the path: ship_land_storm then flies this one. Pads down 3.30, off again 7.95, both are its own times
	if _up:
		return
	_up = true
	var o: Array = []
	for k: Array in [[-0.45, -51.0, 14.6, 8.8, 6], [0.4, -34.5, 14.6, 7.4, 24], [1.2, -23.4, 15.4, 5.4, 70], [2.0, -16.8, 12.2, 3.2, 136], [2.65, -14.3, 7.4, 1.4, 173], [L.DOWN, A0.x, A0.y, 0.0, 180], [L.LIFT, A0.x, A0.y, 0.0, 180],
			[8.9, -16.2, 8.8, 1.9, 181], [9.7, -19.2, 11.6, 3.8, 203], [10.5, -21.0, 12.4, 4.8, 262], [11.3, -19.0, 12.2, 4.8, 324], [12.1, -15.8, 11.2, 4.5, 354], [13.7, -11.6, 10.4, 4.6, 362], [LEN, -9.6, 10.0, 4.8, 360], [LEN + 1.5, -9.2, 10.0, 4.8, 360]]:
		var p := lp(k[1], k[2])
		o.append([k[0], p.x, p.y, k[3], float(k[4]) - 180.0])
	var P := FX.path("land_storm", o, LEN + 1.0, {"in": true, "touch": [L.DOWN, 2.0], "nose": 0.85, "bank": 0.7})
	var U := FX.path("two_near_lift", o, LEN + 1.0, {"in": true, "nose": 0.85})      # the landing spring holds the height at the ground for good: the climb is added back from the same keys
	for k: String in ["z", "vz", "az"]:
		var a: PackedFloat32Array = P[k]
		var u: PackedFloat32Array = U[k]
		for i in a.size():
			var t := FX.T0 + i * FX.DT
			if t > L.LIFT - 0.6:
				a[i] += u[i] * float(R.ss(L.LIFT - 0.6, L.LIFT - 0.3, t))
		P[k] = a

static func PB() -> Dictionary:
	return FX.path("two_far", [[-0.45, -40.0, -11.6, 10.2, 2], [0.4, -27.0, -12.4, 9.0, 0], [1.3, -15.0, -14.2, 7.6, -2], [2.2, -10.4, -13.8, 7.0, 0], [4.8, -9.2, -11.4, 6.6, 3], [7.4, -9.6, -12.4, 6.6, 0], [8.2, -11.4, -16.8, 6.6, -42], [9.0, -13.8, -17.2, 5.9, -114], [9.7, -14.7, -14.0, 4.3, -168], [10.15, HV.x, HV.y, 3.8, -180], [12.5, HV.x, HV.y, 3.8, -180],
		[13.5, -17.0, -13.6, 5.8, -192], [14.5, -19.6, -15.2, 7.4, -244], [15.5, -17.6, -14.4, 7.8, -310], [LEN, -13.0, -12.6, 7.4, -348], [LEN + 1.5, -10.0, -12.2, 7.2, -360]], LEN, {"in": true, "nose": 0.85, "bank": 0.7})

const SALVO := [      # [time, ship, tubes, tube, target, size]
	[2.35, "B", "belly_l", 1, Vector3(14.40, 6.2, 0.50), 0.95], [2.55, "B", "belly_r", 1, Vector3(14.40, 4.5, 0.45), 0.85], [2.75, "B", "belly_l", 2, Vector3(14.50, 8.1, 0.40), 0.9],
	[11.90, "A", "belly_r", 1, Vector3(14.40, -6.2, 0.50), 1.0], [12.08, "A", "belly_l", 1, Vector3(14.40, -2.8, 0.45), 0.9], [12.26, "A", "belly_r", 2, Vector3(14.40, -9.4, 0.40), 0.9], [12.44, "A", "belly_l", 2, Vector3(17.60, -5.0, 0.50), 0.85]]
const BURSTS := {
	"B chin": [[1.35, 5, Vector3(10.6, 8.6, 0.1), Vector3(14.3, 11.2, 0.5)], [3.75, 5, Vector3(11.4, 0.2, 0.1), Vector3(14.4, 1.8, 0.5)], [4.75, 5, Vector3(12.2, 9.8, 0.1), Vector3(14.6, 11.4, 0.5)], [5.75, 4, Vector3(16.4, 2.0, 0.1), Vector3(17.7, 3.2, 0.7)], [6.65, 5, Vector3(12.4, -3.0, 0.1), Vector3(14.4, -1.6, 0.5)]],
	"A rear_l": [[4.35, 5, Vector3(16.2, 0.6, 0.1), Vector3(18.0, 2.8, 0.6)], [5.85, 5, Vector3(16.4, 1.6, 0.1), Vector3(17.8, 3.4, 0.6)], [7.45, 5, Vector3(16.6, 1.8, 0.1), Vector3(19.4, 2.8, 0.4)]],
	"A rear_r": [[3.95, 5, Vector3(16.0, 10.6, 0.1), Vector3(17.8, 9.2, 0.6)], [5.25, 5, Vector3(16.4, 10.4, 0.1), Vector3(17.7, 8.6, 0.7)], [6.95, 5, Vector3(16.8, 10.0, 0.1), Vector3(19.2, 9.0, 0.4)]],
	"A chin": [[11.45, 4, Vector3(12.6, -7.8, 0.1), Vector3(14.3, -6.4, 0.5)], [13.35, 5, Vector3(46.0, 5.0, 0.05), Vector3(48.0, -2.0, 0.05)], [14.55, 5, Vector3(47.0, 3.0, 0.05), Vector3(48.0, 12.0, 0.05)]]}
static var arms := {}

static func salvo_kick(st: Dictionary, who: String, t: float, dip: float) -> void:      # noses down on the target, every launch pushes back at its own corner
	var kn := 0.0
	var kr := 0.0
	for q: Array in SALVO:
		var a := t - float(q[0])
		if q[1] == who and a > 0.0 and a < 1.6:
			kn += 0.0075 * exp(-3.2 * a) * sin(a * 7.0)
			kr += (0.006 if q[2] == "belly_l" else -0.006) * exp(-3.2 * a) * sin(a * 7.0)
	st["X"] = (st.X as Transform3D) * Transform3D(Basis(Vector3(0, 1, 0), dip - kn) * Basis(Vector3(1, 0, 0), kr), Vector3.ZERO)
	var tl: Array = []
	for i in 4:
		tl.append(clampf(float(st.tilts[i]) - dip / 0.38, -0.85, 1.2))
	st["tilts"] = tl

static func baseA(t: float) -> Dictionary:
	PA()
	var st := L.state(t).duplicate()
	st["X"] = W * (st.X as Transform3D)
	st["spot"] = W
	st["guns"] = {}
	st["missiles"] = snappedf(R.ss(10.7, 11.6, t) * (1.0 - R.ss(14.0, 15.2, t)), 0.01)
	if t > 10.0:
		salvo_kick(st, "A", t, R.curve([[10.8, 0.0], [11.7, 0.08], [13.2, 0.08], [14.6, 0.04]], t))
	return st

static func baseB(t: float) -> Dictionary:
	var st := FX.fly(PB(), t)
	var d := R.ss(8.7, 9.65, t) as float
	d += 0.018 * exp(-5.0 * (t - 9.65)) * sin(30.0 * (t - 9.65)) if t > 9.65 else 0.0
	st["door"] = d * (1.0 - R.ss(12.4, 13.5, t))
	st["gear"] = 0.0
	st["grip"] = snappedf(1.0 - R.ss(9.2, 9.6, t), 0.02)
	st["missiles"] = snappedf(R.ss(1.1, 2.05, t) * (1.0 - R.ss(4.2, 5.3, t)), 0.01)
	salvo_kick(st, "B", t, R.curve([[1.6, 0.0], [2.3, 0.10], [4.5, 0.08], [7.0, 0.06], [7.8, 0.0]], t))
	return st

static func world(who: String, t: float) -> Dictionary:
	var st := baseA(t) if who == "A" else baseB(t)
	if arms.has("tabs"):
		var g := {}
		for k: String in ["chin", "rear_l", "rear_r"]:
			g[k] = K.look(arms.tabs[who + " " + k], t)
		st["guns"] = g
	return st
static func worldB(t: float) -> Dictionary:
	return world("B", t)

static func seen(who: String, t: float) -> Dictionary:
	var st := world(who, t)
	var g := ground(t)
	var o := Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0))
	st["X"] = o * (st.X as Transform3D)
	if who == "A":
		st["spot"] = o * W
	return st

# ================================================================ team one, over the ramp (racks, order at the door and places as in ship_land_storm)
static func one() -> Array:
	return [
		{"r": 5, "n": 0, "pos": lp(7.2, 7.35), "k": 1.0, "fire": [[6.70, 3, lp(18.4, 9.0)], [7.35, 2, lp(18.4, 9.0)], [8.55, 3, lp(18.4, 9.0)], [9.60, 2, lp(18.4, 9.0)], [10.32, 3, lp(18.4, 9.0)], [11.60, 2, lp(18.4, 9.0)], [15.45, 2, lp(26.0, 7.0)]], "go2": [13.35, 15.0, [lp(10.2, 7.0), lp(13.1, 6.6)], 1.0]},
		{"r": 4, "n": 1, "pos": lp(7.5, 9.6), "k": 1.0, "fire": [[7.05, 3, lp(15.0, 11.2)], [7.80, 3, lp(15.0, 11.2)], [8.92, 3, lp(15.0, 11.2)], [9.95, 2, lp(18.4, 9.0)], [11.10, 2, lp(18.4, 9.0)], [14.85, 2, lp(26.0, 11.0)]], "go2": [12.60, 14.65, [lp(7.65, 8.5), lp(9.4, 8.4), lp(13.0, 9.1)], 1.0]},
		{"r": 3, "n": 2, "pos": lp(7.8, 11.45), "k": 0.0, "fire": [[7.52, 3, lp(15.0, 11.2)], [8.25, 2, lp(15.0, 11.2)], [9.30, 2, lp(15.2, 11.4)], [10.60, 3, lp(18.4, 9.2)]], "go2": [13.55, 15.4, [lp(10.4, 12.2), lp(13.1, 11.4)], 1.0]},
		{"r": 2, "n": 3, "pos": lp(7.6, 13.3), "k": 1.0, "fire": [[8.40, 3, lp(15.0, 11.2)], [9.15, 2, lp(15.0, 11.2)], [10.85, 2, lp(18.6, 9.4)], [15.15, 2, lp(26.0, 17.0)]], "go2": [12.85, 14.95, [lp(7.9, 14.6), lp(9.7, 14.7), lp(13.0, 13.6)], 0.0]},
		{"r": 11, "n": 0, "pos": lp(7.0, 4.65), "k": 1.0, "fire": [[6.62, 3, lp(15.0, 1.6)], [7.25, 2, lp(18.4, 2.8)], [8.70, 3, lp(18.4, 2.8)], [9.75, 2, lp(18.4, 2.8)], [10.98, 3, lp(18.4, 2.8)], [11.75, 2, lp(18.4, 2.8)], [14.65, 2, lp(26.0, 3.0)]], "go2": [12.60, 14.2, [lp(10.0, 4.9), lp(13.1, 4.4)], 0.0]},
		{"r": 10, "n": 1, "pos": lp(7.5, 2.55), "k": 1.0, "fire": [[6.95, 2, lp(15.0, 1.6)], [7.62, 3, lp(15.0, 1.6)], [8.22, 3, lp(15.0, 1.6)], [9.45, 2, lp(18.4, 2.8)], [10.45, 3, lp(18.4, 2.8)], [15.60, 2, lp(26.0, 0.5)]], "go2": [13.30, 15.40, [lp(7.6, 3.75), lp(9.4, 3.95), lp(13.0, 2.2)], 1.0]},
		{"r": 9, "n": 2, "pos": lp(7.8, 0.55), "k": 1.0, "fire": [[7.70, 3, lp(15.0, -1.6)], [8.48, 2, lp(15.0, 1.6)], [9.20, 3, lp(15.0, -1.6)], [10.20, 3, lp(15.0, -1.6)], [11.30, 2, lp(15.0, -1.6)], [15.05, 2, lp(26.0, -2.0)]], "go2": [12.80, 14.85, [lp(8.1, -0.7), lp(9.9, -0.85), lp(13.0, 0.1)], 1.0]}]

# ================================================================ team two, by jetpack out of the other ship. Times on the clock of the clip
static func two() -> Array:
	var d := func(x: float) -> float: return deg_to_rad(x)
	return [
		{"rack": 11, "y": 0.62, "off": 10.05, "land": Vector2(1.6, -13.9), "H": d.call(20), "hop": 0.75, "free": 0.86, "v2": 2.3, "h3": 0.95, "fist": 0.0, "pop": 0.52, "side": 0.54, "up": 1.30,
			"mv": [[12.25, 14.75, [Vector2(5.2, -12.2), Vector2(9.0, -11.4), Vector2(13.0, -11.2)], d.call(0), 1.0]], "fire": [[15.25, 2, Vector3(26.0, -12.0, 0.9)]], "low": [[12.3, 14.7]]},
		{"rack": 5, "y": -0.60, "off": 10.32, "land": Vector2(1.2, -11.5), "H": d.call(-10), "hop": 0.55, "free": 0.90, "v2": 2.1, "h3": 0.90, "fist": 1.0, "pop": 0.62, "side": -0.8, "up": 1.10,
			"mv": [[12.65, 14.95, [Vector2(4.8, -9.6), Vector2(9.0, -8.8), Vector2(12.9, -8.6)], d.call(0), 0.0]], "fire": [[15.50, 2, Vector3(26.0, -8.0, 0.9)]], "low": [[12.7, 14.9]]},
		{"rack": 10, "y": 0.55, "off": 10.68, "land": Vector2(0.4, -15.2), "H": d.call(-20), "hop": 0.85, "free": 0.90, "v2": 2.4, "h3": 1.00, "fist": 1.0, "pop": 0.54, "side": -0.72, "up": 1.10,
			"mv": [[12.95, 15.55, [Vector2(4.0, -15.6), Vector2(8.4, -14.8), Vector2(12.6, -13.8)], d.call(-14), 1.0]], "fire": [[15.95, 2, Vector3(26.0, -18.0, 0.9)]], "low": [[13.0, 15.5]]},
		{"rack": 4, "y": -0.66, "off": 11.04, "land": Vector2(2.4, -10.1), "H": d.call(20), "hop": 0.60, "free": 0.84, "v2": 2.0, "h3": 0.85, "fist": 0.0, "pop": 0.54, "side": 0.9, "up": 1.20,
			"mv": [[13.25, 15.35, [Vector2(5.6, -7.6), Vector2(9.2, -6.6), Vector2(12.6, -6.2)], d.call(0), 1.0]], "fire": [[15.70, 2, Vector3(26.0, -5.0, 0.9)]], "low": [[13.3, 15.3]]},
		{"rack": 9, "y": 0.58, "off": 11.36, "land": Vector2(0.4, -13.6), "H": d.call(0), "hop": 0.50, "free": 0.95, "v2": 2.5, "h3": 0.95, "fist": 0.0, "pop": 0.56, "side": -0.9, "up": 1.05,
			"mv": [[13.55, 15.75, [Vector2(3.8, -11.4), Vector2(7.8, -10.0), Vector2(11.0, -10.0)], d.call(-4), 0.0]], "low": [[13.6, 15.7]]},
		{"rack": 3, "y": -0.56, "off": 11.66, "land": Vector2(0.9, -11.3), "H": d.call(10), "hop": 0.90, "free": 0.88, "v2": 2.2, "h3": 0.92, "fist": 1.0, "pop": 0.58, "side": 1.08, "up": 1.20,
			"mv": [[13.90, 16.0, [Vector2(4.2, -8.4), Vector2(7.8, -5.4), Vector2(10.6, -4.2)], d.call(0), 1.0]], "low": [[13.95, 15.95]]}]

# ================================================================ the enemy
static func enemies() -> Array:
	var b: Array = arms.fly.map(func(q): return q[5])
	var hitA := func(t: float, p: Vector3) -> Vector3: return (baseA(t).X as Transform3D) * p
	var hitB := func(t: float, p: Vector3) -> Vector3: return (baseB(t).X as Transform3D) * p
	return [
		{"at": Vector2(15.10, 6.2), "hmg": 1, "gap": 0.085, "b": [[0.35, 9, hitA.call(0.75, Vector3(6, 0, 3.6))], [1.55, 9, hitA.call(1.9, Vector3(-4, 0, 3.6))]], "end": b[0], "vel": Vector3(4.0, -0.8, 2.7)},
		{"at": Vector2(15.00, 4.4), "b": [[0.70, 4, hitB.call(0.8, Vector3(7, 0, 3.5))], [1.75, 4, hitB.call(1.85, Vector3(9, 0, 3.5))]], "end": b[1], "vel": Vector3(3.5, -1.6, 2.4)},
		{"at": Vector2(15.00, 8.2), "b": [[0.90, 4, hitA.call(1.0, Vector3(5, 0, 3.5))], [2.10, 4, hitA.call(2.2, Vector3(-6, 0, 3.5))]], "end": b[2], "vel": Vector3(3.4, 1.6, 2.5)},
		{"at": Vector2(15.00, 11.2), "b": [[0.55, 4, hitA.call(0.6, Vector3(6, 1, 3.5))], [2.55, 4, hitA.call(2.65, Vector3(-8, 0, 3.5))], [4.25, 4, Vector3(4.6, 7.4, 0.2)], [6.20, 3, Vector3(7.9, 9.8, 0.4)], [8.72, 3, Vector3(8.2, 9.6, 0.5)]], "duck": [[1.60, 2.5], [3.0, 4.15], [4.85, 6.1], [6.9, 8.62]], "end": 9.02, "vel": Vector3(2.0, 0.6, 0.2)},
		{"at": Vector2(15.00, 1.6), "b": [[1.05, 4, hitB.call(1.15, Vector3(8, 0, 3.5))], [2.40, 3, hitB.call(2.5, Vector3(9, 0, 3.5))], [4.55, 4, Vector3(4.8, 4.4, 0.2)], [6.05, 3, Vector3(7.2, 3.6, 0.3)], [8.00, 3, Vector3(8.3, 2.8, 0.6)]], "duck": [[3.65, 4.45], [5.0, 5.95], [6.75, 7.9]], "end": 8.34, "vel": Vector3(1.9, -0.7, 0.2)},
		{"at": Vector2(15.00, -1.6), "b": [[1.30, 4, hitB.call(1.4, Vector3(7, 0, 3.5))], [3.10, 4, hitB.call(3.2, Vector3(8, 0, 3.5))], [5.20, 3, Vector3(6.6, 1.4, 0.2)], [8.85, 3, Vector3(8.4, 0.9, 0.5)], [10.75, 3, Vector3(8.4, 0.5, 0.5)]], "duck": [[6.65, 8.75], [9.25, 10.65]], "end": b[4], "vel": Vector3(3.5, 1.3, 2.5)},
		{"at": Vector2(15.00, -3.8), "b": [[1.60, 4, hitB.call(1.7, Vector3(8, 0, 3.5))], [3.70, 4, hitB.call(3.8, Vector3(6, 0, 3.5))], [5.60, 4, hitB.call(5.7, Vector3(7, 0, 3.5))], [9.60, 4, hitB.call(9.7, Vector3(-6, 0, 3.5))], [11.30, 3, Vector3(3.0, -10.4, 0.4)]], "duck": [[6.75, 9.5]], "end": float(b[4]) + 0.02, "vel": Vector3(3.6, -0.9, 2.8)},
		{"at": Vector2(15.10, -6.2), "hmg": 1, "gap": 0.085, "up": 9.75, "b": [[10.35, 9, hitB.call(10.5, Vector3(-9, 0, 3.5))], [11.35, 9, Vector3(3.4, -11.8, 0.2)], [12.15, 6, Vector3(3.6, -10.2, 0.2)]], "duck": [], "end": b[3], "vel": Vector3(4.2, 0.6, 2.8)},
		{"at": Vector2(15.00, -8.4), "b": [[2.00, 4, hitB.call(2.1, Vector3(7, 0, 3.5))], [4.40, 4, hitB.call(4.5, Vector3(7, 0, 3.5))], [8.95, 4, hitB.call(9.05, Vector3(0, 0, 3.5))], [10.55, 4, hitB.call(10.6, Vector3(-8, 0, 3.5))], [11.75, 3, Vector3(3.0, -13.4, 0.3)]], "duck": [[5.2, 8.85]], "end": b[5], "vel": Vector3(3.4, 1.4, 2.6)},
		{"at": Vector2(15.00, -11.0), "b": [[2.45, 4, hitB.call(2.5, Vector3(6, 0, 3.5))], [4.95, 4, hitB.call(5.0, Vector3(6, 0, 3.5))], [9.85, 4, hitB.call(9.9, Vector3(-6, 0, 3.5))], [11.10, 4, Vector3(2.8, -14.8, 0.6)]], "duck": [[5.7, 9.75]], "end": float(b[5]) + 0.02, "vel": Vector3(3.3, -1.4, 2.4)},
		{"at": Vector2(18.40, 9.0), "b": [[1.25, 4, hitA.call(1.3, Vector3(3, 0, 3.5))], [3.45, 4, Vector3(2.6, 7.0, 1.6)], [6.45, 3, Vector3(8.0, 9.4, 0.5)], [9.70, 3, Vector3(7.8, 7.4, 0.4)]], "duck": [[3.95, 6.35], [6.9, 9.6]], "end": 10.46, "vel": Vector3(1.9, 0.7, 0.2)},
		{"at": Vector2(18.40, 2.8), "b": [[2.80, 4, Vector3(2.0, 5.4, 2.0)], [5.35, 3, Vector3(6.4, 4.4, 0.2)], [9.15, 3, Vector3(8.3, 2.7, 0.6)], [10.80, 3, Vector3(7.6, 4.6, 0.4)]], "duck": [[3.4, 5.25], [5.80, 9.05], [9.6, 10.7]], "end": 11.12, "vel": Vector3(2.0, -0.5, 0.2)},
		{"at": Vector2(18.40, -5.0), "b": [[2.20, 4, hitB.call(2.3, Vector3(8, 0, 3.5))], [6.10, 4, hitB.call(6.2, Vector3(8, 0, 3.5))], [10.05, 4, hitB.call(10.1, Vector3(-7, 0, 3.5))], [11.55, 3, Vector3(3.2, -11.6, 0.4)]], "duck": [[6.7, 9.95]], "end": b[6], "vel": Vector3(3.2, 0.5, 2.6)}]
const WALLS := [[8.35, 9.10, 10.40], [8.45, 12.45, 13.75], [8.35, 1.70, 3.00], [8.65, 0.05, 1.35]]

# ================================================================ building it once
static var foes: Array = []
static var walls: Array = []
static var mg := {}
static var rounds: Array = []
static func setup() -> void:
	if arms.has("ok") or arms.has("busy"):
		return
	arms["busy"] = 1
	PA()
	var tub: Array = []
	for q: Array in SALVO:
		var m := FX.tube(baseA(q[0]) if q[1] == "A" else baseB(q[0]), q[2], q[3])
		var opt := {"v0": 16.0, "acc": 95.0, "speed": 62.0, "bow": 0.34, "size": 1.0, "smoke": 0.42, "dive": Vector3(0.80, 0.0, -0.50), "t0": q[0]}
		tub.append([q[0], m.p, m.x, q[4], opt, float(q[0]) + FX.missile_time(m.p, m.x, q[4], opt)])
	arms["fly"] = tub
	var tabs := {}
	var sw := Vector2(2.9, 2.2)
	tabs["A chin"] = K.swing("chin", [[1.0, Vector2(0.4, -0.30)], [3.6, Vector2(-0.5, -0.20)], [6.0, Vector2(0.5, -0.20)], [9.5, Vector2(0.0, -0.25)]] + K.walk_rows(BURSTS["A chin"], 0.1, 0.8) + [[15.9, Vector2(-0.2, -0.28)]], baseA, LEN, sw)
	tabs["A rear_l"] = K.swing("rear_l", K.walk_rows(BURSTS["A rear_l"], 0.1, 0.9) + [[9.6, Vector2(-1.8, 0.0)], [12.0, Vector2(-0.6, -0.2)], [15.0, Vector2(-0.45, -0.2)]], baseA, LEN)
	tabs["A rear_r"] = K.swing("rear_r", K.walk_rows(BURSTS["A rear_r"], 0.1, 0.9) + [[9.4, Vector2(1.8, 0.0)], [12.0, Vector2(0.5, -0.2)], [15.2, Vector2(0.65, -0.2)]], baseA, LEN)
	tabs["B chin"] = K.swing("chin", K.walk_rows(BURSTS["B chin"], 0.1, 0.8) + [[8.6, Vector2(0.3, -0.25)], [11.0, Vector2(-0.4, -0.2)], [14.0, Vector2(0.3, -0.25)]], baseB, LEN, sw)
	tabs["B rear_l"] = K.swing("rear_l", [[1.5, Vector2(-0.5, -0.2)], [6.5, Vector2(-0.8, -0.2)], [9.8, Vector2(-PI + 0.2, -0.25)], [12.4, Vector2(-PI - 0.05, -0.25)], [15.0, Vector2(-1.2, -0.1)]], baseB, LEN)
	tabs["B rear_r"] = K.swing("rear_r", [[1.5, Vector2(0.5, -0.2)], [6.5, Vector2(0.7, -0.2)], [9.8, Vector2(PI - 0.2, -0.25)], [12.4, Vector2(PI + 0.05, -0.25)], [15.0, Vector2(1.2, -0.1)]], baseB, LEN)
	arms["tabs"] = tabs
	var shots := {}
	for k: String in BURSTS:      # a shell lands where the barrel really points
		var o: Array = []
		for s: Dictionary in K.walk(BURSTS[k]):
			var m := FX.muzzle(world(k[0], s.t), k.substr(2), o.size())
			var p: Vector3 = m.p
			var hit: Vector3 = p + (m.x as Vector3) * p.distance_to(s.at)
			if hit.z < 0.05:
				hit = p + (m.x as Vector3) * ((p.z - 0.05) / -(m.x as Vector3).z)
			o.append({"t": s.t, "m": m, "hit": hit, "at": s.at})
		shots[k] = o
	arms["shots"] = shots
	# ---- team one
	for q: Dictionary in one():
		L.acts.append(L.make(q))
	for n in 3:
		for i in L.acts.size():
			L.lay(i)
	for i in L.acts.size():
		var c: Dictionary = L.acts[i]
		for j in c.shots.size():
			var t0: float = c.shots[j]
			var m: Dictionary = R.rifle_muzzle(L.rob(i, t0))
			rounds.append({"t": t0, "i": i, "p": W * (m.p as Vector3), "d": W.basis * (m.x as Vector3).normalized(), "y": W.basis * (m.y as Vector3), "port": W * (m.port as Vector3), "L": (m.p as Vector3).distance_to(c.mark[j]), "tr": c.tr.has(j), "j": j, "at": W * (c.mark[j] as Vector3)})
	# ---- team two: the drop engine counts from touch-down
	DK.bay_open = 8.65
	DK.ship = worldB
	var rows: Array = []
	for q: Dictionary in two():
		var bare := q.duplicate()
		bare["mv"] = [[1.0, 0.5, [(q.land as Vector2) + Vector2(0.3, 0)], q.H, 0.0]]
		bare.erase("fire")
		bare.erase("low")
		var T: float = DK._make(bare).T
		var r := q.duplicate()
		r["mv"] = (q.mv as Array).map(func(m): return [float(m[0]) - T, float(m[1]) - float(m[0]), m[2], m[3], m[4], {"n": int(round((float(m[1]) - float(m[0])) / 0.255))}])
		r["fire"] = q.get("fire", []).map(func(f): return [float(f[0]) - T, f[1], f[2]])
		r["low"] = q.get("low", []).map(func(f): return [maxf(float(f[0]) - T, float(q.up) + 0.35), float(f[1]) - T])
		rows.append(r)
		if OS.has_environment("NDBG"):
			print("DBG rack ", q.rack, " T=", snappedf(T, 0.01), " mv0=", q.mv[0][0])
	DK.setup(rows, worldB)
	# ---- the enemy
	foes = enemies()
	for i in foes.size():
		K.fall(foes[i])
		if foes[i].has("hmg"):
			mg[i] = V.toss(V.gun_x(K.foe_up(foes[i], foes[i].end)), Vector3(3.0, -1.6, 3.4), Vector3(2.0, 5.0, 3.0), 3.0)
	# ---- walls
	for w: Array in WALLS:
		walls.append(K.bricks(w[0], w[1], w[2], func(y: float) -> float: return 0.72 + 0.12 * sin(y * 5.0), 0.18))
	var line: Array = K.bags(14.3, -12.0, -9.9) + K.bags(14.3, -9.4, -7.4) + K.bags(14.1, -7.2, -5.2) + K.bags(14.3, -4.8, -0.6) + K.bags(14.3, 0.6, 3.1) + K.bags(14.3, 3.4, 5.1) + K.bags(14.1, 5.3, 7.1) + K.bags(14.3, 7.4, 9.0) + K.bags(14.3, 10.2, 12.2)
	var top := func(y: float) -> float: return 0.90 + 0.10 * sin(y * 3.0)
	var back: Array = K.bricks(17.7, 1.9, 3.7, top, 0.18) + K.bricks(17.7, 8.1, 9.9, top, 0.18) + K.bricks(17.7, -5.9, -4.1, top, 0.18)
	var bl: Array = []
	for i in SALVO.size():
		bl.append({"t": tub[i][5], "p": (SALVO[i][4] as Vector3) + Vector3(-0.15, 0, -0.1), "size": 0.9 * float(SALVO[i][5])})
	var spots: Array = []
	for c: Dictionary in DK.bots.map(func(b): return b.gnd):
		for k: String in ["l", "r"]:
			for q: Dictionary in c.pl[k]:
				spots.append(q.s)
	for c: Dictionary in L.acts:
		for k: String in ["l", "r"]:
			for q: Dictionary in c.pl[k]:
				spots.append(W * (q.s as Vector3))
	var keep := func(x: Vector3) -> bool:
		for s: Vector3 in spots:
			if absf(s.x - x.x) < 0.62 and absf(s.y - x.y) < 0.58:
				return true
		return false
	K.burst_apart(line, bl, keep)
	K.burst_apart(back, bl, keep)
	walls.append(line)
	walls.append(back)
	arms["ok"] = 1

static func runner(i: int, t: float) -> Dictionary:      # as ship_land_storm moves him. When a trailing foot hangs toe down its yaw means nothing and would spin: there the top of the foot simply faces ahead
	var p := L.rob(i, t)
	for k: String in ["l", "r"]:
		if p.has("f" + k + "B"):
			continue
		var y: float = p["f" + k + "yaw"]
		var q: float = p["f" + k + "pitch"]
		var f := R.fwd(y, q)
		var w := R.ss(0.80, 0.93, -f.z) as float
		if w > 0.0:
			var up := Vector3(-cos(y) * sin(q), -sin(y) * sin(q), cos(q)).lerp((Vector3(1, 0, 0) - f * f.x).normalized(), w)
			up = (up - f * up.dot(f)).normalized()
			p["f" + k + "B"] = Basis(f, up.cross(f), up)
	return p

# ================================================================ the picture
static func squad(t: float) -> Array:
	setup()
	var g := ground(t)
	var o := Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0))
	var out: Array = []
	for i in L.acts.size():
		var p := runner(i, t)
		if t < L.DOWN + 0.35:      # carried by the ship: its feet stand still on the floor, not on the ground
			p["cl"] = ""
			p["cr"] = ""
		p["root"] = o * W * (p.root as Transform3D)
		out.append(p)
	for i in DK.bots.size():
		if t > float(DK.bots[i].off) + 0.35:      # still aboard: drawn in effects()
			var p := DK.rob(i, t)
			p["root"] = o * (p.root as Transform3D)
			out.append(p)
	return out

static var _st: Array = [-1.0, []]
static func stage(T: Dictionary, t: float) -> Array:      # walls, sandbags and men, scene space
	if float(_st[0]) != t:
		var S: Array = []
		var g := ground(t)
		var o := Vector3(-g.x, -g.y, 0)
		for i in walls.size():
			K.draw_wall(S, T, "tw%d" % i, walls[i], t, o)
		for i in foes.size():
			K.draw_foe(S, T, "tf%d" % i, foes[i], t, o)
		for i: int in mg:
			var first := S.size()
			var d := t - float(foes[i].end)
			var up := K.foe_up(foes[i], t if d < 0.0 else float(foes[i].end))
			var X := V.gun_x(up) if d < 0.0 else V.at_x(mg[i], d)
			K.hmg(S, B.fx(T, X.origin, X.basis.x, X.basis.z))
			if d < 0.0:
				K.tripod(S, T, X * Vector3(0.42, 0, -0.06), PI)
			R._move(S, first, S.size(), Transform3D(Basis.IDENTITY, o))
		_st = [t, S]
	return _st[1]

static func props(S: Array, T: Dictionary, t: float) -> void:
	setup()
	var g := ground(t)
	var o := Vector3(g.x, g.y, 0)
	for i in SALVO.size():
		K.scorch(S, (SALVO[i][4] as Vector3) * Vector3(1, 1, 0) - o, t - float(arms.fly[i][5]), 1.3 * float(SALVO[i][5]))
	for p in stage(T, t):
		var q := M.part(S, p.layer)
		for f in p.f:
			q.f.append({"w": f.w, "n": Vector3.ZERO, "c": f.c, "rp": f.rp, "team": false, "t": 0, "dt": 0, "edge": false, "glass": false})
		q.sum = p.sum
		q.n = p.n
	H.shade(S, seen("A", t))
	FX.shadow(S, seen("B", t))
	var n := S.size()
	DK.packs(S, T, t, true)
	R._move(S, n, S.size(), Transform3D(Basis.IDENTITY, -o))

static func effects(S: Array, T: Dictionary, t: float) -> void:
	setup()
	S.append_array(stage(T, t))
	var first := S.size()
	var a := seen("A", t)
	H.ship(S, a)
	K.panels(S, first)
	var n := S.size()
	FX.ship(S, T, seen("B", t))
	K.panels(S, n)
	FX.thump(S, T, a, t - L.DOWN, 1.1)
	first = S.size()
	DK.aboard(S, T, t)
	DK.packs(S, T, t)
	DK.fx(S, T, t)
	FX.downwash(S, T, t, func(u): return world("A", u), Callable(), 0.8)
	FX.downwash(S, T, t, worldB, Callable(), 0.7)
	for i in SALVO.size():
		var q: Array = arms.fly[i]
		var d := t - float(q[0])
		if d >= 0.0 and d < 4.0:
			FX.missile(S, T, d, q[1], q[2], q[3], q[4])
		FX.blast(S, T, q[3], t - float(q[5]), 0.85 * float(SALVO[i][5]))
	for k: String in BURSTS:
		var o: Array = arms.shots[k]
		FX.cannon(S, T, t, o.map(func(s): return s.t), func(_t0, i): return o[i].m, func(_t0, i): return o[i].hit)
	K.draw_rounds(S, T, t, rounds)
	var pt := M.part(S, 8)
	for c: Dictionary in L.acts:      # dust off the boots of team one, once they are off the ramp
		for k: String in ["l", "r"]:
			for q: Dictionary in c.pl[k]:
				if float(q.u) < 1e5 and float(q.v1) > 2.6 and (q.s as Vector3).x < H.XT and t > float(q.u) - 0.04 and t < float(q.u) + 0.32:
					K.soft(pt, W * ((q.s as Vector3) + R.fwd(q.y, 0) * 0.12), t - float(q.u) + 0.04, 0.10, W.basis * (-R.fwd(q.y, 0) * 0.12), 0.34, 0.13)
	for i in foes.size():
		var f: Dictionary = foes[i]
		K.foe_shots(S, T, t, f, i)
		var d := t - float(f.end)
		if d > 0.0 and d < 1.6:
			V.hurt(S, T, (f.fall[0].pel as Vector3) + Vector3(-0.1, 0, 0.45), (f.vel as Vector3).normalized() * -0.4 + Vector3(0, 0, 0.3), d, 0.6, i + 2)
			V.thud(S, (V.at(f.fall, 0.8).pel as Vector3) * Vector3(1, 1, 0), d - 0.6, 0.30, 0.8)
	var g := ground(t)
	R._move(S, first, S.size(), Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)))

# ================================================================ for the probe in out/night
static func solids() -> Array:
	var o: Array = []
	for w: Array in WALLS:
		o.append([Vector3(float(w[0]) - 0.18, w[1], 0), Vector3(float(w[0]) + 0.18, w[2], 0.8), "wall %.1f" % float(w[1])])
	o.append([Vector3(14.05, 0.6, 0), Vector3(14.55, 3.1, 0.86), "line r"])
	o.append([Vector3(14.05, 10.2, 0), Vector3(14.55, 12.2, 0.86), "line far r"])
	o.append([Vector3(14.05, -12.0, 0), Vector3(14.55, -10.8, 0.86), "line l"])
	return o

static func lines() -> Array:
	setup()
	var o: Array = []
	for s: Dictionary in rounds:
		o.append([s.t, s.p, s.d, s.L, s.i])
	for s: Dictionary in DK.rounds:
		o.append([s.t, s.p, s.d, s.L, int(s.i) + 7])
	return o
