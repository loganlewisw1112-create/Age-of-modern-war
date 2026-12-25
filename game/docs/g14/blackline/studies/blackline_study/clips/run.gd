extends RefCounted
## Tactical run, 4.2 m/s, with a real flight phase. One stride per loop. Phase 0 = LEFT foot strike (join point for every other gait).
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")

const V := 4.2
const CYC := 0.64
const LEN := 0.64
const DUTY := 0.36
const X0 := 0.40        # where the foot lands ahead of the hips' ground point
const TOE := -1.0
const STRIKE := 0.10
# swing leg: [s, x, z, foot pitch]
const SW := [[0.15, -0.66, 0.29, -1.32], [0.35, -0.50, 0.46, -1.28], [0.55, -0.04, 0.36, -0.80], [0.75, 0.36, 0.24, -0.20], [0.89, 0.495, 0.11, 0.12]]
# rifle in the chest's own frame
const GP := Vector3(0.205, 0.290, 0.150)
const GD := Vector3(0.20, -0.92, 0.12)
const GU := Vector3(-0.25, 0.25, 1.0)

static func info() -> Dictionary:
	return {"title": "Run", "len": LEN, "loop": true}

static func ground(t: float) -> Vector2:
	return Vector2(V * t, 0)

## Smooth curve through ks = [[s, value], ...] with given end slopes.
static func spl(ks: Array, m0: float, m1: float, s: float) -> float:
	var n := ks.size()
	var i := 0
	while i < n - 2 and s > float(ks[i + 1][0]):
		i += 1
	var sl := func(j: int) -> float:
		if j == 0: return m0
		if j == n - 1: return m1
		var a := float(ks[j][0]) - float(ks[j - 1][0])
		var b := float(ks[j + 1][0]) - float(ks[j][0])
		return ((float(ks[j][1]) - float(ks[j - 1][1])) / a * b + (float(ks[j + 1][1]) - float(ks[j][1])) / b * a) / (a + b)
	var h := float(ks[i + 1][0]) - float(ks[i][0])
	var u := (s - float(ks[i][0])) / h
	var y0 := float(ks[i][1])
	var y1 := float(ks[i + 1][1])
	return (2*u*u*u - 3*u*u + 1) * y0 + (u*u*u - 2*u*u + u) * h * float(sl.call(i)) + (3*u*u - 2*u*u*u) * y1 + (u*u*u - u*u) * h * float(sl.call(i + 1))

static func foot(p: float, y: float) -> Array:
	const BALL := 0.135
	const HEEL := 0.11
	if p < DUTY:
		var u := p / DUTY
		var gx := X0 - V * CYC * p
		if u < 0.16:
			var a := STRIKE * (1.0 - R.ss(0.0, 0.16, u))
			return [Vector3(gx - HEEL + cos(a) * HEEL, y, sin(a) * HEEL), a]
		var b := TOE * pow(clampf((u - 0.42) / 0.58, 0.0, 1.0), 1.7)
		return [Vector3(gx + BALL - cos(b) * BALL, y, -sin(b) * BALL), b]
	var s := (p - DUTY) / (1.0 - DUTY)
	var a0: Array = foot(DUTY - 0.00001, y)
	var a1: Array = foot(0.0, y)
	var kx := [[0.0, a0[0].x]]
	var kz := [[0.0, a0[0].z]]
	var ka := [[0.0, a0[1]]]
	for q: Array in SW:
		kx.append([q[0], q[1]])
		kz.append([q[0], q[2]])
		ka.append([q[0], q[3]])
	kx.append([1.0, a1[0].x])
	kz.append([1.0, a1[0].z])
	ka.append([1.0, a1[1]])
	var dv := V * CYC * (1.0 - DUTY)
	return [Vector3(spl(kx, -dv, -dv, s), y, spl(kz, 0.7, -0.75, s)), spl(ka, -3.0, 0.0, s)]

static func contact(p: float) -> String:
	return "" if p >= DUTY else ("heel" if p / DUTY < 0.16 else ("flat" if p / DUTY < 0.42 else "ball"))

static func gun(p: Dictionary, gp: Vector3, gd: Vector3, gu: Vector3) -> void:
	var c: Dictionary = R.frames(p).chest
	p.rp = B.bp(c, gp)
	p.rd = B.bd(c, gd.normalized())
	p.ru = B.bd(c, gu)
	p.polel = B.bd(c, Vector3(-0.15, -0.75, -0.75))
	p.poler = B.bd(c, Vector3(-0.75, 0.65, -0.55))

static func pose(t: float) -> Dictionary:
	var p := fposmod(t / CYC, 1.0)
	var pr := fposmod(p + 0.5, 1.0)
	var fl := foot(p, -0.075)
	var fr := foot(pr, 0.075)
	var side := sin(TAU * (p + 0.07))                 # + on the left leg (peak mid stance, p = 0.18)
	var up := cos(2.0 * TAU * (p - 0.43))             # top of the flight / bottom of mid stance
	var late := cos(2.0 * TAU * (p - 0.47))           # chest, arms and gun answer a beat later
	var d := {"pel": Vector3(-0.02, -0.018 * side, 1.000 + 0.030 * up),
		"pyaw": 0.17 * cos(TAU * (p - 0.02)), "ppitch": -0.28 + 0.03 * late, "proll": 0.055 * side,
		"cyaw": 0.03 - 0.17 * cos(TAU * (p - 0.05)), "cpitch": -0.42 + 0.030 * late, "croll": -0.035 * side,
		"hyaw": -0.02 * cos(TAU * (p - 0.05)), "hpitch": -0.13, "hroll": 0.0, "hoff": Vector3(0.030, 0, -0.022 - 0.010 * up),
		"fl": fl[0], "fr": fr[0], "flpitch": fl[1], "frpitch": fr[1], "flyaw": -0.03, "fryaw": 0.05, "kl": Vector3(1, -0.04, 0.25), "kr": Vector3(1, 0.06, 0.25), "lgrip": 0.56, "cl": contact(p), "cr": contact(pr)}
	gun(d, GP + Vector3(0, 0, 0.012 * late), GD + Vector3(0, 0, 0.05 * cos(2.0 * TAU * (p - 0.52))), GU)
	return R.full(d)

static func effects(S: Array, _T: Dictionary, t: float) -> void:
	for q: Array in [[0.0, -0.075], [0.5, 0.075]]:
		var d := fposmod(t - (float(q[0]) + DUTY * 0.75) * CYC, LEN)
		R.dust(S, Vector3(X0 - V * CYC * DUTY * 0.75 - V * d + 0.10, q[1], 0.0), d + 0.05, 0.10, Vector3(-0.10, 0, 0.02), 0.36)
