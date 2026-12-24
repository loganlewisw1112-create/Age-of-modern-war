extends RefCounted
## Face-down rappel: runs out over the wall head first, feet on the concrete, one hand on the brake at the hip, rifle in the shoulder, eye in the sight on the landing zone. Loop of one bound, D metres down.
## Posed on a flat floor (x = down the wall, z = away from it) and turned onto the wall by root. climb(t) = height change of the unit; it does not travel along the ground.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const K = preload("../terrain_kit.gd")
const LEN := 1.30
const D := 2.40
const TOUCH := 0.40          # share of the loop on the wall
const LAG := 0.055           # right foot after left
const TURN := Transform3D(Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)), Vector3(-0.90, 0, 1.75))
const WALL := -0.90
const PEL := [[0.00, 0.0, 0.0, 0.965], [0.07, 0.030, 0.0, 0.855], [0.16, 0.020, 0.0, 0.765], [0.27, -0.010, 0.0, 0.850], [0.38, -0.030, 0.0, 1.010], [0.54, -0.020, 0.0, 1.225], [0.68, 0.0, 0.0, 1.290], [0.84, 0.0, 0.0, 1.195], [1.00, 0.0, 0.0, 0.965]]
const TILT := [[0.0, -0.05, -0.36, 0.0], [0.16, -0.36, -0.56, 0.0], [0.38, -0.20, -0.42, 0.0], [0.66, -0.02, -0.30, 0.0], [1.0, -0.05, -0.36, 0.0]]      # hips pitch, chest pitch
# brake hand in the chest's frame: clamped to the hip on the wall, swung out to let rope run in the bound
const HAND := [[0.0, 0.10, -0.36, -0.12], [0.12, 0.02, -0.29, -0.20], [0.30, 0.03, -0.30, -0.19], [0.55, 0.17, -0.43, -0.04], [0.75, 0.18, -0.44, -0.02], [1.0, 0.10, -0.36, -0.12]]

static func info() -> Dictionary:
	return {"title": "Rappel, face down", "len": LEN, "loop": true, "cw": 60, "ch": 62, "px": 0.40, "py": 0.88}

## Way down the wall: slow while the legs take the weight, fast in the bound.
static func down(t: float) -> float:
	var p := t / LEN
	return D * (p - 0.70 / TAU * (sin(TAU * (p - 0.17)) + sin(TAU * 0.17)))

static func climb(t: float) -> float:
	return -down(t)

static func flat(t: float) -> Dictionary:      # everything as if the wall were the floor
	var p := t / LEN
	var g := Vector3(down(t), 0, 0)
	var u := fposmod(p, 1.0)
	var a := K.loop3(TILT, p)
	var sw := sin(TAU * (p - 0.15))
	var d := {"pel": K.loop3(PEL, p), "pB": K.trn(0.10 + 0.04 * sw, a.x, 0.03 * sw), "cB": K.trn(0.30, a.y, -0.02 * sw), "hB": K.trn(0.02, -0.16, K.HROLL), "hoff": Vector3(0.045, 0.060, -0.062)}
	for q: Array in [["l", -1.0, 0.0, 0.17, -0.10], ["r", 1.0, LAG, -0.04, 0.30]]:
		var k: String = q[0]
		var pl := []
		for n in range(-1, 3):
			var a0: float = (floorf(p) + n + float(q[2])) * LEN
			var a1 := a0 + (TOUCH - float(q[2]) * 0.6) * LEN
			var x := down(a0) + float(q[3])
			var x1 := down(a0 + LEN) + float(q[3])
			var v := func(s: float, dx: float, z: float, pit: float) -> Array:      # tucked in the bound: under the hips, off the wall
				return [s, Vector3(down(lerpf(a1, a0 + LEN, s)) + dx, float(q[1]) * 0.17, z), K.trn(float(q[4]), pit, 0)]
			pl.append({"d": a0, "u": a1, "s": Vector3(x, float(q[1]) * 0.15, 0), "y": float(q[4]), "p": [[a0, -0.30], [a0 + 0.07, 0.0], [a1 - 0.16, 0.0], [a1, -0.70]], "via": [v.call(0.30, -0.18 + 0.4 * float(q[3]), 0.36, -0.95), v.call(0.62, 0.02 + 0.8 * float(q[3]), 0.46, -0.45)]})
		while pl.size() > 1 and t >= float(pl[1].d):
			pl.remove_at(0)
		K.feet(d, k, pl, t, g)
		if d.has("c" + k):
			var f: Vector3 = d["f" + k]
			K.hold(d, "foot " + k, (pl[0].s as Vector3) + Vector3(cos(float(q[4])), sin(float(q[4])), 0) * 0.135 - g)
			d.erase("c" + k)
		d["k" + k] = Vector3(0.8, float(q[1]) * 0.35, 0.45)
	K.fit(d, [])
	d["lgrip"] = 0.60
	d["poler"] = Vector3(-0.35, 0.75, -0.75)
	d["polel"] = Vector3(-0.55, -0.80, 0.10)
	var h := K.loop3(HAND, p)
	var F: Dictionary = R.frames(d).chest
	d["lh"] = {"p": B.bp(F, h), "x": B.bd(F, Vector3(0.25, 0.35, -0.90)).normalized(), "z": B.bd(F, Vector3(0.20, -0.95, -0.25)), "curl": 0.95}
	K.clamp_hand(d, "l")
	return R.sight(d, Vector3(1.0, 0.0, 0.13))      # just off the wall, on the ground below

static func pose(t: float) -> Dictionary:
	var d := flat(t)
	d["root"] = TURN
	return R.full(d)

static func ring_at(f: Dictionary) -> Vector3:      # rope ring on the back plate
	return B.bp(f.pelvis, Vector3(-0.135, 0.0, 0.17))

static func boxes(_t: float) -> Array:
	return [[Vector3(WALL - 0.5, 0, 2.0), Vector3(0.5, 2, 6)]]

static func props(S: Array, T: Dictionary, t: float) -> void:
	var y := down(t)
	for i in range(-6, 20):      # concrete lifts, one seam every 0.8 m
		var z := 0.4 + i * 0.8 + fposmod(y, 0.8)
		R.block(S, T, Vector3(WALL - 0.16, 0, z), Vector3(0.16, 1.05, 0.396), R.CONCRETE, 0.018)
	var d := flat(t)
	var f := R.frames(d)
	var a: Vector3 = TURN * ring_at(f)
	K.rod(S, T, a, Vector3(WALL + 0.10, a.y * 0.3, 9.0), 0.011, R.STEEL, 6)      # to the anchor on the roof
	var h: Dictionary = d.lh
	var x: Vector3 = (h.x as Vector3).normalized()
	var z0: Vector3 = (h.z as Vector3).normalized()
	var c: Vector3 = TURN * ((h.p as Vector3) + x * 0.070 - z0 * 0.040)
	var m := (a + c) * 0.5 + Vector3(0.02, -0.17, 0.02)      # round the left hip into the fist
	var last := a
	for i in range(1, 9):
		var u := i / 8.0
		var q := a.lerp(m, u).lerp(m.lerp(c, u), u)
		K.rod(S, T, last, q, 0.011, R.STEEL, 6)
		last = q
	for i in range(1, 25):      # the free end hangs down and swings after the body
		var u := i / 24.0
		var q := c + Vector3(0.10 * u * sin(TAU * (t / LEN) - 2.5 * u), -0.05 * u + 0.04 * u * sin(TAU * (t / LEN) - 4.0 * u), -6.0 * u)
		K.rod(S, T, last, q, 0.011, R.STEEL, 6)
		last = q

static func effects(S: Array, _T: Dictionary, t: float) -> void:
	for q: Array in [[0.0, 0.28, -0.15], [LAG, 0.07, 0.15]]:      # grit off the wall where the boots hit
		var u := fposmod(t - float(q[0]) * LEN, LEN)
		K.dust(S, Vector3(WALL + 0.02, q[2], TURN.origin.z - float(q[1]) + down(t) - down(t - u)), u, 0.12, Vector3(0.10, 0, -0.15), 0.55)
