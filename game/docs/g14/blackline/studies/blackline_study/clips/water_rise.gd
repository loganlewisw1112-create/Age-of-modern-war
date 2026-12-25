extends RefCounted
## Dead still water. The crown breaks the surface, the red eye comes up and holds, looking; then the whole body rises slowly behind a rifle that is already aimed.
## Feet never move: they are the R.combat() feet from the first frame; ends exactly in R.combat(), waist deep. WATER = depth above the river bed (body z).
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const K = preload("../terrain_kit.gd")
const LEN := 4.6
const WATER := 1.14
const PEL := [[0.0, -0.10, 0.0, 0.315], [0.55, -0.10, 0.0, 0.318], [1.45, -0.095, 0.0, 0.530], [2.25, -0.095, 0.0, 0.537], [2.75, -0.085, -0.012, 0.600], [3.55, -0.062, -0.006, 0.870], [4.02, -0.053, 0.0, 0.950], [4.40, -0.055, 0.0, 0.945]]
const PT := [[0.0, 0.18, -0.42, 0.0], [2.2, 0.18, -0.40, 0.0], [3.2, 0.26, -0.26, 0.02], [4.10, 0.24, -0.155, 0.0], [4.40, 0.24, -0.16, 0.0]]
const CT := [[0.0, 0.36, -0.98, 0.0], [0.8, 0.36, -0.97, 0.0], [2.2, 0.36, -0.86, 0.0], [3.2, 0.34, -0.60, 0.0], [4.05, 0.36, -0.452, 0.0], [4.40, 0.36, -0.46, 0.0]]
const AIM := [[1.42, 0.0], [1.72, -0.20], [1.88, -0.20], [2.18, 0.15], [2.32, 0.15], [2.66, 0.0]]
const DRIP := [["head", Vector3(0.140, 0.060, 0.080)], ["head", Vector3(0.140, -0.070, 0.080)], ["head", Vector3(-0.120, 0.080, 0.080)], ["head", Vector3(-0.120, -0.080, 0.080)],
	["rifle", Vector3(0.45, 0.0, -0.245)], ["rifle", Vector3(0.53, 0.0, -0.245)], ["rifle", Vector3(0.25, 0.0, -0.195)], ["rifle", Vector3(0.70, 0.0, -0.060)], ["rifle", Vector3(0.88, 0.0, -0.028)], ["rifle", Vector3(1.04, 0.0, -0.028)], ["rifle", Vector3(0.04, 0.0, -0.140)],
	["chest", Vector3(0.09, 0.10, 0.16)], ["chest", Vector3(0.09, -0.10, 0.16)], ["chest", Vector3(-0.10, 0.10, 0.12)], ["chest", Vector3(-0.10, -0.10, 0.12)], ["chest", Vector3(0.0, 0.25, 0.24)], ["chest", Vector3(0.0, -0.25, 0.24)]]

static func info() -> Dictionary:
	return {"title": "Rising from the water", "len": LEN, "loop": false, "cw": 60, "ch": 42, "py": 0.84}

static func pose(t: float) -> Dictionary:
	var z := Vector3(0, 0, 1)
	var ay: float = K.c1(AIM, t)
	var early: float = K.c1(AIM, t + 0.05)
	var up := R.ss(2.3, 3.9, t)
	var br := 0.0022 * sin(t * 3.1) * (1.0 - R.ss(4.0, 4.5, t)) * R.ss(0.5, 1.0, t)
	var d := {"pel": K.c3(PEL, t) + Vector3(0, 0.02 * early, br), "pB": Basis(z, 0.35 * early) * K.trk(PT, t), "cB": Basis(z, 0.95 * early) * K.trk(CT, t),
		"hB": Basis(z, ay) * K.trn(0.02, lerpf(-0.06, -0.20, up), K.HROLL), "hoff": Vector3(0.045, 0.060, lerpf(-0.030, -0.062, up)).rotated(z, ay),
		"lgrip": lerpf(0.60, 0.63, up), "polel": Vector3(0.15, -0.30, -1.0).rotated(z, ay), "poler": Vector3(-0.25, 0.42, -1.0).rotated(z, ay)}
	var heel := K.c1([[0.0, -0.92], [2.3, -0.90], [3.6, -0.12], [3.95, 0.0]], t)      # the rear heel comes down as the legs straighten
	K.feet(d, "l", [{"d": -1.0, "u": 9.0, "s": Vector3(0.27, -0.12, 0), "y": -0.04}], t)
	K.feet(d, "r", [{"d": -1.0, "u": 9.0, "s": Vector3(-0.31, 0.15, 0), "y": 0.55, "p": [[0.0, heel]]}], t)
	d["kl"] = K.kbase(d, "l") + Vector3(0, -0.10, 0) * (1.0 - up)
	d["kr"] = K.kbase(d, "r").lerp(Vector3(0.75, 0.75, -0.30), 1.0 - R.ss(2.4, 3.6, t))
	K.fit(d, [])
	K.kfloor(d, "r")
	return R.sight(R.full(d), Vector3(cos(ay), sin(ay), 0.0))

static func props(S: Array, T: Dictionary, t: float) -> void:
	K.water(S, WATER, Vector2.ZERO, t * 0.5, 0.0, 4.0, 9.0, 0.35 + 0.35 * R.ss(1.2, 3.4, t), 0.55)
	var e: Vector3 = R.eye(pose(1.45))
	var c := Vector3(e.x - 0.10, e.y + 0.03, WATER)
	K.ring(S, c, t - 0.42, 0.02, 0.22, 1.1, 0.55)                          # first sign: one small ring
	for i in 5:
		K.ring(S, c, t - 0.92 - i * 0.30, 0.10, 0.34, 1.7, 0.60 - 0.05 * i)      # the crown comes through
	for i in 9:
		K.ring(S, c.lerp(Vector3(0.12, 0.03, WATER), minf(1.0, i / 4.0)), t - 2.45 - i * 0.19, 0.17, 0.46, 1.6, 0.62 - 0.045 * i)

static func effects(S: Array, T: Dictionary, t: float) -> void:
	K.stream(S, T, DRIP, pose, t, 0.8, WATER, 1.7)
	var pt := R.M.part(S, 8)
	var e: Vector3 = R.eye(pose(t))
	var g := R.ss(1.0, 1.4, t) * (1.0 - R.ss(2.6, 3.2, t))      # its light on the water
	for i in 5:
		var x := 0.10 + 0.085 * i
		K.wline(pt, Vector3(e.x + x, e.y - 0.05 + 0.012 * i, WATER + 0.012), Vector3(e.x + x + 0.02, e.y + 0.05 + 0.012 * i, WATER + 0.012), 0.030, Color(1.0, 0.20, 0.12, 0.55 * g * (1.0 - i * 0.17)))
	for q: Array in [[0.98, 0.46, 0.10], [1.04, 0.36, -0.09], [2.72, 0.75, 0.0], [2.80, 0.45, -0.03], [2.95, -0.10, 0.12]]:      # small lips of water that fall back
		var d := t - float(q[0])
		if d > 0.0 and d < 0.35:
			for j in 7:
				var a := j * 0.9
				K.drop(S, T, Vector3(q[1], q[2], WATER), d, WATER - 0.01, Vector3(0.35 * cos(a), 0.35 * sin(a), 0.7 + 0.5 * K.hsh(j)))
