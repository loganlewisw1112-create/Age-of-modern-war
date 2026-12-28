extends RefCounted
## Six lie prone in a line, lights out, guns creeping after a prey they already own. The leader's eye lights up: all six open fire on the same instant, two seconds, by sectors.
## Silence, lights out; three rise onto a knee and back off with their guns up while the other three still cover, then those follow. One-shot; starts in the
## prone_fire hold, ends with everybody in R.combat(), 2.3 m further back.
const R = preload("../rig.gd")
const Q = preload("squad_patrol.gd")
const C = preload("squad_creep.gd")
const PF = preload("prone_fire.gd")
const LEN := 6.6
const SIG := 0.84              # the leader's eye
const GO := 1.00               # first round, all six
const UP := 0.78               # prone to knee
const KNEE := Vector3(-0.687, 0.065, 0)      # the kneeling body stands here, seen from the prone one: the right toe never moves

static var acts: Array = []

static func info() -> Dictionary:
	return {"title": "Squad: ambush", "len": LEN, "loop": false, "cw": 112, "ch": 66, "px": 0.46, "py": 0.56}

## x, y place in the line, r = starts to rise, b bursts, ay sectors, back = where it ends (relative to its knee)
static func cast() -> Array:
	return [
		{"x": 1.35, "y": -0.62, "r": 3.28, "b": [[1.00, 5], [1.56, 4], [2.02, 5], [2.58, 5]], "ay": [[0.0, -0.10], [0.80, 0.02], [1.42, 0.02], [1.52, 0.11], [1.90, 0.11], [1.99, -0.05], [2.44, -0.05], [2.54, 0.05]], "back": Vector2(-1.65, -0.10)},
		{"x": 1.20, "y": 0.72, "r": 3.90, "b": [[1.01, 6], [1.66, 3], [2.08, 4], [2.56, 5]], "ay": [[0.0, -0.06], [0.75, 0.05], [1.52, 0.05], [1.62, -0.07], [1.94, -0.07], [2.04, 0.12], [2.42, 0.12], [2.52, 0.02]], "back": Vector2(-1.75, 0.0)},
		{"x": 1.08, "y": -1.98, "r": 3.44, "b": [[1.00, 4], [1.46, 5], [2.06, 3], [2.48, 6]], "ay": [[0.0, -0.05], [0.85, 0.10], [1.34, 0.10], [1.43, 0.0], [1.92, 0.0], [2.02, 0.16], [2.34, 0.16], [2.45, 0.08]], "back": Vector2(-1.60, 0.12)},
		{"x": 0.88, "y": 2.05, "r": 4.02, "b": [[1.02, 5], [1.60, 5], [2.20, 3], [2.62, 4]], "ay": [[0.0, -0.16], [0.80, -0.06], [1.46, -0.06], [1.56, -0.16], [2.06, -0.16], [2.16, -0.02], [2.48, -0.02], [2.58, -0.10]], "back": Vector2(-1.55, 0.05)},
		{"x": 0.66, "y": -3.36, "r": 4.10, "b": [[1.01, 4], [1.52, 4], [1.98, 6], [2.68, 4]], "ay": [[0.0, 0.05], [0.85, 0.16], [1.38, 0.16], [1.48, 0.06], [1.88, 0.06], [1.96, 0.20], [2.54, 0.20], [2.64, 0.12]], "back": Vector2(-1.50, 0.15)},
		{"x": 0.52, "y": 3.40, "r": 3.36, "b": [[1.00, 6], [1.62, 4], [2.14, 5], [2.72, 3]], "ay": [[0.0, -0.22], [0.80, -0.12], [1.50, -0.12], [1.59, -0.22], [2.00, -0.22], [2.10, -0.09], [2.60, -0.09], [2.69, -0.16]], "back": Vector2(-1.60, -0.12)}]

static func setup() -> void:
	if not acts.is_empty():
		return
	var i := 0
	for q: Dictionary in cast():
		var a := q.duplicate()
		var r: float = q.r
		var k := Vector2(float(q.x) + KNEE.x, float(q.y) + KNEE.y)
		var s := r + UP + 0.10
		var last: float = q.ay[-1][1]
		a["seed"] = i * 2.1 + 0.4
		a["go"] = [{"a": s, "b": s + 1.54, "n": 4, "ft": "r", "ra": 0.40, "rb": 0.45, "pts": [k, k + (q.back as Vector2)]}]
		a["h"] = [[0.0, 0.0]]
		a["k"] = [[s - 0.10, 1.0], [s + 0.32, 0.0]]
		a["z"] = [[s + 0.7, 0.800], [s + 1.60, 0.945]]
		a["ay"] = q.ay + [[r + 0.1, last], [r + 0.5, 0.0], [s + 0.55, 0.0], [s + 0.72, 0.16 * (1 if i % 2 == 0 else -1)], [s + 1.15, 0.16 * (1 if i % 2 == 0 else -1)], [s + 1.38, 0.0]]
		a["shots"] = Q.bursts(q.b)
		a["tr"] = Q.trac(q.b)
		var on: float = SIG if i == 0 else SIG + 0.09 + 0.012 * i
		a["lit"] = [[on, 0.05], [on + 0.03, 1.0], [3.02 + 0.05 * i, 1.0], [3.14 + 0.05 * i, 0.12], [LEN - 0.55, 0.12], [LEN - 0.35 + 0.02 * i, 1.0]]
		acts.append(Q.compile(a))
		i += 1

static func prone(c: Dictionary, t: float) -> Dictionary:      # prone_fire's stance with this robot's own aim, breath and shots
	var g := Vector3(PF.G_END, 0, 0)
	var ay := Q.key(c, "ay", t)
	var early := Q.key(c, "ay", t + 0.03)
	var k := Q.kicks(c.shots, t, 0.040)
	var slow := Q.kicks(c.shots, t, 0.12)
	var br := sin(t * 3.7 + float(c.seed))
	var z := Vector3(0, 0, 1)
	var d := {"pel": PF.P_PEL - g + Vector3(-0.0015 * slow, -0.010 * early, 0), "pB": Basis(z, 0.15 * early) * PF.trn(PF.P_PT[0], PF.P_PT[1], PF.P_PT[2]),
		"cB": Basis(z, 0.35 * early + 0.35 * ay + 0.004 * slow) * PF.trn(PF.P_CT[0], PF.P_CT[1] + 0.010 * slow + 0.006 * br, PF.P_CT[2] - 0.10 * ay) * Basis(z, PF.P_TW),
		"hB": Basis(z, ay) * PF.trn(PF.P_HB[0], PF.P_HB[1] + 0.006 * slow, PF.P_HB[2]), "hoff": PF.P_HOFF.rotated(z, ay) + Vector3(-0.002 * slow, 0, 0)}
	PF.step(d, "l", PF.FL, 5.0, g)
	PF.step(d, "r", PF.FR, 5.0, g)
	d["kr"] = PF.KR
	d["kl"] = PF.KL
	d["lgrip"] = 0.60
	d["polel"] = PF.EL.rotated(z, ay)
	d["poler"] = PF.ER.rotated(z, ay)
	aim(d, c, t, k, slow, br)
	d["lit"] = Q.key(c, "lit", t)
	d["root"] = Transform3D(Basis.IDENTITY, Vector3(c.x, c.y, 0))
	return d

static func aim(d: Dictionary, c: Dictionary, t: float, k: float, slow: float, br: float) -> void:
	var up := 0.005 * k + 0.007 * slow + 0.0012 * br
	var gy := Q.key(c, "ay", t) + 0.003 * slow
	R.sight(d, Vector3(cos(gy) * cos(up), sin(gy) * cos(up), sin(up)), 0.016 * k)

static func bas(p: Dictionary, k: String) -> Basis:
	return p[k + "B"] if p.has(k + "B") else PF.trn(p[k + "yaw"], p[k + "pitch"], p[k + "roll"])

## Prone to knee: hips drive back and up over the right knee, the left foot comes through underneath, the chest follows; the gun stays on the lane all the way.
static func rising(c: Dictionary, t: float) -> Dictionary:
	var u := (t - float(c.r)) / UP
	var a := prone(c, t)
	var b := C.low(c, t)
	var d := a.duplicate()
	d["pel"] = PF.c3([[0.0, -0.150, 0.0, 0.140], [0.14, -0.135, 0.0, 0.128], [0.42, -0.330, 0.020, 0.330], [0.72, -0.640, 0.055, 0.555], [0.88, -0.735, 0.068, 0.590], [1.0, -0.727, 0.069, 0.581]], u).lerp((b.pel as Vector3) + KNEE, R.ss(0.6, 1.0, u))
	d["pel"] = (d.pel as Vector3).lerp(a.pel, 1.0 - R.ss(0.0, 0.1, u))
	d["pB"] = bas(a, "p").slerp(bas(b, "p"), R.ss(0.10, 0.92, u))
	d["cB"] = bas(a, "c").slerp(bas(b, "c"), R.ss(0.16, 1.0, u))
	d["hB"] = bas(a, "h").slerp(bas(b, "h"), R.ss(0.10, 0.95, u))
	d["hoff"] = (a.hoff as Vector3).lerp(b.hoff, R.ss(0.1, 1.0, u))
	# right toe stays; the heel rolls over it
	var w := R.ss(0.05, 0.85, u)
	var ya := 0.26
	var yb := 0.10
	var y := lerpf(ya, yb, w)
	var an := lerpf(a.frpitch, b.frpitch, w)
	var toe: Vector3 = (a.fr as Vector3) + R.fwd(a.fryaw, a.frpitch) * 0.19
	d["fr"] = toe - R.fwd(y, an) * 0.19
	d["fryaw"] = y
	d["frpitch"] = an
	d["kr"] = PF.KR.lerp(b.kr, R.ss(0.05, 0.60, u))
	d["pins"] = {"toe r": toe}
	# left foot: off its toe, under the body on the outside, flat in front
	var s := clampf((u - 0.20) / 0.56, 0.0, 1.0)
	var e := R.ss(0.0, 1.0, s)
	var f0: Array = R._foot(R.full(a), "l")
	var f1: Array = R._foot(R.full(b), "l")
	d["flpitch"] = lerpf(a.flpitch, 0.0, R.ss(0.05, 0.85, s))
	d["flyaw"] = lerpf(a.flyaw, b.flyaw, e) - 0.35 * sin(PI * e)
	var pt: Vector3 = (f0[0] as Vector3).lerp((f1[0] as Vector3) + KNEE, e) + Vector3(0, -0.16, 0.05) * sin(PI * e)
	pt.z = maxf(pt.z, 0.135 * sin(-float(d.flpitch)) + 0.02 * sin(PI * s))
	d["fl"] = pt
	d["kl"] = PF.KL.lerp(Vector3(0.55, -1.0, 0.10), R.ss(0.0, 0.5, u)).lerp(b.kl, R.ss(0.5, 1.0, u))
	d.erase("cl")
	d.erase("cr")
	if s <= 0.0:
		d["pins"]["toe l"] = (a.fl as Vector3) + R.fwd(a.flyaw, a.flpitch) * 0.19
	elif s >= 1.0:
		d["cl"] = "flat"
	d["lgrip"] = lerpf(0.60, 0.63, w)
	d["polel"] = (a.polel as Vector3).lerp(b.polel, w)
	d["poler"] = (a.poler as Vector3).lerp(b.poler, w)
	Q.legs(d)
	for k: String in ["l", "r"]:
		PF.kfloor(d, k, 0.075)
	aim(d, c, t, 0.0, 0.0, 0.0)
	return d

static func one(c: Dictionary, t: float) -> Dictionary:
	if t < float(c.r):
		return prone(c, t)
	return rising(c, t) if t < float(c.r) + UP else C.low(c, t)

static func squad(t: float) -> Array:
	setup()
	return acts.map(func(c): return one(c, t))

static func effects(S: Array, T: Dictionary, t: float) -> void:
	setup()
	for c: Dictionary in acts:
		R.shots(S, T, t, 0.0, c.shots, c.tr, func(t0): return R.rifle_muzzle(one(c, t0)))
		for b: Array in c.b:      # the first round of a burst lifts dust under the suppressor
			if t > float(b[0]) and t < float(b[0]) + 0.6:
				var m: Vector3 = R.rifle_muzzle(one(c, b[0])).p
				PF.dust(S, Vector3(m.x + 0.05, m.y, 0), t - float(b[0]) - 0.02, 0.11, Vector3(0.10, 0, 0), 0.5, 0.08)
		PF.dust(S, Vector3(float(c.x) - 0.95, float(c.y) + 0.10, 0), t - float(c.r) - 0.10, 0.11, Vector3(-0.05, 0, 0), 0.5, 0.07)
