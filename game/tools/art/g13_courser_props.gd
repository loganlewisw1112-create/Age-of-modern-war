## Scene props for the Courser action GIFs (concept only). Metres, x forward, y right, z up. Same mesh kit.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")

const ROCK := Color8(118, 116, 106)
const ROCK_D := Color8(84, 82, 76)
const BARK := Color8(74, 56, 38)
const PINE := Color8(46, 70, 44)
const PINE_D := Color8(34, 52, 34)
const CONC := Color8(150, 146, 134)
const SAND := Color8(150, 132, 92)
const STEEL := Color8(70, 72, 70)
const HAZ := Color8(196, 160, 60)


static func _f(a: Dictionary, k: String, d := 0.0) -> float:
	return float(a.get(k, d))


## Boulder: lumpy loft, size s, seed v.
static func rock(S: Array, T: Dictionary, a := {}) -> void:
	var s := _f(a, "s", 1.0)
	var v := int(_f(a, "v", 0.0))
	var pt := M.part(S, 1)
	var sec := func(f: float, rr: float, z: float, h: float) -> Array:
		var p := PackedVector2Array()
		for i in 7:
			var t := TAU * i / 7.0
			var j := 0.75 + 0.25 * sin(i * 2.7 + v * 1.9)
			p.append(Vector2(cos(t) * rr * j, z + h * (0.5 + 0.5 * sin(t)) * (0.8 + 0.2 * cos(i + v))))
		return [f, p]
	M.loft(pt, T, [sec.call(-0.9 * s, 0.35 * s, 0.0, 0.3 * s), sec.call(-0.3 * s, 0.85 * s, 0.0, 0.9 * s),
		sec.call(0.4 * s, 0.8 * s, 0.0, 0.75 * s), sec.call(0.9 * s, 0.3 * s, 0.0, 0.3 * s)], L.rp(ROCK if v % 2 == 0 else ROCK_D))


## Pine: trunk and four stacked cones, sways with sw.
static func tree(S: Array, T: Dictionary, a := {}) -> void:
	var s := _f(a, "s", 1.0)
	var sw := _f(a, "sw") * 0.03
	var pt := M.part(S, 1)
	L.cylz(pt, T, 0.0, 0.0, 0.0, 1.2 * s, 0.14 * s, L.rp(BARK), 6)
	for i in 4:
		var z0 := (1.0 + 1.05 * i) * s
		var r := (1.45 - 0.3 * i) * s
		L.cylz(pt, M.sub(T, Vector3(sw * i, 0, 0)), 0.0, 0.0, z0, z0 + 1.6 * s, r, L.rp(PINE if i % 2 == 0 else PINE_D), 9, {}, 0.05)


## Jersey barrier segment (2.4 m). Broken pieces are separate actors placed by the scene.
static func barrier(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	var l := _f(a, "l", 1.2)
	L.bx(pt, T, -l, l, -0.3, 0.3, 0.0, 0.25, L.rp(CONC))
	L.bx(pt, T, -l, l, -0.28, 0.28, 0.25, 0.85, L.rp(CONC), Vector3(0.0, 0.0, 0.16))
	if _f(a, "haz") > 0.0:
		for i in 4:
			var f := -l + 0.3 + 0.6 * i
			M.dpoly(pt, T, [Vector3(f, -0.305, 0.1), Vector3(f + 0.22, -0.305, 0.1), Vector3(f + 0.34, -0.305, 0.24), Vector3(f + 0.12, -0.305, 0.24)], HAZ, Vector3(0, -1, 0))


## Concrete chunk (debris).
static func chunk(S: Array, T: Dictionary, a := {}) -> void:
	var s := _f(a, "s", 0.4)
	L.bx(M.part(S, 1), T, -s, s, -s * 0.7, s * 0.7, 0.0, s * 0.9, L.rp(CONC), Vector3(s * 0.2, s * 0.1, s * 0.15))


## Czech hedgehog tank trap.
static func hedgehog(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	var c := Vector3(0, 0, 0.55)
	for d: Vector3 in [Vector3(1, 0, 0.7), Vector3(0, 1, -0.7), Vector3(0.7, -0.7, 0.0)]:
		var u := d.normalized() * 0.85
		L.rod(pt, T, c - u, c + u, 0.06, L.rp(STEEL), 4)


## Sandbag wall, n bags long, two rows.
static func sandbags(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	var n := int(_f(a, "n", 4.0))
	for r in 3:
		for i in n - (r % 2):
			var f := -n * 0.3 + 0.6 * i + 0.3 * (r % 2)
			L.bx(pt, T, f - 0.28, f + 0.28, -0.22, 0.22, 0.2 * r, 0.2 * r + 0.2, L.rp(SAND if (i + r) % 2 == 0 else SAND.darkened(0.12)), Vector3(0.05, 0.05, 0.05))


## Spotter quad in flight (uses the Courser's drone).
static func quad(S: Array, T: Dictionary, a := {}) -> void:
	var C = load("res://tools/art/g13_courser_models.gd")
	C._quad(S, T, Vector3.ZERO, _f(a, "ph"), true)
