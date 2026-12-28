extends RefCounted
## Study: the waist rail. 0-1 s ready, 1-2 s combat, 2-3 s empty rail, 3-4.6 s the right hand takes the right-hand charge and arms it. Use: python -I sheet.py zz_gear_mount n=10 k=16 views=back,front
const G = preload("../gear.gd")
const R = preload("../rig.gd")
const LEN := 4.6
const T_OFF := 3.60
static func info() -> Dictionary: return {"title": "Waist rail", "len": LEN, "loop": false, "cw": 26, "ch": 28, "py": 0.88}
static func load_at(t: float) -> Array:
	if t >= 2.0 and t < 3.0:
		return ["", "", ""]
	if t >= 1.0 and t < 2.0:
		return ["thermite", "frag", "smoke"]
	return ["emp", "seeker", "breach" if t < T_OFF else ""]
static func body(t: float) -> Dictionary:
	return R.combat() if t >= 1.0 and t < 2.0 else R.ready()
static func held(t: float) -> Dictionary:   # straight off the magnet first, then round to the front
	var a := G.dock(body(t), 2, 0.09 * R.ss(T_OFF, T_OFF + 0.14, t))
	var m := {"p": Vector3(-0.10, 0.44, 1.16), "x": Vector3(-0.1, 0, 1), "z": Vector3(-0.6, 0.8, 0.1)}
	var b := {"p": Vector3(0.22, 0.38, 1.22), "x": Vector3(-0.5, 0, 0.85), "z": Vector3(0.1, 1, 0.25)}
	return R.mix_item(R.mix_item(a, m, R.ss(T_OFF + 0.08, T_OFF + 0.30, t)), b, R.ss(T_OFF + 0.24, T_OFF + 0.52, t))
static func pose(t: float) -> Dictionary:
	var p := body(t)
	if t >= 3.0:
		var w := R.ss(3.05, 3.45, t)
		var it := held(t)
		var dir: Vector3 = -(it.x as Vector3)
		p["rh"] = ["rifle", G.hold(it, dir, lerpf(0.15, 0.62, R.ss(3.42, 3.56, t))), w]
		p["poler"] = Vector3(-0.6, 0.9, -0.5).lerp(Vector3(-0.7, 1.0, -0.2), w)
	return p
static func effects(S: Array, T: Dictionary, t: float) -> void:
	var p := pose(t)
	G.mount(S, T, p, load_at(t))
	if t >= T_OFF:
		G.charge(S, T, held(t), "breach", {"armed": R.ss(4.15, 4.35, t), "root": p.get("root", Transform3D.IDENTITY)})
