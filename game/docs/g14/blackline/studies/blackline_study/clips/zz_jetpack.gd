extends RefCounted
## Study clip for jetpack.gd. JSTAGE picks one still: aim stand burn pop0..pop4 alone alonef
const R = preload("../rig.gd")
const J = preload("../jetpack.gd")
const K = preload("../veh_kit.gd")
const D = preload("../dropship2.gd")
const Q = preload("squad_patrol.gd")
const LEN := 1.0
static func info() -> Dictionary: return {"title": "Jetpack study", "len": LEN, "loop": false, "cw": 60, "ch": 60, "py": 0.80}
static func st() -> String: return K.env("JSTAGE", "aim")
static func fall() -> Dictionary:
	var p := R.full({"pel": Vector3(0, 0, 1.02), "ppitch": 0.10, "cpitch": 0.12, "cyaw": 0.05, "hpitch": -0.75, "fl": Vector3(0.24, -0.15, 0.16), "fr": Vector3(0.10, 0.15, 0.05), "flpitch": -0.35, "frpitch": -0.55, "poler": Vector3(-0.5, 0.8, -0.8), "polel": Vector3(-0.3, -0.9, -0.8)})
	var c: Array = Q.carries().ready
	Q.gun(p, 0.0, Vector3(1, 0, 0), 0.0, c[0], c[1], c[2])
	Q.reach(p)
	p["root"] = Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.55))
	return p
static func rise() -> Dictionary: return R.combat()
static func squad(t: float) -> Array: return [] if st().begins_with("alone") else [pose(t)]
static func pose(_t: float) -> Dictionary:
	if st() == "burn": return fall()
	if st() == "size" or st() == "stand": return R.ready()
	return rise()
static var list: Array = []
static func draw(S: Array, T: Dictionary, t: float) -> void:
	var p := pose(t)
	var X := J.worn(p)
	var s := st()
	if s.begins_with("alone"):
		J.build(S, T, Transform3D(Basis(Vector3(0, 0, 1), PI if s == "alone" else 0.0), Vector3(0, 0, 0.30)), {})
	elif s == "burn":
		J.build(S, T, X, {"burn": 1.0, "vec": J.down(X), "t": t})
	elif s.begins_with("pop"):
		var a: float = [-0.01, 0.12, 0.34, 0.58, 2.6][int(s.right(1))]
		if a < 0.0:
			J.build(S, T, X, {"latch": 0.65, "hot": 0.25})
			J.pop(S, T, X, 0.02)
		else:
			if list.is_empty():
				var k := J.kick(X, Vector3.ZERO, 0.35)
				list = J.toss(X, k[0], k[1], 3.0)
			var Y := J.at(list, a)
			J.build(S, T, Y, {"latch": 1.0, "beacon": 1.0 - R.ss(1.4, 1.9, a), "hot": 0.2 * (1.0 - a), "lit": J.light(a)})
			J.pop(S, T, X, a)
			J.smolder(S, Y, a + (1.5 if a > 1.0 else 0.0), t + 9.0)
	else:
		J.build(S, T, X, {})
static func effects(S: Array, T: Dictionary, t: float) -> void: draw(S, T, t)
static func props(S: Array, T: Dictionary, t: float) -> void:
	draw(S, T, t)
	K.shadow_only(S, 0)
